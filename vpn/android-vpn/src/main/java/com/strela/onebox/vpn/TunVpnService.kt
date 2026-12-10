package com.strela.onebox.vpn

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.IpPrefix
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.PingState
import com.strela.onebox.api.TunDevice
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.api.VpnStatus
import com.strela.onebox.api.normalizeExcludedRoutes
import com.strela.onebox.vpn.R
import com.strela.onebox.log.AppLog
import com.strela.onebox.settings.SettingsStore
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch

/**
 * VPN-сервис: поднимает tun-интерфейс и отдаёт его fd активному ядру через
 * прослойку [VpnConnector] (tun-инбаунд). Сервис нейтрален к ядру:
 * xray или будущие ядра для него неразличимы.
 *
 * Петля маршрутизации исключена через addDisallowedApplication(наш пакет):
 * трафик самого приложения (исходящие dial'ы ядра) идёт мимо туннеля.
 */
class TunVpnService : VpnService() {

    private var tunPfd: ParcelFileDescriptor? = null
    private var tunFd = -1
    private var fdDetached = false

    /** Сервис сейчас работает как Kill Switch: туннель есть, ядра нет, трафик дропается. */
    @Volatile
    private var killSwitchActive = false

    /** Живёт, пока поднят foreground: обновляет уведомление по статусу/пингу/серверу. */
    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private var notificationJob: Job? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Инициализация процесса (лог, хранилища, ядра) гарантирована
        // OneBoxApplication — она выполняется до любого компонента.
        AppLog.i("onStartCommand: action=${intent?.action}")
        when (intent?.action) {
            ACTION_CONNECT -> connect()
            ACTION_DISCONNECT -> shutdown()
            ACTION_KILL_SWITCH -> connectKillSwitch()
            ACTION_STOP_KILL_SWITCH -> stopKillSwitchIfBlocking()
            else -> {}
        }
        return START_NOT_STICKY
    }

    /**
     * Жёсткое выключение по кнопке «Отключить»:
     *  1) сразу снимаем foreground — уведомление «VPN активен» гаснет мгновенно;
     *  2) в фоне гасим ядро с таймаутом — зависший Close() не держит туннель;
     *  3) рвём tun-fd принудительно всегда: ядро fd само не закрывает никогда
     *     (AndroidTun.Close() в xray-core — заглушка, а tun-хендлер не вызывается
     *     при Instance.Close()) — если fd не закрыть здесь, туннель остаётся
     *     поднятым до смерти процесса;
     *  4) в любом случае закрываем ресурсы и останавливаем сервис.
     */
    private fun shutdown() {
        AppLog.i("shutdown: жёсткое отключение туннеля")
        notificationJob?.cancel()
        // Если включён Kill Switch, уведомление не убираем: сервис сразу
        // перейдёт в режим блокировки и обязан остаться foreground.
        if (!SettingsStore.killSwitch.value) stopForeground(STOP_FOREGROUND_REMOVE)
        Thread {
            if (VpnConnector.isRunning) {
                val stopped = VpnConnector.stopBlocking()
                if (!stopped) AppLog.w("shutdown: ядро не остановилось за таймаут")
            }
            forceCloseTun()
            if (SettingsStore.killSwitch.value) {
                AppLog.i("shutdown: Kill Switch включён — перехожу в режим блокировки")
                killSwitchActive = false
                connectKillSwitchInternal()
            } else {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopVpn()
            }
        }.start()
    }

    /**
     * Рвёт tun, закрывая fd напрямую: fd после detachFd() формально принадлежит
     * ядру, но оно его не закрывает (AndroidTun.Close() в xray-core — заглушка),
     * поэтому именно сервис закрывает fd при любом выключении — не дожидаясь,
     * «когда ядро освободится».
     */
    private fun forceCloseTun() {
        if (tunFd < 0) return
        AppLog.w("forceCloseTun: закрываю tun-fd $tunFd напрямую")
        try {
            ParcelFileDescriptor.adoptFd(tunFd).close()
        } catch (e: Exception) {
            AppLog.w("forceCloseTun: ошибка закрытия fd", e)
        }
        tunFd = -1
        fdDetached = false
        killSwitchActive = false
        tunPfd = null
    }

    private fun connect() {
        AppLog.i("connect: поднимаю foreground-уведомление")
        startInForeground()

        // Kill Switch держал чёрный tun — снимаем его перед обычным подключением.
        if (killSwitchActive) {
            AppLog.i("connect: снимаю Kill Switch перед обычным подключением")
            forceCloseTun()
            killSwitchActive = false
        }
        startNotificationUpdates()

        // Если ядро уже поднято — гасим всё и выходим (без блокировки главного потока)
        if (VpnConnector.isRunning) {
            AppLog.w("connect: ядро уже запущено, останавливаю")
            shutdown()
            return
        }

        val mode = VpnConnector.connectionMode() ?: ConnectionMode.TUN

        // Режим Proxy — туннель не поднимается вовсе: ядро держит только
        // локальный socks-порт, пользователь направляет на него трафик сам.
        if (mode == ConnectionMode.PROXY) {
            AppLog.i("connect: режим Proxy — без establish()")
            VpnConnector.startProxy { message ->
                AppLog.e("connect: ядро не стартовало (Proxy): $message")
                stopVpn()
            }
            return
        }

        AppLog.i("connect: вызываю establish()")
        val network = SettingsStore.networkOptions.value
        val excluded = normalizeExcludedRoutes(network.excludedRoutes)
        if (excluded.isNotEmpty() && Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            AppLog.w("connect: excludeRoute недоступен до Android 13 — исключения учтены только в маршрутизации ядра")
        }
        val pfd = try {
            Builder()
                .setSession("OneBox")
                .addAddress("172.19.0.1", 32)
                .addRoute("0.0.0.0", 0)
                .addRoute("::", 0)
                .addDnsServer("8.8.8.8")
                .addDnsServer("1.1.1.1")
                .setMtu(network.mtu)
                .apply {
                    // исключаем себя из туннеля — иначе dial'ы ядра зациклятся
                    try {
                        addDisallowedApplication(packageName)
                    } catch (e: PackageManager.NameNotFoundException) {
                        AppLog.w("addDisallowedApplication: пакет не найден", e)
                    }
                    // Исключённые маршруты физически выводятся из tun (API 33+).
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        excluded.forEach { route ->
                            runCatching { excludeRoute(parseIpPrefix(route)) }
                                .onFailure { AppLog.w("connect: неверный исключённый маршрут $route", it) }
                        }
                    }
                }
                .establish()
        } catch (e: Exception) {
            AppLog.e("establish() бросил исключение", e)
            VpnConnector.onVpnError(e.message ?: "establish() failed")
            stopVpn()
            return
        }

        if (pfd == null) {
            // null = пользователь отменил или есть другой активный VPN
            AppLog.w("establish() вернул null (отмена/чужой VPN)")
            VpnConnector.onVpnRevoked()
            stopVpn()
            return
        }

        val fd = pfd.detachFd()
        tunFd = fd
        fdDetached = true
        killSwitchActive = false
        AppLog.i("connect: tun поднят, fd=$fd")
        tunPfd = pfd
        VpnConnector.startTun(TunDevice.Descriptor(fd, network.mtu)) { message ->
            AppLog.e("connect: ядро не стартовало: $message")
            closeDetachedTun()
            stopVpn()
        }
    }

    /** CIDR-строка («10.0.0.0/8») → [IpPrefix] для [Builder.excludeRoute]. */
    private fun parseIpPrefix(route: String): IpPrefix {
        val slash = route.indexOf('/')
        require(slash > 0) { "не CIDR: $route" }
        val address = java.net.InetAddress.getByName(route.substring(0, slash))
        val prefix = route.substring(slash + 1).toInt()
        return IpPrefix(address, prefix)
    }

    /**
     * Kill Switch: отдельный VpnService-сеанс без ядра. Весь трафик уходит в
     * tun, который никто не читает, поэтому соединения не проходят —
     * это единственный способ заблокировать интернет на Android без root.
     */
    private fun connectKillSwitch() {
        if (VpnConnector.isRunning) {
            AppLog.i("killSwitch: VPN уже подключён, блокировка не нужна")
            return
        }
        startInForeground()
        connectKillSwitchInternal()
    }

    private fun connectKillSwitchInternal() {
        if (killSwitchActive) {
            AppLog.d("killSwitch: уже активен")
            return
        }
        if (tunFd >= 0) forceCloseTun()

        val pfd = try {
            Builder()
                .setSession("OneBox Kill Switch")
                .addAddress("172.19.0.1", 32)
                .addRoute("0.0.0.0", 0)
                .addRoute("::", 0)
                .setMtu(1500)
                // Своё приложение НЕ исключаем: Kill Switch блокирует весь трафик.
                .establish()
        } catch (e: Exception) {
            AppLog.e("killSwitch: establish() бросил исключение", e)
            VpnConnector.onVpnError(e.message ?: "kill switch establish() failed")
            stopVpn()
            return
        }

        if (pfd == null) {
            AppLog.w("killSwitch: establish() вернул null (нет разрешения/чужой VPN)")
            VpnConnector.onVpnRevoked()
            stopVpn()
            return
        }

        val fd = pfd.detachFd()
        tunFd = fd
        tunPfd = pfd
        fdDetached = true
        killSwitchActive = true
        AppLog.i("killSwitch: трафик заблокирован, fd=$fd")
        startInForeground()
        startNotificationUpdates()
    }

    /** Выключение Kill Switch: гасим сервис, только если он не обслуживает VPN. */
    private fun stopKillSwitchIfBlocking() {
        if (VpnConnector.isRunning) {
            AppLog.i("killSwitch: VPN подключён — сервис не трогаем")
            return
        }
        if (!killSwitchActive) {
            AppLog.i("killSwitch: не активен")
            return
        }
        AppLog.i("killSwitch: выключаю блокировку")
        killSwitchActive = false
        forceCloseTun()
        stopVpn()
    }

    /** Закрывает tun-fd, если ядро не успело забрать его себе (ошибка старта). */
    private fun closeDetachedTun() {
        if (tunFd < 0) return
        try {
            ParcelFileDescriptor.adoptFd(tunFd).close()
        } catch (e: Exception) {
            AppLog.w("closeDetachedTun: ошибка закрытия fd", e)
        }
        tunFd = -1
        fdDetached = false
    }

    private fun startInForeground() {
        val manager = getSystemService(NotificationManager::class.java)
        val strings = SettingsStore.strings()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    strings.vpnChannelName,
                    NotificationManager.IMPORTANCE_LOW
                )
            )
        }
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentIntent = launchIntent?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
            .setSmallIcon(R.drawable.ic_stat_vpn)
            .setContentTitle("OneBox")
            .setContentText(strings.vpnActiveNotification)
        if (contentIntent != null) builder.setContentIntent(contentIntent)
        val notification = builder.build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID, notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    /**
     * Обновляемое уведомление (п.13 ТЗ): имя сервера, пинг и режим подключения.
     * Статус ядра, пинги и активный профиль приходят из прослойки; каждое
     * изменение перерисовывает уведомление одного и того же id.
     */
    private fun startNotificationUpdates() {
        notificationJob?.cancel()
        notificationJob = serviceScope.launch {
            val statusFlow = VpnConnector.status
            val pingsFlow = VpnConnector.pings
            combine(statusFlow, pingsFlow) { status, pings -> status to pings }
                .collectLatest { (status, pings) ->
                    val strings = SettingsStore.strings()
                    if (killSwitchActive) {
                        updateNotification(
                            id = NOTIFICATION_ID,
                            title = "OneBox · ${strings.killSwitch}",
                            text = strings.notificationKillSwitch,
                        )
                        return@collectLatest
                    }
                    if (status is VpnStatus.Stopped) return@collectLatest
                    val profile = VpnConnector.activeProfile()
                    val serverName = profile?.server?.name
                        ?: profile?.let { strings.configMode }
                        ?: "OneBox"

                    val title = when (status) {
                        is VpnStatus.Starting -> strings.notificationConnectingTitle
                        is VpnStatus.Running -> strings.notificationRunning
                        is VpnStatus.Error -> "OneBox · ${strings.statusErrorShort}"
                        VpnStatus.Stopped -> return@collectLatest
                    }

                    val pingText = when (val state = pings[profile?.server?.id]) {
                        is PingState.Ok -> strings.notificationPing(strings.pingMs(state.millis))
                        else -> strings.notificationPingNa
                    }
                    val mode = when (VpnConnector.connectionMode()) {
                        ConnectionMode.TUN -> strings.notificationModeTun
                        ConnectionMode.PROXY -> strings.notificationModeProxy
                        ConnectionMode.TUN_PLUS_PROXY -> strings.notificationModeTunProxy
                        null -> strings.notificationModeTun
                    }

                    updateNotification(
                        id = NOTIFICATION_ID,
                        title = title,
                        text = "${strings.notificationServer(serverName)} · $pingText · $mode",
                    )
                }
        }
    }

    private suspend fun updateNotification(id: Int, title: String, text: String) {
        val manager = getSystemService(NotificationManager::class.java)
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentIntent = launchIntent?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
            .setSmallIcon(R.drawable.ic_stat_vpn)
            .setContentTitle(title)
            .setContentText(text)
        if (contentIntent != null) builder.setContentIntent(contentIntent)
        runCatching { manager.notify(id, builder.build()) }
    }

    private fun stopVpn() {
        AppLog.i("stopVpn: закрываю tun и гашу сервис")
        killSwitchActive = false
        notificationJob?.cancel()
        // Собственно fd всегда закрывается раньше через forceCloseTun()/
        // closeDetachedTun() — здесь остаётся страховка: закрыть валидный,
        // ещё не отданный ядру дескриптор (startTun упал до detach и т.п.).
        if (fdDetached) {
            AppLog.d("stopVpn: tun-fd уже порван напрямую")
        } else {
            try {
                tunPfd?.close()
            } catch (e: Exception) {
                AppLog.w("stopVpn: ошибка закрытия tun", e)
            }
        }
        tunPfd = null
        tunFd = -1
        fdDetached = false
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onRevoke() {
        AppLog.w("onRevoke: система отозвала VPN")
        VpnConnector.onVpnRevoked()
        // туннель система уже сняла — гасим ядро и сервис по тому же
        // жёсткому пути: с таймаутом и принудительным разрывом tun-fd
        shutdown()
    }

    override fun onDestroy() {
        AppLog.i("onDestroy: гашу ядро (короткий таймаут — главный поток не блокируем)")
        notificationJob?.cancel()
        serviceScope.cancel()
        // последний рубеж: даже если shutdown() не успел, остановка уходит в
        // stopExecutor и доделается в фоне; здесь ждём недолго, иначе зависшее
        // ядро заблокирует главный поток (ANR) и не даст сервису умереть
        VpnConnector.stopBlocking(DESTROY_STOP_TIMEOUT_MS)
        // ядро tun-fd само не закрывает — если shutdown() не успел, делаем это здесь
        forceCloseTun()
        if (!fdDetached) {
            try {
                tunPfd?.close()
            } catch (_: Exception) {
            }
        }
        tunPfd = null
        tunFd = -1
        fdDetached = false
        super.onDestroy()
    }

    companion object {
        const val ACTION_CONNECT = "com.strela.onebox.vpn.CONNECT"
        const val ACTION_DISCONNECT = "com.strela.onebox.vpn.DISCONNECT"
        const val ACTION_KILL_SWITCH = "com.strela.onebox.vpn.KILL_SWITCH"
        const val ACTION_STOP_KILL_SWITCH = "com.strela.onebox.vpn.STOP_KILL_SWITCH"
        private const val CHANNEL_ID = "onebox_vpn"
        private const val NOTIFICATION_ID = 1

        /** Лимит ожидания остановки ядра в onDestroy, мс (главный поток). */
        private const val DESTROY_STOP_TIMEOUT_MS = 500L
    }
}
