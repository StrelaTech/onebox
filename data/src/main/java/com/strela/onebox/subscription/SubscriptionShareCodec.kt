package com.strela.onebox.subscription

import android.util.Base64
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.util.zip.GZIPInputStream
import java.util.zip.GZIPOutputStream

/**
 * Компактное представление всех подписок для QR-обмена.
 *
 * URL-подписки передаются ссылкой (при сканировании они скачиваются заново),
 * ручные серверы — исходной ссылкой (`rawUrl`) или JSON-конфигом (`json`),
 * а если их нет — полным набором полей сервера. JSON сжимается gzip и
 * кодируется URL-safe base64, чтобы один QR-код вмещал как можно больше.
 */
object SubscriptionShareCodec {

    private const val PREFIX = "onebox1:"

    /** Запись обмена: URL-подписка либо набор ручных серверов. */
    sealed interface Entry {
        data class Url(val url: String) : Entry
        data class Servers(val servers: List<Server>) : Entry
    }

    /** null — нечего передавать (нет ни URL, ни серверов). */
    fun encode(subscriptions: List<Subscription>): String? {
        val entries = JSONArray()
        for (subscription in subscriptions) {
            val item = JSONObject()
            val url = subscription.url
            if (!url.isNullOrBlank()) {
                item.put("u", url)
                entries.put(item)
                continue
            }

            if (subscription.title.isNotBlank()) item.put("t", subscription.title)
            val servers = JSONArray()
            subscription.servers.forEach { servers.put(encodeServer(it)) }
            if (servers.length() > 0) item.put("s", servers)
            if (!subscription.json.isNullOrBlank()) item.put("j", subscription.json)
            if (item.has("s") || item.has("j")) entries.put(item)
        }
        if (entries.length() == 0) return null

        val root = JSONObject().apply {
            put("v", 1)
            put("s", entries)
        }
        val raw = root.toString().toByteArray(Charsets.UTF_8)
        val compressed = ByteArrayOutputStream().also { out ->
            GZIPOutputStream(out).use { it.write(raw) }
        }.toByteArray()
        val encoded = Base64.encodeToString(
            compressed,
            Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING,
        )
        return PREFIX + encoded
    }

    /** null — строка не является QR-кодом OneBox или повреждена. */
    fun decode(payload: String): List<Entry>? {
        val text = payload.trim()
        if (!text.startsWith(PREFIX, ignoreCase = true)) return null
        val encoded = text.substring(PREFIX.length)
        if (encoded.isBlank()) return null

        val bytes = runCatching {
            Base64.decode(encoded, Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING)
        }.getOrNull() ?: return null

        val json = runCatching {
            GZIPInputStream(ByteArrayInputStream(bytes)).use { it.readBytes().toString(Charsets.UTF_8) }
        }.getOrNull() ?: return null

        val root = runCatching { JSONObject(json) }.getOrNull() ?: return null
        if (root.optInt("v") != 1) return null
        val array = root.optJSONArray("s") ?: return null

        val result = mutableListOf<Entry>()
        for (i in 0 until array.length()) {
            val item = array.optJSONObject(i) ?: continue
            val url = item.optString("u").takeIf { it.isNotBlank() }
            if (url != null) {
                result += Entry.Url(url)
                continue
            }

            val servers = mutableListOf<Server>()
            item.optJSONArray("s")?.let { arr ->
                for (j in 0 until arr.length()) {
                    arr.optJSONObject(j)?.let { obj ->
                        decodeServer(obj)?.let { servers += it }
                    }
                }
            }
            item.optString("j").takeIf { it.isNotBlank() }?.let { config ->
                XrayConfigParser.parse(config, item.optString("t").takeIf { it.isNotBlank() })
                    ?.let { servers += it }
            }
            if (servers.isNotEmpty()) result += Entry.Servers(servers)
        }
        return result.takeIf { it.isNotEmpty() }
    }

    private fun encodeServer(server: Server): JSONObject = JSONObject().apply {
        if (server.rawUrl.isNotBlank()) {
            put("r", server.rawUrl)
            return@apply
        }
        if (server.json.isNotBlank()) {
            if (server.name.isNotBlank()) put("n", server.name)
            put("j", server.json)
            return@apply
        }

        if (server.name.isNotBlank()) put("n", server.name)
        put("p", server.protocol.name)
        put("a", server.address)
        put("o", server.port)
        if (server.credential.isNotBlank()) put("c", server.credential)
        if (server.extra.isNotBlank()) put("e", server.extra)
        if (server.network != "tcp") put("net", server.network)
        if (server.security != "none") put("sec", server.security)
        if (server.sni.isNotBlank()) put("sni", server.sni)
        if (server.alpn.isNotBlank()) put("alpn", server.alpn)
        if (server.fingerprint.isNotBlank()) put("fp", server.fingerprint)
        if (server.publicKey.isNotBlank()) put("pk", server.publicKey)
        if (server.shortId.isNotBlank()) put("sid", server.shortId)
        if (server.spiderX.isNotBlank()) put("spx", server.spiderX)
        if (server.path.isNotBlank()) put("path", server.path)
        if (server.host.isNotBlank()) put("host", server.host)
        if (server.serviceName.isNotBlank()) put("svc", server.serviceName)
        if (server.obfsPassword.isNotBlank()) put("obfs", server.obfsPassword)
        if (server.allowInsecure) put("ins", true)
        if (server.flag.isNotBlank()) put("fl", server.flag)
    }

    private fun decodeServer(obj: JSONObject): Server? {
        obj.optString("r").takeIf { it.isNotBlank() }?.let { raw ->
            return runCatching { LinkParser.parse(raw) }.getOrNull()
        }
        obj.optString("j").takeIf { it.isNotBlank() }?.let { config ->
            return XrayConfigParser.parse(config, obj.optString("n").takeIf { it.isNotBlank() })
        }

        val address = obj.optString("a")
        if (address.isBlank()) return null
        val protocol = runCatching { Server.Protocol.valueOf(obj.optString("p")) }
            .getOrDefault(Server.Protocol.UNKNOWN)
        return Server(
            id = java.util.UUID.randomUUID().toString(),
            name = obj.optString("n").ifBlank { "$address:${obj.optInt("o")}" },
            protocol = protocol,
            address = address,
            port = obj.optInt("o"),
            credential = obj.optString("c"),
            extra = obj.optString("e"),
            network = obj.optString("net", "tcp"),
            security = obj.optString("sec", "none"),
            sni = obj.optString("sni"),
            alpn = obj.optString("alpn"),
            fingerprint = obj.optString("fp"),
            publicKey = obj.optString("pk"),
            shortId = obj.optString("sid"),
            spiderX = obj.optString("spx"),
            path = obj.optString("path"),
            host = obj.optString("host"),
            serviceName = obj.optString("svc"),
            obfsPassword = obj.optString("obfs"),
            allowInsecure = obj.optBoolean("ins", false),
            flag = obj.optString("fl"),
        )
    }
}
