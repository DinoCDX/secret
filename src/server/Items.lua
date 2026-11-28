-- Cannon tool, server-validated firing, and DNA capsules (each pickup rolls an upgrade).
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Stats = require(script.Parent.Stats)
local Destruction = require(script.Parent.Destruction)

local Items = {}

local lastFire = {}

local function capsuleFolder()
	local folder = Workspace:FindFirstChild("Capsules")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Capsules"
		folder.Parent = Workspace
	end
	return folder
end

function Items.CreateCannon()
	local tool = Instance.new("Tool")
	tool.Name = "Cannon"
	tool.ToolTip = "Click to fire"
	tool.RequiresHandle = true
	tool.CanBeDropped = false

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1.2, 1.2, 2.5)
	handle.Color = Color3.fromRGB(70, 70, 75)
	handle.Material = Enum.Material.Metal
	handle.CanCollide = false
	handle.Parent = tool

	local barrel = Instance.new("Part")
	barrel.Name = "Barrel"
	barrel.Size = Vector3.new(1, 1, 3)
	barrel.Color = Color3.fromRGB(40, 40, 40)
	barrel.Material = Enum.Material.Metal
	barrel.Massless = true
	barrel.CanCollide = false
	barrel.CFrame = handle.CFrame * CFrame.new(0, 0.4, -2.5)
	barrel.Parent = tool

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = barrel
	weld.Parent = handle

	return tool
end

function Items.GiveCannon(player)
	local backpack = player:WaitForChild("Backpack", 5)
	if not backpack then return end

	local character = player.Character
	if backpack:FindFirstChild("Cannon") or (character and character:FindFirstChild("Cannon")) then
		return
	end

	Items.CreateCannon().Parent = backpack
end

-- Validates the shot, raycasts from the player so nothing fires through walls, then explodes
function Items.HandleFire(player, aim)
	if typeof(aim) ~= "Vector3" or aim.Magnitude ~= aim.Magnitude then return end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not character:FindFirstChild("Cannon") then return end

	local now = os.clock()
	if now - (lastFire[player] or 0) < Config.CannonCooldown then return end

	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local offset = aim - origin
	if offset.Magnitude < 2 then return end
	local direction = offset.Unit

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, capsuleFolder() }

	local result = Workspace:Raycast(origin, direction * Config.CannonMaxRange, params)
	local impact = result and result.Position or (origin + direction * Config.CannonMaxRange)

	lastFire[player] = now

	local blastMult = Stats.GetMultiplier(player, "BlastPower")
	Destruction.Explode(
		impact,
		Config.CannonBaseRadius * (1 + (blastMult - 1) * 0.5),
		Config.CannonBaseDamage * blastMult,
		player
	)
end

function Items.Forget(player)
	lastFire[player] = nil
end

-- DNA capsules

local function randomGroundPosition()
	local half = Config.MapGroundSize / 2 - 20
	local x = math.random(-half, half)
	local z = math.random(-half, half)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { capsuleFolder() }

	local result = Workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -600, 0), params)
	if result then
		return result.Position + Vector3.new(0, 3, 0)
	end
	return Vector3.new(x, 10, z)
end

function Items.CountCapsules()
	return #capsuleFolder():GetChildren()
end

function Items.ClearCapsules()
	capsuleFolder():ClearAllChildren()
end

function Items.SpawnCapsule()
	local capsule = Instance.new("Part")
	capsule.Name = "DNACapsule"
	capsule.Shape = Enum.PartType.Ball
	capsule.Size = Vector3.new(2.5, 2.5, 2.5)
	capsule.Material = Enum.Material.Neon
	capsule.Color = Color3.fromRGB(120, 255, 180)
	capsule.Anchored = true
	capsule.CanCollide = false
	capsule.Position = randomGroundPosition()
	capsule.Parent = capsuleFolder()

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
		local amount = Stats.ApplyUpgrade(player, stat, tier)
		Remotes.SlotRoll:FireClient(player, stat, tier.name, amount)

		capsule:Destroy()
	end)
end

return Items
