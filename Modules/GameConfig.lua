-- Shared tuning values for the generated horror experience.
local Config = {
	StartingCharge = 100,
	MaximumCharge = 100,
	BatteryPickupCharge = 45,
	FlashlightDrainPerSecond = 0.25,
	-- A focused beam with a little near fill stays readable from the hand to
	-- the far end of the house without widening the beam excessively.
	FlashlightRange = 110,
	FlashlightBrightness = 20,
	FlashlightAngle = 46,
	FlashlightNearFillRange = 16,
	FlashlightNearFillBrightness = 1.25,
	-- Toolbox models can override this with a ToolGrip CFrame attribute after
	-- inspecting the asset's actual handle axis in Studio.
	FlashlightGrip = CFrame.new(0, -0.15, -0.55),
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
	FlashlightSourceAssetName = "Flashlight",
	FlashlightAssetId = 122987425799103,
}

return table.freeze(Config)
