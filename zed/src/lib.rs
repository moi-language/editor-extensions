use zed_extension_api::{
    self as zed, settings::LspSettings, Command, Extension, LanguageServerId, Worktree,
};

struct MoisExtension;

impl Extension for MoisExtension {
    fn new() -> Self {
        Self
    }

    fn language_server_command(
        &mut self,
        id: &LanguageServerId,
        worktree: &Worktree,
    ) -> zed::Result<Command> {
        let binary = LspSettings::for_worktree(id.as_ref(), worktree)?.binary;
        let mut command = None;
        let mut args = Vec::new();
        let mut env = Vec::new();
        if let Some(config) = binary {
            command = config.path.filter(|s| !s.trim().is_empty());
            args = config.arguments.unwrap_or_default();
            env = config.env.unwrap_or_default().into_iter().collect();
        }
        let command = if let Some(path) = command {
            path
        } else if zed::current_platform().0 == zed::Os::Windows {
            // The WASI filesystem has no reliable absolute path on the host.
            // Keep user arguments out of PowerShell source.
            let mut script = String::from("& {\n");
            script.push_str(include_str!("../../vscode/bootstrap/server.ps1"));
            script.push_str("\n}");
            for (index, value) in args.drain(..).enumerate() {
                let key = format!("MOIS_LSP_ARG_{index}");
                script.push_str(&format!(" $env:{key}"));
                env.push((key, value));
            }
            args = vec![
                "-NoProfile".into(),
                "-NonInteractive".into(),
                "-Command".into(),
                script,
            ];
            worktree
                .which("powershell.exe")
                .ok_or("PowerShell is required for automatic mois-lsp installation")?
        } else if let Some(path) = worktree.which("mois-lsp") {
            path
        } else {
            args.splice(
                0..0,
                [
                    "-c".to_string(),
                    include_str!("../../vscode/bootstrap/server.sh").replace("\r\n", "\n"),
                    "mois-lsp".to_string(),
                ],
            );
            "/bin/sh".to_string()
        };
        Ok(Command { command, args, env })
    }
}

zed::register_extension!(MoisExtension);
