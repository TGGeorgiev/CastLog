plugins {
    id("com.android.application")

    // FlutterFire (optional – enabled via property)
    id("com.google.gms.google-services") apply false

    id("kotlin-android")

    // Flutter Gradle Plugin
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.fishlog_app"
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
        applicationId = "com.example.fishlog_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Public repository:
            // No signing configuration included.
            // Signing should be configured locally or in CI only.
            isMinifyEnabled = false
        }
    }
}

flutter {
    source = "../.."
}

// Firebase is OFF by default.
// Enable locally with:
// flutter run --dart-define=USE_FIREBASE=true --android-project-arg -PUSE_FIREBASE=true
val useFirebase = (project.findProperty("USE_FIREBASE") as String?) == "true"
if (useFirebase) {
    apply(plugin = "com.google.gms.google-services")
}