-- drug_spot: where a customer asks to meet (script set 113, "make it so when theres a sale the
-- customers choose alleys and secluded areas to go to").
--
-- The game has no "alley" lookup, so a spot is judged by what it does have:
--   * PATH::IS_POINT_ON_ROAD (a position -> on a road or not): the spot itself must be off the
--     road, and roads 12 m around it count against it;
--   * PATH::_FIND_CLOSEST_NAVMESH_POINT: 5 m out in each of eight directions; where there is
--     no walkable ground there (the nearest is more than a metre off) something stands
--     there, a wall or a building. Walls on two opposite sides = an alley.
-- drug_orders.luau hands every spot it finds to pick(); the most closed-in one of up to eight
-- is used, at once if it is good enough (an alley, or walled in on three sides or more with no
-- road beside it).

local S = {}
local N = vise.native.call      -- pick() takes the calling script's (as the offline host fakes it)

local GOOD = 8          -- the score that is taken at once
local LOOK = 8          -- spots weighed at most per text
local NAMES = { "walled in", "in a back lot", "in an alley" }

-- A spot's score (nil = on a road), and the sides closed in, the roads near, alley or not.
function S.score(x, y, z)
	local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z)
	if ok and road == true then
		return nil
	end
	local wall, roads = {}, 0
	for k = 0, 7 do
		local a = k * math.pi / 4
		local sx, sy = math.sin(a), math.cos(a)
		local qx, qy = x + sx * 5, y + sy * 5
		local ok2, nx, ny = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", qx, qy, z, 3.0, 3)
		wall[k] = not ok2 or type(nx) ~= "number" or type(ny) ~= "number" or (nx == 0 and ny == 0)
			or (nx - qx) ^ 2 + (ny - qy) ^ 2 > 1.0
		local ok3, r = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x + sx * 12, y + sy * 12, z)
		if ok3 and r == true then
			roads += 1
		end
	end
	local n, alley = 0, false
	for k = 0, 7 do
		if wall[k] then
			n += 1
			if k < 4 and wall[k + 4] then
				alley = true
			end
		end
	end
	return n * 2 + (alley and 6 or 0) - roads * 3, n, roads, alley
end

-- `p` is the text being made (kept between tries); x, y, z a spot found this try, or nil;
-- `tries` how many tries so far; `call` the script's vise.native.call. Returns the spot to use, or nothing yet.
function S.pick(p, x, y, z, tries, call)
	N = call or N
	if x ~= nil then
		p.n = (p.n or 0) + 1
		local s, w, r, al = S.score(x, y, z)
		if s == nil then
			p.r = p.r or { x, y, z }         -- on a road: only if nothing else turns up
		elseif p.b == nil or s > p.b[4] then
			p.b = { x, y, z, s, w, r, al }
		end
	end
	local b = p.b
	if b == nil then
		if p.r ~= nil and tries >= 20 then
			local r = p.r
			p.r, p.n = nil, 0
			vise.log("drug_dealer: meeting spot: only roadside spots around here")
			return r[1], r[2], r[3]
		end
		return nil
	end
	if b[4] < GOOD and (p.n or 0) < LOOK and tries < 20 then
		return nil
	end
	p.b, p.r, p.n = nil, nil, 0
	vise.log(string.format("drug_dealer: meeting spot %s: %d of 8 sides closed in, %d road%s near (score %d)",
		b[7] and NAMES[3] or b[5] >= 3 and NAMES[2] or b[5] > 0 and NAMES[1] or "in the open", b[5], b[6],
		b[6] == 1 and "" or "s", b[4]))
	return b[1], b[2], b[3]
end

return S
