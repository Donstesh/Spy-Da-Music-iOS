# spyda_music

A Music Streaming App

signing keys steps 

## Step 1 
    ```bash keytool -genkey -v -keystore "D:\stesh\apk_key\spyda_music.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload -storepass steshdev -keypass steshdev```

## Step 2 

### Add This line in gradle.biuild.kts
    signingConfigs {
    create("release") {
        storeFile = file("D:/stesh/apk_key/spyda_music.jks")
        storePassword = "steshdev"
        keyAlias = "upload"
        keyPassword = "steshdev"
    }
}


# For Signing use the bellow gradle
plugins {
id("com.android.application")
id("org.jetbrains.kotlin.android")
id("dev.flutter.flutter-gradle-plugin")
}

android {
namespace = "com.spydamusic.spyda_music"
compileSdk = 35
ndkVersion = "27.0.12077973"

    signingConfigs {
        create("release") {
            storeFile = file("D:/stesh/apk_key/spyda_music.jks")
            storePassword = "steshdev"
            keyAlias = "upload"
            keyPassword = "steshdev"
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.spydamusic.spyda_music"
        minSdk = 21
        targetSdk = 35
        versionCode = flutter.versionCode.toInt()
        versionName = flutter.versionName
        resConfigs(listOf("en", "xxhdpi"))  // Fixed Kotlin DSL syntax
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
        debug {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false
        }
    }
}

flutter {
source = "../.."
}

dependencies {
implementation("org.jetbrains.kotlin:kotlin-stdlib-jdk8:1.9.22")
implementation("com.google.android.material:material:1.11.0")
implementation("androidx.appcompat:appcompat:1.6.1")
implementation("androidx.fragment:fragment-ktx:1.6.2")
implementation("com.stripe:stripe-android:20.37.1")
implementation("com.google.android.play:feature-delivery:2.1.0")
implementation("com.google.android.play:feature-delivery-ktx:2.1.0")
}