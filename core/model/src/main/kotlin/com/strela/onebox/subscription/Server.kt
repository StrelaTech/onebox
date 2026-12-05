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
            val codePoints = raw.codePoints().toArray()
            for (i in 0 until codePoints.size - 1) {
                val first = codePoints[i]
                val second = codePoints[i + 1]
                if (first in 0x1F1E6..0x1F1FF && second in 0x1F1E6..0x1F1FF) {
                    return String(Character.toChars(first)) + String(Character.toChars(second))
                }
            }
            return ""
        }

        /** Удаляет из строки все эмодзи-флаги и лишние разделители по краям. */
        fun removeFlag(raw: String): String {
            val codePoints = raw.codePoints().toArray()
            val sb = StringBuilder()
            var i = 0
            while (i < codePoints.size) {
                val cp = codePoints[i]
                if (cp in 0x1F1E6..0x1F1FF &&
                    i + 1 < codePoints.size &&
                    codePoints[i + 1] in 0x1F1E6..0x1F1FF
                ) {
                    i += 2
                    continue
                }
                sb.appendCodePoint(cp)
                i++
            }
            return sb.toString()
                .replace(WHITESPACE, " ")
                .trim()
                .trim(*EDGE_SEPARATORS)
                .replace(WHITESPACE, " ")
                .trim()
        }
    }
}
