package com.strela.onebox.desktop

import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.FragmentOptions
import com.strela.onebox.api.IpType
import com.strela.onebox.api.MuxOptions
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.PingOptions
import com.strela.onebox.api.ProfileSelection
import com.strela.onebox.api.ProfileSource
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.subscription.XrayConfigParser
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.StandardCopyOption
import java.util.UUID
import org.json.JSONArray
import org.json.JSONObject

/** Тема оформления десктопа: системная, тёмная или светлая. */
enum class DesktopTheme(val key: String) {
    SYSTEM("system"),
    DARK("dark"),
    LIGHT("light");

    companion object {
        fun fromKey(key: String?): DesktopTheme = entries.firstOrNull { it.key == key } ?: SYSTEM
    }
}

/** Порядок серверов в списках: как в подписке, по пингу или по имени. */
enum class ServerSort(val key: String) {
    SUBSCRIPTION("subscription"),
    PING("ping"),
    NAME("name");

    companion object {
        fun fromKey(key: String?): ServerSort = entries.firstOrNull { it.key == key } ?: SUBSCRIPTION
    }
}

/** Периодичность обновления подписок; [millis] = 0 — никогда. */
enum class UpdateInterval(val key: String, val millis: Long) {
    NEVER("never", 0L),
    MIN30("30m", 30L * 60 * 1000),
    MIN60("60m", 60L * 60 * 1000),
    H2("2h", 2L * 60 * 60 * 1000),
    H6("6h", 6L * 60 * 60 * 1000),
    H12("12h", 12L * 60 * 60 * 1000),
    H24("24h", 24L * 60 * 60 * 1000);

    companion object {
        fun fromKey(key: String?): UpdateInterval = entries.firstOrNull { it.key == key } ?: NEVER
    }
}

/** Снимок настроек и подписок для UI. */
data class DesktopSettings(
    val subscriptions: List<Subscription>,
    val activeSubscriptionId: String?,
    val activeServerId: String?,
    val mode: ConnectionMode,
    val blockAds: Boolean,
    val mtu: Int,
    val ipType: IpType,
    val excludedRoutes: String,
    val fragment: FragmentOptions,
    val mux: MuxOptions,
    val idleTimeoutSec: Int,
    val ping: PingOptions,
    val subscriptionUserAgent: String,
    val serverSort: ServerSort,
    val updateInterval: UpdateInterval,
    val theme: DesktopTheme,
    val fontScale: Float,
    val autoConnect: Boolean,
    val killSwitch: Boolean,
) {
    val activeSubscription: Subscription?
        get() = subscriptions.firstOrNull { it.id == activeSubscriptionId }
            ?: subscriptions.firstOrNull()

    val activeServer: Server?
        get() = activeSubscription?.let { subscription ->
            subscription.servers.firstOrNull { it.id == activeServerId }
                ?: subscription.selectedServer
                ?: subscription.servers.firstOrNull()
        }
}

/** Размер шрифта интерфейса. */
object FontScale {
    const val SMALL = 0.85f
    const val NORMAL = 1f
    const val LARGE = 1.15f
    const val HUGE = 1.3f
}

/**
 * Хранилище подписок и настроек десктопа. Реализует [ProfileSource], поэтому
 * ядро читает данные только через прослойку, как и на Android.
 *
 * Файл — обычный JSON в конфигурационном каталоге пользователя:
 * Linux — `$XDG_CONFIG_HOME/onebox/settings.json` (или `~/.config/onebox`),
 * Windows — `%APPDATA%/OneBox/settings.json`.
 */
class DesktopProfileStore private constructor(private val file: Path) : ProfileSource {

    private val lock = Any()

    private val subscriptions = mutableListOf<Subscription>()
    private var activeSubscriptionId: String? = null
    private var activeServerId: String? = null
    private var modeSetting = ConnectionMode.TUN
    private var blockAdsSetting = true
    private var mtuSetting = NetworkOptions.DEFAULT_MTU
    private var ipTypeSetting = IpType.AUTO
    private var excludedRoutesSetting = ""
    private var fragmentSetting = FragmentOptions()
    private var muxSetting = MuxOptions()
    private var idleTimeoutSetting = NetworkOptions.DEFAULT_IDLE_TIMEOUT_SEC
    private var pingSetting = PingOptions()
    private var userAgentSetting = DEFAULT_USER_AGENT
    private var serverSortSetting = ServerSort.SUBSCRIPTION
    private var updateIntervalSetting = UpdateInterval.NEVER
    private var themeSetting = DesktopTheme.SYSTEM
    private var fontScaleSetting = FontScale.NORMAL
    private var autoConnectSetting = false
    private var killSwitchSetting = false

    init {
        load()
    }

    // ── состояние для UI ────────────────────────────────────────────────────

    fun snapshot(): DesktopSettings = synchronized(lock) {
        DesktopSettings(
            subscriptions = subscriptions.toList(),
            activeSubscriptionId = activeSubscriptionId,
            activeServerId = activeServerId,
            mode = modeSetting,
            blockAds = blockAdsSetting,
            mtu = mtuSetting,
            ipType = ipTypeSetting,
            excludedRoutes = excludedRoutesSetting,
            fragment = fragmentSetting,
            mux = muxSetting,
            idleTimeoutSec = idleTimeoutSetting,
            ping = pingSetting,
            subscriptionUserAgent = userAgentSetting,
            serverSort = serverSortSetting,
            updateInterval = updateIntervalSetting,
            theme = themeSetting,
            fontScale = fontScaleSetting,
            autoConnect = autoConnectSetting,
            killSwitch = killSwitchSetting,
        )
    }

    fun findSubscription(id: String): Subscription? = synchronized(lock) {
        subscriptions.firstOrNull { it.id == id }
    }

    fun localSubscription(): Subscription? = synchronized(lock) {
        subscriptions.firstOrNull { it.id == Subscription.SERVERS_ID }
    }

    /** Добавляет подписку или заменяет существующую с тем же id. */
    fun upsertSubscription(subscription: Subscription): Subscription = synchronized(lock) {
        val index = subscriptions.indexOfFirst { it.id == subscription.id }
        if (index >= 0) subscriptions[index] = subscription else subscriptions += subscription
        if (activeSubscriptionId == null) activeSubscriptionId = subscription.id
        if (activeServerId == null) {
            activeServerId = subscription.selectedServer?.id ?: subscription.servers.firstOrNull()?.id
        }
        persistLocked()
        subscription
    }

    fun deleteSubscription(id: String) {
        synchronized(lock) {
            val index = subscriptions.indexOfFirst { it.id == id }
            if (index < 0) return
            subscriptions.removeAt(index)
            if (activeSubscriptionId == id) {
                activeSubscriptionId = subscriptions.firstOrNull()?.id
                activeServerId = activeSubscriptionId?.let { subscriptionId ->
                    subscriptions.firstOrNull { it.id == subscriptionId }?.selectedServer?.id
                }
            }
            persistLocked()
        }
    }

    fun setActiveSubscription(id: String) {
        synchronized(lock) {
            val subscription = subscriptions.firstOrNull { it.id == id } ?: return
            activeSubscriptionId = subscription.id
            activeServerId = subscription.selectedServer?.id ?: subscription.servers.firstOrNull()?.id
            persistLocked()
        }
    }

    fun selectServer(subscriptionId: String, serverId: String) {
        synchronized(lock) {
            val index = subscriptions.indexOfFirst { it.id == subscriptionId }
            if (index < 0) return
            val subscription = subscriptions[index]
            if (subscription.servers.none { it.id == serverId }) return
            subscriptions[index] = subscription.copy(selectedServerId = serverId)
            activeSubscriptionId = subscriptionId
            activeServerId = serverId
            persistLocked()
        }
    }

    /**
     * Дополняет стандартную подписку «Серверы» ручными серверами без
     * дубликатов. Возвращает количество действительно новых серверов.
     */
    fun mergeServers(servers: List<Server>): Int = synchronized(lock) {
        if (servers.isEmpty()) return 0
        val index = subscriptions.indexOfFirst { it.id == Subscription.SERVERS_ID }
        val existing = subscriptions.getOrNull(index)
        val current = existing?.servers.orEmpty().toMutableList()
        var added = 0
        for (server in servers) {
            val duplicate = current.any { it.sameServerAs(server) }
            if (!duplicate) {
                current += server
                added++
            }
        }
        if (added == 0) return 0

        val merged = Subscription(
            id = Subscription.SERVERS_ID,
            title = existing?.title?.takeIf { it.isNotBlank() } ?: "Серверы",
            description = existing?.description.orEmpty(),
            usedBytes = existing?.usedBytes,
            trafficLimitBytes = existing?.trafficLimitBytes,
            expireAtMillis = existing?.expireAtMillis,
            servers = current,
            selectedServerId = existing?.selectedServerId ?: current.first().id,
            url = existing?.url,
            lastUpdateMillis = existing?.lastUpdateMillis ?: System.currentTimeMillis(),
        )
        if (index >= 0) subscriptions[index] = merged else subscriptions += merged
        if (activeSubscriptionId == null) activeSubscriptionId = merged.id
        if (activeServerId == null) activeServerId = merged.selectedServer?.id
        persistLocked()
        added
    }

    fun replaceServers(id: String, servers: List<Server>, selectedId: String? = null) {
        synchronized(lock) {
            val index = subscriptions.indexOfFirst { it.id == id }
            if (index < 0) return
            val subscription = subscriptions[index]
            subscriptions[index] = subscription.copy(
                servers = servers,
                selectedServerId = selectedId?.takeIf { candidate -> servers.any { it.id == candidate } }
                    ?: subscription.selectedServerId?.takeIf { candidate -> servers.any { it.id == candidate } }
                    ?: servers.firstOrNull()?.id,
            )
            if (activeSubscriptionId == id) {
                activeServerId = subscriptions[index].selectedServer?.id
            }
            persistLocked()
        }
    }

    fun deleteServer(subscriptionId: String, serverId: String) {
        synchronized(lock) {
            val index = subscriptions.indexOfFirst { it.id == subscriptionId }
            if (index < 0) return
            val subscription = subscriptions[index]
            val remaining = subscription.servers.filterNot { it.id == serverId }
            if (remaining.size == subscription.servers.size) return
            subscriptions[index] = subscription.copy(
                servers = remaining,
                selectedServerId = subscription.selectedServerId?.takeIf { candidate ->
                    remaining.any { it.id == candidate }
                } ?: remaining.firstOrNull()?.id,
            )
            if (activeSubscriptionId == subscriptionId) {
                activeServerId = subscriptions[index].selectedServer?.id
            }
            persistLocked()
        }
    }

    fun markUpdated(id: String) {        synchronized(lock) {
            val index = subscriptions.indexOfFirst { it.id == id }
            if (index < 0) return
            subscriptions[index] = subscriptions[index].copy(lastUpdateMillis = System.currentTimeMillis())
            persistLocked()
        }
    }

    // ── настройки ──────────────────────────────────────────────────────────

    fun setMode(mode: ConnectionMode) = update { modeSetting = mode }
    fun setBlockAds(enabled: Boolean) = update { blockAdsSetting = enabled }
    fun setIpType(type: IpType) = update { ipTypeSetting = type }
    fun setExcludedRoutes(routes: String) = update { excludedRoutesSetting = routes.trim() }
    fun setFragment(fragment: FragmentOptions) = update { fragmentSetting = fragment }
    fun setMux(mux: MuxOptions) = update { muxSetting = mux }
    fun setPing(options: PingOptions) = update { pingSetting = options }
    fun setSubscriptionUserAgent(value: String) = update { userAgentSetting = value.trim().ifBlank { DEFAULT_USER_AGENT } }
    fun setServerSort(sort: ServerSort) = update { serverSortSetting = sort }
    fun setUpdateInterval(interval: UpdateInterval) = update { updateIntervalSetting = interval }
    fun setTheme(theme: DesktopTheme) = update { themeSetting = theme }
    fun setFontScale(scale: Float) = update { fontScaleSetting = scale.coerceIn(FontScale.SMALL, FontScale.HUGE) }
    fun setAutoConnect(enabled: Boolean) = update { autoConnectSetting = enabled }
    fun setKillSwitch(enabled: Boolean) = update { killSwitchSetting = enabled }

    fun setMtu(mtu: Int) = update {
        mtuSetting = mtu.coerceIn(NetworkOptions.MIN_MTU, NetworkOptions.MAX_MTU)
    }

    fun setIdleTimeout(seconds: Int) = update {
        idleTimeoutSetting = seconds.coerceIn(
            NetworkOptions.MIN_IDLE_TIMEOUT_SEC,
            NetworkOptions.MAX_IDLE_TIMEOUT_SEC,
        )
    }

    private inline fun update(block: () -> Unit) {
        synchronized(lock) {
            block()
            persistLocked()
        }
    }

    // ── ProfileSource ───────────────────────────────────────────────────────

    override fun activeProfile(): ProfileSelection? = synchronized(lock) {
        val subscription = subscriptions.firstOrNull { it.id == activeSubscriptionId }
            ?: subscriptions.firstOrNull()
            ?: return null
        val server = subscription.servers.firstOrNull { it.id == activeServerId }
            ?: subscription.selectedServer
            ?: subscription.servers.firstOrNull()
            ?: return null
        if (server.json.isNotBlank()) {
            ProfileSelection(configJson = server.json)
        } else {
            ProfileSelection(server = server)
        }
    }

    override fun blockAds(): Boolean = synchronized(lock) { blockAdsSetting }

    override fun pingOptions(): PingOptions = synchronized(lock) { pingSetting }

    override fun networkOptions(): NetworkOptions = synchronized(lock) {
        NetworkOptions(
            mtu = mtuSetting,
            ipType = ipTypeSetting,
            fragment = fragmentSetting,
            mux = muxSetting,
            idleTimeoutSec = idleTimeoutSetting,
            excludedRoutes = excludedRoutesSetting,
        )
    }

    override fun connectionMode(): ConnectionMode = synchronized(lock) { modeSetting }

    override fun userConfig(): String? = null

    override fun saveUserConfig(json: String) {
        // На десктопе пользовательский конфиг — это обычный сервер/подписка.
    }

    override fun clearUserConfig() {
        // См. saveUserConfig.
    }

    // ── файл настроек ───────────────────────────────────────────────────────

    private fun load() {
        if (!Files.isRegularFile(file)) return
        val root = runCatching { JSONObject(Files.readString(file)) }.getOrNull() ?: return

        root.optJSONArray("subscriptions")?.let { array ->
            for (i in 0 until array.length()) {
                val item = array.optJSONObject(i) ?: continue
                readSubscription(item)?.let { subscriptions += it }
            }
        }

        // Совместимость со старой схемой (profiles → JSON-конфиги xray).
        if (subscriptions.isEmpty()) {
            root.optJSONArray("profiles")?.let { array ->
                val servers = mutableListOf<Server>()
                for (i in 0 until array.length()) {
                    val item = array.optJSONObject(i) ?: continue
                    val name = item.optString("name").takeIf { it.isNotBlank() } ?: continue
                    val json = item.optString("json").takeIf { it.isNotBlank() } ?: continue
                    servers += XrayConfigParser.parse(json, name) ?: Server(
                        id = UUID.randomUUID().toString(),
                        name = name,
                        protocol = Server.Protocol.UNKNOWN,
                        address = "",
                        port = 0,
                        json = json,
                    )
                }
                if (servers.isNotEmpty()) {
                    val oldActive = root.optInt("active", 0).coerceIn(0, servers.lastIndex)
                    val subscription = Subscription(
                        id = Subscription.SERVERS_ID,
                        title = "Серверы",
                        servers = servers,
                        selectedServerId = servers[oldActive].id,
                    )
                    subscriptions += subscription
                    activeSubscriptionId = subscription.id
                    activeServerId = servers[oldActive].id
                }
            }
        }

        activeSubscriptionId = root.optString("activeSubscription", "")
            .takeIf { value -> subscriptions.any { it.id == value } }
            ?: subscriptions.firstOrNull()?.id
        activeServerId = root.optString("activeServer", "")
            .takeIf { value -> subscriptions.any { sub -> sub.servers.any { it.id == value } } }
            ?: subscriptions.firstOrNull()?.selectedServer?.id

        modeSetting = ConnectionMode.fromKey(root.optString("mode", ConnectionMode.TUN.key))
        blockAdsSetting = root.optBoolean("blockAds", true)
        mtuSetting = root.optInt("mtu", NetworkOptions.DEFAULT_MTU)
            .coerceIn(NetworkOptions.MIN_MTU, NetworkOptions.MAX_MTU)
        ipTypeSetting = IpType.fromKey(root.optString("ipType", IpType.AUTO.key))
        excludedRoutesSetting = root.optString("excludedRoutes", "")
        idleTimeoutSetting = root.optInt("idleTimeout", NetworkOptions.DEFAULT_IDLE_TIMEOUT_SEC)
            .coerceIn(NetworkOptions.MIN_IDLE_TIMEOUT_SEC, NetworkOptions.MAX_IDLE_TIMEOUT_SEC)
        fragmentSetting = FragmentOptions(
            enabled = root.optBoolean("fragmentEnabled", false),
            packets = root.optString("fragmentPackets", FragmentOptions().packets),
            length = root.optString("fragmentLength", FragmentOptions().length),
            interval = root.optString("fragmentInterval", FragmentOptions().interval),
        )
        muxSetting = MuxOptions(
            enabled = root.optBoolean("muxEnabled", false),
            concurrency = root.optInt("muxConcurrency", 8).coerceIn(1, 1024),
            xudpConcurrency = root.optInt("muxXudpConcurrency", 16).coerceIn(1, 1024),
        )
        pingSetting = PingOptions(
            method = com.strela.onebox.api.PingMethod.fromKey(root.optString("pingMethod", null)),
            timeoutMs = root.optLong("pingTimeout", PingOptions.DEFAULT_TIMEOUT_MS)
                .coerceIn(100L, 30_000L),
            testUrl = root.optString("pingUrl", PingOptions.DEFAULT_TEST_URL)
                .takeIf { it.isNotBlank() } ?: PingOptions.DEFAULT_TEST_URL,
        )
        userAgentSetting = root.optString("subscriptionUserAgent", DEFAULT_USER_AGENT)
            .takeIf { it.isNotBlank() } ?: DEFAULT_USER_AGENT
        serverSortSetting = ServerSort.fromKey(root.optString("serverSort", null))
        updateIntervalSetting = UpdateInterval.fromKey(root.optString("updateInterval", null))
        themeSetting = DesktopTheme.fromKey(root.optString("theme", null))
        fontScaleSetting = root.optDouble("fontScale", FontScale.NORMAL.toDouble())
            .toFloat()
            .coerceIn(FontScale.SMALL, FontScale.HUGE)
        autoConnectSetting = root.optBoolean("autoConnect", false)
        killSwitchSetting = root.optBoolean("killSwitch", false)
    }

    private fun persistLocked() {
        val root = JSONObject().apply {
            put("version", 2)
            put("subscriptions", JSONArray().apply {
                subscriptions.forEach { put(writeSubscription(it)) }
            })
            put("activeSubscription", activeSubscriptionId ?: "")
            put("activeServer", activeServerId ?: "")
            put("mode", modeSetting.key)
            put("blockAds", blockAdsSetting)
            put("mtu", mtuSetting)
            put("ipType", ipTypeSetting.key)
            put("excludedRoutes", excludedRoutesSetting)
            put("idleTimeout", idleTimeoutSetting)
            put("fragmentEnabled", fragmentSetting.enabled)
            put("fragmentPackets", fragmentSetting.packets)
            put("fragmentLength", fragmentSetting.length)
            put("fragmentInterval", fragmentSetting.interval)
            put("muxEnabled", muxSetting.enabled)
            put("muxConcurrency", muxSetting.concurrency)
            put("muxXudpConcurrency", muxSetting.xudpConcurrency)
            put("pingMethod", pingSetting.method.key)
            put("pingTimeout", pingSetting.timeoutMs)
            put("pingUrl", pingSetting.testUrl)
            put("subscriptionUserAgent", userAgentSetting)
            put("serverSort", serverSortSetting.key)
            put("updateInterval", updateIntervalSetting.key)
            put("theme", themeSetting.key)
            put("fontScale", fontScaleSetting.toDouble())
            put("autoConnect", autoConnectSetting)
            put("killSwitch", killSwitchSetting)
        }
        runCatching {
            Files.createDirectories(file.parent)
            val temp = file.resolveSibling(file.fileName.toString() + ".tmp")
            Files.writeString(temp, root.toString(2))
            Files.move(temp, file, StandardCopyOption.REPLACE_EXISTING)
        }.onFailure {
            System.err.println("[warn] не удалось сохранить настройки $file: ${it.message}")
        }
    }

    private fun writeSubscription(subscription: Subscription): JSONObject = JSONObject().apply {
        put("id", subscription.id)
        put("title", subscription.title)
        put("description", subscription.description)
        subscription.usedBytes?.let { put("usedBytes", it) }
        subscription.trafficLimitBytes?.let { put("trafficLimitBytes", it) }
        subscription.expireAtMillis?.let { put("expireAtMillis", it) }
        put("selectedServerId", subscription.selectedServerId ?: "")
        subscription.url?.let { put("url", it) }
        put("lastUpdateMillis", subscription.lastUpdateMillis)
        put("servers", JSONArray().apply {
            subscription.servers.forEach { put(writeServer(it)) }
        })
    }

    private fun readSubscription(item: JSONObject): Subscription? {
        val id = item.optString("id").takeIf { it.isNotBlank() } ?: return null
        val servers = mutableListOf<Server>()
        item.optJSONArray("servers")?.let { array ->
            for (i in 0 until array.length()) {
                array.optJSONObject(i)?.let { readServer(it) }?.let { servers += it }
            }
        }
        if (servers.isEmpty() && id != Subscription.SERVERS_ID) return null
        return Subscription(
            id = id,
            title = item.optString("title").takeIf { it.isNotBlank() } ?: "Подписка",
            description = item.optString("description"),
            usedBytes = item.optLongOrNull("usedBytes"),
            trafficLimitBytes = item.optLongOrNull("trafficLimitBytes"),
            expireAtMillis = item.optLongOrNull("expireAtMillis"),
            servers = servers,
            selectedServerId = item.optString("selectedServerId").takeIf { it.isNotBlank() },
            url = item.optString("url").takeIf { it.isNotBlank() },
            lastUpdateMillis = item.optLong("lastUpdateMillis", 0L),
        )
    }

    private fun writeServer(server: Server): JSONObject = JSONObject().apply {
        put("id", server.id)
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
        put("json", server.json)
        put("flag", server.flag)
    }

    private fun readServer(item: JSONObject): Server? {
        val id = item.optString("id").takeIf { it.isNotBlank() } ?: return null
        val protocol = runCatching { Server.Protocol.valueOf(item.optString("protocol")) }
            .getOrElse { Server.Protocol.UNKNOWN }
        return Server(
            id = id,
            name = item.optString("name"),
            protocol = protocol,
            address = item.optString("address"),
            port = item.optInt("port", 0),
            credential = item.optString("credential"),
            extra = item.optString("extra"),
            network = item.optString("network", "tcp"),
            security = item.optString("security", "none"),
            sni = item.optString("sni"),
            alpn = item.optString("alpn"),
            fingerprint = item.optString("fingerprint"),
            publicKey = item.optString("publicKey"),
            shortId = item.optString("shortId"),
            spiderX = item.optString("spiderX"),
            path = item.optString("path"),
            host = item.optString("host"),
            serviceName = item.optString("serviceName"),
            obfsPassword = item.optString("obfsPassword"),
            allowInsecure = item.optBoolean("allowInsecure", false),
            rawUrl = item.optString("rawUrl"),
            json = item.optString("json"),
            flag = item.optString("flag"),
        )
    }

    private fun Server.sameServerAs(other: Server): Boolean =
        protocol == other.protocol &&
            address == other.address &&
            port == other.port &&
            credential == other.credential

    private fun JSONObject.optLongOrNull(key: String): Long? =
        if (has(key) && !isNull(key)) optLong(key) else null

    companion object {
        private const val DEFAULT_USER_AGENT = "OneBox/26.1.1"

        fun openDefault(): DesktopProfileStore {
            val os = System.getProperty("os.name").orEmpty().lowercase()
            val base = when {
                os.contains("win") -> System.getenv("APPDATA")
                    ?.takeIf { it.isNotBlank() }
                    ?.let { Path.of(it, "OneBox") }
                else -> System.getenv("XDG_CONFIG_HOME")
                    ?.takeIf { it.isNotBlank() }
                    ?.let { Path.of(it, "onebox") }
            } ?: Path.of(System.getProperty("user.home"), ".config", "onebox")
            return DesktopProfileStore(base.resolve("settings.json"))
        }
    }
}
