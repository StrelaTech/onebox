package com.strela.onebox.ui.components

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.i18n.OneBoxStrings
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.AddSubscriptionUseCase
import com.strela.onebox.subscription.HttpSubscriptionFetcher
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.ServerJsonCodec
import com.strela.onebox.subscription.StoreSubscriptionRepository
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.subscription.SubscriptionImportReason
import com.strela.onebox.subscription.SubscriptionImportResult
import com.strela.onebox.ui.OneBoxTheme
import com.strela.onebox.ui.strings
import com.strela.sui.design.Button
import com.strela.sui.design.Icon
import com.strela.sui.design.InfiniteProgressIndicator
import com.strela.sui.design.SuiDialog
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject

/**
 * «Импорт конфигов»: выбор серверов/JSON-подписок и выгрузка их одним
 * JSON-массивом в файл, плюс импорт такого файла через обычный детектор.
 */
@Composable
fun ConfigTransferDialog(
    subscriptions: List<Subscription>,
    onDismiss: () -> Unit,
) {
    val s = strings
    val colors = OneBoxTheme.colorScheme
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    val repository = remember(context) { StoreSubscriptionRepository(context) }
    val addSubscription = remember(repository) {
        AddSubscriptionUseCase(HttpSubscriptionFetcher(), repository)
    }

    val items = remember(subscriptions) { buildExportItems(subscriptions) }
    var selected by remember(items) { mutableStateOf(items.map { it.key }.toSet()) }
    var loading by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf<String?>(null) }
    var messageIsError by remember { mutableStateOf(false) }
    var pendingExport by remember { mutableStateOf<String?>(null) }
    var pendingCount by remember { mutableStateOf(0) }

    val createDocument = rememberLauncherForActivityResult(
        ActivityResultContracts.CreateDocument("application/json")
    ) { uri ->
        val json = pendingExport
        val count = pendingCount
        pendingExport = null
        if (uri != null && json != null) {
            scope.launch {
                val ok = withContext(Dispatchers.IO) {
                    LocalFileReader.writeText(context, uri, json)
                }
                message = if (ok) s.configsExported(count) else s.configsExportFailed
                messageIsError = !ok
            }
        }
    }

    val openDocument = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            scope.launch {
                val text = withContext(Dispatchers.IO) {
                    LocalFileReader.readText(context, uri)
                }
                if (text.isNullOrBlank()) {
                    message = s.configsFileReadFailed
                    messageIsError = true
                    return@launch
                }

                loading = true
                message = null
                val result = try {
                    addSubscription(text)
                } catch (e: CancellationException) {
                    throw e
                } catch (e: Exception) {
                    AppLog.e("Импорт конфигов: ошибка", e)
                    null
                }
                loading = false
                if (result == null) {
                    message = s.configsImportFailed
                    messageIsError = true
                    return@launch
                }
                if (result is SubscriptionImportResult.Success) {
                    VpnConnector.refreshFromProfile()
                }
                message = importMessage(result, s)
                messageIsError = result is SubscriptionImportResult.Failure
            }
        }
    }

    val allSelected = items.isNotEmpty() && selected.size == items.size

    SuiDialog(
        title = s.importConfigs,
        onDismissRequest = {
            if (!loading) onDismiss()
        },
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            Text(
                text = s.configsDialogHint,
                style = OneBoxTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
            )

            if (items.isEmpty()) {
                Spacer(Modifier.height(12.dp))
                Text(
                    text = s.configsNoServers,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )
            } else {
                Spacer(Modifier.height(10.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween,
                ) {
                    Text(
                        text = "${selected.size} / ${items.size}",
                        style = OneBoxTheme.textStyles.footnote2,
                        color = colors.onSurfaceContainerVariant,
                    )
                    Surface(
                        onClick = {
                            selected = if (allSelected) {
                                emptySet()
                            } else {
                                items.map { it.key }.toSet()
                            }
                        },
                        shape = RoundedCornerShape(9.dp),
                        color = colors.surfaceContainerHigh,
                    ) {
                        Text(
                            text = if (allSelected) s.deselectAll else s.selectAll,
                            style = OneBoxTheme.textStyles.footnote2,
                            color = colors.primary,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 7.dp),
                        )
                    }
                }

                Spacer(Modifier.height(8.dp))
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(max = 320.dp)
                        .verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(7.dp),
                ) {
                    items.forEach { item ->
                        ConfigItemRow(
                            item = item,
                            selected = item.key in selected,
                            onToggle = {
                                selected = if (item.key in selected) {
                                    selected - item.key
                                } else {
                                    selected + item.key
                                }
                            },
                        )
                    }
                }
            }

            message?.let { text ->
                Spacer(Modifier.height(10.dp))
                Text(
                    text = text,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = if (messageIsError) colors.error else colors.primary,
                )
            }

            if (loading) {
                Spacer(Modifier.height(10.dp))
                InfiniteProgressIndicator(
                    modifier = Modifier.fillMaxWidth(),
                    color = colors.primary,
                )
            }

            Spacer(Modifier.height(16.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Button(
                    onClick = {
                        AppLog.i("Импорт конфигов: выбор файла")
                        openDocument.launch(arrayOf("application/json", "text/plain", "*/*"))
                    },
                    modifier = Modifier.weight(1f),
                    enabled = !loading,
                ) {
                    Icon(
                        imageVector = SuiIcons.File,
                        contentDescription = null,
                        modifier = Modifier.size(17.dp),
                    )
                    Text(
                        text = s.importFromFileAction,
                        modifier = Modifier.padding(start = 7.dp),
                        style = OneBoxTheme.textStyles.button,
                        maxLines = 1,
                    )
                }
                Button(
                    onClick = {
                        val chosen = items.filter { it.key in selected }
                        val objects = chosen.mapNotNull { it.toJsonObject() }
                        if (objects.isEmpty()) {
                            message = s.configsNothingSelected
                            messageIsError = true
                        } else {
                            AppLog.i("Импорт конфигов: выгрузка ${objects.size} конфигов")
                            pendingExport = JSONArray().apply {
                                objects.forEach { put(it) }
                            }.toString(2)
                            pendingCount = objects.size
                            createDocument.launch("onebox-configs.json")
                        }
                    },
                    modifier = Modifier.weight(1f),
                    enabled = !loading && selected.isNotEmpty(),
                ) {
                    Icon(
                        imageVector = SuiIcons.Download,
                        contentDescription = null,
                        modifier = Modifier.size(17.dp),
                    )
                    Text(
                        text = s.exportConfigsAction,
                        modifier = Modifier.padding(start = 7.dp),
                        style = OneBoxTheme.textStyles.button,
                        maxLines = 1,
                    )
                }
            }
        }
    }
}

@Composable
private fun ConfigItemRow(
    item: ExportItem,
    selected: Boolean,
    onToggle: () -> Unit,
) {
    val colors = OneBoxTheme.colorScheme

    Surface(
        onClick = onToggle,
        shape = RoundedCornerShape(12.dp),
        color = if (selected) colors.primaryContainer else colors.surfaceContainerHigh,
        modifier = Modifier.fillMaxWidth(),
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 9.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(9.dp),
        ) {
            Icon(
                imageVector = if (selected) SuiIcons.Check else SuiIcons.Code,
                contentDescription = null,
                modifier = Modifier.size(17.dp),
                tint = if (selected) colors.primary else colors.onSurfaceContainerVariant,
            )
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = item.title,
                    style = OneBoxTheme.textStyles.headline2,
                    color = colors.onSurfaceContainer,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    text = item.subtitle,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
        }
    }
}

private sealed interface ExportItem {
    val key: String
    val title: String
    val subtitle: String
    fun toJsonObject(): JSONObject?
}

private data class ServerExportItem(
    val subscriptionTitle: String,
    val server: Server,
) : ExportItem {
    override val key: String = "s:${server.id}"
    override val title: String = server.nameWithoutFlag.ifBlank { server.endpoint }
    override val subtitle: String = "$subscriptionTitle · ${server.protocol.displayName}"

    override fun toJsonObject(): JSONObject = ServerJsonCodec.toExportObject(server)
}

private data class JsonExportItem(
    val subscriptionId: String,
    val subscriptionTitle: String,
    val json: String,
) : ExportItem {
    override val key: String = "j:$subscriptionId"
    override val title: String = subscriptionTitle
    override val subtitle: String = "$subscriptionTitle · JSON"

    override fun toJsonObject(): JSONObject? =
        runCatching { JSONObject(json) }.getOrNull()
}

private fun buildExportItems(subscriptions: List<Subscription>): List<ExportItem> = buildList {
    for (subscription in subscriptions) {
        for (server in subscription.servers) {
            add(ServerExportItem(subscription.title, server))
        }
        subscription.json?.takeIf { it.isNotBlank() }?.let { json ->
            add(JsonExportItem(subscription.id, subscription.title, json))
        }
    }
}

private fun importMessage(result: SubscriptionImportResult, s: OneBoxStrings): String =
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
