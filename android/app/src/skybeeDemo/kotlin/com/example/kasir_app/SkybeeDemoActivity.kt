package com.example.kasir_app

import android.content.pm.ApplicationInfo
import android.content.res.AssetManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

/** Included only in the explicitly requested standalone debug demo package. */
class SkybeeDemoActivity : MainActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kasir_app/skybee_demo")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "identity" -> result.success(
                        mapOf(
                            "package" to packageName,
                            "debuggable" to (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0),
                        ),
                    )
                    "stageBundledTransfer" -> stageBundledTransfer(result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Copies the encrypted asset to private staging without buffering the archive in memory. */
    private fun stageBundledTransfer(result: MethodChannel.Result) {
        Thread({
            var staged: File? = null
            try {
                assets.open("skybee-transfer/snapshot.kasirbackup", AssetManager.ACCESS_STREAMING).use { input ->
                    val file = File.createTempFile("skybee-transfer-", ".kasirbackup", cacheDir)
                    staged = file
                    file.outputStream().use { output ->
                        input.copyTo(output, bufferSize = 64 * 1024)
                        output.fd.sync()
                    }
                    runOnUiThread { result.success(file.absolutePath) }
                }
            } catch (_: IOException) {
                staged?.delete()
                runOnUiThread { result.error("archive_unavailable", null, null) }
            }
        }, "skybee-transfer-archive").start()
    }
}
