-- DNA capsules. Each pickup rolls one random upgrade and triggers the slot reel on the client.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Stats = require(script.Parent.Stats)
local Util = require(script.Parent.Util)
local Weapons = require(script.Parent.Weapons)

local Capsules = {}

local function folder()
	local f = Workspace:FindFirstChild("Capsules")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Capsules"
		f.Parent = Workspace
	end
	return f
end

function Capsules.Count()
	return #folder():GetChildren()
end

function Capsules.Clear()
	folder():ClearAllChildren()
end

function Capsules.Spawn(spawnFolder)
	local point = Util.PickFreeSpawn(spawnFolder, { folder(), Workspace:FindFirstChild("ItemPickups") or folder() })
	if not point then return end

	local capsule = Instance.new("Part")
	capsule.Name = "DNACapsule"
	capsule.Shape = Enum.PartType.Ball
	capsule.Size = Vector3.new(2.5, 2.5, 2.5)
	capsule.Material = Enum.Material.Neon
	capsule.Color = Color3.fromRGB(120, 255, 180)
	capsule.Anchored = true
	capsule.CanCollide = false
	capsule.Position = point.Position + Vector3.new(0, 3, 0)
	capsule.Parent = folder()

	local basePosition = capsule.Position
	TweenService:Create(
		capsule,
		TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = basePosition + Vector3.new(0, 1.5, 0) }
	):Play()

	local collected = false
	capsule.Touched:Connect(function(hit)
		if collected then return end
		local model = hit:FindFirstAncestorOfClass("Model")
		local player = model and Players:GetPlayerFromCharacter(model)
		if not player then return end

		collected = true
		local stat, tier = Stats.RollUpgrade()
		local hammer = Weapons.GetHammer(player)
		local amount
		if hammer and math.random() < Config.HammerModChance then
			stat = Weapons.RollHammerMod()
			amount = Weapons.ApplyHammerMod(hammer, stat, tier)
		else
			amount = Stats.ApplyUpgrade(player, stat, tier)
		end
		Remotes.SlotRoll:FireClient(player, stat, tier.name, amount)

		capsule:Destroy()
	end)
end

return Capsules
