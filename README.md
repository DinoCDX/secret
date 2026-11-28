# Destruction Simulator Reborn

A round-based destruction game set in a sealed sky city. Players wait in a lobby, get dropped into
the city, and blast it apart with cannons, held items, and explosives while upgrading with DNA capsules.

## What's new in this version

- **Shards shrink to nothing.** Pieces scale down and fade out before they're removed.
- **Upgrade reel at the top.** The DNA upgrade banner drops from the top of the screen, and three
  reels (stat, tier, amount) stop one after another.
- **New HUD.** A round bar at the top, standings on the right, an upgrade panel with bars at the
  bottom-left, a held-item panel with ammo and cooldown at the bottom-right, and a crosshair while
  mounted.
- **Four new upgrades:** Health, Armor (less damage from blasts), Haste (shorter item and cannon
  cooldowns), and Radius (bigger blasts). Eight stats total.
- **Bigger map.** The city is now 7 by 7 blocks instead of 5 by 5.
- **Script improvements:**
  - Stat updates are batched to one per frame instead of one per hit.
  - Client remotes are rate-limited on the server.
  - Player data is cleared when players leave.
  - Upgrade and cooldown code is shared, so new stats only need a config entry.

## Project layout

    default.project.json          Rojo project
    src/shared/Config.lua         All tunable numbers, upgrades, tiers, and items
    src/shared/Remotes.lua        RemoteEvents
    src/server/init.server.lua    Entry point and rate-limited remote routing
    src/server/Rounds.lua         Lobby, round loop, city teleporting
    src/server/MapBuilder.lua     Districts, sealed boundary, lobby, props, cannons
    src/server/Cannons.lua        Mounting, aiming, firing, destruction checks
    src/server/Destruction.lua    Voronoi fracture, shrinking debris, explosives, damage
    src/server/Weapons.lua        Hammer, Rocket Launcher, Dynamite
    src/server/Capsules.lua       DNA capsules and upgrade rolls
    src/server/Stats.lua          Upgrade bonuses, batched stat updates, health and speed
    src/server/Visuals.lua        Colors, texture overlays, lighting
    src/server/Ragdoll.lua        Ragdoll with cooldown
    src/server/Util.lua           Street positions and remote rate limiting
    src/client/init.client.lua    Entry point: input, aim, launches
    src/client/Hud.lua            HUD panels
    src/client/Effects.lua        Explosion visuals and camera shake
    src/client/SlotMachine.lua    Top-of-screen upgrade reel

## Testing checklist

- Shards shrink away instead of popping out of existence.
- The upgrade banner drops from the top of the screen, and the three reels stop in order.
- The HUD shows the round phase, standings, eight upgrade bars, and the held item's ammo and cooldown.
- Health, Armor, Haste, and Radius each change the matching gameplay value.
- The map is 7 by 7 blocks. Check frame rate with several players.

## Performance notes

The bigger map has roughly twice the parts of the last version. If it's laggy, set
`BuildingGridSize` back to 5 and set `MapGroundSize` to 240. You can also lower `MaxActiveDebris`
or set `ShadowsEnabled` to false in `Config.lua`.

## Known limits

- Voronoi shards are boxes fitted to Voronoi regions, not exact convex cells.
- The mounted crosshair and cannon aim are sent 10 times a second, so very fast mouse movement may look slightly choppy to other players.
