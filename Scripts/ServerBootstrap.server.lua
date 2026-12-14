-- Server-authoritative interactions and flashlight inventory.
-- Rojo mapping: Modules -> ReplicatedStorage/Modules; this Script -> ServerScriptService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("GameConfig"))
local HouseBuilder = require(Modules:WaitForChild("HouseBuilder"))

local remoteFolder = ReplicatedStorage:FindFirstChild(Config.RemoteFolderName) or Instance.new("Folder")
remoteFolder.Name = Config.RemoteFolderName
remoteFolder.Parent = ReplicatedStorage
local remote = remoteFolder:FindFirstChild(Config.RemoteName) or Instance.new("RemoteEvent")
remote.Name = Config.RemoteName
remote.Parent = remoteFolder

local states = {}
local promptHooks = setmetatable({}, { __mode = "k" })
local coolDowns = setmetatable({}, { __mode = "k" })
local closedCFrames = setmetatable({}, { __mode = "k" })

local function atmosphere()
	Lighting.ClockTime = 1.2
	Lighting.Brightness = 1.1
	Lighting.ExposureCompensation = -0.28
	Lighting.Ambient = Color3.fromRGB(31, 36, 41)
	Lighting.OutdoorAmbient = Color3.fromRGB(47, 55, 60)
	Lighting.ColorShift_Top = Color3.fromRGB(154, 176, 190)
	Lighting.FogColor = Color3.fromRGB(73, 83, 88)
	Lighting.FogStart = 25
	Lighting.FogEnd = 190
	Lighting.GlobalShadows = true
	local air = Lighting:FindFirstChild("HouseHaze") or Instance.new("Atmosphere")
	air.Name = "HouseHaze"
	air.Density = 0.29
	air.Offset = -0.15
	air.Color = Color3.fromRGB(141, 158, 168)
	air.Decay = Color3.fromRGB(49, 59, 65)
	air.Glare = 0
	air.Haze = 1.4
	air.Parent = Lighting
	local grading = Lighting:FindFirstChild("HouseColorGrade") or Instance.new("ColorCorrectionEffect")
	grading.Name = "HouseColorGrade"
	grading.Brightness = -0.035
	grading.Contrast = 0.16
	grading.Saturation = -0.34
	grading.TintColor = Color3.fromRGB(191, 211, 218)
	grading.Parent = Lighting
	local bloom = Lighting:FindFirstChild("DustBloom") or Instance.new("BloomEffect")
	bloom.Name = "DustBloom"
	bloom.Intensity = 0.12
	bloom.Size = 18
	bloom.Threshold = 1.2
	bloom.Parent = Lighting
end

local function sendState(player)
	local state = states[player]
	if state and player.Parent == Players then
		remote:FireClient(player, {
			kind = "State",
			charge = math.floor(state.charge + 0.5),
			batteries = state.batteries,
			hasFlashlight = state.hasFlashlight,
			flashlightOn = state.flashlightOn,
		})
	end
end

local function rootPosition(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

local function getInteractionTarget(prompt)
	local parent = prompt.Parent
	if not parent then return nil end
	local model = parent:FindFirstAncestorOfClass("Model")
	if model and model:GetAttribute("HorrorKind") then return model end
	return parent
end

local function closeEnough(player, prompt)
	local pos = rootPosition(player)
	if not pos then return false end
	local parent = prompt.Parent
	local targetPos
	if parent and parent:IsA("Attachment") then
		targetPos = parent.WorldPosition
	elseif parent and parent:IsA("BasePart") then
		targetPos = parent.Position
	else
		local model = getInteractionTarget(prompt)
		targetPos = model and model:GetPivot().Position
	end
	return targetPos ~= nil and (pos - targetPos).Magnitude <= Config.PromptDistance + 2
end

local function addPrompt(target, adornee, action, object)
	local prompt = adornee:FindFirstChild("HorrorPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "HorrorPrompt"
		prompt.HoldDuration = 0.35
		prompt.MaxActivationDistance = Config.PromptDistance
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.Style = Enum.ProximityPromptStyle.Default
		prompt.Parent = adornee
	end
	prompt.ActionText = action
	prompt.ObjectText = object
	return prompt
end

local function createHiddenBattery(position, parent)
	local model = Instance.new("Model")
	model.Name = "Battery"
	model:SetAttribute("HorrorKind", "Battery")
	model.Parent = parent
	local cell = Instance.new("Part")
	cell.Name = "Cell"
	cell.Size = Vector3.new(0.55, 1.15, 0.55)
	cell.CFrame = CFrame.new(position + Vector3.new(0, 0.65, 0)) * CFrame.Angles(0, 0, math.rad(12))
	cell.Anchored = true
	cell.Material = Enum.Material.Metal
	cell.Color = Color3.fromRGB(112, 83, 47)
	cell.Parent = model
	model.PrimaryPart = cell
	local tip = Instance.new("Part")
	tip.Name = "Terminal"
	tip.Size = Vector3.new(0.25, 0.14, 0.25)
	tip.CFrame = cell.CFrame * CFrame.new(0, 0.64, 0)
	tip.Anchored = true
	tip.Material = Enum.Material.Metal
	tip.Color = Color3.fromRGB(157, 147, 125)
	tip.Parent = model
	local glow = Instance.new("PointLight")
	glow.Range = 5
	glow.Brightness = 0.25
	glow.Color = Color3.fromRGB(177, 193, 176)
	glow.Parent = cell
	return model
end

local function removeUntrustedBehavior(instance)
	for _, descendant in instance:GetDescendants() do
		if descendant:IsA("LuaSourceContainer")
			or descendant:IsA("Sound")
			or descendant:IsA("Light")
			or descendant:IsA("ProximityPrompt")
			or descendant:IsA("JointInstance")
			or descendant:IsA("Constraint") then
			descendant:Destroy()
		end
	end
end

local function getFlashlightTemplate()
	local sharedAssets = ReplicatedStorage:FindFirstChild("SharedAssets")
	local template = sharedAssets and sharedAssets:FindFirstChild(Config.FlashlightAssetName)
	if template and (template:IsA("Model") or template:IsA("BasePart")) then
		return template
	end
	return nil
end

local function createFallbackFlashlight()
	local model = Instance.new("Model")
	model.Name = Config.FlashlightAssetName
	local body = Instance.new("Part")
	body.Name = "FlashlightBody"
	body.Size = Vector3.new(0.28, 0.28, 1.25)
	body.Material = Enum.Material.Metal
	body.Color = Color3.fromRGB(33, 38, 41)
	body.Parent = model
	model.PrimaryPart = body
	local lens = Instance.new("Part")
	lens.Name = "Lens"
	lens.Size = Vector3.new(0.31, 0.31, 0.08)
	lens.CFrame = body.CFrame * CFrame.new(0, 0, -0.64)
	lens.Material = Enum.Material.Glass
	lens.Color = Color3.fromRGB(165, 186, 184)
	lens.Parent = model
	local grip = Instance.new("Part")
	grip.Name = "RubberGrip"
	grip.Size = Vector3.new(0.2, 0.34, 0.48)
	grip.CFrame = body.CFrame * CFrame.new(0, -0.03, 0.26)
	grip.Material = Enum.Material.Rubber
	grip.Color = Color3.fromRGB(22, 26, 28)
	grip.Parent = model
	return model
end

local function resolveFlashlightModel()
	local template = getFlashlightTemplate()
	if not template then
		return createFallbackFlashlight()
	end
	local clone = template:Clone()
	if clone:IsA("BasePart") then
		local wrapper = Instance.new("Model")
		clone.Parent = wrapper
		wrapper.PrimaryPart = clone
		clone = wrapper
	end
	clone.Name = Config.FlashlightAssetName
	removeUntrustedBehavior(clone)
	if not clone.PrimaryPart then
		clone.PrimaryPart = clone:FindFirstChildWhichIsA("BasePart", true)
	end
	if not clone.PrimaryPart then
		clone:Destroy()
		return createFallbackFlashlight()
	end
	return clone
end

local function buildFlashlightTool(sourceModel)
	local tool = Instance.new("Tool")
	tool.Name = Config.FlashlightToolName
	tool.ToolTip = "Старый ручной фонарь"
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	local sourcePrimary = sourceModel.PrimaryPart or sourceModel:FindFirstChildWhichIsA("BasePart", true)
	local sourceParts = {}
	for _, descendant in sourceModel:GetDescendants() do
		if descendant:IsA("BasePart") then table.insert(sourceParts, descendant) end
	end
	if sourceModel:IsA("BasePart") then table.insert(sourceParts, 1, sourceModel) end
	if not sourcePrimary or #sourceParts == 0 then tool:Destroy(); return nil end
	local handle
	local clones = {}
	for _, original in sourceParts do
		local clone = original:Clone()
		removeUntrustedBehavior(clone)
		clone.Anchored = false
		clone.CanCollide = false
		clone.CanTouch = false
		clone.CanQuery = false
		clone.Massless = true
		clone.CFrame = CFrame.new()
		if original == sourcePrimary and not handle then
			clone.Name = "Handle"
			handle = clone
		end
		clone.Parent = tool
		table.insert(clones, { original = original, clone = clone })
	end
	if not handle then tool:Destroy(); return nil end
	handle.CFrame = CFrame.new()
	for _, entry in clones do
		if entry.clone ~= handle then
			entry.clone.CFrame = sourcePrimary.CFrame:ToObjectSpace(entry.original.CFrame)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = entry.clone
			weld.Parent = handle
		end
	end
	tool.Grip = CFrame.new(0, -0.15, -0.55) * CFrame.Angles(math.rad(90), 0, 0)
	local emitter = Instance.new("Attachment")
	emitter.Name = "BeamOrigin"
	emitter.CFrame = CFrame.new(0, 0, -math.max(handle.Size.Z / 2, 0.3))
	emitter.Parent = handle
	local beam = Instance.new("SpotLight")
	beam.Name = "FlashlightBeam"
	beam.Face = Enum.NormalId.Front
	beam.Range = Config.FlashlightRange
	beam.Brightness = Config.FlashlightBrightness
	beam.Angle = Config.FlashlightAngle
	beam.Color = Color3.fromRGB(218, 229, 226)
	beam.Shadows = true
	beam.Enabled = false
	beam.Parent = emitter
	return tool
end

local function findPlayerTool(player)
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, container in ipairs({character, backpack}) do
		local tool = container and container:FindFirstChild(Config.FlashlightToolName)
		if tool and tool:IsA("Tool") then return tool end
	end
	return nil
end

local function setFlashlightEnabled(player, enabled)
	local tool = findPlayerTool(player)
	local beam = tool and tool:FindFirstChild("FlashlightBeam", true)
	if beam and beam:IsA("SpotLight") then beam.Enabled = enabled end
end

local function createFlashlightPickup(house)
	local interactive = house:FindFirstChild("InteractiveObjects")
	if not interactive then return end
	local model = resolveFlashlightModel()
	model.Name = Config.FlashlightPickupName
	model:SetAttribute("HorrorKind", "FlashlightPickup")
	if not model.PrimaryPart then model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart", true) end
	local _, size = model:GetBoundingBox()
	model:PivotTo(CFrame.new(6, 0.45 + size.Y / 2, -46))
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
		end
	end
	model.Parent = interactive
	return model
end

local function animateDrawer(model)
	local front = model:FindFirstChild("DrawerFront")
	if not front then return end
	local handle = model:FindFirstChild("DrawerHandle")
	local closed = closedCFrames[front] or front.CFrame
	closedCFrames[front] = closed
	local isOpen = not model:GetAttribute("IsOpen")
	model:SetAttribute("IsOpen", isOpen)
	local delta = isOpen and Vector3.new(0, 0, -1.05) or Vector3.zero
	local target = closed + delta
	TweenService:Create(front, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = target }):Play()
	if handle then
		local handleClosed = closedCFrames[handle] or handle.CFrame
		closedCFrames[handle] = handleClosed
		TweenService:Create(handle, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = handleClosed + delta }):Play()
	end
	local prompt = front:FindFirstChild("HorrorPrompt")
	if prompt then prompt.ActionText = isOpen and "Закрыть" or "Открыть" end
	if isOpen and model:GetAttribute("HasBattery") then
		model:SetAttribute("HasBattery", false)
		local house = workspace:FindFirstChild(Config.HouseFolderName)
		local parent = house and house:FindFirstChild("InteractiveObjects") or workspace
		task.delay(0.22, function()
			if model.Parent and front.Parent then createHiddenBattery(front.Position + Vector3.new(0, -2.35, 1.6), parent) end
		end)
	end
end

local function animateDoor(model)
	local panel = model:FindFirstChild("DoorPanel")
	if not panel or not panel:IsA("BasePart") then return end
	local closed = closedCFrames[panel] or panel.CFrame
	closedCFrames[panel] = closed
	local isOpen = not model:GetAttribute("IsOpen")
	model:SetAttribute("IsOpen", isOpen)
	local hinge = closed * CFrame.new(panel.Size.X / 2, 0, 0)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local partClosed = closedCFrames[part] or part.CFrame
			closedCFrames[part] = partClosed
			local goal = partClosed
			if isOpen then goal = hinge * CFrame.Angles(0, math.rad(78), 0) * hinge:ToObjectSpace(partClosed) end
			if part == panel then part.CanCollide = not isOpen end
			TweenService:Create(part, TweenInfo.new(0.42, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = goal }):Play()
		end
	end
	local prompt = panel:FindFirstChild("HorrorPrompt")
	if prompt then prompt.ActionText = isOpen and "Закрыть" or "Открыть" end
end

local function onPrompt(player, prompt, target, kind)
	if not closeEnough(player, prompt) then return end
	local now = os.clock()
	if now - (coolDowns[player] or 0) < Config.InteractionCooldown then return end
	coolDowns[player] = now
	if kind == "Battery" then
		local state = states[player]
		if not state or not target.Parent then return end
		if target:GetAttribute("Claimed") then return end
		target:SetAttribute("Claimed", true)
		state.charge = math.min(Config.MaximumCharge, state.charge + Config.BatteryPickupCharge)
		state.batteries += 1
		sendState(player)
		target:Destroy()
	elseif kind == "Drawer" then
		animateDrawer(target)
	elseif kind == "Door" then
		animateDoor(target)
	elseif kind == "FlashlightPickup" then
		local state = states[player]
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not state or state.hasFlashlight or not backpack or target:GetAttribute("Claimed") then return end
		target:SetAttribute("Claimed", true)
		local tool = buildFlashlightTool(target)
		if not tool then target:SetAttribute("Claimed", false); return end
		state.hasFlashlight = true
		player:SetAttribute("HasFlashlight", true)
		local starterGear = player:FindFirstChild("StarterGear")
		if starterGear then tool:Clone().Parent = starterGear end
		tool.Unequipped:Connect(function()
			local currentState = states[player]
			if currentState then
				currentState.flashlightOn = false
				setFlashlightEnabled(player, false)
				sendState(player)
			end
		end)
		tool.Parent = backpack
		target:Destroy()
		task.defer(function()
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and tool.Parent == backpack then humanoid:EquipTool(tool) end
		end)
		sendState(player)
	end
end

local function registerTarget(instance)
	local target = instance:IsA("Model") and instance or instance:FindFirstAncestorOfClass("Model")
	if not target or not target:GetAttribute("HorrorKind") then return end
	local kind = target:GetAttribute("HorrorKind")
	if kind ~= "Battery" and kind ~= "Drawer" and kind ~= "Door" and kind ~= "FlashlightPickup" then return end
	local adornee
	if kind == "Drawer" then
		adornee = target:FindFirstChild("DrawerFront")
	elseif kind == "Door" then
		adornee = target:FindFirstChild("DoorPanel")
	else
		adornee = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart")
	end
	if not adornee or not adornee:IsA("BasePart") then return end
	if kind == "Drawer" then closedCFrames[adornee] = adornee.CFrame end
	if kind == "Door" then
		for _, part in target:GetDescendants() do
			if part:IsA("BasePart") and not closedCFrames[part] then closedCFrames[part] = part.CFrame end
		end
	end
	local action = (kind == "Battery" or kind == "FlashlightPickup") and "Подобрать" or "Открыть"
	local object = kind == "Battery" and "Батарейка" or (kind == "Drawer" and "Тумбочка" or (kind == "Door" and "Дверь" or "Фонарик"))
	local prompt = addPrompt(target, adornee, action, object)
	if not promptHooks[prompt] then
		promptHooks[prompt] = true
		prompt.Triggered:Connect(function(player) onPrompt(player, prompt, target, kind) end)
	end
end

local function addPlayer(player)
	states[player] = { charge = Config.StartingCharge, batteries = 0, hasFlashlight = false, flashlightOn = false, lastToggle = 0, lastSync = 0, lastAttributeSync = 0 }
	player:SetAttribute("FlashlightCharge", Config.StartingCharge)
	player:SetAttribute("BatteriesFound", 0)
	player:SetAttribute("HasFlashlight", false)
	player.CharacterAdded:Connect(function(character)
		task.delay(0.4, function()
			local state = states[player]
			local backpack = player:FindFirstChildOfClass("Backpack")
			local tool = backpack and backpack:FindFirstChild(Config.FlashlightToolName)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if state and state.hasFlashlight and tool and humanoid then humanoid:EquipTool(tool) end
		end)
	end)
	task.delay(1, function() sendState(player) end)
end

Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do addPlayer(player) end
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	coolDowns[player] = nil
end)

remote.OnServerEvent:Connect(function(player, action)
	if action ~= "ToggleFlashlight" then return end
	local state = states[player]
	if not state or not state.hasFlashlight then return end
	local now = os.clock()
	if now - state.lastToggle < Config.ToggleCooldown then return end
	state.lastToggle = now
	if state.flashlightOn then
		state.flashlightOn = false
	elseif state.charge > 0 then
		state.flashlightOn = true
	end
	setFlashlightEnabled(player, state.flashlightOn)
	sendState(player)
end)

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for player, state in pairs(states) do
		if state.flashlightOn then
			state.charge = math.max(0, state.charge - Config.FlashlightDrainPerSecond * dt)
			if state.charge <= 0 then
				state.flashlightOn = false
				setFlashlightEnabled(player, false)
			end
			if now - state.lastAttributeSync >= 1 then
				state.lastAttributeSync = now
				player:SetAttribute("FlashlightCharge", math.floor(state.charge + 0.5))
			end
			if now - state.lastSync >= 0.25 then
				state.lastSync = now
				sendState(player)
			end
		end
	end
end)

atmosphere()
local house = HouseBuilder.Build(workspace)
createFlashlightPickup(house)
for _, instance in workspace:GetDescendants() do registerTarget(instance) end
workspace.DescendantAdded:Connect(registerTarget)
