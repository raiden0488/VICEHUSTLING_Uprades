-- VICEHUSTLING, set 237 (poach): someone is undercutting you. A module in scripts\lib, loaded
-- with require by drug_orders.luau (your line: who goes quiet, who tells you, what they ask) and
-- by lib\drug_turf.luau (the street: the man himself). The two halves talk over "drug_poach".
--
-- Now and then one or two of your regulars from the same part of town stop texting. Nothing says
-- why. Sell to another regular and he tells you: a guy on their block has it cheaper. He is a
-- real man at a real spot there (the helper plugin's dealer, the one a tip leads you to: "CUST I",
-- "CUST F"; never while a tip's dealer is near you), out at believable hours. What you can do:
--   push him off   walk up, put your gun away and lock on to him. Most pack up and go; a brave
--                  one draws (the plugin's own rule for a dealer you talk to).
--   rob him        a gun on him: most give it up (the tip dealers' chances), or put him down and
--                  loot him. What he held is yours and he is done on that block.
--   out-sell him   those regulars text again, asking his price. Sell to them a few times and
--                  they are back, and he gives up.
--   your block     put a corner crew on a block you hold and he never works it.
-- Leave him be and after some game days of dealing those regulars are gone for good, and he
-- takes another from the same part of town.
-- One at a time; never in the first hours of play; saved (drug_orders.luau's "poach").
-- No map marker. Once you have heard of him the app's TURF WARS page has a row with how far he is.
--
-- drug_orders.luau:  P = require("drug_poach").line(a)    a: line, say, log, tag, drop, has, sv_get, sv_set, TPS
--                    (has(c): an order or a text of regular c is open)
--                    P.step(tick, gm, px, py, ok, posted, dealing)   every tick
--                    P.sold(c, price)                     a sale to regular c
--                    P.offer(o)                           a text is about to go out
-- lib\drug_turf.luau: P = require("drug_poach").street(api, RV, T, CONFIG)
--                    P.step(ped)   once a second;  P.row   the app's row ("" when none)
-- With on = false both give false and the scripts do what they did before.

local CONFIG = {
	on = true,
	-- when
	first_hours = 2,            -- hours of play before the first one
	min_line = 5,               -- regulars on your line it takes
	keep = 2,                   -- regulars he never takes (somebody has to tell you)
	wait_days = { 2, 5 },       -- game days of dealing between one and the next
	retry_days = 0.5,           -- nobody to take, or the block is yours: looked at again after this
	take = { 1, 2 },            -- regulars who go quiet
	near = 400,                 -- metres between their parts of town
	-- finding out
	tell_after = 3,             -- game hours of dealing they are quiet before anyone talks
	tell_near = 600,            -- a regular from this close to them always knows
	tell_far = 3,               -- any other regular: one sale in this many
	-- out-selling him
	under = 0.8,                -- what they ask: this much of what they would have paid
	ask_gap = { 150, 330 },     -- seconds between two texts of one of them
	match = 3,                  -- sales to them and they are back
	-- leaving him be
	lose_days = 3,              -- game days of dealing after you heard: they are gone for good
	again_days = 1,             -- and this long after, he takes another from the same part of town
	back = { 20, 90 },          -- seconds until a regular who is back texts again
	-- the man
	names = { "Slim", "Pookie", "Junior", "Stacks", "Manny", "Juice", "Ghost", "Peanut" },
	hours = { 15, 3 },          -- out from 3 pm to 3 am
	hours_words = "afternoons till late",
	spot = { 15, 70 },          -- metres from the middle of their part of town he stands
	find = 500,                 -- his spot is looked for once you are this close to it
	clear = 60,                 -- and never this close to you
	range = 110,                -- he is there when you are this close (as a tip's dealer)
	face = 4,                   -- pushing him off: you this close,
	at = 2.5,                   -- locked on to someone this close to his spot,
	stare = 3,                  -- for this many seconds, nothing in your hand
	fight = 90,                 -- seconds after he drew: still standing, you ran him off the block
	died_back = 300,            -- you went down: he is back out after this
	kinds = 2, grams = { 10, 40 }, cash = { 200, 1200 },      -- what he holds (rival.drugs of lib\drug_turf.luau)
	cust = true,                -- buyers walk up to him (as to a tip's dealer)
	row = "Undercut",           -- the app's row: "Undercut, Slim"
}

local COMPASS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }
local ASKS = {
	"%s for $%d? that's what %s takes. you matching?",
	"need %s. $%d is all I pay now, ask %s",
	"%s, $%d. same as %s or I walk over there",
}

local function compass(dx, dy)
	return COMPASS[math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1]
end

-- Its own dice: the scripts' own (math.random) are left as they were.
local function dice()
	local s = nil
	local D = {}
	function D.seed(v)
		if s == nil then
			s = math.floor(math.abs(v)) % 2147483646 + 1
		end
	end
	function D.roll()
		s = ((s or 20261220) * 48271) % 2147483647
		return s / 2147483647
	end
	function D.int(lo, hi)
		return lo + math.floor(D.roll() * (hi - lo + 1))
	end
	return D
end

local function names_of(list)
	if #list <= 1 then
		return list[1] or "nobody"
	end
	return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end

local M = { CONFIG = CONFIG }

-- ---- Your line (drug_orders.luau) ------------------------------------------------------------
function M.line(a)
	if not CONFIG.on then
		return false
	end
	local C, TPS, line = CONFIG, a.TPS or 43, a.line
	local TAG = (a.tag or "drug_orders: ") .. "poach: "
	local D = dice()
	-- st 1: he is out there. who: the regulars he has. wait: game minutes to the next one (st 0),
	-- or to his next regular (st 1, who empty). since / mins: game minutes of dealing they have been
	-- quiet / you have known. won: sales to them. sx: his spot, once the street half has found one.
	local S = { st = 0, play = 0, wait = nil, told = false, since = 0, mins = 0, won = 0, round = 0, seed = 0, name = "", block = "", who = {} }
	local nx, ask, notes = {}, {}, {}
	local n, last_gm, saved_at, urgent, failed = 0, nil, 0, false, false

	local function find(who)
		for _, c in line do
			if c.who == who then
				return c
			end
		end
		return nil
	end
	local function open(c)      -- an order or a text of his is open: not one to go quiet now
		local ok, yes = pcall(a.has, c)
		return ok and yes == true
	end

	local function save()
		urgent, saved_at = false, n
		pcall(a.sv_set, "poach", table.concat({ "1", S.st, math.floor(S.play), S.wait and math.floor(S.wait) or "", S.told and 1 or 0,
			math.floor(S.since), math.floor(S.mins), S.won, S.round, S.seed, S.name,
			S.cx and string.format("%.1f,%.1f,%.1f", S.cx, S.cy, S.cz) or "",
			S.sx and string.format("%.2f,%.2f,%.2f", S.sx, S.sy, S.sz) or "", S.block, table.concat(S.who, ",") }, "|"))
	end

	do      -- the save; anything missing or odd: nobody is out there
		local ok, text = pcall(a.sv_get, "poach")
		local f = string.split(ok and type(text) == "string" and text or "", "|")
		if f[1] == "1" and #f >= 15 then
			S.st, S.play, S.wait = tonumber(f[2]) == 1 and 1 or 0, tonumber(f[3]) or 0, tonumber(f[4])
			S.told, S.since, S.mins = f[5] == "1", tonumber(f[6]) or 0, tonumber(f[7]) or 0
			S.won, S.round, S.seed, S.name, S.block = tonumber(f[8]) or 0, tonumber(f[9]) or 0, tonumber(f[10]) or 0, f[11], f[14]
			local x, y, z = string.match(f[12], "^(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)$")
			S.cx, S.cy, S.cz = tonumber(x), tonumber(y), tonumber(z)
			x, y, z = string.match(f[13], "^(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)$")
			S.sx, S.sy, S.sz = tonumber(x), tonumber(y), tonumber(z)
			for w in string.gmatch(f[15], "[^,]+") do
				table.insert(S.who, w)
			end
			if S.st == 1 and (S.cx == nil or S.name == "" or (#S.who == 0 and S.wait == nil)) then
				S.st, S.who, S.wait = 0, {}, nil
			end
		end
	end

	local function tell_street()
		if S.st == 1 then
			pcall(vise.events.emit, "drug_poach", string.format("at|%.1f|%.1f|%.1f|%d|%s|%d|%s|%s|%s", S.cx, S.cy, S.cz, S.seed, S.name,
				S.told and 1 or 0, S.sx and string.format("%.2f|%.2f|%.2f", S.sx, S.sy, S.sz) or "||", S.block, table.concat(S.who, ",")))
		end
	end

	local function wait_new()
		return D.int(math.floor(C.wait_days[1] * 1440), math.floor(C.wait_days[2] * 1440))
	end

	-- It is over, one way or the other: whoever he still had texts you again.
	local function finish(how)
		for _, w in S.who do
			local c = find(w)
			if c then
				c.at = (S.tick or 0) + D.int(C.back[1], C.back[2]) * TPS
			end
		end
		a.log(TAG .. S.name .. " is gone (" .. how .. ")" .. (#S.who > 0 and (": " .. table.concat(S.who, ", ") .. " will text again") or ""))
		pcall(vise.events.emit, "drug_poach", "off|" .. how)
		S.st, S.who, S.told, S.since, S.mins, S.won = 0, {}, false, 0, 0, 0
		S.cx, S.sx, S.block, S.wait = nil, nil, "", wait_new()
		nx, ask = {}, {}
		urgent = true
	end

	-- Where he is, as people say it.
	local function place()
		if S.block ~= "" then
			return "on " .. S.block
		end
		local dx, dy = S.cx - (S.px or S.cx), S.cy - (S.py or S.cy)
		local d = math.sqrt(dx * dx + dy * dy)
		return d < 150 and "right round here" or (d < 700 and "a few blocks " or "way out ") .. compass(dx, dy)
	end

	local function pick()
		if #line < C.min_line then
			return false
		end
		local cand = {}
		for _, c in line do
			if c.hx ~= nil and c.loy >= 1 and not open(c) then
				table.insert(cand, c)
			end
		end
		local want = math.min(D.int(C.take[1], C.take[2]), #line - C.keep)
		if #cand == 0 or want < 1 then
			return false
		end
		local first = cand[D.int(1, #cand)]
		local got = { first }
		for _, c in cand do
			if #got < want and c ~= first and (c.hx - first.hx) ^ 2 + (c.hy - first.hy) ^ 2 <= C.near ^ 2 then
				table.insert(got, c)
			end
		end
		local x, y, z = 0, 0, 0
		S.who = {}
		for _, c in got do
			x, y, z = x + c.hx, y + c.hy, z + (c.hz or 0)
			table.insert(S.who, c.who)
		end
		S.cx, S.cy, S.cz = x / #got, y / #got, z / #got
		S.st, S.told, S.since, S.mins, S.won, S.round, S.wait = 1, false, 0, 0, 0, 0, nil
		S.sx, S.block, S.seed = nil, "", D.int(1, 9999999)
		S.name = C.names[S.seed % #C.names + 1]
		nx, ask = {}, {}
		a.log(TAG .. string.format("%s gone quiet: %s sells cheaper around %.0f %.0f", table.concat(S.who, ", "), S.name, S.cx, S.cy))
		tell_street()
		return true
	end

	-- He has taken them; a while later, one more from the same part of town.
	local function more()
		local best, bd, busy = nil, (C.near * 1.5) ^ 2, false
		if #line > C.keep then
			for _, c in line do
				local d = c.hx ~= nil and (c.hx - S.cx) ^ 2 + (c.hy - S.cy) ^ 2 or math.huge
				if d < bd and open(c) then
					busy = true         -- in the middle of an order with you: looked at again shortly
				elseif d < bd then
					best, bd = c, d
				end
			end
		end
		if best == nil and busy then
			S.wait = 5
			return
		elseif best == nil then
			return finish("nobody left for him to take")
		end
		S.who, S.wait, S.mins, S.won = { best.who }, nil, 0, 0
		a.log(TAG .. S.name .. " takes another: " .. best.who .. " gone quiet")
		urgent = true
	end

	local function lose()
		local gone = names_of(S.who)
		local many = #S.who > 1
		for _, w in S.who do
			local c = find(w)
			if c then
				pcall(a.drop, c)
			end
		end
		a.say(gone .. (many and " buy off " or " buys off ") .. S.name .. " now. " .. (many and "They" or "That one") .. " lost your number.")
		a.log(TAG .. gone .. " lost for good to " .. S.name .. ": " .. #line .. " left on your line")
		S.who, S.round, S.mins, S.won, S.wait = {}, S.round + 1, 0, 0, C.again_days * 1440
		urgent = true
	end

	local function tell(c)
		S.told, S.mins = true, 0
		for _, w in S.who do        -- from here on they text now and then, at his price
			local q = find(w)
			nx[w] = (S.tick or 0) + D.int(C.ask_gap[1], C.ask_gap[2]) * TPS
			if q then
				q.at = nx[w]
			end
		end
		a.say(string.format("%s: %s %s off some dude now. Goes by %s. He got it cheaper %s, %s.", c.who, names_of(S.who), #S.who > 1 and "cop" or "cops",
			S.name, place(), C.hours_words))
		urgent = true
		tell_street()
	end

	local function heard(text)
		local f = string.split(text, "|")
		if S.st ~= 1 then
			return
		end
		if f[1] == "spot" and tonumber(f[6]) == S.seed and S.sx == nil and tonumber(f[2]) and tonumber(f[3]) and tonumber(f[4]) then
			S.sx, S.sy, S.sz, S.block = tonumber(f[2]), tonumber(f[3]), tonumber(f[4]), f[5] or ""
			a.log(TAG .. string.format("%s stands at %.1f %.1f %.1f%s", S.name, S.sx, S.sy, S.sz, S.block ~= "" and (", " .. S.block) or ""))
			urgent = true
			tell_street()
		elseif f[1] == "veto" and tonumber(f[2]) == S.seed and not S.told then
			for _, w in S.who do        -- a block you hold with a crew on it: nothing happened
				local c = find(w)
				if c then
					c.at = S.tick or 0
				end
			end
			S.who = {}
			finish("that block is yours")
			S.wait = C.retry_days * 1440
		elseif f[1] == "end" and tonumber(f[3]) == S.seed then
			finish(f[2] or "?")
		end
	end

	local function active(tick, dgm, posted, dealing)
		for i = #S.who, 1, -1 do        -- one who left your line some other way is not his any more
			if find(S.who[i]) == nil then
				table.remove(S.who, i)
				urgent = true
				if #S.who == 0 then
					S.wait = C.again_days * 1440
				end
			end
		end
		if #S.who == 0 then
			if S.wait == nil then
				return finish("nobody left")
			end
			S.wait -= dealing and dgm or 0
			if S.wait <= 0 then
				more()
			end
			return
		end
		for _, w in S.who do
			local c = find(w)
			if not S.told or posted then        -- quiet: no text, no walk-up
				if c.at < tick + 60 * TPS then
					c.at = tick + 120 * TPS
				end
			else                                -- you know: they text now and then, at his price
				nx[w] = nx[w] or (tick + D.int(C.ask_gap[1], C.ask_gap[2]) * TPS)
				if c.at < nx[w] then
					c.at = nx[w]
				end
			end
		end
		if dealing and S.told then
			S.mins += dgm
			if S.mins >= C.lose_days * 1440 then
				lose()
			end
		elseif dealing then
			S.since += dgm
		end
	end

	local function step(tick, gm, px, py, ok, posted, dealing)
		if tick % TPS ~= 29 then
			return
		end
		n += 1
		local dgm = last_gm and math.clamp(gm - last_gm, 0, 3) or 0
		last_gm = gm
		if not ok then
			return
		end
		D.seed(tick * 7919 + math.abs(px) * 1000 + math.abs(py) * 3571)
		S.tick, S.px, S.py = tick, px, py
		S.play += 1
		while #notes > 0 do
			heard(table.remove(notes, 1))
		end
		if S.st == 0 then
			S.wait = S.wait or wait_new()
			S.wait -= dealing and dgm or 0
			if S.wait <= 0 and S.play >= C.first_hours * 3600 then
				if not pick() then
					S.wait = C.retry_days * 1440
				end
				urgent = true
			end
		else
			active(tick, dgm, posted, dealing)
			if n % 5 == 0 then
				tell_street()
			end
		end
		if urgent or n - saved_at >= 300 then
			save()
		end
	end

	local function sold(c, price)
		if S.st ~= 1 or c == nil then
			return
		end
		if table.find(S.who, c.who) then
			S.won += 1
			a.log(TAG .. "a sale to " .. c.who .. " (" .. S.won .. " of " .. C.match .. ")")
			if S.won >= C.match then
				a.say(c.who .. ": " .. S.name .. " quit coming round. Nobody was buying off him. You got it back.")
				finish("you out-sold him")
			elseif S.told and price == ask[c.who] then
				a.say(c.who .. ": bet. Same as " .. S.name .. ", and yours hits harder.")
			end
			urgent = true
		elseif not S.told and #S.who > 0 and S.since >= C.tell_after * 60 then
			local near = c.hx ~= nil and (c.hx - S.cx) ^ 2 + (c.hy - S.cy) ^ 2 <= C.tell_near ^ 2
			if near or D.int(1, C.tell_far) == 1 then
				tell(c)
			end
		end
	end

	local function offer(o)
		if S.st ~= 1 or not S.told or type(o) ~= "table" or o.c == nil or not table.find(S.who, o.c.who) then
			return
		end
		local p = o.price * C.under
		local s = p < 20 and 1 or p < 200 and 5 or p < 1000 and 10 or p < 5000 and 50 or 100
		o.price = math.max(1, math.floor(p / s + 0.5) * s)
		o.line = string.format(ASKS[D.int(1, #ASKS)], o.what, o.price, S.name)
		ask[o.c.who] = o.price
		nx[o.c.who] = (S.tick or 0) + D.int(C.ask_gap[1], C.ask_gap[2]) * TPS
		a.log(TAG .. o.c.who .. " asks " .. S.name .. "'s price: $" .. o.price)
	end

	pcall(vise.events.on, "drug_poach", function(text)
		if type(text) == "string" and #notes < 8 and (string.sub(text, 1, 5) == "spot|" or string.sub(text, 1, 4) == "veto" or string.sub(text, 1, 4) == "end|") then
			table.insert(notes, text)
		end
	end)

	-- A fault in here must not stop the orders: said once, then this stays out of the way.
	local function guard(fn)
		return function(...)
			if failed then
				return
			end
			local ok, e = pcall(fn, ...)
			if not ok then
				failed = true
				a.log(TAG .. "stopped: " .. tostring(e))
			end
		end
	end
	return { step = guard(step), sold = guard(sold), offer = guard(offer) }
end

-- ---- The street (lib\drug_turf.luau) ---------------------------------------------------------
function M.street(api, RV, T, TC)
	if not CONFIG.on then
		return false
	end
	local C, N = CONFIG, api.call
	local TAG, ASK = "drug_turf: poach: ", "drug_dealer: "
	local D = dice()
	local P = { row = "" }
	local A = nil           -- the man: what drug_orders.luau says, and what is worked out from it
	local note, info, done, heard_at, n, failed = nil, false, nil, 0, 0, false
	-- made: the plugin has him standing; hot: he fights; stare: seconds you have been in his face
	local made, made_n, hot, hot_n, stare, cool, cust, cust_n = false, 0, false, 0, 0, 0, 0, 0

	local function say(text)
		api.log("drug_turf: " .. text)
		pcall(vise.events.emit, "drug_state", "M|" .. text)
	end
	local function down(key)
		local ok, v = pcall(api.key, key)
		return ok and v == true
	end
	local function block_at(x, y)
		for _, t in T.list do
			if not t.void and math.abs(x - t.x) <= t.s / 2 and math.abs(y - t.y) <= t.s / 2 then
				return t
			end
		end
		return nil
	end
	local function ground(x, y, z, r)
		local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, r, 3)
		if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and not (gx == 0 and gy == 0) then
			return gx, gy, gz
		end
		return nil
	end
	local function outdoors(x, y, z)
		local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
		return not (type(inside) == "number" and inside ~= 0)
	end

	local function unmake()
		if made then
			api.log(ASK .. "CUST F")
		end
		made, hot, hot_n, stare, cust_n = false, false, 0, 0, 0
	end

	-- Who he is goes by his number, so he is the same man after a restart.
	local function derive()
		local DL = type(TC.dealer) == "table" and TC.dealer or {}
		local t = block_at(A.sx, A.sy)
		local G = t and t.gang ~= 0 and TC.rival.gangs[t.gang] or nil
		local odds, r1, r2 = DL.men_odds or { 100, 0, 0 }, A.seed % 100 + 1, (A.seed // 100) % 100 + 1
		A.men = not G and 0 or math.min(r1 <= odds[1] and 0 or r1 <= odds[1] + odds[2] and 1 or 2, DL.men or 0)
		A.brave = r2 > ((DL.give_up or {})[A.men + 1] or 0)
		A.models = G and G.models or DL.models or TC.rival.gangs[1].models
		A.model = A.models[(A.seed // 10000) % #A.models + 1]
		A.gang = G and G.name or nil
		A.face = math.floor(math.abs(A.sx) * 7 + math.abs(A.sy) * 13) % 360
		api.log(TAG .. string.format("%s at %.1f %.1f: %s, %d men, %s", A.name, A.sx, A.sy, A.gang or "on his own account", A.men,
			A.brave and "a brave one" or "gives it up"))
	end

	local function read(text)
		local f = string.split(text, "|")
		if f[1] == "off" then
			unmake()
			A = nil
			return
		end
		local seed = tonumber(f[5])
		if f[1] ~= "at" or seed == nil or seed == done or not (tonumber(f[2]) and tonumber(f[3]) and tonumber(f[4])) then
			return
		end
		if A == nil or A.seed ~= seed then
			unmake()
			A = { seed = seed, safe_n = 0 }
			cool = 0
		end
		A.cx, A.cy, A.cz, A.name, A.told = tonumber(f[2]), tonumber(f[3]), tonumber(f[4]), f[6] or "?", f[7] == "1"
		local who = string.split(f[12] or "", ",")
		A.who = (f[12] or "") == "" and "" or (" " .. names_of(who) .. (#who > 1 and " buy" or " buys") .. " off him.")
		if A.sx == nil and tonumber(f[8]) and tonumber(f[9]) and tonumber(f[10]) then
			A.sx, A.sy, A.sz = tonumber(f[8]), tonumber(f[9]), tonumber(f[10])
			derive()
		end
		heard_at = n
	end

	local function over(how)
		unmake()
		pcall(vise.events.emit, "drug_poach", "end|" .. how .. "|" .. A.seed)
		api.log(TAG .. A.name .. " is done here (" .. how .. ")")
		done, A = A.seed, nil
	end

	-- His spot: walkable ground out of doors, off the road, a little way from the middle of their
	-- part of town and not where you would see him appear.
	local function look()
		for _ = 1, 4 do
			local a, r = D.roll() * 2 * math.pi, C.spot[1] + D.roll() * (C.spot[2] - C.spot[1])
			local x, y, z = ground(A.cx + math.sin(a) * r, A.cy + math.cos(a) * r, A.cz, 30.0)
			local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x or 0, y or 0, z or 0)
			if x and outdoors(x, y, z) and not (ok and road == true) and (x - A.cx) ^ 2 + (y - A.cy) ^ 2 < (C.spot[2] * 1.5) ^ 2
				and (x - RV.x) ^ 2 + (y - RV.y) ^ 2 > C.clear ^ 2 then
				A.sx, A.sy, A.sz = x, y, z
				derive()
				local t = block_at(x, y)
				pcall(vise.events.emit, "drug_poach", string.format("spot|%.2f|%.2f|%.2f|%s|%d", x, y, z, t and t.name or "", A.seed))
				return
			end
		end
	end

	-- What he held is yours: the drugs go where a robbed dealer's go, the cash as room allows.
	local function loot()
		local R = TC.rival
		local g, what, said = {}, {}, {}
		for _ = 1, C.kinds do
			local i = R.drugs[D.int(1, #R.drugs)]
			g[i] = (g[i] or 0) + D.int(C.grams[1], C.grams[2])
		end
		for i = 1, #R.drug_names do
			if g[i] then
				pcall(vise.events.emit, "drug_heat", "back|" .. g[i] .. "|" .. R.drug_names[i])
				table.insert(what, g[i] .. " g " .. R.drug_names[i])
				table.insert(said, R.drug_names[i])
			end
		end
		local cash = D.int(C.cash[1] // 10, C.cash[2] // 10) * 10
		pcall(vise.events.emit, "drug_aside", tostring(cash))
		table.insert(what, "$" .. cash)
		api.log(TAG .. "robbed " .. A.name .. ": " .. table.concat(what, ", "))
		table.insert(said, "his cash")
		return names_of(said)
	end

	-- Are you in his face: on foot, locked on to someone at his spot, nothing in your hand?
	local function facing(ped)
		local okf, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
		local out = buffer.create(16)
		local okt, found = pcall(N, "PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,i32,b->b", 0, out, 0, true)
		local h = buffer.tostring(out)
		if not (okf and foot == true and okt and found == true and api.valid(h)) then
			return false
		end
		local okc, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		if not okc or type(x) ~= "number" or type(y) ~= "number" or (x - A.sx) ^ 2 + (y - A.sy) ^ 2 > C.at ^ 2 then
			return false
		end
		local w = buffer.create(8)
		buffer.writeu32(w, 0, 0)
		local okw = pcall(N, "WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", ped, w, 0, false)
		local held = buffer.readu32(w, 0)
		return not (okw and held ~= 0 and held ~= 0x5595784F)      -- (0x5595784F: bare hands, as drug-inv.asi has it)
	end

	-- A buyer walks up to him now and then (lib\drug_turf.luau's way for a tip's dealer).
	local function buyer()
		local DL, DE = type(TC.dealer) == "table" and TC.dealer or {}, TC.deals
		if not C.cust or type(DE) ~= "table" or not DE.on or not down(0xED) or n < cust or down(0xC1) or down(0xC2) then
			return
		end
		cust = n + 3
		local near = DL.cust_near or { 13, 17 }
		local from = cust_n == 0 and near or DE.from
		local a = math.rad((360 - A.face) % 360 + (cust_n == 0 and 0 or D.int(-70, 70)))
		local far = from[1] + D.roll() * (from[2] - from[1])
		local x, y, z = ground(A.sx + math.sin(a) * far, A.sy + math.cos(a) * far, A.sz, 8.0)
		if x and (x - RV.x) ^ 2 + (y - RV.y) ^ 2 > DE.clear ^ 2 and (x - A.sx) ^ 2 + (y - A.sy) ^ 2 > (near[1] - 3) ^ 2 and outdoors(x, y, z) then
			local every = DL.cust_every or { 14, 30 }
			cust_n += 1
			cust = n + D.int(every[1], every[2])
			api.log(string.format("%sCUST b 4 %.2f %.2f %.2f %d %s d 0", ASK, x, y, z + 1,
				math.floor(math.deg(math.atan2(-(A.sx - x), A.sy - y))) % 360, DE.buyers[D.int(1, #DE.buyers)]))
		end
	end

	local function step(ped)
		n += 1
		D.seed(n * 7919 + math.abs(RV.x) * 1000 + math.abs(RV.y) * 3571)
		if note ~= nil then
			local text = note
			note = nil
			read(text)
		end
		if A ~= nil and n - heard_at > 25 then      -- drug_orders.luau has gone silent
			unmake()
			A = nil
		end
		if A == nil then
			P.row, info = "", false
			return
		end
		-- a block you hold, a corner crew of yours on it: not his to work
		if n >= A.safe_n then
			A.safe_n = n + 10
			local t = block_at(A.sx or A.cx, A.sy or A.cy)
			local crew = false
			for _, c in RV.corners do
				crew = crew or (t ~= nil and t.gang == 0 and math.abs(c.x - t.x) <= t.s / 2 and math.abs(c.y - t.y) <= t.s / 2)
			end
			if crew and not A.told then
				pcall(vise.events.emit, "drug_poach", "veto|" .. A.seed)
				api.log(TAG .. t.name .. " is yours, with a crew on it: nobody undercuts you there")
				done, A, P.row = A.seed, nil, ""
				return
			elseif crew then
				say(A.name .. " saw your crew working " .. t.name .. " and moved on.")
				return over("your crew holds the block")
			end
		end
		if A.sx == nil then
			if (A.cx - RV.x) ^ 2 + (A.cy - RV.y) ^ 2 < C.find ^ 2 then
				look()
			end
			if A.sx == nil then
				P.row = A.told and ("|#" .. C.row .. ", " .. A.name .. ":" .. math.floor(math.sqrt((A.cx - RV.x) ^ 2 + (A.cy - RV.y) ^ 2)) // 10 * 10 .. ":2:pch") or ""
				if info then
					info = false
					say(string.format("%s works somewhere %s of you, %s.%s", A.name, compass(A.cx - RV.x, A.cy - RV.y), C.hours_words, A.who))
				end
				return
			end
		end
		local d = math.sqrt((A.sx - RV.x) ^ 2 + (A.sy - RV.y) ^ 2)
		local okh, hr = pcall(N, "CLOCK::GET_CLOCK_HOURS", "->i32")
		local open = not okh or type(hr) ~= "number" or (C.hours[1] <= C.hours[2] and hr >= C.hours[1] and hr < C.hours[2])
			or (C.hours[1] > C.hours[2] and (hr >= C.hours[1] or hr < C.hours[2]))
		P.row = A.told and ("|#" .. C.row .. ", " .. A.name .. ":" .. math.floor(d) // 10 * 10 .. ":2:pch") or ""
		if info then
			info = false
			local t = block_at(A.sx, A.sy)
			say(string.format("%s works %s, %s of you, %s.%s%s", A.name, t and t.name or "a corner",
				compass(A.sx - RV.x, A.sy - RV.y), C.hours_words, open and "" or " Not out right now.", A.who))
		end
		-- the plugin has one dealer: a tip's dealer near you goes first
		local dl, range = RV.dl, type(TC.dealer) == "table" and TC.dealer.range or 110
		local taken = dl ~= nil and (dl.made == true or (dl.d or math.huge) < range + 60)
		if taken or not down(0xB9) then
			unmake()
			return
		end
		if made and hot then
			hot_n += 1
			local okd, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h,b->b", ped, false)
			if okd and dead == true then
				api.log(TAG .. "you went down: " .. A.name .. " keeps the block")
				unmake()
				cool = n + C.died_back
				return
			end
		end
		if made and made_n + 3 <= n and down(0xC1) then
			say("You took " .. loot() .. " off " .. A.name .. ". He is done on that block.")
			return over("robbed")
		elseif made and hot and (d > C.range + 60 or (hot_n >= C.fight and d > 25) or hot_n >= C.fight * 3) then
			say(A.name .. " is off the block. He won't be back.")
			return over("run off in a fight")
		elseif made and d > C.range + 60 then
			unmake()
		elseif made and not hot and not open then
			api.log(TAG .. A.name .. " calls it a night")
			unmake()
		elseif d < C.range and (open or hot) and n >= cool then
			if not made or n % 15 == 7 then
				if not made then
					made_n, cust, cust_n = n, n + 6, 0
					api.log(TAG .. A.name .. " is out on his spot")
				end
				made = true
				api.log(ASK .. string.format("CUST I %.2f %.2f %.2f %d %s 2 %d %d %s %s", A.sx, A.sy, A.sz + 1, A.face, A.model,
					A.brave and 1 or 0, A.men, A.models[A.face % #A.models + 1], A.models[(A.face + 1) % #A.models + 1]))
			end
			if made_n + 3 <= n and down(0xC2) and not hot then
				hot, hot_n, stare = true, 0, 0
				say(A.men > 0 and (A.name .. " and his boys are not giving up the block: they draw on you.") or (A.name .. " is not giving up the block: he draws on you."))
			elseif not hot and d < C.face and facing(ped) then
				stare += 1
				if stare >= C.stare and not A.brave then
					say(A.name .. ": \"Aight, aight. It's yours.\" He packs up and walks.")
					return over("pushed off")
				end
			else
				stare = 0
			end
			if not hot then
				buyer()
			end
		end
	end

	pcall(vise.events.on, "drug_poach", function(text)
		if type(text) == "string" and (string.sub(text, 1, 3) == "at|" or string.sub(text, 1, 3) == "off") then
			note = text
		end
	end)
	pcall(vise.events.on, "drug_cmd", function(text)
		if text == "p|pch" then
			info = true
		end
	end)

	P.step = function(ped)
		if failed then
			return
		end
		local ok, e = pcall(step, ped)
		if not ok then
			failed, P.row = true, ""
			api.log(TAG .. "stopped: " .. tostring(e))
		end
	end
	return P
end

return M
