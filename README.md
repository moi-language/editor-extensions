# Moi editor extensions

## Installation

From this checkout, run `sh install.sh vscode` or `.\install.ps1 vscode`. Supply one or more of `vscode`, `cursor`, `jetbrains` and `zed`, or omit the names for the menu. These scripts install the server and the matching published editor package from v1.2.0-beta.2. Add `~/.local/bin` to the editor PATH for older packages. Set `MOIS_SKIP_LSP_INSTALL=1` when managing your own server. Custom package URLs must point to trusted files and bypass the pinned package checksum.

Clients built from this checkout also install the server on first use. Opening a `.moi` file starts the configured executable or looks for `mois-lsp` on PATH and in `~/.local/bin`. If missing, the launcher verifies the pinned server with SHA-256 and runs its self-test before installing it there. Existing installations are reused offline. Explicit executable paths bypass the installer. Syntax highlighting works without the server.

Linux x86_64 and ARM64 and Apple Silicon use native binaries. Windows x64 and ARM64 require PowerShell and Docker Desktop in Linux mode unless a native server is supplied. Other platforms require a compatible executable. The compiler is installed separately.

## Configuration

- [VS Code and Cursor](vscode/README.md) use user settings under `mois.lsp`.
- [JetBrains](jetbrains/README.md) uses the application settings page under Languages & Frameworks.
- [Zed](zed/README.md) uses the standard `lsp.mois.binary` settings.

Published package identifiers and archive names retain the Snovalang names for upgrade compatibility. The legacy `snl` task commands run only when explicitly invoked. They are separate from the language client.

## Build and test

Build each package independently from this repository.

```sh
./scripts/package-vscode.sh
./scripts/package-jetbrains.sh
./scripts/package-zed.sh
```

The VS Code and JetBrains builds read shared syntax data from `textmate/`. Zed uses its own Tree-sitter grammars. To test the VS Code launch contract, run `npm ci && npm test` in `vscode/`. The test uses a fixture process by default. Set `LSP_TEST_COMMAND` to a compatible external executable for an integration test.

Use `moilang.properties` at the project root. VS Code and JetBrains
recognize it for project discovery and still accept `moislang.properties`.
Both remain ordinary properties files. Zed delegates project discovery to
the language server. Use `Moi` as the Zed language settings key. Existing
VS Code settings and the `moislang` LSP identifier remain compatible.
