<#
  Build this Kazumi fork and install it for the current user.

  - Builds the Windows release (unless -SkipBuild).
  - Copies it to %LOCALAPPDATA%\Programs\Kazumi (closing a running copy first).
  - Creates Start Menu and Desktop shortcuts named "Kazumi".

  User data (history, settings, rules) lives in %APPDATA%\com.example\kazumi
  and is not touched.

  Usage (from the repo root):
    powershell -ExecutionPolicy Bypass -File scripts\install-local.ps1
    powershell -ExecutionPolicy Bypass -File scripts\install-local.ps1 -SkipBuild
#>
param(
  [switch]$SkipBuild,
  [string]$FlutterBin = 'C:\src\flutter\bin'
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$release = Join-Path $repo 'build\windows\x64\runner\Release'
$target = Join-Path $env:LOCALAPPDATA 'Programs\Kazumi'

Push-Location $repo
try {
  if (-not $SkipBuild) {
    if (Test-Path $FlutterBin) { $env:Path = "$FlutterBin;$env:Path" }
    Write-Host 'Building Windows release...'
    flutter build windows --release
    if ($LASTEXITCODE -ne 0) { throw 'flutter build failed' }
  }
  if (-not (Test-Path (Join-Path $release 'kazumi.exe'))) {
    throw "No build found at $release"
  }

  # A running copy locks its files.
  Get-Process kazumi -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -like "$target*" } |
    Stop-Process -Force
  Start-Sleep -Milliseconds 500

  New-Item -ItemType Directory -Force $target | Out-Null
  robocopy $release $target /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "Copy failed (robocopy $LASTEXITCODE)" }

  $exe = Join-Path $target 'kazumi.exe'
  $shell = New-Object -ComObject WScript.Shell
  $places = @(
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Kazumi.lnk'),
    (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Kazumi.lnk')
  )
  foreach ($lnk in $places) {
    $s = $shell.CreateShortcut($lnk)
    $s.TargetPath = $exe
    $s.WorkingDirectory = $target
    $s.IconLocation = "$exe,0"
    $s.Description = 'Kazumi (custom build)'
    $s.Save()
  }
  Write-Host "Installed to $target"
  Write-Host 'Shortcuts: Start Menu + Desktop (Kazumi)'
} finally {
  Pop-Location
}
