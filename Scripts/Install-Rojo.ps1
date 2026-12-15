$ErrorActionPreference = 'Stop'

$version = '7.7.1'
$archiveSha256 = 'D4DFA3493A1613A43FC87312D6DAC660D7C8BF38E6A99AA5DCD0D26154BA0B82'
$pluginSha256 = '50A8D83DB87DEAB4D65FD6100EB74396DE232355B1AE89C641035D02C49DB6F4'
$projectRoot = Split-Path -Parent $PSScriptRoot
$toolsRoot = Join-Path $projectRoot '.tools'
$releaseRoot = Join-Path $toolsRoot "rojo-$version-windows-x86_64"
$archivePath = Join-Path $releaseRoot "rojo-$version-windows-x86_64.zip"
$extractRoot = Join-Path $releaseRoot 'extracted'
$rojoPath = Join-Path $releaseRoot 'rojo.exe'
$pluginPath = Join-Path $projectRoot 'Tools\Rojo.rbxm'

if ($env:PROCESSOR_ARCHITECTURE -notin @('AMD64', 'ARM64')) {
	throw "This installer supports 64-bit Windows only. Detected: $env:PROCESSOR_ARCHITECTURE"
}
if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') {
	throw 'This pinned Rojo package is Windows x64. On ARM64 Windows, install Rojo through the official guide at https://rojo.space/docs/v7/getting-started/installation/.'
}

New-Item -ItemType Directory -Path $releaseRoot -Force | Out-Null
if (-not (Test-Path -LiteralPath $rojoPath -PathType Leaf)) {
	if (-not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
		$archiveUrl = "https://github.com/rojo-rbx/rojo/releases/download/v$version/rojo-$version-windows-x86_64.zip"
		Invoke-WebRequest -Uri $archiveUrl -OutFile $archivePath
	}
	$actualArchiveHash = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash
	if ($actualArchiveHash -ne $archiveSha256) {
		throw "Rojo archive digest does not match the official v$version release. Expected $archiveSha256; received $actualArchiveHash."
	}
	New-Item -ItemType Directory -Path $extractRoot -Force | Out-Null
	Expand-Archive -LiteralPath $archivePath -DestinationPath $extractRoot -Force
	$rojoAsset = Get-ChildItem -LiteralPath $extractRoot -Filter 'rojo.exe' -File -Recurse | Select-Object -First 1
	if (-not $rojoAsset) { throw 'The verified Rojo archive did not contain rojo.exe.' }
	Copy-Item -LiteralPath $rojoAsset.FullName -Destination $rojoPath
}

if (-not (Test-Path -LiteralPath $pluginPath -PathType Leaf)) {
	throw "The Rojo Studio plugin is missing from the project: $pluginPath"
}
$actualPluginHash = (Get-FileHash -LiteralPath $pluginPath -Algorithm SHA256).Hash
if ($actualPluginHash -ne $pluginSha256) {
	throw "Rojo plugin digest mismatch. Expected $pluginSha256; received $actualPluginHash."
}

$pluginFolder = Join-Path $env:LOCALAPPDATA 'Roblox\Plugins'
New-Item -ItemType Directory -Path $pluginFolder -Force | Out-Null
$installedPlugin = Join-Path $pluginFolder 'Rojo.rbxm'
Copy-Item -LiteralPath $pluginPath -Destination $installedPlugin -Force

$reportedVersion = (& $rojoPath --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $reportedVersion -ne "Rojo $version") {
	throw "Rojo version check failed. Expected 'Rojo $version'; received '$reportedVersion'."
}
Write-Output $reportedVersion
Write-Output "Installed at $rojoPath"
Write-Output "Installed the verified Studio plugin at $installedPlugin"
Write-Output 'Restart Roblox Studio before connecting to a Rojo server.'
