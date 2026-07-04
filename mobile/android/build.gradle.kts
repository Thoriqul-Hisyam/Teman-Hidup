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
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

subprojects {
    val project = this
    fun configure() {
        val android = project.extensions.findByName("android")
        if (android != null) {
            (android as? com.android.build.gradle.BaseExtension)?.compileSdkVersion(36)
        }
    }
    if (project.state.executed) {
        configure()
    } else {
        project.afterEvaluate {
            configure()
        }
    }
}

gradle.projectsEvaluated {
    subprojects.forEach { sub ->
        sub.tasks.withType(JavaCompile::class.java).all {
            sourceCompatibility = "17"
            targetCompatibility = "17"
        }
        sub.tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile::class.java).all {
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
    }
}

