--!strict
-- Atmosphere: haze, colour, flickering lights, TV static and background sound.
local screens = {} :: { { dots: { Frame }, part: BasePart } }
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local Mood = {}

type Look = { ambient: Color3, haze: Color3, density: number, rain: number, drone: number, tint: Color3 }
local LOOKS: { [string]: Look } = {
	BreakRoom = { ambient = Color3.fromRGB(74, 70, 72), haze = Color3.fromRGB(80, 76, 80), density = 0.12, rain = 0.15, drone = 0, tint = Color3.fromRGB(255, 250, 240) },
	Store = { ambient = Color3.fromRGB(46, 42, 62), haze = Color3.fromRGB(60, 52, 92), density = 0.3, rain = 0.45, drone = 0.5, tint = Color3.fromRGB(240, 236, 255) },
	Hotel = { ambient = Color3.fromRGB(44, 36, 34), haze = Color3.fromRGB(70, 50, 40), density = 0.36, rain = 0.12, drone = 0.75, tint = Color3.fromRGB(255, 240, 224) },
}

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "PlaceTint"
tint.Parent = Lighting

local function loop(id: string, speed: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.PlaybackSpeed = speed
	s.Parent = SoundService
	s:Play()
	return s
end

local rain = loop("rbxassetid://9178663282", 1)
-- A deep room tone, made by slowing the rain right down and keeping only the bass.
local drone = loop("rbxassetid://9178663282", 0.22)
local muffle = Instance.new("EqualizerSoundEffect")
muffle.LowGain, muffle.MidGain, muffle.HighGain = 8, -14, -60
muffle.Parent = drone
local echo = Instance.new("ReverbSoundEffect")
echo.DecayTime = 9
echo.WetLevel = 2
echo.DryLevel = -4
echo.Parent = drone

local shutter = Instance.new("Sound")
shutter.SoundId = "rbxassetid://5930776613"
shutter.Volume = 0.7
shutter.PlaybackSpeed = 0.7
shutter.Parent = SoundService

local whirr = Instance.new("Sound")
whirr.SoundId = "rbxassetid://9178663282"
whirr.Volume = 0.7
whirr.Looped = true
whirr.Parent = SoundService

local current = ""
function Mood.enter(name: string)
	if name == current then
		return
	end
	current = name
	local look = LOOKS[name] or LOOKS.Store
	Lighting.Ambient = look.ambient
	local haze = Lighting:FindFirstChild("Haze")
	if haze and haze:IsA("Atmosphere") then
		haze.Color = look.haze
		haze.Density = look.density
	end
	tint.TintColor = look.tint
	rain.Volume = look.rain
	drone.Volume = look.drone
end

-- The LIGHTS OUT card: every lamp in the place dies. Glowing signs stay lit.
local isDark = false
function Mood.dark(dark: boolean)
	if dark == isDark then
		return
	end
	isDark = dark
	local places = workspace:FindFirstChild("Places")
	if places then
		for _, place in places:GetChildren() do
			for _, d in place:GetDescendants() do
				if d:IsA("Light") and not d:FindFirstAncestor("Carts") then
					d.Enabled = not dark
				end
			end
		end
	end
	local look = LOOKS[current] or LOOKS.Store
	Lighting.Ambient = if dark then look.ambient:Lerp(Color3.new(0, 0, 0), 0.7) else look.ambient
end

-- A heavy shutter closes as the shift begins.
function Mood.gate()
	shutter:Play()
end

-- Tape whirr that speeds up while the night rewinds.
local whirrFrom, whirrFor = 0, 0
function Mood.rewind(seconds: number)
	whirrFrom, whirrFor = os.clock(), seconds
	whirr:Play()
end

-- Lights marked Flicker dip now and then. Kept slow so it never strobes.
type Flicker = { part: BasePart, color: Color3, lights: { { light: Light, full: number } }, nextDip: number, dipEnds: number, dim: boolean }
local flickers: { Flicker } = {}

local function addFlicker(part: BasePart)
	local lights = {}
	for _, child in part:GetChildren() do
		if child:IsA("Light") then
			table.insert(lights, { light = child, full = child.Brightness })
		end
	end
	table.insert(flickers, { part = part, color = part.Color, lights = lights, nextDip = os.clock() + math.random() * 5, dipEnds = 0, dim = false })
end

-- TV screens marked Static get a grid of grey squares.
local COLUMNS, ROWS = 9, 7
local function addScreen(part: BasePart)
	local gui = part:FindFirstChild("Noise")
	if not gui then
		return
	end
	local dots = {}
	for r = 0, ROWS - 1 do
		for c = 0, COLUMNS - 1 do
			local dot = Instance.new("Frame")
			dot.BorderSizePixel = 0
			dot.Size = UDim2.fromScale(1 / COLUMNS, 1 / ROWS)
			dot.Position = UDim2.fromScale(c / COLUMNS, r / ROWS)
			dot.Parent = gui
			table.insert(dots, dot)
		end
	end
	table.insert(screens, { dots = dots, part = part })
end

local function scan(d: Instance)
	if d:IsA("BasePart") then
		if d:GetAttribute("Flicker") then
			addFlicker(d)
		end
		if d:GetAttribute("Static") then
			addScreen(d)
		end
	end
end
for _, d in workspace:GetDescendants() do
	scan(d)
end

local lastNoise = 0
function Mood.tick()
	local now = os.clock()
	for _, f in flickers do
		if f.dim and now >= f.dipEnds then
			f.dim = false
			f.nextDip = now + 1.5 + math.random() * 6
			f.part.Color = f.color
			for _, l in f.lights do
				l.light.Brightness = l.full
			end
		elseif not f.dim and now >= f.nextDip then
			f.dim = true
			f.dipEnds = now + 0.25 + math.random() * 0.9
			f.part.Color = f.color:Lerp(Color3.new(0, 0, 0), 0.8)
			for _, l in f.lights do
				l.light.Brightness = l.full * 0.12
			end
		end
	end

	if now - lastNoise > 0.15 then
		lastNoise = now
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, s in screens do
			if (s.part.Position - eye).Magnitude < 60 then
				for _, dot in s.dots do
					local grey = math.random(40, 150)
					dot.BackgroundColor3 = Color3.fromRGB(grey, grey, grey + 15)
				end
			end
		end
	end

	if whirr.Playing then
		local t = (now - whirrFrom) / math.max(0.1, whirrFor)
		if t >= 1 then
			whirr:Stop()
		else
			whirr.PlaybackSpeed = 1.5 + t * 5
		end
	end
end

return Mood
