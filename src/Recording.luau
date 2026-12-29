--!strict
-- Packs a player's route into a small buffer, and reads it back at any moment.
-- One sample = x, y, z (2 bytes each), facing (1 byte), frozen flag (1 byte).
local Recording = {}

local STRIDE = 8
local SCALE = 64

export type Pose = { x: number, y: number, z: number, yaw: number, frozen: boolean, speed: number }

function Recording.encode(samples: { { number } }): buffer
	local b = buffer.create(#samples * STRIDE)
	for i, s in samples do
		local o = (i - 1) * STRIDE
		for axis = 1, 3 do
			local v = math.clamp(math.round(s[axis] * SCALE), -32768, 32767)
			buffer.writei16(b, o + (axis - 1) * 2, v)
		end
		local turn = (s[4] / (2 * math.pi)) % 1
		buffer.writeu8(b, o + 6, math.floor(turn * 256 + 0.5) % 256)
		buffer.writeu8(b, o + 7, s[5])
	end
	return b
end

function Recording.count(b: buffer): number
	return buffer.len(b) // STRIDE
end

function Recording.length(b: buffer, rate: number): number
	return math.max(0, (Recording.count(b) - 1) / rate)
end

-- A copy whose recording runs out walks it backwards, then forwards again.
function Recording.wrap(t: number, length: number): number
	if length <= 0 then
		return 0
	end
	local p = math.max(0, t) % (2 * length)
	return if p > length then 2 * length - p else p
end

-- Where in its recording a copy is, `clock` seconds into a tape.
function Recording.timeFor(clock: number, length: number, card: any): number
	local t = clock * (if card and card.speed then card.speed else 1)
	if card and card.reversed then
		t += length
	end
	return Recording.wrap(t, length)
end

function Recording.at(b: buffer, rate: number, t: number): Pose
	local n = Recording.count(b)
	local f = math.clamp(t * rate, 0, math.max(0, n - 1))
	local i = math.floor(f)
	local j = math.min(i + 1, n - 1)
	local a = f - i
	local oi, oj = i * STRIDE, j * STRIDE
	local x0, z0 = buffer.readi16(b, oi) / SCALE, buffer.readi16(b, oi + 4) / SCALE
	local x1, z1 = buffer.readi16(b, oj) / SCALE, buffer.readi16(b, oj + 4) / SCALE
	local y0, y1 = buffer.readi16(b, oi + 2) / SCALE, buffer.readi16(b, oj + 2) / SCALE
	local w0 = buffer.readu8(b, oi + 6) / 256
	local w1 = buffer.readu8(b, oj + 6) / 256
	local turn = (w1 - w0 + 0.5) % 1 - 0.5
	return {
		x = x0 + (x1 - x0) * a,
		y = y0 + (y1 - y0) * a,
		z = z0 + (z1 - z0) * a,
		yaw = (w0 + turn * a) * 2 * math.pi,
		frozen = buffer.readu8(b, oi + 7) == 1,
		speed = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) * rate,
	}
end

return Recording
