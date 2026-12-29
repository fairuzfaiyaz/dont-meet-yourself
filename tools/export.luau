-- Dumps the built place as JSON for the picture preview.
local fs, serde, roblox, process = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox"), require("@lune/process")
local g = roblox.deserializePlace(fs.readFile("builds/Dont Meet Yourself " .. (process.args[1] or "v3") .. ".rbxl"))
local out = { parts = {}, lights = {}, texts = {} }
local function rgb(c) return { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) } end
for _, d in g:GetService("Workspace"):GetDescendants() do
	if d:IsA("BasePart") then
		local cf = { d.CFrame:GetComponents() }
		if d.Transparency < 1 then table.insert(out.parts, { n = d.Name, s = { d.Size.X, d.Size.Y, d.Size.Z }, cf = cf, c = rgb(d.Color), m = d.Material.Name, t = d.Transparency, k = if d:IsA("WedgePart") then "Wedge" elseif d:IsA("Part") then d.Shape.Name else "Block", sh = d.CastShadow }) end
		for _, l in d:GetChildren() do
			if l:IsA("Light") and l.Enabled then
				table.insert(out.lights, { k = l.ClassName, p = { cf[1], cf[2], cf[3] }, cf = cf, r = l.Range, b = l.Brightness, c = rgb(l.Color), a = if l:IsA("SpotLight") then l.Angle else 0, f = if l:IsA("SpotLight") then l.Face.Name else "", sh = l.Shadows })
			elseif l:IsA("SurfaceGui") then
				local items = {}
				for _, q in l:GetChildren() do
					if q:IsA("GuiObject") then
						local r = q:FindFirstChildOfClass("UICorner")
						table.insert(items, { x = q.Position.X.Scale, y = q.Position.Y.Scale, w = q.Size.X.Scale, h = q.Size.Y.Scale, bg = rgb(q.BackgroundColor3), bt = q.BackgroundTransparency, round = if r then r.CornerRadius.Scale else 0, text = if q:IsA("TextLabel") then q.Text else nil, tc = if q:IsA("TextLabel") then rgb(q.TextColor3) else nil, font = if q:IsA("TextLabel") then q.FontFace.Family else nil })
					end
				end
				table.insert(out.texts, { cf = cf, s = { d.Size.X, d.Size.Y, d.Size.Z }, face = l.Face.Name, glow = l.LightInfluence < 0.5, items = items, bg = rgb(d.Color) })
			end
		end
	end
end
fs.writeFile("preview/scene.json", serde.encode("json", out))
print(#out.parts, #out.lights, #out.texts)
