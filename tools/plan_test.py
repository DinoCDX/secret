import lupa
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
lua.execute(r'''
local V = {}
V.__index = V
V.__add = function(a,b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
V.__sub = function(a,b) return Vector3.new(a.X-b.X, a.Y-b.Y, a.Z-b.Z) end
V.__mul = function(a,b) if type(b)=="number" then return Vector3.new(a.X*b,a.Y*b,a.Z*b) end return Vector3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
V.__unm = function(a) return Vector3.new(-a.X,-a.Y,-a.Z) end
V.__index = function(t,k)
  if k=="Magnitude" then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) end
  return rawget(t,k)
end
Vector3 = { new = function(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0}, V) end }
Vector3.yAxis = Vector3.new(0,1,0)
Color3 = { fromRGB = function() return {} end, new = function() return {} end }
Enum = setmetatable({}, {__index=function() return {} end})
game = { ReplicatedStorage = { Shared = {} } }
''')
cfg_src = open('src/shared/Config.lua', encoding='utf-8').read()
plan_src = open('src/shared/CityPlan.lua', encoding='utf-8').read()
lua.execute("Config = (function() " + cfg_src + " end)()")
lua.execute("script = { Parent = { Config = Config } }; require = function(m) return m end")
lua.execute("Plan = (function() " + plan_src + " end)()")

result = lua.execute(r'''
local errors, notes = {}, {}
local function err(m) table.insert(errors, m) end
local function note(m) table.insert(notes, m) end

-- Rows and road tables
if #Plan.Rows ~= 9 then err("expected 9 rows") end
for r = 1, 9 do if #Plan.Rows[r] ~= 9 then err("row "..r.." has length "..#Plan.Rows[r]) end end
if #Plan.NS ~= 8 or #Plan.EW ~= 8 then err("road tables must have 8 entries") end

-- Footprint test in local cell coordinates (relative to the cell center)
local function inRect(lx, lz, cx, cz, hx, hz)
  return math.abs(lx - cx) <= hx and math.abs(lz - cz) <= hz
end
local function blockedBy(c, r, lx, lz)
  local d = Plan.District(c, r)
  if d == "D" or d == "L" then
    if inRect(lx, lz, 0, 0, 16, 16) then return "tower" end
  elseif d == "M" then
    if inRect(lx, lz, 0, 0, 11, 11) then return "midtown" end
  elseif d == "S" then
    for _, sx in ipairs({-24, 24}) do for _, sz in ipairs({-24, 24}) do
      if inRect(lx, lz, sx, sz, 9, 9) then return "house" end
    end end
  elseif d == "I" then
    if inRect(lx, lz, -14, 0, 18, 21) then return "warehouse" end
    if inRect(lx, lz, 30, -26, 5, 5) or inRect(lx, lz, 30, 26, 5, 5) then return "tank" end
    if inRect(lx, lz, -30, -36, 5, 11) then return "container" end
    if inRect(lx, lz, 36, 0, 3, 8) then return "crates" end
  elseif d == "P" then
    if inRect(lx, lz, 0, 0, 7.5, 7.5) then return "fountain" end
    local f = Plan.ParkFeatures[c..","..r]
    if f == "Greenhouse" and inRect(lx, lz, 30, 22, 5, 5) then return "greenhouse" end
    if f == "Statue" and inRect(lx, lz, -30, 22, 3, 3) then return "statue" end
    for _, tx in ipairs({-34, 34}) do for _, tz in ipairs({-34, 34}) do
      if inRect(lx, lz, tx, tz, 4, 4) then return "tree" end
    end end
  elseif d == "V" then
    if Plan.VacantFeatures[c..","..r] == "Crane" and inRect(lx, lz, -30, 30, 4, 4) then return "crane" end
  end
  return nil
end

local function checkPoint(label, p)
  local c = math.floor(p.X / Config.CellSize + 5 + 0.5)
  local r = math.floor(p.Z / Config.CellSize + 5 + 0.5)
  if c < 1 or c > 9 or r < 1 or r > 9 then return err(label.." outside grid") end
  local center = Plan.CellCenter(c, r)
  local lx, lz = p.X - center.X, p.Z - center.Z
  if math.abs(lx) > Plan.LotHalf or math.abs(lz) > Plan.LotHalf then
    return err(label.." outside its lot at cell "..c..","..r)
  end
  local hit = blockedBy(c, r, lx, lz)
  if hit then err(label.." sits inside a "..hit.." at cell "..c..","..r) end
end

for i, p in ipairs(Plan.ItemSpawns) do checkPoint("ItemSpawn "..i, p) end
note("item spawns checked: "..#Plan.ItemSpawns)

-- Cannons, signals, and jump pads reference real road indexes
for i, cn in ipairs(Plan.Cannons) do
  if cn[1] < 1 or cn[1] > 8 or cn[2] < 1 or cn[2] > 8 then err("cannon "..i.." index out of range") end
end
for i, s in ipairs(Plan.Signals) do
  local major = { Avenue = true, Expressway = true }
  if not (major[Plan.NS[s[1]]] and major[Plan.EW[s[2]]]) then err("signal "..i.." is not on a major crossing") end
end
for i, jp in ipairs(Plan.JumpPads) do
  local axis, k, idx, dir = jp[1], jp[2], jp[3], jp[4]
  if k < 1 or k > 8 or idx < 1 or idx > 9 then err("jump pad "..i.." out of range") end
  if dir ~= 1 and dir ~= -1 then err("jump pad "..i.." bad direction") end
end
note("cannons: "..#Plan.Cannons.."  signals: "..#Plan.Signals.."  jump pads: "..#Plan.JumpPads)

-- Vehicles: valid indexes, sane lanes, and no two stacked in the same spot
for i, v in ipairs(Plan.Vehicles) do
  local kind, axis, k, idx, lane, t = v[1], v[2], v[3], v[4], v[5], v[6]
  if k < 1 or k > 8 or idx < 1 or idx > 9 then err("vehicle "..i.." out of range") end
  if lane ~= 1 and lane ~= -1 then err("vehicle "..i.." lane invalid") end
  if t < -1 or t > 1 then err("vehicle "..i.." position out of span") end
  for j = i + 1, #Plan.Vehicles do
    local w = Plan.Vehicles[j]
    if w[2] == axis and w[3] == k and w[4] == idx and w[5] == lane and math.abs(w[6] - t) < 0.3 then
      err("vehicles "..i.." and "..j.." overlap")
    end
  end
end
note("vehicles: "..#Plan.Vehicles)

-- Every downtown and landmark cell has a designed storey count
for c = 4, 6 do for r = 4, 6 do
  if Plan.District(c, r) == "D" or Plan.District(c, r) == "L" then
    if not Plan.Floors[c..","..r] then err("no floor count for downtown cell "..c..","..r) end
  end
end end

-- Downtown must be boxed by avenues on both axes
if Plan.NS[3] ~= "Avenue" or Plan.NS[6] ~= "Avenue" or Plan.EW[3] ~= "Avenue" or Plan.EW[6] ~= "Avenue" then
  err("downtown is not boxed in by avenues")
end

note("errors: "..#errors)
return table.concat(errors, "\n") .. "\n--\n" .. table.concat(notes, "\n")
''')
print(result)
