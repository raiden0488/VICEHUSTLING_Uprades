-- FORK ADDITION (not in sylvester's VICEHUSTLING): one dirty cop with a habit: who he is, how you meet
-- him, the envelope, and his trust and habit (0 to 10, never shown). What he does for you and how
-- it ends are in lib\drug_badge_help.luau; without that file he only takes his envelope.
--
--   * From reputation tier 3 (weight mover) a customer who is "solid" tells you about him. At
--     night he waits somewhere quiet near you; bring CONFIG.first_grams of anything you sell.
--   * Then he is in the phone's contacts. Every CONFIG.days game days he texts for his envelope;
--     call him and he says where. Pay cash (the floating prompt on him), product (hold the left
--     trigger on him, then the prompt), or some of both.
--   * Product wins him over faster than cash and feeds the habit. From habit 4 he texts for extra
--     now and then: call him back to say yes, leave it and it is a no.
--   * He is made here and is no police officer to the game (plain clothes). No prompt is ever
--     put on anybody else.
--
-- It is its own script with its own save (.data\drug_badge.json). The other drug scripts only
-- hear what they hear anyway: "drug_state" "M|<words>", "drug_sold" "<drug>=<grams>|c" (grams out
-- of the stash; "|c": to him, so drug_dealer.luau adds no heat), and the helper plugin's
-- "INV P" for cash. vise.log lines begin with "drug_badge: ".
-- To take it off: delete drug_badge.luau, drug_badge_contact.png and lib\drug_badge_help.luau.

local CONFIG = {
	enabled = true,
	-- FOR TESTING. on = true: he turns up whatever your stage and your customers, at any hour,
	-- soon after loading, for a small envelope that comes round fast. It has its own save, so
	-- nothing of a test is left when this is set to false.
	test = { on = false, wait = { 30, 45 }, envelope = 300, days = 0.25, grace = 240 },

	tier = 3,                    -- reputation stage from which somebody may know him
	loyal = 7,                   -- the loyalty of the customer who does ("solid")
	wait = { 240, 600 },         -- seconds of play from then until the word comes
	night = { 20, 5 },           -- the first meet is between these hours
	first_grams = 3,             -- what he wants to see at the first meet
	days = 3,                    -- game days between envelopes (one is 48 minutes of play)
	grace = 1440,                -- game minutes to pay one
	envelope = { 2000, 2000, 2000, 5000 },   -- dollars, by your stage
	missed_max = 3,              -- after this many missed in a row he stops texting (you can still call)
	-- { trust, habit }
	cash = { 1, -1 }, product = { 2, 1 }, favorite = { 2, 2 },
	extra = { 1, 2 }, refused = { -1, 0 }, missed = { -3, 0 },
	fav = "Cocaine",
	beg_from = 4,                -- habit from which he asks for extra
	beg_pct = 15,                -- a game day: this many of 100 for each point of habit over beg_from - 1
	beg_minutes = 720,           -- game minutes to call him back
	beg_grams = { 2, 5 },
	-- Game days until somebody knows another one: you cut him off and he went quietly; he left angry
	-- (cut off at low trust, or three envelopes missed); he was killed or caught.
	gone_days = { clean = 3, angry = 7, lost = 14 },

	-- In this order, each only once. After the last they start over with another surname letter
	-- ("Dale B."): somebody else, never the same man again.
	names = { "Dale", "Ruiz", "Hank", "Curtis", "Walt", "Brody", "Vince", "Mack", "Sully", "Ortiz", "Keith", "Doyle", "Reggie",
		"Novak", "Frank", "Delgado", "Wes", "Pruitt", "Gus", "Boone", "Manny", "Kowalski", "Terrence", "Hutch", "Lyle", "Salazar" },
	models = { "13bb5f7616899f6d", "cb497456903293de", "d224e0da84676162", "6f4a92e77592f563", "2a183feb65e84a8c",
		"2d0764b63ae0cb7e", "444a3c58ad0f621e", "542f18b85d3d83ee", "781360111f14c414", "9225e8c47d8b20ff" },   -- everyday and well-built men, in turn
	pic = "drug_badge_contact.png",
	spot = { 110, 230 },         -- metres from you he waits
	make = 85,                   -- he is made when you come this near
	reach = 3.0,                 -- metres: close enough to hand him something
	leave = 450,                 -- farther than this from the spot he gives up
	meet_seconds = 720,          -- and after this long
	plug_clear = 60,             -- metres from any plug
	ring = 1.9, talk = 7,        -- seconds: a call's ring, and how long it stays up
}
-- Dollars a gram on the street: a copy of drug_orders.luau's DRUGS (its first number).
local GRAM = { Weed = 10, Cocaine = 80, Acid = 10, Crystal = 30, MDMA = 60, Shrooms = 9, Percocets = 30,
	["Purple Drank"] = 200, ["THC Vapes"] = 30, Steroids = 50, Crack = 90 }
local PIECES = { ["Purple Drank"] = "deuces of ", ["THC Vapes"] = "", Acid = "tabs of ", Percocets = "" }

local TAG, ASK = "drug_badge: ", "drug_dealer: "      -- ASK: what the helper plugin listens for
local CASH = 0x7c407083
local TEST = type(CONFIG.test) == "table" and CONFIG.test.on == true
local KEY = TEST and "test_1" or "state_1"

if not CONFIG.enabled then
	vise.log(TAG .. "switched off")
	return
end
if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; idle")
	return
end
local N = vise.native.call
local P_ok, Prompt = pcall(require, "prompt_helpers")
local M_ok, DMAP = pcall(require, "drug_map")
local HELP_ok, HELP = pcall(require, "drug_badge_help")
if not HELP_ok or type(HELP) ~= "table" then
	vise.log(TAG .. "no lib\\drug_badge_help.luau: " .. tostring(HELP))
	HELP = nil
end

-- ---- What is kept ---------------------------------------------------------------------------
-- known: you met him; who: the how-manyeth man this is (CONFIG.names, in order); left: game minutes until the envelope is due,
-- or, once asked, until it counts as missed; owe: dollars of it still to pay; prod: dollars of it
-- paid in product, fav: of that, in his favorite; beg: game minutes left to call back, beg_g: the
-- grams; gone: game minutes until there is another one; day: game minutes to the next day's look.
local FIELDS = { "known", "who", "trust", "habit", "left", "asked", "owe", "prod", "fav", "missed", "beg", "beg_g", "gone", "day" }
local st = { known = 0, who = 1, trust = 0, habit = 0, left = 0, asked = 0, owe = 0, prod = 0, fav = 0, missed = 0, beg = 0,
	beg_g = 0, gone = 0, day = 1440 }
for _, k in HELP and HELP.FIELDS or {} do
	table.insert(FIELDS, k)
	st[k] = 0
end
local saved = nil
local function save()
	local p = table.create(#FIELDS)
	for i, k in FIELDS do
		p[i] = k .. "=" .. math.floor(st[k] + 0.5)
	end
	local text = table.concat(p, ";")
	if text ~= saved then
		saved = text
		pcall(vise.storage.set, KEY, text)
	end
end
do
	local ok, text = pcall(vise.storage.get, KEY)
	if ok and type(text) == "string" then
		for k, v in string.gmatch(text, "(%l[%l_]*)=(%-?%d+)") do
			if st[k] ~= nil then
				st[k] = tonumber(v)
			end
		end
		st.who = math.max(st.who, 1)
		st.trust, st.habit = math.clamp(st.trust, 0, 10), math.clamp(st.habit, 0, 10)
	end
end

local now = 0                       -- seconds of play since this script loaded
local tier, line, grams, AVOID = 1, {}, {}, {}
local have_stash, cash_busy = false, 0
local px, py, pz, me = 0, 0, 0, nil
local meet = nil      -- { kind = "first" / "envelope" / "extra", x, y, z, t0, stage, h, ... }
local word = nil      -- the word about him: { at, who, told }
local pay = nil       -- cash under way: { n, before, t }

local function name()
	local n = #CONFIG.names
	local round = (st.who - 1) // n
	return CONFIG.names[(st.who - 1) % n + 1] .. (round > 0 and " " .. string.char(65 + (round - 1) % 25 + 1) .. "." or "")
end
local function log(text)
	vise.log(TAG .. text)
end
local function say(text)
	log(text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end
local function pick(list)
	return list[math.random(#list)]
end
local function he(text)
	say((st.known == 1 and name() or "Off-duty cop") .. ": " .. text)
end
local function move(d, why)
	st.trust, st.habit = math.clamp(st.trust + d[1], 0, 10), math.clamp(st.habit + d[2], 0, 10)
	log(string.format("%s: trust %+d, habit %+d: now %d and %d", why, d[1], d[2], st.trust, st.habit))
end
-- 1 steady, 2 slipping, 3 messy, 4 burned
local function band()
	return st.habit >= 9 and 4 or st.habit >= 7 and 3 or st.habit >= 4 and 2 or 1
end
local function price()
	return TEST and CONFIG.test.envelope or CONFIG.envelope[math.clamp(tier, 1, 4)]
end
local function amount(n, drug)
	return n .. " " .. (PIECES[drug] or "g of ") .. drug
end

-- ---- His words, by how far gone he is ---------------------------------------------------------
local SAY = {
	due = {
		{ "It's that time. Call me.", "Envelope. Call when you have it." },
		{ "hey its that time again. call me ok", "you got my envelope? call me" },
		{ "u up? need that envelope. call me. call me", "where u at. its due. its due right" },
		{ "call me. please. people here are asking me stuff", "need it today man. not on this phone. just call" },
	},
	late = {
		{ "You missed one. That's not how this works.", "Nothing? Alright. I'll remember that." },
		{ "so ur just not gonna pay me", "thought we had a deal man" },
		{ "u forgot me. everybody forgets me", "wow ok. OK" },
		{ "you too huh", "dont do this to me right now" },
	},
	beg = {
		{ "Off the books. Could use a little something. Call me." },
		{ "hey u got anything extra? long week. call me", "can u spot me a lil something. not the envelope. just call" },
		{ "i need somthing. tonight. call me back", "come on man pick up. just a little" },
		{ "please. just a little. i cant go in like this", "im shaking man. call me" },
	},
	no = {
		{ "Forget I asked." }, { "ok. cool. whatever man" }, { "real nice. real nice" }, { "ill find it somewhere else then" },
	},
	early = {
		{ "We're square. I'll text you.", "Nothing due. Don't call for fun." },
		{ "were good for now. unless u got somthing extra", "not yet man. soon" },
		{ "is it today? no. ok. soon tho", "who is this. oh. were good" },
		{ "dont call this phone so much", "not now. somebodys here" },
	},
	come = {
		{ "Alright. I'll be at the spot. Marked it for you. Come alone.", "On your map. I'm not waiting all night." },
		{ "ok ok its on ur map. hurry up", "marked it. im close by" },
		{ "im already there i think. its on the map", "map. go. go go" },
		{ "its on ur map. make sure nobodys behind you", "come quick. dont park close" },
	},
	hot = {
		{ "You've got half the department on you. Hang up.", "Lose them first. Then call." },
		{ "are u serious? i can hear them looking for u. later", "nah lose them first" },
		{ "no no no not with them on you", "ur on the radio man. hang up" },
		{ "they'll follow you right to me. no" , "hang up hang up" },
	},
	cash = {
		{ "Good. We're square.", "All there. Drive safe." },
		{ "cash huh. ok. fine", "alright. thats good. thats good" },
		{ "just cash? ... ok", "yeah ok. u got nothing else on u?" },
		{ "cash dont help me tonight. thanks tho", "ok. ok. go" },
	},
	product = {
		{ "That works too. Better, even.", "Now you're talking." },
		{ "oh thats good. ur good people", "yeah. yeah thats the stuff" },
		{ "finally. finally", "ur the only one who gets it" },
		{ "thank you. thank you. go before somebody sees", "i just need to get through today" },
	},
}
local function line_of(what)
	return pick(SAY[what][band()])
end

-- ---- What the other scripts say ----------------------------------------------------------------
-- Handlers only take note.
pcall(vise.events.on, "drug_rep", function(text)
	tier = tonumber(text) or tier
end)
pcall(vise.events.on, "drug_state", function(text)
	if type(text) == "string" and string.sub(text, 1, 2) == "L|" then
		line = {}
		for who, loy in string.gmatch(text, "[|,]([^|,:]+):(%d+):") do
			table.insert(line, { who = who, loy = tonumber(loy) })
		end
	end
end)
pcall(vise.events.on, "drug_stash", function(text)
	if type(text) == "string" then
		grams, have_stash = {}, true
		for drug, n in string.gmatch(text, "([^=,]+)=(%d+)") do
			grams[drug] = tonumber(n)
		end
	end
end)
pcall(vise.events.on, "drug_cash_busy", function(text)
	cash_busy = text == "1" and now + 7 or 0
end)
pcall(vise.events.on, "drug_plug_spots", function(text)
	local src, list = string.match(tostring(text), "^(%w+)|(.*)$")
	if src then
		AVOID[src] = {}
		for x, y in string.gmatch(list, "([%-%d%.]+),([%-%d%.]+)") do
			table.insert(AVOID[src], { tonumber(x), tonumber(y) })
		end
	end
end)

-- ---- Small game helpers --------------------------------------------------------------------------
local function q(fn, sig, ...)
	local ok, v = pcall(N, fn, sig, ...)
	if ok then
		return v
	end
	return nil
end
local function yes(v)
	return v == true or v == 1
end
local function valid(h)
	return type(h) == "string" and #h == 16 and vise.native.handle_valid(h) == true
end
local function where(h)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
		return x, y, z
	end
	return nil
end
local function hex(h)
	return (string.gsub(h, ".", function(c) return string.format("%02x", string.byte(c)) end))
end
local function model_of(h)
	local m = q("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	m = m ~= nil and string.lower((string.gsub(tostring(m), "^0[xX]", ""))) or ""
	return string.rep("0", math.max(0, 16 - #m)) .. m
end
local function key(code)
	local ok, v = pcall(vise.input.is_key_down, code)
	return ok and v == true
end
local function stars()
	local n = q("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me)
	return type(n) == "number" and n or 0
end
local function mission()
	return M_ok and type(DMAP) == "table" and DMAP.mission() == true
end
local FORCE = { on = false, said = nil }      -- the cheat menu's test page: no wait for the stage, the night or a loyal customer
pcall(vise.events.on, "drug_admin", function(text)
	if text == "t|badge" then
		FORCE.ask = true
	end
end)
local function night()
	local h = q("CLOCK::GET_CLOCK_HOURS", "->i32")
	return TEST or FORCE.on or type(h) == "number" and (h >= CONFIG.night[1] or h < CONFIG.night[2])
end
-- The cash you carry, and the pair of counts "INV P" ends with (as drug_plug.luau reads them).
local function cash()
	local inv = q("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", me)
	if type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local a = q("INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID", "i32,u32,b->i32", inv, CASH, false)
	local b = q("INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID", "i32,u32,b->i32", inv, CASH, true)
	a, b = type(a) == "number" and a or -1, type(b) == "number" and b or -1
	return math.max(a, b, 0), math.max(0, math.min(a, b))
end
-- His favorite when you have it, else what is worth most.
local function best_drug()
	if (grams[CONFIG.fav] or 0) > 0 then
		return CONFIG.fav, grams[CONFIG.fav]
	end
	local best, worth = nil, 0
	for drug, n in grams do
		if n > 0 and GRAM[drug] ~= nil and n * GRAM[drug] > worth then
			best, worth = drug, n * GRAM[drug]
		end
	end
	return best, best and grams[best] or 0
end

-- ---- The spot and its marker ---------------------------------------------------------------------
local function find_spot()
	local a, far = math.random() * 2 * math.pi, CONFIG.spot[1] + math.random() * (CONFIG.spot[2] - CONFIG.spot[1])
	local ok, x, y, z = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", px + math.sin(a) * far, py + math.cos(a) * far, pz, 60.0, 3)
	if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or x ~= x or (x == 0 and y == 0) then
		return nil
	end
	local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	if d < CONFIG.spot[1] * 0.7 or d > CONFIG.spot[2] * 1.3 or math.abs(z - pz) > 25 then
		return nil
	end
	local inside = q("INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	if type(inside) == "number" and inside ~= 0 then
		return nil
	end
	for _, o in { { 0, 0 }, { 4, 0 }, { -4, 0 }, { 0, 4 }, { 0, -4 } } do      -- off the road
		if yes(q("PATH::IS_POINT_ON_ROAD", "v3->b", x + o[1], y + o[2], z)) then
			return nil
		end
	end
	for _, list in AVOID do
		for _, p in list do
			if (p[1] - x) ^ 2 + (p[2] - y) ^ 2 < CONFIG.plug_clear ^ 2 then
				return nil
			end
		end
	end
	return x, y, z
end
local blip = nil
local function unmark()
	if blip then
		local b = buffer.create(4)
		buffer.writei32(b, 0, blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then
			vise.log(ASK .. "UNBL " .. blip)      -- the plugin takes it off
		end
		blip = nil
	end
end
local function mark()
	if blip then       -- still there? (GET_BLIP_COORDS finds it under any game script)
		local ok, x, y, z = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", blip)
		if not ok or type(x) ~= "number" or x ~= 0 or y ~= 0 or z ~= 0 or q("MAP::DOES_BLIP_EXIST", "i32->b", blip) ~= false then
			return
		end
		blip = nil
	end
	local own = M_ok and type(DMAP) == "table"
	if own and not DMAP.ready(math.floor(now * 43)) then
		return
	end
	local id = q("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", own and DMAP.style("order", "blip_style_objective")
		or vise.joaat("blip_style_objective"), meet.x, meet.y, meet.z)
	if type(id) == "number" and id ~= 0 then
		blip = id
		if not (own and DMAP.own("order")) then
			pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_ambient_cash"), true)
		end
	end
end

-- ---- The two prompts on him -----------------------------------------------------------------------
-- fp: the game's floating prompt (hidden by the game while you are locked on). lp: the lock-on
-- kind, as lib\drug_street.luau's "Sell".
local fp = { id = nil, text = nil }
local function fp_off()
	if fp.id then
		pcall(Prompt.remove, fp.id)
		fp.id, fp.text = nil, nil
	end
end
local function fp_on(h, text)
	if not P_ok or type(Prompt) ~= "table" then
		return
	end
	if fp.id and not Prompt.exists(fp.id) then
		fp.id = nil
	end
	if fp.id == nil then
		local ok, id = pcall(Prompt.on, h, text, 0, 0, 0.4)
		if ok and type(id) == "number" then
			fp.id, fp.text = id, text
		end
	elseif fp.text ~= text and Prompt.set_text(fp.id, text) then
		fp.text = text
	end
end
local lp = { id = nil, show = false, text = nil, bad = 0 }
local function U(fn, sig, ...)
	return pcall(N, "HUD::_UI_PROMPT_" .. fn, sig, ...)
end
local function lp_show(on)
	if lp.id and lp.show ~= on then
		U("SET_VISIBLE", "i32,b->", lp.id, on)
		U("SET_ENABLED", "i32,b->", lp.id, on)
		lp.show = on
	end
end
local function lp_on()
	if lp.id then
		local ok, there = U("IS_VALID", "i32->b", lp.id)
		if ok and there == true then
			return lp_show(true)
		end
		lp.id, lp.show = nil, false
	end
	if lp.bad > 2 then
		return
	end
	local label, words = vise.joaat("INTERACT_GREET"), buffer.create(24)
	buffer.writestring(words, 0, "Give product")
	local okl, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", label, words)
	local ok, id = U("REGISTER_BEGIN", "->i32")
	if okl and set == true and ok and type(id) == "number" and id ~= 0 then
		U("SET_CONTROL_ACTION", "i32,u32->i32", id, 0x09A92B8B)     -- input_interact_lockon_y
		pcall(N, "HUD::UI_PROMPT_SET_TEXT", "i32,u32->", id, label)
		U("SET_STANDARD_MODE", "i32,i32->", id, 1)
		for _, a in { 14, 17, 18 } do
			U("SET_ATTRIBUTE", "i32,i32,b->", id, a, true)
		end
		U("SET_VISIBLE", "i32,b->", id, true)
		U("SET_ENABLED", "i32,b->", id, true)
		U("END_REGISTRATION", "i32->", id)
		lp.id, lp.show, lp.bad = id, true, 0
		log("product prompt " .. id .. " made")
	else
		lp.bad += 1
		log("no product prompt (" .. tostring(set) .. ", " .. tostring(id) .. ")")
	end
	pcall(N, "VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
end
local function prompts_off()
	fp_off()
	lp_show(false)
end
local function locked(h)
	local out = buffer.create(16)
	local ok, found = pcall(N, "PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,i32,b->b", 0, out, 0, true)
	return ok and yes(found) and buffer.tostring(out) == h
end

-- ---- His body --------------------------------------------------------------------------------------
local function exists(h)
	return valid(h) and yes(q("ENTITY::DOES_ENTITY_EXIST", "h->b", h))
end
local function model_free()
	if meet and meet.model and not meet.freed then
		meet.freed = true
		pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", "0x" .. meet.model)
	end
end
local function let_go(h)          -- he walks off and is the game's from here on
	if exists(h) then
		pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, false)
		pcall(N, "TASK::CLEAR_PED_TASKS", "h->", h)
		pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
		pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 0)
		pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(h))
	end
end
local function take_away(h)
	if exists(h) then
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
		if not pcall(N, "PED::DELETE_PED", "buf->", buffer.fromstring(h)) then
			pcall(N, "ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
		end
	end
end
local function find_him()
	local out = buffer.create(16)
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", meet.x, meet.y, meet.z + 1.0, 3.5, true, true, out,
		false, true, true, true)
	local h = buffer.tostring(out)
	if ok and yes(found) and valid(h) and h ~= me and model_of(h) == meet.model then
		return h
	end
	return nil
end
local function face_you(h)
	local x, y = where(h)
	if x then
		pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", h, math.atan2(-(px - x), py - y))      -- radians
	end
end
-- One step of getting him to stand there. True once he does.
local function body(d)
	if meet.h then
		return true
	elseif meet.stage == "wait" then
		if d < CONFIG.make + 60 then
			meet.model = CONFIG.models[(st.who - 1) % #CONFIG.models + 1]
			pcall(N, "STREAMING::REQUEST_MODEL", "u64->", "0x" .. meet.model)
			meet.stage, meet.t, meet.freed = "load", now, false
		end
	elseif meet.stage == "load" then
		if d < CONFIG.make and (yes(q("STREAMING::HAS_MODEL_LOADED", "u64->b", "0x" .. meet.model)) or now - meet.t > 8) then
			local ok, r = pcall(N, "VISE::_CREATE_PED", "u64,v3,f32->i32", "0x" .. meet.model, meet.x, meet.y, meet.z,
				math.atan2(-(px - meet.x), py - meet.y))
			meet.tries = (meet.tries or 0) + 1
			log("asked the game for him: " .. tostring(r) .. (ok and "" or " (refused)") .. ", you are " .. math.floor(d) .. " m off")
			meet.stage, meet.t = "find", now
		end
	elseif meet.stage == "find" then
		local h = find_him()
		if h then
			meet.h = h
			pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
			pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
			pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
			pcall(N, "ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", h, false)
			pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
			pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
			pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
			face_you(h)
			model_free()
			log("he stands there")
			return true
		elseif now - meet.t > 5 then
			if meet.tries >= 3 then
				log("the game made nobody after 3 tries")
				meet.failed = true
			else
				meet.stage, meet.t = "load", now
			end
		end
	end
	return false
end

-- ---- A meet ------------------------------------------------------------------------------------------
local function meet_over(how)
	prompts_off()
	unmark()
	model_free()
	if meet.h then
		let_go(meet.h)
	end
	log("the meet is over: " .. how)
	meet, pay = nil, nil
	save()
end
local function meet_ask(kind)         -- a spot is looked for from the next tick on
	meet = { kind = kind, stage = "spot", t0 = now, tries = 0 }
end
local function envelope_next()
	st.left = math.floor((TEST and CONFIG.test.days or CONFIG.days) * 1440)
	st.asked, st.owe, st.prod, st.fav, st.missed = 0, 0, 0, 0, 0
end
local function hand(h)                -- the game's own hand-over, from you to him
	local f = buffer.create(0x60)
	buffer.writestring(f, 0x10, h)
	buffer.writei32(f, 0x34, 2)
	log("hand-over " .. tostring(select(2, pcall(N, "TASK::_TASK_HANDOVER", "h,buf->b", me, f))))
end
-- Everything he came for is in his hands.
local function settled(words)
	he(words)
	meet.done = now
	prompts_off()
	unmark()
	save()
end
local function envelope_paid(n, drug)
	st.owe = math.max(0, st.owe - n)
	if drug then
		st.prod += n
		st.fav += drug == CONFIG.fav and n or 0
	end
	meet.paid = (meet.paid or 0) + n
	if st.owe > 0 then
		say("$" .. n .. " of it paid. " .. name() .. " still wants $" .. st.owe .. ".")
		return save()
	end
	local product = st.prod * 2 >= meet.total
	move(not product and CONFIG.cash or st.fav * 2 >= st.prod and CONFIG.favorite or CONFIG.product, "the envelope is paid")
	envelope_next()
	settled(line_of(product and "product" or "cash"))
end
local function give_product(h)
	local drug, have = best_drug()
	if drug == nil then
		return say("You have nothing loose on you to give him.")
	end
	local n
	if meet.kind == "envelope" then
		n = math.min(have, math.ceil(st.owe / GRAM[drug]))
	else
		n = meet.grams
		if have < n then      -- (his favorite may be short while there is enough of something else)
			for other, m in grams do
				if m >= n and GRAM[other] then
					drug, have = other, m
				end
			end
			if have < n then
				return he("I said " .. n .. " grams. Come on.")
			end
		end
	end
	local ok, heard = pcall(vise.events.emit, "drug_sold", drug .. "=" .. n .. "|c")
	if not ok or type(heard) ~= "number" or heard < 1 then
		return say("drug_dealer.luau is not running: nothing was handed over.")
	end
	grams[drug] = have - n
	log("given: " .. amount(n, drug))
	hand(h)
	if meet.kind == "envelope" then
		return envelope_paid(math.min(st.owe, n * GRAM[drug]), drug)
	elseif meet.kind == "extra" then
		st.beg, st.beg_g = 0, 0
		move(CONFIG.extra, "extra given")
		return settled(line_of("product"))
	end
	st.known, st.trust, st.habit, st.beg = 1, 1, drug == CONFIG.fav and 2 or 1, 0
	envelope_next()
	if HELP then
		HELP.met()
	end
	log("you know him now: trust " .. st.trust .. ", habit " .. st.habit)
	settled("Okay. You're real. I'm in your phone as " .. name() .. ". You keep me happy, I keep you out of a cell. I'll text when it's time.")
end
local function give_cash()
	local have, low = cash()
	if have == nil then
		return say("Could not read your cash.")
	elseif now < cash_busy then
		return say("Still counting the last deal. One second.")
	elseif not key(0x86) then
		return say("Paying him needs the mod's helper plugin: close the game and start it again once.")
	end
	local n = math.min(have, st.owe)
	if n < 1 then
		return he("You came here with empty pockets?")
	end
	pcall(vise.events.emit, "drug_cash_hold", "")
	pay = { n = n, before = have, t = now }
	vise.log(ASK .. "INV P 7c407083 " .. n .. " " .. hex(me) .. " 0 " .. have .. " " .. low)
end
local function paying()
	local have = cash()
	if have ~= nil and have < pay.before then
		local n = pay.n
		pay = nil
		if meet.h then
			hand(meet.h)
		end
		envelope_paid(n, nil)
	elseif now - pay.t > 4 then
		log("the cash did not go: $" .. pay.n .. " asked, $" .. tostring(have) .. " on you")
		pay = nil
		say("The cash did not go through. Try again.")
	end
end

-- Looking for the spot; then he is on the map.
local function meet_spot()
	meet.tries += 1
	local x, y, z = find_spot()
	if x then
		meet.x, meet.y, meet.z, meet.stage, meet.t0, meet.tries = x, y, z, "wait", now, 0
		meet.total = st.owe + st.prod
		log(string.format("a meet (%s) at %.1f %.1f %.1f", meet.kind, x, y, z))
		mark()
		if meet.kind == "first" then
			say((word and word.who or "A customer") .. ": he's out there now, not far from you. It's on your map. Bring " .. meet.grams
				.. " grams of something and don't act weird.")
		else
			he(line_of("come"))
			if meet.kind == "extra" then
				say(name() .. " wants " .. meet.grams .. " grams of something. " .. CONFIG.fav .. " if you have it.")
			end
		end
	elseif meet.tries > 60 then
		local kind = meet.kind
		meet = nil
		log("no quiet spot near you")
		if kind ~= "first" then
			he("Not around there. Too many eyes. Call me from somewhere else.")
		elseif word then
			word.at = now + 60
		end
	end
end

local function forget(why, how)      -- he is gone for good; how: a row of CONFIG.gone_days
	local who = st.who + 1
	for _, k in FIELDS do
		st[k] = 0
	end
	st.who, st.day, st.gone = who, 1440, math.floor(CONFIG.gone_days[how] * 1440 * (TEST and 0.02 or 1))
	word = nil
	if meet then
		meet_over(why)
	end
	log("he is gone: " .. why .. "; another one in " .. st.gone .. " game minutes at the soonest")
	save()
end
local function killed()
	say(name() .. " is dead. Nobody else in uniform is going to trust you for a while.")
	forget("he was killed", "lost")
end

-- A few times a second.
local function meet_slow()
	if meet.stage == "spot" then
		return meet_spot()
	end
	local d = math.sqrt((meet.x - px) ^ 2 + (meet.y - py) ^ 2)
	if meet.h then
		if not exists(meet.h) then
			meet.h = nil
			return meet_over("his body is gone")
		elseif yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", meet.h)) then
			return killed()
		end
	end
	if meet.done then
		if now - meet.done > 4 then
			meet_over("done")
		end
		return
	end
	if mission() then
		return meet_over("a story mission is running")
	elseif pay == nil and stars() > 0 then
		if meet.kind == "first" then
			say("The police are on you: he's gone. Somebody will set it up again.")
		else
			he(line_of("hot"))
		end
		return meet_over("you are wanted")
	elseif pay == nil and (d > CONFIG.leave or now - meet.t0 > CONFIG.meet_seconds) then
		say((meet.kind == "first" and "He" or name()) .. " got tired of waiting and left.")
		return meet_over("you did not come")
	end
	mark()
	if not body(d) then
		if meet.failed then
			say((meet.kind == "first" and "He" or name()) .. " didn't show.")
			meet_over("no body")
		end
		return
	end
	local hx, hy, hz = where(meet.h)
	meet.near = hx ~= nil and (hx - px) ^ 2 + (hy - py) ^ 2 < CONFIG.reach ^ 2 and math.abs(hz - pz) < 2.5
	meet.foot = not yes(q("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false))
	if not meet.hello and d < 9 then
		meet.hello = true
		face_you(meet.h)
		if meet.kind == "envelope" then
			he("$" .. st.owe .. ". Cash with the prompt, or hold the left trigger on me and give me product.")
		elseif meet.kind == "first" then
			he("You're the one? Show me you're not wearing a wire. " .. meet.grams .. " grams.")
		end
	end
	if not (meet.near and meet.foot) or pay then
		meet.lock = false
		return prompts_off()
	end
	meet.lock = locked(meet.h)
	if meet.lock then
		fp_off()
		lp_on()
	else
		lp_show(false)
		if meet.kind == "envelope" then
			local have = cash() or 0
			fp_on(meet.h, have > 0 and "Pay $" .. math.min(have, st.owe) or "Give product")
		else
			fp_on(meet.h, "Give " .. meet.grams .. " grams")
		end
	end
end
-- Every tick: only the presses.
local function meet_fast()
	if pay then
		return paying()
	elseif meet.h == nil or meet.done or not meet.near then
		return
	end
	if meet.lock and lp.id then
		local ok, hit = U("IS_JUST_PRESSED", "i32->b", lp.id)
		if ok and hit == true then
			lp_show(false)
			meet.lock = false
			give_product(meet.h)
		end
	elseif fp.id and Prompt.pressed(fp.id) then
		local cash_one = meet.kind == "envelope" and string.sub(fp.text or "", 1, 5) == "Pay $"
		fp_off()
		if cash_one then
			give_cash()
		else
			give_product(meet.h)
		end
	end
end

-- ---- The word about him ------------------------------------------------------------------------------
local function word_step()
	if word == nil then
		local who = nil
		if TEST or FORCE.on then
			local top = nil
			for _, c in line do
				if top == nil or c.loy > top.loy then
					top = c
				end
			end
			who = top and top.who or "A customer"
		elseif tier >= CONFIG.tier then
			local list = {}
			for _, c in line do
				if c.loy >= CONFIG.loyal then
					table.insert(list, c.who)
				end
			end
			who = #list > 0 and pick(list) or nil
		end
		if who then
			local w = TEST and CONFIG.test.wait or CONFIG.wait
			word = { at = now + (FORCE.on and 3 or math.random(w[1], w[2])), who = who }
			log(who .. " knows him: the word comes in " .. math.floor(word.at - now) .. " s")
		end
		return
	end
	if now < word.at or mission() or stars() > 0 then
		return
	end
	if not word.told then
		word.told, word.at = true, now + 25
		return say(word.who .. ": keep this quiet. I know a cop. He uses. He wants to meet whoever's moving around here"
			.. (night() and "." or ", after dark.") .. " Have " .. CONFIG.first_grams .. " grams on you.")
	end
	local _, have = best_drug()
	if have >= CONFIG.first_grams and night() then
		meet_ask("first")
		meet.grams = CONFIG.first_grams
		word.at = now + (TEST and 60 or 1500)      -- the next try, should this one come to nothing
	end
end

-- ---- The phone -----------------------------------------------------------------------------------------
local C = { id = nil, pic = nil, off = false, wait = 0 }
local CALL = nil          -- { t, id, up }
local function contact_off()
	local g = vise.gameui
	if C.id and type(g) == "table" and type(g.phone_contact_remove) == "function" then
		pcall(g.phone_contact_remove, C.id)
	end
	C.id = nil
end
local function contact_make(g)
	if type(g.phone_contact_add) ~= "function" or type(g.phone_contact_poll) ~= "function" then
		C.off = true
		return log("this VISE has no phone contacts")
	end
	if C.pic == nil then
		local ok, k, why = pcall(g.picture_load, CONFIG.pic, "vicehustling_badge_contact")
		C.pic = ok and (type(k) == "string" or type(k) == "number") and k or false
		if not C.pic then
			log("no picture: " .. tostring(ok and why or k))
		end
	end
	local ok, id, why = pcall(g.phone_contact_add, name(), "Don't save this number", C.pic or nil)
	if ok and type(id) == "number" and id ~= 0 then
		C.id = id
		log(name() .. " is in the phone's contacts (" .. id .. ")")
	else
		why = tostring(ok and why or id)
		C.off = why == "not_supported"
		log("no contact yet: " .. why)
	end
end
local function envelope_meet()
	if st.owe <= 0 then      -- after a missed one: he takes this one instead
		st.owe, st.prod, st.fav, st.asked, st.left = price(), 0, 0, 1, TEST and CONFIG.test.grace or CONFIG.grace
		save()
	end
	meet_ask("envelope")
end
local function extra_meet()
	meet_ask("extra")
	meet.grams = math.max(1, st.beg_g)
end
if HELP then
	HELP = HELP.init({ TEST = TEST, ASK = ASK, st = st, save = save, move = move, he = he, say = say, log = log, name = name, band = band,
		q = q, key = key, hex = hex, stars = stars, cash = cash, forget = forget, fresh = envelope_next,
		envelope = envelope_meet, extra = extra_meet,
		now = function() return now end, me = function() return me end, cash_busy = function() return now < cash_busy end,
		busy = function() return meet ~= nil or mission() end,
		someone = function() return #line > 0 and pick(line).who or "A customer" end })
end
-- He picks up.
local function answer()
	if meet then
		if meet.stage == "spot" or meet.done then
			return he("Yeah, yeah. One minute.")
		end
		return he("I'm " .. math.floor(math.sqrt((meet.x - px) ^ 2 + (meet.y - py) ^ 2)) .. " meters from you. Look at your map.")
	elseif mission() then
		return he("Not now.")
	elseif HELP and HELP.answer(stars()) then
		return
	elseif stars() > 0 then
		return he(line_of("hot"))
	elseif st.asked == 1 or st.missed > 0 then
		return envelope_meet()
	elseif st.beg > 0 then
		return extra_meet()
	end
	he(line_of("early"))
end
local function call_step(g, dt)
	CALL.t += dt
	if not CALL.up and CALL.t >= CONFIG.ring then
		CALL.up = true
		if CALL.id then
			pcall(g.phone.call_update, CALL.id, name(), "Connected", C.pic or nil, nil, "connected")
		end
		answer()
	elseif CALL.t >= CONFIG.ring + CONFIG.talk then
		if CALL.id then
			pcall(g.phone.call_end, CALL.id)
		end
		CALL = nil
	end
end
local function call_start(g)
	CALL = { t = 0, id = nil, up = false }
	log("calling " .. name())
	if type(vise.audio) == "table" then
		pcall(vise.audio.play, "drug_sounds/call.wav")
	end
	if type(g.phone.call_show) == "function" and type(g.phone.call_end) == "function" then
		local ok, id, why = pcall(g.phone.call_show, name(), "Calling...", C.pic or nil, nil, "ringing")
		if ok and type(id) == "number" and id ~= 0 then
			if why == nil then
				CALL.id = id
			else
				pcall(g.phone.call_end, id)      -- not taken at once: it would land on the next real call
			end
		end
	end
end
local function phone_step(dt)
	local g = vise.gameui
	if C.off or type(g) ~= "table" or type(g.phone) ~= "table" then
		return
	end
	if CALL then
		call_step(g, dt)
	end
	if C.id then
		if st.known ~= 1 then
			return contact_off()
		end
		local ok, picked, why = pcall(g.phone_contact_poll, C.id)
		if ok and picked == C.id then
			if CALL == nil then
				call_start(g)
			end
		elseif ok and why == "not_found" then
			C.id = nil      -- the game dropped the row (a save was loaded): made again
		end
	elseif st.known == 1 and now >= C.wait then
		C.wait = now + 10
		local ok, here = pcall(g.available)
		if ok and here then
			contact_make(g)
		end
	end
end

-- ---- The days go by -----------------------------------------------------------------------------------
local last_mod = nil
local function minutes()         -- game minutes since the last look; a jump of over ten hours is none
	local h, m = q("CLOCK::GET_CLOCK_HOURS", "->i32"), q("CLOCK::GET_CLOCK_MINUTES", "->i32")
	if type(h) ~= "number" or type(m) ~= "number" then
		return 0
	end
	local mod = h * 60 + m
	local d = last_mod ~= nil and (mod - last_mod) % 1440 or 0
	last_mod = mod
	return d < 600 and d or 0
end
local since = 0
local function days_step(d)
	if d <= 0 then
		return
	end
	since += d
	if since >= 60 then
		since = 0
		save()
	end
	if st.known ~= 1 then
		st.gone = math.max(0, st.gone - d)
		return
	end
	local with = meet ~= nil      -- nothing runs out while he is waiting for you
	if HELP and HELP.days(d, with) then
		return
	end
	st.left -= with and 0 or d
	st.day -= d
	if st.beg > 0 and not with then
		st.beg -= d
		if st.beg <= 0 then
			st.beg, st.beg_g = 0, 0
			move(CONFIG.refused, "turned down")
			he(line_of("no"))
			save()
		end
	end
	if st.left <= 0 and not with then
		if st.asked == 0 then
			st.asked, st.left = 1, TEST and CONFIG.test.grace or CONFIG.grace
			st.owe, st.prod, st.fav = price(), 0, 0
			if st.missed < CONFIG.missed_max then
				he(line_of("due") .. " ($" .. st.owe .. ")")
			end
		else
			local n = st.missed + 1
			if HELP and n >= CONFIG.missed_max then
				return HELP.walks_out()
			end
			envelope_next()
			st.missed = n
			move(CONFIG.missed, "envelope " .. n .. " in a row missed")
			if n <= CONFIG.missed_max then
				he(n == CONFIG.missed_max and "That's three. Don't look for me. You know the number." or line_of("late"))
			end
		end
		save()
	end
	if st.day <= 0 then
		st.day += 1440
		if st.day <= 0 then
			st.day = 1440
		end
		if st.beg == 0 and st.asked == 0 and not with and st.missed == 0 and st.habit >= CONFIG.beg_from
			and math.random(100) <= (st.habit - CONFIG.beg_from + 1) * CONFIG.beg_pct then
			st.beg, st.beg_g = CONFIG.beg_minutes, math.random(CONFIG.beg_grams[1], CONFIG.beg_grams[2])
			he(line_of("beg"))
			save()
		end
	end
end

-- ---- The tick --------------------------------------------------------------------------------------------
local slow, second, asked_all = 0, 0, false
local broken = 0
local function step(dt)
	now += dt
	slow += dt
	second += dt
	if meet then
		meet_fast()
	end
	phone_step(dt)
	if HELP and me ~= nil then
		HELP.step()
	end
	if slow < 0.25 then
		return
	end
	slow = 0
	local h = q("PLAYER::PLAYER_PED_ID", "->h")
	local x, y, z = nil, nil, nil
	if valid(h) then
		x, y, z = where(h)
	end
	if x == nil or yes(q("CAMERA::IS_SCREEN_FADED_OUT", "->b")) then
		last_mod = nil      -- loading, or a scene: no time passes for him
		return
	end
	me, px, py, pz = h, x, y, z
	if meet then
		meet_slow()
	end
	if second < 1 then
		return
	end
	second = 0
	if not asked_all or not have_stash and now % 5 < 1 then
		asked_all = true
		pcall(vise.events.emit, "drug_ui", "ask")          -- the stage and your line, again
		pcall(vise.events.emit, "drug_stash_ask", "")
	end
	if FORCE.ask then
		FORCE.ask = nil
		if meet ~= nil then
			say("Test: a meet with him is on already, see your map.")
		elseif st.known == 1 then
			if st.asked == 0 then
				st.left = 0
				say("Test: " .. name() .. "'s envelope is due now.")
				days_step(1)
			else
				say("Test: " .. name() .. " waits for his envelope already: call him.")
			end
		else
			FORCE.on, st.gone = true, 0
			if word then
				word.at = now
			end
			say("Test: somebody tells you about him in a moment. Have " .. CONFIG.first_grams .. " grams on you.")
		end
	end
	if st.known == 1 then
		FORCE.on = false
	end
	local d = minutes()
	if not mission() then
		days_step(d)
	end
	if st.known ~= 1 and st.gone <= 0 and meet == nil and have_stash then
		word_step()
	end
end
vise.on_tick(function(dt)
	if broken > 5 then
		return
	end
	dt = type(dt) == "number" and dt > 0 and math.min(dt, 0.25) or 1 / 60
	local ok, why = pcall(step, dt)
	if not ok then
		broken += 1
		log("error: " .. tostring(why) .. (broken > 5 and " (switched off until the next load)" or ""))
		if broken > 5 then
			pcall(prompts_off)
			pcall(unmark)
			if HELP then
				pcall(HELP.stop)
			end
		end
	end
end)

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function(reason)
		save()
		if reason == "shutdown" then
			return
		end
		if CALL and CALL.id and type(vise.gameui) == "table" then
			pcall(vise.gameui.phone.call_end, CALL.id)
		end
		if HELP then
			pcall(HELP.stop)
		end
		contact_off()
		prompts_off()
		unmark()
		if meet then
			model_free()
			if meet.h then
				take_away(meet.h)
			end
		end
	end)
end

log("loaded" .. (TEST and " IN TEST MODE" or "") .. ": " .. (st.known == 1 and "you know " .. name() .. ", trust " .. st.trust .. ", habit " .. st.habit
	.. ", " .. (st.asked == 1 and "$" .. st.owe .. " due" or st.left .. " game minutes to the envelope") or "not met yet"))
