-- Generates the map in code: ground, boundary walls, breakable buildings with glass windows,
-- a landmark tower, breakable crates, and spawns. Rebuilt every round.
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local Config = require(game.ReplicatedStorage.Shared.Config)

local MapBuilder = {}

local PALETTE = {
	Color3.fromRGB(200, 190, 170),
	Color3.fromRGB(150, 160, 175),
	Color3.fromRGB(180, 110, 90),
	Color3.fromRGB(120, 130, 120),
	Color3.fromRGB(210, 200, 120),
	Color3.fromRGB(140, 120, 160),
}

local function newPart(parent, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

local function makeBreakable(part, health, breakType)
	part:SetAttribute("Health", health)
	part:SetAttribute("BreakType", breakType)
	CollectionService:AddTag(part, "Breakable")
end

local function buildBuilding(parent, center, floors, color)
	local bs = Config.BlockSize
	local width, depth = Config.BuildingWidth, Config.BuildingDepth

	for floor = 0, floors - 1 do
		-- Upper floors are weaker so buildings topple satisfyingly
		local health = math.max(40, Config.BlockHealth - floor * 8)

		for x = 0, width - 1 do
			for z = 0, depth - 1 do
				local offset = Vector3.new(
					(x - (width - 1) / 2) * bs,
					floor * bs + bs / 2,
					(z - (depth - 1) / 2) * bs
				)
				local pos = center + offset

				local block = newPart(parent, Vector3.new(bs, bs, bs), CFrame.new(pos), color)
				block.Name = "Block"
				makeBreakable(block, health, "Concrete")

				-- Window pane on one outer face of perimeter blocks
				if math.random() < Config.GlassChance then
					local normal
					if z == 0 then
						normal = Vector3.new(0, 0, -1)
					elseif z == depth - 1 then
						normal = Vector3.new(0, 0, 1)
					elseif x == 0 then
						normal = Vector3.new(-1, 0, 0)
					elseif x == width - 1 then
						normal = Vector3.new(1, 0, 0)
					end

					if normal then
						local paneSize = normal.X ~= 0
							and Vector3.new(0.4, bs * 0.6, bs * 0.6)
							or Vector3.new(bs * 0.6, bs * 0.6, 0.4)
						local pane = newPart(
							parent,
							paneSize,
							CFrame.new(pos + normal * (bs / 2 + 0.2)),
							Color3.fromRGB(150, 200, 230),
							Enum.Material.Glass
						)
						pane.Name = "Window"
						pane.Transparency = 0.45
						makeBreakable(pane, Config.GlassHealth, "Glass")
					end
				end
			end
		end
	end
end

function MapBuilder.Build()
	local old = Workspace:FindFirstChild("Map")
	if old then old:Destroy() end

	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = Workspace

	local size = Config.MapGroundSize
	newPart(map, Vector3.new(size, 4, size), CFrame.new(0, -2, 0), Color3.fromRGB(95, 140, 85), Enum.Material.Grass)

	-- Invisible walls keep players and debris inside the arena
	local boundary = Instance.new("Folder")
	boundary.Name = "Boundary"
	boundary.Parent = map
	local wallHeight, wallThickness = 120, 4
	local walls = {
		{ Vector3.new(size, wallHeight, wallThickness), CFrame.new(0, wallHeight / 2, size / 2) },
		{ Vector3.new(size, wallHeight, wallThickness), CFrame.new(0, wallHeight / 2, -size / 2) },
		{ Vector3.new(wallThickness, wallHeight, size), CFrame.new(size / 2, wallHeight / 2, 0) },
		{ Vector3.new(wallThickness, wallHeight, size), CFrame.new(-size / 2, wallHeight / 2, 0) },
	}
	for _, data in ipairs(walls) do
		local wall = newPart(boundary, data[1], data[2], Color3.new(1, 1, 1))
		wall.Transparency = 1
	end

	local rng = Random.new()
	local grid = Config.BuildingGridSize
	local spacing = Config.BuildingSpacing
	local mid = (grid - 1) / 2

	local buildings = Instance.new("Folder")
	buildings.Name = "Buildings"
	buildings.Parent = map

	for i = 0, grid - 1 do
		for j = 0, grid - 1 do
			local center = Vector3.new((i - mid) * spacing, 0, (j - mid) * spacing)
			local isLandmark = (i == mid and j == mid)
			local floors = isLandmark and (Config.BuildingMaxFloors + 4)
				or rng:NextInteger(Config.BuildingMinFloors, Config.BuildingMaxFloors)
			local color = PALETTE[rng:NextInteger(1, #PALETTE)]
			buildBuilding(buildings, center, floors, color)
		end
	end

	-- Breakable wooden crates in the gaps between buildings
	local crates = Instance.new("Folder")
	crates.Name = "Crates"
	crates.Parent = map
	for i = 0, grid - 2 do
		for j = 0, grid - 2 do
			for _ = 1, rng:NextInteger(1, 3) do
				local x = (i + 0.5 - mid) * spacing + rng:NextNumber(-6, 6)
				local z = (j + 0.5 - mid) * spacing + rng:NextNumber(-6, 6)
				local crate = newPart(crates, Vector3.new(4, 4, 4), CFrame.new(x, 2, z),
					Color3.fromRGB(170, 120, 70), Enum.Material.Wood)
				crate.Name = "Crate"
				makeBreakable(crate, Config.CrateHealth, "Wood")
			end
		end
	end

	-- Spawn points in the corners, clear of buildings
	local spawns = Instance.new("Folder")
	spawns.Name = "Spawns"
	spawns.Parent = map
	local edge = size / 2 - 30
	for _, pos in ipairs({
		Vector3.new(edge, 0, edge),
		Vector3.new(-edge, 0, edge),
		Vector3.new(edge, 0, -edge),
		Vector3.new(-edge, 0, -edge),
	}) do
		local spawn = Instance.new("SpawnLocation")
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.Position = pos + Vector3.new(0, 0.5, 0)
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Color = Color3.fromRGB(80, 200, 255)
		spawn.Transparency = 0.4
		spawn.Parent = spawns
	end
end

return MapBuilder
