package com.tabla.music

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.abs

class TablaSfxEngine(private val context: Context) {

    companion object {
        private const val MAX_TOTAL_STREAMS = 32
        private const val MAX_STREAMS_PER_SOUND = 6
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val loadExecutor = Executors.newSingleThreadExecutor()

    private val stateLock = Any()
    private val soundIds = HashMap<String, Int>()
    private val loadedSoundIds = HashSet<Int>()
    private val failedSoundIds = HashSet<Int>()
    private val loadingAssets = HashSet<String>()
    private val pendingPlays = HashMap<Int, Float>()
    private val loadCallbacks = HashMap<Int, MutableList<(Boolean) -> Unit>>()
    private val activeStreamsBySound = HashMap<Int, ArrayDeque<Int>>()

    @Volatile
    private var released = false

    private val audioAttributes: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()

    private val soundPool: SoundPool = SoundPool.Builder()
        .setMaxStreams(MAX_TOTAL_STREAMS)
        .setAudioAttributes(audioAttributes)
        .build()
        .apply {
            setOnLoadCompleteListener { _, sampleId, status ->
                val success = status == 0
                val pendingVol: Float?
                val callbacks: List<(Boolean) -> Unit>?
                synchronized(stateLock) {
                    if (success) {
                        loadedSoundIds.add(sampleId)
                    } else {
                        failedSoundIds.add(sampleId)
                    }
                    pendingVol = pendingPlays.remove(sampleId)
                    callbacks = loadCallbacks.remove(sampleId)
                }

                if (success && pendingVol != null && !released) {
                    playLoadedSound(sampleId, pendingVol)
                }

                if (callbacks != null) {
                    mainHandler.post {
                        for (cb in callbacks) {
                            cb(success)
                        }
                    }
                }
            }
        }

    fun preload(assets: List<String>, result: MethodChannel.Result) {
        if (released) {
            result.success(false)
            return
        }

        val uniqueAssets = assets.distinct()
        if (uniqueAssets.isEmpty()) {
            result.success(true)
            return
        }

        val remaining = AtomicInteger(uniqueAssets.size)
        val completed = AtomicBoolean(false)

        fun markOneDone() {
            if (remaining.decrementAndGet() <= 0 && completed.compareAndSet(false, true)) {
                mainHandler.post {
                    result.success(!released)
                }
            }
        }

        for (asset in uniqueAssets) {
            ensureAssetLoaded(asset) {
                markOneDone()
            }
        }
    }

    fun play(asset: String, volume: Float, result: MethodChannel.Result) {
        if (released) {
            result.success(false)
            return
        }

        val clampedVolume = volume.coerceIn(0f, 1f)
        val readySoundId: Int?
        synchronized(stateLock) {
            val existingId = soundIds[asset]
            if (existingId != null) {
                if (loadedSoundIds.contains(existingId)) {
                    readySoundId = existingId
                } else if (!failedSoundIds.contains(existingId)) {
                    pendingPlays[existingId] = clampedVolume
                    result.success(true)
                    return
                } else {
                    readySoundId = null
                }
            } else {
                readySoundId = null
            }
        }

        if (readySoundId != null) {
            val streamId = playLoadedSound(readySoundId, clampedVolume)
            result.success(streamId != 0)
            return
        }

        ensureAssetLoaded(asset) { loaded ->
            val soundId = synchronized(stateLock) { soundIds[asset] }
            if (loaded && soundId != null && !released) {
                playLoadedSound(soundId, clampedVolume)
            }
        }
        result.success(true)
    }

    private fun playLoadedSound(soundId: Int, volume: Float): Int {
        if (released) return 0
        synchronized(stateLock) {
            val deque = activeStreamsBySound.getOrPut(soundId) { ArrayDeque(MAX_STREAMS_PER_SOUND) }
            while (deque.size >= MAX_STREAMS_PER_SOUND) {
                val oldestStream = deque.removeFirst()
                soundPool.stop(oldestStream)
            }
            val streamId = soundPool.play(soundId, volume, volume, 1, 0, 1.0f)
            if (streamId != 0) {
                deque.addLast(streamId)
            }
            return streamId
        }
    }

    private fun ensureAssetLoaded(asset: String, onLoaded: (Boolean) -> Unit) {
        if (released) {
            onLoaded(false)
            return
        }

        val shouldStartLoad: Boolean
        synchronized(stateLock) {
            val existingId = soundIds[asset]
            if (existingId != null) {
                when {
                    loadedSoundIds.contains(existingId) -> {
                        onLoaded(true)
                        return
                    }
                    failedSoundIds.contains(existingId) -> {
                        onLoaded(false)
                        return
                    }
                    else -> {
                        loadCallbacks.getOrPut(existingId) { mutableListOf() }.add(onLoaded)
                        return
                    }
                }
            }
            shouldStartLoad = loadingAssets.add(asset)
        }

        if (!shouldStartLoad) {
            loadExecutor.execute {
                val callbackImmediateResult: Boolean?
                synchronized(stateLock) {
                    val id = soundIds[asset]
                    callbackImmediateResult = when {
                        id == null -> false
                        loadedSoundIds.contains(id) -> true
                        failedSoundIds.contains(id) -> false
                        else -> {
                            loadCallbacks.getOrPut(id) { mutableListOf() }.add(onLoaded)
                            null
                        }
                    }
                }
                if (callbackImmediateResult != null) {
                    mainHandler.post { onLoaded(callbackImmediateResult) }
                }
            }
            return
        }

        loadExecutor.execute {
            if (released) {
                synchronized(stateLock) { loadingAssets.remove(asset) }
                mainHandler.post { onLoaded(false) }
                return@execute
            }

            try {
                val flutterLoader = FlutterInjector.instance().flutterLoader()
                val normalizedPath = if (asset.startsWith("assets/")) asset else "assets/$asset"
                val lookupKey = flutterLoader.getLookupKeyForAsset(normalizedPath)

                val loadedSoundId = try {
                    context.assets.openFd(lookupKey).use { afd ->
                        soundPool.load(afd, 1)
                    }
                } catch (_: Exception) {
                    val sfxCacheDir = File(context.cacheDir, "tabla_sfx_cache")
                    if (!sfxCacheDir.exists()) {
                        sfxCacheDir.mkdirs()
                    }
                    val cachedFile = File(sfxCacheDir, "sfx_${abs(asset.hashCode())}.mp3")
                    if (!cachedFile.exists() || cachedFile.length() == 0L) {
                        context.assets.open(lookupKey).use { input ->
                            FileOutputStream(cachedFile).use { output ->
                                input.copyTo(output)
                            }
                        }
                    }
                    soundPool.load(cachedFile.absolutePath, 1)
                }

                if (loadedSoundId <= 0) {
                    synchronized(stateLock) { loadingAssets.remove(asset) }
                    mainHandler.post { onLoaded(false) }
                    return@execute
                }

                val immediateResult: Boolean?
                synchronized(stateLock) {
                    soundIds[asset] = loadedSoundId
                    loadingAssets.remove(asset)
                    immediateResult = when {
                        loadedSoundIds.contains(loadedSoundId) -> true
                        failedSoundIds.contains(loadedSoundId) -> false
                        else -> {
                            loadCallbacks.getOrPut(loadedSoundId) { mutableListOf() }.add(onLoaded)
                            null
                        }
                    }
                }

                if (immediateResult != null) {
                    mainHandler.post { onLoaded(immediateResult) }
                }
            } catch (_: Exception) {
                synchronized(stateLock) { loadingAssets.remove(asset) }
                mainHandler.post { onLoaded(false) }
            }
        }
    }

    fun release() {
        released = true
        loadExecutor.shutdownNow()
        synchronized(stateLock) {
            pendingPlays.clear()
            loadCallbacks.clear()
            loadedSoundIds.clear()
            failedSoundIds.clear()
            loadingAssets.clear()
            soundIds.clear()
            activeStreamsBySound.clear()
        }
        soundPool.release()
    }
}
