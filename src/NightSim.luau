--!strict
-- The rules of the night. It knows nothing about Roblox parts or screens:
-- the server script tells it where players are, and it says what happens.
local Cards = require(script.Parent.Cards)
local Nav = require(script.Parent.Nav)
local Recording = require(script.Parent.Recording)

export type Pose = { x: number, y: number, z: number, yaw: number }
export type World = {
	getPose: (id: number) -> Pose?,
	canSeeBetween: (ax: number, az: number, bx: number, bz: number) -> boolean,
	place: (id: number, spawnIndex: number) -> (),
	setFrozen: (id: number, frozen: boolean) -> (),
	sendHome: (id: number) -> (),
	choosePlace: (last: number) -> number,
	emit: (event: string, data: any) -> (),
}
export type Member = {
	id: number,
	name: string,
	samples: { { number } },
	caught: boolean,
	carrying: string?,
	exposure: number,
	seenBy: number?,
	safeUntil: number,
	selfRescues: number,
	freeAt: number?,
	stillX: number,
	stillZ: number,
	stillTime: number,
	shelved: number,
	timesCaught: number,
	rescues: number,
}
export type Copy = { key: number, ownerId: number, ownerName: string, tape: number, data: buffer, length: number }
-- A copy that can leave its route.
export type Glitch = {
	key: number,
	mode: string, -- "Route", "WindUp" or "Chase"
	timer: number,
	target: number?,
	x: number,
	y: number,
	z: number,
	yaw: number,
	think: number,
	dist: { [number]: number },
}

local NightSim = {}
NightSim.__index = NightSim

function NightSim.new(config: any, places: { any }, world: World, random: () -> number)
	local self = {
		config = config,
		places = places,
		map = places[1],
		placeIndex = 1,
		lastPlace = 0, -- 0 until the first round has started
		world = world,
		random = random,
		phase = "Waiting",
		tape = 0,
		clock = 0, -- seconds into this phase
		waiting = {} :: { { id: number, name: string } },
		members = {} :: { Member },
		copies = {} :: { Copy },
		nextKey = 1,
		carts = {} :: { [number]: boolean },
		shelved = 0,
		quota = 0,
		missed = 0, -- share of the last tape's videos left unshelved, 0 to 1
		totalShelved = 0,
		totalQuota = 0,
		sampleClock = 0,
		solo = false,
		card = nil :: Cards.Card?,
		offered = {} :: { string },
		votes = {} :: { [number]: number },
		glitches = {} :: { [number]: Glitch },
		grids = {} :: { [number]: Nav.Grid },
		pay = 0,
		won = false,
	}
	return setmetatable(self, NightSim)
end

export type Night = typeof(NightSim.new(nil :: any, nil :: any, nil :: any, nil :: any))

function NightSim.find(self: Night, id: number): Member?
	for _, m in self.members do
		if m.id == id then
			return m
		end
	end
	return nil
end

function NightSim.phaseSeconds(self: Night): number
	local c = self.config
	if self.phase == "Lobby" then
		return c.LobbySeconds
	elseif self.phase == "Tape" then
		return c.TapeSeconds[self.tape]
	elseif self.phase == "Rewind" then
		return c.RewindSeconds
	elseif self.phase == "Cards" then
		return c.CardSeconds
	elseif self.phase == "Results" then
		return c.ResultSeconds
	end
	return 0
end

function NightSim.sightRange(self: Night): number
	local c = self.config
	local base = c.SightRange[math.clamp(#self.members, 1, #c.SightRange)]
	local card = self.card
	local boost = if card and card.sight then card.sight else 1
	return (base + self.missed * c.SightRangeForMissedVideos) * self.map.SightScale * boost
end

function NightSim.setPhase(self: Night, phase: string)
	self.phase = phase
	self.clock = 0
	self.world.emit("Phase", phase)
end

function NightSim.addPlayer(self: Night, id: number, name: string)
	for _, w in self.waiting do
		if w.id == id then
			return
		end
	end
	table.insert(self.waiting, { id = id, name = name })
	if self.phase == "Waiting" then
		self:setPhase("Lobby")
	end
end

function NightSim.removePlayer(self: Night, id: number)
	for i, w in self.waiting do
		if w.id == id then
			table.remove(self.waiting, i)
			break
		end
	end
	self.votes[id] = nil
	for i, m in self.members do
		if m.id == id then
			table.remove(self.members, i)
			break
		end
	end
	if #self.waiting == 0 and #self.members == 0 then
		self.copies = {}
		self:setPhase("Waiting")
	elseif #self.members == 0 and (self.phase == "Tape" or self.phase == "Rewind" or self.phase == "Cards") then
		self:setPhase("Lobby")
	end
end

-- People in the break room join the shift at the start of the next tape.
function NightSim.admitWaiting(self: Night)
	while #self.waiting > 0 and #self.members < self.config.MaxPlayers do
		local w = table.remove(self.waiting, 1) :: { id: number, name: string }
		table.insert(self.members, {
			id = w.id,
			name = w.name,
			samples = {},
			caught = false,
			carrying = nil,
			exposure = 0,
			seenBy = nil,
			safeUntil = 0,
			selfRescues = 0,
			freeAt = nil,
			stillX = 0,
			stillZ = 0,
			stillTime = 0,
			shelved = 0,
			timesCaught = 0,
			rescues = 0,
		} :: Member)
	end
end

-- Picks a starting spot away from other players and from where copies start.
function NightSim.pickSpawn(self: Night, used: { [number]: boolean }): number
	local best, bestScore = 1, -math.huge
	for i, s in self.map.Spawns do
		if not used[i] then
			local nearest = 40
			for _, c in self.copies do
				local p = Recording.at(c.data, self.config.SampleRate, Recording.timeFor(0, c.length, self.card))
				nearest = math.min(nearest, math.sqrt((p.x - s.x) ^ 2 + (p.z - s.z) ^ 2))
			end
			local score = nearest + self.random() * 12
			if score > bestScore then
				best, bestScore = i, score
			end
		end
	end
	return best
end

function NightSim.fillCart(self: Night, notThis: number?)
	local options = {}
	for i in self.map.Carts do
		if not self.carts[i] and i ~= notThis then
			table.insert(options, i)
		end
	end
	if #options > 0 then
		self.carts[options[math.min(#options, 1 + math.floor(self.random() * #options))]] = true
	end
end

function NightSim.startTape(self: Night, tape: number)
	self.tape = tape
	self:admitWaiting()
	self.solo = #self.members == 1
	self.shelved = 0
	self.quota = self.config.TapesPerPlayer[tape] * #self.members
	self.totalQuota += self.quota
	self.carts = {}
	for _ = 1, math.min(#self.map.Carts - 1, #self.members + 1) do
		self:fillCart(nil)
	end
	self.sampleClock = 0
	local used = {}
	for _, m in self.members do
		local spawnIndex = self:pickSpawn(used)
		used[spawnIndex] = true
		local s = self.map.Spawns[spawnIndex]
		m.samples = {}
		m.caught = false
		m.carrying = nil
		m.exposure = 0
		m.seenBy = nil
		m.freeAt = nil
		m.safeUntil = 0
		m.stillX, m.stillZ, m.stillTime = s.x, s.z, 0
		if tape == 1 then
			m.selfRescues = self.config.SoloSelfRescues
		end
		self.world.setFrozen(m.id, false)
		self.world.place(m.id, spawnIndex)
	end
	self:pickGlitches()
	self:setPhase("Tape")
end

function NightSim.startRound(self: Night)
	self.copies = {}
	self.missed = 0
	self.totalShelved = 0
	self.totalQuota = 0
	self.won = false
	self.pay = 0
	self.card = nil
	self.placeIndex = math.clamp(self.world.choosePlace(self.lastPlace), 1, #self.places)
	self.lastPlace = self.placeIndex
	self.map = self.places[self.placeIndex]
	self:startTape(1)
end

function NightSim.finishTape(self: Night)
	self.pay += self:payFor(self.config.PayPerTape)
	self.missed = if self.quota > 0 then math.clamp(1 - self.shelved / self.quota, 0, 1) else 0
	if self.tape >= #self.config.TapeSeconds then
		self:finishRound(true)
		return
	end
	local fresh = {}
	for _, m in self.members do
		if #m.samples > 1 then
			local data = Recording.encode(m.samples)
			local copy: Copy = {
				key = self.nextKey,
				ownerId = m.id,
				ownerName = m.name,
				tape = self.tape,
				data = data,
				length = Recording.length(data, self.config.SampleRate),
			}
			self.nextKey += 1
			table.insert(self.copies, copy)
			table.insert(fresh, copy)
		end
		m.carrying = nil
		m.exposure = 0
		self.world.setFrozen(m.id, true)
	end
	self:setPhase("Rewind")
	self.world.emit("Copies", fresh)
end

function NightSim.finishRound(self: Night, won: boolean)
	self.won = won
	local rows = {}
	for _, m in self.members do
		m.carrying = nil
		m.exposure = 0
		table.insert(rows, { name = m.name, shelved = m.shelved, caught = m.timesCaught, rescues = m.rescues })
	end
	self:setPhase("Results")
	self.world.emit("Results", {
		won = won,
		tape = self.tape,
		shelved = self.totalShelved,
		quota = self.totalQuota,
		rows = rows,
		pay = self.pay,
	})
end

function NightSim.backToLobby(self: Night)
	self.copies = {}
	local returning = {}
	for _, m in self.members do
		self.world.setFrozen(m.id, false)
		self.world.sendHome(m.id)
		table.insert(returning, { id = m.id, name = m.name })
	end
	self.members = {}
	-- Anyone who was waiting goes first next round.
	for _, r in returning do
		table.insert(self.waiting, r)
	end
	self:setPhase(if #self.waiting > 0 then "Lobby" else "Waiting")
end

function NightSim.catch(self: Night, m: Member, copyKey: number?)
	if m.caught then
		return
	end
	m.caught = true
	m.carrying = nil
	m.exposure = 0
	m.timesCaught += 1
	self.world.setFrozen(m.id, true)
	local by: Copy? = nil
	for _, c in self.copies do
		if c.key == copyKey then
			by = c
		end
	end
	if #self.members == 1 and m.selfRescues > 0 then
		m.selfRescues -= 1
		m.freeAt = self.clock + self.config.SoloSelfRescueSeconds
	end
	self.world.emit("Caught", {
		id = m.id,
		name = m.name,
		copyKey = copyKey,
		copyOwner = if by then by.ownerName else nil,
		copyOwnerId = if by then by.ownerId else nil,
		copyTape = if by then by.tape else nil,
		time = self.clock,
		selfRescue = m.freeAt ~= nil,
	})
end

function NightSim.free(self: Night, m: Member)
	m.caught = false
	m.freeAt = nil
	m.exposure = 0
	m.safeUntil = self.clock + self.config.SafeAfterRescue
	m.stillTime = 0
	self.world.setFrozen(m.id, false)
end

function NightSim.rescue(self: Night, rescuerId: number, targetId: number): boolean
	local rescuer, target = self:find(rescuerId), self:find(targetId)
	if self.phase ~= "Tape" or not rescuer or not target or rescuer == target then
		return false
	end
	if rescuer.caught or not target.caught then
		return false
	end
	local a, b = self.world.getPose(rescuerId), self.world.getPose(targetId)
	if not a or not b or math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) > self.config.RescueRange then
		return false
	end
	rescuer.rescues += 1
	self.pay += self:payFor(self.config.PayPerRescue)
	self:free(target)
	self.world.emit("Rescued", { id = targetId, name = target.name, by = rescuer.name })
	return true
end

function NightSim.grab(self: Night, id: number, cart: number): boolean
	local m = self:find(id)
	if self.phase ~= "Tape" or not m or m.caught or m.carrying or not self.carts[cart] then
		return false
	end
	local genres = self.map.Genres
	m.carrying = genres[math.min(#genres, 1 + math.floor(self.random() * #genres))].name
	self.carts[cart] = nil
	self:fillCart(cart)
	self.world.emit("Grabbed", { id = id, genre = m.carrying })
	return true
end

function NightSim.shelve(self: Night, id: number, genre: string): boolean
	local m = self:find(id)
	if self.phase ~= "Tape" or not m or m.caught or not m.carrying or m.carrying ~= genre then
		return false
	end
	m.carrying = nil
	m.shelved += 1
	self.shelved += 1
	self.totalShelved += 1
	self.pay += self:payFor(self.config.PayPerDelivery)
	self.world.emit("Shelved", { id = id, genre = genre })
	return true
end

-- True when the copy at `pose` can notice someone standing at (x, z).
function NightSim.notices(self: Night, pose: Pose, x: number, z: number): boolean
	local dx, dz = x - pose.x, z - pose.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > self:sightRange() then
		return false
	end
	if distance > self.config.TouchRange then
		-- Roblox characters look along -Z when yaw is 0.
		local dot = (dx * -math.sin(pose.yaw) + dz * -math.cos(pose.yaw)) / distance
		if dot < math.cos(math.rad(self.config.SightHalfAngle)) then
			return false
		end
	end
	return self.world.canSeeBetween(pose.x, pose.z, x, z)
end

function NightSim.payFor(self: Night, amount: number): number
	return math.round(amount * (1 + (if self.card then self.card.bonus else 0)))
end

-- Curse cards ---------------------------------------------------------------

function NightSim.offerCards(self: Night)
	local pool = {}
	for _, card in Cards.list do
		if not self.card or card.id ~= self.card.id then
			table.insert(pool, card.id)
		end
	end
	self.offered = {}
	for _ = 1, math.min(self.config.CardsOffered, #pool) do
		local pick = math.min(#pool, 1 + math.floor(self.random() * #pool))
		table.insert(self.offered, table.remove(pool, pick) :: string)
	end
	self.votes = {}
	self:setPhase("Cards")
end

function NightSim.vote(self: Night, id: number, choice: number): boolean
	if self.phase ~= "Cards" or not self:find(id) or not self.offered[choice] then
		return false
	end
	self.votes[id] = choice
	local everyone = true
	for _, m in self.members do
		if not self.votes[m.id] then
			everyone = false
		end
	end
	if everyone then
		self.clock = math.max(self.clock, self.config.CardSeconds - 1.5)
	end
	self.world.emit("Voted", id)
	return true
end

function NightSim.voteCounts(self: Night): { number }
	local counts = {}
	for i in self.offered do
		counts[i] = 0
	end
	for _, choice in self.votes do
		counts[choice] += 1
	end
	return counts
end

function NightSim.finishCards(self: Night)
	local most, tied = -1, {}
	for i, count in self:voteCounts() do
		if count > most then
			most, tied = count, { i }
		elseif count == most then
			table.insert(tied, i)
		end
	end
	local pick = tied[math.min(#tied, 1 + math.floor(self.random() * #tied))]
	self.card = Cards.get(self.offered[pick])
end

-- The glitching copy --------------------------------------------------------

function NightSim.pickGlitches(self: Night)
	self.glitches = {}
	local wanted = if self.tape >= self.config.GlitchFromTape then 1 else 0
	if self.card and self.card.glitches then
		wanted += self.card.glitches
	end
	local pool = table.clone(self.copies)
	for _ = 1, math.min(wanted, #pool) do
		local copy = table.remove(pool, math.min(#pool, 1 + math.floor(self.random() * #pool))) :: Copy
		self.glitches[copy.key] = {
			key = copy.key, mode = "Route", timer = 0, target = nil,
			x = 0, y = 0, z = 0, yaw = 0, think = 0, dist = {},
		}
	end
end

function NightSim.setGlitch(self: Night, g: Glitch, mode: string, seconds: number)
	g.mode = mode
	g.timer = seconds
	self.world.emit("Glitch", { key = g.key, mode = mode, target = g.target })
end

function NightSim.stepGlitch(self: Night, g: Glitch, dt: number)
	local c = self.config
	g.timer = math.max(0, g.timer - dt)
	if g.mode == "Route" then
		return
	end
	local target = g.target and self:find(g.target)
	local pose = target and self.world.getPose(target.id)
	if not target or target.caught or not pose then
		g.target = nil
		self:setGlitch(g, "Route", c.GlitchRest)
		return
	end
	if g.mode == "WindUp" then
		g.yaw = math.atan2(-(pose.x - g.x), -(pose.z - g.z))
		if g.timer <= 0 then
			self:setGlitch(g, "Chase", c.GlitchChaseSeconds)
		end
		return
	end
	if g.timer <= 0 then
		g.target = nil
		self:setGlitch(g, "Route", c.GlitchRest)
		return
	end
	local grid = self.grids[self.placeIndex]
	if not grid then
		grid = Nav.grid(self.map)
		self.grids[self.placeIndex] = grid
	end
	g.think -= dt
	if g.think <= 0 then
		g.think = 0.25
		g.dist = Nav.distances(grid, pose.x, pose.z)
	end
	local tx, tz = pose.x, pose.z
	if math.sqrt((tx - g.x) ^ 2 + (tz - g.z) ^ 2) > c.TouchRange or not self.world.canSeeBetween(g.x, g.z, tx, tz) then
		tx, tz = Nav.nextPoint(grid, g.dist, g.x, g.z)
	end
	local dx, dz = tx - g.x, tz - g.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > 0.05 then
		local step = math.min(distance, c.GlitchSpeed * dt)
		g.x += dx / distance * step
		g.z += dz / distance * step
		g.yaw = math.atan2(-dx, -dz)
	end
end

function NightSim.stepTape(self: Night, dt: number)
	local c = self.config
	self.sampleClock += dt
	local takeSample = 0
	while self.sampleClock >= 1 / c.SampleRate do
		self.sampleClock -= 1 / c.SampleRate
		takeSample += 1
	end

	local copyPoses: { any } = {}
	local hunting = self.clock >= c.SafeSeconds
	for i, copy in self.copies do
		copyPoses[i] = Recording.at(copy.data, c.SampleRate, Recording.timeFor(self.clock, copy.length, self.card))
		local g = self.glitches[copy.key]
		if g then
			self:stepGlitch(g, dt)
			if g.mode ~= "Route" then
				-- Off its route, it only catches people it can touch.
				copyPoses[i] = { x = g.x, y = g.y, z = g.z, yaw = g.yaw, frozen = g.mode == "WindUp", speed = 0, chasing = true } :: any
			end
		end
	end

	for _, m in self.members do
		local pose = self.world.getPose(m.id)
		if pose then
			for _ = 1, takeSample do
				table.insert(m.samples, { pose.x, pose.y, pose.z, pose.yaw, if m.caught then 1 else 0 })
			end
		end
		if m.caught then
			if m.freeAt and self.clock >= m.freeAt then
				self:free(m)
				self.world.emit("Rescued", { id = m.id, name = m.name })
			end
		elseif pose then
			local seenBy: number? = nil
			if hunting and self.clock >= m.safeUntil then
				for i, p in copyPoses do
					local near = not p.chasing or math.sqrt((p.x - pose.x) ^ 2 + (p.z - pose.z) ^ 2) <= c.TouchRange
					if not p.frozen and near and self:notices(p, pose.x, pose.z) then
						seenBy = self.copies[i].key
						break
					end
				end
			end
			if seenBy then
				m.seenBy = seenBy
				m.exposure += dt / c.NoticeSeconds
				local g = self.glitches[seenBy]
				if g and g.mode == "Route" and g.timer <= 0 and m.exposure >= c.GlitchSpots then
					for i, copy in self.copies do
						if copy.key == seenBy then
							g.x, g.y, g.z, g.yaw = copyPoses[i].x, copyPoses[i].y, copyPoses[i].z, copyPoses[i].yaw
						end
					end
					g.target = m.id
					g.think = 0
					m.exposure = 0
					self:setGlitch(g, "WindUp", c.GlitchWindUp)
				end
			else
				m.exposure = math.max(0, m.exposure - dt)
			end

			if math.sqrt((pose.x - m.stillX) ^ 2 + (pose.z - m.stillZ) ^ 2) > c.StillRadius then
				m.stillX, m.stillZ, m.stillTime = pose.x, pose.z, 0
			elseif self.tape > 1 then
				m.stillTime += dt
			end

			if m.exposure >= 1 then
				self:catch(m, m.seenBy)
			elseif m.stillTime >= c.StillCaughtSeconds then
				self:catch(m, nil)
			end
		end
	end

	local anyoneFree = false
	for _, m in self.members do
		if not m.caught or m.freeAt then
			anyoneFree = true
		end
	end
	if #self.members > 0 and not anyoneFree then
		self:finishRound(false)
	elseif self.clock >= c.TapeSeconds[self.tape] then
		self:finishTape()
	end
end

function NightSim.step(self: Night, dt: number)
	if self.phase == "Waiting" then
		return
	end
	self.clock += dt
	if self.phase == "Tape" then
		self:stepTape(dt)
	elseif self.clock >= self:phaseSeconds() then
		if self.phase == "Lobby" then
			self:startRound()
		elseif self.phase == "Rewind" then
			self:offerCards()
		elseif self.phase == "Cards" then
			self:finishCards()
			self:startTape(self.tape + 1)
		elseif self.phase == "Results" then
			self:backToLobby()
		end
	end
end

return NightSim
