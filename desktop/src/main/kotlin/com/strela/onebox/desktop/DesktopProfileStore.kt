package com.strela.onebox.desktop

import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.IpType
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.PingOptions
import com.strela.onebox.api.ProfileSelection
import com.strela.onebox.api.ProfileSource
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.StandardCopyOption
import org.json.JSONArray
import org.json.JSONObject

/** Профиль десктопного приложения: имя и готовый JSON-конфиг xray. */
data class DesktopProfile(val name: String, val json: String)

/** Снимок настроек для UI. */
data class DesktopSettings(
    val profiles: List<DesktopProfile>,
    val activeIndex: Int,
    val mode: ConnectionMode,
    val blockAds: Boolean,
    val mtu: Int,
    val ipType: IpType,
    val excludedRoutes: String,
)

/**
 * Хранилище профилей и настроек десктопа. Реализует [ProfileSource], поэтому
 * ядро читает данные только через прослойку, как и на Android.
 *
 * Файл — обычный JSON в конфигурационном каталоге пользователя:
 * Linux — `$XDG_CONFIG_HOME/onebox/settings.json` (или `~/.config/onebox`),
 * Windows — `%APPDATA%/OneBox/settings.json`.
 */
class DesktopProfileStore private constructor(private val file: Path) : ProfileSource {

    private val lock = Any()

    private val profiles = mutableListOf<DesktopProfile>()
    private var activeIndex = -1
    private var blockAdsSetting = true
    private var modeSetting = ConnectionMode.TUN
    private var mtuSetting = NetworkOptions.DEFAULT_MTU
    private var ipTypeSetting = IpType.AUTO
    private var excludedRoutesSetting = ""

    init {
        load()
    }

    // ── состояние для UI ────────────────────────────────────────────────────

    fun snapshot(): DesktopSettings = synchronized(lock) {
        DesktopSettings(
            profiles = profiles.toList(),
            activeIndex = activeIndex,
            mode = modeSetting,
            blockAds = blockAdsSetting,
            mtu = mtuSetting,
            ipType = ipTypeSetting,
            excludedRoutes = excludedRoutesSetting,
        )
    }

    fun activeProfileName(): String? = synchronized(lock) {
        profiles.getOrNull(activeIndex)?.name
    }

    /** Добавляет новый профиль или заменяет существующий с тем же именем. */
    fun saveProfile(originalName: String?, name: String, json: String) {
        require(name.isNotBlank()) { "имя профиля не может быть пустым" }
        require(json.isNotBlank()) { "JSON-конфиг не может быть пустым" }
        synchronized(lock) {
            val existing = originalName?.let { old ->
                profiles.indexOfFirst { it.name == old }.takeIf { it >= 0 }
            } ?: -1
            if (existing >= 0) {
                profiles[existing] = DesktopProfile(name, json)
                if (activeIndex == existing) activeIndex = existing
            } else {
                val duplicate = profiles.indexOfFirst { it.name == name }
                if (duplicate >= 0) {
                    profiles[duplicate] = DesktopProfile(name, json)
                    if (activeIndex < 0) activeIndex = duplicate
                } else {
                    profiles += DesktopProfile(name, json)
                    if (activeIndex < 0) activeIndex = profiles.lastIndex
                }
            }
            persistLocked()
        }
    }

    fun deleteProfile(index: Int) {
        synchronized(lock) {
            if (index !in profiles.indices) return
            profiles.removeAt(index)
            activeIndex = when {
                profiles.isEmpty() -> -1
                activeIndex == index -> index.coerceAtMost(profiles.lastIndex)
                activeIndex > index -> activeIndex - 1
                else -> activeIndex
            }
            persistLocked()
        }
    }

    fun selectProfile(index: Int) {
        synchronized(lock) {
            if (index !in profiles.indices) return
            activeIndex = index
            persistLocked()
        }
    }

    fun updateSettings(
        mode: ConnectionMode,
        blockAds: Boolean,
        mtu: Int,
        ipType: IpType,
        excludedRoutes: String,
    ) {
        synchronized(lock) {
            modeSetting = mode
            blockAdsSetting = blockAds
            mtuSetting = mtu.coerceIn(NetworkOptions.MIN_MTU, NetworkOptions.MAX_MTU)
            ipTypeSetting = ipType
            excludedRoutesSetting = excludedRoutes.trim()
            persistLocked()
        }
    }

    // ── ProfileSource ───────────────────────────────────────────────────────

    override fun activeProfile(): ProfileSelection? = synchronized(lock) {
        profiles.getOrNull(activeIndex)?.let { ProfileSelection(configJson = it.json) }
    }

    override fun blockAds(): Boolean = synchronized(lock) { blockAdsSetting }

    override fun pingOptions(): PingOptions = PingOptions()

    override fun networkOptions(): NetworkOptions = synchronized(lock) {
        NetworkOptions(
            mtu = mtuSetting,
            ipType = ipTypeSetting,
            excludedRoutes = excludedRoutesSetting,
        )
    }

    override fun connectionMode(): ConnectionMode = synchronized(lock) { modeSetting }

    override fun userConfig(): String? = activeProfile()?.configJson

    override fun saveUserConfig(json: String) {
        synchronized(lock) {
            val name = profiles.getOrNull(activeIndex)?.name ?: "Пользовательский"
            saveProfile(name, name, json)
            activeIndex = profiles.indexOfFirst { it.name == name }.takeIf { it >= 0 } ?: activeIndex
        }
    }

    override fun clearUserConfig() {
        // Сырой конфиг на десктопе — это и есть профиль, поэтому просто снимаем выбор.
        synchronized(lock) {
            activeIndex = -1
            persistLocked()
        }
    }

    // ── файл настроек ───────────────────────────────────────────────────────

    private fun load() {
        if (!Files.isRegularFile(file)) return
        val root = runCatching { JSONObject(Files.readString(file)) }.getOrNull() ?: return
        root.optJSONArray("profiles")?.let { array ->
            for (i in 0 until array.length()) {
                val item = array.optJSONObject(i) ?: continue
                val name = item.optString("name").takeIf { it.isNotBlank() } ?: continue
                val json = item.optString("json").takeIf { it.isNotBlank() } ?: continue
                profiles += DesktopProfile(name, json)
            }
        }
        activeIndex = root.optInt("active", if (profiles.isEmpty()) -1 else 0)
            .coerceIn(-1, profiles.lastIndex)
        modeSetting = ConnectionMode.fromKey(root.optString("mode", ConnectionMode.TUN.key))
        blockAdsSetting = root.optBoolean("blockAds", true)
        mtuSetting = root.optInt("mtu", NetworkOptions.DEFAULT_MTU)
            .coerceIn(NetworkOptions.MIN_MTU, NetworkOptions.MAX_MTU)
        ipTypeSetting = IpType.fromKey(root.optString("ipType", IpType.AUTO.key))
        excludedRoutesSetting = root.optString("excludedRoutes", "")
    }

    private fun persistLocked() {
        val root = JSONObject().apply {
            put("profiles", JSONArray().apply {
                profiles.forEach { profile ->
                    put(JSONObject().apply {
                        put("name", profile.name)
                        put("json", profile.json)
                    })
                }
            })
            put("active", activeIndex)
            put("mode", modeSetting.key)
            put("blockAds", blockAdsSetting)
            put("mtu", mtuSetting)
            put("ipType", ipTypeSetting.key)
            put("excludedRoutes", excludedRoutesSetting)
        }
        runCatching {
            Files.createDirectories(file.parent)
            val temp = file.resolveSibling(file.fileName.toString() + ".tmp")
            Files.writeString(temp, root.toString(2))
            Files.move(temp, file, StandardCopyOption.REPLACE_EXISTING)
        }.onFailure {
            System.err.println("[warn] не удалось сохранить настройки ${file}: ${it.message}")
        }
    }

    companion object {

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
