package com.strela.onebox.i18n

import java.util.Locale

/**
 * Язык интерфейса. AUTO — системный язык устройства (по умолчанию):
 * подходящий из поддерживаемых выбирается по locale, остальные — английский.
 */
enum class AppLanguage(val code: String) {
    AUTO("auto"),
    RU("ru"),
    EN("en"),
    FA("fa"),
    ZH("zh");

    companion object {
        fun fromCode(code: String?): AppLanguage =
            entries.firstOrNull { it.code == code } ?: AUTO

        /** Реальный язык интерфейса: AUTO раскрывается по системной locale. */
        fun resolve(language: AppLanguage, locale: Locale = Locale.getDefault()): AppLanguage {
            if (language != AUTO) return language
            return when (locale.language.lowercase(Locale.ROOT)) {
                "ru" -> RU
                "fa" -> FA
                "zh" -> ZH
                else -> EN
            }
        }
    }
}

/**
 * Все тексты интерфейса. Держим их в коде, а не в ресурсах:
 * язык переключается внутри приложения независимо от системной локали.
 *
 * Собирается через [Builder], а не через конструктор со всеми полями: полей
 * уже больше 255, а DEX-инструкция invoke-range кодирует число аргументов
 * одним байтом. Конструктор на 270+ параметров даёт битый байткод, и ART
 * отвергает класс с `VerifyError` при инициализации.
 */
class OneBoxStrings private constructor(builder: Builder) {
    // Вкладки
    val tabMain: String = builder.tabMain
    val tabServer: String = builder.tabServer
    val tabSettings: String = builder.tabSettings

    // Статус подключения
    val statusStoppedTitle: String = builder.statusStoppedTitle
    val statusStoppedDescription: String = builder.statusStoppedDescription
    val statusStartingTitle: String = builder.statusStartingTitle
    val statusStartingDescription: String = builder.statusStartingDescription
    val statusRunningTitle: String = builder.statusRunningTitle
    val statusRunningDescription: String = builder.statusRunningDescription
    val statusErrorTitle: String = builder.statusErrorTitle
    val statusErrorDescription: String = builder.statusErrorDescription
    val statusStoppedShort: String = builder.statusStoppedShort
    val statusStartingShort: String = builder.statusStartingShort
    val statusRunningShort: String = builder.statusRunningShort
    val statusErrorShort: String = builder.statusErrorShort

    // Главный экран
    val subscriptionServers: String = builder.subscriptionServers
    val starting: String = builder.starting
    val connect: String = builder.connect
    val disconnect: String = builder.disconnect
    val retry: String = builder.retry
    val shareLogs: String = builder.shareLogs
    val logsChooser: String = builder.logsChooser
    val chooseSubscription: String = builder.chooseSubscription
    val configMode: String = builder.configMode
    val configModeHint: String = builder.configModeHint
    val connectionTimeLabel: String = builder.connectionTimeLabel
    val trafficSentLabel: String = builder.trafficSentLabel
    val trafficReceivedLabel: String = builder.trafficReceivedLabel

    // Настройки
    val settingsHint: String = builder.settingsHint
    val appearance: String = builder.appearance
    val appearanceHint: String = builder.appearanceHint
    val connectionHint: String = builder.connectionHint
    val diagnosticsHint: String = builder.diagnosticsHint
    val aboutHint: String = builder.aboutHint
    // Экран подключения: режим
    val connectionMode: String = builder.connectionMode
    val connectionModeHint: String = builder.connectionModeHint
    val modeTun: String = builder.modeTun
    val modeTunHint: String = builder.modeTunHint
    val modeProxy: String = builder.modeProxy
    val modeProxyHint: String = builder.modeProxyHint
    val modeTunPlusProxy: String = builder.modeTunPlusProxy
    val modeTunPlusProxyHint: String = builder.modeTunPlusProxyHint
    val themeTitle: String = builder.themeTitle
    val themeDark: String = builder.themeDark
    val themeLight: String = builder.themeLight
    val themeGreen: String = builder.themeGreen
    val themeAmoled: String = builder.themeAmoled
    val themeSystemShort: String = builder.themeSystemShort
    val textSize: String = builder.textSize
    val textSizeHint: String = builder.textSizeHint
    val textSizeSmall: String = builder.textSizeSmall
    val textSizeNormal: String = builder.textSizeNormal
    val textSizeLarge: String = builder.textSizeLarge
    val textSizeHuge: String = builder.textSizeHuge
    val language: String = builder.language
    val languageAuto: String = builder.languageAuto
    val languageRussian: String = builder.languageRussian
    val languageEnglish: String = builder.languageEnglish
    val languagePersian: String = builder.languagePersian
    val languageChinese: String = builder.languageChinese
    val languageHint: String = builder.languageHint
    val connection: String = builder.connection
    val blockAds: String = builder.blockAds
    val blockAdsHint: String = builder.blockAdsHint
    val autoConnect: String = builder.autoConnect
    val autoConnectHint: String = builder.autoConnectHint
    val autoConnectOnBoot: String = builder.autoConnectOnBoot
    val autoConnectOnBootHint: String = builder.autoConnectOnBootHint
    val killSwitch: String = builder.killSwitch
    val killSwitchHint: String = builder.killSwitchHint
    // Экран сети
    val network: String = builder.network
    val networkHint: String = builder.networkHint
    val mtu: String = builder.mtu
    val mtuHint: String = builder.mtuHint
    val ipType: String = builder.ipType
    val ipTypeHint: String = builder.ipTypeHint
    val ipAuto: String = builder.ipAuto
    val ipv4: String = builder.ipv4
    val ipv6: String = builder.ipv6
    val fragmentation: String = builder.fragmentation
    val fragmentationHint: String = builder.fragmentationHint
    val fragmentPackets: String = builder.fragmentPackets
    val fragmentPacketsHint: String = builder.fragmentPacketsHint
    val fragmentLength: String = builder.fragmentLength
    val fragmentLengthHint: String = builder.fragmentLengthHint
    val fragmentInterval: String = builder.fragmentInterval
    val fragmentIntervalHint: String = builder.fragmentIntervalHint
    val mux: String = builder.mux
    val muxHint: String = builder.muxHint
    val muxConcurrency: String = builder.muxConcurrency
    val muxConcurrencyHint: String = builder.muxConcurrencyHint
    val muxXudp: String = builder.muxXudp
    val muxXudpHint: String = builder.muxXudpHint
    // Экран «Расширенные»
    val advanced: String = builder.advanced
    val advancedHint: String = builder.advancedHint
    val advancedConnections: String = builder.advancedConnections
    val idleTimeout: String = builder.idleTimeout
    val idleTimeoutHint: String = builder.idleTimeoutHint
    val maxTcpConnections: String = builder.maxTcpConnections
    val maxTcpConnectionsHint: String = builder.maxTcpConnectionsHint
    val maxUdpConnections: String = builder.maxUdpConnections
    val maxUdpConnectionsHint: String = builder.maxUdpConnectionsHint
    val logsStorage: String = builder.logsStorage
    val logRetention: String = builder.logRetention
    val logRetentionHint: String = builder.logRetentionHint
    val retentionForever: String = builder.retentionForever
    val retention1d: String = builder.retention1d
    val retention3d: String = builder.retention3d
    val retention7d: String = builder.retention7d
    val retention14d: String = builder.retention14d
    val retention30d: String = builder.retention30d
    val excludedRoutes: String = builder.excludedRoutes
    val excludedRoutesHint: String = builder.excludedRoutesHint
    val excludedRoutesPlaceholder: String = builder.excludedRoutesPlaceholder
    val advancedApplyHint: String = builder.advancedApplyHint
    val diagnostics: String = builder.diagnostics
    val logsHint: String = builder.logsHint
    val viewLogs: String = builder.viewLogs
    val viewLogsHint: String = builder.viewLogsHint
    val logsConsole: String = builder.logsConsole
    val logsConsoleEmpty: String = builder.logsConsoleEmpty
    val logsSearch: String = builder.logsSearch
    val logsFilterAll: String = builder.logsFilterAll
    val logsNoMatches: String = builder.logsNoMatches
    val logsJumpToEnd: String = builder.logsJumpToEnd
    val importLogs: String = builder.importLogs
    val importLogsHint: String = builder.importLogsHint
    val clearLogs: String = builder.clearLogs
    val clearLogsHint: String = builder.clearLogsHint
    val logsCleared: String = builder.logsCleared
    val about: String = builder.about
    val aboutDescription: String = builder.aboutDescription
    val githubProject: String = builder.githubProject
    val githubProjectHint: String = builder.githubProjectHint
    val telegramChannel: String = builder.telegramChannel
    val telegramChannelHint: String = builder.telegramChannelHint
    val licensesTitle: String = builder.licensesTitle
    val licensesHint: String = builder.licensesHint
    val licensesDescription: String = builder.licensesDescription
    val appVersion: String = builder.appVersion
    val coreVersion: String = builder.coreVersion
    val activeSubscription: String = builder.activeSubscription
    val resetSettings: String = builder.resetSettings
    val resetSettingsHint: String = builder.resetSettingsHint
    val resetDone: String = builder.resetDone

    // Экран серверов
    val addedServers: (Int) -> String = builder.addedServers
    val noNewServers: String = builder.noNewServers
    val unrecognizedInput: String = builder.unrecognizedInput
    val allSubscriptions: String = builder.allSubscriptions
    val subscriptionsServersBadge: (subscriptions: Int, servers: Int) -> String = builder.subscriptionsServersBadge
    val importAction: String = builder.importAction
    val active: String = builder.active
    val showServers: String = builder.showServers
    val hideServers: String = builder.hideServers
    val noServersInSubscription: String = builder.noServersInSubscription
    val noSubscriptions: String = builder.noSubscriptions
    val noSubscriptionsHint: String = builder.noSubscriptionsHint
    val deleteSubscription: (String) -> String = builder.deleteSubscription
    val refreshSubscription: String = builder.refreshSubscription
    // Экран настроек подписок
    val subscriptionSettings: String = builder.subscriptionSettings
    val subscriptionSettingsHint: String = builder.subscriptionSettingsHint
    val userAgent: String = builder.userAgent
    val userAgentHint: String = builder.userAgentHint
    val serverSort: String = builder.serverSort
    val serverSortHint: String = builder.serverSortHint
    val sortSubscription: String = builder.sortSubscription
    val sortPing: String = builder.sortPing
    val sortName: String = builder.sortName
    val updateInterval: String = builder.updateInterval
    val updateIntervalHint: String = builder.updateIntervalHint
    val intervalNever: String = builder.intervalNever
    val interval30m: String = builder.interval30m
    val interval60m: String = builder.interval60m
    val interval2h: String = builder.interval2h
    val interval6h: String = builder.interval6h
    val interval12h: String = builder.interval12h
    val interval24h: String = builder.interval24h

    // Поделиться подписками через QR-код
    val shareSubscriptions: String = builder.shareSubscriptions
    val shareSubscriptionsHint: String = builder.shareSubscriptionsHint
    val shareDialogTitle: String = builder.shareDialogTitle
    val shareQrHint: String = builder.shareQrHint
    val shareQrTooLarge: String = builder.shareQrTooLarge
    val shareEmpty: String = builder.shareEmpty
    val shareScanAction: String = builder.shareScanAction
    val shareScanPrompt: String = builder.shareScanPrompt
    val shareImporting: String = builder.shareImporting
    val shareImported: (subscriptions: Int, servers: Int) -> String = builder.shareImported
    val shareImportPartial: (subscriptions: Int, servers: Int, failed: Int) -> String = builder.shareImportPartial
    val shareNothingNew: String = builder.shareNothingNew
    val shareImportFailed: String = builder.shareImportFailed

    // JSON сервера и импорт/экспорт конфигов
    val editServerJson: String = builder.editServerJson
    val serverJsonTitle: (String) -> String = builder.serverJsonTitle
    val serverJsonHint: String = builder.serverJsonHint
    val serverJsonInvalid: String = builder.serverJsonInvalid
    val serverJsonSaved: String = builder.serverJsonSaved
    val saveAction: String = builder.saveAction
    val fileAction: String = builder.fileAction
    val galleryQrAction: String = builder.galleryQrAction
    val qrImageNoCode: String = builder.qrImageNoCode
    val importConfigs: String = builder.importConfigs
    val importConfigsHint: String = builder.importConfigsHint
    val configsDialogHint: String = builder.configsDialogHint
    val configsNoServers: String = builder.configsNoServers
    val configsNothingSelected: String = builder.configsNothingSelected
    val selectAll: String = builder.selectAll
    val deselectAll: String = builder.deselectAll
    val importFromFileAction: String = builder.importFromFileAction
    val exportConfigsAction: String = builder.exportConfigsAction
    val configsExported: (Int) -> String = builder.configsExported
    val configsExportFailed: String = builder.configsExportFailed
    val configsImportFailed: String = builder.configsImportFailed
    val configsFileReadFailed: String = builder.configsFileReadFailed

    // Метаданные подписки: срок и трафик
    val expiresLeft: (Long) -> String = builder.expiresLeft
    val expiredShort: String = builder.expiredShort
    val noExpiry: String = builder.noExpiry
    val trafficUsed: (used: String, limit: String) -> String = builder.trafficUsed
    val trafficUsedNoLimit: (String) -> String = builder.trafficUsedNoLimit
    val formatBytes: (Long) -> String = builder.formatBytes

    // Импорт подписки (кнопка «Добавить»)
    val addSubscriptionAction: String = builder.addSubscriptionAction
    val subscriptionDialogTitle: String = builder.subscriptionDialogTitle
    val subscriptionUrlLabel: String = builder.subscriptionUrlLabel
    val pasteFromClipboard: String = builder.pasteFromClipboard
    val pasteAction: String = builder.pasteAction
    val scanQrAction: String = builder.scanQrAction
    val scanQrPrompt: String = builder.scanQrPrompt
    val clipboardNoHttpsUrl: String = builder.clipboardNoHttpsUrl
    val importingSubscription: String = builder.importingSubscription
    val subscriptionAdded: (name: String, servers: Int) -> String = builder.subscriptionAdded
    val subscriptionUpdated: (name: String, servers: Int) -> String = builder.subscriptionUpdated
    val errorInsecureConnection: String = builder.errorInsecureConnection
    val errorInvalidUrl: String = builder.errorInvalidUrl
    val errorNetwork: String = builder.errorNetwork
    val errorNoServersInSubscription: String = builder.errorNoServersInSubscription
    val errorBadResponse: String = builder.errorBadResponse
    val serversSubscriptionTitle: String = builder.serversSubscriptionTitle

    // Строка сервера
    val deleteServer: (String) -> String = builder.deleteServer
    val pingAll: String = builder.pingAll
    val pingFailed: String = builder.pingFailed
    val pingMs: (Long) -> String = builder.pingMs

    // Настройки пинга (экран «Пинг»)
    val settingsPing: String = builder.settingsPing
    val settingsPingHint: String = builder.settingsPingHint
    val pingScreenTitle: String = builder.pingScreenTitle
    val pingMethod: String = builder.pingMethod
    val pingMethodGet: String = builder.pingMethodGet
    val pingMethodHead: String = builder.pingMethodHead
    val pingMethodTcp: String = builder.pingMethodTcp
    val pingMethodIcmp: String = builder.pingMethodIcmp
    val pingTimeout: String = builder.pingTimeout
    val pingTimeoutHint: String = builder.pingTimeoutHint
    val pingSeconds: (Int) -> String = builder.pingSeconds
    val pingUrlTest: String = builder.pingUrlTest
    val pingUrlTestHint: String = builder.pingUrlTestHint
    val pingUrlPresetGoogle: String = builder.pingUrlPresetGoogle
    val pingUrlPresetCloudflare: String = builder.pingUrlPresetCloudflare
    val pingUrlPresetGithub: String = builder.pingUrlPresetGithub
    val pingUrlOther: String = builder.pingUrlOther
    val pingUrlLabel: String = builder.pingUrlLabel
    val pingUrlHint: String = builder.pingUrlHint

    // Прочее
    val defaultSubscriptionName: (Int) -> String = builder.defaultSubscriptionName
    val close: String = builder.close
    val vpnActiveNotification: String = builder.vpnActiveNotification
    // Уведомление VPN-сервиса
    val notificationConnectingTitle: String = builder.notificationConnectingTitle
    val notificationRunning: String = builder.notificationRunning
    val notificationServer: (String) -> String = builder.notificationServer
    val notificationPing: (String) -> String = builder.notificationPing
    val notificationPingNa: String = builder.notificationPingNa
    val notificationModeTun: String = builder.notificationModeTun
    val notificationModeProxy: String = builder.notificationModeProxy
    val notificationModeTunProxy: String = builder.notificationModeTunProxy
    val notificationKillSwitch: String = builder.notificationKillSwitch
    val vpnChannelName: String = builder.vpnChannelName

    /**
     * Поля-накопители для [build]. Отдельный билдер нужен потому, что
     * DEX-инструкция invoke-range кодирует число аргументов одним байтом
     * (не более 255 слов): конструктор с сотнями параметров порождает
     * некорректный байткод, и ART падает с VerifyError при инициализации.
     */
    class Builder {
        lateinit var tabMain: String
        lateinit var tabServer: String
        lateinit var tabSettings: String
        lateinit var statusStoppedTitle: String
        lateinit var statusStoppedDescription: String
        lateinit var statusStartingTitle: String
        lateinit var statusStartingDescription: String
        lateinit var statusRunningTitle: String
        lateinit var statusRunningDescription: String
        lateinit var statusErrorTitle: String
        lateinit var statusErrorDescription: String
        lateinit var statusStoppedShort: String
        lateinit var statusStartingShort: String
        lateinit var statusRunningShort: String
        lateinit var statusErrorShort: String
        lateinit var subscriptionServers: String
        lateinit var starting: String
        lateinit var connect: String
        lateinit var disconnect: String
        lateinit var retry: String
        lateinit var shareLogs: String
        lateinit var logsChooser: String
        lateinit var chooseSubscription: String
        lateinit var configMode: String
        lateinit var configModeHint: String
        lateinit var connectionTimeLabel: String
        lateinit var trafficSentLabel: String
        lateinit var trafficReceivedLabel: String
        lateinit var settingsHint: String
        lateinit var appearance: String
        lateinit var appearanceHint: String
        lateinit var connectionHint: String
        lateinit var diagnosticsHint: String
        lateinit var aboutHint: String
        lateinit var connectionMode: String
        lateinit var connectionModeHint: String
        lateinit var modeTun: String
        lateinit var modeTunHint: String
        lateinit var modeProxy: String
        lateinit var modeProxyHint: String
        lateinit var modeTunPlusProxy: String
        lateinit var modeTunPlusProxyHint: String
        lateinit var themeTitle: String
        lateinit var themeDark: String
        lateinit var themeLight: String
        lateinit var themeGreen: String
        lateinit var themeAmoled: String
        lateinit var themeSystemShort: String
        lateinit var textSize: String
        lateinit var textSizeHint: String
        lateinit var textSizeSmall: String
        lateinit var textSizeNormal: String
        lateinit var textSizeLarge: String
        lateinit var textSizeHuge: String
        lateinit var language: String
        lateinit var languageAuto: String
        lateinit var languageRussian: String
        lateinit var languageEnglish: String
        lateinit var languagePersian: String
        lateinit var languageChinese: String
        lateinit var languageHint: String
        lateinit var connection: String
        lateinit var blockAds: String
        lateinit var blockAdsHint: String
        lateinit var autoConnect: String
        lateinit var autoConnectHint: String
        lateinit var autoConnectOnBoot: String
        lateinit var autoConnectOnBootHint: String
        lateinit var killSwitch: String
        lateinit var killSwitchHint: String
        lateinit var network: String
        lateinit var networkHint: String
        lateinit var mtu: String
        lateinit var mtuHint: String
        lateinit var ipType: String
        lateinit var ipTypeHint: String
        lateinit var ipAuto: String
        lateinit var ipv4: String
        lateinit var ipv6: String
        lateinit var fragmentation: String
        lateinit var fragmentationHint: String
        lateinit var fragmentPackets: String
        lateinit var fragmentPacketsHint: String
        lateinit var fragmentLength: String
        lateinit var fragmentLengthHint: String
        lateinit var fragmentInterval: String
        lateinit var fragmentIntervalHint: String
        lateinit var mux: String
        lateinit var muxHint: String
        lateinit var muxConcurrency: String
        lateinit var muxConcurrencyHint: String
        lateinit var muxXudp: String
        lateinit var muxXudpHint: String
        lateinit var advanced: String
        lateinit var advancedHint: String
        lateinit var advancedConnections: String
        lateinit var idleTimeout: String
        lateinit var idleTimeoutHint: String
        lateinit var maxTcpConnections: String
        lateinit var maxTcpConnectionsHint: String
        lateinit var maxUdpConnections: String
        lateinit var maxUdpConnectionsHint: String
        lateinit var logsStorage: String
        lateinit var logRetention: String
        lateinit var logRetentionHint: String
        lateinit var retentionForever: String
        lateinit var retention1d: String
        lateinit var retention3d: String
        lateinit var retention7d: String
        lateinit var retention14d: String
        lateinit var retention30d: String
        lateinit var excludedRoutes: String
        lateinit var excludedRoutesHint: String
        lateinit var excludedRoutesPlaceholder: String
        lateinit var advancedApplyHint: String
        lateinit var diagnostics: String
        lateinit var logsHint: String
        lateinit var viewLogs: String
        lateinit var viewLogsHint: String
        lateinit var logsConsole: String
        lateinit var logsConsoleEmpty: String
        lateinit var logsSearch: String
        lateinit var logsFilterAll: String
        lateinit var logsNoMatches: String
        lateinit var logsJumpToEnd: String
        lateinit var importLogs: String
        lateinit var importLogsHint: String
        lateinit var clearLogs: String
        lateinit var clearLogsHint: String
        lateinit var logsCleared: String
        lateinit var about: String
        lateinit var aboutDescription: String
        lateinit var githubProject: String
        lateinit var githubProjectHint: String
        lateinit var telegramChannel: String
        lateinit var telegramChannelHint: String
        lateinit var licensesTitle: String
        lateinit var licensesHint: String
        lateinit var licensesDescription: String
        lateinit var appVersion: String
        lateinit var coreVersion: String
        lateinit var activeSubscription: String
        lateinit var resetSettings: String
        lateinit var resetSettingsHint: String
        lateinit var resetDone: String
        lateinit var addedServers: (Int) -> String
        lateinit var noNewServers: String
        lateinit var unrecognizedInput: String
        lateinit var allSubscriptions: String
        lateinit var subscriptionsServersBadge: (subscriptions: Int, servers: Int) -> String
        lateinit var importAction: String
        lateinit var active: String
        lateinit var showServers: String
        lateinit var hideServers: String
        lateinit var noServersInSubscription: String
        lateinit var noSubscriptions: String
        lateinit var noSubscriptionsHint: String
        lateinit var deleteSubscription: (String) -> String
        lateinit var refreshSubscription: String
        lateinit var subscriptionSettings: String
        lateinit var subscriptionSettingsHint: String
        lateinit var userAgent: String
        lateinit var userAgentHint: String
        lateinit var serverSort: String
        lateinit var serverSortHint: String
        lateinit var sortSubscription: String
        lateinit var sortPing: String
        lateinit var sortName: String
        lateinit var updateInterval: String
        lateinit var updateIntervalHint: String
        lateinit var intervalNever: String
        lateinit var interval30m: String
        lateinit var interval60m: String
        lateinit var interval2h: String
        lateinit var interval6h: String
        lateinit var interval12h: String
        lateinit var interval24h: String
        lateinit var shareSubscriptions: String
        lateinit var shareSubscriptionsHint: String
        lateinit var shareDialogTitle: String
        lateinit var shareQrHint: String
        lateinit var shareQrTooLarge: String
        lateinit var shareEmpty: String
        lateinit var shareScanAction: String
        lateinit var shareScanPrompt: String
        lateinit var shareImporting: String
        lateinit var shareImported: (subscriptions: Int, servers: Int) -> String
        lateinit var shareImportPartial: (subscriptions: Int, servers: Int, failed: Int) -> String
        lateinit var shareNothingNew: String
        lateinit var shareImportFailed: String
        lateinit var editServerJson: String
        lateinit var serverJsonTitle: (String) -> String
        lateinit var serverJsonHint: String
        lateinit var serverJsonInvalid: String
        lateinit var serverJsonSaved: String
        lateinit var saveAction: String
        lateinit var fileAction: String
        lateinit var galleryQrAction: String
        lateinit var qrImageNoCode: String
        lateinit var importConfigs: String
        lateinit var importConfigsHint: String
        lateinit var configsDialogHint: String
        lateinit var configsNoServers: String
        lateinit var configsNothingSelected: String
        lateinit var selectAll: String
        lateinit var deselectAll: String
        lateinit var importFromFileAction: String
        lateinit var exportConfigsAction: String
        lateinit var configsExported: (Int) -> String
        lateinit var configsExportFailed: String
        lateinit var configsImportFailed: String
        lateinit var configsFileReadFailed: String
        lateinit var expiresLeft: (Long) -> String
        lateinit var expiredShort: String
        lateinit var noExpiry: String
        lateinit var trafficUsed: (used: String, limit: String) -> String
        lateinit var trafficUsedNoLimit: (String) -> String
        lateinit var formatBytes: (Long) -> String
        lateinit var addSubscriptionAction: String
        lateinit var subscriptionDialogTitle: String
        lateinit var subscriptionUrlLabel: String
        lateinit var pasteFromClipboard: String
        lateinit var pasteAction: String
        lateinit var scanQrAction: String
        lateinit var scanQrPrompt: String
        lateinit var clipboardNoHttpsUrl: String
        lateinit var importingSubscription: String
        lateinit var subscriptionAdded: (name: String, servers: Int) -> String
        lateinit var subscriptionUpdated: (name: String, servers: Int) -> String
        lateinit var errorInsecureConnection: String
        lateinit var errorInvalidUrl: String
        lateinit var errorNetwork: String
        lateinit var errorNoServersInSubscription: String
        lateinit var errorBadResponse: String
        lateinit var serversSubscriptionTitle: String
        lateinit var deleteServer: (String) -> String
        lateinit var pingAll: String
        lateinit var pingFailed: String
        lateinit var pingMs: (Long) -> String
        lateinit var settingsPing: String
        lateinit var settingsPingHint: String
        lateinit var pingScreenTitle: String
        lateinit var pingMethod: String
        lateinit var pingMethodGet: String
        lateinit var pingMethodHead: String
        lateinit var pingMethodTcp: String
        lateinit var pingMethodIcmp: String
        lateinit var pingTimeout: String
        lateinit var pingTimeoutHint: String
        lateinit var pingSeconds: (Int) -> String
        lateinit var pingUrlTest: String
        lateinit var pingUrlTestHint: String
        lateinit var pingUrlPresetGoogle: String
        lateinit var pingUrlPresetCloudflare: String
        lateinit var pingUrlPresetGithub: String
        lateinit var pingUrlOther: String
        lateinit var pingUrlLabel: String
        lateinit var pingUrlHint: String
        lateinit var defaultSubscriptionName: (Int) -> String
        lateinit var close: String
        lateinit var vpnActiveNotification: String
        lateinit var notificationConnectingTitle: String
        lateinit var notificationRunning: String
        lateinit var notificationServer: (String) -> String
        lateinit var notificationPing: (String) -> String
        lateinit var notificationPingNa: String
        lateinit var notificationModeTun: String
        lateinit var notificationModeProxy: String
        lateinit var notificationModeTunProxy: String
        lateinit var notificationKillSwitch: String
        lateinit var vpnChannelName: String
    }

    companion object {
        fun build(block: Builder.() -> Unit): OneBoxStrings =
            OneBoxStrings(Builder().apply(block))
    }
}

val RuStrings = OneBoxStrings.build {
    tabMain = "Главная"
    tabServer = "Серверы"
    tabSettings = "Настройки"

    statusStoppedTitle = "Остановлен"
    statusStoppedDescription = "Трафик идёт напрямую, без VPN"
    statusStartingTitle = "Запуск…"
    statusStartingDescription = "Поднимаем VPN-туннель"
    statusRunningTitle = "VPN включён"
    statusRunningDescription = "Трафик защищён туннелем"
    statusErrorTitle = "Ошибка"
    statusErrorDescription = "Проверьте конфиг и поделитесь логами"
    statusStoppedShort = "Выкл"
    statusStartingShort = "Запуск"
    statusRunningShort = "Вкл"
    statusErrorShort = "Ошибка"

    subscriptionServers = "Серверы подписки"
    starting = "Запуск…"
    connect = "Подключиться"
    disconnect = "Отключиться"
    retry = "Повторить"
    shareLogs = "Поделиться логами"
    logsChooser = "Логи OneBox"
    chooseSubscription = "Выбрать подписку"
    configMode = "JSON-конфиг"
    configModeHint = "Используется вставленный JSON-конфиг. Выберите подписку, чтобы переключиться на серверы."
    connectionTimeLabel = "Время подключения"
    trafficSentLabel = "Отправлено"
    trafficReceivedLabel = "Получено"

    settingsHint = "Изменения применяются сразу"
    appearance = "Внешний вид"
    appearanceHint = "Тема, размер текста и язык"
    connectionHint = "Режим трафика, реклама, автозапуск"
    diagnosticsHint = "Пинг и журнал приложения"
    aboutHint = "Версия, исходный код и связи"
    connectionMode = "Режим подключения"
    connectionModeHint = "Применяется при следующем подключении"
    modeTun = "TUN"
    modeTunHint = "Весь трафик через VPN-туннель"
    modeProxy = "Proxy"
    modeProxyHint = "Локальный прокси-порт, без туннеля"
    modeTunPlusProxy = "TUN + Proxy"
    modeTunPlusProxyHint = "Туннель плюс локальный прокси-порт"
    themeTitle = "Тема оформления"
    themeDark = "Тёмная"
    themeLight = "Светлая"
    themeGreen = "Зелёная"
    themeAmoled = "AMOLED чёрная"
    themeSystemShort = "Система"
    textSize = "Размер текста"
    textSizeHint = "Применяется ко всему интерфейсу"
    textSizeSmall = "Мелкий"
    textSizeNormal = "Обычный"
    textSizeLarge = "Крупный"
    textSizeHuge = "Очень крупный"
    language = "Язык"
    languageAuto = "Авто (системный)"
    languageRussian = "Русский"
    languageEnglish = "English"
    languagePersian = "فارسی"
    languageChinese = "中文"
    languageHint = "Авто — по системному языку устройства"
    connection = "Подключение"
    blockAds = "Блокировать рекламу"
    blockAdsHint = "Рекламные и трекинговые домены — при следующем подключении"
    autoConnect = "Автоподключение"
    autoConnectHint = "Запускать VPN при старте, если доступ уже разрешён"
    autoConnectOnBoot = "Автозапуск при загрузке"
    autoConnectOnBootHint = "Поднимать VPN после перезагрузки устройства"
    killSwitch = "Kill Switch"
    killSwitchHint = "Блокировать интернет, пока VPN не подключён"
    network = "Сеть"
    networkHint = "MTU, тип IP, фрагментация и MUX"
    mtu = "MTU туннеля"
    mtuHint = "Размер пакета туннеля, байты"
    ipType = "Тип IP"
    ipTypeHint = "Предпочтительное семейство адресов при разрешении доменов"
    ipAuto = "Авто"
    ipv4 = "IPv4"
    ipv6 = "IPv6"
    fragmentation = "Фрагментация TLS"
    fragmentationHint = "Дробить TLS-хендшейк для обхода DPI (VLESS/VMess/Trojan)"
    fragmentPackets = "Фрагментируемые пакеты"
    fragmentPacketsHint = "tlshello или диапазон, например 1-3"
    fragmentLength = "Длина фрагмента"
    fragmentLengthHint = "Диапазон в байтах, например 100-200"
    fragmentInterval = "Интервал фрагмента"
    fragmentIntervalHint = "Пауза между фрагментами, мс, например 10-20"
    mux = "MUX"
    muxHint = "Мультиплексирование соединений (VLESS/VMess/Trojan)"
    muxConcurrency = "Параллельные соединения"
    muxConcurrencyHint = "Число TCP-соединений в одном mux-канале"
    muxXudp = "Параллельные UDP"
    muxXudpHint = "Число UDP-соединений (XUDP)"
    advanced = "Расширенные"
    advancedHint = "Тайм-аут простоя, лимиты соединений, логи и маршруты"
    advancedConnections = "Соединения"
    idleTimeout = "Тайм-аут простоя"
    idleTimeoutHint = "Закрывать неактивные соединения, секунды (0 — без ограничения)"
    maxTcpConnections = "Максимум TCP-соединений"
    maxTcpConnectionsHint = "Одновременных TCP в одном mux-канале (при включённом MUX)"
    maxUdpConnections = "Максимум UDP-соединений"
    maxUdpConnectionsHint = "Одновременных UDP в одном mux-канале (при включённом MUX)"
    logsStorage = "Хранение логов"
    logRetention = "Срок хранения"
    logRetentionHint = "Сколько времени хранить записи журнала"
    retentionForever = "Бессрочно"
    retention1d = "1 день"
    retention3d = "3 дня"
    retention7d = "7 дней"
    retention14d = "14 дней"
    retention30d = "30 дней"
    excludedRoutes = "Исключённые маршруты"
    excludedRoutesHint = "IP-диапазоны (CIDR) вне туннеля, по одному в строке или через запятую"
    excludedRoutesPlaceholder = "192.168.0.0/16\n10.0.0.0/8"
    advancedApplyHint = "Применяется при следующем подключении"
    diagnostics = "Диагностика"
    logsHint = "Помогут разобраться в ошибках подключения"
    viewLogs = "Посмотреть логи"
    viewLogsHint = "Консоль журнала приложения"
    logsConsole = "Логи"
    logsConsoleEmpty = "Журнал пуст"
    importLogs = "Импортировать логи"
    importLogsHint = "Передать журнал файлом"
    clearLogs = "Очистить логи"
    clearLogsHint = "Удалить сохранённые записи"
    logsCleared = "Логи очищены"
    logsSearch = "Поиск по журналу"
    logsFilterAll = "Все"
    logsNoMatches = "Совпадений не найдено"
    logsJumpToEnd = "К концу журнала"
    about = "О приложении"
    aboutDescription = "Открытый VPN-клиент на ядре xray: VLESS, VMess, Trojan, Shadowsocks, SOCKS и Hysteria2."
    githubProject = "GitHub"
    githubProjectHint = "github.com/StrelaTech/onebox"
    telegramChannel = "Telegram"
    telegramChannelHint = "t.me/StrelaTech"
    licensesTitle = "Лицензии open-source"
    licensesHint = "Код и библиотеки проекта"
    licensesDescription = """
        OneBox — открытый исходный код (лицензия проекта в репозитории).

        xray-core (github.com/xtls/xray-core) — лицензия MIT: ядро VPN-подключений.
        quic-go (github.com/quic-go/quic-go) — лицензия MIT: транспорт HTTP/3 в Hysteria2.
        gomobile (github.com/golang/go / golang.org/x/mobile) — лицензия BSD-3: Go на Android.
        Jetpack Compose, AndroidX, Kotlin (Google, JetBrains) — лицензия Apache 2.0.
    """.trimIndent()
    appVersion = "Версия приложения"
    coreVersion = "Ядро xray"
    activeSubscription = "Активная подписка"
    resetSettings = "Сбросить настройки"
    resetSettingsHint = "Всё: настройки, подписки и конфиг"
    resetDone = "Настройки сброшены"

    addedServers = { count -> "Добавлено серверов: $count" }
    noNewServers = "Новых серверов не найдено: дубликаты или ошибка разбора"
    unrecognizedInput = "Не удалось распознать формат: вставьте ссылки, JSON или base64"
    allSubscriptions = "Все подписки"
    subscriptionsServersBadge = { subscriptions, servers -> "подп. $subscriptions · серв. $servers" }
    importAction = "Импортировать"
    active = "активна"
    showServers = "Показать список серверов"
    hideServers = "Скрыть список серверов"
    noServersInSubscription = "В подписке пока нет серверов"
    noSubscriptions = "Подписок пока нет"
    noSubscriptionsHint = "Импортируйте подписку"
    deleteSubscription = { name -> "Удалить подписку $name" }
    refreshSubscription = "Обновить подписку"
    subscriptionSettings = "Подписки"
    subscriptionSettingsHint = "Обновление, сортировка серверов и User-Agent"
    userAgent = "User-Agent"
    userAgentHint = "Заголовок запросов к серверам подписок"
    serverSort = "Сортировка серверов"
    serverSortHint = "Порядок серверов в списке подписки"
    sortSubscription = "Как в подписке"
    sortPing = "По пингу"
    sortName = "По имени"
    updateInterval = "Интервал обновления"
    updateIntervalHint = "Автоматически обновлять URL-подписки в фоне"
    intervalNever = "Никогда"
    interval30m = "30 минут"
    interval60m = "60 минут"
    interval2h = "2 часа"
    interval6h = "6 часов"
    interval12h = "12 часов"
    interval24h = "24 часа"

    shareSubscriptions = "Поделиться"
    shareSubscriptionsHint = "QR-код со всеми подписками и конфигами"
    shareDialogTitle = "Поделиться подписками"
    shareQrHint = "Отсканируйте код в OneBox на другом устройстве"
    shareQrTooLarge = "Слишком много данных для одного QR-кода"
    shareEmpty = "Нет подписок для обмена"
    shareScanAction = "Сканировать QR-код"
    shareScanPrompt = "Наведите камеру на QR-код OneBox"
    shareImporting = "Добавление подписок…"
    shareImported = { subscriptions, servers -> "Добавлено подписок: $subscriptions, серверов: $servers" }
    shareImportPartial = { subscriptions, servers, failed ->
        "Добавлено подписок: $subscriptions, серверов: $servers; ошибок: $failed"
    }
    shareNothingNew = "Новых подписок или серверов нет"
    shareImportFailed = "QR-код не распознан или не содержит подписок OneBox"

    editServerJson = "Изменить JSON сервера"
    serverJsonTitle = { name -> "JSON: $name" }
    serverJsonHint = "Полный конфиг сервера. Неверный JSON не сохранится."
    serverJsonInvalid = "Некорректный JSON или обязательные поля пусты"
    serverJsonSaved = "Сервер сохранён"
    saveAction = "Сохранить"
    fileAction = "Файл"
    galleryQrAction = "QR из галереи"
    qrImageNoCode = "В изображении не найден QR-код"
    importConfigs = "Импорт конфигов"
    importConfigsHint = "Выгрузить выбранные конфиги в файл или импортировать файл"
    configsDialogHint = "Выберите серверы и JSON-подписки для выгрузки одним массивом."
    configsNoServers = "Нет серверов или JSON-подписок для выгрузки"
    configsNothingSelected = "Ничего не выбрано"
    selectAll = "Выбрать все"
    deselectAll = "Снять выбор"
    importFromFileAction = "Из файла"
    exportConfigsAction = "В файл"
    configsExported = { count -> "Выгружено конфигов: $count" }
    configsExportFailed = "Не удалось записать файл"
    configsImportFailed = "Не удалось импортировать конфиги"
    configsFileReadFailed = "Не удалось прочитать файл"

    expiresLeft = { millis -> formatRemainingWith(millis, LOCALE_RU, RU_REMAINING_UNITS, "истекла") }
    expiredShort = "истекла"
    noExpiry = "Бессрочная"
    trafficUsed = { used, limit -> "Трафик: $used из $limit" }
    trafficUsedNoLimit = { used -> "Трафик: $used / ∞" }
    formatBytes = { bytes -> formatBytesWith(bytes, LOCALE_RU, BYTES_UNITS_RU) }

    addSubscriptionAction = "Добавить"
    subscriptionDialogTitle = "Добавить подписку"
    subscriptionUrlLabel = "URL, ссылки серверов, JSON или base64"
    pasteFromClipboard = "Вставить из буфера обмена"
    pasteAction = "Вставить"
    scanQrAction = "QR-код"
    scanQrPrompt = "Наведите камеру на QR-код"
    clipboardNoHttpsUrl = "Буфер обмена пуст или не содержит ссылку/JSON"
    importingSubscription = "Загрузка подписки…"
    subscriptionAdded = { name, servers -> "Подписка «$name» добавлена: серверов $servers" }
    subscriptionUpdated = { name, servers -> "Подписка «$name» обновлена: серверов $servers" }
    errorInsecureConnection = "Небезопасное соединение: разрешены только ссылки https://"
    errorInvalidUrl = "Некорректный формат ссылки"
    errorNetwork = "Ошибка сети: не удалось скачать подписку"
    errorNoServersInSubscription = "В подписке не найдено серверов"
    errorBadResponse = "Неверный формат ответа сервера"
    serversSubscriptionTitle = "Серверы"

    deleteServer = { name -> "Удалить сервер $name" }
    pingAll = "Пинг всех"
    pingFailed = "нет"
    pingMs = { millis -> "$millis мс" }

    settingsPing = "Пинг"
    settingsPingHint = "Метод, тайм-аут и URL-тест"
    pingScreenTitle = "Пинг"
    pingMethod = "Метод пинга"
    pingMethodGet = "HTTP GET"
    pingMethodHead = "HTTP HEAD"
    pingMethodTcp = "TCP"
    pingMethodIcmp = "ICMP"
    pingTimeout = "Тайм-аут"
    pingTimeoutHint = "Ждать ответ не дольше"
    pingSeconds = { seconds -> "$seconds с" }
    pingUrlTest = "URL-тест"
    pingUrlTestHint = "Адрес для GET/HEAD"
    pingUrlPresetGoogle = "Google · generate_204"
    pingUrlPresetCloudflare = "Cloudflare · generate_204"
    pingUrlPresetGithub = "GitHub · robots.txt"
    pingUrlOther = "Другой URL…"
    pingUrlLabel = "URL"
    pingUrlHint = "Для GET/HEAD"

    defaultSubscriptionName = { number -> "Подписка $number" }
    close = "Закрыть"
    vpnActiveNotification = "VPN активен"
    notificationConnectingTitle = "Подключение…"
    notificationRunning = "Подключено"
    notificationServer = { name -> "Сервер: $name" }
    notificationPing = { ms -> "Пинг: $ms" }
    notificationPingNa = "Пинг: —"
    notificationModeTun = "TUN-режим"
    notificationModeProxy = "Proxy-режим"
    notificationModeTunProxy = "TUN + Proxy"
    notificationKillSwitch = "Kill Switch: интернет заблокирован"
    vpnChannelName = "OneBox VPN"
}

val EnStrings = OneBoxStrings.build {
    tabMain = "Main"
    tabServer = "Servers"
    tabSettings = "Settings"

    statusStoppedTitle = "Stopped"
    statusStoppedDescription = "Traffic goes directly, without VPN"
    statusStartingTitle = "Starting…"
    statusStartingDescription = "Bringing up the VPN tunnel"
    statusRunningTitle = "VPN is on"
    statusRunningDescription = "Traffic is protected by the tunnel"
    statusErrorTitle = "Error"
    statusErrorDescription = "Check the config and share the logs"
    statusStoppedShort = "Off"
    statusStartingShort = "Starting"
    statusRunningShort = "On"
    statusErrorShort = "Error"

    subscriptionServers = "Subscription servers"
    starting = "Starting…"
    connect = "Connect"
    disconnect = "Disconnect"
    retry = "Retry"
    shareLogs = "Share logs"
    logsChooser = "OneBox logs"
    chooseSubscription = "Choose a subscription"
    configMode = "JSON config"
    configModeHint = "The pasted JSON config is in use. Choose a subscription to switch to servers."
    connectionTimeLabel = "Connected time"
    trafficSentLabel = "Sent"
    trafficReceivedLabel = "Received"

    settingsHint = "Changes apply immediately"
    appearance = "Appearance"
    appearanceHint = "Theme, text size, and language"
    connectionHint = "Traffic mode, ads, auto-start"
    diagnosticsHint = "Ping and app log"
    aboutHint = "Version, source code, and links"
    connectionMode = "Connection mode"
    connectionModeHint = "Applied on the next connection"
    modeTun = "TUN"
    modeTunHint = "All traffic through the VPN tunnel"
    modeProxy = "Proxy"
    modeProxyHint = "Local proxy port, no tunnel"
    modeTunPlusProxy = "TUN + Proxy"
    modeTunPlusProxyHint = "Tunnel plus a local proxy port"
    themeTitle = "Theme"
    themeDark = "Dark"
    themeLight = "Light"
    themeGreen = "Green"
    themeAmoled = "AMOLED black"
    themeSystemShort = "System"
    textSize = "Text size"
    textSizeHint = "Applies to the entire interface"
    textSizeSmall = "Small"
    textSizeNormal = "Normal"
    textSizeLarge = "Large"
    textSizeHuge = "Extra large"
    language = "Language"
    languageAuto = "Auto (system)"
    languageRussian = "Русский"
    languageEnglish = "English"
    languagePersian = "فارسی"
    languageChinese = "中文"
    languageHint = "Auto follows the device language"
    connection = "Connection"
    blockAds = "Block ads"
    blockAdsHint = "Ad and tracking domains — on the next connection"
    autoConnect = "Auto-connect"
    autoConnectHint = "Start VPN on launch if access is already granted"
    autoConnectOnBoot = "Start on boot"
    autoConnectOnBootHint = "Bring VPN up after the device restarts"
    killSwitch = "Kill Switch"
    killSwitchHint = "Block the internet while VPN is not connected"
    network = "Network"
    networkHint = "MTU, IP type, fragmentation and MUX"
    mtu = "Tunnel MTU"
    mtuHint = "Tunnel packet size, bytes"
    ipType = "IP type"
    ipTypeHint = "Preferred address family for DNS resolution"
    ipAuto = "Auto"
    ipv4 = "IPv4"
    ipv6 = "IPv6"
    fragmentation = "TLS fragmentation"
    fragmentationHint = "Split the TLS handshake to bypass DPI (VLESS/VMess/Trojan)"
    fragmentPackets = "Packets to fragment"
    fragmentPacketsHint = "tlshello or a range such as 1-3"
    fragmentLength = "Fragment length"
    fragmentLengthHint = "Byte range, for example 100-200"
    fragmentInterval = "Fragment interval"
    fragmentIntervalHint = "Pause between fragments in ms, for example 10-20"
    mux = "MUX"
    muxHint = "Connection multiplexing (VLESS/VMess/Trojan)"
    muxConcurrency = "Concurrent connections"
    muxConcurrencyHint = "TCP connections per mux channel"
    muxXudp = "Concurrent UDP"
    muxXudpHint = "UDP connections (XUDP)"
    advanced = "Advanced"
    advancedHint = "Idle timeout, connection limits, logs and routes"
    advancedConnections = "Connections"
    idleTimeout = "Idle timeout"
    idleTimeoutHint = "Close inactive connections after N seconds (0 — no limit)"
    maxTcpConnections = "Max TCP connections"
    maxTcpConnectionsHint = "Concurrent TCP per mux channel (when MUX is on)"
    maxUdpConnections = "Max UDP connections"
    maxUdpConnectionsHint = "Concurrent UDP per mux channel (when MUX is on)"
    logsStorage = "Log storage"
    logRetention = "Retention"
    logRetentionHint = "How long to keep log entries"
    retentionForever = "Forever"
    retention1d = "1 day"
    retention3d = "3 days"
    retention7d = "7 days"
    retention14d = "14 days"
    retention30d = "30 days"
    excludedRoutes = "Excluded routes"
    excludedRoutesHint = "IP ranges (CIDR) outside the tunnel, one per line or comma-separated"
    excludedRoutesPlaceholder = "192.168.0.0/16\n10.0.0.0/8"
    advancedApplyHint = "Applies on the next connection"
    diagnostics = "Diagnostics"
    logsHint = "Helps diagnose connection problems"
    viewLogs = "View logs"
    viewLogsHint = "In-app log console"
    logsConsole = "Logs"
    logsConsoleEmpty = "Log is empty"
    importLogs = "Import logs"
    importLogsHint = "Share the log file"
    clearLogs = "Clear logs"
    clearLogsHint = "Delete saved entries"
    logsCleared = "Logs cleared"
    logsSearch = "Search the log"
    logsFilterAll = "All"
    logsNoMatches = "No matching entries"
    logsJumpToEnd = "Jump to end of log"
    about = "About"
    aboutDescription = "Open-source VPN client on the xray core: VLESS, VMess, Trojan, Shadowsocks, SOCKS, and Hysteria2."
    githubProject = "GitHub"
    githubProjectHint = "github.com/StrelaTech/onebox"
    telegramChannel = "Telegram"
    telegramChannelHint = "t.me/StrelaTech"
    licensesTitle = "Open-source licenses"
    licensesHint = "Project code and libraries"
    licensesDescription = """
        OneBox is open source (the project license lives in the repository).

        xray-core (github.com/xtls/xray-core) — MIT: the VPN core.
        quic-go (github.com/quic-go/quic-go) — MIT: HTTP/3 transport in Hysteria2.
        gomobile (github.com/golang/go / golang.org/x/mobile) — BSD-3: Go on Android.
        Jetpack Compose, AndroidX, Kotlin (Google, JetBrains) — Apache 2.0.
    """.trimIndent()
    appVersion = "App version"
    coreVersion = "xray core"
    activeSubscription = "Active subscription"
    resetSettings = "Reset settings"
    resetSettingsHint = "Everything: settings, subscriptions, and config"
    resetDone = "Settings reset"

    addedServers = { count -> "Servers added: $count" }
    noNewServers = "No new servers found: duplicates or a parse error"
    unrecognizedInput = "Could not detect the format: paste links, JSON, or base64"
    allSubscriptions = "All subscriptions"
    subscriptionsServersBadge = { subscriptions, servers -> "sub. $subscriptions · srv. $servers" }
    importAction = "Import"
    active = "active"
    showServers = "Show server list"
    hideServers = "Hide server list"
    noServersInSubscription = "This subscription has no servers yet"
    noSubscriptions = "No subscriptions yet"
    noSubscriptionsHint = "Import a subscription"
    deleteSubscription = { name -> "Delete subscription $name" }
    refreshSubscription = "Refresh subscription"
    subscriptionSettings = "Subscriptions"
    subscriptionSettingsHint = "Updates, server sorting and User-Agent"
    userAgent = "User-Agent"
    userAgentHint = "Header for subscription server requests"
    serverSort = "Server sorting"
    serverSortHint = "Order of servers inside a subscription"
    sortSubscription = "As in subscription"
    sortPing = "By ping"
    sortName = "By name"
    updateInterval = "Update interval"
    updateIntervalHint = "Refresh URL subscriptions in the background"
    intervalNever = "Never"
    interval30m = "30 minutes"
    interval60m = "60 minutes"
    interval2h = "2 hours"
    interval6h = "6 hours"
    interval12h = "12 hours"
    interval24h = "24 hours"

    shareSubscriptions = "Share"
    shareSubscriptionsHint = "QR code with all subscriptions and configs"
    shareDialogTitle = "Share subscriptions"
    shareQrHint = "Scan the code in OneBox on another device"
    shareQrTooLarge = "Too much data for a single QR code"
    shareEmpty = "No subscriptions to share"
    shareScanAction = "Scan QR code"
    shareScanPrompt = "Point the camera at the OneBox QR code"
    shareImporting = "Adding subscriptions…"
    shareImported = { subscriptions, servers -> "Subscriptions added: $subscriptions, servers: $servers" }
    shareImportPartial = { subscriptions, servers, failed ->
        "Subscriptions added: $subscriptions, servers: $servers; errors: $failed"
    }
    shareNothingNew = "No new subscriptions or servers"
    shareImportFailed = "QR code was not recognized or contains no OneBox subscriptions"

    editServerJson = "Edit server JSON"
    serverJsonTitle = { name -> "JSON: $name" }
    serverJsonHint = "Full server config. Invalid JSON will not be saved."
    serverJsonInvalid = "Invalid JSON or required fields are empty"
    serverJsonSaved = "Server saved"
    saveAction = "Save"
    fileAction = "File"
    galleryQrAction = "QR from gallery"
    qrImageNoCode = "No QR code found in the image"
    importConfigs = "Import configs"
    importConfigsHint = "Export selected configs to a file or import a file"
    configsDialogHint = "Select servers and JSON subscriptions to export as one array."
    configsNoServers = "No servers or JSON subscriptions to export"
    configsNothingSelected = "Nothing selected"
    selectAll = "Select all"
    deselectAll = "Deselect all"
    importFromFileAction = "From file"
    exportConfigsAction = "To file"
    configsExported = { count -> "Configs exported: $count" }
    configsExportFailed = "Could not write the file"
    configsImportFailed = "Could not import configs"
    configsFileReadFailed = "Could not read the file"

    expiresLeft = { millis -> formatRemainingWith(millis, Locale.ENGLISH, EN_REMAINING_UNITS, "expired") }
    expiredShort = "expired"
    noExpiry = "No expiry"
    trafficUsed = { used, limit -> "Traffic: $used of $limit" }
    trafficUsedNoLimit = { used -> "Traffic: $used / ∞" }
    formatBytes = { bytes -> formatBytesWith(bytes, Locale.ENGLISH, BYTES_UNITS_EN) }

    addSubscriptionAction = "Add"
    subscriptionDialogTitle = "Add subscription"
    subscriptionUrlLabel = "URL, server links, JSON, or base64"
    pasteFromClipboard = "Paste from clipboard"
    pasteAction = "Paste"
    scanQrAction = "QR code"
    scanQrPrompt = "Point the camera at the QR code"
    clipboardNoHttpsUrl = "Clipboard is empty or has no link/JSON"
    importingSubscription = "Downloading subscription…"
    subscriptionAdded = { name, servers -> "Subscription “$name” added: $servers servers" }
    subscriptionUpdated = { name, servers -> "Subscription “$name” updated: $servers servers" }
    errorInsecureConnection = "Insecure connection: only https:// links are allowed"
    errorInvalidUrl = "Invalid link format"
    errorNetwork = "Network error: could not download the subscription"
    errorNoServersInSubscription = "No servers found in the subscription"
    errorBadResponse = "Unexpected server response format"
    serversSubscriptionTitle = "Servers"

    deleteServer = { name -> "Delete server $name" }
    pingAll = "Ping all"
    pingFailed = "none"
    pingMs = { millis -> "$millis ms" }

    settingsPing = "Ping"
    settingsPingHint = "Method, timeout, and URL test"
    pingScreenTitle = "Ping"
    pingMethod = "Ping method"
    pingMethodGet = "HTTP GET"
    pingMethodHead = "HTTP HEAD"
    pingMethodTcp = "TCP"
    pingMethodIcmp = "ICMP"
    pingTimeout = "Timeout"
    pingTimeoutHint = "Maximum wait for a reply"
    pingSeconds = { seconds -> "$seconds s" }
    pingUrlTest = "URL test"
    pingUrlTestHint = "Address for GET/HEAD"
    pingUrlPresetGoogle = "Google · generate_204"
    pingUrlPresetCloudflare = "Cloudflare · generate_204"
    pingUrlPresetGithub = "GitHub · robots.txt"
    pingUrlOther = "Custom URL…"
    pingUrlLabel = "URL"
    pingUrlHint = "For GET/HEAD"

    defaultSubscriptionName = { number -> "Subscription $number" }
    close = "Close"
    vpnActiveNotification = "VPN is on"
    notificationConnectingTitle = "Connecting…"
    notificationRunning = "Connected"
    notificationServer = { name -> "Server: $name" }
    notificationPing = { ms -> "Ping: $ms" }
    notificationPingNa = "Ping: —"
    notificationModeTun = "TUN mode"
    notificationModeProxy = "Proxy mode"
    notificationModeTunProxy = "TUN + Proxy"
    notificationKillSwitch = "Kill Switch: internet blocked"
    vpnChannelName = "OneBox VPN"
}

fun stringsFor(language: AppLanguage): OneBoxStrings = when (AppLanguage.resolve(language)) {
    AppLanguage.AUTO -> EnStrings
    AppLanguage.RU -> RuStrings
    AppLanguage.EN -> EnStrings
    AppLanguage.FA -> FaStrings
    AppLanguage.ZH -> ZhStrings
}

/**
 * Остаток срока подписки: «Осталось 45 дн.» / "45 d left".
 * Истёкшая подписка — «истекла» / "expired". До двух суток считаем в часах,
 * до двух месяцев — в днях, дальше — в месяцах (вверх — неполный час/день
 * уже целый).
 */
internal fun formatRemainingWith(millis: Long, locale: Locale, units: Array<String>, expired: String): String {
    val diff = millis - System.currentTimeMillis()
    if (diff <= 0) return expired
    val hours = (diff + MILLIS_PER_HOUR - 1) / MILLIS_PER_HOUR
    val (count, unit) = when {
        hours < 48L -> hours to units[0]
        hours < 48L * 60L -> (hours + 23L) / 24L to units[1]
        else -> Math.round(hours / 24.0 / 30.436875).toLong().coerceAtLeast(2L) to units[2]
    }
    return when (locale.language) {
        "ru" -> "Осталось $count $unit"
        "fa" -> "باقی‌مانده $count $unit"
        "zh" -> "剩余 $count $unit"
        else -> "$count $unit left"
    }
}

internal const val MILLIS_PER_HOUR = 3_600_000L

internal val EN_REMAINING_UNITS = arrayOf("h", "d", "mo")

/**
 * Человекочитаемый размер трафика: 2048 → «2 КБ».
 * До килобайта байты не дробятся, выше — одна десятая.
 */
internal fun formatBytesWith(bytes: Long, locale: Locale, units: Array<String>): String {
    if (bytes < 0) return "—"
    var value = bytes.toDouble()
    var index = 0
    while (value >= 1024.0 && index < units.size - 1) {
        value /= 1024.0
        index++
    }
    return if (index == 0) {
        "$bytes ${units[0]}"
    } else {
        val pattern = if (value % 1.0 == 0.0) "%.0f %s" else "%.1f %s"
        String.format(locale, pattern, value, units[index])
    }
}

internal val LOCALE_RU = Locale("ru")
internal val LOCALE_FA = Locale("fa")
internal val LOCALE_ZH = Locale.SIMPLIFIED_CHINESE
internal val RU_REMAINING_UNITS = arrayOf("ч.", "дн.", "мес.")
internal val FA_REMAINING_UNITS = arrayOf("ساعت", "روز", "ماه")
internal val ZH_REMAINING_UNITS = arrayOf("小时", "天", "个月")

internal val BYTES_UNITS_RU = arrayOf("Б", "КБ", "МБ", "ГБ", "ТБ")
internal val BYTES_UNITS_EN = arrayOf("B", "KB", "MB", "GB", "TB")
internal val BYTES_UNITS_FA = arrayOf("بایت", "کیلوبایت", "مگابایت", "گیگابایت", "ترابایت")
internal val BYTES_UNITS_ZH = arrayOf("字节", "KB", "MB", "GB", "TB")
