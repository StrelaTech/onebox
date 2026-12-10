package com.strela.onebox.api

/** Предпочтительное семейство IP при разрешении доменных имён. */
enum class IpType(val key: String) {
    AUTO("auto"),
    IPV4("ipv4"),
    IPV6("ipv6");

    /** Значение dns.queryStrategy в xray-конфиге. */
    val queryStrategy: String
        get() = when (this) {
            AUTO -> "UseIP"
            IPV4 -> "UseIPv4"
            IPV6 -> "UseIPv6"
        }

    companion object {
        fun fromKey(key: String?): IpType = entries.firstOrNull { it.key == key } ?: AUTO
    }
}

/**
 * Фрагментация TLS-потока (обход DPI). Реализуется freedom-аутбаундом
 * с секцией fragment и dialerProxy у основного аутбаунда.
 */
data class FragmentOptions(
    val enabled: Boolean = false,
    /** Какие пакеты фрагментировать: tlshello, 1-3, 1-2 и т.п. */
    val packets: String = "tlshello",
    /** Диапазон длины фрагмента, байты: «100-200». */
    val length: String = "100-200",
    /** Пауза между фрагментами, мс: «10-20». */
    val interval: String = "10-20",
)

/** Мультиплексирование исходящих соединений (xray mux). */
data class MuxOptions(
    val enabled: Boolean = false,
    /** Число одновременных TCP-подключений в одном mux-канале. */
    val concurrency: Int = 8,
    /** Число одновременных UDP-подключений (XUDP). */
    val xudpConcurrency: Int = 16,
)

/** Сетевые параметры, которые применяются к сборке конфига и tun-интерфейсу. */
data class NetworkOptions(
    /** MTU tun-интерфейса. */
    val mtu: Int = DEFAULT_MTU,
    val ipType: IpType = IpType.AUTO,
    val fragment: FragmentOptions = FragmentOptions(),
    val mux: MuxOptions = MuxOptions(),
    /** Тайм-аут неактивного соединения, секунды (0 — без ограничения). */
    val idleTimeoutSec: Int = DEFAULT_IDLE_TIMEOUT_SEC,
    /** IP-диапазоны (CIDR/IP), которые не должны идти через туннель. */
    val excludedRoutes: String = "",
) {
    companion object {
        const val DEFAULT_MTU = 1500
        const val MIN_MTU = 576
        const val MAX_MTU = 9000
        const val DEFAULT_IDLE_TIMEOUT_SEC = 300
        const val MIN_IDLE_TIMEOUT_SEC = 0
        const val MAX_IDLE_TIMEOUT_SEC = 86_400
    }
}

/**
 * Разбирает пользовательский список исключённых маршрутов: элементы могут
 * быть разделены запятыми, точками с запятой, пробелами или переводами строк.
 * Принимаются IPv4/IPv6-адреса и CIDR; одиночный адрес получает /32 или /128.
 * Некорректные элементы молча отбрасываются.
 */
fun normalizeExcludedRoutes(raw: String): List<String> =
    raw.split(',', ';', '\n', '\r', '\t', ' ')
        .mapNotNull { normalizeExcludedRoute(it.trim()) }

private val IPV4_PARTS = Regex("""^\d{1,3}(\.\d{1,3}){3}$""")
private val IPV6_CHARS = Regex("""^[0-9a-fA-F:]+$""")

private fun normalizeExcludedRoute(token: String): String? {
    if (token.isEmpty()) return null
    val slash = token.indexOf('/')
    val address = if (slash >= 0) token.substring(0, slash) else token
    val rawPrefix = if (slash >= 0) token.substring(slash + 1) else null
    val prefix = when {
        rawPrefix == null -> -1
        else -> rawPrefix.toIntOrNull()?.takeIf { it >= 0 } ?: return null
    }

    if (address.contains(':')) {
        // IPv6: литерал (двоеточия исключают DNS-разрешение).
        if (!IPV6_CHARS.matches(address)) return null
        val valid = runCatching {
            java.net.InetAddress.getByName(address) is java.net.Inet6Address
        }.getOrDefault(false)
        if (!valid) return null
        if (prefix > 128) return null
        return if (prefix < 0) "$address/128" else "$address/$prefix"
    }

    if (!IPV4_PARTS.matches(address)) return null
    if (address.split('.').any { it.toInt() !in 0..255 }) return null
    if (prefix > 32) return null
    return if (prefix < 0) "$address/32" else "$address/$prefix"
}
