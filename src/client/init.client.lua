-- Client entry point. Wires the HUD, effects, item input, cannon aim, and launches.
-- Aim follows the mouse on desktop. On touch and gamepad it uses the center of the screen,
-- so a phone player aims with the camera and taps FIRE.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Effects = require(script.Effects)
local SlotMachine = require(script.SlotMachine)
local Hud = require(script.Hud)

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local function aimPoint()
	if UserInputService.MouseEnabled then
		return mouse.Hit.Position
	end

	local camera = Workspace.CurrentCamera
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)

	local exclude = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude

	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	return hit and hit.Position or (ray.Origin + ray.Direction * 500)
end

-- Fires whatever the player is holding or the cannon they are mounted on.
local function fire()
	if player:GetAttribute("Mounted") then
		Remotes.UseItem:FireServer(aimPoint())
		return
	end

	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("ItemType") then
		tool:Activate()
	end
end

Hud.Init(fire)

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

-- Held items fire when the tool activates (click, tap, or the FIRE button)
local function hookTool(child)
	if not child:IsA("Tool") or not child:GetAttribute("ItemType") then return end
	child.Activated:Connect(function()
		Remotes.UseItem:FireServer(aimPoint())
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

-- While mounted, a click fires the cannon on desktop
mouse.Button1Down:Connect(function()
	if player:GetAttribute("Mounted") and UserInputService.MouseEnabled then
		Remotes.UseItem:FireServer(aimPoint())
	end
end)

-- While mounted, send the aim point 10 times a second so the turret follows the aim
task.spawn(function()
	while true do
		task.wait(0.1)
		if player:GetAttribute("Mounted") then
			Remotes.AimCannon:FireServer(aimPoint())
		end
	end
end)

Remotes.BreakFx.OnClientEvent:Connect(function(positions)
	Effects.Dust(positions)
end)
