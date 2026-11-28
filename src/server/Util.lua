-- Shared server helpers: picking hand-placed spawn points and per-player rate limiting for remotes.
local Util = {}

-- Picks a random point from a spawn folder that has no pickup or capsule within a few studs of it.
-- Points come from the city plan, so the choice is always one of the designed locations.
function Util.PickFreeSpawn(spawnFolder, occupiedFolders)
	if not spawnFolder then return nil end

	local free = {}
	for _, point in ipairs(spawnFolder:GetChildren()) do
		local blocked = false
		for _, folder in ipairs(occupiedFolders) do
			for _, child in ipairs(folder:GetChildren()) do
				if (child.Position - point.Position).Magnitude < 4 then
					blocked = true
					break
				end
			end
			if blocked then break end
		end
		if not blocked then
			table.insert(free, point)
		end
	end

	if #free == 0 then return nil end
	return free[math.random(#free)]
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
