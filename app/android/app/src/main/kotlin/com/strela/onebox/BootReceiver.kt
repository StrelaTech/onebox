package com.strela.onebox

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Boot autostart: restarts the VPN / Kill Switch after BOOT_COMPLETED (and
 * QUICKBOOT_POWERON on some ROMs).
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, ACTION_QUICKBOOT_POWERON -> {
                Log.i(TAG, "received ${intent.action}")
                handleBoot(context)
            }
        }
    }

    private fun handleBoot(context: Context) {
        val settings = readSettings(context) ?: return
        val autoConnect = settings.optBoolean("autoConnectOnBoot", false)
        val killSwitch = settings.optBoolean("killSwitch", false)
        if (!autoConnect && !killSwitch) return
        if (autoConnect && !hasProfile(context)) {
            if (!killSwitch) return
        }
        if (VpnService.prepare(context) != null) {
            Log.i(TAG, "VPN permission not granted, boot autostart skipped")
            return
        }
        val network = settings.optJSONObject("network")
        val mtu = network?.optInt("mtu", 1500) ?: 1500
        val excluded = network?.optString("excludedRoutes", "") ?: ""
        val directApps = jsonStringList(network?.optJSONArray("directApps"))
        val proxyApps = jsonStringList(network?.optJSONArray("proxyApps"))
        val intent = Intent(context, OneBoxVpnService::class.java)
            .setAction(OneBoxVpnService.ACTION_BOOT)
            .putExtra(OneBoxVpnService.EXTRA_MTU, mtu)
            .putExtra(OneBoxVpnService.EXTRA_EXCLUDED_ROUTES, excluded)
            .putExtra(OneBoxVpnService.EXTRA_DIRECT_APPS, ArrayList(directApps))
            .putExtra(OneBoxVpnService.EXTRA_PROXY_APPS, ArrayList(proxyApps))
            .putExtra(
                OneBoxVpnService.EXTRA_TUN_SOCKET,
                File(context.filesDir, "tun.sock").absolutePath,
            )
        try {
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        } catch (e: Exception) {
            Log.e(TAG, "failed to start VPN service on boot", e)
        }
    }

    private fun jsonStringList(array: JSONArray?): List<String> {
        if (array == null) return emptyList()
        val out = ArrayList<String>(array.length())
        for (i in 0 until array.length()) {
            val value = array.optString(i, "").trim()
            if (value.isNotEmpty()) out.add(value)
        }
        return out
    }

    private fun readSettings(context: Context): JSONObject? {
        val file = File(File(context.filesDir, "data"), "settings.json")
        if (!file.exists()) return null
        return try {
            JSONObject(file.readText())
        } catch (e: Exception) {
            Log.w(TAG, "cannot read settings", e)
            null
        }
    }

    /** Mirrors Service.hasProfile(): selected server, JSON sub or user config. */
    private fun hasProfile(context: Context): Boolean {
        val dataDir = File(context.filesDir, "data")
        val userConfig = File(dataDir, "user_config.json")
        if (userConfig.exists() && userConfig.readText().trim().isNotEmpty()) {
            return true
        }
        val profilesFile = File(dataDir, "profiles.json")
        if (!profilesFile.exists()) return false
        return try {
            val pf = JSONObject(profilesFile.readText())
            val subs = pf.optJSONArray("subscriptions") ?: return false
            if (subs.length() == 0) return false
            val selected = if (pf.has("selected") && !pf.isNull("selected")) {
                pf.optString("selected", "")
            } else {
                null
            }
            // Explicit empty selection means raw JSON-config mode, not a subscription.
            if (selected != null && selected.isEmpty()) return false
            var chosen: JSONObject? = null
            for (i in 0 until subs.length()) {
                val sub = subs.optJSONObject(i) ?: continue
                if (selected == null || sub.optString("id") == selected) {
                    chosen = sub
                    break
                }
            }
            if (chosen == null) chosen = subs.optJSONObject(0)
            if (chosen == null) return false
            val json = chosen.optString("json", "").trim()
            val servers = chosen.optJSONArray("servers")
            json.isNotEmpty() || (servers != null && servers.length() > 0)
        } catch (e: Exception) {
            Log.w(TAG, "cannot read profiles", e)
            false
        }
    }

    companion object {
        private const val TAG = "OneBoxBoot"
        private const val ACTION_QUICKBOOT_POWERON = "android.intent.action.QUICKBOOT_POWERON"
    }
}
