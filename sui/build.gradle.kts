plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.compose.multiplatform)
}

// Дизайн-кит StrelaTech/SUI, встроенный в репозиторий исходниками.
// Оригинал — https://github.com/StrelaTech/SUI (MIT), модуль kit.
// Кит кроссплатформенный: одни и те же исходники собираются для Android и JVM
// (десктоп), поэтому весь код лежит в commonMain.
kotlin {
    android {
        namespace = "com.strela.sui.kit"
        compileSdk = 37
        minSdk = 24
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
        }
    }

    jvm {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
        }
    }

    sourceSets {
        commonMain.dependencies {
            implementation(compose.runtime)
            implementation(compose.foundation)
            implementation(compose.animation)
            implementation(compose.ui)
            implementation(libs.kotlinx.coroutines.core)
        }
    }
}
