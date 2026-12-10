plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
}

kotlin {
    android {
        namespace = "com.strela.onebox.api"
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
            // Модели профиля (Server) в публичных сигнатурах VpnCore/ProfileSource.
            api(project(":core-model"))
            implementation(libs.kotlinx.coroutines.core)
        }
        androidMain.dependencies {
            // Журнал на Android; на JVM пишем через фактическую реализацию.
            implementation(project(":core-log"))
        }
    }
}
