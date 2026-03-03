plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.coachmint"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // ⭐ Java 11 – REQUIRED for Kotlin + Notifications
        sourceCompatibility = org.gradle.api.JavaVersion.VERSION_11
        targetCompatibility = org.gradle.api.JavaVersion.VERSION_11

        // ⭐ Required for flutter_local_notifications 17+
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        // ⭐ Kotlin also using JVM 11
        jvmTarget = "11"
    }

    defaultConfig {
        applicationId = "com.example.coachmint"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // ⭐ REQUIRED for JVM 11 features + notifications plugin
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}
