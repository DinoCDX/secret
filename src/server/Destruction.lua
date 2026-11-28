-- Server-authoritative explosions. Breaks blocks into shards (glass, wood, concrete),
-- collapses blocks above the blast, knocks back and ragdolls other players,
-- and rocket-launches the attacker when they blast close to themselves.
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Stats = require(script.Parent.Stats)
local Ragdoll = require(script.Parent.Ragdoll)

local Destruction = {}

local debrisQueue = {}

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

	Debris:AddItem(part, Config.DebrisLifetime)
end

-- Splits a part into shards that fly away from the blast, then removes the original
local function shatter(part, origin, count)
	local parent = part.Parent
	local size = part.Size

	for _ = 1, count do
		local shard = Instance.new("Part")
		shard.Name = "Shard"
		shard.Size = Vector3.new(
			math.max(0.3, size.X * (0.25 + math.random() * 0.25)),
			math.max(0.3, size.Y * (0.25 + math.random() * 0.25)),
			math.max(0.3, size.Z * (0.25 + math.random() * 0.25))
		)
		shard.Color = part.Color
		shard.Material = part.Material
		shard.Transparency = part.Transparency

		local position = part.Position + Vector3.new(
			(math.random() - 0.5) * size.X * 0.7,
			(math.random() - 0.5) * size.Y * 0.7,
			(math.random() - 0.5) * size.Z * 0.7
		)
		shard.CFrame = CFrame.new(position) * CFrame.Angles(
			math.random() * math.pi,
			math.random() * math.pi,
			math.random() * math.pi
		)
		shard.Parent = parent

		local away = position - origin
		local dir = away.Magnitude > 0.01 and away.Unit or Vector3.yAxis
		shard.AssemblyLinearVelocity = dir * math.random(25, 55) + Vector3.new(0, math.random(5, 20), 0)
		shard.AssemblyAngularVelocity = Vector3.new(
			math.random(-15, 15),
			math.random(-15, 15),
			math.random(-15, 15)
		)

		trackDebris(shard)
	end

	part:Destroy()
end

local function breakBlock(part, origin)
	if part:GetAttribute("Broken") then return end
	part:SetAttribute("Broken", true)
	CollectionService:RemoveTag(part, "Breakable")

	local breakType = part:GetAttribute("BreakType") or "Concrete"
	local count = 4
	if breakType == "Glass" then
		count = 8
	elseif breakType == "Wood" then
		count = 5
	end

	shatter(part, origin, count)
end

function Destruction.Explode(position, radius, damage, attacker)
	-- Visual explosion from the engine. BlastPressure is zero so damage comes from our code.
	local explosion = Instance.new("Explosion")
	explosion.Position = position
	explosion.BlastRadius = radius
	explosion.BlastPressure = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.ExplosionType = Enum.ExplosionType.NoCraters
	explosion.Parent = Workspace

	local attackerCharacter = attacker and attacker.Character
	local totalDealt = 0
	local hitCharacters = {}

	-- Damage blocks with falloff
	for _, part in ipairs(Workspace:GetPartBoundsInRadius(position, radius)) do
		if CollectionService:HasTag(part, "Breakable") and not part:GetAttribute("Broken") then
			local falloff = math.max(1 - (part.Position - position).Magnitude / radius, 0.15)
			local damageToPart = damage * falloff
			local health = part:GetAttribute("Health") or Config.BlockHealth

			totalDealt += math.min(damageToPart, health)
			health -= damageToPart
			part:SetAttribute("Health", health)

			if health <= 0 then
				breakBlock(part, position)
			end
		else
			local model = part:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				hitCharacters[model] = true
			end
		end
	end

	-- Collapse: anchored blocks above the blast in range lose their support and fall
	for _, part in ipairs(Workspace:GetPartBoundsInRadius(position, radius * 1.5)) do
		if part.Anchored and part.Position.Y > position.Y + 1 and CollectionService:HasTag(part, "Breakable") then
			part.Anchored = false
			trackDebris(part)
		end
	end

	-- Push and damage characters
	for character in pairs(hitCharacters) do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")

		if humanoid and root and humanoid.Health > 0 then
			local offset = root.Position - position
			local closeness = math.clamp(1 - offset.Magnitude / radius, 0, 1)

			if closeness > 0 then
				if character == attackerCharacter then
					-- Rocket jump: full 3D direction, so blasts below launch you upward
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

					humanoid:TakeDamage(Config.PlayerBlastDamage * closeness)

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
						-- Ragdoll is server-owned, so set velocity on the server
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

	Remotes.ExplosionFx:FireAllClients(position, radius)
	return totalDealt
end

return Destruction
