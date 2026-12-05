package com.strela.onebox.ui

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.MutableTransitionState
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.strela.onebox.log.AppLog
import com.strela.onebox.ui.components.StatusPill
import com.strela.onebox.api.VpnConnector
import com.strela.sui.design.BubbleNavigationBar
import com.strela.sui.design.BubbleNavigationBarItem
import com.strela.sui.design.Scaffold
import com.strela.sui.design.SmallTopAppBar
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.onebox.ui.screens.AdvancedSettingsScreen
import com.strela.onebox.ui.screens.ConnectScreen
import com.strela.onebox.ui.screens.LogsConsoleScreen
import com.strela.onebox.ui.screens.NetworkSettingsScreen
import com.strela.onebox.ui.screens.PingSettingsScreen
import com.strela.onebox.ui.screens.ServersTab
import com.strela.onebox.ui.screens.SettingsTab
import com.strela.onebox.ui.screens.SubscriptionSettingsScreen

/** Вкладки навигации: outline-иконка, пока не выбрана, filled — когда выбрана. */
private enum class MainTab(val outline: ImageVector, val filled: ImageVector) {
    MAIN(SuiIcons.HomeOutline, SuiIcons.Home),
    SERVERS(SuiIcons.Globe, SuiIcons.GlobeFilled),
    SETTINGS(SuiIcons.SettingsOutline, SuiIcons.Settings),
}

@Composable
private fun MainTab.title(): String = when (this) {
    MainTab.MAIN -> strings.tabMain
    MainTab.SERVERS -> strings.tabServer
    MainTab.SETTINGS -> strings.tabSettings
}

/**
 * Подэкраны, которые открываются поверх вкладок: системная «Назад»
 * возвращает на предыдущий экран (первое нажатие — подэкран из стека,
 * затем обычная навигация по вкладкам).
 */
private enum class Overlay {
    LOGS,
    PING,
    APPEARANCE,
    CONNECTION,
    ADVANCED,
    NETWORK,
    SUBSCRIPTIONS,
    DIAGNOSTICS,
    ABOUT,
    LICENSES,
}

/**
 * Оболочка приложения: шапка, нижняя навигация и переключение вкладок.
 * Поверх вкладок живёт стек подэкранов — так системная «Назад» всегда
 * возвращает на предыдущий экран.
 * Содержимое вкладок живёт в ui/screens.
 */
@Composable
fun OneBoxApp(
    onStartVpn: () -> Unit,
    onStopVpn: () -> Unit,
    onShareLogs: () -> Unit,
) {
    val context = LocalContext.current
    var tab by rememberSaveable { mutableStateOf(MainTab.MAIN) }
    // Стек подэкранов: последняя запись — активный экран
    val overlays = remember { composableStack() }
    val status by VpnConnector.status.collectAsState()

    // Системная «Назад»: сначала закрываем подэкраны, потом работаем по стеку вкладок
    BackHandler(enabled = overlays.isNotEmpty()) {
        AppLog.d("UI: системная «Назад» — закрываю подэкран ${overlays.last()}")
        popOverlay(overlays)
    }

    Scaffold(
        topBar = {
            SmallTopAppBar(
                title = tab.title(),
                navigationIcon = {
                    Text(
                        text = "OneBox",
                        style = OneBoxTheme.textStyles.headline1,
                        color = OneBoxTheme.colorScheme.onBackground,
                        modifier = Modifier.padding(start = 16.dp),
                    )
                },
                actions = {
                    StatusPill(
                        status = status,
                        modifier = Modifier.padding(end = 12.dp),
                    )
                },
            )
        },
        bottomBar = {
            BubbleNavigationBar {
                MainTab.entries.forEachIndexed { index, entry ->
                    val title = entry.title()
                    BubbleNavigationBarItem(
                        selected = entry == tab,
                        onClick = {
                            AppLog.i("UI: вкладка → $title")
                            tab = entry
                        },
                        outline = entry.outline,
                        filled = entry.filled,
                        label = title,
                        index = index,
                        total = MainTab.entries.size,
                    )
                }
            }
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(horizontal = 22.dp),
        ) {
            // Переключение вкладок: короткий fade со сдвигом в сторону движения.
            AnimatedContent(
                targetState = tab,
                modifier = Modifier.fillMaxSize(),
                transitionSpec = {
                    val direction = if (targetState.ordinal >= initialState.ordinal) 1 else -1
                    (
                        fadeIn(tween(durationMillis = 220)) +
                            slideInHorizontally(tween(durationMillis = 260)) {
                                (it * 0.08f).toInt() * direction
                            }
                        ) togetherWith (
                        fadeOut(tween(durationMillis = 140)) +
                            slideOutHorizontally(tween(durationMillis = 200)) {
                                -(it * 0.08f).toInt() * direction
                            }
                        )
                },
                label = "MainTabContent",
            ) { targetTab ->
                when (targetTab) {
                    MainTab.MAIN -> ConnectScreen(
                        onStartVpn = onStartVpn,
                        onStopVpn = onStopVpn,
                        onOpenSubscriptions = { tab = MainTab.SERVERS },
                        modifier = Modifier.fillMaxSize(),
                    )

                    MainTab.SERVERS -> ServersTab(
                        context = context,
                        modifier = Modifier.fillMaxSize(),
                    )

                    MainTab.SETTINGS -> SettingsTab(
                        context = context,
                        onOpenAppearance = { overlays += Overlay.APPEARANCE },
                        onOpenConnection = { overlays += Overlay.CONNECTION },
                        onOpenAdvanced = { overlays += Overlay.ADVANCED },
                        onOpenSubscriptions = { overlays += Overlay.SUBSCRIPTIONS },
                        onOpenDiagnostics = { overlays += Overlay.DIAGNOSTICS },
                        onOpenAbout = { overlays += Overlay.ABOUT },
                        modifier = Modifier.fillMaxSize(),
                    )
                }
            }
        }
    }

    overlays.forEach { overlay ->
        AnimatedOverlay {
            when (overlay) {
                Overlay.LOGS -> LogsConsoleScreen(
                    onClose = { popOverlay(overlays) },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.PING -> PingSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.APPEARANCE -> AppearanceSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.CONNECTION -> ConnectionSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    onOpenPing = { overlays += Overlay.PING },
                    onOpenNetwork = { overlays += Overlay.NETWORK },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.ADVANCED -> AdvancedSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.NETWORK -> NetworkSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.SUBSCRIPTIONS -> SubscriptionSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.DIAGNOSTICS -> DiagnosticsSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    onOpenLogs = { overlays += Overlay.LOGS },
                    onShareLogs = onShareLogs,
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.ABOUT -> AboutSettingsScreen(
                    onClose = { popOverlay(overlays) },
                    onOpenLicenses = { overlays += Overlay.LICENSES },
                    modifier = Modifier.fillMaxSize(),
                )

                Overlay.LICENSES -> LicensesScreen(
                    onClose = { popOverlay(overlays) },
                    modifier = Modifier.fillMaxSize(),
                )
            }
        }
    }
}

/**
 * Появление подэкрана: лёгкий сдвиг справа и fade. Выход анимировать нельзя
 * без отдельного «закрывающегося» состояния, поэтому при pop экран исчезает
 * сразу — вход остаётся плавным.
 */
@Composable
private fun AnimatedOverlay(content: @Composable () -> Unit) {
    val visibleState = remember {
        MutableTransitionState(false).apply { targetState = true }
    }
    AnimatedVisibility(
        visibleState = visibleState,
        modifier = Modifier.fillMaxSize(),
        enter = fadeIn(tween(durationMillis = 180)) +
            slideInHorizontally(tween(durationMillis = 280)) { it / 8 },
        exit = fadeOut(tween(durationMillis = 120)) +
            slideOutHorizontally(tween(durationMillis = 220)) { it / 8 },
    ) {
        content()
    }
}

/**
 * Стек подэкранов как список-состояние: push — добавить, pop — оставить
 * все элементы, кроме последнего.
 */
private fun composableStack(): androidx.compose.runtime.snapshots.SnapshotStateList<Overlay> =
    androidx.compose.runtime.mutableStateListOf()

private fun popOverlay(stack: androidx.compose.runtime.snapshots.SnapshotStateList<Overlay>) {
    if (stack.isNotEmpty()) stack.removeAt(stack.lastIndex)
}
