package com.strela.onebox.desktop

import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Window
import androidx.compose.ui.window.application
import androidx.compose.ui.window.rememberWindowState
import com.strela.onebox.api.DesktopPlatformContext
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.vpn.linux.LinuxEngineBootstrap
import com.strela.onebox.vpn.windows.WindowsEngineBootstrap
import com.strela.sui.SuiTheme
import java.awt.Dimension
import java.nio.file.Files
import java.nio.file.Path
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** Маркер для поиска расположения jar/классов приложения. */
private object AppMarker

/**
 * Точка входа десктопного приложения.
 *
 * Приложение одно на Windows и Linux: нужный VPN-мост и ядро выбираются по
 * `os.name`. Интерфейс — Compose Multiplatform на дизайн-ките SUI (тот же,
 * что в Android-приложении). Данные (JSON-профили, режим, MTU) хранятся в
 * пользовательском конфигурационном каталоге.
 */
fun main() {
    val os = System.getProperty("os.name").orEmpty().lowercase()
    val appHome = detectAppHome()
    System.setProperty("onebox.home", appHome.toString())

    val store = DesktopProfileStore.openDefault()
    when {
        os.contains("win") -> {
            configureWindowsLibraries(appHome)
            WindowsEngineBootstrap.install(store)
        }

        os.contains("linux") -> LinuxEngineBootstrap.install(store)

        else -> {
            System.err.println("OneBox: платформа «$os» пока не поддерживается")
            return
        }
    }

    DesktopLog.install()

    application {
        val scope = androidx.compose.runtime.rememberCoroutineScope()
        Window(
            onCloseRequest = {
                scope.launch {
                    withContext(Dispatchers.IO) {
                        runCatching { VpnConnector.stop(DesktopPlatformContext) }
                    }
                    exitApplication()
                }
            },
            title = "OneBox",
            state = rememberWindowState(width = 1040.dp, height = 720.dp),
        ) {
            window.minimumSize = Dimension(880, 600)
            SuiTheme(darkTheme = true) {
                DesktopApp(store)
            }
        }
    }
}

/**
 * Корень дистрибутива. В `installDist` это каталог рядом с `bin/` и `lib/`,
 * поэтому ищем вверх от расположения классов/джара, а затем от `user.dir`.
 */
private fun detectAppHome(): Path {
    val candidates = buildList {
        runCatching {
            val location = AppMarker::class.java.protectionDomain?.codeSource?.location
            if (location != null) {
                var path = Path.of(location.toURI())
                if (!Files.isDirectory(path)) path = path.parent
                repeat(4) {
                    if (path != null) {
                        add(path)
                        path = path.parent
                    }
                }
            }
        }
        add(Path.of(System.getProperty("user.dir")))
    }
    return candidates.firstOrNull { Files.isDirectory(it.resolve("dist")) }
        ?: candidates.first()
}

/** Wintun.dll нужен и JNA (наш мост), и xray.exe; держим её рядом с бинарём. */
private fun configureWindowsLibraries(appHome: Path) {
    val arch = System.getProperty("os.arch").orEmpty().let {
        if (it == "aarch64" || it == "arm64") "windows-arm64" else "windows-amd64"
    }
    val xrayDir = appHome.resolve("dist").resolve("xray").resolve(arch)
    val wintunDir = appHome.resolve("dist").resolve("wintun").resolve(
        if (arch == "windows-arm64") "arm64" else "amd64"
    )
    val paths = listOf(wintunDir, xrayDir)
        .filter { Files.isDirectory(it) }
        .joinToString(java.io.File.pathSeparator)
    if (paths.isNotEmpty()) {
        System.setProperty("jna.library.path", paths)
        System.err.println("[info] jna.library.path=$paths")
    }
}
