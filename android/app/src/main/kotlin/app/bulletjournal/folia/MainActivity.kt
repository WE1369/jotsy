package app.bulletjournal.folia

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private companion object {
        const val PICK_BACKUP = 8211
        const val CREATE_BACKUP = 8212
        const val MAX_BYTES = 25 * 1024 * 1024
    }

    private class SizeLimitExceeded : IOException()
    private data class Request(
        val code: Int,
        val result: MethodChannel.Result,
        val text: String?
    )

    private var channel: MethodChannel? = null
    private var pending: Request? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "folia/files").apply {
            setMethodCallHandler(::handleFileCall)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        pending = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun handleFileCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "directory") {
            result.success(filesDir.absolutePath)
            return
        }
        if (call.method != "save" && call.method != "open") {
            result.notImplemented()
            return
        }
        if (pending != null) {
            result.error("busy", "A document request is already open.", null)
            return
        }

        val save = call.method == "save"
        val text = if (save) call.argument<String>("text") else null
        if (save && text == null) {
            result.error("invalid", "Missing document text.", null)
            return
        }
        val intent = if (save) {
            Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                type = "application/json"
                putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "journal.json")
            }
        } else {
            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                // Some local/cloud providers describe JSON as plain text or binary.
                type = "*/*"
                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf(
                    "application/json", "text/plain", "application/octet-stream"
                ))
            }
        }
        intent.addCategory(Intent.CATEGORY_OPENABLE)
        val request = Request(if (save) CREATE_BACKUP else PICK_BACKUP, result, text)
        pending = request
        try {
            startActivityForResult(intent, request.code)
        } catch (_: Exception) {
            pending = null
            result.error("picker", "Cannot open the Android document picker.", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val request = pending
        if (request == null || request.code != requestCode) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        if (resultCode != Activity.RESULT_OK) {
            pending = null
            request.result.success(if (requestCode == CREATE_BACKUP) false else null)
            return
        }
        val uri = data?.data
        if (uri == null || uri.scheme != "content") {
            pending = null
            request.result.error("document", "No document selected.", null)
            return
        }

        // Providers can be remote. Only the callback, not the I/O, runs on the UI thread.
        thread(name = "journal-document") {
            val outcome = runCatching { transfer(uri, request.text) }
            runOnUiThread {
                if (pending !== request) return@runOnUiThread
                pending = null
                val error = outcome.exceptionOrNull()
                when (error) {
                    null -> request.result.success(outcome.getOrNull())
                    is SizeLimitExceeded ->
                        request.result.error("too_large", "Backup exceeds 25 MiB.", null)
                    else -> request.result.error("io", "Could not transfer the document.", null)
                }
            }
        }
    }

    private fun transfer(uri: Uri, text: String?): Any {
        if (text != null) {
            val data = text.toByteArray(Charsets.UTF_8)
            if (data.size > MAX_BYTES) throw SizeLimitExceeded()
            val output = contentResolver.openOutputStream(uri, "wt") ?: throw IOException()
            output.use { it.write(data) }
            return true
        }
        // Do not trust display size metadata from document providers.
        val input = contentResolver.openInputStream(uri) ?: throw IOException()
        val bytes = ByteArrayOutputStream()
        input.use {
            val buffer = ByteArray(16384)
            while (true) {
                val count = it.read(buffer)
                if (count < 0) break
                if (bytes.size() + count > MAX_BYTES) throw SizeLimitExceeded()
                bytes.write(buffer, 0, count)
            }
        }
        return bytes.toByteArray().decodeToString(throwOnInvalidSequence = true)
    }
}
