local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local cache = {}
local function load(name)
	if cache[name] then return cache[name] end
	local src = fs.readFile("src/" .. name .. ".luau"):gsub("require%(script%.Parent%.(%w+)%)", 'LOAD("%1")')
	local fn = luau.load(src, { debugName = name, environment = { LOAD = load, Color3 = roblox.Color3, Vector3 = roblox.Vector3 }, injectGlobals = true })
	cache[name] = fn()
	return cache[name]
end
return load
