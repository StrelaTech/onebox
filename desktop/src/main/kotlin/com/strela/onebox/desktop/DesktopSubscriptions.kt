package com.strela.onebox.desktop

import com.strela.onebox.subscription.ImportContent
import com.strela.onebox.subscription.ImportDetector
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.subscription.SubscriptionHeaderParser
import com.strela.onebox.subscription.SubscriptionUrl
import com.strela.onebox.subscription.XrayConfigParser
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Результат импорта/обновления подписки. */
sealed interface ImportOutcome {
    data class Success(
        val message: String,
        val subscription: Subscription? = null,
    ) : ImportOutcome

    data class Failure(val message: String) : ImportOutcome
}

/** Ответ сервера подписки: заголовки и тело. */
private data class FetchResult(
    val headers: Map<String, String>,
    val body: String,
)

/**
 * Импорт подписок на десктопе: те же правила, что и на Android.
 *
 * https-ссылка превращается в отдельную подписку (повторный импорт обновляет
 * её), а ссылки серверов, base64 и JSON-конфиги попадают в подписку «Серверы».
 */
class SubscriptionService(private val store: DesktopProfileStore) {

    /** Единая кнопка «Добавить»: определяет формат текста автоматически. */
    suspend fun importText(raw: String): ImportOutcome {
        val text = raw.trim().removePrefix("\uFEFF").trim()
        if (text.isEmpty()) return ImportOutcome.Failure("Вставьте ссылку или конфиг")

        val url = SubscriptionUrl.validateOrNull(text)
        if (url != null) return fetchAndStore(url)

        if (text.startsWith("http://", ignoreCase = true)) {
            return ImportOutcome.Failure("Разрешён только https:// — подписка содержит учётные данные")
        }

        val content = runCatching { ImportDetector.detect(text) }.getOrNull()
        if (content != null) return storeContent(content)

        val decoded = ImportDetector.decodeBase64OrNull(text)
        if (decoded != null) {
            val decodedUrl = SubscriptionUrl.validateOrNull(decoded)
            if (decodedUrl != null) return fetchAndStore(decodedUrl)
        }

        return ImportOutcome.Failure("Не удалось распознать ссылку или конфиг")
    }

    /** Обновляет одну подписку по её URL. */
    suspend fun refresh(subscription: Subscription): ImportOutcome {
        val url = subscription.url
            ?: return ImportOutcome.Failure("У этой группы нет URL для обновления")
        return fetchAndStore(url, existing = subscription)
    }

    /** Обновляет все подписки с URL. Возвращает число успешных обновлений. */
    suspend fun refreshAll(): Int {
        var updated = 0
        for (subscription in store.snapshot().subscriptions) {
            if (subscription.url.isNullOrBlank()) continue
            if (refresh(subscription) is ImportOutcome.Success) updated++
        }
        return updated
    }

    private suspend fun fetchAndStore(url: String, existing: Subscription? = null): ImportOutcome {
        val normalized = runCatching { SubscriptionUrl.validate(url) }.getOrElse { error ->
            return ImportOutcome.Failure(error.message ?: "Некорректная ссылка")
        }
        val response = runCatching { fetch(normalized) }.getOrElse { error ->
            return ImportOutcome.Failure("Ошибка загрузки: ${error.message ?: error::class.simpleName}")
        }
        val meta = SubscriptionHeaderParser.parse(response.headers)
        val content = runCatching { ImportDetector.detect(response.body) }.getOrNull()
            ?: return ImportOutcome.Failure("Ответ подписки пуст или не распознан")

        val previous = existing ?: store.snapshot().subscriptions.firstOrNull { it.url == normalized }
        val title = meta.title
            ?: existing?.title
            ?: SubscriptionUrl.hostOf(normalized)
            ?: normalized

        val servers = when (content) {
            is ImportContent.Servers -> content.servers.distinctServers()
            is ImportContent.Config -> content.configs
                .mapNotNull { XrayConfigParser.parse(it.json, it.name) }
                .distinctServers()
        }
        if (servers.isEmpty()) return ImportOutcome.Failure("В подписке нет серверов")

        val subscription = Subscription(
            id = previous?.id ?: UUID.randomUUID().toString(),
            title = title,
            description = meta.announce ?: previous?.description.orEmpty(),
            usedBytes = meta.usedBytes ?: previous?.usedBytes,
            trafficLimitBytes = meta.totalBytes ?: previous?.trafficLimitBytes,
            expireAtMillis = meta.expireAtMillis ?: previous?.expireAtMillis,
            servers = servers,
            selectedServerId = previous?.selectedServerId
                ?.takeIf { candidate -> servers.any { it.id == candidate } }
                ?: servers.first().id,
            url = normalized,
            lastUpdateMillis = System.currentTimeMillis(),
        )
        store.upsertSubscription(subscription)
        store.setActiveSubscription(subscription.id)
        val action = if (previous == null) "Добавлена подписка" else "Подписка обновлена"
        return ImportOutcome.Success(
            message = "$action «$title»: серверов ${servers.size}",
            subscription = subscription,
        )
    }

    private fun storeContent(content: ImportContent): ImportOutcome {
        val servers = when (content) {
            is ImportContent.Servers -> content.servers
            is ImportContent.Config -> content.configs.mapNotNull {
                XrayConfigParser.parse(it.json, it.name)
            }
        }
        if (servers.isEmpty()) return ImportOutcome.Failure("Серверы не найдены")

        val added = store.mergeServers(servers.distinctServers())
        return if (added == 0) {
            ImportOutcome.Failure("Новых серверов нет — все уже добавлены")
        } else {
            ImportOutcome.Success("В «Серверы» добавлено: $added")
        }
    }

    private suspend fun fetch(url: String): FetchResult = withContext(Dispatchers.IO) {
        val connection = (URL(url).openConnection() as HttpURLConnection).apply {
            connectTimeout = 15_000
            readTimeout = 30_000
            instanceFollowRedirects = true
            requestMethod = "GET"
            setRequestProperty(
                "User-Agent",
                store.snapshot().subscriptionUserAgent.ifBlank { "OneBox/26.1.1" },
            )
            setRequestProperty("Accept", "*/*")
        }
        try {
            val code = connection.responseCode
            if (code !in 200..299) throw IOException("HTTP $code")
            val headers = buildMap {
                connection.headerFields.forEach { (name, values) ->
                    if (name != null && values.isNotEmpty()) {
                        put(name, values.first().orEmpty())
                    }
                }
            }
            val charset = connection.contentType
                ?.substringAfter("charset=", missingDelimiterValue = "")
                ?.substringBefore(";")
                ?.trim()
                ?.takeIf { it.isNotBlank() }
                ?: "UTF-8"
            val body = connection.inputStream.bufferedReader(
                runCatching { charset(charset) }.getOrDefault(Charsets.UTF_8),
            ).use { it.readText() }
            if (body.isBlank()) throw IOException("пустое тело ответа")
            FetchResult(headers = headers, body = body)
        } finally {
            connection.disconnect()
        }
    }

    private fun List<Server>.distinctServers(): List<Server> {
        val unique = mutableListOf<Server>()
        for (server in this) {
            if (server.json.isNotBlank() || unique.none { it.sameServerAs(server) }) {
                unique += server
            }
        }
        return unique
    }

    private fun Server.sameServerAs(other: Server): Boolean =
        protocol == other.protocol &&
            address == other.address &&
            port == other.port &&
            credential == other.credential
}
