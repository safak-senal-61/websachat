allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Agora's Android module reads compileSdkVersion from the root project and
// falls back to 31 when it is absent, which is too low for its AndroidX
// dependencies. Keep all plugin modules aligned with the app's compileSdk.
rootProject.extensions.extraProperties.set("compileSdkVersion", 37)

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
