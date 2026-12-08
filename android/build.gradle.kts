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
}
subprojects {
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            val androidExt = extensions.findByName("android")
            if (androidExt != null) {
                val cls = androidExt.javaClass
                val invoked = listOf(
                    { cls.getMethod("setCompileSdk", Integer::class.java).invoke(androidExt, 36) },
                    { cls.getMethod("compileSdkVersion", Int::class.javaPrimitiveType).invoke(androidExt, 36) },
                ).any { fn ->
                    try {
                        fn()
                        true
                    } catch (_: Throwable) {
                        false
                    }
                }
                if (!invoked) {
                    println("Warning: could not override compileSdk on ${project.name}")
                }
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