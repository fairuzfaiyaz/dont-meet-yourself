-- Builds the place file: both places, the break room, lighting and scripts.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local load = require("./load")
local kit = require("./kit")
local Map = load("MapData")
local Enum, Color3 = roblox.Enum, roblox.Color3
local make = kit.make
local VERSION = process.args[1] or "v3"

local game = roblox.Instance.new("DataModel")
local workspace = game:GetService("Workspace")
workspace.StreamingEnabled = false
local places = make("Folder", workspace, { Name = "Places" })
require("./store")(places, Map.Places[1])
require("./hotel")(places, Map.Places[2], Map.HotelDoors)
require("./breakroom")(workspace, Map)

local lighting = game:GetService("Lighting")
for k, v in {
	LightingStyle = Enum.LightingStyle.Realistic, Technology = Enum.Technology.Future, PrioritizeLightingQuality = true, ShadowSoftness = 0.4,
	Ambient = Color3.fromRGB(46, 42, 60), OutdoorAmbient = Color3.fromRGB(16, 16, 26), Brightness = 0.4, ClockTime = 0, GlobalShadows = true,
	EnvironmentDiffuseScale = 0.15, EnvironmentSpecularScale = 0.5, FogEnd = 1000,
} do lighting[k] = v end
make("BloomEffect", lighting, { Name = "Bloom", Intensity = 0.55, Size = 26, Threshold = 1.2 })
make("Atmosphere", lighting, { Name = "Haze", Density = 0.32, Offset = 0, Color = Color3.fromRGB(60, 54, 84), Decay = Color3.fromRGB(20, 18, 34), Glare = 0, Haze = 1.4 })

local starter = game:GetService("StarterPlayer")
starter.CharacterUseJumpPower = false
starter.CharacterJumpHeight = 0
starter.CharacterWalkSpeed = 16
starter.CameraMaxZoomDistance = 9
starter.CameraMinZoomDistance = 0.5

local function source(name) return (fs.readFile("src/" .. name .. ".luau")) end
local storage = game:GetService("ReplicatedStorage")
make("RemoteEvent", storage, { Name = "Night" })
local shared = make("Folder", storage, { Name = "Shared" })
for _, name in { "Config", "Cards", "Nav", "MapData", "Recording", "NightSim", "Rigs", "Screen", "Mood" } do
	make("ModuleScript", shared, { Name = name, Source = source(name) })
end
make("Script", game:GetService("ServerScriptService"), { Name = "Server", Source = source("Server.server") })
make("LocalScript", make("StarterPlayerScripts", starter, { Name = "StarterPlayerScripts" }), { Name = "Client", Source = source("Client.client") })
fs.writeFile("builds/Dont Meet Yourself " .. VERSION .. ".rbxl", roblox.serializePlace(game))
print("parts", #workspace:GetDescendants())
