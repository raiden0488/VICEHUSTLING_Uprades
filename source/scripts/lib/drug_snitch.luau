-- drug_snitch: people on your line get locked up, and some talk (script set 237, "snitch").
--
-- Now and then a customer on your line is arrested. He is taken off the line for some game
-- days (no texts, no walk-ups, not in the app's list) and kept here, saved, until he is out.
-- Another customer tells you. Whether he talks while he is inside follows from his standing
-- with you when he went in: his loyalty, less what he holds against you (every point of
-- loyalty you cost him: cut product he noticed, texts left unanswered, orders that fell
-- through; it wears off slowly with good sales), plus his own nerve (fixed by his name). No
-- dice. If he talks, heat is put on you some days later through drug_dealer.luau's own
-- "drug_heat" event, with no notice saying why; a loyal regular may tell you they were asking
-- about you. When he is out he is on the line again and his next text begins with "I'm out.";
-- one who kept quiet is more loyal than he was.
--
-- drug_orders.luau calls init() once and step() once a second. The line is its table: this lib
-- takes a customer out of it and puts him back, nothing else. Its own random numbers, so the
-- script's are not disturbed. Times are kept as game minutes to go (the script's count of game
-- minutes starts anew at every load).

local S = {}

local CONFIG = {
	on = true,
	test = false,            -- the offline rig only: the "drug_snitch" event ("arrest|<who>")
	day = 1440,              -- game minutes in a game day
	-- Who is arrested, and how often.
	roll_minutes = 180,      -- one look every this many game minutes ...
	need_sale = true,        -- ... and only when you sold something since the last look
	gap_days = 2,            -- game days between two arrests at least
	inside_max = 2,          -- at most this many inside at once
	line_least = 5,          -- nobody is taken from a line shorter than this
	sales_least = 1,         -- he bought from you at least this often
	unit = 0.004,            -- chance at one look for one point of weight
	most = 0.35,             -- and for the whole line at most
	hard = { Cocaine = true, Crack = true, Crystal = true, Percocets = true },
	hard_add = 2,            -- weight on top for a hard drug buyer who buys often ...
	often = 10,              -- ... in full from this many sales
	open_add = 1.5,          -- weight on top for someone you met in the open (a sample in the street)
	heat = { 1, 1.5, 2.5, 4 },   -- times this by your heat: COLD, WARM, HOT, BURNING
	early_sales = 60,        -- until you have this many sales ...
	keep = 3,                -- ... your most loyal few are never taken
	days_min = 2, days_max = 5,          -- game days inside
	hear_min = 60, hear_max = 360,       -- game minutes until someone on your line tells you
	-- Who talks.
	talk_below = 5,          -- standing under this: he talks
	grudge = 1,              -- standing lost for every point he holds against you
	forgive = 0.5,           -- of that, what a point of loyalty gained takes off
	nerve = 2,               -- his own nerve: 0 to this, by his name
	talk_min = 1, talk_max = 3,          -- game days after the arrest until the police act on it
	add = 30,                -- heat then
	again = { 15, 15 },      -- and twice more within the game day after
	again_min = 180, again_max = 1440,   -- game minutes after the first (each)
	told_max = 4,            -- heat still to come: no more than this many waiting (one who talks then adds nothing)
	ask = 60,                -- of 100: a loyal regular tells you they were asking about you
	ask_loyal = 5,           -- his loyalty at least
	-- Out again.
	bonus = 2,               -- loyalty on top for one who kept quiet
	out_min = 30, out_max = 90,          -- seconds until he may text
	out_text = "I'm out. ",              -- his first text begins with this
	save_minutes = 120,      -- the times are saved this often while anything waits
	hear = {
		"%s: you hear? %s got picked up. That phone is off.",
		"%s: heads up, %s got locked up last night.",
		"%s: don't text %s. Cops got that phone now.",
		"%s: %s got booked. Might be gone a minute.",
	},
	asking = {
		"%s: cops were round here asking about you.",
		"%s: watch yourself. They were asking about you.",
		"%s: somebody is talking. They were asking about you.",
	},
}
S.CONFIG = CONFIG

local E = nil            -- what drug_orders.luau handed in: sv_get, sv_set, say, line_save, drugs, tps, tag
local st = { ready = false, gm = 0, inside = {}, heat = {}, mark = {}, roll = CONFIG.roll_minutes, gap = 0,
	sales = -1, level = 1, rng = 1, since = 0, n = 0, wait = 0, force = nil, failed = false }

local function log(text)
	pcall(vise.log, (E and E.tag or "drug_orders: ") .. "snitch: " .. text)
end

local function rnd()
	st.rng = (st.rng * 48271) % 2147483647
	return st.rng / 2147483647
end
local function rint(a, b)
	return math.min(b, a + math.floor(rnd() * (b - a + 1)))
end

local function name_sum(who)
	local h = 0
	for i = 1, #who do
		h = (h * 31 + string.byte(who, i)) % 100003
	end
	return h
end

local function on_line(line, who)
	for _, c in line do
		if c.who == who then
			return c
		end
	end
	return nil
end

local function mark_of(c)
	local m = st.mark[c.who]
	if m == nil then
		m = { g = 0, open = false, out = false, loy = c.loy }
		st.mark[c.who] = m
	end
	return m
end

local function save(line)
	local p = { "1", string.format("M|%d|%d|%d", math.max(0, st.roll), math.max(0, st.gap), st.sales) }
	for _, r in st.inside do
		table.insert(p, string.format("I|%s|%s|%s|%d|%d|%s|%d|%d|%d|%d|%.1f", r.who, r.model, r.drug, r.loy, r.n,
			r.hx ~= nil and string.format("%.1f|%.1f|%.1f", r.hx, r.hy, r.hz) or "||",
			math.max(0, r.left), r.hear, r.quiet and 1 or 0, r.open and 1 or 0, r.g))
	end
	for _, h in st.heat do
		table.insert(p, string.format("H|%d|%d|%d|%s", math.max(0, h.left), h.n, h.ask and 1 or 0, h.who or ""))      -- FORK CHANGE: who
	end
	for _, c in line do
		local m = st.mark[c.who]
		if m ~= nil and (m.g > 0 or m.open or m.out) then
			table.insert(p, string.format("G|%s|%.1f|%d|%d", c.who, m.g, m.open and 1 or 0, m.out and 1 or 0))
		end
	end
	st.since = 0
	pcall(E.sv_set, "snitch", table.concat(p, ";"))
end

-- The saved text; anything it cannot read is left out.
local function load(line)
	local ok, text = pcall(E.sv_get, "snitch")
	if not ok or type(text) ~= "string" or string.sub(text, 1, 2) ~= "1;" then
		return
	end
	for item in string.gmatch(text, "[^;]+") do
		local f = string.split(item, "|")
		if f[1] == "M" then
			st.roll = math.clamp(tonumber(f[2]) or CONFIG.roll_minutes, 0, CONFIG.roll_minutes)
			st.gap = math.max(0, tonumber(f[3]) or 0)
			st.sales = tonumber(f[4]) or -1
		elseif f[1] == "I" and #f >= 14 and f[2] ~= "" and tonumber(f[5]) and tonumber(f[10]) then
			local r = { who = f[2], model = f[3], drug = f[4], loy = math.clamp(tonumber(f[5]), 1, 10), n = tonumber(f[6]) or 0,
				hx = tonumber(f[7]), hy = tonumber(f[8]), hz = tonumber(f[9]), left = tonumber(f[10]), hear = tonumber(f[11]) or -1,
				quiet = f[12] == "1", open = f[13] == "1", g = tonumber(f[14]) or 0 }
			if r.hy == nil or r.hz == nil then
				r.hx, r.hy, r.hz = nil, nil, nil
			end
			local dup = on_line(line, r.who) ~= nil
			for _, o in st.inside do
				dup = dup or o.who == r.who
			end
			if not dup then
				table.insert(st.inside, r)
			end
		elseif f[1] == "H" and tonumber(f[2]) and tonumber(f[3]) then
			table.insert(st.heat, { left = tonumber(f[2]), n = tonumber(f[3]), ask = f[4] == "1",
				who = f[5] ~= nil and f[5] ~= "" and f[5] or nil })
		elseif f[1] == "G" and f[2] ~= nil then
			local c = on_line(line, f[2])
			if c ~= nil then
				local m = mark_of(c)
				m.g, m.open, m.out = math.clamp(tonumber(f[3]) or 0, 0, 9), f[4] == "1", f[5] == "1"
				if m.out then
					c.out = CONFIG.out_text
				end
			end
		end
	end
end

-- He is on your line again.
local function release(r, line, tick, plain)
	local i = table.find(st.inside, r)
	if i ~= nil then
		table.remove(st.inside, i)
	end
	if on_line(line, r.who) ~= nil then
		log(r.who .. " is out, but someone else on your line has that name now: he stays away")
		save(line)
		return
	end
	local fav = 1
	for k, d in E.drugs do
		if d.name == r.drug then
			fav = k
		end
	end
	local loy = math.min(10, r.loy + ((r.quiet and not plain) and CONFIG.bonus or 0))
	local c = { who = r.who, model = r.model, fav = fav, loy = loy, n = r.n, hx = r.hx, hy = r.hy, hz = r.hz,
		at = plain and 0 or tick + rint(CONFIG.out_min, CONFIG.out_max) * E.tps }
	if r.open then
		c.open = true
	end
	if not plain then
		c.out = CONFIG.out_text
	end
	table.insert(line, c)
	st.mark[c.who] = { g = r.g, open = r.open, out = not plain, loy = loy }
	log(r.who .. " is out and on your line again (" .. (plain and "the piece is switched off" or r.quiet
		and ("kept quiet: loyalty " .. r.loy .. " to " .. loy) or "talked: loyalty " .. loy) .. ")")
	pcall(E.line_save)
	save(line)
end

-- Someone on your line who bought from you says it; the most loyal for the police's questions.
local function teller(line, loyal)
	local pick, n = nil, 0
	for _, c in line do
		if (loyal == nil and c.n >= 1) or (loyal ~= nil and c.loy >= loyal) then
			n += 1
			if rnd() * n < 1 then
				pick = c
			end
		end
	end
	return pick
end

local function arrest(c, line)
	local i = table.find(line, c)
	if i == nil then
		return
	end
	local m = mark_of(c)
	local stand = c.loy - m.g * CONFIG.grudge + name_sum(c.who) % (CONFIG.nerve + 1)
	local days = rint(CONFIG.days_min, CONFIG.days_max)
	local r = { who = c.who, model = c.model, drug = E.drugs[c.fav].name, loy = c.loy, n = c.n, hx = c.hx, hy = c.hy, hz = c.hz,
		left = days * CONFIG.day, hear = rint(CONFIG.hear_min, CONFIG.hear_max), quiet = stand >= CONFIG.talk_below,
		open = m.open or c.open == true, g = m.g }
	table.remove(line, i)
	st.mark[c.who] = nil
	table.insert(st.inside, r)
	st.gap = CONFIG.gap_days * CONFIG.day
	if not r.quiet and #st.heat < CONFIG.told_max then
		local at = rint(CONFIG.talk_min * CONFIG.day, CONFIG.talk_max * CONFIG.day)
		table.insert(st.heat, { left = at, n = CONFIG.add, ask = true, who = c.who })
		st.badge = true
	end
	log(string.format("%s was arrested: off your line for %d game days (loyalty %d, held against you %.1f: %s)",
		r.who, days, r.loy, r.g, r.quiet and "keeps quiet" or "talks"))
	pcall(E.line_save)
	save(line)
end

-- FORK CHANGE: for the dirty cop (lib\drug_badge_help.luau). "drug_snitch_told" names who is
-- talking and the police have not acted on yet ("<who>,<who>"); "drug_snitch_ask" "" asks for it,
-- "bury|<who>" takes what he told away before it comes to anything.
local function badge(line)
	st.badge = nil
	if st.bury ~= nil then
		for i = #st.heat, 1, -1 do
			if st.heat[i].ask and st.heat[i].who == st.bury then
				table.remove(st.heat, i)
				log("what " .. st.bury .. " told the police was buried")
			end
		end
		st.bury = nil
		save(line)
	end
	local out = {}
	for _, h in st.heat do
		if h.ask and h.who ~= nil then
			table.insert(out, h.who)
		end
	end
	pcall(vise.events.emit, "drug_snitch_told", table.concat(out, ","))
end

-- One look: is anyone taken? Never one with an order or a text out, never your most loyal
-- few early on.
local function look(line, queue, job_c, offer, pending, sales)
	if st.gap > 0 or #st.inside >= CONFIG.inside_max or #line < CONFIG.line_least then
		return
	end
	local safe = {}
	if sales < CONFIG.early_sales then
		local by = table.clone(line)
		table.sort(by, function(a, b)
			return a.loy > b.loy
		end)
		for i = 1, math.min(CONFIG.keep, #by) do
			safe[by[i]] = true
		end
	end
	if job_c ~= nil then
		safe[job_c] = true
	end
	if offer ~= nil and offer.c ~= nil then
		safe[offer.c] = true
	end
	if pending ~= nil and pending.c ~= nil then
		safe[pending.c] = true
	end
	for _, o in queue do
		if o.c ~= nil then
			safe[o.c] = true
		end
	end
	local total, w = 0, {}
	for i, c in line do
		w[i] = 0
		if not safe[c] and c.n >= CONFIG.sales_least then
			local m = mark_of(c)
			local hard = CONFIG.hard[E.drugs[c.fav].name] and CONFIG.hard_add * math.min(c.n, CONFIG.often) / CONFIG.often or 0
			w[i] = (1 + hard + ((m.open or c.open == true) and CONFIG.open_add or 0)) * (CONFIG.heat[st.level] or 1)
			total += w[i]
		end
	end
	if total <= 0 or rnd() >= math.min(CONFIG.most, total * CONFIG.unit) then
		return
	end
	local at = rnd() * total
	for i, c in line do
		at -= w[i]
		if w[i] > 0 and at <= 0 then
			arrest(c, line)
			return
		end
	end
end

local function step(line, queue, job_c, offer, pending, gm, tick, dealing, quiet_till, sales)
	if E == nil then
		return
	end
	if not st.ready then
		st.ready, st.gm = true, gm
		load(line)
		st.rng = (name_sum(tostring(#line) .. (line[1] and line[1].who or "")) * 131 + tick * 7919 + sales * 31 + 1) % 2147483646 + 1
		if not CONFIG.on then
			while #st.inside > 0 do     -- switched off with people inside: they are back as they were
				release(st.inside[1], line, tick, true)
			end
			return
		end
		if #st.inside > 0 or #st.heat > 0 then
			log(#st.inside .. " of your line inside, " .. #st.heat .. " things the police were told still to come")
		end
	end
	if not CONFIG.on then
		return
	end
	local d = math.max(0, gm - st.gm)
	st.gm, st.n = gm, st.n + 1
	local calm, changed = tick >= quiet_till, false
	if st.badge then
		badge(line)
	end
	-- What each one holds against you, from his loyalty as it goes down and up.
	for _, c in line do
		local m = mark_of(c)
		if c.loy < m.loy then
			m.g, changed = math.min(9, m.g + (m.loy - c.loy)), true
		elseif c.loy > m.loy and m.g > 0 then
			m.g, changed = math.max(0, m.g - CONFIG.forgive * (c.loy - m.loy)), true
		end
		m.loy = c.loy
		if c.open == true and not m.open then
			m.open, changed = true, true
		end
		if m.out and c.out == nil then      -- his "I'm out" text has come
			m.out, changed = false, true
		end
	end
	if st.n % 20 == 0 then      -- whoever left the line is forgotten
		for who in st.mark do
			if on_line(line, who) == nil then
				st.mark[who] = nil
			end
		end
	end
	if CONFIG.test and st.force ~= nil then
		local who = string.match(st.force, "^arrest|(.+)$")
		local c = who and on_line(line, who) or nil
		st.force = nil
		if c ~= nil then
			arrest(c, line)
		end
	end
	st.since += d
	for i = #st.inside, 1, -1 do
		local r = st.inside[i]
		r.left -= d
		if r.hear > 0 then
			r.hear = math.max(0, r.hear - d)
		end
		if r.hear == 0 and calm then
			r.hear, changed = -1, true
			local c = teller(line, nil)
			if c ~= nil then
				log(c.who .. " tells you about " .. r.who)
				E.say(string.format(CONFIG.hear[rint(1, #CONFIG.hear)], c.who, r.who))
			end
		end
		if r.left <= 0 and calm then
			release(r, line, tick, false)
			changed = false
		end
	end
	st.wait = math.max(0, st.wait - d)       -- one at a time, a while apart, and only while you are dealing
	for i = #st.heat, 1, -1 do
		local h = st.heat[i]
		h.left -= d
		if h.left <= 0 and calm and dealing and st.wait <= 0 then
			table.remove(st.heat, i)
			changed, st.wait = true, CONFIG.again_min
			if h.ask then       -- the first of them: the others follow it
				for _, n in CONFIG.again do
					table.insert(st.heat, { left = rint(CONFIG.again_min, CONFIG.again_max), n = n, ask = false })
				end
			end
			log("the police act on what they were told: heat +" .. h.n)
			pcall(vise.events.emit, "drug_heat", "add|" .. h.n .. "|word from inside")
			local c = h.ask and rint(1, 100) <= CONFIG.ask and teller(line, CONFIG.ask_loyal) or nil
			if c ~= nil then
				E.say(string.format(CONFIG.asking[rint(1, #CONFIG.asking)], c.who))
			end
		end
	end
	st.gap = math.max(0, st.gap - d)
	st.roll -= d
	if st.roll <= 0 then
		st.roll, changed = CONFIG.roll_minutes, true
		if st.sales >= 0 and (sales ~= st.sales or not CONFIG.need_sale) and calm then
			st.rng = (st.rng + tick) % 2147483646 + 1
			look(line, queue, job_c, offer, pending, sales)
		end
		st.sales = sales
	end
	if changed or (st.since >= CONFIG.save_minutes and (#st.inside > 0 or #st.heat > 0 or st.gap > 0)) then
		save(line)
	end
end

-- Set 237 merge: true while `who` is inside (lib\drug_tick.luau keeps what he owes). Before the
-- first step the saved list is read.
function S.away(who)
	if E == nil or type(who) ~= "string" then
		return false
	end
	if not st.ready then
		local ok, text = pcall(E.sv_get, "snitch")
		return ok and type(text) == "string" and string.find(text, ";I|" .. who .. "|", 1, true) ~= nil
	end
	for _, r in st.inside do
		if r.who == who then
			return true
		end
	end
	return false
end

function S.step(...)
	if st.failed then
		return
	end
	local ok, err = pcall(step, ...)
	if not ok and not st.failed then
		st.failed = true
		log("stopped by an error: " .. tostring(err))
	end
end

function S.init(env)
	if type(env) ~= "table" or type(env.sv_get) ~= "function" or type(env.sv_set) ~= "function" or type(env.say) ~= "function"
		or type(env.line_save) ~= "function" or type(env.drugs) ~= "table" then
		return false
	end
	env.tps = tonumber(env.tps) or 43
	E = env
	if CONFIG.on then
		pcall(vise.events.on, "drug_snitch_ask", function(text)      -- FORK CHANGE: see badge()
			st.badge = true
			st.bury = string.match(tostring(text), "^bury|(.+)$") or st.bury
		end)
		pcall(vise.events.on, "drug_state", function(text)      -- your heat, as drug_dealer.luau tells the screens
			if type(text) == "string" and string.sub(text, 1, 2) == "H|" then
				st.level = math.clamp(tonumber(string.match(text, "^H|%d+|(%d)")) or 1, 1, 4)
			end
		end)
		if CONFIG.test then
			pcall(vise.events.on, "drug_snitch", function(text)
				st.force = type(text) == "string" and text or nil
			end)
		end
	end
	return true
end

return S
