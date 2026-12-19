import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Upload-Schlüssel für Google Play: android/key.properties (nie einchecken) oder Umgebungsvariablen aus GitHub Secrets.
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
fun keyVal(name: String, env: String): String? = keyProps.getProperty(name) ?: System.getenv(env)
val hasUploadKey = keyVal("storeFile", "ANDROID_KEYSTORE_PATH") != null

android {
    namespace = "app.inventare.inventare"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.inventare.inventare"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("upload") {
            if (hasUploadKey) {
                storeFile = file(keyVal("storeFile", "ANDROID_KEYSTORE_PATH")!!)
                storePassword = keyVal("storePassword", "ANDROID_KEYSTORE_PASSWORD")
                keyAlias = keyVal("keyAlias", "ANDROID_KEY_ALIAS")
                keyPassword = keyVal("keyPassword", "ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Mit Upload-Schlüssel signiert, sonst (Test-APK) mit dem Debug-Schlüssel.
            signingConfig = if (hasUploadKey) signingConfigs.getByName("upload") else signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
