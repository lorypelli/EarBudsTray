pluginManagement {
    val pluginPath = File.createTempFile("skip-plugin-path", ".tmp")
    providers
        .exec {
            commandLine(
                "skip",
                "plugin",
                "--package-path",
                rootDir.parent,
                "--plugin-ref",
                pluginPath,
            )
        }
        .result
        .get()
    includeBuild(pluginPath.readText())
}

plugins {
    id("skip-plugin")
}

System.setProperty("SKIP_MARKETING_VERSION", System.getenv("VERSION"))

System.setProperty("SKIP_CURRENT_PROJECT_VERSION", System.getenv("BUILD_NUMBER"))
