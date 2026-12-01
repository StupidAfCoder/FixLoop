plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "in.edu.bmu.fixloop"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Stable id for sideloaded tester builds. Changing it makes a new install
        // rather than an upgrade, so keep it fixed once testers have the APK.
        applicationId = "in.edu.bmu.fixloop"
        // 24 (Android 7.0): the floor for the current Flutter engine and
        // image_picker photo-picker behaviour. 36 targets the current API level.
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Signed with the local debug keystore so testers can sideload it.
            // NOT suitable for Play Store distribution: generate a real keystore,
            // keep it out of Git (see .gitignore: *.jks, key.properties) and wire
            // it in here before any store release.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
