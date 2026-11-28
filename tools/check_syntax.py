# Syntax check for Luau sources. Luau-only compound assignment (+=, -=, *=, /=) is rewritten to plain
# Lua 5.4 before parsing, so the check still flags real errors without rejecting valid Luau.
import sys, re, lupa
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
loader = lua.eval("load")
COMPOUND = re.compile(r'(?m)^(\s*)([A-Za-z_][\w\.\[\]"]*)\s*([+\-*/])=\s*(.+)$')
ok = True
for f in sys.argv[1:]:
    src = open(f, encoding="utf-8").read()
    src = COMPOUND.sub(lambda m: f"{m.group(1)}{m.group(2)} = {m.group(2)} {m.group(3)} ({m.group(4)})", src)
    res = loader(src, "@" + f)
    fn, err = (res[0], res[1]) if isinstance(res, tuple) else (res, None)
    if fn is None:
        ok = False
        print("FAIL", f, "->", err)
    else:
        print("OK  ", f)
sys.exit(0 if ok else 1)
