plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

val repoRoot = rootDir.parentFile.parentFile

android {
    namespace = "io.github.pini236.skiapp"
    compileSdk {
        version = release(37) { minorApiLevel = 2 }
    }

    defaultConfig {
        applicationId = "io.github.pini236.skiapp"
        minSdk = 26
        targetSdk = 36
        versionCode = (System.getenv("APP_VERSION_CODE") ?: "1").toInt()
        versionName = System.getenv("APP_VERSION_NAME") ?: "0.1-spike"
        // usage and crash reporting (telemetry/Telemetry.kt): the keys come only from GitHub's secret store when a
        // build is made there; a build without them sends nothing
        buildConfigField("String", "POSTHOG_KEY", "\"${System.getenv("POSTHOG_KEY") ?: ""}\"")
        buildConfigField("String", "POSTHOG_HOST", "\"${System.getenv("POSTHOG_HOST") ?: "https://eu.i.posthog.com"}\"")
        buildConfigField("String", "SENTRY_DSN", "\"${System.getenv("SENTRY_DSN") ?: ""}\"")
        // the server (server/README.md): public by design, the protection is the row rules and the server's checks
        buildConfigField("String", "SUPABASE_URL", "\"${System.getenv("SUPABASE_URL") ?: "https://vanuhuzuhnljvcoihvys.supabase.co"}\"")
        buildConfigField("String", "SUPABASE_KEY", "\"${System.getenv("SUPABASE_KEY") ?: "sb_publishable_BpJiIkRbIob7U6xa_Xt_9A_AJqtoupz"}\"")
    }

    // The keys live only in GitHub's secret store (docs/APP-NATIVE.md); local builds fall back to the debug key.
    // "preview" is signed with the test key, "store" with the upload key (Google keeps the real signing key).
    val testKeystore = System.getenv("ANDROID_TEST_KEYSTORE_PATH")
    val uploadKeystore = System.getenv("ANDROID_UPLOAD_KEYSTORE_PATH")
    signingConfigs {
        if (testKeystore != null) {
            create("test") {
                storeFile = file(testKeystore)
                storePassword = System.getenv("ANDROID_TEST_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_TEST_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_TEST_KEYSTORE_PASSWORD")
            }
        }
        if (uploadKeystore != null) {
            create("upload") {
                storeFile = file(uploadKeystore)
                storePassword = System.getenv("ANDROID_UPLOAD_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_UPLOAD_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_UPLOAD_KEYSTORE_PASSWORD")
            }
        }
    }

    flavorDimensions += "channel"
    productFlavors {
        // "preview": the test build installed from GitHub, next to the store build (flavor names cannot start with "test")
        create("preview") {
            dimension = "channel"
            applicationIdSuffix = ".test"
            // the ski day's screens (round 29); on in both flavors since 13.11.2026 (Pini: release everything)
            buildConfigField("boolean", "DAYREC_UI", "true")
            // the field testers' export (src/preview): the store pipeline's gate (tools/check-android-store.sh) reads this name
            buildConfigField("boolean", "TESTER_EXPORT", "true")
            resValue("string", "app_name", "סקי בדיקה")
            signingConfig = signingConfigs.findByName("test") ?: signingConfigs.getByName("debug")
        }
        create("store") {
            dimension = "channel"
            // on in the store build too (Pini, 13.11.2026), with the Play foreground-service declaration and the privacy line
            buildConfigField("boolean", "DAYREC_UI", "true")
            buildConfigField("boolean", "TESTER_EXPORT", "false")
            resValue("string", "app_name", "סקי")
            signingConfig = signingConfigs.findByName("upload") ?: signingConfigs.getByName("debug")
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    // the coroutines library's debug-probes blob (DebugProbesKt.bin) is a development leftover the Play Console flags as download size
    packaging { resources { excludes += "DebugProbesKt.bin" } }

    buildFeatures { compose = true; resValues = true; buildConfig = true }
    testOptions { unitTests.all { it.systemProperty("site.data", File(repoRoot, "site/data").absolutePath) } }
    sourceSets["main"].assets.directories.add(layout.buildDirectory.dir("generated/siteAssets").get().asFile.path)
    // the licenses that must travel with the app: the fonts' OFL texts, the libraries' licenses and the notices
    sourceSets["main"].assets.directories.add(layout.buildDirectory.dir("generated/licenseAssets").get().asFile.path)
    // the words, from i18n/strings.json (tools/build-app-strings.py): every language in test builds, only the
    // released ones in store builds
    sourceSets["debug"].res.directories.add(layout.buildDirectory.dir("generated/i18n/debug").get().asFile.path)
    sourceSets["release"].res.directories.add(layout.buildDirectory.dir("generated/i18n/release").get().asFile.path)
    // the field testers' export (docs/handoff/2026-10-31-tester-log-consent): its words and its code exist in the test
    // build only (src/preview); the store build has neither
    sourceSets["preview"].res.directories.add(layout.buildDirectory.dir("generated/i18n/tester").get().asFile.path)
}

kotlin { jvmToolchain(21) }

/**
 * Firebase (push, M-16 f): google-services.json is a CI secret (GOOGLE_SERVICES_JSON_B64), written next to this file
 * at build time and never committed. When it is there, its values for each build's package become the string resources
 * Firebase reads when the app starts (what the Google services plugin would write), so no plugin is needed. When it is
 * not there (a local build, or CI before the secret exists) nothing is added: Firebase does not start, the app registers
 * no token, and everything else works.
 */
val googleServices = file("google-services.json")
if (googleServices.exists()) {
    @Suppress("UNCHECKED_CAST")
    val gs = groovy.json.JsonSlurper().parse(googleServices) as Map<String, Any?>
    val project = gs["project_info"] as Map<String, Any?>
    val clients = gs["client"] as List<Map<String, Any?>>
    fun clientFor(pkg: String): Map<String, Any?>? = clients.firstOrNull {
        ((it["client_info"] as Map<String, Any?>)["android_client_info"] as Map<String, Any?>)["package_name"] == pkg
    }
    android.productFlavors.all {
        val pkg = "io.github.pini236.skiapp" + (applicationIdSuffix ?: "")
        val c = clientFor(pkg) ?: run { logger.warn("google-services.json has no app $pkg: no push in that build"); return@all }
        val appId = (c["client_info"] as Map<String, Any?>)["mobilesdk_app_id"] as String
        val apiKey = ((c["api_key"] as List<Map<String, Any?>>).first())["current_key"] as String
        resValue("string", "google_app_id", appId)
        resValue("string", "google_api_key", apiKey)
        resValue("string", "gcm_defaultSenderId", project["project_number"].toString())
        resValue("string", "project_id", project["project_id"].toString())
        (project["storage_bucket"] as String?)?.let { resValue("string", "google_storage_bucket", it) }
    }
}

// Read-only copy of the site's data, fonts stay in res/font. Never writes into site/.
val copySiteData by tasks.registering(Exec::class) {
    val out = layout.buildDirectory.dir("generated/siteAssets").get().asFile
    inputs.dir(File(repoRoot, "site/data"))
    inputs.dir(File(repoRoot, "site/audio"))
    inputs.dir(File(repoRoot, "site/img/pano"))
    inputs.dir(File(repoRoot, "site/games/thumbs"))
    inputs.dir(File(repoRoot, "site/games/descent")) // the game's page or its own script: where the runs are
    inputs.file(File(repoRoot, "tools/build-app-data.py"))
    inputs.file(File(repoRoot, "tools/fixtures/dayrec-params.json")) // the ski day's analysis numbers
    inputs.file(File(repoRoot, "tools/fixtures/dayrec-logs/full_day.jsonl")) // the example day in My days
    outputs.dir(out)
    commandLine("python3", File(repoRoot, "tools/build-app-data.py").path, out.path)
}
val copyLicenses by tasks.registering(Copy::class) {
    from(layout.projectDirectory.dir("../licenses"))
    into(layout.buildDirectory.dir("generated/licenseAssets/licenses"))
}
tasks.named("preBuild") { dependsOn(copySiteData, copyLicenses) }

/**
 * The languages of each build: all four (decision 32), since the app has the left-to-right signs and the fonts
 * approved in the canvas (LT1 to LT3, FT1, decision 36; 2.10.2026). A native speaker's review is not required for
 * now (decision 39). Hebrew first: the source, whose order numbers the placeholders. values/ is English, for a phone in
 * a language the app does not have (3.10.2026).
 */
val releaseLanguages = "he,en,ru,ka"
val debugLanguages = "he,en,ru,ka"
fun stringsTask(name: String, langs: String) = tasks.registering(Exec::class) {
    val out = layout.buildDirectory.dir("generated/i18n/$name").get().asFile
    inputs.file(File(repoRoot, "i18n/strings.json"))
    inputs.file(File(repoRoot, "tools/build-app-strings.py"))
    inputs.property("langs", langs)
    outputs.dir(out)
    doFirst { out.deleteRecursively() }
    commandLine("python3", File(repoRoot, "tools/build-app-strings.py").path, out.path, langs)
}
val debugStrings by stringsTask("debug", debugLanguages)
val releaseStrings by stringsTask("release", releaseLanguages)
val testerStrings by tasks.registering(Exec::class) {
    val out = layout.buildDirectory.dir("generated/i18n/tester").get().asFile
    inputs.file(File(repoRoot, "i18n/strings.json"))
    inputs.file(File(repoRoot, "tools/build-app-strings.py"))
    outputs.dir(out)
    doFirst { out.deleteRecursively() }
    commandLine("python3", File(repoRoot, "tools/build-app-strings.py").path, out.path, debugLanguages, "--tester")
}
tasks.named("preBuild") { dependsOn(debugStrings, releaseStrings, testerStrings) }

dependencies {
    implementation(platform("androidx.compose:compose-bom:2026.09.00"))
    implementation("androidx.activity:activity-compose:1.13.0")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("com.posthog:posthog-android:3.71.4")
    implementation("io.sentry:sentry-android-core:8.59.0")
    implementation("io.sentry:sentry-android-replay:8.59.0")
    // "Continue with Google": the system's sign-in sheet (docs/USERS.md)
    implementation("androidx.credentials:credentials:1.6.0")
    implementation("androidx.credentials:credentials-play-services-auth:1.6.0")
    implementation("com.google.android.libraries.identity.googleid:googleid:1.2.1")
    // the server's realtime WebSocket (server/Realtime.kt); Android has none built in
    implementation("com.squareup.okhttp3:okhttp:5.1.0")
    // where an install from Google Play came from (the first app_open's source "store", docs/GROWTH.md)
    implementation("com.android.installreferrer:installreferrer:2.2")
    // push to a group admin on a join request (push/, docs/ARCHITECTURE.md M-16): Firebase Cloud Messaging only, no Analytics
    implementation("com.google.firebase:firebase-messaging:25.0.0")
    // the upload of finished ski days, apart from the recorder (dayrec/upload/, docs/ARCHITECTURE.md)
    implementation("androidx.work:work-runtime-ktx:2.11.0")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20260814")
}
