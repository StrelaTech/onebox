package com.strela.onebox.ui

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.Server
import com.strela.onebox.api.PingState
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.ui.OneBoxTheme
import com.strela.sui.design.CircularProgressIndicator
import com.strela.sui.design.Icon
import com.strela.sui.design.IconButton
import com.strela.sui.design.LinearProgressIndicator
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.Badge
import com.strela.sui.kit.IconTile

/**
 * Карточка одной подписки, сверху вниз:
 * шапка (заголовок → описание → дата окончания + кнопки → трафик) → список
 * серверов по одному.
 *
 * Шапка сворачивается по тапу: остаётся только заголовочная часть, список
 * серверов скрывается (см. [strings]). По умолчанию список показан у активной
 * подписки ([selected]) и скрыт у остальных; состояние тапов переживает
 * поворот экрана.
 *
 * Необязательные коллбэки [onPingAll], [onRefresh], [onDeleteSubscription],
 * [onDeleteServer]: null — соответствующая кнопка не рисуется.
 * [servers] — список серверов к показу: полный на вкладке «Серверы»,
 * только выбранный — на главном экране.
 */
@Composable
fun SubscriptionCard(
    subscription: Subscription,
    servers: List<Server>,
    selected: Boolean,
    pings: Map<String, PingState>,
    onSelectServer: (Server) -> Unit,
    onPing: (Server) -> Unit,
    onPingAll: (() -> Unit)? = null,
    onRefresh: (() -> Unit)? = null,
    refreshing: Boolean = false,
    onDeleteSubscription: (() -> Unit)? = null,
    onDeleteServer: ((Server) -> Unit)? = null,
    onEditServer: ((Server) -> Unit)? = null,
    modifier: Modifier = Modifier,
) {
    val colors = OneBoxTheme.colorScheme
    val s = strings
    var expanded by rememberSaveable(subscription.id) { mutableStateOf(selected) }
    val containerColor by animateColorAsState(
        targetValue = if (selected) colors.secondaryContainer else colors.surfaceContainer,
        animationSpec = tween(durationMillis = 260),
        label = "SubscriptionCardColor",
    )
    val borderColor by animateColorAsState(
        targetValue = if (selected) colors.primary else Color.Transparent,
        animationSpec = tween(durationMillis = 260),
        label = "SubscriptionCardBorder",
    )
    val arrowRotation by animateFloatAsState(
        targetValue = if (expanded) 180f else 0f,
        animationSpec = spring(
            dampingRatio = Spring.DampingRatioMediumBouncy,
            stiffness = Spring.StiffnessMediumLow,
        ),
        label = "SubscriptionCardArrow",
    )

    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        color = containerColor,
        border = BorderStroke(1.dp, borderColor),
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            // Шапка карточки: тап в любое место (кроме кнопок) сворачивает/разворачивает список
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable {
                        expanded = !expanded
                        AppLog.i(
                            "UI: подписка «${subscription.title}» " +
                                (if (expanded) "развёрнута" else "свёрнута")
                        )
                    },
            ) {
                Row(
                    modifier = Modifier.padding(vertical = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = subscription.title,
                        style = OneBoxTheme.textStyles.headline1,
                        color = colors.onSurfaceContainer,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f, fill = false),
                    )
                    if (selected) {
                        Badge(text = s.active, modifier = Modifier.padding(start = 7.dp))
                    }
                    Icon(
                        imageVector = SuiIcons.ArrowDown,
                        contentDescription = if (expanded) s.hideServers else s.showServers,
                        modifier = Modifier
                            .padding(start = 7.dp)
                            .size(16.dp)
                            .graphicsLayer { rotationZ = arrowRotation },
                        tint = colors.onSurfaceContainerVariant,
                    )
                }

                // Описание из метаданных (заголовок Announce); панель не отправила
                // его — показываем источник (URL), откуда пришёл список.
                if (subscription.description.isNotBlank()) {
                    Text(
                        text = subscription.description,
                        style = OneBoxTheme.textStyles.footnote2,
                        color = colors.onSurfaceContainerVariant,
                        maxLines = 3,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.padding(top = 4.dp),
                    )
                }

                // Остаток срока из метаданных; справа — кнопки: пинг всех, обновление, удаление
                val pingingAll = subscription.servers.any { pings[it.id] is PingState.InProgress }
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = subscription.expireAtMillis
                            ?.let { expireAt -> s.expiresLeft(expireAt) }
                            ?: s.noExpiry,
                        style = OneBoxTheme.textStyles.footnote2,
                        color = if (subscription.expireAtMillis?.let { expireAt ->
                                expireAt < System.currentTimeMillis()
                            } == true
                        ) colors.error else colors.onSurfaceContainerVariant,
                        modifier = Modifier.weight(1f, fill = true),
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                    if (onPingAll != null && !subscription.isJson && servers.isNotEmpty()) {
                        PingAllButton(
                            inProgress = pingingAll,
                            modifier = Modifier.padding(start = 8.dp),
                            onClick = {
                                AppLog.i("UI: пинг всех серверов подписки «${subscription.title}»")
                                onPingAll()
                            },
                        )
                    }
                    if (onRefresh != null && subscription.url != null) {
                        IconButton(
                            onClick = {
                                AppLog.i("UI: обновление подписки «${subscription.title}»")
                                onRefresh()
                            },
                            enabled = !refreshing,
                            modifier = Modifier.padding(start = 2.dp),
                        ) {
                            AnimatedContent(
                                targetState = refreshing,
                                transitionSpec = {
                                    fadeIn(tween(durationMillis = 160)) togetherWith
                                        fadeOut(tween(durationMillis = 100))
                                },
                                label = "SubscriptionRefresh",
                            ) { busy ->
                                if (busy) {
                                    CircularProgressIndicator(
                                        modifier = Modifier.size(18.dp),
                                        strokeWidth = 1.8.dp,
                                    )
                                } else {
                                    Icon(
                                        imageVector = SuiIcons.Refresh,
                                        contentDescription = s.refreshSubscription,
                                        modifier = Modifier.size(20.dp),
                                        tint = colors.primary,
                                    )
                                }
                            }
                        }
                    }
                    if (onDeleteSubscription != null) {
                        IconButton(
                            onClick = {
                                AppLog.i("UI: удаление подписки «${subscription.title}»")
                                onDeleteSubscription()
                            },
                            modifier = Modifier.padding(start = 2.dp),
                        ) {
                            Icon(
                                imageVector = SuiIcons.Trash,
                                contentDescription = s.deleteSubscription(subscription.title),
                                modifier = Modifier.size(20.dp),
                                tint = colors.onSurfaceContainerVariant,
                            )
                        }
                    }
                }

                // Потрачено/лимит + полоска прогресса трафика
                subscription.usedBytes?.let { used ->
                    val limit = subscription.trafficLimitBytes?.takeIf { it > 0 }
                    val traffic = limit
                        ?.let { s.trafficUsed(s.formatBytes(used), s.formatBytes(it)) }
                        ?: s.trafficUsedNoLimit(s.formatBytes(used))
                    Text(
                        text = traffic,
                        style = OneBoxTheme.textStyles.footnote2,
                        color = colors.onSurfaceContainerVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.padding(top = 8.dp),
                    )
                    // Полоска — только когда известен лимит: иначе прогресс не определён
                    limit?.let {
                        val animatedProgress by animateFloatAsState(
                            targetValue = (used.toFloat() / it).coerceIn(0f, 1f),
                            animationSpec = tween(durationMillis = 700),
                            label = "SubscriptionTrafficProgress",
                        )
                        LinearProgressIndicator(
                            progress = animatedProgress,
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(top = 6.dp),
                        )
                    }
                }
            }

            // Список серверов: скрывается вместе со свёрнутой шапкой
            AnimatedVisibility(
                visible = expanded,
                enter = fadeIn(tween(durationMillis = 180)) +
                    expandVertically(tween(durationMillis = 260)),
                exit = fadeOut(tween(durationMillis = 120)) +
                    shrinkVertically(tween(durationMillis = 200)),
            ) {
                when {
                    subscription.isJson && servers.isEmpty() ->
                        Text(
                            text = s.configMode,
                            style = OneBoxTheme.textStyles.footnote2,
                            color = colors.onSurfaceContainerVariant,
                            modifier = Modifier.padding(top = 12.dp, start = 2.dp),
                        )

                    servers.isEmpty() ->
                        Text(
                            text = s.noServersInSubscription,
                            style = OneBoxTheme.textStyles.footnote2,
                            color = colors.onSurfaceContainerVariant,
                            modifier = Modifier.padding(top = 12.dp, start = 2.dp),
                        )

                    else -> Column(
                        modifier = Modifier.padding(top = 10.dp),
                        verticalArrangement = Arrangement.spacedBy(7.dp),
                    ) {
                        servers.forEach { server ->
                            ServerRow(
                                server = server,
                                selected = selected && server.id == subscription.selectedServer?.id,
                                ping = pings[server.id],
                                onSelect = { onSelectServer(server) },
                                onPing = { onPing(server) },
                                onEdit = onEditServer?.let { edit ->
                                    {
                                        AppLog.i("UI: редактирование JSON сервера «${server.name}»")
                                        edit(server)
                                    }
                                },
                                onDelete = onDeleteServer?.let { remove ->
                                    {
                                        AppLog.i("UI: удаление сервера «${server.name}» из «${subscription.title}»")
                                        remove(server)
                                    }
                                },
                            )
                        }
                    }
                }
            }
        }
    }
}

/**
 * Кнопка «Пинг всех»: только иконка (подпись не нужна — смысл ясен по
 * пульсу), замеряет задержку каждого сервера подписки.
 */
@Composable
private fun PingAllButton(
    inProgress: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = OneBoxTheme.colorScheme
    val s = strings

    Surface(
        onClick = onClick,
        enabled = !inProgress,
        shape = RoundedCornerShape(9.dp),
        color = colors.surfaceContainerHigh,
        modifier = modifier,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            AnimatedContent(
                targetState = inProgress,
                transitionSpec = {
                    fadeIn(tween(durationMillis = 160)) togetherWith
                        fadeOut(tween(durationMillis = 100))
                },
                label = "PingAllButton",
            ) { busy ->
                if (busy) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(14.dp),
                        strokeWidth = 1.8.dp,
                    )
                } else {
                    Icon(
                        imageVector = SuiIcons.Activity,
                        contentDescription = s.pingAll,
                        modifier = Modifier.size(16.dp),
                        tint = colors.primary,
                    )
                }
            }
        }
    }
}
