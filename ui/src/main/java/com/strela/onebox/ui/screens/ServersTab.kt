package com.strela.onebox.ui.screens

import android.content.Context
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.i18n.OneBoxStrings
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.AddSubscriptionUseCase
import com.strela.onebox.subscription.HttpSubscriptionFetcher
import com.strela.onebox.subscription.ImportSubscriptionByUrlUseCase
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.StoreSubscriptionRepository
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.subscription.SubscriptionImportReason
import com.strela.onebox.subscription.SubscriptionImportResult
import com.strela.onebox.subscription.SubscriptionStore
import com.strela.onebox.ui.ServersScreen
import com.strela.onebox.ui.components.LocalFileReader
import com.strela.onebox.ui.components.ServerJsonEditorDialog
import com.strela.onebox.ui.scanner.QrImageDecoder
import com.strela.onebox.ui.strings
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Вкладка «Серверы»: подключает [ServersScreen] к хранилищу подписок и ядру Xray.
 * Вся бизнес-логика импорта здесь — экран остаётся «глупым».
 */
@Composable
fun ServersTab(context: Context, modifier: Modifier = Modifier) {
    val s = strings
    val scope = rememberCoroutineScope()
    val subscriptions by SubscriptionStore.subscriptions.collectAsState()
    val selectedSubscriptionId by SubscriptionStore.selectedSubscriptionId.collectAsState()
    val pings by VpnConnector.pings.collectAsState()
    val serverSort by com.strela.onebox.settings.SettingsStore.serverSort.collectAsState()

    val repository = remember(context) { StoreSubscriptionRepository(context) }
    val importSubscription = remember(context) {
        // обновление уже знакомых URL-подписок с карточки
        ImportSubscriptionByUrlUseCase(
            fetcher = HttpSubscriptionFetcher(),
            repository = repository,
        )
    }
    val addSubscription = remember(context) {
        // кнопка «Добавить»: тип вставленного текста определяется автоматически —
        // URL даёт отдельный профиль, URI/JSON идут в стандартный профиль
        // «Серверы», base64 сначала расшифровывается
        AddSubscriptionUseCase(
            fetcher = HttpSubscriptionFetcher(),
            repository = repository,
        )
    }

    // URL подписок, которые сейчас обновляются — для индикатора на карточке
    var refreshingUrls by remember { mutableStateOf<Set<String>>(emptySet()) }
    val refresh: (String) -> Unit = { url ->
        scope.launch {
            refreshingUrls = refreshingUrls + url
            try {
                val result = importSubscription(url)
                when (result) {
                    is SubscriptionImportResult.Success -> {
                        AppLog.i(
                            "ServersTab: подписка «${result.subscription.title}» обновлена, " +
                                "серверов=${result.serversCount}"
                        )
                        // обновлённая подписка могла стать активной — перечитываем конфиг ядра
                        VpnConnector.refreshFromProfile()
                        // после обновления — заново измеряем пинг новых серверов
                        result.subscription.servers.forEach { VpnConnector.pingServer(it) }
                    }

                    is SubscriptionImportResult.Failure -> {
                        AppLog.w("ServersTab: не удалось обновить подписку $url: ${result.reason}")
                    }
                }
            } finally {
                refreshingUrls = refreshingUrls - url
            }
        }
    }

    // Общий путь для диалога, файла и QR из галереи.
    val performImport: suspend (String) -> SubscriptionImportResult = { text ->
        val result = addSubscription(text)
        when (result) {
            is SubscriptionImportResult.Success -> {
                AppLog.i(
                    "ServersTab: добавлено в «${result.subscription.title}», " +
                        "новых серверов=${result.serversAdded}"
                )
                // новая подписка могла стать активной — перечитываем конфиг ядра
                VpnConnector.refreshFromProfile()
            }

            is SubscriptionImportResult.Failure -> {
                AppLog.w("ServersTab: импорт не удался: ${result.reason}")
            }
        }
        result
    }

    val showImportResult: (SubscriptionImportResult) -> Unit = { result ->
        Toast.makeText(context, importResultMessage(result, s), Toast.LENGTH_LONG).show()
    }

    val importFileLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            scope.launch {
                val text = withContext(Dispatchers.IO) {
                    LocalFileReader.readText(context, uri)
                }
                if (text.isNullOrBlank()) {
                    Toast.makeText(context, s.configsFileReadFailed, Toast.LENGTH_LONG).show()
                } else {
                    showImportResult(performImport(text))
                }
            }
        }
    }

    val galleryQrLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.GetContent()
    ) { uri ->
        if (uri != null) {
            scope.launch {
                val contents = withContext(Dispatchers.IO) {
                    QrImageDecoder.decode(context, uri)
                }
                if (contents.isNullOrBlank()) {
                    Toast.makeText(context, s.qrImageNoCode, Toast.LENGTH_LONG).show()
                } else {
                    showImportResult(performImport(contents))
                }
            }
        }
    }

    var editing by remember { mutableStateOf<Pair<String, Server>?>(null) }

    ServersScreen(
        subscriptions = subscriptions,
        selectedSubscriptionId = selectedSubscriptionId,
        pings = pings,
        sort = serverSort,
        refreshingUrls = refreshingUrls,
        onDeleteSubscription = { id ->
            SubscriptionStore.removeSubscription(context, id)
            VpnConnector.refreshFromProfile()
        },
        onSelectServer = { subscriptionId, serverId ->
            SubscriptionStore.selectServer(context, subscriptionId, serverId)
            VpnConnector.refreshFromProfile()
        },
        onDeleteServer = { subscriptionId, serverId ->
            SubscriptionStore.removeServer(context, subscriptionId, serverId)
            VpnConnector.refreshFromProfile()
        },
        onPingAll = { subscription ->
            subscription.servers.forEach { VpnConnector.pingServer(it) }
        },
        onRefreshSubscription = refresh,
        onPing = { server -> VpnConnector.pingServer(server) },
        onImportSubscription = performImport,
        onEditServer = { subscriptionId, server -> editing = subscriptionId to server },
        onImportFile = {
            importFileLauncher.launch(arrayOf("application/json", "text/plain", "*/*"))
        },
        onPickQrFromGallery = { galleryQrLauncher.launch("image/*") },
        modifier = modifier,
    )

    editing?.let { (subscriptionId, server) ->
        ServerJsonEditorDialog(
            server = server,
            onDismiss = { editing = null },
            onSave = { updated ->
                if (SubscriptionStore.updateServer(context, subscriptionId, updated)) {
                    VpnConnector.refreshFromProfile()
                    Toast.makeText(context, s.serverJsonSaved, Toast.LENGTH_SHORT).show()
                }
                editing = null
            },
        )
    }
}

private fun importResultMessage(result: SubscriptionImportResult, s: OneBoxStrings): String =
    when (result) {
        is SubscriptionImportResult.Success -> when {
            result.subscription.id == Subscription.SERVERS_ID ->
                s.addedServers(result.serversAdded)

            result.created -> s.subscriptionAdded(result.subscription.title, result.serversCount)
            else -> s.subscriptionUpdated(result.subscription.title, result.serversCount)
        }

        is SubscriptionImportResult.Failure -> when (result.reason) {
            SubscriptionImportReason.INSECURE_URL -> s.errorInsecureConnection
            SubscriptionImportReason.INVALID_URL -> s.errorInvalidUrl
            SubscriptionImportReason.NETWORK -> s.errorNetwork
            SubscriptionImportReason.EMPTY_CONTENT -> s.errorNoServersInSubscription
            SubscriptionImportReason.UNRECOGNIZED_CONTENT -> s.unrecognizedInput
            SubscriptionImportReason.NO_NEW_SERVERS -> s.noNewServers
        }
    }
