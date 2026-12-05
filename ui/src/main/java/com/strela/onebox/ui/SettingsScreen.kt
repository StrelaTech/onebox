package com.strela.onebox.ui

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.net.VpnService
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.i18n.AppLanguage
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.SubscriptionStore
import com.strela.onebox.settings.SettingsStore
import com.strela.onebox.settings.ThemeMode
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.ui.OneBoxTheme
import com.strela.sui.design.Card
import com.strela.sui.design.HorizontalDivider
import com.strela.sui.design.Icon
import com.strela.sui.design.IconButton
import com.strela.sui.design.SmallTopAppBar
import com.strela.sui.design.Surface
import com.strela.sui.design.Switch
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.DropdownRow
import com.strela.sui.kit.IconTile
import com.strela.sui.kit.SectionTitle
import kotlinx.coroutines.delay

/**
 * Экран «Настройки» — хаб из секций; каждая открывает свой экран:
 * внешний вид, подключение, расширенные, подписки, диагностика, о приложении.
 */
@Composable
fun SettingsScreen(
    onOpenAppearance: () -> Unit,
    onOpenConnection: () -> Unit,
    onOpenAdvanced: () -> Unit,
    onOpenSubscriptions: () -> Unit,
    onOpenDiagnostics: () -> Unit,
    onOpenAbout: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val s = strings

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState()),
    ) {
        SectionCard(
            title = s.appearance,
            subtitle = s.appearanceHint,
            icon = SuiIcons.Sun,
            onClick = onOpenAppearance,
        )
        SectionCard(
            title = s.connection,
            subtitle = s.connectionHint,
            icon = SuiIcons.Zap,
            onClick = onOpenConnection,
        )
        SectionCard(
            title = s.advanced,
            subtitle = s.advancedHint,
            icon = SuiIcons.Timer,
            onClick = onOpenAdvanced,
        )
        SectionCard(
            title = s.subscriptionSettings,
            subtitle = s.subscriptionSettingsHint,
            icon = SuiIcons.Folder,
            onClick = onOpenSubscriptions,
        )
        SectionCard(
            title = s.diagnostics,
            subtitle = s.diagnosticsHint,
            icon = SuiIcons.Terminal,
            onClick = onOpenDiagnostics,
        )
        SectionCard(
            title = s.about,
            subtitle = s.aboutHint,
            icon = SuiIcons.Info,
            onClick = onOpenAbout,
        )
        Spacer(Modifier.height(24.dp))
    }
}

/** Кнопка-секция настроек: карточка с иконкой, названием и стрелкой. */
@Composable
private fun SectionCard(
    title: String,
    subtitle: String,
    icon: ImageVector,
    onClick: () -> Unit,
) {
    val colors = OneBoxTheme.colorScheme

    Card(modifier = Modifier.fillMaxWidth()) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .clickable {
                    AppLog.i("Настройки: открыт раздел «$title»")
                    onClick()
                }
                .padding(horizontal = 18.dp, vertical = 16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            IconTile(
                icon = icon,
                tint = colors.primary,
                background = colors.primaryContainer,
                size = 38.dp,
                iconSize = 19.dp,
                corner = 12.dp,
            )
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = title,
                    style = OneBoxTheme.textStyles.headline2,
                    color = colors.onSurfaceContainer,
                )
                Text(
                    text = subtitle,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                    modifier = Modifier.padding(top = 3.dp),
                )
            }
            Icon(
                imageVector = SuiIcons.ArrowRight,
                contentDescription = null,
                modifier = Modifier.size(18.dp),
                tint = colors.onSurfaceContainerVariant,
            )
        }
    }
    Spacer(Modifier.height(14.dp))
}

// ── Внешний вид ────────────────────────────────────────────────────────────

/** Экран «Внешний вид»: тема оформления, размер текста, язык. */
@Composable
fun AppearanceSettingsScreen(
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val context = LocalContext.current
    val theme by SettingsStore.theme.collectAsState()
    val language by SettingsStore.language.collectAsState()
    val fontScale by SettingsStore.fontScale.collectAsState()

    SettingsScreenScaffold(title = strings.appearance, onClose = onClose, modifier = modifier) {
        val themeOptions = listOf(
            ThemeMode.SYSTEM to strings.themeSystemShort,
            ThemeMode.LIGHT to strings.themeLight,
            ThemeMode.DARK to strings.themeDark,
            ThemeMode.GREEN to strings.themeGreen,
            ThemeMode.AMOLED to strings.themeAmoled,
        )
        DropdownRow(
            icon = SuiIcons.Sun,
            title = strings.themeTitle,
            subtitle = strings.settingsHint,
            selectedLabel = themeOptions.firstOrNull { it.first == theme }?.second
                ?: strings.themeSystemShort,
            options = themeOptions.map { (mode, label) ->
                label to {
                    AppLog.i("Настройки: тема → $label")
                    SettingsStore.setTheme(context, mode)
                }
            },
        )

        SettingsDivider(startIndent = 18.dp)

        val textSizeOptions = listOf(
            SettingsStore.FONT_SCALE_SMALL to strings.textSizeSmall,
            SettingsStore.FONT_SCALE_NORMAL to strings.textSizeNormal,
            SettingsStore.FONT_SCALE_LARGE to strings.textSizeLarge,
            SettingsStore.FONT_SCALE_HUGE to strings.textSizeHuge,
        )
        DropdownRow(
            icon = SuiIcons.FormatSize,
            title = strings.textSize,
            subtitle = strings.textSizeHint,
            selectedLabel = textSizeOptions.firstOrNull { it.first == fontScale }?.second
                ?: strings.textSizeNormal,
            options = textSizeOptions.map { (scale, label) ->
                label to {
                    AppLog.i("Настройки: размер текста → $label")
                    SettingsStore.setFontScale(context, scale)
                }
            },
        )

        SettingsDivider(startIndent = 18.dp)

        val languageOptions = listOf(
            AppLanguage.AUTO to strings.languageAuto,
            AppLanguage.RU to strings.languageRussian,
            AppLanguage.EN to strings.languageEnglish,
            AppLanguage.FA to strings.languagePersian,
            AppLanguage.ZH to strings.languageChinese,
        )
        DropdownRow(
            icon = SuiIcons.Chat,
            title = strings.language,
            subtitle = strings.languageHint,
            selectedLabel = languageOptions.firstOrNull { it.first == language }?.second
                ?: strings.languageAuto,
            options = languageOptions.map { (lang, label) ->
                label to {
                    AppLog.i("Настройки: язык → $label")
                    SettingsStore.setLanguage(context, lang)
                }
            },
        )
    }
}

// ── Подключение ────────────────────────────────────────────────────────────

/** Экран «Подключение»: режим трафика, реклама, автозапуск, пинг. */
@Composable
fun ConnectionSettingsScreen(
    onClose: () -> Unit,
    onOpenPing: () -> Unit,
    onOpenNetwork: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val context = LocalContext.current
    val s = strings
    val blockAds by SettingsStore.blockAds.collectAsState()
    val autoConnect by SettingsStore.autoConnect.collectAsState()
    val autoConnectOnBoot by SettingsStore.autoConnectOnBoot.collectAsState()
    val killSwitch by SettingsStore.killSwitch.collectAsState()
    val mode by SettingsStore.connectionMode.collectAsState()

    var pendingKillSwitch by remember { mutableStateOf(false) }
    val vpnPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        if (result.resultCode == Activity.RESULT_OK && pendingKillSwitch) {
            AppLog.i("Настройки: разрешение VPN получено — включаю Kill Switch")
            VpnConnector.startKillSwitch(context)
        } else if (pendingKillSwitch) {
            AppLog.w("Настройки: разрешение VPN не выдано — Kill Switch выключен")
            SettingsStore.setKillSwitch(context, false)
        }
        pendingKillSwitch = false
    }

    SettingsScreenScaffold(title = s.connection, onClose = onClose, modifier = modifier) {
        val modeOptions = listOf(
            ConnectionMode.TUN to s.modeTun,
            ConnectionMode.PROXY to s.modeProxy,
            ConnectionMode.TUN_PLUS_PROXY to s.modeTunPlusProxy,
        )
        DropdownRow(
            icon = SuiIcons.Zap,
            title = s.connectionMode,
            subtitle = s.connectionModeHint,
            selectedLabel = modeOptions.firstOrNull { it.first == mode }?.second
                ?: s.modeTun,
            options = modeOptions.map { (m, label) ->
                label to {
                    AppLog.i("Настройки: режим подключения → $label")
                    SettingsStore.setConnectionMode(context, m)
                }
            },
        )
        SettingsDivider(startIndent = 18.dp)

        ToggleRow(
            icon = SuiIcons.Shield,
            title = s.blockAds,
            subtitle = s.blockAdsHint,
            checked = blockAds,
            onCheckedChange = { SettingsStore.setBlockAds(context, it) },
        )
        SettingsDivider(startIndent = 58.dp)
        ToggleRow(
            icon = SuiIcons.Power,
            title = s.autoConnect,
            subtitle = s.autoConnectHint,
            checked = autoConnect,
            onCheckedChange = { SettingsStore.setAutoConnect(context, it) },
        )
        SettingsDivider(startIndent = 58.dp)
        ToggleRow(
            icon = SuiIcons.Smartphone,
            title = s.autoConnectOnBoot,
            subtitle = s.autoConnectOnBootHint,
            checked = autoConnectOnBoot,
            onCheckedChange = { SettingsStore.setAutoConnectOnBoot(context, it) },
        )
        SettingsDivider(startIndent = 58.dp)
        ToggleRow(
            icon = SuiIcons.Shield,
            title = s.killSwitch,
            subtitle = s.killSwitchHint,
            checked = killSwitch,
            onCheckedChange = { enabled ->
                SettingsStore.setKillSwitch(context, enabled)
                if (enabled) {
                    val prepare = VpnService.prepare(context)
                    if (prepare != null) {
                        pendingKillSwitch = true
                        vpnPermissionLauncher.launch(prepare)
                    } else if (!VpnConnector.isRunning) {
                        VpnConnector.startKillSwitch(context)
                    }
                } else if (!VpnConnector.isRunning) {
                    VpnConnector.stopKillSwitch(context)
                }
            },
        )
        SettingsDivider(startIndent = 58.dp)
        ActionRow(
            icon = SuiIcons.Wifi,
            title = s.network,
            subtitle = s.networkHint,
            onClick = onOpenNetwork,
        )
        SettingsDivider(startIndent = 58.dp)
        ActionRow(
            icon = SuiIcons.Gauge,
            title = s.settingsPing,
            subtitle = s.settingsPingHint,
            onClick = onOpenPing,
        )
    }
}

// ── Диагностика ────────────────────────────────────────────────────────────

/** Экран «Диагностика»: журнал приложения и его обслуживание. */
@Composable
fun DiagnosticsSettingsScreen(
    onClose: () -> Unit,
    onOpenLogs: () -> Unit,
    onShareLogs: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val s = strings
    val colors = OneBoxTheme.colorScheme

    var notice by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(notice) {
        if (notice != null) {
            delay(2600)
            notice = null
        }
    }

    SettingsScreenScaffold(title = s.diagnostics, onClose = onClose, modifier = modifier) {
        Text(
            text = s.logsHint,
            style = OneBoxTheme.textStyles.footnote2,
            color = colors.onSurfaceContainerVariant,
            modifier = Modifier.padding(horizontal = 18.dp, vertical = 14.dp),
        )
        SettingsDivider(startIndent = 18.dp)
        ActionRow(
            icon = SuiIcons.Eye,
            title = s.viewLogs,
            subtitle = s.viewLogsHint,
            onClick = onOpenLogs,
        )
        SettingsDivider()
        ActionRow(
            icon = SuiIcons.Upload,
            title = s.importLogs,
            subtitle = s.importLogsHint,
            onClick = onShareLogs,
        )
        SettingsDivider()
        ActionRow(
            icon = SuiIcons.Trash,
            title = s.clearLogs,
            subtitle = s.clearLogsHint,
            tint = colors.error,
            iconBackground = colors.errorContainer,
            onClick = {
                AppLog.clear()
                notice = s.logsCleared
            },
        )
        NoticeBar(notice)
    }
}

// ── О приложении ───────────────────────────────────────────────────────────

/** Экран «О приложении»: версия, ядро, GitHub, Telegram, лицензии, сброс. */
@Composable
fun AboutSettingsScreen(
    onClose: () -> Unit,
    onOpenLicenses: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val context = LocalContext.current
    val s = strings
    val colors = OneBoxTheme.colorScheme
    val coreVersion by VpnConnector.version.collectAsState()

    val appVersion = remember(context) {
        runCatching {
            context.packageManager.getPackageInfo(context.packageName, 0).versionName
        }.getOrNull().orEmpty().ifEmpty { "—" }
    }

    var notice by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(notice) {
        if (notice != null) {
            delay(2600)
            notice = null
        }
    }

    SettingsScreenScaffold(title = s.about, onClose = onClose, modifier = modifier) {
        Text(
            text = s.aboutDescription,
            style = OneBoxTheme.textStyles.footnote2,
            color = colors.onSurfaceContainerVariant,
            modifier = Modifier.padding(horizontal = 18.dp, vertical = 14.dp),
        )
        SettingsDivider(startIndent = 18.dp)
        InfoRow(
            icon = SuiIcons.Info,
            title = s.appVersion,
            value = appVersion,
        )
        SettingsDivider()
        InfoRow(
            icon = SuiIcons.Terminal,
            title = s.coreVersion,
            value = coreVersion,
        )
        SettingsDivider()
        LinkRow(
            icon = SuiIcons.Zap,
            title = s.githubProject,
            subtitle = s.githubProjectHint,
            url = "https://github.com/StrelaTech/onebox",
        )
        SettingsDivider(startIndent = 58.dp)
        LinkRow(
            icon = SuiIcons.Chat,
            title = s.telegramChannel,
            subtitle = s.telegramChannelHint,
            url = "https://t.me/StrelaTech",
        )
        SettingsDivider(startIndent = 58.dp)
        ActionRow(
            icon = SuiIcons.File,
            title = s.licensesTitle,
            subtitle = s.licensesHint,
            onClick = onOpenLicenses,
        )
        SettingsDivider(startIndent = 58.dp)
        ActionRow(
            icon = SuiIcons.Refresh,
            title = s.resetSettings,
            subtitle = s.resetSettingsHint,
            tint = colors.error,
            iconBackground = colors.errorContainer,
            onClick = {
                SettingsStore.reset(context)
                SubscriptionStore.clearAll(context)
                VpnConnector.clearUserConfig()
                notice = s.resetDone
            },
        )
        NoticeBar(notice)
    }
}

/** Экран «Лицензии open-source»: состав кода и библиотек. */
@Composable
fun LicensesScreen(
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val s = strings
    val colors = OneBoxTheme.colorScheme

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(colors.background),
    ) {
        SmallTopAppBar(
            title = s.licensesTitle,
            navigationIcon = {
                IconButton(
                    onClick = {
                        AppLog.i("Настройки: закрыт экран «${s.licensesTitle}»")
                        onClose()
                    },
                ) {
                    Icon(
                        imageVector = SuiIcons.ArrowLeft,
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
                .padding(horizontal = 22.dp, vertical = 14.dp),
        ) {
            Text(
                text = s.licensesDescription,
                style = OneBoxTheme.textStyles.body2,
                color = colors.onSurfaceContainerVariant,
            )
            Spacer(Modifier.height(24.dp))
        }
    }
}

// ── Общие построители ──────────────────────────────────────────────────────

/** Каркас подэкрана настроек: appbar со стрелкой назад и скроллящееся тело. */
@Composable
private fun SettingsScreenScaffold(
    title: String,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit,
) {
    val s = strings
    val colors = OneBoxTheme.colorScheme

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(colors.background),
    ) {
        SmallTopAppBar(
            title = title,
            navigationIcon = {
                IconButton(
                    onClick = {
                        AppLog.i("Настройки: закрыт экран «$title»")
                        onClose()
                    },
                ) {
                    Icon(
                        imageVector = SuiIcons.ArrowLeft,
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
                .padding(vertical = 14.dp),
            content = content,
        )
    }
}

/** Полоска краткого уведомления (действие выполнено). */
@Composable
private fun NoticeBar(notice: String?) {
    val colors = OneBoxTheme.colorScheme

    AnimatedVisibility(
        visible = notice != null,
        enter = fadeIn(tween(durationMillis = 200)) +
            expandVertically(tween(durationMillis = 240)),
        exit = fadeOut(tween(durationMillis = 120)) +
            shrinkVertically(tween(durationMillis = 200)),
    ) {
        Column {
            Spacer(Modifier.height(4.dp))
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = androidx.compose.foundation.shape.RoundedCornerShape(12.dp),
                color = colors.primaryContainer,
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Icon(
                        imageVector = SuiIcons.Check,
                        contentDescription = null,
                        modifier = Modifier.size(14.dp),
                        tint = colors.primary,
                    )
                    Text(
                        text = notice.orEmpty(),
                        style = OneBoxTheme.textStyles.footnote2,
                        color = colors.primary,
                        modifier = Modifier.padding(start = 8.dp),
                    )
                }
            }
        }
    }
}

/** Секция настроек: подпись сверху и карточка с содержимым. */
@Composable
private fun SettingsSection(
    title: String,
    icon: ImageVector,
    content: @Composable ColumnScope.() -> Unit,
) {
    SectionTitle(text = title, icon = icon)
    Spacer(Modifier.height(10.dp))
    Card(
        modifier = Modifier.fillMaxWidth(),
        insideMargin = PaddingValues(0.dp),
    ) {
        Column(content = content)
    }
    Spacer(Modifier.height(24.dp))
}

/** Строка-переключатель с подписью. */
@Composable
private fun ToggleRow(
    icon: ImageVector,
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
) {
    val colors = OneBoxTheme.colorScheme
    val toggle: (Boolean) -> Unit = { value ->
        AppLog.i("Настройки: «$title» → ${if (value) "включено" else "выключено"}")
        onCheckedChange(value)
    }

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable { toggle(!checked) }
            .padding(horizontal = 18.dp, vertical = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        IconTile(
            icon = icon,
            tint = if (checked) colors.primary else colors.onSurfaceContainerVariant,
            background = if (checked) colors.primaryContainer else colors.surfaceContainerHigh,
            size = 38.dp,
            iconSize = 19.dp,
            corner = 12.dp,
        )
        Column(
            modifier = Modifier
                .weight(1f)
                .padding(start = 14.dp, end = 14.dp),
        ) {
            Text(
                text = title,
                style = OneBoxTheme.textStyles.headline2,
                color = colors.onSurfaceContainer,
            )
            Text(
                text = subtitle,
                style = OneBoxTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.padding(top = 3.dp),
            )
        }
        Switch(checked = checked, onCheckedChange = toggle)
    }
}

/** Строка-действие со стрелкой справа. */
@Composable
private fun ActionRow(
    icon: ImageVector,
    title: String,
    subtitle: String,
    onClick: () -> Unit,
    tint: Color = OneBoxTheme.colorScheme.primary,
    iconBackground: Color = OneBoxTheme.colorScheme.primaryContainer,
) {
    val colors = OneBoxTheme.colorScheme

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable {
                AppLog.i("Настройки: нажата строка «$title»")
                onClick()
            }
            .padding(horizontal = 18.dp, vertical = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        IconTile(
            icon = icon,
            tint = tint,
            background = iconBackground,
            size = 38.dp,
            iconSize = 19.dp,
            corner = 12.dp,
        )
        Column(
            modifier = Modifier
                .weight(1f)
                .padding(start = 14.dp, end = 14.dp),
        ) {
            Text(
                text = title,
                style = OneBoxTheme.textStyles.headline2,
                color = colors.onSurfaceContainer,
            )
            Text(
                text = subtitle,
                style = OneBoxTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.padding(top = 3.dp),
            )
        }
        Icon(
            imageVector = SuiIcons.ArrowRight,
            contentDescription = null,
            modifier = Modifier.size(18.dp),
            tint = colors.onSurfaceContainerVariant,
        )
    }
}

/** Ссылка (сайт/канал): открывается во внешнем браузере. */
@Composable
private fun LinkRow(
    icon: ImageVector,
    title: String,
    subtitle: String,
    url: String,
) {
    val context = LocalContext.current
    val colors = OneBoxTheme.colorScheme

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable {
                AppLog.i("Настройки: ссылка «$title» → $url")
                openUrl(context, url)
            }
            .padding(horizontal = 18.dp, vertical = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        IconTile(
            icon = icon,
            tint = colors.primary,
            background = colors.primaryContainer,
            size = 38.dp,
            iconSize = 19.dp,
            corner = 12.dp,
        )
        Column(
            modifier = Modifier
                .weight(1f)
                .padding(start = 14.dp, end = 14.dp),
        ) {
            Text(
                text = title,
                style = OneBoxTheme.textStyles.headline2,
                color = colors.onSurfaceContainer,
            )
            Text(
                text = subtitle,
                style = OneBoxTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
                modifier = Modifier.padding(top = 3.dp),
            )
        }
        Icon(
            imageVector = SuiIcons.ArrowRight,
            contentDescription = null,
            modifier = Modifier.size(18.dp),
            tint = colors.onSurfaceContainerVariant,
        )
    }
}

/** Информационная строка: название слева, значение справа. */
@Composable
private fun InfoRow(
    icon: ImageVector,
    title: String,
    value: String,
) {
    val colors = OneBoxTheme.colorScheme

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 18.dp, vertical = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        IconTile(
            icon = icon,
            tint = colors.onSurfaceContainerVariant,
            background = colors.surfaceContainerHigh,
            size = 38.dp,
            iconSize = 19.dp,
            corner = 12.dp,
        )
        Text(
            text = title,
            style = OneBoxTheme.textStyles.headline2,
            color = colors.onSurfaceContainer,
            modifier = Modifier
                .weight(1f)
                .padding(start = 14.dp, end = 14.dp),
        )
        Text(
            text = value,
            style = OneBoxTheme.textStyles.footnote2.copy(
                fontFamily = androidx.compose.ui.text.font.FontFamily.Monospace,
            ),
            color = colors.onSurfaceContainerVariant,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@Composable
private fun SettingsDivider(startIndent: androidx.compose.ui.unit.Dp = 58.dp) {
    HorizontalDivider(
        modifier = Modifier.padding(start = startIndent),
        color = OneBoxTheme.colorScheme.dividerLine,
    )
}

private fun openUrl(context: Context, url: String) {
    runCatching {
        context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
    }
}
