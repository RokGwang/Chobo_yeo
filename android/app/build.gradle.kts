plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {

    namespace = "com.example.chobo_yeo"

    compileSdk = 36

    ndkVersion = "27.0.12077973"

    defaultConfig {

        applicationId = "com.example.chobo_yeo"

        minSdk = 23

        targetSdk = 36

        versionCode = flutter.versionCode

        versionName = flutter.versionName
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

flutter {
    source = "../.."
}
