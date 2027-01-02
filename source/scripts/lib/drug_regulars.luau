-- drug_regulars.luau (FORK ADDITION, not in sylvester's VICEHUSTLING; for drug_orders.luau): who the people on your
-- line are, for good. Everybody keeps one look, and lives in the area where you met them.
--   1. one look a name: the person you gave the sample or sold to, else the first one that fits, and kept;
--   2. one area a name: where you met. They text you wherever you are, but meet you there. Places where a
--      sale has worked before are remembered, as the map over there may not be loaded while you are far away.
local R = {}
R.CONFIG = {
	on = true,
	far = 1500,            -- metres from home at which you count as somewhere else
	around = 450,          -- a known spot this close to their home is theirs too
	spots = 60,            -- so many known spots are kept
	seen = 150,            -- (was 90) and so many places you have walked, or that were found for a meet
	-- One man was met at the same beach four times. Four of six customers had one and the same
	-- home point, and a meet was always within 140 m of it. So: the last `last` places of each customer are remembered and
	-- the next meet is at least `again` metres from all of them; every place found for a meet is kept (one per `found_gap`
	-- metres) for the times the map there is not loaded; and drug_orders.luau looks `home_lo` to `home_hi` m from home.
	last = 4, again = 90, found_gap = 60, home_lo = 30, home_hi = 300,
	apart_same = 60, apart_lo = 100, apart_hi = 400, apart = 100,
	seen_gap = 90,         -- metres between two of those
	far_share = 3,         -- while you are away they text this many times less than people who live near you
	-- A stranger saves your number (a sale while posted up, or a sample): one in `join` where you have no customers,
	-- one in `join_step` more for each one who lives within `far` of there, one in `join_least` at the rarest. That is
	-- for a drug they or the area go for; for any other it is `join_other` of that.
	join = 4, join_step = 3, join_least = 30, join_other = 0.4,
	-- After a sale to somebody on your line they pass your number on, of 100: from loyalty 3, and from 5 up. The
	-- friend lives in the same area. (The mod's own was 25 from loyalty 5, nobody below.) Worked out for 2 to 4
	-- customers after an hour in a new area and 6 to 11 after four; 2, 15, 12 and 25 filled the whole line in a day.
	word = 8, word_trusted = 15,
	speed = 12,            -- metres (as the crow flies) a second: what a long drive adds to the time you have
	free = 1000,           -- metres that add nothing
}
local C = R.CONFIG
local E, AREA = nil, nil
local looks, spots, seen = {}, {}, {}
local meets = {}      -- name -> { { x, y }, ... }, newest last

-- e: { get, set, log, line }
function R.init(e)
	E = e
	local ok, m = pcall(require, "drug_area")
	AREA = ok and type(m) == "table" and type(m.at) == "function" and m or nil
	local n = 0
	local okl, text = pcall(e.get, "looks")
	if okl and type(text) == "string" then
		for who, model in string.gmatch(text, "([^=;]+)=(%x+)") do
			if #model == 16 then
				looks[who] = model
				n += 1
			end
		end
	end
	local oks, list = pcall(e.get, "known_spots")
	if oks and type(list) == "string" then
		for x, y, z in string.gmatch(list, "([-%d.]+),([-%d.]+),([-%d.]+)") do
			if tonumber(x) and tonumber(y) and tonumber(z) then
				table.insert(spots, { tonumber(x), tonumber(y), tonumber(z) })
			end
		end
	end
	local okm, mt = pcall(e.get, "meets")
	if okm and type(mt) == "string" then
		for who, list in string.gmatch(mt, "([^=;]+)=([^;]*)") do
			local t = {}
			for x, y in string.gmatch(list, "([-%d%.]+),([-%d%.]+)") do
				table.insert(t, { tonumber(x), tonumber(y) })
			end
			meets[who] = t
		end
	end
	local okw, walked = pcall(e.get, "seen_spots")
	if okw and type(walked) == "string" then
		for x, y, z in string.gmatch(walked, "([-%d.]+),([-%d.]+),([-%d.]+)") do
			if tonumber(x) and tonumber(y) and tonumber(z) then
				table.insert(seen, { tonumber(x), tonumber(y), tonumber(z) })
			end
		end
	end
	e.log("regulars: " .. n .. " looks, " .. #spots .. " meeting spots and " .. #seen .. " places you walked known")
end

local function save_looks()
	local parts = {}
	for who, model in looks do
		table.insert(parts, who .. "=" .. model)
	end
	table.sort(parts)
	pcall(E.set, "looks", table.concat(parts, ";"))
end

function R.look(who)
	return C.on and looks[who] or nil
end

-- Theirs from now on; nil: a new person has this name, nobody has seen them yet.
function R.keep(who, model)
	if not C.on or looks[who] == model or (model ~= nil and (type(model) ~= "string" or #model ~= 16 or string.find(model, "%X"))) then
		return
	end
	looks[who] = model
	if model then
		E.log("regulars: " .. who .. " looks like " .. model .. " from now on")
	end
	save_looks()
end

-- Are you away from where c lives? (Nobody's home yet: no.)
function R.far(c, px, py)
	return C.on and c ~= nil and c.hx ~= nil and (c.hx - px) ^ 2 + (c.hy - py) ^ 2 > C.far ^ 2
end

function R.place(x, y)
	return AREA and (AREA.at(x, y)) or nil
end

-- A sale went well here.
function R.sold(x, y, z)
	if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return
	end
	for _, s in spots do
		if (s[1] - x) ^ 2 + (s[2] - y) ^ 2 < 15 ^ 2 then
			return
		end
	end
	table.insert(spots, { x, y, z })
	if #spots > C.spots then
		table.remove(spots, 1)
	end
	local parts = table.create(#spots)
	for i, s in spots do
		parts[i] = string.format("%.1f,%.1f,%.1f", s[1], s[2], s[3])
	end
	pcall(E.set, "known_spots", table.concat(parts, ";"))
end

-- Where you stand on foot, out of doors, is ground somebody can meet you on later, when the map there is not loaded.
-- One every `seen_gap` metres.
function R.walked(ped, x, y, z)
	if not C.on or E == nil then
		return
	end
	local N = vise.native.call
	local okv, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
	local oki, room = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	local okw, wet = pcall(N, "ENTITY::IS_ENTITY_IN_WATER", "h->b", ped)
	local oka, air = pcall(N, "ENTITY::IS_ENTITY_IN_AIR", "h->b", ped)
	if not okv or inside ~= false or not oki or room ~= 0 or (okw and wet == true) or (oka and air == true) then
		return
	end
	for _, t in { seen, spots } do
		for _, s in t do
			if (s[1] - x) ^ 2 + (s[2] - y) ^ 2 < C.seen_gap ^ 2 then
				return
			end
		end
	end
	table.insert(seen, { x, y, z })
	if #seen > C.seen then
		table.remove(seen, 1)
	end
	local parts = table.create(#seen)
	for i, s in seen do
		parts[i] = string.format("%.0f,%.0f,%.1f", s[1], s[2], s[3])
	end
	pcall(E.set, "seen_spots", table.concat(parts, ";"))
end

local function keep_seen()
	local parts = table.create(#seen)
	for i, s in seen do
		parts[i] = string.format("%.0f,%.0f,%.1f", s[1], s[2], s[3])
	end
	pcall(E.set, "seen_spots", table.concat(parts, ";"))
end
-- Customers who have one and the same home point (friends of one customer, people met at one corner: four of six in one save
-- lived on one spot of the beach) are moved apart: all but the one with the most sales go to a known place `apart_lo` to
-- `apart_hi` metres off, in the same area of the map, off gang blocks, `apart` metres from everybody else's home. One a go.
function R.spread()
	local hook = R.hook
	if not C.on or E == nil or hook == nil then
		return
	end
	for i, c in E.line do
		local move = false
		for j, o in E.line do
			if o ~= c and c.hx ~= nil and o.hx ~= nil and (c.hx - o.hx) ^ 2 + (c.hy - o.hy) ^ 2 < C.apart_same ^ 2
				and (c.n < o.n or (c.n == o.n and i > j)) then
				move = true
			end
		end
		if move then
			local here, t = R.place(c.hx, c.hy), {}
			for _, list in { spots, seen } do
				for _, s in list do
					local d2 = (s[1] - c.hx) ^ 2 + (s[2] - c.hy) ^ 2
					local ok = d2 >= C.apart_lo ^ 2 and d2 <= C.apart_hi ^ 2 and R.place(s[1], s[2]) == here and not hook.off(s[1], s[2])
					for _, o in E.line do
						if ok and o ~= c and o.hx ~= nil and (s[1] - o.hx) ^ 2 + (s[2] - o.hy) ^ 2 < C.apart ^ 2 then
							ok = false
						end
					end
					if ok then
						table.insert(t, s)
					end
				end
			end
			if #t > 0 then
				local s = t[math.random(#t)]
				E.log(string.format("regulars: %s shared a home point with somebody: now at %.0f %.0f, %.0f m off, still in %s (one of %d places)", c.who,
					s[1], s[2], math.sqrt((s[1] - c.hx) ^ 2 + (s[2] - c.hy) ^ 2), tostring(here), #t))
				c.hx, c.hy, c.hz = s[1], s[2], s[3]
				pcall(hook.keep)
				return
			end
		end
	end
end
-- A place the game found for a meet: good ground, kept for later.
function R.found(x, y, z)
	if not C.on or E == nil or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return
	end
	R.spread()
	for _, t in { seen, spots } do
		for _, s in t do
			if (s[1] - x) ^ 2 + (s[2] - y) ^ 2 < C.found_gap ^ 2 then
				return
			end
		end
	end
	table.insert(seen, { x, y, z })
	if #seen > C.seen then
		table.remove(seen, 1)
	end
	keep_seen()
end
-- This customer's last meets: is x, y too close to one of them? Second: metres to the nearest (nil: none yet).
function R.stale(who, x, y)
	local near = nil
	for _, m in meets[who] or {} do
		local d = math.sqrt((m[1] - x) ^ 2 + (m[2] - y) ^ 2)
		near = near and math.min(near, d) or d
	end
	return near ~= nil and near < C.again, near
end
function R.met(who, x, y)
	if E == nil or type(who) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then
		return
	end
	local t = meets[who] or {}
	meets[who] = t
	table.insert(t, { x, y })
	while #t > C.last do
		table.remove(t, 1)
	end
	local parts = {}
	for name, list in meets do
		local p = {}
		for i, m in list do
			p[i] = string.format("%.0f,%.0f", m[1], m[2])
		end
		table.insert(parts, name .. "=" .. table.concat(p, "/"))
	end
	pcall(E.set, "meets", table.concat(parts, ";"))
end
-- How many places are known within `around` of this home (for the log).
function R.count(c)
	local n = 0
	for _, t in { spots, seen } do
		for _, s in t do
			if c.hx ~= nil and (s[1] - c.hx) ^ 2 + (s[2] - c.hy) ^ 2 <= C.around ^ 2 then
				n += 1
			end
		end
	end
	return n
end

-- A spot known to work, in c's area. `no`(x, y): not this one. Second: how many there are.
function R.spot(c, no)
	local t = {}
	local function try(x, y, z)
		if x ~= nil and (x - c.hx) ^ 2 + (y - c.hy) ^ 2 <= C.around ^ 2 and not no(x, y) then
			for _, s in t do
				if (s[1] - x) ^ 2 + (s[2] - y) ^ 2 < 15 ^ 2 then
					return
				end
			end
			table.insert(t, { x, y, z })
		end
	end
	for _, s in spots do
		try(s[1], s[2], s[3])
	end
	for _, s in seen do
		try(s[1], s[2], s[3])
	end
	for _, o in E.line do
		try(o.hx, o.hy, o.hz)
	end
	-- Not where this customer met you the last few times: a place none of their last meets was at, or else the one
	-- they have not been at for the longest.
	local last = meets[c.who]
	if #t > 1 and last ~= nil and #last > 0 then
		local fresh = {}
		local oldest, when = nil, 1e9
		for _, s in t do
			local used = 0      -- the newest of their meets that was here (0: none)
			for i, m in last do
				if (m[1] - s[1]) ^ 2 + (m[2] - s[2]) ^ 2 < C.again ^ 2 then
					used = i
				end
			end
			if used == 0 then
				table.insert(fresh, s)
			elseif used < when then
				oldest, when = s, used
			end
		end
		if #fresh > 0 then
			return fresh[math.random(#fresh)], #t
		end
		return oldest, #t
	end
	return t[math.random(math.max(1, #t))], #t
end

-- Of 100, how many strangers save your number here; second: your customers who live around here.
function R.odds(keen, x, y)
	local n = 0
	for _, c in E.line do
		if c.hx ~= nil and (c.hx - x) ^ 2 + (c.hy - y) ^ 2 <= C.far ^ 2 then
			n += 1
		end
	end
	return 100 / math.min(C.join_least, C.join + C.join_step * n) * (keen and 1 or C.join_other), n
end
function R.word(loy, trusted)
	return loy >= trusted and C.word_trusted or loy >= 3 and C.word or 0
end

-- Seconds more for a place that far off.
function R.extra(d)
	return C.on and math.max(0, d - C.free) / C.speed or 0
end

return R
