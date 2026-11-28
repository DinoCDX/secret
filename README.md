# Destruction Simulator Reborn

A Roblox round-based destruction game. Players blow up a procedurally generated city with cannons,
collect DNA capsules to level up their Mutation, and ragdoll each other to sabotage the leaderboard.

## Project layout

    default.project.json          Rojo project file (maps folders to Roblox services)
    src/shared/Config.lua         Every tunable number
    src/shared/Remotes.lua        RemoteEvents, created by the server
    src/server/init.server.lua    Server entry point
    src/server/Rounds.lua         Round loop: waiting, intermission, round, results
    src/server/MapBuilder.lua     Generates ground, buildings, crates, spawns
    src/server/Destruction.lua    Explosions, block breaking, debris cap, player knockback
    src/server/Ragdoll.lua        Ragdoll on hit with cooldown and physics ownership
    src/server/Items.lua          Cannon tool, cannon firing, DNA capsules
    src/server/Stats.lua          DNA, Destruction score, Mutation level
    src/client/init.client.lua    HUD, explosion feedback, camera shake, cannon input

## Setup with Rojo (recommended)

1. Install Rojo: `aftman` or `rokit` is easiest, or download the CLI from rojo.space.
2. Install the Rojo plugin in Roblox Studio (Toolbox or the Rojo website).
3. From this folder run `rojo serve`.
4. In Studio, open a new baseplate, click the Rojo plugin, then Connect.

## Setup without Rojo (manual)

Create these in Studio, then paste each file's contents:

| File                     | Studio location                                        | Type         |
|--------------------------|--------------------------------------------------------|--------------|
| src/shared/Config.lua    | ReplicatedStorage/Shared/Config                        | ModuleScript |
| src/shared/Remotes.lua   | ReplicatedStorage/Shared/Remotes                       | ModuleScript |
| src/server/init.server.lua | ServerScriptService/Server                           | Script       |
| src/server/*.lua (others)  | ServerScriptService/Server/ (children of the Script) | ModuleScript |
| src/client/init.client.lua | StarterPlayer/StarterPlayerScripts/Client            | LocalScript  |

Rounds, the map, and the cannon are all created by code at runtime, so you don't need to build anything else.

## Testing checklist

- Round starts after intermission, timer counts down, round ends with a winner message.
- The map appears with buildings, crates, and a tall landmark in the center.
- Cannon tool is in the backpack. Clicking fires at the cursor, with a cooldown.
- Blocks break into debris and debris clears up (it caps at Config.MaxActiveDebris).
- Blasts ragdoll other players but never the attacker. Ragdolls recover after RagdollDuration.
- DNA capsules spawn, bob, and add DNA on touch. Leveling up raises damage and blast radius.
- Destruction score updates on the leaderboard.

## Known limits (v1)

- Map is generated in code, so it's functional but plain. Replace MapBuilder with hand-built maps later.
- Debris uses simple part physics. Performance should be fine for a small server, but test with 10+ players.
- Requires `Workspace:GetPartBoundsInRadius`, which needs a recent Studio build.
- Player knockback and ragdoll use server-owned physics, so ragdolls feel slightly floaty. Tune RagdollDuration and PlayerKnockback in Config.
- No sound effects, no shop, no spectator mode yet.

## Good next steps

- Hand-built maps with themed districts
- More cannon types as items found on the map (add to Items.lua)
- Sabotage items beyond the cannon, such as a shockwave mine
- Round-end results screen and persistent stats with DataStore
