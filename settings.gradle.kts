pluginManagement {
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}
plugins {
    id("org.gradle.toolchains.foojay-resolver-convention") version "1.0.0"
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        // Локальный Maven-репозиторий с xray.aar (gomobile bind).
        // Артефакт собирается scripts/build-xray-aar.sh и здесь подхватывается
        // как обычная зависимость — библиотечный модуль engines/xray не может
        // напрямую зависеть от локального .aar.
        maven { url = uri("${rootDir}/local-maven") }
    }
}

rootProject.name = "OneBox"

// Дизайн-кит SUI встроен в репозиторий исходниками (каталог sui/), поэтому
// внешний клон ../SUI для сборки больше не нужен.
include(":sui")

// Приложение и оболочка UI.
include(":app")

include(":ui")

// Прослоечный слой: единственная точка контакта UI с ядрами VPN.
include(":api")

// Вынесенные из прежнего монолита :core модули доменных частей.
include(":core-i18n")
include(":core-model")
include(":core-parsing")
// JVM-порт разбора подписок и ссылок для десктопа (без Android API).
include(":core-parsing-jvm")
project(":core-parsing-jvm").projectDir = file("core/parsing-jvm")
include(":core-log")
project(":core-i18n").projectDir = file("core/i18n")
project(":core-model").projectDir = file("core/model")
project(":core-parsing").projectDir = file("core/parsing")
project(":core-log").projectDir = file("core/log")

// Данные (хранилища, загрузка подписок) и исполнительная среда.
include(":data")
include(":engine")

// Системные VPN-мосты по платформам. Общий контракт — в :api.
// Android использует VpnService, Linux — /dev/net/tun + ip/nft,
// Windows — Wintun + netsh/PowerShell.
include(":android-vpn")
include(":linux-vpn")
include(":windows-vpn")
project(":android-vpn").projectDir = file("vpn/android-vpn")
project(":linux-vpn").projectDir = file("vpn/linux-vpn")
project(":windows-vpn").projectDir = file("vpn/windows-vpn")

// Ядра VPN: каждая реализация прослойки (:api.VpnCore) — отдельный модуль.
include(":xray")
project(":xray").projectDir = file("engines/xray")

// Общий билдер xray-конфига (JVM + Android) и десктопное ядро-процесс.
include(":xray-config")
project(":xray-config").projectDir = file("engines/xray-config")
include(":xray-desktop")
project(":xray-desktop").projectDir = file("engines/xray-desktop")

// Десктопное приложение (Swing): тонкая оболочка над VpnConnector,
// собирается в переносимый дистрибутив для Windows и Linux.
include(":desktop-app")
project(":desktop-app").projectDir = file("desktop")
