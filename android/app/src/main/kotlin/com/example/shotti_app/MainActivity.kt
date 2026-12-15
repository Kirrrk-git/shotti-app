package com.example.shotti_app

import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

/**
 * Receives `ACTION_SEND` shares (images and text/URLs) over `shotti/share_intent`
 * and exposes recent MediaStore photo thumbnails over `shotti/device_gallery`.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var galleryChannel: MethodChannel? = null
    private var initialShare: Map<String, Any?>? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private val galleryExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        ).also { methodChannel ->
            methodChannel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialShare" -> {
                        result.success(initialShare)
                        initialShare = null
                    }
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        result.success(openExternalUrl(url))
                    }
                    else -> result.notImplemented()
                }
            }
        }

        galleryChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GALLERY_CHANNEL_NAME,
        ).also { methodChannel ->
            methodChannel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermission" -> {
                        result.success(currentGalleryPermissionStatus())
                    }
                    "requestPermission" -> {
                        val current = currentGalleryPermissionStatus()
                        if (current == "granted") {
                            result.success(current)
                        } else if (pendingPermissionResult != null) {
                            result.error(
                                "PERMISSION_IN_PROGRESS",
                                "Gallery permission request already active",
                                null,
                            )
                        } else {
                            pendingPermissionResult = result
                            requestPermissions(
                                galleryPermissionsForSdk(),
                                GALLERY_PERMISSION_REQUEST_CODE,
                            )
                        }
                    }
                    "loadRecentPhotos" -> {
                        val limit = (call.argument<Int>("limit") ?: 48).coerceIn(1, 90)
                        loadRecentPhotosAsync(limit, result)
                    }
                    "resolvePhoto" -> {
                        val uriString = call.argument<String>("uri")
                        val idString = call.argument<String>("id")
                        resolvePhotoAsync(uriString, idString, result)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        initialShare = extractShare(intent)
    }

    override fun onDestroy() {
        galleryExecutor.shutdownNow()
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == GALLERY_PERMISSION_REQUEST_CODE) {
            val callback = pendingPermissionResult
            pendingPermissionResult = null
            callback?.success(currentGalleryPermissionStatus())
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractShare(intent)?.let { payload ->
            channel?.invokeMethod("onShare", payload)
        }
    }

    private fun currentGalleryPermissionStatus(): String {
        return when {
            Build.VERSION.SDK_INT >= 34 -> {
                val full = checkSelfPermission(PERM_READ_MEDIA_IMAGES) ==
                    PackageManager.PERMISSION_GRANTED
                val limited = checkSelfPermission(PERM_READ_MEDIA_VISUAL_USER_SELECTED) ==
                    PackageManager.PERMISSION_GRANTED
                when {
                    full -> "granted"
                    limited -> "limited"
                    else -> "denied"
                }
            }
            Build.VERSION.SDK_INT >= 33 -> {
                if (checkSelfPermission(PERM_READ_MEDIA_IMAGES) ==
                    PackageManager.PERMISSION_GRANTED
                ) {
                    "granted"
                } else {
                    "denied"
                }
            }
            else -> {
                if (checkSelfPermission(PERM_READ_EXTERNAL_STORAGE) ==
                    PackageManager.PERMISSION_GRANTED
                ) {
                    "granted"
                } else {
                    "denied"
                }
            }
        }
    }

    private fun galleryPermissionsForSdk(): Array<String> {
        return when {
            Build.VERSION.SDK_INT >= 34 -> arrayOf(
                PERM_READ_MEDIA_IMAGES,
                PERM_READ_MEDIA_VISUAL_USER_SELECTED,
            )
            Build.VERSION.SDK_INT >= 33 -> arrayOf(PERM_READ_MEDIA_IMAGES)
            else -> arrayOf(PERM_READ_EXTERNAL_STORAGE)
        }
    }

    private fun loadRecentPhotosAsync(limit: Int, result: MethodChannel.Result) {
        galleryExecutor.execute {
            val photos = ArrayList<Map<String, Any?>>()
            try {
                val projection = arrayOf(
                    MediaStore.Images.Media._ID,
                    MediaStore.Images.Media.DATE_ADDED,
                )
                val sortOrder = "${MediaStore.Images.Media.DATE_ADDED} DESC"
                contentResolver.query(
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                    projection,
                    null,
                    null,
                    sortOrder,
                )?.use { cursor ->
                    val idCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
                    val dateCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATE_ADDED)
                    while (cursor.moveToNext() && photos.size < limit) {
                        val id = cursor.getLong(idCol)
                        val dateAdded = cursor.getLong(dateCol)
                        val uri = ContentUris.withAppendedId(
                            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                            id,
                        )
                        val bytes = loadThumbnailJpeg(uri, id) ?: continue
                        photos.add(
                            mapOf(
                                "id" to id.toString(),
                                "uri" to uri.toString(),
                                "thumbnail" to bytes,
                                "dateAdded" to dateAdded,
                            ),
                        )
                    }
                }
            } catch (_: Exception) {
                // Return any photos loaded so far without crashing on scoped-storage quirks.
            }
            runOnUiThread {
                result.success(photos)
            }
        }
    }

    private fun loadThumbnailJpeg(uri: Uri, mediaId: Long): ByteArray? {
        var bitmap: Bitmap? = null
        return try {
            bitmap = try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    contentResolver.loadThumbnail(uri, Size(240, 240), null)
                } else {
                    @Suppress("DEPRECATION")
                    MediaStore.Images.Thumbnails.getThumbnail(
                        contentResolver,
                        mediaId,
                        MediaStore.Images.Thumbnails.MINI_KIND,
                        null,
                    )
                }
            } catch (_: Exception) {
                null
            }
            if (bitmap == null) {
                bitmap = decodeSampledThumbnail(uri, 240)
            }
            if (bitmap == null) return null
            ByteArrayOutputStream().use { out ->
                bitmap.compress(Bitmap.CompressFormat.JPEG, 75, out)
                out.toByteArray()
            }
        } catch (_: Exception) {
            null
        } finally {
            bitmap?.recycle()
        }
    }

    private fun decodeSampledThumbnail(uri: Uri, maxDim: Int): Bitmap? {
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, bounds)
            }
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
            var sampleSize = 1
            while (bounds.outWidth / (sampleSize * 2) >= maxDim &&
                bounds.outHeight / (sampleSize * 2) >= maxDim
            ) {
                sampleSize *= 2
            }
            val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sampleSize }
            contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, decodeOpts)
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun resolvePhotoAsync(
        uriString: String?,
        idString: String?,
        result: MethodChannel.Result,
    ) {
        if (uriString.isNullOrBlank()) {
            result.success(null)
            return
        }
        galleryExecutor.execute {
            val path = try {
                val uri = Uri.parse(uriString)
                val dir = File(cacheDir, "gallery_ref").apply { mkdirs() }
                val rawId = (idString ?: uri.lastPathSegment ?: "${System.currentTimeMillis()}")
                val safeId = rawId.replace(Regex("[^A-Za-z0-9_-]"), "").ifEmpty {
                    "${System.currentTimeMillis()}"
                }
                val target = File(dir, "ref_$safeId.jpg")
                if (target.exists() && target.length() > 0L) {
                    target.absolutePath
                } else {
                    val copied = contentResolver.openInputStream(uri)?.use { input ->
                        target.outputStream().use { output ->
                            val written = input.copyTo(output)
                            if (written > MAX_IMAGE_BYTES) {
                                target.delete()
                                return@use false
                            }
                            written > 0L
                        }
                    } ?: false
                    if (copied) target.absolutePath else null
                }
            } catch (_: Exception) {
                null
            }
            runOnUiThread {
                result.success(path)
            }
        }
    }

    /** Returns a payload map for a share intent, or null for any other intent. */
    private fun extractShare(intent: Intent?): Map<String, Any?>? {
        if (intent == null || intent.action != Intent.ACTION_SEND) return null
        val mimeType = intent.type ?: return null

        val payload = HashMap<String, Any?>()
        if (mimeType.startsWith("image/")) {
            @Suppress("DEPRECATION")
            val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            copyToCache(uri, mimeType)?.let { payload["imagePaths"] = listOf(it) }
        }
        intent.getStringExtra(Intent.EXTRA_TEXT)?.let { payload["text"] = it }

        // Mark consumed so a re-delivered intent is never ingested twice.
        intent.action = Intent.ACTION_MAIN
        return if (payload.isEmpty()) null else payload
    }

    private fun copyToCache(uri: Uri?, mimeType: String): String? {
        if (uri == null || uri.scheme != "content") return null
        return try {
            val dir = File(cacheDir, "shared_in").apply { mkdirs() }
            // Never reuse the sender's file name (path traversal / collisions).
            val target = File(dir, "share_${System.currentTimeMillis()}.${extensionFor(mimeType)}")
            val copied = contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output ->
                    val written = input.copyTo(output)
                    if (written > MAX_IMAGE_BYTES) {
                        target.delete()
                        return@use false
                    }
                    true
                }
            } ?: false
            if (copied) target.absolutePath else null
        } catch (_: Exception) {
            null
        }
    }

    private fun openExternalUrl(rawUrl: String?): Boolean {
        if (rawUrl.isNullOrBlank()) return false
        val parsed = try {
            Uri.parse(rawUrl)
        } catch (_: Exception) {
            return false
        }
        val scheme = parsed.scheme?.lowercase()
        if (scheme != "http" && scheme != "https") return false
        return try {
            val viewIntent = Intent(Intent.ACTION_VIEW, parsed).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(viewIntent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun extensionFor(mimeType: String): String = when (mimeType) {
        "image/png" -> "png"
        "image/webp" -> "webp"
        "image/gif" -> "gif"
        else -> "jpg"
    }

    companion object {
        private const val CHANNEL_NAME = "shotti/share_intent"
        private const val GALLERY_CHANNEL_NAME = "shotti/device_gallery"
        private const val GALLERY_PERMISSION_REQUEST_CODE = 4207
        private const val MAX_IMAGE_BYTES = 30L * 1024 * 1024
        private const val PERM_READ_MEDIA_IMAGES = "android.permission.READ_MEDIA_IMAGES"
        private const val PERM_READ_MEDIA_VISUAL_USER_SELECTED =
            "android.permission.READ_MEDIA_VISUAL_USER_SELECTED"
        private const val PERM_READ_EXTERNAL_STORAGE =
            "android.permission.READ_EXTERNAL_STORAGE"
    }
}
