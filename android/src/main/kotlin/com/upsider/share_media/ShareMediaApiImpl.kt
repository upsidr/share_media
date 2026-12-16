package com.upsider.share_media

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.plugin.common.PluginRegistry.NewIntentListener
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.util.concurrent.Executors

class ShareMediaApiImpl : OnMediaReceivedStreamHandler(), NewIntentListener, ShareMediaHostApi {
    companion object {
        private const val ERROR_COPY = "copyError"
        private const val ERROR_FILE_TOO_LARGE = "fileTooLarge"

        private fun generateCacheFileName(): String =
            "com.upsider.share_media.${java.util.UUID.randomUUID()}.cache"

        /** Returns null when the provider does not declare the size. */
        private fun queryDeclaredSize(contentResolver: ContentResolver, uri: Uri): Long? =
            runCatching {
                contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)
                    ?.use { cursor ->
                        val index = cursor.getColumnIndex(OpenableColumns.SIZE)
                        if (cursor.moveToFirst() && index >= 0 && !cursor.isNull(index)) {
                            cursor.getLong(index)
                        } else {
                            null
                        }
                    }
            }.getOrNull()

        /**
         * Copies this stream to [out], stopping as soon as more than [limit] bytes are read.
         *
         * The declared size can be wrong or missing, so the limit is enforced on the bytes
         * actually read. Returns false when [limit] is exceeded.
         */
        private fun InputStream.copyToWithLimit(out: OutputStream, limit: Long): Boolean {
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            var total = 0L
            while (true) {
                val read = read(buffer)
                if (read < 0) return true
                total += read
                if (total > limit) return false
                out.write(buffer, 0, read)
            }
        }
    }

    private var eventSink: PigeonEventSink<SharedMedia>? = null
    private var activity: Activity? = null
    private var reservedIntent: Intent? = null
    private var maxBytes: Long? = null
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun setActivity(activity: Activity?) {
        this.activity = activity
    }

    fun dispose() {
        ioExecutor.shutdown()
    }

    override fun setMaxBytes(maxBytes: Long?) {
        this.maxBytes = maxBytes
    }

    override fun onListen(p0: Any?, sink: PigeonEventSink<SharedMedia>) {
        eventSink = sink
        reservedIntent?.let(::onNewIntent)
    }

    override fun onCancel(p0: Any?) {
        eventSink = null
        reservedIntent = null
    }

    override fun onNewIntent(intent: Intent): Boolean {
        val eventSink = this.eventSink
        if (eventSink == null) {
            this.reservedIntent = intent
            return false
        }
        this.reservedIntent = null
        val activity = this.activity ?: return false
        if (intent.action != Intent.ACTION_SEND) {
            return false
        }
        val type = intent.type ?: return false
        if (!type.startsWith("image/") && type != "application/pdf") {
            return false
        }
        val uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
        } ?: return false
        val contentResolver = activity.contentResolver
        val cacheDir = activity.cacheDir
        val mediaType = if (type.startsWith("image/")) SharedMediaType.IMAGE else SharedMediaType.PDF
        val destinationDir = File(cacheDir, "share_media").also { it.mkdirs() }
        val destinationFile = File(destinationDir, generateCacheFileName())
        // Read on the main thread, where setMaxBytes is called.
        val maxBytes = this.maxBytes
        ioExecutor.execute {
            destinationDir.listFiles()?.forEach { it.delete() }
            val errorCode = try {
                copy(contentResolver, uri, destinationFile, maxBytes)
            } catch (_: Throwable) {
                ERROR_COPY
            }

            if (errorCode != null) {
                destinationFile.delete()
                val message = when (errorCode) {
                    ERROR_FILE_TOO_LARGE -> "Shared media exceeds the size limit."
                    else -> "Failed to copy shared media into cacheDir."
                }
                mainHandler.post {
                    this.eventSink?.error(errorCode, message, null)
                }
                return@execute
            }

            val shared = SharedMedia(destinationFile.absolutePath, mediaType)
            mainHandler.post {
                this.eventSink?.success(shared)
            }
        }
        return true
    }

    /** Returns an error code, or null when the copy succeeded. */
    private fun copy(
        contentResolver: ContentResolver,
        uri: Uri,
        destinationFile: File,
        maxBytes: Long?,
    ): String? {
        if (maxBytes != null) {
            val declaredSize = queryDeclaredSize(contentResolver, uri)
            if (declaredSize != null && declaredSize > maxBytes) {
                return ERROR_FILE_TOO_LARGE
            }
        }
        val input = contentResolver.openInputStream(uri) ?: return ERROR_COPY
        return input.use {
            FileOutputStream(destinationFile).use { output ->
                if (maxBytes == null) {
                    it.copyTo(output)
                    null
                } else if (it.copyToWithLimit(output, maxBytes)) {
                    null
                } else {
                    ERROR_FILE_TOO_LARGE
                }
            }
        }
    }
}
