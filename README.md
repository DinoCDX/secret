# Destruction Simulator Reborn

A round-based destruction game set in a sealed sky city. Players start with a hammer, find items, mount
cannons, bounce off jump pads, and upgrade with DNA capsules. Every district, road, and prop is placed by hand
from `src/shared/CityPlan.lua`, so the city is the same every round.

## What's new in this version

- **A real city.** The map is a 9 by 9 grid of 120-stud cells. Avenues are 22 studs wide, streets 16, and
  buildings are 10-stud storeys. Downtown is boxed in by avenues, with a 14-storey landmark tower at its heart.
- **Hand-placed everything.** Cannons, jump pads, item spawns, capsule spawns, street spawns, vehicles, and
  set pieces all come from the plan. Nothing is scattered at random. Only paint noise uses randomness.
- **Assets.** `src/server/Assets.lua` builds cars, buses, trucks, tankers, street lamps, traffic signals,
  bus shelters, benches, trees, hydrants, mailboxes, houses, warehouses, storage tanks, shipping containers,
  cranes, fountains, and rubble. Each is a finished prefab, so swapping in MeshParts later only touches that file.
- **Harbor Expressway.** An elevated road runs across the middle of the city on pillars, with ramps at both
  ends and a traffic jam on the deck.
- **Support fixed.** Building ledges used to float in the air. Every breakable prop now sits on something or is
  attached to its host.
- **Responsive HUD.** Every size scales from the screen. Portrait phones stack the score and standings under
  the status chip so nothing overlaps. The FIRE button clears the Roblox jump button.
- **Touch and gamepad.** Phones get a STANDINGS button and a FIRE/USE button. Gamepads use Y for standings and
  R2 to fire. Cannon aim uses the screen center on touch and gamepad, and the mouse on desktop.

## City layout

- **Downtown** (columns and rows 4 to 6): nine tower cells with designed heights, ledges, scaffolding, and billboards.
- **Midtown** (the ring around Downtown): two-by-two low-rise blocks with trees on opposite corners.
- **Suburbs** (outer north and south edges): four houses per lot with driveways, mailboxes, and hydrants.
- **Industrial** (west and east edges): warehouses, storage tanks, containers, crates, and fuel barrels.
- **Parks**: a fountain, paths, trees, and benches, plus a greenhouse or statue on the designated parks.
- **Vacant lots**: crater, sign, and either a rubble ring or a yellow tower crane.

To change the city, edit `CityPlan.lua`. Each row of `Plan.Rows` is one row of the grid. Floors, cannons,
jump pads, spawns, and vehicles are all listed there.

## Project layout

    default.project.json          Rojo project
    src/shared/Config.lua         All tunable numbers, including the city scale and hammer mods
    src/shared/CityPlan.lua       The hand-authored city: districts, roads, spawns, cannons, vehicles
    src/shared/Remotes.lua        RemoteEvents
    src/server/init.server.lua    Entry point, physics setup, rate-limited remotes
    src/server/MapBuilder.lua     Builds the city from the plan: roads, districts, expressway, props
    src/server/Assets.lua         Prefab builders for cars, lamps, houses, cranes, and other props
    src/server/Physics.lua        Collision groups for debris and players
    src/server/Rounds.lua         Lobby, round loop, city teleporting
    src/server/Cannons.lua        Mounting, aiming, firing
    src/server/Destruction.lua    Fracture, support checks, debris, explosives
    src/server/Weapons.lua        Hammer, Rocket Launcher, Dynamite, hammer mods, item pickups
    src/server/Capsules.lua       DNA capsule pickups and upgrade rolls
    src/server/Stats.lua          Upgrade bonuses and batched stat updates
    src/server/Visuals.lua        Block color variation, texture overlays, lighting
    src/server/Ragdoll.lua        Ragdoll with cooldown
    src/server/Util.lua           Free-spawn picking and rate limiting
    src/client/init.client.lua    Entry point, aiming, firing, launches
    src/client/Theme.lua          Material 3 palette and responsive scale
    src/client/Hud.lua            HUD: status, score, standings, item chip, FIRE button
    src/client/Effects.lua        Explosion visuals, dust, and camera shake
    src/client/SlotMachine.lua    Top-of-screen upgrade reel
    tools/                        Layout and syntax checks that run without Roblox Studio (see tools/README.md)

## Controls

| Action        | Desktop            | Touch                      | Gamepad        |
|---------------|--------------------|----------------------------|----------------|
| Use or fire   | Click              | FIRE / USE button          | R2             |
| Standings     | Hold Tab           | STANDINGS button (toggles) | Y (toggles)    |
| Aim a cannon  | Mouse              | Screen center (camera)     | Screen center  |

## Testing checklist

- Walk the city. Downtown should be boxed in by avenues, and the landmark tower should be visible from most of the map.
- Drive or walk up a ramp onto the Harbor Expressway. Cars are stuck on the deck, and pillars hold it up.
- Break a pillar. The deck should fall once no pillar holds it. Check whether the cars on it come down too.
- Break a street lamp. The arm and head should fall with the pole.
- Open the standings on a phone with the STANDINGS button. It should not cover the status chip.
- On a portrait phone, check that the score, standings, and status don't overlap, and that FIRE sits above the jump button.
- Mount a cannon on touch. Aim with the camera and tap FIRE.
- Hold a hammer and pick up capsules. Some rolls should show "HAMMER ..." mods.
- Item pickups should appear only at the marked spots, not in the middle of streets.

## Performance

The map builds about 3,600 parts and about 2,800 of them are breakable, up from about 2,500 before this rebuild.
The city is about nine times the area, so the extra parts go into the new detail. If it stutters, lower these first:
the number of fuel barrels, `Config.MaxActiveDebris`, and the number of downtown ledges and scaffolds in
`MapBuilder.lua`. Turning down `Plan.Floors` in `CityPlan.lua` also cuts the most parts.
