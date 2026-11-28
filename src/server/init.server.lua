-- Server entry point. Wires modules together and rate-limits client remotes.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared

local Remotes = require(Shared.Remotes)
local Stats = require(script.Stats)
local Rounds = require(script.Rounds)
local Cannons = require(script.Cannons)
local Weapons = require(script.Weapons)
local Visuals = require(script.Visuals)
local Util = require(script.Util)
local Physics = require(script.Physics)

local USE_INTERVAL = 0.05
local AIM_INTERVAL = 0.05

Physics.Setup()
Visuals.SetupLighting()

local function onPlayerAdded(player)
	Stats.Setup(player)

	player.CharacterAdded:Connect(function(character)
		Physics.AssignCharacter(character)
		task.spawn(function()
			character:WaitForChild("Humanoid", 5)
			Stats.ApplyCharacter(player)
		end)
		Rounds.OnCharacterAdded(player, character)
		task.spawn(Weapons.GiveStarterKit, player)
	end)

	player.CharacterRemoving:Connect(function()
		Cannons.Forget(player)
	end)

	Rounds.SendState(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	Cannons.Forget(player)
	Util.Forget(player)
end)

Remotes.UseItem.OnServerEvent:Connect(function(player, aim)
	if typeof(aim) ~= "Vector3" or aim.Magnitude ~= aim.Magnitude then return end
	if Util.RateLimited(player, "use", USE_INTERVAL) then return end

	if player:GetAttribute("Mounted") then
		Cannons.Fire(player, aim)
	else
		Weapons.Use(player, aim)
	end
end)

Remotes.AimCannon.OnServerEvent:Connect(function(player, aim)
	if typeof(aim) ~= "Vector3" or aim.Magnitude ~= aim.Magnitude then return end
	if Util.RateLimited(player, "aim", AIM_INTERVAL) then return end
	Cannons.Aim(player, aim)
end)

Rounds.Start()
