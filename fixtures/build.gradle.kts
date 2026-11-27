plugins {
    kotlin("jvm")
    kotlin("plugin.serialization") version "2.0.20"
    application
}

dependencies {
    implementation(project(":gauguin-core"))
    implementation(libs.kotlin.serialization)
    implementation(libs.kotlin.coroutines.core)
}

application {
    mainClass.set("org.piepmeyer.gauguin.fixtures.FixtureExporterKt")
}

kotlin {
    jvmToolchain(21)
}
