-- Server-authoritative explosions. Blocks break with Voronoi-style fracture and their pieces shrink away.
-- Damaged blocks darken, explosives chain, blocks above a blast collapse, and players are knocked back,
-- damaged (reduced by Armor), or ragdolled.
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Stats = require(script.Parent.Stats)
local Ragdoll = require(script.Parent.Ragdoll)

local Destruction = {}

local debrisQueue = {}

-- Tweens a piece down to nothing just before it is removed
local function shrinkAway(part, delay)
	task.delay(delay, function()
		if not part.Parent then return end
		part.CanCollide = false
		TweenService:Create(
			part,
			TweenInfo.new(Config.DebrisShrinkTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }
		):Play()
	end)
end

local function trackDebris(part)
	table.insert(debrisQueue, part)

	for i = #debrisQueue, 1, -1 do
		if not debrisQueue[i].Parent then
			table.remove(debrisQueue, i)
		end
	end

	while #debrisQueue > Config.MaxActiveDebris do
		local oldest = table.remove(debrisQueue, 1)
		oldest:Destroy()
	end

	shrinkAway(part, Config.DebrisLifetime - Config.DebrisShrinkTime)
	Debris:AddItem(part, Config.DebrisLifetime)
end

-- Each shard gets a slightly different brightness, so Voronoi cells read as separate pieces
local function jitterColor(color)
	local k = 0.82 + math.random() * 0.3
	return Color3.new(
		math.clamp(color.R * k, 0, 1),
		math.clamp(color.G * k, 0, 1),
		math.clamp(color.B * k, 0, 1)
	)
end

-- Voronoi-style fracture: seeds sit inside the part, a sample grid is assigned to the nearest seed,
-- and each seed's samples become one shard that drops out of the part.
local function fracture(part, origin, seedCount)
	local size = part.Size
	local res = Config.FragmentGrid

	local seeds = {}
	for i = 1, seedCount do
		seeds[i] = Vector3.new(
			(math.random() - 0.5) * size.X,
			(math.random() - 0.5) * size.Y,
			(math.random() - 0.5) * size.Z
		)
	end

	local groups = {}
	for i = 1, seedCount do
		groups[i] = { count = 0, sum = Vector3.zero, minP = nil, maxP = nil }
	end

	for ix = 0, res - 1 do
		for iy = 0, res - 1 do
			for iz = 0, res - 1 do
				local p = Vector3.new(
					((ix + 0.5) / res - 0.5) * size.X,
					((iy + 0.5) / res - 0.5) * size.Y,
					((iz + 0.5) / res - 0.5) * size.Z
				)

				local best, bestDist = 1, math.huge
				for i, seed in ipairs(seeds) do
					local d = (p - seed).Magnitude
					if d < bestDist then
						best, bestDist = i, d
					end
				end

				local g = groups[best]
				g.count += 1
				g.sum += p
				g.minP = g.minP and g.minP:Min(p) or p
				g.maxP = g.maxP and g.maxP:Max(p) or p
			end
		end
	end

	local cell = Vector3.new(size.X / res, size.Y / res, size.Z / res)

	for _, g in ipairs(groups) do
		if g.count > 0 then
			local span = g.maxP - g.minP
			local center = (g.minP + g.maxP) / 2
			local shardSize = Vector3.new(
				math.max(0.3, math.max(span.X, cell.X * 0.9)),
				math.max(0.3, math.max(span.Y, cell.Y * 0.9)),
				math.max(0.3, math.max(span.Z, cell.Z * 0.9))
			)

			local worldPos = part.CFrame:PointToWorldSpace(center)

			local shard = Instance.new("Part")
			shard.Name = "Shard"
			shard.Size = shardSize
			shard.Color = jitterColor(part.Color)
			shard.Material = part.Material
			shard.Transparency = part.Transparency
			shard.CFrame = CFrame.new(worldPos) * part.CFrame.Rotation
			shard.Parent = part.Parent

			local away = worldPos - origin
			local dir = away.Magnitude > 0.01 and away.Unit or Vector3.yAxis
			shard.AssemblyLinearVelocity = dir * math.random(8, 22) + Vector3.new(0, math.random(2, 8), 0)
			shard.AssemblyAngularVelocity = Vector3.new(
				math.random(-8, 8),
				math.random(-8, 8),
				math.random(-8, 8)
			)

			trackDebris(shard)
		end
	end

	part:Destroy()
end

local function breakBlock(part, origin)
	if part:GetAttribute("Broken") then return end
	part:SetAttribute("Broken", true)
	CollectionService:RemoveTag(part, "Breakable")

	local breakType = part:GetAttribute("BreakType") or "Concrete"
	local count = Config.FragmentCounts[breakType] or Config.FragmentCounts.Concrete
	fracture(part, origin, count)
end

-- Darkens a damaged part once, so it's visible which blocks are close to breaking
local function markDamaged(part)
	if part:GetAttribute("Cracked") then return end
	part:SetAttribute("Cracked", true)
	part.Color = part.Color:Lerp(Color3.new(0.08, 0.08, 0.08), 0.35)
end

-- Options: Kind ("Default", "Rocket", "Smash") controls visuals.
--          NoSelfPush stops the attacker from being launched by their own blast.
function Destruction.Explode(position, radius, damage, attacker, options)
	options = options or {}
	local kind = options.Kind or "Default"

	if kind ~= "Smash" then
		local explosion = Instance.new("Explosion")
		explosion.Position = position
		explosion.BlastRadius = radius
		explosion.BlastPressure = 0
		explosion.DestroyJointRadiusPercent = 0
		explosion.ExplosionType = Enum.ExplosionType.NoCraters
		explosion.Parent = Workspace
	end

	local attackerCharacter = attacker and attacker.Character
	local totalDealt = 0
	local hitCharacters = {}
	local detonations = {}

	for _, part in ipairs(Workspace:GetPartBoundsInRadius(position, radius)) do
		local isBreakable = CollectionService:HasTag(part, "Breakable")
		local isExplosive = CollectionService:HasTag(part, "Explosive")

		if isBreakable or isExplosive then
			if not part:GetAttribute("Broken") then
				local falloff = math.max(1 - (part.Position - position).Magnitude / radius, 0.15)
				local damageToPart = damage * falloff
				local health = part:GetAttribute("Health") or Config.BlockHealth

				totalDealt += math.min(damageToPart, health)
				health -= damageToPart
				part:SetAttribute("Health", health)
				if attacker then
					part:SetAttribute("LastAttackerId", attacker.UserId)
				end

				local maxHealth = part:GetAttribute("MaxHealth") or Config.BlockHealth
				if health > 0 and health < maxHealth * 0.5 then
					markDamaged(part)
				end

				if health <= 0 then
					if isExplosive then
						part:SetAttribute("Broken", true)
						CollectionService:RemoveTag(part, "Explosive")
						table.insert(detonations, {
							part = part,
							position = part.Position,
							radius = part:GetAttribute("ExplosionRadius") or 12,
							damage = part:GetAttribute("ExplosionDamage") or 80,
							attackerId = part:GetAttribute("LastAttackerId"),
						})
					else
						breakBlock(part, position)
					end
				end
			end
		else
			local model = part:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				hitCharacters[model] = true
			end
		end
	end

	for _, d in ipairs(detonations) do
		fracture(d.part, d.position, Config.FragmentCounts.Explosive)
		local attackerPlayer = d.attackerId and Players:GetPlayerByUserId(d.attackerId) or nil
		task.defer(Destruction.Explode, d.position, d.radius, d.damage, attackerPlayer, { Kind = "Default" })
	end

	-- Collapse: anchored blocks above the blast lose support and fall
	for _, part in ipairs(Workspace:GetPartBoundsInRadius(position, radius * 1.5)) do
		if part.Anchored and part.Position.Y > position.Y + 1 and CollectionService:HasTag(part, "Breakable") then
			part.Anchored = false
			trackDebris(part)
		end
	end

	for character in pairs(hitCharacters) do
		local isSelf = character == attackerCharacter
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")

		if humanoid and root and humanoid.Health > 0 and not (isSelf and options.NoSelfPush) then
			local offset = root.Position - position
			local closeness = math.clamp(1 - offset.Magnitude / radius, 0, 1)

			if closeness > 0 then
				if isSelf then
					local dir = offset.Magnitude > 0.1 and offset.Unit or Vector3.yAxis
					Remotes.Launch:FireClient(attacker, dir * Config.SelfBlastForce * closeness)
				else
					local victim = Players:GetPlayerFromCharacter(character)

					local horizontal = Vector3.new(offset.X, 0, offset.Z)
					if horizontal.Magnitude < 0.01 then
						horizontal = Vector3.new(1, 0, 0)
					end
					local impulse = horizontal.Unit * Config.PlayerKnockback * closeness
						+ Vector3.yAxis * Config.PlayerKnockback * 0.4 * closeness

					local armor = victim and Stats.GetMultiplier(victim, "Armor") or 1
					humanoid:TakeDamage(Config.PlayerBlastDamage * closeness / armor)

					local ragdolled = false
					if closeness >= Config.RagdollMinCloseness then
						local mult = attacker and Stats.GetMultiplier(attacker, "RagdollTime") or 1
						local duration = Config.RagdollDuration * mult * (0.5 + closeness * 0.5)
						ragdolled = Ragdoll.Apply(character, duration)
						if ragdolled and attacker then
							Stats.AddDestruction(attacker, Config.SabotageScore)
						end
					end

					if ragdolled then
						root.AssemblyLinearVelocity = impulse
					elseif victim then
						Remotes.Launch:FireClient(victim, impulse)
					end
				end
			end
		end
	end

	if attacker and totalDealt > 0 then
		Stats.AddDestruction(attacker, totalDealt)
	end

	Remotes.ExplosionFx:FireAllClients(position, radius, kind)
	return totalDealt
end

return Destruction
