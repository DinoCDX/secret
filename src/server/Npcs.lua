local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Stats = require(script.Parent.Stats)

local Npcs = {}

local SHIRTS = {
	Color3.fromRGB(200, 60, 60), Color3.fromRGB(60, 110, 190), Color3.fromRGB(70, 160, 90),
	Color3.fromRGB(230, 180, 60), Color3.fromRGB(150, 90, 170),
}
local SKIN = { Color3.fromRGB(240, 200, 160), Color3.fromRGB(190, 140, 100), Color3.fromRGB(120, 85, 60) }
local PANTS = Color3.fromRGB(50, 50, 60)

local function piece(model, name, size, cf, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = name ~= "HumanoidRootPart"
	p.Transparency = name == "HumanoidRootPart" and 1 or 0
	p.Parent = model
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function onDied(model, humanoid)
	humanoid.Died:Connect(function()
		local killerId = model:GetAttribute("LastAttackerId")
		local killer = killerId and Players:GetPlayerByUserId(killerId)
		if killer then
			Stats.AddDestruction(killer, Config.NpcScore)
		end
		Debris:AddItem(model, Config.NpcCorpseTime)
	end)
end

function Npcs.Spawn(parent, cf, index)
	local model = Instance.new("Model")
	model.Name = "Npc"
	model:SetAttribute("NPC", true)

	local root = piece(model, "HumanoidRootPart", Vector3.new(2, 2, 1), cf * CFrame.new(0, 3, 0), Color3.new(1, 1, 1))
	local torso = piece(model, "Torso", Vector3.new(2, 2, 1), cf * CFrame.new(0, 3, 0), SHIRTS[index % #SHIRTS + 1])
	local head = piece(model, "Head", Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(0, 4.6, 0), SKIN[index % #SKIN + 1])
	local armL = piece(model, "Left Arm", Vector3.new(1, 2, 1), cf * CFrame.new(-1.5, 3, 0), SKIN[index % #SKIN + 1])
	local armR = piece(model, "Right Arm", Vector3.new(1, 2, 1), cf * CFrame.new(1.5, 3, 0), SKIN[index % #SKIN + 1])
	local legL = piece(model, "Left Leg", Vector3.new(1, 2, 1), cf * CFrame.new(-0.5, 1, 0), PANTS)
	local legR = piece(model, "Right Leg", Vector3.new(1, 2, 1), cf * CFrame.new(0.5, 1, 0), PANTS)

	weld(root, torso)
	weld(torso, head)
	weld(torso, armL)
	weld(torso, armR)
	weld(torso, legL)
	weld(torso, legR)

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = Config.NpcHealth
	humanoid.Health = Config.NpcHealth
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.RequiresNeck = false
	humanoid.Parent = model
	model.PrimaryPart = root

	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end

	model.Parent = parent
	onDied(model, humanoid)
	return model
end

function Npcs.OnBlast(character, attacker, damage, impulse)
	if not character:GetAttribute("NPC") then return false end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return true end

	if attacker then
		character:SetAttribute("LastAttackerId", attacker.UserId)
	end
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end
	humanoid:TakeDamage(damage)
	if humanoid.Health > 0 then
		root.AssemblyLinearVelocity = impulse
	end
	return true
end

return Npcs
