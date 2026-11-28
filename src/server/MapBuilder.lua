-- Builds the sealed sky city. Three districts (Downtown, Suburb, Industrial) plus parks, each with its
-- own layout, palette, and props. Also builds the lobby, lamps, trees, cannons, and street spawns.
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Visuals = require(script.Parent.Visuals)

local MapBuilder = {}
local rng = Random.new()

local STYLES = {
	Downtown = {
		width = 3,
		depth = 3,
		minFloors = 6,
		maxFloors = 9,
		glass = 0.55,
		ledges = true,
		ground = Color3.fromRGB(150, 150, 155),
		materials = { Enum.Material.Concrete, Enum.Material.Granite, Enum.Material.SmoothPlastic },
		palette = {
			Color3.fromRGB(70, 75, 85),
			Color3.fromRGB(90, 95, 110),
			Color3.fromRGB(60, 70, 80),
			Color3.fromRGB(120, 115, 110),
		},
	},
	Suburb = {
		width = 2,
		depth = 2,
		minFloors = 1,
		maxFloors = 2,
		glass = 0.5,
		roofColor = Color3.fromRGB(140, 70, 60),
		ground = Color3.fromRGB(96, 150, 88),
		materials = { Enum.Material.Brick, Enum.Material.SmoothPlastic },
		palette = {
			Color3.fromRGB(235, 220, 190),
			Color3.fromRGB(190, 220, 235),
			Color3.fromRGB(235, 200, 200),
			Color3.fromRGB(200, 230, 190),
		},
	},
	Industrial = {
		width = 3,
		depth = 2,
		minFloors = 1,
		maxFloors = 2,
		glass = 0.05,
		units = true,
		stack = true,
		tank = true,
		ground = Color3.fromRGB(62, 62, 66),
		materials = { Enum.Material.Metal, Enum.Material.DiamondPlate },
		palette = {
			Color3.fromRGB(120, 90, 70),
			Color3.fromRGB(100, 100, 105),
			Color3.fromRGB(140, 120, 90),
		},
	},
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
	part:SetAttribute("MaxHealth", health)
	part:SetAttribute("BreakType", breakType)
	CollectionService:AddTag(part, "Breakable")
end

local function makeExplosive(part, health, radius, damage)
	part:SetAttribute("Health", health)
	part:SetAttribute("MaxHealth", health)
	part:SetAttribute("BreakType", "Explosive")
	part:SetAttribute("ExplosionRadius", radius)
	part:SetAttribute("ExplosionDamage", damage)
	CollectionService:AddTag(part, "Explosive")
end

local function addLamp(parent, position)
	local pole = newPart(parent, Vector3.new(0.5, 10, 0.5), CFrame.new(position + Vector3.new(0, 5, 0)),
		Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	pole.Name = "LampPole"

	local head = newPart(parent, Vector3.new(1.2, 0.6, 1.2), CFrame.new(position + Vector3.new(0, 10.2, 0)),
		Color3.fromRGB(255, 235, 190), Enum.Material.Neon)
	head.Name = "LampHead"

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 215, 160)
	light.Brightness = 1.2
	light.Range = 22
	light.Parent = head
end

local function addTree(parent, position)
	local trunk = newPart(parent, Vector3.new(1.4, 6, 1.4), CFrame.new(position + Vector3.new(0, 3, 0)),
		Color3.fromRGB(95, 70, 45), Enum.Material.Wood)
	trunk.Name = "TreeTrunk"

	local crown = newPart(parent, Vector3.new(6, 6, 6), CFrame.new(position + Vector3.new(0, 8, 0)),
		Color3.fromRGB(60 + rng:NextInteger(0, 30), 110 + rng:NextInteger(0, 40), 60), Enum.Material.Grass)
	crown.Name = "TreeCrown"
	crown.Shape = Enum.PartType.Ball
end

local function buildPark(parent, center)
	newPart(parent, Vector3.new(26, 0.3, 26), CFrame.new(center + Vector3.new(0, 0.15, 0)),
		Color3.fromRGB(70, 140, 70), Enum.Material.Grass).Name = "ParkLawn"

	newPart(parent, Vector3.new(4, 0.32, 26), CFrame.new(center + Vector3.new(0, 0.16, 0)),
		Color3.fromRGB(190, 180, 160), Enum.Material.Concrete).Name = "ParkPath"

	local basin = newPart(parent, Vector3.new(1.2, 6, 6), CFrame.new(center + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(180, 175, 170), Enum.Material.Concrete)
	basin.Name = "Fountain"
	basin.Shape = Enum.PartType.Cylinder

	local water = newPart(parent, Vector3.new(0.3, 5, 5), CFrame.new(center + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(120, 190, 255), Enum.Material.Neon)
	water.Name = "FountainWater"
	water.Shape = Enum.PartType.Cylinder
	water.Transparency = 0.2

	for _, offset in ipairs({ Vector3.new(-8, 0, 6), Vector3.new(8, 0, -6) }) do
		newPart(parent, Vector3.new(4, 0.8, 1.2), CFrame.new(center + offset + Vector3.new(0, 0.4, 0)),
			Color3.fromRGB(120, 85, 50), Enum.Material.Wood).Name = "Bench"
	end

	for _, offset in ipairs({ Vector3.new(-9, 0, -9), Vector3.new(9, 0, 9), Vector3.new(-9, 0, 9), Vector3.new(9, 0, -9) }) do
		addTree(parent, center + offset)
	end
end

local function buildBuilding(parent, center, style, floors, landmark)
	local bs = Config.BlockSize
	local width, depth = style.width, style.depth
	local v = Config.Visuals
	local material = style.materials[rng:NextInteger(1, #style.materials)]
	local baseColor = style.palette[rng:NextInteger(1, #style.palette)]

	-- Yard or plaza under the building
	newPart(parent, Vector3.new(26, 0.3, 26), CFrame.new(center + Vector3.new(0, 0.15, 0)), style.ground,
		Enum.Material.Concrete).Name = "Yard"

	-- Blocks
	for floor = 0, floors - 1 do
		local health = math.max(40, Config.BlockHealth - floor * 8)

		for x = 0, width - 1 do
			for z = 0, depth - 1 do
				local offset = Vector3.new(
					(x - (width - 1) / 2) * bs,
					floor * bs + bs / 2,
					(z - (depth - 1) / 2) * bs
				)
				local pos = center + offset

				local block = newPart(parent, Vector3.new(bs, bs, bs), CFrame.new(pos),
					Visuals.BlockColor(baseColor, floor, floors), material)
				block.Name = "Block"
				makeBreakable(block, health, "Concrete")

				if floor == 0 then
					Visuals.Overlay(block, v.TextureIds.Grime, Enum.NormalId.Front, v.StudsPerTile, 0.55)
				elseif math.random() < v.NoiseChance then
					Visuals.Overlay(block, v.TextureIds.Noise, Enum.NormalId.Front, v.StudsPerTile, 0.7)
				end

				-- Windows on outer faces. Some are lit from inside.
				if math.random() < style.glass then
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
						local lit = math.random() < Config.LitWindowChance
						local pane = newPart(parent, paneSize, CFrame.new(pos + normal * (bs / 2 + 0.2)),
							lit and Color3.fromRGB(255, 205, 135) or Color3.fromRGB(150, 200, 230),
							lit and Enum.Material.Neon or Enum.Material.Glass)
						pane.Name = "Window"
						pane.Transparency = lit and 0.2 or 0.45
						makeBreakable(pane, Config.GlassHealth, "Glass")
					end
				end
			end
		end
	end

	local roofY = floors * bs

	-- Ledges (downtown towers)
	if style.ledges then
		local ledgeColor = baseColor:Lerp(Color3.new(1, 1, 1), 0.25)
		for floor = 1, floors - 1 do
			for side = -1, 1, 2 do
				local ledge = newPart(parent, Vector3.new(width * bs + 0.8, 0.5, 1),
					CFrame.new(center + Vector3.new(0, floor * bs, side * (depth * bs / 2 + 0.5))),
					ledgeColor, material)
				ledge.Name = "Ledge"
				makeBreakable(ledge, 25, "Concrete")
			end
		end
	end

	-- Pitched-roof look for houses
	if style.roofColor then
		local roof = newPart(parent, Vector3.new(width * bs + 2, 1.5, depth * bs + 2),
			CFrame.new(center + Vector3.new(0, roofY + 0.75, 0)), style.roofColor, Enum.Material.Slate)
		roof.Name = "Roof"
		makeBreakable(roof, 40, "Concrete")
	end

	if style.units and rng:NextNumber() < Config.RooftopUnitChance then
		local unit = newPart(parent, Vector3.new(3, 2, 2),
			CFrame.new(center + Vector3.new(rng:NextNumber(-6, 6), roofY + 1, rng:NextNumber(-6, 6))),
			Color3.fromRGB(150, 155, 160), Enum.Material.Metal)
		unit.Name = "AirCon"
		makeBreakable(unit, 30, "Metal")
	end

	-- Industrial: smokestack and a gas tank that explodes
	if style.stack then
		local stack = newPart(parent, Vector3.new(10, 2.5, 2.5),
			CFrame.new(center + Vector3.new(-width * bs / 2 + 3, roofY + 5, -depth * bs / 2 + 3)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(110, 105, 100), Enum.Material.Metal)
		stack.Name = "Smokestack"
		stack.Shape = Enum.PartType.Cylinder
		makeBreakable(stack, 60, "Metal")
	end
	if style.tank then
		local tank = newPart(parent, Vector3.new(10, 6, 6),
			CFrame.new(center + Vector3.new(0, 5, depth * bs / 2 + 5)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(190, 190, 200), Enum.Material.Metal)
		tank.Name = "GasTank"
		tank.Shape = Enum.PartType.Cylinder
		makeExplosive(tank, 150, 16, 220)
	end

	if landmark then
		newPart(parent, Vector3.new(0.5, 20, 0.5), CFrame.new(center + Vector3.new(0, roofY + 10, 0)),
			Color3.fromRGB(60, 60, 65), Enum.Material.Metal).Name = "Antenna"
	end
end

local function makeCannon(parent, cf)
	local model = Instance.new("Model")
	model.Name = "Cannon"

	-- Base is static. Turret and barrel are breakable and move with aim.
	local base = newPart(model, Vector3.new(4, 2, 4), cf * CFrame.new(0, 1, 0),
		Color3.fromRGB(70, 80, 70), Enum.Material.Metal)
	base.Name = "Base"

	local pivot = cf.Position + Vector3.new(0, 2.5, 0)

	local turret = newPart(model, Vector3.new(3, 2, 3), CFrame.new(pivot),
		Color3.fromRGB(85, 95, 85), Enum.Material.Metal)
	turret.Name = "Turret"
	makeBreakable(turret, Config.CannonTurretHealth, "Metal")

	local barrel = newPart(model, Vector3.new(1.4, 1.4, 6), CFrame.new(pivot) * CFrame.new(0, 0, -3),
		Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	barrel.Name = "Barrel"
	makeBreakable(barrel, Config.CannonBarrelHealth, "Metal")

	model:SetAttribute("Pivot", pivot)
	model.PrimaryPart = base
	model.Parent = parent
	return model
end

-- Lobby stays on the ground at the origin. New players spawn here before going into the city.
function MapBuilder.BuildLobby()
	local old = Workspace:FindFirstChild("Lobby")
	if old then old:Destroy() end

	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"

	newPart(lobby, Vector3.new(60, 2, 60), CFrame.new(0, -1, 0), Color3.fromRGB(60, 60, 70), Enum.Material.Concrete)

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
	local o = Config.MapOrigin
	local old = Workspace:FindFirstChild("Map")
	if old then old:Destroy() end

	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = Workspace

	local size = Config.MapGroundSize
	local grid = Config.BuildingGridSize
	local spacing = Config.BuildingSpacing
	local mid = (grid - 1) / 2
	local v = Config.Visuals

	-- Ground
	local ground = newPart(map, Vector3.new(size, 4, size), CFrame.new(o + Vector3.new(0, -2, 0)),
		Color3.fromRGB(88, 128, 78), Enum.Material.Grass)
	ground.Name = "Ground"
	Visuals.Overlay(ground, v.TextureIds.Stud, Enum.NormalId.Top, v.StudsPerTile * 4, 0.6)

	-- Roads with lane markings
	local roads = Instance.new("Folder")
	roads.Name = "Roads"
	roads.Parent = map
	for i = 0, grid - 2 do
		local lane = (i + 0.5 - mid) * spacing
		newPart(roads, Vector3.new(8, 0.2, size), CFrame.new(o + Vector3.new(lane, 0.1, 0)),
			Color3.fromRGB(60, 60, 65), Enum.Material.Concrete)
		newPart(roads, Vector3.new(size, 0.2, 8), CFrame.new(o + Vector3.new(0, 0.1, lane)),
			Color3.fromRGB(60, 60, 65), Enum.Material.Concrete)
		for k = 0, 9 do
			local z = -size / 2 + 20 + k * (size - 40) / 9
			newPart(roads, Vector3.new(0.4, 0.1, 6), CFrame.new(o + Vector3.new(lane, 0.22, z)),
				Color3.fromRGB(235, 235, 230), Enum.Material.SmoothPlastic)
		end
	end

	-- Sealed boundary
	local boundary = Instance.new("Folder")
	boundary.Name = "Boundary"
	boundary.Parent = map
	local wallHeight = Config.CeilingHeight
	for _, data in ipairs({
		{ Vector3.new(4, wallHeight, size), Vector3.new(size / 2, wallHeight / 2, 0) },
		{ Vector3.new(4, wallHeight, size), Vector3.new(-size / 2, wallHeight / 2, 0) },
		{ Vector3.new(size, wallHeight, 4), Vector3.new(0, wallHeight / 2, size / 2) },
		{ Vector3.new(size, wallHeight, 4), Vector3.new(0, wallHeight / 2, -size / 2) },
	}) do
		local wall = newPart(boundary, data[1], CFrame.new(o + data[2]), Color3.new(1, 1, 1))
		wall.Transparency = 1
		wall.Name = "Wall"
	end

	local ceiling = newPart(boundary, Vector3.new(size, 2, size), CFrame.new(o + Vector3.new(0, Config.CeilingHeight, 0)),
		Color3.new(1, 1, 1))
	ceiling.Transparency = 1
	ceiling.Name = "Ceiling"

	local kill = newPart(boundary, Vector3.new(size + 40, 2, size + 40),
		CFrame.new(o + Vector3.new(0, -Config.KillDepth, 0)), Color3.new(1, 0, 0))
	kill.Transparency = 1
	kill.CanCollide = false
	kill.Name = "KillPlane"
	kill.Touched:Connect(function(hit)
		local model = hit:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end)

	-- Districts
	local districts = Instance.new("Folder")
	districts.Name = "Districts"
	districts.Parent = map

	for i = 0, grid - 1 do
		for j = 0, grid - 1 do
			local center = o + Vector3.new((i - mid) * spacing, 0, (j - mid) * spacing)
			local isLandmark = (i == mid and j == mid)
			local isDowntown = math.abs(i - mid) <= 1 and math.abs(j - mid) <= 1

			local kind
			if isDowntown then
				kind = "Downtown"
			else
				local r = rng:NextNumber()
				kind = r < 0.45 and "Suburb" or (r < 0.75 and "Industrial" or "Park")
			end

			if kind == "Park" then
				buildPark(districts, center)
			else
				local style = STYLES[kind]
				local floors = isLandmark and (style.maxFloors + 4)
					or rng:NextInteger(style.minFloors, style.maxFloors)
				buildBuilding(districts, center, style, floors, isLandmark)
			end
		end
	end

	-- Cannons at street intersections
	local cannonsFolder = Instance.new("Folder")
	cannonsFolder.Name = "Cannons"
	cannonsFolder.Parent = map

	local cells = {}
	for i = 0, grid - 2 do
		for j = 0, grid - 2 do
			table.insert(cells, { i = i, j = j })
		end
	end
	local cannonCells = {}
	for _ = 1, math.min(Config.CannonCount, #cells) do
		local cell = table.remove(cells, rng:NextInteger(1, #cells))
		cannonCells[cell.i .. "," .. cell.j] = true
		makeCannon(cannonsFolder, CFrame.new(o + Vector3.new(
			(cell.i + 0.5 - mid) * spacing, 0, (cell.j + 0.5 - mid) * spacing)))
	end

	-- Crates in the gaps
	local crates = Instance.new("Folder")
	crates.Name = "Crates"
	crates.Parent = map
	for i = 0, grid - 2 do
		for j = 0, grid - 2 do
			if not cannonCells[i .. "," .. j] then
				for _ = 1, rng:NextInteger(1, 2) do
					local x = (i + 0.5 - mid) * spacing + rng:NextNumber(-5, 5)
					local z = (j + 0.5 - mid) * spacing + rng:NextNumber(-5, 5)
					local crate = newPart(crates, Vector3.new(4, 4, 4), CFrame.new(o + Vector3.new(x, 2, z)),
						Color3.fromRGB(170, 120, 70), Enum.Material.Wood)
					crate.Name = "Crate"
					makeBreakable(crate, Config.CrateHealth, "Wood")
				end
			end
		end
	end

	-- Street props
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = map

	for i = 0, grid - 2 do
		local lane = (i + 0.5 - mid) * spacing
		for _ = 1, 3 do
			local z = rng:NextNumber(-size / 2 + 20, size / 2 - 20)
			local roll = rng:NextNumber()

			if roll < Config.TankerChance then
				local tanker = newPart(props, Vector3.new(14, 5, 5),
					CFrame.new(o + Vector3.new(lane, 2.5, z)) * CFrame.Angles(0, math.rad(90), 0),
					Color3.fromRGB(235, 235, 235), Enum.Material.Metal)
				tanker.Name = "GasTanker"
				tanker.Shape = Enum.PartType.Cylinder
				makeExplosive(tanker, Config.TankerHealth, Config.TankerRadius, Config.TankerDamage)

			elseif roll < Config.TankerChance + Config.BarrelChance then
				local barrel = newPart(props, Vector3.new(4, 2.4, 2.4),
					CFrame.new(o + Vector3.new(lane + rng:NextNumber(-3, 3), 2, z)) * CFrame.Angles(0, 0, math.rad(90)),
					Color3.fromRGB(200, 60, 45), Enum.Material.Metal)
				barrel.Name = "FuelBarrel"
				barrel.Shape = Enum.PartType.Cylinder
				makeExplosive(barrel, Config.BarrelHealth, Config.BarrelRadius, Config.BarrelDamage)

			elseif roll < Config.TankerChance + Config.BarrelChance + Config.CarChance then
				local carColor = Color3.fromRGB(rng:NextInteger(60, 230), rng:NextInteger(60, 230), rng:NextInteger(60, 230))
				local body = newPart(props, Vector3.new(4, 2, 7), CFrame.new(o + Vector3.new(lane, 1.2, z)),
					carColor, Enum.Material.Metal)
				body.Name = "CarBody"
				makeBreakable(body, Config.CarHealth, "Metal")

				local cabin = newPart(props, Vector3.new(3.4, 1.6, 3.6), CFrame.new(o + Vector3.new(lane, 3, z)),
					Color3.fromRGB(120, 150, 170), Enum.Material.Glass)
				cabin.Name = "CarCabin"
				cabin.Transparency = 0.3
				makeBreakable(cabin, Config.GlassHealth, "Glass")
			end
		end
	end

	-- Lamps and trees along the sidewalks
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = map
	for i = 0, grid - 2 do
		local lane = (i + 0.5 - mid) * spacing
		for side = -1, 1, 2 do
			local z = rng:NextNumber(-size / 2 + 20, size / 2 - 20)
			addLamp(decor, o + Vector3.new(lane + side * 6, 0, z))
		end
		local z = rng:NextNumber(-size / 2 + 20, size / 2 - 20)
		addTree(decor, o + Vector3.new(lane - 6, 0, z))
	end

	-- Street spawns: players are teleported to one of these at round start
	local spawns = Instance.new("Folder")
	spawns.Name = "Spawns"
	spawns.Parent = map
	for _ = 1, 16 do
		local lane = (rng:NextInteger(0, grid - 2) + 0.5 - mid) * spacing
		local z = rng:NextNumber(-size / 2 + 30, size / 2 - 30)
		local spawn = Instance.new("Part")
		spawn.Name = "StreetSpawn"
		spawn.Size = Vector3.new(4, 1, 4)
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.Transparency = 1
		spawn.CFrame = CFrame.new(o + Vector3.new(lane, 0.5, z))
		spawn.Parent = spawns
	end

	return map
end

return MapBuilder
