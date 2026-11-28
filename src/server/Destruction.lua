-- Server-authoritative explosions. Damages tagged blocks with falloff, breaks them into debris,
-- knocks back and ragdolls other players, and credits the attacker.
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

	-- Drop entries that were already cleaned up by Debris
	for i = #debrisQueue, 1, -1 do
		if not debrisQueue[i].Parent then
			table.remove(debrisQueue, i)
		end
	end

	-- Enforce the cap by removing the oldest pieces first
	while #debrisQueue > Config.MaxActiveDebris do
		local oldest = table.remove(debrisQueue, 1)
		oldest:Destroy()
	end

	Debris:AddItem(part, Config.DebrisLifetime)
end

local function breakBlock(part, origin)
	if part:GetAttribute("Broken") then return end
	part:SetAttribute("Broken", true)
	CollectionService:RemoveTag(part, "Breakable")

	part.Anchored = false

	local away = part.Position - origin
	local dir = away.Magnitude > 0.01 and away.Unit or Vector3.yAxis
	part.AssemblyLinearVelocity = dir * math.random(20, 40) + Vector3.new(0, math.random(8, 20), 0)
	part.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))

	trackDebris(part)
end

function Destruction.Explode(position, radius, damage, attacker)
	-- Visual explosion only. BlastPressure is 0 so the engine doesn't do its own damage.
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

	for character in pairs(hitCharacters) do
		if character ~= attackerCharacter then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local root = character:FindFirstChild("HumanoidRootPart")

			if humanoid and root and humanoid.Health > 0 then
				local offset = root.Position - position
				local closeness = math.clamp(1 - offset.Magnitude / radius, 0, 1)

				if closeness > 0 then
					local horizontal = Vector3.new(offset.X, 0, offset.Z)
					if horizontal.Magnitude < 0.01 then
						horizontal = Vector3.new(1, 0, 0)
					end
					local push = horizontal.Unit * Config.PlayerKnockback * closeness
						+ Vector3.yAxis * Config.PlayerKnockback * 0.4 * closeness
					root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + push

					humanoid:TakeDamage(Config.PlayerBlastDamage * closeness)

					if closeness >= 0.25 then
						local duration = Config.RagdollDuration * (0.5 + closeness * 0.5)
						if Ragdoll.Apply(character, duration) and attacker then
							Stats.AddDestruction(attacker, Config.SabotageScore)
						end
					end
				end
			end
		end
	end

	if attacker and totalDealt > 0 then
		Stats.AddDestruction(attacker, totalDealt)
		Stats.AddDNA(attacker, totalDealt * Config.DNAPerDamage)
	end

	Remotes.ExplosionFx:FireAllClients(position, radius)
	return totalDealt
end

return Destruction
