package com.upsider.share_media

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.PluginRegistry.NewIntentListener
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

class ShareMediaApiImpl : OnMediaReceivedStreamHandler(), NewIntentListener {
    companion object {
        private fun generateCacheFileName(): String =
            "com.upsider.share_media.${java.util.UUID.randomUUID()}.cache"
    }

    private var eventSink: PigeonEventSink<SharedMedia>? = null
    private var activity: Activity? = null
    private var reservedIntent: Intent? = null
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun setActivity(activity: Activity?) {
        this.activity = activity
    }

    fun dispose() {
        ioExecutor.shutdown()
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
        ioExecutor.execute {
            destinationDir.listFiles()?.forEach { it.delete() }
            val succeeded = try {
                contentResolver.openInputStream(uri)?.use { input ->
                    FileOutputStream(destinationFile).use { output ->
                        input.copyTo(output)
                    }
                } != null
            } catch (_: Throwable) {
                false
            }

            if (!succeeded) {
                destinationFile.delete()
                mainHandler.post {
                    this.eventSink?.error(
                        "copyError",
                        "Failed to copy shared media into cacheDir.",
                        null,
                    )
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
}
