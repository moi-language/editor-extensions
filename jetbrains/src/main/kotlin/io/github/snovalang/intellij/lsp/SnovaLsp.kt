package io.github.snovalang.intellij.lsp

import com.intellij.ide.impl.isTrusted
import com.intellij.openapi.application.ApplicationManager
import com.intellij.platform.lsp.api.LspServer
import com.intellij.platform.lsp.api.customization.LspCommandsSupport
import com.google.gson.JsonPrimitive
import io.github.snovalang.intellij.actions.runTool
import org.eclipse.lsp4j.Command
import java.net.URI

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
    override fun createInitializationOptions(): Any = mapOf("moilRunLenses" to true)

    override val lspCommandsSupport = object : LspCommandsSupport() {
        override fun executeCommand(server: LspServer, file: VirtualFile, command: Command) {
            if (command.command !in listOf("mois.runMain", "mois.runTest")) {
                super.executeCommand(server, file, command)
                return
            }
            if (!file.isInLocalFileSystem || !file.isValid) return
            val path = file.toNioPath()
            val values = command.arguments.orEmpty().map {
                it as? String ?: (it as? JsonPrimitive)?.takeIf { value -> value.isString }?.asString ?: return
            }
            if (values.size !in 1..2 || runCatching { Path.of(URI.create(values.first())) }.getOrNull() != path) return
            val args = lensArgs(path, command.command == "mois.runTest", values.getOrNull(1)) ?: return
            ApplicationManager.getApplication().invokeLater {
                if (!project.isDisposed && project.isTrusted() && file.isValid && file.toNioPath() == path) {
                    val cli = SnovaSettings.getInstance().compilerPath
                    runTool(project, args.joinToString(" "), args, SnovaFiles.findProject(path) ?: path.parent,
                        if (cli == "snl") "moil" else cli)
                }
            }
        }
    }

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

internal fun lensArgs(path: Path, test: Boolean, filter: String?): List<String>? {
    val file = path.toString()
    if (!file.endsWith(".moi") || test != file.endsWith(".test.moi")) return null
    if (filter == null) return listOf(if (test) "test" else "run", file)
    if (!test || filter.isEmpty() || filter.startsWith("-") || '\u0000' in filter) return null
    return listOf("test", file, "--filter", filter)
}
