--!strict
-- Connects the rules in NightSim to real players and the store.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MapData = require(Shared:WaitForChild("MapData"))
local NightSim = require(Shared:WaitForChild("NightSim"))

local remote = ReplicatedStorage:WaitForChild("Night") :: RemoteEvent
local places = workspace:WaitForChild("Places")
local blockers = {}
for _, place in MapData.Places do
	table.insert(blockers, places:WaitForChild(place.key):WaitForChild("Blockers"))
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = blockers

local night: any
local frozen: { [number]: boolean } = {}
local placedAt: { [number]: number } = {}
local stateChanged = true

local function rootOf(id: number): BasePart?
	local player = Players:GetPlayerByUserId(id)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- A frozen player can't move, and friends see a "Rescue" prompt on them.
local function applyFrozen(id: number, caught: boolean)
	local root = rootOf(id)
	if not root then
		return
	end
	root.Anchored = frozen[id] == true
	local old = root:FindFirstChild("RescuePrompt")
	if old then
		old:Destroy()
	end
	if caught then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RescuePrompt"
		prompt.ActionText = "Rescue"
		prompt.ObjectText = "Trapped in static"
		prompt.HoldDuration = Config.RescueHoldSeconds
		prompt.MaxActivationDistance = Config.RescueRange - 3
		prompt.RequiresLineOfSight = false
		prompt.Parent = root
	end
end

local function isCaught(id: number): boolean
	local member = night and night:find(id)
	return member ~= nil and member.caught and night.phase == "Tape"
end

local function standAt(id: number, spawnIndex: number)
	local root = rootOf(id)
	if root and root.Parent then
		local s = night.map.Spawns[spawnIndex]
		local from = Vector3.new(s.x, 3.5, s.z);
		(root.Parent :: Model):PivotTo(CFrame.lookAt(from, Vector3.new(night.map.ox + 0.5, 3.5, s.z)))
	end
end

local function goHome(id: number)
	local root = rootOf(id)
	if root and root.Parent then
		local room = MapData.BreakRoom
		local x = room.x + math.random(-8, 8);
		(root.Parent :: Model):PivotTo(CFrame.new(x, 3.5, room.z + 5))
	end
end

-- Everyone standing on a mat in the break room votes for that place.
local votes: { number } = {}
local nextPlace = 1
local function countVotes(last: number)
	local counts = {}
	for i in MapData.Places do
		counts[i] = 0
	end
	for _, player in Players:GetPlayers() do
		local root = rootOf(player.UserId)
		if root then
			for i, mat in MapData.Mats do
				if math.max(math.abs(root.Position.X - mat.x), math.abs(root.Position.Z - mat.z)) <= MapData.MatHalf then
					counts[i] += 1
				end
			end
		end
	end
	-- With no winner, go somewhere other than last time.
	local best, tied = last % #MapData.Places + 1, false
	local most = 0
	for i, count in counts do
		if count > most then
			best, most, tied = i, count, false
		elseif count == most and count > 0 then
			tied = true
		end
	end
	if tied then
		best = last % #MapData.Places + 1
	end
	if best ~= nextPlace or table.concat(counts, ",") ~= table.concat(votes, ",") then
		stateChanged = true
	end
	votes, nextPlace = counts, best
end

local world = {
	choosePlace = function(last: number): number
		countVotes(last)
		return nextPlace
	end,
	getPose = function(id: number)
		local root = rootOf(id)
		if not root then
			return nil
		end
		local p, look = root.Position, root.CFrame.LookVector
		return { x = p.X, y = p.Y, z = p.Z, yaw = math.atan2(-look.X, -look.Z) }
	end,
	canSeeBetween = function(ax: number, az: number, bx: number, bz: number): boolean
		local from = Vector3.new(ax, 4.5, az)
		return workspace:Raycast(from, Vector3.new(bx, 4.5, bz) - from, rayParams) == nil
	end,
	place = function(id: number, spawnIndex: number)
		placedAt[id] = spawnIndex
		standAt(id, spawnIndex)
	end,
	setFrozen = function(id: number, value: boolean)
		frozen[id] = value
		applyFrozen(id, value and isCaught(id))
	end,
	sendHome = function(id: number)
		placedAt[id] = nil
		goHome(id)
	end,
	emit = function(event: string, data: any)
		stateChanged = true
		remote:FireAllClients(event, data)
	end,
}

local random = Random.new()
night = NightSim.new(Config, MapData.Places, world, function()
	return random:NextNumber()
end)

local function snapshot(): any
	local members = {}
	for _, m in night.members do
		table.insert(members, { id = m.id, name = m.name, caught = m.caught, carrying = m.carrying })
	end
	local glitching = {}
	for key in night.glitches do
		table.insert(glitching, key)
	end
	local carts = {}
	for i in night.map.Carts do
		carts[i] = night.carts[i] == true
	end
	return {
		phase = night.phase,
		place = night.placeIndex,
		nextPlace = nextPlace,
		votes = votes,
		card = if night.card then night.card.id else nil,
		offered = night.offered,
		glitching = glitching,
		cardVotes = night:voteCounts(),
		pay = night.pay,
		tape = night.tape,
		startedAt = workspace:GetServerTimeNow() - night.clock,
		seconds = night:phaseSeconds(),
		shelved = night.shelved,
		quota = night.quota,
		sight = night:sightRange(),
		members = members,
		carts = carts,
	}
end

for placeIndex, data in MapData.Places do
	local place = places:WaitForChild(data.key)
	for _, cart in place:WaitForChild("Carts"):GetChildren() do
		local prompt = cart:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.Triggered:Connect(function(player)
				if night.placeIndex == placeIndex then
					night:grab(player.UserId, cart:GetAttribute("Index") :: number)
				end
			end)
		end
	end
	for _, spot in place:WaitForChild("Prompts"):GetChildren() do
		local prompt = spot:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.Triggered:Connect(function(player)
				if night.placeIndex == placeIndex then
					night:shelve(player.UserId, spot:GetAttribute("Genre") :: string)
				end
			end)
		end
	end
end

game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, player)
	if prompt.Name == "RescuePrompt" and prompt.Parent then
		local target = Players:GetPlayerFromCharacter(prompt.Parent.Parent)
		if target then
			night:rescue(player.UserId, target.UserId)
		end
	end
end)

local function onCharacter(player: Player, character: Model)
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.2) -- let Roblox finish its own spawning first
	if player.Character ~= character then
		return
	end
	local spawnIndex = placedAt[player.UserId]
	if spawnIndex and night:find(player.UserId) then
		standAt(player.UserId, spawnIndex)
	end
	applyFrozen(player.UserId, isCaught(player.UserId))
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	night:addPlayer(player.UserId, player.DisplayName)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	night:removePlayer(player.UserId)
	frozen[player.UserId] = nil
	placedAt[player.UserId] = nil
end)

-- A player who has just loaded in asks for everything so far.
local greeted: { [Player]: boolean } = {}
Players.PlayerRemoving:Connect(function(player)
	greeted[player] = nil
end)
remote.OnServerEvent:Connect(function(player, message, choice)
	if message == "Card" and typeof(choice) == "number" then
		night:vote(player.UserId, choice)
	elseif message == "Ready" and not greeted[player] then
		greeted[player] = true
		remote:FireClient(player, "Copies", night.copies)
		remote:FireClient(player, "State", snapshot())
	end
end)

-- The HEAVY HANDS card slows you while you carry something.
local function setWalkSpeeds()
	for _, m in night.members do
		local player = Players:GetPlayerByUserId(m.id)
		local humanoid = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local slow = night.card and night.card.slowCarry
			humanoid.WalkSpeed = if slow and m.carrying then slow else 16
		end
	end
end

-- Tells everyone where a copy is while it's off its route.
local function sendGlitches()
	for key, g in night.glitches do
		if g.mode ~= "Route" and night.phase == "Tape" then
			remote:FireAllClients("GlitchAt", { key = key, x = g.x, y = g.y, z = g.z, yaw = g.yaw, t = night.clock })
		end
	end
end

local sinceMeters, sinceState = 0, 0
RunService.Heartbeat:Connect(function(dt)
	night:step(math.min(dt, 0.25))
	sinceState += dt
	if stateChanged or sinceState > 2 then
		stateChanged = false
		sinceState = 0
		setWalkSpeeds()
		remote:FireAllClients("State", snapshot())
	end
	sinceMeters += dt
	if sinceMeters >= 0.1 then
		sinceMeters = 0
		sendGlitches()
		if night.phase == "Lobby" then
			countVotes(night.lastPlace)
		end
		for _, m in night.members do
			local player = Players:GetPlayerByUserId(m.id)
			if player then
				player:SetAttribute("Exposure", math.floor(m.exposure * 20) / 20)
				player:SetAttribute("Still", math.floor(m.stillTime))
			end
		end
	end
end)
