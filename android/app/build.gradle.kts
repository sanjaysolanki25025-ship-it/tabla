import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val dartEnvironmentVariables: Map<String, String> =
    if (project.hasProperty("dart-defines")) {
        project.property("dart-defines")
            .toString()
            .split(",")
            .mapNotNull { entry ->
                val trimmed = entry.trim()
                if (trimmed.isEmpty()) return@mapNotNull null
                val decoded = String(Base64.getDecoder().decode(trimmed), Charsets.UTF_8)
                val idx = decoded.indexOf('=')
                if (idx <= 0) return@mapNotNull null
                decoded.substring(0, idx) to decoded.substring(idx + 1)
            }
            .toMap()
    } else {
        emptyMap()
    }

val useNextGenSdk: Boolean =
    dartEnvironmentVariables["USE_NEXT_GEN_SDK"]?.equals("true", ignoreCase = true) == true

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.tabla.music"
    compileSdk = maxOf(flutter.compileSdkVersion, 36)
    ndkVersion = flutter.ndkVersion

    sourceSets {
        getByName("main") {
            if (useNextGenSdk) {
                kotlin.directories.add("src/nextgengma/kotlin")
                java.directories.add("src/nextgengma/java")
                res.directories.add("src/nextgengma/res")
            } else {
                kotlin.directories.add("src/playservices/kotlin")
                java.directories.add("src/playservices/java")
                res.directories.add("src/playservices/res")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.tabla.music"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val alias = keystoreProperties.getProperty("keyAlias")
            val keyPass = keystoreProperties.getProperty("keyPassword")
            val storePath = keystoreProperties.getProperty("storeFile")
            val storePass = keystoreProperties.getProperty("storePassword")
            if (keystorePropertiesFile.exists() &&
                !alias.isNullOrBlank() &&
                !keyPass.isNullOrBlank() &&
                !storePath.isNullOrBlank() &&
                !storePass.isNullOrBlank()
            ) {
                keyAlias = alias
                keyPassword = keyPass
                storeFile = file(storePath)
                storePassword = storePass
            }
        }
    }

    buildTypes {
        release {
            isDebuggable = false
            if (!keystorePropertiesFile.exists()) {
                throw GradleException("Missing android/key.properties. Refusing to sign release build with debug key.")
            }
            val releaseSigning = signingConfigs.getByName("release")
            val resolvedStoreFile = releaseSigning.storeFile
            if (resolvedStoreFile == null || !resolvedStoreFile.exists()) {
                throw GradleException("Release keystore file not found at: $resolvedStoreFile")
            }
            signingConfig = releaseSigning
        }
    }
}

if (useNextGenSdk) {
    configurations.configureEach {
        exclude(group = "com.google.android.gms", module = "play-services-ads")
        exclude(group = "com.google.android.gms", module = "play-services-ads-lite")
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
