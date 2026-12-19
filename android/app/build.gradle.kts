plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

import java.util.Properties

val signingProperties = Properties()
val signingPropertiesFile = rootProject.file("key.properties")
if (signingPropertiesFile.exists()) {
    signingPropertiesFile.inputStream().use(signingProperties::load)
}

android {
    namespace = "com.example.monivo"
    // API 36 (Android 16): Play requires targetSdk 36 for new apps and
    // updates from 31 Aug 2026. Flutter 3.32's default is still 35.
    compileSdk = 36
    // NDK r28+ emits 16 KB-aligned ELF LOAD segments by default (Android 15+ 16 KB
    // page-size devices).
    ndkVersion = "29.0.14206865"

    compileOptions {
    sourceCompatibility = JavaVersion.VERSION_11
    targetCompatibility = JavaVersion.VERSION_11
    isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // The store id, matching the iOS bundle id. The namespace (and so the
        // Kotlin package and the widget provider's class name) stays
        // com.example.monivo: only the installed id changed. A copy installed
        // under the old id is a different app and can't be upgraded in place.
        applicationId = "com.sufiyan.monivo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 23
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = if (signingPropertiesFile.exists()) {
                signingConfigs.create("release") {
                    keyAlias = signingProperties.getProperty("keyAlias")
                    keyPassword = signingProperties.getProperty("keyPassword")
                    storeFile = rootProject.file(signingProperties.getProperty("storeFile"))
                    storePassword = signingProperties.getProperty("storePassword")
                }
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    // outside: P1 — the widget queues its saves itself (APPEND_OR_REPLACE);
    // the version home_widget 0.9.2+1 already brings in.
    implementation("androidx.work:work-runtime-ktx:2.11.2")
    // outside: P4 — the app icon's shortcuts (ShortcutManagerCompat:
    // getShortcuts, disable/enableShortcuts, isRateLimitingActive need
    // 1.5+). 1.16.0's AAR asks for compileSdk 35 and AGP 8.6; 1.17.0 asks
    // for compileSdk 36, which the app now has, but isn't needed.
    implementation("androidx.core:core-ktx:1.16.0")
}

flutter {
    source = "../.."
}
