package com.strela.onebox.api

import com.strela.onebox.subscription.Server
import kotlinx.coroutines.flow.StateFlow

/**
 * SPI ядра VPN: контракт, по которому прослойка общается с конкретным
 * ядром (xray, sing-box, naive, ...). Реализация регистрируется в
 * [VpnConnector.register] модулем-поставщиком ядра; UI ядро не знает.
 */
interface VpnCore {

    /** Идентификатор ядра («xray», ...) — по нему выбирается активное. */
    val id: String

    /** Человекочитаемое имя ядра — для логов и выбора ядра в настройках. */
    val displayName: String

    /**
     * Жизненный цикл: платформенный контекст и источник профилей передаёт
     * прослойка. Может вызываться из нового процесса (VpnService стартовал
     * без Activity) — реализация обязана быть идемпотентной.
     */
    fun initialize(context: PlatformContext, profiles: ProfileSource)

    /** Версия ядра; до инициализации — заглушка. */
    val version: StateFlow<String>
    /** Состояние ядра. */
    val status: StateFlow<VpnStatus>
    /** Пинги серверов по их id. */
    val pings: StateFlow<Map<String, PingState>>

    /** Пересборка внутреннего конфига ядра (изменились профиль/настройки). */
    fun refreshFromProfile()

    /**
     * Запуск ядра поверх готового платформенного tun-интерфейса.
     * Владение [tun] переходит ядру; мост при ошибке старта закрывает
     * интерфейс сам. [onFailure] вызывается, если ядро не стартовало.
     */
    fun startTun(tun: TunDevice, onFailure: (String) -> Unit = {})

    /**
     * Запуск ядра без туннеля (режим Proxy): локальный socks-инбаунд,
     * системный трафик на него направляет сам пользователь. [onFailure]
     * вызывается, если ядро не стартовало.
     */
    fun startProxy(onFailure: (String) -> Unit = {})

    /**
     * Остановка ядра с жёстким таймаутом (блокирует вызывающий поток
     * не дольше [timeoutMs]; можно звать с главного потока).
     * true — ядро остановилось, false — остановка зависла и туннель
     * нужно рвать принудительно.
     */
    fun stopBlocking(timeoutMs: Long): Boolean

    /** VPN-доступ отозван системой (establish() вернул null / onRevoke). */
    fun onVpnRevoked()

    /** Ошибка поднятия tun. */
    fun onVpnError(message: String)

    /** Пинг сервера через ядро (в фоне). */
    fun pingServer(server: Server)

    /** Сохраняет пользовательский JSON-конфиг (JSON-режим). */
    fun saveUserConfig(json: String)
}
