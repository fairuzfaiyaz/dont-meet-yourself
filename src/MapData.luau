--!strict
-- The layout of every place. x is left/right, z is front/back, in studs.
-- Each place sits at its own spot in the world (see `ox`).
export type Box = { name: string, x: number, z: number, w: number, d: number, h: number }
export type Point = { x: number, z: number }
export type Genre = { name: string, color: { number } }
export type Place = {
	key: string,
	title: string,
	blurb: string,
	ox: number, -- where the middle of this place is
	HalfX: number,
	HalfZ: number,
	Height: number,
	SightScale: number, -- copies see less far where corners are tight
	Genres: { Genre }, -- what can be delivered, and its colour
	Stations: { Box }, -- where each one goes, in the same order
	Blockers: { Box }, -- things a copy can't see through
	Low: { Box }, -- things you can see over
	Carts: { Point },
	Spawns: { Point },
	words: { item: string, grab: string, from: string, put: string, target: string, job: string, start: string },
}

local COLORS = {
	{ 235, 60, 70 },
	{ 255, 210, 60 },
	{ 70, 150, 255 },
	{ 255, 135, 40 },
	{ 255, 120, 200 },
	{ 90, 220, 110 },
}

local function genres(names: { string }): { Genre }
	local list = {}
	for i, name in names do
		list[i] = { name = name, color = COLORS[i] }
	end
	return list
end

-- MIDNIGHT VIDEO --------------------------------------------------------------

local storeShelves: { Box } = {
	{ name = "HORROR", x = -17, z = -14, w = 22, d = 3, h = 8 },
	{ name = "COMEDY", x = 17, z = -14, w = 22, d = 3, h = 8 },
	{ name = "SCI-FI", x = -17, z = 0, w = 22, d = 3, h = 8 },
	{ name = "ACTION", x = 17, z = 0, w = 22, d = 3, h = 8 },
	{ name = "ROMANCE", x = -17, z = 14, w = 22, d = 3, h = 8 },
	{ name = "KIDS", x = 17, z = 14, w = 22, d = 3, h = 8 },
}
local storeBlockers: { Box } = {
	{ name = "Standee", x = 0, z = -8, w = 5, d = 1.5, h = 8 },
	{ name = "Standee", x = 0, z = 11, w = 5, d = 1.5, h = 8 },
	{ name = "Snacks", x = -38, z = 0, w = 3, d = 5, h = 8 },
	{ name = "Arcade", x = 38, z = 0, w = 3, d = 5, h = 8 },
}
for _, shelf in storeShelves do
	table.insert(storeBlockers, shelf)
end

local Store: Place = {
	key = "Store",
	title = "MIDNIGHT VIDEO",
	blurb = "Open aisles. Easy to run, hard to hide.",
	ox = 0,
	HalfX = 40,
	HalfZ = 30,
	Height = 14,
	SightScale = 1,
	Genres = genres({ "HORROR", "COMEDY", "SCI-FI", "ACTION", "ROMANCE", "KIDS" }),
	Stations = storeShelves,
	Blockers = storeBlockers,
	Low = { { name = "Counter", x = 0, z = 25, w = 16, d = 3, h = 3.5 } },
	Carts = {
		{ x = -35, z = -25 },
		{ x = 35, z = -25 },
		{ x = -35, z = 25 },
		{ x = 35, z = 25 },
		{ x = 0, z = -26 },
		{ x = 0, z = 3 },
	},
	Spawns = {
		{ x = -33, z = 8 },
		{ x = 33, z = 8 },
		{ x = -33, z = -8 },
		{ x = 33, z = -8 },
		{ x = -17, z = -23 },
		{ x = 17, z = -23 },
		{ x = -17, z = 22 },
		{ x = 17, z = 22 },
		{ x = -17, z = 7 },
		{ x = 17, z = -7 },
	},
	words = {
		item = "video",
		grab = "Grab video",
		from = "Returns",
		put = "Shelve video",
		target = "Put this on the %s shelf",
		job = "Videos shelved",
		start = "Shelve the returned videos. Remember where you walk.",
	},
}

-- THE HOLLOW HOTEL ------------------------------------------------------------
-- Two blocks of three rooms, with a corridor around and between them.
-- Every room has two doors, so there is always another way out.

local hotelWalls: { Box } = {}
local hotelLow: { Box } = {}
local hotelStations: { Box } = {}
local HH = 12
local ROOM = 56 / 3
local DOOR = 6
local hotelDoors: { { x: number, z: number, room: number } } = {}

local function wall(x: number, z: number, w: number, d: number)
	table.insert(hotelWalls, { name = "Wall", x = x, z = z, w = w, d = d, h = HH })
end

-- A wall running left to right with one doorway per room.
local function wallWithDoors(z: number, doorOffset: number, firstRoom: number)
	local from = -28
	for i = 1, 3 do
		local doorX = -28 + ROOM * (i - 0.5) + doorOffset
		wall((from + doorX - DOOR / 2) / 2, z, doorX - DOOR / 2 - from, 1)
		table.insert(hotelDoors, { x = doorX, z = z, room = firstRoom + i - 1 })
		from = doorX + DOOR / 2
	end
	wall((from + 28) / 2, z, 28 - from, 1)
end

for side = 1, 2 do
	local s = if side == 1 then -1 else 1
	local first = if side == 1 then 1 else 4
	wallWithDoors(s * 20, -4, first)
	wallWithDoors(s * 4.5, 4, first)
	for i = 0, 3 do
		wall(-28 + ROOM * i, s * 12.25, 1, 16.5)
	end
	for i = 1, 3 do
		local cx = -28 + ROOM * (i - 0.5)
		table.insert(hotelLow, { name = "Bed", x = cx + 5.2, z = s * 15.5, w = 6.5, d = 7.5, h = 2.4 })
		table.insert(hotelWalls, { name = "Wardrobe", x = cx - 7.2, z = s * 6.8, w = 3.2, d = 3.2, h = 8 })
		table.insert(hotelStations, { name = `ROOM {side}0{i}`, x = cx - 7.4, z = s * 12.5, w = 2.6, d = 4, h = 2.2 })
	end
end
for _, x in { -9.3, 9.3 } do
	table.insert(hotelWalls, { name = "Plant", x = x, z = -28.3, w = 2.4, d = 2.4, h = 7 })
	table.insert(hotelWalls, { name = "Plant", x = x, z = 28.3, w = 2.4, d = 2.4, h = 7 })
end
table.insert(hotelWalls, { name = "Clock", x = 34, z = 0, w = 3, d = 3, h = 9 })
table.insert(hotelLow, { name = "Reception", x = -36, z = 0, w = 3, d = 11, h = 3.6 })
for _, station in hotelStations do
	table.insert(hotelLow, station)
end

-- Move the hotel to its own spot in the world.
local HOTEL_X = 200
for _, list in { hotelWalls, hotelLow } do
	for _, b in list do
		b.x += HOTEL_X
	end
end
for _, d in hotelDoors do
	d.x += HOTEL_X
end
local function points(list: { { number } }): { Point }
	local out = {}
	for i, p in list do
		out[i] = { x = p[1] + HOTEL_X, z = p[2] }
	end
	return out
end

local Hotel: Place = {
	key = "Hotel",
	title = "THE HOLLOW HOTEL",
	blurb = "Tight corridors. Great hiding, nasty corners.",
	ox = HOTEL_X,
	HalfX = 40,
	HalfZ = 30,
	Height = HH,
	SightScale = 0.85,
	Genres = genres({ "ROOM 101", "ROOM 102", "ROOM 103", "ROOM 201", "ROOM 202", "ROOM 203" }),
	Stations = hotelStations,
	Blockers = hotelWalls,
	Low = hotelLow,
	Carts = points({ { -36, -26 }, { 36, -26 }, { -36, 26 }, { 36, 26 }, { 0, -28 }, { 0, 28 } }),
	Spawns = points({
		{ -33, -13 }, { 33, -13 }, { -33, 13 }, { 33, 13 }, { 15, -25 }, { -15, 25 },
		{ -19, 0 }, { 19, 0 }, { -18, -25 }, { 18, 25 },
	}),
	words = {
		item = "suitcase",
		grab = "Take suitcase",
		from = "Luggage",
		put = "Leave suitcase",
		target = "Take this to %s",
		job = "Bags delivered",
		start = "Take each suitcase to its room. Remember where you walk.",
	},
}

local Map = {
	Places = { Store, Hotel } :: { Place },
	HotelDoors = hotelDoors,
	BreakRoom = { x = 0, z = 90, halfX = 18, halfZ = 13, height = 11 },
	-- Mats in the break room: stand on one to vote for that place.
	Mats = { { x = -12.5, z = 86 }, { x = 12.5, z = 86 } } :: { Point },
	MatHalf = 3.5,
}

function Map.colorOf(place: Place, genre: string): Color3
	for _, g in place.Genres do
		if g.name == genre then
			return Color3.fromRGB(g.color[1], g.color[2], g.color[3])
		end
	end
	return Color3.new(1, 1, 1)
end

return Map
