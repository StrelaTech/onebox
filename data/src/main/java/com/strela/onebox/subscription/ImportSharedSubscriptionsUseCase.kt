package com.strela.onebox.subscription

import com.strela.onebox.log.AppLog

/** Итог сканирования QR-кода обмена подписками. */
data class SharedImportResult(
    /** false — строка не является кодом OneBox. */
    val recognized: Boolean,
    val subscriptionsAdded: Int,
    val serversAdded: Int,
    val failed: Int,
)

/**
 * Добавляет подписки из QR-кода, собранного [SubscriptionShareCodec].
 *
 * URL-подписки проходят обычный импорт по ссылке (скачивание, метаданные,
 * дедупликация по URL), а ручные серверы дополняют стандартный профиль
 * «Серверы» без дубликатов.
 */
class ImportSharedSubscriptionsUseCase(
    fetcher: SubscriptionFetcher,
    private val repository: SubscriptionRepository,
) {

    private val addSubscription = AddSubscriptionUseCase(fetcher, repository)

    suspend operator fun invoke(payload: String): SharedImportResult {
        val entries = SubscriptionShareCodec.decode(payload)
            ?: return SharedImportResult(
                recognized = false,
                subscriptionsAdded = 0,
                serversAdded = 0,
                failed = 0,
            )

        var subscriptions = 0
        var servers = 0
        var failed = 0

        for (entry in entries) {
            when (entry) {
                is SubscriptionShareCodec.Entry.Url -> {
                    when (val result = addSubscription(entry.url)) {
                        is SubscriptionImportResult.Success -> {
                            subscriptions++
                            servers += result.serversCount
                        }

                        is SubscriptionImportResult.Failure -> {
                            failed++
                            AppLog.w("Обмен подписками: не удалось импортировать ${entry.url}: ${result.reason}")
                        }
                    }
                }

                is SubscriptionShareCodec.Entry.Servers -> {
                    if (entry.servers.isEmpty()) {
                        failed++
                        continue
                    }
                    val merge = repository.mergeServersIntoStandardProfile(entry.servers)
                    if (merge != null) {
                        subscriptions++
                        servers += merge.addedCount
                    }
                }
            }
        }

        AppLog.i(
            "Обмен подписками: добавлено подписок=$subscriptions, серверов=$servers, ошибок=$failed"
        )
        return SharedImportResult(
            recognized = true,
            subscriptionsAdded = subscriptions,
            serversAdded = servers,
            failed = failed,
        )
    }
}
