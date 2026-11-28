-- Round state machine: waiting, intermission, round, round over.
local Players = game:GetService("Players")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Stats = require(script.Parent.Stats)
local Items = require(script.Parent.Items)
local MapBuilder = require(script.Parent.MapBuilder)

local Rounds = {}

local lastPayload = { "Waiting", "Waiting for players...", 0 }

local function broadcast(phase, message, seconds)
	lastPayload = { phase, message, seconds }
	Remotes.RoundUpdated:FireAllClients(phase, message, seconds)
end

-- Lets a player who joins mid-state catch up on the current phase
function Rounds.SendState(player)
	Remotes.RoundUpdated:FireClient(player, table.unpack(lastPayload))
end

local function findWinner()
	local best, bestScore = nil, -1
	for _, player in ipairs(Players:GetPlayers()) do
		local score = Stats.GetDestruction(player)
		if score > bestScore then
			best, bestScore = player, score
		end
	end
	return best, math.max(bestScore, 0)
end

local function waitForPlayers()
	while #Players:GetPlayers() < Config.MinPlayers do
		broadcast("Waiting", "Waiting for players...", 0)
		task.wait(1)
	end
end

-- Returns false if the player count dropped below the minimum
local function intermission()
	for remaining = Config.IntermissionLength, 1, -1 do
		if #Players:GetPlayers() < Config.MinPlayers then
			return false
		end
		broadcast("Intermission", "Next round starts in", remaining)
		task.wait(1)
	end
	return true
end

local function runRound()
	MapBuilder.Build()
	Items.ClearCapsules()

	for _, player in ipairs(Players:GetPlayers()) do
		Stats.Reset(player)
		player:LoadCharacter()
	end

	local endTime = os.clock() + Config.RoundLength
	local nextCapsule = os.clock()

	while os.clock() < endTime do
		if os.clock() >= nextCapsule then
			if Items.CountCapsules() < Config.MaxCapsules then
				Items.SpawnCapsule()
			end
			nextCapsule = os.clock() + Config.CapsuleSpawnInterval
		end

		broadcast("Round", "DESTROY EVERYTHING", math.ceil(endTime - os.clock()))
		task.wait(1)
	end

	local winner, score = findWinner()
	local winnerName = winner and winner.Name or "Nobody"
	broadcast("RoundOver", winnerName .. " wins with " .. score .. " destruction!", 0)
	task.wait(6)
end

function Rounds.Start()
	MapBuilder.Build()
	task.spawn(function()
		while true do
			waitForPlayers()
			if intermission() then
				runRound()
			end
		end
	end)
end

return Rounds
