$ErrorActionPreference = 'Stop'

# Keep the existing authored Roblox scene and update only embedded Luau sources.
# Rebuilding a blank DataModel here would discard the saved workspace geometry.
$syncScript = Join-Path $PSScriptRoot 'SyncPlaceSources.ps1'
if (-not (Test-Path -LiteralPath $syncScript -PathType Leaf)) {
	throw "Place source synchronizer was not found: $syncScript"
}

& $syncScript
