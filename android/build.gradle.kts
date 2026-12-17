import com.android.build.api.variant.LibraryAndroidComponentsExtension

plugins {
    id("com.android.application") apply false
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // [MODIFIKASI] Naikkan compileSdk plugin Android library yang < 36 (mis. file_picker 8.0.7) agar kompatibel dengan flutter_plugin_android_lifecycle (API 36)
    plugins.withId("com.android.library") {
        extensions.findByType(LibraryAndroidComponentsExtension::class.java)?.finalizeDsl { extension ->
            if ((extension.compileSdk ?: 0) < 36) {
                extension.compileSdk = 36
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
