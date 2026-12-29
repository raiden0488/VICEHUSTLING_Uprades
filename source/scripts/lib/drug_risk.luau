-- drug_risk: undercover police and robbers follow from what you did (set 237, piece "risk").
--
-- Before: an order's customer was an officer by the heat's flat odds (drug_dropoff.luau,
-- CONFIG.undercover / walk_undercover) and a robber by flat odds (drug_orders.luau, CONFIG.rob_chance,
-- CONFIG.post.rob). Those odds stay the BASE. Each order now gets two factors, one for police and
-- one for a stick-up, worked out here from who the customer is and how you have been selling, and
-- the base is multiplied by them:
--   who      a stranger, a new number, someone who joined from a sample, someone a loyal regular
--            vouched for, someone you know, someone you let down, a loyal regular
--   where    how many of your last meetings were at this same spot
--   when     posted up in daylight or at night; a meeting in daylight or at night
--   police   an officer was next to you a moment ago (drug_dropoff.luau's "drug_police")
--   big      an ounce or more for a number that is new
--   loud     shots at one of your deals, or a bust, a short while ago
-- drug_orders.luau asks order() when an order starts (it tells drug_dropoff.luau the police factor,
-- "drug_job_risk") and rob() when it tells the plugin the stick-up odds. Nothing gives an officer
-- away. The only word is from a loyal regular on your line, now and then: before, about how you
-- sell (never about the customer); after a bust or a stick-up, about what went wrong.
--
-- Loaded by drug_orders.luau (which keeps its saves: "risk_spots", "risk_src"). With on = false, or
-- this file missing, the flat odds are used as before. Saving this file loads it anew.

local R = {}

R.CONFIG = {
	on = true,
	-- Who: { police, stick-up }, times the base odds. (Today: police 1 for strangers and for
	-- loyalty under 3, else 0; stick-ups 1 under CONFIG.trusted, else 0.)
	who = {
		stranger = { 0.6, 1.0 },     -- walks up, nobody you know
		new = { 0.25, 1.0 },         -- on your line, fewer than new_sales sales
		sample = { 0.5, 1.3 },       -- the same, and they have your number from a sample
		vouched = { 0.05, 0.1 },     -- a loyal regular gave them your number, and still is one
		known = { 0.05, 0.8 },       -- new_sales sales or more, not yet trusted
		soured = { 1.0, 1.2 },       -- loyalty under known_loy: you let them down
		loyal = { 0, 0 },            -- CONFIG.trusted or more: never, as before
	},
	new_sales = 3,               -- sales from which a number is no longer new
	known_loy = 3,               -- loyalty under which someone has soured on you
	-- Where: the last spot_keep meetings are remembered; how many of them were within spot_radius
	-- metres of this one picks the factor: { up to this many, factor }.
	spot_keep = 12, spot_radius = 45,
	spot = { { 1, 0.9 }, { 3, 1.0 }, { 6, 1.25 }, { 999, 1.6 } },
	post_again = 5,              -- posted up at one spot: it counts as one more meeting every so many minutes
	-- When: daylight is from day_from to day_to o'clock. { police, stick-up }.
	day_from = 7, day_to = 20,
	open_day = { 1.2, 0.85 },    -- posted up in daylight: out in the open
	open_night = { 0.9, 1.2 },
	meet_day = { 1.0, 0.85 },    -- a meeting somewhere
	meet_night = { 0.9, 1.2 },
	police = { 1.4, 0.7 }, police_secs = 90,     -- an officer was next to you this short a while ago
	big = { 1.5, 1.5 }, big_g = 28,              -- this many grams or more, for a new or a sample number
	loud = { 1.4, 1.0 }, loud_minutes = 10,      -- shots at a deal, or a bust, this short a while ago
	most = 2.0,                  -- no factor goes over this
	-- Word on the street, from a loyal regular (never the order's own customer).
	word_before = 12,            -- of 100 orders whose factor is word_from or more because of how you sell
	word_from = 1.3,
	word_after = 50,             -- of 100 busts and stick-ups
	word_gap = 8,                -- minutes between two words at the least
	word_wait = { 25, 50 },      -- seconds after a bust or a stick-up until it comes
}

local C = R.CONFIG
local E = nil                -- what drug_orders.luau gave setup()
local t = 0                  -- this file's ticks
local spots = {}             -- the last meetings: { x, y }, the newest last
local src = {}               -- who -> "s" (a sample) or "v<name>" (vouched for by)
local cur = nil              -- the order under way
local loud_at, police_at, post_at, word_at = -1e9, -1e9, -1e9, -1e9
local note = { bust = false, police = false }
local after = nil            -- a word to come: { at, text }
local was_gun, was_rob = false, false

-- What a loyal regular says. %s is their name.
local BEFORE = {
	spot = { "%s: you been at that same spot too much. Switch it up.", "%s: everybody knows where you stand now. Move around." },
	day = { "%s: you out there in broad daylight. People see that.", "%s: whole block watching you work in the daytime." },
	night = { "%s: careful out there this late. Jack boys be out.", "%s: it's stick-up hours. Don't stand around too long." },
	police = { "%s: boys in blue been all over there. Watch it.", "%s: they got cars sitting round there today." },
	loud = { "%s: streets talking after all that noise. Lay low.", "%s: it's hot since that mess. Keep your head down." },
}
local BUST = {
	stranger = "%s: heard they got you. Nobody round here knew that dude.",
	new = "%s: heard they got you. That number was too new to trust.",
	sample = "%s: heard they got you. That one took the tester but never was a fiend.",
	soured = "%s: heard they got you. You did them dirty, they went and talked.",
	big = "%s: heard they got you. New number asking for weight, that's them people.",
	spot = "%s: heard they got you. They been watching that spot, you was there too much.",
	day = "%s: heard they got you. Out in the open in the daytime, what you expect.",
	police = "%s: heard they got you. They was sitting right round the corner.",
	loud = "%s: heard they got you. They been on you since all that noise.",
	none = "%s: heard they got you. Could have been anybody, that's the game.",
}
local ROB = {
	stranger = "%s: heard you got stuck up. Nobody knew that dude.",
	new = "%s: heard you got stuck up. New numbers do that, feel them out first.",
	sample = "%s: heard you got stuck up. Give out testers and the wrong ones call back.",
	soured = "%s: heard you got stuck up. You did them dirty, that's the payback.",
	big = "%s: heard you got stuck up. New number wanting weight was never about buying.",
	spot = "%s: heard you got stuck up. Everybody knows where you be at, switch it up.",
	night = "%s: heard you got stuck up. That's what the night is like out there.",
	none = "%s: heard you got stuck up. It happens. Watch who you serve.",
}

local function log(s)
	vise.log(E.TAG .. s)
end

-- A loyal regular's name (not `but`), or nothing.
local function friend(but)
	local who, n = nil, 0
	for _, c in E.line do
		if c.loy >= E.CONFIG.trusted and c.who ~= but then
			n += 1
			if math.random(n) == 1 then
				who = c.who
			end
		end
	end
	return who
end

local function word(text, but)
	local who = friend(but)
	if who == nil or text == nil then
		return false
	end
	word_at = t
	E.say(string.format(text, who))
	return true
end

-- ---- What is kept -------------------------------------------------------------------------
-- "risk_spots": "x:y,x:y,..." (whole metres); "risk_src": "who=s,who=v<name>,...".
local function save_spots()
	local parts = table.create(#spots)
	for i, s in spots do
		parts[i] = string.format("%d:%d", s[1], s[2])
	end
	pcall(E.CONFIG.sv_set, "risk_spots", table.concat(parts, ","))
end

local function save_src()
	local parts = {}
	for who, s in src do
		local c = E.find(who)
		-- (kept only while it still says something: on your line; a sample only while new)
		if c ~= nil and (string.sub(s, 1, 1) == "v" or c.n < C.new_sales) then
			table.insert(parts, who .. "=" .. s)
		else
			src[who] = nil
		end
	end
	table.sort(parts)
	pcall(E.CONFIG.sv_set, "risk_src", table.concat(parts, ","))
end

local function load()
	local ok, text = pcall(E.CONFIG.sv_get, "risk_spots")
	if ok and type(text) == "string" then
		for x, y in string.gmatch(text, "(-?%d+):(-?%d+)") do
			if #spots < C.spot_keep then
				table.insert(spots, { tonumber(x), tonumber(y) })
			end
		end
	end
	ok, text = pcall(E.CONFIG.sv_get, "risk_src")
	if ok and type(text) == "string" then
		for who, s in string.gmatch(text, "([^,=]+)=([^,=]+)") do
			src[who] = s
		end
	end
end

-- Someone has your number from a sample ("s"), or from `by`, a customer of yours.
function R.joined(who, by)
	if E == nil or type(who) ~= "string" then
		return
	end
	src[who] = by ~= nil and ("v" .. tostring(by)) or "s"
	save_src()
end

-- ---- The factors --------------------------------------------------------------------------
local function class_of(c)
	if c == nil then
		return "stranger"
	elseif c.loy >= E.CONFIG.trusted then
		return "loyal"
	elseif c.loy < C.known_loy then
		return "soured"
	end
	local s = src[c.who]
	if s ~= nil and string.sub(s, 1, 1) == "v" then
		local by = E.find(string.sub(s, 2))
		if by ~= nil and by.loy >= E.CONFIG.trusted then
			return "vouched"
		end
	end
	if c.n < C.new_sales then
		return s == "s" and "sample" or "new"
	end
	return "known"
end

local function met_here(x, y)
	local n, r2 = 0, C.spot_radius * C.spot_radius
	for _, s in spots do
		if (s[1] - x) ^ 2 + (s[2] - y) ^ 2 <= r2 then
			n += 1
		end
	end
	return n
end

-- The two factors of an order. `k` holds what is known: { who, qty, walk, met, day (true, false
-- or nil), police, loud } (the test drivers ask this too). Gives { cop, rob (the factors), who,
-- text (for the log), cop_how, rob_how (how you sell alone), cop_why, rob_why (what a regular
-- would put it down to), why, why_w (the worst of how you sell, and how bad) }.
local ONE = { 1, 1 }
function R.weigh(k)
	local w = C.who[k.who] or C.who.stranger
	local sm = 1
	for _, s in C.spot do
		if k.met <= s[1] then
			sm = s[2]
			break
		end
	end
	local tm = k.day == nil and ONE or k.walk and (k.day and C.open_day or C.open_night) or (k.day and C.meet_day or C.meet_night)
	local how = { { "spot", { sm, sm } }, { k.day and "day" or "night", tm }, { "police", k.police and C.police or ONE },
		{ "loud", k.loud and C.loud or ONE } }
	local big = k.qty >= C.big_g and (k.who == "new" or k.who == "sample")
	-- The customer, when he is the kind that brings trouble.
	local person = big and "big" or ((k.who == "stranger" or k.who == "new" or k.who == "sample" or k.who == "soured") and k.who or nil)
	local f = { who = k.who }
	for i, key in { "cop", "rob" } do
		local b, best, bw = 1, nil, 1
		for _, e in how do
			b *= e[2][i]
			if e[2][i] > bw then
				best, bw = e[1], e[2][i]
			end
		end
		f[key] = math.clamp(w[i] * b * (big and C.big[i] or 1), 0, C.most)
		f[key .. "_how"], f[key .. "_top"] = b, best
		f[key .. "_why"] = (bw >= 1.2 and best) or person or best or "none"
	end
	if f.cop_how >= f.rob_how then
		f.why, f.why_w = f.cop_top, f.cop_how
	else
		f.why, f.why_w = f.rob_top, f.rob_how
	end
	f.text = k.who .. ", met here " .. k.met .. (k.day == nil and "" or k.day and ", day" or ", night") .. (k.walk and ", posted up" or "")
		.. (k.police and ", police near" or "") .. (big and ", big for a new number" or "") .. (k.loud and ", loud" or "")
	return f
end

local function is_day()
	local ok, h = pcall(E.N, "CLOCK::GET_CLOCK_HOURS", "->i32")
	if not ok or type(h) ~= "number" then
		return nil
	end
	return h >= C.day_from and h < C.day_to
end

-- An order starts (drug_orders.luau's activate): weigh it once, remember the spot, tell
-- drug_dropoff.luau the police factor. px, py: where you are (a walk-up comes to you).
function R.order(o, px, py)
	if E == nil or type(o) ~= "table" then
		return
	end
	cur = o
	local f = o.rk
	if f == nil then
		local gone = false
		for who in src do            -- (someone who left your line: what was known of them goes too)
			if E.find(who) == nil then
				src[who], gone = nil, true
			end
		end
		if gone then
			save_src()
		end
		local walk = o.walk == true
		local x, y = walk and px or o.x, walk and py or o.y
		f = R.weigh({ who = class_of(o.c), qty = o.qty or 0, walk = walk, met = met_here(x, y), day = is_day(),
			police = t - police_at < C.police_secs * E.TPS, loud = t - loud_at < C.loud_minutes * 60 * E.TPS })
		o.rk = f
		local last = spots[#spots]
		local same = last ~= nil and (last[1] - x) ^ 2 + (last[2] - y) ^ 2 <= C.spot_radius * C.spot_radius
		if not (walk and same and t - post_at < C.post_again * 60 * E.TPS) then
			post_at = t
			table.insert(spots, { math.floor(x + 0.5), math.floor(y + 0.5) })
			while #spots > C.spot_keep do
				table.remove(spots, 1)
			end
			save_spots()
		end
		log(string.format("risk: %s (%s): police x%.2f, stick-up x%.2f", tostring(o.who), f.text, f.cop, f.rob))
		-- Word beforehand: about how you sell, whoever this customer is.
		if f.why ~= nil and f.why_w >= C.word_from and t - word_at >= C.word_gap * 60 * E.TPS
			and math.random(100) <= C.word_before then
			local list = BEFORE[f.why]
			if list ~= nil and word(list[math.random(#list)], o.who) then
				log("risk: word on the street beforehand (" .. f.why .. ")")
			end
		end
	end
	pcall(vise.events.emit, "drug_job_risk", string.format("%.3f", f.cop))
end

-- The stick-up odds of 100 for the plugin: `base` as before, times the factor of the order under way.
function R.rob(base, job)
	if job == nil or job ~= cur or job.rk == nil or type(base) ~= "number" then
		return base
	end
	return math.clamp(math.floor(base * job.rk.rob + 0.5), 0, 100)
end

-- After a bust or a stick-up: sometimes a regular says what it was.
local function aftermath(texts, key)
	local f = cur ~= nil and cur.rk or nil
	if f == nil or after ~= nil or math.random(100) > C.word_after then
		return
	end
	local why = f[key] or "none"
	after = { at = t + math.random(C.word_wait[1], C.word_wait[2]) * E.TPS, text = texts[why] or texts.none, but = cur.who, why = why }
end

local function step()
	t += 1
	if note.bust then
		note.bust = false
		loud_at = t
		aftermath(BUST, "cop_why")
	end
	if note.police then
		note.police = false
		police_at = t
	end
	if t % 20 == 7 then
		-- The plugin's word on trouble (drug_orders.luau reads the same): 0x92 a gun is on you,
		-- 0x93 / 0x8F / 0x8E shots.
		local gun = E.down(0x93) or E.down(0x8F) or E.down(0x8E)
		if gun and not was_gun then
			loud_at = t
			log("risk: shots at a deal: it is loud around you for " .. C.loud_minutes .. " minutes")
		end
		was_gun = gun
		local rob = E.down(0x92)
		if rob and not was_rob then
			aftermath(ROB, "rob_why")
		end
		was_rob = rob
	end
	if after ~= nil and t >= after.at then
		local a = after
		after = nil
		if word(a.text, a.but) then
			log("risk: word on the street afterwards (" .. a.why .. ")")
		end
	end
end

-- env: { N, down, say, find (a customer by name), line, CONFIG (drug_orders.luau's), TPS, TAG }.
-- Returns this module, or nothing when the piece is switched off.
function R.setup(env)
	if not C.on then
		return nil
	end
	E = env
	load()
	pcall(vise.events.on, "drug_bust", function()
		note.bust = true
	end)
	pcall(vise.events.on, "drug_police", function()
		note.police = true
	end)
	vise.on_tick(function()
		if E.CONFIG.enabled then
			step()
		end
	end)
	return R
end

return R
