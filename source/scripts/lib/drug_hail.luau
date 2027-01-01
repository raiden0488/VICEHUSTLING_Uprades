-- FORK ADDITION (not in sylvester's VICEHUSTLING): a customer who walks up to you says something, with the
-- game's own street voices (see lib\drug_voice.luau for how a line is asked for). Used by
-- drug_dropoff.luau. V.on = false: nobody says anything on walking up.
local N = vise.native.call
local TAG = "drug_hail: "
local V = { on = true }

local check = nil      -- { ped, name, t }: was anything said? (for the log)

local function has(ped, line)
	local ok, v = pcall(N, "AUDIO::DOES_CONTEXT_EXIST_FOR_THIS_PED", "h,u32,b->b", ped, line[2], false)
	return ok and v == true
end

-- Has <ped> say <line> to <me>.
local function say(ped, me, line)
	local b = buffer.create(0x60)              -- (+0x08 is a pointer: always 0)
	buffer.writeu32(b, 0x10, line[2])
	buffer.writei32(b, 0x18, -1)               -- any variation
	buffer.writeu32(b, 0x1C, 0xF85DD899)       -- said for sure (the game's usual 0xA7D938A5 leaves it to chance)
	buffer.writei32(b, 0x24, 4)
	buffer.writei32(b, 0x28, 2)
	buffer.writestring(b, 0x2C, me)            -- said to you
	buffer.writei32(b, 0x3C, 2)
	buffer.writei32(b, 0x40, 2)
	buffer.writeu32(b, 0x44, 0x00010101)
	local ok, took = pcall(N, "AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,sbuf->b", ped, b)
	return ok and took
end

-- ---- A customer who walks up (posted up): he says something when he reaches you -----------------
-- No list of the street voices' lines is published, so names that would fit ("drugs_buy",
-- "ask_for_drugs", ...) are tried on each customer while he walks over, a few a tick; what his
-- voice has is logged and used. Without one he greets you: those lines are known to exist.
local HI = { "generic_hows_it_going", "hows_it_going", "greet_friendly", "generic_greet", "generic_hi", "excuse_me" }
local ASK = { "buy", "buying", "need", "want", "looking_for", "request", "ask", "ask_for", "score", "holding", "got", "get", "purchase" }
local OTHER = { "sell", "deal", "dealer", "offer", "solicit", "customer", "buyer", "greet", "approach", "thanks", "accept", "reject", "pitch", "handover" }
local WHAT = { "drugs", "drug", "drug_deal", "weed", "coke", "cocaine", "product", "stuff", "something", "anything", "dope", "goods", "dealer" }
local SURE = { "ask_for_drug" }      -- a customer's line that street voices do have (seen in the game 2026-12-29, with "offer_drug", a seller's)
local tries, known, probed = nil, {}, 0      -- tries: { name, hash, asks }; known: by model, what the voice has

local function hash(name)       -- joaat without its last three steps
	local h = 0
	for i = 1, #name do
		h = bit32.band(h + string.byte(name, i), 0xFFFFFFFF)
		h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF)
		h = bit32.bxor(h, bit32.rshift(h, 6))
	end
	return h
end
V.hash = hash

local function build()
	tries = {}
	local seen = {}
	local function add(name, asks)
		if not seen[name] then
			seen[name] = true
			table.insert(tries, { name, hash(name), asks })
		end
	end
	for k, list in { ASK, OTHER } do
		for _, verb in list do
			for _, what in WHAT do
				for _, pre in { "", "generic_", "ped_", "gang_" } do
					add(pre .. verb .. "_" .. what, k == 1)
					add(pre .. what .. "_" .. verb, k == 1)
				end
			end
		end
	end
	for _, n in { "you_holding", "are_you_holding", "you_got_anything", "got_anything", "buy_generic", "drug_deal_start", "drug_deal_ask",
		"drug_deal_request", "drug_deal_buyer", "drug_buyer_ask", "drug_customer_ask", "need_a_fix", "looking_to_buy", "looking_to_score" } do
		add(n, true)
	end
end

local function model(ped)
	local ok, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
	return ok and tostring(m) or "?"
end

-- Each tick while he walks over: looks up what his voice has.
function V.listen(ped)
	if not V.on or type(ped) ~= "string" or not vise.native.handle_valid(ped) then
		return
	end
	if tries == nil then
		build()
	end
	local m = model(ped)
	local k = known[m]
	if k == nil then
		if probed >= 25 then
			return
		end
		probed += 1
		k = { at = 1, asks = {}, all = {} }
		known[m] = k
		for _, n in SURE do
			local l = { n, hash(n) }
			if has(ped, l) then
				table.insert(k.asks, l)
			end
		end
	end
	for _ = 1, k.at <= #tries and 40 or 0 do
		local l = tries[k.at]
		if l == nil then
			break
		end
		k.at += 1
		if has(ped, l) then
			table.insert(k.all, l[1])
			if l[3] and not table.find(SURE, l[1]) then
				table.insert(k.asks, l)
			end
		end
		if k.at > #tries then
			vise.log(TAG .. "model " .. m .. " has, of " .. #tries .. " deal lines: " .. (#k.all > 0 and table.concat(k.all, ", ") or "none"))
		end
	end
end

-- He is with you. "said", "busy" (he is talking: try again) or "none".
function V.approach(ped, me, tick)
	if not V.on or type(ped) ~= "string" or type(me) ~= "string" or #me ~= 16 or not vise.native.handle_valid(ped)
		or not vise.native.handle_valid(me) then
		return "none"
	end
	local ok, busy = pcall(N, "AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", ped)
	if not ok then
		return "none"
	elseif busy == true then
		return "busy"
	end
	if not V.told then      -- for the log: could you be heard offering?
		V.told = true
		vise.log(TAG .. "your own voice has offer_drug: " .. tostring(has(me, { "", hash("offer_drug") })))
	end
	V.listen(ped)
	local k = known[model(ped)]
	local from = k and k.asks or {}
	if #from == 0 then
		from = {}
		for _, n in HI do
			local l = { n, hash(n) }
			if has(ped, l) then
				table.insert(from, l)
			end
		end
	end
	if #from == 0 then
		vise.log(TAG .. "this voice has no greeting either")
		return "none"
	end
	local names = {}
	for _, l in from do
		table.insert(names, l[1])
	end
	local line = from[math.random(#from)]
	local took = say(ped, me, line)
	vise.log(TAG .. "asked for " .. line[1] .. ": " .. tostring(took) .. " (this voice has: " .. table.concat(names, ", ") .. ")")
	check = { ped, line[1], tick or 0, tick or 0 }
	return took == true and "said" or "none"
end

-- Every tick: how long was it heard, and from how far?
function V.step(tick)
	local c = check
	if c == nil or tick < c[3] or tick % 4 ~= 0 then
		return
	end
	if not vise.native.handle_valid(c[1]) then
		check = nil
		return
	end
	local ok, now = pcall(N, "AUDIO::_GET_PLAYING_SPEECH_CONTEXT", "h->u32", c[1])
	if ok and type(now) == "number" and now ~= 0 and tick - c[4] < 430 then
		c.on = c.on or tick
		c.last, c.what = tick, now
	elseif c.on or tick - c[4] > 60 then
		check = nil
		vise.log(TAG .. c[2] .. (c.on and string.format(": heard for %.1f s (%08x), from %.1f s after it was asked for", (c.last - c.on) / 43, c.what, (c.on - c[4]) / 43) or ": silent"))
	end
end

return V
