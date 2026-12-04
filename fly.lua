--// SUPERMAN FLY - R15 y R6 - PC
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

--================ CONFIGURACIÓN ================--
local ID_VOLAR_QUIETO = 0   -- animación de flotar/idle (ID de asset)
local ID_VOLAR_RAPIDO = 0   -- animación de volar en movimiento (ID de asset)
local VELOCIDAD = 80        -- velocidad normal
local MULT_SHIFT = 2.5      -- multiplicador al mantener Shift
local TECLA_TOGGLE = Enum.KeyCode.F
local INCLINACION = 70      -- grados de inclinación si NO hay animación cargada
--===============================================--

local volando = false
local char, hum, root, animator
local bv, bg, conexion
local trackQuieto, trackRapido

--// GUI
local gui = Instance.new("ScreenGui")
gui.Name = "SupermanGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local boton = Instance.new("TextButton")
boton.Size = UDim2.new(0, 160, 0, 50)
boton.Position = UDim2.new(0, 20, 0.5, -25)
boton.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
boton.TextColor3 = Color3.new(1, 1, 1)
boton.Font = Enum.Font.GothamBold
boton.TextSize = 20
boton.Text = "Superman: OFF"
boton.Parent = gui
Instance.new("UICorner", boton).CornerRadius = UDim.new(0, 10)

local function cargarAnim(id)
	if not id or id == 0 or not animator then return nil end
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://" .. tostring(id)
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if ok and track then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action4
		return track
	end
	return nil
end

local function actualizarChar()
	char = player.Character
	if not char then return false end
	hum = char:FindFirstChildOfClass("Humanoid")
	root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root then return false end
	animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	return true
end

local function apagar()
	volando = false
	if conexion then conexion:Disconnect() conexion = nil end
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
	if trackQuieto then trackQuieto:Stop() trackQuieto = nil end
	if trackRapido then trackRapido:Stop() trackRapido = nil end
	if hum and hum.Parent then
		hum.PlatformStand = false
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	if char and char:FindFirstChild("Animate") then
		char.Animate.Disabled = false
	end
	boton.Text = "Superman: OFF"
	boton.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
end

local function encender()
	if not actualizarChar() then return end
	volando = true

	if char:FindFirstChild("Animate") then
		char.Animate.Disabled = true
	end
	for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
		t:Stop()
	end

	hum.PlatformStand = true

	bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
	bv.Velocity = Vector3.zero
	bv.Parent = root

	bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	bg.P = 15000
	bg.D = 500
	bg.CFrame = root.CFrame
	bg.Parent = root

	-- Las animaciones R15 no funcionan en R6 (y viceversa).
	-- Si el ID no es del rig correcto, simplemente no carga y usa la inclinación.
	trackQuieto = cargarAnim(ID_VOLAR_QUIETO)
	trackRapido =
