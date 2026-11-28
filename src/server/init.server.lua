-- Entry point for the server. Wires modules together.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared

local Remotes = require(Shared.Remotes)
local Stats = require(script.Stats)
local Items = require(script.Items)
local Rounds = require(script.Rounds)

local function onPlayerAdded(player)
	Stats.Setup(player)

	player.CharacterAdded:Connect(function()
		task.spawn(Items.GiveCannon, player)
	end)
	if player.Character then
		task.spawn(Items.GiveCannon, player)
	end

	Rounds.SendState(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	Items.Forget(player)
end)

Remotes.FireCannon.OnServerEvent:Connect(function(player, aim)
	Items.HandleFire(player, aim)
end)

Rounds.Start()
