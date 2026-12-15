$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$rojoPath = Join-Path $projectRoot '.tools\rojo-7.7.1-windows-x86_64\rojo.exe'
$projectFile = Join-Path $projectRoot 'default.project.json'
if (-not (Test-Path -LiteralPath $rojoPath -PathType Leaf)) {
	& (Join-Path $PSScriptRoot 'Install-Rojo.ps1')
}
if (-not (Test-Path -LiteralPath $rojoPath -PathType Leaf)) {
	throw 'Rojo is not installed. Run Scripts\Install-Rojo.ps1 and retry.'
}

Write-Output 'Starting local Rojo sync server. Keep this window open while Studio is connected.'
Write-Output 'In Studio, open the Plugins tab, select Rojo, and connect to this server.'
Push-Location $projectRoot
try {
	& $rojoPath serve $projectFile --address 127.0.0.1
	if ($LASTEXITCODE -ne 0) { throw "Rojo serve exited with code $LASTEXITCODE." }
} finally {
	Pop-Location
}
