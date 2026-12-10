// Чистые модели домена (Server, Subscription) без Android и внешних зависимостей.
// KMP-модуль: commonMain используется и Android-приложением, и десктопными
// модулями (:linux-vpn, :windows-vpn), поэтому модели обязаны быть общими.
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
}

kotlin {
    android {
        namespace = "com.strela.onebox.subscription"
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
}
