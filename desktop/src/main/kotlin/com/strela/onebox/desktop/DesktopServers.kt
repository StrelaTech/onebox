package com.strela.onebox.desktop

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.api.PingState
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.Subscription
import com.strela.sui.SuiTheme
import com.strela.sui.design.Button
import com.strela.sui.design.Card
import com.strela.sui.design.HorizontalDivider
import com.strela.sui.design.Icon
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.IconTile
import com.strela.sui.kit.InlineMessage
import com.strela.sui.kit.SectionTitle

/**
 * Экран «Серверы»: слева подписки, справа серверы выбранной подписки.
 * Повторяет структуру Android-приложения: карточки подписок, список серверов,
 * выбор активного сервера и пинг.
 */
@Composable
fun ServersScreen(
    snapshot: DesktopSettings,
    pings: Map<String, PingState>,
    onSelectSubscription: (String) -> Unit,
    onSelectServer: (String, String) -> Unit,
    onImport: () -> Unit,
    onRefresh: (Subscription) -> Unit,
    onRefreshAll: () -> Unit,
    onDeleteSubscription: (Subscription) -> Unit,
    onDeleteServer: (Subscription, Server) -> Unit,
    onPing: (Server) -> Unit,
    onPingAll: (List<Server>) -> Unit,
) {
    val colors = SuiTheme.colorScheme
    var selectedId by remember(snapshot.activeSubscriptionId) {
        mutableStateOf(snapshot.activeSubscriptionId ?: snapshot.subscriptions.firstOrNull()?.id)
    }
    val selected = snapshot.subscriptions.firstOrNull { it.id == selectedId }
        ?: snapshot.subscriptions.firstOrNull()
    val servers = remember(selected, snapshot.serverSort, pings) {
        selected?.servers?.sortedForUi(snapshot.serverSort, pings).orEmpty()
    }

    Row(
        modifier = Modifier.fillMaxSize().padding(24.dp),
        horizontalArrangement = Arrangement.spacedBy(20.dp),
    ) {
        // ── Подписки ───────────────────────────────────────────────────────
        Column(Modifier.width(300.dp).fillMaxHeight()) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                SectionTitle(
                    text = "Подписки",
                    icon = SuiIcons.Bookmark,
                    modifier = Modifier.weight(1f),
                )
                IconTile(
                    icon = SuiIcons.Refresh,
                    tint = colors.primary,
                    background = colors.primaryContainer,
                    size = 32.dp,
                    iconSize = 16.dp,
                    corner = 10.dp,
                    modifier = Modifier.padding(end = 6.dp).clickable { onRefreshAll() },
                )
                IconTile(
                    icon = SuiIcons.Plus,
                    tint = colors.onPrimary,
                    background = colors.primary,
                    size = 32.dp,
                    iconSize = 16.dp,
                    corner = 10.dp,
                    modifier = Modifier.clickable { onImport() },
                )
            }
            Spacer(Modifier.height(10.dp))

            if (snapshot.subscriptions.isEmpty()) {
                Card(Modifier.fillMaxWidth()) {
                    Text(
                        text = "Подписок пока нет. Добавьте ссылку https://, сервер (vless/vmess/trojan/ss) или JSON-конфиг xray.",
                        style = SuiTheme.textStyles.body2,
                        color = colors.onSurfaceContainerVariant,
                    )
                    Spacer(Modifier.height(12.dp))
                    Button(onClick = onImport) {
                        Icon(SuiIcons.Plus, null, Modifier.size(18.dp))
                        Text("Добавить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                    }
                }
            } else {
                LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    items(snapshot.subscriptions, key = { it.id }) { subscription ->
                        SubscriptionCard(
                            subscription = subscription,
                            active = subscription.id == snapshot.activeSubscriptionId,
                            onClick = {
                                selectedId = subscription.id
                                onSelectSubscription(subscription.id)
                            },
                        )
                    }
                }
            }
        }

        // ── Серверы выбранной подписки ─────────────────────────────────────
        Column(Modifier.weight(1f).fillMaxHeight()) {
            if (selected == null) {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    EmptyState("Выберите подписку слева")
                }
                return@Column
            }

            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(
                        text = selected.title,
                        style = SuiTheme.textStyles.headline1,
                        color = colors.onBackground,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                    val details = buildList {
                        add("Серверов: ${selected.servers.size}")
                        selected.trafficSummary()?.let(::add)
                        selected.url?.let { add(it) }
                    }.joinToString(" · ")
                    Text(
                        text = details,
                        style = SuiTheme.textStyles.footnote2,
                        color = colors.onBackgroundVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
                if (selected.url != null) {
                    Button(onClick = { onRefresh(selected) }, modifier = Modifier.padding(end = 8.dp)) {
                        Icon(SuiIcons.Refresh, null, Modifier.size(17.dp))
                        Text("Обновить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                    }
                }
                Button(onClick = { onPingAll(servers) }) {
                    Icon(SuiIcons.Activity, null, Modifier.size(17.dp))
                    Text("Пинг всех", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                }
            }

            if (selected.description.isNotBlank()) {
                Spacer(Modifier.height(8.dp))
                InlineMessage(
                    text = selected.description,
                    icon = SuiIcons.Info,
                    color = colors.onBackgroundVariant,
                )
            }

            Spacer(Modifier.height(12.dp))
            HorizontalDivider(color = colors.dividerLine.copy(alpha = 0.5f))
            Spacer(Modifier.height(12.dp))

            if (servers.isEmpty()) {
                EmptyState("В этой группе нет серверов")
            } else {
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    items(servers, key = { it.id }) { server ->
                        val active = server.id == snapshot.activeServerId &&
                            selected.id == snapshot.activeSubscriptionId
                        ServerRow(
                            server = server,
                            active = active,
                            ping = pings[server.id],
                            onClick = { onSelectServer(selected.id, server.id) },
                            onPing = { onPing(server) },
                        )
                    }
                }
            }

            if (selected.id != Subscription.SERVERS_ID && selected.servers.isNotEmpty()) {
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Button(onClick = { onDeleteSubscription(selected) }) {
                        Icon(SuiIcons.Trash, null, Modifier.size(17.dp))
                        Text("Удалить подписку", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                    }
                    if (selected.servers.any { it.id == snapshot.activeServerId }) {
                        val current = selected.servers.firstOrNull { it.id == snapshot.activeServerId }
                        if (current != null) {
                            Button(onClick = { onDeleteServer(selected, current) }) {
                                Icon(SuiIcons.Close, null, Modifier.size(17.dp))
                                Text("Удалить сервер", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                            }
                        }
                    }
                }
            }
        }
    }
}

/** Сортировка серверов согласно настройке. */
private fun List<Server>.sortedForUi(
    sort: ServerSort,
    pings: Map<String, PingState>,
): List<Server> = when (sort) {
    ServerSort.SUBSCRIPTION -> this
    ServerSort.NAME -> sortedBy { it.nameWithoutFlag.lowercase() }
    ServerSort.PING -> sortedWith(
        compareBy<Server> { server ->
            when (val state = pings[server.id]) {
                is PingState.Ok -> state.millis
                else -> Long.MAX_VALUE
            }
        }.thenBy { it.nameWithoutFlag.lowercase() },
    )
}
