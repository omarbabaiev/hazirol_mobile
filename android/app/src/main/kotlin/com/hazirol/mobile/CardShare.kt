package com.hazirol.mobile

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.provider.Telephony
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

class CardShare(private val activity: Activity, messenger: BinaryMessenger) {
    companion object { const val SAVE_REQUEST = 31842 }

    private var pending: Pair<ByteArray, MethodChannel.Result>? = null

    init {
        MethodChannel(messenger, "izi/share").setMethodCallHandler { call, result ->
            val png = call.argument<ByteArray>("png")
            if (png == null) {
                result.error("png", null, null)
            } else if (call.method == "save") {
                if (pending != null) {
                    result.error("busy", null, null)
                    return@setMethodCallHandler
                }
                pending = png to result
                try {
                    activity.startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "image/png"
                        putExtra(Intent.EXTRA_TITLE, "izi.png")
                    }, SAVE_REQUEST)
                } catch (e: Exception) {
                    pending = null
                    result.error("save", e.message, null)
                }
            } else {
                val storyAppId = if (call.method == "instagram") {
                    val id = call.argument<String>("metaAppId").orEmpty()
                    if (!id.matches(Regex("[0-9]+"))) {
                        result.success("fallback")
                        return@setMethodCallHandler
                    }
                    id
                } else null
                val target = when (call.method) {
                    "messages" -> Telephony.Sms.getDefaultSmsPackage(activity)
                    "whatsapp" -> "com.whatsapp"
                    "instagram" -> "com.instagram.android"
                    "facebook" -> "com.facebook.katana"
                    else -> null
                }
                if (target == null) result.success("fallback")
                else send(target, png, call.argument<String>("text").orEmpty(), storyAppId, result)
            }
        }
    }

    fun finishSave(uri: Uri?) {
        val (png, result) = pending ?: return
        pending = null
        if (uri == null) {
            result.success("cancelled")
            return
        }
        Thread {
            try {
                checkNotNull(activity.contentResolver.openOutputStream(uri)).use { it.write(png) }
                result.success("saved")
            } catch (e: Exception) {
                result.error("save", e.message, null)
            }
        }.start()
    }

    private fun send(target: String, png: ByteArray, text: String, storyAppId: String?, result: MethodChannel.Result) {
        Thread {
            try {
                val dir = File(activity.cacheDir, "izi-cards").apply { mkdirs() }
                dir.listFiles()?.filter { System.currentTimeMillis() - it.lastModified() > 86400000 }
                    ?.forEach { it.delete() }
                val file = File.createTempFile("izi-", ".png", dir).apply { writeBytes(png) }
                val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.cards", file)
                val intent = Intent().apply {
                    setPackage(target)
                    if (storyAppId != null) {
                        action = "com.instagram.share.ADD_TO_STORY"
                        setDataAndType(uri, "image/png")
                        putExtra("source_application", storyAppId)
                    } else {
                        action = Intent.ACTION_SEND
                        type = "image/png"
                        putExtra(Intent.EXTRA_TEXT, text)
                        putExtra(Intent.EXTRA_STREAM, uri)
                    }
                    clipData = ClipData.newRawUri("İzi", uri)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                activity.runOnUiThread {
                    try {
                        activity.startActivity(intent)
                        result.success("opened")
                    } catch (_: Exception) {
                        result.success("fallback")
                    }
                }
            } catch (_: Exception) {
                result.success("fallback")
            }
        }.start()
    }
}
