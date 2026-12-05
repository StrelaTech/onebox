package com.strela.onebox.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.strela.onebox.log.AppLog
import com.strela.onebox.settings.LogRetention
import com.strela.onebox.settings.SettingsStore
import com.strela.onebox.ui.OneBoxTheme
import com.strela.onebox.ui.strings
import com.strela.sui.design.Icon
import com.strela.sui.design.IconButton
import com.strela.sui.design.SmallTopAppBar
import com.strela.sui.design.Text
import com.strela.sui.design.TextField
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.DropdownRow

/**
 * Экран «Расширенные»: тайм-аут простоя, лимиты TCP/UDP-соединений,
 * срок хранения журнала и IP-диапазоны, исключённые из туннеля.
 * Сетевые параметры применяются при следующем подключении.
 */
@Composable
fun AdvancedSettingsScreen(
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = OneBoxTheme.colorScheme
    val context = LocalContext.current
    val s = strings
    val options by SettingsStore.networkOptions.collectAsState()
    val retention by SettingsStore.logRetention.collectAsState()

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(colors.background),
    ) {
        SmallTopAppBar(
            title = s.advanced,
            navigationIcon = {
                IconButton(
                    onClick = {
                        AppLog.i("Расширенные настройки: закрыт экран")
                        onClose()
                    },
                ) {
                    Icon(
                        imageVector = SuiIcons.Close,
                        contentDescription = s.close,
                        modifier = Modifier.size(20.dp),
                    )
                }
            },
        )

        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 22.dp),
        ) {
            Text(
                text = s.advancedApplyHint,
                style = OneBoxTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.padding(vertical = 6.dp),
            )

            NetworkSection(title = s.advancedConnections, icon = SuiIcons.Timer) {
                NumberFieldRow(
                    icon = SuiIcons.Timer,
                    title = s.idleTimeout,
                    subtitle = s.idleTimeoutHint,
                    value = options.idleTimeoutSec.toString(),
                    onValueChange = { raw ->
                        raw.toIntOrNull()?.let { SettingsStore.setIdleTimeout(context, it) }
                    },
                )
                NumberFieldRow(
                    icon = SuiIcons.Gauge,
                    title = s.maxTcpConnections,
                    subtitle = s.maxTcpConnectionsHint,
                    value = options.mux.concurrency.toString(),
                    onValueChange = { raw ->
                        raw.toIntOrNull()?.let { SettingsStore.setMuxConcurrency(context, it) }
                    },
                )
                NumberFieldRow(
                    icon = SuiIcons.Gauge,
                    title = s.maxUdpConnections,
                    subtitle = s.maxUdpConnectionsHint,
                    value = options.mux.xudpConcurrency.toString(),
                    onValueChange = { raw ->
                        raw.toIntOrNull()?.let { SettingsStore.setMuxXudpConcurrency(context, it) }
                    },
                )
            }

            NetworkSection(title = s.logsStorage, icon = SuiIcons.Database) {
                val retentionOptions = listOf(
                    LogRetention.FOREVER to s.retentionForever,
                    LogRetention.DAYS1 to s.retention1d,
                    LogRetention.DAYS3 to s.retention3d,
                    LogRetention.DAYS7 to s.retention7d,
                    LogRetention.DAYS14 to s.retention14d,
                    LogRetention.DAYS30 to s.retention30d,
                )
                DropdownRow(
                    icon = SuiIcons.Clock,
                    title = s.logRetention,
                    subtitle = s.logRetentionHint,
                    selectedLabel = retentionOptions.firstOrNull { it.first == retention }?.second
                        ?: s.retention7d,
                    options = retentionOptions.map { (value, label) ->
                        label to {
                            AppLog.i("Расширенные настройки: хранение логов → $label")
                            SettingsStore.setLogRetention(context, value)
                        }
                    },
                )
            }

            NetworkSection(title = s.excludedRoutes, icon = SuiIcons.MapPin) {
                ExcludedRoutesField(
                    hint = s.excludedRoutesHint,
                    placeholder = s.excludedRoutesPlaceholder,
                    value = options.excludedRoutes,
                    onValueChange = { SettingsStore.setExcludedRoutes(context, it) },
                )
            }

            Spacer(Modifier.height(24.dp))
        }
    }
}

/**
 * Многострочное поле исключённых маршрутов. Черновик не привязан к
 * сохранённому значению ключом remember — иначе курсор прыгал бы в конец.
 */
@Composable
private fun ExcludedRoutesField(
    hint: String,
    placeholder: String,
    value: String,
    onValueChange: (String) -> Unit,
) {
    val colors = OneBoxTheme.colorScheme
    var draft by remember { mutableStateOf(value) }

    Column(modifier = Modifier.padding(horizontal = 18.dp, vertical = 12.dp)) {
        Text(
            text = hint,
            style = OneBoxTheme.textStyles.footnote2,
            color = colors.onSurfaceContainerVariant,
        )
        TextField(
            value = draft,
            onValueChange = {
                draft = it
                onValueChange(it)
            },
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = 10.dp),
            placeholder = placeholder,
            maxLines = 6,
        )
    }
}
