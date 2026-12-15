-- Builds a self-contained three-level house from authored Parts. No Toolbox models
-- or unverified asset IDs are fetched at runtime.
local HouseBuilder = {}

local COLORS = {
	wood = Color3.fromRGB(37, 31, 28),
	woodLight = Color3.fromRGB(60, 45, 38),
	wall = Color3.fromRGB(45, 47, 47),
	plaster = Color3.fromRGB(68, 66, 61),
	metal = Color3.fromRGB(42, 48, 51),
	cloth = Color3.fromRGB(67, 68, 71),
	glass = Color3.fromRGB(73, 91, 97),
	stone = Color3.fromRGB(35, 40, 41),
	dirt = Color3.fromRGB(48, 51, 42),
}

local function part(parent, name, size, cf, color, material, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Material = material or Enum.Material.WoodPlanks
	p.Transparency = transparency or 0
	p.CastShadow = true
	p.Parent = parent
	return p
end

local function wallX(parent, name, x1, x2, y, z, height, gapCenter, gapWidth)
	local thickness = 1
	if not gapCenter then
		part(parent, name, Vector3.new(x2 - x1, height, thickness), CFrame.new((x1 + x2) / 2, y + height / 2, z), COLORS.wall, Enum.Material.Plaster)
		return
	end
	local leftEnd, rightStart = gapCenter - gapWidth / 2, gapCenter + gapWidth / 2
	if leftEnd > x1 then wallX(parent, name .. "_A", x1, leftEnd, y, z, height) end
	if x2 > rightStart then wallX(parent, name .. "_B", rightStart, x2, y, z, height) end
	local openingHeight = 13.7
	local headerHeight = math.max(1, height - openingHeight)
	part(parent, name .. "_Lintel", Vector3.new(gapWidth, headerHeight, thickness), CFrame.new(gapCenter, y + openingHeight + headerHeight / 2, z), COLORS.wall, Enum.Material.Plaster)
end

local function wallZ(parent, name, x, z1, z2, y, height, gapCenter, gapWidth)
	local thickness = 1
	if not gapCenter then
		part(parent, name, Vector3.new(thickness, height, z2 - z1), CFrame.new(x, y + height / 2, (z1 + z2) / 2), COLORS.wall, Enum.Material.Plaster)
		return
	end
	local nearEnd, farStart = gapCenter - gapWidth / 2, gapCenter + gapWidth / 2
	if nearEnd > z1 then wallZ(parent, name .. "_A", x, z1, nearEnd, y, height) end
	if z2 > farStart then wallZ(parent, name .. "_B", x, farStart, z2, y, height) end
	local openingHeight = 13.7
	local headerHeight = math.max(1, height - openingHeight)
	part(parent, name .. "_Lintel", Vector3.new(thickness, headerHeight, gapWidth), CFrame.new(x, y + openingHeight + headerHeight / 2, gapCenter), COLORS.wall, Enum.Material.Plaster)
end

local function wallZTwoDoors(parent, name, x, z1, z2, y, height, firstCenter, secondCenter, gapWidth)
	local a, b = math.min(firstCenter, secondCenter), math.max(firstCenter, secondCenter)
	local half = gapWidth / 2
	wallZ(parent, name .. "_Near", x, z1, a - half, y, height)
	wallZ(parent, name .. "_Middle", x, a + half, b - half, y, height)
	wallZ(parent, name .. "_Far", x, b + half, z2, y, height)
	for _, center in ipairs({ a, b }) do
		local openingHeight = 13.7
		local headerHeight = math.max(1, height - openingHeight)
		part(parent, name .. "_Lintel_" .. tostring(center), Vector3.new(1, headerHeight, gapWidth), CFrame.new(x, y + openingHeight + headerHeight / 2, center), COLORS.wall, Enum.Material.Plaster)
	end
end

local function door(parent, name, x, y, z, width, height, rotation)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("HorrorKind", "Door")
	model.Parent = parent
	local doorCFrame = CFrame.new(x, y + height / 2, z) * CFrame.Angles(0, rotation or 0, 0)
	local panel = part(model, "DoorPanel", Vector3.new(width, height, 0.65), doorCFrame, COLORS.woodLight, Enum.Material.Wood)
	for index = 1, 5 do
		local boardX = -width / 2 + (index - 0.5) * width / 5
		part(model, "DoorBoard", Vector3.new(width / 5 - 0.1, height - 0.5, 0.08), doorCFrame * CFrame.new(boardX, 0, -0.365), index % 2 == 0 and COLORS.wood or COLORS.woodLight, Enum.Material.Wood)
	end
	part(model, "DoorHandle", Vector3.new(0.28, 0.28, 0.12), doorCFrame * CFrame.new(width * 0.33, 0, -0.42), COLORS.metal, Enum.Material.Metal)
	model.PrimaryPart = panel
	part(parent, name .. "_FrameLeft", Vector3.new(0.65, height + 0.7, 0.9), doorCFrame * CFrame.new(-width / 2 - 0.36, 0, 0), COLORS.wood, Enum.Material.Wood)
	part(parent, name .. "_FrameRight", Vector3.new(0.65, height + 0.7, 0.9), doorCFrame * CFrame.new(width / 2 + 0.36, 0, 0), COLORS.wood, Enum.Material.Wood)
	part(parent, name .. "_FrameTop", Vector3.new(width + 1.3, 0.65, 0.9), doorCFrame * CFrame.new(0, height / 2 + 0.35, 0), COLORS.wood, Enum.Material.Wood)
	return model
end

local function drawer(parent, name, x, y, z)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("HorrorKind", "Drawer")
	model:SetAttribute("HasBattery", (math.random() < 0.58))
	model.Parent = parent
	-- Build a hollow cabinet so a revealed battery sits inside the drawer cavity.
	part(model, "CabinetBottom", Vector3.new(5, 0.25, 2.7), CFrame.new(x, y + 0.125, z), COLORS.wood, Enum.Material.Wood)
	part(model, "CabinetTop", Vector3.new(5, 0.25, 2.7), CFrame.new(x, y + 3.375, z), COLORS.wood, Enum.Material.Wood)
	part(model, "CabinetLeft", Vector3.new(0.25, 3.5, 2.7), CFrame.new(x - 2.375, y + 1.75, z), COLORS.wood, Enum.Material.Wood)
	part(model, "CabinetRight", Vector3.new(0.25, 3.5, 2.7), CFrame.new(x + 2.375, y + 1.75, z), COLORS.wood, Enum.Material.Wood)
	part(model, "CabinetBack", Vector3.new(5, 3.5, 0.25), CFrame.new(x, y + 1.75, z + 1.225), COLORS.wood, Enum.Material.Wood)
	local front = part(model, "DrawerFront", Vector3.new(4.5, 1.15, 0.25), CFrame.new(x, y + 2.65, z - 1.45), COLORS.woodLight, Enum.Material.Wood)
	part(model, "DrawerHandle", Vector3.new(0.8, 0.12, 0.12), front.CFrame * CFrame.new(0, 0, -0.18), COLORS.metal, Enum.Material.Metal)
	return model
end

local function furniture(parent, name, x, y, z, sx, sy, sz, color)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	local base = part(model, "Body", Vector3.new(sx, sy, sz), CFrame.new(x, y + sy / 2, z), color or COLORS.wood, Enum.Material.Wood)
	model.PrimaryPart = base
	return model
end

local function lamp(parent, x, y, z, color)
	local p = part(parent, "DustyLamp", Vector3.new(0.8, 1.3, 0.8), CFrame.new(x, y + 0.65, z), COLORS.metal, Enum.Material.Metal)
	local light = Instance.new("PointLight")
	light.Color = color or Color3.fromRGB(186, 170, 132)
	light.Brightness = 0.45
	light.Range = 12
	light.Shadows = true
	light.Parent = p
	return p
end

local function battery(parent, x, y, z)
	local model = Instance.new("Model")
	model.Name = "Battery"
	model:SetAttribute("HorrorKind", "Battery")
	model.Parent = parent
	local cell = part(model, "Cell", Vector3.new(0.55, 1.2, 0.55), CFrame.new(x, y + 0.65, z) * CFrame.Angles(0, 0, math.rad(12)), Color3.fromRGB(112, 83, 47), Enum.Material.Metal)
	model.PrimaryPart = cell
	part(model, "Terminal", Vector3.new(0.25, 0.16, 0.25), cell.CFrame * CFrame.new(0, 0.67, 0), Color3.fromRGB(157, 147, 125), Enum.Material.Metal)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(177, 193, 176)
	glow.Brightness = 0.25
	glow.Range = 5
	glow.Parent = cell
	return model
end

local function stairs(parent, name, x, y0, z0, steps, rise, run, width, direction)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	for i = 0, steps - 1 do
		local z = z0 + (i + 0.5) * run * direction
		part(folder, "WornStep_" .. i, Vector3.new(width, 0.65, run + 0.12), CFrame.new(x, y0 + 0.325 + i * rise, z), COLORS.woodLight, Enum.Material.WoodPlanks)
	end
	return folder
end

local function window(parent, x, y, z, width, height, rotation, boarded)
	local pane = part(parent, "CloudedWindow", Vector3.new(width, height, 0.2), CFrame.new(x, y, z) * CFrame.Angles(0, rotation or 0, 0), COLORS.glass, Enum.Material.Glass, 0.52)
	pane.CanCollide = false
	part(parent, "WindowFrameTop", Vector3.new(width + 0.8, 0.42, 0.38), pane.CFrame * CFrame.new(0, height / 2 + 0.2, 0), COLORS.woodLight, Enum.Material.Wood)
	part(parent, "WindowSill", Vector3.new(width + 1, 0.42, 0.8), pane.CFrame * CFrame.new(0, -height / 2 - 0.2, 0.12), COLORS.wood, Enum.Material.Wood)
	part(parent, "WindowFrameLeft", Vector3.new(0.42, height + 0.4, 0.38), pane.CFrame * CFrame.new(-width / 2 - 0.2, 0, 0), COLORS.woodLight, Enum.Material.Wood)
	part(parent, "WindowFrameRight", Vector3.new(0.42, height + 0.4, 0.38), pane.CFrame * CFrame.new(width / 2 + 0.2, 0, 0), COLORS.woodLight, Enum.Material.Wood)
	local crackOne = part(parent, "WindowCrack", Vector3.new(0.07, height * 0.62, 0.035), pane.CFrame * CFrame.new(0.8, 0, 0.13) * CFrame.Angles(0, 0, math.rad(24)), Color3.fromRGB(35, 42, 44), Enum.Material.Glass, 0.15)
	local crackTwo = part(parent, "WindowCrack", Vector3.new(0.07, height * 0.4, 0.035), pane.CFrame * CFrame.new(-0.2, 0.65, 0.13) * CFrame.Angles(0, 0, math.rad(-38)), Color3.fromRGB(35, 42, 44), Enum.Material.Glass, 0.15)
	crackOne.CanCollide = false
	crackTwo.CanCollide = false
	if boarded then
		for board = -1, 1 do
			local plank = part(parent, "BoardedWindowPlank", Vector3.new(width * 0.92, 0.42, 0.16), pane.CFrame * CFrame.new(0, board * 1.6, -0.2), COLORS.wood, Enum.Material.Wood)
			plank.CanCollide = false
		end
	end
end

local function exteriorTimber(parent, name, y, frontZ, rearZ, leftX, rightX)
	local postXs = {-49, -41, -33, -25, -17, 17, 25, 33, 41, 49}
	for _, x in ipairs(postXs) do
		for _, z in ipairs({frontZ, rearZ}) do
			part(parent, name .. "_Board_" .. x .. "_" .. z, Vector3.new(0.42, 14.2, 0.28), CFrame.new(x, y + 7.5, z), COLORS.woodLight, Enum.Material.Wood)
		end
	end
	for _, x in ipairs({leftX, rightX}) do
		for _, z in ipairs({-32, -12, 0, 32}) do
			part(parent, name .. "_SideBoard_" .. x .. "_" .. z, Vector3.new(0.28, 14.2, 0.42), CFrame.new(x, y + 7.5, z), COLORS.woodLight, Enum.Material.Wood)
		end
	end
	part(parent, name .. "_FrontBelt", Vector3.new(114, 0.5, 0.35), CFrame.new(0, y + 1.05, frontZ), COLORS.wood, Enum.Material.Wood)
	part(parent, name .. "_RearBelt", Vector3.new(114, 0.5, 0.35), CFrame.new(0, y + 1.05, rearZ), COLORS.wood, Enum.Material.Wood)
	part(parent, name .. "_FrontCornice", Vector3.new(114, 0.65, 0.55), CFrame.new(0, y + 14.55, frontZ), COLORS.wood, Enum.Material.Wood)
	part(parent, name .. "_RearCornice", Vector3.new(114, 0.65, 0.55), CFrame.new(0, y + 14.55, rearZ), COLORS.wood, Enum.Material.Wood)
end

local function platform(house)
	local groundTop = -1.75
	-- Keep the original house footprint, with a broad walkable forest margin.
	local slab = part(house, "StoneMapPlatform", Vector3.new(356, 2, 336), CFrame.new(0, -3, -5), COLORS.stone, Enum.Material.Slate)
	local surface = part(house, "DeadGrassSurface", Vector3.new(352, 0.25, 332), CFrame.new(0, groundTop - 0.125, -5), COLORS.dirt, Enum.Material.Ground)
	surface.TopSurface = Enum.SurfaceType.Smooth
	part(house, "CrackedEntryWalk", Vector3.new(12, 0.08, 62), CFrame.new(0, groundTop + 0.04, -83), Color3.fromRGB(53, 54, 51), Enum.Material.Cobblestone)
	part(house, "BoundaryCurb_West", Vector3.new(3, 3.5, 330), CFrame.new(-176, groundTop + 1.75, -5), COLORS.stone, Enum.Material.Rock)
	part(house, "BoundaryCurb_East", Vector3.new(3, 3.5, 330), CFrame.new(176, groundTop + 1.75, -5), COLORS.stone, Enum.Material.Rock)
	part(house, "BoundaryCurb_North", Vector3.new(350, 3.5, 3), CFrame.new(0, groundTop + 1.75, -171), COLORS.stone, Enum.Material.Rock)
	part(house, "BoundaryCurb_South", Vector3.new(350, 3.5, 3), CFrame.new(0, groundTop + 1.75, 161), COLORS.stone, Enum.Material.Rock)
	for _, x in ipairs({-176, 176}) do
		for _, z in ipairs({-171, 161}) do
			local post = part(house, "BoundaryMarker", Vector3.new(3.5, 7, 3.5), CFrame.new(x, groundTop + 3.5, z), Color3.fromRGB(42, 45, 45), Enum.Material.Slate)
			local cap = part(house, "BoundaryMarkerCap", Vector3.new(4.2, 0.5, 4.2), post.CFrame * CFrame.new(0, 3.6, 0), COLORS.wood, Enum.Material.Metal)
			local glow = Instance.new("PointLight")
			glow.Color = Color3.fromRGB(140, 155, 154)
			glow.Brightness = 0.18
			glow.Range = 9
			glow.Parent = cap
		end
	end

	local barriers = Instance.new("Folder")
	barriers.Name = "InvisibleSafetyBounds"
	barriers.Parent = house
	local function invisibleWall(name, size, cf)
		local wall = part(barriers, name, size, cf, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
		wall.CastShadow = false
		wall.CanCollide = true
		wall.CanTouch = false
		wall.CanQuery = false
		return wall
	end
	for _, x in ipairs({-179, 179}) do
		invisibleWall("PerimeterWall", Vector3.new(2, 90, 336), CFrame.new(x, 13, -5))
	end
	for _, z in ipairs({-174, 164}) do
		invisibleWall("PerimeterWall", Vector3.new(356, 90, 2), CFrame.new(0, 13, z))
	end
	local catchFloor = invisibleWall("InvisibleCatchFloor", Vector3.new(380, 1, 360), CFrame.new(0, -24.5, -5))
	catchFloor.CanTouch = true
	return slab
end

local function deadTree(parent, x, y, z, scale, bend)
	local trunk = part(parent, "DeadTreeTrunk", Vector3.new(1.3 * scale, 13 * scale, 1.5 * scale), CFrame.new(x, y + 6.5 * scale, z) * CFrame.Angles(0, 0, math.rad(bend)), Color3.fromRGB(39, 35, 31), Enum.Material.Wood)
	trunk.CanCollide = false
	for branch = -1, 1 do
		local limb = part(parent, "DeadTreeBranch", Vector3.new(0.65 * scale, 7 * scale, 0.7 * scale), trunk.CFrame * CFrame.new(branch * 2.5 * scale, 2.4 * scale, 0) * CFrame.Angles(0, 0, math.rad(branch * 38 - 18)), Color3.fromRGB(42, 36, 31), Enum.Material.Wood)
		limb.CanCollide = false
	end
end

local function cylinderBetween(parent, name, startPoint, endPoint, radius, color, material)
	local delta = endPoint - startPoint
	local axis = delta.Unit
	local referenceUp = math.abs(axis:Dot(Vector3.yAxis)) > 0.98 and Vector3.xAxis or Vector3.yAxis
	local up = (referenceUp - axis * axis:Dot(referenceUp)).Unit
	local partInstance = Instance.new("Part")
	partInstance.Name = name
	partInstance.Shape = Enum.PartType.Cylinder
	partInstance.Size = Vector3.new(delta.Magnitude, radius * 2, radius * 2)
	partInstance.CFrame = CFrame.fromMatrix((startPoint + endPoint) / 2, axis, up, axis:Cross(up))
	partInstance.Anchored = true
	partInstance.TopSurface = Enum.SurfaceType.Smooth
	partInstance.BottomSurface = Enum.SurfaceType.Smooth
	partInstance.Material = material
	partInstance.Color = color
	partInstance.CastShadow = true
	partInstance.Parent = parent
	return partInstance
end

local function forestTree(parent, index, x, z, rng)
	local model = Instance.new("Model")
	model.Name = string.format("ForestTree_%02d", index)
	model.Parent = parent
	local groundY = -1.75
	local height = rng:NextNumber(17, 27)
	local lean = Vector3.new(rng:NextNumber(-1.3, 1.3), 0, rng:NextNumber(-1.3, 1.3))
	local trunkColor = Color3.fromRGB(rng:NextInteger(30, 44), rng:NextInteger(28, 38), rng:NextInteger(25, 33))
	local trunk = cylinderBetween(model, "CollidableOldTrunk", Vector3.new(x, groundY, z), Vector3.new(x, groundY + height, z) + lean, rng:NextNumber(0.72, 1.15), trunkColor, Enum.Material.Wood)
	trunk.CanCollide = true
	trunk.CanTouch = false
	trunk.CanQuery = true

	local crownY = groundY + height * 0.72
	for branch = 1, 2 do
		local side = branch == 1 and -1 or 1
		local startPoint = Vector3.new(x, crownY - rng:NextNumber(0, 2), z) + lean * 0.65
		local endPoint = startPoint + Vector3.new(side * rng:NextNumber(4.5, 7.5), rng:NextNumber(3.5, 6.2), rng:NextNumber(-2.8, 2.8))
		local limb = cylinderBetween(model, "BareBranch", startPoint, endPoint, rng:NextNumber(0.24, 0.38), trunkColor, Enum.Material.Wood)
		limb.CanCollide = false
		limb.CanTouch = false
		limb.CanQuery = false
	end

	local foliage = {
		Color3.fromRGB(24, 33, 30),
		Color3.fromRGB(29, 39, 34),
		Color3.fromRGB(35, 40, 34),
		Color3.fromRGB(31, 36, 37),
	}
	local canopySize = rng:NextNumber(4.7, 7)
	for leaf = 1, 2 do
		local offset = leaf == 1 and Vector3.new(0, 0, 0) or Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-1.4, 1.4), rng:NextNumber(-2.5, 2.5))
		local crown = Instance.new("Part")
		crown.Name = "NonCollidingDarkCanopy"
		crown.Shape = Enum.PartType.Ball
		local scale = leaf == 1 and 1.12 or rng:NextNumber(0.68, 0.92)
		crown.Size = Vector3.new(canopySize * scale, canopySize * scale * rng:NextNumber(0.78, 1.15), canopySize * scale)
		crown.CFrame = CFrame.new(x, groundY + height * 0.83, z) * CFrame.new(offset)
		crown.Anchored = true
		crown.CanCollide = false
		crown.CanTouch = false
		crown.CanQuery = false
		crown.CastShadow = true
		crown.Material = Enum.Material.Grass
		crown.Color = foliage[rng:NextInteger(1, #foliage)]
		crown.Parent = model
	end
	return model
end

local LAMP_POST_POSITIONS = {
	{-69, -54}, {69, -54}, {-69, -2}, {69, -2}, {-69, 50}, {69, 50},
	{-32, -104}, {32, -104}, {-44, 88}, {44, 88},
}

local function forest(parent)
	local folder = Instance.new("Folder")
	folder.Name = "DenseSpookyForest"
	folder.Parent = parent
	local rng = Random.new(54129)
	local index = 0
	local function addTree(x, z)
		if index >= 90 then return end
		x += rng:NextNumber(-3.5, 3.5)
		z += rng:NextNumber(-3.5, 3.5)
		-- Keep the house perimeter clear and leave an unobstructed front path to spawn.
		if math.abs(x) < 64 and z > -48 and z < 48 then return end
		if math.abs(x) < 15 and z > -118 and z < -43 then return end
		if math.abs(x) < 16 and z > -57 and z < -38 then return end
		for _, position in ipairs(LAMP_POST_POSITIONS) do
			if (x - position[1]) ^ 2 + (z - position[2]) ^ 2 < 7 ^ 2 then return end
		end
		if rng:NextNumber() < 0.18 then return end
		index += 1
		forestTree(folder, index, x, z, rng)
	end

	-- Close flanking stands, with a second ragged row behind each side.
	for _, x in ipairs({-112, -98, -84, 84, 98, 112}) do
		for _, z in ipairs({-101, -78, -55, -31, -7, 17, 41, 65, 89, 106}) do
			addTree(x, z)
		end
	end
	-- North and south bands close the sight lines without crowding the entrance.
	for _, z in ipairs({-110, -94, -77, 58, 75, 92, 107}) do
		for _, x in ipairs({-73, -50, -27, 0, 27, 50, 73}) do
			addTree(x, z)
		end
	end
	return folder, index
end

local function lampPost(parent, index, x, z)
	local model = Instance.new("Model")
	model.Name = string.format("AgedLampPost_%02d", index)
	model.Parent = parent
	local groundY = -1.75
	local darkIron = Color3.fromRGB(30, 35, 36)
	local wornIron = Color3.fromRGB(54, 59, 57)
	local glass = Color3.fromRGB(132, 151, 148)

	local base = Instance.new("Part")
	base.Name = "FlaredIronFoot"
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(0.75, 1.8, 1.8)
	base.CFrame = CFrame.new(x, groundY + 0.375, z) * CFrame.Angles(0, 0, math.rad(90))
	base.Anchored = true
	base.Material = Enum.Material.Metal
	base.Color = darkIron
	base.Parent = model

	local shaft = Instance.new("Part")
	shaft.Name = "AgedCastIronShaft"
	shaft.Shape = Enum.PartType.Cylinder
	shaft.Size = Vector3.new(10.2, 0.5, 0.5)
	shaft.CFrame = CFrame.new(x, groundY + 5.9, z) * CFrame.Angles(0, 0, math.rad(90))
	shaft.Anchored = true
	shaft.Material = Enum.Material.Metal
	shaft.Color = wornIron
	shaft.Parent = model

	for collarIndex, yOffset in ipairs({1.05, 9.8}) do
		local collar = Instance.new("Part")
		collar.Name = collarIndex == 1 and "LowerIronCollar" or "UpperIronCollar"
		collar.Shape = Enum.PartType.Cylinder
		collar.Size = Vector3.new(0.34, collarIndex == 1 and 0.9 or 0.76, collarIndex == 1 and 0.9 or 0.76)
		collar.CFrame = CFrame.new(x, groundY + yOffset, z) * CFrame.Angles(0, 0, math.rad(90))
		collar.Anchored = true
		collar.Material = Enum.Material.Metal
		collar.Color = darkIron
		collar.Parent = model
	end

	-- Aim each curved support back toward the house-side walking route.
	local towardHouse = Vector3.new(-x, 0, -z).Unit
	local lanternCenter = Vector3.new(x, groundY + 10.55, z) + towardHouse * 1.35
	cylinderBetween(model, "CurvedLampArm", Vector3.new(x, groundY + 10.25, z), lanternCenter + Vector3.new(0, -0.12, 0), 0.13, wornIron, Enum.Material.Metal)

	local housing = Instance.new("Part")
	housing.Name = "IronLanternHousing"
	housing.Size = Vector3.new(2, 0.24, 1.45)
	housing.CFrame = CFrame.new(lanternCenter + Vector3.new(0, 1.08, 0))
	housing.Anchored = true
	housing.Material = Enum.Material.Metal
	housing.Color = darkIron
	housing.Parent = model

	local lens = Instance.new("Part")
	lens.Name = "DirtyGlassLantern"
	lens.Shape = Enum.PartType.Ball
	lens.Size = Vector3.new(0.9, 1.25, 0.9)
	lens.CFrame = CFrame.new(lanternCenter + Vector3.new(0, 0.32, 0))
	lens.Anchored = true
	lens.CanCollide = false
	lens.CanTouch = false
	lens.Material = Enum.Material.Glass
	lens.Transparency = 0.25
	lens.Color = glass
	lens.CastShadow = false
	lens.Parent = model
	for _, side in ipairs({-1, 1}) do
		local cage = part(model, "ProtectiveLanternCage", Vector3.new(0.09, 1.35, 0.09), CFrame.new(lanternCenter + Vector3.new(side * 0.64, 0.28, side * 0.46)), wornIron, Enum.Material.Metal)
		cage.CanCollide = false
	end
	local lowerRim = part(model, "LanternLowerIronRim", Vector3.new(1.5, 0.16, 1.15), CFrame.new(lanternCenter + Vector3.new(0, -0.4, 0)), darkIron, Enum.Material.Metal)
	lowerRim.CanCollide = false

	local pointLight = Instance.new("PointLight")
	pointLight.Name = "DimSicklyGlow"
	pointLight.Color = Color3.fromRGB(177, 184, 159)
	pointLight.Brightness = 0.8
	pointLight.Range = 16
	pointLight.Shadows = index == 1 or index == 6
	pointLight.Parent = lens

	local downLight = Instance.new("SpotLight")
	downLight.Name = "PathwayPoolOfLight"
	downLight.Color = Color3.fromRGB(183, 187, 166)
	downLight.Brightness = 1.2
	downLight.Range = 25
	downLight.Angle = 82
	downLight.Face = Enum.NormalId.Bottom
	downLight.Shadows = index == 1 or index == 6
	downLight.Parent = housing
	return model
end

local function houseLampPosts(house)
	local folder = Instance.new("Folder")
	folder.Name = "AgedPerimeterLampPosts"
	folder.Parent = house
	for index, position in ipairs(LAMP_POST_POSITIONS) do
		lampPost(folder, index, position[1], position[2])
	end
	return folder
end

function HouseBuilder.Build(workspace)
	local previous = workspace:FindFirstChild("House")
	if previous then previous:Destroy() end
	local house = Instance.new("Folder")
	house.Name = "House"
	house.Parent = workspace
	local first = Instance.new("Folder"); first.Name = "FirstFloor"; first.Parent = house
	local second = Instance.new("Folder"); second.Name = "SecondFloor"; second.Parent = house
	local attic = Instance.new("Folder"); attic.Name = "Attic"; attic.Parent = house
	local inter = Instance.new("Folder"); inter.Name = "InteractiveObjects"; inter.Parent = house

	-- Broad shell; interior corridors are kept clear so all rooms remain traversable.
	local height, floorGap = 15, 16
	platform(house)
	deadTree(house, -91, -1.75, -80, 1.2, -12)
	deadTree(house, 94, -1.75, -83, 1.05, 15)
	deadTree(house, -96, -1.75, 61, 0.9, 8)
	deadTree(house, 96, -1.75, 67, 1.15, -10)
	forest(house)
	houseLampPosts(house)
	part(first, "Foundation", Vector3.new(116, 2, 84), CFrame.new(0, -1, 0), COLORS.metal, Enum.Material.Slate)
	part(first, "FirstFloorBoards", Vector3.new(112, 0.7, 80), CFrame.new(0, 0.35, 0), COLORS.wood, Enum.Material.WoodPlanks)
	wallX(first, "FrontWall", -56, 56, 0, -40, height, 0, 10)
	wallX(first, "RearWall", -56, 56, 0, 40, height)
	wallZ(first, "WestWall", -56, -40, 40, 0, height)
	wallZ(first, "EastWall", 56, -40, 40, 0, height)
	-- room doors open onto the long center hall
	wallZTwoDoors(first, "WestHallPartition", -8, -39, 39, 0, height, -20, 20, 7)
	wallZTwoDoors(first, "EastHallPartition", 8, -39, 39, 0, height, -20, 20, 7)
	wallX(first, "WestRoomDivider", -55, -9, 0, 1, height, -32, 6)
	wallX(first, "EastRoomDivider", 9, 55, 0, 1, height, 31, 6)
	-- Fill room openings with interactive door panels instead of leaving large
	-- empty rectangles through the partitions.
	for _, x in ipairs({ -8.2, 8.2 }) do
		for _, z in ipairs({ -20, 20 }) do
			door(inter, "FirstFloorRoomDoor_" .. x .. "_" .. z, x, 0.7, z, 5.8, 13, math.rad(90))
		end
	end
	for _, x in ipairs({ -32, 31 }) do
		door(inter, "FirstFloorDividerDoor_" .. x, x, 0.7, 1, 5, 13)
	end
	exteriorTimber(first, "FirstFloorTimber", 0, -40.65, 40.65, -56.65, 56.65)
	-- Room name plates and aged furnishing create readable landmarks.
	furniture(first, "LivingRoomSofa", -36, 0.7, -23, 16, 3, 5, COLORS.cloth)
	furniture(first, "LivingRoomCoffeeTable", -33, 0.7, -12, 9, 1.2, 4)
	furniture(first, "DiningTable", 31, 0.7, -22, 13, 2.2, 6)
	for i = -1, 1 do furniture(first, "DiningChair_" .. i, 31 + i * 6, 0.7, -14, 2.5, 3, 2.5, COLORS.woodLight) end
	furniture(first, "KitchenCounter", -34, 0.7, 20, 25, 3.8, 3)
	furniture(first, "KitchenIsland", -27, 0.7, 9, 12, 3, 5)
	furniture(first, "UtilityShelf", 20, 0.7, 20, 4, 9, 3, COLORS.metal)
	furniture(first, "LibraryBookcase", 43, 0.7, 22, 3, 10, 12, COLORS.wood)
	lamp(first, -44, 0.7, -31, Color3.fromRGB(188, 160, 121))
	lamp(first, 42, 0.7, -32, Color3.fromRGB(155, 174, 181))
	window(first, -55.4, 8, -22, 11, 6, math.rad(90), false)
	window(first, 55.4, 8, 18, 11, 6, math.rad(90), true)
	part(first, "TornLivingRoomRug", Vector3.new(18, 0.08, 13), CFrame.new(-34, 0.76, -23), Color3.fromRGB(48, 48, 46), Enum.Material.Fabric)
	part(first, "HallRunner", Vector3.new(7, 0.08, 48), CFrame.new(0, 0.76, 0), Color3.fromRGB(43, 46, 46), Enum.Material.Fabric)
	part(first, "KitchenSinkBasin", Vector3.new(4.8, 0.35, 2.2), CFrame.new(-34, 4.65, 20), Color3.fromRGB(56, 65, 66), Enum.Material.Metal)
	part(first, "ColdStove", Vector3.new(5, 3.2, 3.2), CFrame.new(-48, 2.3, 22), Color3.fromRGB(37, 42, 43), Enum.Material.Metal)
	drawer(inter, "EntryConsoleDrawer", -4, 0.7, -31)
	drawer(inter, "KitchenSideboardDrawer", -43, 0.7, 11)
	drawer(inter, "DiningSideboardDrawer", 42, 0.7, -29)
	battery(inter, -36, 1.9, -12)
	battery(inter, 21, 9.7, 19)
	door(inter, "FrontDoor", 0, 0.7, -39.2, 9, 13)
	stairs(first, "MainStaircase", 0, 0.7, -30, 23, 0.65, 1.6, 9, 1)
	-- Slight overlap with both the top tread and the south floor avoids a seam at the landing.
	part(second, "MainStairLanding", Vector3.new(9, 0.8, 1.4), CFrame.new(0, 16, 7.45), COLORS.woodLight, Enum.Material.WoodPlanks)

	local y2 = floorGap
	-- Leave a stairwell void above the main stairs; the stair flight reaches the
	-- second-floor landing instead of colliding with a continuous floor slab.
	part(second, "SecondFloorBoards_North", Vector3.new(112, 0.8, 8), CFrame.new(0, y2, -36), COLORS.wood, Enum.Material.WoodPlanks)
	part(second, "SecondFloorBoards_South", Vector3.new(112, 0.8, 32), CFrame.new(0, y2, 24), COLORS.wood, Enum.Material.WoodPlanks)
	part(second, "SecondFloorBoards_West", Vector3.new(52, 0.8, 40), CFrame.new(-30, y2, -12), COLORS.wood, Enum.Material.WoodPlanks)
	part(second, "SecondFloorBoards_East", Vector3.new(52, 0.8, 40), CFrame.new(30, y2, -12), COLORS.wood, Enum.Material.WoodPlanks)
	-- Low solid guards prevent stepping sideways into the stairwell from the hall.
	-- The south end remains open so the upper tread joins the landing unobstructed.
	for _, x in ipairs({-4.15, 4.15}) do
		part(second, "MainStairwellSideGuard", Vector3.new(0.3, 3.5, 38.8), CFrame.new(x, y2 + 2.15, -12.6), COLORS.wood, Enum.Material.Wood)
	end
	part(second, "MainStairwellEndGuard", Vector3.new(8.6, 3.5, 0.3), CFrame.new(0, y2 + 2.15, -32.15), COLORS.wood, Enum.Material.Wood)
	wallX(second, "FrontWall", -56, 56, y2 + 0.4, -40, height, 0, 10)
	wallX(second, "RearWall", -56, 56, y2 + 0.4, 40, height)
	wallZ(second, "WestWall", -56, -40, 40, y2 + 0.4, height)
	wallZ(second, "EastWall", 56, -40, 40, y2 + 0.4, height)
	wallZTwoDoors(second, "WestHallPartition", -8, -39, 39, y2 + 0.4, height, -20, 20, 7)
	wallZTwoDoors(second, "EastHallPartition", 8, -39, 39, y2 + 0.4, height, -20, 20, 7)
	wallX(second, "BedroomDivider", -55, -9, y2 + 0.4, 1, height, -32, 6)
	wallX(second, "BathroomDivider", 9, 55, y2 + 0.4, 1, height, 31, 6)
	-- Room cutouts stay reachable, but each has a real operable panel.
	for _, x in ipairs({ -8.2, 8.2 }) do
		for _, z in ipairs({ -20, 20 }) do
			local existingBedroomDoor = (x < 0 and z < 0) or (x > 0 and z > 0)
			if not existingBedroomDoor then
				door(inter, "SecondFloorRoomDoor_" .. x .. "_" .. z, x, y2 + 0.4, z, 5.8, 13.7, math.rad(90))
			end
		end
	end
	for _, x in ipairs({ -32, 31 }) do
		door(inter, "SecondFloorDividerDoor_" .. x, x, y2 + 0.4, 1, 5, 13.7)
	end
	exteriorTimber(second, "SecondFloorTimber", y2 + 0.4, -40.65, 40.65, -56.65, 56.65)
	furniture(second, "BedroomOneBed", -35, y2 + 0.8, -24, 15, 2.8, 9, COLORS.cloth)
	furniture(second, "BedroomTwoBed", 34, y2 + 0.8, -24, 15, 2.8, 9, COLORS.cloth)
	furniture(second, "BathroomTub", 35, y2 + 0.8, 19, 13, 2.4, 5, Color3.fromRGB(82, 91, 94))
	furniture(second, "BathroomVanity", 47, y2 + 0.8, 33, 8, 3, 3, COLORS.wood)
	local d1 = drawer(inter, "BedroomOneNightstandDrawer", -43, y2 + 0.8, -17)
	local d2 = drawer(inter, "BedroomTwoNightstandDrawer", 42, y2 + 0.8, -16)
	drawer(inter, "AtticLandingCabinetDrawer", -4, y2 + 0.8, 28)
	door(inter, "BedroomDoorOne", -8.2, y2 + 0.4, -20, 5.8, 13.7, math.rad(90))
	door(inter, "BedroomDoorTwo", 8.2, y2 + 0.4, 20, 5.8, 13.7, math.rad(90))
	window(second, -55.4, y2 + 8, 21, 12, 6, math.rad(90), true)
	window(second, 55.4, y2 + 8, -21, 12, 6, math.rad(90), false)
	part(second, "BedroomOneMattress", Vector3.new(12, 0.65, 7), CFrame.new(-35, y2 + 4.3, -24), Color3.fromRGB(75, 77, 76), Enum.Material.Fabric)
	part(second, "BedroomOnePillow", Vector3.new(5, 0.45, 2.2), CFrame.new(-35, y2 + 4.85, -27), Color3.fromRGB(108, 109, 104), Enum.Material.Fabric)
	part(second, "BedroomTwoMattress", Vector3.new(12, 0.65, 7), CFrame.new(34, y2 + 4.3, -24), Color3.fromRGB(71, 72, 71), Enum.Material.Fabric)
	part(second, "BedroomTwoPillow", Vector3.new(5, 0.45, 2.2), CFrame.new(34, y2 + 4.85, -27), Color3.fromRGB(101, 102, 99), Enum.Material.Fabric)
	part(second, "BathroomTilePatch", Vector3.new(44, 0.06, 34), CFrame.new(32, y2 + 0.44, 22), Color3.fromRGB(59, 64, 64), Enum.Material.Cobblestone)
	furniture(second, "BathroomSink", 47, y2 + 0.8, 28, 4.5, 3.2, 3, Color3.fromRGB(76, 81, 80))
	part(second, "BathroomMirror", Vector3.new(4.5, 5, 0.18), CFrame.new(47, y2 + 6.2, 32), Color3.fromRGB(91, 105, 108), Enum.Material.Glass, 0.32)
	furniture(second, "BathroomToiletBase", 21, y2 + 0.8, 28, 3.2, 2.4, 4, Color3.fromRGB(80, 84, 82))
	lamp(second, -17, y2 + 0.8, -30, Color3.fromRGB(168, 155, 139))
	lamp(second, 17, y2 + 0.8, 30, Color3.fromRGB(141, 158, 167))
	-- The last tread reaches the attic floor top instead of leaving an oversized final step.
	stairs(second, "AtticStairs", 0, y2 + 0.4, 35, 27, (18 - 0.65) / 26, 1, 7, -1)

	local y3 = 34
	-- Open the attic stairwell through the floor so the upper flight is walkable.
	part(attic, "AtticFloor_North", Vector3.new(108, 0.8, 48), CFrame.new(0, y3, -16), COLORS.wood, Enum.Material.WoodPlanks)
	part(attic, "AtticFloor_West", Vector3.new(50.8, 0.8, 32), CFrame.new(-28.6, y3, 24), COLORS.wood, Enum.Material.WoodPlanks)
	part(attic, "AtticFloor_East", Vector3.new(50.8, 0.8, 32), CFrame.new(28.6, y3, 24), COLORS.wood, Enum.Material.WoodPlanks)
	part(attic, "AtticFloor_StairwellRearCap", Vector3.new(6.6, 0.8, 5.2), CFrame.new(0, y3, 37.5), COLORS.wood, Enum.Material.WoodPlanks)
	for _, x in ipairs({-3.35, 3.35}) do
		part(attic, "AtticStairwellSideGuard", Vector3.new(0.3, 3.5, 27), CFrame.new(x, y3 + 2.15, 21.5), COLORS.wood, Enum.Material.Wood)
	end
	part(attic, "AtticStairwellEndGuard", Vector3.new(7, 3.5, 0.3), CFrame.new(0, y3 + 2.15, 35.15), COLORS.wood, Enum.Material.Wood)
	-- Low eaves, exposed rafters, and cramped storage corners.
	for i = -5, 5 do
		local x = i * 9
		local beam = part(attic, "Rafter_" .. i, Vector3.new(1.2, 18, 2), CFrame.new(x, y3 + 8, 0) * CFrame.Angles(0, 0, math.rad(i < 0 and -29 or 29)), COLORS.woodLight, Enum.Material.Wood)
		beam.CanCollide = false
	end
	local pitch = math.atan(16 / 54)
	local westRoof = part(attic, "RoofSlope_West", Vector3.new(56.5, 1.4, 74), CFrame.new(-27, y3 + 8, 0) * CFrame.Angles(0, 0, pitch), Color3.fromRGB(31, 36, 38), Enum.Material.Slate)
	local eastRoof = part(attic, "RoofSlope_East", Vector3.new(56.5, 1.4, 74), CFrame.new(27, y3 + 8, 0) * CFrame.Angles(0, 0, -pitch), Color3.fromRGB(31, 36, 38), Enum.Material.Slate)
	for row = -4, 4 do
		local offsetZ = row * 8
		part(attic, "RoofShingleBand_West", Vector3.new(56.6, 0.22, 0.32), westRoof.CFrame * CFrame.new(0, 0.78, offsetZ), Color3.fromRGB(24, 29, 31), Enum.Material.Slate)
		part(attic, "RoofShingleBand_East", Vector3.new(56.6, 0.22, 0.32), eastRoof.CFrame * CFrame.new(0, 0.78, offsetZ), Color3.fromRGB(24, 29, 31), Enum.Material.Slate)
	end
	wallZ(attic, "AtticWestGable", -54, -36, 36, y3 + 0.4, 7)
	wallZ(attic, "AtticEastGable", 54, -36, 36, y3 + 0.4, 7)
	wallX(attic, "AtticFrontGable", -54, 54, y3 + 0.4, -36, 7)
	wallX(attic, "AtticRearGable", -54, 54, y3 + 0.4, 36, 7)
	for i = 1, 9 do
		local x, z = -43 + ((i * 17) % 82), -26 + ((i * 11) % 52)
		local box = furniture(attic, "DustyStorageCrate_" .. i, x, y3 + 0.4, z, 4 + (i % 3), 3 + (i % 2), 4, COLORS.wood)
		if i % 3 == 0 then box:PivotTo(box:GetPivot() * CFrame.Angles(0, math.rad(14), math.rad(4))) end
	end
	furniture(attic, "BrokenChair", 34, y3 + 0.4, 18, 3, 5, 3, COLORS.woodLight)
	drawer(inter, "AtticTrunkDrawer", -32, y3 + 0.4, 15)
	battery(inter, 24, y3 + 0.4, -12)

	local porch = part(house, "RottenPorch", Vector3.new(20, 0.7, 8), CFrame.new(0, 0.1, -46), COLORS.woodLight, Enum.Material.WoodPlanks)
	porch:SetAttribute("Detail", "Front approach")
	stairs(house, "EntranceSteps", 0, -2, -62, 6, 0.35, 2, 8, 1)
	part(house, "PorchCanopy", Vector3.new(20, 0.8, 9), CFrame.new(0, 14.2, -46), COLORS.wood, Enum.Material.WoodPlanks)
	for _, x in ipairs({-8, 8}) do
		part(house, "PorchColumn", Vector3.new(0.8, 12.5, 0.8), CFrame.new(x, 7.55, -49), COLORS.woodLight, Enum.Material.Wood)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HouseSpawn"
	spawn.Size = Vector3.new(5, 1, 5)
	spawn.CFrame = CFrame.new(0, 0.45, -46)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Transparency = 1
	spawn.CanCollide = true
	spawn.Parent = house
	-- Keep co-op spawns near the shared flashlight pickup while separating
	-- characters around the porch approach. These invisible pads also provide
	-- solid footing above the outdoor platform.
	local coopSpawnPositions = {
		Vector3.new(12, 0.45, -46),
		Vector3.new(12, 0.45, -52),
		Vector3.new(6, 0.45, -52),
	}
	for index, position in ipairs(coopSpawnPositions) do
		local coOpSpawn = Instance.new("SpawnLocation")
		coOpSpawn.Name = "CoopSpawn" .. index
		coOpSpawn.Size = Vector3.new(4, 1, 4)
		coOpSpawn.CFrame = CFrame.new(position)
		coOpSpawn.Anchored = true
		coOpSpawn.Neutral = true
		coOpSpawn.Transparency = 1
		coOpSpawn.CanCollide = true
		coOpSpawn.Parent = house
	end
	return house
end

return HouseBuilder
