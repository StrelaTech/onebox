package com.strela.onebox.xray.desktop

import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.PingState
import com.strela.onebox.api.PlatformContext
import com.strela.onebox.api.ProfileSource
import com.strela.onebox.api.TunDevice
import com.strela.onebox.api.VpnCore
import com.strela.onebox.api.VpnStatus
import com.strela.onebox.api.platformLogError
import com.strela.onebox.api.platformLogInfo
import com.strela.onebox.api.platformLogWarning
import com.strela.onebox.subscription.Server
import com.strela.onebox.xray.XrayConfigAssembly
import com.strela.onebox.xray.XrayConfigBuilder
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.file.Files
import java.nio.file.Path
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Десктопное ядро xray: управляет отдельным процессом `xray run -c config.json`.
 *
 * Конфиг собирает общий [XrayConfigBuilder]; inbound'ы подставляет
 * [XrayConfigAssembly]. Linux получает tun как унаследованный fd
 * (`xray.tun.fd`), Windows — по имени Wintun-адаптера.
 *
 * Путь к бинарю задаётся так (по приоритету):
 *  1. `-Donebox.xray.bin=/path/to/xray`;
 *  2. переменная окружения `ONEBOX_XRAY_BIN`;
 *  3. `dist/xray/<platform>/xray[.exe]` рядом с рабочим каталогом;
 *  4. `xray` из `PATH`.
 */
object DesktopXrayEngine : VpnCore {

    override val id: String = "xray-desktop"

    override val displayName: String = "Xray (desktop)"

    private const val PING_TIMEOUT_MS = 5_000
    private const val DEFAULT_TUN_NAME = "onebox0"

    private val _version = MutableStateFlow("…")
    override val version: StateFlow<String> = _version.asStateFlow()

    private val _status = MutableStateFlow<VpnStatus>(VpnStatus.Stopped)
    override val status: StateFlow<VpnStatus> = _status.asStateFlow()

    private val _pings = MutableStateFlow<Map<String, PingState>>(emptyMap())
    override val pings: StateFlow<Map<String, PingState>> = _pings.asStateFlow()

    @Volatile
    private var profiles: ProfileSource? = null

    @Volatile
    private var config: String = DEFAULT_CONFIG

    private val processLock = Any()

    @Volatile
    private var process: XrayProcess? = null

    @Volatile
    private var configFile: Path? = null

    override fun initialize(context: PlatformContext, profiles: ProfileSource) {
        this.profiles = profiles
        config = activeConfig(profiles)
        Thread {
            _version.value = readVersion()
            platformLogInfo("xray-desktop: версия ${_version.value}, бинарь ${resolveBinary()}")
        }.apply { isDaemon = true }.start()
    }

    override fun refreshFromProfile() {
        profiles?.let {
            config = activeConfig(it)
            platformLogInfo("xray-desktop: конфиг пересобран из профиля")
        }
    }

    override fun startTun(tun: TunDevice, onFailure: (String) -> Unit) {
        if (isRunning()) {
            platformLogWarning("xray-desktop: ядро уже запущено")
            onFailure("ядро уже запущено")
            return
        }
        val source = profiles
        if (source == null) {
            onFailure("ядро не инициализировано")
            return
        }

        val socks = source.connectionMode() == ConnectionMode.TUN_PLUS_PROXY
        val (tunName, fd) = when (tun) {
            is TunDevice.Named -> tun.name to null
            is TunDevice.Descriptor -> DEFAULT_TUN_NAME to tun.fd
        }
        val prepared = XrayConfigAssembly.withTun(
            baseConfig = config,
            name = tunName,
            mtu = tun.mtu,
            socksInbound = socks,
        )
        startProcess(prepared, fd, onFailure)
    }

    override fun startProxy(onFailure: (String) -> Unit) {
        if (isRunning()) {
            platformLogWarning("xray-desktop: ядро уже запущено")
            onFailure("ядро уже запущено")
            return
        }
        startProcess(XrayConfigAssembly.withSocks(config), fd = null, onFailure = onFailure)
    }

    private fun startProcess(preparedConfig: String, fd: Int?, onFailure: (String) -> Unit) {
        _status.value = VpnStatus.Starting
        val file = try {
            Files.createTempFile("onebox-xray-", ".json").also {
                Files.writeString(it, preparedConfig)
                it.toFile().deleteOnExit()
            }
        } catch (e: Exception) {
            _status.value = VpnStatus.Error(e.message ?: "не удалось записать конфиг")
            onFailure(e.message ?: "не удалось записать конфиг")
            return
        }

        val binary = resolveBinary()
        try {
            val started = if (fd != null && !isWindows()) {
                // Linux: Java закрывает fd в ребёнке, поэтому запускаем через
                // posix_spawn и отдаём tun как fd 3.
                PosixSpawn.spawnWithFd(binary, listOf("run", "-c", file.toString()), fd)
            } else {
                val builder = ProcessBuilder(binary, "run", "-c", file.toString())
                    .redirectErrorStream(true)
                    .redirectOutput(ProcessBuilder.Redirect.DISCARD)
                fd?.let { builder.environment()["xray.tun.fd"] = it.toString() }
                JvmProcess(builder.start())
            }
            synchronized(processLock) {
                process = started
                configFile = file
            }
            _status.value = VpnStatus.Running
            platformLogInfo("xray-desktop: процесс запущен (pid=${started.pid})")
            watchProcess(started)
        } catch (e: Exception) {
            platformLogError("xray-desktop: не удалось запустить $binary", e)
            runCatching { Files.deleteIfExists(file) }
            _status.value = VpnStatus.Error(e.message ?: "xray не запустился")
            onFailure(e.message ?: "xray не запустился")
        }
    }

    private fun watchProcess(started: XrayProcess) {
        Thread {
            val code = runCatching { started.waitFor() }.getOrDefault(-1)
            synchronized(processLock) {
                if (process !== started) return@Thread
                process = null
                cleanupConfig()
                if (_status.value !is VpnStatus.Stopped) {
                    _status.value = if (code == 0) {
                        VpnStatus.Stopped
                    } else {
                        VpnStatus.Error("xray завершился с кодом $code")
                    }
                }
            }
        }.apply { isDaemon = true }.start()
    }

    override fun stopBlocking(timeoutMs: Long): Boolean {
        val current = synchronized(processLock) {
            val p = process
            process = null
            p
        }
        if (current == null) {
            cleanupConfig()
            _status.value = VpnStatus.Stopped
            return true
        }
        platformLogInfo("xray-desktop: останавливаю процесс (pid=${current.pid})")
        current.destroy()
        val stopped = runCatching { current.waitFor(timeoutMs, TimeUnit.MILLISECONDS) }.getOrDefault(false)
        if (!stopped) {
            platformLogWarning("xray-desktop: процесс не остановился за $timeoutMs мс — kill")
            current.destroyForcibly()
        }
        cleanupConfig()
        _status.value = VpnStatus.Stopped
        return stopped
    }

    private fun cleanupConfig() {
        configFile?.let { runCatching { Files.deleteIfExists(it) } }
        configFile = null
    }

    override fun onVpnRevoked() {
        platformLogWarning("xray-desktop: VPN-доступ отозван")
        _status.value = VpnStatus.Error("VPN-доступ отозван")
    }

    override fun onVpnError(message: String) {
        platformLogError("xray-desktop: $message")
        _status.value = VpnStatus.Error(message)
    }

    /**
     * Пинг десктопным ядром: TCP-хендшейк до адреса сервера (для Freedom —
     * до 1.1.1.1:443). HTTP-проба через процесс xray здесь не поднимается,
     * чтобы не плодить второй инстанс и не ломать активческий туннель.
     */
    override fun pingServer(server: Server) {
        if (_pings.value[server.id] is PingState.InProgress) return
        setPing(server.id, PingState.InProgress)
        val timeoutMs = profiles?.pingOptions()?.timeoutMs?.toInt() ?: PING_TIMEOUT_MS
        Thread {
            val host = if (server.protocol.isDirect) "1.1.1.1" else server.address
            val port = if (server.protocol.isDirect) 443 else server.port.takeIf { it > 0 } ?: 443
            val startedAt = System.nanoTime()
            try {
                Socket().use { it.connect(InetSocketAddress(host, port), timeoutMs) }
                val millis = (System.nanoTime() - startedAt) / 1_000_000
                setPing(server.id, PingState.Ok(millis))
            } catch (e: Exception) {
                setPing(server.id, PingState.Failed(e.message ?: "ошибка соединения"))
            }
        }.apply { isDaemon = true }.start()
    }

    override fun saveUserConfig(json: String) {
        profiles?.saveUserConfig(json)
        config = json
        platformLogInfo("xray-desktop: сохранён пользовательский JSON-конфиг")
    }

    private fun setPing(id: String, value: PingState) {
        _pings.value = _pings.value + (id to value)
    }

    private fun isRunning(): Boolean =
        _status.value is VpnStatus.Running || _status.value is VpnStatus.Starting

    private fun activeConfig(source: ProfileSource): String {
        val profile = source.activeProfile()
        profile?.configJson?.let { return it }
        profile?.server?.let {
            return XrayConfigBuilder.build(it, source.blockAds(), source.networkOptions())
        }
        return source.userConfig() ?: DEFAULT_CONFIG
    }

    private fun readVersion(): String = try {
        val binary = resolveBinary()
        val process = ProcessBuilder(binary, "version")
            .redirectErrorStream(true)
            .start()
        val output = process.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        val finished = process.waitFor(5, TimeUnit.SECONDS)
        if (!finished) process.destroyForcibly()
        output.lineSequence().firstOrNull { it.isNotBlank() }?.trim() ?: "н/д"
    } catch (_: Exception) {
        "н/д"
    }

    private fun resolveBinary(): String {
        System.getProperty("onebox.xray.bin")?.takeIf { it.isNotBlank() }?.let { return it }
        System.getenv("ONEBOX_XRAY_BIN")?.takeIf { it.isNotBlank() }?.let { return it }

        val executable = if (isWindows()) "xray.exe" else "xray"
        val platformDir = when {
            isWindows() -> if (isArm64()) "windows-arm64" else "windows-amd64"
            else -> if (isArm64()) "linux-arm64" else "linux-amd64"
        }
        // Дистрибутив desktop-приложения кладёт бинари рядом с bin/ и lib/.
        System.getProperty("onebox.home")?.takeIf { it.isNotBlank() }?.let { home ->
            val packaged = Path.of(home, "dist", "xray", platformDir, executable)
            if (Files.isExecutable(packaged)) return packaged.toAbsolutePath().toString()
        }
        val local = Path.of(System.getProperty("user.dir"), "dist", "xray", platformDir, executable)
        if (Files.isExecutable(local)) return local.toAbsolutePath().toString()
        return executable
    }

    private fun isWindows(): Boolean =
        System.getProperty("os.name").orEmpty().startsWith("Windows", ignoreCase = true)

    private fun isArm64(): Boolean =
        System.getProperty("os.arch").orEmpty().let { it == "aarch64" || it == "arm64" }

    private const val DEFAULT_CONFIG = """
{
  "log": { "loglevel": "warning" },
  "outbounds": [ { "protocol": "freedom" } ]
}
"""
}
