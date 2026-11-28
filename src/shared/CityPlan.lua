-- Hand-authored city plan. Every district, road, cannon, jump pad, spawn point, and set piece is written
-- out here, so the city is identical every round and each piece has a reason to be where it is.
--
-- The grid is 9 by 9 cells. Column 1 is the west edge and row 1 is the north edge. Cell (5, 5) is the heart
-- of the city. World +X runs east and +Z runs south, measured from Config.MapOrigin.
--
-- Road index k sits on the boundary between cell k and cell k + 1. The north-south avenues at 3 and 6 box in
-- Downtown. East-west index 5 is the Harbor Expressway, which runs elevated over the middle of the city.

local Config = require(script.Parent.Config)

local Plan = {}

Plan.Grid = 9
Plan.LotHalf = 46

-- D Downtown tower, L Landmark tower, M Midtown, S Suburb, I Industrial, P Park, V Vacant lot
Plan.Rows = {
	"SSPMMMPSS",
	"SMMMVMMMS",
	"MMPMMMPMM",
	"MMMDDDMMM",
	"MMMDLDMMM",
	"IMMDDDMMI",
	"IIMMVMMII",
	"IISSSSSII",
	"IISSPSSII",
}

Plan.NS = { "Street", "Street", "Avenue", "Street", "Street", "Avenue", "Street", "Street" }
Plan.EW = { "Street", "Street", "Avenue", "Street", "Expressway", "Avenue", "Street", "Street" }
Plan.RoadWidth = { Street = 16, Avenue = 22, Expressway = 22 }

function Plan.District(c, r)
	return string.sub(Plan.Rows[r], c, c)
end

function Plan.Boundary(k)
	return (k - Plan.Grid / 2) * Config.CellSize
end

function Plan.CellCenter(c, r)
	local half = (Plan.Grid + 1) / 2
	return Vector3.new((c - half) * Config.CellSize, 0, (r - half) * Config.CellSize)
end

function Plan.At(c, r, dx, dz)
	return Plan.CellCenter(c, r) + Vector3.new(dx, 0, dz)
end

function Plan.OnNS(k, r, dz)
	return Vector3.new(Plan.Boundary(k), 0, Plan.CellCenter(1, r).Z + (dz or 0))
end

function Plan.OnEW(k, c, dx)
	return Vector3.new(Plan.CellCenter(c, 1).X + (dx or 0), 0, Plan.Boundary(k))
end

-- Storeys per downtown cell, keyed "column,row"
Plan.Floors = {
	["4,4"] = 7, ["4,5"] = 8, ["4,6"] = 6,
	["5,4"] = 9, ["5,5"] = 14, ["5,6"] = 8,
	["6,4"] = 6, ["6,5"] = 7, ["6,6"] = 9,
}

Plan.Scaffold = { ["4,4"] = true, ["6,6"] = true }
Plan.Billboard = { ["4,5"] = true, ["5,6"] = true, ["6,4"] = true }

Plan.ParkFeatures = {
	["3,1"] = "Greenhouse", ["7,1"] = "Statue", ["3,3"] = "Statue", ["7,3"] = "Greenhouse", ["5,9"] = "Greenhouse",
}

Plan.VacantFeatures = { ["5,2"] = "Rubble", ["5,7"] = "Crane" }

-- Cannons sit on lot corners at these intersections: {north-south index, east-west index}
Plan.Cannons = { { 1, 1 }, { 8, 8 }, { 1, 8 }, { 8, 1 }, { 2, 4 }, { 7, 4 }, { 4, 7 }, { 5, 2 } }

-- Major intersections (avenues and the expressway) get crosswalks and traffic signals
Plan.Signals = { { 3, 3 }, { 6, 3 }, { 3, 5 }, { 6, 5 }, { 3, 6 }, { 6, 6 } }

-- Jump pads: {axis, road index, cell index along the road, direction along the road}
Plan.JumpPads = {
	{ "NS", 2, 2, 1 }, { "NS", 7, 3, -1 }, { "NS", 1, 7, 1 }, { "NS", 8, 6, -1 }, { "NS", 4, 9, 1 }, { "NS", 5, 4, -1 },
	{ "EW", 1, 3, 1 }, { "EW", 2, 7, -1 }, { "EW", 4, 5, 1 }, { "EW", 7, 2, 1 }, { "EW", 8, 8, -1 }, { "EW", 2, 4, -1 },
	{ "NS", 3, 1, 1 }, { "NS", 6, 9, -1 }, { "NS", 2, 8, 1 }, { "NS", 7, 6, -1 }, { "NS", 4, 2, 1 },
	{ "EW", 3, 2, 1 }, { "EW", 6, 7, -1 }, { "EW", 1, 9, -1 }, { "EW", 8, 2, 1 },
}

-- Vehicles: {kind, axis, road index, cell index, lane (-1 or 1), position along the cell (-1 to 1)}
Plan.Vehicles = {
	{ "Sedan", "NS", 3, 4, -1, -0.4 }, { "Taxi", "NS", 3, 5, 1, 0.3 }, { "Sedan", "NS", 3, 6, -1, 0.5 },
	{ "Sedan", "NS", 6, 4, 1, -0.5 }, { "Taxi", "NS", 6, 5, -1, -0.2 }, { "Sedan", "NS", 6, 6, 1, 0.4 },
	{ "Sedan", "EW", 3, 4, 1, -0.4 }, { "Taxi", "EW", 3, 5, -1, 0.3 }, { "Sedan", "EW", 3, 6, 1, 0.5 },
	{ "Sedan", "EW", 6, 4, -1, -0.5 }, { "Taxi", "EW", 6, 5, 1, -0.2 }, { "Sedan", "EW", 6, 6, -1, 0.4 },
	{ "Bus", "NS", 3, 2, -1, 0 }, { "Bus", "EW", 6, 8, 1, 0 },
	{ "Sedan", "NS", 2, 6, 1, 0.3 }, { "Sedan", "EW", 2, 3, -1, -0.3 }, { "Taxi", "NS", 7, 2, 1, 0.1 },
	{ "Truck", "NS", 8, 8, -1, 0.1 }, { "Truck", "EW", 1, 1, 1, 0 },
	{ "Tanker", "NS", 1, 8, 1, 0 }, { "Tanker", "EW", 8, 6, -1, 0 },
}

-- Cars stuck on the Harbor Expressway. Positions along the deck, alternating lanes.
Plan.Jam = { -240, -160, -80, 0, 80, 160, 240 }

Plan.ItemSpawns = {
	Plan.At(3, 1, -20, 20), Plan.At(7, 1, 20, 20), Plan.At(3, 3, -20, 20), Plan.At(7, 3, 20, -20),
	Plan.At(5, 9, -24, -24), Plan.At(5, 2, 0, 0), Plan.At(5, 7, 0, 0), Plan.At(4, 4, 38, -38),
	Plan.At(6, 6, -38, 38), Plan.At(4, 6, -38, -38), Plan.At(6, 4, 38, 38), Plan.At(4, 8, 0, 0),
}

Plan.CapsuleSpawns = {
	Plan.OnNS(2, 2), Plan.OnNS(7, 3), Plan.OnNS(1, 7), Plan.OnNS(8, 6), Plan.OnNS(4, 9),
	Plan.OnNS(5, 4), Plan.OnEW(1, 3), Plan.OnEW(2, 7), Plan.OnEW(4, 5), Plan.OnEW(7, 2),
	Plan.OnEW(8, 8), Plan.OnEW(6, 9), Plan.OnNS(3, 5), Plan.OnNS(6, 8),
}

Plan.StreetSpawns = {
	Plan.OnNS(1, 2, 20), Plan.OnNS(8, 3, -20), Plan.OnNS(2, 8, 20), Plan.OnNS(7, 9, -20),
	Plan.OnEW(1, 5, 20), Plan.OnEW(8, 4, -20), Plan.OnEW(2, 1, 20), Plan.OnEW(7, 9, -20),
	Plan.OnNS(4, 6, 0), Plan.OnEW(4, 6, 0), Plan.OnNS(5, 5, 0), Plan.OnEW(3, 5, 0),
}

Plan.Interiors = { ["4,4"] = true, ["5,4"] = true, ["4,5"] = true, ["6,5"] = true }

Plan.Bank = "4,6"

Plan.FireEscapes = { ["6,4"] = true, ["6,6"] = true, ["5,6"] = true }

Plan.Skybridges = {
	{ "4,4", "5,4" }, { "5,4", "6,4" }, { "4,6", "4,5" }, { "6,6", "6,5" }, { "5,5", "5,6" },
}

Plan.Manholes = { { 2, 2, 1, 1 }, { 8, 6, -1, 1 }, { 5, 8, 1, -1 }, { 7, 8, -1, 1 } }

Plan.SpeedPads = {
	{ "NS", 3, 8, -1 }, { "NS", 6, 2, 1 }, { "NS", 1, 4, 1 }, { "NS", 4, 6, -1 }, { "NS", 7, 9, 1 }, { "NS", 2, 5, 1 }, { "NS", 8, 4, -1 },
	{ "EW", 6, 3, 1 }, { "EW", 3, 9, -1 }, { "EW", 8, 5, -1 }, { "EW", 2, 1, 1 }, { "EW", 7, 6, -1 }, { "EW", 4, 8, 1 }, { "EW", 1, 6, 1 },
}

Plan.TeleportPads = {
	{ { 3, 1, -20, -20 }, { 5, 9, 20, 20 } },
	{ { 7, 1, 20, -20 }, { 7, 3, -20, 20 } },
}

Plan.Npcs = {
	{ 1, 3, 15, 0 }, { 5, 3, -15, 0 }, { 9, 3, 0, -15 }, { 2, 4, 0, 15 },
	{ 8, 4, -15, 0 }, { 3, 4, 15, 0 }, { 2, 6, 0, -15 }, { 8, 6, 15, 0 },
}

return Plan
