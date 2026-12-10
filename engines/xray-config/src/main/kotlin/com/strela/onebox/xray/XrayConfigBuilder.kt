package com.strela.onebox.xray

import com.strela.onebox.api.FragmentOptions
import com.strela.onebox.api.MuxOptions
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.normalizeExcludedRoutes
import com.strela.onebox.subscription.Server
import org.json.JSONArray
import org.json.JSONObject

/**
 * Сборка xray-конфига из [Server].
 *
 * Конфиг содержит только outbound'ы (+ DNS и routing); inbound подставляет
 * VpnService-слой при запуске: tun для VPN-режима (см. XrayEngine.startTun),
 * socks-порт — для локального теста.
 */
object XrayConfigBuilder {

    /** Собирает конфиг для профиля с учётом сетевых настроек. */
    fun build(
        server: Server,
        blockAds: Boolean = true,
        network: NetworkOptions = NetworkOptions(),
    ): String {
        // Сервер, разобранный из готового JSON-конфига, хранит его snapshot:
        // конфиг провайдера (его DNS, routing, inbounds) авторитетнее пересборки.
        server.json.trim().takeIf { it.isNotEmpty() }?.let { return it }

        val root = JSONObject()
        root.put("log", JSONObject().put("loglevel", "warning"))

        root.put("outbounds", outbounds(server, network))

        root.put("dns", JSONObject().apply {
            put("servers", JSONArray().put("1.1.1.1").put("8.8.8.8"))
            put("queryStrategy", network.ipType.queryStrategy)
        })

        // Тайм-аут простоя: применяется ко всем соединениям tun-инбаунда.
        if (network.idleTimeoutSec >= 0) {
            root.put("policy", JSONObject().apply {
                put("levels", JSONObject().put("0", JSONObject().apply {
                    put("connIdle", network.idleTimeoutSec)
                }))
            })
        }

        // Прямые маршруты: локальная сеть, исключения пользователя и DNS-серверы
        // ядра — мимо прокси.
        root.put("routing", routing(server, blockAds, network.excludedRoutes))

        return root.toString(2)
    }

    /** Основной outbound профиля + freedom как fallback (direct). */
    private fun outbounds(server: Server, network: NetworkOptions): JSONArray {
        val main = when (server.protocol) {
            Server.Protocol.VLESS -> vless(server)
            Server.Protocol.VMESS -> vmess(server)
            Server.Protocol.TROJAN -> trojan(server)
            Server.Protocol.SHADOWSOCKS -> shadowsocks(server)
            Server.Protocol.SOCKS -> socks(server)
            Server.Protocol.HYSTERIA2 -> hysteria(server)
            // Freedom (direct) и неизвестный протокол — прямое подключение.
            Server.Protocol.FREEDOM,
            Server.Protocol.UNKNOWN -> JSONObject().put("protocol", "freedom")
        }
        main.put("tag", "proxy")

        // MUX: только TCP-протоколы, которые его поддерживают.
        if (network.mux.enabled && server.protocol.supportsMux) {
            applyMux(main, network.mux)
        }

        // Фрагментация: основной outbound ходит через freedom с fragment,
        // который режет TLS-хендшейк на куски (обход DPI).
        val fragment = network.fragment.takeIf { it.enabled && server.protocol.supportsFragment }
        if (fragment != null) applyDialerProxy(main)

        val direct = JSONObject().apply {
            put("protocol", "freedom")
            put("tag", "direct")
        }
        val block = JSONObject().apply {
            put("protocol", "blackhole")
            put("tag", "block")
        }
        val result = JSONArray().put(main).put(direct).put(block)
        if (fragment != null) result.put(fragmentOutbound(fragment))
        return result
    }

    /** Прокси для протоколов с TLS-транспортом: ss/socks не фрагментируются. */
    private val Server.Protocol.supportsFragment: Boolean
        get() = when (this) {
            Server.Protocol.VLESS, Server.Protocol.VMESS, Server.Protocol.TROJAN -> true
            else -> false
        }

    /** MUX работает только поверх TCP-транспорта vless/vmess/trojan. */
    private val Server.Protocol.supportsMux: Boolean
        get() = this == Server.Protocol.VLESS ||
            this == Server.Protocol.VMESS ||
            this == Server.Protocol.TROJAN

    /** Freedom-аутбаунд, который режет исходящий поток на фрагменты. */
    private fun fragmentOutbound(fragment: FragmentOptions): JSONObject = JSONObject().apply {
        put("protocol", "freedom")
        put("tag", "fragment")
        put("settings", JSONObject().apply {
            put("fragment", JSONObject().apply {
                put("packets", fragment.packets)
                put("length", fragment.length)
                put("interval", fragment.interval)
            })
        })
    }

    /** Направляет основной outbound через [fragmentOutbound]. */
    private fun applyDialerProxy(outbound: JSONObject) {
        val stream = outbound.optJSONObject("streamSettings") ?: JSONObject().also {
            outbound.put("streamSettings", it)
        }
        val sockopt = stream.optJSONObject("sockopt") ?: JSONObject().also {
            stream.put("sockopt", it)
        }
        sockopt.put("dialerProxy", "fragment")
    }

    private fun applyMux(outbound: JSONObject, mux: MuxOptions) {
        outbound.put("mux", JSONObject().apply {
            put("enabled", true)
            put("concurrency", mux.concurrency)
            put("xudpConcurrency", mux.xudpConcurrency)
        })
    }

    private fun routing(server: Server, blockAds: Boolean, excludedRoutes: String): JSONObject {
        val rules = JSONArray()

        // Исключённые пользователем маршруты — всегда напрямую, даже если
        // tun-интерфейс не умеет исключать их на уровне VpnService.
        val excluded = normalizeExcludedRoutes(excludedRoutes)
        if (excluded.isNotEmpty()) {
            rules.put(JSONObject().apply {
                put("type", "field")
                put("ip", JSONArray().apply { excluded.forEach { put(it) } })
                put("outboundTag", "direct")
            })
        }

        // Приватные сети — напрямую: явные CIDR вместо geoip:private,
        // чтобы конфиг работал даже без geoip.dat (правила импортированных
        // JSON-конфигов с geoip:/geosite: ядру обеспечивает GeoAssets).
        rules.put(JSONObject().apply {
            put("type", "field")
            put("ip", JSONArray()
                .put("127.0.0.0/8")
                .put("10.0.0.0/8")
                .put("172.16.0.0/12")
                .put("192.168.0.0/16")
                .put("169.254.0.0/16")
                .put("::1/128")
                .put("fc00::/7")
                .put("fe80::/10"))
            put("outboundTag", "direct")
        })

        // Мусорные домены — в blackhole (без geosite, только явные домены).
        if (blockAds) {
            rules.put(JSONObject().apply {
                put("type", "field")
                put("domain", JSONArray()
                    .put("domain:doubleclick.net")
                    .put("domain:googleadservices.com")
                    .put("domain:googlesyndication.com")
                    .put("domain:google-analytics.com")
                    .put("domain:adservice.google.com")
                    .put("domain:app-measurement.com"))
                put("outboundTag", "block")
            })
        }

        return JSONObject().apply {
            put("domainStrategy", "IPIfNonMatch")
            put("rules", rules)
        }
    }

    // ── протоколы ──────────────────────────────────────────────────────────

    private fun vless(p: Server): JSONObject = JSONObject().apply {
        put("protocol", "vless")
        put("settings", JSONObject().apply {
            put("vnext", JSONArray().put(JSONObject().apply {
                put("address", p.address)
                put("port", p.port)
                put("users", JSONArray().put(JSONObject().apply {
                    put("id", p.credential)
                    put("encryption", "none")
                    if (p.extra.isNotEmpty()) put("flow", p.extra)
                }))
            }))
        })
        put("streamSettings", stream(p))
    }

    private fun vmess(p: Server): JSONObject = JSONObject().apply {
        put("protocol", "vmess")
        put("settings", JSONObject().apply {
            put("vnext", JSONArray().put(JSONObject().apply {
                put("address", p.address)
                put("port", p.port)
                put("users", JSONArray().put(JSONObject().apply {
                    put("id", p.credential)
                    put("alterId", p.extra.toIntOrNull() ?: 0)
                    put("security", "auto")
                }))
            }))
        })
        put("streamSettings", stream(p))
    }

    private fun trojan(p: Server): JSONObject = JSONObject().apply {
        put("protocol", "trojan")
        put("settings", JSONObject().apply {
            put("servers", JSONArray().put(JSONObject().apply {
                put("address", p.address)
                put("port", p.port)
                put("password", p.credential)
            }))
        })
        put("streamSettings", stream(p))
    }

    private fun shadowsocks(p: Server): JSONObject = JSONObject().apply {
        put("protocol", "shadowsocks")
        put("settings", JSONObject().apply {
            put("servers", JSONArray().put(JSONObject().apply {
                put("address", p.address)
                put("port", p.port)
                put("method", p.extra)
                put("password", p.credential)
            }))
        })
    }

    private fun socks(p: Server): JSONObject = JSONObject().apply {
        put("protocol", "socks")
        put("settings", JSONObject().apply {
            put("servers", JSONArray().put(JSONObject().apply {
                put("address", p.address)
                put("port", p.port)
                if (p.credential.isNotEmpty()) {
                    put("users", JSONArray().put(JSONObject().apply {
                        put("user", p.credential)
                        put("pass", p.extra)
                    }))
                }
            }))
        })
    }

    /**
     * Hysteria2: ядро называет исходящий протокол "hysteria" (version=2).
     * Пароль лежит не в settings, а на транспорте — hysteriaSettings.auth;
     * TLS обязателен (QUIC), SNI/allowInsecure — как у обычного https-клиента.
     */
    private fun hysteria(p: Server): JSONObject = JSONObject().apply {
        put("protocol", "hysteria")
        put("settings", JSONObject().apply {
            put("version", 2)
            put("address", p.address)
            put("port", p.port)
        })
        put("streamSettings", JSONObject().apply {
            put("network", "hysteria")
            put("security", "tls")
            put("hysteriaSettings", JSONObject().apply {
                put("version", 2)
                if (p.credential.isNotEmpty()) put("auth", p.credential)
            })
            // Обфускация QUIC-трафика (hy2://?obfs=salamander) в ядре
            // реализована как finalmask-маска поверх UDP.
            if (p.obfsPassword.isNotEmpty()) {
                put("finalmask", JSONObject().put("udp", JSONArray().put(JSONObject().apply {
                    put("type", "salamander")
                    put("settings", JSONObject().put("password", p.obfsPassword))
                })))
            }
            put("tlsSettings", JSONObject().apply {
                if (p.sni.isNotEmpty()) put("serverName", p.sni)
                if (p.allowInsecure) put("allowInsecure", true)
                if (p.alpn.isNotEmpty()) {
                    put("alpn", JSONArray(p.alpn.split(",").map { it.trim() }))
                }
            })
        })
    }

    /**
     * streamSettings: transport + TLS/Reality.
     * Используется всеми протоколами, кроме ss (там шифрование своё).
     */
    private fun stream(p: Server): JSONObject = JSONObject().apply {
        val net = p.network.ifEmpty { "tcp" }
        put("network", net)
        put("security", p.security.ifEmpty { "none" })

        when (net) {
            "ws" -> put("wsSettings", JSONObject().apply {
                put("path", p.path.ifEmpty { "/" })
                // современное поле host вместо deprecated headers.Host
                if (p.host.isNotEmpty()) put("host", p.host)
            })

            "grpc" -> put("grpcSettings", JSONObject().apply {
                put("serviceName", p.serviceName)
            })

            "httpupgrade" -> put("httpupgradeSettings", JSONObject().apply {
                put("path", p.path.ifEmpty { "/" })
                if (p.host.isNotEmpty()) put("host", p.host)
            })

            "splithttp", "xhttp" -> put("splithttpSettings", JSONObject().apply {
                put("path", p.path.ifEmpty { "/" })
                if (p.host.isNotEmpty()) put("host", p.host)
            })

            "tcp" -> if (p.host.isNotEmpty() && p.security == "none") {
                put("tcpSettings", JSONObject().apply {
                    put("header", JSONObject().apply {
                        put("type", "http")
                        put("request", JSONObject().apply {
                            put("headers", JSONObject().put("Host", JSONArray().put(p.host)))
                        })
                    })
                })
            }
        }

        when (p.security) {
            "tls" -> put("tlsSettings", JSONObject().apply {
                if (p.sni.isNotEmpty()) put("serverName", p.sni)
                if (p.alpn.isNotEmpty()) {
                    put("alpn", JSONArray(p.alpn.split(",").map { it.trim() }))
                }
                if (p.fingerprint.isNotEmpty()) put("fingerprint", p.fingerprint)
                if (p.host.isNotEmpty() && net == "ws") {
                    put("allowInsecure", false)
                }
            })

            "reality" -> put("realitySettings", JSONObject().apply {
                if (p.sni.isNotEmpty()) put("serverName", p.sni)
                if (p.publicKey.isNotEmpty()) put("publicKey", p.publicKey)
                if (p.shortId.isNotEmpty()) put("shortId", p.shortId)
                if (p.fingerprint.isNotEmpty()) put("fingerprint", p.fingerprint)
                if (p.spiderX.isNotEmpty()) put("spiderX", p.spiderX)
            })
        }
    }
}
