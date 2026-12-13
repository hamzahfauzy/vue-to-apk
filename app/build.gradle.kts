
import groovy.json.JsonSlurper

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

val appConfigFile = rootProject.file("config/app.json")

if (!appConfigFile.exists()) {
    throw GradleException("config/app.json tidak ditemukan")
}

val appConfig = JsonSlurper().parse(appConfigFile) as Map<*, *>

val appName = appConfig["app_name"] as String
val packageName = appConfig["package_name"] as String
val versionNameValue = appConfig["version"] as String
val versionCodeValue = (appConfig["version_code"] as Number).toInt()

val orientationMap = mapOf(
    "portrait" to "portrait",
    "landscape" to "landscape",
    "unspecified" to "unspecified"
)

val orientation = orientationMap[appConfig["orientation"] as? String]
    ?: throw GradleException("Orientation tidak valid")

if (!Regex("[A-Za-z_][A-Za-z0-9_]*(\\.[A-Za-z_][A-Za-z0-9_]*)+").matches(packageName)) {
    throw GradleException("Package name tidak valid")
}

val signingConfigData = appConfig["signing"] as? Map<*, *> ?: emptyMap<Any, Any>()
val signingEnabled = signingConfigData["enabled"] == true

android {
    namespace = "com.boilerplate.webview"
    compileSdk = 36

    defaultConfig {
        applicationId = packageName
        minSdk = 23
        targetSdk = 36

        versionCode = versionCodeValue
        versionName = versionNameValue

        manifestPlaceholders["appName"] = appName
        manifestPlaceholders["screenOrientation"] = orientation
    }

    signingConfigs {
        create("release") {
            if (signingEnabled) {
                val keyFile = rootProject.file(
                    signingConfigData["keystore"] as? String ?: ""
                )

                val storePasswordEnv = signingConfigData["store_password_env"] as? String ?: ""
                val keyPasswordEnv = signingConfigData["key_password_env"] as? String ?: ""
                val keyAliasValue = signingConfigData["alias"] as? String ?: ""

                val storePasswordValue = System.getenv(storePasswordEnv)
                val keyPasswordValue = System.getenv(keyPasswordEnv)

                if (!keyFile.exists() ||
                    storePasswordValue.isNullOrBlank() ||
                    keyPasswordValue.isNullOrBlank() ||
                    keyAliasValue.isBlank()
                ) {
                    throw GradleException("Konfigurasi signing belum lengkap")
                }

                storeFile = keyFile
                this.storePassword = storePasswordValue
                this.keyPassword = keyPasswordValue
                keyAlias = keyAliasValue
                storeType = "JKS"
            }
        }
    }

    buildTypes {
        getByName("debug") {
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-debug"
        }

        getByName("release") {
            isMinifyEnabled = false

            if (signingEnabled) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.17.0")
    implementation("androidx.activity:activity-ktx:1.11.0")
    implementation("androidx.webkit:webkit:1.15.0")
    implementation("androidx.core:core-splashscreen:1.2.0")
}
