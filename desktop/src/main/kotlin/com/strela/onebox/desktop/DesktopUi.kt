package com.strela.onebox.desktop

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.api.PingState
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.Subscription
import com.strela.sui.SuiTheme
import com.strela.sui.design.HorizontalDivider
import com.strela.sui.design.Icon
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.TextField
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.Badge
import com.strela.sui.kit.IconTile
import com.strela.sui.kit.SectionTitle
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.TimeUnit

/** Карточка секции настроек с заголовком. */
@Composable
fun SettingSection(
    title: String,
    icon: ImageVector,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Column(modifier) {
        SectionTitle(text = title, icon = icon)
        Spacer(Modifier.height(8.dp))
        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(18.dp),
            color = SuiTheme.colorScheme.surfaceContainer,
        ) {
            Column(Modifier.padding(vertical = 6.dp)) { content() }
        }
    }
}

/** Разделитель между строками карточки. */
@Composable
fun RowDivider() {
    HorizontalDivider(
        modifier = Modifier.padding(horizontal = 16.dp),
        color = SuiTheme.colorScheme.dividerLine.copy(alpha = 0.5f),
    )
}

/** Строка с переключателем. */
@Composable
fun SwitchSettingRow(
    title: String,
    subtitle: String? = null,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
) {
    val colors = SuiTheme.colorScheme
    Row(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 18.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f).padding(end = 12.dp)) {
            Text(
                text = title,
                style = SuiTheme.textStyles.body1,
                color = colors.onSurfaceContainer,
            )
            if (!subtitle.isNullOrBlank()) {
                Text(
                    text = subtitle,
                    style = SuiTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )
            }
        }
        com.strela.sui.design.Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
        )
    }
}

/** Подписанное поле ввода. */
@Composable
fun LabeledField(
    label: String,
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    placeholder: String = "",
    maxLines: Int = 1,
    height: Int = 0,
) {
    Column(modifier) {
        Text(
            text = label,
            style = SuiTheme.textStyles.footnote1,
            color = SuiTheme.colorScheme.onSurfaceContainerVariant,
            modifier = Modifier.padding(horizontal = 2.dp, vertical = 4.dp),
        )
        TextField(
            value = value,
            onValueChange = onValueChange,
            modifier = if (height > 0) Modifier.fillMaxWidth().height(height.dp) else Modifier.fillMaxWidth(),
            placeholder = placeholder,
            maxLines = maxLines,
        )
    }
}

/** Строка «подпись — значение» внутри карточки. */
@Composable
fun InfoRow(label: String, value: String) {
    val colors = SuiTheme.colorScheme
    Row(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 18.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = label,
            style = SuiTheme.textStyles.body2,
            color = colors.onSurfaceContainerVariant,
            modifier = Modifier.weight(1f),
        )
        Text(
            text = value,
            style = SuiTheme.textStyles.body2,
            color = colors.onSurfaceContainer,
        )
    }
}

/** Пинг-чип: результат, «…» во время проверки или «Пинг» до неё. */
@Composable
fun PingChip(ping: PingState?, onClick: (() -> Unit)? = null) {
    val colors = SuiTheme.colorScheme
    val (text, color) = when (ping) {
        null -> "Пинг" to colors.onSurfaceContainerVariant
        PingState.InProgress -> "…" to colors.warning
        is PingState.Ok -> "${ping.millis} мс" to colors.primary
        is PingState.Failed -> "Ошибка" to colors.error
    }
    val background = color.copy(alpha = 0.14f)
    if (onClick != null) {
        Surface(
            onClick = onClick,
            shape = RoundedCornerShape(8.dp),
            color = background,
        ) {
            Text(
                text = text,
                style = SuiTheme.textStyles.footnote2,
                color = color,
                modifier = Modifier.padding(horizontal = 9.dp, vertical = 4.dp),
            )
        }
    } else {
        Badge(text = text, color = color, background = background)
    }
}

/** Строка сервера: флаг, имя, протокол, адрес и пинг. */
@Composable
fun ServerRow(
    server: Server,
    active: Boolean,
    ping: PingState?,
    onClick: () -> Unit,
    onPing: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = SuiTheme.colorScheme
    Surface(
        onClick = onClick,
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(14.dp),
        color = if (active) colors.primaryContainer else colors.surfaceContainer,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 14.dp, vertical = 11.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            val flag = server.flagEmoji
            if (!flag.isNullOrBlank()) {
                Text(
                    text = flag,
                    style = SuiTheme.textStyles.headline2,
                    modifier = Modifier.width(34.dp),
                )
            } else {
                IconTile(
                    icon = SuiIcons.Server,
                    tint = if (active) colors.onPrimaryContainer else colors.onSurfaceContainerVariant,
                    background = if (active) colors.primary.copy(alpha = 0.18f) else colors.surfaceContainerHigh,
                    size = 34.dp,
                    iconSize = 17.dp,
                    corner = 10.dp,
                )
                Spacer(Modifier.width(10.dp))
            }

            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = server.nameWithoutFlag.ifBlank { server.endpoint },
                        style = SuiTheme.textStyles.headline2,
                        color = if (active) colors.onPrimaryContainer else colors.onSurfaceContainer,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f, fill = false),
                    )
                    if (active) {
                        Badge(
                            text = "АКТИВЕН",
                            modifier = Modifier.padding(start = 8.dp),
                            color = colors.onPrimaryContainer,
                            background = colors.primary.copy(alpha = 0.18f),
                        )
                    }
                }
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Text(
                        text = server.protocol.displayName,
                        style = SuiTheme.textStyles.footnote2,
                        color = if (active) colors.onPrimaryContainer else colors.primary,
                    )
                    Text(
                        text = server.endpoint,
                        style = SuiTheme.textStyles.footnote2,
                        color = colors.onSurfaceContainerVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }

            Spacer(Modifier.width(8.dp))
            PingChip(ping = ping, onClick = onPing)
        }
    }
}

/** Компактная карточка подписки. */
@Composable
fun SubscriptionCard(
    subscription: Subscription,
    active: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = SuiTheme.colorScheme
    Surface(
        onClick = onClick,
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(14.dp),
        color = if (active) colors.primaryContainer else colors.surfaceContainer,
    ) {
        Column(Modifier.padding(horizontal = 15.dp, vertical = 12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    text = subscription.title,
                    style = SuiTheme.textStyles.headline2,
                    color = if (active) colors.onPrimaryContainer else colors.onSurfaceContainer,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f),
                )
                if (active) {
                    Badge(
                        text = "АКТИВНА",
                        color = colors.onPrimaryContainer,
                        background = colors.primary.copy(alpha = 0.18f),
                    )
                }
            }
            Spacer(Modifier.height(3.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    text = "Серверов: ${subscription.servers.size}",
                    style = SuiTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )
                subscription.trafficSummary()?.let {
                    Text(
                        text = it,
                        style = SuiTheme.textStyles.footnote2,
                        color = colors.onSurfaceContainerVariant,
                    )
                }
            }
            subscription.expireAtMillis?.let { expires ->
                Text(
                    text = "до ${formatDate(expires)}",
                    style = SuiTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )
            }
        }
    }
}

/** Строка трафика подписки: «1,2 ГБ / 50 ГБ». */
fun Subscription.trafficSummary(): String? {
    val used = usedBytes ?: return null
    val limit = trafficLimitBytes
    return if (limit != null && limit > 0) {
        "${formatBytes(used)} / ${formatBytes(limit)}"
    } else {
        "${formatBytes(used)} использовано"
    }
}

fun formatBytes(bytes: Long): String {
    if (bytes < 1024) return "$bytes Б"
    val units = listOf("КБ", "МБ", "ГБ", "ТБ")
    var value = bytes.toDouble() / 1024
    var index = 0
    while (value >= 1024 && index < units.lastIndex) {
        value /= 1024
        index++
    }
    return String.format(Locale.getDefault(), "%.1f %s", value, units[index])
}

fun formatDuration(ms: Long): String {
    val total = TimeUnit.MILLISECONDS.toSeconds(ms)
    val hours = total / 3600
    val minutes = (total % 3600) / 60
    val seconds = total % 60
    return if (hours > 0) {
        String.format(Locale.getDefault(), "%d:%02d:%02d", hours, minutes, seconds)
    } else {
        String.format(Locale.getDefault(), "%02d:%02d", minutes, seconds)
    }
}

fun formatDate(millis: Long): String =
    SimpleDateFormat("dd.MM.yyyy", Locale.getDefault()).format(Date(millis))

fun describeMode(mode: com.strela.onebox.api.ConnectionMode?): String = when (mode) {
    com.strela.onebox.api.ConnectionMode.TUN -> "TUN"
    com.strela.onebox.api.ConnectionMode.PROXY -> "Proxy"
    com.strela.onebox.api.ConnectionMode.TUN_PLUS_PROXY -> "TUN + Proxy"
    null -> "—"
}

fun modeLabel(mode: com.strela.onebox.api.ConnectionMode): String = when (mode) {
    com.strela.onebox.api.ConnectionMode.TUN -> "TUN — весь трафик"
    com.strela.onebox.api.ConnectionMode.PROXY -> "Proxy — локальный SOCKS :10808"
    com.strela.onebox.api.ConnectionMode.TUN_PLUS_PROXY -> "TUN + Proxy"
}

fun ipTypeLabel(type: com.strela.onebox.api.IpType): String = when (type) {
    com.strela.onebox.api.IpType.AUTO -> "Авто"
    com.strela.onebox.api.IpType.IPV4 -> "Только IPv4"
    com.strela.onebox.api.IpType.IPV6 -> "Только IPv6"
}

/** Пустое состояние списка. */
@Composable
fun EmptyState(text: String, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier.fillMaxWidth().padding(vertical = 26.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Icon(
            imageVector = SuiIcons.Info,
            contentDescription = null,
            modifier = Modifier.size(22.dp),
            tint = SuiTheme.colorScheme.onSurfaceContainerVariant,
        )
        Spacer(Modifier.height(8.dp))
        Text(
            text = text,
            style = SuiTheme.textStyles.body2,
            color = SuiTheme.colorScheme.onSurfaceContainerVariant,
        )
    }
}
