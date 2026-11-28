-- Client entry point. Wires HUD, effects, item input, cannon aim, and launches.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Effects = require(script.Effects)
local SlotMachine = require(script.SlotMachine)
local Hud = require(script.Hud)

local player = Players.LocalPlayer
local mouse = player:GetMouse()

Hud.Init()

Remotes.ExplosionFx.OnClientEvent:Connect(function(position, radius, kind)
	Effects.Explosion(position, radius, kind)
end)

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

Remotes.SlotRoll.OnClientEvent:Connect(function(stat, tierName, amount)
	task.spawn(SlotMachine.Play, stat, tierName, amount)
end)

-- Held items fire on click. The tool's Activated event sends the aim point.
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

-- While mounted, clicks fire the cannon
mouse.Button1Down:Connect(function()
	if player:GetAttribute("Mounted") then
		Remotes.UseItem:FireServer(mouse.Hit.Position)
	end
end)

-- While mounted, send the aim point 10 times a second so the turret follows the mouse
task.spawn(function()
	while true do
		task.wait(0.1)
		if player:GetAttribute("Mounted") then
			Remotes.AimCannon:FireServer(mouse.Hit.Position)
		end
	end
end)

Remotes.BreakFx.OnClientEvent:Connect(function(positions)
	Effects.Dust(positions)
end)
