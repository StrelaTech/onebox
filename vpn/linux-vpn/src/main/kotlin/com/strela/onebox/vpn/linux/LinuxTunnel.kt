package com.strela.onebox.vpn.linux

import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.normalizeExcludedRoutes

/**
 * Поднятый Linux-туннель: tun-fd + маршруты, DNS и правила policy routing.
 *
 * Непостоянный tun создаётся через [LinuxTun], затем:
 *  - включается интерфейс и назначается адрес 172.19.0.1/32;
 *  - весь трафик уходит в отдельную таблицу 100 (`default dev tun`),
 *    на неё ставится правило `ip rule priority 100`;
 *  - адрес VPN-сервера и исключённые маршруты выводятся в main-таблицу
 *    правилом с более высоким приоритетом (50), иначе dial'ы ядра
 *    зациклились бы в туннель;
 *  - DNS настраивается через systemd-resolved (`resolvectl`), если он есть.
 */
class LinuxTunnel private constructor(
    val name: String,
    val fd: Int,
    private val mtu: Int,
    private val serverAddress: String?,
    private val excludedRoutes: List<String>,
) : AutoCloseable {

    private var configured = false
    private var dnsConfigured = false

    fun configure() {
        LinuxCommand.run("ip", "link", "set", "dev", name, "mtu", mtu.toString(), "up", check = true)
        LinuxCommand.run(
            "ip", "addr", "add", "$TUN_ADDRESS/32", "dev", name,
            check = true,
            errorPrefix = "адрес tun: ",
        )
        // IPv6 назначаем по возможности: часть приложений ходит только по нему.
        LinuxCommand.run("ip", "-6", "addr", "add", "$TUN_ADDRESS_V6/128", "dev", name)

        // Чистим возможные хвосты прошлого запуска.
        LinuxCommand.run("ip", "rule", "del", "priority", "100", "lookup", TABLE)
        LinuxCommand.run("ip", "route", "flush", "table", TABLE)

        LinuxCommand.run("ip", "route", "replace", "default", "dev", name, "table", TABLE, check = true)
        LinuxCommand.run("ip", "-6", "route", "replace", "default", "dev", name, "table", TABLE)
        LinuxCommand.run("ip", "rule", "add", "priority", "100", "lookup", TABLE, check = true)

        // Сервер и исключения должны идти мимо туннеля — в main-таблицу.
        serverAddress?.takeIf(::isIpLiteral)?.let {
            LinuxCommand.run("ip", "rule", "add", "priority", "50", "to", it, "lookup", MAIN_TABLE)
        }
        excludedRoutes.forEach {
            LinuxCommand.run("ip", "rule", "add", "priority", "50", "to", it, "lookup", MAIN_TABLE)
        }

        configureDns()
        configured = true
        LinuxLog.i("туннель $name поднят (fd=$fd, mtu=$mtu)")
    }

    private fun configureDns() {
        if (!LinuxCommand.exists("resolvectl")) {
            LinuxLog.w("resolvectl не найден — DNS остаётся системным")
            return
        }
        dnsConfigured = LinuxCommand.run("resolvectl", "dns", name, *DNS_SERVERS.toTypedArray(), check = true)
            .and(LinuxCommand.run("resolvectl", "domain", name, "~."))
    }

    override fun close() {
        if (dnsConfigured) {
            LinuxCommand.run("resolvectl", "revert", name)
            dnsConfigured = false
        }
        if (configured) {
            serverAddress?.takeIf(::isIpLiteral)?.let {
                LinuxCommand.run("ip", "rule", "del", "priority", "50", "to", it, "lookup", MAIN_TABLE)
            }
            excludedRoutes.forEach {
                LinuxCommand.run("ip", "rule", "del", "priority", "50", "to", it, "lookup", MAIN_TABLE)
            }
            LinuxCommand.run("ip", "rule", "del", "priority", "100", "lookup", TABLE)
            LinuxCommand.run("ip", "route", "flush", "table", TABLE)
            configured = false
        }
        LinuxTun.close(fd)
        // Закрытие последнего fd обычно само удаляет непостоянный tun; на всякий случай.
        LinuxCommand.run("ip", "link", "del", name)
        LinuxLog.i("туннель $name закрыт")
    }

    companion object {
        private const val TUN_ADDRESS = "172.19.0.1"
        private const val TUN_ADDRESS_V6 = "fd00::1"
        private const val TABLE = "100"
        private const val MAIN_TABLE = "main"
        private val DNS_SERVERS = listOf("1.1.1.1", "8.8.8.8")
        private val IPV4 = Regex("""^\d{1,3}(\.\d{1,3}){3}$""")
        private val IPV6 = Regex("""^[0-9a-fA-F:]+$""")

        /** Создаёт и сразу конфигурирует туннель; при ошибке освобождает ресурсы. */
        fun open(
            name: String,
            options: NetworkOptions,
            serverAddress: String?,
        ): LinuxTunnel {
            val fd = LinuxTun.open(name)
            val tunnel = LinuxTunnel(
                name = name,
                fd = fd,
                mtu = options.mtu,
                serverAddress = serverAddress,
                excludedRoutes = normalizeExcludedRoutes(options.excludedRoutes),
            )
            try {
                tunnel.configure()
            } catch (e: Exception) {
                tunnel.close()
                throw e
            }
            return tunnel
        }

        private fun isIpLiteral(value: String): Boolean =
            IPV4.matches(value) || (value.contains(':') && IPV6.matches(value))
    }
}
