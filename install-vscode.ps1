# Install the Snovalang VS Code extension from the pinned GitHub release.
#   .\install.ps1 vscode
$ErrorActionPreference = "Stop"

$url = if ($env:SNOVA_VSCODE_VSIX_URL) { $env:SNOVA_VSCODE_VSIX_URL } else { "https://github.com/moislang/snova-lsp/releases/download/v1.2.0-beta.1/snovalang.vsix" }
if ($PSScriptRoot -and $env:MOIS_SKIP_LSP_INSTALL -ne '1') {
    $oldInstallOnly = $env:MOIS_INSTALL_ONLY
    try {
        $env:MOIS_INSTALL_ONLY = '1'
        & "$PSScriptRoot/vscode/bootstrap/server.ps1"
        if ($LASTEXITCODE) { throw 'LSP installation failed' }
    } finally { $env:MOIS_INSTALL_ONLY = $oldInstallOnly }
}
$dest = Join-Path $env:TEMP ("snovalang-" + [guid]::NewGuid().ToString('N') + ".vsix")

Write-Host "Downloading $url"
Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
if (!$env:SNOVA_VSCODE_VSIX_URL -and (Get-FileHash -LiteralPath $dest).Hash -ne 'bd076f03d14234b21125843e2c9ad14f2354f167055fee3f08ff1b5a1f9c6039') {
    throw 'Invalid editor package SHA-256'
}

$cli = $env:VSCODE_CLI
if (-not $cli) {
    $code = Get-Command code -ErrorAction SilentlyContinue
    if ($code) { $cli = $code.Source }
}

if (-not $cli) {
    Write-Host "Saved $dest"
    Write-Host "The code command is not on PATH. In VS Code, run 'Extensions: Install from VSIX...' and select that file."
    exit 1
}

Write-Host "Running $cli --install-extension $dest"
& $cli --install-extension $dest
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Remove-Item -LiteralPath $dest
Write-Host "Snovalang is installed. Reload the window if the editor was already open."
Write-Host "Diagnostics, completion, and navigation come from mois-lsp."
