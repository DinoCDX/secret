local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Stats = require(script.Parent.Stats)

local Pads = {}

local lastSpeed, lastTeleport = {}, {}

local function characterOf(hit)
	local model = hit:FindFirstAncestorOfClass("Model")
	local player = model and Players:GetPlayerFromCharacter(model)
	if not player then return nil end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Mounted") then return nil end
	return player, model, humanoid
end

function Pads.MakeSpeed(pad)
	pad.Touched:Connect(function(hit)
		local player, _, humanoid = characterOf(hit)
		if not player then return end

		local now = os.clock()
		if now - (lastSpeed[player] or 0) < Config.SpeedPadCooldown then return end
		lastSpeed[player] = now

		local base = Config.BaseWalkSpeed * Stats.GetMultiplier(player, "Speed")
		humanoid.WalkSpeed = base * Config.SpeedPadMultiplier

		local stamp = now
		player:SetAttribute("SpeedStamp", stamp)
		task.delay(Config.SpeedPadDuration, function()
			if player:GetAttribute("SpeedStamp") == stamp and humanoid.Parent and humanoid.Health > 0 then
				humanoid.WalkSpeed = base
			end
		end)
	end)
end

function Pads.LinkTeleport(padA, padB)
	local function connect(from, to)
		from.Touched:Connect(function(hit)
			local player, model = characterOf(hit)
			if not player then return end

			local now = os.clock()
			if now - (lastTeleport[player] or 0) < Config.TeleportCooldown then return end
			lastTeleport[player] = now

			local root = model:FindFirstChild("HumanoidRootPart")
			if not root then return end
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(to.Position + Vector3.new(0, 4, 0))
		end)
	end
	connect(padA, padB)
	connect(padB, padA)
end

return Pads
