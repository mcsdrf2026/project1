-- Optional Toolbox decorations for the generated house. All imported content is
-- cloned from audited ServerStorage templates and stripped of executable or
-- interactive behavior before it is placed in the map.
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local OutdoorDecor = {}

local GROUND_Y = -1.75
local LAMP_TEMPLATE_NAME = "VictorianLampPostTemplate"
local TREE_TEMPLATE_NAME = "PineTreeTemplate"
local GARLAND_TEMPLATE_NAME = "ChristmasLightsTemplate"

local LAMP_POSITIONS = {
	{-69, -54}, {69, -54},
	{-69, -2}, {69, -2},
	{-69, 50}, {69, 50},
	{-32, -104}, {32, -104},
	{-44, 88}, {44, 88},
	{-12, -72}, {12, -72},
	{-12, -98}, {12, -98},
}

local function getBounds(model)
	local ok, box, size = pcall(function()
		return model:GetBoundingBox()
	end)
	if not ok or not box or not size or size.X <= 0 or size.Y <= 0 or size.Z <= 0 then
		return nil
	end
	return box, size
end

local function hasGeometry(instance)
	if not instance then
		return false
	end
	if instance:IsA("BasePart") then
		return true
	end
	return instance:IsA("Model")
		and instance:FindFirstChildWhichIsA("BasePart", true) ~= nil
end

local function cloneAsModel(template, name)
	if not hasGeometry(template) then
		return nil
	end
	local clone = template:Clone()
	if clone:IsA("BasePart") then
		local wrapper = Instance.new("Model")
		clone.Parent = wrapper
		wrapper.PrimaryPart = clone
		clone = wrapper
	end
	clone.Name = name
	for _, item in ipairs(clone:GetDescendants()) do
		if item:IsA("LuaSourceContainer")
			or item:IsA("RemoteEvent")
			or item:IsA("RemoteFunction")
			or item:IsA("BindableEvent")
			or item:IsA("BindableFunction")
			or item:IsA("ProximityPrompt")
			or item:IsA("ClickDetector")
			or item:IsA("Sound")
			or item:IsA("Light")
			or item:IsA("JointInstance")
			or item:IsA("Constraint")
			or item:IsA("Humanoid")
			or item:IsA("AnimationController")
			or item:IsA("ParticleEmitter")
			or item:IsA("Trail")
			or item:IsA("Beam")
			or item:IsA("Fire")
			or item:IsA("Smoke")
			or item:IsA("Sparkles")
			or item:IsA("Highlight") then
			item:Destroy()
		end
	end
	if not getBounds(clone) then
		clone:Destroy()
		return nil
	end
	return clone
end

local function orientBoundsAt(model, center, yaw)
	local box = getBounds(model)
	if not box then
		return false
	end
	local pivot = model:GetPivot()
	local localBoxOffset = pivot:ToObjectSpace(box).Position
	local rotation = CFrame.Angles(0, yaw or 0, 0)
	local pivotPosition = center - rotation:VectorToWorldSpace(localBoxOffset)
	model:PivotTo(CFrame.new(pivotPosition) * rotation)
	return true
end

local function scaleModelHeight(model, targetHeight)
	local _, size = getBounds(model)
	if not size then
		return false
	end
	local ok = pcall(function()
		model:ScaleTo(model:GetScale() * (targetHeight / size.Y))
	end)
	if not ok then
		return false
	end
	return getBounds(model) ~= nil
end

-- The selected pine has a rotated PrimaryPart: its local X axis is its trunk.
-- Measure world extents so neither that pivot nor angled leaves redefine height.
local function getTreeWorldBounds(model)
	local minimum = Vector3.new(math.huge, math.huge, math.huge)
	local maximum = Vector3.new(-math.huge, -math.huge, -math.huge)
	local partCount = 0
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = item.CFrame:GetComponents()
			local half = item.Size * 0.5
			local extent = Vector3.new(
				math.abs(r00) * half.X + math.abs(r01) * half.Y + math.abs(r02) * half.Z,
				math.abs(r10) * half.X + math.abs(r11) * half.Y + math.abs(r12) * half.Z,
				math.abs(r20) * half.X + math.abs(r21) * half.Y + math.abs(r22) * half.Z
			)
			local position = Vector3.new(x, y, z)
			local partMinimum = position - extent
			local partMaximum = position + extent
			minimum = Vector3.new(
				math.min(minimum.X, partMinimum.X),
				math.min(minimum.Y, partMinimum.Y),
				math.min(minimum.Z, partMinimum.Z)
			)
			maximum = Vector3.new(
				math.max(maximum.X, partMaximum.X),
				math.max(maximum.Y, partMaximum.Y),
				math.max(maximum.Z, partMaximum.Z)
			)
			partCount += 1
		end
	end
	if partCount == 0 then
		return nil
	end
	local size = maximum - minimum
	if size.X <= 0 or size.Y <= 0 or size.Z <= 0 or size.Magnitude >= math.huge then
		return nil
	end
	return (minimum + maximum) * 0.5, size, minimum
end

local function trunkUpAlignment(model)
	local trunk = model.PrimaryPart
	if not trunk then
		return nil
	end
	local size = trunk.Size
	local axis
	if size.X >= size.Y and size.X >= size.Z then
		axis = trunk.CFrame.RightVector
	elseif size.Y >= size.Z then
		axis = trunk.CFrame.UpVector
	else
		axis = trunk.CFrame.LookVector
	end
	return math.abs(axis:Dot(Vector3.yAxis))
end

local function prepareTree(model, targetHeight, x, z, yaw)
	local _, originalSize = getTreeWorldBounds(model)
	if not originalSize then
		return false
	end
	local ok = pcall(function()
		model:ScaleTo(model:GetScale() * (targetHeight / originalSize.Y))
		local sourceCenter, size = getTreeWorldBounds(model)
		if not sourceCenter then
			error("Pine has no usable world bounds after scaling")
		end
		local center = Vector3.new(x, GROUND_Y + size.Y * 0.5, z)
		-- Apply a world-space delta; retain the template's intrinsic pivot rotation.
		model:PivotTo(CFrame.new(center) * CFrame.Angles(0, yaw, 0)
			* CFrame.new(-sourceCenter) * model:GetPivot())
		local placedCenter, _, minimum = getTreeWorldBounds(model)
		if not placedCenter then
			error("Pine has no usable world bounds after placement")
		end
		local correction = Vector3.new(x - placedCenter.X, GROUND_Y - minimum.Y, z - placedCenter.Z)
		model:PivotTo(CFrame.new(correction) * model:GetPivot())
	end)
	if not ok then
		return false
	end
	local _, finalSize, minimum = getTreeWorldBounds(model)
	local alignment = trunkUpAlignment(model)
	if not finalSize or not alignment or alignment < 0.99
		or math.abs(finalSize.Y - targetHeight) > 0.05
		or finalSize.Y < 17.95 or finalSize.Y > 24.05
		or math.abs(minimum.Y - GROUND_Y) > 0.05 then
		return false
	end
	model:SetAttribute("VerifiedWorldHeight", finalSize.Y)
	model:SetAttribute("VerifiedTrunkUpAlignment", alignment)
	model:SetAttribute("VerifiedGroundY", minimum.Y)
	return true
end

local function anchorModel(model, collide, castShadow)
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = collide
			item.CanTouch = false
			item.CanQuery = collide
			item.CastShadow = castShadow
		end
	end
	if model:IsA("BasePart") then
		model.Anchored = true
		model.CanCollide = collide
		model.CanTouch = false
		model.CanQuery = collide
		model.CastShadow = castShadow
	end
end

local function lampLightAnchor(model, index)
	local box, size = getBounds(model)
	if not box then
		return false
	end
	local anchor = Instance.new("Part")
	anchor.Name = "WarmPathLightAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(box.Position + Vector3.new(0, size.Y * 0.37, 0))
	anchor.Anchored = true
	anchor.Transparency = 1
	anchor.CastShadow = false
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Parent = model

	local point = Instance.new("PointLight")
	point.Name = "VictorianWarmGlow"
	point.Color = Color3.fromRGB(205, 187, 151)
	point.Brightness = 1.2
	point.Range = 21
	point.Shadows = index <= 2
	point.Parent = anchor

	local pool = Instance.new("SpotLight")
	pool.Name = "DownwardPathPool"
	pool.Color = Color3.fromRGB(213, 198, 164)
	pool.Brightness = 2
	pool.Range = 36
	pool.Angle = 88
	pool.Face = Enum.NormalId.Bottom
	pool.Shadows = index <= 4
	pool.Parent = anchor
	return true
end

local function replaceStreetLamps(house, template)
	if not hasGeometry(template) then
		warn("OutdoorDecor: Victorian street-lamp template is missing or has no geometry; keeping the existing lamp posts.")
		return 0
	end

	local staging = Instance.new("Folder")
	staging.Name = "__VictorianLampPostsStaging"
	local built = 0
	for index, position in ipairs(LAMP_POSITIONS) do
		local model = cloneAsModel(template, string.format("VictorianLampPost_%02d", index))
		if not model then
			staging:Destroy()
			warn("OutdoorDecor: could not clone the selected Victorian lamp template; retaining existing posts.")
			return 0
		end
		if not scaleModelHeight(model, 16) then
			model:Destroy()
			staging:Destroy()
			warn("OutdoorDecor: selected Victorian lamp could not be scaled; retaining existing posts.")
			return 0
		end
		local _, size = getBounds(model)
		local center = Vector3.new(position[1], GROUND_Y + size.Y / 2, position[2])
		if not orientBoundsAt(model, center, 0) then
			model:Destroy()
			staging:Destroy()
			return 0
		end
		anchorModel(model, true, true)
		model:SetAttribute("ToolboxAssetId", 10245359290)
		model:SetAttribute("ToolboxCreator", "KagiwaraKunn")
		model:SetAttribute("ToolboxAssetName", "Victorian Lamp Post")
		model.Parent = staging
		if not lampLightAnchor(model, index) then
			staging:Destroy()
			return 0
		end
		built += 1
	end

	local old = house:FindFirstChild("AgedPerimeterLampPosts")
	if old then
		old:Destroy()
	end
	local prior = house:FindFirstChild("VictorianPerimeterLampPosts")
	if prior then
		prior:Destroy()
	end
	staging.Name = "VictorianPerimeterLampPosts"
	staging.Parent = house
	return built
end

local function candidatePositions()
	local positions = {}
	local lampPoints = LAMP_POSITIONS
	local maxTreeCount = 64
	local function add(x, z)
		if math.abs(x) > 154 or z < -144 or z > 144 then
			return
		end
		-- Keep the house, porch, spawn, and the full approach to the front door clear.
		if math.abs(x) < 68 and z > -54 and z < 52 then
			return
		end
		if x * x + (z + 46) * (z + 46) < 48 * 48 then
			return
		end
		if math.abs(x) < 18 and z > -122 and z < -52 then
			return
		end
		for _, lamp in ipairs(lampPoints) do
			local dx, dz = x - lamp[1], z - lamp[2]
			if dx * dx + dz * dz < 25 * 25 then
				return
			end
		end
		for _, other in ipairs(positions) do
			local dx, dz = x - other[1], z - other[2]
			if dx * dx + dz * dz < 22 * 22 then
				return
			end
		end
		table.insert(positions, { x, z })
	end

	local rng = Random.new(183435411)
	for row = -5, 5 do
		local stagger = row % 2 == 0 and 0 or 12
		for column = -5, 5 do
			local x = column * 28 + stagger
			local z = row * 28
			add(x + rng:NextNumber(-2.5, 2.5), z + rng:NextNumber(-2.5, 2.5))
		end
	end

	-- Staggered rows read as a forest. Sample evenly across the platform so trees
	-- do not cluster around one side when the tree cap is reached.
	local selected = {}
	local count = math.min(maxTreeCount, #positions)
	for index = 1, count do
		local sourceIndex = count <= 1 and 1 or math.floor((index - 1) * (#positions - 1) / (count - 1)) + 1
		table.insert(selected, positions[sourceIndex])
	end
	return selected
end

local function replaceForest(house, template)
	if not hasGeometry(template) then
		warn("OutdoorDecor: selected pine-tree template is missing or has no geometry; keeping the existing forest.")
		return 0
	end

	local staging = Instance.new("Folder")
	staging.Name = "__SelectedPineForestStaging"
	local rng = Random.new(183435411)
	local built = 0
	for index, position in ipairs(candidatePositions()) do
		local tree = cloneAsModel(template, string.format("QuentyPine_%02d", index))
		local targetHeight = rng:NextNumber(18, 24)
		local yaw = rng:NextNumber(0, math.pi * 2)
		if not tree or not prepareTree(tree, targetHeight, position[1], position[2], yaw) then
			if tree then tree:Destroy() end
			staging:Destroy()
			warn("OutdoorDecor: selected pine failed its scale, grounding, or upright checks; retaining the existing forest.")
			return 0
		end
		-- The selected evergreens are deliberately pass-through, including the trunk.
		-- Only nearby rows cast shadows to keep the dense perimeter inexpensive.
		anchorModel(tree, false, index <= 32)
		tree:SetAttribute("ToolboxAssetId", 183435411)
		tree:SetAttribute("ToolboxCreator", "Quenty")
		tree:SetAttribute("ToolboxAssetName", "Pine Tree")
		tree.Parent = staging
		built += 1
	end

	if built < 48 then
		staging:Destroy()
		warn("OutdoorDecor: too few pine trees were prepared; retaining the existing forest.")
		return 0
	end
	local old = house:FindFirstChild("DenseSpookyForest")
	if old then
		old:Destroy()
	end
	local prior = house:FindFirstChild("SelectedPineForest")
	if prior then
		prior:Destroy()
	end
	staging.Name = "SelectedPineForest"
	staging.Parent = house
	return built
end

local MAX_GARLAND_SEGMENT_SPAN = 30
local MAX_GARLAND_GLOW_LIGHTS = 18

local GARLAND_RUNS = {
	-- Roofline, the entry canopy, and the four side windows.
	{ center = Vector3.new(0, 31.1, -41), length = 108, axis = "X" },
	{ center = Vector3.new(0, 31.1, 41), length = 108, axis = "X" },
	{ center = Vector3.new(-56, 31.1, 0), length = 74, axis = "Z" },
	{ center = Vector3.new(56, 31.1, 0), length = 74, axis = "Z" },
	{ center = Vector3.new(0, 13.15, -50), length = 19, axis = "X" },
	{ center = Vector3.new(-55.7, 8, -22), length = 10, axis = "Z" },
	{ center = Vector3.new(55.7, 8, 18), length = 10, axis = "Z" },
	{ center = Vector3.new(-55.7, 24, 21), length = 11, axis = "Z" },
	{ center = Vector3.new(55.7, 24, -21), length = 11, axis = "Z" },
	-- Kept high above the doors and walking line inside the house.
	{ center = Vector3.new(0, 14, 0), length = 72, axis = "Z" },
	{ center = Vector3.new(-30, 14, 1), length = 20, axis = "X" },
	{ center = Vector3.new(30, 14, 1), length = 20, axis = "X" },
	{ center = Vector3.new(0, 30, 0), length = 70, axis = "Z" },
	{ center = Vector3.new(0, 47, 0), length = 45, axis = "X" },
}

local function isGarlandBulb(item, modelSpan)
	local lowerName = string.lower(item.Name)
	if string.find(lowerName, "wire", 1, true)
		or string.find(lowerName, "cord", 1, true)
		or string.find(lowerName, "cable", 1, true)
		or string.find(lowerName, "strand", 1, true) then
		return false
	end
	local namedBulb = string.find(lowerName, "bulb", 1, true)
		or string.find(lowerName, "led", 1, true)
	local size = item.Size
	local widest = math.max(size.X, size.Y, size.Z)
	local compact = widest <= math.max(1.5, modelSpan * 0.22)
	if namedBulb then
		return true
	end
	local _, saturation, value = item.Color:ToHSV()
	return compact and (item.Material == Enum.Material.Neon or (saturation >= 0.5 and value >= 0.3))
end

local function markGarlandBulbs(model, glowBudget)
	local box, size = getBounds(model)
	if not box then
		return 0, 0
	end
	local span = math.max(size.X, size.Z)
	local bulbs = {}
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") and isGarlandBulb(item, span) then
			table.insert(bulbs, item)
		end
	end
	local lights = 0
	if #bulbs > 0 then
		local glowStride = math.max(1, math.ceil(#bulbs / math.max(glowBudget, 1)))
		for index, bulb in ipairs(bulbs) do
			CollectionService:AddTag(bulb, "HolidayBulb")
			bulb:SetAttribute("HolidayPhase", (index - 1) / #bulbs)
			bulb:SetAttribute("HolidayBaseColor", bulb.Color)
			if glowBudget > 0 and (index - 1) % glowStride == 0 and lights < glowBudget then
				local glow = Instance.new("PointLight")
				glow.Name = "HolidayBulbGlow"
				glow.Color = bulb.Color
				glow.Brightness = 0.16
				glow.Range = 4.5
				glow.Shadows = false
				glow.Parent = bulb
				lights += 1
			end
		end
	end
	return #bulbs, lights
end

local function addGarland(house, template)
	if not hasGeometry(template) then
		warn("OutdoorDecor: no audited Christmas-lights model is available yet; leaving the house undecorated.")
		return 0, 0
	end
	local boundsModel = template
	local temporaryBoundsModel
	if template:IsA("BasePart") then
		temporaryBoundsModel = cloneAsModel(template, "GarlandBounds")
		boundsModel = temporaryBoundsModel
	end
	local _, sourceSize = getBounds(boundsModel)
	if temporaryBoundsModel then
		temporaryBoundsModel:Destroy()
	end
	if not sourceSize then
		return 0, 0
	end
	local sourceAxis = sourceSize.X >= sourceSize.Z and "X" or "Z"
	local sourceLength = sourceAxis == "X" and sourceSize.X or sourceSize.Z
	if sourceLength <= 0 then
		return 0, 0
	end

	local staging = Instance.new("Folder")
	staging.Name = "__ChristmasGarlandStaging"
	local maxSegmentSpan = math.min(MAX_GARLAND_SEGMENT_SPAN, sourceLength * 1.35)
	local built, bulbs = 0, 0
	local glowLights = 0
	local totalSegments = 0
	for _, run in ipairs(GARLAND_RUNS) do
		totalSegments += math.ceil(run.length / math.max(maxSegmentSpan, 1))
	end
	local segmentIndex = 0
	for runIndex, run in ipairs(GARLAND_RUNS) do
		local segmentCount = math.max(1, math.ceil(run.length / math.max(maxSegmentSpan, 1)))
		local segmentLength = run.length / segmentCount
		for localIndex = 1, segmentCount do
			segmentIndex += 1
			local model = cloneAsModel(template, string.format("ColorGarland_%02d_%02d", runIndex, localIndex))
			if not model then
				staging:Destroy()
				return 0, 0
			end
			local _, originalSize = getBounds(model)
			local axisLength = sourceAxis == "X" and originalSize.X or originalSize.Z
			local ok = pcall(function()
				model:ScaleTo(model:GetScale() * (segmentLength / axisLength))
			end)
			if not ok or not getBounds(model) then
				model:Destroy()
				staging:Destroy()
				return 0, 0
			end
			local yaw = 0
			if run.axis ~= sourceAxis then
				yaw = math.pi / 2
			end
			local axisOffset = (localIndex - (segmentCount + 1) / 2) * segmentLength
			local center = run.center
			if run.axis == "X" then
				center += Vector3.new(axisOffset, 0, 0)
			else
				center += Vector3.new(0, 0, axisOffset)
			end
			if not orientBoundsAt(model, center, yaw) then
				model:Destroy()
				staging:Destroy()
				return 0, 0
			end
			anchorModel(model, false, false)
			model:SetAttribute("ToolboxAssetId", 1220949460)
			model:SetAttribute("ToolboxCreator", "Lyftias")
			model:SetAttribute("ToolboxAssetName", "String of Lights")
			model.Parent = staging
			local remainingSegments = totalSegments - segmentIndex + 1
			local remainingGlow = math.max(0, MAX_GARLAND_GLOW_LIGHTS - glowLights)
			local glowBudget = remainingSegments > 0 and math.ceil(remainingGlow / remainingSegments) or 0
			local bulbCount, addedGlowLights = markGarlandBulbs(model, glowBudget)
			bulbs += bulbCount
			glowLights += addedGlowLights
			built += 1
		end
	end
	if bulbs == 0 then
		warn("OutdoorDecor: the selected string model contains no detectable individual colored bulbs; geometry was placed without color animation.")
	end
	local prior = house:FindFirstChild("ChristmasGarland")
	if prior then
		prior:Destroy()
	end
	staging.Name = "ChristmasGarland"
	staging.Parent = house
	staging:SetAttribute("ToolboxAssetId", 1220949460)
	staging:SetAttribute("ToolboxCreator", "Lyftias")
	return built, bulbs
end

function OutdoorDecor.Build(house)
	if not house or not house.Parent then
		warn("OutdoorDecor: Build requires the generated House folder.")
		return { lamps = 0, trees = 0, garland = 0, bulbs = 0 }
	end
	local templates = ServerStorage:FindFirstChild("AssetTemplates")
	local lampTemplate = templates and templates:FindFirstChild(LAMP_TEMPLATE_NAME)
	local treeTemplate = templates and templates:FindFirstChild(TREE_TEMPLATE_NAME)
	local garlandTemplate = templates and templates:FindFirstChild(GARLAND_TEMPLATE_NAME)
	local lamps = replaceStreetLamps(house, lampTemplate)
	local trees = replaceForest(house, treeTemplate)
	local garland, bulbs = addGarland(house, garlandTemplate)
	house:SetAttribute("OutdoorLampCount", lamps)
	house:SetAttribute("SelectedPineTreeCount", trees)
	house:SetAttribute("ChristmasGarlandSegments", garland)
	house:SetAttribute("ChristmasGarlandBulbs", bulbs)
	return { lamps = lamps, trees = trees, garland = garland, bulbs = bulbs }
end

return OutdoorDecor
