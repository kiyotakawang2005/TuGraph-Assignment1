$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
Start-Transcript -Path (Join-Path $taskRoot 'logs\wsl-install.txt') -Append
try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw '必须管理员运行' }
    $msi = 'D:\Download\Installers\WSL\wsl.3.0.3.0.x64.msi'
    $sig = Get-AuthenticodeSignature -LiteralPath $msi
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Microsoft Corporation') { throw '微软安装包签名无效' }
    $release = Invoke-RestMethod 'https://api.github.com/repos/microsoft/WSL/releases/tags/3.0.3'
    $asset = $release.assets | Where-Object name -eq 'wsl.3.0.3.0.x64.msi'
    if ($asset.digest -ne ('sha256:' + (Get-FileHash $msi -Algorithm SHA256).Hash.ToLower())) { throw '校验和不匹配' }
    $feature = Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart
    $feature | Format-List
    $process = Start-Process msiexec.exe -ArgumentList '/i', $msi, '/qn', '/norestart', '/L*v', (Join-Path $taskRoot 'logs\wsl-msi.txt') -Wait -PassThru -WindowStyle Hidden
    "MSI exit code: $($process.ExitCode)"
    if ($process.ExitCode -notin 0,3010) { throw 'WSL MSI 安装失败' }
    'No Ubuntu distribution installed. Reboot may be required.'
} finally { Stop-Transcript }
