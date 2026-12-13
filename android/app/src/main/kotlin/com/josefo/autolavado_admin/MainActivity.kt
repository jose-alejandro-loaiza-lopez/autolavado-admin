package com.josefo.autolavado_admin

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import androidx.core.content.FileProvider
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val shareChannel = "com.josefo.autolavado_admin/share"
    private val backupChannel = "com.josefo.autolavado_admin/backup"
    private val pickFolderRequest = 4711
    private var pendingFolderResult: MethodChannel.Result? = null
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()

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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            backupChannel,
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "pickFolder" -> pickFolder(result)
                    "listFiles" -> runIo(result) { listFiles(call, result) }
                    "writeFileFromPath" ->
                        runIo(result) { writeFileFromPath(call, result) }
                    "readFile" -> runIo(result) { readFile(call, result) }
                    "deleteFile" -> runIo(result) { deleteFile(call, result) }
                    else -> result.notImplemented()
                }
            } catch (error: SecurityException) {
                result.error(
                    "permission_denied",
                    "La carpeta de respaldo ya no está disponible",
                    null,
                )
            } catch (error: Exception) {
                result.error("backup_failed", error.message, null)
            }
        }
    }

    override fun onDestroy() {
        ioExecutor.shutdown()
        super.onDestroy()
    }

    /**
     * Ejecuta una operación de archivo fuera del hilo principal de Android.
     *
     * Leer, listar o escribir en una carpeta de Google Drive/OneDrive puede
     * tardar y no debe bloquear el renderizado de la aplicación.
     */
    private fun runIo(result: MethodChannel.Result, block: () -> Unit) {
        ioExecutor.execute {
            try {
                block()
            } catch (error: SecurityException) {
                postError(
                    result,
                    "permission_denied",
                    "La carpeta de respaldo ya no está disponible",
                )
            } catch (error: Exception) {
                postError(
                    result,
                    "backup_failed",
                    error.message ?: "No se pudo acceder a la carpeta de respaldo",
                )
            }
        }
    }

    private fun postSuccess(result: MethodChannel.Result, value: Any?) {
        runOnUiThread { result.success(value) }
    }

    private fun postError(
        result: MethodChannel.Result,
        code: String,
        message: String?,
    ) {
        runOnUiThread { result.error(code, message, null) }
    }

    // ---------------------------------------------------------------------
    // Compartir el recibo por WhatsApp
    // ---------------------------------------------------------------------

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

    // ---------------------------------------------------------------------
    // Respaldo automático en una carpeta del sistema (SAF)
    // ---------------------------------------------------------------------

    private fun pickFolder(result: MethodChannel.Result) {
        if (pendingFolderResult != null) {
            result.error(
                "picker_busy",
                "Ya hay un selector de carpeta abierto",
                null,
            )
            return
        }

        pendingFolderResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
        }
        startActivityForResult(intent, pickFolderRequest)
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickFolderRequest) return

        val result = pendingFolderResult
        pendingFolderResult = null
        if (result == null) return

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            result.success(null)
            return
        }

        val uri = data.data!!
        try {
            contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        } catch (_: SecurityException) {
            // Algunos proveedores no permiten permisos persistentes; se usa
            // mientras dure la sesión.
        }

        val label = DocumentFile.fromTreeUri(this, uri)?.name
        result.success(
            mapOf(
                "uri" to uri.toString(),
                "label" to (label ?: "Carpeta de respaldo"),
            ),
        )
    }

    private fun listFiles(call: MethodCall, result: MethodChannel.Result) {
        val directory = treeDirectory(call, result) ?: return
        val pattern = Regex("""^autolavado_\d{4}-\d{2}-\d{2}(?:_\d+)*\.json$""")

        val files = directory.listFiles()
            .filter { it.isFile && pattern.matches(it.name.orEmpty()) }
            .map {
                mapOf(
                    "name" to it.name,
                    "size" to it.length(),
                    "modifiedAt" to it.lastModified(),
                )
            }

        postSuccess(result, files)
    }

    private fun writeFileFromPath(call: MethodCall, result: MethodChannel.Result) {
        val directory = treeDirectory(call, result) ?: return
        val name = call.argument<String>("name")
        val path = call.argument<String>("path")

        if (name.isNullOrBlank() || path.isNullOrBlank()) {
            postError(result, "invalid_args", "Faltan datos del respaldo")
            return
        }

        val source = File(path)
        if (!source.exists()) {
            postError(result, "file_missing", "No se encontró el respaldo temporal")
            return
        }

        val tempName = "$name.tmp"
        directory.findFile(tempName)?.delete()
        val temp = directory.createFile("application/json", tempName)
            ?: run {
                postError(
                    result,
                    "write_failed",
                    "No se pudo crear el archivo temporal",
                )
                return
            }

        try {
            copyFileToUri(source, temp.uri)

            // El nombre incluye una revisión única: nunca se elimina la copia
            // anterior antes de confirmar la nueva. La retención se encarga de
            // borrar las revisiones antiguas después de un respaldo exitoso.
            if (directory.findFile(name) != null) {
                throw IllegalStateException("El archivo de respaldo ya existe")
            }

            val renamed = try {
                DocumentsContract.renameDocument(contentResolver, temp.uri, name) != null
            } catch (_: Exception) {
                false
            }

            if (!renamed) {
                temp.delete()
                val direct = directory.createFile("application/json", name)
                    ?: throw IllegalStateException("No se pudo crear el archivo final")
                try {
                    copyFileToUri(source, direct.uri)
                } catch (error: Exception) {
                    runCatching { direct.delete() }
                    throw error
                }
            }

            postSuccess(result, null)
        } catch (error: Exception) {
            runCatching { temp.delete() }
            postError(
                result,
                "write_failed",
                error.message ?: "No se pudo guardar el respaldo",
            )
        }
    }

    private fun copyFileToUri(source: File, uri: Uri) {
        source.inputStream().use { input ->
            contentResolver.openOutputStream(uri, "wt")?.use { output ->
                input.copyTo(output, bufferSize = 64 * 1024)
                output.flush()
            } ?: throw IllegalStateException("No se pudo abrir el archivo")
        }
    }

    private fun readFile(call: MethodCall, result: MethodChannel.Result) {
        val directory = treeDirectory(call, result) ?: return
        val name = call.argument<String>("name")
        if (name.isNullOrBlank()) {
            postError(result, "invalid_args", "Falta el nombre del respaldo")
            return
        }

        val file = directory.findFile(name)
        if (file == null || !file.exists()) {
            postError(result, "file_missing", "El respaldo no existe")
            return
        }

        try {
            val content = contentResolver.openInputStream(file.uri)
                ?.bufferedReader(Charsets.UTF_8)
                ?.use { it.readText() }
            if (content == null) {
                postError(result, "read_failed", "El respaldo está vacío")
                return
            }
            postSuccess(result, content)
        } catch (error: Exception) {
            postError(
                result,
                "read_failed",
                error.message ?: "No se pudo leer el respaldo",
            )
        }
    }

    private fun deleteFile(call: MethodCall, result: MethodChannel.Result) {
        val directory = treeDirectory(call, result) ?: return
        val name = call.argument<String>("name")
        if (name.isNullOrBlank()) {
            postError(result, "invalid_args", "Falta el nombre del respaldo")
            return
        }

        val file = directory.findFile(name)
        if (file != null && file.exists()) {
            file.delete()
        }
        postSuccess(result, null)
    }

    private fun treeDirectory(
        call: MethodCall,
        result: MethodChannel.Result,
    ): DocumentFile? {
        val uri = call.argument<String>("uri")?.let { Uri.parse(it) }
        if (uri == null) {
            postError(result, "invalid_uri", "Falta la carpeta de respaldo")
            return null
        }

        val directory = DocumentFile.fromTreeUri(this, uri)
        if (directory == null || !directory.exists()) {
            postError(
                result,
                "folder_missing",
                "La carpeta de respaldo no está disponible",
            )
            return null
        }
        return directory
    }
}
