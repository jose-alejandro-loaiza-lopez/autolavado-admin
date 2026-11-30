package com.josefo.autolavado_admin

import android.content.ActivityNotFoundException
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val shareChannel = "com.josefo.autolavado_admin/share"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            shareChannel,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareImageToWhatsApp" -> shareImageToWhatsApp(call, result)
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Abre el chat de WhatsApp (o WhatsApp Business) del número indicado con la
     * imagen adjunta. El usuario solo debe confirmar el envío.
     */
    private fun shareImageToWhatsApp(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        val phone = call.argument<String>("phone")
        val business = call.argument<Boolean>("business") ?: false

        val targetPackage = if (business) "com.whatsapp.w4b" else "com.whatsapp"
        if (path.isNullOrBlank() || !File(path).exists() || !isPackageInstalled(targetPackage)) {
            result.success(false)
            return
        }

        try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                File(path),
            )
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "image/png"
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                setPackage(targetPackage)
                val digits = phone.orEmpty().filter { it.isDigit() }
                if (digits.isNotEmpty()) {
                    putExtra("jid", "$digits@s.whatsapp.net")
                }
            }
            startActivity(intent)
            result.success(true)
        } catch (_: ActivityNotFoundException) {
            result.success(false)
        } catch (error: Exception) {
            result.error("share_failed", error.message, null)
        }
    }

    private fun isPackageInstalled(name: String): Boolean {
        return try {
            packageManager.getPackageInfo(name, 0)
            true
        } catch (_: Exception) {
            false
        }
    }
}
