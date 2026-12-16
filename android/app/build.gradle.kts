import java.util.Properties

plugins {
    id("com.android.application")

    // Flutter Gradle Plugin must be applied
    // after the Android and Kotlin plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyFile = rootProject.file("key.properties")
val releaseProperties = Properties()
if (keyFile.isFile) {
    keyFile.inputStream().use { releaseProperties.load(it) }
}

android {
    namespace = "com.example.bingo"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = providers.gradleProperty("bingoApplicationId").orElse("com.example.bingo").get()

        minSdk = maxOf(
            flutter.minSdkVersion,
            23
        )

        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyFile.isFile) {
            create("production") {
                keyAlias = releaseProperties.getProperty("keyAlias")
                keyPassword = releaseProperties.getProperty("keyPassword")
                storeFile = file(requireNotNull(releaseProperties.getProperty("storeFile")))
                storePassword = releaseProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            if (keyFile.isFile) {
                signingConfig = signingConfigs.getByName("production")
            }
        }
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
