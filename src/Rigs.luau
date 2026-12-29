--!strict
-- Makes the ghostly copies of players and moves them along recorded routes.
local Players = game:GetService("Players")
local Recording = require(script.Parent.Recording)

export type Rig = {
	model: Model,
	root: BasePart,
	light: SpotLight?,
	steps: Sound?,
	walk: AnimationTrack?,
	idle: AnimationTrack?,
	walking: boolean?,
	glow: Highlight?,
	sign: TextLabel?,
	hiss: Sound?,
	color: Color3?,
	twitch: number?,
}

local Rigs = {}

local folder = Instance.new("Folder")
folder.Name = "Copies"
folder.Parent = workspace

Rigs.TapeColors = { Color3.fromRGB(170, 120, 255), Color3.fromRGB(90, 220, 230), Color3.fromRGB(255, 170, 80) }

-- Used when the player has left, or their avatar hasn't loaded.
local function plainBody(): Model
	local model = Instance.new("Model")
	local function part(name: string, size: Vector3, y: number): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = Color3.fromRGB(150, 150, 165)
		p.Position = Vector3.new(0, y, 0)
		p.Anchored = false
		p.Parent = model
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), 0)
	root.Transparency = 1
	for _, p in { part("Body", Vector3.new(2, 2, 1), 0), part("Legs", Vector3.new(1.8, 2, 0.9), -2), part("Head", Vector3.new(1.2, 1.2, 1.2), 1.6) } do
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = root, p
		weld.Parent = p
	end
	model.PrimaryPart = root
	return model
end

local function cloneAvatar(userId: number): Model?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local was = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = was
	return copy
end

local function animationId(model: Model, group: string, r15: string, r6: string): string
	local animate = model:FindFirstChild("Animate")
	local holder = animate and animate:FindFirstChild(group)
	local animation = holder and holder:FindFirstChildWhichIsA("Animation")
	if animation and animation.AnimationId ~= "" then
		return animation.AnimationId
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 then r6 else r15
end

local function play(animator: Animator, id: string): AnimationTrack?
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if not ok then
		return nil
	end
	track.Looped = true
	return track
end

-- Two burning eyes on the front of the head.
local function addEyes(model: Model)
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.one * 0.22
		eye.Color = Color3.fromRGB(255, 40, 40)
		eye.Material = Enum.Material.Neon
		eye.CanCollide, eye.CanTouch, eye.CanQuery, eye.Massless = false, false, false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = head, eye
		weld.C0 = CFrame.new(side * 0.2, 0.12, -head.Size.Z / 2)
		weld.Parent = eye
		eye.Parent = model
	end
end

-- Dark smoke that trails behind.
local function addSmoke(root: BasePart)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(16, 10, 24))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 3.2) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(0.8, 1.4)
	smoke.Rate = 14
	smoke.Speed = NumberRange.new(0.4, 1)
	smoke.RotSpeed = NumberRange.new(-40, 40)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.LightInfluence = 1
	smoke.Parent = root
end

function Rigs.make(userId: number, labelText: string, color: Color3, hunter: boolean): Rig
	local model = cloneAvatar(userId) or plainBody()
	model.Name = "Copy"
	local walkId = animationId(model, "walk", "rbxassetid://507777826", "rbxassetid://180426354")
	local idleId = animationId(model, "idle", "rbxassetid://507766388", "rbxassetid://180435571")
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("Highlight") or d:IsA("Light") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Anchored = d.Name == "HumanoidRootPart"
			d.LocalTransparencyModifier = 0
			if d.Name ~= "HumanoidRootPart" and hunter then
				d.Color = d.Color:Lerp(Color3.new(0, 0, 0), 0.6)
				d.Transparency = math.max(d.Transparency, 0.12)
			end
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.EvaluateStateMachine = false
	end
	model.Parent = folder

	local rig: Rig = { model = model, root = root }
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if humanoid and not animator then
		local a = Instance.new("Animator")
		a.Parent = humanoid
		animator = a
	end
	if animator then
		rig.walk = play(animator, walkId)
		rig.idle = play(animator, idleId)
	end

	if hunter then
		local glow = Instance.new("Highlight")
		glow.FillColor = color
		glow.FillTransparency = 0.8
		glow.OutlineColor = color
		glow.OutlineTransparency = 0.2
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = model
		rig.glow, rig.color = glow, color

		-- The red light shows where this copy is looking.
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Angle = 70
		light.Range = 22
		light.Brightness = 4
		light.Color = Color3.fromRGB(255, 50, 50)
		light.Shadows = true
		local eyeLine = Instance.new("Attachment")
		eyeLine.Position = Vector3.new(0, 1.5, -1.2)
		eyeLine.Parent = root
		light.Parent = eyeLine
		addEyes(model)
		addSmoke(root)
		rig.light = light

		local steps = Instance.new("Sound")
		steps.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3"
		steps.Looped = true
		steps.Volume = 0.9
		steps.PlaybackSpeed = 1.5
		steps.RollOffMode = Enum.RollOffMode.InverseTapered
		steps.RollOffMinDistance = 6
		steps.RollOffMaxDistance = 45
		steps.Parent = root
		rig.steps = steps

		-- TV hiss that gets louder as it gets closer.
		local hiss = Instance.new("Sound")
		hiss.SoundId = "rbxassetid://9178663282"
		hiss.Looped = true
		hiss.Volume = 0.8
		hiss.PlaybackSpeed = 2.2
		hiss.RollOffMode = Enum.RollOffMode.InverseTapered
		hiss.RollOffMinDistance = 4
		hiss.RollOffMaxDistance = 32
		local thin = Instance.new("EqualizerSoundEffect")
		thin.LowGain, thin.MidGain, thin.HighGain = -40, -8, 6
		thin.Parent = hiss
		hiss.Parent = root
		hiss:Play()
		rig.hiss = hiss

		local sign = Instance.new("BillboardGui")
		sign.Size = UDim2.fromScale(7, 1.2)
		sign.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
		sign.MaxDistance = 60
		sign.Adornee = root
		sign.Parent = model
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.Code
		text.TextScaled = true
		text.TextColor3 = color
		text.TextStrokeTransparency = 0.3
		text.Text = labelText
		text.Parent = sign
		rig.sign = text
	end
	return rig
end

function Rigs.pose(rig: Rig, pose: Recording.Pose, awake: boolean, sight: number)
	local place = CFrame.new(pose.x, pose.y, pose.z) * CFrame.Angles(0, pose.yaw, 0)
	if rig.light and math.random() < (rig.twitch or 0.03) then
		-- A bad-tape twitch. Only the picture jumps, not where it can see.
		place *= CFrame.new((math.random() - 0.5) * 0.8, 0, 0)
	end
	rig.root.CFrame = place
	local walking = pose.speed > 1 and not pose.frozen
	local walk, idle = rig.walk, rig.idle
	if rig.walking ~= walking then
		rig.walking = walking
		if walk and idle then
			if walking then
				idle:Stop(0.15)
				walk:Play(0.15)
			else
				walk:Stop(0.15)
				idle:Play(0.15)
			end
		end
		if rig.steps then
			rig.steps.Playing = walking
		end
	end
	if walk and walking then
		walk:AdjustSpeed(pose.speed / 14)
	end
	if rig.light then
		rig.light.Enabled = awake and not pose.frozen
		rig.light.Range = sight
	end
end

-- The SILENT FILM card.
function Rigs.quiet(rig: Rig, quiet: boolean)
	if rig.steps then
		rig.steps.Volume = if quiet then 0 else 0.9
	end
	if rig.hiss then
		rig.hiss.Volume = if quiet then 0 else 0.8
	end
end

-- Shows whether a copy is ordinary (nil), glitching on its route, or after someone.
function Rigs.glitch(rig: Rig, mode: string?, labelText: string)
	local color = rig.color or Color3.new(1, 1, 1)
	local chasing = mode == "WindUp" or mode == "Chase"
	if mode then
		color = if chasing then Color3.fromRGB(255, 30, 40) else Color3.new(1, 1, 1)
	end
	rig.twitch = if chasing then 0.4 elseif mode then 0.15 else 0.03
	if rig.glow then
		rig.glow.FillColor, rig.glow.OutlineColor = color, color
		rig.glow.FillTransparency = if chasing then 0.4 else 0.8
		rig.glow.DepthMode = if chasing then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
	end
	if rig.sign then
		rig.sign.TextColor3 = color
		rig.sign.Text = if chasing then "RUN" elseif mode then "??? · GLITCHING" else labelText
	end
	if rig.hiss then
		rig.hiss.PlaybackSpeed = if chasing then 3.4 else 2.2
	end
end

function Rigs.destroy(rig: Rig)
	rig.model:Destroy()
end

return Rigs
