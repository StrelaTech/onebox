package com.strela.onebox.desktop

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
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
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.api.DesktopPlatformContext
import com.strela.onebox.api.PingState
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.api.VpnStatus
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.Subscription
import com.strela.sui.SuiTheme
import com.strela.sui.design.Button
import com.strela.sui.design.Card
import com.strela.sui.design.CircularProgressIndicator
import com.strela.sui.design.HorizontalDivider
import com.strela.sui.design.Icon
import com.strela.sui.design.SmallTopAppBar
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.Badge
import com.strela.sui.kit.IconTile
import com.strela.sui.kit.InlineMessage
import com.strela.sui.kit.SectionTitle
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private enum class Screen { Connect, Servers, Logs, Settings }

private data class PendingDelete(val subscription: Subscription, val server: Server? = null)

/**
 * Десктопный интерфейс OneBox на дизайн-ките SUI.
 *
 * Функционально повторяет Android-приложение: подписки по URL, ручной импорт
 * ссылок/JSON/base64, список серверов с пингом, настройки сети, фрагментации,
 * MUX, пинга и подписок. Слева — навигация, сверху — статус.
 */
@Composable
fun DesktopApp(store: DesktopProfileStore) {
    var snapshot by remember { mutableStateOf(store.snapshot()) }
    val status by VpnConnector.status.collectAsState()
    val traffic by VpnConnector.traffic.collectAsState()
    val version by VpnConnector.version.collectAsState()
    val since by VpnConnector.connectedSince.collectAsState()
    val pings by VpnConnector.pings.collectAsState()

    var screen by remember { mutableStateOf(Screen.Connect) }
    var showImport by remember { mutableStateOf(false) }
    var pendingDelete by remember { mutableStateOf<PendingDelete?>(null) }
    var banner by remember { mutableStateOf<Pair<String, Boolean>?>(null) }
    var now by remember { mutableStateOf(System.currentTimeMillis()) }

    val scope = rememberCoroutineScope()
    val service = remember { SubscriptionService(store) }

    fun reload() {
        snapshot = store.snapshot()
    }

    fun refreshEngine() {
        runCatching { VpnConnector.refreshFromProfile() }
    }

    fun runAction(block: suspend () -> Unit) {
        scope.launch(Dispatchers.IO) {
            runCatching { block() }
        }
    }

    LaunchedEffect(Unit) {
        while (true) {
            now = System.currentTimeMillis()
            delay(1000)
        }
    }

    // Автоподключение при запуске, если пользователь его включил.
    var autoConnectTried by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        if (!autoConnectTried) {
            autoConnectTried = true
            if (snapshot.autoConnect && snapshot.activeServer != null &&
                status is VpnStatus.Stopped
            ) {
                runAction { VpnConnector.start(DesktopPlatformContext) }
            }
        }
    }

    // Периодическое обновление подписок.
    LaunchedEffect(snapshot.updateInterval) {
        val interval = snapshot.updateInterval
        if (interval == UpdateInterval.NEVER) return@LaunchedEffect
        while (true) {
            delay(60_000)
            val current = store.snapshot()
            val due = current.subscriptions.any { subscription ->
                subscription.url != null && interval.millis > 0 &&
                    System.currentTimeMillis() - subscription.lastUpdateMillis >= interval.millis
            }
            if (due) {
                val updated = service.refreshAll()
                reload()
                if (updated > 0) banner = "Обновлено подписок: $updated" to true
            }
        }
    }

    val darkTheme = when (snapshot.theme) {
        DesktopTheme.LIGHT -> false
        DesktopTheme.DARK, DesktopTheme.SYSTEM -> true
    }

    SuiTheme(darkTheme = darkTheme, fontScale = snapshot.fontScale) {
        val running = status is VpnStatus.Running || status is VpnStatus.Starting
        val colors = SuiTheme.colorScheme

        Row(Modifier.fillMaxSize().background(colors.background)) {
            Sidebar(
                current = screen,
                onSelect = { screen = it },
                version = version,
            )

            Column(Modifier.weight(1f).fillMaxHeight()) {
                SmallTopAppBar(
                    title = when (screen) {
                        Screen.Connect -> "Подключение"
                        Screen.Servers -> "Серверы"
                        Screen.Logs -> "Журнал"
                        Screen.Settings -> "Настройки"
                    },
                    actions = { StatusBadge(status) },
                )

                banner?.let { (text, success) ->
                    InlineMessage(
                        text = text,
                        icon = if (success) SuiIcons.Check else SuiIcons.Alert,
                        color = if (success) colors.primary else colors.error,
                        modifier = Modifier.padding(horizontal = 24.dp, vertical = 8.dp),
                    )
                }

                Box(Modifier.weight(1f).fillMaxWidth()) {
                    when (screen) {
                        Screen.Connect -> ConnectScreen(
                            status = status,
                            running = running,
                            snapshot = snapshot,
                            version = version,
                            elapsedMs = since?.let { (now - it).coerceAtLeast(0L) },
                            trafficSent = traffic.sentBytes,
                            trafficReceived = traffic.receivedBytes,
                            pings = pings,
                            onToggle = {
                                runAction {
                                    if (running) {
                                        VpnConnector.stop(DesktopPlatformContext)
                                    } else {
                                        VpnConnector.start(DesktopPlatformContext)
                                    }
                                }
                            },
                            onOpenServers = { screen = Screen.Servers },
                            onSelectServer = { subscriptionId, serverId ->
                                store.selectServer(subscriptionId, serverId)
                                reload()
                                refreshEngine()
                            },
                            onPing = { server -> runAction { VpnConnector.pingServer(server) } },
                        )

                        Screen.Servers -> ServersScreen(
                            snapshot = snapshot,
                            pings = pings,
                            onSelectSubscription = { id ->
                                store.setActiveSubscription(id)
                                reload()
                                refreshEngine()
                            },
                            onSelectServer = { subscriptionId, serverId ->
                                store.selectServer(subscriptionId, serverId)
                                reload()
                                refreshEngine()
                            },
                            onImport = { showImport = true },
                            onRefresh = { subscription ->
                                scope.launch {
                                    banner = "Обновление…" to true
                                    val outcome = service.refresh(subscription)
                                    banner = when (outcome) {
                                        is ImportOutcome.Success -> outcome.message to true
                                        is ImportOutcome.Failure -> outcome.message to false
                                    }
                                    reload()
                                    refreshEngine()
                                }
                            },
                            onRefreshAll = {
                                scope.launch {
                                    banner = "Обновление подписок…" to true
                                    val updated = service.refreshAll()
                                    banner = if (updated == 0) {
                                        "Нечего обновлять или все подписки недоступны" to false
                                    } else {
                                        "Обновлено подписок: $updated" to true
                                    }
                                    reload()
                                    refreshEngine()
                                }
                            },
                            onDeleteSubscription = { subscription ->
                                pendingDelete = PendingDelete(subscription)
                            },
                            onDeleteServer = { subscription, server ->
                                pendingDelete = PendingDelete(subscription, server)
                            },
                            onPing = { server -> runAction { VpnConnector.pingServer(server) } },
                            onPingAll = { servers ->
                                runAction { servers.forEach { VpnConnector.pingServer(it) } }
                            },
                        )

                        Screen.Logs -> LogsScreen()

                        Screen.Settings -> SettingsScreen(
                            snapshot = snapshot,
                            version = version,
                            onTheme = { store.setTheme(it); reload() },
                            onFontScale = { store.setFontScale(it); reload() },
                            onMode = { store.setMode(it); reload(); refreshEngine() },
                            onIpType = { store.setIpType(it); reload(); refreshEngine() },
                            onBlockAds = { store.setBlockAds(it); reload(); refreshEngine() },
                            onKillSwitch = { enabled ->
                                store.setKillSwitch(enabled)
                                reload()
                                runAction {
                                    if (enabled) {
                                        VpnConnector.startKillSwitch(DesktopPlatformContext)
                                    } else {
                                        VpnConnector.stopKillSwitch(DesktopPlatformContext)
                                    }
                                }
                            },
                            onNetwork = { mtu, idle, routes ->
                                store.setMtu(mtu)
                                store.setIdleTimeout(idle)
                                store.setExcludedRoutes(routes)
                                reload()
                                refreshEngine()
                                banner = "Сетевые параметры сохранены" to true
                            },
                            onFragment = { store.setFragment(it); reload(); refreshEngine() },
                            onMux = { store.setMux(it); reload(); refreshEngine() },
                            onPing = { store.setPing(it); reload() },
                            onUserAgent = { store.setSubscriptionUserAgent(it); reload() },
                            onSort = { store.setServerSort(it); reload() },
                            onUpdateInterval = { store.setUpdateInterval(it); reload() },
                            onRefreshAll = {
                                scope.launch {
                                    val updated = service.refreshAll()
                                    banner = "Обновлено подписок: $updated" to true
                                    reload()
                                }
                            },
                            onAutoConnect = { store.setAutoConnect(it); reload() },
                        )
                    }
                }
            }
        }

        if (showImport) {
            ImportDialog(
                onDismiss = { showImport = false },
                onImport = { text -> service.importText(text) },
                onImported = {
                    reload()
                    refreshEngine()
                },
            )
        }

        pendingDelete?.let { pending ->
            val (title, message) = if (pending.server != null) {
                "Удалить сервер?" to
                    "«${pending.server.nameWithoutFlag}» будет удалён из «${pending.subscription.title}»."
            } else {
                "Удалить подписку?" to
                    "«${pending.subscription.title}» и её серверы будут удалены с этого устройства."
            }
            ConfirmDialog(
                title = title,
                message = message,
                onDismiss = { pendingDelete = null },
                onConfirm = {
                    if (pending.server != null) {
                        store.deleteServer(pending.subscription.id, pending.server.id)
                    } else {
                        store.deleteSubscription(pending.subscription.id)
                    }
                    reload()
                    refreshEngine()
                    banner = "Удалено" to true
                },
            )
        }
    }
}

// ── Навигация ───────────────────────────────────────────────────────────────

@Composable
private fun Sidebar(current: Screen, onSelect: (Screen) -> Unit, version: String) {
    val colors = SuiTheme.colorScheme
    val items = listOf(
        Triple(Screen.Connect, "Подключение", SuiIcons.Power),
        Triple(Screen.Servers, "Серверы", SuiIcons.Globe),
        Triple(Screen.Logs, "Журнал", SuiIcons.File),
        Triple(Screen.Settings, "Настройки", SuiIcons.SettingsOutline),
    )

    Column(
        modifier = Modifier
            .width(224.dp)
            .fillMaxHeight()
            .background(colors.surfaceContainer)
            .padding(vertical = 18.dp),
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 20.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            IconTile(
                icon = SuiIcons.Shield,
                tint = colors.onPrimary,
                background = colors.primary,
                size = 36.dp,
                iconSize = 20.dp,
                corner = 11.dp,
            )
            Text(
                text = "OneBox",
                style = SuiTheme.textStyles.headline2,
                color = colors.onSurfaceContainer,
                modifier = Modifier.padding(start = 12.dp),
            )
        }

        Spacer(Modifier.height(26.dp))

        items.forEach { (target, label, icon) ->
            val selected = target == current
            Surface(
                onClick = { onSelect(target) },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 12.dp, vertical = 2.dp),
                shape = RoundedCornerShape(12.dp),
                color = if (selected) colors.primaryContainer else Color.Transparent,
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 11.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Icon(
                        imageVector = icon,
                        contentDescription = null,
                        modifier = Modifier.size(19.dp),
                        tint = if (selected) colors.onPrimaryContainer else colors.onSurfaceContainerVariant,
                    )
                    Text(
                        text = label,
                        style = SuiTheme.textStyles.body1,
                        color = if (selected) colors.onPrimaryContainer else colors.onSurfaceContainer,
                    )
                }
            }
        }

        Spacer(Modifier.weight(1f))
        HorizontalDivider(
            modifier = Modifier.padding(horizontal = 20.dp),
            color = colors.dividerLine.copy(alpha = 0.5f),
        )
        Text(
            text = "xray $version",
            style = SuiTheme.textStyles.footnote2,
            color = colors.onSurfaceContainerVariant,
            modifier = Modifier.padding(horizontal = 20.dp, vertical = 14.dp),
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@Composable
private fun StatusBadge(status: VpnStatus) {
    val colors = SuiTheme.colorScheme
    val (label, color) = when (status) {
        VpnStatus.Stopped -> "ВЫКЛЮЧЕНО" to colors.onSurfaceContainerVariant
        VpnStatus.Starting -> "ПОДКЛЮЧЕНИЕ" to colors.warning
        VpnStatus.Running -> "ПОДКЛЮЧЕНО" to colors.primary
        is VpnStatus.Error -> "ОШИБКА" to colors.error
    }
    Badge(
        text = label,
        color = color,
        background = color.copy(alpha = 0.14f),
        modifier = Modifier.padding(end = 20.dp),
    )
}

// ── Подключение ─────────────────────────────────────────────────────────────

@Composable
private fun ConnectScreen(
    status: VpnStatus,
    running: Boolean,
    snapshot: DesktopSettings,
    version: String,
    elapsedMs: Long?,
    trafficSent: Long,
    trafficReceived: Long,
    pings: Map<String, PingState>,
    onToggle: () -> Unit,
    onOpenServers: () -> Unit,
    onSelectServer: (String, String) -> Unit,
    onPing: (Server) -> Unit,
) {
    val colors = SuiTheme.colorScheme
    val (title, color) = when (status) {
        VpnStatus.Stopped -> "Не подключено" to colors.onBackground
        VpnStatus.Starting -> "Подключение…" to colors.warning
        VpnStatus.Running -> "Подключено" to colors.primary
        is VpnStatus.Error -> "Ошибка" to colors.error
    }
    val subscription = snapshot.activeSubscription
    val server = snapshot.activeServer

    Row(
        modifier = Modifier.fillMaxSize().padding(24.dp),
        horizontalArrangement = Arrangement.spacedBy(20.dp),
    ) {
        Card(
            modifier = Modifier.weight(1f).fillMaxHeight(),
            insideMargin = PaddingValues(horizontal = 36.dp, vertical = 32.dp),
            shape = RoundedCornerShape(24.dp),
        ) {
            Text(
                text = "СОСТОЯНИЕ ПОДКЛЮЧЕНИЯ",
                style = SuiTheme.textStyles.footnote1,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.align(Alignment.CenterHorizontally),
            )
            Spacer(Modifier.height(12.dp))
            Text(
                text = title,
                style = SuiTheme.textStyles.headline1,
                color = color,
                modifier = Modifier.align(Alignment.CenterHorizontally),
            )
            Spacer(Modifier.height(6.dp))
            Text(
                text = server?.let { it.nameWithoutFlag.ifBlank { it.endpoint } } ?: "Сервер не выбран",
                style = SuiTheme.textStyles.headline2,
                color = if (status is VpnStatus.Error) colors.error else colors.onSurfaceContainer,
                modifier = Modifier.align(Alignment.CenterHorizontally),
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
            Text(
                text = buildList {
                    subscription?.title?.let(::add)
                    server?.let { add("${it.protocol.displayName} · ${it.endpoint}") }
                }.joinToString(" · ").ifBlank { "Добавьте подписку или сервер" },
                style = SuiTheme.textStyles.body2,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.align(Alignment.CenterHorizontally),
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )

            if (status is VpnStatus.Starting) {
                Spacer(Modifier.height(18.dp))
                CircularProgressIndicator(
                    modifier = Modifier.size(26.dp).align(Alignment.CenterHorizontally),
                )
            }

            Spacer(Modifier.height(22.dp))
            Button(
                onClick = onToggle,
                modifier = Modifier.width(260.dp).align(Alignment.CenterHorizontally),
            ) {
                Icon(
                    imageVector = SuiIcons.Power,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp),
                )
                Text(
                    text = if (running) "Отключиться" else "Подключиться",
                    style = SuiTheme.textStyles.button,
                    modifier = Modifier.padding(start = 8.dp),
                )
            }

            Spacer(Modifier.height(10.dp))
            Row(
                modifier = Modifier.align(Alignment.CenterHorizontally),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Button(onClick = onOpenServers) {
                    Icon(SuiIcons.Globe, null, Modifier.size(17.dp))
                    Text("Серверы", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                }
                if (server != null) {
                    Button(onClick = { onPing(server) }) {
                        Icon(SuiIcons.Activity, null, Modifier.size(17.dp))
                        Text("Пинг", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                    }
                }
            }

            if (status is VpnStatus.Error) {
                Spacer(Modifier.height(14.dp))
                InlineMessage(
                    text = status.message,
                    icon = SuiIcons.Alert,
                    color = colors.error,
                )
            }

            Spacer(Modifier.weight(1f))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                StatCard("Время", elapsedMs?.let(::formatDuration) ?: "—", Modifier.weight(1f))
                StatCard("Отправлено", formatBytes(trafficSent), Modifier.weight(1f))
                StatCard("Получено", formatBytes(trafficReceived), Modifier.weight(1f))
            }
            Spacer(Modifier.height(10.dp))
            Text(
                text = "Режим: ${describeMode(snapshot.mode)} · Ядро: xray $version",
                style = SuiTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.align(Alignment.CenterHorizontally),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }

        Column(
            modifier = Modifier.width(360.dp).fillMaxHeight(),
        ) {
            SectionTitle(
                text = subscription?.title ?: "Быстрый выбор сервера",
                icon = SuiIcons.Server,
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = "Серверы активной подписки. Нажмите, чтобы выбрать, или «Пинг» для проверки.",
                style = SuiTheme.textStyles.footnote2,
                color = colors.onBackgroundVariant,
            )
            Spacer(Modifier.height(12.dp))

            val servers = subscription?.servers.orEmpty()
            if (servers.isEmpty()) {
                Card(Modifier.fillMaxWidth()) {
                    Text(
                        text = "Нет серверов. Откройте «Серверы» и добавьте подписку.",
                        style = SuiTheme.textStyles.body2,
                        color = colors.onSurfaceContainerVariant,
                    )
                    Spacer(Modifier.height(12.dp))
                    Button(onClick = onOpenServers) {
                        Icon(SuiIcons.Plus, null, Modifier.size(17.dp))
                        Text("Добавить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                    }
                }
            } else {
                LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    items(servers, key = { it.id }) { item ->
                        val active = item.id == snapshot.activeServerId &&
                            subscription?.id == snapshot.activeSubscriptionId
                        ServerRow(
                            server = item,
                            active = active,
                            ping = pings[item.id],
                            onClick = {
                                subscription?.let { onSelectServer(it.id, item.id) }
                            },
                            onPing = { onPing(item) },
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun StatCard(label: String, value: String, modifier: Modifier = Modifier) {
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(14.dp),
        color = SuiTheme.colorScheme.surfaceContainerHigh,
    ) {
        Column(
            modifier = Modifier.padding(vertical = 10.dp, horizontal = 8.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text(
                text = label,
                style = SuiTheme.textStyles.footnote2,
                color = SuiTheme.colorScheme.onSurfaceContainerVariant,
            )
            Spacer(Modifier.height(2.dp))
            Text(
                text = value,
                style = SuiTheme.textStyles.headline2,
                color = SuiTheme.colorScheme.onSurfaceContainer,
            )
        }
    }
}
