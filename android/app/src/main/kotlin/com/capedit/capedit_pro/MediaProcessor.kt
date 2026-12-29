package com.capedit.capedit_pro

import android.content.ContentValues
import android.content.Context
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.media.MediaMuxer
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Pure Android native media processor using MediaExtractor / MediaCodec / MediaMuxer.
 * Zero external native libraries required (replaces discontinued ffmpeg_kit_flutter).
 *
 * Capabilities:
 *  - getVideoDurationMs: accurate video duration
 *  - extractAudioToM4a: extracts tiny audio track for free Groq Whisper / Gemini upload
 *  - decodeAudioToPcm16: decodes MP3/M4A/AAC/WAV into mono 16-bit PCM file at target rate
 *  - muxWavIntoVideo: stream-copies video track losslessly + mixes Khmer WAV & optional original audio
 *  - saveVideoToGallery: saves finished MP4 into Android Movies/TrabekPreyDub via MediaStore
 */
object MediaProcessor {

    private const val TIMEOUT_US = 10_000L

    fun getVideoDurationMs(videoPath: String): Long {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(videoPath)
            val dur = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
            dur?.toLongOrNull() ?: 0L
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
    }

    /**
     * Extracts the audio track from [videoPath] into a compact AAC M4A file at [outputPath].
     * If the source track is already AAC, it is stream-copied directly (ultra fast).
     * Otherwise it is decoded & re-encoded to 16 kHz mono 48 kbps AAC (tiny for Groq/Gemini).
     */
    fun extractAudioToM4a(videoPath: String, outputPath: String): String {
        val outFile = File(outputPath)
        outFile.parentFile?.mkdirs()
        if (outFile.exists()) outFile.delete()

        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(videoPath)
            val audioTrackIndex = findTrack(extractor, "audio/")
                ?: throw IllegalStateException("Video has no audio track.")
            val format = extractor.getTrackFormat(audioTrackIndex)
            val mime = format.getString(MediaFormat.KEY_MIME) ?: ""

            if (mime.equals(MediaFormat.MIMETYPE_AUDIO_AAC, ignoreCase = true)) {
                extractor.selectTrack(audioTrackIndex)
                val muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
                try {
                    val outTrack = muxer.addTrack(format)
                    muxer.start()
                    val bufSize = max(
                        256 * 1024,
                        if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                            format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE)
                        } else {
                            256 * 1024
                        }
                    )
                    val buffer = ByteBuffer.allocate(bufSize)
                    val info = MediaCodec.BufferInfo()
                    while (true) {
                        info.offset = 0
                        info.size = extractor.readSampleData(buffer, 0)
                        if (info.size < 0) break
                        info.presentationTimeUs = extractor.sampleTime
                        info.flags = extractor.sampleFlags
                        muxer.writeSampleData(outTrack, buffer, info)
                        extractor.advance()
                    }
                    muxer.stop()
                } finally {
                    try {
                        muxer.release()
                    } catch (_: Exception) {
                    }
                }
                if (outFile.exists() && outFile.length() > 512L) {
                    return outputPath
                }
            }
        } finally {
            try {
                extractor.release()
            } catch (_: Exception) {
            }
        }

        // Fallback: decode any audio format to 16kHz mono PCM, then encode compact AAC M4A
        val tmpPcm = File(outFile.parentFile, "${outFile.nameWithoutExtension}_tmp.pcm")
        return try {
            decodeAudioToPcm16(videoPath, tmpPcm.absolutePath, 16000)
            encodePcm16ToM4a(tmpPcm.absolutePath, outputPath, 16000, 48_000)
            outputPath
        } finally {
            try {
                tmpPcm.delete()
            } catch (_: Exception) {
            }
        }
    }

    /**
     * Decodes any Android-supported audio/video file ([inputPath]) into raw little-endian
     * 16-bit mono PCM at [targetSampleRate] Hz, saved to [outputPcmPath].
     */
    fun decodeAudioToPcm16(inputPath: String, outputPcmPath: String, targetSampleRate: Int): String {
        val inFile = File(inputPath)
        if (!inFile.exists() || inFile.length() < 64L) {
            throw IllegalStateException("Audio file missing or empty: $inputPath")
        }

        val outFile = File(outputPcmPath)
        outFile.parentFile?.mkdirs()
        if (outFile.exists()) outFile.delete()

        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        val rawOut = ByteArrayOutputStream()
        var decodedSampleRate = targetSampleRate
        var decodedChannels = 1

        try {
            extractor.setDataSource(inputPath)
            val audioTrackIndex = findTrack(extractor, "audio/")
                ?: throw IllegalStateException("No audio track found in $inputPath")
            extractor.selectTrack(audioTrackIndex)
            val format = extractor.getTrackFormat(audioTrackIndex)
            val mime = format.getString(MediaFormat.KEY_MIME)
                ?: throw IllegalStateException("Missing MIME type in $inputPath")
            decodedSampleRate = if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            } else {
                targetSampleRate
            }
            decodedChannels = if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            } else {
                1
            }

            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(format, null, null, 0)
            codec.start()

            val info = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            var encodingPcm = android.media.AudioFormat.ENCODING_PCM_16BIT

            while (!outputDone) {
                if (!inputDone) {
                    val inIdx = codec.dequeueInputBuffer(TIMEOUT_US)
                    if (inIdx >= 0) {
                        val inBuf = codec.getInputBuffer(inIdx)
                        if (inBuf != null) {
                            inBuf.clear()
                            val sampleSize = extractor.readSampleData(inBuf, 0)
                            if (sampleSize < 0) {
                                codec.queueInputBuffer(
                                    inIdx, 0, 0, 0L, MediaCodec.BUFFER_FLAG_END_OF_STREAM
                                )
                                inputDone = true
                            } else {
                                codec.queueInputBuffer(
                                    inIdx, 0, sampleSize, extractor.sampleTime, 0
                                )
                                extractor.advance()
                            }
                        }
                    }
                }

                val outIdx = codec.dequeueOutputBuffer(info, TIMEOUT_US)
                when {
                    outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val outFmt = codec.outputFormat
                        if (outFmt.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                            decodedSampleRate = outFmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        }
                        if (outFmt.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                            decodedChannels = outFmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
                            outFmt.containsKey(MediaFormat.KEY_PCM_ENCODING)
                        ) {
                            encodingPcm = outFmt.getInteger(MediaFormat.KEY_PCM_ENCODING)
                        }
                    }
                    outIdx >= 0 -> {
                        val outBuf = codec.getOutputBuffer(outIdx)
                        if (outBuf != null && info.size > 0) {
                            outBuf.position(info.offset)
                            outBuf.limit(info.offset + info.size)
                            val chunk = ByteArray(info.size)
                            outBuf.get(chunk)
                            if (encodingPcm == android.media.AudioFormat.ENCODING_PCM_FLOAT) {
                                val fb = ByteBuffer.wrap(chunk).order(ByteOrder.LITTLE_ENDIAN).asFloatBuffer()
                                val outShorts = ByteArray(fb.remaining() * 2)
                                val sb = ByteBuffer.wrap(outShorts).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
                                while (fb.hasRemaining()) {
                                    val s = (fb.get().coerceIn(-1f, 1f) * 32767f).roundToInt().toShort()
                                    sb.put(s)
                                }
                                rawOut.write(outShorts)
                            } else {
                                rawOut.write(chunk)
                            }
                        }
                        codec.releaseOutputBuffer(outIdx, false)
                        if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            outputDone = true
                        }
                    }
                }
            }
        } finally {
            try {
                codec?.stop()
                codec?.release()
            } catch (_: Exception) {
            }
            try {
                extractor.release()
            } catch (_: Exception) {
            }
        }

        val rawBytes = rawOut.toByteArray()
        val monoSamples = downmixToMono(rawBytes, max(1, decodedChannels))
        val resampled = if (decodedSampleRate != targetSampleRate && monoSamples.isNotEmpty()) {
            resampleLinear(monoSamples, decodedSampleRate, targetSampleRate)
        } else {
            monoSamples
        }

        val outBytes = ByteArray(resampled.size * 2)
        ByteBuffer.wrap(outBytes).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer().put(resampled)
        FileOutputStream(outFile).use { it.write(outBytes) }
        return outputPcmPath
    }

    /**
     * Mixes a 16-bit mono PCM Khmer dubbing WAV ([dubWavPath]) with optional scaled original
     * audio ([originalVolume] 0..1), encodes to AAC-LC, and stream-copies the video track from
     * [videoPath] losslessly into [outputPath] (MP4).
     */
    fun muxWavIntoVideo(
        videoPath: String,
        dubWavPath: String,
        outputPath: String,
        originalVolume: Double,
        voiceVolume: Double,
    ): String {
        val outFile = File(outputPath)
        outFile.parentFile?.mkdirs()
        if (outFile.exists()) outFile.delete()

        val dubWavFile = File(dubWavPath)
        if (!dubWavFile.exists() || dubWavFile.length() < 100L) {
            throw IllegalStateException("Khmer dubbing audio WAV missing or empty.")
        }

        // 1. Read Khmer dubbing WAV header + PCM samples
        val (dubRate, dubPcm) = readMonoWavPcm16(dubWavPath)
        if (dubPcm.isEmpty()) {
            throw IllegalStateException("Khmer dubbing WAV contains no audio samples.")
        }

        // 2. Optionally decode & mix original video audio track
        val origVol = originalVolume.coerceIn(0.0, 1.5).toFloat()
        val vVol = voiceVolume.coerceIn(0.1, 2.0).toFloat()
        val mixedPcm = ShortArray(dubPcm.size)
        var origPcm: ShortArray? = null
        if (origVol > 0.01f) {
            val tmpOrig = File(outFile.parentFile, "${outFile.nameWithoutExtension}_orig.pcm")
            try {
                decodeAudioToPcm16(videoPath, tmpOrig.absolutePath, dubRate)
                origPcm = readRawPcm16(tmpOrig.absolutePath)
            } catch (_: Exception) {
                // Source video may have no original audio track — continue with Khmer dub only
                origPcm = null
            } finally {
                try {
                    tmpOrig.delete()
                } catch (_: Exception) {
                }
            }
        }

        for (i in dubPcm.indices) {
            val d = dubPcm[i] * vVol
            val o = if (origPcm != null && i < origPcm.size) origPcm[i] * origVol else 0f
            val sum = (d + o).roundToInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
            mixedPcm[i] = sum.toShort()
        }

        // 3. Encode mixed PCM -> temporary AAC M4A
        val tmpPcm = File(outFile.parentFile, "${outFile.nameWithoutExtension}_mix.pcm")
        val tmpM4a = File(outFile.parentFile, "${outFile.nameWithoutExtension}_mix.m4a")
        try {
            val bytes = ByteArray(mixedPcm.size * 2)
            ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer().put(mixedPcm)
            FileOutputStream(tmpPcm).use { it.write(bytes) }
            encodePcm16ToM4a(tmpPcm.absolutePath, tmpM4a.absolutePath, dubRate, 128_000)

            // 4. Mux original video track (lossless copy) + new AAC audio track -> MP4
            val vExtractor = MediaExtractor()
            val aExtractor = MediaExtractor()
            var muxer: MediaMuxer? = null
            try {
                vExtractor.setDataSource(videoPath)
                val vTrackIdx = findTrack(vExtractor, "video/")
                    ?: throw IllegalStateException("No video track found in $videoPath")
                val vFormat = vExtractor.getTrackFormat(vTrackIdx)
                vExtractor.selectTrack(vTrackIdx)

                aExtractor.setDataSource(tmpM4a.absolutePath)
                val aTrackIdx = findTrack(aExtractor, "audio/")
                    ?: throw IllegalStateException("Failed to create encoded Khmer AAC track")
                val aFormat = aExtractor.getTrackFormat(aTrackIdx)
                aExtractor.selectTrack(aTrackIdx)

                muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)

                // Preserve video orientation metadata if present
                try {
                    val retriever = MediaMetadataRetriever()
                    retriever.setDataSource(videoPath)
                    val rot = retriever.extractMetadata(
                        MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION
                    )?.toIntOrNull()
                    if (rot != null && rot != 0) {
                        muxer.setOrientationHint(rot)
                    }
                    retriever.release()
                } catch (_: Exception) {
                }

                val outVTrack = muxer.addTrack(vFormat)
                val outATrack = muxer.addTrack(aFormat)
                muxer.start()

                val vBufSize = max(
                    1024 * 1024,
                    if (vFormat.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                        vFormat.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE)
                    } else {
                        1024 * 1024
                    }
                )
                copyTrackSamples(vExtractor, muxer, outVTrack, vBufSize)
                copyTrackSamples(aExtractor, muxer, outATrack, 256 * 1024)
                muxer.stop()
            } finally {
                try {
                    muxer?.release()
                } catch (_: Exception) {
                }
                try {
                    vExtractor.release()
                } catch (_: Exception) {
                }
                try {
                    aExtractor.release()
                } catch (_: Exception) {
                }
            }
        } finally {
            try {
                tmpPcm.delete()
            } catch (_: Exception) {
            }
            try {
                tmpM4a.delete()
            } catch (_: Exception) {
            }
        }

        if (!outFile.exists() || outFile.length() < 1024L) {
            throw IllegalStateException("Exported MP4 is empty or failed to write.")
        }
        return outputPath
    }

    /**
     * Copies a finished MP4 file into Android Movies/TrabekPreyDub so it appears in the Gallery.
     */
    fun saveVideoToGallery(context: Context, filePath: String, displayName: String): String {
        val src = File(filePath)
        if (!src.exists()) throw IllegalStateException("Exported file not found: $filePath")
        val safeName = if (displayName.endsWith(".mp4", ignoreCase = true)) displayName else "$displayName.mp4"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Video.Media.DISPLAY_NAME, safeName)
                put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
                put(MediaStore.Video.Media.RELATIVE_PATH, "${Environment.DIRECTORY_MOVIES}/TrabekPreyDub")
                put(MediaStore.Video.Media.IS_PENDING, 1)
            }
            val resolver = context.contentResolver
            val uri = resolver.insert(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Failed to create MediaStore entry.")
            resolver.openOutputStream(uri)?.use { out ->
                FileInputStream(src).use { input -> input.copyTo(out) }
            } ?: throw IllegalStateException("Failed to write video to Gallery.")
            values.clear()
            values.put(MediaStore.Video.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return uri.toString()
        } else {
            val moviesDir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES),
                "TrabekPreyDub"
            )
            moviesDir.mkdirs()
            val dest = File(moviesDir, safeName)
            src.copyTo(dest, overwrite = true)
            return dest.absolutePath
        }
    }

    // ------------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------------

    private fun findTrack(extractor: MediaExtractor, mimePrefix: String): Int? {
        for (i in 0 until extractor.trackCount) {
            val fmt = extractor.getTrackFormat(i)
            val mime = fmt.getString(MediaFormat.KEY_MIME) ?: continue
            if (mime.startsWith(mimePrefix)) return i
        }
        return null
    }

    private fun copyTrackSamples(
        extractor: MediaExtractor,
        muxer: MediaMuxer,
        outTrack: Int,
        bufferSize: Int
    ) {
        val buffer = ByteBuffer.allocate(bufferSize)
        val info = MediaCodec.BufferInfo()
        var lastPts = -1L
        while (true) {
            info.offset = 0
            info.size = extractor.readSampleData(buffer, 0)
            if (info.size < 0) break
            var pts = extractor.sampleTime
            if (pts < 0L) pts = if (lastPts < 0L) 0L else lastPts + 1L
            if (pts < lastPts) pts = lastPts + 1L
            lastPts = pts
            info.presentationTimeUs = pts
            var flags = 0
            val sampleFlags = extractor.sampleFlags
            if ((sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC) != 0) {
                flags = flags or MediaCodec.BUFFER_FLAG_KEY_FRAME
            }
            if ((sampleFlags and MediaExtractor.SAMPLE_FLAG_PARTIAL_FRAME) != 0) {
                flags = flags or MediaCodec.BUFFER_FLAG_PARTIAL_FRAME
            }
            info.flags = flags
            muxer.writeSampleData(outTrack, buffer, info)
            extractor.advance()
        }
    }

    private fun encodePcm16ToM4a(
        pcmPath: String,
        outputM4aPath: String,
        sampleRate: Int,
        bitRate: Int
    ) {
        val pcmFile = File(pcmPath)
        val pcmLen = pcmFile.length()
        if (pcmLen < 2L) throw IllegalStateException("PCM data empty.")

        val outFile = File(outputM4aPath)
        outFile.parentFile?.mkdirs()
        if (outFile.exists()) outFile.delete()

        val format = MediaFormat.createAudioFormat(
            MediaFormat.MIMETYPE_AUDIO_AAC, sampleRate, 1
        ).apply {
            setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16 * 1024)
        }

        val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        codec.start()

        val muxer = MediaMuxer(outputM4aPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var muxerTrack = -1
        var muxerStarted = false

        try {
            FileInputStream(pcmFile).use { fis ->
                val chunk = ByteArray(4096)
                val info = MediaCodec.BufferInfo()
                var totalSamples = 0L
                var inputDone = false
                var outputDone = false

                while (!outputDone) {
                    if (!inputDone) {
                        val inIdx = codec.dequeueInputBuffer(TIMEOUT_US)
                        if (inIdx >= 0) {
                            val inBuf = codec.getInputBuffer(inIdx)
                            if (inBuf != null) {
                                inBuf.clear()
                                val toRead = min(chunk.size, inBuf.remaining())
                                val read = fis.read(chunk, 0, toRead)
                                if (read < 0) {
                                    val ptsUs = (totalSamples * 1_000_000L) / sampleRate
                                    codec.queueInputBuffer(
                                        inIdx, 0, 0, ptsUs, MediaCodec.BUFFER_FLAG_END_OF_STREAM
                                    )
                                    inputDone = true
                                } else {
                                    val evenRead = read - (read % 2)
                                    inBuf.put(chunk, 0, evenRead)
                                    val ptsUs = (totalSamples * 1_000_000L) / sampleRate
                                    totalSamples += (evenRead / 2)
                                    codec.queueInputBuffer(inIdx, 0, evenRead, ptsUs, 0)
                                }
                            }
                        }
                    }

                    val outIdx = codec.dequeueOutputBuffer(info, TIMEOUT_US)
                    when {
                        outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                            if (!muxerStarted) {
                                muxerTrack = muxer.addTrack(codec.outputFormat)
                                muxer.start()
                                muxerStarted = true
                            }
                        }
                        outIdx >= 0 -> {
                            val outBuf = codec.getOutputBuffer(outIdx)
                            if (outBuf != null && info.size > 0 &&
                                (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0 &&
                                muxerStarted
                            ) {
                                outBuf.position(info.offset)
                                outBuf.limit(info.offset + info.size)
                                muxer.writeSampleData(muxerTrack, outBuf, info)
                            }
                            codec.releaseOutputBuffer(outIdx, false)
                            if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                                outputDone = true
                            }
                        }
                    }
                }
            }
            if (muxerStarted) muxer.stop()
        } finally {
            try {
                codec.stop()
                codec.release()
            } catch (_: Exception) {
            }
            try {
                muxer.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun readMonoWavPcm16(wavPath: String): Pair<Int, ShortArray> {
        RandomAccessFile(wavPath, "r").use { raf ->
            val header = ByteArray(12)
            raf.readFully(header)
            var sampleRate = 24000
            var channels = 1
            var dataOffset = -1L
            var dataSize = 0
            while (raf.filePointer + 8 <= raf.length()) {
                val idBytes = ByteArray(4)
                raf.readFully(idBytes)
                val id = String(idBytes, Charsets.US_ASCII)
                val sizeBuf = ByteArray(4)
                raf.readFully(sizeBuf)
                val chunkSize = ByteBuffer.wrap(sizeBuf).order(ByteOrder.LITTLE_ENDIAN).int
                if (id == "fmt " && chunkSize >= 16) {
                    val fmt = ByteArray(chunkSize)
                    raf.readFully(fmt)
                    val bb = ByteBuffer.wrap(fmt).order(ByteOrder.LITTLE_ENDIAN)
                    bb.short // audioFormat
                    channels = max(1, bb.short.toInt())
                    sampleRate = max(8000, bb.int)
                } else if (id == "data") {
                    dataOffset = raf.filePointer
                    dataSize = chunkSize
                    break
                } else {
                    raf.seek(raf.filePointer + max(0, chunkSize))
                }
            }
            if (dataOffset < 0 || dataSize <= 0) {
                throw IllegalStateException("Invalid WAV file (missing data chunk).")
            }
            raf.seek(dataOffset)
            val safeSize = min(dataSize.toLong(), raf.length() - dataOffset).toInt()
            val pcmBytes = ByteArray(safeSize)
            raf.readFully(pcmBytes)
            val mono = downmixToMono(pcmBytes, channels)
            return Pair(sampleRate, mono)
        }
    }

    private fun readRawPcm16(pcmPath: String): ShortArray {
        val bytes = File(pcmPath).readBytes()
        val count = bytes.size / 2
        val out = ShortArray(count)
        ByteBuffer.wrap(bytes, 0, count * 2).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer().get(out)
        return out
    }

    private fun downmixToMono(pcmBytes: ByteArray, channels: Int): ShortArray {
        val totalShorts = pcmBytes.size / 2
        val sb = ByteBuffer.wrap(pcmBytes, 0, totalShorts * 2)
            .order(ByteOrder.LITTLE_ENDIAN)
            .asShortBuffer()
        if (channels <= 1) {
            val out = ShortArray(totalShorts)
            sb.get(out)
            return out
        }
        val frames = totalShorts / channels
        val out = ShortArray(frames)
        for (f in 0 until frames) {
            var acc = 0
            for (c in 0 until channels) {
                acc += sb.get(f * channels + c).toInt()
            }
            out[f] = (acc / channels).coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return out
    }

    private fun resampleLinear(input: ShortArray, fromRate: Int, toRate: Int): ShortArray {
        if (fromRate == toRate || input.isEmpty()) return input
        val ratio = fromRate.toDouble() / toRate.toDouble()
        val outLen = max(1, (input.size / ratio).roundToInt())
        val out = ShortArray(outLen)
        for (i in 0 until outLen) {
            val srcPos = i * ratio
            val idx0 = srcPos.toInt().coerceIn(0, input.size - 1)
            val idx1 = min(idx0 + 1, input.size - 1)
            val frac = srcPos - idx0
            val v = input[idx0] * (1.0 - frac) + input[idx1] * frac
            out[i] = v.roundToInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return out
    }
}
