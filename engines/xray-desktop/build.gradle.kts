plugins {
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
    implementation(project(":api"))
    implementation(project(":xray-config"))
    implementation(libs.kotlinx.coroutines.core)
    // posix_spawn на Linux: Java ProcessBuilder не умеет передавать tun-fd.
    implementation(libs.jna)
}
