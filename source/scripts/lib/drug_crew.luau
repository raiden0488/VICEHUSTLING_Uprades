-- Drug Dealer: the people who work for you (a VISE Luau module in scripts\lib, GTA VI 1.0.2.1).
-- Script set 237. drug_cook.luau (the cooks and the grower of a drug lab) and drug_plug.luau
-- (the man who runs each corner, your bodyguards) each load their own copy and keep their own
-- people in their own save ("crew", "crew_day").
--
-- Everybody has a name and a little character: how steady he is (0 to 100). Nothing here is a
-- flat roll of the dice: what a man does follows from how he is run, counted once a game day.
--   A cook or a grower:
--     - worked a day: one more day on. More than `tired_days` on without a break (the Workers
--       list's "Give the workers a break", `break_minutes` game minutes of it): he is tired,
--       and every tired day is a point against you.
--     - BuckMe short for his restock that day (he is paid late): `late_pts` points against you.
--     - the points reach his limit (`slip_at`, more for a steady man): he slips. Tired: his
--       next batch is weak (`weak_part` of it is not the drug: the stash's purity, set 218).
--       Paid late: he helps himself (`dip_part` of a batch is missing when you collect).
--     - a day worked, paid and not tired: a good day. After `favour_days` or so of them he does
--       you a favour: the batch on the stove is done now (the grower: `grower_extra` grams
--       more), or, while your heat is at `warn_heat`, a word about a car outside.
--     - while your heat is up (`risk` by heat level, twice that for a man who is tired, sloppy
--       or paid late) his risk of being picked up builds; over his limit he is locked up and
--       makes nothing. The Workers list then has "Lawyer for <name>" (`bail` dollars, BuckMe)
--       and "Replace <name>": the new man is green for `green_days` (a cook: slower).
--   A corner's lead: every day your cash is left with him beyond `hold_days` counts against
--     you (he gets sloppy: `lead_heat` heat); a day with something to sell and the cash
--     collected in time is a good one (a little extra in the count, or the word about a car). Locked
--     up: the corner misses every `lead_gone`th sale until the lawyer is paid ("Corner <n>"
--     in the app, picked twice) or, after `lead_leave_days`, the crew puts a green man up.
--   Bodyguards have a name only.
-- For a player who gives a break now and then and keeps BuckMe filled, a game day's output is
-- about what it was: the break costs about what the favours give.
-- on = false: nothing here does anything and nothing is saved; both scripts are as before.
local M = {}
local CONFIG = {
	on = true,
	names = { "Deon", "Rico", "Malik", "Tavo", "Marcus", "Andre", "Luis", "Trey", "Jamal", "Omar", "Nico", "Dre",
		"Manny", "Cruz", "Benji", "Kofi", "Hector", "Leon", "Chino", "Ray", "Tyrell", "Junior", "Smoke", "Papo" },
	steady = { 40, 70 },       -- a hired man starts between these
	steady_new = { 30, 50 },   -- a replacement
	solid = 70,                -- from here he is "solid": one more day before he tires, a higher limit
	steady_up = 1,             -- a good day
	steady_down = 6,           -- a slip
	steady_bail = 15,          -- you paid his lawyer
	day_work = 20,             -- seconds at work that make a game day a day worked
	tired_days = 5,            -- days on without a break before he is tired
	break_minutes = 180,       -- game minutes on a break that rest him
	real_minute = 2,           -- seconds a game minute is taken for when the game's clock cannot be read
	late_pts = 2,              -- points against you for a day he was paid late (a tired day: 1)
	slip_at = 2,               -- points at which he slips (+1 solid, +0 or 1 by the man)
	favour_days = 5,           -- good days before a favour (+0 to 2 by the man)
	sloppy_days = 2,           -- days the list says "sloppy" after a slip
	weak_part = 0.25,          -- how much of a weak batch is not the drug
	dip_part = 0.15,           -- how much of a batch he takes when he helps himself
	grower_extra = 14,         -- grams more from a grower's favour
	green_days = 3,            -- a replacement is green this long
	green_slow = 0.25,         -- a green cook's batch takes this much longer (part of the time lost)
	warn_heat = 3,             -- heat level (3 = HOT) from which a favour is the word about a car
	risk = { 0, 0, 4, 10 },    -- what a day at each heat level adds to a man's risk
	risk_sloppy = 2,           -- times that for a man who is tired, sloppy or paid late
	risk_at = { 60, 140 },     -- his limit is between these
	bail = 5000,               -- the lawyer, for one man
	confirm = 10,              -- seconds in which the app's row picked again pays the lawyer
	hold_days = 3,             -- a corner: days your cash may wait with the lead
	lead_heat = 2,             -- heat when a lead gets sloppy
	lead_extra = 150,          -- dollars a lead's favour puts into the corner's cash
	lead_gone = 2,             -- his corner misses every this-many-th sale while he is locked up
	lead_green = 4,            -- ... and a green lead's corner every this-many-th
	lead_leave_days = 2,       -- days locked up before the crew puts a new man up
}
M.CONFIG = CONFIG

local E = nil              -- what the loading script gave: tag, N, say, sv_get, sv_set and its own extras
local P = {}               -- the people, by id
local day, last_min = nil, nil
local heat = 1             -- your heat level as drug_dealer.luau says it (1 to 4)
local sec = 0              -- steps counted (one a second)
local dirty = false
local bail_p, bail_until = nil, -1      -- drug_plug.luau: the lead whose lawyer is being paid; the row counts again until

local FIELDS = { "st", "on", "g", "gl", "w", "gat", "wat", "grn", "inside", "weak", "dip", "sl", "x", "xat", "cash" }

local function live()
	return CONFIG.on == true and E ~= nil
end

local function log(text)
	vise.log(E.tag .. "crew: " .. text)
end

local function between(a)
	return math.random(a[1], a[2])
end

local function limits(p)
	p.gat = CONFIG.slip_at + (p.st >= CONFIG.solid and 1 or 0) + math.random(0, 1)
	p.wat = CONFIG.favour_days + math.random(0, 2)
end

local function person(id, green)
	local taken = {}
	for _, o in P do
		taken[o.name] = true
	end
	local free = {}
	for _, n in CONFIG.names do
		if not taken[n] then
			table.insert(free, n)
		end
	end
	local list = #free > 0 and free or CONFIG.names
	local p = { id = id, name = list[math.random(#list)], st = between(green and CONFIG.steady_new or CONFIG.steady),
		on = 0, g = 0, gl = 0, w = 0, gat = 0, wat = 0, grn = green and CONFIG.green_days or 0, inside = 0, weak = 0, dip = 0,
		sl = 0, x = 0, xat = between(CONFIG.risk_at), cash = 0, wk = 0, rs = 0, late = false, told = false, n = 0 }
	limits(p)
	P[id] = p
	dirty = true
	return p
end

local function save()
	local parts = {}
	for id, p in P do
		local f = { id, p.name }
		for _, k in FIELDS do
			table.insert(f, tostring(math.floor(p[k] or 0)))
		end
		table.insert(parts, table.concat(f, ";"))
	end
	table.sort(parts)
	pcall(E.sv_set, "crew", table.concat(parts, "|"))
	dirty = false
end

local function load()
	local ok, text = pcall(E.sv_get, "crew")
	if ok and type(text) == "string" then
		for _, one in string.split(text, "|") do
			local f = string.split(one, ";")
			if f[1] ~= nil and f[1] ~= "" and f[2] ~= nil and f[2] ~= "" then
				local p = { id = f[1], name = f[2], wk = 0, rs = 0, late = false, told = false, n = 0 }
				for i, k in FIELDS do
					p[k] = tonumber(f[i + 2]) or 0
				end
				p.st = math.clamp(p.st, 0, 100)
				if p.gat < 1 or p.wat < 1 then
					limits(p)
				end
				if p.xat < 1 then
					p.xat = between(CONFIG.risk_at)
				end
				P[p.id] = p
			end
		end
	end
	local ok2, d = pcall(E.sv_get, "crew_day")
	day = ok2 and type(d) == "number" and d > 0 and d or nil
end

local function clock(name)
	local ok, n = pcall(E.N, "CLOCK::" .. name, "->i32")
	if ok and type(n) == "number" and n >= 0 then
		return n
	end
	return nil
end

-- True once when the in-game date has changed since the last look.
local function day_turned()
	local y, m, d = clock("GET_CLOCK_YEAR"), clock("GET_CLOCK_MONTH"), clock("GET_CLOCK_DAY_OF_MONTH")
	if y == nil or m == nil or d == nil then
		return false
	end
	local now = y * 10000 + m * 100 + d
	if now == day then
		return false
	end
	local first = day == nil
	day = now
	pcall(E.sv_set, "crew_day", now)
	return not first
end

-- Game minutes gone by since the last look (a jump of half a day or more is a load, not time).
local function minutes_step()
	local h, m = clock("GET_CLOCK_HOURS"), clock("GET_CLOCK_MINUTES")
	if h == nil or m == nil then
		return 1 / CONFIG.real_minute
	end
	local now = h * 60 + m
	local d = last_min ~= nil and (now - last_min) % 1440 or 0
	last_min = now
	return d <= 720 and d or 0
end

local function anyone_inside()
	for _, p in P do
		if p.inside > 0 then
			return true
		end
	end
	return false
end

-- One word about him, six letters at most.
local function word(p)
	if p.inside > 0 then
		return "inside"
	elseif p.grn > 0 then
		return "green"
	elseif p.sl > 0 then
		return "sloppy"
	elseif p.gl > 0 or p.late or (p.told and string.sub(p.id, 1, 1) == "c") then
		return "sore"
	elseif p.told or p.g > 0 then
		return "tired"
	end
	return p.st >= CONFIG.solid and "solid" or "steady"
end

-- A day's risk of being picked up; true when he is over his limit (and nobody else is locked up).
local function risk(p, rough)
	local r = CONFIG.risk[heat] or 0
	if r <= 0 then
		return false
	end
	p.x += r * (rough and CONFIG.risk_sloppy or 1)
	if p.x < p.xat or anyone_inside() then
		return false
	end
	p.x, p.xat = 0, between(CONFIG.risk_at)
	p.inside = 1
	return true
end

-- The points against you are over his limit: he slips. True: because he was paid late.
local function slip(p)
	local late = p.gl * 2 >= p.g
	p.g = math.max(0, p.g - p.gat)
	p.gl = late and 0 or math.min(p.gl, p.g)
	p.st = math.max(0, p.st - CONFIG.steady_down)
	p.sl, p.w = CONFIG.sloppy_days, 0
	limits(p)
	return late
end

pcall(vise.events.on, "drug_state", function(text)
	if type(text) == "string" and string.sub(text, 1, 2) == "H|" then
		local t = tonumber(string.match(text, "^H|%d+|(%d)"))
		if t ~= nil then
			heat = math.clamp(t, 1, 4)
		end
	end
end)

-- env: tag, N, say, sv_get, sv_set; drug_cook.luau also: most (batches a cook holds), secs (a
-- batch's seconds), drug(w), tell() (the growers are told again), touch() (the workers changed).
function M.start(env)
	if CONFIG.on ~= true or type(env) ~= "table" then
		return
	end
	E = env
	load()
end

-- ---- drug_cook.luau: the cooks and the grower -----------------------------------------------
local function wid(w)
	return tostring(w.k) .. "," .. tostring(w.g)
end

local function who(w)
	return P[wid(w)] or person(wid(w), false)
end

local function lock(w)
	if not w.rest then
		w.rest = true
		E.touch()
		if w.g == "grow" then
			E.tell()
		end
	end
end

local function cook_day(w, p)
	if p.inside > 0 then
		p.inside += 1
		return
	end
	local worked, late = p.wk >= CONFIG.day_work, p.late
	p.wk, p.late = 0, false
	p.grn = math.max(0, p.grn - 1)
	p.sl = math.max(0, p.sl - 1)
	if worked then
		p.on += 1
	end
	local tired = p.on > CONFIG.tired_days + (p.st >= CONFIG.solid and 1 or 0)
	if late then
		p.g += CONFIG.late_pts
		p.gl += CONFIG.late_pts
	end
	if tired then
		p.g += 1
		if not p.told then
			p.told = true
			log(p.name .. " is tired (" .. p.on .. " days on)")
			E.say(p.name .. " hasn't had a day off in a while. He's dragging.")
		end
	end
	if worked and not late and not tired then
		p.w += 1
		p.st = math.min(100, p.st + CONFIG.steady_up)
	end
	p.g = math.min(p.g, p.gat + CONFIG.late_pts)
	if p.g >= p.gat and p.sl < 1 then      -- (not again while he is still "sloppy" from the last time)
		if slip(p) then
			p.dip += 1
			log(p.name .. " helps himself (paid late)")
		else
			p.weak += 1
			log(p.name .. " is sloppy: a weak batch")
			E.say(w.g == "grow" and (p.name .. "'s been cutting corners at the pots. That crop came in rough.")
				or (p.name .. " is worn out. His last cook came out weak."))
		end
	elseif p.w >= p.wat then
		if heat >= CONFIG.warn_heat then
			p.w = 0
			limits(p)
			log(p.name .. " warns you about a car")
			E.say(p.name .. ": same grey car rolled past the lab twice today. Might be nothing.")
		elseif w.g == "grow" then
			if not w.rest then
				p.w = 0
				limits(p)
				w.held += CONFIG.grower_extra
				E.touch()
				log(p.name .. " got more off the plants")
				E.say(p.name .. " trimmed it tight. A little more Weed came off the plants.")
			end
		elseif w.stock and not w.rest and not w.away and w.held < E.most and (w.t or 0) < E.secs then
			p.w = 0
			limits(p)
			w.t = E.secs
			E.touch()
			log(p.name .. " finishes early")
			E.say(p.name .. " stayed on late. The " .. E.drug(w) .. " is done early.")
		end
	end
	if worked and risk(p, tired or late or p.sl > 0) then
		lock(w)
		log(p.name .. " is locked up")
		E.say(p.name .. " got picked up leaving the lab. A lawyer gets him out, or you put a new man on.")
	end
end

-- Once a second (drug_cook.luau's work_step, before the batches are counted). quiet: drug_map's
-- mission check, asked when a day turns.
function M.cook_step(workers, dt, quiet)
	if not live() then
		return
	end
	sec += 1
	local seen = {}
	local gm = minutes_step()
	dt = (type(dt) == "number" and dt > 0 and dt < 600) and dt or 0
	for _, w in workers do
		local p = who(w)
		seen[p.id] = true
		if p.inside > 0 then
			lock(w)
		else
			local working = not w.rest and not w.away and not w.broke and (w.g == "grow" or w.held < E.most)
			if working then
				p.wk += dt
			end
			p.late = p.late or w.broke == true
			if w.rest then
				p.rs += gm
				if p.rs >= CONFIG.break_minutes and (p.on > 0 or p.g > 0 or p.told) then
					p.on, p.told, p.rs = 0, false, 0
					p.g = math.max(0, p.g - 1)
					p.gl = math.min(p.gl, p.g)
					dirty = true
					log(p.name .. " is rested")
				end
			else
				p.rs = 0
			end
			if p.grn > 0 and working and w.g ~= "grow" and w.stock then      -- a green cook is slower
				w.t = math.max(0, (w.t or 0) - dt * CONFIG.green_slow)
			end
		end
	end
	for id in P do
		if not seen[id] then      -- let go
			P[id] = nil
			dirty = true
		end
	end
	if day_turned() then
		dirty = true
		if not (type(quiet) == "function" and quiet()) then      -- (a story mission: the day passes, nothing happens)
			for _, w in workers do
				cook_day(w, who(w))
			end
		end
	end
	if dirty then
		save()
	end
end

-- A man who is locked up stays off work whatever the break row did.
function M.hold(workers)
	if not live() then
		return
	end
	for _, w in workers do
		local p = P[wid(w)]
		if p ~= nil and p.inside > 0 then
			w.rest = true
		end
	end
end

-- The break row counts those who can work: not the man who is locked up.
function M.count(workers, k, staff, resting)
	if not live() then
		return staff, resting
	end
	for _, w in workers do
		local p = P[wid(w)]
		if w.k == k and p ~= nil and p.inside > 0 then
			staff -= 1
			resting -= w.rest and 1 or 0
		end
	end
	return staff, resting
end

-- The Workers list: the row just added for worker w (his own row, or his "Let ... go" row).
function M.rows(out, map, w, what)
	if not live() then
		return
	end
	local p, a = who(w), map[#out]
	if a == nil then
		return
	elseif a[1] == "make" then
		if p.inside > 0 then
			out[#out] = "Lawyer for " .. p.name .. " $" .. CONFIG.bail
			map[#out] = { "bail", w }
		else
			out[#out] = p.name .. ", " .. word(p) .. ", " .. what
		end
	elseif a[1] == "go" then
		if p.inside > 0 then
			out[#out] = "Replace " .. p.name
			map[#out] = { "swap", w }
		else
			out[#out] = "Let " .. p.name .. " go"
		end
	end
end

-- "Pill press cook" -> "Pill press cook Deon" (several growers stay "growers").
function M.title(w, base)
	if not live() or base == "growers" then
		return base
	end
	local p = P[wid(w)]
	return p ~= nil and (base .. " " .. p.name) or base
end

-- A row of the Workers list picked ("bail": pay(job, dollars) asks BuckMe; "swap"). True: the
-- list is to be sent again.
function M.pick(a, pay, k)
	if not live() or a[2] == nil then
		return false
	end
	local w = a[2]
	local p = who(w)
	if p.inside < 1 then
		return true
	elseif a[1] == "bail" then
		pay({ act = "bail", k = k, w = w }, CONFIG.bail)
		return false
	end
	local old = p.name
	P[p.id] = nil
	local new = person(p.id, true)
	w.rest, w.t = false, 0
	E.touch()
	if w.g == "grow" then
		E.tell()
	end
	save()
	log(old .. " is left inside, " .. new.name .. " takes his place")
	E.say(old .. " is on his own. " .. new.name .. " takes his place. He's green, give him a few days.")
	return true
end

-- The lawyer is paid: he is back.
function M.bailed(w)
	if not live() or w == nil then
		return
	end
	local p = who(w)
	p.inside, p.on, p.told = 0, 0, false
	p.st = math.min(100, p.st + CONFIG.steady_bail)
	w.rest = false
	E.touch()
	if w.g == "grow" then
		E.tell()
	end
	save()
	log(p.name .. " is out (the lawyer was paid)")
	E.say(p.name .. " is out and back at work. He won't forget who paid.")
end

-- What worker w made is collected (h: the lot on its way to you, grams; w.held still as it was).
function M.collected(w, h)
	if not live() or h == nil or (h.grams or 0) < 1 then
		return
	end
	local p = P[wid(w)]
	if p == nil or (p.dip < 1 and p.weak < 1) then
		return
	end
	local unit = w.g == "grow" and 28 or h.grams / math.max(1, w.held)
	if p.dip > 0 then
		local g = math.floor(math.min(p.dip * unit, h.grams) * CONFIG.dip_part)
		p.dip = 0
		if g > 0 and g < h.grams then
			h.grams -= g
			log(p.name .. " kept " .. g .. " of the " .. h.drug)
			E.say("The count on " .. p.name .. "'s " .. h.drug .. " is light. He's been helping himself.")
		end
	end
	if p.weak > 0 then
		h.weak = math.floor(math.min(p.weak * unit, h.grams) * CONFIG.weak_part)
		p.weak = 0
	end
	save()
end

-- The lot goes to you now: what is weak in it is told to drug_dealer.luau, which counts that
-- much of what comes into the stash on you next as cut (set 218's "<drug>=<n>|cut").
function M.handed(h)
	if not live() or (h.weak or 0) < 1 then
		return
	end
	pcall(vise.events.emit, "drug_give", h.drug .. "=" .. h.weak .. "|cut")
	pcall(vise.events.emit, "drug_give", h.drug .. "=-" .. h.weak)
	log("a weak lot of " .. h.drug .. ": " .. h.weak .. " of " .. h.grams .. " is not the drug")
	h.weak = nil
end

-- ---- drug_plug.luau: the corners' leads and your bodyguards ----------------------------------
local function cid(c)
	return string.format("c%.0f_%.0f", c.x, c.y)
end

local function lead_day(i, c, p)
	if p.inside > 0 then
		p.inside += 1
		if p.inside > CONFIG.lead_leave_days + 1 then
			local old = p.name
			P[p.id] = nil
			local new = person(p.id, true)
			new.cash = c.cash
			log(old .. " is left inside, " .. new.name .. " runs corner " .. i)
			E.say("Corner " .. i .. ": the crew put " .. new.name .. " out front. " .. old .. " is on his own. The new man is green.")
		end
		return
	end
	p.grn = math.max(0, p.grn - 1)
	p.sl = math.max(0, p.sl - 1)
	local dry = c.sum == 0
	local sat = c.cash > 0 and c.cash >= p.cash
	p.cash = c.cash
	p.on = sat and p.on + 1 or 0
	local holding = p.on > CONFIG.hold_days + (p.st >= CONFIG.solid and 1 or 0)
	if holding then
		p.g += 1
		if not p.told then
			p.told = true
			log(p.name .. " has held corner " .. i .. "'s cash for " .. p.on .. " days")
			E.say(p.name .. " on corner " .. i .. " has been sitting on your money for days. He wants it gone.")
		end
	else
		p.told = false
	end
	if not dry and not holding then
		p.w += 1
		p.st = math.min(100, p.st + CONFIG.steady_up)
	end
	p.g = math.min(p.g, p.gat + CONFIG.late_pts)
	if p.g >= p.gat and p.sl < 1 then
		slip(p)
		pcall(vise.events.emit, "drug_heat", "add|" .. CONFIG.lead_heat .. "|a sloppy corner")
		log(p.name .. " is sloppy on corner " .. i .. " (heat)")
		E.say(p.name .. " got sloppy on corner " .. i .. ": serving anybody, out in the open. That brings eyes.")
	elseif p.w >= p.wat then
		p.w = 0
		limits(p)
		if heat >= CONFIG.warn_heat then
			log(p.name .. " warns you about a car at corner " .. i)
			E.say(p.name .. ": unmarked car sat on corner " .. i .. " half the day. Might be nothing.")
		else
			c.cash += CONFIG.lead_extra
			p.cash = c.cash
			log(p.name .. " put $" .. CONFIG.lead_extra .. " more into corner " .. i)
			E.say(p.name .. " moved a little extra on corner " .. i .. ". It's in the count.")
		end
	end
	if not dry and risk(p, holding or p.sl > 0) then
		log(p.name .. " of corner " .. i .. " is locked up")
		E.say(p.name .. " got picked up off corner " .. i .. ". The crew sells slow without him. A lawyer gets him out.")
	end
end

-- Once a second (drug_plug.luau's corner_step).
function M.plug_step(corners, guard, quiet)
	if not live() then
		return
	end
	sec += 1
	local seen = {}
	for _, c in corners do
		local id = cid(c)
		seen[id] = P[id] or person(id, false)
	end
	for k = 1, 5 do
		if type(guard) == "table" and guard.on[k] then
			seen["g" .. k] = P["g" .. k] or person("g" .. k, false)
		end
	end
	for id in P do
		if not seen[id] then
			P[id] = nil
			dirty = true
		end
	end
	if day_turned() then
		dirty = true
		if not (type(quiet) == "function" and quiet()) then      -- (a story mission: the day passes, nothing happens)
			for i, c in corners do
				lead_day(i, c, P[cid(c)] or person(cid(c), false))
			end
		end
	end
	if dirty then
		save()
	end
end

-- A corner's sale is about to be made: true = not this one (its lead is locked up, or green).
function M.plug_idle(c)
	if not live() then
		return false
	end
	local p = P[cid(c)]
	local every = p ~= nil and (p.inside > 0 and CONFIG.lead_gone or p.grn > 0 and CONFIG.lead_green) or nil
	if not every then
		return false
	end
	p.n += 1
	return p.n % every == 0
end

-- The app's "Corner <n>" line: who runs it; with the first, who walks with you.
function M.plug_part(c, text, i, guard)
	if not live() then
		return text
	end
	local p = P[cid(c)]
	if p ~= nil then
		text = (string.gsub(text, "^(Corner %d+)", "%1 (" .. p.name .. ", " .. word(p) .. ")", 1))
	end
	if i == 1 and type(guard) == "table" then
		local with = {}
		for k = 1, 5 do
			if guard.on[k] and P["g" .. k] ~= nil then
				table.insert(with, P["g" .. k].name)
			end
		end
		if #with > 0 then
			text = "With you: " .. table.concat(with, ", ") .. ". " .. text
		end
	end
	return text
end

-- The app's "Corner <n>" row picked. True: a lead is locked up and this was about his lawyer
-- (said what it costs; picked again within `confirm` seconds: pay(dollars) asks for the money).
function M.plug_pick(corners, pay)
	if not live() then
		return false
	end
	for i, c in corners do
		local p = P[cid(c)]
		if p ~= nil and p.inside > 0 then
			if bail_p == p and sec <= bail_until then
				bail_until = -1
				pay(CONFIG.bail)
			else
				bail_p, bail_until = p, sec + CONFIG.confirm
				E.say(p.name .. " from corner " .. i .. " is locked up. The lawyer wants $" .. CONFIG.bail
					.. " to get him out. Pick it again to pay.")
			end
			return true
		end
	end
	return false
end

-- The lawyer's money went.
function M.plug_paid()
	local p = bail_p
	bail_p = nil
	if not live() or p == nil or P[p.id] ~= p then
		return
	end
	p.inside, p.on, p.told = 0, 0, false
	p.st = math.min(100, p.st + CONFIG.steady_bail)
	save()
	log(p.name .. " is out (the lawyer was paid)")
	E.say(p.name .. " is out and back on the corner. He won't forget who paid.")
end

return M
