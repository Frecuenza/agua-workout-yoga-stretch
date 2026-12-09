plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val envKeystorePath = System.getenv("ANDROID_KEYSTORE_PATH")
val envKeystorePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
val envKeyAlias = System.getenv("ANDROID_KEY_ALIAS")
val envKeyPassword = System.getenv("ANDROID_KEY_PASSWORD")

if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

fun signingProp(name: String, env: String?): String? =
    env ?: keystoreProperties.getProperty(name)?.takeIf { it.isNotBlank() }

android {
    namespace = "com.example.yoga_app"
    // Valores explícitos para distribución: Flutter 3.50 usa API 36 por defecto.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // applicationId definitivo pendiente de confirmación del propietario.
        // Propuesta: "ar.com.diegox.workout" (o el dominio inverso real del sitio).
        // NO cambiar sin confirmar: cambiarlo rompe actualizaciones sobre instalaciones previas.
        applicationId = "com.example.yoga_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val storePath = signingProp("storeFile", envKeystorePath)
            val storePass = signingProp("storePassword", envKeystorePassword)
            val alias = signingProp("keyAlias", envKeyAlias)
            val keyPass = signingProp("keyPassword", envKeyPassword)
            if (storePath != null && storePass != null && alias != null && keyPass != null) {
                storeFile = file(storePath)
                storePassword = storePass
                keyAlias = alias
                keyPassword = keyPass
            }
        }
    }

    buildTypes {
        debug {
            // Mantiene la firma de debug por defecto.
        }
        release {
            val releaseConfig = signingConfigs.getByName("release")
            // La firma de release se carga desde ANDROID_* env vars o android/key.properties
            // (ignorado por Git). No se comitean keystores ni contraseñas.
            signingConfig = if (releaseConfig.storeFile != null) {
                releaseConfig
            } else {
                // Fallback solo para builds locales no distribuibles.
                signingConfigs.getByName("debug")
            }
            isDebuggable = false
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            ndk {
                // Ayuda a verificar compatibilidad con APKs y páginas de 16 KB.
                debugSymbolLevel = "SYMBOL_TABLE"
            }
        }
    }

    packaging {
        jniLibs {
            // Requerido para compatibilidad con dispositivos de página 16 KB
            // cuando se usan librerías nativas no comprimidas/alineadas.
            useLegacyPackaging = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // MediaStyle, PlaybackStateCompat y MediaMetadataCompat para los controles
    // de la pantalla bloqueada.
    implementation("androidx.media:media:1.7.0")
}

flutter {
    source = "../.."
}
