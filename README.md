# Destruction Simulator Reborn

A Roblox round-based destruction game. Blast a procedurally generated city with a cannon,
collect DNA capsules for random upgrades, and ragdoll other players to sabotage them.

## Project layout

    default.project.json          Rojo project (maps folders to Roblox services)
    src/shared/Config.lua         All tunable numbers, including tiers and upgrade stats
    src/shared/Remotes.lua        RemoteEvents, created by the server
    src/server/init.server.lua    Server entry point
    src/server/Rounds.lua         Round loop: waiting, intermission, round, results
    src/server/MapBuilder.lua     Ground, buildings with glass windows, crates, spawns
    src/server/Destruction.lua    Explosions, shattering, collapse, knockback, rocket jumps
    src/server/Ragdoll.lua        Ragdoll with cooldown and server-owned physics
    src/server/Items.lua          Cannon tool, cannon firing, DNA capsules
    src/server/Stats.lua          Destruction score, upgrade rolls, speed and jump application
    src/client/init.client.lua    HUD, cannon input, launches, wiring
    src/client/Effects.lua        Explosion visuals and camera shake
    src/client/SlotMachine.lua    Upgrade reel shown on capsule pickup

## Upgrades

Each DNA capsule rolls one upgrade: a random stat (Speed, JumpHeight, RagdollTime, BlastPower)
at a random tier weighted by rarity:

| Tier      | Chance | Multiplier |
|-----------|--------|------------|
| Common    | 60%    | x1         |
| Rare      | 28%    | x1.8       |
| Legendary | 10%    | x3         |
| God       | 2%     | x5         |

Upgrades reset each round. Change the values in `Config.lua`.

## Setup

Follow the Rojo steps from the earlier guide: run `rojo serve` in this folder and connect from Studio.
If Rojo is already running, your changes sync automatically.

## Testing checklist

- Blasting near yourself launches you. Blasting below you launches you higher.
- Windows shatter into glass shards when hit. Crates splinter and concrete blocks break apart.
- Blocks above a blast collapse when their support is removed.
- Picking up a capsule plays the slot reel and lands on a stat and tier.
- Speed and jump changes take effect right away and persist until the round resets.
- Ragdolls last longer after upgrading RagdollTime.

## Known limits

- Physics-heavy destruction is the main performance risk. Test with 10+ players.
- No sound yet. Explosions are visual only.
- Launch uses client-side velocity for non-ragdolled players, so it may feel slightly different from ragdoll knockback.
- Map is generated in code. Hand-built maps are a good next step.
