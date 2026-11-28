-- Client-only: HUD, explosion feedback, camera shake, and cannon input.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = Workspace.CurrentCamera

-- HUD

local gui = Instance.new("ScreenGui")
gui.Name = "DestructionHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function makeLabel(name, anchor, position, size)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = anchor
	label.Position = position
	label.Size = size
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	label.BackgroundTransparency = 0.35
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = ""
	label.Parent = gui
	return label
end

local timerLabel = makeLabel("Timer", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 10), UDim2.new(0, 220, 0, 44))
local messageLabel = makeLabel("Message", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 60), UDim2.new(0, 460, 0, 32))
local statsLabel = makeLabel("Stats", Vector2.new(0, 1), UDim2.new(0, 10, 1, -10), UDim2.new(0, 360, 0, 36))

Remotes.RoundUpdated.OnClientEvent:Connect(function(phase, message, seconds)
	messageLabel.Text = message
	if seconds and seconds > 0 then
		local s = math.floor(seconds)
		timerLabel.Text = string.format("%d:%02d", math.floor(s / 60), s % 60)
	else
		timerLabel.Text = ""
	end
end)

Remotes.StatsUpdated.OnClientEvent:Connect(function(data)
	statsLabel.Text = string.format("DNA %d  |  Mutation Lv %d  |  Destruction %d",
		data.DNA, data.Level, data.Destruction)
end)

-- Camera shake

local shakeStrength = 0
local shakeUntil = 0

local function startShake(strength, duration)
	shakeStrength = math.max(shakeStrength, strength)
	shakeUntil = math.max(shakeUntil, os.clock() + duration)
end

RunService:BindToRenderStep("ExplosionShake", Enum.RenderPriority.Camera.Value + 1, function()
	local remaining = shakeUntil - os.clock()
	if remaining <= 0 then
		shakeStrength = 0
		return
	end
	local amount = shakeStrength * math.clamp(remaining * 2, 0, 1)
	camera.CFrame = camera.CFrame * CFrame.new(
		(math.random() - 0.5) * amount,
		(math.random() - 0.5) * amount,
		0
	)
end)

-- Explosion feedback (the engine's Explosion instance handles the main visuals)

Remotes.ExplosionFx.OnClientEvent:Connect(function(position, radius)
	local ring = Instance.new("Part")
	ring.Name = "ShockwaveFx"
	ring.Shape = Enum.PartType.Ball
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 180, 90)
	ring.Transparency = 0.3
	ring.Size = Vector3.new(2, 2, 2)
	ring.Position = position
	ring.Parent = Workspace

	TweenService:Create(
		ring,
		TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(radius * 2.4, radius * 2.4, radius * 2.4), Transparency = 1 }
	):Play()
	Debris:AddItem(ring, 0.6)

	local distance = (camera.CFrame.Position - position).Magnitude
	local influence = math.clamp(1 - distance / (radius * 5), 0, 1)
	if influence > 0 then
		startShake(influence * 1.5, 0.5)
	end
end)

-- Cannon input: when the Cannon tool is equipped, clicking sends the aim point to the server

local function hookTool(child)
	if not child:IsA("Tool") or child.Name ~= "Cannon" then return end
	child.Activated:Connect(function()
		Remotes.FireCannon:FireServer(mouse.Hit.Position)
	end)
end

local function onCharacter(character)
	character.ChildAdded:Connect(hookTool)
	for _, child in ipairs(character:GetChildren()) do
		hookTool(child)
	end
end

if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)
