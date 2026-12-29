--!strict
-- Curse cards. Between tapes the group picks one of three; it lasts for the next tape.
export type Card = {
	id: string,
	name: string,
	text: string,
	bonus: number, -- extra pay: 0.5 means half as much again
	speed: number?, -- how fast copies walk their route
	reversed: boolean?, -- copies walk their route from the end
	sight: number?, -- multiplies how far copies see
	glitches: number?, -- extra glitching copies
	dark: boolean?, -- the lights go out
	silent: boolean?, -- copies make no sound
	slowCarry: number?, -- your walking speed while carrying something
}

local list: { Card } = {
	{ id = "dark", name = "LIGHTS OUT", text = "The power fails. Flashlights only.", bonus = 0.5, dark = true },
	{ id = "fast", name = "FAST FORWARD", text = "Every copy moves faster.", bonus = 0.5, speed = 1.35 },
	{ id = "glitch", name = "BAD TAPE", text = "One more glitching copy.", bonus = 0.75, glitches = 1 },
	{ id = "eyes", name = "SHARP EYES", text = "Copies see further.", bonus = 0.5, sight = 1.35 },
	{ id = "silent", name = "SILENT FILM", text = "Copies make no sound at all.", bonus = 0.25, silent = true },
	{ id = "heavy", name = "HEAVY HANDS", text = "You walk slower while carrying.", bonus = 0.25, slowCarry = 12 },
	{ id = "reverse", name = "REVERSE", text = "Copies walk your route backwards.", bonus = 0.25, reversed = true },
}

local Cards = { list = list }

function Cards.get(id: string?): Card?
	for _, card in list do
		if card.id == id then
			return card
		end
	end
	return nil
end

return Cards
