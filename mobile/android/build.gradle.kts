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

// On some Windows/OneDrive workspaces javac cannot resolve directory classpaths
// (toRealPath(NOFOLLOW_LINKS) is denied). A JAR avoids that filesystem check.
subprojects {
    if (name == "webview_flutter_android" && System.getProperty("os.name").startsWith("Windows")) {
        gradle.projectsEvaluated {
            tasks.withType<JavaCompile>().toList().forEach { javaCompile ->
                val variant = javaCompile.name.removePrefix("compile").removeSuffix("JavaWithJavac")
                val kotlinTask = tasks.findByName("compile${variant}Kotlin")
                if (kotlinTask != null) {
                    val kotlinClasses = layout.buildDirectory.dir("tmp/kotlin-classes/${variant.replaceFirstChar { it.lowercase() }}")
                    val kotlinJar = tasks.register<Jar>("jar${variant}KotlinForJavac") {
                        dependsOn(kotlinTask)
                        from(kotlinClasses)
                        archiveFileName.set("webview-kotlin-${variant.lowercase()}.jar")
                        destinationDirectory.set(layout.buildDirectory.dir("kotlin-javac"))
                    }
                    javaCompile.dependsOn(kotlinJar)
                    javaCompile.classpath = javaCompile.classpath.minus(files(kotlinClasses)) + files(kotlinJar)
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
