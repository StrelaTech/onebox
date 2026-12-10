package com.strela.onebox.xray

import org.json.JSONArray
import org.json.JSONObject

/**
 * Подстановка inbound'ов в готовый конфиг ядра. Общая часть Android- и
 * десктопного ядра: outbounds, DNS и routing профиля сохраняются как есть.
 */
object XrayConfigAssembly {

    /** tun-инбаунд; [name] — имя интерфейса (Windows — имя Wintun-адаптера). */
    fun withTun(
        baseConfig: String,
        name: String,
        mtu: Int,
        socksInbound: Boolean = false,
    ): String {
        val tun = JSONObject().apply {
            put("protocol", "tun")
            put("settings", JSONObject().apply {
                put("name", name)
                put("MTU", mtu)
            })
        }
        val inbounds = buildList {
            add(tun)
            if (socksInbound) add(socksInbound())
        }
        return withInbounds(baseConfig, inbounds)
    }

    /** Режим Proxy: только локальный socks-инбаунд, без tun. */
    fun withSocks(baseConfig: String): String =
        withInbounds(baseConfig, listOf(socksInbound()))

    private fun socksInbound(): JSONObject = JSONObject().apply {
        put("listen", "127.0.0.1")
        put("port", 10808)
        put("protocol", "socks")
        put("settings", JSONObject().put("udp", true))
    }

    private fun withInbounds(base: String, inbounds: List<JSONObject>): String {
        val obj = try {
            JSONObject(base)
        } catch (_: Exception) {
            JSONObject()
        }
        val array = JSONArray()
        inbounds.forEach { array.put(it) }
        obj.put("inbounds", array)
        // Чтобы DNS-запросы из tun не зацикливались, если профиль не задал DNS.
        if (!obj.has("dns")) {
            obj.put("dns", JSONObject().apply {
                put("servers", JSONArray().put("1.1.1.1").put("8.8.8.8"))
            })
        }
        return obj.toString(2)
    }
}
