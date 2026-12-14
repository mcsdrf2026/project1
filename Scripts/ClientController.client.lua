-- Local flashlight lighting and compact HUD; battery charge remains server-owned.
-- Rojo mapping: this LocalScript -> StarterPlayer/StarterPlayerScripts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local remote = ReplicatedStorage:WaitForChild(Config.RemoteFolderName):WaitForChild(Config.RemoteName)
local state = { charge = Config.StartingCharge, batteries = 0, flashlightOn = false }

local screen = Instance.new("ScreenGui")
screen.Name = "HouseHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = false
screen.DisplayOrder = 20
screen.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "FlashlightPanel"
panel.AnchorPoint = Vector2.new(0, 1)
panel.Position = UDim2.new(0, 24, 1, -26)
panel.Size = UDim2.fromOffset(248, 84)
panel.BackgroundColor3 = Color3.fromRGB(12, 16, 18)
panel.BackgroundTransparency = 0.19
panel.BorderSizePixel = 0
panel.Parent = screen
local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 5); corner.Parent = panel
local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(119, 137, 142); stroke.Transparency = 0.62; stroke.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 8)
title.Size = UDim2.new(1, -28, 0, 24)
title.Font = Enum.Font.GothamMedium
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(203, 213, 214)
title.Text = "ФОНАРЬ  ·  ВЫКЛ"
title.Parent = panel

local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(14, 39)
track.Size = UDim2.new(1, -28, 0, 9)
track.BackgroundColor3 = Color3.fromRGB(43, 49, 51)
track.BorderSizePixel = 0
track.Parent = panel
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0.72, 1)
fill.BackgroundColor3 = Color3.fromRGB(170, 187, 169)
fill.BorderSizePixel = 0
fill.Parent = track

local count = Instance.new("TextLabel")
count.BackgroundTransparency = 1
count.Position = UDim2.fromOffset(14, 54)
count.Size = UDim2.new(1, -28, 0, 20)
count.Font = Enum.Font.Gotham
count.TextSize = 12
count.TextXAlignment = Enum.TextXAlignment.Left
count.TextColor3 = Color3.fromRGB(150, 163, 165)
count.Text = "E — взаимодействовать     Найдено батарей: 0"
count.Parent = panel

local touchToggle = Instance.new("TextButton")
touchToggle.Name = "TouchFlashlightToggle"
touchToggle.AnchorPoint = Vector2.new(1, 1)
touchToggle.Position = UDim2.new(1, -24, 1, -26)
touchToggle.Size = UDim2.fromOffset(118, 48)
touchToggle.BackgroundColor3 = Color3.fromRGB(18, 23, 25)
touchToggle.BackgroundTransparency = 0.15
touchToggle.TextColor3 = Color3.fromRGB(210, 218, 218)
touchToggle.Text = "ФОНАРЬ"
touchToggle.TextSize = 13
touchToggle.Font = Enum.Font.GothamMedium
touchToggle.Visible = game:GetService("UserInputService").TouchEnabled
touchToggle.Parent = screen
local touchCorner = Instance.new("UICorner"); touchCorner.CornerRadius = UDim.new(0, 5); touchCorner.Parent = touchToggle

local flashlightModel = Instance.new("Model")
flashlightModel.Name = "LocalFlashlight"
local body = Instance.new("Part")
body.Name = "FlashlightBody"
body.Size = Vector3.new(0.24, 0.24, 0.86)
body.Material = Enum.Material.Metal
body.Color = Color3.fromRGB(34, 39, 41)
body.Anchored = true
body.CanCollide = false
body.CanTouch = false
body.CanQuery = false
body.CastShadow = false
body.Parent = flashlightModel
flashlightModel.PrimaryPart = body

local function viewPart(name, size, offset, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = offset
	part.Material = material
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = flashlightModel
	return part
end

viewPart("Grip", Vector3.new(0.16, 0.29, 0.27), CFrame.new(0, -0.2, 0.18), Color3.fromRGB(25, 29, 31), Enum.Material.Rubber)
viewPart("Lens", Vector3.new(0.25, 0.25, 0.06), CFrame.new(0, 0, -0.45), Color3.fromRGB(159, 178, 176), Enum.Material.Glass)

local lampPart = Instance.new("Part")
lampPart.Name = "LocalFlashlightEmitter"
lampPart.Size = Vector3.new(0.08, 0.08, 0.08)
lampPart.CFrame = CFrame.new(0, 0, -0.47)
lampPart.Transparency = 1
lampPart.Anchored = true
lampPart.CanCollide = false
lampPart.CanTouch = false
lampPart.CanQuery = false
lampPart.CastShadow = false
lampPart.Parent = flashlightModel
local spot = Instance.new("SpotLight")
spot.Name = "FlashlightBeam"
spot.Face = Enum.NormalId.Front
spot.Range = Config.FlashlightRange
spot.Brightness = Config.FlashlightBrightness
spot.Angle = Config.FlashlightAngle
spot.Shadows = true
spot.Color = Color3.fromRGB(218, 229, 226)
spot.Enabled = false
spot.Parent = lampPart

local function renderState()
	local ratio = math.clamp(state.charge / Config.MaximumCharge, 0, 1)
	fill.Size = UDim2.fromScale(ratio, 1)
	fill.BackgroundColor3 = ratio < 0.18 and Color3.fromRGB(154, 91, 77) or Color3.fromRGB(170, 187, 169)
	title.Text = string.format("ФОНАРЬ  ·  %s  ·  %d%%", state.flashlightOn and "ВКЛ" or "ВЫКЛ", math.floor(state.charge + 0.5))
	count.Text = string.format("E — взаимодействовать     Найдено батарей: %d", state.batteries)
	spot.Enabled = state.flashlightOn and state.charge > 0
	touchToggle.Text = state.flashlightOn and "ВЫКЛЮЧИТЬ" or "ФОНАРЬ"
end

local function requestToggle()
	remote:FireServer("ToggleFlashlight")
end

ContextActionService:BindAction("HorrorFlashlightToggle", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then requestToggle() end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
touchToggle.Activated:Connect(requestToggle)

remote.OnClientEvent:Connect(function(payload)
	if typeof(payload) ~= "table" or payload.kind ~= "State" then return end
	state.charge = math.clamp(tonumber(payload.charge) or 0, 0, Config.MaximumCharge)
	state.batteries = math.max(0, math.floor(tonumber(payload.batteries) or 0))
	state.flashlightOn = payload.flashlightOn == true
	renderState()
end)

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if camera then
		if flashlightModel.Parent ~= camera then flashlightModel.Parent = camera end
		flashlightModel:PivotTo(camera.CFrame * CFrame.new(0.48, -0.42, -0.95))
	end
end)

renderState()
