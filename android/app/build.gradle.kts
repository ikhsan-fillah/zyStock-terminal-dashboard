import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Keystore rilis dibuat dan disimpan Ikhsan di luar repo (aturan c). Jalur dan
// kata sandinya dibaca dari android/key.properties yang tidak masuk git.
val berkasKunci = rootProject.file("key.properties")
val kunci = Properties()
if (berkasKunci.exists()) {
    FileInputStream(berkasKunci).use { kunci.load(it) }
}

android {
    namespace = "id.zystock.zystock"
    // 37: syarat flutter_local_notifications 23 (A3). Pasang dulu platformnya,
    // lihat docs/android/README-prompt-cli-android.md bagian Persiapan.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Syarat flutter_local_notifications.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // PUTUSAN Ikhsan 7 Des 2026. Jangan diubah setelah APK terpasang:
        // nama lain dianggap Android sebagai app baru.
        applicationId = "id.zystock.zystock"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (berkasKunci.exists()) {
            create("rilis") {
                storeFile = file(kunci.getProperty("storeFile"))
                storePassword = kunci.getProperty("storePassword")
                keyAlias = kunci.getProperty("keyAlias")
                keyPassword = kunci.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Tanpa key.properties dipakai kunci debug: hanya untuk uji coba,
            // tidak bisa ditimpa APK rilis tanpa mencopot app lebih dulu.
            signingConfig = signingConfigs.getByName(
                if (berkasKunci.exists()) "rilis" else "debug",
            )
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
