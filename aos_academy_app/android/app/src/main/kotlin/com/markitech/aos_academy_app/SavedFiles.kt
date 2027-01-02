package com.markitech.aos_academy_app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

private const val PDF = "application/pdf"
private const val CHOOSE_PLACE = 2601

/**
 * Saves a receipt's PDF (AD-32) or the sample Excel file (AD-31) on the phone, and opens
 * a PDF, with no permission to ask for. From Android 10 an app may add a file to Downloads. Before that it needs a
 * permission for every file on the phone, so there the phone's own Save screen asks
 * where to put this one.
 */
class SavedFiles(private val activity: Activity) {
    /** The file waiting for the academy to choose a place, and who asked for it. */
    private var waiting: Pair<ByteArray, MethodChannel.Result>? = null

    fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "save" -> save(
                call.argument<String>("name")!!,
                call.argument<String>("mime")!!,
                call.argument<ByteArray>("bytes")!!,
                result,
            )
            "openPdf" -> result.success(open(Uri.parse(call.argument<String>("uri")!!)))
            else -> result.notImplemented()
        }
    }

    private fun save(name: String, mime: String, bytes: ByteArray, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            answer(result, inDownloads = true) { addToDownloads(name, mime, bytes) }
            return
        }
        waiting?.second?.success(null)
        waiting = Pair(bytes, result)
        val choose = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(mime)
            .putExtra(Intent.EXTRA_TITLE, name)
        try {
            activity.startActivityForResult(choose, CHOOSE_PLACE)
        } catch (e: ActivityNotFoundException) {
            waiting = null
            result.error("NOT_SAVED", e.message, null)
        }
    }

    /** True when the answer was for this class. */
    fun onPlaceChosen(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != CHOOSE_PLACE) return false
        val (bytes, result) = waiting ?: return true
        waiting = null
        val place = data?.data
        if (resultCode != Activity.RESULT_OK || place == null) {
            result.success(null) // went back without choosing
        } else {
            answer(result, inDownloads = false) { place.also { write(it, bytes) } }
        }
        return true
    }

    /** Two files with one name are both kept: Android adds a number to the second. */
    private fun addToDownloads(name: String, mime: String, bytes: ByteArray): Uri {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) throw IOException("Needs Android 10")
        val file = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, name)
            put(MediaStore.MediaColumns.MIME_TYPE, mime)
        }
        val place = activity.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, file)
            ?: throw IOException("Downloads can't be reached")
        try {
            write(place, bytes)
        } catch (e: IOException) {
            activity.contentResolver.delete(place, null, null) // no half a file
            throw e
        }
        return place
    }

    private fun write(place: Uri, bytes: ByteArray) {
        val out = activity.contentResolver.openOutputStream(place) ?: throw IOException("Can't write to $place")
        out.use { it.write(bytes) }
    }

    /** Whatever goes wrong while saving is told to the app, which tells the academy. */
    private fun answer(result: MethodChannel.Result, inDownloads: Boolean, save: () -> Uri) {
        try {
            result.success(mapOf("uri" to save().toString(), "inDownloads" to inDownloads))
        } catch (e: Exception) {
            result.error("NOT_SAVED", e.message, null)
        }
    }

    /** False when the phone has no app for a PDF, or the file can't be shown to it. */
    private fun open(file: Uri): Boolean {
        val view = Intent(Intent.ACTION_VIEW)
            .setDataAndType(file, PDF)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        return try {
            activity.startActivity(view)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }
}
