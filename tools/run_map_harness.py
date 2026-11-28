# Builds the city headlessly against a mocked Roblox API and prints part counts, support checks, and
# prop collisions. Run from the repo root: python3 tools/run_map_harness.py
import os, sys, lupa
here = os.path.dirname(os.path.abspath(__file__))
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
src = open(os.path.join(here, "map_harness.lua"), encoding="utf-8").read()
print(lua.execute(src))
