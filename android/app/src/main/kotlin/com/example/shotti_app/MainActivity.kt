package com.example.shotti_app

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Receives `ACTION_SEND` shares (images and text/URLs) and hands them to Dart
 * over the `shotti/share_intent` channel. Shared images are copied into the
 * app cache first because the sender's `content://` grant is short-lived.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var initialShare: Map<String, Any?>? = null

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
        initialShare = extractShare(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractShare(intent)?.let { payload ->
            channel?.invokeMethod("onShare", payload)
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
        private const val MAX_IMAGE_BYTES = 30L * 1024 * 1024
    }
}
