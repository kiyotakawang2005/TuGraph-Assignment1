$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
Start-Transcript -Path (Join-Path $taskRoot 'logs\docker-install.txt') -Append
try {
    $installer = 'D:\Download\Installers\Docker\Docker Desktop Installer.exe'
    $sig = Get-AuthenticodeSignature -LiteralPath $installer
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Docker Inc') { throw 'Docker 官方签名无效' }
    $p = Start-Process -FilePath $installer -ArgumentList 'install','--quiet','--accept-license','--backend=wsl-2','--no-windows-containers','--installation-dir=D:\Development\Docker\App','--wsl-default-data-root=D:\Development\Docker\Data' -WindowStyle Hidden -Wait -PassThru
    "Docker installer exit code: $($p.ExitCode)"
    if ($p.ExitCode -notin 0,3010) { throw 'Docker 安装失败' }
    Get-Item 'D:\Development\Docker\App\Docker Desktop.exe'
} finally { Stop-Transcript }
