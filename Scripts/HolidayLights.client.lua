-- Gentle per-client color cycling for the vetted holiday-light model.
-- The decoration model is geometry only; no Toolbox scripts are trusted or run.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "HolidayBulb"
local bulbs = {}
local updateAccumulator = 0

local function track(instance)
	if instance:IsA("BasePart") then
		bulbs[instance] = true
	end
end

local function untrack(instance)
	bulbs[instance] = nil
end

for _, bulb in ipairs(CollectionService:GetTagged(TAG)) do
	track(bulb)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(track)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(untrack)

RunService.RenderStepped:Connect(function(dt)
	updateAccumulator += dt
	if updateAccumulator < 0.08 then
		return
	end
	updateAccumulator %= 0.08

	local time = os.clock() / 8
	for bulb in pairs(bulbs) do
		if not bulb.Parent then
			bulbs[bulb] = nil
			continue
		end

		local phase = bulb:GetAttribute("HolidayPhase")
		if typeof(phase) ~= "number" then
			phase = 0
		end
		-- A slow, offset rainbow sweep gives visible motion without harsh blinking.
		local color = Color3.fromHSV((time + phase) % 1, 0.72, 0.9)
		bulb.Color = color
		for _, child in ipairs(bulb:GetChildren()) do
			if child:IsA("PointLight") and child.Name == "HolidayBulbGlow" then
				child.Color = color
			end
		end
	end
end)
