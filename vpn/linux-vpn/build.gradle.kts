plugins {
    // Версию не указываем: KMP-плагин уже в classpath и приносит kotlin-jvm,
    // иначе Gradle ругается на повторный запрос версии.
    id("org.jetbrains.kotlin.jvm")
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
    }
}

java {
    toolchain {
        languageVersion = JavaLanguageVersion.of(11)
    }
}

dependencies {
    // Общий контракт VpnCore / VpnServiceBridge / TunDevice.
    implementation(project(":api"))
    implementation(libs.kotlinx.coroutines.core)
    // Десктопное ядро xray-процесс; подключается только Linux-приложением.
    implementation(project(":xray-desktop"))
    // ioctl(TUNSETIFF) и работа с /dev/net/tun — только через JNA.
    implementation(libs.jna)
}
