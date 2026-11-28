-- Round state machine: waiting, intermission, round, round over.
-- Players wait in the lobby, get teleported into the sky city at round start, and return to the lobby after.
local Players = game:GetService("Players")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Stats = require(script.Parent.Stats)
local Capsules = require(script.Parent.Capsules)
local Weapons = require(script.Parent.Weapons)
local Cannons = require(script.Parent.Cannons)
local MapBuilder = require(script.Parent.MapBuilder)

local Rounds = {}

local lastPayload = { "Waiting", "Waiting for players...", 0 }
local currentMap = nil
local roundActive = false

local function broadcast(phase, message, seconds)
	lastPayload = { phase, message, seconds }
	Remotes.RoundUpdated:FireAllClients(phase, message, seconds)
end

function Rounds.SendState(player)
	Remotes.RoundUpdated:FireClient(player, table.unpack(lastPayload))
end

-- Sends a character into the city if a round is running; otherwise the lobby spawn is used
function Rounds.OnCharacterAdded(player, character)
	if not roundActive or not currentMap then return end

	task.spawn(function()
		character:WaitForChild("HumanoidRootPart", 5)
		local spawns = currentMap:FindFirstChild("Spawns")
		local list = spawns and spawns:GetChildren() or {}
		if #list == 0 or not character.Parent then return end

		local spawn = list[math.random(#list)]
		character:PivotTo(spawn.CFrame + Vector3.new(0, 3, 0))
	end)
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
	currentMap = MapBuilder.Build()
	Cannons.Setup(currentMap)
	Capsules.Clear()
	Weapons.Reset()
	Weapons.SpawnPickups(Config.ItemPickupCount, currentMap:FindFirstChild("ItemSpawns"))

	roundActive = true
	for _, player in ipairs(Players:GetPlayers()) do
		Stats.Reset(player)
		player:LoadCharacter()
	end

	local endTime = os.clock() + Config.RoundLength
	local nextCapsule = os.clock()

	while os.clock() < endTime do
		if os.clock() >= nextCapsule then
			if Capsules.Count() < Config.MaxCapsules then
				Capsules.Spawn(currentMap:FindFirstChild("CapsuleSpawns"))
			end
			nextCapsule = os.clock() + Config.CapsuleSpawnInterval
		end

		broadcast("Round", "DESTROY EVERYTHING", math.ceil(endTime - os.clock()))
		task.wait(1)
	end

	roundActive = false
	local winner, score = findWinner()
	local winnerName = winner and winner.Name or "Nobody"
	broadcast("RoundOver", winnerName .. " wins with " .. score .. " destruction!", 0)

	-- Send everyone back to the lobby
	for _, player in ipairs(Players:GetPlayers()) do
		player:LoadCharacter()
	end
	task.wait(6)
end

function Rounds.Start()
	MapBuilder.BuildLobby()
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
