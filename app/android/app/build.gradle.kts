import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val goCoreDir = layout.projectDirectory.dir("../../../core").asFile
val goAbis = mapOf(
    "arm64-v8a" to ("arm64" to "aarch64-linux-android21-clang"),
    "armeabi-v7a" to ("arm" to "armv7a-linux-androideabi21-clang"),
    "x86_64" to ("amd64" to "x86_64-linux-android21-clang"),
)

val buildGoCore = tasks.register("buildGoCore") {
    val outDir = layout.buildDirectory.dir("generated/jniLibs")
    inputs.files(fileTree(goCoreDir) {
        include("**/*.go", "go.mod", "go.sum")
        exclude("**/build/**")
    })
    outputs.dir(outDir)
    doLast {
        val out = outDir.get().asFile
        val goBin = (project.findProperty("goExecutable") as String?) ?: "go"
        val ndkDir = android.ndkDirectory
        val osName = System.getProperty("os.name").lowercase()
        val hostTag = when {
            osName.contains("mac") -> "darwin-x86_64"
            osName.contains("win") -> "windows-x86_64"
            else -> "linux-x86_64"
        }
        val ndkBin = File(ndkDir, "toolchains/llvm/prebuilt/$hostTag/bin")
        for ((abi, pair) in goAbis) {
            val (goarch, ccName) = pair
            val abiDir = File(out, abi)
            abiDir.mkdirs()
            val dest = File(abiDir, "libonebox_core.so")
            val cc = File(ndkBin, ccName)
            if (!cc.exists()) {
                throw GradleException("NDK clang not found: ${cc.absolutePath}")
            }
            val pb = ProcessBuilder(
                goBin,
                "build",
                "-trimpath",
                "-ldflags=-checklinkname=0 -s -w",
                "-o",
                dest.absolutePath,
                "./cmd/onebox-core",
            )
            pb.directory(goCoreDir)
            pb.environment()["GOOS"] = "android"
            pb.environment()["GOARCH"] = goarch
            // Go requires external linking for some Android targets; use the NDK clang.
            pb.environment()["CGO_ENABLED"] = "1"
            pb.environment()["CC"] = cc.absolutePath
            pb.inheritIO()
            val code = pb.start().waitFor()
            if (code != 0) {
                throw GradleException("go build failed for $abi (GOARCH=$goarch), exit=$code")
            }
        }
    }
}

tasks.matching { it.name == "preBuild" }.configureEach {
    dependsOn(buildGoCore)
}

val keystoreProps = Properties().apply {
    val f = rootProject.file("../../keystore.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val hasReleaseKeystore = keystoreProps.getProperty("storeFile")?.isNotBlank() == true &&
    rootProject.file("../../" + keystoreProps.getProperty("storeFile")).exists()

android {
    namespace = "com.strela.onebox"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    sourceSets {
        getByName("main") {
            jniLibs.srcDir(layout.buildDirectory.dir("generated/jniLibs").get().asFile)
        }
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = rootProject.file("../../" + keystoreProps.getProperty("storeFile"))
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.strela.onebox"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    packaging {
        jniLibs {
            // Go-ядро запускается как исполняемый файл из nativeLibraryDir,
            // поэтому библиотеки должны распаковываться при установке.
            useLegacyPackaging = true
        }
    }

    splits {
        abi {
            isEnable = true
            reset()
            include("arm64-v8a", "armeabi-v7a", "x86_64")
            isUniversalApk = true
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
