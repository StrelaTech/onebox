package com.strela.onebox.desktop

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.FragmentOptions
import com.strela.onebox.api.IpType
import com.strela.onebox.api.MuxOptions
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.PingMethod
import com.strela.onebox.api.PingOptions
import com.strela.sui.SuiTheme
import com.strela.sui.design.Button
import com.strela.sui.design.Icon
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.DropdownRow

/** Экран настроек: оформление, сеть, фрагментация, MUX, пинг, подписки. */
@Composable
fun SettingsScreen(
    snapshot: DesktopSettings,
    version: String,
    onTheme: (DesktopTheme) -> Unit,
    onFontScale: (Float) -> Unit,
    onMode: (ConnectionMode) -> Unit,
    onIpType: (IpType) -> Unit,
    onBlockAds: (Boolean) -> Unit,
    onKillSwitch: (Boolean) -> Unit,
    onNetwork: (Int, Int, String) -> Unit,
    onFragment: (FragmentOptions) -> Unit,
    onMux: (MuxOptions) -> Unit,
    onPing: (PingOptions) -> Unit,
    onUserAgent: (String) -> Unit,
    onSort: (ServerSort) -> Unit,
    onUpdateInterval: (UpdateInterval) -> Unit,
    onRefreshAll: () -> Unit,
    onAutoConnect: (Boolean) -> Unit,
) {
    val colors = SuiTheme.colorScheme

    var mtu by remember(snapshot.mtu) { mutableStateOf(snapshot.mtu.toString()) }
    var idle by remember(snapshot.idleTimeoutSec) { mutableStateOf(snapshot.idleTimeoutSec.toString()) }
    var routes by remember(snapshot.excludedRoutes) { mutableStateOf(snapshot.excludedRoutes) }

    var fragmentEnabled by remember(snapshot.fragment.enabled) { mutableStateOf(snapshot.fragment.enabled) }
    var fragmentPackets by remember(snapshot.fragment.packets) { mutableStateOf(snapshot.fragment.packets) }
    var fragmentLength by remember(snapshot.fragment.length) { mutableStateOf(snapshot.fragment.length) }
    var fragmentInterval by remember(snapshot.fragment.interval) { mutableStateOf(snapshot.fragment.interval) }

    var muxEnabled by remember(snapshot.mux.enabled) { mutableStateOf(snapshot.mux.enabled) }
    var muxConcurrency by remember(snapshot.mux.concurrency) { mutableStateOf(snapshot.mux.concurrency.toString()) }
    var muxXudp by remember(snapshot.mux.xudpConcurrency) { mutableStateOf(snapshot.mux.xudpConcurrency.toString()) }

    var pingTimeout by remember(snapshot.ping.timeoutMs) { mutableStateOf(snapshot.ping.timeoutMs.toString()) }
    var pingUrl by remember(snapshot.ping.testUrl) { mutableStateOf(snapshot.ping.testUrl) }

    var userAgent by remember(snapshot.subscriptionUserAgent) { mutableStateOf(snapshot.subscriptionUserAgent) }

    Column(
        modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(24.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(18.dp)) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(18.dp)) {
                SettingSection("Оформление", SuiIcons.Sun) {
                    DropdownRow(
                        icon = SuiIcons.Moon,
                        title = "Тема",
                        subtitle = "Системная, тёмная или светлая",
                        selectedLabel = themeLabel(snapshot.theme),
                        options = DesktopTheme.entries.map { entry ->
                            themeLabel(entry) to { onTheme(entry) }
                        },
                    )
                    RowDivider()
                    DropdownRow(
                        icon = SuiIcons.Scale,
                        title = "Размер текста",
                        selectedLabel = fontScaleLabel(snapshot.fontScale),
                        options = listOf(
                            "Мелкий" to { onFontScale(FontScale.SMALL) },
                            "Обычный" to { onFontScale(FontScale.NORMAL) },
                            "Крупный" to { onFontScale(FontScale.LARGE) },
                            "Очень крупный" to { onFontScale(FontScale.HUGE) },
                        ),
                    )
                }

                SettingSection("Подключение", SuiIcons.Power) {
                    DropdownRow(
                        icon = SuiIcons.Zap,
                        title = "Режим",
                        subtitle = "Как направлять трафик",
                        selectedLabel = modeLabel(snapshot.mode),
                        options = ConnectionMode.entries.map { entry ->
                            modeLabel(entry) to { onMode(entry) }
                        },
                    )
                    RowDivider()
                    DropdownRow(
                        icon = SuiIcons.Globe,
                        title = "Тип IP",
                        subtitle = "Семейство адресов в туннеле",
                        selectedLabel = ipTypeLabel(snapshot.ipType),
                        options = IpType.entries.map { entry ->
                            ipTypeLabel(entry) to { onIpType(entry) }
                        },
                    )
                    RowDivider()
                    SwitchSettingRow(
                        title = "Блокировать рекламу и трекеры",
                        subtitle = "Правила блокировки в конфиге ядра",
                        checked = snapshot.blockAds,
                        onCheckedChange = onBlockAds,
                    )
                    RowDivider()
                    SwitchSettingRow(
                        title = "Kill Switch",
                        subtitle = "Блокировать трафик при обрыве туннеля",
                        checked = snapshot.killSwitch,
                        onCheckedChange = onKillSwitch,
                    )
                    RowDivider()
                    SwitchSettingRow(
                        title = "Автоподключение при запуске",
                        subtitle = "Подключаться к активному серверу сразу после старта",
                        checked = snapshot.autoConnect,
                        onCheckedChange = onAutoConnect,
                    )
                }

                SettingSection("Пинг", SuiIcons.Activity) {
                    DropdownRow(
                        icon = SuiIcons.Gauge,
                        title = "Метод",
                        subtitle = "Десктопное ядро проверяет TCP-соединение",
                        selectedLabel = pingMethodLabel(snapshot.ping.method),
                        options = PingMethod.entries.map { method ->
                            pingMethodLabel(method) to {
                                onPing(snapshot.ping.copy(method = method))
                            }
                        },
                    )
                    RowDivider()
                    Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            LabeledField(
                                label = "Тайм-аут, мс",
                                value = pingTimeout,
                                onValueChange = { value -> pingTimeout = value.filter(Char::isDigit).take(5) },
                                modifier = Modifier.weight(1f),
                            )
                            BoxWidth(150) {
                                Column {
                                    Spacer(Modifier.height(26.dp))
                                    Text(
                                        text = "100–30000",
                                        style = SuiTheme.textStyles.footnote2,
                                        color = colors.onSurfaceContainerVariant,
                                    )
                                }
                            }
                        }
                        LabeledField(
                            label = "URL для HTTP-проб",
                            value = pingUrl,
                            onValueChange = { pingUrl = it },
                            modifier = Modifier.padding(top = 8.dp),
                        )
                        ApplyButton(
                            onClick = {
                                onPing(
                                    snapshot.ping.copy(
                                        timeoutMs = pingTimeout.toLongOrNull() ?: snapshot.ping.timeoutMs,
                                        testUrl = pingUrl.trim().ifBlank { PingOptions.DEFAULT_TEST_URL },
                                    ),
                                )
                            },
                            modifier = Modifier.padding(top = 10.dp),
                        )
                    }
                }
            }

            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(18.dp)) {
                SettingSection("Сеть", SuiIcons.Wifi) {
                    Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            LabeledField(
                                label = "MTU",
                                value = mtu,
                                onValueChange = { value -> mtu = value.filter(Char::isDigit).take(5) },
                                modifier = Modifier.weight(1f),
                                placeholder = NetworkOptions.DEFAULT_MTU.toString(),
                            )
                            LabeledField(
                                label = "Простой, с",
                                value = idle,
                                onValueChange = { value -> idle = value.filter(Char::isDigit).take(6) },
                                modifier = Modifier.weight(1f),
                                placeholder = NetworkOptions.DEFAULT_IDLE_TIMEOUT_SEC.toString(),
                            )
                        }
                        LabeledField(
                            label = "Исключённые маршруты (CIDR через запятую)",
                            value = routes,
                            onValueChange = { routes = it },
                            modifier = Modifier.padding(top = 8.dp),
                            placeholder = "10.0.0.0/8, 192.168.0.0/16",
                        )
                        ApplyButton(
                            onClick = {
                                onNetwork(
                                    mtu.toIntOrNull() ?: snapshot.mtu,
                                    idle.toIntOrNull() ?: snapshot.idleTimeoutSec,
                                    routes,
                                )
                            },
                            modifier = Modifier.padding(top = 10.dp),
                        )
                    }
                }

                SettingSection("Фрагментация TLS", SuiIcons.Shield) {
                    SwitchSettingRow(
                        title = "Включить фрагментацию",
                        subtitle = "Обход DPI: freedom-аутбаунд с fragment",
                        checked = fragmentEnabled,
                        onCheckedChange = { fragmentEnabled = it },
                    )
                    RowDivider()
                    Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
                        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            LabeledField(
                                label = "Пакеты",
                                value = fragmentPackets,
                                onValueChange = { fragmentPackets = it },
                                modifier = Modifier.weight(1f),
                            )
                            LabeledField(
                                label = "Длина",
                                value = fragmentLength,
                                onValueChange = { fragmentLength = it },
                                modifier = Modifier.weight(1f),
                            )
                            LabeledField(
                                label = "Интервал",
                                value = fragmentInterval,
                                onValueChange = { fragmentInterval = it },
                                modifier = Modifier.weight(1f),
                            )
                        }
                        ApplyButton(
                            onClick = {
                                onFragment(
                                    FragmentOptions(
                                        enabled = fragmentEnabled,
                                        packets = fragmentPackets.trim().ifBlank { FragmentOptions().packets },
                                        length = fragmentLength.trim().ifBlank { FragmentOptions().length },
                                        interval = fragmentInterval.trim().ifBlank { FragmentOptions().interval },
                                    ),
                                )
                            },
                            modifier = Modifier.padding(top = 10.dp),
                        )
                    }
                }

                SettingSection("MUX", SuiIcons.Database) {
                    SwitchSettingRow(
                        title = "Мультиплексирование",
                        subtitle = "Несколько соединений в одном канале",
                        checked = muxEnabled,
                        onCheckedChange = { muxEnabled = it },
                    )
                    RowDivider()
                    Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
                        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            LabeledField(
                                label = "Соединений",
                                value = muxConcurrency,
                                onValueChange = { value -> muxConcurrency = value.filter(Char::isDigit).take(4) },
                                modifier = Modifier.weight(1f),
                            )
                            LabeledField(
                                label = "XUDP",
                                value = muxXudp,
                                onValueChange = { value -> muxXudp = value.filter(Char::isDigit).take(4) },
                                modifier = Modifier.weight(1f),
                            )
                        }
                        ApplyButton(
                            onClick = {
                                onMux(
                                    MuxOptions(
                                        enabled = muxEnabled,
                                        concurrency = (muxConcurrency.toIntOrNull() ?: 8).coerceIn(1, 1024),
                                        xudpConcurrency = (muxXudp.toIntOrNull() ?: 16).coerceIn(1, 1024),
                                    ),
                                )
                            },
                            modifier = Modifier.padding(top = 10.dp),
                        )
                    }
                }

                SettingSection("Подписки", SuiIcons.Bookmark) {
                    Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
                        LabeledField(
                            label = "User-Agent запросов",
                            value = userAgent,
                            onValueChange = { userAgent = it },
                        )
                        ApplyButton(
                            onClick = { onUserAgent(userAgent) },
                            modifier = Modifier.padding(top = 10.dp),
                        )
                    }
                    RowDivider()
                    DropdownRow(
                        icon = SuiIcons.Filter,
                        title = "Сортировка серверов",
                        selectedLabel = sortLabel(snapshot.serverSort),
                        options = ServerSort.entries.map { sort ->
                            sortLabel(sort) to { onSort(sort) }
                        },
                    )
                    RowDivider()
                    DropdownRow(
                        icon = SuiIcons.Timer,
                        title = "Автообновление",
                        subtitle = "Периодически обновлять подписки по URL",
                        selectedLabel = updateIntervalLabel(snapshot.updateInterval),
                        options = UpdateInterval.entries.map { interval ->
                            updateIntervalLabel(interval) to { onUpdateInterval(interval) }
                        },
                    )
                    RowDivider()
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(horizontal = 18.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(Modifier.weight(1f)) {
                            Text(
                                text = "Обновить все подписки",
                                style = SuiTheme.textStyles.body1,
                                color = colors.onSurfaceContainer,
                            )
                            Text(
                                text = "Скачать свежие списки серверов",
                                style = SuiTheme.textStyles.footnote2,
                                color = colors.onSurfaceContainerVariant,
                            )
                        }
                        Button(onClick = onRefreshAll) {
                            Icon(SuiIcons.Refresh, null, Modifier.size(17.dp))
                            Text("Обновить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                        }
                    }
                }

                SettingSection("О программе", SuiIcons.Info) {
                    InfoRow("Приложение", "OneBox 26.1.1")
                    RowDivider()
                    InfoRow("Ядро", "xray $version")
                    RowDivider()
                    InfoRow("Платформа", System.getProperty("os.name").orEmpty())
                }
            }
        }
        Spacer(Modifier.height(8.dp))
    }
}

@Composable
private fun ApplyButton(onClick: () -> Unit, modifier: Modifier = Modifier) {
    Button(onClick = onClick, modifier = modifier) {
        Icon(SuiIcons.Check, null, Modifier.size(17.dp))
        Text("Применить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
    }
}

@Composable
private fun BoxWidth(width: Int, content: @Composable () -> Unit) {
    Column(Modifier.width(width.dp)) { content() }
}

private fun themeLabel(theme: DesktopTheme): String = when (theme) {
    DesktopTheme.SYSTEM -> "Системная"
    DesktopTheme.DARK -> "Тёмная"
    DesktopTheme.LIGHT -> "Светлая"
}

private fun fontScaleLabel(scale: Float): String = when {
    scale <= FontScale.SMALL + 0.01f -> "Мелкий"
    scale >= FontScale.HUGE - 0.01f -> "Очень крупный"
    scale >= FontScale.LARGE - 0.01f -> "Крупный"
    else -> "Обычный"
}

private fun pingMethodLabel(method: PingMethod): String = when (method) {
    PingMethod.PROXY_GET -> "HTTP GET через ядро"
    PingMethod.PROXY_HEAD -> "HTTP HEAD через ядро"
    PingMethod.TCP -> "TCP-хендшейк"
    PingMethod.ICMP -> "ICMP-эхо"
}

private fun sortLabel(sort: ServerSort): String = when (sort) {
    ServerSort.SUBSCRIPTION -> "Как в подписке"
    ServerSort.PING -> "По пингу"
    ServerSort.NAME -> "По имени"
}

private fun updateIntervalLabel(interval: UpdateInterval): String = when (interval) {
    UpdateInterval.NEVER -> "Никогда"
    UpdateInterval.MIN30 -> "Каждые 30 минут"
    UpdateInterval.MIN60 -> "Каждый час"
    UpdateInterval.H2 -> "Каждые 2 часа"
    UpdateInterval.H6 -> "Каждые 6 часов"
    UpdateInterval.H12 -> "Каждые 12 часов"
    UpdateInterval.H24 -> "Раз в сутки"
}
