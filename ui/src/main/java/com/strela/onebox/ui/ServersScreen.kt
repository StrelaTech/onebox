package com.strela.onebox.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.Server
import com.strela.onebox.api.PingState
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.subscription.SubscriptionImportResult
import com.strela.onebox.settings.ServerSort
import com.strela.onebox.ui.OneBoxTheme
import com.strela.onebox.ui.components.SubscriptionImportDialog
import com.strela.sui.design.Button
import com.strela.sui.design.Card
import com.strela.sui.design.Icon
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.Badge
import com.strela.sui.kit.IconTile
import com.strela.sui.kit.SectionTitle

/**
 * Экран «Серверы»: в начале страницы — все подписки со всеми их серверами,
 * в конце — кнопка «Добавить». Тип вставленного в диалог содержимого
 * определяется автоматически: URL — отдельный профиль, URI-ссылки и JSON —
 * стандартный профиль «Серверы», base64 — сначала расшифровывается
 * (см. AddSubscriptionUseCase).
 *
 * Список серверов разворачивается из шапки карточки: у активной подписки
 * он раскрыт, у остальных свернут («просто шапка»).
 */
@Composable
fun ServersScreen(
    subscriptions: List<Subscription>,
    selectedSubscriptionId: String?,
    pings: Map<String, PingState>,
    sort: ServerSort = ServerSort.SUBSCRIPTION,
    refreshingUrls: Set<String>,
    onDeleteSubscription: (String) -> Unit,
    onSelectServer: (subscriptionId: String, serverId: String) -> Unit,
    onDeleteServer: (subscriptionId: String, serverId: String) -> Unit,
    onPingAll: (Subscription) -> Unit,
    onRefreshSubscription: (sourceUrl: String) -> Unit,
    onPing: (Server) -> Unit,
    onImportSubscription: suspend (text: String) -> SubscriptionImportResult,
    onEditServer: (subscriptionId: String, server: Server) -> Unit,
    onImportFile: () -> Unit,
    onPickQrFromGallery: () -> Unit,
    modifier: Modifier = Modifier,
) {
    var showAddDialog by remember { mutableStateOf(false) }
    val s = strings

    Column(
        modifier = modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState()),
    ) {
        // В начале страницы — все подписки
        if (subscriptions.isEmpty()) {
            EmptySubscriptions()
        } else {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = 12.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                SectionTitle(
                    text = s.allSubscriptions,
                    icon = SuiIcons.Folder,
                )
                Badge(
                    text = s.subscriptionsServersBadge(
                        subscriptions.size,
                        subscriptions.sumOf { it.servers.size },
                    ),
                    color = OneBoxTheme.colorScheme.onSurfaceContainerVariant,
                    background = OneBoxTheme.colorScheme.surfaceContainerHigh,
                )
            }
            Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
                subscriptions.forEach { subscription ->
                    SubscriptionCard(
                        subscription = subscription,
                        servers = sortServers(subscription.servers, sort, pings),
                        selected = subscription.id == selectedSubscriptionId,
                        pings = pings,
                        onSelectServer = { server -> onSelectServer(subscription.id, server.id) },
                        onPing = onPing,
                        onPingAll = { onPingAll(subscription) },
                        refreshing = subscription.url?.let { refreshingUrls.contains(it) } == true,
                        onRefresh = {
                            subscription.url?.let(onRefreshSubscription)
                        },
                        onDeleteSubscription = { onDeleteSubscription(subscription.id) },
                        onDeleteServer = { server -> onDeleteServer(subscription.id, server.id) },
                        onEditServer = { server -> onEditServer(subscription.id, server) },
                    )
                }
            }
        }

        Spacer(Modifier.height(16.dp))

        // В конце страницы — кнопка «Добавить»
        Button(
            onClick = {
                AppLog.i("Серверы: открыт диалог добавления подписки")
                showAddDialog = true
            },
            modifier = Modifier.fillMaxWidth(),
        ) {
            Icon(
                imageVector = SuiIcons.Plus,
                contentDescription = null,
                modifier = Modifier.size(19.dp),
            )
            Text(
                text = s.addSubscriptionAction,
                modifier = Modifier.padding(start = 10.dp),
                style = OneBoxTheme.textStyles.button,
            )
        }

        Spacer(Modifier.height(10.dp))

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            SecondaryAction(
                icon = SuiIcons.File,
                label = s.fileAction,
                onClick = {
                    AppLog.i("Серверы: импорт конфигов из файла")
                    onImportFile()
                },
                modifier = Modifier.weight(1f),
            )
            SecondaryAction(
                icon = SuiIcons.Camera,
                label = s.galleryQrAction,
                onClick = {
                    AppLog.i("Серверы: выбор QR-кода из галереи")
                    onPickQrFromGallery()
                },
                modifier = Modifier.weight(1f),
            )
        }

        Spacer(Modifier.height(16.dp))
    }

    if (showAddDialog) {
        SubscriptionImportDialog(
            onDismiss = {
                AppLog.i("Серверы: диалог добавления подписки закрыт")
                showAddDialog = false
            },
            onImport = onImportSubscription,
        )
    }
}

/** Дополнительное действие под основной кнопкой «Добавить». */
@Composable
private fun SecondaryAction(
    icon: ImageVector,
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = OneBoxTheme.colorScheme

    Surface(
        onClick = onClick,
        shape = RoundedCornerShape(14.dp),
        color = colors.surfaceContainerHigh,
        modifier = modifier,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 11.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                modifier = Modifier.size(18.dp),
                tint = colors.primary,
            )
            Text(
                text = label,
                style = OneBoxTheme.textStyles.footnote1,
                color = colors.primary,
                maxLines = 1,
            )
        }
    }
}

/** Сортирует серверы для показа согласно выбранному режиму. */
private fun sortServers(
    servers: List<Server>,
    sort: ServerSort,
    pings: Map<String, PingState>,
): List<Server> = when (sort) {
    ServerSort.SUBSCRIPTION -> servers
    ServerSort.NAME -> servers.sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.nameWithoutFlag })
    ServerSort.PING -> servers.sortedWith(
        compareBy<Server> { (pings[it.id] as? PingState.Ok)?.millis ?: Long.MAX_VALUE }
            .thenBy(String.CASE_INSENSITIVE_ORDER) { it.nameWithoutFlag }
    )
}

@Composable
private fun EmptySubscriptions() {    val colors = OneBoxTheme.colorScheme
    val s = strings

    Card(
        modifier = Modifier.fillMaxWidth(),
        insideMargin = PaddingValues(horizontal = 24.dp, vertical = 32.dp),
    ) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            IconTile(
                icon = SuiIcons.Folder,
                tint = colors.onSurfaceContainerVariant,
                background = colors.surfaceContainerHigh,
                size = 60.dp,
                iconSize = 28.dp,
                corner = 18.dp,
            )
            Text(
                text = s.noSubscriptions,
                style = OneBoxTheme.textStyles.headline1,
                color = colors.onSurfaceContainer,
                modifier = Modifier.padding(top = 12.dp),
            )
            Text(
                text = s.noSubscriptionsHint,
                style = OneBoxTheme.textStyles.body2,
                color = colors.onSurfaceContainerVariant,
                textAlign = TextAlign.Center,
                modifier = Modifier.padding(top = 4.dp),
            )
        }
    }
}
