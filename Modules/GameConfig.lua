-- Shared tuning values for the generated horror experience.
local Config = {
	StartingCharge = 100,
	MaximumCharge = 100,
	BatteryPickupCharge = 45,
	FlashlightDrainPerSecond = 0.25,
	FlashlightRange = 76,
	FlashlightBrightness = 7,
	FlashlightAngle = 48,
	FlashlightAimInterval = 0.1,
	PromptDistance = 10,
	InteractionCooldown = 0.45,
	ToggleCooldown = 0.18,
	HouseFolderName = "House",
	RemoteFolderName = "HorrorRemotes",
	RemoteName = "HorrorState",
	FlashlightToolName = "HandFlashlight",
	FlashlightPickupName = "FlashlightPickup",
	FlashlightAssetName = "FlashlightVisual",
}

return table.freeze(Config)
