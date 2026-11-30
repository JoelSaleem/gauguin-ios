plugins {
    kotlin("jvm")
    kotlin("plugin.serialization") version "2.0.20"
    application
}

dependencies {
    implementation(project(":gauguin-core"))
    implementation(project(":gauguin-human-solver"))
    implementation(libs.kotlin.serialization)
    implementation(libs.kotlin.coroutines.core)
}

application {
    mainClass.set("org.piepmeyer.gauguin.fixtures.FixtureExporterKt")
}

// Resolve the exporter's relative output path against the repo root, not the subproject dir.
tasks.named<JavaExec>("run") {
    workingDir = rootProject.projectDir
}

kotlin {
    jvmToolchain(21)
}
