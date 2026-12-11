package com.tabla.music

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import io.flutter.FlutterInjector
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ConcurrentHashMap
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.tanh

data class HitMixEvent(
    val asset: String,
    val offsetMs: Int,
    val volume: Float,
)

data class BackgroundMixSegment(
    val asset: String,
    val startMs: Int,
    val endMs: Int,
    val volume: Float,
)

class InternalAudioMixer(private val context: Context) {

    companion object {
        const val OUTPUT_SAMPLE_RATE = 44100
        const val OUTPUT_CHANNELS = 2
        private const val TAIL_EXTENSION_CAP_MS = 2500
    }

    private val pcmCache = ConcurrentHashMap<String, ShortArray>()

    fun mixToWav(
        outputPath: String,
        durationMs: Int,
        hits: List<HitMixEvent>,
        bgSegments: List<BackgroundMixSegment>,
    ): Map<String, Any> {
        val uniqueAssets = HashSet<String>()
        hits.forEach { uniqueAssets.add(it.asset) }
        bgSegments.forEach { uniqueAssets.add(it.asset) }

        for (asset in uniqueAssets) {
            if (!pcmCache.containsKey(asset)) {
                pcmCache[asset] = decodeAssetToStereo44kPcm(asset)
            }
        }

        var maxHitEndFrame = (max(durationMs, 100) * (OUTPUT_SAMPLE_RATE / 1000.0)).roundToInt()
        val maxAllowedTailFrames =
            ((durationMs + TAIL_EXTENSION_CAP_MS) * (OUTPUT_SAMPLE_RATE / 1000.0)).roundToInt()

        for (hit in hits) {
            val pcm = pcmCache[hit.asset] ?: continue
            val hitFrames = pcm.size / OUTPUT_CHANNELS
            val startFrame = max(0, (hit.offsetMs * (OUTPUT_SAMPLE_RATE / 1000.0)).roundToInt())
            val endFrame = min(startFrame + hitFrames, maxAllowedTailFrames)
            if (endFrame > maxHitEndFrame) {
                maxHitEndFrame = endFrame
            }
        }

        val totalFrames = max(maxHitEndFrame, 1)
        val mixBuffer = FloatArray(totalFrames * OUTPUT_CHANNELS)

        // 1. Mix looping background audio segments
        val fadeFrames = (0.015 * OUTPUT_SAMPLE_RATE).roundToInt()
        for (segment in bgSegments) {
            val bgPcm = pcmCache[segment.asset] ?: continue
            val bgFrames = bgPcm.size / OUTPUT_CHANNELS
            if (bgFrames <= 0) continue

            val startFrame = max(0, (segment.startMs * (OUTPUT_SAMPLE_RATE / 1000.0)).roundToInt())
            val endFrame = min(
                totalFrames,
                max(startFrame, (segment.endMs * (OUTPUT_SAMPLE_RATE / 1000.0)).roundToInt()),
            )
            val segLen = endFrame - startFrame
            if (segLen <= 0) continue

            for (i in 0 until segLen) {
                val destFrame = startFrame + i
                val srcFrame = i % bgFrames
                var env = segment.volume
                if (fadeFrames > 0) {
                    if (i < fadeFrames) {
                        env *= i.toFloat() / fadeFrames
                    } else if (segLen - 1 - i < fadeFrames) {
                        env *= (segLen - 1 - i).toFloat() / fadeFrames
                    }
                }
                val srcIdx = srcFrame * OUTPUT_CHANNELS
                val dstIdx = destFrame * OUTPUT_CHANNELS
                mixBuffer[dstIdx] += (bgPcm[srcIdx] / 32768f) * env
                mixBuffer[dstIdx + 1] += (bgPcm[srcIdx + 1] / 32768f) * env
            }
        }

        // 2. Mix drum and effect pad hit events
        for (hit in hits) {
            val hitPcm = pcmCache[hit.asset] ?: continue
            val hitFrames = hitPcm.size / OUTPUT_CHANNELS
            if (hitFrames <= 0) continue

            val startFrame = max(0, (hit.offsetMs * (OUTPUT_SAMPLE_RATE / 1000.0)).roundToInt())
            val availableFrames = min(hitFrames, totalFrames - startFrame)
            if (availableFrames <= 0) continue

            for (i in 0 until availableFrames) {
                val srcIdx = i * OUTPUT_CHANNELS
                val dstIdx = (startFrame + i) * OUTPUT_CHANNELS
                mixBuffer[dstIdx] += (hitPcm[srcIdx] / 32768f) * hit.volume
                mixBuffer[dstIdx + 1] += (hitPcm[srcIdx + 1] / 32768f) * hit.volume
            }
        }

        // 3. Soft-limit and write 16-bit PCM WAV file
        val outFile = File(outputPath)
        outFile.parentFile?.mkdirs()
        writeWavFile(outFile, mixBuffer, totalFrames)

        val finalDurationMs = ((totalFrames * 1000.0) / OUTPUT_SAMPLE_RATE).roundToInt()
        return mapOf(
            "path" to outFile.absolutePath,
            "durationMs" to finalDurationMs,
            "sizeBytes" to outFile.length(),
        )
    }

    fun clearCache() {
        pcmCache.clear()
    }

    private fun decodeAssetToStereo44kPcm(assetPath: String): ShortArray {
        val flutterLoader = FlutterInjector.instance().flutterLoader()
        val lookupKey = flutterLoader.getLookupKeyForAsset(assetPath)

        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        var tempFile: File? = null

        try {
            try {
                context.assets.openFd(lookupKey).use { afd ->
                    extractor.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                }
            } catch (_: Exception) {
                tempFile = File(context.cacheDir, "tabla_mix_${abs(assetPath.hashCode())}.tmp")
                context.assets.open(lookupKey).use { input ->
                    FileOutputStream(tempFile).use { output ->
                        input.copyTo(output)
                    }
                }
                extractor.setDataSource(tempFile.absolutePath)
            }

            var audioTrackIndex = -1
            var inputFormat: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(i)
                val mime = format.getString(MediaFormat.KEY_MIME) ?: ""
                if (mime.startsWith("audio/")) {
                    audioTrackIndex = i
                    inputFormat = format
                    break
                }
            }

            if (audioTrackIndex == -1 || inputFormat == null) {
                return ShortArray(0)
            }

            extractor.selectTrack(audioTrackIndex)
            val mime = inputFormat.getString(MediaFormat.KEY_MIME) ?: return ShortArray(0)
            var sampleRate = if (inputFormat.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                inputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            } else {
                OUTPUT_SAMPLE_RATE
            }
            var channelCount = if (inputFormat.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                inputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            } else {
                1
            }
            var pcmEncoding = AudioFormat.ENCODING_PCM_16BIT

            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(inputFormat, null, null, 0)
            codec.start()

            val pcmOut = ByteArrayOutputStream()
            val bufferInfo = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false

            while (!outputDone) {
                if (!inputDone) {
                    val inputIndex = codec.dequeueInputBuffer(10_000)
                    if (inputIndex >= 0) {
                        val inputBuffer = codec.getInputBuffer(inputIndex)
                        if (inputBuffer != null) {
                            val sampleSize = extractor.readSampleData(inputBuffer, 0)
                            if (sampleSize < 0) {
                                codec.queueInputBuffer(
                                    inputIndex,
                                    0,
                                    0,
                                    0L,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                                )
                                inputDone = true
                            } else {
                                codec.queueInputBuffer(
                                    inputIndex,
                                    0,
                                    sampleSize,
                                    extractor.sampleTime,
                                    0,
                                )
                                extractor.advance()
                            }
                        }
                    }
                }

                val outputIndex = codec.dequeueOutputBuffer(bufferInfo, 10_000)
                when {
                    outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val outFormat = codec.outputFormat
                        if (outFormat.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                            sampleRate = outFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        }
                        if (outFormat.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                            channelCount = outFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        }
                        if (outFormat.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                            pcmEncoding = outFormat.getInteger(MediaFormat.KEY_PCM_ENCODING)
                        }
                    }
                    outputIndex >= 0 -> {
                        if (bufferInfo.size > 0) {
                            val outBuffer = codec.getOutputBuffer(outputIndex)
                            if (outBuffer != null) {
                                outBuffer.position(bufferInfo.offset)
                                outBuffer.limit(bufferInfo.offset + bufferInfo.size)
                                val chunk = ByteArray(bufferInfo.size)
                                outBuffer.get(chunk)
                                pcmOut.write(chunk)
                            }
                        }
                        codec.releaseOutputBuffer(outputIndex, false)
                        if ((bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            outputDone = true
                        }
                    }
                }
            }

            return convertToStereo44k(
                rawBytes = pcmOut.toByteArray(),
                sourceSampleRate = max(sampleRate, 8000),
                sourceChannels = max(channelCount, 1),
                pcmEncoding = pcmEncoding,
            )
        } finally {
            try {
                codec?.stop()
            } catch (_: Exception) {
            }
            try {
                codec?.release()
            } catch (_: Exception) {
            }
            try {
                extractor.release()
            } catch (_: Exception) {
            }
            tempFile?.delete()
        }
    }

    private fun convertToStereo44k(
        rawBytes: ByteArray,
        sourceSampleRate: Int,
        sourceChannels: Int,
        pcmEncoding: Int,
    ): ShortArray {
        if (rawBytes.isEmpty()) return ShortArray(0)

        val interleavedFloat: FloatArray =
            if (pcmEncoding == AudioFormat.ENCODING_PCM_FLOAT) {
                val floatBuf = ByteBuffer.wrap(rawBytes)
                    .order(ByteOrder.LITTLE_ENDIAN)
                    .asFloatBuffer()
                FloatArray(floatBuf.remaining()).also { floatBuf.get(it) }
            } else {
                val shortBuf = ByteBuffer.wrap(rawBytes)
                    .order(ByteOrder.LITTLE_ENDIAN)
                    .asShortBuffer()
                val shorts = ShortArray(shortBuf.remaining())
                shortBuf.get(shorts)
                FloatArray(shorts.size) { i -> shorts[i] / 32768f }
            }

        val srcFrames = interleavedFloat.size / sourceChannels
        if (srcFrames <= 0) return ShortArray(0)

        // Normalize channels to stereo first
        val stereoSrc = FloatArray(srcFrames * OUTPUT_CHANNELS)
        for (i in 0 until srcFrames) {
            val base = i * sourceChannels
            val left = interleavedFloat[base]
            val right = if (sourceChannels >= 2) interleavedFloat[base + 1] else left
            stereoSrc[i * 2] = left
            stereoSrc[i * 2 + 1] = right
        }

        if (sourceSampleRate == OUTPUT_SAMPLE_RATE) {
            return ShortArray(stereoSrc.size) { i ->
                (stereoSrc[i].coerceIn(-1f, 1f) * 32767f).roundToInt().toShort()
            }
        }

        // Linear resample to 44100 Hz
        val ratio = OUTPUT_SAMPLE_RATE.toDouble() / sourceSampleRate.toDouble()
        val dstFrames = max(1, (srcFrames * ratio).roundToInt())
        val out = ShortArray(dstFrames * OUTPUT_CHANNELS)
        for (i in 0 until dstFrames) {
            val srcPos = i / ratio
            val idx0 = srcPos.toInt().coerceIn(0, srcFrames - 1)
            val idx1 = (idx0 + 1).coerceIn(0, srcFrames - 1)
            val frac = (srcPos - idx0).toFloat()

            val l0 = stereoSrc[idx0 * 2]
            val l1 = stereoSrc[idx1 * 2]
            val r0 = stereoSrc[idx0 * 2 + 1]
            val r1 = stereoSrc[idx1 * 2 + 1]

            val l = l0 + (l1 - l0) * frac
            val r = r0 + (r1 - r0) * frac
            out[i * 2] = (l.coerceIn(-1f, 1f) * 32767f).roundToInt().toShort()
            out[i * 2 + 1] = (r.coerceIn(-1f, 1f) * 32767f).roundToInt().toShort()
        }
        return out
    }

    private fun writeWavFile(file: File, mixBuffer: FloatArray, totalFrames: Int) {
        val dataSizeBytes = totalFrames * OUTPUT_CHANNELS * 2
        val riffChunkSize = 36 + dataSizeBytes
        val byteRate = OUTPUT_SAMPLE_RATE * OUTPUT_CHANNELS * 2
        val blockAlign = OUTPUT_CHANNELS * 2

        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN).apply {
            put('R'.code.toByte())
            put('I'.code.toByte())
            put('F'.code.toByte())
            put('F'.code.toByte())
            putInt(riffChunkSize)
            put('W'.code.toByte())
            put('A'.code.toByte())
            put('V'.code.toByte())
            put('E'.code.toByte())
            put('f'.code.toByte())
            put('m'.code.toByte())
            put('t'.code.toByte())
            put(' '.code.toByte())
            putInt(16) // PCM subchunk size
            putShort(1.toShort()) // AudioFormat = PCM
            putShort(OUTPUT_CHANNELS.toShort())
            putInt(OUTPUT_SAMPLE_RATE)
            putInt(byteRate)
            putShort(blockAlign.toShort())
            putShort(16.toShort()) // Bits per sample
            put('d'.code.toByte())
            put('a'.code.toByte())
            put('t'.code.toByte())
            put('a'.code.toByte())
            putInt(dataSizeBytes)
        }.array()

        BufferedOutputStream(FileOutputStream(file), 32768).use { bos ->
            bos.write(header)
            val chunkSamples = 4096
            val byteBuf = ByteBuffer.allocate(chunkSamples * 2).order(ByteOrder.LITTLE_ENDIAN)
            var offset = 0
            while (offset < mixBuffer.size) {
                val count = min(chunkSamples, mixBuffer.size - offset)
                byteBuf.clear()
                for (i in 0 until count) {
                    val sample = mixBuffer[offset + i]
                    val limited = if (abs(sample) > 0.85f) {
                        tanh(sample.toDouble()).toFloat()
                    } else {
                        sample
                    }
                    val pcm16 = (limited.coerceIn(-1f, 1f) * 32767f).roundToInt().toShort()
                    byteBuf.putShort(pcm16)
                }
                bos.write(byteBuf.array(), 0, count * 2)
                offset += count
            }
        }
    }
}
