local fs=require("@lune/fs") local roblox=require("@lune/roblox") local luau=require("@lune/luau")
local g=roblox.deserializePlace(fs.readFile("builds/Dont Meet Yourself v2.rbxl"))
for _,s in g:GetChildren() do print(s.ClassName,#s:GetDescendants()) end
for _,d in g:GetDescendants() do if d.ClassName:find("Script$") and d.ClassName~="StarterPlayerScripts" then luau.compile(d.Source) print("compiles",d:GetFullName(),#d.Source) end end
print(g:GetService("StarterPlayer").CharacterJumpHeight, g:GetService("Lighting").FogEnd, g:GetService("Workspace").StreamingEnabled)
