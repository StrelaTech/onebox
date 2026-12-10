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
    // Общие модели Server и сетевые настройки из :api.
    implementation(project(":api"))
    // Один и тот же JSON-билдер используется Android-ядром и десктопным.
    implementation(libs.org.json)
}
