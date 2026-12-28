# Transfer raw bytes so PowerShell never re-encodes LSP frames.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$bin = Join-Path $HOME '.local\bin'
$server = (Get-Command mois-lsp -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (!$server) {
    $server = Join-Path $bin 'mois-lsp.exe'
    if (![IO.File]::Exists($server)) { $server = Join-Path $bin 'mois-lsp.cmd' }
}
if (![IO.File]::Exists($server)) {
    if (!(Get-Command docker.exe -CommandType Application -ErrorAction SilentlyContinue)) {
        throw 'Install Docker Desktop in Linux mode or configure a native mois-lsp executable.'
    }
    $platform = switch ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()) {
        'X64' { 'linux-x86_64' }
        'Arm64' { 'linux-aarch64' }
        default { throw 'Unsupported architecture. Configure a compatible server.' }
    }
    [IO.Directory]::CreateDirectory($bin) | Out-Null
    $work = Join-Path $bin ('.install-' + [guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($work) | Out-Null
    try {
        $installer = Join-Path $work 'install.ps1'
        $url = 'https://raw.githubusercontent.com/moi-language/moi-lsp/0e722961d2c9de81887fde514425d8966eef7b01/install.ps1'
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $installer -TimeoutSec 90
        if ((Get-FileHash -LiteralPath $installer).Hash -ne 'ae39ef524811ff7c770fe164f3670a681655f4857b7e9bca11b4a11af66a1273') {
            throw 'Unexpected LSP installer SHA-256'
        }
        $archive = Join-Path $work 'server.tar.gz'
        $sha = if ($platform -eq 'linux-x86_64') { '13d7a5c975e928de6973dcd786a2f62a9ec9a220e0f451c12f5105f72465fe27' }
               else { '52e7cfe3d0a9359dcf0d490d2cc3acac0284d6e91bd273a06c7b08f62f891f5c' }
        Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/moi-language/moi-lsp/releases/download/v1.2.0-beta.2/mois-lsp-$platform.tar.gz" -OutFile $archive -TimeoutSec 120
        if ((Get-FileHash -LiteralPath $archive).Hash -ne $sha) { throw 'Unexpected LSP archive SHA-256' }
        & tar.exe -xzf $archive -C $work mois-lsp
        if ($LASTEXITCODE) { throw 'Invalid LSP archive' }
        & $installer -Prefix $work -Platform $platform -Binary (Join-Path $work 'mois-lsp') -Version '' |
            ForEach-Object { [Console]::Error.WriteLine($_) }
        try { [IO.File]::Move((Join-Path $work 'bin\mois-lsp.cmd'), $server) }
        catch { if (![IO.File]::Exists($server)) { throw } }
    } finally {
        Remove-Item -LiteralPath $work -Force -Recurse
    }
}
if ($env:MOIS_INSTALL_ONLY -eq '1') { exit 0 }
$start = New-Object Diagnostics.ProcessStartInfo
$start.UseShellExecute = $false
$start.CreateNoWindow = $true
$quoted = foreach ($arg in $args) {
    if ($arg -match '["\r\n]') { throw 'Unsupported server argument' }
    '"' + ($arg -replace '(\\+)$', '$1$1') + '"'
}
if ($server -match '\.(cmd|bat)$') {
    if ($server -match '[%"]' -or ($args -match '[%!]')) { throw 'Unsafe batch argument' }
    $start.FileName = Join-Path $env:SystemRoot 'System32\cmd.exe'
    $start.Arguments = '/d /v:off /s /c ""' + $server + '" ' + ($quoted -join ' ') + '"'
} else {
    $start.FileName = $server
    $start.Arguments = $quoted -join ' '
}
$start.RedirectStandardInput = $true
$start.RedirectStandardOutput = $true
$start.RedirectStandardError = $true
$child = [Diagnostics.Process]::Start($start)
$outputTask = $child.StandardOutput.BaseStream.CopyToAsync([Console]::OpenStandardOutput())
$errorTask = $child.StandardError.BaseStream.CopyToAsync([Console]::OpenStandardError())
$inputTask = [Console]::OpenStandardInput().CopyToAsync($child.StandardInput.BaseStream)
while (!$child.WaitForExit(100)) {
    if ($inputTask.IsCompleted) {
        $child.StandardInput.Close()
        break
    }
}
$child.WaitForExit()
$outputTask.Wait()
$errorTask.Wait()
exit $child.ExitCode
