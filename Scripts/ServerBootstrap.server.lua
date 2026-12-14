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
	local hinge = CFrame.new(panel.Size.X / 2, 0, 0)
	local goal = isOpen
		and (closed * hinge * CFrame.Angles(0, math.rad(78), 0) * hinge:Inverse())
		or closed
	panel.CanCollide = not isOpen
	TweenService:Create(panel, TweenInfo.new(0.42, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = goal }):Play()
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
	end
end

local function registerTarget(instance)
	local target = instance:IsA("Model") and instance or instance:FindFirstAncestorOfClass("Model")
	if not target or not target:GetAttribute("HorrorKind") then return end
	local kind = target:GetAttribute("HorrorKind")
	if kind ~= "Battery" and kind ~= "Drawer" and kind ~= "Door" then return end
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
	if kind == "Door" then closedCFrames[adornee] = adornee.CFrame end
	local prompt = addPrompt(target, adornee, kind == "Battery" and "Подобрать" or "Открыть", kind == "Battery" and "Батарейка" or (kind == "Drawer" and "Тумбочка" or "Дверь"))
	if not promptHooks[prompt] then
		promptHooks[prompt] = true
		prompt.Triggered:Connect(function(player) onPrompt(player, prompt, target, kind) end)
	end
end

local function addPlayer(player)
	states[player] = { charge = Config.StartingCharge, batteries = 0, flashlightOn = false, lastToggle = 0, lastSync = 0, lastAttributeSync = 0 }
	player:SetAttribute("FlashlightCharge", Config.StartingCharge)
	player:SetAttribute("BatteriesFound", 0)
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
	if not state then return end
	local now = os.clock()
	if now - state.lastToggle < Config.ToggleCooldown then return end
	state.lastToggle = now
	if state.flashlightOn then
		state.flashlightOn = false
	elseif state.charge > 0 then
		state.flashlightOn = true
	end
	sendState(player)
end)

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for player, state in pairs(states) do
		if state.flashlightOn then
			state.charge = math.max(0, state.charge - Config.FlashlightDrainPerSecond * dt)
			if state.charge <= 0 then state.flashlightOn = false end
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
HouseBuilder.Build(workspace)
for _, instance in workspace:GetDescendants() do registerTarget(instance) end
workspace.DescendantAdded:Connect(registerTarget)
