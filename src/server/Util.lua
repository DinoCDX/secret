-- Shared server helpers: street positions and per-player rate limiting for remotes.
local Workspace = game:GetService("Workspace")
local Config = require(game.ReplicatedStorage.Shared.Config)

local Util = {}

-- Random point on the city surface (or on a roof), ignoring the given folders.
-- Casts down from just below the ceiling so it never hits the sealing ceiling.
function Util.RandomGroundPosition(ignoreFolders, height)
	local origin = Config.MapOrigin
	local half = Config.MapGroundSize / 2 - 20
	local x = math.random(-half, half)
	local z = math.random(-half, half)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreFolders or {}

	local result = Workspace:Raycast(origin + Vector3.new(x, 100, z), Vector3.new(0, -200, 0), params)
	if result then
		return result.Position + Vector3.new(0, height or 3, 0)
	end
	return origin + Vector3.new(x, height or 3, z)
end

local lastCall = {}

-- Returns true if this player called this key too recently. Used to stop remote spam.
function Util.RateLimited(player, key, interval)
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end

	local now = os.clock()
	if now - (calls[key] or 0) < interval then
		return true
	end
	calls[key] = now
	return false
end

function Util.Forget(player)
	lastCall[player] = nil
end

return Util
