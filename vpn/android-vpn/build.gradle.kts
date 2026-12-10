plugins {
    alias(libs.plugins.android.library)
}

// Android-часть VPN-слоя. Десктопные части — :linux-vpn и :windows-vpn;
// общий контракт (VpnConnector, VpnCore, VpnServiceBridge, TunDevice) — в :api.
android {
    namespace = "com.strela.onebox.vpn"
    compileSdk {
        version = release(37)
    }

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
}

dependencies {
    // Прослойка: TunVpnServiceBridge реализует VpnServiceBridge, сервис зовёт VpnConnector.
    implementation(project(":api"))
    // Инициализация хранилищ в onStartCommand и строки уведомления (strings()).
    implementation(project(":data"))
    // SettingsStore.strings() отдаёт OneBoxStrings из :core-i18n.
    implementation(project(":core-i18n"))
    implementation(project(":core-log"))
    // Динамическое уведомление: статус и пинги приходят как StateFlow.
    implementation(libs.kotlinx.coroutines.core)
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
    implementation(libs.androidx.core.ktx)
}
