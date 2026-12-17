package com.upsider.share_media

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

class ShareMediaPlugin : FlutterPlugin, ActivityAware {
    private var apiHandler: ShareMediaApiImpl? = null
    private var activityBinding: ActivityPluginBinding? = null

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        val apiHandler = ShareMediaApiImpl()
        this.apiHandler = apiHandler
        OnMediaReceivedStreamHandler.register(flutterPluginBinding.binaryMessenger, apiHandler)
        ShareMediaHostApi.setUp(flutterPluginBinding.binaryMessenger, apiHandler)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        ShareMediaHostApi.setUp(binding.binaryMessenger, null)
        apiHandler?.dispose()
        apiHandler = null
    }

    override fun onDetachedFromActivity() {
        apiHandler?.let { handler ->
            activityBinding?.removeOnNewIntentListener(handler)
        }
        activityBinding = null
        apiHandler?.setActivity(null)
        apiHandler = null
    }

    override fun onDetachedFromActivityForConfigChanges() {
        apiHandler?.let { handler ->
            activityBinding?.removeOnNewIntentListener(handler)
        }
        activityBinding = null
        apiHandler?.setActivity(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        apiHandler?.let {
            it.setActivity(binding.activity)
            binding.addOnNewIntentListener(it)
            it.onNewIntent(binding.activity.intent)
        }
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }
}
