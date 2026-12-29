local process = require("@lune/process")
local load = require("./load")
local Config, Maps, Rec, Sim = load("Config"), load("MapData"), load("Recording"), load("NightSim")
local seed = tonumber(process.args[1]) or 1
math.randomseed(seed)
local PLACE = tonumber(process.args[2]) or 1
local Map = Maps.Places[PLACE]
local OX = Map.ox

-- geometry ----------------------------------------------------------------
local solids, tall = {}, {}
for _, l in { Map.Blockers } do for _, b in l do table.insert(solids, b) table.insert(tall, b) end end
for _, b in Map.Low do table.insert(solids, b) end
for _, c in Map.Carts do table.insert(solids, { x = c.x, z = c.z, w = 3, d = 3 }) end
local function blocked(x, z, pad)
	if math.abs(x - OX) > Map.HalfX - pad or math.abs(z) > Map.HalfZ - pad then return true end
	for _, b in solids do
		if math.abs(x - b.x) < b.w / 2 + pad and math.abs(z - b.z) < b.d / 2 + pad then return true end
	end
	return false
end
local function los(ax, az, bx, bz)
	for _, b in tall do
		local t0, t1, dx, dz, hit = 0, 1, bx - ax, bz - az, true
		for _, s in { { ax, dx, b.x - b.w / 2, b.x + b.w / 2 }, { az, dz, b.z - b.d / 2, b.z + b.d / 2 } } do
			if math.abs(s[2]) < 1e-9 then
				if s[1] < s[3] or s[1] > s[4] then hit = false end
			else
				local a, c = (s[3] - s[1]) / s[2], (s[4] - s[1]) / s[2]
				t0, t1 = math.max(t0, math.min(a, c)), math.min(t1, math.max(a, c))
			end
		end
		if hit and t0 < t1 then return false end
	end
	return true
end
for i, s in Map.Spawns do assert(not blocked(s.x, s.z, 1.5), "spawn blocked " .. i) end

-- recording ---------------------------------------------------------------
local samples = {}
for i = 1, 100 do samples[i] = { i * 0.3 - 20, 3, math.sin(i / 9) * 20, i / 7, if i > 90 then 1 else 0 } end
local b = Rec.encode(samples)
for i = 1, 100 do
	local p = Rec.at(b, 10, (i - 1) / 10)
	local off = (p.yaw - samples[i][4] + math.pi) % (2 * math.pi) - math.pi
	assert(math.abs(p.x - samples[i][1]) < 0.05 and math.abs(p.z - samples[i][3]) < 0.05 and math.abs(off) < 0.03)
	assert(p.frozen == (i > 90))
end
assert(Rec.wrap(12, 10) == 8 and Rec.wrap(21, 10) == 1)

-- bots --------------------------------------------------------------------
local G = 2
local function key(i, j) return i * 1000 + j end
local free = {}
for i = -19, 19 do for j = -14, 14 do if not blocked(OX + i * G, j * G, 1.1) then free[key(i, j)] = { i + OX / G, j } end end end
local function nearestCell(x, z)
	local best, bd
	for k, c in free do local d = (c[1] * G - x) ^ 2 + (c[2] * G - z) ^ 2 if not bd or d < bd then best, bd = k, d end end
	return best
end
-- first step from start towards goal; danger(x,z) adds cost
local function path(start, goal, danger)
	local dist, prev, open, done = { [start] = 0 }, {}, { start }, {}
	while #open > 0 do
		local bi = 1
		for i = 2, #open do if dist[open[i]] < dist[open[bi]] then bi = i end end
		local k = table.remove(open, bi)
		if k == goal then break end
		if not done[k] then
			done[k] = true
			local c = free[k]
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local n = key(c[1] - OX / G + d[1], c[2] + d[2])
				if free[n] and not done[n] then
					local nd = dist[k] + 1 + danger(free[n][1] * G, free[n][2] * G)
					if not dist[n] or nd < dist[n] then dist[n] = nd prev[n] = k table.insert(open, n) end
				end
			end
		end
	end
	if not dist[goal] then return nil end
	local k = goal
	while prev[k] and prev[k] ~= start do k = prev[k] end
	return k
end
-- every spot reachable from every other
assert(#Map.Genres == #Map.Stations)
for i, g in Map.Genres do assert(g.name == Map.Stations[i].name) end
local origin = nearestCell(OX, -25)
for _, s in Map.Spawns do assert(path(origin, nearestCell(s.x, s.z), function() return 0 end), "unreachable spawn") end
local function near(b, r) -- free cell close to a box
	local best, bd
	for k, c in free do
		local dx = math.max(0, math.abs(c[1] * G - b.x) - 0) local dz = math.abs(c[2] * G - b.z)
		local d = math.sqrt(dx * dx + dz * dz)
		if not bd or d < bd then best, bd = k, d end
	end
	assert(bd < r, "too far to reach: " .. bd)
	return best
end
for _, c in Map.Carts do near(c, 9) end
for _, s in Map.Stations do near(s, 9) end

local function round(players, careful, leaver)
	local pos, frozen, events, bots = {}, {}, {}, {}
	local night
	local world = {
		getPose = function(id) local p = pos[id] return p and { x = p.x, y = 3, z = p.z, yaw = p.yaw } end,
		canSeeBetween = los,
		place = function(id, i) pos[id] = { x = Map.Spawns[i].x, z = Map.Spawns[i].z, yaw = 0 } bots[id] = {} end,
		setFrozen = function(id, f) frozen[id] = f end,
		sendHome = function(id) pos[id] = nil end,
		choosePlace = function() return PLACE end,
		emit = function(e, d) events[e] = (events[e] or 0) + 1 if e == "Results" then events.last = d end if e=="Caught" and not d.copyKey then events.static=(events.static or 0)+1 end end,
	}
	night = Sim.new(Config, Maps.Places, world, math.random)
	for i = 1, players do night:addPlayer(i, "P" .. i) end
	local dt, time = 1 / 20, 0
	while not events.last do
		night:step(dt)
		time += dt
		assert(time < 400, "round never ended")
		if leaver and time > 70 and night:find(1) then night:removePlayer(1) if #night.members == 0 then return nil, nil, night end end
		if night.phase == "Tape" then
			local poses = {}
			for i, c in night.copies do
				poses[i] = {}
				for k, ahead in { 0, 0.5, 1 } do poses[i][k] = Rec.at(c.data, 10, Rec.wrap(night.clock + ahead, c.length)) end
			end
			local function danger(x, z)
				if not careful then return 0 end
				local cost = 0
				for _, ps in poses do for _, p in ps do if not p.frozen and night:notices(p, x, z) then cost += 15 end end end
				return cost
			end
			for _, m in night.members do
				local p, bot = pos[m.id], bots[m.id]
				if p and not m.caught and not frozen[m.id] then
					local goal, act
					for _, o in night.members do
						if o.caught and o ~= m then
							goal = nearestCell(pos[o.id].x, pos[o.id].z)
							act = function() bot.hold = (bot.hold or 0) + 1 if bot.hold > 8 then night:rescue(m.id, o.id) bot.hold = 0 end end
						end
					end
					if not goal and m.carrying then
						for _, s in Map.Stations do if s.name == m.carrying then goal = near(s, 9) end end
						act = function() night:shelve(m.id, m.carrying) end
					elseif not goal then
						local bd
						for i in night.carts do
							local c = Map.Carts[i]
							local d = math.abs(c.x - p.x) + math.abs(c.z - p.z)
							if not bd or d < bd then bd = d goal = near(c, 9) act = function() night:grab(m.id, i) end end
						end
					end
					bot.think = (bot.think or 0) - dt
					local here = nearestCell(p.x, p.z)
					if goal and here == goal and not bot.next then act() end
					if not bot.next and bot.think <= 0 and goal and here ~= goal then
						bot.next = path(here, goal, danger)
						bot.think = 0.25
						if careful and bot.next and danger(free[bot.next][1] * G, free[bot.next][2] * G) > danger(p.x, p.z) then bot.next = nil end
					end
					if bot.next then
						local c = free[bot.next]
						local dx, dz = c[1] * G - p.x, c[2] * G - p.z
						local d = math.sqrt(dx * dx + dz * dz)
						local s = math.min(d, 16 * dt)
						if d > 0.01 then p.x += dx / d * s p.z += dz / d * s p.yaw = math.atan2(-dx, -dz) end
						if d <= s + 0.01 then bot.next = nil end
					end
				end
			end
		end
	end
	return events, time, night
end

for _, set in { { 1, true }, { 1, false }, { 2, true }, { 4, true }, { 4, false } } do
	local wins, n, caught, rescued, shelved, quota, t, static = 0, 3, 0, 0, 0, 0, 0, 0
	for _ = 1, n do
		local e, time = round(set[1], set[2])
		if e.last.won then wins += 1 end
		caught += e.Caught or 0 rescued += e.Rescued or 0 shelved += e.last.shelved quota += e.last.quota t += time static += e.static or 0
	end
	print(string.format("place %d seed %d players %d careful %s: won %d/%d caught %.1f (static %.1f) rescued %.1f shelved %.1f/%.1f time %.0fs", PLACE, seed, set[1], tostring(set[2]), wins, n, caught / n, static / n, rescued / n, shelved / n, quota / n, t / n))
end
local _, _, n1 = round(2, true, true)
assert(n1 and not n1:find(1))
local _, _, n2 = round(1, true, true)
assert(n2.phase == "Waiting" and #n2.copies == 0)
-- a round after a round starts cleanly
local _, _, n3 = round(1, true)
for _ = 1, 20 * 12 do n3:step(0.05) end
assert(n3.phase == "Lobby" and #n3.copies == 0 and #n3.waiting == 1)
print("seed " .. seed .. " all checks passed")
