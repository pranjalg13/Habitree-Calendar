import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Connects the app to a Firebase project. Without the file, everything but sign-in works.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Google Play only takes a bundle signed with the upload key. APKs keep the debug key, so
// that they still install over the copy already on a phone.
val forPlay = gradle.startParameter.taskNames.any { it.contains("bundle", ignoreCase = true) }

// Names the upload key and its password. Git ignores this file.
val uploadKeyFile = rootProject.file("key.properties")
val uploadKey = Properties().apply {
    if (uploadKeyFile.exists()) uploadKeyFile.inputStream().use { load(it) }
}
fun uploadKeyValue(name: String) = uploadKey.getProperty(name)
    ?: throw GradleException("android/key.properties has no $name. See \"Make a release\" in README.md.")

android {
    namespace = "io.github.pranjalg13.habitree"
    // flutter_local_notifications needs 37.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Lets java.time work on Android 7.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.pranjalg13.habitree"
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
        if (forPlay) {
            create("upload") {
                storeFile = file(uploadKeyValue("storeFile"))
                storePassword = uploadKeyValue("storePassword")
                keyAlias = uploadKeyValue("keyAlias")
                keyPassword = uploadKeyValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (forPlay) "upload" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
