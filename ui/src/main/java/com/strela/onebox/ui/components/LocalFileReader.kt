package com.strela.onebox.ui.components

import android.content.Context
import android.net.Uri
import java.io.ByteArrayOutputStream

/** Чтение текстовых файлов из выбранного документа без доступа к путям. */
object LocalFileReader {

    private const val MAX_BYTES = 8 * 1024 * 1024

    fun readText(context: Context, uri: Uri): String? = runCatching {
        context.contentResolver.openInputStream(uri)?.use { input ->
            val out = ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            var total = 0
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                total += read
                if (total > MAX_BYTES) return@use null
                out.write(buffer, 0, read)
            }
            out.toString(Charsets.UTF_8.name())
        }
    }.getOrNull()

    fun writeText(context: Context, uri: Uri, text: String): Boolean = runCatching {
        context.contentResolver.openOutputStream(uri)?.use {
            it.write(text.toByteArray(Charsets.UTF_8))
        } != null
    }.getOrDefault(false)
}
