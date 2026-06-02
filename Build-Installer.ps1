#requires -version 5.1

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSCommandPath
$DistDir = Join-Path $RepoRoot 'dist'
$SedPath = Join-Path $DistDir 'Ginflorita-IP-Blocker-Setup.sed'
$SetupPath = Join-Path $DistDir 'Ginflorita-IP-Blocker-Setup.exe'

$RequiredFiles = @(
    'IPBlocker.ps1',
    'IP Blocker App - Powershell.bat',
    'Install-IPBlocker.ps1',
    'Uninstall-IPBlocker.ps1'
)

foreach ($file in $RequiredFiles) {
    $path = Join-Path $RepoRoot $file
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Missing required installer source file: $file"
    }
}

$iexpress = Get-Command iexpress.exe -ErrorAction SilentlyContinue
if (-not $iexpress) {
    throw 'iexpress.exe was not found. This installer build requires Windows IExpress.'
}

New-Item -ItemType Directory -Path $DistDir -Force | Out-Null

$sourceDir = if ($RepoRoot.EndsWith('\')) { $RepoRoot } else { "$RepoRoot\" }
$sed = @"
[Version]
Class=IEXPRESS
SEDVersion=3

[Options]
PackagePurpose=InstallApp
ShowInstallProgramWindow=0
HideExtractAnimation=1
UseLongFileName=1
InsideCompressed=0
CAB_FixedSize=0
CAB_ResvCodeSigning=0
RebootMode=N
InstallPrompt=
DisplayLicense=
FinishMessage=Ginflorita IP Blocker has been installed.
TargetName=$SetupPath
FriendlyName=Ginflorita IP Blocker Setup
AppLaunched=powershell.exe -NoProfile -ExecutionPolicy Bypass -File Install-IPBlocker.ps1
PostInstallCmd=<None>
AdminQuietInstCmd=
UserQuietInstCmd=
SourceFiles=SourceFiles

[Strings]
FILE0="IPBlocker.ps1"
FILE1="IP Blocker App - Powershell.bat"
FILE2="Install-IPBlocker.ps1"
FILE3="Uninstall-IPBlocker.ps1"

[SourceFiles]
SourceFiles0=$sourceDir

[SourceFiles0]
%FILE0%=
%FILE1%=
%FILE2%=
%FILE3%=
"@

Set-Content -LiteralPath $SedPath -Value $sed -Encoding ASCII
& $iexpress.Source /N /Q $SedPath

for ($attempt = 0; $attempt -lt 20 -and -not (Test-Path -LiteralPath $SetupPath); $attempt++) {
    Start-Sleep -Milliseconds 250
}

if (-not (Test-Path -LiteralPath $SetupPath)) {
    throw "Installer was not created: $SetupPath"
}

Get-Item -LiteralPath $SetupPath
