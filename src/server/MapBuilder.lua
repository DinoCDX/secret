-- Builds the sealed sky city from CityPlan.lua. The layout is never random: every district, road, prop,
-- cannon, jump pad, and spawn is placed from the plan. Only paint variation uses randomness, and that
-- is limited to the color noise in Visuals.
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Plan = require(game.ReplicatedStorage.Shared.CityPlan)
local Visuals = require(script.Parent.Visuals)
local Assets = require(script.Parent.Assets)
local Pads = require(script.Parent.Pads)
local Npcs = require(script.Parent.Npcs)

local MapBuilder = {}

local CELL = Config.CellSize
local ORIGIN = Config.MapOrigin
local GRID = Plan.Grid
local FLOOR = Config.BlockSize
local ROAD_TOP = 0.2
local LOT_TOP = 0.4
local CURB = 4.5
local LINE_Y = 0.25
local DECK_Y = 32
local SIDEWALK = Color3.fromRGB(165, 163, 158)
local ROAD = Color3.fromRGB(58, 58, 64)
local YELLOW = Color3.fromRGB(245, 200, 60)
local WHITE = Color3.fromRGB(240, 240, 235)
local PATH = Color3.fromRGB(190, 180, 160)
local TREE_GREEN = Color3.fromRGB(70, 130, 70)
local MANHOLE_GREY = Color3.fromRGB(70, 72, 76)
local SEWER_WALL = Color3.fromRGB(95, 100, 90)
local VAULT_GOLD = Color3.fromRGB(190, 160, 60)
local BRIDGE_Y = LOT_TOP + 51
local TOWERS = {}

local MANHOLES = {}
for _, m in ipairs(Plan.Manholes) do
	MANHOLES[m[1] .. "," .. m[2] .. "," .. m[3] .. "," .. m[4]] = true
end
local QUADS = {}

local function quadKey(c, r, qx, qz)
	return c .. "," .. r .. "," .. qx .. "," .. qz
end

local function parseCell(key)
	local c, r = key:match("(%d+),(%d+)")
	return tonumber(c), tonumber(r)
end

local LOT = {
	D = { Color3.fromRGB(150, 150, 155), Enum.Material.Concrete },
	L = { Color3.fromRGB(150, 150, 155), Enum.Material.Concrete },
	M = { Color3.fromRGB(170, 165, 155), Enum.Material.Concrete },
	S = { Color3.fromRGB(96, 150, 88), Enum.Material.Grass },
	I = { Color3.fromRGB(70, 70, 74), Enum.Material.Concrete },
	P = { Color3.fromRGB(70, 140, 70), Enum.Material.Grass },
	V = { Color3.fromRGB(120, 105, 88), Enum.Material.Ground },
}

local TOWER_PALETTE = {
	Color3.fromRGB(70, 75, 85), Color3.fromRGB(90, 95, 110), Color3.fromRGB(60, 70, 80), Color3.fromRGB(120, 115, 110),
}
local MIDTOWN_PALETTE = {
	Color3.fromRGB(190, 180, 165), Color3.fromRGB(165, 160, 150), Color3.fromRGB(200, 190, 175),
}
local HOUSE_WALLS = {
	Color3.fromRGB(235, 220, 190), Color3.fromRGB(190, 220, 235), Color3.fromRGB(235, 200, 200), Color3.fromRGB(200, 230, 190),
}
local HOUSE_ROOFS = {
	Color3.fromRGB(140, 70, 60), Color3.fromRGB(90, 95, 105), Color3.fromRGB(110, 75, 55),
}
local INDUSTRIAL_WALLS = {
	Color3.fromRGB(120, 90, 70), Color3.fromRGB(100, 100, 105), Color3.fromRGB(140, 120, 90),
}
local CONTAINER_COLORS = {
	Color3.fromRGB(190, 60, 45), Color3.fromRGB(45, 110, 170), Color3.fromRGB(230, 170, 40), Color3.fromRGB(60, 140, 90),
}
local SEDAN_PALETTE = {
	Color3.fromRGB(200, 50, 50), Color3.fromRGB(60, 90, 180), Color3.fromRGB(235, 235, 235),
	Color3.fromRGB(40, 40, 45), Color3.fromRGB(130, 150, 90), Color3.fromRGB(200, 160, 60),
}
local TAXI = Color3.fromRGB(250, 200, 40)
local TRUCK_CARGO = { Color3.fromRGB(230, 230, 225), Color3.fromRGB(180, 200, 220), Color3.fromRGB(220, 200, 170) }
local RUBBLE_COLORS = { Color3.fromRGB(150, 145, 135), Color3.fromRGB(130, 125, 118), Color3.fromRGB(165, 158, 146) }

local function world(v)
	return ORIGIN + v
end

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Flat decal-like part used for road paint. Never collides.
local function paint(parent, size, pos, color, material, name)
	local p = Assets.Part(parent, size, CFrame.new(world(pos)), color, material, name)
	p.CanCollide = false
	return p
end

local function marker(parent, position, name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Size = size or Vector3.new(2, 1, 2)
	p.CFrame = CFrame.new(world(position))
	p.Parent = parent
	return p
end

local function buildGround(map)
	local ground = folder(map, "Ground")
	local lots = folder(map, "Lots")

	local span = Config.MapGroundSize / 2 - 30
	for _, data in ipairs({
		{ Vector3.new(Config.MapGroundSize, 4, 60), Vector3.new(0, -2, span) },
		{ Vector3.new(Config.MapGroundSize, 4, 60), Vector3.new(0, -2, -span) },
		{ Vector3.new(60, 4, Config.MapGroundSize), Vector3.new(span, -2, 0) },
		{ Vector3.new(60, 4, Config.MapGroundSize), Vector3.new(-span, -2, 0) },
	}) do
		Assets.Part(ground, data[1], CFrame.new(world(data[2])), SIDEWALK, Enum.Material.Concrete, "Border")
	end

	for r = 1, GRID do
		for c = 1, GRID do
			local letter = Plan.District(c, r)
			local center = Plan.CellCenter(c, r)
			for _, qx in ipairs({ -1, 1 }) do
				for _, qz in ipairs({ -1, 1 }) do
					local key = quadKey(c, r, qx, qz)
					local pos = center + Vector3.new(qx * 30, -2, qz * 30)
					local manhole = MANHOLES[key]
					local quad
					if manhole then
						quad = Assets.Breakable(Assets.Part(ground, Vector3.new(60, 4, 60), CFrame.new(world(pos)),
							MANHOLE_GREY, Enum.Material.Metal, "Manhole"), Config.ManholeHealth, "Metal")
					else
						quad = Assets.Breakable(Assets.Part(ground, Vector3.new(60, 4, 60), CFrame.new(world(pos)),
							SIDEWALK, Enum.Material.Concrete, "Ground"), Config.GroundHealth, "Concrete")
					end
					quad:SetAttribute("Fixed", true)
					QUADS[key] = quad

					if not manhole then
						local style = LOT[letter] or LOT.S
						local lot = Assets.Breakable(Assets.Part(lots, Vector3.new(46, LOT_TOP, 46),
							CFrame.new(world(center + Vector3.new(qx * 23, LOT_TOP / 2, qz * 23))),
							style[1], style[2], "Lot"), Config.LotPieceHealth, "Concrete")
						Assets.Attach(lot, quad)
					end
				end
			end
		end
	end
end

local function hostFor(c, r, candidates)
	for _, q in ipairs(candidates) do
		local key = quadKey(c, r, q[1], q[2])
		if not MANHOLES[key] then return QUADS[key] end
	end
	return QUADS[quadKey(c, r, candidates[1][1], candidates[1][2])]
end

local function buildRoads(map)
	local roads = folder(map, "Roads")
	local length = CELL
	for k = 1, GRID - 1 do
		local ns = Plan.RoadWidth[Plan.NS[k]]
		for r = 1, GRID do
			local host = hostFor(k, r, { { 1, 1 }, { 1, -1 } })
			local seg = Assets.Breakable(Assets.Part(roads, Vector3.new(ns, ROAD_TOP, length),
				CFrame.new(world(Vector3.new(Plan.Boundary(k), ROAD_TOP / 2, Plan.CellCenter(1, r).Z))),
				ROAD, Enum.Material.Concrete, "RoadNS"), Config.RoadSegmentHealth, "Concrete")
			Assets.Attach(seg, host)
		end

		local ew = Plan.RoadWidth[Plan.EW[k]]
		for c = 1, GRID do
			local host = hostFor(c, k, { { 1, 1 }, { -1, 1 } })
			local seg = Assets.Breakable(Assets.Part(roads, Vector3.new(length, ROAD_TOP, ew),
				CFrame.new(world(Vector3.new(Plan.CellCenter(c, 1).X, ROAD_TOP / 2, Plan.Boundary(k)))),
				ROAD, Enum.Material.Concrete, "RoadEW"), Config.RoadSegmentHealth, "Concrete")
			Assets.Attach(seg, host)
		end
	end
end

-- Center lines: double yellow on avenues, dashed white on streets, broken at intersections
local function buildLines(map)
	local lines = folder(map, "RoadLines")
	local span = CELL - 24
	for k = 1, GRID - 1 do
		local nsKind, ewKind = Plan.NS[k], Plan.EW[k]

		for r = 1, GRID do
			local z = Plan.CellCenter(1, r).Z
			if nsKind == "Avenue" then
				for _, s in ipairs({ -0.9, 0.9 }) do
					paint(lines, Vector3.new(0.3, 0.1, span), Vector3.new(Plan.Boundary(k) + s, LINE_Y, z), YELLOW, Enum.Material.SmoothPlastic, "YellowLine")
				end
			else
				for _, t in ipairs({ -22, 22 }) do
					paint(lines, Vector3.new(0.3, 0.1, 14), Vector3.new(Plan.Boundary(k), LINE_Y, z + t), WHITE, Enum.Material.SmoothPlastic, "WhiteLine")
				end
			end
		end

		for c = 1, GRID do
			local x = Plan.CellCenter(c, 1).X
			if ewKind ~= "Street" then
				for _, s in ipairs({ -0.9, 0.9 }) do
					paint(lines, Vector3.new(span, 0.1, 0.3), Vector3.new(x, LINE_Y, Plan.Boundary(k) + s), YELLOW, Enum.Material.SmoothPlastic, "YellowLine")
				end
			else
				for _, t in ipairs({ -22, 22 }) do
					paint(lines, Vector3.new(14, 0.1, 0.3), Vector3.new(x + t, LINE_Y, Plan.Boundary(k)), WHITE, Enum.Material.SmoothPlastic, "WhiteLine")
				end
			end
		end
	end
end

-- Zebra crosswalks and traffic signals at the major intersections
local function buildSignals(map)
	local signals = folder(map, "Signals")
	for _, pair in ipairs(Plan.Signals) do
		local bx, bz = Plan.Boundary(pair[1]), Plan.Boundary(pair[2])
		local halfNS = Plan.RoadWidth[Plan.NS[pair[1]]] / 2
		local halfEW = Plan.RoadWidth[Plan.EW[pair[2]]] / 2

		for _, side in ipairs({ -1, 1 }) do
			for _, off in ipairs({ -6, -2, 2, 6 }) do
				paint(signals, Vector3.new(2.4, 0.15, 9), Vector3.new(bx + off, LINE_Y, bz + side * (halfEW + 5)), WHITE, Enum.Material.SmoothPlastic, "Crosswalk")
				paint(signals, Vector3.new(9, 0.15, 2.4), Vector3.new(bx + side * (halfNS + 5), LINE_Y, bz + off), WHITE, Enum.Material.SmoothPlastic, "Crosswalk")
			end
		end

		Assets.TrafficSignal(signals, CFrame.new(world(Vector3.new(bx + 12, 0, bz + 12))))
	end
end

local function buildBoundary(map)
	local boundary = folder(map, "Boundary")
	local half = Config.MapGroundSize / 2
	local height = Config.CeilingHeight

	local walls = {
		{ Vector3.new(4, height, Config.MapGroundSize), Vector3.new(half, height / 2, 0) },
		{ Vector3.new(4, height, Config.MapGroundSize), Vector3.new(-half, height / 2, 0) },
		{ Vector3.new(Config.MapGroundSize, height, 4), Vector3.new(0, height / 2, half) },
		{ Vector3.new(Config.MapGroundSize, height, 4), Vector3.new(0, height / 2, -half) },
	}
	for _, data in ipairs(walls) do
		local wall = Assets.Part(boundary, data[1], CFrame.new(world(data[2])), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, "Wall")
		wall.Transparency = 1
	end

	local ceiling = Assets.Part(boundary, Vector3.new(Config.MapGroundSize, 2, Config.MapGroundSize),
		CFrame.new(world(Vector3.new(0, height, 0))), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, "Ceiling")
	ceiling.Transparency = 1

	local kill = Assets.Part(boundary, Vector3.new(Config.MapGroundSize + 40, 2, Config.MapGroundSize + 40),
		CFrame.new(world(Vector3.new(0, -Config.KillDepth, 0))), Color3.new(1, 0, 0), Enum.Material.SmoothPlastic, "KillPlane")
	kill.Transparency = 1
	kill.CanCollide = false
	kill.Touched:Connect(function(hit)
		local model = hit:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end)
end

-- Normal of the outside face a block sits on, or nil if the block is inside the tower
local function facingNormal(x, z, width, depth)
	if z == depth - 1 then return Vector3.new(0, 0, 1) end
	if z == 0 then return Vector3.new(0, 0, -1) end
	if x == 0 then return Vector3.new(-1, 0, 0) end
	if x == width - 1 then return Vector3.new(1, 0, 0) end
	return nil
end

local function addWindow(parent, block, normal, floor, x, z)
	local size = normal.X ~= 0 and Vector3.new(0.4, FLOOR * 0.6, FLOOR * 0.6) or Vector3.new(FLOOR * 0.6, FLOOR * 0.6, 0.4)
	local lit = (floor * 7 + x * 3 + z * 5) % 9 == 0
	local pane = Assets.Part(parent, size, CFrame.new(block.Position + normal * (FLOOR / 2 + 0.2)),
		lit and Color3.fromRGB(255, 205, 135) or Color3.fromRGB(150, 200, 230),
		lit and Enum.Material.Neon or Enum.Material.Glass, "Window")
	pane.Transparency = lit and 0.2 or 0.45
	Assets.Attach(Assets.Breakable(pane, Config.GlassHealth, "Glass"), block)
end

-- A stacked block tower. Windows, ledges, and rooftop parts follow fixed rules, so every round looks the same.
local function buildTower(parent, base, spec)
	local bs = FLOOR
	local w, d = spec.width, spec.depth
	local tint = spec.palette[spec.seed % #spec.palette + 1]
	local grid, corners, backCorners = {}, {}, {}

	for floor = 0, spec.floors - 1 do
		grid[floor] = {}
		local health = math.max(40, Config.BlockHealth - floor * 8)
		for x = 0, w - 1 do
			grid[floor][x] = {}
			for z = 0, d - 1 do
				local inside = x >= 1 and x <= w - 2 and z >= 1 and z <= d - 2
				local doorway = z == d - 1 and x >= 1 and x <= w - 2
				local hollow = floor == 0 and spec.interior and (inside or doorway)

				if not hollow then
					local offset = Vector3.new((x - (w - 1) / 2) * bs, floor * bs + bs / 2, (z - (d - 1) / 2) * bs)
					local isVault = floor == 0 and spec.vault and x == 1 and z == 0
					local block = Assets.Part(parent, Vector3.new(bs, bs, bs), CFrame.new(world(base + offset)),
						isVault and VAULT_GOLD or Visuals.BlockColor(tint, floor, spec.floors),
						spec.material, isVault and "Vault" or "Block")
					if isVault then
						Assets.Breakable(block, Config.VaultHealth, "Metal")
					else
						Assets.Breakable(block, health, "Concrete")
					end
					if floor == 1 and not grid[0][x][z] then
						block:SetAttribute("Fixed", true)
					end
					grid[floor][x][z] = block

					if x == 0 and z == d - 1 then corners[floor] = block end
					if x == 0 and z == 0 then backCorners[floor] = block end

					if floor == 0 then
						Visuals.Overlay(block, Config.Visuals.TextureIds.Grime, Enum.NormalId.Front, Config.Visuals.StudsPerTile, 0.55)
					elseif (floor + x * 2 + z) % 4 == 0 then
						Visuals.Overlay(block, Config.Visuals.TextureIds.Noise, Enum.NormalId.Front, Config.Visuals.StudsPerTile, 0.7)
					end

					local normal = facingNormal(x, z, w, d)
					if spec.windows ~= false and normal and floor > 0 and (floor + x + z) % 3 ~= 0 then
						addWindow(parent, block, normal, floor, x, z)
					end
				end
			end
		end
	end

	local roofY = spec.floors * bs

	if spec.ledges then
		local ledgeColor = tint:Lerp(Color3.new(1, 1, 1), 0.25)
		for floor = 1, spec.floors - 1 do
			local front = Assets.Breakable(Assets.Part(parent, Vector3.new(w * bs + 0.8, 0.5, 1),
				CFrame.new(world(base + Vector3.new(0, floor * bs, d * bs / 2 + 0.5))), ledgeColor, spec.material, "Ledge"), 25, "Concrete")
			Assets.Attach(front, corners[floor])

			local back = Assets.Breakable(Assets.Part(parent, Vector3.new(w * bs + 0.8, 0.5, 1),
				CFrame.new(world(base + Vector3.new(0, floor * bs, -(d * bs / 2 + 0.5)))), ledgeColor, spec.material, "Ledge"), 25, "Concrete")
			Assets.Attach(back, backCorners[floor])
		end
	end

	if spec.scaffold then
		for _, floor in ipairs({ 3, 6 }) do
			local anchor = corners[floor]
			if anchor and floor < spec.floors then
				local plank = Assets.Breakable(Assets.Part(parent, Vector3.new(w * bs, 0.5, 1.5),
					CFrame.new(world(base + Vector3.new(0, floor * bs + 0.5, d * bs / 2 + 0.8))),
					Color3.fromRGB(170, 130, 80), Enum.Material.Wood, "Scaffold"), 25, "Wood")
				Assets.Attach(plank, anchor)
			end
		end
	end

	if spec.units then
		for _, pos in ipairs({ Vector3.new(-8, 0, -8), Vector3.new(8, 0, 8) }) do
			Assets.Breakable(Assets.Part(parent, Vector3.new(3, 2, 2),
				CFrame.new(world(base + Vector3.new(pos.X, roofY + 1, pos.Z))),
				Color3.fromRGB(150, 155, 160), Enum.Material.Metal, "AirCon"), 30, "Metal")
		end
	end

	if spec.billboard then
		Assets.Breakable(Assets.Part(parent, Vector3.new(w * bs - 2, 6, 0.6),
			CFrame.new(world(base + Vector3.new(0, roofY + 3, d * bs / 2 - 1))),
			Color3.fromRGB(240, 240, 235), Enum.Material.SmoothPlastic, "Billboard"), 45, "Metal")
	end

	if spec.landmark then
		Assets.Part(parent, Vector3.new(0.5, 20, 0.5), CFrame.new(world(base + Vector3.new(0, roofY + 10, 0))),
			Color3.fromRGB(60, 60, 65), Enum.Material.Metal, "Antenna")
		local beacon = Assets.Part(parent, Vector3.new(2, 2, 2), CFrame.new(world(base + Vector3.new(0, roofY + 21, 0))),
			Color3.fromRGB(255, 80, 80), Enum.Material.Neon, "Beacon")
		beacon.Shape = Enum.PartType.Ball
		beacon.CanCollide = false
	end

	if spec.interior then
		local function at(dx, dy, dz)
			return CFrame.new(world(base + Vector3.new(dx, dy, dz)))
		end
		Assets.Part(parent, Vector3.new(12, 3, 2), at(0, 1.5, 4), Color3.fromRGB(120, 85, 55), Enum.Material.Wood, "Counter")
		for _, x in ipairs({ -5, 5 }) do
			Assets.Part(parent, Vector3.new(4, 2.5, 3), at(x, 1.25, -4), Color3.fromRGB(150, 110, 70), Enum.Material.Wood, "Desk")
		end
		local lamp = Assets.Part(parent, Vector3.new(3, 0.3, 3), at(0, 9.6, 0), Color3.fromRGB(255, 240, 200), Enum.Material.Neon, "CeilingLamp")
		lamp.CanCollide = false
		local light = Instance.new("PointLight")
		light.Range = 16
		light.Brightness = 1
		light.Parent = lamp
	end

	if spec.vault then
		Assets.Part(parent, Vector3.new(18, 3, 0.4), CFrame.new(world(base + Vector3.new(0, 12, d * bs / 2 + 0.4))),
			VAULT_GOLD, Enum.Material.Neon, "BankSign")
	end

	if spec.fireEscape then
		local faceX = w * bs / 2
		for floor = 1, spec.floors - 1 do
			local host = grid[floor - 1][w - 1][1]
			local landing = Assets.Breakable(Assets.Part(parent, Vector3.new(8, 0.6, 8),
				CFrame.new(world(base + Vector3.new(faceX + 4, floor * bs + 0.3, -5))),
				Color3.fromRGB(90, 90, 96), Enum.Material.Metal, "FireEscape"), Config.FireEscapeHealth, "Metal")
			Assets.Attach(landing, host)
			Assets.Part(parent, Vector3.new(0.5, bs, 0.5),
				CFrame.new(world(base + Vector3.new(faceX + 7.5, floor * bs + bs / 2, -1))),
				Color3.fromRGB(90, 90, 96), Enum.Material.Metal, "FireEscapeRail")
		end
	end

	return grid, w, d
end

local function buildDowntownCell(parent, center, c, r, landmark)
	local key = c .. "," .. r
	local seed = c * 10 + r
	local materials = { Enum.Material.Concrete, Enum.Material.Granite, Enum.Material.SmoothPlastic }
	local isBank = key == Plan.Bank
	local grid, w, d = buildTower(parent, center + Vector3.new(0, LOT_TOP, 0), {
		width = 4,
		depth = 4,
		floors = Plan.Floors[key] or 8,
		palette = TOWER_PALETTE,
		material = materials[seed % #materials + 1],
		seed = seed,
		ledges = true,
		billboard = Plan.Billboard[key] == true,
		scaffold = Plan.Scaffold[key] == true,
		units = true,
		landmark = landmark,
		interior = Plan.Interiors[key] == true or isBank,
		vault = isBank,
		fireEscape = Plan.FireEscapes[key] == true,
	})
	TOWERS[key] = { grid = grid, width = w, depth = d, center = center }
end

local MIDTOWN_SLOTS = { -30, 0, 30 }
local ALLEY_LANES = { -15, 15 }
local FENCE_EDGE = 44
local FENCE_GAP = 6
local FENCE_GREY = Color3.fromRGB(95, 100, 105)
local ALLEY = Color3.fromRGB(60, 60, 64)

local function buildFence(parent, center, pos, size)
	local fence = Assets.Breakable(Assets.Part(parent, size, CFrame.new(world(center + pos)),
		FENCE_GREY, Enum.Material.Metal, "Fence"), 30, "Metal")
	fence.Transparency = 0.35
	return fence
end

local function buildMidtownCell(parent, center, c, r)
	local base = center + Vector3.new(0, LOT_TOP, 0)
	local seed = c * 10 + r

	for i, bx in ipairs(MIDTOWN_SLOTS) do
		for j, bz in ipairs(MIDTOWN_SLOTS) do
			local n = (i - 1) * 3 + j
			buildTower(parent, base + Vector3.new(bx, 0, bz), {
				width = 2,
				depth = 2,
				floors = 2 + (seed + n) % 2,
				palette = MIDTOWN_PALETTE,
				material = (seed + n) % 2 == 0 and Enum.Material.Concrete or Enum.Material.SmoothPlastic,
				seed = seed * 10 + n,
				ledges = false,
				windows = false,
			})
		end
	end

	for _, lane in ipairs(ALLEY_LANES) do
		paint(parent, Vector3.new(10, 0.1, FENCE_EDGE * 2), center + Vector3.new(lane, LOT_TOP + 0.05, 0), ALLEY, Enum.Material.Concrete, "Alley")
		paint(parent, Vector3.new(FENCE_EDGE * 2, 0.1, 10), center + Vector3.new(0, LOT_TOP + 0.05, lane), ALLEY, Enum.Material.Concrete, "Alley")
	end

	local seg = FENCE_EDGE - FENCE_GAP
	for _, edge in ipairs({ -1, 1 }) do
		for _, side in ipairs({ -1, 1 }) do
			local along = side * (FENCE_GAP + seg / 2)
			buildFence(parent, center, Vector3.new(along, LOT_TOP + 2, edge * FENCE_EDGE), Vector3.new(seg, 4, 0.4))
			buildFence(parent, center, Vector3.new(edge * FENCE_EDGE, LOT_TOP + 2, along), Vector3.new(0.4, 4, seg))
		end
	end

	local props = {
		{ Assets.Bin, 15, 36 }, { Assets.Crate, -15, -36 }, { Assets.FuelBarrel, -15, 36 },
		{ Assets.Crate, 36, -15 }, { Assets.Bin, -36, 15 },
	}
	for _, prop in ipairs(props) do
		prop[1](parent, CFrame.new(world(center + Vector3.new(prop[2], LOT_TOP, prop[3]))))
	end
end

local function buildSuburbCell(parent, center, c, r)
	local base = center + Vector3.new(0, LOT_TOP, 0)
	local i = 0
	for _, sx in ipairs({ -24, 24 }) do
		for _, sz in ipairs({ -24, 24 }) do
			i = i + 1
			local wall = HOUSE_WALLS[(c + r + i) % #HOUSE_WALLS + 1]
			local roof = HOUSE_ROOFS[(c * 2 + i) % #HOUSE_ROOFS + 1]
			Assets.House(parent, CFrame.new(world(base + Vector3.new(sx, 0, sz))), wall, roof)
		end
	end

	Assets.Tree(parent, CFrame.new(world(base + Vector3.new(-36, 0, -36))), TREE_GREEN)
	Assets.Hydrant(parent, CFrame.new(world(base + Vector3.new(-40, 0, 0))))
	Assets.Mailbox(parent, CFrame.new(world(base + Vector3.new(40, 0, 0))))
end

local function buildIndustrialCell(parent, center, c, r)
	local base = center + Vector3.new(0, LOT_TOP, 0)
	local function at(dx, dy, dz)
		return CFrame.new(world(base + Vector3.new(dx, dy, dz)))
	end

	Assets.Warehouse(parent, at(-14, 0, 0), INDUSTRIAL_WALLS[(c + r) % #INDUSTRIAL_WALLS + 1])
	Assets.StorageTank(parent, at(30, 0, -26), (c + r) % 2 == 0)
	Assets.StorageTank(parent, at(30, 0, 26), false)

	local stack = CONTAINER_COLORS[(c * 2 + r) % #CONTAINER_COLORS + 1]
	Assets.Container(parent, at(-30, 0, -36), stack)
	Assets.Container(parent, at(-30, 8, -36), CONTAINER_COLORS[(c + r * 3) % #CONTAINER_COLORS + 1])

	Assets.Crate(parent, at(36, 0, -4))
	Assets.Crate(parent, at(36, 0, 4))

	Assets.FuelBarrel(parent, at(-6, 0, 34))
	Assets.FuelBarrel(parent, at(4, 0, 36))
end

local function makeFountain(parent, base)
	local basin = Assets.Part(parent, Vector3.new(1.4, 14, 14),
		CFrame.new(world(base + Vector3.new(0, 0.7, 0))) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(180, 175, 170), Enum.Material.Concrete, "Fountain")
	basin.Shape = Enum.PartType.Cylinder

	local water = Assets.Part(parent, Vector3.new(0.3, 11, 11),
		CFrame.new(world(base + Vector3.new(0, 1.95, 0))) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(120, 190, 255), Enum.Material.Neon, "FountainWater")
	water.Shape = Enum.PartType.Cylinder
	water.Transparency = 0.2
	water.CanCollide = false
end

local function buildParkCell(parent, center, c, r)
	local base = center + Vector3.new(0, LOT_TOP, 0)
	local key = c .. "," .. r

	paint(parent, Vector3.new(92, 0.1, 8), base + Vector3.new(0, 0.05, 0), PATH, Enum.Material.Concrete, "Path")
	paint(parent, Vector3.new(8, 0.1, 92), base + Vector3.new(0, 0.05, 0), PATH, Enum.Material.Concrete, "Path")
	makeFountain(parent, base)

	for _, tx in ipairs({ -34, 34 }) do
		for _, tz in ipairs({ -34, 34 }) do
			Assets.Tree(parent, CFrame.new(world(base + Vector3.new(tx, 0, tz))), TREE_GREEN)
		end
	end

	Assets.Bench(parent, CFrame.new(world(base + Vector3.new(-12, 0, 7))))
	Assets.Bench(parent, CFrame.new(world(base + Vector3.new(12, 0, -7))))

	local feature = Plan.ParkFeatures[key]
	if feature == "Greenhouse" then
		local glass = Assets.Breakable(Assets.Part(parent, Vector3.new(8, 4, 8),
			CFrame.new(world(base + Vector3.new(30, 2, 22))), Color3.fromRGB(170, 220, 200),
			Enum.Material.Glass, "Greenhouse"), 50, "Glass")
		glass.Transparency = 0.5
	elseif feature == "Statue" then
		Assets.Part(parent, Vector3.new(4, 1.5, 4), CFrame.new(world(base + Vector3.new(-30, 0.75, 22))),
			Color3.fromRGB(150, 150, 150), Enum.Material.Concrete, "Plinth")
		Assets.Breakable(Assets.Part(parent, Vector3.new(2.5, 6, 2.5),
			CFrame.new(world(base + Vector3.new(-30, 4.5, 22))), Color3.fromRGB(200, 195, 185),
			Enum.Material.Concrete, "Statue"), 200, "Concrete")
	end
end

local function buildVacantCell(parent, center, c, r)
	local base = center + Vector3.new(0, LOT_TOP, 0)
	local key = c .. "," .. r

	local crater = Assets.Part(parent, Vector3.new(0.2, 24, 24),
		CFrame.new(world(base + Vector3.new(0, 0.1, 0))) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(70, 62, 55), Enum.Material.Ground, "Crater")
	crater.CanCollide = false

	if Plan.VacantFeatures[key] == "Rubble" then
		for i = 0, 9 do
			local angle = math.rad(i * 36)
			local pos = base + Vector3.new(math.cos(angle) * 26, 0, math.sin(angle) * 26)
			local size = 2.6 + (i % 3) * 0.6
			Assets.Rubble(parent, CFrame.new(world(pos)) * CFrame.Angles(0, angle, 0), size,
				RUBBLE_COLORS[i % #RUBBLE_COLORS + 1])
		end
	end

	if Plan.VacantFeatures[key] == "Crane" then
		Assets.Crane(parent, CFrame.new(world(base + Vector3.new(-30, 0, 30))))
	end

	Assets.Sign(parent, CFrame.new(world(base + Vector3.new(-38, 0, -38))))
end

local function buildDistricts(map)
	local districts = folder(map, "Districts")
	for r = 1, GRID do
		for c = 1, GRID do
			local letter = Plan.District(c, r)
			local center = Plan.CellCenter(c, r)

			if letter == "D" or letter == "L" then
				buildDowntownCell(districts, center, c, r, letter == "L")
			elseif letter == "M" then
				buildMidtownCell(districts, center, c, r)
			elseif letter == "S" then
				buildSuburbCell(districts, center, c, r)
			elseif letter == "I" then
				buildIndustrialCell(districts, center, c, r)
			elseif letter == "P" then
				buildParkCell(districts, center, c, r)
			elseif letter == "V" then
				buildVacantCell(districts, center, c, r)
			end
		end
	end
end

-- Harbor Expressway: a deck on pillars with a ramp at each end. Cars are stuck on the deck.
local function buildOverpass(map)
	local overpass = folder(map, "Overpass")
	local z = Plan.Boundary(5)

	Assets.Breakable(Assets.Part(overpass, Vector3.new(840, 2, 18), CFrame.new(world(Vector3.new(0, DECK_Y, z))),
		Color3.fromRGB(150, 150, 150), Enum.Material.Concrete, "Overpass"), 120, "Concrete")

	for c = 2, GRID - 1 do
		local x = Plan.CellCenter(c, 1).X
		Assets.Breakable(Assets.Part(overpass, Vector3.new(3, DECK_Y - 1, 3),
			CFrame.new(world(Vector3.new(x, (DECK_Y - 1) / 2, z))),
			Color3.fromRGB(140, 140, 140), Enum.Material.Concrete, "OverpassPillar"), 60, "Concrete")
	end

	local run = math.sqrt(120 * 120 + DECK_Y * DECK_Y)
	local angle = math.atan2(DECK_Y, 120)
	for _, side in ipairs({ -1, 1 }) do
		local cf = CFrame.new(world(Vector3.new(side * 480, DECK_Y / 2, z))) * CFrame.Angles(0, 0, -side * angle)
		Assets.Part(overpass, Vector3.new(run, 1.5, 16), cf, Color3.fromRGB(140, 140, 140), Enum.Material.Concrete, "OverpassRamp")
	end

	for i, x in ipairs(Plan.Jam) do
		local laneZ = (i % 2 == 0) and (z - CURB) or (z + CURB)
		local cf = CFrame.new(world(Vector3.new(x, DECK_Y + 0.8, laneZ))) * CFrame.Angles(0, math.rad(90), 0)
		Assets.Car(overpass, cf, SEDAN_PALETTE[i % #SEDAN_PALETTE + 1], "Car")
	end
end

-- Vehicle placed from the plan on a lane beside a road center line
local function vehiclePose(axis, k, idx, lane, t)
	local along = t * 40
	local lateral = lane * CURB
	if axis == "NS" then
		local c = Plan.CellCenter(1, idx)
		return CFrame.new(world(Vector3.new(Plan.Boundary(k) + lateral, 0, c.Z + along)))
	end
	local c = Plan.CellCenter(idx, 1)
	return CFrame.new(world(Vector3.new(c.X + along, 0, Plan.Boundary(k) + lateral))) * CFrame.Angles(0, math.rad(90), 0)
end

local function buildVehicles(map)
	local vehicles = folder(map, "Vehicles")
	for i, v in ipairs(Plan.Vehicles) do
		local kind, axis, k, idx, lane, t = v[1], v[2], v[3], v[4], v[5], v[6]
		local cf = vehiclePose(axis, k, idx, lane, t)

		if kind == "Sedan" then
			Assets.Car(vehicles, cf, SEDAN_PALETTE[i % #SEDAN_PALETTE + 1], "Car")
		elseif kind == "Taxi" then
			Assets.Car(vehicles, cf, TAXI, "Taxi")
		elseif kind == "Bus" then
			Assets.Bus(vehicles, cf)
		elseif kind == "Truck" then
			Assets.Truck(vehicles, cf, TRUCK_CARGO[i % #TRUCK_CARGO + 1])
		elseif kind == "Tanker" then
			Assets.Tanker(vehicles, cf)
		end
	end

	-- Bus shelters beside the two bus stops
	Assets.BusShelter(vehicles, CFrame.new(world(Plan.OnNS(3, 2, -24) + Vector3.new(-15, 0, 0))))
	Assets.BusShelter(vehicles, CFrame.new(world(Plan.OnEW(6, 8, -24) + Vector3.new(0, 0, 14))) * CFrame.Angles(0, math.rad(90), 0))
end

-- Lamps on the sidewalks of every avenue. Every other lamp carries a light.
local function buildLamps(map)
	local lamps = folder(map, "Lamps")
	local n = 0
	for k = 1, GRID - 1 do
		if Plan.NS[k] == "Avenue" then
			for r = 1, GRID do
				n = n + 1
				local z = Plan.CellCenter(1, r).Z + 30
				Assets.StreetLamp(lamps, CFrame.new(world(Vector3.new(Plan.Boundary(k) + 12, 0, z))) * CFrame.Angles(0, math.rad(90), 0), n % 2 == 0)
			end
		end
		if Plan.EW[k] ~= "Street" then
			for c = 1, GRID do
				n = n + 1
				local x = Plan.CellCenter(c, 1).X + 30
				Assets.StreetLamp(lamps, CFrame.new(world(Vector3.new(x, 0, Plan.Boundary(k) + 12))), n % 2 == 0)
			end
		end
	end
end

-- Cannon: a base, a yaw turret, and a barrel. Models keep the Pivot attribute that Cannons.lua reads.
local function makeCannon(parent, cf)
	local model = Instance.new("Model")
	model.Name = "Cannon"

	local base = Assets.Part(model, Vector3.new(4, 2, 4), cf * CFrame.new(0, 1, 0), Color3.fromRGB(70, 80, 70), Enum.Material.Metal, "Base")
	local pivot = cf.Position + Vector3.new(0, 2.5, 0)

	local turret = Assets.Breakable(Assets.Part(model, Vector3.new(3, 2, 3), CFrame.new(pivot),
		Color3.fromRGB(85, 95, 85), Enum.Material.Metal, "Turret"), Config.CannonTurretHealth, "Metal")
	turret:SetAttribute("Fixed", true)

	local barrel = Assets.Breakable(Assets.Part(model, Vector3.new(1.4, 1.4, 6), CFrame.new(pivot) * CFrame.new(0, 0, -3),
		Color3.fromRGB(40, 40, 45), Enum.Material.Metal, "Barrel"), Config.CannonBarrelHealth, "Metal")
	barrel:SetAttribute("Fixed", true)

	model:SetAttribute("Pivot", pivot)
	model.PrimaryPart = base
	model.Parent = parent
	return model
end

local function buildCannons(map)
	local cannons = folder(map, "Cannons")
	for _, pair in ipairs(Plan.Cannons) do
		local x = Plan.Boundary(pair[1]) + 16
		local z = Plan.Boundary(pair[2]) + 16
		makeCannon(cannons, CFrame.new(world(Vector3.new(x, LOT_TOP, z))))
	end
end

local function makeJumpPad(parent, position, forward)
	local cf = CFrame.lookAt(world(position), world(position) + forward)
	local pad = Assets.Part(parent, Vector3.new(6, 0.5, 6), cf, Color3.fromRGB(80, 220, 255), Enum.Material.Neon, "JumpPad")

	local arrow = Assets.Part(parent, Vector3.new(1, 0.1, 3), pad.CFrame * CFrame.new(0, 0.3, -0.5),
		Color3.new(1, 1, 1), Enum.Material.Neon, "JumpPadArrow")
	arrow.CanCollide = false

	local lastLaunch = {}
	pad.Touched:Connect(function(hit)
		local model = hit:FindFirstAncestorOfClass("Model")
		local player = model and Players:GetPlayerFromCharacter(model)
		if not player then return end

		local now = os.clock()
		if now - (lastLaunch[player] or 0) < Config.JumpPadCooldown then return end
		lastLaunch[player] = now

		local horizontal = pad.CFrame.LookVector * Config.JumpPadHorizontal
		Remotes.Launch:FireClient(player, horizontal + Vector3.yAxis * Config.JumpPadForce)
	end)

	return pad
end

local function buildJumpPads(map)
	local pads = folder(map, "JumpPads")
	for _, jp in ipairs(Plan.JumpPads) do
		local axis, k, idx, dir = jp[1], jp[2], jp[3], jp[4]
		local pos, forward
		if axis == "NS" then
			pos = Vector3.new(Plan.Boundary(k), ROAD_TOP + 0.25, Plan.CellCenter(1, idx).Z)
			forward = Vector3.new(0, 0, dir)
		else
			pos = Vector3.new(Plan.CellCenter(idx, 1).X, ROAD_TOP + 0.25, Plan.Boundary(k))
			forward = Vector3.new(dir, 0, 0)
		end
		makeJumpPad(pads, pos, forward)
	end
end

local function buildSpawns(map)
	local items = folder(map, "ItemSpawns")
	for i, v in ipairs(Plan.ItemSpawns) do
		marker(items, v + Vector3.new(0, LOT_TOP, 0), "ItemSpawn" .. i)
	end

	local capsules = folder(map, "CapsuleSpawns")
	for i, v in ipairs(Plan.CapsuleSpawns) do
		marker(capsules, v + Vector3.new(0, ROAD_TOP, 0), "CapsuleSpawn" .. i)
	end

	local spawns = folder(map, "Spawns")
	for i, v in ipairs(Plan.StreetSpawns) do
		marker(spawns, v + Vector3.new(0, ROAD_TOP + 0.3, 0), "StreetSpawn" .. i, Vector3.new(4, 1, 4))
	end
end

local function buildSkybridges(map)
	local bridges = folder(map, "Skybridges")
	for _, pair in ipairs(Plan.Skybridges) do
		local a, b = TOWERS[pair[1]], TOWERS[pair[2]]
		if a and b then
			local delta = b.center - a.center
			local dir = Vector3.new(delta.X, 0, delta.Z).Unit
			local gap = delta.Magnitude - (a.width * FLOOR / 2 + b.width * FLOOR / 2)
			local length = gap + 4
			local mid = (a.center + b.center) / 2 + Vector3.new(0, BRIDGE_Y, 0)

			local ax, az
			if math.abs(dir.X) >= math.abs(dir.Z) then
				ax = dir.X > 0 and a.width - 1 or 0
				az = 1
			else
				ax = 1
				az = dir.Z > 0 and a.depth - 1 or 0
			end
			local storey = a.grid[4]
			local host = storey[ax] and storey[ax][az] or storey[0][0]

			local cf = CFrame.lookAt(world(mid), world(mid) + dir)
			local deck = Assets.Breakable(Assets.Part(bridges, Vector3.new(6, 2, length), cf,
				Color3.fromRGB(120, 125, 130), Enum.Material.Metal, "Skybridge"), Config.SkybridgeHealth, "Metal")
			Assets.Attach(deck, host)
			for _, side in ipairs({ -3, 3 }) do
				Assets.Part(bridges, Vector3.new(0.4, 2.4, length), cf * CFrame.new(side, 2.2, 0),
					Color3.fromRGB(200, 200, 205), Enum.Material.Metal, "SkybridgeRail")
			end
		end
	end
end

local function buildSewer(map)
	local sewer = folder(map, "Sewer")
	local floorY = Config.SewerFloorY
	local length = GRID * CELL

	Assets.Part(sewer, Vector3.new(length, 2, length), CFrame.new(world(Vector3.new(0, floorY - 1, 0))),
		Color3.fromRGB(85, 88, 80), Enum.Material.Concrete, "SewerFloor")
	local water = Assets.Part(sewer, Vector3.new(length, 0.4, length), CFrame.new(world(Vector3.new(0, floorY + 0.2, 0))),
		Color3.fromRGB(60, 110, 90), Enum.Material.Glass, "SewerWater")
	water.Transparency = 0.45
	water.CanCollide = false

	local wallH = Config.SewerWallHeight
	local wallY = floorY + wallH / 2
	local seg = (CELL - Config.SewerDoorway) / 2
	local offset = Config.SewerDoorway / 2 + seg / 2

	for k = 0, GRID do
		local line = Plan.Boundary(k)
		for r = 1, GRID do
			local cz = Plan.CellCenter(1, r).Z
			for _, side in ipairs({ -1, 1 }) do
				Assets.Part(sewer, Vector3.new(2, wallH, seg), CFrame.new(world(Vector3.new(line, wallY, cz + side * offset))),
					SEWER_WALL, Enum.Material.Concrete, "SewerWall")
			end
		end
		for c = 1, GRID do
			local cx = Plan.CellCenter(c, 1).X
			for _, side in ipairs({ -1, 1 }) do
				Assets.Part(sewer, Vector3.new(seg, wallH, 2), CFrame.new(world(Vector3.new(cx + side * offset, wallY, line))),
					SEWER_WALL, Enum.Material.Concrete, "SewerWall")
			end
		end
	end

	local vents = folder(sewer, "Vents")
	for _, m in ipairs(Plan.Manholes) do
		local c, r, qx, qz = m[1], m[2], m[3], m[4]
		local pos = Plan.CellCenter(c, r) + Vector3.new(qx * 30, floorY + 0.25, qz * 30)
		local pad = makeJumpPad(vents, pos, Vector3.new(-qx, 0, -qz))
		local light = Instance.new("PointLight")
		light.Range = 18
		light.Brightness = 1
		light.Color = Color3.fromRGB(180, 255, 200)
		light.Parent = pad
	end
end

local function buildSpeedPads(map)
	local pads = folder(map, "SpeedPads")
	for _, sp in ipairs(Plan.SpeedPads) do
		local axis, k, idx, dir = sp[1], sp[2], sp[3], sp[4]
		local pos, forward, width
		if axis == "NS" then
			pos = Vector3.new(Plan.Boundary(k), ROAD_TOP + 0.25, Plan.CellCenter(1, idx).Z)
			forward = Vector3.new(0, 0, dir)
			width = Plan.RoadWidth[Plan.NS[k]]
		else
			pos = Vector3.new(Plan.CellCenter(idx, 1).X, ROAD_TOP + 0.25, Plan.Boundary(k))
			forward = Vector3.new(dir, 0, 0)
			width = Plan.RoadWidth[Plan.EW[k]]
		end
		local cf = CFrame.lookAt(world(pos), world(pos) + forward)
		local pad = Assets.Part(pads, Vector3.new(width - 6, 0.3, 10), cf,
			Color3.fromRGB(255, 150, 40), Enum.Material.Neon, "SpeedPad")
		pad.CanCollide = false
		pad.Transparency = 0.1
		Pads.MakeSpeed(pad)
	end
end

local function teleportPad(parent, spot)
	local pos = Plan.At(spot[1], spot[2], spot[3], spot[4]) + Vector3.new(0, LOT_TOP + 0.2, 0)
	local pad = Assets.Part(parent, Vector3.new(0.4, 8, 8), CFrame.new(world(pos)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(180, 90, 255), Enum.Material.Neon, "TeleportPad")
	pad.Shape = Enum.PartType.Cylinder
	pad.CanCollide = false
	return pad
end

local function buildTeleports(map)
	local pads = folder(map, "TeleportPads")
	for _, pair in ipairs(Plan.TeleportPads) do
		Pads.LinkTeleport(teleportPad(pads, pair[1]), teleportPad(pads, pair[2]))
	end
end

local function buildNpcs(map)
	local npcs = folder(map, "Npcs")
	for i, spot in ipairs(Plan.Npcs) do
		local pos = Plan.At(spot[1], spot[2], spot[3], spot[4]) + Vector3.new(0, LOT_TOP, 0)
		Npcs.Spawn(npcs, CFrame.new(world(pos)), i)
	end
end

-- Lobby stays on the ground at the origin. New players spawn here before going into the city.
function MapBuilder.BuildLobby()
	local old = Workspace:FindFirstChild("Lobby")
	if old then old:Destroy() end

	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"

	Assets.Part(lobby, Vector3.new(60, 2, 60), CFrame.new(0, -1, 0), Color3.fromRGB(60, 60, 70), Enum.Material.Concrete, "LobbyFloor")

	local spawn = Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 0.4
	spawn.Color = Color3.fromRGB(80, 200, 255)
	spawn.Parent = lobby

	lobby.Parent = Workspace
end

function MapBuilder.Build()
	local old = Workspace:FindFirstChild("Map")
	if old then old:Destroy() end

	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = Workspace

	buildGround(map)
	buildRoads(map)
	buildLines(map)
	buildSignals(map)
	buildBoundary(map)
	buildDistricts(map)
	buildSkybridges(map)
	buildOverpass(map)
	buildSewer(map)
	buildVehicles(map)
	buildLamps(map)
	buildCannons(map)
	buildJumpPads(map)
	buildSpeedPads(map)
	buildTeleports(map)
	buildNpcs(map)
	buildSpawns(map)

	return map
end

return MapBuilder
