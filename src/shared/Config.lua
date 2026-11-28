-- Every tunable number and visual setting lives here.
local Config = {
	-- Rounds
	MinPlayers = 1,
	RoundLength = 150,
	IntermissionLength = 15,

	-- Sky map
	MapOrigin = Vector3.new(0, 500, 0),
	CeilingHeight = 150,
	KillDepth = 60,

	-- City layout. Grid is 7x7 blocks of districts. Ground covers the grid plus a margin.
	BuildingGridSize = 9,
	BuildingSpacing = 40,
	MapGroundSize = 400,
	BlockSize = 8,
	BlockHealth = 100,
	GlassHealth = 25,
	CrateHealth = 40,
	LitWindowChance = 0.2,
	RooftopUnitChance = 0.6,

	-- Street props
	CannonCount = 8,
	CannonTurretHealth = 160,
	CannonBarrelHealth = 120,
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
	DebrisShrinkTime = 1.2,  -- pieces shrink to nothing over this many seconds before they are removed
	MaxCapsules = 12,

	-- DNA capsules
	CapsuleSpawnInterval = 12,

	-- Items
	ItemPickupCount = 12,
	ItemRespawnTime = 20,

	-- Player base values (upgrades multiply these)
	BaseWalkSpeed = 16,
	BaseJumpPower = 50,
	BaseMaxHealth = 100,
	MaxUpgradeBonus = 3.0,

	-- Jump pads
	JumpPadCount = 16,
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

	-- Cannons
	CannonCooldown = 2,
	CannonBaseRadius = 12,
	CannonBaseDamage = 120,
	CannonMaxRange = 300,
	CannonMinElevation = -10,
	CannonMaxElevation = 60,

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
