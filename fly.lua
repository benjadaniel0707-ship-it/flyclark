--=====================================================================
--  MENÚ DE VUELO ESTILO SUPERMAN  ·  DELTA EXECUTOR
--  Ejecuta con Execute. Se reengancha solo al respawnear.
--  >>> REEMPLAZA los IDs de MODES si quieres animaciones reales.
--=====================================================================

if not game:IsLoaded() then game.Loaded:Wait() end

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")

--// anti-duplicado
if getgenv and getgenv().FlyCleanup then pcall(getgenv().FlyCleanup) end

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	BaseSpeed  = 120,
	TurboSpeed = 300,
	Accel      = 9,
	Turn       = 16,
	FovBoost   = 15,
}

local MODES = {
	{ Name = "SUPERMAN", Pitch = -90, Roll = 0,  Anim = "", Desc = "Recto, cabeza al frente" },
	{ Name = "IRON MAN", Pitch = -70, Roll = 0,  Anim = "", Desc = "Inclinado, brazo al frente" },
	{ Name = "NINJA",    Pitch = -55, Roll = 0,  Anim = "", Desc = "Carrera aérea" },
	{ Name = "GLIDE",    Pitch = -28, Roll = 0,  Anim = "", Desc = "Planeo suave" },
	{ Name = "JETPACK",  Pitch = 0,   Roll = 0,  Anim = "", Desc = "Vertical, tipo mochila" },
	{ Name = "BARREL",   Pitch = -90, Roll = 0,  Anim = "", Spin = true, Desc = "Giro de barril" },
}

local flyEnabled, activeMode = false, 1
local tracks, currentTrack = {}, nil
local lv, ao, trail, attA, attB, loopConn
local baseFov = 70
local held = { W = false, A = false, S = false, D = false, Up = false, Down = false, Turbo = false }

local function new(c, p, parent)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(i, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i) end
local function stroke(i, c, t, tr) new("UIStroke", { Color = c, Thickness = t or 1, Transparency = tr or 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i) end
local function getRoot() local ch = player.Character return ch and ch:FindFirstChild("HumanoidRootPart") end
local function getHum() local ch = player.Character return ch and ch:FindFirstChildOfClass("Humanoid") end

---------------------------------------------------------------------
-- INTERFAZ
---------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "FlyMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local toggleBtn = new("TextButton", {
	Size = UDim2.fromOffset(150, 44), Position = UDim2.new(0.5, -75, 1, -70),
	BackgroundColor3 = Color3.fromRGB(12, 16, 28), BackgroundTransparency = 0.15,
	Text = "VUELO  [Q]", Font = Enum.Font.GothamBold, TextSize = 15,
	TextColor3 = Color3.fromRGB(120, 200, 255), AutoButtonColor = false,
}, gui)
corner(toggleBtn, 10) stroke(toggleBtn, Color3.fromRGB(60, 140, 255), 1.5, 0.3)

local panel = new("Frame", {
	Size = UDim2.fromOffset(320, 470), Position = UDim2.new(0.5, -160, 0.5, -235),
	BackgroundColor3 = Color3.fromRGB(10, 13, 22), BackgroundTransparency = 0.06, Visible = false,
}, gui)
corner(panel, 14) stroke(panel, Color3.fromRGB(50, 120, 230), 1.5, 0.2)

new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1,
	Text = "MODOS DE VUELO", Font = Enum.Font.GothamBlack, TextSize = 18,
	TextColor3 = Color3.fromRGB(235, 245, 255),
}, panel)

local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -40, 0, 8),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = "X",
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
	AutoButtonColor = false,
}, panel)
corner(closeBtn, 8)

local list = new("ScrollingFrame", {
	Size = UDim2.new(1, -28, 1, -150), Position = UDim2.fromOffset(14, 50),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
	ScrollBarImageColor3 = Color3.fromRGB(60, 140, 255), CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)

local modeButtons = {}
local function refreshButtons()
	for i, b in ipairs(modeButtons) do
		local on = (i == activeMode)
		TweenService:Create(b, TweenInfo.new(0.15), {
			BackgroundColor3 = on and Color3.fromRGB(35, 95, 190) or Color3.fromRGB(18, 23, 36),
		}):Play()
		b.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(150, 165, 190)
	end
end

for i, m in ipairs(MODES) do
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, (i - 1) * 58),
		BackgroundColor3 = Color3.fromRGB(18, 23, 36), Text = "", AutoButtonColor = false,
	}, list)
	corner(b, 10)
	new("TextLabel", {
		Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(12, 8),
		BackgroundTransparency = 1, Text = i .. ". " .. m.Name, Font = Enum.Font.GothamBold,
		TextSize = 14, TextColor3 = Color3.fromRGB(230, 240, 255), TextXAlignment = Enum.TextXAlignment.Left,
	}, b)
	new("TextLabel", {
		Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(12, 28),
		BackgroundTransparency = 1, Text = m.Desc, Font = Enum.Font.Gotham, TextSize = 11,
		TextColor3 = Color3.fromRGB(120, 135, 160), TextXAlignment = Enum.TextXAlignment.Left,
	}, b)
	modeButtons[i] = b
end

-- Fila de velocidad + estela
local bar = new("Frame", {
	Size = UDim2.new(1, -28, 0, 38), Position = UDim2.new(0, 14, 1, -96),
	BackgroundColor3 = Color3.fromRGB(16, 21, 34), BackgroundTransparency = 0.1,
}, panel)
corner(bar, 9)

local function mkBtn(txt, x, parent, cb)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(38, 26), Position = UDim2.fromOffset(x, 6),
		BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = txt, Font = Enum.Font.GothamBold,
		TextSize = 15, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
	}, parent)
	corner(b, 6)
	b.MouseButton1Click:Connect(cb)
	return b
end

local speedLabel = new("TextLabel", {
	Size = UDim2.fromOffset(90, 26), Position = UDim2.fromOffset(48, 6),
	BackgroundTransparency = 1, Text = "VEL: 120", Font = Enum.Font.GothamBold,
	TextSize = 12, TextColor3 = Color3.fromRGB(140, 210, 255),
}, bar)

local function setSpeed(v)
	CONFIG.BaseSpeed = math.clamp(v, 50, 500)
	CONFIG.TurboSpeed = CONFIG.BaseSpeed * 2.5
	speedLabel.Text = "VEL: " .. CONFIG.BaseSpeed
end
mkBtn("-", 6, bar, function() setSpeed(CONFIG.BaseSpeed - 20) end)
mkBtn("+", 144, bar, function() setSpeed(CONFIG.BaseSpeed + 20) end)

local trailBtn = mkBtn("ESTELA", 190, bar, function() end)
trailBtn.Size = UDim2.fromOffset(96, 26)
trailBtn.TextSize = 11
local trailOn = true
trailBtn.MouseButton1Click:Connect(function()
	trailOn = not trailOn
	trailBtn.TextColor3 = trailOn and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 110, 110)
	if trail then trail.Enabled = trailOn end
end)

new("TextLabel", {
	Size = UDim2.new(1, -28, 0, 34), Position = UDim2.new(0, 14, 1, -50),
	BackgroundTransparency = 1, Text = "WASD / pad  ·  Ctrl turbo  ·  Q salir",
	Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(110, 125, 150), TextWrapped = true,
}, panel)

-- Controles táctiles
local touch = new("Frame", {
	Size = UDim2.fromOffset(180, 180), Position = UDim2.new(0, 20, 1, -230),
	BackgroundTransparency = 1, Visible = UserInputService.TouchEnabled,
}, gui)

local function touchBtn(txt, pos, key)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(54, 54), Position = pos,
		BackgroundColor3 = Color3.fromRGB(20, 30, 50), BackgroundTransparency = 0.25,
		Text = txt, Font = Enum.Font.GothamBold, TextSize = 20,
		TextColor3 = Color3.fromRGB(160, 210, 255), AutoButtonColor = false,
	}, touch)
	corner(b, 12) stroke(b, Color3.fromRGB(60, 140, 255), 1.5, 0.4)
	b.MouseButton1Down:Connect(function() held[key] = true end)
	b.MouseButton1Up:Connect(function() held[key] = false end)
	b.MouseLeave:Connect(function() held[key] = false end)
	return b
end

touchBtn("▲", UDim2.fromOffset(63, 0), "W")
touchBtn("◀", UDim2.fromOffset(0, 63), "A")
touchBtn("▼", UDim2.fromOffset(63, 126), "S")
touchBtn("▶", UDim2.fromOffset(126, 63), "D")

local side = new("Frame", {
	Size = UDim2.fromOffset(60, 180), Position = UDim2.new(1, -80, 1, -230),
	BackgroundTransparency = 1, Visible = UserInputService.TouchEnabled,
}, gui)

local function sideBtn(txt, y, key)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(58, 54), Position = UDim2.fromOffset(0, y),
		BackgroundColor3 = Color3.fromRGB(20, 30, 50), BackgroundTransparency = 0.25,
		Text = txt, Font = Enum.Font.GothamBold, TextSize = 18,
		TextColor3 = Color3.fromRGB(160, 210, 255), AutoButtonColor = false,
	}, side)
	corner(b, 12) stroke(b, Color3.fromRGB(60, 140, 255), 1.5, 0.4)
	b.MouseButton1Down:Connect(function() held[key] = true end)
	b.MouseButton1Up:Connect(function() held[key] = false end)
	b.MouseLeave:Connect(function() held[key] = false end)
end

sideBtn("↑", 0, "Up")
sideBtn("↓", 63, "Down")
sideBtn("»", 126, "Turbo")

---------------------------------------------------------------------
-- VUELO
---------------------------------------------------------------------
local function stopTrack()
	if currentTrack then currentTrack:Stop(0.15) currentTrack = nil end
end

local function setMode(i)
	if not MODES[i] then return end
	activeMode = i
	stopTrack()
	if tracks[i] then tracks[i]:Play(0.2) currentTrack = tracks[i] end
	refreshButtons()
end

local function activate()
	local root, hum = getRoot(), getHum()
	if not root or not hum or flyEnabled then return end
	flyEnabled = true

	hum.AutoRotate = false
	hum:ChangeState(Enum.HumanoidStateType.Physics)
	baseFov = workspace.CurrentCamera.FieldOfView
	TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.4), { FieldOfView = baseFov + CONFIG.FovBoost }):Play()

	local a1 = new("Attachment", { Name = "FlyAttach" }, root)
	lv = new("LinearVelocity", {
		Attachment0 = a1, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
		MaxForce = math.huge, VectorVelocity = Vector3.zero,
	}, root)

	local a2 = new("Attachment", { Name = "FlyOrient" }, root)
	ao = new("AlignOrientation", {
		Attachment0 = a2, Mode = Enum.OrientationAlignmentMode.OneAttachment,
		MaxTorque = 1e6, Responsiveness = 35, CFrame = root.CFrame.Rotation,
	}, root)

	attA = new("Attachment", { Position = Vector3.new(0.7, 0.4, 0) }, root)
	attB = new("Attachment", { Position = Vector3.new(-0.7, -0.4, 0) }, root)
	trail = new("Trail", {
		Attachment0 = attA, Attachment1 = attB, Lifetime = 0.45, MinLength = 0.1,
		LightEmission = 1, Enabled = trailOn,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 180, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 90, 220)),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1),
		}),
	}, root)

	tracks = {}
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
	if animator then
		for i, m in ipairs(MODES) do
			if m.Anim ~= "" then
				local ok, t = pcall(function()
					local a = Instance.new("Animation")
					a.AnimationId = m.Anim
					local tr = animator:LoadAnimation(a)
					tr.Priority = Enum.AnimationPriority.Action4
					tr.Looped = true
					return tr
				end)
				tracks[i] = ok and t or nil
			end
		end
	end
	setMode(activeMode)

	loopConn = RunService.Heartbeat:Connect(function(dt)
		local r, h = getRoot(), getHum()
		if not r or not h or not flyEnabled then return end
		if h:GetState() ~= Enum.HumanoidStateType.Physics then
			h:ChangeState(Enum.HumanoidStateType.Physics)
		end

		local cam = workspace.CurrentCamera
		local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
		local dir = Vector3.zero
		if held.W then dir += look end
		if held.S then dir -= look end
		if held.D then dir += right end
		if held.A then dir -= right end
		if held.Up then dir += Vector3.yAxis end
		if held.Down then dir -= Vector3.yAxis end

		local speed = held.Turbo and CONFIG.TurboSpeed or CONFIG.BaseSpeed
		local target = dir.Magnitude > 0 and dir.Unit * speed or Vector3.zero
		lv.VectorVelocity = lv.VectorVelocity:Lerp(target, math.clamp(CONFIG.Accel * dt, 0, 1))

		local m = MODES[activeMode]
		local roll = m.Roll + (m.Spin and (tick() * 400) % 360 or 0)
		local face = dir.Magnitude > 0.05 and dir.Unit or lv.VectorVelocity.Unit
		if face.Magnitude > 0.05 then
			local goal = CFrame.lookAt(Vector3.zero, face) * CFrame.Angles(math.rad(m.Pitch), 0, math.rad(roll))
			ao.CFrame = ao.CFrame:Lerp(goal, math.clamp(CONFIG.Turn * dt, 0, 1))
		end
	end)
end

local function deactivate()
	if not flyEnabled then return end
	flyEnabled = false
	if loopConn then loopConn:Disconnect() loopConn = nil end
	stopTrack() tracks = {}
	if lv then lv:Destroy() lv = nil end
	if ao then ao:Destroy() ao = nil end
	if trail then trail:Destroy() trail = nil end
	if attA then attA:Destroy() end
	if attB then attB:Destroy() end

	local h, r = getHum(), getRoot()
	if h then h.AutoRotate = true h:ChangeState(Enum.HumanoidStateType.Freefall) end
	if r then
		for _, n in ipairs({ "FlyAttach", "FlyOrient" }) do
			local a = r:FindFirstChild(n)
			if a then a:Destroy() end
		end
	end
	if workspace.CurrentCamera then
		TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.35), { FieldOfView = baseFov }):Play()
	end
end

local function toggleFly()
	if flyEnabled then deactivate() else activate() end
end

---------------------------------------------------------------------
-- CONEXIONES
---------------------------------------------------------------------
closeBtn.MouseButton1Click:Connect(function() panel.Visible = false end)
toggleBtn.MouseButton1Click:Connect(toggleFly)

for i, b in ipairs(modeButtons) do
	b.MouseButton1Click:Connect(function()
		if flyEnabled then setMode(i) else activeMode = i refreshButtons() end
	end)
end

refreshButtons()

local map = {
	[Enum.KeyCode.W] = "W", [Enum.KeyCode.A] = "A", [Enum.KeyCode.S] = "S", [Enum.KeyCode.D] = "D",
	[Enum.KeyCode.Space] = "Up", [Enum.KeyCode.LeftShift] = "Down", [Enum.KeyCode.LeftControl] = "Turbo",
}

local uiConns = {}
table.insert(uiConns, UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q then
		toggleFly()
	elseif input.KeyCode == Enum.KeyCode.F then
		panel.Visible = not panel.Visible
	elseif map[input.KeyCode] then
		held[map[input.KeyCode]] = true
	else
		local n = tonumber(input.KeyCode.Name:match("^%d$") or "")
		if n and MODES[n] then
			if flyEnabled then setMode(n) else activeMode = n refreshButtons() end
		end
	end
end))

table.insert(uiConns, UserInputService.InputEnded:Connect(function(input)
	if map[input.KeyCode] then held[map[input.KeyCode]] = false end
end))

local charConns = {}
table.insert(charConns, player.CharacterAdded:Connect(function()
	deactivate()
	for k in pairs(held) do held[k] = false end
end))
table.insert(charConns, player.CharacterRemoving:Connect(deactivate))

---------------------------------------------------------------------
-- LIMPIEZA GLOBAL
---------------------------------------------------------------------
getgenv().FlyCleanup = function()
	pcall(deactivate)
	for _, c in ipairs(uiConns) do c:Disconnect() end
	for _, c in ipairs(charConns) do c:Disconnect() end
	if gui then gui:Destroy() end
	getgenv().FlyCleanup = nil
end
