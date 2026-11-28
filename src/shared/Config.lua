-- Every tunable number lives here. Change values here, not in the scripts.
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
	BlockHealth = 100,           -- lower floors are tougher, see Map builder

	-- DNA capsules
	CapsuleSpawnInterval = 12,
	MaxCapsules = 15,
	CapsuleDNA = 15,

	-- Progression
	DNAPerDamage = 0.03,         -- DNA earned per point of block damage
	DNAPerLevel = 100,           -- DNA needed per Mutation level
	MaxLevel = 20,
	LevelDamageBonus = 0.10,     -- +10% explosion damage per level
	LevelRadiusBonus = 0.05,     -- +5% blast radius per level

	-- Cannon
	CannonCooldown = 3,
	CannonBaseRadius = 12,
	CannonBaseDamage = 120,
	CannonMaxRange = 300,

	-- Sabotage (ragdoll and knockback on players)
	RagdollDuration = 3,
	RagdollCooldown = 5,         -- time before the same player can be ragdolled again
	PlayerKnockback = 90,
	PlayerBlastDamage = 10,
	SabotageScore = 25,          -- destruction points for ragdolling another player

	-- Debris
	MaxActiveDebris = 250,
	DebrisLifetime = 6,
}

return Config
