$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$placePath = Join-Path $projectRoot 'Game\Roblox_Horror_Game.rbxlx'
if (-not (Test-Path -LiteralPath $placePath -PathType Leaf)) {
	throw "The existing Roblox place was not found: $placePath"
}

$doc = New-Object System.Xml.XmlDocument
$doc.PreserveWhitespace = $true
$doc.Load($placePath)

function Get-ItemName([System.Xml.XmlElement]$item) {
	$nameNode = $item.SelectSingleNode('./Properties/string[@name="Name"]')
	if ($nameNode) { return $nameNode.InnerText }
	return $null
}

function Find-ChildItem([System.Xml.XmlElement]$parent, [string]$className, [string]$name) {
	foreach ($child in $parent.SelectNodes('./Item')) {
		if ($child.GetAttribute('class') -eq $className -and (Get-ItemName $child) -eq $name) {
			return $child
		}
	}
	return $null
}

function New-PlaceItem([string]$className, [string]$name, [string]$sourcePath) {
	$item = $doc.CreateElement('Item')
	$item.SetAttribute('class', $className)
	$item.SetAttribute('referent', ('RBX' + [guid]::NewGuid().ToString('N').ToUpperInvariant()))
	$properties = $doc.CreateElement('Properties')
	$nameNode = $doc.CreateElement('string')
	$nameNode.SetAttribute('name', 'Name')
	$nameNode.InnerText = $name
	$properties.AppendChild($nameNode) | Out-Null
	$disabled = $doc.CreateElement('bool')
	$disabled.SetAttribute('name', 'Disabled')
	$disabled.InnerText = 'false'
	$properties.AppendChild($disabled) | Out-Null
	$sourceNode = $doc.CreateElement('ProtectedString')
	$sourceNode.SetAttribute('name', 'Source')
	$sourceText = [System.IO.File]::ReadAllText($sourcePath)
	if ($sourceText.Contains(']]>')) { throw "Cannot encode CDATA in $sourcePath" }
	$sourceNode.AppendChild($doc.CreateCDataSection($sourceText)) | Out-Null
	$properties.AppendChild($sourceNode) | Out-Null
	$item.AppendChild($properties) | Out-Null
	return $item
}

function Set-ItemSource([System.Xml.XmlElement]$item, [string]$sourcePath) {
	$properties = $item.SelectSingleNode('./Properties')
	if (-not $properties) {
		$properties = $doc.CreateElement('Properties')
		$item.AppendChild($properties) | Out-Null
	}
	$disabled = $properties.SelectSingleNode('./bool[@name="Disabled"]')
	if (-not $disabled) {
		$disabled = $doc.CreateElement('bool')
		$disabled.SetAttribute('name', 'Disabled')
		$properties.AppendChild($disabled) | Out-Null
	}
	$disabled.InnerText = 'false'
	$sourceNode = $properties.SelectSingleNode('./ProtectedString[@name="Source"]')
	if (-not $sourceNode) {
		$sourceNode = $doc.CreateElement('ProtectedString')
		$sourceNode.SetAttribute('name', 'Source')
		$properties.AppendChild($sourceNode) | Out-Null
	}
	$sourceText = [System.IO.File]::ReadAllText($sourcePath)
	if ($sourceText.Contains(']]>')) { throw "Cannot encode CDATA in $sourcePath" }
	$sourceNode.RemoveAll()
	$sourceNode.SetAttribute('name', 'Source')
	$sourceNode.AppendChild($doc.CreateCDataSection($sourceText)) | Out-Null
}

$root = $doc.DocumentElement
$replicatedStorage = $doc.SelectSingleNode('//Item[@class="ReplicatedStorage"]')
$serverScriptService = $doc.SelectSingleNode('//Item[@class="ServerScriptService"]')
$starterPlayer = $doc.SelectSingleNode('//Item[@class="StarterPlayer"]')
if (-not $replicatedStorage -or -not $serverScriptService -or -not $starterPlayer) {
	throw 'The existing place is missing a required Roblox service; no changes were written.'
}

$modules = Find-ChildItem $replicatedStorage 'Folder' 'Modules'
if (-not $modules) { throw 'ReplicatedStorage/Modules is missing; no changes were written.' }
$starterScripts = Find-ChildItem $starterPlayer 'StarterPlayerScripts' 'StarterPlayerScripts'
if (-not $starterScripts) { throw 'StarterPlayer/StarterPlayerScripts is missing; no changes were written.' }

$entries = @(
	@{ Parent = $modules; Class = 'ModuleScript'; Name = 'GameConfig'; Path = 'Modules\GameConfig.lua' },
	@{ Parent = $modules; Class = 'ModuleScript'; Name = 'HouseBuilder'; Path = 'Modules\HouseBuilder.lua' },
	@{ Parent = $modules; Class = 'ModuleScript'; Name = 'OutdoorDecor'; Path = 'Modules\OutdoorDecor.lua' },
	@{ Parent = $serverScriptService; Class = 'Script'; Name = 'GameRuntime'; Path = 'Scripts\ServerBootstrap.server.lua' },
	@{ Parent = $starterScripts; Class = 'LocalScript'; Name = 'PlayerController'; Path = 'Scripts\ClientController.client.lua' },
	@{ Parent = $starterScripts; Class = 'LocalScript'; Name = 'HolidayLights'; Path = 'Scripts\HolidayLights.client.lua' }
)

foreach ($entry in $entries) {
	$sourcePath = Join-Path $projectRoot $entry.Path
	if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
		throw "Required project source is missing: $sourcePath"
	}
	$item = Find-ChildItem $entry.Parent $entry.Class $entry.Name
	if (-not $item) {
		$item = New-PlaceItem $entry.Class $entry.Name $sourcePath
		$entry.Parent.AppendChild($item) | Out-Null
	} else {
		Set-ItemSource $item $sourcePath
	}
}

$tempPath = "$placePath.sync.tmp"
$settings = New-Object System.Xml.XmlWriterSettings
$settings.Encoding = New-Object System.Text.UTF8Encoding($false)
$settings.Indent = $false
$writer = [System.Xml.XmlWriter]::Create($tempPath, $settings)
try { $doc.Save($writer) } finally { $writer.Dispose() }

# Validate the temporary place and embedded scripts before replacing the existing file.
$check = New-Object System.Xml.XmlDocument
$check.PreserveWhitespace = $true
$check.Load($tempPath)
foreach ($entry in $entries) {
	$node = $check.SelectSingleNode('//Item[@class="' + $entry.Class + '"]/Properties/string[@name="Name" and text()="' + $entry.Name + '"]')
	if (-not $node) {
		Remove-Item -LiteralPath $tempPath -Force
		throw "The temporary place is missing $($entry.Class) '$($entry.Name)'; the existing place was preserved."
	}
}

Move-Item -LiteralPath $tempPath -Destination $placePath -Force
Write-Output "Synchronized $($entries.Count) Luau sources into the existing Roblox place while preserving its saved scene."
