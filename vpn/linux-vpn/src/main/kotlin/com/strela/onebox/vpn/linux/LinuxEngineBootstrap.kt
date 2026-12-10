package com.strela.onebox.vpn.linux

import com.strela.onebox.api.DesktopPlatformContext
import com.strela.onebox.api.ProfileSource
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.xray.desktop.DesktopXrayEngine

/**
 * Сборка исполнительной среды для Linux.
 *
 * Десктопное приложение вызывает [install] один раз на старте (передав свой
 * [ProfileSource]). Здесь регистрируются ядро xray-процесс и Linux-мост,
 * после чего фасад [VpnConnector] готов к `start(DesktopPlatformContext)`.
 *
 * Идемпотентно, как и Android-аналог `EngineBootstrap`.
 */
object LinuxEngineBootstrap {

    @Volatile
    private var started = false

    private val lock = Any()

    fun install(profiles: ProfileSource) {
        if (started) return
        synchronized(lock) {
            if (started) return
            started = true
            VpnConnector.register(DesktopXrayEngine)
            VpnConnector.registerService(LinuxVpnServiceBridge)
            VpnConnector.init(
                context = DesktopPlatformContext,
                profiles = profiles,
                coreId = DesktopXrayEngine.id,
            )
        }
    }
}
