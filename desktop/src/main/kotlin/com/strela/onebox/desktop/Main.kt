package com.strela.onebox.desktop

import com.strela.onebox.vpn.linux.LinuxEngineBootstrap
import com.strela.onebox.vpn.windows.WindowsEngineBootstrap
import java.nio.file.Files
import java.nio.file.Path
import javax.swing.SwingUtilities

/**
 * Точка входа десктопного приложения.
 *
 * Приложение одно на Windows и Linux: нужный VPN-мост и ядро выбираются по
 * `os.name`. Данные (JSON-профили, режим, MTU) хранятся в пользовательском
 * конфигурационном каталоге.
 */
/** Маркер для поиска расположения jar/классов приложения. */
private object AppMarker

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

    SwingUtilities.invokeLater {
        DesktopWindow(store).isVisible = true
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
