-- The break room: read the rules, pick tonight's place.
local roblox = require("@lune/roblox")
local kit = require("./kit")
local Enum = roblox.Enum
local part, light, rand, pick = kit.part, kit.light, kit.rand, kit.pick

return function(workspace, Map)
	local b = Map.BreakRoom
	local root = kit.make("Folder", workspace, { Name = "BreakRoom" })
	local hx, hz, H = b.halfX, b.halfZ, b.height
	part(root, "Floor", b.x, -0.5, b.z, hx * 2 + 2, 1, hz * 2 + 2, { 128, 124, 118 }, "CeramicTiles", { solid = true })
	part(root, "Roof", b.x, H + 0.5, b.z, hx * 2 + 2, 1, hz * 2 + 2, { 120, 116, 110 }, "Plaster", { solid = true })
	for _, w in { { b.x - hx - 0.5, b.z, 1, hz * 2 }, { b.x + hx + 0.5, b.z, 1, hz * 2 }, { b.x, b.z - hz - 0.5, hx * 2 + 2, 1 }, { b.x, b.z + hz + 0.5, hx * 2 + 2, 1 } } do
		part(root, "Wall", w[1], H / 2, w[2], w[3], H, w[4], { 122, 132, 116 }, "Concrete", { solid = true })
		part(root, "Stripe", w[1], 2, w[2], w[3] + 0.1, 4, w[4] + 0.1, { 66, 82, 76 }, "Concrete")
		part(root, "Trim", w[1], 4.1, w[2], w[3] + 0.16, 0.2, w[4] + 0.16, { 200, 180, 90 }, "SmoothPlastic")
	end
	kit.make("SpawnLocation", root, {
		Name = "Spawn", Anchored = true, Size = roblox.Vector3.new(14, 0.2, 6), CFrame = roblox.CFrame.new(b.x, 0.05, b.z + 5), Neutral = true, Duration = 0,
		Color = kit.rgb({ 70, 66, 70 }), Material = Enum.Material.Rubber, TopSurface = Enum.SurfaceType.Smooth,
	})
	for _, x in { -9, 9 } do
		part(root, "Fixture", b.x + x, H - 0.15, b.z, 6, 0.3, 1.6, { 70, 70, 76 }, "Metal")
		local t = part(root, "Tube", b.x + x, H - 0.36, b.z, 5.4, 0.2, 0.5, { 255, 238, 205 }, "Neon")
		light(t, "PointLight", 26, 1.1, { 255, 226, 180 })
		if x > 0 then t:SetAttribute("Flicker", true) end
	end
	-- rules, on a corkboard
	local wall = b.z - hz + 0.15
	part(root, "Corkboard", b.x, 6, wall, 17, 8, 0.25, { 150, 108, 66 }, "Fabric")
	part(root, "CorkFrame", b.x, 10.1, wall, 17.6, 0.35, 0.4, { 80, 52, 34 }, "Wood")
	part(root, "CorkFrame", b.x, 1.9, wall, 17.6, 0.35, 0.4, { 80, 52, 34 }, "Wood")
	local sheet = part(root, "Rules", b.x, 6, wall + 0.2, 15, 7, 0.06, { 238, 232, 212 }, "SmoothPlastic")
	local g = kit.gui(sheet, "Back")
	g.LightInfluence = 0.4
	kit.label(g, "NIGHT SHIFT RULES", { 170, 24, 30 }, "Marker", 0.05, 0.03, 0.9, 0.17)
	kit.label(g, "1. Carry each glowing item to the place with the same name.\n2. When the tape ends, the night rewinds.\n3. Copies of you repeat what you just did.\n4. DON'T LET THEM SEE YOU.\n5. Friend stuck in static? Hold the button to rescue them.", { 40, 34, 40 }, "Type", 0.05, 0.23, 0.9, 0.72)
	for _, x in { -7.2, 7.2 } do part(root, "Pin", b.x + x, 9.2, wall + 0.3, 0.35, 0.35, 0.35, { 220, 40, 50 }, "SmoothPlastic", { shape = "Ball" }) end

	-- the two doors: stand on the mat to vote
	local mats = kit.make("Folder", workspace, { Name = "Mats" })
	for i, m in Map.Mats do
		local place = Map.Places[i]
		local color = if i == 1 then { 255, 80, 170 } else { 255, 180, 90 }
		local side = if m.x < b.x then -1 else 1
		local wx = b.x + side * (hx - 0.05)
		local face = if side < 0 then "Right" else "Left"
		local mat = part(mats, "Mat" .. i, m.x, 0.08, m.z, Map.MatHalf * 2, 0.16, Map.MatHalf * 2, { 30, 28, 32 }, "Rubber")
		mat:SetAttribute("Index", i)
		for _, e in { { 0, 1, 1, 0 }, { 0, -1, 1, 0 }, { 1, 0, 0, 1 }, { -1, 0, 0, 1 } } do
			part(mats, "MatEdge", m.x + e[1] * Map.MatHalf, 0.12, m.z + e[2] * Map.MatHalf, if e[3] == 1 then Map.MatHalf * 2 + 0.2 else 0.2, 0.2, if e[4] == 1 then Map.MatHalf * 2 + 0.2 else 0.2, color, "Neon")
		end
		light(mat, "PointLight", 12, 1.2, color)
		part(root, "DoorFrame", wx, 4.4, m.z, 0.5, 8.8, 6.4, if i == 1 then { 40, 34, 60 } else { 60, 34, 26 }, "Wood")
		part(root, "Door", wx - side * 0.2, 4.1, m.z, 0.4, 8.2, 5.4, if i == 1 then { 120, 40, 90 } else { 96, 54, 36 }, "Wood")
		part(root, "DoorWindow", wx - side * 0.42, 5.8, m.z, 0.1, 2.6, 3, { 10, 8, 14 }, "Glass", { Reflectance = 0.1 })
		for _, dz in { -0.4, 0.4 } do part(root, "Eye", wx - side * 0.5, 6, m.z + dz, 0.08, 0.2, 0.2, { 255, 50, 50 }, "Neon", { shape = "Ball" }) end
		part(root, "Handle", wx - side * 0.6, 3.8, m.z + 2, 0.4, 0.4, 0.4, { 190, 160, 90 }, "Metal", { shape = "Ball" })
		local sign = part(root, "DoorSign", wx - side * 0.2, 9.7, m.z, 0.3, 1.7, 8, { 16, 12, 20 }, "SmoothPlastic")
		kit.label(kit.gui(sign, face, true), place.title, color, if i == 1 then "Neon" else "Fancy", 0.03, 0.08, 0.94, 0.84)
	end

	-- a lived-in room
	part(root, "SofaBase", b.x - 9, 1, b.z + 10.6, 9, 1.4, 3.6, { 110, 48, 58 }, "Leather", { solid = true })
	part(root, "SofaBack", b.x - 9, 2.4, b.z + 12, 9, 2.8, 1, { 100, 42, 52 }, "Leather", { solid = true })
	for _, dx in { -4.8, 4.8 } do part(root, "SofaArm", b.x - 9 + dx, 1.6, b.z + 10.6, 1, 2.4, 3.6, { 100, 42, 52 }, "Leather") end
	part(root, "Kitchen", b.x + 9, 1.6, b.z + 11.4, 12, 3.2, 2.6, { 180, 176, 164 }, "SmoothPlastic", { solid = true })
	part(root, "KitchenTop", b.x + 9, 3.3, b.z + 11.3, 12.3, 0.25, 3, { 60, 56, 58 }, "Marble")
	part(root, "Microwave", b.x + 5, 4.2, b.z + 11.6, 2.6, 1.5, 1.8, { 40, 40, 44 }, "Metal")
	kit.label(kit.gui(part(root, "Clock", b.x + 5.9, 4.4, b.z + 10.68, 0.7, 0.4, 0.05, { 10, 20, 14 }, "SmoothPlastic"), "Front", true), "11:59", { 90, 255, 140 }, "Pixel")
	kit.column(root, "CoffeePot", b.x + 9, 4, b.z + 11.4, 1.1, 0.9, { 60, 34, 24 }, "Glass")
	for n = 0, 2 do kit.column(root, "Mug", b.x + 11 + n * 0.8, 3.7, b.z + 11 + (n % 2) * 0.5, 0.55, 0.5, pick({ { 230, 230, 230 }, { 200, 60, 70 }, { 70, 120, 200 } }), "SmoothPlastic") end
	part(root, "Fridge", b.x + 16, 3.6, b.z + 11, 3, 7.2, 3, { 200, 200, 194 }, "Metal", { solid = true })
	for n = 0, 3 do
		part(root, "Locker", b.x - 1.6 + n * 1.9 - 0.8, 3.6, b.z + 12.3, 1.8, 7.2, 1.4, if n == 2 then { 86, 60, 60 } else { 74, 92, 100 }, "Metal", { solid = true })
		for v = 0, 2 do part(root, "Vent", b.x - 1.6 + n * 1.9 - 0.8, 6 + v * 0.3, b.z + 11.58, 1, 0.08, 0.05, { 20, 24, 28 }, "SmoothPlastic") end
	end
	kit.poster(root, b.x - 9, 6.6, b.z + hz - 0.3, "Front", 2, 3.4, 4.6)
	kit.poster(root, b.x - 13.5, 6.6, b.z + hz - 0.3, "Front", 7, 3.4, 4.6)
	kit.tv(root, b.x - 15, 7.2, b.z - 11, 220, 1.1, "THEY COPY\nYOU")
	return root
end
