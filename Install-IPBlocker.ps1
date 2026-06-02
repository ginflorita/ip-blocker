#requires -version 5.1

$ErrorActionPreference = 'Stop'

$AppName = 'Ginflorita IP Blocker'
$Publisher = 'ginflorita'
$Version = '1.0.0'
$InstallDir = Join-Path $env:ProgramFiles $AppName
$StartMenuDir = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Ginflorita IP Blocker'
$DesktopShortcut = Join-Path $env:PUBLIC 'Desktop\Ginflorita IP Blocker.lnk'
$UninstallKey = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\GinfloritaIPBlocker'

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Start-ElevatedInstaller {
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $process = Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -Verb RunAs -Wait -PassThru
    exit $process.ExitCode
}

function New-Shortcut {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$TargetPath,
        [string]$Arguments = '',
        [string]$WorkingDirectory = '',
        [string]$IconLocation = ''
    )

    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($Path)
    $shortcut.TargetPath = $TargetPath
    $shortcut.Arguments = $Arguments
    if ($WorkingDirectory) {
        $shortcut.WorkingDirectory = $WorkingDirectory
    }
    if ($IconLocation) {
        $shortcut.IconLocation = $IconLocation
    }
    $shortcut.Save()
}

if (-not (Test-IsAdministrator)) {
    Start-ElevatedInstaller
}

$SourceDir = Split-Path -Parent $PSCommandPath
$RequiredFiles = @(
    'IPBlocker.ps1',
    'IP Blocker App - Powershell.bat',
    'Uninstall-IPBlocker.ps1'
)

foreach ($file in $RequiredFiles) {
    $sourcePath = Join-Path $SourceDir $file
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        throw "Missing installer file: $file"
    }
}

New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
New-Item -ItemType Directory -Path $StartMenuDir -Force | Out-Null

foreach ($file in $RequiredFiles) {
    Copy-Item -LiteralPath (Join-Path $SourceDir $file) -Destination (Join-Path $InstallDir $file) -Force
}

$LauncherPath = Join-Path $InstallDir 'IP Blocker App - Powershell.bat'
$UninstallerPath = Join-Path $InstallDir 'Uninstall-IPBlocker.ps1'
$IconLocation = "$env:SystemRoot\System32\FirewallControlPanel.dll,0"

New-Shortcut `
    -Path (Join-Path $StartMenuDir 'Ginflorita IP Blocker.lnk') `
    -TargetPath $LauncherPath `
    -WorkingDirectory $InstallDir `
    -IconLocation $IconLocation

New-Shortcut `
    -Path $DesktopShortcut `
    -TargetPath $LauncherPath `
    -WorkingDirectory $InstallDir `
    -IconLocation $IconLocation

New-Shortcut `
    -Path (Join-Path $StartMenuDir 'Uninstall Ginflorita IP Blocker.lnk') `
    -TargetPath 'powershell.exe' `
    -Arguments "-NoProfile -ExecutionPolicy Bypass -File `"$UninstallerPath`"" `
    -WorkingDirectory $InstallDir `
    -IconLocation "$env:SystemRoot\System32\shell32.dll,31"

New-Item -Path $UninstallKey -Force | Out-Null
Set-ItemProperty -Path $UninstallKey -Name DisplayName -Value $AppName
Set-ItemProperty -Path $UninstallKey -Name DisplayVersion -Value $Version
Set-ItemProperty -Path $UninstallKey -Name Publisher -Value $Publisher
Set-ItemProperty -Path $UninstallKey -Name InstallLocation -Value $InstallDir
Set-ItemProperty -Path $UninstallKey -Name DisplayIcon -Value $LauncherPath
Set-ItemProperty -Path $UninstallKey -Name NoModify -Value 1 -Type DWord
Set-ItemProperty -Path $UninstallKey -Name NoRepair -Value 1 -Type DWord
Set-ItemProperty -Path $UninstallKey -Name UninstallString -Value "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$UninstallerPath`""

Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.MessageBox]::Show(
    "$AppName has been installed successfully.",
    $AppName,
    [System.Windows.Forms.MessageBoxButtons]::OK,
    [System.Windows.Forms.MessageBoxIcon]::Information
) | Out-Null
