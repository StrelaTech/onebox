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
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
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
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.DesktopPlatformContext
import com.strela.onebox.api.IpType
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.api.VpnStatus
import com.strela.sui.SuiTheme
import com.strela.sui.design.Button
import com.strela.sui.design.Card
import com.strela.sui.design.CircularProgressIndicator
import com.strela.sui.design.HorizontalDivider
import com.strela.sui.design.Icon
import com.strela.sui.design.SmallTopAppBar
import com.strela.sui.design.SuiDialog
import com.strela.sui.design.Surface
import com.strela.sui.design.Switch
import com.strela.sui.design.Text
import com.strela.sui.design.TextField
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.Badge
import com.strela.sui.kit.DropdownRow
import com.strela.sui.kit.IconTile
import com.strela.sui.kit.InlineMessage
import com.strela.sui.kit.SectionTitle
import java.util.concurrent.TimeUnit
import javax.swing.JFileChooser
import javax.swing.filechooser.FileNameExtensionFilter
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** Экраны приложения. */
private enum class Screen { Connect, Servers, Logs, Settings }

/** Состояние диалога редактирования профиля. */
private data class ProfileEditor(
    val originalName: String?,
    val name: String,
    val json: String,
)

/**
 * Десктопный интерфейс OneBox на дизайн-ките SUI.
 *
 * Тот же фасад [VpnConnector], что и в Android-приложении: UI не знает о ядре.
 * Слева — навигация, сверху — статус, экраны — «Подключение», «Серверы»,
 * «Журнал» и «Настройки».
 */
@Composable
fun DesktopApp(store: DesktopProfileStore) {
    val status by VpnConnector.status.collectAsState()
    val traffic by VpnConnector.traffic.collectAsState()
    val version by VpnConnector.version.collectAsState()
    val since by VpnConnector.connectedSince.collectAsState()

    var screen by remember { mutableStateOf(Screen.Connect) }
    var snapshot by remember { mutableStateOf(store.snapshot()) }
    var editor by remember { mutableStateOf<ProfileEditor?>(null) }
    var killSwitch by remember { mutableStateOf(false) }
    var now by remember { mutableStateOf(System.currentTimeMillis()) }

    val scope = rememberCoroutineScope()
    val colors = SuiTheme.colorScheme

    LaunchedEffect(Unit) {
        while (true) {
            now = System.currentTimeMillis()
            delay(1000)
        }
    }

    fun reload() {
        snapshot = store.snapshot()
    }

    fun runAction(block: () -> Unit) {
        scope.launch(Dispatchers.IO) {
            runCatching(block).onFailure { error ->
                DesktopLog.append("[error] ${error.message ?: error::class.simpleName}")
            }
        }
    }

    val running = status is VpnStatus.Running || status is VpnStatus.Starting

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

            Box(Modifier.weight(1f).fillMaxWidth()) {
                when (screen) {
                    Screen.Connect -> ConnectScreen(
                        status = status,
                        running = running,
                        profileName = snapshot.profiles.getOrNull(snapshot.activeIndex)?.name,
                        mode = VpnConnector.connectionMode(),
                        version = version,
                        elapsedMs = since?.let { (now - it).coerceAtLeast(0L) },
                        trafficSent = traffic.sentBytes,
                        trafficReceived = traffic.receivedBytes,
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
                    )

                    Screen.Servers -> ServersScreen(
                        snapshot = snapshot,
                        onSelect = { index ->
                            store.selectProfile(index)
                            reload()
                        },
                        onAdd = { editor = ProfileEditor(null, "", "") },
                        onEdit = { index ->
                            snapshot.profiles.getOrNull(index)?.let { profile ->
                                editor = ProfileEditor(profile.name, profile.name, profile.json)
                            }
                        },
                        onDelete = { index ->
                            store.deleteProfile(index)
                            reload()
                        },
                        onUse = { index ->
                            store.selectProfile(index)
                            reload()
                            screen = Screen.Connect
                        },
                    )

                    Screen.Logs -> LogsScreen()

                    Screen.Settings -> SettingsScreen(
                        snapshot = snapshot,
                        killSwitch = killSwitch,
                        onKillSwitch = { enabled ->
                            killSwitch = enabled
                            runAction {
                                if (enabled) {
                                    VpnConnector.startKillSwitch(DesktopPlatformContext)
                                } else {
                                    VpnConnector.stopKillSwitch(DesktopPlatformContext)
                                }
                            }
                        },
                        onSave = { mode, blockAds, mtu, ipType, excluded ->
                            runCatching {
                                store.updateSettings(mode, blockAds, mtu, ipType, excluded)
                                VpnConnector.refreshFromProfile()
                                DesktopLog.append("[info] настройки сохранены")
                            }.onFailure { error ->
                                DesktopLog.append("[error] ${error.message}")
                            }
                            reload()
                        },
                    )
                }
            }
        }
    }

    editor?.let { current ->
        ProfileEditorDialog(
            editor = current,
            onDismiss = { editor = null },
            onSave = { name, json ->
                runCatching {
                    store.saveProfile(current.originalName, name, json)
                }.onSuccess {
                    editor = null
                    reload()
                }.onFailure { error ->
                    DesktopLog.append("[error] ${error.message}")
                }
            },
        )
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
    profileName: String?,
    mode: ConnectionMode?,
    version: String,
    elapsedMs: Long?,
    trafficSent: Long,
    trafficReceived: Long,
    onToggle: () -> Unit,
    onOpenServers: () -> Unit,
) {
    val colors = SuiTheme.colorScheme
    val (title, color) = when (status) {
        VpnStatus.Stopped -> "Не подключено" to colors.onBackground
        VpnStatus.Starting -> "Подключение…" to colors.warning
        VpnStatus.Running -> "Подключено" to colors.primary
        is VpnStatus.Error -> "Ошибка" to colors.error
    }

    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Card(
            modifier = Modifier.width(520.dp),
            insideMargin = PaddingValues(horizontal = 40.dp, vertical = 36.dp),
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
                text = profileName?.let { "Профиль: $it" } ?: "Профиль не выбран",
                style = SuiTheme.textStyles.body2,
                color = if (status is VpnStatus.Error) colors.error else colors.onSurfaceContainerVariant,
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

            Spacer(Modifier.height(24.dp))
            Button(
                onClick = onToggle,
                modifier = Modifier.width(240.dp).align(Alignment.CenterHorizontally),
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
            Button(
                onClick = onOpenServers,
                modifier = Modifier.width(240.dp).align(Alignment.CenterHorizontally),
            ) {
                Icon(
                    imageVector = SuiIcons.Globe,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp),
                )
                Text(
                    text = "Выбрать сервер",
                    style = SuiTheme.textStyles.button,
                    modifier = Modifier.padding(start = 8.dp),
                )
            }

            Spacer(Modifier.height(24.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Text(
                    text = "Режим: ${describeMode(mode)}",
                    style = SuiTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )
                Text(
                    text = "Время: ${elapsedMs?.let(::formatDuration) ?: "—"}",
                    style = SuiTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )
            }
            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                InlineMessage(
                    text = "↑ ${formatBytes(trafficSent)}",
                    icon = SuiIcons.ArrowUp,
                    color = colors.onSurfaceContainerVariant,
                )
                InlineMessage(
                    text = "↓ ${formatBytes(trafficReceived)}",
                    icon = SuiIcons.ArrowDown,
                    color = colors.onSurfaceContainerVariant,
                )
            }

            if (status is VpnStatus.Error) {
                Spacer(Modifier.height(16.dp))
                InlineMessage(
                    text = status.message,
                    icon = SuiIcons.Alert,
                    color = colors.error,
                )
            }

            Spacer(Modifier.height(18.dp))
            Text(
                text = "Ядро: xray $version",
                style = SuiTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.align(Alignment.CenterHorizontally),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

// ── Серверы ─────────────────────────────────────────────────────────────────

@Composable
private fun ServersScreen(
    snapshot: DesktopSettings,
    onSelect: (Int) -> Unit,
    onAdd: () -> Unit,
    onEdit: (Int) -> Unit,
    onDelete: (Int) -> Unit,
    onUse: (Int) -> Unit,
) {
    val colors = SuiTheme.colorScheme
    var selected by remember(snapshot.activeIndex) {
        mutableStateOf(snapshot.activeIndex.coerceAtLeast(0))
    }

    Row(
        modifier = Modifier.fillMaxSize().padding(28.dp),
        horizontalArrangement = Arrangement.spacedBy(22.dp),
    ) {
        Column(Modifier.weight(1f).fillMaxHeight()) {
            SectionTitle(text = "Профили", icon = SuiIcons.Server)
            Spacer(Modifier.height(6.dp))
            Text(
                text = "JSON-конфиги xray-core. Активный профиль используется для подключения.",
                style = SuiTheme.textStyles.body2,
                color = colors.onBackgroundVariant,
            )
            Spacer(Modifier.height(14.dp))

            if (snapshot.profiles.isEmpty()) {
                Card(Modifier.fillMaxWidth()) {
                    Text(
                        text = "Профилей пока нет. Добавьте JSON-конфиг xray.",
                        style = SuiTheme.textStyles.body1,
                        color = colors.onSurfaceContainerVariant,
                    )
                    Spacer(Modifier.height(12.dp))
                    Button(onClick = onAdd) {
                        Icon(SuiIcons.Plus, null, Modifier.size(18.dp))
                        Text("Добавить профиль", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 8.dp))
                    }
                }
            } else {
                LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    itemsIndexed(snapshot.profiles) { index, profile ->
                        val active = index == snapshot.activeIndex
                        val isSelected = index == selected
                        Surface(
                            onClick = { selected = index },
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(14.dp),
                            color = when {
                                active -> colors.primaryContainer
                                isSelected -> colors.surfaceContainerHigh
                                else -> colors.surfaceContainer
                            },
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 16.dp, vertical = 13.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                IconTile(
                                    icon = SuiIcons.Server,
                                    tint = if (active) colors.onPrimaryContainer else colors.onSurfaceContainerVariant,
                                    background = if (active) colors.primary.copy(alpha = 0.18f) else colors.surfaceContainerHigh,
                                    size = 38.dp,
                                    iconSize = 19.dp,
                                    corner = 12.dp,
                                )
                                Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Text(
                                            text = profile.name,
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
                                            )
                                        }
                                    }
                                    Text(
                                        text = profileSummary(profile.json),
                                        style = SuiTheme.textStyles.footnote2,
                                        color = colors.onSurfaceContainerVariant,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        Column(
            modifier = Modifier.width(180.dp).fillMaxHeight(),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Button(onClick = onAdd, modifier = Modifier.fillMaxWidth()) {
                Icon(SuiIcons.Plus, null, Modifier.size(18.dp))
                Text("Добавить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
            Button(
                onClick = { onEdit(selected) },
                enabled = snapshot.profiles.indices.contains(selected),
                modifier = Modifier.fillMaxWidth(),
            ) {
                Icon(SuiIcons.Edit, null, Modifier.size(18.dp))
                Text("Изменить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
            Button(
                onClick = { onDelete(selected) },
                enabled = snapshot.profiles.indices.contains(selected),
                modifier = Modifier.fillMaxWidth(),
            ) {
                Icon(SuiIcons.Trash, null, Modifier.size(18.dp))
                Text("Удалить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
            Spacer(Modifier.height(6.dp))
            Button(
                onClick = { onUse(selected) },
                enabled = snapshot.profiles.indices.contains(selected),
                modifier = Modifier.fillMaxWidth(),
            ) {
                Icon(SuiIcons.Check, null, Modifier.size(18.dp))
                Text("Использовать", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
        }
    }
}

@Composable
private fun ProfileEditorDialog(
    editor: ProfileEditor,
    onDismiss: () -> Unit,
    onSave: (String, String) -> Unit,
) {
    val colors = SuiTheme.colorScheme
    var name by remember(editor) { mutableStateOf(editor.name) }
    var json by remember(editor) { mutableStateOf(editor.json) }
    var error by remember(editor) { mutableStateOf<String?>(null) }

    SuiDialog(
        title = if (editor.originalName == null) "Новый профиль" else "Профиль",
        onDismissRequest = onDismiss,
        modifier = Modifier.width(640.dp),
    ) {
        Text(
            text = "Имя профиля",
            style = SuiTheme.textStyles.footnote1,
            color = colors.onBackgroundVariant,
        )
        Spacer(Modifier.height(5.dp))
        TextField(
            value = name,
            onValueChange = { name = it },
            modifier = Modifier.fillMaxWidth(),
            placeholder = "Например, Нидерланды",
        )

        Spacer(Modifier.height(14.dp))
        Text(
            text = "JSON-конфиг xray",
            style = SuiTheme.textStyles.footnote1,
            color = colors.onBackgroundVariant,
        )
        Spacer(Modifier.height(5.dp))
        TextField(
            value = json,
            onValueChange = { json = it },
            modifier = Modifier.fillMaxWidth().height(280.dp),
            placeholder = "{ \"outbounds\": [ ... ] }",
            maxLines = 14,
        )

        error?.let {
            Spacer(Modifier.height(10.dp))
            InlineMessage(text = it, icon = SuiIcons.Alert, color = colors.error)
        }

        Spacer(Modifier.height(16.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Button(onClick = {
                val chooser = JFileChooser().apply {
                    fileFilter = FileNameExtensionFilter("JSON-конфиг", "json", "txt")
                }
                if (chooser.showOpenDialog(null) == JFileChooser.APPROVE_OPTION) {
                    runCatching {
                        json = java.nio.file.Files.readString(chooser.selectedFile.toPath())
                        if (name.isBlank()) {
                            name = chooser.selectedFile.nameWithoutExtension
                        }
                        error = null
                    }.onFailure { error = it.message }
                }
            }) {
                Icon(SuiIcons.Upload, null, Modifier.size(18.dp))
                Text("Из файла", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
            Spacer(Modifier.weight(1f))
            Button(onClick = onDismiss) {
                Text("Отмена", style = SuiTheme.textStyles.button)
            }
            Button(onClick = {
                when {
                    name.isBlank() -> error = "Укажите имя профиля"
                    json.isBlank() -> error = "Вставьте JSON-конфиг"
                    else -> onSave(name.trim(), json.trim())
                }
            }) {
                Text("Сохранить", style = SuiTheme.textStyles.button)
            }
        }
    }
}

// ── Журнал ──────────────────────────────────────────────────────────────────

@Composable
private fun LogsScreen() {
    val colors = SuiTheme.colorScheme
    val lines = DesktopLog.lines
    val listState = rememberLazyListState()

    LaunchedEffect(lines.size) {
        if (lines.isNotEmpty()) {
            listState.scrollToItem(lines.lastIndex)
        }
    }

    Column(Modifier.fillMaxSize().padding(28.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            SectionTitle(text = "Журнал", icon = SuiIcons.Terminal, modifier = Modifier.weight(1f))
            Button(onClick = { DesktopLog.clear() }) {
                Icon(SuiIcons.Trash, null, Modifier.size(18.dp))
                Text("Очистить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
        }
        Spacer(Modifier.height(14.dp))

        Surface(
            modifier = Modifier.fillMaxSize(),
            shape = RoundedCornerShape(16.dp),
            color = colors.surfaceContainer,
        ) {
            if (lines.isEmpty()) {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text(
                        text = "Журнал пуст",
                        style = SuiTheme.textStyles.body2,
                        color = colors.onSurfaceContainerVariant,
                    )
                }
            } else {
                LazyColumn(
                    state = listState,
                    modifier = Modifier.fillMaxSize().padding(horizontal = 16.dp, vertical = 12.dp),
                    verticalArrangement = Arrangement.spacedBy(2.dp),
                ) {
                    itemsIndexed(lines) { _, line ->
                        Text(
                            text = line,
                            style = SuiTheme.textStyles.footnote2.copy(fontFamily = FontFamily.Monospace),
                            color = if (line.contains("[error]", ignoreCase = true)) {
                                colors.error
                            } else {
                                colors.onSurfaceContainer
                            },
                        )
                    }
                }
            }
        }
    }
}

// ── Настройки ───────────────────────────────────────────────────────────────

@Composable
private fun SettingsScreen(
    snapshot: DesktopSettings,
    killSwitch: Boolean,
    onKillSwitch: (Boolean) -> Unit,
    onSave: (ConnectionMode, Boolean, Int, IpType, String) -> Unit,
) {
    val colors = SuiTheme.colorScheme
    var mode by remember(snapshot.mode) { mutableStateOf(snapshot.mode) }
    var ipType by remember(snapshot.ipType) { mutableStateOf(snapshot.ipType) }
    var blockAds by remember(snapshot.blockAds) { mutableStateOf(snapshot.blockAds) }
    var mtu by remember(snapshot.mtu) { mutableStateOf(snapshot.mtu.toString()) }
    var routes by remember(snapshot.excludedRoutes) { mutableStateOf(snapshot.excludedRoutes) }

    Column(
        modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(28.dp),
    ) {
        SectionTitle(text = "Подключение", icon = SuiIcons.SettingsOutline)
        Spacer(Modifier.height(10.dp))

        Card(
            modifier = Modifier.fillMaxWidth(0.72f),
            insideMargin = PaddingValues(0.dp),
        ) {
            DropdownRow(
                icon = SuiIcons.Zap,
                title = "Режим",
                subtitle = "Как направлять трафик",
                selectedLabel = modeLabel(mode),
                options = ConnectionMode.entries.map { entry ->
                    modeLabel(entry) to { mode = entry }
                },
            )
            HorizontalDivider(color = colors.dividerLine.copy(alpha = 0.5f))
            DropdownRow(
                icon = SuiIcons.Globe,
                title = "Тип IP",
                subtitle = "Семейство адресов в туннеле",
                selectedLabel = ipTypeLabel(ipType),
                options = IpType.entries.map { entry ->
                    ipTypeLabel(entry) to { ipType = entry }
                },
            )
        }

        Spacer(Modifier.height(16.dp))
        SectionTitle(text = "Сеть", icon = SuiIcons.Wifi)
        Spacer(Modifier.height(10.dp))
        Card(modifier = Modifier.fillMaxWidth(0.72f)) {
            Text("MTU", style = SuiTheme.textStyles.footnote1, color = colors.onSurfaceContainerVariant)
            Spacer(Modifier.height(5.dp))
            TextField(
                value = mtu,
                onValueChange = { value -> mtu = value.filter { it.isDigit() }.take(5) },
                modifier = Modifier.fillMaxWidth(),
                placeholder = NetworkOptions.DEFAULT_MTU.toString(),
            )
            Spacer(Modifier.height(14.dp))
            Text(
                text = "Исключённые маршруты (CIDR через запятую)",
                style = SuiTheme.textStyles.footnote1,
                color = colors.onSurfaceContainerVariant,
            )
            Spacer(Modifier.height(5.dp))
            TextField(
                value = routes,
                onValueChange = { routes = it },
                modifier = Modifier.fillMaxWidth(),
                placeholder = "10.0.0.0/8, 192.168.0.0/16",
            )
        }

        Spacer(Modifier.height(16.dp))
        SectionTitle(text = "Приватность", icon = SuiIcons.Shield)
        Spacer(Modifier.height(10.dp))
        Card(modifier = Modifier.fillMaxWidth(0.72f)) {
            SettingSwitchRow(
                title = "Блокировать рекламу и трекеры",
                subtitle = "Правила блокировки в конфиге ядра",
                checked = blockAds,
                onCheckedChange = { blockAds = it },
            )
            Spacer(Modifier.height(10.dp))
            HorizontalDivider(color = colors.dividerLine.copy(alpha = 0.5f))
            Spacer(Modifier.height(10.dp))
            SettingSwitchRow(
                title = "Kill Switch",
                subtitle = "Блокировать трафик при обрыве туннеля",
                checked = killSwitch,
                onCheckedChange = onKillSwitch,
            )
        }

        Spacer(Modifier.height(20.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Button(onClick = {
                val parsedMtu = mtu.toIntOrNull() ?: snapshot.mtu
                onSave(mode, blockAds, parsedMtu, ipType, routes)
            }) {
                Icon(SuiIcons.Check, null, Modifier.size(18.dp))
                Text("Сохранить настройки", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
            Text(
                text = "MTU: ${NetworkOptions.MIN_MTU}–${NetworkOptions.MAX_MTU}",
                style = SuiTheme.textStyles.footnote2,
                color = colors.onBackgroundVariant,
                modifier = Modifier.align(Alignment.CenterVertically),
            )
        }
    }
}

@Composable
private fun SettingSwitchRow(
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
) {
    val colors = SuiTheme.colorScheme
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(
                text = title,
                style = SuiTheme.textStyles.body1,
                color = colors.onSurfaceContainer,
            )
            Text(
                text = subtitle,
                style = SuiTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
            )
        }
        Switch(checked = checked, onCheckedChange = onCheckedChange)
    }
}

// ── Утилиты ─────────────────────────────────────────────────────────────────

private fun describeMode(mode: ConnectionMode?): String = when (mode) {
    ConnectionMode.TUN -> "TUN"
    ConnectionMode.PROXY -> "Proxy"
    ConnectionMode.TUN_PLUS_PROXY -> "TUN + Proxy"
    null -> "—"
}

private fun modeLabel(mode: ConnectionMode): String = when (mode) {
    ConnectionMode.TUN -> "TUN — весь трафик"
    ConnectionMode.PROXY -> "Proxy — локальный SOCKS :10808"
    ConnectionMode.TUN_PLUS_PROXY -> "TUN + Proxy"
}

private fun ipTypeLabel(type: IpType): String = when (type) {
    IpType.AUTO -> "Авто"
    IpType.IPV4 -> "Только IPv4"
    IpType.IPV6 -> "Только IPv6"
}

private fun formatDuration(ms: Long): String {
    val total = TimeUnit.MILLISECONDS.toSeconds(ms)
    val hours = total / 3600
    val minutes = (total % 3600) / 60
    val seconds = total % 60
    return if (hours > 0) {
        "%d:%02d:%02d".format(hours, minutes, seconds)
    } else {
        "%02d:%02d".format(minutes, seconds)
    }
}

private fun formatBytes(bytes: Long): String {
    if (bytes < 1024) return "$bytes Б"
    val units = listOf("КБ", "МБ", "ГБ", "ТБ")
    var value = bytes.toDouble() / 1024
    var index = 0
    while (value >= 1024 && index < units.lastIndex) {
        value /= 1024
        index++
    }
    return "%.1f %s".format(value, units[index])
}

private fun profileSummary(json: String): String {
    val trimmed = json.replace(Regex("\\s+"), " ").trim()
    return if (trimmed.length > 100) trimmed.take(100) + "…" else trimmed
}
