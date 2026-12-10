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
    // Десктопное ядро xray-процесс; подключается только Windows-приложением.
    implementation(project(":xray-desktop"))
    // Wintun.dll: создание адаптера и его жизненный цикл.
    implementation(libs.jna)
}
