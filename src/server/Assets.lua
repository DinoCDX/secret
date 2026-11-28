-- Prefab builders for the city. Each function builds one finished piece (a car, a lamp, a house, a crane)
-- at a base CFrame that sits on the ground surface, so MapBuilder decides where things go and this module
-- decides what they look like. Breakable pieces use the same tags and attributes as the rest of the map,
-- so destruction and support checks treat them like any other part.
local CollectionService = game:GetService("CollectionService")
local Config = require(game.ReplicatedStorage.Shared.Config)

local Assets = {}

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Assets.Part(parent, size, cf, color, material, name)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Name = name or "Part"
	p.Parent = parent
	return p
end

function Assets.Breakable(p, health, breakType)
	p:SetAttribute("Health", health)
	p:SetAttribute("MaxHealth", health)
	p:SetAttribute("BreakType", breakType)
	CollectionService:AddTag(p, "Breakable")
	return p
end

function Assets.Explosive(p, health, radius, damage)
	p:SetAttribute("Health", health)
	p:SetAttribute("MaxHealth", health)
	p:SetAttribute("BreakType", "Explosive")
	p:SetAttribute("ExplosionRadius", radius)
	p:SetAttribute("ExplosionDamage", damage)
	CollectionService:AddTag(p, "Explosive")
	return p
end

-- Attached parts fall when their host falls
function Assets.Attach(p, host)
	local ref = Instance.new("ObjectValue")
	ref.Name = "Host"
	ref.Value = host
	ref.Parent = p
	return p
end

-- A wheel with its axle along X. Cosmetic only.
local function wheel(m, cf, x, z)
	local w = Assets.Part(m, Vector3.new(0.8, 1.8, 1.8), cf * CFrame.new(x, 0.9, z),
		Color3.fromRGB(28, 28, 30), Enum.Material.Plastic, "Wheel")
	w.Shape = Enum.PartType.Cylinder
	w.CanCollide = false
	return w
end

function Assets.Car(parent, cf, color, variant)
	local m = model(parent, variant or "Car")
	Assets.Breakable(Assets.Part(m, Vector3.new(4.2, 1.8, 8), cf * CFrame.new(0, 1.1, 0),
		color, Enum.Material.Metal, "CarBody"), Config.CarHealth, "Metal")

	local cabin = Assets.Breakable(Assets.Part(m, Vector3.new(3.6, 1.5, 4), cf * CFrame.new(0, 2.75, -0.4),
		Color3.fromRGB(120, 150, 170), Enum.Material.Glass, "CarCabin"), Config.GlassHealth, "Glass")
	cabin.Transparency = 0.3

	for _, x in ipairs({ -2.1, 2.1 }) do
		wheel(m, cf, x, -2.8)
		wheel(m, cf, x, 2.8)
	end

	if variant == "Taxi" then
		local sign = Assets.Part(m, Vector3.new(1.4, 0.5, 0.6), cf * CFrame.new(0, 3.85, -0.4),
			Color3.fromRGB(255, 240, 150), Enum.Material.Neon, "TaxiSign")
		sign.CanCollide = false
	end
	return m
end

function Assets.Bus(parent, cf)
	local m = model(parent, "Bus")
	Assets.Breakable(Assets.Part(m, Vector3.new(5.4, 5, 15), cf * CFrame.new(0, 2.7, 0),
		Color3.fromRGB(230, 180, 40), Enum.Material.Metal, "BusBody"), 180, "Metal")

	for _, side in ipairs({ -1, 1 }) do
		local windows = Assets.Part(m, Vector3.new(0.2, 1.6, 12.5), cf * CFrame.new(side * 2.72, 3.6, 0),
			Color3.fromRGB(70, 90, 110), Enum.Material.Glass, "BusWindows")
		windows.Transparency = 0.35
		windows.CanCollide = false
	end

	for _, z in ipairs({ -5, 5 }) do
		wheel(m, cf, 2.5, z)
		wheel(m, cf, -2.5, z)
	end
	return m
end

function Assets.Truck(parent, cf, cargoColor)
	local m = model(parent, "Truck")
	Assets.Breakable(Assets.Part(m, Vector3.new(4.4, 3.6, 3.8), cf * CFrame.new(0, 2.0, -5.2),
		Color3.fromRGB(70, 90, 120), Enum.Material.Metal, "TruckCab"), 90, "Metal")
	Assets.Breakable(Assets.Part(m, Vector3.new(4.6, 4.8, 9), cf * CFrame.new(0, 2.6, 1.8),
		cargoColor, Enum.Material.Metal, "TruckCargo"), 90, "Metal")

	for _, x in ipairs({ -2.2, 2.2 }) do
		wheel(m, cf, x, -5.2)
		wheel(m, cf, x, 4.4)
	end
	return m
end

function Assets.Tanker(parent, cf)
	local m = model(parent, "Tanker")
	local tank = Assets.Part(m, Vector3.new(14, 5, 5), cf * CFrame.new(0, 2.7, 0) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromRGB(235, 235, 235), Enum.Material.Metal, "GasTanker")
	tank.Shape = Enum.PartType.Cylinder
	Assets.Explosive(tank, Config.TankerHealth, Config.TankerRadius, Config.TankerDamage)

	Assets.Breakable(Assets.Part(m, Vector3.new(4.4, 3.6, 3.8), cf * CFrame.new(0, 2.0, -9.5),
		Color3.fromRGB(190, 60, 45), Enum.Material.Metal, "TankerCab"), 90, "Metal")

	for _, x in ipairs({ -2.2, 2.2 }) do
		wheel(m, cf, x, -9.5)
		wheel(m, cf, x, 4.5)
	end
	return m
end

-- Lamp on a sidewalk. The arm points along local -Z. Arm and head fall with the pole.
function Assets.StreetLamp(parent, cf, withLight)
	local m = model(parent, "StreetLamp")
	local pole = Assets.Breakable(Assets.Part(m, Vector3.new(0.6, 11, 0.6), cf * CFrame.new(0, 5.5, 0),
		Color3.fromRGB(40, 40, 45), Enum.Material.Metal, "LampPole"), 40, "Metal")

	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(0.4, 0.4, 3.4), cf * CFrame.new(0, 10.8, -1.7),
		Color3.fromRGB(40, 40, 45), Enum.Material.Metal, "LampArm"), 25, "Metal"), pole)

	local head = Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(1.2, 0.5, 1.2), cf * CFrame.new(0, 10.4, -3.4),
		Color3.fromRGB(255, 235, 190), Enum.Material.Neon, "LampHead"), 20, "Glass"), pole)

	if withLight then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 215, 160)
		light.Brightness = 1
		light.Range = 18
		light.Parent = head
	end
	return m
end

function Assets.TrafficSignal(parent, cf)
	local m = model(parent, "TrafficSignal")
	local pole = Assets.Breakable(Assets.Part(m, Vector3.new(0.5, 9, 0.5), cf * CFrame.new(0, 4.5, 0),
		Color3.fromRGB(60, 60, 65), Enum.Material.Metal, "SignalPole"), 40, "Metal")

	local head = Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(1.1, 3, 1.1), cf * CFrame.new(0, 8.2, 0),
		Color3.fromRGB(35, 35, 40), Enum.Material.Metal, "SignalHead"), 20, "Metal"), pole)

	local lensColors = { Color3.fromRGB(255, 60, 60), Color3.fromRGB(255, 200, 60), Color3.fromRGB(80, 255, 120) }
	for i, color in ipairs(lensColors) do
		local lens = Assets.Part(m, Vector3.new(0.2, 0.7, 0.7), cf * CFrame.new(0.6, 8.2 + (2 - i) * 0.9, 0),
			color, Enum.Material.Neon, "SignalLens")
		lens.CanCollide = false
		Assets.Attach(Assets.Breakable(lens, 5, "Glass"), head)
	end
	return m
end

-- Bus shelter with a bench inside. Long axis is local Z.
function Assets.BusShelter(parent, cf)
	local m = model(parent, "BusShelter")
	local postA = Assets.Breakable(Assets.Part(m, Vector3.new(0.3, 3.2, 0.3), cf * CFrame.new(0, 1.6, -3), Color3.fromRGB(80, 80, 85), Enum.Material.Metal, "ShelterPost"), 30, "Metal")
	local postB = Assets.Breakable(Assets.Part(m, Vector3.new(0.3, 3.2, 0.3), cf * CFrame.new(0, 1.6, 3), Color3.fromRGB(80, 80, 85), Enum.Material.Metal, "ShelterPost"), 30, "Metal")
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(3.4, 0.4, 7.4), cf * CFrame.new(0, 3.4, 0), Color3.fromRGB(70, 110, 140), Enum.Material.Glass, "ShelterRoof"), 30, "Glass"), postA)
	local glass = Assets.Part(m, Vector3.new(0.2, 2.4, 6.4), cf * CFrame.new(-1.5, 1.8, 0), Color3.fromRGB(150, 200, 230), Enum.Material.Glass, "ShelterGlass")
	glass.Transparency = 0.5
	glass.CanCollide = false
	Assets.Attach(Assets.Breakable(glass, 25, "Glass"), postB)
	Assets.Bench(m, cf * CFrame.new(0.9, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
	return m
end

function Assets.Bench(parent, cf)
	local m = model(parent, "Bench")
	Assets.Breakable(Assets.Part(m, Vector3.new(4, 0.5, 1.2), cf * CFrame.new(0, 1.0, 0),
		Color3.fromRGB(120, 85, 50), Enum.Material.Wood, "BenchSeat"), 25, "Wood")
	for _, x in ipairs({ -1.6, 1.6 }) do
		Assets.Part(m, Vector3.new(0.3, 1, 1), cf * CFrame.new(x, 0.5, 0), Color3.fromRGB(50, 50, 55), Enum.Material.Metal, "BenchLeg")
	end
	return m
end

function Assets.Tree(parent, cf, crownColor)
	local m = model(parent, "Tree")
	local trunk = Assets.Breakable(Assets.Part(m, Vector3.new(1.4, 6, 1.4), cf * CFrame.new(0, 3, 0),
		Color3.fromRGB(95, 70, 45), Enum.Material.Wood, "TreeTrunk"), 30, "Wood")
	local crown = Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(7, 7, 7), cf * CFrame.new(0, 9.5, 0),
		crownColor, Enum.Material.Grass, "TreeCrown"), 10, "Wood"), trunk)
	crown.Shape = Enum.PartType.Ball
	return m
end

function Assets.Hydrant(parent, cf)
	return Assets.Breakable(Assets.Part(parent, Vector3.new(1.4, 2.4, 1.4), cf * CFrame.new(0, 1.2, 0),
		Color3.fromRGB(200, 50, 40), Enum.Material.Metal, "Hydrant"), 15, "Metal")
end

function Assets.Mailbox(parent, cf)
	local m = model(parent, "Mailbox")
	local post = Assets.Breakable(Assets.Part(m, Vector3.new(0.3, 2, 0.3), cf * CFrame.new(0, 1, 0),
		Color3.fromRGB(80, 80, 85), Enum.Material.Metal, "MailboxPost"), 15, "Metal")
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(1, 0.8, 1.4), cf * CFrame.new(0, 2.2, 0),
		Color3.fromRGB(60, 90, 160), Enum.Material.Metal, "Mailbox"), 20, "Metal"), post)
	return m
end

function Assets.Bin(parent, cf)
	return Assets.Breakable(Assets.Part(parent, Vector3.new(1.6, 2.4, 1.6), cf * CFrame.new(0, 1.2, 0),
		Color3.fromRGB(60, 90, 70), Enum.Material.Metal, "TrashBin"), 30, "Metal")
end

function Assets.Hedge(parent, cf, length)
	return Assets.Part(parent, Vector3.new(length, 1.6, 1.6), cf * CFrame.new(0, 0.8, 0),
		Color3.fromRGB(55, 100, 55), Enum.Material.Grass, "Hedge")
end

-- A detached house: walls, a slate roof, a door, and front windows that fall with the walls
function Assets.House(parent, cf, wallColor, roofColor)
	local m = model(parent, "House")
	local body = Assets.Breakable(Assets.Part(m, Vector3.new(14, 9, 14), cf * CFrame.new(0, 4.5, 0),
		wallColor, Enum.Material.Brick, "HouseBody"), 80, "Concrete")

	local pitch = math.atan2(4, 7.2)
	local slope = math.sqrt(7.2 * 7.2 + 4 * 4)
	for _, side in ipairs({ -1, 1 }) do
		local slab = Assets.Breakable(Assets.Part(m, Vector3.new(slope, 0.8, 15.6),
			cf * CFrame.new(side * 3.7, 11.2, 0) * CFrame.Angles(0, 0, -side * pitch),
			roofColor, Enum.Material.Slate, "HouseRoof"), 40, "Concrete")
		Assets.Attach(slab, body)
	end
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(2, 4, 2), cf * CFrame.new(4.5, 13, -4),
		Color3.fromRGB(120, 80, 70), Enum.Material.Brick, "Chimney"), 35, "Concrete"), body)

	Assets.Part(m, Vector3.new(2.6, 4.4, 0.3), cf * CFrame.new(0, 2.2, 7.15), Color3.fromRGB(110, 70, 40), Enum.Material.Wood, "HouseDoor")
	for _, x in ipairs({ -3.6, 3.6 }) do
		Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(0.5, 4.6, 0.5), cf * CFrame.new(x, 2.3, 9.5),
			Color3.fromRGB(235, 230, 220), Enum.Material.Wood, "PorchPost"), 20, "Wood"), body)
	end
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(8.6, 0.5, 4.6), cf * CFrame.new(0, 4.8, 9.2),
		roofColor, Enum.Material.Slate, "PorchRoof"), 25, "Concrete"), body)
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(4, 0.6, 1.4), cf * CFrame.new(0, 0.3, 11.2),
		Color3.fromRGB(175, 170, 165), Enum.Material.Concrete, "PorchStep"), 20, "Concrete"), body)

	for _, x in ipairs({ -3.6, 3.6 }) do
		Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(2.6, 2.6, 0.2), cf * CFrame.new(x, 5.5, 7.1),
			Color3.fromRGB(150, 200, 230), Enum.Material.Glass, "HouseWindow"), 25, "Glass"), body)
	end
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(0.2, 2.6, 2.6), cf * CFrame.new(7.1, 5.5, 0),
		Color3.fromRGB(150, 200, 230), Enum.Material.Glass, "HouseWindow"), 25, "Glass"), body)
	return m
end

-- A long industrial shed with a flat roof and a roll-up door on its front
function Assets.Warehouse(parent, cf, wallColor)
	local m = model(parent, "Warehouse")
	local body = Assets.Breakable(Assets.Part(m, Vector3.new(34, 12, 40), cf * CFrame.new(0, 6, 0),
		wallColor, Enum.Material.Metal, "WarehouseBody"), 200, "Metal")
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(35.4, 0.8, 41.4), cf * CFrame.new(0, 12.4, 0),
		Color3.fromRGB(90, 90, 96), Enum.Material.Metal, "WarehouseRoof"), 60, "Metal"), body)
	Assets.Part(m, Vector3.new(10, 8, 0.2), cf * CFrame.new(0, 4, 20.1), Color3.fromRGB(60, 60, 66), Enum.Material.Metal, "RollDoor")
	return m
end

-- An upright fuel barrel. Explosive, so it is sized by the barrel config values.
function Assets.FuelBarrel(parent, cf)
	local barrel = Assets.Part(parent, Vector3.new(4, 2.4, 2.4), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(200, 60, 45), Enum.Material.Metal, "FuelBarrel")
	barrel.Shape = Enum.PartType.Cylinder
	Assets.Explosive(barrel, Config.BarrelHealth, Config.BarrelRadius, Config.BarrelDamage)
	return barrel
end

-- A vertical storage tank. Explosive tanks are gas tanks.
function Assets.StorageTank(parent, cf, explosive)
	local m = model(parent, explosive and "GasTank" or "StorageTank")
	local body = Assets.Part(m, Vector3.new(14, 9, 9), cf * CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(190, 190, 200), Enum.Material.Metal, "TankBody")
	body.Shape = Enum.PartType.Cylinder
	if explosive then
		Assets.Explosive(body, 150, 16, 220)
	else
		Assets.Breakable(body, 150, "Metal")
	end
	return m
end

function Assets.Container(parent, cf, color)
	return Assets.Breakable(Assets.Part(parent, Vector3.new(8, 8, 20), cf * CFrame.new(0, 4, 0),
		color, Enum.Material.Metal, "Container"), 80, "Metal")
end

function Assets.Crate(parent, cf)
	return Assets.Breakable(Assets.Part(parent, Vector3.new(4, 4, 4), cf * CFrame.new(0, 2, 0),
		Color3.fromRGB(170, 120, 70), Enum.Material.Wood, "Crate"), Config.CrateHealth, "Wood")
end

-- A yellow tower crane. The jib sits on the mast and falls with it.
function Assets.Crane(parent, cf)
	local m = model(parent, "Crane")
	local mast = Assets.Breakable(Assets.Part(m, Vector3.new(3, 60, 3), cf * CFrame.new(0, 30, 0),
		Color3.fromRGB(230, 180, 40), Enum.Material.Metal, "CraneMast"), 150, "Metal")
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(44, 2, 3), cf * CFrame.new(-8, 58, 0),
		Color3.fromRGB(230, 180, 40), Enum.Material.Metal, "CraneJib"), 80, "Metal"), mast)
	Assets.Part(m, Vector3.new(6, 3, 4), cf * CFrame.new(10, 57, 0), Color3.fromRGB(90, 90, 96), Enum.Material.Metal, "CraneCounterweight")
	return m
end

-- A for-sale sign on a post
function Assets.Sign(parent, cf)
	local m = model(parent, "ForSaleSign")
	local post = Assets.Breakable(Assets.Part(m, Vector3.new(0.5, 6, 0.5), cf * CFrame.new(0, 3, 0),
		Color3.fromRGB(70, 70, 75), Enum.Material.Metal, "SignPost"), 30, "Metal")
	Assets.Attach(Assets.Breakable(Assets.Part(m, Vector3.new(6, 3, 0.3), cf * CFrame.new(0, 5, 0.6),
		Color3.fromRGB(240, 200, 60), Enum.Material.SmoothPlastic, "SignBoard"), 25, "Wood"), post)
	return m
end

-- Rubble chunk: breakable concrete that sits on whatever it lands on
function Assets.Rubble(parent, cf, size, color)
	return Assets.Breakable(Assets.Part(parent, Vector3.new(size, size * 0.8, size), cf * CFrame.new(0, size * 0.4, 0),
		color, Enum.Material.Concrete, "Rubble"), 40, "Concrete")
end

return Assets
