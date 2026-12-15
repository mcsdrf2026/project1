-- Local flashlight lighting and compact HUD; battery charge remains server-owned.
-- Rojo mapping: this LocalScript -> StarterPlayer/StarterPlayerScripts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

-- The compact horror HUD handles the only Tool; hide Roblox's old hotbar icon.
task.spawn(function()
	for _ = 1, 5 do
		if pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end) then return end
		task.wait(0.5)
	end
end)

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local remote = ReplicatedStorage:WaitForChild(Config.RemoteFolderName):WaitForChild(Config.RemoteName)
local state = { charge = Config.StartingCharge, batteries = 0, hasFlashlight = false, flashlightOn = false }
local localBeamAnchor
local localBeamSpot
local localNearFill

local function setLocalBeamEnabled(enabled)
	if localBeamSpot then localBeamSpot.Enabled = enabled end
	if localNearFill then localNearFill.Enabled = enabled end
end

local function ensureLocalBeam()
	if localBeamAnchor then return end
	localBeamAnchor = Instance.new("Part")
	localBeamAnchor.Name = "LocalFlashlightEmitter"
	localBeamAnchor.Size = Vector3.new(0.1, 0.1, 0.1)
	localBeamAnchor.Transparency = 1
	localBeamAnchor.Anchored = true
	localBeamAnchor.CanCollide = false
	localBeamAnchor.CanTouch = false
	localBeamAnchor.CanQuery = false
	localBeamAnchor.CastShadow = false
	localBeamAnchor.Parent = workspace

	localBeamSpot = Instance.new("SpotLight")
	localBeamSpot.Name = "LocalFlashlightBeam"
	localBeamSpot.Face = Enum.NormalId.Front
	localBeamSpot.Range = Config.FlashlightRange
	localBeamSpot.Brightness = Config.FlashlightBrightness
	localBeamSpot.Angle = Config.FlashlightAngle
	localBeamSpot.Color = Color3.fromRGB(218, 229, 226)
	localBeamSpot.Shadows = true
	localBeamSpot.Enabled = false
	localBeamSpot.Parent = localBeamAnchor

	localNearFill = Instance.new("PointLight")
	localNearFill.Name = "LocalFlashlightNearFill"
	localNearFill.Range = Config.FlashlightNearFillRange
	localNearFill.Brightness = Config.FlashlightNearFillBrightness
	localNearFill.Color = localBeamSpot.Color
	localNearFill.Shadows = false
	localNearFill.Enabled = false
	localNearFill.Parent = localBeamAnchor
end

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
title.Text = "ФОНАРИК  ·  НЕ НАЙДЕН"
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

local hint = Instance.new("TextLabel")
hint.Name = "FlashlightHint"
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 1, -22)
hint.Size = UDim2.fromOffset(390, 24)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.GothamMedium
hint.TextSize = 13
hint.TextColor3 = Color3.fromRGB(194, 204, 205)
hint.TextStrokeColor3 = Color3.fromRGB(5, 8, 10)
hint.TextStrokeTransparency = 0.38
hint.Text = "Нажмите F, чтобы использовать фонарик"
hint.Visible = false
hint.Parent = screen

local function renderState()
	local ratio = math.clamp(state.charge / Config.MaximumCharge, 0, 1)
	fill.Size = UDim2.fromScale(ratio, 1)
	fill.BackgroundColor3 = ratio < 0.18 and Color3.fromRGB(154, 91, 77) or Color3.fromRGB(170, 187, 169)
	local status = not state.hasFlashlight and "НЕ НАЙДЕН" or (state.flashlightOn and "ВКЛ" or "ВЫКЛ")
	title.Text = string.format("ФОНАРИК  ·  %s  ·  %d%%", status, math.floor(state.charge + 0.5))
	count.Text = string.format("E — взаимодействовать     Найдено батарей: %d", state.batteries)
	touchToggle.Text = not state.hasFlashlight and "НАЙТИ ФОНАРИК" or (state.flashlightOn and "ВЫКЛЮЧИТЬ" or "ФОНАРЬ")
	hint.Visible = state.hasFlashlight
	hint.Text = state.flashlightOn and "Нажмите F, чтобы выключить фонарик" or "Нажмите F, чтобы использовать фонарик"
end

local function requestToggle()
	if state.hasFlashlight then remote:FireServer("ToggleFlashlight") end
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
	state.hasFlashlight = payload.hasFlashlight == true
	state.flashlightOn = payload.flashlightOn == true
	renderState()
	setLocalBeamEnabled(state.hasFlashlight and state.flashlightOn)
end)

remote:FireServer("ClientReady")

local nextAimUpdate = 0
RunService.RenderStepped:Connect(function()
	if not state.hasFlashlight or not state.flashlightOn then
		setLocalBeamEnabled(false)
		return
	end
	local character = player.Character
	local tool = character and character:FindFirstChild(Config.FlashlightToolName)
	local muzzle = tool and tool:FindFirstChild("BeamOrigin", true)
	if not muzzle or not muzzle:IsA("Attachment") then
		setLocalBeamEnabled(false)
		return
	end
	ensureLocalBeam()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local direction = camera.CFrame.LookVector
	local up = math.abs(direction:Dot(Vector3.yAxis)) > 0.98 and Vector3.zAxis or Vector3.yAxis
	localBeamAnchor.CFrame = CFrame.lookAt(muzzle.WorldPosition, muzzle.WorldPosition + direction, up)
	setLocalBeamEnabled(true)
	-- The local beam follows the current camera immediately; the server beam
	-- remains the replicated visual for other players and stays battery-authoritative.
	local replicatedBeam = tool:FindFirstChild("FlashlightBeam", true)
	local replicatedFill = tool:FindFirstChild("FlashlightNearFill", true)
	if replicatedBeam and replicatedBeam:IsA("Light") then replicatedBeam.Enabled = false end
	if replicatedFill and replicatedFill:IsA("Light") then replicatedFill.Enabled = false end
	local now = os.clock()
	if now < nextAimUpdate then return end
	nextAimUpdate = now + Config.FlashlightAimInterval
	remote:FireServer("AimFlashlight", direction)
end)

renderState()
