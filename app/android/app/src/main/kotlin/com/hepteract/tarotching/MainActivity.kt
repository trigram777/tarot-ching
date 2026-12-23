package com.hepteract.tarotching

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import kotlin.concurrent.thread

// What the app asks of Android: its private folder, for the journal and the settings, and the
// system's file picker, for the journal's export and import. Done here rather than with plugins,
// so the build has no plugin and no native code of its own, and comes out the same wherever it is
// made. The picker needs no permission: the user gives the app the one file.
class MainActivity : FlutterActivity() {
    // The call waiting on the picker, and what it is to write or the most it may read.
    private var pending: MethodChannel.Result? = null
    private var toSave: ByteArray? = null
    private var max = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "tarot_ching/folder").setMethodCallHandler { call, result ->
            if (call.method == "filesDir") result.success(filesDir.path) else result.notImplemented()
        }
        MethodChannel(messenger, "tarot_ching/files").setMethodCallHandler { call, result ->
            when (call.method) {
                "save" -> {
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .setType("application/json")
                        .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                    if (pick(intent, SAVE, result)) toSave = call.argument<ByteArray>("bytes")
                }
                "open" -> {
                    // Any type: a .json file is often listed as text or as plain bytes.
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                    if (pick(intent, OPEN, result)) max = call.argument<Int>("max")!!
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun pick(intent: Intent, code: Int, result: MethodChannel.Result): Boolean {
        if (pending != null) {
            result.error("busy", "the file picker is already open", null)
            return false
        }
        try {
            @Suppress("DEPRECATION") // its replacement needs AndroidX's activity
            startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), code)
        } catch (e: RuntimeException) { // a device with no file picker
            result.error("no_picker", e.message, null)
            return false
        }
        pending = result
        return true
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE && requestCode != OPEN) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending ?: return
        val bytes = toSave
        pending = null
        toSave = null
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) { // the user went back
            result.success(if (requestCode == SAVE) false else null)
            return
        }
        // Off the main thread: the file may be in a cloud folder.
        thread {
            try {
                val answer: Any = if (requestCode == SAVE) write(uri, bytes!!) else read(uri, max)
                runOnUiThread { result.success(answer) }
            } catch (e: Exception) {
                runOnUiThread { result.error("file", e.message, null) }
            }
        }
    }

    // "wt": a file written over is cut to the new length.
    private fun write(uri: Uri, bytes: ByteArray): Boolean {
        val out = contentResolver.openOutputStream(uri, "wt") ?: throw IOException("no stream")
        out.use { it.write(bytes) }
        return true
    }

    private fun read(uri: Uri, max: Int): ByteArray {
        val stream = contentResolver.openInputStream(uri) ?: throw IOException("no stream")
        stream.use {
            val out = ByteArrayOutputStream()
            val buffer = ByteArray(65536)
            while (true) {
                val n = it.read(buffer)
                if (n < 0) return out.toByteArray()
                if (out.size() + n > max) throw IOException("too large")
                out.write(buffer, 0, n)
            }
        }
    }

    private companion object {
        const val SAVE = 1
        const val OPEN = 2
    }
}
