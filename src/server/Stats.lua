-- Player stats: Destruction score (leaderboard) and upgrade bonuses from DNA capsules.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)

local Stats = {}

local STAT_NAMES = {}
for name in pairs(Config.UpgradeStats) do
	table.insert(STAT_NAMES, name)
end
table.sort(STAT_NAMES)

local function getDestructionValue(player)
	local folder = player:FindFirstChild("leaderstats")
	local value = folder and folder:FindFirstChild("Destruction")
	return value
end

local function bonusAttribute(stat)
	return "Bonus_" .. stat
end

function Stats.GetMultiplier(player, stat)
	local bonus = player:GetAttribute(bonusAttribute(stat)) or 0
	return 1 + math.min(bonus, Config.MaxUpgradeBonus)
end

function Stats.Notify(player)
	local destruction = getDestructionValue(player)
	local multipliers = {}
	for _, name in ipairs(STAT_NAMES) do
		multipliers[name] = Stats.GetMultiplier(player, name)
	end
	Remotes.StatsUpdated:FireClient(player, {
		Destruction = destruction and destruction.Value or 0,
		Multipliers = multipliers,
	})
end

-- Applies walk speed and jump power from the current upgrade bonuses
function Stats.ApplyCharacter(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	humanoid.WalkSpeed = Config.BaseWalkSpeed * Stats.GetMultiplier(player, "Speed")
	humanoid.JumpPower = Config.BaseJumpPower * Stats.GetMultiplier(player, "JumpHeight")
end

function Stats.Setup(player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"

	local destruction = Instance.new("IntValue")
	destruction.Name = "Destruction"
	destruction.Parent = folder

	folder.Parent = player
	Stats.Notify(player)
end

function Stats.AddDestruction(player, amount)
	local destruction = getDestructionValue(player)
	if not destruction then return end
	destruction.Value += math.floor(amount)
	Stats.Notify(player)
end

function Stats.GetDestruction(player)
	local destruction = getDestructionValue(player)
	return destruction and destruction.Value or 0
end

-- Picks a random stat and a tier weighted by rarity
function Stats.RollUpgrade()
	local stat = STAT_NAMES[math.random(#STAT_NAMES)]

	local totalWeight = 0
	for _, tier in ipairs(Config.Tiers) do
		totalWeight += tier.weight
	end

	local roll = math.random() * totalWeight
	local chosen = Config.Tiers[1]
	for _, tier in ipairs(Config.Tiers) do
		roll -= tier.weight
		if roll <= 0 then
			chosen = tier
			break
		end
	end

	return stat, chosen
end

-- Adds the upgrade to the player's bonuses and returns the amount gained
function Stats.ApplyUpgrade(player, stat, tier)
	local amount = Config.UpgradeStats[stat].base * tier.multiplier
	local current = player:GetAttribute(bonusAttribute(stat)) or 0
	player:SetAttribute(bonusAttribute(stat), current + amount)

	Stats.ApplyCharacter(player)
	Stats.Notify(player)
	return amount
end

function Stats.Reset(player)
	local destruction = getDestructionValue(player)
	if destruction then
		destruction.Value = 0
	end
	for _, name in ipairs(STAT_NAMES) do
		player:SetAttribute(bonusAttribute(name), nil)
	end
	Stats.ApplyCharacter(player)
	Stats.Notify(player)
end

return Stats
