package com.luma.gallery

import android.app.Activity
import android.app.ActivityManager
import android.app.PictureInPictureParams
import android.app.WallpaperManager
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.StatFs
import android.provider.MediaStore
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.util.Rational
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import kotlin.math.roundToInt

/**
 * Platform integration that Flutter plugins cannot cover:
 * device profile, Keystore-backed vault key wrapping, MediaStore exports,
 * wallpaper, open-with, picture-in-picture and video frame capture.
 * No third-party analytics or network code lives here.
 */
class MainActivity : FlutterActivity() {
    private val platformChannel = "com.luma.gallery/platform"
    private val vaultChannel = "com.luma.gallery/vault"
    private val keyAlias = "luma_vault_master_v1"

    private var pendingReplaceResult: MethodChannel.Result? = null
    private var pendingReplaceUri: String? = null
    private var pendingReplaceBytes: ByteArray? = null
    private var pendingReplaceMime: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, platformChannel).setMethodCallHandler { call, result ->
            try {
                handlePlatform(call, result)
            } catch (error: Throwable) {
                result.error("PLATFORM_ERROR", error.message ?: error.javaClass.simpleName, null)
            }
        }

        MethodChannel(messenger, vaultChannel).setMethodCallHandler { call, result ->
            try {
                handleVault(call, result)
            } catch (error: Throwable) {
                result.error("VAULT_KEY_ERROR", error.message ?: error.javaClass.simpleName, null)
            }
        }
    }

    private fun handlePlatform(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getDeviceProfile" -> {
                val activityManager = getSystemService(ACTIVITY_SERVICE) as ActivityManager
                val memory = ActivityManager.MemoryInfo()
                activityManager.getMemoryInfo(memory)
                result.success(
                    mapOf(
                        "sdkInt" to Build.VERSION.SDK_INT,
                        "totalRamMb" to (memory.totalMem / (1024 * 1024)).toInt(),
                        "isLowRamDevice" to activityManager.isLowRamDevice,
                        "model" to Build.MODEL,
                        "manufacturer" to Build.MANUFACTURER
                    )
                )
            }
            "setSecureScreen" -> {
                val secure = call.argument<Boolean>("enabled") ?: false
                runOnUiThread {
                    if (secure) {
                        window.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    }
                }
                result.success(true)
            }
            "setWallpaperFromPath" -> {
                val path = call.argument<String>("path")
                    ?: return result.error("ARG", "path is required", null)
                val manager = WallpaperManager.getInstance(applicationContext)
                File(path).inputStream().use { stream ->
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        manager.setStream(stream, null, true, WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK)
                    } else {
                        manager.setStream(stream)
                    }
                }
                result.success(true)
            }
            "openWith" -> {
                val path = call.argument<String>("path")
                    ?: return result.error("ARG", "path is required", null)
                val mime = call.argument<String>("mime") ?: "*/*"
                val file = File(path)
                if (!file.exists()) return result.error("MISSING", "File not available", null)
                val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
                val intent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, mime)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                val chooser = Intent.createChooser(intent, "Open with")
                startActivity(chooser)
                result.success(true)
            }
            "openAppSettings" -> {
                val intent = Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", packageName, null)
                )
                startActivity(intent)
                result.success(true)
            }
            "saveToMedia" -> {
                val bytes = call.argument<ByteArray>("bytes")
                    ?: return result.error("ARG", "bytes is required", null)
                val name = call.argument<String>("name") ?: "Luma_${System.currentTimeMillis()}"
                val mime = call.argument<String>("mime") ?: "image/jpeg"
                val isVideo = call.argument<Boolean>("isVideo") ?: false
                val uri = saveToMedia(bytes, name, mime, isVideo)
                result.success(uri)
            }
            "replaceMedia" -> {
                val uri = call.argument<String>("uri")
                    ?: return result.error("ARG", "uri is required", null)
                val bytes = call.argument<ByteArray>("bytes")
                    ?: return result.error("ARG", "bytes is required", null)
                val mime = call.argument<String>("mime") ?: "image/jpeg"
                val isVideo = call.argument<Boolean>("isVideo") ?: false
                replaceMedia(uri, isVideo, bytes, mime, result)
            }
            "setScreenBrightness" -> {
                val value = (call.argument<Number>("value")?.toFloat() ?: 0.5f).coerceIn(0.01f, 1f)
                runOnUiThread {
                    window.attributes = window.attributes.apply { screenBrightness = value }
                }
                result.success(true)
            }
            "setVolume" -> {
                val value = (call.argument<Number>("value")?.toFloat() ?: 0.5f).coerceIn(0f, 1f)
                val audio = getSystemService(AUDIO_SERVICE) as AudioManager
                val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                audio.setStreamVolume(AudioManager.STREAM_MUSIC, (value * max).roundToInt(), 0)
                result.success(true)
            }
            "enterPip" -> {
                val width = (call.argument<Int>("width") ?: 16).coerceAtLeast(1)
                val height = (call.argument<Int>("height") ?: 9).coerceAtLeast(1)
                val supported = packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                if (!supported || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                    result.success(false)
                } else {
                    val params = PictureInPictureParams.Builder()
                        .setAspectRatio(Rational(width, height))
                        .build()
                    result.success(enterPictureInPictureMode(params))
                }
            }
            "isPipSupported" -> {
                val supported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                result.success(supported)
            }
            "captureVideoFrame" -> {
                val path = call.argument<String>("path")
                    ?: return result.error("ARG", "path is required", null)
                val timeMs = call.argument<Number>("timeMs")?.toLong() ?: 0L
                val frame = captureVideoFrame(path, timeMs)
                result.success(frame)
            }
            "getStorageBreakdown" -> result.success(storageBreakdown())
            else -> result.notImplemented()
        }
    }

    private fun handleVault(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "wrapKey" -> {
                val raw = Base64.decode(call.argument<String>("key") ?: "", Base64.NO_WRAP)
                val wrapped = wrapWithKeystore(raw)
                result.success(Base64.encodeToString(wrapped, Base64.NO_WRAP))
            }
            "unwrapKey" -> {
                val raw = Base64.decode(call.argument<String>("wrapped") ?: "", Base64.NO_WRAP)
                val key = unwrapWithKeystore(raw)
                result.success(Base64.encodeToString(key, Base64.NO_WRAP))
            }
            "keyExists" -> {
                val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                result.success(store.containsAlias(keyAlias))
            }
            "deleteKey" -> {
                val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                if (store.containsAlias(keyAlias)) store.deleteEntry(keyAlias)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun keystoreKey(create: Boolean): SecretKey? {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getEntry(keyAlias, null) as? KeyStore.SecretKeyEntry)?.let { return it.secretKey }
        if (!create) return null
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec = KeyGenParameterSpec.Builder(
            keyAlias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setRandomizedEncryptionRequired(true)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    private fun wrapWithKeystore(plain: ByteArray): ByteArray {
        val key = keystoreKey(true)!!
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key)
        val iv = cipher.iv
        val ciphertext = cipher.doFinal(plain)
        return byteArrayOf(1, iv.size.toByte()) + iv + ciphertext
    }

    private fun unwrapWithKeystore(wrapped: ByteArray): ByteArray {
        if (wrapped.size < 4 || wrapped[0].toInt() != 1) throw IllegalStateException("Unsupported wrapped key format")
        val ivLength = wrapped[1].toInt() and 0xFF
        if (wrapped.size <= 2 + ivLength) throw IllegalStateException("Truncated wrapped key")
        val iv = wrapped.copyOfRange(2, 2 + ivLength)
        val ciphertext = wrapped.copyOfRange(2 + ivLength, wrapped.size)
        val key = keystoreKey(false) ?: throw IllegalStateException("Vault keystore key is missing")
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key, javax.crypto.spec.GCMParameterSpec(128, iv))
        return cipher.doFinal(ciphertext)
    }

    private fun saveToMedia(bytes: ByteArray, name: String, mime: String, isVideo: Boolean): String {
        val resolver = contentResolver
        val collection = if (isVideo) {
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, name)
            put(MediaStore.MediaColumns.MIME_TYPE, mime)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val relative = if (isVideo) {
                    Environment.DIRECTORY_MOVIES + "/Luma Gallery"
                } else {
                    Environment.DIRECTORY_PICTURES + "/Luma Gallery"
                }
                put(MediaStore.MediaColumns.RELATIVE_PATH, relative)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
        }
        val uri = resolver.insert(collection, values)
            ?: throw IllegalStateException("MediaStore refused the new item")
        try {
            resolver.openOutputStream(uri)?.use { output ->
                output.write(bytes)
                output.flush()
            } ?: throw IllegalStateException("Could not open output stream")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val done = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(uri, done, null, null)
            }
        } catch (error: Throwable) {
            resolver.delete(uri, null, null)
            throw error
        }
        return uri.toString()
    }

    private fun replaceMedia(uriString: String, isVideo: Boolean, bytes: ByteArray, mime: String, result: MethodChannel.Result) {
        // photo_manager exposes the MediaStore _id; build the matching content URI.
        val uri: Uri = if (uriString.startsWith("content://")) {
            Uri.parse(uriString)
        } else {
            val collection = if (isVideo) {
                MediaStore.Video.Media.EXTERNAL_CONTENT_URI
            } else {
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI
            }
            collection.buildUpon().appendPath(uriString).build()
        }
        val uriText = uri.toString()
        try {
            contentResolver.openOutputStream(uri, "wt")?.use { output ->
                output.write(bytes)
                output.flush()
            } ?: throw IllegalStateException("Could not open MediaStore item for writing")
            result.success(true)
        } catch (security: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                if (pendingReplaceResult != null) {
                    result.error("BUSY", "Another write confirmation is already open", null)
                    return
                }
                pendingReplaceResult = result
                pendingReplaceUri = uriText
                pendingReplaceBytes = bytes
                pendingReplaceMime = mime
                val sender = MediaStore.createWriteRequest(contentResolver, listOf(uri)).intentSender
                startIntentSenderForResult(sender, REQUEST_WRITE_MEDIA, null, 0, 0, 0)
            } else {
                result.error("CONSENT_REQUIRED", "Android requires write consent for this item", null)
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_WRITE_MEDIA) return
        val callback = pendingReplaceResult ?: return
        val uri = pendingReplaceUri
        val bytes = pendingReplaceBytes
        pendingReplaceResult = null
        pendingReplaceUri = null
        pendingReplaceBytes = null
        if (resultCode == Activity.RESULT_OK && uri != null && bytes != null) {
            try {
                contentResolver.openOutputStream(Uri.parse(uri), "wt")?.use { output ->
                    output.write(bytes)
                    output.flush()
                } ?: throw IllegalStateException("Could not open MediaStore item for writing")
                callback.success(true)
            } catch (error: Throwable) {
                callback.error("REPLACE_FAILED", error.message ?: "Write failed", null)
            }
        } else {
            callback.error("CONSENT_DENIED", "Write permission was not granted", null)
        }
    }

    private fun captureVideoFrame(path: String, timeMs: Long): String? {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            val frame: Bitmap = retriever.getFrameAtTime(
                timeMs * 1000L,
                MediaMetadataRetriever.OPTION_CLOSEST
            ) ?: return null
            val directory = File(cacheDir, "luma_frames").apply { mkdirs() }
            val file = File(directory, "frame_${System.currentTimeMillis()}.jpg")
            FileOutputStream(file).use { out ->
                frame.compress(Bitmap.CompressFormat.JPEG, 94, out)
            }
            frame.recycle()
            return file.absolutePath
        } finally {
            retriever.release()
        }
    }

    private fun storageBreakdown(): Map<String, Any> {
        val stat = StatFs(Environment.getExternalStorageDirectory().absolutePath)
        var imageBytes = 0L
        var imageCount = 0L
        var videoBytes = 0L
        var videoCount = 0L
        queryMediaTotals(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            MediaStore.MediaColumns.SIZE
        ) { bytes, count ->
            imageBytes = bytes
            imageCount = count
        }
        queryMediaTotals(
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
            MediaStore.MediaColumns.SIZE
        ) { bytes, count ->
            videoBytes = bytes
            videoCount = count
        }
        return mapOf(
            "totalBytes" to stat.totalBytes,
            "freeBytes" to stat.availableBytes,
            "imageBytes" to imageBytes,
            "imageCount" to imageCount,
            "videoBytes" to videoBytes,
            "videoCount" to videoCount
        )
    }

    private fun queryMediaTotals(collection: Uri, sizeColumn: String, onResult: (Long, Long) -> Unit) {
        var bytes = 0L
        var count = 0L
        try {
            contentResolver.query(collection, arrayOf(MediaStore.MediaColumns.SIZE), null, null, null)?.use { cursor ->
                val sizeIndex = cursor.getColumnIndex(sizeColumn)
                while (cursor.moveToNext()) {
                    count++
                    if (sizeIndex >= 0) bytes += cursor.getLong(sizeIndex)
                }
            }
        } catch (_: Throwable) {
            // Media permission missing: report what we can.
        }
        onResult(bytes, count)
    }

    companion object {
        private const val REQUEST_WRITE_MEDIA = 4701
    }
}
