package fr.gaelic.scaleshade

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.StatFs
import android.provider.DocumentsContract
import android.system.ErrnoException
import android.system.OsConstants
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

/**
 * Saves a backup where Eric chooses (lot 18a): Android's document picker,
 * then a copy piece by piece, as the file may not fit in memory. Called by
 * lib/features/backup/backup_device.dart.
 */
class MainActivity : FlutterActivity() {
    private var source: File? = null
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "freeBytes" -> result.success(StatFs(cacheDir.path).availableBytes)
                    "save" -> chooseTarget(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun chooseTarget(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "a file is already being saved", null)
            return
        }
        source = File(call.argument<String>("path")!!)
        pending = result
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/zip")
            .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
        try {
            startActivityForResult(intent, SAVE_REQUEST)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.error("no_picker", e.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_REQUEST) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val target = if (resultCode == Activity.RESULT_OK) data?.data else null
        val result = pending
        val file = source
        if (result == null || file == null) {
            // Android restarted the app behind the picker: do not leave an
            // empty file that looks like a backup.
            if (target != null) thread { delete(target) }
            return
        }
        if (target == null) {
            pending = null
            result.success(false)
            return
        }
        thread {
            val failure = copy(file, target)
            if (failure != null) delete(target)
            runOnUiThread {
                pending = null
                if (failure == null) {
                    result.success(true)
                } else {
                    val code = if (isDiskFull(failure)) "no_space" else "write_failed"
                    result.error(code, failure.message, null)
                }
            }
        }
    }

    /** Returns what went wrong, or null. */
    private fun copy(file: File, target: Uri): Exception? = try {
        val output = contentResolver.openOutputStream(target, "w")
            ?: throw IOException("the chosen place cannot be written")
        output.use { out -> file.inputStream().use { it.copyTo(out, BUFFER) } }
        null
    } catch (e: IOException) {
        e
    } catch (e: RuntimeException) {
        // A document provider may refuse with any of these (SecurityException…).
        e
    }

    private fun delete(target: Uri) {
        try {
            DocumentsContract.deleteDocument(contentResolver, target)
        } catch (_: Exception) {
            // Not every provider can delete.
        }
    }

    private fun isDiskFull(e: Throwable): Boolean =
        generateSequence(e) { it.cause }
            .any { it is ErrnoException && it.errno == OsConstants.ENOSPC }

    private companion object {
        const val CHANNEL = "fr.gaelic.scaleshade/backup"
        const val SAVE_REQUEST = 18018
        const val BUFFER = 256 * 1024
    }
}
