-- Builds a self-contained three-level house from authored Parts. No Toolbox models
-- or unverified asset IDs are fetched at runtime.
local HouseBuilder = {}

local COLORS = {
	wood = Color3.fromRGB(48, 42, 39),
	woodLight = Color3.fromRGB(74, 61, 51),
	wall = Color3.fromRGB(72, 76, 77),
	plaster = Color3.fromRGB(91, 91, 84),
	metal = Color3.fromRGB(42, 48, 51),
	cloth = Color3.fromRGB(67, 68, 71),
	glass = Color3.fromRGB(89, 111, 116),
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
	local panel = part(model, "DoorPanel", Vector3.new(width, height, 0.65), CFrame.new(x, y + height / 2, z) * CFrame.Angles(0, rotation or 0, 0), COLORS.woodLight, Enum.Material.Wood)
	model.PrimaryPart = panel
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

local function window(parent, x, y, z, width, height, rotation)
	local pane = part(parent, "CloudedWindow", Vector3.new(width, height, 0.2), CFrame.new(x, y, z) * CFrame.Angles(0, rotation or 0, 0), COLORS.glass, Enum.Material.Glass, 0.52)
	pane.CanCollide = false
	part(parent, "WindowSill", Vector3.new(width + 1, 0.35, 0.8), pane.CFrame * CFrame.new(0, -height / 2, 0), COLORS.wood, Enum.Material.Wood)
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
	window(first, -55.4, 8, -22, 11, 6, math.rad(90))
	window(first, 55.4, 8, 18, 11, 6, math.rad(90))
	drawer(inter, "EntryConsoleDrawer", -4, 0.7, -31)
	drawer(inter, "KitchenSideboardDrawer", -43, 0.7, 11)
	drawer(inter, "DiningSideboardDrawer", 42, 0.7, -29)
	battery(inter, -36, 1.9, -12)
	battery(inter, 21, 9.7, 19)
	door(inter, "FrontDoor", 0, 0.7, -39.2, 9, 13)
	stairs(first, "MainStaircase", 0, 0.7, -30, 23, 0.65, 1.6, 9, 1)

	local y2 = floorGap
	-- Leave a stairwell void above the main stairs; the stair flight reaches the
	-- second-floor landing instead of colliding with a continuous floor slab.
	part(second, "SecondFloorBoards_North", Vector3.new(112, 0.8, 8), CFrame.new(0, y2, -36), COLORS.wood, Enum.Material.WoodPlanks)
	part(second, "SecondFloorBoards_South", Vector3.new(112, 0.8, 32), CFrame.new(0, y2, 24), COLORS.wood, Enum.Material.WoodPlanks)
	part(second, "SecondFloorBoards_West", Vector3.new(50, 0.8, 40), CFrame.new(-31, y2, -12), COLORS.wood, Enum.Material.WoodPlanks)
	part(second, "SecondFloorBoards_East", Vector3.new(50, 0.8, 40), CFrame.new(31, y2, -12), COLORS.wood, Enum.Material.WoodPlanks)
	wallX(second, "FrontWall", -56, 56, y2 + 0.4, -40, height, 0, 10)
	wallX(second, "RearWall", -56, 56, y2 + 0.4, 40, height)
	wallZ(second, "WestWall", -56, -40, 40, y2 + 0.4, height)
	wallZ(second, "EastWall", 56, -40, 40, y2 + 0.4, height)
	wallZTwoDoors(second, "WestHallPartition", -8, -39, 39, y2 + 0.4, height, -20, 20, 7)
	wallZTwoDoors(second, "EastHallPartition", 8, -39, 39, y2 + 0.4, height, -20, 20, 7)
	wallX(second, "BedroomDivider", -55, -9, y2 + 0.4, 1, height, -32, 6)
	wallX(second, "BathroomDivider", 9, 55, y2 + 0.4, 1, height, 31, 6)
	furniture(second, "BedroomOneBed", -35, y2 + 0.8, -24, 15, 2.8, 9, COLORS.cloth)
	furniture(second, "BedroomTwoBed", 34, y2 + 0.8, -24, 15, 2.8, 9, COLORS.cloth)
	furniture(second, "BathroomTub", 35, y2 + 0.8, 19, 13, 2.4, 5, Color3.fromRGB(82, 91, 94))
	furniture(second, "BathroomVanity", 47, y2 + 0.8, 33, 8, 3, 3, COLORS.wood)
	local d1 = drawer(inter, "BedroomOneNightstandDrawer", -43, y2 + 0.8, -17)
	local d2 = drawer(inter, "BedroomTwoNightstandDrawer", 42, y2 + 0.8, -16)
	drawer(inter, "AtticLandingCabinetDrawer", -4, y2 + 0.8, 28)
	door(inter, "BedroomDoorOne", -8.2, y2 + 0.4, -18, 6, 13, math.rad(90))
	door(inter, "BedroomDoorTwo", 8.2, y2 + 0.4, 20, 6, 13, math.rad(90))
	window(second, -55.4, y2 + 8, 21, 12, 6, math.rad(90))
	window(second, 55.4, y2 + 8, -21, 12, 6, math.rad(90))
	lamp(second, -17, y2 + 0.8, -30, Color3.fromRGB(168, 155, 139))
	lamp(second, 17, y2 + 0.8, 30, Color3.fromRGB(141, 158, 167))
	stairs(second, "AtticStairs", 0, y2 + 0.4, 35, 27, 0.63, 1, 7, -1)

	local y3 = 34
	-- Open the attic stairwell through the floor so the upper flight is walkable.
	part(attic, "AtticFloor_North", Vector3.new(108, 0.8, 48), CFrame.new(0, y3, -16), COLORS.wood, Enum.Material.WoodPlanks)
	part(attic, "AtticFloor_West", Vector3.new(42, 0.8, 32), CFrame.new(-33, y3, 24), COLORS.wood, Enum.Material.WoodPlanks)
	part(attic, "AtticFloor_East", Vector3.new(42, 0.8, 32), CFrame.new(33, y3, 24), COLORS.wood, Enum.Material.WoodPlanks)
	-- Low eaves, exposed rafters, and cramped storage corners.
	for i = -5, 5 do
		local x = i * 9
		local beam = part(attic, "Rafter_" .. i, Vector3.new(1.2, 18, 2), CFrame.new(x, y3 + 8, 0) * CFrame.Angles(0, 0, math.rad(i < 0 and -29 or 29)), COLORS.woodLight, Enum.Material.Wood)
		beam.CanCollide = false
	end
	local pitch = math.atan(16 / 54)
	part(attic, "RoofSlope_West", Vector3.new(56.5, 1.4, 74), CFrame.new(-27, y3 + 8, 0) * CFrame.Angles(0, 0, pitch), Color3.fromRGB(36, 42, 44), Enum.Material.Slate)
	part(attic, "RoofSlope_East", Vector3.new(56.5, 1.4, 74), CFrame.new(27, y3 + 8, 0) * CFrame.Angles(0, 0, -pitch), Color3.fromRGB(36, 42, 44), Enum.Material.Slate)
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
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HouseSpawn"
	spawn.Size = Vector3.new(5, 1, 5)
	spawn.CFrame = CFrame.new(0, 0.45, -46)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = house
	return house
end

return HouseBuilder
