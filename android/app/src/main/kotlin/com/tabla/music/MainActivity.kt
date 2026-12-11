package com.tabla.music

import android.content.pm.ActivityInfo
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    companion object {
        private const val AUDIO_MIXER_CHANNEL = "com.tabla.music/audio_mixer"
        private const val SFX_ENGINE_CHANNEL = "com.tabla.music/sfx_engine"
    }

    private val mixerExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val audioMixer: InternalAudioMixer by lazy {
        InternalAudioMixer(applicationContext)
    }
    private val sfxEngine: TablaSfxEngine by lazy {
        TablaSfxEngine(applicationContext)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            TablaNativeAdFactory.FACTORY_ID,
            TablaNativeAdFactory(layoutInflater),
        )
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            AUDIO_MIXER_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "mixRecording" -> {
                    val outputPath = call.argument<String>("outputPath")
                    val durationMs = call.argument<Int>("durationMs") ?: 0
                    val rawHits = call.argument<List<Map<String, Any?>>>("hits") ?: emptyList()
                    val rawBg = call.argument<List<Map<String, Any?>>>("bgSegments") ?: emptyList()

                    if (outputPath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "outputPath is required", null)
                        return@setMethodCallHandler
                    }

                    val hits = rawHits.mapNotNull { item ->
                        val asset = item["asset"] as? String ?: return@mapNotNull null
                        val offsetMs = (item["offsetMs"] as? Number)?.toInt() ?: 0
                        val volume = (item["volume"] as? Number)?.toFloat() ?: 1.0f
                        HitMixEvent(asset = asset, offsetMs = offsetMs, volume = volume)
                    }

                    val bgSegments = rawBg.mapNotNull { item ->
                        val asset = item["asset"] as? String ?: return@mapNotNull null
                        val startMs = (item["startMs"] as? Number)?.toInt() ?: 0
                        val endMs = (item["endMs"] as? Number)?.toInt() ?: 0
                        val volume = (item["volume"] as? Number)?.toFloat() ?: 0.55f
                        BackgroundMixSegment(
                            asset = asset,
                            startMs = startMs,
                            endMs = endMs,
                            volume = volume,
                        )
                    }

                    mixerExecutor.execute {
                        try {
                            val response = audioMixer.mixToWav(
                                outputPath = outputPath,
                                durationMs = durationMs,
                                hits = hits,
                                bgSegments = bgSegments,
                            )
                            mainHandler.post { result.success(response) }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error(
                                    "MIX_ERROR",
                                    e.message ?: "Failed to mix internal recording",
                                    null,
                                )
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SFX_ENGINE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "preload" -> {
                    val assets = call.argument<List<String>>("assets") ?: emptyList()
                    sfxEngine.preload(assets, result)
                }
                "play" -> {
                    val asset = call.argument<String>("asset")
                    if (asset.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val volume = (call.argument<Number>("volume")?.toFloat()) ?: 1.0f
                    sfxEngine.play(asset, volume, result)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(
            flutterEngine,
            TablaNativeAdFactory.FACTORY_ID,
        )
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        mixerExecutor.shutdownNow()
        audioMixer.clearCache()
        sfxEngine.release()
        super.onDestroy()
    }
}
