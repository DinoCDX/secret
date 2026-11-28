-- Every tunable number lives here.
local Config = {
	-- Rounds
	MinPlayers = 1,
	RoundLength = 150,
	IntermissionLength = 15,

	-- Map generation
	MapGroundSize = 400,
	BuildingGridSize = 5,
	BuildingSpacing = 40,
	BuildingWidth = 4,
	BuildingDepth = 4,
	BuildingMinFloors = 3,
	BuildingMaxFloors = 7,
	BlockSize = 6,
	BlockHealth = 100,
	GlassChance = 0.6,           -- chance a perimeter block gets a window pane
	GlassHealth = 25,
	CrateHealth = 40,

	-- DNA capsules (each pickup rolls one upgrade)
	CapsuleSpawnInterval = 12,
	MaxCapsules = 15,

	-- Player movement base values (upgrades multiply these)
	BaseWalkSpeed = 16,
	BaseJumpPower = 50,
	MaxUpgradeBonus = 3.0,       -- each stat caps at +300% total

	-- Cannon
	CannonCooldown = 2.5,
	CannonBaseRadius = 12,
	CannonBaseDamage = 120,
	CannonMaxRange = 300,

	-- Explosion push on players
	SelfBlastForce = 150,        -- rocket-jump launch at point blank
	PlayerKnockback = 90,
	PlayerBlastDamage = 10,

	-- Sabotage
	RagdollDuration = 3,
	RagdollCooldown = 5,
	RagdollMinCloseness = 0.25,
	SabotageScore = 25,

	-- Debris
	MaxActiveDebris = 300,
	DebrisLifetime = 6,

	-- Upgradable stats. base = bonus per common upgrade (before tier multiplier)
	UpgradeStats = {
		Speed = { label = "SPEED", base = 0.10 },
		JumpHeight = { label = "JUMP", base = 0.12 },
		RagdollTime = { label = "RAGDOLL", base = 0.15 },
		BlastPower = { label = "BLAST", base = 0.12 },
	},

	-- Tiers, ordered from rarest weight to commonest for readability
	Tiers = {
		{ name = "Common", weight = 60, multiplier = 1, color = Color3.fromRGB(200, 200, 200) },
		{ name = "Rare", weight = 28, multiplier = 1.8, color = Color3.fromRGB(80, 160, 255) },
		{ name = "Legendary", weight = 10, multiplier = 3, color = Color3.fromRGB(255, 190, 60) },
		{ name = "God", weight = 2, multiplier = 5, color = Color3.fromRGB(255, 80, 220) },
	},
}

return Config
