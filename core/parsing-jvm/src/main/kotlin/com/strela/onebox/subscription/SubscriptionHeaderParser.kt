package com.strela.onebox.subscription

/**
 * Разбор HTTP-заголовков ответа подписки (JVM-версия для десктопа).
 *
 * - `Profile-Title` — имя подписки (base64/percent);
 * - `Announce` — описание подписки;
 * - `Subscription-Userinfo` — `upload=…; download=…; total=…; expire=…`;
 * - `Profile-Update-Interval` — рекомендуемый интервал автообновления в часах.
 */
object SubscriptionHeaderParser {

    private const val HEADER_TITLE = "profile-title"
    private const val HEADER_ANNOUNCE = "announce"
    private const val HEADER_USERINFO = "subscription-userinfo"
    private const val HEADER_UPDATE_INTERVAL = "profile-update-interval"

    fun parse(headers: Map<String, String>): SubscriptionMeta {
        val lower = headers.entries.associate { it.key.lowercase() to it.value.trim() }

        return SubscriptionMeta(
            title = lower[HEADER_TITLE]?.let(::decodeTitle),
            announce = lower[HEADER_ANNOUNCE]?.let(NameDecoder::decode),
            uploadBytes = userInfoField(lower[HEADER_USERINFO], "upload"),
            downloadBytes = userInfoField(lower[HEADER_USERINFO], "download"),
            totalBytes = userInfoField(lower[HEADER_USERINFO], "total")
                ?.takeIf { it > 0 },
            expireAtMillis = userInfoField(lower[HEADER_USERINFO], "expire")
                ?.let { it * 1000 },
            updateIntervalHours = lower[HEADER_UPDATE_INTERVAL]
                ?.toIntOrNull()
                ?.takeIf { it in 1..(24 * 30) },
        )
    }

    fun decodeTitle(raw: String): String? = NameDecoder.decode(raw)

    private fun userInfoField(userInfo: String?, key: String): Long? {
        if (userInfo.isNullOrBlank()) return null
        return userInfo
            .split(';', ',', ' ')
            .mapNotNull { part ->
                val (name, value) = part.trim().split('=', limit = 2).let {
                    if (it.size != 2) return@mapNotNull null
                    it[0].trim().lowercase() to it[1].trim()
                }
                if (name != key) return@mapNotNull null
                value.toLongOrNull()
            }
            .firstOrNull()
    }
}
