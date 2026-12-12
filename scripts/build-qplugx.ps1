[CmdletBinding()]
param(
  [string]$InputFile,
  [string]$OutputDirectory
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($InputFile)) {
  $InputFile = Join-Path $PSScriptRoot "..\qsys\ATEM_Production_Studio_4K_Control_Suite.qplug"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
  $OutputDirectory = Join-Path $PSScriptRoot "..\release"
}

$inputPath = (Resolve-Path -LiteralPath $InputFile).Path
$pluginSource = Get-Content -LiteralPath $inputPath -Raw
$versionMatch = [regex]::Match($pluginSource, 'Version\s*=\s*"([^"]+)"')
if (-not $versionMatch.Success) {
  throw "PluginInfo.Version was not found in $inputPath"
}

$version = $versionMatch.Groups[1].Value
$toolRoot = Join-Path $env:LOCALAPPDATA "QSysPluginTools\PluginEncryptionTool"
$toolDirectory = Join-Path $toolRoot "release"
$toolPath = Join-Path $toolDirectory "plugin_tool_release.exe"
$toolRepository = "https://github.com/qsys-plugins/PluginEncryptionTool.git"

if (-not (Test-Path -LiteralPath $toolPath)) {
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "Git is required to download the official Q-SYS Plugin Encryption Tool."
  }

  New-Item -ItemType Directory -Force -Path (Split-Path $toolRoot) | Out-Null
  git clone --depth 1 $toolRepository $toolRoot
  if ($LASTEXITCODE -ne 0) {
    throw "Could not download the Q-SYS Plugin Encryption Tool."
  }
} elseif (Test-Path -LiteralPath (Join-Path $toolRoot ".git")) {
  git -C $toolRoot pull --ff-only
  if ($LASTEXITCODE -ne 0) {
    throw "Could not update the Q-SYS Plugin Encryption Tool."
  }
}

New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$outputPath = Join-Path (Resolve-Path -LiteralPath $OutputDirectory).Path "ATEM_Production_Studio_4K_Control_Suite_$version.qplugx"

Push-Location $toolDirectory
try {
  & $toolPath encrypt $inputPath $outputPath
  if ($LASTEXITCODE -ne 0) {
    throw "Q-SYS Plugin Encryption Tool failed with exit code $LASTEXITCODE."
  }
} finally {
  Pop-Location
}

$hash = Get-FileHash -Algorithm SHA256 -LiteralPath $outputPath
$checksumPath = Join-Path (Split-Path $outputPath) "SHA256SUMS.txt"
Set-Content -LiteralPath $checksumPath -Encoding ASCII -Value "$($hash.Hash)  $([System.IO.Path]::GetFileName($outputPath))"

Write-Output "Created: $outputPath"
Write-Output "SHA256: $($hash.Hash)"
Write-Output "Checksum: $checksumPath"
