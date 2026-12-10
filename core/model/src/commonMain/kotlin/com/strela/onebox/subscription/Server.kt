package com.strela.onebox.subscription

/**
 * Сервер подключения — разобранная ссылка (vless/vmess/trojan/ss/socks).
 * Серверы объединяются в подписки — [Subscription].
 */
data class Server(
    val id: String,
    val name: String,
    val protocol: Protocol,
    val address: String,
    val port: Int,
    /** UUID (vless/vmess), пароль (ss/trojan) или логин (socks) */
    val credential: String = "",
    /**
     * Доп. параметр, зависящий от протокола:
     * vless — flow, vmess — alterId, ss — метод шифрования, socks — пароль, trojan — пусто
     */
    val extra: String = "",
    /** Транспорт: tcp, ws, grpc, httpupgrade, splithttp */
    val network: String = "tcp",
    /** TLS/Reality настройки */
    val security: String = "none",
    val sni: String = "",
    val alpn: String = "",
    val fingerprint: String = "",
    val publicKey: String = "",
    val shortId: String = "",
    val spiderX: String = "",
    /** Транспортные параметры */
    val path: String = "",
    val host: String = "",
    val serviceName: String = "",
    /**
     * Hysteria2: пароль обфускации QUIC-трафика (masquerade).
     * Пусто — обфускации нет.
     */
    val obfsPassword: String = "",
    /** TLS: разрешить самоподписанные сертификаты (hy2://?insecure=1). */
    val allowInsecure: Boolean = false,
    /** Исходная ссылка — для отображения и повторного шаринга */
    val rawUrl: String = "",
    /**
     * Исходный xray-конфиг, из которого разобран сервер (для JSON-импорта).
     * Используется как есть при сборке конфига ядра: DNS, routing и прочие
     * тонкости провайдерского конфига сохраняются. Пусто у серверов из ссылок.
     */
    val json: String = "",
    /**
     * Флаг страны, вынесенный из remarks при разборе (эмодзи пары
     * региональных индикаторов). Пусто — флага в названии не было.
     */
    val flag: String = ""
) {
    enum class Protocol {
        VLESS, VMESS, TROJAN, SHADOWSOCKS, SOCKS, HYSTERIA2, FREEDOM, UNKNOWN;

        val displayName: String
            get() = when (this) {
                VLESS -> "VLESS"
                VMESS -> "VMess"
                TROJAN -> "Trojan"
                SHADOWSOCKS -> "Shadowsocks"
                SOCKS -> "SOCKS"
                HYSTERIA2 -> "Hysteria2"
                FREEDOM -> "Freedom"
                UNKNOWN -> "?"
            }

        /** Прямое подключение без прокси-сервера (xray freedom). */
        val isDirect: Boolean
            get() = this == FREEDOM
    }

    /** Человекочитаемое описание для списка: address:port */
    val endpoint: String
        get() = if (protocol.isDirect) "direct" else "$address:$port"

    /**
     * Название без эмодзи-флага. Флаг выносится в отдельную иконку слева,
     * поэтому в тексте он не дублируется. Для старых сохранённых серверов,
     * где флаг ещё лежит в [name], вычищаем его на лету.
     */
    val nameWithoutFlag: String
        get() = removeFlag(name)

    /**
     * Флаг страны: сохранённый при разборе либо (для старых записей)
     * найденный в названии. Берём первую пару региональных индикаторов
     * U+1F1E6..U+1F1FF. Коды стран (US, DE и т.п.) намеренно не
     * распознаём — слишком много ложных срабатываний в обычных названиях.
     */
    val flagEmoji: String?
        get() = flag.ifBlank { extractFlag(name) }.takeIf { it.isNotBlank() }

    /**
     * Возвращает копию сервера с флагом, вынесенным из названия.
     * Если флага в названии нет, сервер не меняется.
     */
    fun withExtractedFlag(): Server {
        val extracted = extractFlag(name)
        if (extracted.isEmpty()) return this
        return copy(
            name = removeFlag(name).ifBlank { name },
            flag = flag.ifBlank { extracted },
        )
    }

    companion object {
        private val WHITESPACE = Regex("\\s+")

        /** Символы-разделители, которые остаются от флага по краям названия. */
        private val EDGE_SEPARATORS = charArrayOf('-', '|', '·', '—', '–', ':', '_')

        /** Первая пара региональных индикаторов (эмодзи-флаг) или пустая строка. */
        fun extractFlag(raw: String): String {
            var i = 0
            while (i < raw.length) {
                val first = codePointAt(raw, i)
                val firstCount = charCount(first)
                val secondIndex = i + firstCount
                if (first in 0x1F1E6..0x1F1FF && secondIndex < raw.length) {
                    val second = codePointAt(raw, secondIndex)
                    if (second in 0x1F1E6..0x1F1FF) {
                        return fromCodePoint(first) + fromCodePoint(second)
                    }
                }
                i = secondIndex
            }
            return ""
        }

        /** Удаляет из строки все эмодзи-флаги и лишние разделители по краям. */
        fun removeFlag(raw: String): String {
            val sb = StringBuilder()
            var i = 0
            while (i < raw.length) {
                val cp = codePointAt(raw, i)
                val count = charCount(cp)
                if (cp in 0x1F1E6..0x1F1FF && i + count < raw.length) {
                    val next = codePointAt(raw, i + count)
                    if (next in 0x1F1E6..0x1F1FF) {
                        i += count + charCount(next)
                        continue
                    }
                }
                sb.append(fromCodePoint(cp))
                i += count
            }
            return sb.toString()
                .replace(WHITESPACE, " ")
                .trim()
                .trim(*EDGE_SEPARATORS)
                .replace(WHITESPACE, " ")
                .trim()
        }

        /** Длина кодовой точки в UTF-16: 2 для суррогатной пары, иначе 1. */
        private fun charCount(codePoint: Int): Int = if (codePoint > 0xFFFF) 2 else 1

        /** Кодовая точка UTF-16 на позиции [index]; surrogate pair читается целиком. */
        private fun codePointAt(text: String, index: Int): Int {
            val high = text[index]
            if (high in '\uD800'..'\uDBFF' && index + 1 < text.length) {
                val low = text[index + 1]
                if (low in '\uDC00'..'\uDFFF') {
                    return 0x10000 + ((high.code - 0xD800) shl 10) + (low.code - 0xDC00)
                }
            }
            return high.code
        }

        /** Кодовая точка → строка (для supplementary plane — surrogate pair). */
        private fun fromCodePoint(codePoint: Int): String {
            if (codePoint <= 0xFFFF) return codePoint.toChar().toString()
            val value = codePoint - 0x10000
            val high = 0xD800 + (value shr 10)
            val low = 0xDC00 + (value and 0x3FF)
            return charArrayOf(high.toChar(), low.toChar()).concatToString()
        }
    }
}
