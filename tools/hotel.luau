-- THE HOLLOW HOTEL: grand once, wrong now.
local roblox = require("@lune/roblox")
local kit = require("./kit")
local Enum = roblox.Enum
local part, light, rand, pick = kit.part, kit.light, kit.rand, kit.pick

local WOOD, DARK, GOLD = { 74, 42, 30 }, { 46, 27, 22 }, { 176, 134, 62 }
local PAPER = { 48, 74, 66 }

return function(workspace, data, doors)
	local f = kit.place(workspace, data)
	local X, Z, H, O = data.HalfX, data.HalfZ, data.Height, data.ox
	local shell, decor = f.Shell, f.Decor

	part(shell, "Floor", O, -0.5, 0, X * 2 + 2, 1, Z * 2 + 2, DARK, "WoodPlanks", { solid = true })
	part(shell, "Roof", O, H + 0.5, 0, X * 2 + 2, 1, Z * 2 + 2, { 84, 76, 66 }, "Plaster", { solid = true })
	-- damp stains on the ceiling
	for _ = 1, 16 do part(decor, "Stain", O + rand(-36, 36), H - 0.02, rand(-27, 27), 0.06, rand(2, 6), rand(2, 5), { 58, 48, 36 }, "Plaster", { shape = "Cylinder", rot = { 0, 0, 90 }, CastShadow = false }) end

	-- corridor carpets with a diamond pattern
	local function runner(x, z, w, d)
		part(decor, "CarpetEdge", x, 0.03, z, w, 0.08, d, GOLD, "Carpet", { CastShadow = false })
		part(decor, "Carpet", x, 0.06, z, w - 0.5, 0.08, d - 0.5, { 104, 20, 30 }, "Carpet", { CastShadow = false })
		local long, across = math.max(w, d), w > d
		local n = math.floor(long / 4)
		for i = 1, n do
			local o = (i - (n + 1) / 2) * 4
			local px, pz = if across then x + o else x, if across then z else z + o
			part(decor, "Diamond", px, 0.09, pz, 1.9, 0.06, 1.9, GOLD, "Carpet", { rot = { 0, 45, 0 }, CastShadow = false })
			part(decor, "Diamond", px, 0.1, pz, 1.35, 0.06, 1.35, { 64, 12, 22 }, "Carpet", { rot = { 0, 45, 0 }, CastShadow = false })
		end
	end
	runner(O, 0, 56, 5)
	runner(O, -25, 66, 5)
	runner(O, 25, 66, 5)
	runner(O - 31.5, 0, 4.6, 44)
	runner(O + 30.6, 0, 4, 44)

	-- a wall with panelling, gold trim and wallpaper
	local function dressed(name, x, z, w, d, paper)
		part(shell, name, x, H / 2, z, w, H, d, paper or PAPER, "Fabric", { solid = true })
		part(decor, "Panel", x, 1.9, z, w + 0.16, 3.8, d + 0.16, WOOD, "Wood")
		part(decor, "Rail", x, 3.9, z, w + 0.34, 0.22, d + 0.34, DARK, "Wood")
		part(decor, "Skirting", x, 0.35, z, w + 0.3, 0.7, d + 0.3, DARK, "Wood")
		part(decor, "Crown", x, H - 0.3, z, w + 0.4, 0.6, d + 0.4, DARK, "Wood")
		part(decor, "Gold", x, H - 0.72, z, w + 0.3, 0.12, d + 0.3, GOLD, "Metal")
		-- raised squares and wallpaper stripes on both long sides
		local across = w > d
		local long = if across then w else d
		local thick = if across then d else w
		local n = math.floor(long / 2.4)
		for i = 1, n do
			local o = (i - (n + 1) / 2) * (long / n)
			for _, side in { -1, 1 } do
				local off = side * (thick / 2 + 0.12)
				local px, pz = if across then x + o else x + off, if across then z + off else z + o
				if math.abs(px - O) < X and math.abs(pz) < Z then
					part(decor, "Square", px, 2, pz, if across then long / n - 0.7 else 0.1, 2.1, if across then 0.1 else long / n - 0.7, { 88, 52, 36 }, "Wood", { CastShadow = false })
					local so = side * (thick / 2 + 0.015)
					part(decor, "Stripe", if across then x + o else x + so, 7.6, if across then z + so else z + o, if across then 0.5 else 0.04, 7, if across then 0.04 else 0.5, { 62, 92, 80 }, "Fabric", { CastShadow = false })
				end
			end
		end
	end
	dressed("Outer", O, -Z - 0.5, X * 2 + 2, 1)
	dressed("Outer", O, Z + 0.5, X * 2 + 2, 1)
	dressed("Outer", O - X - 0.5, 0, 1, Z * 2)
	dressed("Outer", O + X + 0.5, 0, 1, Z * 2)
	for _, b in data.Blockers do
		if b.name == "Wall" then dressed("Wall", b.x, b.z, b.w, b.d) end
	end

	-- doorways: frame, glowing room number, and a door standing open
	for i, d in doors do
		local g = data.Genres[d.room]
		for _, dx in { -3.15, 3.15 } do part(decor, "DoorPost", d.x + dx, 4.4, d.z, 0.5, 8.8, 1.5, DARK, "Wood") end
		part(shell, "DoorTop", d.x, 10.4, d.z, 6, 3.2, 1, PAPER, "Fabric", { solid = true })
		part(decor, "DoorHead", d.x, 8.8, d.z, 6.8, 0.6, 1.5, DARK, "Wood")
		for _, side in { -1, 1 } do
			local plate = part(decor, "NumberPlate", d.x, 10.1, d.z + side * 0.62, 3.6, 1.5, 0.14, { 20, 14, 12 }, "Wood")
			kit.label(kit.gui(plate, if side < 0 then "Front" else "Back", true), string.sub(g.name, 6), g.color, "Fancy", 0.05, 0.02, 0.9, 0.96)
			part(decor, "PlateGlow", d.x, 9.25, d.z + side * 0.62, 3.6, 0.1, 0.18, g.color, "Neon")
		end
		light(part(decor, "PlateLight", d.x, 9.9, d.z, 0.2, 0.2, 0.2, g.color, "Neon", { Transparency = 1 }), "PointLight", 11, 1.1, g.color)
	end

	-- rooms
	for i, s in data.Stations do
		local g = data.Genres[i]
		local side = if s.z < 0 then -1 else 1
		local cx, cz = s.x + 7.4, side * 12.25
		-- rug
		part(decor, "Rug", cx - 0.5, 0.05, cz, 8, 0.1, 9, { math.floor(g.color[1] * 0.35), math.floor(g.color[2] * 0.35), math.floor(g.color[3] * 0.35) }, "Fabric", { CastShadow = false })
		part(decor, "RugEdge", cx - 0.5, 0.03, cz, 8.7, 0.08, 9.7, { 150, 130, 100 }, "Fabric", { CastShadow = false })
		-- luggage rack: where suitcases go
		local rack = kit.make("Model", f.Stations, { Name = s.name })
		for _, dx in { -1, 1 } do for _, dz in { -1.6, 1.6 } do part(rack, "Leg", s.x + dx, 0.95, s.z + dz, 0.22, 1.9, 0.22, GOLD, "Metal") end end
		for k = -2, 2 do part(rack, "Strap", s.x, 2, s.z + k * 0.75, 2.4, 0.14, 0.42, { 60, 34, 26 }, "Leather") end
		for _, dx in { -1.1, 1.1 } do part(rack, "Rail", s.x + dx, 2, s.z, 0.2, 0.2, 4, GOLD, "Metal") end
		part(decor, "RackGlow", s.x - 1.2, 6.4, s.z, 0.12, 0.14, 3.4, g.color, "Neon")
		light(part(decor, "RackLight", s.x, 6, s.z, 0.2, 0.2, 0.2, g.color, "Neon", { Transparency = 1 }), "PointLight", 11, 1, g.color)
		kit.station(f, s.name, s.x, 3, s.z, data.words.put)
		-- bed
		local bx, bz = cx + 5.2, side * 15.5
		part(decor, "BedFrame", bx, 0.8, bz, 6.4, 0.9, 7.4, DARK, "Wood")
		part(decor, "Mattress", bx, 1.6, bz, 6, 0.9, 7, { 214, 206, 190 }, "Fabric")
		part(decor, "Blanket", bx, 1.85, bz - side * 1.2, 6.3, 0.75, 4.8, pick({ { 96, 24, 34 }, { 40, 62, 74 }, { 82, 70, 40 } }), "Fabric")
		for _, dx in { -1.5, 1.5 } do part(decor, "Pillow", bx + dx, 2.3, bz + side * 2.6, 2.4, 0.6, 1.5, { 232, 226, 210 }, "Fabric", { rot = { side * -12, rand(-8, 8), 0 } }) end
		part(decor, "Headboard", bx, 2.6, bz + side * 3.7, 6.6, 4.4, 0.35, WOOD, "Wood", { solid = true })
		part(decor, "HeadboardTop", bx, 4.9, bz + side * 3.7, 6.9, 0.3, 0.55, GOLD, "Metal")
		if i == 2 or i == 6 then -- someone is under this blanket
			part(decor, "Lump", bx - 1, 2.4, bz - side * 0.8, 4.2, 1.5, 1.7, { 80, 20, 30 }, "Fabric", { shape = "Ball" })
			part(decor, "Lump", bx - 1, 2.3, bz - side * 1.8, 1.9, 1.3, 3.2, { 80, 20, 30 }, "Fabric", { rot = { 0, 12, 0 } })
		end
		-- lamp by the bed
		local lx, lz = cx + 0.9, side * 18.4
		part(decor, "Nightstand", lx, 1, lz, 1.5, 2, 1.5, WOOD, "Wood")
		kit.column(decor, "LampStem", lx, 2.6, lz, 1.2, 0.25, GOLD, "Metal")
		local shade = kit.column(decor, "LampShade", lx, 3.6, lz, 1.1, 1.4, { 255, 196, 120 }, "Neon")
		light(shade, "PointLight", 17, 1.2, { 255, 170, 90 }, { Shadows = true })
		if i == 3 or i == 5 then shade:SetAttribute("Flicker", true) end
		-- wardrobe, slightly open
		local wx, wz = cx - 7.2, side * 6.8
		part(decor, "Wardrobe", wx, 4, wz, 3, 7.8, 3, { 62, 36, 28 }, "Wood", { solid = true })
		part(decor, "WardrobeTop", wx, 8, wz, 3.4, 0.4, 3.4, DARK, "Wood")
		part(decor, "WardrobeDark", wx + 1.52, 4, wz, 0.06, 6.8, 2.5, { 4, 3, 4 }, "SmoothPlastic")
		part(decor, "WardrobeDoor", wx + 1.62, 4, wz + 0.68, 0.14, 6.9, 1.3, { 88, 52, 38 }, "Wood")
		part(decor, "WardrobeDoor", wx + 2, 4, wz - 1, 0.14, 6.9, 1.3, { 88, 52, 38 }, "Wood", { rot = { 0, 50, 0 } })
		if i % 2 == 0 then
			for _, dz in { -0.22, 0.12 } do part(decor, "Eye", wx + 1.58, 5.4, wz + dz, 0.08, 0.14, 0.14, { 255, 240, 200 }, "Neon", { shape = "Ball" }) end
		end
		-- mirror or painting over the rug
		if i % 3 == 0 then
			kit.tv(decor, cx + 7.6, 1.4 + 3.6, side * 7.4, 90, 0.9, if i == 3 then "CHECK OUT" else nil)
			part(decor, "TvStand", cx + 7.8, 1.9, side * 7.4, 2, 3.8, 3, WOOD, "Wood")
		else
			kit.poster(decor, cx + 8.68, 6.4, side * 8, "Left", ({ 4, 6, 0, 8, 1 })[i], 3, 4, GOLD, true)
		end
	end

	-- corridor sconces: warm, and some are dying
	local n = 0
	local function sconce(x, z, ox, oz)
		n += 1
		part(decor, "SconcePlate", x, 7, z, if ox ~= 0 then 0.2 else 0.6, 1.2, if oz ~= 0 then 0.2 else 0.6, GOLD, "Metal")
		local bulb = kit.column(decor, "Sconce", x + ox * 0.55, 7.4, z + oz * 0.55, 0.9, 0.7, { 255, 186, 110 }, "Neon")
		light(bulb, "PointLight", 17, 1.25, { 255, 150, 70 }, { Shadows = n % 2 == 0 })
		if n % 4 == 1 then bulb:SetAttribute("Flicker", true) end
	end
	for _, x in { -23, 4.6, 23.2 } do
		for _, s in { -1, 1 } do sconce(O + x, s * 20.75, 0, s) end
	end
	for _, x in { -14, 23.2 } do sconce(O + x, -3.8, 0, 1) end
	for _, x in { -4.6, 14 } do sconce(O + x, 3.8, 0, -1) end
	for _, z in { -12, 12 } do sconce(O - 39.7, z, 1, 0) sconce(O + 39.7, z, -1, 0) end

	-- long paintings in the corridors
	for i, x in { -31, -14, 14, 31 } do
		kit.poster(decor, O + x, 6.8, -Z + 0.35, "Back", ({ 6, 4, 1, 8 })[i], 4.4, 4.4, GOLD, true)
		kit.poster(decor, O + x, 6.8, Z - 0.35, "Front", ({ 1, 8, 6, 4 })[i], 4.4, 4.4, GOLD, true)
	end

	-- reception
	local rx = O - 36
	part(decor, "Desk", rx, 1.7, 0, 2.6, 3.4, 10.6, WOOD, "Wood")
	part(decor, "DeskTop", rx, 3.5, 0, 3.4, 0.25, 11.4, { 30, 26, 28 }, "Marble")
	for k = -2, 2 do part(decor, "DeskPanel", rx + 1.34, 1.8, k * 2.05, 0.1, 2.2, 1.6, { 92, 54, 38 }, "Wood") end
	kit.column(decor, "Bell", rx + 0.6, 3.8, 1.4, 0.3, 0.7, GOLD, "Metal")
	part(decor, "GuestBook", rx + 0.3, 3.7, -1, 1.2, 0.16, 1.8, { 90, 24, 30 }, "Leather", { rot = { 0, 10, 0 } })
	local lampShade = part(decor, "DeskLamp", rx - 0.4, 4.9, 3.8, 0.9, 0.5, 1.8, { 60, 190, 120 }, "Neon")
	part(decor, "DeskLampStem", rx - 0.4, 4.2, 3.8, 0.15, 1.2, 0.15, GOLD, "Metal")
	light(lampShade, "PointLight", 13, 1.3, { 120, 255, 170 })
	local keys = part(decor, "KeyBoard", O - 39.6, 6.6, 0, 0.3, 4.4, 8, DARK, "Wood")
	for r = 0, 2 do for c = 0, 7 do
		if rand() > 0.25 then part(decor, "Key", O - 39.35, 5.2 + r * 1.35, -3.3 + c * 0.95, 0.1, 0.7, 0.2, GOLD, "Metal") end
	end end
	local plate = part(decor, "HotelSign", O - 39.4, 10, 0, 0.2, 1.7, 14, { 24, 16, 14 }, "Wood")
	kit.label(kit.gui(plate, "Right", true), "THE HOLLOW HOTEL", { 255, 200, 110 }, "Fancy", 0.02, 0.02, 0.96, 0.96)

	-- lift, stuck between floors
	local ex = O + 39.6
	part(decor, "LiftFrame", ex, 4.6, 0, 0.5, 9.2, 9, GOLD, "Metal")
	for _, dz in { -1.9, 1.9 } do part(decor, "LiftDoor", ex - 0.2, 4.2, dz * 1.12, 0.3, 8.2, 3.6, { 120, 112, 100 }, "DiamondPlate") end
	part(decor, "LiftGap", ex - 0.3, 4.2, 0, 0.16, 8.2, 0.6, { 200, 30, 30 }, "Neon")
	light(part(decor, "LiftGlow", ex - 1, 4, 0, 0.2, 0.2, 0.2, { 255, 0, 0 }, "Neon", { Transparency = 1 }), "PointLight", 14, 1.6, { 255, 40, 40 })
	local floorSign = part(decor, "FloorSign", ex - 0.3, 9.9, 0, 0.2, 1.1, 2.6, { 16, 12, 12 }, "SmoothPlastic")
	kit.label(kit.gui(floorSign, "Left", true), "-1", { 255, 60, 50 }, "Pixel", 0.1, 0.1, 0.8, 0.8)

	-- blockers with a look: clock and plants
	for _, b in data.Blockers do
		if b.name == "Clock" then
			part(decor, "ClockBody", b.x, 4, b.z, 2.2, 8, 2.2, { 70, 38, 28 }, "Wood", { solid = true })
			part(decor, "ClockBase", b.x, 0.6, b.z, 2.9, 1.2, 2.9, DARK, "Wood")
			part(decor, "ClockHead", b.x, 7.6, b.z, 2.8, 2.7, 2.8, DARK, "Wood")
			for _, side in { -1, 1 } do
				local face = part(decor, "ClockFace", b.x + side * 1.45, 7.6, b.z, 0.1, 2, 2, { 240, 230, 200 }, "SmoothPlastic")
				kit.label(kit.gui(face, if side < 0 then "Left" else "Right", true), "11:59", { 40, 10, 10 }, "Fancy", 0.05, 0.2, 0.9, 0.6)
				part(decor, "Pendulum", b.x + side * 1.15, 3.6, b.z, 0.1, 1.1, 1.1, GOLD, "Metal", { shape = "Cylinder" })
			end
		elseif b.name == "Plant" then
			kit.column(decor, "Pot", b.x, 1, b.z, 2, 2, { 120, 66, 48 }, "Slate")
			kit.column(decor, "Trunk", b.x, 3, b.z, 3, 0.35, { 70, 56, 40 }, "Wood")
			for k = 1, 16 do
				part(decor, "Leaf", b.x + rand(-0.5, 0.5), rand(2.8, 6.4), b.z + rand(-0.5, 0.5), 0.7, 0.08, 2.4, pick({ { 48, 70, 40 }, { 60, 60, 34 }, { 38, 56, 38 } }), "Grass", { rot = { rand(-55, 55), k * 47, 0 }, CastShadow = false })
			end
		end
	end

	-- chandeliers
	for _, c in { { -33, -14 }, { 0, 0 }, { 33, 14 } } do
		local x, z = O + c[1], c[2]
		part(decor, "Chain", x, H - 0.8, z, 0.12, 1.8, 0.12, GOLD, "Metal")
		kit.column(decor, "Ring", x, H - 1.8, z, 0.18, 3.6, GOLD, "Metal")
		for k = 0, 5 do
			local a = k * math.pi / 3
			kit.column(decor, "Candle", x + math.cos(a) * 1.6, H - 1.4, z + math.sin(a) * 1.6, 0.6, 0.2, { 255, 214, 150 }, "Neon")
		end
		local core = part(decor, "ChandelierLight", x, H - 2, z, 0.3, 0.3, 0.3, { 255, 190, 110 }, "Neon")
		light(core, "PointLight", 20, 1.1, { 255, 170, 90 }, { Shadows = true })
	end

	-- luggage trolleys
	for i in data.Carts do
		kit.cart(f, data, i, function(cart, goods, x, z)
			part(cart, "Deck", x, 0.7, z, 3, 0.25, 2.2, { 110, 24, 32 }, "Carpet")
			part(cart, "DeckEdge", x, 0.6, z, 3.15, 0.2, 2.35, GOLD, "Metal")
			for _, dx in { -1.4, 1.4 } do
				for _, dz in { -1, 1 } do
					part(cart, "Post", x + dx, 2.9, z + dz, 0.14, 4.4, 0.14, GOLD, "Metal")
					part(cart, "Wheel", x + dx, 0.25, z + dz, 0.2, 0.5, 0.5, { 20, 20, 22 }, "Rubber", { shape = "Cylinder" })
				end
				part(cart, "Bar", x + dx, 5.1, z, 0.14, 0.14, 2.1, GOLD, "Metal")
			end
			part(cart, "Bar", x, 5.1, z, 2.9, 0.14, 0.14, GOLD, "Metal")
			part(goods, "Item", x - 0.3, 1.65, z, 2, 1.6, 0.9, { 255, 226, 150 }, "Neon", { Transparency = 1 })
			part(goods, "Item", x + 0.1, 2.75, z, 1.5, 0.6, 0.8, { 255, 240, 190 }, "Neon", { Transparency = 1, rot = { 0, 12, 0 } })
		end, "▼ LUGGAGE")
	end
	return f
end
