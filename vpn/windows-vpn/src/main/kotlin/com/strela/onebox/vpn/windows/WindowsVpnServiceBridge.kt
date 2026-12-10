package com.strela.onebox.vpn.windows

import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.PlatformContext
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.api.VpnServiceBridge

/**
 * Windows-реализация [VpnServiceBridge]: создаёт Wintun-адаптер,
 * настраивает адрес/DNS/маршруты и отдаёт имя адаптера активному ядру.
 *
 * Сейчас Windows-ядро — общий `DesktopXrayEngine` из `:xray-desktop`; его
 * вместе с этим мостом регистрирует `WindowsEngineBootstrap.install`.
 */
object WindowsVpnServiceBridge : VpnServiceBridge {

    private const val ADAPTER_NAME = "OneBox"

    private var tunnel: WindowsTunnel? = null

    override fun start(context: PlatformContext) {
        if (VpnConnector.isRunning) {
            WindowsLog.w("start: ядро уже запущено")
            return
        }

        val mode = VpnConnector.connectionMode() ?: ConnectionMode.TUN
        if (mode == ConnectionMode.PROXY) {
            WindowsLog.i("start: режим Proxy — Wintun не поднимаем")
            VpnConnector.startProxy { message ->
                WindowsLog.w("startProxy: ядро не стартовало: $message")
            }
            return
        }

        val options = VpnConnector.networkOptions() ?: NetworkOptions()
        val serverAddress = VpnConnector.activeProfile()?.server?.address

        val created = try {
            WindowsTunnel.open(ADAPTER_NAME, options, serverAddress)
        } catch (e: Exception) {
            WindowsLog.w("start: не удалось создать Wintun-адаптер", e)
            VpnConnector.onVpnError(e.message ?: "не удалось создать Wintun-адаптер")
            return
        }

        tunnel = created
        VpnConnector.startTun(created.device) { message ->
            WindowsLog.w("start: ядро не стартовало: $message")
            created.close()
            if (tunnel === created) tunnel = null
            VpnConnector.onVpnError(message)
        }
    }

    override fun stop(context: PlatformContext) {
        WindowsLog.i("stop: останавливаю ядро и закрываю Wintun")
        VpnConnector.stopBlocking()
        tunnel?.close()
        tunnel = null
        WindowsKillSwitch.disable()
    }

    override fun startKillSwitch(context: PlatformContext) {
        WindowsKillSwitch.enable(ADAPTER_NAME)
    }

    override fun stopKillSwitch(context: PlatformContext) {
        if (tunnel == null) WindowsKillSwitch.disable()
    }
}
