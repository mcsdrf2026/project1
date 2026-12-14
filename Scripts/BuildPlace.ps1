$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$outputPath = Join-Path $projectRoot 'Game\Roblox_Horror_Game.rbxlx'
$doc = New-Object System.Xml.XmlDocument
$root = $doc.CreateElement('roblox')
$root.SetAttribute('version', '4')
$doc.AppendChild($root) | Out-Null

$meta = $doc.CreateElement('Meta')
$meta.SetAttribute('name', 'ExplicitAutoJoints')
$meta.InnerText = 'true'
$root.AppendChild($meta) | Out-Null

$script:referentIndex = 0
function New-PlaceItem([string]$className, [string]$instanceName, [string]$sourcePath = $null) {
	$item = $doc.CreateElement('Item')
	$item.SetAttribute('class', $className)
	$script:referentIndex += 1
	$item.SetAttribute('referent', ('RBX{0:D6}' -f $script:referentIndex))
	$properties = $doc.CreateElement('Properties')
	$name = $doc.CreateElement('string')
	$name.SetAttribute('name', 'Name')
	$name.InnerText = $instanceName
	$properties.AppendChild($name) | Out-Null

	if ($sourcePath) {
		$disabled = $doc.CreateElement('bool')
		$disabled.SetAttribute('name', 'Disabled')
		$disabled.InnerText = 'false'
		$properties.AppendChild($disabled) | Out-Null
		$source = $doc.CreateElement('ProtectedString')
		$source.SetAttribute('name', 'Source')
		$sourceText = [System.IO.File]::ReadAllText($sourcePath)
		if ($sourceText.Contains(']]>')) { throw "Cannot encode CDATA in $sourcePath" }
		$source.AppendChild($doc.CreateCDataSection($sourceText)) | Out-Null
		$properties.AppendChild($source) | Out-Null
	}
	$item.AppendChild($properties) | Out-Null
	return $item
}

$replicated = New-PlaceItem 'ReplicatedStorage' 'ReplicatedStorage'
$moduleFolder = New-PlaceItem 'Folder' 'Modules'
foreach ($moduleName in @('GameConfig.lua', 'HouseBuilder.lua')) {
	$modulePath = Join-Path $projectRoot "Modules\$moduleName"
	$module = New-PlaceItem 'ModuleScript' ([System.IO.Path]::GetFileNameWithoutExtension($moduleName)) $modulePath
	$moduleFolder.AppendChild($module) | Out-Null
}
$replicated.AppendChild($moduleFolder) | Out-Null
$root.AppendChild($replicated) | Out-Null

$server = New-PlaceItem 'ServerScriptService' 'ServerScriptService'
$serverScript = New-PlaceItem 'Script' 'GameRuntime' (Join-Path $PSScriptRoot 'ServerBootstrap.server.lua')
$server.AppendChild($serverScript) | Out-Null
$root.AppendChild($server) | Out-Null

$starter = New-PlaceItem 'StarterPlayer' 'StarterPlayer'
$starterScripts = New-PlaceItem 'StarterPlayerScripts' 'StarterPlayerScripts'
$clientScript = New-PlaceItem 'LocalScript' 'PlayerController' (Join-Path $PSScriptRoot 'ClientController.client.lua')
$starterScripts.AppendChild($clientScript) | Out-Null
$starter.AppendChild($starterScripts) | Out-Null
$root.AppendChild($starter) | Out-Null
$root.AppendChild((New-PlaceItem 'Workspace' 'Workspace')) | Out-Null

$settings = New-Object System.Xml.XmlWriterSettings
$settings.Indent = $true
$settings.Encoding = New-Object System.Text.UTF8Encoding($false)
$writer = [System.Xml.XmlWriter]::Create($outputPath, $settings)
try { $doc.Save($writer) } finally { $writer.Dispose() }

$check = New-Object System.Xml.XmlDocument
$check.Load($outputPath)
if ($check.SelectNodes("//Item[@class='ModuleScript']").Count -ne 2) { throw 'Expected two shared ModuleScripts.' }
if ($check.SelectNodes("//Item[@class='Script' or @class='LocalScript']").Count -ne 2) { throw 'Expected server and client scripts.' }
Write-Output "Built $outputPath ($((Get-Item -LiteralPath $outputPath).Length) bytes). XML is well-formed."
