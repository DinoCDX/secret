-- Every tunable number and visual setting lives here.
local Config = {
	-- Rounds
	MinPlayers = 1,
	RoundLength = 150,
	IntermissionLength = 15,

	-- Sky map: the city floats here, sealed by walls and a ceiling
	MapOrigin = Vector3.new(0, 500, 0),
	CeilingHeight = 150,         -- height above the city ground
	KillDepth = 60,              -- safety kill plane below the city

	-- City layout
	MapGroundSize = 400,
	BuildingGridSize = 5,
	BuildingSpacing = 40,
	BuildingWidth = 4,
	BuildingDepth = 4,
	BuildingMinFloors = 3,
	BuildingMaxFloors = 7,
	BlockSize = 6,
	BlockHealth = 100,
	GlassChance = 0.6,
	GlassHealth = 25,
	CrateHealth = 40,
	LitWindowChance = 0.2,
	RooftopUnitChance = 0.6,

	-- Street props
	CannonCount = 4,
	CarChance = 0.35,
	CarHealth = 80,
	TankerChance = 0.08,
	TankerHealth = 250,
	TankerRadius = 22,
	TankerDamage = 350,
	BarrelChance = 0.15,
	BarrelHealth = 50,
	BarrelRadius = 10,
	BarrelDamage = 90,

	-- Breaking
	FragmentGrid = 3,            -- sample resolution for Voronoi-style fracture
	FragmentCounts = {           -- seeds (pieces) per material when it breaks
		Concrete = 7,
		Glass = 9,
		Wood = 6,
		Metal = 8,
		Explosive = 8,
	},

	-- DNA capsules (each pickup rolls one upgrade)
	CapsuleSpawnInterval = 12,
	MaxCapsules = 15,

	-- Items found around the city
	ItemPickupCount = 8,
	ItemRespawnTime = 20,

	-- Movement base values (upgrades multiply these)
	BaseWalkSpeed = 16,
	BaseJumpPower = 50,
	MaxUpgradeBonus = 3.0,

	-- Mounted cannons
	CannonCooldown = 2,
	CannonBaseRadius = 12,
	CannonBaseDamage = 120,
	CannonMaxRange = 300,

	-- Explosion push
	SelfBlastForce = 150,
	PlayerKnockback = 90,
	PlayerBlastDamage = 10,

	-- Sabotage
	RagdollDuration = 3,
	RagdollCooldown = 5,
	RagdollMinCloseness = 0.25,
	SabotageScore = 25,

	-- Debris
	MaxActiveDebris = 400,
	DebrisLifetime = 6,

	UpgradeStats = {
		Speed = { label = "SPEED", base = 0.10 },
		JumpHeight = { label = "JUMP", base = 0.12 },
		RagdollTime = { label = "RAGDOLL", base = 0.15 },
		BlastPower = { label = "BLAST", base = 0.12 },
	},

	Tiers = {
		{ name = "Common", weight = 60, multiplier = 1, color = Color3.fromRGB(200, 200, 200) },
		{ name = "Rare", weight = 28, multiplier = 1.8, color = Color3.fromRGB(80, 160, 255) },
		{ name = "Legendary", weight = 10, multiplier = 3, color = Color3.fromRGB(255, 190, 60) },
		{ name = "God", weight = 2, multiplier = 5, color = Color3.fromRGB(255, 80, 220) },
	},

	Items = {
		Hammer = {
			label = "Hammer",
			color = Color3.fromRGB(120, 85, 50),
			cooldown = 1.1,
			reach = 7,
			radius = 8,
			damage = 45,
		},
		RocketLauncher = {
			label = "Rocket Launcher",
			color = Color3.fromRGB(80, 110, 70),
			cooldown = 1.2,
			ammo = 3,
			speed = 180,
			lifetime = 4,
			radius = 16,
			damage = 160,
		},
		Dynamite = {
			label = "Dynamite",
			color = Color3.fromRGB(210, 50, 50),
			cooldown = 0.8,
			ammo = 3,
			throwSpeed = 70,
			fuse = 2.5,
			radius = 14,
			damage = 120,
		},
	},

	Visuals = {
		-- Paste rbxassetid:// IDs of textures YOU uploaded to Roblox (Studio > Asset Manager).
		-- Leave a value empty to skip that overlay.
		TextureIds = {
			Stud = "",
			Noise = "",
			Grime = "",
		},
		StudsPerTile = 4,
		NoiseChance = 0.35,
		ColorNoise = 0.05,
		Palette = {
			Color3.fromRGB(205, 195, 175),
			Color3.fromRGB(150, 160, 178),
			Color3.fromRGB(176, 108, 88),
			Color3.fromRGB(118, 128, 118),
			Color3.fromRGB(212, 200, 125),
			Color3.fromRGB(138, 118, 160),
			Color3.fromRGB(96, 110, 124),
		},
		Materials = {
			Enum.Material.Concrete,
			Enum.Material.Brick,
			Enum.Material.Granite,
			Enum.Material.Slate,
			Enum.Material.SmoothPlastic,
		},
	},
}

return Config
