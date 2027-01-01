import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.android.application)
    id("skip-build-plugin")
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.fromTarget(libs.versions.jvm.get())
    }
}

composeCompiler { includeComposeMappingFile.set(false) }

android {
    namespace = "ear.buds.tray"
    compileSdk = libs.versions.android.sdk.compile.get().toInt()
    compileOptions {
        val jvm = JavaVersion.toVersion(libs.versions.jvm.get())
        sourceCompatibility = jvm
        targetCompatibility = jvm
    }
    defaultConfig {
        minSdk = 31
        ndk.abiFilters.add("arm64-v8a")
    }
    lint { checkReleaseBuilds = false }
    packaging {
        dex.useLegacyPackaging = true
        jniLibs.useLegacyPackaging = true
    }
    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
        debug {
            applicationIdSuffix = ".debug"
            manifestPlaceholders["PRODUCT_NAME"] =
                "${defaultConfig.manifestPlaceholders["PRODUCT_NAME"]} Debug"
        }
    }
}

dependencies {
    implementation(files(rootDir.resolveSibling(".build/simpleble/simpledroidbridge-release.aar")))
}
