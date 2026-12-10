package com.strela.onebox.vpn.linux

/**
 * Kill Switch на nftables: политика output = drop, разрешены только
 * loopback, tun-интерфейс, адрес VPN-сервера и уже установленные соединения.
 *
 * Требует root/CAP_NET_ADMIN — как и сам tun. Правила живут в отдельной
 * таблице `inet onebox`, поэтому не конфликтуют с пользовательскими.
 */
internal object LinuxKillSwitch {

    private const val TABLE = "onebox"

    private var enabled = false

    fun enable(tunName: String, serverAddress: String?) {
        if (enabled) return
        val serverRule = serverAddress
            ?.takeIf { it.isNotEmpty() }
            ?.let { """add rule inet $TABLE output ip daddr $it accept""" }
            ?: ""
        val script = """
            add table inet $TABLE
            add chain inet $TABLE output { type filter hook output priority 0; policy drop; }
            add rule inet $TABLE output oifname "lo" accept
            add rule inet $TABLE output oifname "$tunName" accept
            add rule inet $TABLE output ct state established,related accept
            $serverRule
        """.trimIndent()
        enabled = LinuxCommand.stdin("nft", "-f", "-", script = script, check = true)
        LinuxLog.i("Kill Switch включён (nftables, таблица $TABLE)")
    }

    fun disable() {
        if (!enabled) return
        LinuxCommand.run("nft", "delete", "table", "inet", TABLE)
        enabled = false
        LinuxLog.i("Kill Switch выключен")
    }
}
