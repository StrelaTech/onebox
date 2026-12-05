package com.strela.onebox.ui.screens

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.Server
import com.strela.onebox.api.PingState
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.api.VpnStatus
import com.strela.onebox.api.VpnTraffic
import java.util.Locale
import kotlinx.coroutines.delay
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.subscription.SubscriptionStore
import com.strela.onebox.ui.OneBoxTheme
import com.strela.onebox.ui.SubscriptionCard
import com.strela.onebox.ui.components.statusColor
import com.strela.onebox.ui.components.statusDescription
import com.strela.onebox.ui.components.statusTitle
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.IconTile
import com.strela.sui.kit.SectionTitle
import com.strela.onebox.ui.strings
import com.strela.onebox.ui.strings
import com.strela.sui.design.Button
import com.strela.sui.design.Card
import com.strela.sui.design.CircularProgressIndicator
import com.strela.sui.design.Icon
import com.strela.sui.design.IconButton
import com.strela.sui.design.Surface
import com.strela.sui.design.Text

/**
 * Экран «Подключение»: большая кнопка VPN + серверы активной подписки.
 * Только отображение — управление VPN остаётся в :app (MainActivity).
 */
@Composable
fun ConnectScreen(
    onStartVpn: () -> Unit,
    onStopVpn: () -> Unit,
    onOpenSubscriptions: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val context = LocalContext.current
    val status by VpnConnector.status.collectAsState()
    val connectedSince by VpnConnector.connectedSince.collectAsState()
    val traffic by VpnConnector.traffic.collectAsState()
    val subscriptions by SubscriptionStore.subscriptions.collectAsState()
    val selectedSubscriptionId by SubscriptionStore.selectedSubscriptionId.collectAsState()
    val pings by VpnConnector.pings.collectAsState()
    val selected = remember(subscriptions, selectedSubscriptionId) {
        subscriptions.firstOrNull { it.id == selectedSubscriptionId }
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState()),
    ) {
        Spacer(Modifier.height(8.dp))
        ConnectHero(
            status = status,
            connectedSince = connectedSince,
            traffic = traffic,
            onStartVpn = onStartVpn,
            onStopVpn = onStopVpn,
        )

        Spacer(Modifier.height(20.dp))

        SubscriptionServersSection(
            subscription = selected,
            hasSubscriptions = subscriptions.isNotEmpty(),
            pings = pings,
            onOpenSubscriptions = onOpenSubscriptions,
            onSelectServer = { server ->
                selected?.let {
                    SubscriptionStore.selectServer(context, it.id, server.id)
                    VpnConnector.refreshFromProfile()
                }
            },
            onPing = { server -> VpnConnector.pingServer(server) },
        )

        Spacer(Modifier.height(24.dp))
    }
}

@Composable
private fun ConnectHero(
    status: VpnStatus,
    connectedSince: Long?,
    traffic: VpnTraffic,
    onStartVpn: () -> Unit,
    onStopVpn: () -> Unit,
) {
    val colors = OneBoxTheme.colorScheme
    val statusTint by animateColorAsState(
        targetValue = statusColor(status),
        animationSpec = tween(durationMillis = 320),
        label = "ConnectStatusColor",
    )
    val title = statusTitle(status)

    Card(
        modifier = Modifier.fillMaxWidth(),
        insideMargin = PaddingValues(horizontal = 22.dp, vertical = 26.dp),
    ) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(7.dp),
            ) {
                Surface(
                    modifier = Modifier.size(9.dp),
                    shape = CircleShape,
                    color = statusTint,
                ) {}
                AnimatedContent(
                    targetState = title,
                    transitionSpec = {
                        fadeIn(tween(durationMillis = 200)) togetherWith
                            fadeOut(tween(durationMillis = 120))
                    },
                    label = "ConnectStatusTitle",
                ) { text ->
                    Text(
                        text = text,
                        style = OneBoxTheme.textStyles.footnote1,
                        color = statusTint,
                    )
                }
            }

            Spacer(Modifier.height(20.dp))

            BigConnectButton(
                status = status,
                onStartVpn = onStartVpn,
                onStopVpn = onStopVpn,
            )

            Spacer(Modifier.height(18.dp))

            Text(
                text = statusDescription(status),
                style = OneBoxTheme.textStyles.body2,
                color = colors.onSurfaceContainerVariant,
                textAlign = TextAlign.Center,
            )

            // Время подключения и живой счётчик трафика — только когда туннель поднят
            AnimatedVisibility(
                visible = status is VpnStatus.Running,
                enter = fadeIn(tween(durationMillis = 220)) +
                    expandVertically(tween(durationMillis = 260)),
                exit = fadeOut(tween(durationMillis = 120)) +
                    shrinkVertically(tween(durationMillis = 200)),
            ) {
                ConnectionStats(
                    connectedSince = connectedSince,
                    traffic = traffic,
                )
            }

            AnimatedVisibility(
                visible = status is VpnStatus.Error,
                enter = fadeIn(tween(durationMillis = 220)) +
                    expandVertically(tween(durationMillis = 260)),
                exit = fadeOut(tween(durationMillis = 120)) +
                    shrinkVertically(tween(durationMillis = 200)),
            ) {
                Spacer(Modifier.height(16.dp))
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(16.dp),
                    color = colors.errorContainer,
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.Top,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Icon(
                            imageVector = SuiIcons.Alert,
                            contentDescription = null,
                            modifier = Modifier
                                .padding(top = 1.dp)
                                .size(14.dp),
                            tint = colors.error,
                        )
                        Text(
                            text = (status as? VpnStatus.Error)?.message.orEmpty(),
                            style = OneBoxTheme.textStyles.footnote2.copy(
                                fontFamily = FontFamily.Monospace,
                            ),
                            color = colors.error,
                        )
                    }
                }
            }
        }
    }
}

/** Главная кнопка: круг с иконкой и подписью, цвет зависит от состояния VPN. */
@Composable
private fun BigConnectButton(
    status: VpnStatus,
    onStartVpn: () -> Unit,
    onStopVpn: () -> Unit,
) {
    val colors = OneBoxTheme.colorScheme
    val s = strings
    val starting = status is VpnStatus.Starting

    val targetFill = when (status) {
        is VpnStatus.Running -> RunningColor
        is VpnStatus.Starting -> StartingColor
        is VpnStatus.Error -> colors.error
        is VpnStatus.Stopped -> colors.primary
    }
    val targetContent = if (status is VpnStatus.Stopped) colors.onPrimary else Color.White
    val fill by animateColorAsState(
        targetValue = targetFill,
        animationSpec = tween(durationMillis = 320),
        label = "ConnectButtonFill",
    )
    val contentColor by animateColorAsState(
        targetValue = targetContent,
        animationSpec = tween(durationMillis = 320),
        label = "ConnectButtonContent",
    )

    // Пульсирующее кольцо вокруг кнопки, пока идёт подключение или туннель поднят.
    val pulseTransition = rememberInfiniteTransition(label = "ConnectPulse")
    val pulse by pulseTransition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 1700),
            repeatMode = RepeatMode.Restart,
        ),
        label = "ConnectPulseProgress",
    )
    val showPulse = status is VpnStatus.Running || status is VpnStatus.Starting

    Box(
        modifier = Modifier.size(252.dp),
        contentAlignment = Alignment.Center,
    ) {
        if (showPulse) {
            Box(
                modifier = Modifier
                    .size(216.dp + 36.dp * pulse)
                    .border(
                        width = 2.dp,
                        color = fill.copy(alpha = (1f - pulse) * 0.35f),
                        shape = CircleShape,
                    ),
            )
        }

        Surface(
            onClick = {
                if (status is VpnStatus.Running) {
                    AppLog.i("UI: нажата кнопка отключения VPN")
                    onStopVpn()
                } else {
                    AppLog.i("UI: нажата кнопка подключения VPN (статус=$status)")
                    onStartVpn()
                }
            },
            enabled = !starting,
            modifier = Modifier.size(216.dp),
            shape = CircleShape,
            color = fill,
        ) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                AnimatedContent(
                    targetState = status,
                    transitionSpec = {
                        (
                            fadeIn(tween(durationMillis = 200)) +
                                scaleIn(
                                    animationSpec = tween(durationMillis = 220),
                                    initialScale = 0.86f,
                                )
                            ) togetherWith fadeOut(tween(durationMillis = 120))
                    },
                    contentAlignment = Alignment.Center,
                    label = "ConnectButtonContentState",
                ) { targetStatus ->
                    val label = when (targetStatus) {
                        is VpnStatus.Running -> s.disconnect
                        is VpnStatus.Starting -> s.starting
                        is VpnStatus.Error -> s.retry
                        is VpnStatus.Stopped -> s.connect
                    }
                    val icon = when (targetStatus) {
                        is VpnStatus.Running -> SuiIcons.Pause
                        is VpnStatus.Starting -> SuiIcons.Refresh
                        is VpnStatus.Error -> SuiIcons.Refresh
                        is VpnStatus.Stopped -> SuiIcons.Play
                    }

                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        if (targetStatus is VpnStatus.Starting) {
                            CircularProgressIndicator(
                                modifier = Modifier.size(38.dp),
                                strokeWidth = 3.dp,
                                fillColor = contentColor,
                                trackColor = Color.Transparent,
                            )
                        } else {
                            Icon(
                                imageVector = icon,
                                contentDescription = null,
                                modifier = Modifier.size(38.dp),
                                tint = contentColor,
                            )
                        }
                        Text(
                            text = label,
                            style = OneBoxTheme.textStyles.headline2,
                            color = contentColor,
                            modifier = Modifier.padding(top = 12.dp),
                        )
                    }
                }
            }
        }
    }
}

/** Список серверов активной подписки — сразу под большой кнопкой подключения. */
@Composable
private fun SubscriptionServersSection(
    subscription: Subscription?,
    hasSubscriptions: Boolean,
    pings: Map<String, PingState>,
    onOpenSubscriptions: () -> Unit,
    onSelectServer: (Server) -> Unit,
    onPing: (Server) -> Unit,
) {
    val colors = OneBoxTheme.colorScheme
    val s = strings

    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        SectionTitle(
            text = s.subscriptionServers,
            icon = SuiIcons.Globe,
            modifier = Modifier.weight(1f),
        )
        IconButton(
            onClick = {
                AppLog.i("UI: открыт список подписок из главного экрана")
                onOpenSubscriptions()
            },
        ) {
            Icon(
                imageVector = SuiIcons.Folder,
                contentDescription = s.chooseSubscription,
                modifier = Modifier.size(22.dp),
                tint = colors.primary,
            )
        }
    }

    Spacer(Modifier.height(14.dp))

    if (subscription == null) {
        Card(
            modifier = Modifier.fillMaxWidth(),
            insideMargin = PaddingValues(horizontal = 22.dp, vertical = 28.dp),
        ) {
            Column(
                modifier = Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                IconTile(
                    icon = if (hasSubscriptions) SuiIcons.Code else SuiIcons.Folder,
                    tint = if (hasSubscriptions) colors.primary else colors.onSurfaceContainerVariant,
                    background = if (hasSubscriptions) colors.primaryContainer else colors.surfaceContainerHigh,
                    size = 56.dp,
                    iconSize = 26.dp,
                    corner = 17.dp,
                )
                Text(
                    text = if (hasSubscriptions) s.configMode else s.noSubscriptions,
                    style = OneBoxTheme.textStyles.headline1,
                    color = colors.onSurfaceContainer,
                    modifier = Modifier.padding(top = 12.dp),
                )
                Text(
                    text = if (hasSubscriptions) s.configModeHint else s.noSubscriptionsHint,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(top = 4.dp),
                )
                Spacer(Modifier.height(18.dp))
                Button(
                    onClick = {
                        AppLog.i("UI: открыт список подписок (кнопка на главном экране)")
                        onOpenSubscriptions()
                    },
                    modifier = Modifier.fillMaxWidth(),
                ) {
                    Icon(
                        imageVector = if (hasSubscriptions) SuiIcons.Folder else SuiIcons.Plus,
                        contentDescription = null,
                        modifier = Modifier.size(19.dp),
                    )
                    Text(
                        text = if (hasSubscriptions) s.chooseSubscription else s.importAction,
                        style = OneBoxTheme.textStyles.button,
                        modifier = Modifier.padding(start = 10.dp),
                    )
                }
            }
        }
        return
    }

    // Карточка подписки — ровно как на вкладке «Серверы», но список серверов
    // показывает только выбранный. Кнопки подписки (пинг всех) работают;
    // обновление и удаление остаются на вкладке «Серверы».
    SubscriptionCard(
        subscription = subscription,
        servers = subscription.selectedServer?.let(::listOf).orEmpty(),
        selected = true,
        pings = pings,
        onSelectServer = onSelectServer,
        onPing = onPing,
        onPingAll = { subscription.servers.forEach { VpnConnector.pingServer(it) } },
    )
}

/** Время подключения и трафик текущей сессии. */
@Composable
private fun ConnectionStats(connectedSince: Long?, traffic: VpnTraffic) {
    val colors = OneBoxTheme.colorScheme
    val s = strings
    val elapsed = rememberElapsedMillis(connectedSince)

    Spacer(Modifier.height(18.dp))
    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        color = colors.surfaceContainerHigh,
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 11.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            StatItem(
                icon = SuiIcons.Timer,
                label = s.connectionTimeLabel,
                value = formatDuration(elapsed),
                tint = colors.primary,
                modifier = Modifier.weight(1f),
            )
            StatItem(
                icon = SuiIcons.Upload,
                label = s.trafficSentLabel,
                value = s.formatBytes(traffic.sentBytes),
                tint = colors.primary,
                modifier = Modifier.weight(1f),
            )
            StatItem(
                icon = SuiIcons.Download,
                label = s.trafficReceivedLabel,
                value = s.formatBytes(traffic.receivedBytes),
                tint = colors.primary,
                modifier = Modifier.weight(1f),
            )
        }
    }
}

@Composable
private fun StatItem(
    icon: ImageVector,
    label: String,
    value: String,
    tint: Color,
    modifier: Modifier = Modifier,
) {
    val colors = OneBoxTheme.colorScheme

    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                modifier = Modifier.size(13.dp),
                tint = tint,
            )
            Text(
                text = label,
                style = OneBoxTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
                maxLines = 1,
            )
        }
        Text(
            text = value,
            style = OneBoxTheme.textStyles.footnote1,
            color = colors.onSurfaceContainer,
            maxLines = 1,
            modifier = Modifier.padding(top = 2.dp),
        )
    }
}

/** Тикающее «сейчас» раз в секунду, пока открыт экран подключения. */
@Composable
private fun rememberElapsedMillis(since: Long?): Long {
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(since) {
        while (since != null) {
            now = System.currentTimeMillis()
            delay(1000)
        }
    }
    return since?.let { (now - it).coerceAtLeast(0L) } ?: 0L
}

/** ЧЧ:ММ:СС; до часа — ММ:СС. */
private fun formatDuration(millis: Long): String {
    val totalSeconds = millis / 1000
    val hours = totalSeconds / 3600
    val minutes = (totalSeconds % 3600) / 60
    val seconds = totalSeconds % 60
    return if (hours > 0) {
        String.format(Locale.US, "%d:%02d:%02d", hours, minutes, seconds)
    } else {
        String.format(Locale.US, "%02d:%02d", minutes, seconds)
    }
}

private val RunningColor = Color(0xFF34C759)
private val StartingColor = Color(0xFFFF9F0A)
