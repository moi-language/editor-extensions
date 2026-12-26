$ErrorActionPreference = 'Stop'
if (!$args.Count) { & "$PSScriptRoot/install_ide.ps1"; return }
foreach ($editor in $args) {
    if ($editor -notin 'vscode','cursor','jetbrains','zed') { throw 'Choose vscode, cursor, jetbrains or zed' }
    $old = $env:VSCODE_CLI
    try {
        $client = $editor
        if ($editor -eq 'cursor') { $env:VSCODE_CLI = 'cursor'; $client = 'vscode' }
        & "$PSScriptRoot/install-$client.ps1"
        if ($LASTEXITCODE) { throw "Cannot install $editor" }
    } finally { $env:VSCODE_CLI = $old }
}
