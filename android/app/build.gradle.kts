import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val unsignedApks = providers.environmentVariable("VELORA_UNSIGNED_APKS").orNull == "1"
val useLocalSigning = !unsignedApks && keystorePropertiesFile.isFile
if (useLocalSigning) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.nlue.velora"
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
        applicationId = "com.nlue.velora"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }

    signingConfigs {
        if (useLocalSigning) {
            create("release") {
                storeFile = keystoreProperties.getProperty("storeFile")
                    ?.let(rootProject::file)
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = when {
                unsignedApks -> null
                useLocalSigning -> signingConfigs.getByName("release")
                else -> signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    constraints {
        implementation("com.google.mlkit:barcode-scanning:17.3.0") {
            because("ML Kit barcode scanning requires this version for 16 KB Android pages")
        }
        implementation("com.google.android.gms:play-services-mlkit-barcode-scanning:18.3.1") {
            because("The optional Play services scanner also needs 16 KB page support")
        }
        implementation("androidx.camera:camera-camera2:1.4.2") {
            because("The scanner needs CameraX native libraries that support 16 KB pages")
        }
        implementation("androidx.camera:camera-lifecycle:1.4.2") {
            because("CameraX lifecycle and camera2 use the same version")
        }
    }
    androidTestImplementation("androidx.test:core:1.2.0")
    androidTestImplementation("androidx.test.ext:junit:1.1.1")
    androidTestImplementation("androidx.test:runner:1.2.0")
    testImplementation("androidx.test:core:1.6.1")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.14.1")
}

flutter {
    source = "../.."
}
