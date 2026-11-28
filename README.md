# Destruction Simulator Reborn

A round-based destruction game set in a sealed sky city on a 9 by 9 grid. Players start with a
hammer, find items, mount cannons, bounce off jump pads, and upgrade with DNA capsules.

## What's new in this version

- **Hammer mods.** While you hold a hammer, capsules can roll a hammer mod (30% by default):
  Power (damage), Reach (range and blast size), Launch (knockback on players), or Speed (faster swings).
  Mods stay on that hammer until the round resets.
- **Physics.** Debris is in its own collision group and no longer collides with players, so rubble
  can't trap people. Shards use lighter physical properties so they bounce less.
- **Bigger map on a new layout.** The 9 by 9 grid has a Downtown core, a Midtown ring, outer
  suburbs, industrial yards, parks, and vacant lots with rubble. An overpass crosses the map.
- **More things to destroy.** Scaffolding on downtown towers, statues and greenhouses in parks,
  buses and trucks on the roads, mailboxes, traffic lights, fence runs, and overpass pillars.
- **Support checks.** Scaffolding and windows fall with their host block.

## Project layout

    default.project.json          Rojo project
    src/shared/Config.lua         All tunable numbers, including hammer mods
    src/shared/Remotes.lua        RemoteEvents
    src/server/init.server.lua    Entry point, physics setup, rate-limited remotes
    src/server/Physics.lua        Collision groups for debris and players
    src/server/Rounds.lua         Lobby, round loop, city teleporting
    src/server/MapBuilder.lua     Districts, overpass, props, clutter, cannons, lobby
    src/server/Cannons.lua        Mounting, aiming, firing
    src/server/Destruction.lua    Fracture, support checks, debris, explosives
    src/server/Weapons.lua        Hammer, Rocket Launcher, Dynamite, hammer mods
    src/server/Capsules.lua       DNA capsule pickups and upgrade rolls
    src/server/Stats.lua          Upgrade bonuses and batched stat updates
    src/server/Visuals.lua        Colors, texture overlays, lighting
    src/server/Ragdoll.lua        Ragdoll with cooldown
    src/server/Util.lua           Street positions and rate limiting
    src/client/init.client.lua    Entry point
    src/client/Theme.lua          Material 3 palette
    src/client/Hud.lua            HUD
    src/client/Effects.lua        Explosion visuals, dust, and camera shake
    src/client/SlotMachine.lua    Top-of-screen upgrade reel

## Testing checklist

- Hold a hammer and pick up capsules. Some rolls should show "HAMMER ..." mods.
- Mods make the hammer hit harder, reach further, launch players further, or swing faster.
- Walk under the overpass and break a pillar. The slab should fall once no pillar holds it.
- Rubble and vacant lots show up around the city.
- Debris doesn't push or trap players.

## Performance

The 9 by 9 map has a lot more parts than before. If it stutters, the first things to lower are
`BuildingGridSize` (set it back to 7 and `MapGroundSize` to 340), `GlassChance` in the Midtown
style, and `MaxActiveDebris`.
