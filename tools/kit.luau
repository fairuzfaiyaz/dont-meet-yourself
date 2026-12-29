-- Small helpers for building rooms out of parts.
local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, UDim2, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.UDim2, roblox.Enum
local kit = {}

local seed = 7
function kit.rand(a, b)
	seed = (seed * 1103515245 + 12345) % 2147483648
	local r = seed / 2147483648
	return if a then a + (b - a) * r else r
end
function kit.pick(list) return list[1 + math.floor(kit.rand() * #list)] end
function kit.rgb(c, shade) shade = shade or 1 return Color3.fromRGB(math.min(255, math.floor(c[1] * shade)), math.min(255, math.floor(c[2] * shade)), math.min(255, math.floor(c[3] * shade))) end

function kit.make(class, parent, props)
	local i = Instance.new(class)
	for k, v in props or {} do i[k] = v end
	i.Parent = parent
	return i
end
-- props: rot = {x,y,z} degrees, solid = collides, plus any Part property
function kit.part(parent, name, x, y, z, w, h, d, color, material, props)
	props = props or {}
	local cf = CFrame.new(x, y, z)
	if props.rot then cf = cf * CFrame.Angles(math.rad(props.rot[1]), math.rad(props.rot[2]), math.rad(props.rot[3])) end
	local solid = props.solid == true
	local class = if props.wedge then "WedgePart" else "Part"
	local p = kit.make(class, parent, {
		Name = name, Anchored = true, Size = Vector3.new(w, h, d), CFrame = cf, Color = kit.rgb(color),
		Material = Enum.Material[material or "SmoothPlastic"], TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
		CanCollide = solid, CanQuery = solid, CanTouch = false,
	})
	if class == "Part" and props.shape then p.Shape = Enum.PartType[props.shape] end
	for k, v in props do
		if k ~= "rot" and k ~= "solid" and k ~= "shape" and k ~= "wedge" then p[k] = v end
	end
	return p
end
-- upright cylinder
function kit.column(parent, name, x, y, z, height, diameter, color, material, props)
	props = props or {}
	props.shape = "Cylinder"
	props.rot = { 0, 0, 90 }
	return kit.part(parent, name, x, y, z, height, diameter, diameter, color, material, props)
end
function kit.light(p, class, range, brightness, color, props)
	local l = kit.make(class, p, { Range = range, Brightness = brightness, Color = kit.rgb(color), Shadows = false })
	for k, v in props or {} do l[k] = v end
	return l
end
local FONTS = { Code = "Inconsolata", Creepy = "Creepster", Type = "SpecialElite", Pixel = "PressStart2P", Marker = "PermanentMarker", Bold = "Oswald", Fancy = "GrenzeGotisch", Neon = "Michroma" }
function kit.font(name) return roblox.Font.new("rbxasset://fonts/families/" .. FONTS[name] .. ".json") end
function kit.gui(p, face, glow)
	return kit.make("SurfaceGui", p, { Face = Enum.NormalId[face], LightInfluence = if glow then 0 else 1, Brightness = if glow then 1.4 else 1, PixelsPerStud = 40, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, MaxDistance = 120 })
end
function kit.label(g, words, color, font, x, y, w, h, background)
	return kit.make("TextLabel", g, {
		Position = UDim2.new(x or 0, 0, y or 0, 0), Size = UDim2.new(w or 1, 0, h or 1, 0), BorderSizePixel = 0,
		BackgroundTransparency = if background then 0 else 1, BackgroundColor3 = kit.rgb(background or { 0, 0, 0 }),
		FontFace = kit.font(font or "Code"), TextScaled = true, TextWrapped = true, Text = words, TextColor3 = kit.rgb(color),
	})
end
function kit.frame(g, x, y, w, h, color, props)
	local f = kit.make("Frame", g, { Position = UDim2.new(x, 0, y, 0), Size = UDim2.new(w, 0, h, 0), BackgroundColor3 = kit.rgb(color), BorderSizePixel = 0 })
	for k, v in props or {} do if k ~= "round" then f[k] = v end end
	if props and props.round then kit.make("UICorner", f, { CornerRadius = roblox.UDim.new(props.round, 0) }) end
	return f
end

-- Original movie posters: simple shapes, no real films.
local POSTERS = {
	{ "DON'T LOOK\nBEHIND YOU", "Creepy", { 40, 6, 12 }, { 235, 40, 50 }, "eye" },
	{ "ATTACK OF THE\nGIANT TOASTER", "Marker", { 250, 190, 60 }, { 150, 30, 30 }, "sun" },
	{ "MOON BASE 9", "Neon", { 12, 16, 50 }, { 150, 200, 255 }, "moon" },
	{ "THE LAST\nELEVATOR", "Type", { 28, 34, 34 }, { 200, 220, 190 }, "door" },
	{ "KISS ME AT\nMIDNIGHT", "Fancy", { 90, 20, 70 }, { 255, 190, 220 }, "moon" },
	{ "IT WEARS\nYOUR FACE", "Creepy", { 12, 12, 16 }, { 220, 220, 230 }, "face" },
	{ "TURBO COP 4", "Bold", { 20, 60, 90 }, { 255, 140, 40 }, "sun" },
	{ "WHO LEFT THE\nDOOR OPEN?", "Type", { 50, 40, 26 }, { 250, 220, 160 }, "door" },
}
function kit.posterArt(g, index, plain)
	local p = POSTERS[(index - 1) % #POSTERS + 1]
	kit.frame(g, 0, 0, 1, 1, p[3])
	local c = p[4]
	if p[5] == "eye" then
		kit.frame(g, 0.15, 0.22, 0.7, 0.24, { 235, 225, 215 }, { round = 1 })
		kit.frame(g, 0.4, 0.24, 0.2, 0.2, c, { round = 1 })
		kit.frame(g, 0.46, 0.27, 0.08, 0.14, { 0, 0, 0 }, { round = 1 })
	elseif p[5] == "sun" then
		kit.frame(g, 0.2, 0.14, 0.6, 0.4, c, { round = 1 })
		for i = 0, 3 do kit.frame(g, 0.1, 0.36 + i * 0.05, 0.8, 0.018, p[3]) end
	elseif p[5] == "moon" then
		kit.frame(g, 0.3, 0.12, 0.44, 0.3, c, { round = 1 })
		kit.frame(g, 0.22, 0.09, 0.44, 0.3, p[3], { round = 1 })
		kit.frame(g, 0, 0.5, 1, 0.08, c, { BackgroundTransparency = 0.6 })
	elseif p[5] == "door" then
		kit.frame(g, 0.34, 0.12, 0.32, 0.44, { 5, 5, 5 })
		kit.frame(g, 0.6, 0.12, 0.06, 0.44, c)
		kit.frame(g, 0.42, 0.24, 0.03, 0.02, { 255, 50, 50 }, { round = 1 })
		kit.frame(g, 0.5, 0.24, 0.03, 0.02, { 255, 50, 50 }, { round = 1 })
	else
		kit.frame(g, 0.28, 0.1, 0.44, 0.46, c, { round = 0.5 })
		kit.frame(g, 0.37, 0.24, 0.1, 0.08, { 0, 0, 0 }, { round = 1 })
		kit.frame(g, 0.54, 0.24, 0.1, 0.08, { 0, 0, 0 }, { round = 1 })
		kit.frame(g, 0.4, 0.42, 0.21, 0.02, { 0, 0, 0 })
	end
	kit.label(g, p[1], c, p[2], 0.06, 0.62, 0.88, 0.24)
	if plain then return end
	kit.label(g, "COMING SOON", { 200, 200, 200 }, "Bold", 0.2, 0.9, 0.6, 0.05)
end
-- A framed picture on a wall. face = which way it looks.
function kit.poster(parent, x, y, z, face, index, w, h, frameColor, plain)
	w, h = w or 4, h or 6
	local along = face == "Front" or face == "Back"
	local s = if along then { w, h, 0.15 } else { 0.15, h, w }
	kit.part(parent, "PosterFrame", x, y, z, if along then w + 0.5 else 0.12, h + 0.5, if along then 0.12 else w + 0.5, frameColor or { 24, 22, 28 }, "Metal")
	local p = kit.part(parent, "Poster", x, y, z, s[1] + (if along then 0 else 0.1), h, s[3] + (if along then 0.1 else 0), { 20, 20, 20 }, "SmoothPlastic")
	local g = kit.gui(p, face, false)
	g.LightInfluence = 0.6
	kit.posterArt(g, index, plain)
	return p
end

function kit.prompt(parent, action, object, hold)
	return kit.make("ProximityPrompt", parent, { ActionText = action, ObjectText = object, HoldDuration = hold, MaxActivationDistance = 8, RequiresLineOfSight = false, Enabled = false })
end

-- Folders every place has, plus the invisible blocks that do the colliding.
function kit.place(workspace, data)
	local root = kit.make("Folder", workspace, { Name = data.key })
	local f = { root = root }
	for _, n in { "Shell", "Blockers", "Solid", "Decor", "Carts", "Stations", "Prompts" } do
		f[n] = kit.make("Folder", root, { Name = n })
	end
	local hx, hz, H = data.HalfX, data.HalfZ, data.Height
	for _, s in { { hx + 1, 0, 2, hz * 2 + 4 }, { -hx - 1, 0, 2, hz * 2 + 4 }, { 0, hz + 1, hx * 2 + 4, 2 }, { 0, -hz - 1, hx * 2 + 4, 2 } } do
		kit.part(f.Shell, "Edge", data.ox + s[1], H / 2, s[2], s[3], H, s[4], { 0, 0, 0 }, "SmoothPlastic", { Transparency = 1, solid = true })
	end
	for _, b in data.Blockers do
		kit.part(f.Blockers, b.name, b.x, b.h / 2, b.z, b.w, b.h, b.d, { 0, 0, 0 }, "SmoothPlastic", { Transparency = 1, solid = true })
	end
	for _, b in data.Low do
		kit.part(f.Solid, b.name, b.x, b.h / 2, b.z, b.w, b.h, b.d, { 0, 0, 0 }, "SmoothPlastic", { Transparency = 1, solid = true })
	end
	return f
end
-- The trolley, with its goods hidden until it's active.
function kit.cart(f, data, i, buildGoods, tagText)
	local c = data.Carts[i]
	local cart = kit.make("Model", f.Carts, { Name = "Cart" .. i })
	cart:SetAttribute("Index", i)
	local base = kit.part(cart, "Base", c.x, 1.25, c.z, 3, 2.5, 3, { 0, 0, 0 }, "SmoothPlastic", { Transparency = 1, solid = true })
	local goods = kit.make("Model", cart, { Name = "Goods" })
	buildGoods(cart, goods, c.x, c.z)
	kit.light(base, "PointLight", 15, 2, { 255, 225, 140 }, { Enabled = false })
	kit.prompt(base, data.words.grab, data.words.from, 0.25)
	local tag = kit.make("BillboardGui", base, { Size = UDim2.new(5, 0, 1.2, 0), StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0), AlwaysOnTop = true, MaxDistance = 200, Enabled = false })
	local l = kit.label(tag, tagText, { 255, 235, 160 }, "Code")
	l.TextStrokeTransparency = 0.4
end
function kit.station(f, name, x, y, z, action)
	local spot = kit.part(f.Prompts, "Spot", x, y, z, 1, 1, 1, { 0, 0, 0 }, "SmoothPlastic", { Transparency = 1 })
	spot:SetAttribute("Genre", name)
	kit.prompt(spot, action, name, 0.4)
end
-- An old TV. Its screen is filled with moving static by the client.
function kit.tv(parent, x, y, z, yaw, size, words)
	size = size or 1
	local m = kit.make("Model", parent, { Name = "TV" })
	local a = math.rad(yaw)
	local function at(ox, oy, oz) return x + (ox * math.cos(a) + oz * math.sin(a)) * size, y + oy * size, z + (-ox * math.sin(a) + oz * math.cos(a)) * size end
	local function add(name, ox, oy, oz, w, h, d, color, mat, props)
		props = props or {}
		props.rot = { 0, yaw, 0 }
		local X, Y, Z = at(ox, oy, oz)
		return kit.part(m, name, X, Y, Z, w * size, h * size, d * size, color, mat, props)
	end
	add("Case", 0, 0, 0.15, 3, 2.4, 1.7, { 40, 38, 42 }, "SmoothPlastic")
	add("Back", 0, 0, 1.2, 2.2, 1.8, 0.8, { 32, 30, 34 }, "SmoothPlastic")
	add("Panel", 1.2, 0, -0.72, 0.45, 2.1, 0.08, { 26, 25, 28 }, "Metal")
	for i = 0, 2 do add("Knob", 1.2, 0.6 - i * 0.45, -0.8, 0.22, 0.22, 0.12, { 150, 150, 155 }, "Metal") end
	local screen = add("Screen", -0.22, 0, -0.74, 2.3, 1.9, 0.1, { 70, 76, 92 }, "Neon")
	screen:SetAttribute("Static", true)
	local g = kit.gui(screen, "Front", true)
	g.Name = "Noise"
	if words then local l = kit.label(g, words, { 255, 60, 70 }, "Code", 0.05, 0.3, 0.9, 0.4) l.ZIndex = 5 end
	kit.light(screen, "SpotLight", 14, 1.6, { 150, 170, 220 }, { Face = Enum.NormalId.Front, Angle = 110 })
	return m
end
return kit
