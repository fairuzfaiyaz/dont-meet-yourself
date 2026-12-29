--!strict
-- Every number you might want to change while testing lives here.
return {
	MaxPlayers = 4,
	LobbySeconds = 18, -- time in the break room to pick a place
	TapeSeconds = { 45, 75, 75 }, -- how long each tape lasts
	RewindSeconds = 5, -- the rewind between tapes
	CardSeconds = 12, -- time to pick a curse card
	CardsOffered = 3,
	ResultSeconds = 11, -- the score screen

	TapesPerPlayer = { 2, 3, 3 }, -- videos to shelve on each tape, per player

	SafeSeconds = 5, -- copies can't catch anyone at the start of a tape
	-- How far a copy can see, in studs, for 1, 2, 3 and 4 players.
	-- More players means more copies, so each one sees less far.
	SightRange = { 22, 19, 16, 14 },
	SightRangeForMissedVideos = 6, -- added next tape if you shelved nothing; half if you shelved half
	SightHalfAngle = 35, -- degrees to each side of where the copy is looking
	TouchRange = 3.5, -- this close, a copy notices you from any side
	NoticeSeconds = 0.8, -- how long a copy must see you before you're caught

	-- The glitching copy: it can leave its route and chase whoever it sees.
	GlitchFromTape = 3, -- the first tape with one; the BAD TAPE card can bring one sooner
	GlitchSpots = 0.35, -- how much of the "it sees you" bar sets it off
	GlitchWindUp = 1, -- it freezes and shakes first, so you can run
	GlitchChaseSeconds = 5,
	GlitchSpeed = 12, -- players walk at 16
	GlitchRest = 10, -- seconds before it can chase again

	PayPerDelivery = 10,
	PayPerTape = 20, -- for the whole group, for surviving a tape
	PayPerRescue = 5,

	RescueHoldSeconds = 2,
	RescueRange = 12,
	SafeAfterRescue = 3,
	SoloSelfRescues = 1,
	SoloSelfRescueSeconds = 5,

	StillRadius = 5, -- staying inside this circle counts as hiding in one place
	StillWarnSeconds = 9,
	StillCaughtSeconds = 15,

	SampleRate = 10, -- how many times a second your route is recorded
}
