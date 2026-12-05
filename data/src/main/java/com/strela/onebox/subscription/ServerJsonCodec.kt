package com.strela.onebox.subscription

import org.json.JSONObject

/**
 * JSON-представление одного сервера для редактора и выгрузки.
 *
 * Если сервер пришёл из xray-конфига, редактируется исходный конфиг целиком
 * (DNS/routing/прочие поля сохраняются). Для серверов из ссылок используется
 * плоский формат приложения — тот же, который понимает [ServerJsonParser].
 */
object ServerJsonCodec {

    /** JSON для редактирования: исходный xray-конфиг либо плоский объект сервера. */
    fun toEditableJson(server: Server): String {
        if (server.json.isNotBlank()) {
            val config = runCatching { JSONObject(server.json) }.getOrNull()
            if (config != null) {
                withRemarks(config, server.name)
                return config.toString(2)
            }
        }
        return toServerObject(server).toString(2)
    }

    /** Объект для выгрузки в общий JSON-массив. */
    fun toExportObject(server: Server): JSONObject {
        if (server.json.isNotBlank()) {
            val config = runCatching { JSONObject(server.json) }.getOrNull()
            if (config != null) {
                withRemarks(config, server.name)
                return config
            }
        }
        return toServerObject(server)
    }

    /**
     * Разбирает отредактированный JSON. Поддерживает и xray-конфиг, и плоский
     * объект сервера. Возвращает null, если JSON некорректен или не описывает
     * подключаемый сервер.
     */
    fun parseEdited(text: String, original: Server): Server? {
        val trimmed = text.trim()
        val obj = runCatching { JSONObject(trimmed) }.getOrNull() ?: return null

        val parsed = if (looksLikeXrayConfig(obj)) {
            val name = NameDecoder.decode(obj.optString("remarks").ifBlank { obj.optString("name") })
                ?: original.name
            XrayConfigParser.parse(trimmed, name)
        } else {
            ServerJsonParser.parse(obj)
        } ?: return null

        // Ссылка-источник остаётся только если подключение не меняли: иначе
        // она начнёт противоречить отредактированным полям.
        val connectionChanged = parsed.protocol != original.protocol ||
            parsed.address != original.address ||
            parsed.port != original.port ||
            parsed.credential != original.credential ||
            parsed.extra != original.extra ||
            parsed.network != original.network ||
            parsed.security != original.security ||
            parsed.sni != original.sni ||
            parsed.alpn != original.alpn ||
            parsed.fingerprint != original.fingerprint ||
            parsed.publicKey != original.publicKey ||
            parsed.shortId != original.shortId ||
            parsed.spiderX != original.spiderX ||
            parsed.obfsPassword != original.obfsPassword ||
            parsed.allowInsecure != original.allowInsecure ||
            parsed.path != original.path ||
            parsed.host != original.host ||
            parsed.serviceName != original.serviceName

        return parsed.copy(
            id = original.id,
            name = parsed.name.ifBlank { original.name },
            rawUrl = if (connectionChanged) "" else parsed.rawUrl.ifBlank { original.rawUrl },
            flag = parsed.flag.ifBlank { original.flag },
        ).withExtractedFlag()
    }

    private fun withRemarks(config: JSONObject, name: String) {
        if (name.isBlank()) return
        if (!config.has("remarks") && !config.has("name")) {
            config.put("remarks", name)
        }
    }

    private fun looksLikeXrayConfig(obj: JSONObject): Boolean =
        obj.has("outbounds") || obj.has("inbounds") ||
            obj.has("log") || obj.has("dns") || obj.has("routing")

    private fun toServerObject(server: Server): JSONObject = JSONObject().apply {
        put("name", server.name)
        put("protocol", server.protocol.name)
        put("address", server.address)
        put("port", server.port)
        put("credential", server.credential)
        put("extra", server.extra)
        put("network", server.network)
        put("security", server.security)
        put("sni", server.sni)
        put("alpn", server.alpn)
        put("fingerprint", server.fingerprint)
        put("publicKey", server.publicKey)
        put("shortId", server.shortId)
        put("spiderX", server.spiderX)
        put("path", server.path)
        put("host", server.host)
        put("serviceName", server.serviceName)
        put("obfsPassword", server.obfsPassword)
        put("allowInsecure", server.allowInsecure)
        put("rawUrl", server.rawUrl)
        put("flag", server.flag)
    }
}
