-- Shared tuning values for the generated horror experience.
local Config = {
	StartingCharge = 72,
	MaximumCharge = 100,
	BatteryPickupCharge = 34,
	FlashlightDrainPerSecond = 1.15,
	FlashlightRange = 46,
	FlashlightBrightness = 1.8,
	FlashlightAngle = 48,
	PromptDistance = 10,
	InteractionCooldown = 0.45,
	ToggleCooldown = 0.18,
	HouseFolderName = "House",
	RemoteFolderName = "HorrorRemotes",
	RemoteName = "HorrorState",
}

return table.freeze(Config)
