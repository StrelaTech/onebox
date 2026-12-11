plugins {
    id("org.jetbrains.kotlin.jvm")
    application
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.compose.multiplatform)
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

application {
    applicationName = "OneBox"
    mainClass.set("com.strela.onebox.desktop.MainKt")
}

dependencies {
    implementation(project(":api"))
    implementation(project(":core-model"))
    // JVM-парсеры подписок (ссылки, base64, JSON-конфиги) без Android API.
    implementation(project(":core-parsing-jvm"))
    // Дизайн-кит SUI — те же компоненты, что и в Android-приложении.
    implementation(project(":sui"))
    // Платформенные мосты и десктопное ядро. В один дистрибутив попадают оба:
    // нужный выбирается по os.name при старте.
    implementation(project(":linux-vpn"))
    implementation(project(":windows-vpn"))
    implementation(project(":xray-desktop"))
    implementation(libs.kotlinx.coroutines.core)
    implementation(libs.org.json)

    implementation(compose.runtime)
    implementation(compose.foundation)
    implementation(compose.animation)
    implementation(compose.ui)
    // Нативные библиотеки Skiko. Пакет переносимый, поэтому кладём рантаймы
    // для обеих целевых платформ (Windows и Linux), а не только текущей.
    implementation(compose.desktop.currentOs)
    implementation(compose.desktop.windows_x64)
    implementation(compose.desktop.linux_arm64)
    implementation(compose.desktop.windows_arm64)
}

// Переносимый дистрибутив: installDist + бинари xray и wintun.dll.
val distRoot = rootProject.layout.projectDirectory.dir("dist")

val prepareDesktopDist by tasks.registering(Sync::class) {
    dependsOn(tasks.installDist)
    into(distRoot.dir("desktop/OneBox"))
    from(layout.buildDirectory.dir("install/OneBox")) {
        into(".")
    }
    from(rootProject.layout.projectDirectory.dir("dist/xray")) {
        into("dist/xray")
    }
    from(rootProject.layout.projectDirectory.dir("dist/wintun")) {
        into("dist/wintun")
    }
    // xray.exe ищет wintun.dll рядом с собой (LOAD_LIBRARY_SEARCH_APPLICATION_DIR).
    from(distRoot.file("wintun/amd64/wintun.dll")) {
        into("dist/xray/windows-amd64")
    }
    from(distRoot.file("wintun/arm64/wintun.dll")) {
        into("dist/xray/windows-arm64")
    }
}

val packageDesktopZip by tasks.registering(Zip::class) {
    dependsOn(prepareDesktopDist)
    archiveFileName.set("OneBox-desktop-universal.zip")
    destinationDirectory.set(distRoot)
    // Gradle по умолчанию пишет 0644; для Linux-скриптов и xray нужен +x.
    filePermissions { unix("rwxr-xr-x") }
    dirPermissions { unix("rwxr-xr-x") }
    from(distRoot.dir("desktop/OneBox")) {
        into("OneBox")
    }
}

val packageDesktopTar by tasks.registering(Tar::class) {
    dependsOn(prepareDesktopDist)
    archiveFileName.set("OneBox-desktop-linux.tar.gz")
    destinationDirectory.set(distRoot)
    compression = Compression.GZIP
    filePermissions { unix("rwxr-xr-x") }
    dirPermissions { unix("rwxr-xr-x") }
    from(distRoot.dir("desktop/OneBox")) {
        into("OneBox")
    }
}

tasks.named("build") {
    dependsOn(packageDesktopZip, packageDesktopTar)
}
