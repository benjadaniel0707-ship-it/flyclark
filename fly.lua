local P = game:GetService("Players")
local R = game:GetService("RunService")
local plr = P.LocalPlayer

local sheet = {
	idle  = 105615965391929,
	walk  = 132359763739846,
	run   = 102395666091912,
	jump  = 125759104424231,
	fall  = 114894735088933,
	climb = 139712632411464,
	swim  = 73293817715118,
}

local prio = {
	idle  = Enum.AnimationPriority.Idle,
	walk  = Enum.AnimationPriority.Movement,
	run   = Enum.AnimationPriority.Movement,
	climb = Enum.AnimationPriority.Movement,
	swim  = Enum.AnimationPriority.Movement,
	jump  = Enum.AnimationPriority.Action,
	fall  = Enum.AnimationPriority.Action,
}

local alias = {
	Idle1 = "idle", Idle2 = "idle",
	WalkAnim = "walk", RunAnim = "run",
	JumpAnim = "jump", FallAnim = "fall",
	ClimbAnim = "climb", Swim = "swim", SwimIdle = "swim",
}

local pack, hum, anim = {}, nil, nil
local live, held, conns, hook = false, nil, {}, nil

local function drain(list)
	for i = #list, 1, -1 do
		pcall(function() list[i]:Disconnect() end)
		list[i] = nil
	end
end

local function build()
	for k, id in next, sheet do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		local t = anim:LoadAnimation(a)
		t.Looped = (k ~= "jump" and k ~= "fall")
		t.Priority = prio[k]
		pack[k] = t
	end
end

local function run(k, fade)
	if held == k then return end
	held = k
	local t = pack[k]
	if not t then return end
	for ok, ot in next, pack do
		if ok ~= k and ot.IsPlaying then ot:Stop(fade) end
	end
	t:Play(fade)
end

local function read()
	if not hum or hum.Health <= 0 or not hum.Parent then return nil end
	local s = hum:GetState()
	if s == Enum.HumanoidStateType.Climbing then return "climb" end
	if s == Enum.HumanoidStateType.Swimming then return "swim" end
	if hum.FloorMaterial == Enum.Material.Air then
		local y = hum.RootPart and hum.RootPart.AssemblyLinearVelocity.Y or 0
		return y > 2 and "jump" or "fall"
	end
	if hum.MoveDirection.Magnitude > 0.1 then
		return hum.WalkSpeed >= 20 and "run" or "walk"
	end
	return "idle"
end

local function unmount()
	live = false
	if hook then hook:Disconnect() hook = nil end
	drain(conns)
	for _, t in next, pack do pcall(function() t:Stop(0.15) end) end
	table.clear(pack)
	if hum and hum.Parent then
		local old = hum.Parent:FindFirstChild("Animate")
		if old then old.Disabled = false end
	end
	hum, anim, held = nil, nil, nil
end

local function mount(char)
	unmount()
	local h = char:WaitForChild("Humanoid", 10)
	if not h then return end
	if h.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[anim] el pack es R15, tu avatar es R6")
		return
	end
	local a = h:FindFirstChildOfClass("Animator") or Instance.new("Animator", h)
	hum, anim = h, a

	local old = char:FindFirstChild("Animate")
	if old then old.Disabled = true end

	build()
	for _, t in next, a:GetPlayingAnimationTracks() do t:Stop(0.1) end
	live = true

	hook = a.AnimationPlayed:Connect(function(track)
		local nm = track.Animation and track.Animation.Name
		local k = nm and alias[nm]
		if not k then return end
		if track == pack[k] then return end
		track:Stop(0.1)
		if held == k and pack[k] and pack[k].IsPlaying then return end
		held = nil
		run(k, 0.1)
	end)

	conns[#conns + 1] = R.Heartbeat:Connect(function()
		if not live then return end
		local k = read()
		if k then run(k, 0.15) end
	end)
end

local btn
local function boot()
	if btn then return end
	local ui = Instance.new("ScreenGui")
	ui.Name = "spx"
	ui.ResetOnSpawn = false
	ui.IgnoreGuiInset = true
	ui.Parent = plr:WaitForChild("PlayerGui")

	btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(52, 52)
	btn.Position = UDim2.new(1, -68, 1, -110)
	btn.BackgroundColor3 = Color3.fromRGB(20, 34, 78)
	btn.BackgroundTransparency = 0.15
	btn.Text = "S"
	btn.Font = Enum.Font.GothamBlack
	btn.TextSize = 24
	btn.TextColor3 = Color3.fromRGB(255, 210, 70)
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Parent = ui
	Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

	btn.MouseButton1Click:Connect(function()
		if live then unmount() else
			btn.TextColor3 = Color3.fromRGB(120, 120, 120)
			mount(plr.Character)
		end
	end)

	game:GetService("UserInputService").InputBegan:Connect(function(i, gp)
		if gp then return end
		if i.KeyCode == Enum.KeyCode.H then
			if live then unmount() else mount(plr.Character) end
		end
	end)

	P.LocalPlayer.CharacterAdded:Connect(function(c)
		held = nil
		if live then mount(c) end
	end)

	_G.superAnimOff = function()
		unmount()
		if ui then ui:Destroy() end
		btn =
