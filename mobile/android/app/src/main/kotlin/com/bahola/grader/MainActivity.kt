package com.bahola.grader

import android.graphics.BitmapFactory
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "bahola_app/native_vision"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "estimateDocumentQuality" -> {
                    val path = call.argument<String>("path")
                    if (path == null || !File(path).exists()) {
                        result.error("missing_file", "Image file not found", null)
                    } else {
                        result.success(estimateDocumentQuality(path))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun estimateDocumentQuality(path: String): Map<String, Any> {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, options)
        val pixels = options.outWidth * options.outHeight
        val ready = pixels >= 1_200_000
        return mapOf(
            "ready" to ready,
            "width" to options.outWidth,
            "height" to options.outHeight,
            "message" to if (ready) "sharp" else "move closer"
        )
    }
}
