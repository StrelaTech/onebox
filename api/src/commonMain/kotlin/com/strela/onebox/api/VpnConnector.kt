package com.strela.onebox.api

import com.strela.onebox.subscription.Server
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

/**
 * Прослойка между UI и ядрами VPN.
 *
 * Единственная точка контакта UI с ядром: UI никогда не знает, какое ядро
 * активировано (xray, sing-box, ...), а общается только с этим фасадом.
 * Ядерные модули реализуют [VpnCore] и регистрируются здесь; сервис VPN
 * подключается через [VpnServiceBridge]. Активное ядро выбирается в
 * [init] и в любой момент может быть заменено — подписчики [status],
 * [pings] и [version] автоматически переключаются на новое ядро.
 *
 * Код общий для Android и JVM: всё платформенное (Context, счётчики трафика,
 * журнал) спрятано за expect/actual в [Platform.kt].
 */
object VpnConnector {

    /** Заглушка версии ядра до инициализации. */
    private const val INITIAL_VERSION = "…"

    /** Таймаут остановки ядра по умолчанию, мс. */
    private const val DEFAULT_STOP_TIMEOUT_MS = 3000L

    /** Как часто обновлять счётчики отправленного/принятого трафика. */
    private const val TRAFFIC_POLL_INTERVAL_MS = 1000L

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)

    /** Зарегистрированные ядра; регистрация идёт на старте процесса. */
    private val cores = mutableMapOf<String, VpnCore>()

    /** Активное ядро; до инициализации — заглушка «VPN выключен». */
    private var core: VpnCore = IdleCore

    /** Источник профиля — передаётся ядру в [init]. */
    private var profiles: ProfileSource? = null

    /** Мост к платформенному VPN; регистрирует платформенный модуль. */
    private var bridge: VpnServiceBridge? = null

    /** Инициализация идемпотентна: Activity и VpnService зовут её вместе. */
    private var initialized = false

    private var linksJob: Job? = null

    // ── состояния для UI ────────────────────────────────────────────────────

    private val _status = MutableStateFlow<VpnStatus>(VpnStatus.Stopped)
    val status: StateFlow<VpnStatus> = _status.asStateFlow()

    private val _pings = MutableStateFlow<Map<String, PingState>>(emptyMap())
    val pings: StateFlow<Map<String, PingState>> = _pings.asStateFlow()

    private val _version = MutableStateFlow(INITIAL_VERSION)
    val version: StateFlow<String> = _version.asStateFlow()

    /** Момент старта текущего подключения; null — VPN не подключён. */
    private val _connectedSince = MutableStateFlow<Long?>(null)
    val connectedSince: StateFlow<Long?> = _connectedSince.asStateFlow()

    /** Отправлено/принято с момента старта текущего подключения. */
    private val _traffic = MutableStateFlow(VpnTraffic())
    val traffic: StateFlow<VpnTraffic> = _traffic.asStateFlow()

    /** Опрос счётчиков трафика, пока туннель поднят. */
    private var trafficJob: Job? = null

    // ── регистрация поставщиков ─────────────────────────────────────────────

    /** Регистрирует ядро. Пока его не выбрали в [init], оно неактивно. */
    fun register(core: VpnCore) {
        cores[core.id] = core
        platformLogInfo("VpnConnector: зарегистрировано ядро ${core.id} («${core.displayName}»)")
    }

    /** Регистрирует мост к платформенному VPN. */
    fun registerService(bridge: VpnServiceBridge) {
        this.bridge = bridge
        platformLogInfo("VpnConnector: зарегистрирован VPN-мост $bridge")
    }

    /**
     * Выбирает и инициализирует активное ядро. Идемпотентно.
     * [coreId] — какое ядро активировать; по умолчанию первое зарегистрированное.
     */
    fun init(context: PlatformContext, profiles: ProfileSource, coreId: String? = null) {
        if (initialized) return
        initialized = true
        this.profiles = profiles
        val selectedId = coreId ?: cores.keys.firstOrNull()
        val selected = selectedId?.let { cores[it] }
        if (selected == null) {
            platformLogError("VpnConnector: ядро «$selectedId» не зарегистрировано — VPN будет выключен")
            return
        }
        activate(selected)
        platformLogInfo("VpnConnector: активное ядро — ${selected.id}")
        selected.initialize(context, profiles)
    }

    /** Переключает фасад на новое ядро и подписывается на его потоки. */
    private fun activate(newCore: VpnCore) {
        linksJob?.cancel()
        linksJob = scope.launch {
            launch { newCore.status.collect { observeStatus(it) } }
            launch { newCore.pings.collect { _pings.value = it } }
            launch { newCore.version.collect { _version.value = it } }
        }
        core = newCore
        // Первое значение ставим сразу — не дожидаясь первого collect'а.
        observeStatus(newCore.status.value)
        _pings.value = newCore.pings.value
        _version.value = newCore.version.value
    }

    /**
     * Единая точка смены статуса: заодно ведёт время подключения и счётчики
     * трафика. Трафик считается по процессу и сбрасывается на каждом
     * новом подключении.
     */
    private fun observeStatus(status: VpnStatus) {
        _status.value = status
        when (status) {
            is VpnStatus.Running -> {
                if (_connectedSince.value == null) {
                    _connectedSince.value = currentTimeMillis()
                    platformLogInfo("VpnConnector: подключение установлено — старт счётчиков")
                }
                startTrafficPolling()
            }

            is VpnStatus.Starting -> resetConnectionCounters()
            is VpnStatus.Stopped, is VpnStatus.Error -> resetConnectionCounters()
        }
    }

    private fun resetConnectionCounters() {
        trafficJob?.cancel()
        trafficJob = null
        _connectedSince.value = null
        _traffic.value = VpnTraffic()
    }

    private fun startTrafficPolling() {
        if (trafficJob?.isActive == true) return
        trafficJob = scope.launch {
            val startRx = processReceivedBytes()
            val startTx = processSentBytes()
            while (isActive) {
                delay(TRAFFIC_POLL_INTERVAL_MS)
                _traffic.value = VpnTraffic(
                    sentBytes = (processSentBytes() - startTx).coerceAtLeast(0L),
                    receivedBytes = (processReceivedBytes() - startRx).coerceAtLeast(0L),
                )
            }
        }
    }

    // ── чтение состояния ────────────────────────────────────────────────────

    /** Ядро запущено или стартует. */
    val isRunning: Boolean
        get() = core.status.value is VpnStatus.Running || core.status.value is VpnStatus.Starting

    /** Сохранён ли пользователем «сырой» конфиг (JSON-режим). */
    val hasUserConfig: Boolean
        get() = profiles?.userConfig() != null

    // ── команды UI ──────────────────────────────────────────────────────────

    /** Поднимает VPN — платформенный мост сам передаст tun активному ядру. */
    fun start(context: PlatformContext) {
        val bridge = bridge
        if (bridge == null) {
            platformLogError("VpnConnector: VpnServiceBridge не зарегистрирован — VPN не запускаем")
            return
        }
        bridge.start(context)
    }

    /** Гасит VPN. Ядро останавливает сам мост — в правильном порядке. */
    fun stop(context: PlatformContext) {
        val bridge = bridge
        if (bridge == null) {
            platformLogError("VpnConnector: VpnServiceBridge не зарегистрирован — VPN не останавливаем")
            return
        }
        bridge.stop(context)
    }

    /** Включает Kill Switch: мост забирает весь трафик и ничего не выпускает. */
    fun startKillSwitch(context: PlatformContext) {
        bridge?.startKillSwitch(context)
            ?: platformLogError("VpnConnector: VpnServiceBridge не зарегистрирован — Kill Switch недоступен")
    }

    /** Снимает Kill Switch, если VPN-сервис сейчас только блокирует трафик. */
    fun stopKillSwitch(context: PlatformContext) {
        bridge?.stopKillSwitch(context)
            ?: platformLogError("VpnConnector: VpnServiceBridge не зарегистрирован")
    }

    /** Пересборка конфига ядра из активного профиля. */
    fun refreshFromProfile() = core.refreshFromProfile()

    /** Пингует сервер через ядро (в фоне). */
    fun pingServer(server: Server) = core.pingServer(server)

    /** Запуск ядра поверх готового tun-интерфейса — зовёт только платформенный мост. */
    fun startTun(tun: TunDevice, onFailure: (String) -> Unit = {}) = core.startTun(tun, onFailure)

    /** Запуск ядра в режиме Proxy (без туннеля) — зовёт только платформенный мост. */
    fun startProxy(onFailure: (String) -> Unit = {}) = core.startProxy(onFailure)

    /** Активный профиль (сервер/JSON-конфиг) — для уведомления/маршрутов моста. */
    fun activeProfile(): ProfileSelection? = profiles?.activeProfile()

    /** Текущий режим подключения (TUN / Proxy / TUN + Proxy); null до инициализации. */
    fun connectionMode(): ConnectionMode? = profiles?.connectionMode()

    /** Сетевые параметры (MTU, тип IP, исключённые маршруты); null до инициализации. */
    fun networkOptions(): NetworkOptions? = profiles?.networkOptions()

    /**
     * Остановка ядра с таймаутом (блокирует поток не дольше [timeoutMs]).
     * true — успело, false — остановка зависла, туннель рвать принудительно.
     */
    fun stopBlocking(timeoutMs: Long = DEFAULT_STOP_TIMEOUT_MS): Boolean =
        core.stopBlocking(timeoutMs)

    /** VPN-доступ отозван системой — звонит платформенный мост. */
    fun onVpnRevoked() = core.onVpnRevoked()

    /** Ошибка поднятия tun — звонит платформенный мост. */
    fun onVpnError(message: String) = core.onVpnError(message)

    /** Сохраняет пользовательский JSON-конфиг (JSON-режим). */
    fun saveUserConfig(json: String) = core.saveUserConfig(json)

    /**
     * Удаляет пользовательский «сырой» конфиг (сброс настроек). Конфиг
     * сразу пересобирается из активного профиля.
     */
    fun clearUserConfig() {
        profiles?.clearUserConfig()
        refreshFromProfile()
    }

    /** Список зарегистрированных ядер (для выбора ядра в настройках). */
    fun registeredCores(): List<VpnCore> = cores.values.toList()

    /** Активное ядро. */
    fun activeCore(): VpnCore = core
}

/** Заглушка ядра до инициализации: статус «выключено», команды без действия. */
private object IdleCore : VpnCore {

    override val id: String = "idle"
    override val displayName: String = "не инициализировано"

    override val version: StateFlow<String> = MutableStateFlow("…")

    override val status: StateFlow<VpnStatus> = MutableStateFlow(VpnStatus.Stopped)

    override val pings: StateFlow<Map<String, PingState>> = MutableStateFlow(emptyMap())

    override fun initialize(context: PlatformContext, profiles: ProfileSource) = Unit

    override fun refreshFromProfile() = Unit

    override fun startTun(tun: TunDevice, onFailure: (String) -> Unit) {
        platformLogError("VpnConnector: ядро не инициализировано, tun=$tun не принят")
        onFailure("ядро не инициализировано")
    }

    override fun stopBlocking(timeoutMs: Long): Boolean = true

    override fun startProxy(onFailure: (String) -> Unit) {
        platformLogError("VpnConnector: ядро не инициализировано, Proxy-режим недоступен")
        onFailure("ядро не инициализировано")
    }

    override fun onVpnRevoked() = Unit

    override fun onVpnError(message: String) = Unit

    override fun pingServer(server: Server) {
        platformLogError("VpnConnector: ядро не инициализировано, пинг невозможен")
    }

    override fun saveUserConfig(json: String) = Unit
}
