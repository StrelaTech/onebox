package com.strela.onebox.vpn.windows

import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.TunDevice
import com.strela.onebox.api.normalizeExcludedRoutes
import com.sun.jna.Pointer

/**
 * Поднятый Windows-туннель через Wintun.
 *
 * Wintun создаёт виртуальный сетевой адаптер; адрес, DNS и маршруты
 * настраиваются стандартными средствами Windows (PowerShell). Ядру
 * передаётся [TunDevice.Named] — оно само открывает адаптер по имени.
 */
class WindowsTunnel private constructor(
    val name: String,
    private val adapter: Pointer,
    private val mtu: Int,
    private val serverAddress: String?,
    private val excludedRoutes: List<String>,
) : AutoCloseable {

    val device: TunDevice.Named get() = TunDevice.Named(name, mtu)

    fun configure() {
        val safeName = name.replace("'", "''")

        // Адрес tun. Старые адреса на этом адаптере удаляем, иначе New-NetIPAddress
        // может выбрать чужой/устаревший адрес.
        WindowsCommand.powershell(
            script = """
                Remove-NetIPAddress -InterfaceAlias '$safeName' -Confirm:${'$'}false -ErrorAction SilentlyContinue
                New-NetIPAddress -InterfaceAlias '$safeName' -IPAddress '$TUN_ADDRESS' -PrefixLength 32 -ErrorAction Stop | Out-Null
                New-NetIPAddress -InterfaceAlias '$safeName' -IPAddress '$TUN_ADDRESS_V6' -PrefixLength 128 -ErrorAction SilentlyContinue | Out-Null
                Set-DnsClientServerAddress -InterfaceAlias '$safeName' -ServerAddresses ${DNS_SERVERS.joinToString(",") { "'$it'" }} -ErrorAction SilentlyContinue
            """.trimIndent(),
            check = true,
            errorPrefix = "настройка адаптера $name: ",
        )

        configureRoutes(safeName)
        WindowsLog.i("туннель $name поднят (mtu=$mtu)")
    }

    private fun configureRoutes(safeName: String) {
        val serverRoute = serverAddress
            ?.takeIf(::isIpLiteral)
            ?.let { address ->
                """
                ${'$'}original = Find-NetRoute -RemoteIPAddress '$address' -ErrorAction SilentlyContinue | Select-Object -First 1
                if (${'$'}original) {
                    New-NetRoute -DestinationPrefix '$address/32' -InterfaceIndex ${'$'}original.InterfaceIndex `
                        -NextHop ${'$'}original.NextHop -ErrorAction SilentlyContinue | Out-Null
                }
                """.trimIndent()
            } ?: ""

        // Исключённые маршруты уводим в исходный интерфейс, чтобы они не текли в VPN.
        val excludedRoutesScript = excludedRoutes.joinToString("\n") { route ->
            """
            ${'$'}ex = Find-NetRoute -RemoteIPAddress '${route.substringBefore('/')}' -ErrorAction SilentlyContinue | Select-Object -First 1
            if (${'$'}ex) {
                New-NetRoute -DestinationPrefix '$route' -InterfaceIndex ${'$'}ex.InterfaceIndex `
                    -NextHop ${'$'}ex.NextHop -ErrorAction SilentlyContinue | Out-Null
            }
            """.trimIndent()
        }

        WindowsCommand.powershell(
            script = """
                $serverRoute
                $excludedRoutesScript
                New-NetRoute -DestinationPrefix '0.0.0.0/0' -InterfaceAlias '$safeName' -NextHop '0.0.0.0' `
                    -RouteMetric 1 -ErrorAction Stop | Out-Null
                New-NetRoute -DestinationPrefix '::/0' -InterfaceAlias '$safeName' -NextHop '::' `
                    -RouteMetric 1 -ErrorAction SilentlyContinue | Out-Null
            """.trimIndent(),
            check = true,
            errorPrefix = "маршруты $name: ",
        )
    }

    override fun close() {
        // Маршруты и адреса живут на адаптере и исчезают вместе с ним;
        // Wintun сам удаляет адаптер при закрытии последнего handle.
        Wintun.closeAdapter(adapter)
        WindowsLog.i("туннель $name закрыт")
    }

    companion object {
        private const val TUN_ADDRESS = "172.19.0.1"
        private const val TUN_ADDRESS_V6 = "fd00::1"
        private val DNS_SERVERS = listOf("1.1.1.1", "8.8.8.8")
        private val IPV4 = Regex("""^\d{1,3}(\.\d{1,3}){3}$""")
        private val IPV6 = Regex("""^[0-9a-fA-F:]+$""")

        fun open(name: String, options: NetworkOptions, serverAddress: String?): WindowsTunnel {
            val adapter = Wintun.createAdapter(name)
            val tunnel = WindowsTunnel(
                name = name,
                adapter = adapter,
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
