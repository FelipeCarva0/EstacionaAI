val mapsApiKey = project.findProperty("MAPS_API_KEY") as String? ?: ""

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.estacionaai"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.estacionaai"

        minSdk = flutter.minSdkVersion

        targetSdk = 35

        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey
    }


    flavorDimensions += "app"

    productFlavors {
        create("client") {
            dimension = "app"
            applicationId = "com.estacionaai.client"
            resValue("string", "app_name", "Estaciona Aí")
            versionCode = 1
            versionName = "1.0"
        }

        create("business") {
            dimension = "app"
            applicationId = "com.estacionaai.business"
            resValue("string", "app_name", "Estac Aí Business")
            versionCode = 1
            versionName = "1.0"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}