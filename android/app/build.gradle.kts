import java.util.Properties
import java.io.FileInputStream

// Lê os dados da chave de assinatura (android/key.properties), se existir.
// Esse arquivo NÃO vai para o GitHub. Sem ele, o APK é assinado com a chave
// de depuração, o que já permite instalar no celular.
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) load(FileInputStream(f))
}

plugins {
    id("com.android.application")
    // O plugin do Flutter precisa vir depois dos plugins do Android e Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "br.com.coi.manuais_coi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identificador único do app no Android (não altere depois de publicado).
        applicationId = "br.com.coi.manuais_coi"
        // Versões mínima e alvo do Android, definidas pelo Flutter.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Número e nome da versão vêm do campo "version" do pubspec.yaml.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Assinatura de release usando os dados do key.properties.
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    // Sem key.properties, usa a assinatura de depuração.
    buildTypes {
        release {
            signingConfig = if (keystoreProperties.isEmpty) signingConfigs.getByName("debug")
                            else signingConfigs.getByName("release")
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
