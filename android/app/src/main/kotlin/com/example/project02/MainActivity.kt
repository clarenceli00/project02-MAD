package com.example.project02

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Bitmap
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var pendingPhotoResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "beast_mode/photos")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "choosePhoto" -> openPhotoSource(
                        Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                        },
                        GALLERY_REQUEST,
                        result,
                    )
                    "takePhoto" -> openPhotoSource(
                        Intent(MediaStore.ACTION_IMAGE_CAPTURE),
                        CAMERA_REQUEST,
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun openPhotoSource(intent: Intent, requestCode: Int, result: MethodChannel.Result) {
        if (pendingPhotoResult != null) {
            result.error("photo_busy", "A photo picker is already open.", null)
            return
        }

        pendingPhotoResult = result
        try {
            startActivityForResult(intent, requestCode)
        } catch (_: ActivityNotFoundException) {
            pendingPhotoResult = null
            result.error("photo_unavailable", "This device has no app for that photo source.", null)
        } catch (_: SecurityException) {
            pendingPhotoResult = null
            result.error("photo_access", "The photo source could not be opened.", null)
        }
    }

    @Deprecated("Called by FlutterActivity for legacy activity results")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != GALLERY_REQUEST && requestCode != CAMERA_REQUEST) return

        val result = pendingPhotoResult ?: return
        pendingPhotoResult = null
        if (resultCode != Activity.RESULT_OK) {
            result.success(null)
            return
        }

        thread {
            try {
                val bytes = if (requestCode == CAMERA_REQUEST) {
                    readCameraPhoto(data)
                } else {
                    readGalleryPhoto(data)
                }
                runOnUiThread { result.success(bytes) }
            } catch (_: ImageTooLarge) {
                runOnUiThread { result.error("photo_size", "Choose an image under 10 MB.", null) }
            } catch (_: IOException) {
                runOnUiThread { result.error("photo_read", "Couldn’t read that photo.", null) }
            } catch (_: SecurityException) {
                runOnUiThread { result.error("photo_access", "The selected photo couldn’t be accessed.", null) }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun readCameraPhoto(data: Intent?): ByteArray {
        val thumbnail = data?.getParcelableExtra<Bitmap>("data")
            ?: throw IOException("Camera returned no image")
        return ByteArrayOutputStream().use { output ->
            if (!thumbnail.compress(Bitmap.CompressFormat.JPEG, 90, output)) {
                throw IOException("Could not encode camera image")
            }
            output.toByteArray()
        }
    }

    private fun readGalleryPhoto(data: Intent?): ByteArray {
        val uri = data?.data ?: throw IOException("Picker returned no image")
        val input = contentResolver.openInputStream(uri)
            ?: throw IOException("Could not open image")
        return input.use {
            val output = ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (true) {
                val count = it.read(buffer)
                if (count < 0) break
                if (output.size() + count > MAX_PHOTO_BYTES) throw ImageTooLarge()
                output.write(buffer, 0, count)
            }
            output.toByteArray()
        }
    }

    private class ImageTooLarge : IOException()

    private companion object {
        const val GALLERY_REQUEST = 2030
        const val CAMERA_REQUEST = 2031
        const val MAX_PHOTO_BYTES = 10 * 1024 * 1024
    }
}
