--!strict
-- Finds a walking route around furniture, for copies that leave their recorded path.
local Nav = {}

local CELL = 2
local PAD = 1

export type Grid = { free: { [number]: boolean }, ox: number, maxI: number, maxJ: number }

local function key(i: number, j: number): number
	return (i + 100) * 1000 + (j + 100)
end

function Nav.grid(place: any): Grid
	local boxes = {}
	for _, list in { place.Blockers, place.Low } do
		for _, b in list do
			table.insert(boxes, b)
		end
	end
	for _, c in place.Carts do
		table.insert(boxes, { x = c.x, z = c.z, w = 3, d = 3 })
	end
	local maxI, maxJ = math.floor((place.HalfX - PAD) / CELL), math.floor((place.HalfZ - PAD) / CELL)
	local free = {}
	for i = -maxI, maxI do
		for j = -maxJ, maxJ do
			local x, z = place.ox + i * CELL, j * CELL
			local open = true
			for _, b in boxes do
				if math.abs(x - b.x) < b.w / 2 + PAD and math.abs(z - b.z) < b.d / 2 + PAD then
					open = false
					break
				end
			end
			if open then
				free[key(i, j)] = true
			end
		end
	end
	return { free = free, ox = place.ox, maxI = maxI, maxJ = maxJ }
end

-- The nearest open square to a point.
function Nav.cell(grid: Grid, x: number, z: number): (number, number)
	local ci, cj = math.round((x - grid.ox) / CELL), math.round(z / CELL)
	local bestI, bestJ, best = 0, 0, math.huge
	for reach = 0, 6 do
		for i = ci - reach, ci + reach do
			for j = cj - reach, cj + reach do
				if grid.free[key(i, j)] then
					local d = (grid.ox + i * CELL - x) ^ 2 + (j * CELL - z) ^ 2
					if d < best then
						bestI, bestJ, best = i, j, d
					end
				end
			end
		end
		if best < math.huge then
			break
		end
	end
	return bestI, bestJ
end

-- How many steps every square is from the target.
function Nav.distances(grid: Grid, x: number, z: number): { [number]: number }
	local i, j = Nav.cell(grid, x, z)
	local dist = { [key(i, j)] = 0 }
	local queue, head = { { i, j } }, 1
	while head <= #queue do
		local c = queue[head]
		head += 1
		local d = dist[key(c[1], c[2])] + 1
		for _, n in { { c[1] + 1, c[2] }, { c[1] - 1, c[2] }, { c[1], c[2] + 1 }, { c[1], c[2] - 1 } } do
			local k = key(n[1], n[2])
			if grid.free[k] and not dist[k] then
				dist[k] = d
				table.insert(queue, n)
			end
		end
	end
	return dist
end

-- Where to walk next from (x, z) to get closer to the target.
function Nav.nextPoint(grid: Grid, dist: { [number]: number }, x: number, z: number): (number, number)
	local i, j = Nav.cell(grid, x, z)
	local bestI, bestJ, best = i, j, dist[key(i, j)] or math.huge
	for _, n in { { i + 1, j }, { i - 1, j }, { i, j + 1 }, { i, j - 1 } } do
		local d = dist[key(n[1], n[2])]
		if d and d < best then
			bestI, bestJ, best = n[1], n[2], d
		end
	end
	return grid.ox + bestI * CELL, bestJ * CELL
end

return Nav
