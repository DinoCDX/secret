-- Every tunable number and visual setting lives here. The city layout itself lives in CityPlan.lua.
local Config = {
	-- Rounds
	MinPlayers = 1,
	RoundLength = 300,
	IntermissionLength = 15,

	-- Sky map
	MapOrigin = Vector3.new(0, 500, 0),
	CeilingHeight = 200,
	KillDepth = 60,

	-- City scale. A cell is one square of the plan. Roads run along cell edges.
	CellSize = 120,
	MapGroundSize = 1200,
	BlockSize = 10, -- one building block, which is also one storey
	BlockHealth = 100,
	GlassHealth = 25,
	CrateHealth = 40,
	GroundHealth = 90,
	LotPieceHealth = 80,
	RoadSegmentHealth = 60,
	ManholeHealth = 60,
	VaultHealth = 180,
	SkybridgeHealth = 80,
	FireEscapeHealth = 40,

	SewerFloorY = -20,
	SewerWallHeight = 15,
	SewerDoorway = 12,

	-- Vehicles and explosives
	CarHealth = 80,
	TankerHealth = 250,
	TankerRadius = 22,
	TankerDamage = 350,
	BarrelHealth = 50,
	BarrelRadius = 10,
	BarrelDamage = 90,

	-- Breaking
	FragmentGrid = 3,
	FragmentCounts = {
		Concrete = 6,
		Glass = 8,
		Wood = 5,
		Metal = 7,
		Explosive = 8,
	},

	-- Performance
	ShadowsEnabled = false,
	MaxActiveDebris = 150,
	DebrisLifetime = 5,
	DebrisShrinkTime = 1.2, -- pieces shrink to nothing over this many seconds before they are removed
	MaxCapsules = 12,

	-- DNA capsules
	CapsuleSpawnInterval = 12,

	-- Items
	ItemPickupCount = 12,
	ItemRespawnTime = 20,

	-- Player base values (upgrades multiply these). Walk speed is raised to suit the larger city.
	BaseWalkSpeed = 20,
	BaseJumpPower = 50,
	BaseMaxHealth = 100,
	MaxUpgradeBonus = 3.0,

	-- Jump pads (positions come from CityPlan)
	JumpPadForce = 120,
	JumpPadHorizontal = 45,
	JumpPadCooldown = 0.6,

	-- Hammer mods: rolled from capsules while a hammer is held
	HammerModChance = 0.3,
	HammerMods = {
		Power = { label = "HAMMER POWER", base = 0.15 },
		Reach = { label = "HAMMER REACH", base = 0.12 },
		Launch = { label = "HAMMER LAUNCH", base = 0.20 },
		Quick = { label = "HAMMER SPEED", base = 0.10 },
	},

	-- Starting item given on every spawn
	StarterItem = "Hammer",

	SpeedPadMultiplier = 1.8,
	SpeedPadDuration = 2.5,
	SpeedPadCooldown = 0.5,
	TeleportCooldown = 3,

	NpcHealth = 60,
	NpcScore = 40,
	NpcCorpseTime = 6,

	-- Cannons
	CannonCooldown = 2,
	CannonBaseRadius = 12,
	CannonBaseDamage = 120,
	CannonMaxRange = 340,
	CannonMinElevation = -10,
	CannonMaxElevation = 60,
	CannonTurretHealth = 160,
	CannonBarrelHealth = 120,

	-- Explosion push
	SelfBlastForce = 150,
	PlayerKnockback = 90,
	PlayerBlastDamage = 10,

	-- Sabotage
	RagdollDuration = 3,
	RagdollCooldown = 5,
	RagdollMinCloseness = 0.25,
	SabotageScore = 25,

	-- Upgrades. base = bonus for a Common roll. Tiers multiply this.
	UpgradeStats = {
		Speed = { label = "SPEED", base = 0.10 },
		JumpHeight = { label = "JUMP", base = 0.12 },
		RagdollTime = { label = "RAGDOLL", base = 0.15 },
		BlastPower = { label = "BLAST", base = 0.12 },
		BlastRadius = { label = "RADIUS", base = 0.10 },
		Health = { label = "HEALTH", base = 0.15 },
		Armor = { label = "ARMOR", base = 0.12 },
		Haste = { label = "HASTE", base = 0.08 },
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
		-- Paste rbxassetid:// IDs of textures you uploaded to Roblox. Empty values are skipped.
		TextureIds = {
			Stud = "",
			Noise = "",
			Grime = "",
		},
		StudsPerTile = 4,
		NoiseChance = 0.35,
		ColorNoise = 0.05,
	},
}

return Config
