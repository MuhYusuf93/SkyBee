package com.example.kasir_app

import android.os.Bundle
import android.content.ClipboardManager
import android.content.Intent
import android.app.NotificationManager
import android.app.Notification
import android.app.ActivityManager
import android.bluetooth.BluetoothManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.DocumentsContract
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.util.UUID

/** Keeps only the isolated test window awake; no system setting or wake lock.
 * This source directory is excluded from ordinary APKs by the isolation flag.
 */
class IntegrationActivity : MainActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "kasir_app/fixture_lifecycle").setMethodCallHandler { call, result ->
            if (call.method == "background" && packageName == "com.example.kasir_app.integration") {
                result.success(moveTaskToBack(true))
            } else result.notImplemented()
        }
        MethodChannel(messenger, "kasir_app/fixture_anr_probe",
            StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            val pid = call.argument<Int>("pid")
            if (call.method != "mainStack") result.notImplemented()
            else if (pid == null || pid <= 0 || packageName != "com.example.kasir_app.integration") {
                result.error("probe_unavailable", "Isolated fixture PID required.", null)
            } else {
                result.success(runCatching { previousMainStack(pid) }.getOrNull())
            }
        }
        // Read-only fixture boundary: no screenshot, display configuration or
        // data access. Confirms production protectedScreen applies its OS flag.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "kasir_app/window_probe").setMethodCallHandler { call, result ->
            if (packageName != "com.example.kasir_app.integration") {
                result.error("probe_unavailable", "Isolated fixture required.", null)
            } else when (call.method) {
                "secureFlag" -> result.success(window.attributes.flags and
                    WindowManager.LayoutParams.FLAG_SECURE != 0)
                "hasFocus" -> result.success(hasWindowFocus())
                "consumeM5164ContinuousProbe" -> {
                    val key = "m5164_confirmed_continuous_probe"
                    val permitted = hasWindowFocus() && intent.getBooleanExtra(key, false)
                    if (permitted) intent.removeExtra(key)
                    result.success(permitted)
                }
                "m5164GapStage" -> result.success(intent.getStringExtra("m5164_gap_stage"))
                "consumeM5164GapPrint" -> {
                    val key = "m5164_gap_stage"
                    val stage = intent.getStringExtra(key)
                    val permitted = hasWindowFocus() && (stage == "one" || stage == "three")
                    if (permitted) intent.removeExtra(key)
                    result.success(permitted)
                }
                "privacyFixtureStage" -> result.success(
                    intent.getIntExtra("m572_e1_privacy_stage", 0).coerceIn(0, 5))
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, "kasir_app/fixture_printer_identity",
            StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            if (call.method != "readIwareIdentity") result.notImplemented()
            else if (packageName != "com.example.kasir_app.integration" ||
                !intent.getBooleanExtra("m5164_read_iware_identity", false)) {
                result.error("probe_unavailable", "Explicit printer identity fixture required.", null)
            } else {
                try {
                    result.success(readPrinterIdentity(intent.getBooleanExtra("m5164_query_iware_tspl", false)))
                } catch (_: SecurityException) {
                    result.error("printer_permission", "Bluetooth permission is unavailable.", null)
                } catch (_: Exception) {
                    result.error("printer_unreachable", "Could not read the paired printer.", null)
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "kasir_app/notification_probe").setMethodCallHandler { call, result ->
            val id = call.argument<Int>("id")
            if (call.method != "metadata") result.notImplemented()
            else if (packageName != "com.example.kasir_app.integration" || id == null ||
                id !in 1777000000..1777999999) {
                result.error("probe_unavailable", "Public fixture notification required.", null)
            } else {
                val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                val note = manager.activeNotifications.firstOrNull { it.id == id &&
                    it.packageName == packageName }?.notification
                result.success(mapOf("exists" to (note != null),
                    "privateVisibility" to (note?.visibility == Notification.VISIBILITY_PRIVATE)))
            }
        }
        // Fixture-only diagnostic: never read an Item, text, URI, or secret.
        // The probe calls this only after explicitly copying its PUBLIC value
        // through the production plugin. Ordinary builds exclude this class.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "kasir_app/clipboard_probe").setMethodCallHandler { call, result ->
            if (call.method != "describePublicClip") {
                result.notImplemented()
            } else if (packageName != "com.example.kasir_app.integration" || !hasWindowFocus()) {
                result.error("probe_inactive", "Foreground fixture required.", null)
            } else {
                val clipboard = getSystemService(CLIPBOARD_SERVICE) as ClipboardManager
                val description = clipboard.primaryClipDescription
                val owned = description?.label?.toString() == "Backup recovery code"
                result.success(mapOf(
                    "ownLabel" to owned,
                    "sensitive" to (owned && description?.extras?.getBoolean(
                        "android.content.extra.IS_SENSITIVE", false) == true),
                    "plainTextMime" to (owned && description?.hasMimeType("text/plain") == true)))
            }
        }
    }

    /** Sends only a protocol's documented identity/status inquiry to the existing Iware bond.
     * A missing response is inconclusive. No pairing, feed, print, or settings.
     */
    private fun readPrinterIdentity(tspl: Boolean): Map<String, String?> {
        val printer = getSystemService(BluetoothManager::class.java)?.adapter?.bondedDevices
            ?.singleOrNull { it.name == "RPP02N" }
            ?: error("Expected one existing printer bond")
        val protocol = UUID.fromString("00001101-0000-1000-8000-00805f9b34fb")
        printer.createRfcommSocketToServiceRecord(protocol).use { connection ->
            val handler = Handler(Looper.getMainLooper())
            val deadline = Runnable { runCatching { connection.close() } }
            handler.postDelayed(deadline, 6000)
            try {
                connection.connect()
                val input = connection.inputStream
                val output = connection.outputStream
                if (tspl) {
                    // TSPL immediate ESC ! ? status. Never flush text into a receipt.
                    output.write(byteArrayOf(0x1b, 0x21, 0x3f))
                    output.flush()
                    val until = SystemClock.elapsedRealtime() + 1500
                    while (SystemClock.elapsedRealtime() < until) {
                        if (input.available() > 0) {
                            val status = input.read()
                            return mapOf("tsplStatus" to status.takeIf { it in 0..255 }
                                ?.toString(16)?.padStart(2, '0'))
                        }
                        SystemClock.sleep(20)
                    }
                    return mapOf("tsplStatus" to null)
                }
                fun query(code: Int): String? {
                    output.write(byteArrayOf(0x1d, 0x49, code.toByte()))
                    output.flush()
                    val until = SystemClock.elapsedRealtime() + 600
                    val response = StringBuilder()
                    var started = false
                    while (SystemClock.elapsedRealtime() < until && response.length <= 32) {
                        if (input.available() == 0) {
                            SystemClock.sleep(20)
                            continue
                        }
                        val next = input.read()
                        if (!started) {
                            if (next == 0x5f) started = true
                        } else if (next == 0) {
                            return response.toString().takeIf {
                                it.matches(Regex("[A-Za-z0-9 ._/-]{1,32}"))
                            }
                        } else {
                            if (next !in 32..126) return null
                            response.append(next.toChar())
                        }
                    }
                    return null
                }
                return mapOf("firmware" to query(65), "model" to query(67))
            } finally {
                handler.removeCallbacks(deadline)
            }
        }
    }

    /** Reads only the requested, historical test package's main-thread frames. */
    private fun previousMainStack(pid: Int): List<String>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        val manager = getSystemService(ACTIVITY_SERVICE) as ActivityManager
        val exit = manager.getHistoricalProcessExitReasons(packageName, pid, 1)
            .singleOrNull { it.pid == pid && it.processName == packageName } ?: return null
        return exit.traceInputStream?.bufferedReader()?.use { reader ->
            val frames = mutableListOf<String>()
            var main = false
            for (line in reader.lineSequence().take(4000)) {
                if (line.startsWith("\"main\" ")) main = true
                else if (main && (line.isBlank() || line.startsWith("\""))) break
                else if (main && (line.trimStart().startsWith("at ") ||
                        line.trimStart().startsWith("native: "))) {
                    frames += line.trim()
                    if (frames.size == 35) break
                }
            }
            frames
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    /** The physical SAF fixture opens its synthetic file's actual folder. */
    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        if (this.intent.getBooleanExtra("m59_fixture_downloads", false) &&
            requestCode == 59305 && intent.action == Intent.ACTION_OPEN_DOCUMENT) {
            intent.putExtra(DocumentsContract.EXTRA_INITIAL_URI,
                DocumentsContract.buildDocumentUri(
                    "com.android.externalstorage.documents", "primary:Download"))
            Log.i("SkyBeeFixture", "M59 SAF requested Downloads")
        }
        super.startActivityForResult(intent, requestCode, options)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (intent.getBooleanExtra("m59_fixture_downloads", false) &&
            (requestCode == 59305 || requestCode == 59306)) {
            Log.i("SkyBeeFixture",
                "M59 SAF result request=$requestCode selected=${resultCode == RESULT_OK} content=${data?.data?.scheme == "content"}")
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        check(packageName == "com.example.kasir_app.integration")
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
}
