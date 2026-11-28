# Destruction Simulator Reborn

A round-based destruction game set in a sealed city floating in the sky. Players wait in a lobby,
get dropped into the city, blast it apart with cannons, held items, and explosives, collect DNA
capsules for upgrades, and ragdoll each other.

## Project layout

    default.project.json          Rojo project
    src/shared/Config.lua         All tunable numbers, tiers, items, sky position, and visuals
    src/shared/Remotes.lua        RemoteEvents
    src/server/init.server.lua    Entry point and remote routing
    src/server/Rounds.lua         Lobby, round loop, teleporting players into the city
    src/server/MapBuilder.lua     Sky city, sealed walls and ceiling, lobby, props, lamps, trees
    src/server/Visuals.lua        Color gradients, noise, texture overlays, lighting
    src/server/Destruction.lua    Voronoi-style fracture, explosives, chain reactions, knockback
    src/server/Cannons.lua        Mounting and firing street cannons
    src/server/Weapons.lua        Hammer, Rocket Launcher, Dynamite
    src/server/Capsules.lua       DNA capsules and upgrade rolls
    src/server/Stats.lua          Destruction score and upgrade application
    src/server/Ragdoll.lua        Ragdoll with cooldown and server-owned physics
    src/server/Util.lua           Shared helpers (street position lookup)
    src/client/init.client.lua    HUD, input, launches, wiring
    src/client/Effects.lua        Explosion visuals and camera shake
    src/client/SlotMachine.lua    Upgrade reel

## Setup

Use the Rojo steps from the earlier guide. Run `rojo serve` in this folder and connect from Studio.

## Map

- The city sits at `Config.MapOrigin` (y = 500). The lobby is at the origin.
- Walls and a ceiling seal the city. A kill plane sits below it as a safety net.
- Round start teleports every player to a random street spawn in the city.

## Breaking

Blocks break with Voronoi-style fracture. Random seed points are placed in each block, every
sample is assigned to its nearest seed, and each seed becomes one shard. Piece counts are set in
`Config.FragmentCounts` per material.

## Adding textures

1. Upload PNGs as Decals in Studio's Asset Manager.
2. Paste the `rbxassetid://` IDs into `Config.Visuals.TextureIds`.
3. Rebuild the round. Empty values are skipped.

## Testing checklist

- The lobby loads, and everyone is sent into the city when the round starts.
- The city is sealed: you can't leave the walls or pass through the ceiling.
- Blocks break into irregular, Voronoi-shaped shards instead of simple boxes.
- Windows, ledges, lamps, trees, and lit windows show up around the city.
- Cannons, tankers, barrels, hammer, rockets, and dynamite still work.

## Known limits

- Roblox has no built-in Voronoi mesh fracture for Parts. The shards are boxes fitted to Voronoi
  regions, which look irregular but aren't exact convex cells. True cells would need EditableMesh.
- Many breakable parts and lights can lower frame rates. Test with 10+ players.
- Texture overlays need uploaded images.
