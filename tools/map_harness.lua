-- Minimal Roblox API mock. Enough to run MapBuilder.Build() and inspect the result headlessly.
math.atan2 = function(y, x) return math.atan(y, x) end
math.clamp = function(v, lo, hi) return math.max(lo, math.min(hi, v)) end
math.round = function(v) return math.floor(v + 0.5) end

-- Random, matching Roblox's Random:NextNumber / NextInteger
local RandomMT = { __index = {
	NextNumber = function(self, a, b)
		if a == nil then return math.random() end
		if b == nil then return math.random() * a end
		return a + math.random() * (b - a)
	end,
	NextInteger = function(self, a, b) return math.random(a, b) end,
} }
Random = { new = function() return setmetatable({}, RandomMT) end }

-- Vector3
local V = {}
V.__index = V
local function v3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V) end
V.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b)
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	if type(a) == "number" then return v3(b.X * a, b.Y * a, b.Z * a) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, n) return v3(a.X / n, a.Y / n, a.Z / n) end
V.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) end
	if k == "Unit" then local m = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z); return v3(t.X / m, t.Y / m, t.Z / m) end
	return nil
end
Vector3 = { new = v3 }
Vector3.yAxis = v3(0, 1, 0)

-- Color3
local C = {}
C.__index = { Lerp = function(a, b, t)
	return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end }
Color3 = {
	new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C) end,
	fromRGB = function(r, g, b) return setmetatable({ R = r / 255, G = g / 255, B = b / 255 }, C) end,
}

-- Rotation matrices stored row-major: world = R * local
local function matMul(a, b)
	local r = {}
	for i = 0, 2 do
		for j = 0, 2 do
			local s = 0
			for k = 0, 2 do s = s + a[i * 3 + k + 1] * b[k * 3 + j + 1] end
			r[i * 3 + j + 1] = s
		end
	end
	return r
end
local function rx(a) local c, s = math.cos(a), math.sin(a) return { 1, 0, 0, 0, c, -s, 0, s, c } end
local function ry(a) local c, s = math.cos(a), math.sin(a) return { c, 0, s, 0, 1, 0, -s, 0, c } end
local function rz(a) local c, s = math.cos(a), math.sin(a) return { c, -s, 0, s, c, 0, 0, 0, 1 } end
local ID = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }

local CF = {}
CF.__index = function(t, k)
	local R = rawget(t, "R")
	if k == "LookVector" then return v3(-R[3], -R[6], -R[9]) end
	if k == "RightVector" then return v3(R[1], R[4], R[7]) end
	if k == "UpVector" then return v3(R[2], R[5], R[8]) end
	return nil
end
local function cf(p, R) return setmetatable({ Position = p, R = R or ID }, CF) end
CF.__mul = function(a, b)
	local pb = b.Position
	local rotated = v3(
		a.R[1] * pb.X + a.R[2] * pb.Y + a.R[3] * pb.Z,
		a.R[4] * pb.X + a.R[5] * pb.Y + a.R[6] * pb.Z,
		a.R[7] * pb.X + a.R[8] * pb.Y + a.R[9] * pb.Z)
	return cf(a.Position + rotated, matMul(a.R, b.R))
end
CFrame = {
	new = function(x, y, z)
		if type(x) == "table" and x.X then return cf(x) end
		return cf(v3(x or 0, y or 0, z or 0))
	end,
	Angles = function(x, y, z) return cf(v3(0, 0, 0), matMul(matMul(rx(x or 0), ry(y or 0)), rz(z or 0))) end,
	lookAt = function(at, target)
		local z = (at - target)
		local m = z.Magnitude
		z = v3(z.X / m, z.Y / m, z.Z / m)
		local x = v3(z.Z, 0, -z.X)
		local xm = x.Magnitude
		x = v3(x.X / xm, 0, x.Z / xm)
		local y = v3(z.Y * x.Z - z.Z * x.Y, z.Z * x.X - z.X * x.Z, z.X * x.Y - z.Y * x.X)
		return cf(at, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z })
	end,
}

-- Enum: any path returns its own name as a string
Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return k end }) end })

-- Instances
local Methods = {}
local EVENTS = { Touched = true, Activated = true, Triggered = true, Button1Down = true, Changed = true,
	OnClientEvent = true, OnServerEvent = true, CharacterAdded = true, ChildAdded = true, PlayerAdded = true,
	PlayerRemoving = true, InputBegan = true, InputEnded = true, RenderStepped = true, Heartbeat = true }

local function eventObj()
	return { Connect = function(self, fn) return { Disconnect = function() end } end, Fire = function() end }
end

local Instance_mt = {}
Instance_mt.__index = function(t, k)
	if Methods[k] then return Methods[k] end
	if k == "Parent" then return rawget(t, "_parent") end
	if k == "Position" and rawget(t, "CFrame") then return rawget(t, "CFrame").Position end
	if EVENTS[k] then return eventObj() end
	return nil
end
Instance_mt.__newindex = function(t, k, v)
	if k == "Parent" then
		local old = rawget(t, "_parent")
		if old then
			for i, c in ipairs(old._children) do
				if c == t then table.remove(old._children, i) break end
			end
		end
		rawset(t, "_parent", v)
		if v then table.insert(v._children, t) end
	else
		rawset(t, k, v)
	end
end

local function newInstance(cls)
	local obj = setmetatable({ ClassName = cls, _children = {}, _attrs = {}, Name = cls, Anchored = false,
		CanCollide = true, Transparency = 0 }, Instance_mt)
	if cls == "Part" then obj.Anchored = false end
	if cls == "Humanoid" then obj.Died = { Connect = function() end } end
	return obj
end
Instance = { new = newInstance }

Methods.SetAttribute = function(self, k, v) self._attrs[k] = v end
Methods.GetAttribute = function(self, k) return self._attrs[k] end
Methods.Destroy = function(self)
	self.Parent = nil
	for _, c in ipairs({ table.unpack(self._children) }) do c:Destroy() end
end
Methods.GetChildren = function(self) return { table.unpack(self._children) } end
Methods.GetDescendants = function(self)
	local out = {}
	local function walk(node) for _, c in ipairs(node._children) do out[#out + 1] = c; walk(c) end end
	walk(self)
	return out
end
Methods.ClearAllChildren = function(self) for _, c in ipairs({ table.unpack(self._children) }) do c:Destroy() end end
Methods.FindFirstChild = function(self, name)
	for _, c in ipairs(self._children) do if c.Name == name then return c end end
	return nil
end
Methods.WaitForChild = Methods.FindFirstChild
Methods.FindFirstChildOfClass = function(self, cls)
	for _, c in ipairs(self._children) do if c.ClassName == cls then return c end end
	return nil
end
Methods.FindFirstAncestorOfClass = function(self, cls)
	local p = self.Parent
	while p do if p.ClassName == cls then return p end p = p.Parent end
	return nil
end
Methods.IsA = function(self, cls) return self.ClassName == cls or (cls == "BasePart" and self.ClassName == "Part") end

-- Tags
local tags = setmetatable({}, { __mode = "k" })
CollectionService = {
	AddTag = function(_, obj, tag) tags[obj] = tags[obj] or {}; tags[obj][tag] = true end,
	HasTag = function(_, obj, tag) return tags[obj] ~= nil and tags[obj][tag] == true end,
}
local function allParts(node, out)
	for _, c in ipairs(node._children) do
		if c.ClassName == "Part" then out[#out + 1] = c end
		allParts(c, out)
	end
	return out
end
local function descendants(node, out)
	for _, c in ipairs(node._children) do out[#out + 1] = c; descendants(c, out) end
	return out
end

local Workspace = newInstance("Workspace")
Workspace.Name = "Workspace"
local services = {
	Workspace = Workspace,
	Lighting = newInstance("Lighting"),
	CollectionService = CollectionService,
	Players = { GetPlayerFromCharacter = function() return nil end, LocalPlayer = nil },
	RunService = { IsServer = function() return true end },
}
local RS = newInstance("ReplicatedStorage")
local Shared = newInstance("Folder"); Shared.Name = "Shared"; Shared.Parent = RS
RS.Shared = Shared
game = {
	GetService = function(_, name) return services[name] or newInstance(name) end,
	ReplicatedStorage = RS,
}
services.ReplicatedStorage = RS
local ServerFolder = newInstance("Folder"); ServerFolder.Name = "Server"
Workspace.Name = "Workspace"

-- Modules: each file becomes a ModuleScript with the right Parent so script.Parent.X resolves
local SOURCES = {}
local function module(name, parent, file)
	local ms = newInstance("ModuleScript"); ms.Name = name; ms.Parent = parent
	ms.__file = file
	parent[name] = ms
	return ms
end
local function loadSource(path) local f = assert(io.open(path, "r")); local s = f:read("*a"); f:close(); return s end
local SRC = (os.getenv("SRC_ROOT") or ".") .. "/src/"
local moduleCache = {}
function require(m)
	if moduleCache[m] ~= nil then return moduleCache[m] end
	local chunk = assert(load("local script = ...\n" .. loadSource(m.__file), m.Name))
	local result = chunk(m)
	moduleCache[m] = result
	return result
end

module("Config", Shared, SRC .. "shared/Config.lua")
module("Remotes", Shared, SRC .. "shared/Remotes.lua")
if io.open(SRC .. "shared/CityPlan.lua") then module("CityPlan", Shared, SRC .. "shared/CityPlan.lua") end
module("Visuals", ServerFolder, SRC .. "server/Visuals.lua")
if io.open(SRC .. "server/Assets.lua") then module("Assets", ServerFolder, SRC .. "server/Assets.lua") end
module("MapBuilder", ServerFolder, SRC .. "server/MapBuilder.lua")
local statsStub = newInstance("ModuleScript"); statsStub.Name = "Stats"; statsStub.Parent = ServerFolder
ServerFolder.Stats = statsStub
moduleCache[statsStub] = { GetMultiplier = function() return 1 end, AddDestruction = function() end }
module("Pads", ServerFolder, SRC .. "server/Pads.lua")
module("Npcs", ServerFolder, SRC .. "server/Npcs.lua")
ServerFolder.Name = "Server"

-- Make the server folder reachable as script.Parent for MapBuilder
local MapBuilderModule = ServerFolder.MapBuilder
local MapBuilder = require(MapBuilderModule)

-- Build and analyse
local t0 = os.clock()
local map = MapBuilder.Build()
local elapsed = os.clock() - t0

if os.getenv("SELFTEST") then
	local A = require(ServerFolder.Assets)
	local vehicles = map:FindFirstChild("Vehicles")
	local existing = vehicles:GetChildren()[1]
	A.Car(vehicles, existing:FindFirstChildOfClass("Part") and existing:FindFirstChildOfClass("Part").CFrame or CFrame.new(0,0,0), Color3.fromRGB(1,1,1), "Car")
end
local parts = allParts(map, {})
local function ext(p)
	local R, s, P = p.CFrame.R, p.Size, p.CFrame.Position
	local hx = (math.abs(R[1]) * s.X + math.abs(R[2]) * s.Y + math.abs(R[3]) * s.Z) / 2
	local hy = (math.abs(R[4]) * s.X + math.abs(R[5]) * s.Y + math.abs(R[6]) * s.Z) / 2
	local hz = (math.abs(R[7]) * s.X + math.abs(R[8]) * s.Y + math.abs(R[9]) * s.Z) / 2
	return P.X - hx, P.Y - hy, P.Z - hz, P.X + hx, P.Y + hy, P.Z + hz
end

-- Spatial buckets for fast overlap queries
local CELL_SIZE = 24
local buckets = {}
local function key(x, y, z) return math.floor(x / CELL_SIZE) .. ":" .. math.floor(y / CELL_SIZE) .. ":" .. math.floor(z / CELL_SIZE) end
local boxes = {}
for i, p in ipairs(parts) do
	local x0, y0, z0, x1, y1, z1 = ext(p)
	boxes[p] = { x0, y0, z0, x1, y1, z1 }
	for ix = math.floor(x0 / CELL_SIZE), math.floor(x1 / CELL_SIZE) do
		for iy = math.floor(y0 / CELL_SIZE), math.floor(y1 / CELL_SIZE) do
			for iz = math.floor(z0 / CELL_SIZE), math.floor(z1 / CELL_SIZE) do
				local k = ix .. ":" .. iy .. ":" .. iz
				buckets[k] = buckets[k] or {}
				table.insert(buckets[k], p)
			end
		end
	end
end

local function overlapsAny(p, bx0, by0, bz0, bx1, by1, bz1)
	for ix = math.floor(bx0 / CELL_SIZE), math.floor(bx1 / CELL_SIZE) do
		for iy = math.floor(by0 / CELL_SIZE), math.floor(by1 / CELL_SIZE) do
			for iz = math.floor(bz0 / CELL_SIZE), math.floor(bz1 / CELL_SIZE) do
				for _, q in ipairs(buckets[ix .. ":" .. iy .. ":" .. iz] or {}) do
					if q ~= p and q.Anchored then
						local b = boxes[q]
						if b[1] <= bx1 and b[4] >= bx0 and b[2] <= by1 and b[5] >= by0 and b[3] <= bz1 and b[6] >= bz0 then
							return q
						end
					end
				end
			end
		end
	end
	return nil
end

local floating, breakables, explosives = {}, 0, 0
local hasTag = CollectionService.HasTag
for _, p in ipairs(parts) do
	if hasTag(nil, p, "Breakable") and not p:GetAttribute("Fixed") then
		breakables = breakables + 1
		local hostRef = p:FindFirstChild("Host")
		if not hostRef then
			local x0, y0, z0, x1, y1, z1 = table.unpack(boxes[p])
			local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
			local fx, fz = math.max(0.3, (x1 - x0) * 0.8 / 2), math.max(0.3, (z1 - z0) * 0.8 / 2)
			local bottom = y0
			local bx0, bz0, bx1, bz1 = cx - fx, cz - fz, cx + fx, cz + fz
			if not overlapsAny(p, bx0, bottom - 0.8, bz0, bx1, bottom + 0.2, bz1) then
				table.insert(floating, string.format("%s at (%.0f, %.1f, %.0f)", p.Name, cx, bottom, cz))
			end
		end
	end
	if hasTag(nil, p, "Explosive") then explosives = explosives + 1 end
end

-- Count parts per folder
local counts = {}
for _, folder in ipairs(map._children) do
	counts[folder.Name] = #allParts(folder, {})
end

local out = {}
table.insert(out, string.format("build time: %.2fs", elapsed))
table.insert(out, string.format("total parts: %d   breakables: %d   explosives: %d", #parts, breakables, explosives))
local names = {}
for n in pairs(counts) do table.insert(names, n) end
table.sort(names)
for _, n in ipairs(names) do table.insert(out, string.format("  %-14s %d", n, counts[n])) end
table.insert(out, "floating breakables: " .. #floating)
for i = 1, math.min(#floating, 25) do table.insert(out, "  " .. floating[i]) end
table.insert(out, "--")

-- Prop collisions: separate props (different models or folders) whose boxes overlap meaningfully.
-- Paint, ground cover, lots, and blocks inside towers are excluded on purpose.
local SKIP = { Lot = true, Path = true, Crater = true, Crosswalk = true, YellowLine = true, WhiteLine = true,
	Road = true, RoadNS = true, RoadEW = true, Block = true, Window = true, Ledge = true, Ground = true,
	Wall = true, Ceiling = true, KillPlane = true, JumpPad = true, JumpPadArrow = true, Overpass = true, OverpassPillar = true,
	OverpassRamp = true, Scaffold = true, AirCon = true, Billboard = true, Antenna = true, Beacon = true,
	ItemSpawn = true, CapsuleSpawn = true, StreetSpawn = true, Spawns = true }

local function group(p)
	local par = p.Parent
	if par and par.ClassName == "Model" then return par end
	if par and par.Name ~= "Districts" and par.Name ~= "Roads" and par.Name ~= "RoadLines" and par.Name ~= "Signals" then return par end
	return nil
end

local function overlapVolume(a, b)
	local ax0, ay0, az0, ax1, ay1, az1 = table.unpack(boxes[a])
	local bx0, by0, bz0, bx1, by1, bz1 = table.unpack(boxes[b])
	local ox = math.min(ax1, bx1) - math.max(ax0, bx0)
	local oy = math.min(ay1, by1) - math.max(ay0, by0)
	local oz = math.min(az1, bz1) - math.max(az0, bz0)
	if ox <= 0 or oy <= 0 or oz <= 0 then return 0 end
	return ox * oy * oz
end

local props = {}
for _, p in ipairs(parts) do
	if not SKIP[p.Name] and p.Transparency < 1 then props[#props + 1] = p end
end
local collisions, seen, compared = {}, {}, 0
for _, a in ipairs(props) do
	local ax0, ay0, az0, ax1, ay1, az1 = table.unpack(boxes[a])
	for ix = math.floor(ax0 / CELL_SIZE), math.floor(ax1 / CELL_SIZE) do
		for iy = math.floor(ay0 / CELL_SIZE), math.floor(ay1 / CELL_SIZE) do
			for iz = math.floor(az0 / CELL_SIZE), math.floor(az1 / CELL_SIZE) do
				for _, b in ipairs(buckets[ix .. ":" .. iy .. ":" .. iz] or {}) do
					local pairKey = tostring(a) < tostring(b) and (tostring(a) .. tostring(b)) or (tostring(b) .. tostring(a))
					if a ~= b and not seen[pairKey] and not SKIP[b.Name] and b.Transparency < 1 then
						seen[pairKey] = true
						compared = compared + 1
						local ga, gb = group(a), group(b)
						if ga ~= gb and not (ga and gb and ga == gb) then
							local v = overlapVolume(a, b)
							if v > 2 then
								collisions[#collisions + 1] = string.format("%s[%s] x %s[%s]  vol=%.0f at (%.0f,%.0f,%.0f)",
									a.Name, ga and ga.Name or "-", b.Name, gb and gb.Name or "-", v,
									(ax0 + ax1) / 2, (ay0 + ay1) / 2, (az0 + az1) / 2)
							end
						end
					end
				end
			end
		end
	end
end
local extra = { string.format("pairs compared: %d", compared), string.format("prop collisions (different owners): %d", #collisions) }
for i = 1, math.min(#collisions, 30) do extra[#extra + 1] = "  " .. collisions[i] end
return table.concat(out, "\n") .. "\n" .. table.concat(extra, "\n")
