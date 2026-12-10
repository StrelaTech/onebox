package com.strela.onebox.vpn.windows

/**
 * Kill Switch на Windows Firewall.
 *
 * Меняет DefaultOutboundAction профилей на Block и добавляет разрешения для
 * tun-адаптера и loopback. Перед включением сохраняет исходные значения,
 * при выключении — возвращает их и удаляет свои правила.
 */
internal object WindowsKillSwitch {

    private const val RULE_TUN = "OneBox-KillSwitch-Tun"
    private const val RULE_LOOPBACK = "OneBox-KillSwitch-Loopback"

    private var enabled = false
    private var savedPolicies: List<Pair<String, String>> = emptyList()

    fun enable(interfaceName: String) {
        if (enabled) return
        savedPolicies = readPolicies()
        val safeName = interfaceName.replace("'", "''")

        WindowsCommand.powershell(
            script = """
                Set-NetFirewallProfile -Profile Domain,Private,Public -DefaultOutboundAction Block -ErrorAction Stop
                Remove-NetFirewallRule -DisplayName '$RULE_TUN' -ErrorAction SilentlyContinue
                Remove-NetFirewallRule -DisplayName '$RULE_LOOPBACK' -ErrorAction SilentlyContinue
                New-NetFirewallRule -DisplayName '$RULE_TUN' -Direction Outbound -Action Allow `
                    -InterfaceAlias '$safeName' -Profile Any -ErrorAction Stop | Out-Null
                New-NetFirewallRule -DisplayName '$RULE_LOOPBACK' -Direction Outbound -Action Allow `
                    -RemoteAddress '127.0.0.1','::1' -Profile Any -ErrorAction Stop | Out-Null
            """.trimIndent(),
            check = true,
            errorPrefix = "Kill Switch: ",
        )
        enabled = true
        WindowsLog.i("Kill Switch включён")
    }

    fun disable() {
        if (!enabled) return
        WindowsCommand.powershell(
            """
            Remove-NetFirewallRule -DisplayName '$RULE_TUN' -ErrorAction SilentlyContinue
            Remove-NetFirewallRule -DisplayName '$RULE_LOOPBACK' -ErrorAction SilentlyContinue
            """.trimIndent(),
        )
        savedPolicies.forEach { (profile, action) ->
            WindowsCommand.powershell(
                "Set-NetFirewallProfile -Profile $profile -DefaultOutboundAction $action -ErrorAction SilentlyContinue",
            )
        }
        savedPolicies = emptyList()
        enabled = false
        WindowsLog.i("Kill Switch выключен")
    }

    /** Читает «Domain=Allow» из профилей, чтобы вернуть их после блокировки. */
    private fun readPolicies(): List<Pair<String, String>> {
        val output = WindowsCommand.powershellOutput(
            "Get-NetFirewallProfile | ForEach-Object { \$_.Name + '=' + \$_.DefaultOutboundAction }",
        ) ?: return emptyList()
        return output.lines()
            .mapNotNull { line ->
                val index = line.indexOf('=')
                if (index <= 0) return@mapNotNull null
                line.substring(0, index).trim() to line.substring(index + 1).trim()
            }
    }
}
