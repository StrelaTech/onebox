package com.strela.onebox.ui

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.Server
import com.strela.onebox.api.PingState
import com.strela.onebox.ui.OneBoxTheme
import com.strela.sui.design.CircularProgressIndicator
import com.strela.sui.design.Icon
import com.strela.sui.design.IconButton
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.Badge
import com.strela.sui.kit.IconTile

/**
 * Строка сервера: выбор, пинг и (опционально) удаление.
 * Используется и на главном экране, и в списке всех профилей.
 */
@Composable
fun ServerRow(
    server: Server,
    selected: Boolean,
    ping: PingState?,
    onSelect: () -> Unit,
    onPing: () -> Unit,
    onEdit: (() -> Unit)? = null,
    modifier: Modifier = Modifier,
    onDelete: (() -> Unit)? = null,
) {
    val colors = OneBoxTheme.colorScheme
    val s = strings
    val containerColor by animateColorAsState(
        targetValue = if (selected) colors.secondaryContainer else colors.surfaceContainer,
        animationSpec = tween(durationMillis = 240),
        label = "ServerRowColor",
    )
    val borderColor by animateColorAsState(
        targetValue = if (selected) colors.primary else Color.Transparent,
        animationSpec = tween(durationMillis = 240),
        label = "ServerRowBorder",
    )

    Surface(
        onClick = {
            AppLog.i("UI: выбран сервер «${server.name}»")
            onSelect()
        },
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(18.dp),
        color = containerColor,
        border = BorderStroke(1.dp, borderColor),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(start = 10.dp, end = 8.dp, top = 10.dp, bottom = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(9.dp),
        ) {
            if (onEdit != null) {
                Surface(
                    onClick = {
                        AppLog.i("UI: редактор JSON сервера «${server.name}»")
                        onEdit()
                    },
                    shape = RoundedCornerShape(9.dp),
                    color = colors.surfaceContainerHigh,
                ) {
                    Box(
                        modifier = Modifier.size(30.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = SuiIcons.Edit,
                            contentDescription = s.editServerJson,
                            modifier = Modifier.size(16.dp),
                            tint = colors.primary,
                        )
                    }
                }
            }

            val flag = server.flagEmoji
            if (flag != null) {
                // Страна из remarks: флаг важнее служебной иконки выбора/глобуса.
                Surface(
                    modifier = Modifier.size(38.dp),
                    shape = RoundedCornerShape(11.dp),
                    color = if (selected) colors.primaryContainer else colors.surfaceContainerHigh,
                ) {
                    Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        Text(
                            text = flag,
                            style = OneBoxTheme.textStyles.headline1,
                        )
                    }
                }
            } else {
                IconTile(
                    icon = if (selected) SuiIcons.Check else SuiIcons.Globe,
                    tint = if (selected) colors.primary else colors.onSurfaceVariantSummary,
                    background = if (selected) colors.primaryContainer else colors.surfaceContainerHigh,
                    size = 38.dp,
                    iconSize = 19.dp,
                    corner = 11.dp,
                )
            }

            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(2.dp),
            ) {
                Text(
                    text = server.nameWithoutFlag.ifBlank { server.endpoint },
                    style = OneBoxTheme.textStyles.headline2,
                    color = colors.onSurfaceContainer,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Badge(server.protocol.displayName)
                    val transport = if (server.protocol.isDirect) {
                        // Freedom — прямое подключение, транспорта нет
                        "direct"
                    } else {
                        buildString {
                            append(server.network)
                            if (server.security != "none") append(" / ").append(server.security)
                        }
                    }
                    Text(
                        text = transport,
                        style = OneBoxTheme.textStyles.footnote2,
                        color = colors.onSurfaceContainerVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }

            PingControl(
                ping = ping,
                onPing = {
                    AppLog.i("UI: пинг сервера «${server.name}»")
                    onPing()
                },
            )

            if (onDelete != null) {
                IconButton(
                    onClick = {
                        AppLog.i("UI: удаление сервера «${server.name}»")
                        onDelete()
                    },
                ) {
                    Icon(
                        imageVector = SuiIcons.Trash,
                        contentDescription = s.deleteServer(server.name),
                        modifier = Modifier.size(20.dp),
                        tint = colors.onSurfaceContainerVariant,
                    )
                }
            }
        }
    }
}

/** Компактный индикатор пинга — кликабельная поверхность дизайн-кита. */
@Composable
private fun PingControl(ping: PingState?, onPing: () -> Unit) {
    val colors = OneBoxTheme.colorScheme
    val s = strings
    val inProgress = ping is PingState.InProgress

    Surface(
        onClick = onPing,
        enabled = !inProgress,
        shape = RoundedCornerShape(9.dp),
        color = colors.surfaceContainerHigh,
        modifier = Modifier.animateContentSize(),
    ) {
        AnimatedContent(
            targetState = ping,
            transitionSpec = {
                (
                    fadeIn(tween(durationMillis = 180)) +
                        scaleIn(
                            animationSpec = tween(durationMillis = 200),
                            initialScale = 0.82f,
                        )
                    ) togetherWith fadeOut(tween(durationMillis = 100))
            },
            label = "PingState",
        ) { state ->
            val label: String?
            val color: Color
            when (state) {
                is PingState.InProgress -> {
                    label = "…"
                    color = colors.primary
                }

                is PingState.Ok -> {
                    label = s.pingMs(state.millis)
                    color = colors.primary
                }

                is PingState.Failed -> {
                    label = s.pingFailed
                    color = colors.error
                }

                null -> {
                    // Пока пинга нет — только иконка на месте значения
                    label = null
                    color = colors.onSurfaceVariantSummary
                }
            }

            // Значение уже получено (мс или «нет») — иконку-волну не показываем,
            // оставляем только сам текст. Крестик у ошибки — часть статуса.
            val showValue = label != null
            val showActivityIcon = state == null
            val showFailedIcon = state is PingState.Failed

            Row(
                modifier = Modifier.padding(
                    horizontal = if (showValue) 10.dp else 9.dp,
                    vertical = 7.dp,
                ),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(5.dp),
            ) {
                if (state is PingState.InProgress) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(14.dp),
                        strokeWidth = 1.8.dp,
                    )
                } else if (showActivityIcon || showFailedIcon) {
                    Icon(
                        imageVector = if (showFailedIcon) SuiIcons.Close else SuiIcons.Activity,
                        contentDescription = null,
                        modifier = Modifier.size(14.dp),
                        tint = color,
                    )
                }
                if (showValue) {
                    Text(
                        text = label.orEmpty(),
                        style = OneBoxTheme.textStyles.footnote2,
                        color = color,
                    )
                }
            }
        }
    }
}
