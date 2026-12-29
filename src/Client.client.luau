--!strict
-- What each player sees and hears.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local Config = require(Shared:WaitForChild("Config"))
local MapData = require(Shared:WaitForChild("MapData"))
local Recording = require(Shared:WaitForChild("Recording"))
local Mood = require(Shared:WaitForChild("Mood"))
local Rigs = require(Shared:WaitForChild("Rigs"))
local Screen = require(Shared:WaitForChild("Screen"))

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Night") :: RemoteEvent
local places = workspace:WaitForChild("Places")

type Member = { id: number, name: string, caught: boolean, carrying: string? }
type State = {
	phase: string,
	place: number,
	nextPlace: number,
	votes: { number },
	card: string?,
	offered: { string },
	cardVotes: { number },
	glitching: { number },
	pay: number,
	tape: number,
	startedAt: number,
	seconds: number,
	shelved: number,
	quota: number,
	sight: number,
	members: { Member },
	carts: { boolean },
}
type Copy = { key: number, ownerId: number, ownerName: string, tape: number, data: buffer, length: number }

local state: State? = nil
local copies: { [number]: { info: Copy, rig: any } } = {}

Screen.mount()

-- Colour shift used during the rewind and when you're caught.
local colors = Instance.new("ColorCorrectionEffect")
colors.Parent = Lighting

local function sound(id: string, volume: number, speed: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.Parent = workspace
	return s
end
local ping = sound("rbxasset://sounds/electronicpingshort.wav", 0.6, 1)
local low = sound("rbxasset://sounds/electronicpingshort.wav", 0.9, 0.35)
local beat = sound("rbxasset://sounds/bass.wav", 0.8, 0.8)

local function phaseClock(): number
	return if state then math.max(0, workspace:GetServerTimeNow() - state.startedAt) else 0
end

local function here(): any
	return MapData.Places[if state then state.place else 1]
end

local function me(): Member?
	if state then
		for _, m in state.members do
			if m.id == player.UserId then
				return m
			end
		end
	end
	return nil
end

-- Copies that have left their route: where they were at each moment.
type Spot = { t: number, x: number, y: number, z: number, yaw: number }
local glitchMode: { [number]: string } = {}
local glitchTrail: { [number]: { Spot } } = {}

local function clearCopies()
	for key, c in copies do
		Rigs.destroy(c.rig)
		copies[key] = nil
	end
end

local function addCopies(list: { Copy })
	for _, info in list do
		if not copies[info.key] then
			local color = Rigs.TapeColors[info.tape] or Rigs.TapeColors[1]
			local text = `{info.ownerName} · TAPE {info.tape}`
			copies[info.key] = { info = info, rig = Rigs.make(info.ownerId, text, color, true) }
		end
	end
end

-- "Caught by" replay -------------------------------------------------------

local REPLAY_SECONDS = 3
local history: { { t: number, x: number, y: number, z: number, yaw: number } } = {}
local replay: { hunter: any, victim: any, info: Copy, from: number, to: number, began: number, camera: CFrame }? = nil

local function hideMe(hidden: boolean)
	local character = player.Character
	if character then
		for _, d in character:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = if hidden then 1 else 0
			end
		end
	end
end

local function endReplay()
	local r = replay
	if not r then
		return
	end
	replay = nil
	Rigs.destroy(r.hunter)
	Rigs.destroy(r.victim)
	hideMe(false)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local function hunterPose(info: Copy, t: number): any
	local trail = glitchTrail[info.key]
	if trail then
		for i = #trail, 1, -1 do
			local a, b = trail[i], trail[i + 1]
			if a.t <= t then
				if not b and t - a.t > 0.4 then
					break -- it's back on its route
				end
				local mix = if b then math.clamp((t - a.t) / math.max(0.01, b.t - a.t), 0, 1) else 0
				local x = if b then a.x + (b.x - a.x) * mix else a.x
				local z = if b then a.z + (b.z - a.z) * mix else a.z
				if b and b.t - a.t > 0.4 then
					break -- a gap between two chases
				end
				local speed = if b then math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) / math.max(0.01, b.t - a.t) else 0
				return { x = x, y = a.y, z = z, yaw = a.yaw, frozen = false, speed = speed }
			end
		end
	end
	local card = if state and state.phase ~= "Rewind" then Cards.get(state.card) else nil
	local pose = Recording.at(info.data, Config.SampleRate, Recording.timeFor(t, info.length, card))
	if card and card.speed then
		pose.speed *= card.speed
	end
	return pose
end

local function victimPose(t: number): any
	local best = history[1]
	for _, h in history do
		if h.t <= t then
			best = h
		end
	end
	return best
end

local function startReplay(key: number, caughtAt: number)
	local copy = copies[key]
	endReplay()
	if not copy or #history == 0 then
		return
	end
	local info = copy.info
	local color = Rigs.TapeColors[info.tape] or Rigs.TapeColors[1]
	local h, v = hunterPose(info, caughtAt), victimPose(caughtAt)
	local victimAt = Vector3.new(v.x, 3, v.z)
	local hunterAt = Vector3.new(h.x, 3, h.z)
	local away = hunterAt - victimAt
	away = if away.Magnitude > 0.5 then away.Unit else Vector3.zAxis
	-- Try spots around the hunter until one has a clear view of both.
	local place = here()
	local walls = RaycastParams.new()
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { places:WaitForChild(place.key):WaitForChild("Blockers") }
	local eye = hunterAt + away * 4 + Vector3.new(0, 5, 0)
	local found = false
	for _, distance in { 9, 6, 3.5 } do
		for _, turn in { 0, 30, -30, 60, -60, 90, -90 } do
			local spot = hunterAt + CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(away) * distance
			local try = Vector3.new(
				math.clamp(spot.X, place.ox - place.HalfX + 2, place.ox + place.HalfX - 2),
				place.Height - 2.5,
				math.clamp(spot.Z, -place.HalfZ + 2, place.HalfZ - 2)
			)
			if not workspace:Raycast(try, victimAt - try, walls) and not workspace:Raycast(try, hunterAt - try, walls) then
				eye, found = try, true
				break
			end
		end
		if found then
			break
		end
	end
	replay = {
		hunter = Rigs.make(info.ownerId, `{info.ownerName} · TAPE {info.tape}`, color, true),
		victim = Rigs.make(player.UserId, "", color, false),
		info = info,
		from = math.max(0, caughtAt - REPLAY_SECONDS),
		to = caughtAt,
		began = os.clock(),
		camera = CFrame.lookAt(eye, victimAt),
	}
	hideMe(true)
end

local function stepReplay()
	local r = replay
	if not r then
		return
	end
	local t = r.from + (os.clock() - r.began) * 0.8
	if t > r.to + 0.8 then
		endReplay()
		return
	end
	t = math.min(t, r.to)
	Rigs.pose(r.hunter, hunterPose(r.info, t), true, if state then state.sight else 22)
	local v, before = victimPose(t), victimPose(t - 0.15)
	local speed = math.sqrt((v.x - before.x) ^ 2 + (v.z - before.z) ^ 2) / 0.15
	Rigs.pose(r.victim, { x = v.x, y = v.y, z = v.z, yaw = v.yaw, frozen = false, speed = speed }, false, 0)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = r.camera
	hideMe(true)
end

-- Store lights, prompts and highlights --------------------------------------

local shelfGlow = Instance.new("Highlight")
shelfGlow.FillTransparency = 0.75
shelfGlow.Enabled = false
shelfGlow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
shelfGlow.Parent = workspace

local trappedGlow: { [number]: Highlight } = {}

local function refreshStore()
	local s = state
	if not s then
		return
	end
	local mine = me()
	local canAct = s.phase == "Tape" and mine ~= nil and not mine.caught
	local genre = mine and mine.carrying

	for placeIndex, data in MapData.Places do
		local place = places:WaitForChild(data.key)
		local active = s.phase == "Tape" and placeIndex == s.place
		for _, cart in place:WaitForChild("Carts"):GetChildren() do
			local full = active and s.carts[cart:GetAttribute("Index") :: number] == true
			for _, d in cart:GetDescendants() do
				if d:IsA("ProximityPrompt") then
					d.Enabled = full and canAct and genre == nil
				elseif d:IsA("BasePart") and d.Name == "Item" then
					d.Transparency = if full then 0 else 1
				elseif d:IsA("PointLight") or d:IsA("BillboardGui") then
					d.Enabled = full and genre == nil
				end
			end
		end
		for _, spot in place:WaitForChild("Prompts"):GetChildren() do
			local prompt = spot:FindFirstChildWhichIsA("ProximityPrompt", true)
			if prompt then
				prompt.Enabled = active and canAct and genre ~= nil and spot:GetAttribute("Genre") == genre
			end
		end
	end
	shelfGlow.Enabled = canAct and genre ~= nil
	if genre then
		local color = MapData.colorOf(here(), genre)
		shelfGlow.FillColor, shelfGlow.OutlineColor = color, color
		shelfGlow.Adornee = places:WaitForChild(here().key):WaitForChild("Stations"):FindFirstChild(genre)
		Screen.carrying(string.format(here().words.target, genre), color)
	else
		Screen.carrying("", Color3.new(1, 1, 1))
	end

	-- Friends stuck in static glow through walls so you can find them.
	for id, glow in trappedGlow do
		glow:Destroy()
		trappedGlow[id] = nil
	end
	if s.phase == "Tape" then
		for _, m in s.members do
			local other = Players:GetPlayerByUserId(m.id)
			if m.caught and other and other.Character then
				local glow = Instance.new("Highlight")
				glow.FillColor = Color3.fromRGB(230, 230, 255)
				glow.FillTransparency = 0.3
				glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				glow.Adornee = other.Character
				glow.Parent = workspace
				trappedGlow[m.id] = glow
			end
		end
	end
end

-- Hide the "Rescue" prompt on yourself.
game:GetService("ProximityPromptService").PromptShown:Connect(function(prompt)
	if prompt.Name == "RescuePrompt" and player.Character and prompt:IsDescendantOf(player.Character) then
		prompt.Enabled = false
	end
end)

-- Everyone carries a flashlight.
local function addFlashlight(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root and not root:FindFirstChild("Flashlight") then
		local hand = Instance.new("Attachment")
		hand.Name = "Flashlight"
		hand.Position = Vector3.new(0.6, 1.2, -1.2)
		hand.Parent = root
		local beam = Instance.new("SpotLight")
		beam.Face = Enum.NormalId.Front
		beam.Angle = 58
		beam.Range = 42
		beam.Brightness = 3
		beam.Color = Color3.fromRGB(255, 240, 214)
		beam.Shadows = true
		beam.Parent = hand
		local spill = Instance.new("PointLight")
		spill.Range = 11
		spill.Brightness = 0.6
		spill.Color = Color3.fromRGB(255, 230, 200)
		spill.Parent = hand
	end
end
local function onPlayer(other: Player)
	other.CharacterAdded:Connect(addFlashlight)
	if other.Character then
		task.spawn(addFlashlight, other.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, other in Players:GetPlayers() do
	onPlayer(other)
end

-- Messages from the server --------------------------------------------------

local phaseKey = ""
local myCard: number? = nil

local function onPhase(s: State)
	local key = `{s.phase}{s.tape}`
	if key == phaseKey then
		return
	end
	phaseKey = key
	if s.phase ~= "Results" then
		glitchMode, glitchTrail = {}, {}
	end
	local card = if s.phase == "Tape" then Cards.get(s.card) else nil
	Mood.dark(card ~= nil and card.dark == true)
	for _, c in copies do
		Rigs.quiet(c.rig, card ~= nil and card.silent == true)
		local bad = s.phase == "Tape" and table.find(s.glitching, c.info.key) ~= nil
		Rigs.glitch(c.rig, if bad then "Route" else nil, `{c.info.ownerName} · TAPE {c.info.tape}`)
	end
	myCard = nil
	if s.phase ~= "Results" then -- let the last "caught by" replay finish
		endReplay()
		history = {}
	end
	Mood.enter(if s.phase == "Lobby" or s.phase == "Waiting" then "BreakRoom" else here().key)
	if s.phase == "Tape" then
		if s.tape == 1 then
			Mood.gate()
			Screen.message("TAPE 1", here().words.start, 5)
		elseif s.tape == 2 then
			Screen.message("THAT'S YOU FROM TAPE 1", "It walks exactly where you walked. Don't let it see you.", 6)
		else
			Screen.message(`TAPE {s.tape}`, "One of your copies is glitching. If it screams, RUN.", 6)
		end
		if card then
			Screen.toast(`CURSE: {card.name}. {card.text}`)
		end
		ping:Play()
	elseif s.phase == "Rewind" then
		Mood.rewind(s.seconds)
		Screen.message("◄◄ REWINDING", "Watch where you've been...", s.seconds)
		low:Play()
	elseif s.phase == "Lobby" or s.phase == "Waiting" then
		clearCopies()
	end
end

local function onEvent(event: string, data: any)
	if event == "State" then
		state = data
		onPhase(data)
		refreshStore()
	elseif event == "Copies" then
		addCopies(data)
	elseif event == "Grabbed" then
		if data.id == player.UserId then
			ping:Play()
		end
	elseif event == "Shelved" then
		if data.id == player.UserId then
			ping:Play()
			Screen.toast("Delivered!")
		end
	elseif event == "Caught" then
		low:Play()
		local mine = data.id == player.UserId
		if data.copyKey then
			local whose = if data.copyOwnerId == data.id then "their own copy" else `{data.copyOwner}'s copy`
			if mine then
				whose = if data.copyOwnerId == data.id then "YOURSELF" else string.upper(data.copyOwner)
				local help = if data.selfRescue
					then "You can break free once. Hold on..."
					else "A friend can rescue you."
				Screen.message(`CAUGHT BY {whose}`, `From tape {data.copyTape}. {help}`, 5)
				startReplay(data.copyKey, data.time)
			else
				Screen.toast(`{data.name} was caught by {whose} from tape {data.copyTape}`)
			end
		elseif mine then
			Screen.message("THE STATIC GOT YOU", "You stayed in one place too long.", 5)
		else
			Screen.toast(`{data.name} stood still and got swallowed by static`)
		end
	elseif event == "Rescued" then
		if data.id == player.UserId then
			endReplay()
			Screen.message("YOU'RE FREE", "Move! Copies ignore you for 3 seconds.", 2.5)
		end
		Screen.toast(if data.by then `{data.by} rescued {data.name}` else `{data.name} broke free`)
		ping:Play()
	elseif event == "Glitch" then
		local c = copies[data.key]
		glitchMode[data.key] = data.mode
		if c then
			Rigs.glitch(c.rig, data.mode, "")
		end
		if data.mode == "WindUp" then
			low:Play()
			if data.target == player.UserId then
				Screen.message("IT LEFT THE TAPE", "RUN!", 2)
			end
		end
	elseif event == "GlitchAt" then
		local trail = glitchTrail[data.key] or {}
		glitchTrail[data.key] = trail
		table.insert(trail, data)
		if #trail > 80 then
			table.remove(trail, 1)
		end
	elseif event == "Results" then
		local lines = {}
		for _, row in data.rows do
			table.insert(lines, `{row.name}: {row.shelved} delivered, caught {row.caught}x, {row.rescues} rescues`)
		end
		table.insert(lines, 1, `TONIGHT'S PAY: ${data.pay}`)
		local title = if data.won then "YOU SURVIVED THE NIGHT" else `THE NIGHT KEEPS YOU (TAPE {data.tape})`
		local wait = if replay then 4.5 else 0
		task.delay(wait, function()
			if state and state.phase == "Results" then
				Screen.message(title, table.concat(lines, "\n"), Config.ResultSeconds - wait)
			end
		end)
	end
end

-- Every frame ----------------------------------------------------------------

local lastBeat = 0
local lastHistory = 0

local function clockText(seconds: number): string
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", left // 60, left % 60)
end

RunService.RenderStepped:Connect(function()
	Screen.tick()
	Mood.tick()
	local s = state
	if not s then
		return
	end
	local t = phaseClock()
	local left = s.seconds - t
	local mine = me()

	-- Move the copies.
	for _, c in copies do
		local at = t
		if s.phase == "Rewind" then
			local tapeSeconds = Config.TapeSeconds[s.tape]
			at = tapeSeconds * (1 - math.clamp(t / (s.seconds - 0.3), 0, 1))
		elseif s.phase ~= "Tape" then
			at = Config.TapeSeconds[math.max(1, s.tape)]
		end
		local awake = s.phase == "Tape" and t >= Config.SafeSeconds
		-- Chasing copies are drawn a moment late, so their movement stays smooth.
		local lag = if s.phase == "Tape" and glitchMode[c.info.key] and glitchMode[c.info.key] ~= "Route" then 0.2 else 0
		local pose = hunterPose(c.info, at - lag)
		if replay and replay.info.key == c.info.key then
			pose.y -= 200 -- out of shot: the replay shows its own version of this copy
		end
		Rigs.pose(c.rig, pose, awake, s.sight)
	end
	stepReplay()

	-- Remember our own last few seconds for the "caught by" replay.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if s.phase == "Tape" and mine and not mine.caught and root and root:IsA("BasePart") and os.clock() - lastHistory > 0.05 then
		lastHistory = os.clock()
		local p, look = root.Position, root.CFrame.LookVector
		table.insert(history, { t = t, x = p.X, y = p.Y, z = p.Z, yaw = math.atan2(-look.X, -look.Z) })
		if #history > 120 then
			table.remove(history, 1)
		end
	end

	-- Words at the top of the screen.
	Screen.recording(s.phase == "Tape" and mine ~= nil and s.tape < #Config.TapeSeconds)
	Screen.lowTime(s.phase == "Tape" and left < 10)
	if s.phase == "Tape" then
		local job = `{here().words.job}: {s.shelved} of {s.quota}`
		job ..= `   Pay: ${s.pay}`
		if not mine then
			job = "You join at the start of the next tape"
		elseif s.shelved < s.quota and s.tape < #Config.TapeSeconds then
			job ..= "  (missed ones make copies see further)"
		end
		Screen.header(`TAPE {s.tape} OF {#Config.TapeSeconds}`, clockText(left), job)
	elseif s.phase == "Lobby" then
		local tonight = MapData.Places[s.nextPlace]
		local count = s.votes[s.nextPlace] or 0
		local why = if count > 0 then `{count} vote{if count == 1 then "" else "s"}` else "stand on a mat to choose"
		Screen.header(`TONIGHT: {tonight.title}`, clockText(left), `{tonight.blurb} ({why})`)
	elseif s.phase == "Cards" then
		Screen.header("PICK A CURSE", clockText(left), "Harder curses pay more. The most votes wins.")
	else
		Screen.header("", "", "")
	end
	local shown = nil
	if s.phase == "Cards" and mine then
		shown = {}
		for i, id in s.offered do
			shown[i] = Cards.get(id)
		end
	end
	Screen.cards(shown, s.cardVotes, myCard)

	-- Danger: red edges and a heartbeat.
	local exposure = (player:GetAttribute("Exposure") :: number?) or 0
	local still = (player:GetAttribute("Still") :: number?) or 0
	local playing = s.phase == "Tape" and mine ~= nil and not mine.caught
	local warnStill = playing and still >= Config.StillWarnSeconds
	if playing and exposure > 0.05 then
		Screen.danger(exposure, "IT SEES YOU")
		if os.clock() - lastBeat > 0.4 then
			lastBeat = os.clock()
			beat:Play()
		end
	else
		Screen.danger(0, if warnStill then "KEEP MOVING" else "")
	end

	-- Static and colour.
	local strength = 0
	if s.phase == "Cards" then
		strength = 0.3
	elseif s.phase == "Rewind" then
		strength = 0.25 + 0.6 * math.clamp((t - s.seconds + 1.2) / 1.2, 0, 1)
	elseif s.phase == "Tape" and mine and mine.caught and not replay then
		strength = 0.35
	elseif s.phase == "Tape" and t < 0.8 then
		strength = 0.8 * (1 - t / 0.8)
	elseif warnStill then
		strength = 0.4 * (still - Config.StillWarnSeconds + 1) / (Config.StillCaughtSeconds - Config.StillWarnSeconds)
	end
	Screen.static(strength)
	colors.Saturation = if s.phase == "Rewind" or replay then -0.8 else -0.1
	colors.Contrast = if replay then 0.25 else 0.05
end)

local function pickCard(choice: number)
	if state and state.phase == "Cards" and state.offered[choice] then
		myCard = choice
		remote:FireServer("Card", choice)
		ping:Play()
	end
end
Screen.onCard = pickCard
UserInputService.InputBegan:Connect(function(input, used)
	if not used then
		local keys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
		local choice = keys[input.KeyCode]
		if choice then
			pickCard(choice)
		end
	end
end)

remote.OnClientEvent:Connect(onEvent)
remote:FireServer("Ready")

-- Resetting would let players skip being caught.
task.spawn(function()
	for _ = 1, 20 do
		if pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)
