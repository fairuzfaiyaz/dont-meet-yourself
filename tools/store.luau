-- MIDNIGHT VIDEO: a run-down 90s rental store.
local roblox = require("@lune/roblox")
local kit = require("./kit")
local Enum = roblox.Enum
local part, light, rand, pick = kit.part, kit.light, kit.rand, kit.pick

return function(workspace, data)
	local f = kit.place(workspace, data)
	local X, Z, H = data.HalfX, data.HalfZ, data.Height
	local shell, decor = f.Shell, f.Decor

	-- floor: worn carpet with 90s confetti, tiles by the counter
	part(shell, "Floor", 0, -0.5, 0, X * 2 + 2, 1, Z * 2 + 2, { 62, 48, 88 }, "Carpet", { solid = true })
	part(decor, "Tiles", 0, 0.02, 25, 34, 0.08, 10, { 120, 116, 122 }, "CeramicTiles")
	part(decor, "TileEdge", 0, 0.03, 19.9, 34.4, 0.1, 0.3, { 150, 130, 90 }, "Metal")
	local confetti = { { 200, 60, 140 }, { 50, 160, 180 }, { 210, 170, 60 }, { 110, 80, 190 } }
	for _ = 1, 170 do
		local x, z = rand(-X + 1, X - 1), rand(-Z + 1, 19)
		local c = pick(confetti)
		local kind = rand()
		if kind < 0.4 then
			part(decor, "Confetti", x, 0.01, z, rand(1, 2), 0.05, 0.22, c, "Fabric", { rot = { 0, rand(0, 180), 0 }, CastShadow = false })
		elseif kind < 0.7 then
			part(decor, "Confetti", x, 0.01, z, 0.05, 0.8, 0.8, c, "Fabric", { shape = "Cylinder", rot = { 0, 0, 90 }, CastShadow = false })
		else
			part(decor, "Confetti", x, 0.01, z, 0.7, 0.05, 0.7, c, "Fabric", { rot = { 0, rand(0, 90), 0 }, CastShadow = false })
		end
	end

	-- walls: brick below, plaster above, neon between
	local function wall(x, z, w, d)
		part(shell, "Wall", x, H / 2, z, w, H, d, { 74, 62, 92 }, "Plaster", { solid = true })
	end
	wall(0, -Z - 0.5, X * 2 + 2, 1)
	wall(-X - 0.5, 0, 1, Z * 2)
	wall(X + 0.5, 0, 1, Z * 2)
	for _, s in { { 0, -Z + 0.15, X * 2, 0.3 }, { -X + 0.15, 0, 0.3, Z * 2 }, { X - 0.15, 0, 0.3, Z * 2 } } do
		part(decor, "Brick", s[1], 1.75, s[2], s[3], 3.5, s[4], { 86, 52, 58 }, "Brick")
		part(decor, "Rail", s[1], 3.6, s[2], s[3] + 0.1, 0.25, s[4] + 0.15, { 40, 32, 44 }, "Wood")
		part(decor, "Skirting", s[1], 0.3, s[2], s[3] + 0.1, 0.6, s[4] + 0.12, { 26, 22, 30 }, "Wood")
	end
	for _, s in { { 0, -Z + 0.35, X * 2 - 1, 0.18, { 255, 50, 150 } }, { -X + 0.35, 0, 0.18, Z * 2 - 1, { 40, 190, 255 } }, { X - 0.35, 0, 0.18, Z * 2 - 1, { 40, 190, 255 } } } do
		part(decor, "Neon", s[1], 11, s[2], s[3], 0.18, s[4], s[5], "Neon")
		part(decor, "Neon", s[1], 11.5, s[2], s[3], 0.1, s[4], s[5], "Neon")
	end
	for _, l in { { -30, -Z + 1, { 255, 50, 150 } }, { 0, -Z + 1, { 255, 50, 150 } }, { 30, -Z + 1, { 255, 50, 150 } }, { -X + 1, -15, { 40, 190, 255 } }, { -X + 1, 15, { 40, 190, 255 } }, { X - 1, -15, { 40, 190, 255 } }, { X - 1, 15, { 40, 190, 255 } } } do
		light(part(decor, "NeonGlow", l[1], 11, l[2], 0.2, 0.2, 0.2, l[3], "Neon", { Transparency = 1 }), "PointLight", 18, 0.9, l[3])
	end

	-- shop front: big windows onto a wet, dark street
	part(shell, "FrontLow", 0, 1, Z + 0.5, X * 2 + 2, 2, 1, { 86, 52, 58 }, "Brick", { solid = true })
	part(shell, "FrontTop", 0, 12.5, Z + 0.5, X * 2 + 2, 3, 1, { 40, 34, 50 }, "Metal", { solid = true })
	for i = -4, 4 do part(shell, "Mullion", i * 9.8, 6.5, Z + 0.5, 0.6, 9, 0.8, { 34, 30, 38 }, "Metal", { solid = true }) end
	part(shell, "Glass", 0, 6.5, Z + 0.5, X * 2, 9, 0.15, { 110, 130, 170 }, "Glass", { Transparency = 0.72, solid = true })
	part(decor, "Street", 0, -0.6, Z + 16, X * 2 + 30, 1, 30, { 24, 24, 30 }, "Asphalt")
	part(decor, "Puddle", 12, -0.08, Z + 9, 14, 0.05, 6, { 40, 50, 70 }, "Glass", { Reflectance = 0.3 })
	part(decor, "BuildingAcross", 0, 12, Z + 31, X * 2 + 40, 26, 2, { 20, 18, 26 }, "Brick")
	for i = 1, 9 do
		if i % 4 ~= 1 then part(decor, "FarWindow", -44 + i * 9, 9 + (i % 3) * 4, Z + 29.9, 3, 3.4, 0.2, if i == 6 then { 190, 150, 70 } else { 34, 38, 54 }, if i == 6 then "Neon" else "Glass") end
	end
	kit.column(decor, "LampPost", -20, 7, Z + 10, 15, 0.5, { 30, 30, 34 }, "Metal")
	local lamp = part(decor, "StreetLamp", -20, 14.4, Z + 8.6, 1.2, 0.4, 3, { 255, 190, 110 }, "Neon")
	light(lamp, "SpotLight", 40, 3, { 255, 180, 100 }, { Face = Enum.NormalId.Bottom, Angle = 120 })
	local rain = part(decor, "Rain", 0, 20, Z + 12, X * 2, 1, 18, { 0, 0, 0 }, "SmoothPlastic", { Transparency = 1 })
	kit.make("ParticleEmitter", rain, {
		Rate = 260, Speed = roblox.NumberRange.new(55, 65), Lifetime = roblox.NumberRange.new(0.4, 0.45), EmissionDirection = Enum.NormalId.Bottom,
		Size = roblox.NumberSequence.new(0.12), Transparency = roblox.NumberSequence.new(0.55), Color = roblox.ColorSequence.new(roblox.Color3.fromRGB(170, 190, 230)),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = roblox.NumberSequence.new(3), LightInfluence = 0.3, SpreadAngle = roblox.Vector2.new(0, 0),
	})
	rain:SetAttribute("Rain", true)
	-- neon OPEN sign, seen from inside
	local sign = part(decor, "OpenSign", 24.5, 7, Z - 0.1, 6, 2.6, 0.12, { 14, 12, 18 }, "SmoothPlastic", { Transparency = 0.3 })
	kit.label(kit.gui(sign, "Front", true), "OPEN 24 HRS", { 255, 70, 90 }, "Neon", 0.06, 0.2, 0.88, 0.6)
	sign:SetAttribute("Flicker", true)
	light(sign, "PointLight", 12, 1.4, { 255, 60, 90 })
	local big = part(decor, "StoreSign", 0, 11.7, Z - 0.4, 26, 3, 0.3, { 20, 14, 30 }, "SmoothPlastic")
	kit.label(kit.gui(big, "Front", true), "MIDNIGHT VIDEO", { 255, 90, 180 }, "Neon", 0.03, 0.1, 0.94, 0.8)
	light(big, "PointLight", 18, 1.2, { 255, 80, 170 })
	-- the door
	for _, x in { -13.8, -9.2 } do part(decor, "DoorFrame", x, 4.5, Z + 0.1, 0.35, 9, 0.5, { 150, 150, 160 }, "Metal") end
	part(decor, "DoorBar", -11.5, 4, Z - 0.1, 4, 0.25, 0.25, { 170, 170, 180 }, "Metal")
	kit.label(kit.gui(part(decor, "DoorNote", -11.5, 6, Z, 1.8, 1.3, 0.06, { 235, 230, 210 }, "SmoothPlastic"), "Front"), "LOCKED\nTIL DAWN", { 30, 20, 20 }, "Marker")
	part(decor, "Mat", -11.5, 0.05, 27.5, 6, 0.12, 3.4, { 30, 28, 32 }, "Fabric")

	-- ceiling: a tile grid with missing tiles and hanging wires
	part(shell, "Roof", 0, H + 1.5, 0, X * 2 + 2, 1, Z * 2 + 2, { 14, 12, 18 }, "Concrete", { solid = true })
	local missing = { ["-2,1"] = true, ["3,-2"] = true, ["-4,-3"] = true, ["1,2"] = true, ["4,1"] = true }
	local tubes = { ["-3,-2"] = 1, ["0,-2"] = 1, ["3,-2"] = 0, ["-3,0"] = 2, ["0,0"] = 1, ["3,0"] = 1, ["-3,2"] = 1, ["0,2"] = 2, ["3,2"] = 1 }
	for i = -4, 4 do for j = -3, 3 do
		local x, z, k = i * 8.9, j * 8.57, i .. "," .. j
		local tube = tubes[k]
		if missing[k] and not tube then
			for n = 1, 3 do part(decor, "Wire", x + rand(-2, 2), H - 0.6, z + rand(-2, 2), 0.08, rand(2, 4), 0.08, pick({ { 20, 20, 20 }, { 120, 30, 30 }, { 30, 50, 90 } }), "SmoothPlastic", { rot = { rand(-14, 14), 0, rand(-14, 14) } }) end
			part(decor, "FallenTile", x + 1, 0.12, z + 1.2, 3, 0.2, 3.4, { 130, 126, 132 }, "Plaster", { rot = { 0, rand(0, 80), 3 } })
		else
			local stain = rand()
			part(decor, "CeilingTile", x, H + 0.1, z, 8.7, 0.2, 8.35, if stain < 0.2 then { 92, 78, 66 } else { 104, 98, 116 }, "Plaster", { CastShadow = false, solid = true })
		end
		if tube then
			local fixture = part(decor, "Fixture", x, H - 0.1, z, 7, 0.3, 1.7, { 70, 70, 78 }, "Metal")
			for _, dz in { -0.4, 0.4 } do
				local t = part(decor, "Tube", x, H - 0.32, z + dz, 6.4, 0.22, 0.22, if tube == 0 then { 60, 60, 66 } else { 190, 200, 235 }, if tube == 0 then "Glass" else "Neon")
				if tube > 0 and dz < 0 then
					light(t, "SpotLight", 26, 1.5, { 180, 190, 240 }, { Face = Enum.NormalId.Bottom, Angle = 130, Shadows = true })
					light(t, "PointLight", 14, 0.35, { 180, 190, 240 })
				end
				if tube == 2 then t:SetAttribute("Flicker", true) end
			end
		end
	end end
	for i = -5, 4 do part(decor, "Grid", i * 8.9 + 4.45, H, 0, 0.22, 0.2, Z * 2, { 60, 56, 68 }, "Metal", { CastShadow = false }) end
	for j = -4, 3 do part(decor, "Grid", 0, H, j * 8.57 + 4.28, X * 2, 0.2, 0.22, { 60, 56, 68 }, "Metal", { CastShadow = false }) end

	-- shelves full of tapes
	for i, s in data.Stations do
		local c = data.Genres[i].color
		local m = kit.make("Model", f.Stations, { Name = s.name })
		part(m, "Back", s.x, 4, s.z, s.w - 0.4, 7.8, 0.25, { 58, 40, 36 }, "Wood", { solid = true })
		for _, dx in { -s.w / 2 + 0.15, 0, s.w / 2 - 0.15 } do part(m, "Side", s.x + dx, 4, s.z, 0.3, 8, s.d, { 70, 48, 40 }, "Wood", { solid = true }) end
		part(m, "Top", s.x, 7.95, s.z, s.w + 0.2, 0.25, s.d + 0.2, { 70, 48, 40 }, "Wood", { solid = true })
		part(m, "Kick", s.x, 0.3, s.z, s.w, 0.6, s.d - 0.2, { 34, 26, 28 }, "Wood")
		for row = 0, 3 do
			local y = 0.65 + row * 1.82
			part(m, "Board", s.x, y, s.z, s.w - 0.2, 0.14, s.d, { 84, 58, 46 }, "Wood")
			for _, side in { -1, 1 } do
				part(m, "Edge", s.x, y, s.z + side * s.d / 2, s.w - 0.2, 0.2, 0.06, c, "SmoothPlastic")
				local x = s.x - s.w / 2 + 0.55
				while x < s.x + s.w / 2 - 0.5 do
					local w = if rand() < 0.25 then 1.05 else rand(0.32, 0.42) -- face-out or spine-out
					if math.abs(x + w / 2 - s.x) > w / 2 + 0.2 and rand() > 0.09 then
						local h = rand(1.25, 1.42)
						local shade = rand(0.35, 1)
						local color = if rand() < 0.6 then { c[1] * shade, c[2] * shade, c[3] * shade } else pick({ { 28, 28, 34 }, { 190, 184, 170 }, { 60, 40, 90 }, { 34, 70, 80 }, { 110, 40, 36 } })
						local lean = if rand() < 0.08 then rand(-9, 9) else 0
						part(m, "Tape", x + w / 2, y + 0.07 + h / 2, s.z + side * (s.d / 2 - 0.55), w - 0.03, h, 0.8, { math.floor(color[1]), math.floor(color[2]), math.floor(color[3]) }, "SmoothPlastic", { rot = { 0, 0, lean }, CastShadow = false })
						if w > 1 then
							part(m, "Label", x + w / 2, y + 0.35 + h / 2, s.z + side * (s.d / 2 - 0.14), w * 0.6, 0.35, 0.03, { 225, 220, 200 }, "SmoothPlastic", { CastShadow = false })
						end
					end
					x += w
				end
			end
		end
		-- hanging sign on chains
		for _, dx in { -5, 5 } do part(decor, "Chain", s.x + dx, 12.6, s.z, 0.08, 3, 0.08, { 120, 120, 130 }, "Metal") end
		local signPart = part(decor, "Sign", s.x, 10.2, s.z, 12, 1.9, 0.35, { 16, 13, 22 }, "SmoothPlastic")
		part(decor, "SignRim", s.x, 9.2, s.z, 12.2, 0.12, 0.45, c, "Neon")
		part(decor, "SignRim", s.x, 11.2, s.z, 12.2, 0.12, 0.45, c, "Neon")
		for _, face in { "Front", "Back" } do kit.label(kit.gui(signPart, face, true), s.name, c, "Neon", 0.04, 0.12, 0.92, 0.76) end
		light(signPart, "PointLight", 17, 1.1, c)
		for _, dx in { -7, 0, 7 } do kit.station(f, s.name, s.x + dx, 4, s.z, data.words.put) end
	end
	-- a few tapes dropped on the floor
	for _ = 1, 14 do part(decor, "DroppedTape", rand(-30, 30), 0.15, pick({ -7, 7, -21, 21 }) + rand(-3, 3), 0.8, 0.25, 1.4, pick({ { 24, 24, 28 }, { 150, 40, 50 }, { 60, 60, 130 } }), "SmoothPlastic", { rot = { 0, rand(0, 180), 0 } }) end

	-- cardboard standees
	for i, b in { data.Blockers[1], data.Blockers[2] } do
		local board = part(decor, "StandeeBoard", b.x, 4.1, b.z, b.w, 7.6, 0.3, { 20, 16, 26 }, "SmoothPlastic")
		for _, face in { "Front", "Back" } do
			local g = kit.gui(board, face, false)
			g.LightInfluence = 0.5
			kit.posterArt(g, if i == 1 then 6 else (if face == "Front" then 1 else 4))
		end
		part(decor, "StandeeFoot", b.x, 0.2, b.z, b.w, 0.4, b.d, { 40, 34, 46 }, "Cardboard")
	end

	-- snack fridge
	do
		local x, z = -38, 0
		part(decor, "Fridge", x - 0.3, 4, z, 2.4, 8, 5, { 150, 30, 40 }, "Metal")
		part(decor, "FridgeInside", x + 0.75, 3.9, z, 0.5, 5.6, 4.2, { 230, 240, 255 }, "SmoothPlastic")
		for r = 0, 3 do
			part(decor, "FridgeShelf", x + 1.1, 1.5 + r * 1.35, z, 0.8, 0.08, 4.2, { 180, 185, 195 }, "Metal")
			for n = 0, 6 do kit.column(decor, "Bottle", x + 1.2, 2 + r * 1.35, z - 1.75 + n * 0.58, 0.9, 0.36, pick({ { 230, 60, 60 }, { 60, 170, 80 }, { 250, 170, 40 }, { 70, 110, 220 } }), "Glass") end
		end
		part(decor, "FridgeGlass", x + 1.55, 3.9, z, 0.08, 5.6, 4.4, { 190, 210, 230 }, "Glass", { Transparency = 0.8 })
		local top = part(decor, "FridgeSign", x + 0.9, 7.3, z, 0.3, 1, 4.6, { 255, 235, 200 }, "SmoothPlastic")
		kit.label(kit.gui(top, "Right", true), "ICE COLD", { 255, 60, 70 }, "Marker", 0.05, 0.05, 0.9, 0.9, { 250, 240, 220 })
		light(top, "PointLight", 15, 1.5, { 200, 220, 255 })
	end
	-- arcade machine
	do
		local x, z = 38, 0
		part(decor, "Cabinet", x + 0.2, 4, z, 2.4, 8, 3.6, { 30, 24, 60 }, "SmoothPlastic")
		part(decor, "CabinetSide", x - 0.6, 4, z - 1.9, 3, 8, 0.2, { 240, 60, 150 }, "SmoothPlastic")
		part(decor, "CabinetSide", x - 0.6, 4, z + 1.9, 3, 8, 0.2, { 240, 60, 150 }, "SmoothPlastic")
		part(decor, "Controls", x - 1.3, 3.2, z, 1.4, 0.3, 3.6, { 20, 18, 30 }, "SmoothPlastic", { rot = { 0, 0, 10 } })
		kit.column(decor, "Stick", x - 1.4, 3.7, z - 0.9, 0.7, 0.12, { 180, 180, 190 }, "Metal")
		part(decor, "StickBall", x - 1.4, 4.1, z - 0.9, 0.35, 0.35, 0.35, { 230, 40, 40 }, "SmoothPlastic", { shape = "Ball" })
		for n = 0, 2 do kit.column(decor, "Button", x - 1.4, 3.42, z + 0.2 + n * 0.5, 0.14, 0.3, pick({ { 250, 210, 60 }, { 60, 200, 250 }, { 90, 230, 110 } }), "Neon") end
		local s = part(decor, "ArcadeScreen", x - 1.05, 5, z, 0.12, 2.5, 3, { 20, 30, 60 }, "SmoothPlastic")
		local g = kit.gui(s, "Left", true)
		kit.frame(g, 0, 0, 1, 1, { 8, 10, 34 })
		kit.label(g, "GAME OVER", { 255, 70, 90 }, "Pixel", 0.08, 0.2, 0.84, 0.25)
		kit.label(g, "INSERT YOURSELF", { 90, 230, 250 }, "Pixel", 0.12, 0.6, 0.76, 0.12)
		light(s, "PointLight", 13, 1.6, { 90, 120, 255 })
		local top = part(decor, "Marquee", x - 1, 7.2, z, 0.5, 1.2, 3.6, { 255, 200, 80 }, "SmoothPlastic")
		kit.label(kit.gui(top, "Left", true), "RE-RUN", { 40, 10, 60 }, "Pixel", 0.06, 0.15, 0.88, 0.7, { 255, 200, 80 })
	end

	-- counter
	part(decor, "CounterBase", 0, 1.6, 25, 15.6, 3.2, 2.6, { 84, 46, 96 }, "WoodPlanks")
	part(decor, "CounterTop", 0, 3.4, 25, 16.4, 0.25, 3.3, { 40, 32, 44 }, "Marble")
	part(decor, "CounterNeon", 0, 0.7, 23.6, 15.6, 0.12, 0.12, { 255, 60, 160 }, "Neon")
	part(decor, "Register", 5, 4, 25, 2, 1, 1.6, { 60, 60, 66 }, "Metal")
	part(decor, "RegisterTop", 5, 4.8, 25.4, 1.6, 0.7, 0.2, { 40, 120, 80 }, "SmoothPlastic", { rot = { -20, 0, 0 } })
	kit.column(decor, "Bell", 1.8, 3.65, 24.4, 0.25, 0.6, { 220, 190, 90 }, "Metal")
	for n = 0, 4 do part(decor, "StackedTape", -1 + rand(-0.15, 0.15), 3.65 + n * 0.28, 25, 1.4, 0.26, 0.85, pick({ { 24, 24, 28 }, { 200, 60, 70 }, { 60, 90, 190 } }), "SmoothPlastic", { rot = { 0, rand(-20, 20), 0 } }) end
	kit.tv(decor, -5.2, 4.75, 25.2, 0, 1, "BE KIND")
	-- TVs bracketed high in the corners
	for _, t in { { -37, -27, 225 }, { 37, -27, 135 } } do
		kit.tv(decor, t[1], 9, t[2], t[3], 1.4)
		part(decor, "Bracket", t[1], 10.9, t[2], 0.3, 2.2, 0.3, { 60, 60, 66 }, "Metal")
	end
	-- posters
	local n = 1
	for _, x in { -29, -17, 17, 29 } do kit.poster(decor, x, 7, -Z + 0.3, "Back", n) n += 1 end
	for _, z in { -17, -9, 9, 17 } do kit.poster(decor, -X + 0.3, 7, z, "Right", n) n += 1 kit.poster(decor, X - 0.3, 7, z, "Left", n) n += 1 end
	-- return carts
	for i in data.Carts do
		kit.cart(f, data, i, function(cart, goods, x, z)
			for _, dx in { -1.3, 1.3 } do for _, dz in { -0.9, 0.9 } do
				part(cart, "Post", x + dx, 1.6, z + dz, 0.12, 2.6, 0.12, { 160, 160, 172 }, "Metal")
				part(cart, "Wheel", x + dx, 0.2, z + dz, 0.2, 0.4, 0.4, { 20, 20, 22 }, "Rubber", { shape = "Cylinder" })
			end end
			for _, y in { 0.6, 1.7 } do part(cart, "Tray", x, y, z, 2.8, 0.12, 2, { 190, 50, 60 }, "Metal") part(cart, "Lip", x, y + 0.25, z - 1, 2.8, 0.4, 0.08, { 190, 50, 60 }, "Metal") part(cart, "Lip", x, y + 0.25, z + 1, 2.8, 0.4, 0.08, { 190, 50, 60 }, "Metal") end
			for k = 0, 3 do part(cart, "OldTape", x - 0.9 + k * 0.5, 1.2, z, 0.35, 1, 0.8, { 40, 40, 48 }, "SmoothPlastic") end
			for k = 0, 3 do part(goods, "Item", x - 0.95 + k * 0.62, 2.45, z, 0.45, 1.3, 0.85, { 255, 236, 170 }, "Neon", { Transparency = 1, rot = { 0, 0, k * 3 - 4 } }) end
		end, "▼ RETURNS")
	end
	return f
end
