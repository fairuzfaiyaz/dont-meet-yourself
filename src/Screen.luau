--!strict
-- Builds everything drawn on the player's screen.
local Players = game:GetService("Players")

local Screen = {}

local FONT = Enum.Font.Code
local WHITE = Color3.fromRGB(240, 240, 245)
local RED = Color3.fromRGB(255, 60, 70)

local gui = Instance.new("ScreenGui")
gui.Name = "NightScreen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function label(name: string, position: UDim2, size: UDim2, anchor: Vector2, textSize: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Position = position
	l.Size = size
	l.AnchorPoint = anchor
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextColor3 = WHITE
	l.TextStrokeTransparency = 0.4
	l.TextScaled = true
	l.TextWrapped = true
	l.Text = ""
	l.ZIndex = 10
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = textSize
	limit.MinTextSize = 8
	limit.Parent = l
	l.Parent = gui
	return l
end

local middle = Vector2.new(0.5, 0)
local rec = label("Rec", UDim2.new(0, 24, 0, 64), UDim2.new(0.25, 0, 0, 26), Vector2.zero, 22)
rec.TextXAlignment = Enum.TextXAlignment.Left
rec.TextColor3 = RED
local title = label("Title", UDim2.new(0.5, 0, 0, 58), UDim2.new(0.4, 0, 0, 24), middle, 22)
local clock = label("Clock", UDim2.new(0.5, 0, 0, 82), UDim2.new(0.3, 0, 0, 44), middle, 42)
local job = label("Job", UDim2.new(0.5, 0, 0, 126), UDim2.new(0.5, 0, 0, 24), middle, 20)
local big = label("Big", UDim2.new(0.5, 0, 0.27, 0), UDim2.new(0.8, 0, 0, 64), middle, 52)
local small = label("Small", UDim2.new(0.5, 0, 0.27, 66), UDim2.new(0.8, 0, 0, 52), middle, 24)
local carrying = label("Carrying", UDim2.new(0.5, 0, 0.8, 0), UDim2.new(0.6, 0, 0, 32), middle, 26)
local toast = label("Toast", UDim2.new(0.5, 0, 0.7, 0), UDim2.new(0.8, 0, 0, 28), middle, 22)
toast.TextColor3 = Color3.fromRGB(190, 170, 255)

-- Red edges that grow while a copy is noticing you.
local edges: { Frame } = {}
for i = 1, 4 do
	local edge = Instance.new("Frame")
	edge.BorderSizePixel = 0
	edge.BackgroundColor3 = RED
	edge.BackgroundTransparency = 0.35
	edge.AnchorPoint = if i == 2 then Vector2.new(0, 1) elseif i == 4 then Vector2.new(1, 0) else Vector2.zero
	edge.Position = if i == 2 then UDim2.fromScale(0, 1) elseif i == 4 then UDim2.fromScale(1, 0) else UDim2.new()
	edge.Visible = false
	edge.ZIndex = 4
	edge.Parent = gui
	edges[i] = edge
end
local dangerText = label("Danger", UDim2.new(0.5, 0, 0.6, 0), UDim2.new(0.6, 0, 0, 36), middle, 32)
dangerText.TextColor3 = RED

-- TV static made from a grid of grey squares.
local static = Instance.new("Frame")
static.Size = UDim2.fromScale(1, 1)
static.BackgroundTransparency = 1
static.ZIndex = 3
static.Visible = false
static.Parent = gui
local dots: { Frame } = {}
local COLUMNS, ROWS = 24, 14
for r = 0, ROWS - 1 do
	for c = 0, COLUMNS - 1 do
		local dot = Instance.new("Frame")
		dot.BorderSizePixel = 0
		dot.Position = UDim2.fromScale(c / COLUMNS, r / ROWS)
		dot.Size = UDim2.new(1 / COLUMNS, 1, 1 / ROWS, 1)
		dot.ZIndex = 3
		dot.Parent = static
		table.insert(dots, dot)
	end
end

function Screen.mount()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local shownStrength = 0
local lastStatic = 0
-- strength 0 = off, 1 = thick. Slow and low contrast on purpose: fast flashing can hurt people.
function Screen.static(strength: number)
	static.Visible = strength > 0.02
	if not static.Visible or (os.clock() - lastStatic < 0.12 and math.abs(strength - shownStrength) < 0.2) then
		return
	end
	lastStatic = os.clock()
	shownStrength = strength
	for _, dot in dots do
		local grey = math.random(60, 140)
		dot.BackgroundColor3 = Color3.fromRGB(grey, grey, grey + 12)
		dot.BackgroundTransparency = 1 - strength * (0.55 + math.random() * 0.35)
	end
end

function Screen.recording(on: boolean)
	rec.Text = if on then (if os.clock() % 1.6 < 0.8 then "● REC" else "  REC") else ""
end

function Screen.header(titleText: string, clockText: string, jobText: string)
	title.Text = titleText
	clock.Text = clockText
	job.Text = jobText
end

function Screen.lowTime(low: boolean)
	clock.TextColor3 = if low then RED else WHITE
end

local messageUntil = 0
function Screen.message(bigText: string, smallText: string, seconds: number)
	big.Text = bigText
	small.Text = smallText
	messageUntil = os.clock() + seconds
end

local toastUntil = 0
function Screen.toast(text: string)
	toast.Text = text
	toastUntil = os.clock() + 4
end

function Screen.carrying(text: string, color: Color3)
	carrying.Text = text
	carrying.TextColor3 = color
end

function Screen.danger(amount: number, text: string)
	local thick = 6 + amount * 34
	for i, edge in edges do
		edge.Visible = amount > 0
		edge.Size = if i <= 2 then UDim2.new(1, 0, 0, thick) else UDim2.new(0, thick, 1, 0)
	end
	dangerText.Text = text
end

-- Curse cards: three big buttons, or keys 1 to 3.
local cardRow = Instance.new("Frame")
cardRow.AnchorPoint = Vector2.new(0.5, 0.5)
cardRow.Position = UDim2.fromScale(0.5, 0.58)
cardRow.Size = UDim2.fromScale(0.78, 0.42)
cardRow.BackgroundTransparency = 1
cardRow.Visible = false
cardRow.ZIndex = 12
cardRow.Parent = gui

type CardButton = { button: TextButton, stroke: UIStroke, name: TextLabel, text: TextLabel, foot: TextLabel }
local cardButtons: { CardButton } = {}
Screen.onCard = nil :: ((number) -> ())?

local function cardLabel(parent: Instance, y: number, height: number, font: string, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromScale(0.08, y)
	l.Size = UDim2.fromScale(0.84, height)
	l.BackgroundTransparency = 1
	l.FontFace = Font.new(`rbxasset://fonts/families/{font}.json`)
	l.TextColor3 = WHITE
	l.TextScaled = true
	l.TextWrapped = true
	l.ZIndex = 13
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = l
	l.Parent = parent
	return l
end

for i = 1, 3 do
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = true
	button.Modal = true -- frees the mouse in first person
	button.Position = UDim2.fromScale((i - 1) * 0.345, 0)
	button.Size = UDim2.fromScale(0.31, 1)
	button.BackgroundColor3 = Color3.fromRGB(22, 14, 30)
	button.ZIndex = 12
	button.Parent = cardRow
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.05, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 3
	stroke.Parent = button
	cardButtons[i] = {
		button = button,
		stroke = stroke,
		name = cardLabel(button, 0.08, 0.26, "Creepster", 46),
		text = cardLabel(button, 0.38, 0.3, "SpecialElite", 24),
		foot = cardLabel(button, 0.74, 0.18, "Inconsolata", 24),
	}
	button.Activated:Connect(function()
		if Screen.onCard then
			Screen.onCard(i)
		end
	end)
end

-- cards = nil hides them.
function Screen.cards(cards: { any }?, votes: { number }, mine: number?)
	cardRow.Visible = cards ~= nil
	for i, c in cardButtons do
		local card = cards and cards[i]
		c.button.Visible = card ~= nil
		if card then
			local count = votes[i] or 0
			c.name.Text = card.name
			c.text.Text = card.text
			c.foot.Text = `[{i}]  +{math.round(card.bonus * 100)}% pay` .. (if count > 0 then `  {count} vote{if count == 1 then "" else "s"}` else "")
			c.stroke.Color = if mine == i then Color3.fromRGB(255, 210, 90) else Color3.fromRGB(150, 30, 50)
			c.stroke.Thickness = if mine == i then 6 else 3
		end
	end
end

function Screen.tick()
	if os.clock() > messageUntil then
		big.Text, small.Text = "", ""
	end
	if os.clock() > toastUntil then
		toast.Text = ""
	end
end

return Screen
