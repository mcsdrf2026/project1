-- Server-authoritative interactions and flashlight inventory.
-- Rojo mapping: Modules -> ReplicatedStorage/Modules; this Script -> ServerScriptService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("GameConfig"))
local HouseBuilder = require(Modules:WaitForChild("HouseBuilder"))
local OutdoorDecor = require(Modules:WaitForChild("OutdoorDecor"))

local remoteFolder = ReplicatedStorage:FindFirstChild(Config.RemoteFolderName) or Instance.new("Folder")
remoteFolder.Name = Config.RemoteFolderName
remoteFolder.Parent = ReplicatedStorage
local remote = remoteFolder:FindFirstChild(Config.RemoteName) or Instance.new("RemoteEvent")
remote.Name = Config.RemoteName
remote.Parent = remoteFolder

local states = {}
local promptHooks = setmetatable({}, { __mode = "k" })
local coolDowns = setmetatable({}, { __mode = "k" })
local targetLocks = setmetatable({}, { __mode = "k" })
local closedCFrames = setmetatable({}, { __mode = "k" })
local toolHooks = setmetatable({}, { __mode = "k" })
local AIM_INTERVAL = 0.1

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
		player:SetAttribute("FlashlightCharge", math.floor(state.charge + 0.5))
		player:SetAttribute("BatteriesFound", state.batteries)
		player:SetAttribute("HasFlashlight", state.hasFlashlight)
		remote:FireClient(player, {
			kind = "State",
			charge = math.floor(state.charge + 0.5),
			batteries = state.batteries,
			hasFlashlight = state.hasFlashlight,
			flashlightOn = state.flashlightOn,
		})
	end
end

local function livingCharacter(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not character.Parent or not humanoid or humanoid.Health <= 0 then return nil end
	return character, humanoid
end

local function rootPosition(player)
	local character = livingCharacter(player)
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
		prompt.HoldDuration = (object == "Фонарик" or object == "Батарейка") and 0 or 0.35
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
			-- WeldConstraints from this Toolbox asset can still point outside the
			-- cloned flashlight (including back to its anchored world pickup).
			-- Never carry source joints into a character Tool; rebuild only the
			-- internal welds below after each part has been cloned.
			or descendant:IsA("WeldConstraint")
			or descendant:IsA("Constraint")
			or descendant:IsA("ClickDetector")
			or descendant:IsA("DragDetector")
			or descendant:IsA("RemoteEvent")
			or descendant:IsA("RemoteFunction")
			or descendant:IsA("BindableEvent")
			or descendant:IsA("BindableFunction")
			or descendant:IsA("ParticleEmitter")
			or descendant:IsA("Trail")
			or descendant:IsA("Beam") then
			descendant:Destroy()
		end
	end
end

local function getFlashlightTemplate()
	local sharedAssets = ReplicatedStorage:FindFirstChild("SharedAssets")
	local function supported(candidate)
		return candidate:IsA("Model") or candidate:IsA("BasePart") or candidate:IsA("Tool")
	end
	local function findIn(container)
		if not container then return nil end
		for _, name in { Config.FlashlightAssetName, Config.FlashlightSourceAssetName } do
			local candidate = container:FindFirstChild(name)
			if candidate and supported(candidate) then return candidate end
		end
		for _, candidate in container:GetDescendants() do
			if supported(candidate) then
				local ok, sourceAssetId = pcall(function() return candidate.SourceAssetId end)
				if ok and sourceAssetId == Config.FlashlightAssetId then return candidate end
			end
		end
		return nil
	end
	local template = findIn(sharedAssets)
	if template then return template end
	local templates = ServerStorage:FindFirstChild("AssetTemplates")
	template = findIn(templates)
	if template then return template end
	-- Studio currently stores the Toolbox import at Workspace/Flashlight. Move
	-- this raw asset out of the playable map before cloning/sanitizing it.
	template = findIn(workspace)
	if template and template.Parent == workspace and template.Name == Config.FlashlightSourceAssetName then
		local folder = templates or Instance.new("Folder")
		folder.Name = "AssetTemplates"
		folder.Parent = ServerStorage
		template.Parent = folder
		return template
	end
	return template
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
	if clone:IsA("Tool") then
		local wrapper = Instance.new("Model")
		wrapper.Name = Config.FlashlightAssetName
		local assetGrip = clone.Grip
		if assetGrip ~= CFrame.identity then wrapper:SetAttribute("ToolGrip", assetGrip) end
		for _, child in clone:GetChildren() do child.Parent = wrapper end
		clone:Destroy()
		clone = wrapper
	elseif clone:IsA("BasePart") then
		local wrapper = Instance.new("Model")
		clone.Parent = wrapper
		wrapper.PrimaryPart = clone
		clone = wrapper
	elseif not clone:IsA("Model") then
		clone:Destroy()
		return createFallbackFlashlight()
	end
	clone.Name = Config.FlashlightAssetName
	removeUntrustedBehavior(clone)
	if not clone.PrimaryPart then
		-- Prefer a named handle/body over an arbitrary accessory or lens part.
		for _, preferredName in { "Handle", "FlashlightBody", "Body", "Main" } do
			local candidate = clone:FindFirstChild(preferredName, true)
			if candidate and candidate:IsA("BasePart") then
				clone.PrimaryPart = candidate
				break
			end
		end
	end
	if not clone.PrimaryPart then
		local largestPart, largestVolume = nil, -1
		for _, candidate in clone:GetDescendants() do
			if candidate:IsA("BasePart") then
				local volume = candidate.Size.X * candidate.Size.Y * candidate.Size.Z
				if volume > largestVolume then largestPart, largestVolume = candidate, volume end
			end
		end
		clone.PrimaryPart = largestPart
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
	local sourcePrimary = sourceModel:IsA("BasePart") and sourceModel
		or sourceModel.PrimaryPart
		or sourceModel:FindFirstChild("Handle", true)
		or sourceModel:FindFirstChild("FlashlightBody", true)
		or sourceModel:FindFirstChild("Body", true)
		or sourceModel:FindFirstChildWhichIsA("BasePart", true)
	-- Toolbox viewmodels often contain an off-axis `Holder` used only by their
	-- camera script. Anchor the Tool to the actual flashlight body instead.
	local gripAnchor = sourcePrimary
	local muzzleCFrame
	if sourcePrimary then
		-- An asset can provide a correctly oriented lens attachment. Preserve its
		-- local transform before the source model is converted into a Tool.
		local sourceMuzzle = sourceModel:FindFirstChild("BeamOrigin", true)
			or sourceModel:FindFirstChild("Muzzle", true)
			or sourceModel:FindFirstChild("LightAttachment", true)
			or sourceModel:FindFirstChild("LensAttachment", true)
		if sourceMuzzle and sourceMuzzle:IsA("Attachment") then
			muzzleCFrame = sourcePrimary.CFrame:ToObjectSpace(sourceMuzzle.WorldCFrame)
		else
			local configuredOffset = sourceModel:GetAttribute("BeamOriginOffset")
			local configuredDirection = sourceModel:GetAttribute("BeamDirectionLocal")
			if typeof(configuredOffset) == "Vector3" then
				local direction = typeof(configuredDirection) == "Vector3" and configuredDirection or Vector3.new(0, 0, -1)
				if direction.Magnitude < 0.01 then direction = Vector3.new(0, 0, -1) end
				direction = direction.Unit
				local up = math.abs(direction:Dot(Vector3.yAxis)) > 0.98 and Vector3.xAxis or Vector3.yAxis
				muzzleCFrame = CFrame.lookAt(configuredOffset, configuredOffset + direction, up)
			else
				-- Many one-piece Toolbox flashlights have no attachments. Find a
				-- named lens if present; otherwise use the negative end of the long axis.
				local lensPart
				for _, name in { "Lens", "FrontLens", "FlashlightLens", "Bulb" } do
					local candidate = sourceModel:FindFirstChild(name, true)
					if candidate and candidate:IsA("BasePart") then lensPart = candidate; break end
				end
				if lensPart then
					local lensEdge = lensPart.CFrame * CFrame.new(0, 0, -math.max(lensPart.Size.Z / 2, 0.025))
					muzzleCFrame = sourcePrimary.CFrame:ToObjectSpace(lensEdge)
				else
					local size = sourcePrimary.Size
					local axis, halfLength
					if size.X >= size.Y and size.X >= size.Z then
						axis, halfLength = Vector3.new(-1, 0, 0), size.X / 2
					elseif size.Y >= size.X and size.Y >= size.Z then
						axis, halfLength = Vector3.new(0, -1, 0), size.Y / 2
					else
						axis, halfLength = Vector3.new(0, 0, -1), size.Z / 2
					end
					local origin = axis * math.max(halfLength, 0.25)
					local up = math.abs(axis:Dot(Vector3.yAxis)) > 0.98 and Vector3.xAxis or Vector3.yAxis
					muzzleCFrame = CFrame.lookAt(origin, origin + axis, up)
				end
			end
		end
	end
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
		-- Every BasePart is copied once and welded below, including nested source parts.
		for _, descendant in clone:GetDescendants() do
			if descendant:IsA("BasePart") or descendant:IsA("Attachment") then
				descendant:Destroy()
			end
		end
		clone.Anchored = false
		clone.CanCollide = false
		clone.CanTouch = false
		clone.CanQuery = false
		clone.Massless = true
		clone.CFrame = CFrame.new()
		if original == gripAnchor and not handle then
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
			entry.clone.CFrame = gripAnchor.CFrame:ToObjectSpace(entry.original.CFrame)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = entry.clone
			weld.Parent = handle
		end
	end
	local customGrip = sourceModel:GetAttribute("ToolGrip")
	if typeof(customGrip) ~= "CFrame" and sourcePrimary then customGrip = sourcePrimary:GetAttribute("ToolGrip") end
	tool.Grip = typeof(customGrip) == "CFrame" and customGrip
		or (gripAnchor ~= sourcePrimary and CFrame.identity or Config.FlashlightGrip)
	local emitter = Instance.new("Attachment")
	emitter.Name = "BeamOrigin"
	emitter.CFrame = muzzleCFrame or CFrame.new(0, 0, -math.max(handle.Size.Z / 2, 0.3))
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
	if Config.FlashlightNearFillBrightness > 0 then
		local nearFill = Instance.new("PointLight")
		nearFill.Name = "FlashlightNearFill"
		nearFill.Range = Config.FlashlightNearFillRange
		nearFill.Brightness = Config.FlashlightNearFillBrightness
		nearFill.Color = beam.Color
		nearFill.Shadows = false
		nearFill.Enabled = false
		nearFill.Parent = emitter
	end
	return tool
end

local function findPlayerTool(player)
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	local equipped = character and character:FindFirstChild(Config.FlashlightToolName)
	if equipped and equipped:IsA("Tool") then return equipped end
	local stored = backpack and backpack:FindFirstChild(Config.FlashlightToolName)
	if stored and stored:IsA("Tool") then return stored end
	return nil
end

local function setToolEnabled(tool, enabled)
	if not tool then return end
	for _, lightName in { "FlashlightBeam", "FlashlightNearFill" } do
		local light = tool:FindFirstChild(lightName, true)
		if light and light:IsA("Light") then light.Enabled = enabled end
	end
end

local function setFlashlightEnabled(player, enabled)
	setToolEnabled(findPlayerTool(player), enabled)
end

local function aimTool(tool, direction)
	local emitter = tool and tool:FindFirstChild("BeamOrigin", true)
	local handle = emitter and emitter.Parent
	if not emitter or not emitter:IsA("Attachment") or not handle or not handle:IsA("BasePart") then return end
	-- Keep the light at the physical lens; camera aim controls only its direction.
	local origin = handle.CFrame:PointToWorldSpace(emitter.Position)
	local up = math.abs(direction:Dot(Vector3.yAxis)) > 0.98 and Vector3.zAxis or Vector3.yAxis
	emitter.CFrame = handle.CFrame:ToObjectSpace(CFrame.lookAt(origin, origin + direction, up))
end

local function hookFlashlightTool(player, tool)
	if toolHooks[tool] then return end
	toolHooks[tool] = true
	tool.Unequipped:Connect(function()
		setToolEnabled(tool, false)
		local state = states[player]
		if state and state.tool == tool then
			state.flashlightOn = false
			sendState(player)
		end
	end)
end

local function ensurePlayerTool(player, sourceModel)
	local state = states[player]
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not state or not backpack then return nil end
	local tool = findPlayerTool(player)
	if not tool then
		local source = sourceModel or resolveFlashlightModel()
		tool = buildFlashlightTool(source)
		if not sourceModel then source:Destroy() end
		if not tool then return nil end
		tool.Parent = backpack
	end
	state.tool = tool
	hookFlashlightTool(player, tool)
	return tool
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
	-- Doors and drawers are shared world state. Prevent two players from
	-- starting overlapping tweens that toggle the same object twice.
	if kind == "Drawer" or kind == "Door" then
		if targetLocks[target] then return end
		local token = {}
		targetLocks[target] = token
		task.delay(0.55, function()
			if targetLocks[target] == token then targetLocks[target] = nil end
		end)
	end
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
		local character, humanoid = livingCharacter(player)
		if not state or state.hasFlashlight or not character or not target.Parent then return end
		local tool = ensurePlayerTool(player, target)
		if not tool then return end
		state.hasFlashlight = true
		state.flashlightOn = false
		setToolEnabled(tool, false)
		humanoid:EquipTool(tool)
		-- The shared pickup remains so every player can collect their own flashlight.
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

local function onCharacterAdded(player, character)
	local state = states[player]
	if not state then return end
	state.flashlightOn = false
	state.aimDirection = nil
	setToolEnabled(state.tool, false)
	state.tool = nil
	sendState(player)
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		local backpack = player:WaitForChild("Backpack", 10)
		if not humanoid or not humanoid:IsA("Humanoid") or not backpack
			or player.Character ~= character or states[player] ~= state then return end
		humanoid.Died:Connect(function()
			if player.Character ~= character or states[player] ~= state then return end
			state.flashlightOn = false
			setToolEnabled(state.tool, false)
			sendState(player)
		end)
		-- Ownership/charge live in state; create a freshly hooked Tool after each death.
		-- StarterGear copies carry no event connections and can otherwise become stale.
		local starterGear = player:FindFirstChild("StarterGear")
		if starterGear then
			for _, item in starterGear:GetChildren() do
				if item:IsA("Tool") and item.Name == Config.FlashlightToolName then item:Destroy() end
			end
		end
		if state.hasFlashlight and humanoid.Health > 0 then
			for _, container in {character, backpack} do
				for _, item in container:GetChildren() do
					if item:IsA("Tool") and item.Name == Config.FlashlightToolName then item:Destroy() end
				end
			end
			local tool = ensurePlayerTool(player)
			if tool then humanoid:EquipTool(tool) end
		end
		sendState(player)
	end)
end

local function addPlayer(player)
	states[player] = { charge = Config.StartingCharge, batteries = 0, hasFlashlight = false, flashlightOn = false,
		lastToggle = -math.huge, lastSync = 0, lastAim = -math.huge, lastReady = -math.huge }
	player:SetAttribute("FlashlightCharge", Config.StartingCharge)
	player:SetAttribute("BatteriesFound", 0)
	player:SetAttribute("HasFlashlight", false)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		local state = states[player]
		if not state then return end
		state.flashlightOn = false
		setToolEnabled(state.tool, false)
		sendState(player)
	end)
	if player.Character then onCharacterAdded(player, player.Character) end
end

Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do addPlayer(player) end
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	coolDowns[player] = nil
end)

remote.OnServerEvent:Connect(function(player, action, direction)
	local state = states[player]
	if not state then return end
	local now = os.clock()
	if action == "ClientReady" then
		if now - state.lastReady < 0.5 then return end
		state.lastReady = now
		sendState(player)
		return
	end
	if not state.hasFlashlight then return end
	local character, humanoid = livingCharacter(player)
	if not character then return end
	if action == "AimFlashlight" then
		if now - state.lastAim < AIM_INTERVAL or typeof(direction) ~= "Vector3" then return end
		state.lastAim = now
		if direction.X ~= direction.X or direction.Y ~= direction.Y or direction.Z ~= direction.Z
			or math.abs(direction.X) == math.huge or math.abs(direction.Y) == math.huge
			or math.abs(direction.Z) == math.huge then return end
		local magnitude = direction.Magnitude
		if magnitude < 0.5 or magnitude > 1.5 then return end
		local tool = findPlayerTool(player)
		if not tool or tool.Parent ~= character then return end
		state.aimDirection = direction.Unit
		aimTool(tool, state.aimDirection)
		return
	end
	if action ~= "ToggleFlashlight" then return end
	if now - state.lastToggle < Config.ToggleCooldown then return end
	state.lastToggle = now
	local tool = ensurePlayerTool(player)
	if not tool then return end
	if tool.Parent ~= character then humanoid:EquipTool(tool) end
	if tool.Parent ~= character then return end
	if state.flashlightOn then
		state.flashlightOn = false
	elseif state.charge > 0 then
		state.flashlightOn = true
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local aim = state.aimDirection or (root and root.CFrame.LookVector) or Vector3.new(0, 0, -1)
	aimTool(tool, aim)
	setFlashlightEnabled(player, state.flashlightOn)
	sendState(player)
end)

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for player, state in pairs(states) do
		if state.flashlightOn then
			local character = livingCharacter(player)
			local tool = findPlayerTool(player)
			if not character or not tool or tool.Parent ~= character then
				state.flashlightOn = false
				setToolEnabled(state.tool, false)
				sendState(player)
				continue
			end
			state.charge = math.max(0, state.charge - Config.FlashlightDrainPerSecond * dt)
			if state.charge <= 0 then
				state.flashlightOn = false
				setToolEnabled(tool, false)
				state.lastSync = now
				sendState(player)
			elseif now - state.lastSync >= 0.25 then
				state.lastSync = now
				sendState(player)
			end
		end
	end
end)

atmosphere()
local house = HouseBuilder.Build(workspace)
local decorReport = OutdoorDecor.Build(house)
print(string.format(
	"Outdoor decor prepared: %d lamps, %d pine trees, %d garland runs, %d animated bulbs",
	decorReport.lamps,
	decorReport.trees,
	decorReport.garland,
	decorReport.bulbs
))
createFlashlightPickup(house)
for _, instance in workspace:GetDescendants() do registerTarget(instance) end
workspace.DescendantAdded:Connect(registerTarget)
