package com.capedit.capedit_pro

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val channelName = "com.capedit.capedit_pro/media"
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getVideoDurationMs" -> {
                        val path = call.argument<String>("videoPath") ?: ""
                        runAsync(result) { MediaProcessor.getVideoDurationMs(path) }
                    }
                    "extractAudioToM4a" -> {
                        val videoPath = call.argument<String>("videoPath") ?: ""
                        val outputPath = call.argument<String>("outputPath") ?: ""
                        runAsync(result) {
                            MediaProcessor.extractAudioToM4a(videoPath, outputPath)
                        }
                    }
                    "decodeAudioToPcm16" -> {
                        val inputPath = call.argument<String>("inputPath") ?: ""
                        val outputPcmPath = call.argument<String>("outputPcmPath") ?: ""
                        val sampleRate = call.argument<Int>("sampleRate") ?: 24000
                        runAsync(result) {
                            MediaProcessor.decodeAudioToPcm16(inputPath, outputPcmPath, sampleRate)
                        }
                    }
                    "muxWavIntoVideo" -> {
                        val videoPath = call.argument<String>("videoPath") ?: ""
                        val dubWavPath = call.argument<String>("dubWavPath") ?: ""
                        val outputPath = call.argument<String>("outputPath") ?: ""
                        val originalVolume = call.argument<Double>("originalVolume") ?: 0.0
                        val voiceVolume = call.argument<Double>("voiceVolume") ?: 1.0
                        runAsync(result) {
                            MediaProcessor.muxWavIntoVideo(
                                videoPath, dubWavPath, outputPath, originalVolume, voiceVolume
                            )
                        }
                    }
                    "saveVideoToGallery" -> {
                        val filePath = call.argument<String>("filePath") ?: ""
                        val displayName = call.argument<String>("displayName") ?: "dubbed_video.mp4"
                        runAsync(result) {
                            MediaProcessor.saveVideoToGallery(applicationContext, filePath, displayName)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun runAsync(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("MEDIA_ERROR", e.message ?: e.javaClass.simpleName, null)
                }
            }
        }
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }
}
