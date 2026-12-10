package com.strela.onebox.vpn.linux

import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.PlatformContext
import com.strela.onebox.api.TunDevice
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.api.VpnServiceBridge

/**
 * Linux-реализация [VpnServiceBridge]: поднимает tun через /dev/net/tun,
 * настраивает маршруты/DNS и отдаёт fd активному ядру.
 *
 * Android-сервиса здесь нет: приложение десктопа само зовёт
 * `VpnConnector.start(PlatformContext())` / `stop(...)`.
 */
object LinuxVpnServiceBridge : VpnServiceBridge {

    private const val INTERFACE_NAME = "onebox0"

    private var tunnel: LinuxTunnel? = null

    override fun start(context: PlatformContext) {
        if (VpnConnector.isRunning) {
            LinuxLog.w("start: ядро уже запущено")
            return
        }

        val mode = VpnConnector.connectionMode() ?: ConnectionMode.TUN
        if (mode == ConnectionMode.PROXY) {
            LinuxLog.i("start: режим Proxy — tun не поднимаем")
            VpnConnector.startProxy { message ->
                LinuxLog.w("startProxy: ядро не стартовало: $message")
            }
            return
        }

        val options = VpnConnector.networkOptions() ?: NetworkOptions()
        val serverAddress = VpnConnector.activeProfile()?.server?.address

        val created = try {
            LinuxTunnel.open(INTERFACE_NAME, options, serverAddress)
        } catch (e: Exception) {
            LinuxLog.w("start: не удалось поднять tun", e)
            VpnConnector.onVpnError(e.message ?: "не удалось поднять tun")
            return
        }

        tunnel = created
        VpnConnector.startTun(TunDevice.Descriptor(created.fd, options.mtu)) { message ->
            LinuxLog.w("start: ядро не стартовало: $message")
            created.close()
            if (tunnel === created) tunnel = null
            VpnConnector.onVpnError(message)
        }
    }

    override fun stop(context: PlatformContext) {
        LinuxLog.i("stop: останавливаю ядро и закрываю tun")
        VpnConnector.stopBlocking()
        tunnel?.close()
        tunnel = null
        LinuxKillSwitch.disable()
    }

    override fun startKillSwitch(context: PlatformContext) {
        val serverAddress = VpnConnector.activeProfile()?.server?.address
        LinuxKillSwitch.enable(INTERFACE_NAME, serverAddress)
    }

    override fun stopKillSwitch(context: PlatformContext) {
        if (tunnel == null) LinuxKillSwitch.disable()
    }
}
