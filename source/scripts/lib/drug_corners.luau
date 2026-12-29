-- drug_corners: a corner that sells like a real one (set 237; used by drug_plug.luau).
--
-- drug_plug.luau's corners sold the same few grams on the same beat all day, and the crew's
-- count was always right. With this file a corner still makes about the same over a whole game
-- day, but:
--   * the hour decides how busy it is (`hours`: dead in the morning, busy from the evening into
--     the night; the 24 numbers are evened out so that their mean is 1);
--   * the block decides too (lib\drug_turf.luau says whose block a corner stands on and how much
--     of it buys from you, "drug_block" "x|y|kind|pull"; no block = as before);
--   * cut product (set 218's stretching; drug_dealer.luau says how pure the stash on you is,
--     "drug_cut") moves slower, and every cut gram sold costs the corner custom that only clean
--     product wins back;
--   * a crew has a standing with you (0-100, never shown): up for a day you showed your face and
--     a day they ate, down for a day you stayed away and a day they stood there with nothing
--     moving. From `never` up the count is always right; under it the count is sometimes short,
--     more often and by more the lower it is. The man says so in his own words and the notice
--     and the wallet carry what he really handed over;
--   * the day's protection money is not the same every day, and a crew that has no time for you
--     brings none.
-- on = false: drug_plug.luau does everything as before (no call here draws a random number).
-- Saved as "corner_x" (one entry a corner, found by its place) and "corner_xd" (the day counted
-- last); the "corners" save is untouched, an old save reads as clean product and a new crew.
-- All numbers are my picks.

local M = {}
local C = {
	on = true,
	-- how busy each hour is, 0 to 23 (evened out to a mean of 1 when the file loads)
	hours = { 1.5, 1.3, 1.0, 0.6, 0.3, 0.15, 0.1, 0.15, 0.2, 0.3, 0.4, 0.6,
		0.8, 0.9, 1.0, 1.1, 1.3, 1.5, 1.7, 1.9, 2.0, 2.0, 1.9, 1.7 },
	most = 4,              -- one beat sells at most this many times drug_plug's sale_grams
	-- the block: yours, a gang's that lets you (truce, tax, supply), a gang's that does not
	-- (rival[1] with no pull there to rival[1] + rival[2] with all of it)
	own = 1.15, leave = 1.0, rival = { 0.75, 0.4 },
	-- cut product: a sale's pace is (how pure, 0-1) ^ slow; under `clean` per cent each gram sold
	-- takes `lose` custom for every per cent that is not the drug, clean grams bring `back` each;
	-- with no custom left the corner still sells `floor` of what it would
	slow = 1.5, clean = 95, lose = 0.004, back = 0.05, floor = 0.4,
	-- the crew's standing: a new crew (and an old save) starts at `start`
	start = 70, never = 75,
	seen = 10, away = -10,           -- a day you came by / a day you did not
	fair = 300, fed = 6,             -- their share of a day's sales from this many dollars: up
	thin = 100, starved = -10,       -- under this many: down
	-- a short count: only from `from` dollars a corner; of 100 collections `chance[1]` just under
	-- `never`, chance[1] + chance[2] at standing 0; short by part[1] to part[2] (up to
	-- part[2] + part[3] at standing 0) of the cash, in tens
	from = 200, chance = { 10, 50 }, part = { 0.03, 0.06, 0.14 },
	-- protection money: a day brings prot[1] to prot[2] per cent of drug_plug's number, nothing
	-- from a crew under prot_from
	prot = { 70, 130 }, prot_from = 40,
	-- what the crew says when you walk up (once a game day a corner): custom under talk_custom,
	-- standing under talk_crew
	talk_custom = 60, talk_crew = 45,
	save_ticks = 860,      -- small changes (a sale) are saved this often at most
}
M.CONFIG = C

local LINES = {
	light = {      -- a crew that is only a little off
		"Count's a little light. Slow night, we had to eat.",
		"Had to get a youngin out of county. Rest is all there.",
		"Paid a lookout out of it. You know how it is.",
	},
	sour = {       -- a crew you left alone
		"That's what there is. You ain't been round, things come up.",
		"Nobody checked on us for days. We took care of ourselves.",
		"It's short. Come see us more and it won't be.",
	},
	cut = {
		"Fiends say the last pack was stepped on. They walk to the next block now.",
		"People keep bringing it back. Whatever you put on that, stop.",
	},
	cold = {
		"The crew barely nods. Been a while since you came by.",
		"Your man keeps his eyes on the street. No word for you today.",
	},
}

local E = { say = nil, tag = "drug_corners: ", price = {}, drugs = {}, cfg = nil }
local S = { loaded = false, old = {}, day = nil, hour = nil, pct = {}, big = false, small = false, saved = 0,
	last = nil, blocks = {}, moods = {} }

local function key(c)
	return string.format("%.2f,%.2f", c.x, c.y)
end

local function load()
	S.loaded = true
	local ok, text = pcall(E.cfg.sv_get, "corner_x")
	if ok and type(text) == "string" then
		for k, m, cu, t, v, l, real in string.gmatch(text, "([^|;]+)|(%d+)|([%d.]+)|(%d+)|(%d)|(-?%d+)|([%d.,]*)") do
			local r = { m = tonumber(m), cu = tonumber(cu), t = tonumber(t), v = v == "1", l = tonumber(l), real = {} }
			for n in string.gmatch(real, "[%d.]+") do
				table.insert(r.real, tonumber(n))
			end
			S.old[k] = r
		end
	end
	local ok2, d = pcall(E.cfg.sv_get, "corner_xd")
	S.day = ok2 and type(d) == "number" and d ~= -1 and d or nil
end

-- A corner's own numbers: m standing, cu custom, t the crew's share today, v seen today, l the
-- day they last had a word for you, real[i] how much of stock[i] is the drug itself.
local function rc(c)
	local r = c.rc
	if r == nil then
		if not S.loaded then
			load()
		end
		r = S.old[key(c)] or { m = C.start, cu = 100, t = 0, v = false, l = -1, real = {} }
		S.old[key(c)] = nil
		r.m, r.cu = math.clamp(r.m or C.start, 0, 100), math.clamp(r.cu or 100, 0, 100)
		r.acc = 0
		c.rc = r
	end
	for i, n in c.stock do      -- (what was taken from the corner by anything else is not there)
		r.real[i] = math.clamp(r.real[i] or n, 0, n)
	end
	return r
end

local function save(corners)
	local parts = table.create(#corners)
	for i, c in corners do
		local r = rc(c)
		local real = table.create(#r.real)
		for k, n in r.real do
			real[k] = string.format("%.1f", n)
		end
		parts[i] = string.format("%s|%d|%.1f|%d|%d|%d|", key(c), math.floor(r.m + 0.5), r.cu, math.floor(r.t), r.v and 1 or 0, r.l or -1)
			.. table.concat(real, ",")
	end
	pcall(E.cfg.sv_set, "corner_x", table.concat(parts, ";"))
	pcall(E.cfg.sv_set, "corner_xd", S.day or -1)
	S.big, S.small = false, false
end

local function pick(list)
	return list[math.random(#list)]
end

-- drug_plug.luau, once: its CONFIG (sv_get, sv_set, corner.cut), a gram's price and the name of
-- each of a corner's drugs, its say() and its log tag.
function M.init(cfg, price, drugs, say, tag)
	E.cfg, E.price, E.drugs, E.say, E.tag = cfg, price, drugs, say, tag or E.tag
	local sum = 0
	for _, n in C.hours do
		sum += n
	end
	S.mean = sum / #C.hours
	pcall(vise.events.on, "drug_cut", function(text)      -- drug_dealer.luau: "Cocaine=80,Crack=100,..."
		for name, n in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
			S.pct[name] = tonumber(n)
		end
		-- what was handed over a moment ago went out at this, if it was not known yet
		local a = S.last
		if a ~= nil and C.on and a.pct == nil and S.pct[a.name] ~= nil and a.c.rc ~= nil then
			a.c.rc.real[a.i] = math.max(0, (a.c.rc.real[a.i] or 0) - a.n * (100 - S.pct[a.name]) / 100)
			S.big = true
		end
		S.last = nil
	end)
	pcall(vise.events.on, "drug_block", function(text)    -- lib\drug_turf.luau: "x|y|kind|pull", kind 0 yours, 1 a gang's with its leave, 2 a gang's
		local x, y, kind, pull = string.match(tostring(text), "^(-?[%d.]+)|(-?[%d.]+)|(%d)|(-?[%d.]+)")
		if x ~= nil then
			S.blocks[x .. "," .. y] = kind ~= "9" and { tonumber(kind), tonumber(pull) or 0 } or nil      -- 9: no block there
		end
	end)
	-- another script may speak for the crew ("x|y|n": their standing up or down by n)
	pcall(vise.events.on, "drug_corner_mood", function(text)
		if #S.moods < 20 then
			table.insert(S.moods, tostring(text))
		end
	end)
	return true
end

local function hour_f()
	local h = S.hour
	if type(h) ~= "number" or C.hours[h + 1] == nil then
		return 1
	end
	return C.hours[h + 1] / S.mean
end

local function block_f(c)
	local b = S.blocks[key(c)]
	if b == nil then
		return 1
	elseif b[1] == 0 then
		return C.own
	elseif b[1] == 1 then
		return C.leave
	end
	return C.rival[1] + C.rival[2] * math.clamp(b[2], 0, 100) / 100
end

-- A beat of corner c (drug_plug.luau's corner_sale; have: the drugs it holds; grams: its
-- sale_grams). Returns false (nobody bought this time) or the drug and how much of it.
local function sale(c, have, grams)
	local r = rc(c)
	local k = have[math.random(#have)]
	local stock = c.stock[k]
	local p = stock > 0 and math.clamp(r.real[k] / stock, 0, 1) or 1
	local f = hour_f() * block_f(c) * p ^ C.slow * (C.floor + (1 - C.floor) * r.cu / 100)
	r.acc = math.min(r.acc + grams * f * (0.5 + math.random()), grams * C.most)
	r.want = r.want or math.random(1, math.max(1, grams * 2 - 1))
	if r.acc < r.want then
		return false
	end
	local n = math.min(math.floor(r.acc), stock)
	if n < 1 then
		return false
	end
	r.acc -= n
	r.want = nil
	r.real[k] = math.max(0, r.real[k] - n * p)
	if p * 100 < C.clean then
		r.cu = math.max(0, r.cu - n * (1 - p) * 100 * C.lose)
		if not r.told and r.cu < C.talk_custom then
			r.told = true
			vise.log(E.tag .. "a corner is losing custom: what it holds is cut")
		end
	else
		r.cu = math.min(100, r.cu + n * C.back)
		r.told = r.told and r.cu < C.talk_custom
	end
	r.t += n * (E.price[k] or 0) * (E.cfg.corner.cut or 0) / 100
	S.small = true
	return k, n
end

-- The crew of corner c took n of drug i from the stash on you.
local function stocked(c, i, n)
	local had = c.rc ~= nil and c.rc.real[i] or (c.stock[i] - n)      -- (the stock holds the n already)
	local r = rc(c)
	local name = E.drugs[i]
	local pct = S.pct[name]
	r.real[i] = math.clamp(had + n * (pct or 100) / 100, 0, c.stock[i])
	S.last = { c = c, i = i, n = n, name = name, pct = pct }
	if pct ~= nil and pct < C.clean then
		vise.log(E.tag .. string.format("a corner took %d of %s, cut (%d in 100 is the drug)", n, tostring(name), pct))
	end
	S.big = true
end

-- Collecting (corner_pay): n dollars are owed, by all corners or (closing) by c alone. Returns
-- what is handed over and, if that is less, the notice.
local function count(corners, c, closing, n)
	local short, worst, who = 0, nil, nil
	for i, o in corners do
		if (not closing or o == c) and o.cash >= C.from then
			local r = rc(o)
			local low = math.clamp((C.never - r.m) / C.never, 0, 1)
			if r.m < C.never and math.random(100) <= C.chance[1] + C.chance[2] * low then
				local part = C.part[1] + (C.part[2] + C.part[3] * low - C.part[1]) * math.random()
				local s = math.max(10, math.floor(o.cash * part / 10) * 10)
				short += s
				if worst == nil or r.m < worst then
					worst, who = r.m, i
				end
				vise.log(E.tag .. string.format("corner %d: the count is $%d short of $%d (crew standing %d)", i, s, o.cash, math.floor(r.m)))
			end
		end
	end
	if short < 1 or short >= n then
		return nil
	end
	local got = n - short
	local man = (corners[who] == c) and "Your man counts it out" or ("Corner " .. who .. " sent its count")
	return got, man .. ": \"" .. pick(worst < C.talk_crew and LINES.sour or LINES.light) .. "\" He hands you $" .. got .. "."
end

-- The day's protection money of corner c (base: drug_plug.luau's number).
local function protection(c, base)
	if rc(c).m < C.prot_from then
		vise.log(E.tag .. "a crew brought no protection money today")
		return 0
	end
	return math.floor(base * math.random(C.prot[1], C.prot[2]) / 1000 + 0.5) * 10
end

-- Once a second (corner_step): the hour, who came by, the day's reckoning, the save.
local function step(corners, day, clock, tick)
	S.hour = clock("GET_CLOCK_HOURS")
	while #S.moods > 0 do
		local x, y, n = string.match(table.remove(S.moods, 1), "^(-?[%d.]+)|(-?[%d.]+)|(-?[%d.]+)")
		for _, c in corners do
			if x ~= nil and math.abs(c.x - tonumber(x)) < 1 and math.abs(c.y - tonumber(y)) < 1 then
				local r = rc(c)
				r.m = math.clamp(r.m + tonumber(n), 0, 100)
				S.big = true
			end
		end
	end
	if type(day) == "number" and day ~= -1 and day ~= S.day then
		if not S.loaded then
			load()
		end
		if S.day ~= nil then
			for i, c in corners do
				local r = rc(c)
				local was = r.m
				r.m += (r.v and C.seen or C.away) + (r.t >= C.fair and C.fed or r.t < C.thin and C.starved or 0)
				r.m = math.clamp(r.m, 0, 100)
				vise.log(E.tag .. string.format("corner %d: crew standing %d -> %d (%s, their share $%d), custom %d", i, math.floor(was), math.floor(r.m),
					r.v and "you came by" or "not seen", math.floor(r.t), math.floor(r.cu)))
				r.t, r.v = 0, false
			end
		end
		S.day, S.big = day, true
	end
	for i, c in corners do
		local r = rc(c)
		if c.near and not r.v then
			r.v, S.big = true, true
		end
		if c.near and S.day ~= nil and r.l ~= S.day then
			r.l, S.big = S.day, true
			if r.cu < C.talk_custom then
				E.say("Corner " .. i .. ": \"" .. pick(LINES.cut) .. "\"")
			elseif r.m < C.talk_crew then
				E.say("Corner " .. i .. ": " .. pick(LINES.cold))
			end
		end
	end
	if S.big or S.small and tick - S.saved >= C.save_ticks then
		S.saved = tick
		save(corners)
	end
end

-- What drug_plug.luau calls. Switched off, or if anything in here fails, each answers nothing
-- and drug_plug.luau does what it always did.
for name, f in { sale = sale, stocked = stocked, count = count, protection = protection, step = step } do
	M[name] = function(...)
		if not C.on or E.cfg == nil then
			return nil
		end
		local out = table.pack(pcall(f, ...))
		if not out[1] then
			if not S.broke then
				S.broke = true
				vise.log(E.tag .. "drug_corners failed in " .. name .. ": " .. tostring(out[2]))
			end
			return nil
		end
		return table.unpack(out, 2, out.n)
	end
end

return M
