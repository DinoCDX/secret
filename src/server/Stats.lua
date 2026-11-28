-- Player stats: DNA (for mutation levels), Destruction (score), and the level derived from DNA.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)

local Stats = {}

local function getValue(player, name)
	local folder = player:FindFirstChild("leaderstats")
	return folder and folder:FindFirstChild(name)
end

function Stats.Notify(player)
	local dna = getValue(player, "DNA")
	local destruction = getValue(player, "Destruction")
	if not dna or not destruction then return end
	Remotes.StatsUpdated:FireClient(player, {
		DNA = dna.Value,
		Destruction = destruction.Value,
		Level = player:GetAttribute("Level") or 0,
	})
end

function Stats.Setup(player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"

	local dna = Instance.new("IntValue")
	dna.Name = "DNA"
	dna.Parent = folder

	local destruction = Instance.new("IntValue")
	destruction.Name = "Destruction"
	destruction.Parent = folder

	folder.Parent = player
	player:SetAttribute("Level", 0)
	Stats.Notify(player)
end

function Stats.AddDNA(player, amount)
	local dna = getValue(player, "DNA")
	if not dna then return end
	dna.Value += math.floor(amount)

	local level = math.min(Config.MaxLevel, math.floor(dna.Value / Config.DNAPerLevel))
	if level ~= player:GetAttribute("Level") then
		player:SetAttribute("Level", level)
	end
	Stats.Notify(player)
end

function Stats.AddDestruction(player, amount)
	local destruction = getValue(player, "Destruction")
	if not destruction then return end
	destruction.Value += math.floor(amount)
	Stats.Notify(player)
end

function Stats.GetDestruction(player)
	local destruction = getValue(player, "Destruction")
	return destruction and destruction.Value or 0
end

function Stats.GetLevel(player)
	return player:GetAttribute("Level") or 0
end

-- Returns damage multiplier and radius multiplier for the player's current level
function Stats.GetMultipliers(player)
	local level = Stats.GetLevel(player)
	return 1 + level * Config.LevelDamageBonus, 1 + level * Config.LevelRadiusBonus
end

function Stats.Reset(player)
	local dna = getValue(player, "DNA")
	local destruction = getValue(player, "Destruction")
	if dna then dna.Value = 0 end
	if destruction then destruction.Value = 0 end
	player:SetAttribute("Level", 0)
	Stats.Notify(player)
end

return Stats
