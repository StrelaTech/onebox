plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.compose)
}

// Дизайн-кит StrelaTech/SUI, встроенный в репозиторий исходниками.
// Оригинал — https://github.com/StrelaTech/SUI (MIT), модуль kit.
// Правки вносим здесь же; внешний клон ../SUI больше не нужен.
android {
    namespace = "com.strela.sui.kit"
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

    buildFeatures {
        compose = true
    }
}

dependencies {
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.animation)
    implementation(libs.androidx.compose.foundation)
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.kotlinx.coroutines.core)
}
