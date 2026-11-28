# Tools

Checks you can run without Roblox Studio. Requires Python 3 with `lupa` (`pip install lupa`).
Run them from the repo root.

- `python3 tools/check_syntax.py $(find src -name "*.lua")` parses every script as Luau-compatible Lua.
- `python3 tools/plan_test.py` checks the city plan: spawns sit on open lots and not inside buildings,
  vehicles don't overlap, indexes are in range, and every downtown cell has a storey count.
- `python3 tools/run_map_harness.py` runs `MapBuilder.Build()` against a mocked Roblox API. It reports part
  counts, breakables with nothing beneath them (floating props), and prop-to-prop collisions.

These check layout and logic only. Visual checks, physics feel, and mobile input still need a playtest.
