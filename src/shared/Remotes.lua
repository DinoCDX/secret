-- Server creates the RemoteEvents. Clients wait for them.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENT_NAMES = { "UseItem", "StatsUpdated", "RoundUpdated", "ExplosionFx", "Launch", "SlotRoll", "AimCannon", "BreakFx" }

if RunService:IsServer() then
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in ipairs(EVENT_NAMES) do
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	return folder
end

local folder = ReplicatedStorage:WaitForChild("Remotes")
for _, name in ipairs(EVENT_NAMES) do
	folder:WaitForChild(name)
end
return folder
