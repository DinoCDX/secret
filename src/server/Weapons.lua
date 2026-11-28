-- Hand-held items (Hammer, Rocket Launcher, Dynamite) found as pickups around the city.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Stats = require(script.Parent.Stats)
local Destruction = require(script.Parent.Destruction)
local Util = require(script.Parent.Util)

local Weapons = {}

local ITEM_TYPES = { "Hammer", "RocketLauncher", "Dynamite" }
local generation = 0
local activeItemSpawns = nil

local function pickupFolder()
	local f = Workspace:FindFirstChild("ItemPickups")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ItemPickups"
		f.Parent = Workspace
	end
	return f
end

local function findTool(player, itemType)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	for _, container in ipairs({ backpack, character }) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") and child:GetAttribute("ItemType") == itemType then
					return child
				end
			end
		end
	end
	return nil
end

local function weld(tool, handle, part, offset)
	part.CFrame = handle.CFrame * offset
	part.Massless = true
	part.CanCollide = false
	part.Parent = tool

	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = part
	w.Parent = handle
end

local function makeTool(itemType)
	local def = Config.Items[itemType]

	local tool = Instance.new("Tool")
	tool.Name = def.label
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute("ItemType", itemType)
	if def.ammo then
		tool:SetAttribute("Ammo", def.ammo)
	end

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Parent = tool

	if itemType == "Hammer" then
		handle.Size = Vector3.new(0.6, 0.6, 3.2)
		handle.Color = Color3.fromRGB(120, 85, 50)
		handle.Material = Enum.Material.Wood

		local head = Instance.new("Part")
		head.Size = Vector3.new(1.2, 1.2, 2.2)
		head.Color = Color3.fromRGB(90, 90, 95)
		head.Material = Enum.Material.Metal
		weld(tool, handle, head, CFrame.new(0, 1.2, -1.2))

	elseif itemType == "RocketLauncher" then
		handle.Size = Vector3.new(1.2, 1.2, 4.5)
		handle.Color = def.color
		handle.Material = Enum.Material.Metal

		local grip = Instance.new("Part")
		grip.Size = Vector3.new(0.5, 1.2, 0.8)
		grip.Color = Color3.fromRGB(30, 30, 30)
		grip.Material = Enum.Material.SmoothPlastic
		weld(tool, handle, grip, CFrame.new(0, -0.9, 1))

	else
		handle.Size = Vector3.new(0.9, 2.2, 0.9)
		handle.Color = def.color
		handle.Material = Enum.Material.SmoothPlastic

		local fuse = Instance.new("Part")
		fuse.Size = Vector3.new(0.2, 0.6, 0.2)
		fuse.Color = Color3.fromRGB(255, 220, 90)
		fuse.Material = Enum.Material.Neon
		weld(tool, handle, fuse, CFrame.new(0, 1.4, 0))
	end

	return tool
end

function Weapons.GiveItem(player, itemType)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end

	local def = Config.Items[itemType]
	local existing = findTool(player, itemType)
	if existing then
		if def.ammo then
			existing:SetAttribute("Ammo", (existing:GetAttribute("Ammo") or 0) + def.ammo)
		end
		return
	end

	makeTool(itemType).Parent = backpack
end

local function fireRocket(player, origin, dir, def, blast)
	local character = player.Character

	local rocket = Instance.new("Part")
	rocket.Name = "Rocket"
	rocket.Size = Vector3.new(0.6, 0.6, 2)
	rocket.Color = Color3.fromRGB(60, 60, 60)
	rocket.Material = Enum.Material.Metal
	rocket.Anchored = true
	rocket.CanCollide = false
	rocket.CFrame = CFrame.lookAt(origin, origin + dir)
	rocket.Parent = Workspace

	local flame = Instance.new("ParticleEmitter")
	flame.Texture = "rbxasset://textures/particles/fire_main.dds"
	flame.Rate = 80
	flame.Lifetime = NumberRange.new(0.2, 0.4)
	flame.Speed = NumberRange.new(2, 4)
	flame.Size = NumberSequence.new(0.8, 0)
	flame.Parent = rocket

	local ignore = { pickupFolder(), rocket }
	local capsules = Workspace:FindFirstChild("Capsules")
	if capsules then table.insert(ignore, capsules) end
	if character then table.insert(ignore, character) end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore

	local position = origin
	local velocity = dir * def.speed
	local age = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		age += dt
		local step = velocity * dt
		local result = Workspace:Raycast(position, step, params)

		if result or age > def.lifetime then
			connection:Disconnect()
			rocket:Destroy()
			local impact = result and result.Position or position
			Destruction.Explode(
				impact,
				def.radius * Stats.GetMultiplier(player, "BlastRadius"),
				def.damage * blast,
				player,
				{ Kind = "Rocket" }
			)
			return
		end

		position += step
		rocket.CFrame = CFrame.lookAt(position, position + velocity)
	end)
end

local function throwDynamite(player, origin, dir, def, blast)
	local stick = Instance.new("Part")
	stick.Name = "Dynamite"
	stick.Size = Vector3.new(0.9, 2.2, 0.9)
	stick.Color = def.color
	stick.Material = Enum.Material.SmoothPlastic
	stick.CFrame = CFrame.new(origin + dir * 3)
	stick.AssemblyLinearVelocity = dir * def.throwSpeed + Vector3.yAxis * 12
	stick.Parent = Workspace

	task.delay(def.fuse, function()
		if not stick.Parent then return end
		local pos = stick.Position
		stick:Destroy()
		Destruction.Explode(
			pos,
			def.radius * Stats.GetMultiplier(player, "BlastRadius"),
			def.damage * blast,
			player,
			{ Kind = "Default" }
		)
	end)
end

-- Called by the UseItem remote when the player is not mounted
function Weapons.Use(player, aim)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not root or not tool then return end

	local itemType = tool:GetAttribute("ItemType")
	if not itemType then return end
	local def = Config.Items[itemType]

	local now = os.clock()
	if now < (tool:GetAttribute("NextUse") or 0) then return end

	local ammo = tool:GetAttribute("Ammo")
	if ammo and ammo <= 0 then return end

	tool:SetAttribute("NextUse", now + def.cooldown / Stats.GetMultiplier(player, "Haste") / (1 + (tool:GetAttribute("Mod_Quick") or 0)))
	if ammo then
		tool:SetAttribute("Ammo", ammo - 1)
		if ammo - 1 <= 0 then
			task.defer(function()
				tool:Destroy()
			end)
		end
	end

	local blast = Stats.GetMultiplier(player, "BlastPower")
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local offset = aim - origin
	if offset.Magnitude < 1 then
		offset = root.CFrame.LookVector * 10
	end
	local dir = offset.Unit

	if itemType == "Hammer" then
		local power = 1 + (tool:GetAttribute("Mod_Power") or 0)
		local reach = 1 + (tool:GetAttribute("Mod_Reach") or 0)
		local launch = 1 + (tool:GetAttribute("Mod_Launch") or 0)
		local point = root.Position + dir * def.reach * reach
		Destruction.Explode(
			point,
			def.radius * Stats.GetMultiplier(player, "BlastRadius") * reach,
			def.damage * blast * power,
			player,
			{ Kind = "Smash", NoSelfPush = true, KnockbackMult = launch }
		)
	elseif itemType == "RocketLauncher" then
		fireRocket(player, origin + dir * 2, dir, def, blast)
	elseif itemType == "Dynamite" then
		throwDynamite(player, origin, dir, def, blast)
	end
end

local function spawnPickup(myGeneration)
	local itemType = ITEM_TYPES[math.random(#ITEM_TYPES)]
	local def = Config.Items[itemType]

	local point = Util.PickFreeSpawn(activeItemSpawns, { pickupFolder(), Workspace:FindFirstChild("Capsules") or pickupFolder() })
	if not point then return end

	local part = Instance.new("Part")
	part.Name = "ItemPickup"
	part.Size = Vector3.new(2.5, 2.5, 2.5)
	part.Color = def.color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.Position = point.Position + Vector3.new(0, 2.5, 0)
	part:SetAttribute("ItemType", itemType)
	part.Parent = pickupFolder()

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = def.label
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 8
	prompt.Parent = part

	prompt.Triggered:Connect(function(player)
		if myGeneration ~= generation or not part.Parent then return end
		Weapons.GiveItem(player, itemType)
		part:Destroy()
		task.delay(Config.ItemRespawnTime, function()
			if myGeneration == generation then
				spawnPickup(myGeneration)
			end
		end)
	end)

	TweenService:Create(
		part,
		TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = part.Position + Vector3.new(0, 1.2, 0) }
	):Play()
end

function Weapons.SpawnPickups(count, spawnFolder)
	activeItemSpawns = spawnFolder
	for _ = 1, count do
		spawnPickup(generation)
	end
end

function Weapons.Reset()
	generation += 1
	pickupFolder():ClearAllChildren()
end

-- Gives the starter item. Called on every spawn, since each character gets a fresh backpack.
function Weapons.GiveStarterKit(player)
	if not player:WaitForChild("Backpack", 5) then return end
	Weapons.GiveItem(player, Config.StarterItem)
end

function Weapons.GetHammer(player)
	return findTool(player, "Hammer")
end

function Weapons.RollHammerMod()
	local names = {}
	for name in pairs(Config.HammerMods) do
		table.insert(names, name)
	end
	table.sort(names)
	return names[math.random(#names)]
end

function Weapons.ApplyHammerMod(tool, mod, tier)
	local amount = Config.HammerMods[mod].base * tier.multiplier
	local key = "Mod_" .. mod
	tool:SetAttribute(key, (tool:GetAttribute(key) or 0) + amount)
	return amount
end

return Weapons
