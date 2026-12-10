package com.strela.onebox.api

/**
 * Мост прослойки к платформенному VPN-сервису/туннелю: поднимает и гасит его.
 * Реализация живёт в платформенном модуле (:android-vpn, :linux-vpn,
 * :windows-vpn) — он знает конкретный механизм; ядра и UI — нет.
 */
interface VpnServiceBridge {
    /** Поднимает VPN-сервис (connect). */
    fun start(context: PlatformContext)

    /** Гасит VPN-сервис (disconnect); сервис сам остановит ядро в верном порядке. */
    fun stop(context: PlatformContext)

    /** Поднимает Kill Switch: VPN-сервис блокирует трафик без ядра. */
    fun startKillSwitch(context: PlatformContext)

    /** Снимает Kill Switch, если сервис сейчас только блокирует трафик. */
    fun stopKillSwitch(context: PlatformContext)
}
