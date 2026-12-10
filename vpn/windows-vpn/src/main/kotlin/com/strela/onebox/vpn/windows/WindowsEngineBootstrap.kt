package com.strela.onebox.vpn.windows

import com.strela.onebox.api.DesktopPlatformContext
import com.strela.onebox.api.ProfileSource
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.xray.desktop.DesktopXrayEngine

/**
 * Сборка исполнительной среды для Windows.
 *
 * Десктопное приложение вызывает [install] один раз на старте (передав свой
 * [ProfileSource]). Регистрируются ядро xray-процесс и Windows-мост
 * (Wintun + маршруты), после чего фасад готов к запуску.
 *
 * Идемпотентно, как и Android-аналог `EngineBootstrap`.
 */
object WindowsEngineBootstrap {

    @Volatile
    private var started = false

    private val lock = Any()

    fun install(profiles: ProfileSource) {
        if (started) return
        synchronized(lock) {
            if (started) return
            started = true
            VpnConnector.register(DesktopXrayEngine)
            VpnConnector.registerService(WindowsVpnServiceBridge)
            VpnConnector.init(
                context = DesktopPlatformContext,
                profiles = profiles,
                coreId = DesktopXrayEngine.id,
            )
        }
    }
}
