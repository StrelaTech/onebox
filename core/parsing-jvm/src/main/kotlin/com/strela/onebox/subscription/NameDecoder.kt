package com.strela.onebox.subscription

import java.io.ByteArrayOutputStream
import java.util.Base64

/**
 * Декодирование названий (подписки, сервера, remarks) во всех формах,
 * которые встречаются «в дикой природе»:
 *
 * - `base64:<данные>` — явный префикс (v2rayN/marzban и подобные панели);
 * - base64 без префикса, если текст похож на него и результат читаем;
 * - URL-кодирование (`%D0%9F…`), иногда двойное;
 * - иначе текст остаётся как есть.
 *
 * JVM-версия для десктопа: без android.net.Uri/android.util.Base64.
 */
object NameDecoder {

    /** Префикс, которым некоторые панели явно помечают base64-имя. */
    private const val BASE64_PREFIX = "base64:"

    /** Для base64 «без префикса» требуем минимум данных, чтобы не трогать короткие слова. */
    private const val MIN_BASE64_LENGTH = 8

    /** Последовательности %-кодирования: %D0, %20, … */
    private val PERCENT_SEQUENCE = Regex("%([0-9A-Fa-f]{2})")

    /** Тело base64 (паддинг проверяем отдельно, он допустим только в конце). */
    private val BASE64_BODY = Regex("[A-Za-z0-9+/]+")

    /** Декодирует название; null — если после трима ничего не осталось. */
    fun decode(raw: String): String? {
        val value = raw.trim().removePrefix("\uFEFF").trim()
        if (value.isEmpty()) return null
        if (value.startsWith(BASE64_PREFIX, ignoreCase = true) &&
            value.substring(BASE64_PREFIX.length).isBlank()
        ) {
            return null
        }

        var text = value
        repeat(2) {
            decodeWithPrefix(text)?.let { return it }
            text = percentDecode(text) ?: text
        }

        decodeWithPrefix(text)?.let { return it }
        decodeBase64Heuristic(text)?.let { return it }
        return text
    }

    private fun percentDecode(text: String): String? {
        if (!PERCENT_SEQUENCE.containsMatchIn(text)) return null
        return runCatching {
            val out = ByteArrayOutputStream()
            var i = 0
            while (i < text.length) {
                val ch = text[i]
                if (ch == '%' && i + 2 < text.length) {
                    val hex = text.substring(i + 1, i + 3).toIntOrNull(16)
                    if (hex != null) {
                        out.write(hex)
                        i += 3
                        continue
                    }
                }
                val bytes = ch.toString().toByteArray(Charsets.UTF_8)
                out.write(bytes)
                i++
            }
            String(out.toByteArray(), Charsets.UTF_8)
        }.getOrNull()
    }

    private fun decodeWithPrefix(text: String): String? {
        if (!text.startsWith(BASE64_PREFIX, ignoreCase = true)) return null
        val payload = text.substring(BASE64_PREFIX.length).trim()
        if (payload.isEmpty()) return null

        decodeBase64(payload)?.let { return it }

        val unquoted = percentDecode(payload)
        if (unquoted != null && unquoted != payload) {
            decodeBase64(unquoted)?.let { return it }
        }
        return unquoted ?: payload
    }

    private fun decodeBase64Heuristic(text: String): String? {
        val compact = toBase64Alphabet(text)
        if (compact.length < MIN_BASE64_LENGTH || !isBase64Shape(compact)) return null
        return decodeBase64(compact)?.takeIf { it != text }
    }

    private fun decodeBase64(text: String): String? {
        val compact = toBase64Alphabet(text)
        val padded = compact + "=".repeat((4 - compact.length % 4) % 4)
        if (padded.length % 4 != 0) return null

        val bytes = runCatching { Base64.getMimeDecoder().decode(padded) }.getOrNull()
            ?: runCatching { Base64.getDecoder().decode(padded) }.getOrNull()
            ?: return null
        if (bytes.isEmpty()) return null
        val decoded = runCatching { String(bytes, Charsets.UTF_8) }.getOrNull() ?: return null
        if (decoded.isBlank() || !isPrintable(decoded)) return null
        return decoded
    }

    private fun toBase64Alphabet(text: String): String =
        text.filterNot(Char::isWhitespace).replace('-', '+').replace('_', '/')

    private fun isBase64Shape(compact: String): Boolean {
        val body = compact.trimEnd('=')
        val padding = compact.length - body.length
        return body.isNotEmpty() && padding in 0..2 && BASE64_BODY.matches(body)
    }

    private fun isPrintable(text: String): Boolean {
        if (text.isEmpty()) return false
        val printable = text.count { ch ->
            when {
                ch == '\n' || ch == '\r' || ch == '\t' -> true
                ch == '\uFFFD' -> false
                ch.code < 32 || ch.code == 127 -> false
                else -> true
            }
        }
        return printable.toDouble() / text.length >= 0.95
    }
}
