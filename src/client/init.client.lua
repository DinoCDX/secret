-- Client-only: HUD, explosion feedback, item and cannon input, rocket-jump launches, and the upgrade reel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Effects = require(script.Effects)
local SlotMachine = require(script.SlotMachine)

local player = Players.LocalPlayer
local mouse = player:GetMouse()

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
local statsLabel = makeLabel("Stats", Vector2.new(0, 1), UDim2.new(0, 10, 1, -10), UDim2.new(0, 460, 0, 36))

Remotes.RoundUpdated.OnClientEvent:Connect(function(_, message, seconds)
	messageLabel.Text = message
	if seconds and seconds > 0 then
		local s = math.floor(seconds)
		timerLabel.Text = string.format("%d:%02d", math.floor(s / 60), s % 60)
	else
		timerLabel.Text = ""
	end
end)

Remotes.StatsUpdated.OnClientEvent:Connect(function(data)
	local m = data.Multipliers
	statsLabel.Text = string.format(
		"Destruction %d  |  SPD x%.2f  JMP x%.2f  RAG x%.2f  BLS x%.2f",
		data.Destruction, m.Speed, m.JumpHeight, m.RagdollTime, m.BlastPower
	)
end)

-- Explosions

Remotes.ExplosionFx.OnClientEvent:Connect(function(position, radius, kind)
	Effects.Explosion(position, radius, kind)
end)

-- Launches from explosions (rocket jumps and knockback on players who aren't ragdolled)

Remotes.Launch.OnClientEvent:Connect(function(impulse)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root then return end

	root.AssemblyLinearVelocity = impulse
	if humanoid and impulse.Y > 10 then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

-- Upgrade reel

Remotes.SlotRoll.OnClientEvent:Connect(function(stat, tierName, amount)
	task.spawn(SlotMachine.Play, stat, tierName, amount)
end)

-- Item input: clicking with a held item sends the aim point. Mounted cannons use the same remote.

local function hookTool(child)
	if not child:IsA("Tool") or not child:GetAttribute("ItemType") then return end
	child.Activated:Connect(function()
		Remotes.UseItem:FireServer(mouse.Hit.Position)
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

mouse.Button1Down:Connect(function()
	if player:GetAttribute("Mounted") then
		Remotes.UseItem:FireServer(mouse.Hit.Position)
	end
end)
