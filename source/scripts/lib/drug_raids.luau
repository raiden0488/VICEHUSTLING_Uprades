-- drug_raids: a police raid builds up with signs, no countdown (script set 237, "raids").
-- Used by drug_plug.luau (required with pcall: without this file raids are planned and told
-- "in 3 min" as before).
--
-- Each place of yours that can be raided (the drug labs as one, every corner by itself) is
-- watched. Nobody is told how much. Once every game hour (look_seconds of play) the watch on a
-- place goes up or down by what you did in that hour:
--   up:    your heat (heat[tier], tier 1 COLD to 4 BURNING), traffic at the place (workers at
--          work or many plants at a lab; a corner that kept selling), you showing your face there
--          while HOT, an undercover sale or an arrest of one of yours (bust, at once);
--   down:  your heat low, nothing there to find (empty), the workers on a break (rest, set 229),
--          you staying away (away).
-- At sign_at[1], [2] and [3] somebody tells you, in his own words and never with a number: a
-- worker about a car outside, a customer about questions asked, then the Plug. One notice of
-- this file at a time, sign_gap looks apart. Fallen `ease` below a sign's mark the place is one
-- step calmer again; all the way down, the car is said to be gone.
-- Only after the Plug's word, `last` looks later, with the watch at raid_at and your heat still
-- where drug_plug.luau's raid needs it, they may come: `fire` of 100 looks, at some second of
-- that hour. Nothing is said before: drug_plug.luau's own raid runs at once (what it takes, the
-- stars, the heat are its own, unchanged). Never sooner than gap_minutes after the last one
-- there. The watch, the signs told and the last raid are saved (drug_plug's "raids").
-- Every number here is a pick of set 237.

local CONFIG = {
	on = true,
	tps = 43,                 -- ticks a second
	look_seconds = 120,       -- one game hour of play
	sign_at = { 20, 40, 60 }, -- the watch at which the three signs are told
	raid_at = 80,             -- and from which they may come
	top = 90,                 -- the watch never goes above this
	ease = 10,                -- this far below a sign's mark the place is a step calmer
	sign_gap = 2,             -- looks between two notices of this file
	last = 4,                 -- looks between the Plug's word and the first hour they may come
	fire = 35,                -- of 100 looks from then on, they come in this many
	gap_minutes = 20,         -- no other raid on the same place sooner than this (play time)
	lab = { heat = { -3, -1, 1, 3 }, busy = 1, plants_busy = 4, visit = 1, away = -1, rest = -2, empty = -4, bust = 8 },
	corner = { heat = { -3, -1, 2, 3 }, busy = 1, busy_grams = 8, visit = 1, away = -1, rest = 0, empty = -4, bust = 8 },
}

local TAG = "drug_raids: "
local R = { on = false, CONFIG = CONFIG }
local SV, SAY = nil, nil
-- clock: seconds of play counted by this file (saved); said: the look of its last notice;
-- work / rest: workers at work and on a break (drug_cook.luau, asked every 30 s: "drug_raids" "w|a|b").
-- places[key]: w the watch, s signs told (0 to 3), t3 the look of the Plug's word, r the clock
-- of the last raid, n the last look done, vis you were there this hour, sold grams this hour.
local st = { clock = 0, acc = 0, tick = nil, said = -1000, work = 0, rest = 0, places = {}, dirty = false, saved = -1 }

-- What is said. %s: the place ("your drug lab", "your corner", "your corner 2").
local WORDS = {
	lab = {
		{ heat = "Your cook: same car parked across the street all day. Nobody gets out.",
			none = "A car has been sitting across from your drug lab all day. Nobody gets out.",
			busy = "Your cook: too many faces through here lately. And that car across the street is back." },
		{ heat = "A customer: somebody was asking who runs that spot of yours. Didn't look like a buyer.",
			bust = "A customer: police had one of yours in the back of a car. They asked about your spot." },
		{ heat = "The Plug: they are on your drug lab. Cool it. Get the work out and stay away a while." },
		clear = "The car across from your drug lab is gone. It's quiet again.",
	},
	corner = {
		{ heat = "Your crew: unmarked car down the block from %s since the morning. Just sitting.",
			busy = "Your crew: %s is too busy. Unmarked car down the block, just sitting." },
		{ heat = "A customer: somebody was asking questions about %s. Wasn't a buyer.",
			bust = "A customer: police picked up one of yours. They asked about %s." },
		{ heat = "The Plug: they are on %s. Cool it. Pull the cash and the work off it." },
		clear = "Your crew: the car down the block from %s is gone.",
	},
}

local function place(key, kind)
	local p = st.places[key]
	if p == nil then
		p = { kind = kind, w = 0, s = 0, t3 = 0, r = -100000, n = nil, vis = false, sold = 0, sum = nil, why = nil, seen = 0 }
		st.places[key] = p
	end
	return p
end

local function save()
	if not st.dirty or SV == nil or st.saved == st.clock then
		return
	end
	local L = st.clock // CONFIG.look_seconds
	local parts = { table.concat({ 1, st.clock, st.said, st.work, st.rest }, "|") }
	for key, p in st.places do
		if p.kind == "lab" or p.seen >= L - 2 then       -- (a corner you closed is forgotten)
			table.insert(parts, table.concat({ key, math.floor(p.w), p.s, p.t3, p.r }, ":"))
		else
			st.places[key] = nil
		end
	end
	st.dirty, st.saved = false, st.clock
	pcall(SV.sv_set, "raids", table.concat(parts, ";"))
end

local function load()
	local ok, text = pcall(SV.sv_get, "raids")
	if not ok or type(text) ~= "string" then
		return
	end
	local first = true
	for one in string.gmatch(text, "[^;]+") do
		if first then
			first = false
			local f = string.split(one, "|")
			st.clock = math.max(0, math.floor(tonumber(f[2]) or 0))
			st.said = math.floor(tonumber(f[3]) or -1000)
			st.work, st.rest = tonumber(f[4]) or 0, tonumber(f[5]) or 0
		else
			local f = string.split(one, ":")
			if f[1] ~= nil and f[1] ~= "" and tonumber(f[2]) ~= nil then
				local p = place(f[1], f[1] == "lab" and "lab" or "corner")
				p.w = math.clamp(tonumber(f[2]), 0, CONFIG.top)
				p.s = math.clamp(math.floor(tonumber(f[3]) or 0), 0, 3)
				p.t3 = math.floor(tonumber(f[4]) or 0)
				p.r = math.floor(tonumber(f[5]) or -100000)
				p.seen = st.clock // CONFIG.look_seconds
			end
		end
	end
end

-- The seconds of play, from the calling script's tick (it starts again at every load).
local function advance(tick)
	if st.tick ~= nil then
		local d = tick - st.tick
		if d > 0 and d <= CONFIG.tps * 30 then
			st.acc += d
		end
	end
	st.tick = tick
	while st.acc >= CONFIG.tps do
		st.acc -= CONFIG.tps
		st.clock += 1
	end
end

local function tell(p, text, name, what)
	st.said = st.clock // CONFIG.look_seconds
	st.dirty = true
	vise.log(TAG .. p.kind .. ": " .. what .. " (watch " .. math.floor(p.w) .. ", why " .. tostring(p.why) .. ")")
	if SAY ~= nil then
		SAY((string.gsub(text, "%%s", name)))
	end
end

-- FORK CHANGE: for the dirty cop (lib\drug_badge_help.luau). list: says every place of yours with
-- something to find, "drug_watch" "<key>=<name>=<watch>;..."; stall: the police lose interest in one
-- for now; eyes: they watch one, or all of them ("*"), at least this closely.
local function key_of(p)
	for key, o in st.places do
		if o == p then
			return key
		end
	end
	return "?"
end
local function badge(what, key, n)
	if what == "list" then
		local out, L = {}, st.clock // CONFIG.look_seconds
		for k, p in st.places do
			if p.has and p.name and p.seen >= L - 1 then
				table.insert(out, k .. "=" .. p.name .. "=" .. math.floor(p.w))
			end
		end
		table.sort(out)
		return pcall(vise.events.emit, "drug_watch", table.concat(out, ";"))
	end
	for k, p in st.places do
		if what == "stall" and k == key then
			p.w, p.s, p.t3, p.due, p.clear, p.why = 0, 0, 0, nil, nil, nil
			st.dirty = true
			vise.log(TAG .. p.kind .. ": the police lose interest in it for now")
		elseif what == "eyes" and p.has and (key == "*" or k == key) then
			p.w = math.max(p.w, math.clamp(n or 0, 0, CONFIG.top))
			st.dirty = true
			vise.log(TAG .. p.kind .. ": the police were pointed at it (watch " .. math.floor(p.w) .. ")")
		end
	end
end

-- One place, once a second. t: your heat's tier; has: something is there to find; busy: traffic
-- this hour; here: you are there now; rest: its workers are all on a break; can: the calling
-- script's own conditions for a raid hold right now. True: they come now.
local function watch(p, name, t, has, busy, here, rest, can)
	local C, K = CONFIG, CONFIG[p.kind]
	local L = st.clock // C.look_seconds
	p.seen, p.has, p.name = L, has, name
	if here then
		p.vis = true
	end
	if p.due ~= nil and st.clock >= p.due then
		p.due = nil
		if can and has and p.s == 3 and p.w >= C.raid_at and st.clock - p.r >= C.gap_minutes * 60 then
			vise.log(TAG .. p.kind .. ": they come now, no word before (watch " .. math.floor(p.w) .. ", you are " .. (here and "there" or "away") .. ")")
			p.w, p.s, p.t3, p.r, p.why, p.clear = 0, 0, 0, st.clock, nil, nil
			st.dirty = true
			return true
		end
	end
	if p.n == nil then
		p.n = L
		return false
	elseif L <= p.n then
		return false
	end
	p.n = L
	st.dirty = st.dirty or L % 5 == 0      -- (the clock itself, now and then)
	local d = K.empty
	if has then
		d = K.heat[math.clamp(t, 1, 4)] or 0
		local h = d
		if t >= 2 and busy then
			d += K.busy
		end
		p.busy = t >= 2 and busy and h <= K.busy
		if t >= 3 and p.vis then
			d += K.visit
		end
		if not p.vis then
			d += K.away
		end
		if rest then
			d += K.rest
		end
	end
	p.vis, p.sold = false, 0
	local was = p.w
	p.w = math.clamp(p.w + d, 0, C.top)
	st.dirty = st.dirty or math.floor(was) ~= math.floor(p.w)
	while p.s > 0 and p.w < C.sign_at[p.s] - C.ease do
		p.s -= 1
		p.clear = p.s == 0
		p.due = nil
		st.dirty = true
	end
	local free = L - st.said >= C.sign_gap
	local W = WORDS[p.kind]
	if p.s > 0 then
		p.clear = nil
	end
	if p.clear and free then
		p.clear, p.why = nil, nil
		p.busy = false
		tell(p, W.clear, name, "it went quiet")
	elseif p.s < 3 and has and p.w >= C.sign_at[p.s + 1] and free then
		p.s += 1
		local w = W[p.s]
		p.why = p.why or (p.busy and "busy") or "heat"
		local text = w[p.why] or w.heat
		if p.kind == "lab" and p.s == 1 and st.work + st.rest < 1 then
			text = w.none
		end
		if p.s == 3 then
			p.t3 = L
		end
		tell(p, text, name, "sign " .. p.s)
		p.why = nil
	elseif p.s == 3 and p.due == nil and has and p.w >= C.raid_at and L - p.t3 >= C.last and math.random(100) <= C.fire then
		-- FORK CHANGE: at least 45 s on, and told to the dirty cop (lib\drug_badge_help.luau), who may warn you
		p.due = st.clock + math.random(45, C.look_seconds - 1)
		if can then
			pcall(vise.events.emit, "drug_raid_due", key_of(p) .. "|" .. name .. "|" .. p.due - st.clock)
		end
	end
	return false
end

-- The drug labs (drug_plug.luau's cool_step, once a second). COOL: its notes of your heat and
-- the labs' stash; C: its CONFIG.cool.
function R.lab(tick, COOL, C)
	if not R.on then
		return false
	end
	advance(tick)
	if st.clock >= (st.ask or 0) then      -- drug_cook.luau answers with "drug_raids" "w|..."
		st.ask = st.clock + 30
		pcall(vise.events.emit, "drug_raids_ask", "")
	end
	local K = CONFIG.lab
	local has = COOL.kept > 0 or COOL.plants > 0
	local come = watch(place("lab", "lab"), "your drug lab", COOL.t, has, st.work > 0 or COOL.plants >= K.plants_busy, COOL.here,
		st.rest > 0 and st.work < 1, COOL.t >= C.raid_still and tick >= COOL.raid_next)
	save()
	return come
end

-- One corner (drug_plug.luau's corner_trouble, once a second). i of n corners; c: the corner;
-- C: its CONFIG.corner.
function R.corner(tick, i, n, c, COOL, C)
	if not R.on or not C.raid or not COOL.known then
		return false
	end
	advance(tick)
	local p = place(string.format("%d,%d", math.floor(c.x), math.floor(c.y)), "corner")
	if p.sum ~= nil and c.sum < p.sum then
		p.sold += math.min(p.sum - c.sum, 10)
	end
	p.sum = c.sum
	local come = watch(p, n > 1 and ("your corner " .. i) or "your corner", COOL.t, c.cash > 0 or c.sum > 0, p.sold >= CONFIG.corner.busy_grams,
		c.near == true, false, COOL.t >= C.raid_level and tick >= c.raid_next)
	save()
	return come
end

-- cfg: the calling script's CONFIG (its sv_get / sv_set); say: its say().
function R.init(cfg, say)
	if not CONFIG.on or type(cfg) ~= "table" or type(cfg.sv_get) ~= "function" or type(cfg.sv_set) ~= "function" then
		return R
	end
	SV, SAY = cfg, say
	load()
	place("lab", "lab")
	-- "drug_bust" (drug_dropoff.luau): you sold to an officer. "drug_raids": "w|<at work>|<on a
	-- break>" from drug_cook.luau; "arrest|..." from any script: one of yours was arrested.
	pcall(vise.events.on, "drug_bust", function()
		R.bust("an undercover sale")
	end)
	pcall(vise.events.on, "drug_raids", function(text)
		local a, b = string.match(tostring(text), "^w|(%d+)|(%d+)")
		if a ~= nil then
			a, b = tonumber(a), tonumber(b)
			st.dirty = st.dirty or a ~= st.work or b ~= st.rest
			st.work, st.rest = a, b
		elseif string.sub(tostring(text), 1, 7) == "arrest|" then
			R.bust(string.sub(tostring(text), 8, 60))
		else      -- FORK CHANGE: "list|", "stall|<key>", "eyes|<key or *>|<watch>"
			local what, key, n = string.match(tostring(text), "^(%a%a+)|([^|]*)|?(%d*)$")
			if what then
				badge(what, key, tonumber(n))
			end
		end
	end)
	R.on = true
	return R
end

function R.bust(why)
	if not R.on then
		return
	end
	for _, p in st.places do
		if p.has then      -- (only where there is something to find)
			p.w = math.clamp(p.w + CONFIG[p.kind].bust, 0, CONFIG.top)
			p.why = "bust"
			st.dirty = true
		end
	end
	vise.log(TAG .. "one of yours and the police (" .. tostring(why) .. "): every place of yours is watched closer")
end

return R
