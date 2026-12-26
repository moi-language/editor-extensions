package io.github.snovalang.intellij.lsp

import com.intellij.util.execution.ParametersListUtil
import com.intellij.execution.configurations.GeneralCommandLine
import com.intellij.openapi.project.Project
import com.intellij.openapi.vfs.VirtualFile
import com.intellij.platform.lsp.api.LspServerManager
import com.intellij.platform.lsp.api.LspServerSupportProvider
import com.intellij.platform.lsp.api.ProjectWideLspServerDescriptor
import io.github.snovalang.intellij.SnovaFiles
import io.github.snovalang.intellij.settings.SnovaSettings
import java.nio.charset.StandardCharsets
import java.nio.file.Path

class SnovaLspServerSupportProvider : LspServerSupportProvider {
    override fun fileOpened(
        project: Project,
        file: VirtualFile,
        serverStarter: LspServerSupportProvider.LspServerStarter,
    ) {
        if (SnovaSettings.getInstance().serverEnabled && supports(file)) {
            serverStarter.ensureServerStarted(SnovaLspServerDescriptor(project))
        }
    }
}

class SnovaLspServerDescriptor(project: Project) : ProjectWideLspServerDescriptor(project, "Moislang") {
    override fun isSupportedFile(file: VirtualFile): Boolean = SnovaSettings.getInstance().serverEnabled && supports(file)

    override fun getLanguageId(file: VirtualFile): String = "moislang"

    override fun createCommandLine(): GeneralCommandLine {
        val settings = SnovaSettings.getInstance()
        val path = settings.serverPath.ifBlank { "mois-lsp" }
        val launch = if (path != "mois-lsp") listOf(path) else {
            val bootstrap = requireNotNull(SnovaFiles.pluginDir()).resolve("bootstrap")
            if (com.intellij.openapi.util.SystemInfo.isWindows) {
                val powershell = Path.of(System.getenv("SystemRoot"), "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
                listOf(powershell.toString(), "-NoProfile", "-NonInteractive", "-File", bootstrap.resolve("server.ps1").toString())
            } else listOf("/bin/sh", bootstrap.resolve("server.sh").toString())
        }
        val command = GeneralCommandLine(launch)
            .withParentEnvironmentType(GeneralCommandLine.ParentEnvironmentType.CONSOLE)
            .withCharset(StandardCharsets.UTF_8)
            .withParameters(ParametersListUtil.parse(settings.serverArgs))
        project.basePath?.let { command.withWorkingDirectory(Path.of(it)) }
        return command
    }
}

private fun supports(file: VirtualFile) = file.extension == "moi" && SnovaFiles.isSnovalang(file)

object SnovaLsp {
    fun restart(project: Project) {
        LspServerManager.getInstance(project)
            .stopAndRestartIfNeeded(SnovaLspServerSupportProvider::class.java)
    }
}
