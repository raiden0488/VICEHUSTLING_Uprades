-- VICEHUSTLING, script set 135: growing weed (VISE 0.5.0).
--
-- The user's words: "i want to add growing weed", then, to my plan, "yes build it but each
-- plant should give 3 ounces base and then from good caring up to 6 ounces".
--
--   Pots         A plant pot is bought from the Cook ("Growing supplies") and put down at a
--                kitchen of yours: the stove's list, "Set up the gear", "Put a plant pot here".
--                It stands a step in front of you and goes with you until you put it down
--                (X / A, Space) or take it back (Circle / B, O). Up to max_pots at a kitchen,
--                within `reach` of its stove. "Take up a plant pot" gives the empty one nearest to you back.
--   Planting     The game's own Triangle / Y prompt sits on every pot. On an empty pot it
--                plants a Weed seed (the Cook sells them).
--   Growing      Three stages, grow_minutes of play from seed to harvest, wherever you are:
--                plants grow while you are out dealing. Each stage has a bigger plant.
--   Care         Once in every stage the plant wants water (the prompt says so). Set 138
--                ("make the weed grow in 15 minutes which to get maximum yield you water every
--                five minutes"): 15 minutes, three stages of 5, no fertiliser any more. Nothing
--                kills a plant: care missed is yield missed.
--   Harvest      A grown plant gives base_ounces of Weed, and care_ounces more for each of
--                the three waterings: 3 ounces with no care, 6 when watered every 5 minutes.
--                It goes into the stash on you; the pot stays for the next seed.
--   Raids        A police raid on your kitchen (drug_plug.luau) tears every plant out; the
--                pots stay. Plants count towards a raid being planned.
--   Timer        Set 137 ("there should be a small timer showing over the weed plant"): over
--                every growing plant within timer_range a small box counts down to its
--                harvest (minutes:seconds); a grown one says "Ready".
--
-- The pots are props the helper plugin makes (its slots first_slot and up, "PROP S" as
-- drug_cook.luau's gear). drug_cook.luau keeps the supplies and sells them ("drug_supply":
-- what you have; "drug_supply_use": what was used), and its gear list starts the placing
-- ("drug_grow": "place", "take"). The harvest goes to drug_dealer.luau on "drug_give".
--
-- Edit CONFIG below and save: the file reloads live. Pots and plants are kept.

local CONFIG = {
	enabled = true,
	max_pots = 6,            -- at one kitchen (the plugin has room for six more props)
	reach = 10,              -- a pot stands no further than this from the stove
	apart = 0.8,             -- and no nearer than this to the stove or another pot
	ahead = 1.1,             -- a pot being put down: this far in front of you
	-- Set 149 (smooth placing): the pot glides after the spot; A / Space starts the fine-tune
	-- (the game's controls held; D-pad or arrow keys slide it, LT / RT or Q / E turn it).
	place_glide = 14,
	fine_speed = 0.25,
	fine_fast = 0.8,
	fine_turn = 90,
	fine_reach = 3,
	grow_minutes = 15,       -- from seed to harvest, in minutes of play (set 138: was 40)
	base_ounces = 3,         -- what a plant gives with no care at all
	care_ounces = 1,         -- more for each of the three waterings (so 6 at most)
	fertiliser = false,      -- set 138: fertiliser no longer asked for or counted
	grams_per_ounce = 28,
	drug = "Weed",
	-- The 64-bit hash of each look's model name: the empty pot, then the plant in its three stages.
	-- Set 150 ("make the weed plants pot a small pot instead of big one" + "also change the ones
	-- ive got"): a black grow bag, veg_pot_nursery_bag_sml_01 (0.44 m across, 0.48 m high, soil
	-- at 0.42), instead of veg_pot_empty_round_01 (1.12 m across, 0.73 m high). Pots already put
	-- down are drawn with it too; the old model is swept away where it stood (empty_old).
	empty = "01522f195fb1becc",      -- veg_pot_nursery_bag_sml_01
	empty_old = "0f1ff715d56be4d8",  -- veg_pot_empty_round_01
	-- set 139 ("only use the models that make sense for each stage"), sizes read from the game's
	-- files: veg_pot_cannabis_int_02 is a young plant (0.42 m), int_01 a grown one (1.30 m;
	-- sml_01 is the same plant again, a collectible). So: the seed in its pot of soil, the young
	-- plant, the grown plant.
	-- Set 144 ("stage 3 of the plant becomes a plant in a smaller pot than one and two"): those
	-- models come with pots of their own (int_02's 0.12 m across, int_01's 0.26 m), smaller
	-- than the empty round pot (1.12 m, 0.73 m high, soil near its top). Now the round pot
	-- stands in every stage, and from stage 2 the plant model is sunk into it, plant_sink over
	-- the floor, so its own small pot is under the soil and only the plant shows. Stage 1 (just
	-- planted) is the pot of soil alone. nil: no plant in that stage.
	plant = { nil,
		"8d447cdc266049c5",          -- veg_pot_cannabis_int_02: young (0.42 m)
		"48e87822aba27a82" },        -- veg_pot_cannabis_int_01: grown (1.27 m)
	plant_sink = 0.34,       -- set 150: the plant's own small pot under the bag's soil (0.42)
	-- The plugin's slots for the plants, one for each pot in order (5 to 7, 14 and 15 are free;
	-- 1 was the trap houses', only a sixth pot uses it).
	plant_slots = { 5, 6, 7, 14, 15, 1 },
	-- Set 144: the timer this high over the floor in each stage (over the plant).
	timer_ups = { 0.8, 1.05, 1.8 },      -- set 150: over the grow bag (was 1.05, 1.3, 2.05)
	-- Set 156 ("the timer on the weed should be right next to it"): beside the plant, this high over the
	-- floor in each stage and this far to its right as you look at it; the box starts there.
	-- Set 158 ("the timer is still far away from the plants"): half the plant's height up, at the
	-- edge of the pot / plant, and the box a few pixels past it.
	timer_sides = { { 0.2, 0.12 }, { 0.3, 0.16 }, { 0.5, 0.22 } },
	first_slot = 8,          -- the plugin's prop slots 8 to 13 (drug_cook.luau has 0 and 2 to 4)
	-- Set 147, a grow room (a kitchen with a grower, hired at the stove: drug_cook.luau's
	-- Workers): room_pots pots there, the 7th and on in the plugin's slots 16 to 21 and their
	-- plants in 22 to 27 (plugin 0.44.0 has 32). The grower waters each stage, harvests a grown
	-- plant (drug_cook.luau is told: "crop|<kitchen>|<grams>") and plants again ("seed|<kitchen>":
	-- he buys the seed); you collect and pay him at the stove. He stands at the first pot,
	-- working, while you are within grower_range (the plugin's worker slot 4).
	room_pots = 12,
	grower_pots = 5,         -- set 153 ("one grower for 5 plants"): each grower tends this many, in the order put down
	room_slots = { 16, 17, 18, 19, 20, 21 },
	room_plants = { 22, 23, 24, 25, 26, 27 },
	grower_model = "f1c824b3d7bb9ed1",     -- com_deal_cook_m_00
	grower_clip = { 0xe686a6d7, 0xe58ba1fc },     -- the kitchen's work clip
	grower_back = 1.0,
	grower_range = 90,
	prompt_up = 0.65,        -- set 150: was 0.9 over the big pot         -- the Triangle: this high over the floor the pot stands on
	prompt_range = 15,       -- made when you are this close to a pot
	resend = 10,             -- set 162: the pots and plants are asked of the plugin again this often (s)
	prompt_wait = 2,         -- seconds after a pot's Triangle before its next one comes
	timer = true,            -- set 137: a small timer over each growing plant (time to harvest)
	-- Set 159 ("the timers are still moving and look far away from the plant"): the time to harvest
	-- is in the pot's own game prompt ("Water plant  4:32", "Growing  4:32"), which the game keeps
	-- on the plant. The overlay box (drawn from positions a tick old, so it swam) is off.
	timer_overlay = false,
	timer_range = 12,        -- shown when you are this close to the plant
	timer_up = 1.35,         -- this high over the floor the pot stands on (over its prompt)
	gone = 60,               -- this far from the kitchen the pots' props go (as drug_dealer.luau's 60 m)
	key_place = { 0xC3, 0x20, 0x0D },    -- puts it down: A / X, Space, Enter
	key_cancel = { 0xC4, 0x4F, 0x08 },   -- takes it back: B / O, the O key, Backspace
	ticks_per_second = 30,   -- only used when no clock can be read at all
}

-- ---- Set 220 (performance): saves ------------------------------------------------------------
-- vise.storage.set rewrites this script's whole save file each time (1 to 3 ms measured, more on
-- a slow disk or under a virus scanner), and several in one tick made a frame stutter. Saves go
-- through here now: a value that has not changed is not written again, at most one is written a
-- tick (the first at once, the rest on the ticks after), and what still waits is written out
-- when the script unloads. Reads see a value that is still waiting.
do
	local Q = { n = 0, i = 0, t = 0, w = -1 }
	local wait, known, val = {}, {}, {}
	local put, get = vise.storage.set, vise.storage.get
	function CONFIG.sv_get(k)
		if wait[k] then
			return val[k]
		end
		return get(k)
	end
	function CONFIG.sv_set(k, v)
		if type(v) ~= "table" and v ~= nil then
			if not known[k] then
				local ok, old = pcall(get, k)
				known[k] = ok
				val[k] = old
			end
			if known[k] and val[k] == v then
				return true      -- as it is saved already (or waits to be)
			end
		end
		known[k], val[k] = true, v
		if wait[k] then
			return true          -- waits already: the newer value goes out in its turn
		end
		if Q.w ~= Q.t and Q.i >= Q.n then
			Q.w = Q.t
			return put(k, v)     -- nothing written this tick: at once, as before
		end
		wait[k] = true
		Q.n += 1
		Q[Q.n] = k
		return true
	end
	function CONFIG.sv_step(all)     -- every tick; all: write everything that waits (unload)
		Q.t += 1
		while Q.i < Q.n do
			Q.i += 1
			local k = Q[Q.i]
			Q[Q.i] = nil
			wait[k] = nil
			Q.w = Q.t
			pcall(put, k, val[k])
			if not all then
				break
			end
		end
		if Q.i >= Q.n and Q.n > 0 then
			Q.n, Q.i = 0, 0
		end
	end
	pcall(vise.on_unload, function()
		CONFIG.sv_step(true)
	end)
end

local TAG = "drug_grow: "
local N = vise.native.call
local P_ok, Prompt = pcall(require, "prompt_helpers")
local SLOW_ok, SLOW = pcall(require, "drug_slow")      -- set 237: how a plant looks instead of a timer, water twice (lib\drug_slow.luau)
if not SLOW_ok or type(SLOW) ~= "table" or type(SLOW.CONFIG) ~= "table" then
	SLOW = nil
	vise.log(TAG .. "lib\\drug_slow.luau is missing: plants as before set 237")
elseif not SLOW.CONFIG.on then
	SLOW = nil
end

local tick = 0
local clock = 0            -- seconds of play since this file loaded
local timer_ms = nil       -- the game's own clock at the last tick
local pots = {}            -- every pot: { k = kitchen, x, y, z, h, age (-1: empty), w (stages watered, bits), f (fertilised 0/1) }
local near = {}            -- the pots of the kitchen you are near, in order: their props are slots first_slot + i - 1
local near_key = nil
local sent = 0             -- when the props were last asked for
local stove = nil          -- the kitchen within 60 m: { x, y, z, key }
local have = { planter = 0, seed = 0, fert = 0 }
local pad, ps = false, false
local place = nil          -- a pot being put down: { slot, at, sx, sy, age, yes, no, wrong }
local tips = {}            -- the Triangle on each near pot: by pot, { id, text }
local asks = {}            -- what came in on "drug_grow"
local raided = false
local dirty, saved_at = false, 0
local ped = nil
local grown = 0            -- seconds not yet given to the plants
local shown = {}           -- the timers to draw this frame: { x, y, t } (screen pixels, words)
local close = false        -- a growing plant is near enough for its timer
local scr_w, scr_h = 1920, 1080
local bx, by = buffer.create(8), buffer.create(8)     -- (the game writes 8 bytes into each: 4 was too small)
local timer_said = 0       -- the projection's first answers are logged (set 138)
local stage_said = -1000    -- when "they want water again" was last said

local STAGE = CONFIG.grow_minutes * 60 / 3      -- seconds a stage lasts
local growers = {}         -- set 147: the kitchens with a grower (drug_cook.luau says), by key
local grower_sent = {}     -- what the plugin's worker slots 4 to 6 were last sent (set 153: a slot a grower)

-- Set 147: the plugin's slots for the i-th pot of a kitchen and its plant, and how many pots it holds.
local function pot_slot(i)
	return i <= 6 and CONFIG.first_slot + i - 1 or CONFIG.room_slots[i - 6]
end
local function plant_slot(i)
	return i <= 6 and CONFIG.plant_slots[i] or CONFIG.room_plants[i - 6]
end
-- Set 153: is this pot one of those its kitchen's growers tend (the first growers x grower_pots)?
local function tended(p)
	local n = growers[p.k]
	if not n then
		return false
	end
	local i = 0
	for _, q in pots do
		if q.k == p.k then
			i += 1
			if q == p then
				return i <= n * CONFIG.grower_pots
			end
		end
	end
	return false
end

local function pots_max(key)
	return growers[key] and CONFIG.room_pots or CONFIG.max_pots
end

local function say(text)
	if SLOW ~= nil then      -- set 237: no times and no rule; a grown plant is only told of by a grower
		text = SLOW.grow_say(text, growers)
		if text == nil then
			return
		end
	end
	vise.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

-- 0 empty, 1 to 3 growing, 4 grown.
local function stage(p)
	if p.age < 0 then
		return 0
	end
	return math.min(4, math.floor(p.age / STAGE) + 1)
end

local function watered(p, s)
	if SLOW ~= nil then      -- set 237: once when planted, once more any time after
		return SLOW.watered(p.w, s)
	end
	return bit32.band(p.w, bit32.lshift(1, s - 1)) ~= 0
end

local function care(p)
	local n = CONFIG.fertiliser and p.f or 0
	for s = 1, 3 do
		n += watered(p, s) and 1 or 0
	end
	return n
end

local function model(p)      -- set 144: the plant in the pot (nil: none)
	local s = stage(p)
	return s >= 1 and CONFIG.plant[math.min(s, 3)] or nil
end

-- ---- Kept --------------------------------------------------------------------------------------
do
	local ok, text = pcall(CONFIG.sv_get, "pots")
	if ok and type(text) == "string" then
		for _, one in string.split(text, "|") do
			local f = string.split(one, ";")
			local x, y, z = tonumber(f[2]), tonumber(f[3]), tonumber(f[4])
			if f[1] ~= nil and f[1] ~= "" and x and y and z then
				table.insert(pots, { k = f[1], x = x, y = y, z = z, h = tonumber(f[5]) or 0, age = tonumber(f[6]) or -1,
					w = tonumber(f[7]) or 0, f = tonumber(f[8]) or 0 })
			end
		end
	end
end

local function save()
	local parts = {}
	for _, p in pots do
		table.insert(parts, string.format("%s;%.2f;%.2f;%.2f;%.1f;%d;%d;%d", p.k, p.x, p.y, p.z, p.h, math.floor(p.age), p.w, p.f))
	end
	pcall(CONFIG.sv_set, "pots", table.concat(parts, "|"))
	dirty, saved_at = false, clock
end

-- ---- What the other scripts say ----------------------------------------------------------------
pcall(vise.events.on, "drug_stove", function(text)
	local x, y, z = string.match(tostring(text), "^(-?[%d.]+)|(-?[%d.]+)|(-?[%d.]+)$")
	x, y, z = tonumber(x), tonumber(y), tonumber(z)
	stove = (x and y and z) and { x = x, y = y, z = z, key = string.format("%.0f_%.0f", x, y) } or nil
end)
pcall(vise.events.on, "drug_supply", function(text)
	for key, n in string.gmatch(tostring(text), "(%a+)=(%d+)") do
		if have[key] ~= nil then
			have[key] = tonumber(n)
		end
	end
end)
pcall(vise.events.on, "drug_menu", function(text)
	local v = tonumber(string.match(tostring(text), "^[%d.]+")) or 0
	pad, ps = v % 1 > 0, v % 1 > 0.6
end)
pcall(vise.events.on, "drug_grow", function(text)
	if type(text) == "string" and string.sub(text, 1, 8) == "growers|" then      -- set 147
		local was = near_key ~= nil and pots_max(near_key) or nil
		table.clear(growers)
		for _, one in string.split(string.sub(text, 9), ",") do
			local k, n = string.match(one, "^([^:]+):?(%d*)$")      -- set 153: "<kitchen>:<growers>"
			if k ~= nil and k ~= "" then
				growers[k] = n ~= "" and tonumber(n) or 1      -- set 157: 0 = a grow room whose growers stopped
			end
		end
		if was ~= nil and pots_max(near_key) ~= was then
			near_key = "?"      -- the pots of this kitchen are counted again
		end
		return
	end
	if type(text) == "string" and #asks < 4 then
		table.insert(asks, text)
	end
end)
pcall(vise.events.on, "drug_heat", function(text)
	if string.sub(tostring(text), 1, 5) == "raid|" then
		raided = true
	end
end)

local function used(key, n)
	have[key] = math.max(0, have[key] - n)
	pcall(vise.events.emit, "drug_supply_use", key .. "|" .. n)
end

-- ---- The props ---------------------------------------------------------------------------------
local function key_down(k)
	local ok, d = pcall(vise.input.is_key_down, k)
	return ok and d == true
end

local function any_down(keys)
	for _, k in keys do
		if key_down(k) then
			return true
		end
	end
	return false
end

local function where()
	if ped == nil then
		return nil
	end
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return x, y, z
	end
	return nil
end

-- Set 140 ("taking up the things doesnt remove them"): the plugin makes its objects belonging to
-- nobody, and the game deletes an object only for the script that owns it, so the plugin's "PROP D"
-- leaves them standing (and a new one is made beside or into the old). This script finds each
-- one of a model near a spot (OBJECT::GET_CLOSEST_OBJECT_OF_TYPE), claims it
-- (SET_ENTITY_AS_MISSION_ENTITY) and deletes it, as VISE's own lib\npc_director does with peds;
-- one the game still keeps is put out of sight under the ground. Up to 8 a call.
-- Set 162 ("sometimes the pots for the weed dissapear"): the game answers with objects further away
-- than asked (a plant growing a stage took its neighbours' plants, 1.05 and 1.4 m off), so what it
-- finds is only deleted when it stands within r of this spot and is not at another pot of yours.
local sweep_said = 0      -- the first few left-alone answers are logged
local function sweep_one(x, y, z, r, model)
	local n = 0
	for _ = 1, 8 do
		local ok, h = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", x, y, z, r, "0x" .. model, false, false, false)
		if not ok or type(h) ~= "string" or #h ~= 16 or h == string.rep("\0", 16) then
			break
		end
		local ok2, there = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
		if not ok2 or there ~= true then
			break
		end
		local okc, ex, ey = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		if okc and type(ex) == "number" and type(ey) == "number" then
			if (ex - x) ^ 2 + (ey - y) ^ 2 > r * r then
				if sweep_said < 6 then
					sweep_said += 1
					vise.log(TAG .. string.format("sweep: the nearest %s is %.2f m away, left alone", model, math.sqrt((ex - x) ^ 2 + (ey - y) ^ 2)))
				end
				break      -- the nearest is not here: nothing here
			end
			local theirs = false
			for _, q in pots do
				if (q.x - x) ^ 2 + (q.y - y) ^ 2 > 0.01 and (q.x - ex) ^ 2 + (q.y - ey) ^ 2 < 0.2 * 0.2 then
					theirs = true
				end
			end
			if theirs then
				if sweep_said < 6 then
					sweep_said += 1
					vise.log(TAG .. string.format("sweep: the nearest %s is another pot's, left alone", model))
				end
				break
			end
		end
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
		local b = buffer.create(16)
		buffer.writestring(b, 0, h, 16)
		pcall(N, "ENTITY::DELETE_ENTITY", "buf->", b)
		local ok3, still = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
		if ok3 and still == true then
			pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
			pcall(N, "ENTITY::SET_ENTITY_COLLISION", "h,b,b->", h, false, false)
			pcall(N, "ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b,f32->", h, x, y, z - 60, false, false, false, false, 0.0)
		end
		n += 1
	end
	if n > 0 then
		vise.log(TAG .. string.format("swept %d of %s at %.1f %.1f %.1f", n, model, x, y, z))
	end
	return n
end

-- Every plant model there is, also the ones an older set used.
local PLANTS = { "290fe13d5d3a90a4", "48e87822aba27a82", "8d447cdc266049c5" }
local function sweep_plants(x, y, z)
	for _, m in PLANTS do
		sweep_one(x, y, z + 0.3, 0.6, m)      -- on the floor (sets before 144)
		sweep_one(x, y, z + CONFIG.plant_sink + 0.3, 0.6, m)      -- in the pot
	end
end
local function sweep(x, y, z)
	sweep_one(x, y, z + 0.3, 0.6, CONFIG.empty)
	sweep_one(x, y, z + 0.3, 0.8, CONFIG.empty_old)      -- set 150
	sweep_plants(x, y, z)
end

-- Set 144: two props a pot, the round pot (slot first_slot + i - 1) and the plant sunk into it
-- (plant_slots[i]). `fresh`: what earlier visits left standing goes first.
local function ask(i, fresh)
	local p = near[i]
	local m = model(p)
	local slot, pslot = pot_slot(i), plant_slot(i)
	if fresh then
		vise.log("drug_dealer: PROP D " .. slot)
		if pslot ~= nil then
			vise.log("drug_dealer: PROP D " .. pslot)
		end
		sweep(p.x, p.y, p.z)
		p.sent = false
	elseif p.sent ~= m then      -- the plant changed: the old one goes for good
		if pslot ~= nil then
			vise.log("drug_dealer: PROP D " .. pslot)
		end
		sweep_plants(p.x, p.y, p.z)
	end
	p.sent = m
	vise.log(string.format("drug_dealer: PROP S %d %s %.2f %.2f %.2f %.1f", slot, CONFIG.empty, p.x, p.y, p.z, p.h))
	if m ~= nil and pslot ~= nil then
		vise.log(string.format("drug_dealer: PROP S %d %s %.2f %.2f %.2f %.1f", pslot, m, p.x, p.y, p.z + CONFIG.plant_sink, p.h))
	end
end

local function tip_drop(p)
	if tips[p] ~= nil then
		pcall(Prompt.remove, tips[p].id)
		tips[p] = nil
	end
end

-- The pots of the kitchen you are near: asked of the plugin when you come, taken away when
-- you leave, asked again once a minute (one that is there is left alone).
local function near_drop()
	for i, p in near do
		vise.log("drug_dealer: PROP D " .. pot_slot(i))
		if plant_slot(i) ~= nil then
			vise.log("drug_dealer: PROP D " .. plant_slot(i))      -- set 144
		end
		tip_drop(p)
	end
	if place ~= nil then
		vise.log("drug_dealer: PROP D " .. place.slot)
		place = nil
	end
	near, near_key = {}, nil
end

local function near_load(key)
	near, near_key = {}, key
	for _, p in pots do
		if p.k == key and #near < pots_max(key) then
			table.insert(near, p)
		end
	end
	for i in near do
		ask(i, true)      -- set 140: what earlier visits left standing goes first
	end
	sent = clock
end

local function near_keep()
	local key = stove ~= nil and stove.key or nil
	if key ~= near_key then
		if near_key ~= nil then
			near_drop()
		end
		if key ~= nil then
			near_load(key)
		end
	elseif key ~= nil and clock - sent > CONFIG.resend then      -- set 162: was 60 s (one the game took away comes back sooner)
		for i in near do
			ask(i)
		end
		sent = clock
	end
end

-- ---- The Triangle on a pot ----------------------------------------------------------------------
-- What the prompt on a pot says (nil: none: the plant wants nothing just now).
local function words(p)
	local s = stage(p)
	if s == 0 then
		return "Plant seed"
	elseif s == 4 then
		return "Harvest"
	elseif not watered(p, s) then
		return "Water plant"
	elseif CONFIG.fertiliser and p.f == 0 and have.fert > 0 then
		return "Add fertiliser"
	end
	return nil
end

-- Set 159: the prompt's words with the time to harvest ("m:ss") while the plant grows, and what
-- pressing it does (nil: nothing; "Growing" only shows the time).
local function tip_words(p)
	if SLOW ~= nil then      -- set 237: how the plant looks, not the time left
		local w = words(p)
		return SLOW.plant_words(w, stage(p), p.age + grown, 3 * STAGE), w
	end
	local w = words(p)
	local s = stage(p)
	if CONFIG.timer and s >= 1 and s <= 3 then
		local left = math.ceil(3 * STAGE - (p.age + grown))
		if left > 0 then
			return (w or "Growing") .. "  " .. string.format("%d:%02d", left // 60, left % 60), w
		end
	end
	return w, w
end

local function tips_keep(x, y)
	if not P_ok or type(Prompt) ~= "table" then
		return
	end
	for _, p in near do
		local t = tips[p]
		local text, act = nil, nil
		if place == nil and x ~= nil and clock >= (p.quiet or 0) and (p.x - x) ^ 2 + (p.y - y) ^ 2 <= CONFIG.prompt_range ^ 2 then
			text, act = tip_words(p)
		end
		if t ~= nil and (text == nil or act ~= t.act or (tick % 120 == 13 and not Prompt.exists(t.id))) then
			tip_drop(p)
			t = nil
		end
		if t ~= nil and text ~= t.text then      -- set 159: only the time changed
			pcall(Prompt.set_text, t.id, text)
			t.text = text
		end
		if text ~= nil and t == nil and clock - (p.tip_failed or -100) > 10 then
			local ok, id = pcall(Prompt.at, p.x, p.y, p.z + CONFIG.prompt_up, text)
			if ok and type(id) == "number" then
				tips[p] = { id = id, text = text, act = act }
			else
				p.tip_failed = clock
				vise.log(TAG .. "the game made no prompt for a pot: " .. tostring(id))
			end
		end
	end
end

local function minutes(seconds)
	return math.max(1, math.ceil(seconds / 60))
end

-- A pot's prompt was pressed.
local function pot_use(p)
	local s = stage(p)
	if s == 0 then
		if have.seed < 1 then
			say("You have no Weed seed. The Cook sells them (Growing and cutting).")
			return
		end
		used("seed", 1)
		p.age, p.w, p.f = 0, 0, 0
		say("Seed planted. Keep it watered as it grows and it gives you more.")
	elseif s == 4 then
		local points = care(p)
		local grams = math.floor((CONFIG.base_ounces + CONFIG.care_ounces * points) * CONFIG.grams_per_ounce + 0.5)
		-- Set 147 ("each ounce of weed harvested should be one ingame weed given"): drug_cook.luau
		-- hands it over as the game's Weed, an ounce each.
		pcall(vise.events.emit, "drug_cook", "hand|" .. CONFIG.drug .. "|" .. grams)
		p.age, p.w, p.f = -1, 0, 0
		local most = CONFIG.fertiliser and 4 or 3
		vise.log(TAG .. string.format("harvest: %d g (care %d of %d)", grams, points, most))
		say(string.format("Harvested %s oz of %s (%s).", tostring(grams / CONFIG.grams_per_ounce), CONFIG.drug,
			points >= most and "well looked after" or (points == 0 and "never watered" or "it went thirsty at times")))
	elseif not watered(p, s) then
		p.w = bit32.bor(p.w, bit32.lshift(1, s - 1))
		say(string.format("Watered. %s.", s == 3 and "Harvest is next" or "It will want water again as it grows"))
	elseif CONFIG.fertiliser and p.f == 0 and have.fert > 0 then
		used("fert", 1)
		p.f = 1
		say("Fertiliser added: a bigger harvest from this plant.")
	end
	for i, q in near do      -- its look may have changed
		if q == p then
			ask(i)
		end
	end
	tip_drop(p)
	p.quiet = clock + CONFIG.prompt_wait      -- the next thing it wants is asked a moment later, not under the same press
	dirty = true
	save()
end

-- ---- Putting a pot down, taking one up ----------------------------------------------------------
-- A step in front of you, on the floor you stand on, facing you.
local function front()
	local x, y, z = where()
	if x == nil then
		return nil
	end
	local ok, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
	if not ok or type(fx) ~= "number" or type(fy) ~= "number" then
		fx, fy = 0, 1
	end
	-- (A heading is in degrees, 0 = north, turning left.)
	return { x = x + fx * CONFIG.ahead, y = y + fy * CONFIG.ahead, z = z - 1.0, h = math.deg(math.atan2(fx, -fy)) % 360 }
end

local function spot_wrong(at)
	if stove == nil then
		return "not at a drug lab of yours"
	elseif (stove.x - at.x) ^ 2 + (stove.y - at.y) ^ 2 > CONFIG.reach ^ 2 then
		return "too far from the drug lab"
	elseif (stove.x - at.x) ^ 2 + (stove.y - at.y) ^ 2 < CONFIG.apart ^ 2 then
		return "on top of the drug lab"
	end
	for _, p in near do
		if (p.x - at.x) ^ 2 + (p.y - at.y) ^ 2 < CONFIG.apart ^ 2 then
			return "on top of another pot"
		end
	end
	return nil
end

local function place_begin()
	if stove == nil then
		say("Plant pots go at a drug lab of yours: stand at it.")
	elseif #near >= pots_max(near_key) then
		say("This drug lab has its " .. pots_max(near_key) .. " pots." .. (growers[near_key] and "" or (" A grow room holds " .. CONFIG.room_pots .. ".")))
	elseif have.planter < 1 then
		say("You have no plant pot. The Cook sells them (Growing and cutting).")
	else
		place = { slot = pot_slot(#near + 1), age = 0, last = 0, yes = true, no = true, auto = true }      -- (place_step says how)
	end
end

-- ---- Set 149: smooth placing and the fine-tune (as drug_cook.luau's) --------------------------------
local FINE_UP, FINE_DOWN, FINE_LEFT, FINE_RIGHT = { 0xCB, 0x26 }, { 0xCC, 0x28 }, { 0xCD, 0x25 }, { 0xCE, 0x27 }
local FINE_TURN_L, FINE_TURN_R = { 0xC9, 0x51 }, { 0xCA, 0x45 }      -- LT / Q, RT / E

local function view_dir(fx, fy)
	local ok, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if ok and type(rz) == "number" and rz == rz then
		if math.abs(rz) > 6.4 then
			rz = math.rad(rz)
		end
		return -math.sin(rz), math.cos(rz)
	end
	return fx, fy
end

local function glide(s, at, step)
	if s == nil then
		return { x = at.x, y = at.y, z = at.z, h = at.h }
	end
	local k = 1 - math.exp(-CONFIG.place_glide * step)
	local dh = (at.h - s.h + 540) % 360 - 180
	s.x, s.y, s.z, s.h = s.x + (at.x - s.x) * k, s.y + (at.y - s.y) * k, s.z + (at.z - s.z) * k, (s.h + dh * k) % 360
	return s
end

local function fine_spot(f, step)
	key_down(f.follow and 0xBA or 0xDA)      -- the game's controls stay off this frame (0xBA: but walking, plugin 0.46.0)
	local ay = (any_down(FINE_UP) and 1 or 0) - (any_down(FINE_DOWN) and 1 or 0)
	local ax = (any_down(FINE_RIGHT) and 1 or 0) - (any_down(FINE_LEFT) and 1 or 0)
	local t = (any_down(FINE_TURN_R) and 1 or 0) - (any_down(FINE_TURN_L) and 1 or 0)
	f.h = (f.h - t * CONFIG.fine_turn * step) % 360
	if f.follow then      -- set 152: it stays in front of you as you walk
		local x0, y0, z0 = where()
		if x0 == nil then
			return nil
		end
		local ok, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
		if not ok or type(fx) ~= "number" or type(fy) ~= "number" or fx ~= fx then
			fx, fy = 0, 1
		end
		local n = math.sqrt(fx * fx + fy * fy)
		if n < 0.01 then
			fx, fy, n = 0, 1, 1
		end
		fx, fy = fx / n, fy / n
		f.held = (ax ~= 0 or ay ~= 0) and f.held + step or 0
		if ax ~= 0 or ay ~= 0 then
			local v = (f.held > 0.6 and CONFIG.fine_fast or CONFIG.fine_speed) * step
			f.of = math.clamp(f.of + ay * v, -0.5, 2.5)
			f.os = math.clamp(f.os + ax * v, -2, 2)
		end
		local d = CONFIG.ahead + f.of
		return { x = x0 + fx * d + fy * f.os, y = y0 + fy * d - fx * f.os, z = z0 - 1.0, h = f.h }
	end
	if ax ~= 0 or ay ~= 0 then
		f.held += step
		local v = (f.held > 0.6 and CONFIG.fine_fast or CONFIG.fine_speed) * step
		local fx, fy = view_dir(f.fx, f.fy)
		local ox, oy = f.ox + (fx * ay + fy * ax) * v, f.oy + (fy * ay - fx * ax) * v
		local n = math.sqrt(ox * ox + oy * oy)
		if n > CONFIG.fine_reach then
			ox, oy = ox / n * CONFIG.fine_reach, oy / n * CONFIG.fine_reach
		end
		f.ox, f.oy = ox, oy
	else
		f.held = 0
	end
	return { x = f.x + f.ox, y = f.y + f.oy, z = f.z, h = f.h }
end

local function fine_begin(at)
	local ok, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
	if not ok or type(fx) ~= "number" or type(fy) ~= "number" or fx ~= fx then
		fx, fy = 0, 1
	end
	return { x = at.x, y = at.y, z = at.z, h = at.h, ox = 0, oy = 0, held = 0, fx = fx, fy = fy, follow = key_down(0x9D), of = 0, os = 0 }
end

local function fine_say()
	if key_down(0x9D) then      -- set 152: walking while placing
		if pad then
			say("Placing a plant pot: walk it where it goes. D-pad moves it, " .. (ps and "L2 / R2" or "LT / RT") .. " turn it. "
				.. (ps and "X" or "A") .. ": put it down. " .. (ps and "Circle" or "B") .. ": cancel.")
		else
			say("Placing a plant pot: walk it where it goes. Arrow keys move it, Q / E turn it. Space: put it down. O: cancel.")
		end
	elseif pad then
		say("Placing a plant pot: D-pad moves it, " .. (ps and "L2 / R2" or "LT / RT") .. " turn it. "
			.. (ps and "X" or "A") .. ": put it down. " .. (ps and "Circle" or "B") .. ": walk it about.")
	else
		say("Placing a plant pot: arrow keys move it, Q / E turn it. Space: put it down. O: walk it about.")
	end
end

local function place_step(step)
	local p = place
	p.age += step
	local at = front()
	if at ~= nil and p.fine == nil and p.walk_h ~= nil then      -- set 149b: it keeps facing the way you turned it
		at.h = p.walk_h
	end
	if at ~= nil and p.fine == nil and p.auto then      -- set 149b: it starts in the fine-tune
		p.auto = nil
		p.fine = fine_begin(at)
		fine_say()
	end
	if at ~= nil and p.fine ~= nil then
		at = fine_spot(p.fine, step)
	end
	if at == nil or stove == nil then
		vise.log("drug_dealer: PROP D " .. p.slot)
		if p.at ~= nil then
			sweep(p.at.x, p.at.y, p.at.z)
		end
		place = nil
		return
	end
	-- set 149: what is shown glides; p.at is the spot itself (where the pot goes)
	local s = glide(p.show, at, step)
	p.show, p.at = s, at
	local far = p.sent == nil and 1 or (s.x - p.sent.x) ^ 2 + (s.y - p.sent.y) ^ 2 + (s.z - p.sent.z) ^ 2
		+ ((s.h - p.sent.h + 540) % 360 - 180) ^ 2 * 0.0001
	if far > 0.0001 and p.age - p.last > 0.03 then
		p.sent, p.last = { x = s.x, y = s.y, z = s.z, h = s.h }, p.age
		vise.log(string.format("drug_dealer: PROP S %d %s %.3f %.3f %.3f %.1f", p.slot, CONFIG.empty, s.x, s.y, s.z, s.h))
	end
	local yes, no = any_down(CONFIG.key_place), any_down(CONFIG.key_cancel)
	if no and not p.no and p.fine ~= nil and not p.fine.follow then
		p.walk_h = p.fine.h
		p.fine = nil
		say("Walk the pot to a spot. " .. (pad and (ps and "X" or "A") or "Space") .. ": place it there. "
			.. (pad and (ps and "Circle" or "B") or "O") .. ": cancel.")
	elseif yes and not p.yes and p.age > 0.3 and p.fine == nil then
		p.fine = fine_begin(at)
		fine_say()
	elseif no and not p.no then
		vise.log("drug_dealer: PROP D " .. p.slot)
		if p.at ~= nil then
			sweep(p.at.x, p.at.y, p.at.z)      -- set 140
		end
		place = nil
		say("The plant pot is not put down.")
	elseif yes and not p.yes and p.age > 0.3 then
		local wrong = spot_wrong(p.at)
		if wrong ~= nil then
			say("The pot cannot stand there: " .. wrong .. ".")
		else
			local pot = { k = stove.key, x = p.at.x, y = p.at.y, z = p.at.z, h = p.at.h, age = -1, w = 0, f = 0 }
			table.insert(pots, pot)
			table.insert(near, pot)
			place = nil
			used("planter", 1)
			ask(#near)
			save()
			vise.log(TAG .. string.format("a pot at kitchen %s: %.2f %.2f %.2f (%d there)", pot.k, pot.x, pot.y, pot.z, #near))
			say("The plant pot stands there now. Triangle / Y on it plants a Weed seed.")
			return
		end
	end
	p.yes, p.no = yes, no
end

-- The pot of this kitchen nearest to you comes up again; the others keep their order. Set 139
-- ("the player can remove each appliance and pot easy"): any pot, not only an empty one: a grown
-- plant in it is harvested first, a growing one is lost.
local function take_up()
	local x, y = where()
	local best, best_d = nil, math.huge
	for i, p in near do
		local d = x ~= nil and (p.x - x) ^ 2 + (p.y - y) ^ 2 or i
		if d < best_d then
			best, best_d = i, d
		end
	end
	if best == nil then
		say("No plant pot stands at this drug lab.")
		return
	end
	local key = near_key
	local pot = near[best]
	local lost = ""
	if stage(pot) == 4 then
		pot_use(pot)      -- the harvest, into the stash on you
	elseif pot.age >= 0 then
		lost = " The plant in it was not grown yet: it is gone."
	end
	near_drop()
	sweep(pot.x, pot.y, pot.z)      -- set 140: the game keeps it otherwise
	table.remove(pots, table.find(pots, pot))
	near_load(key)
	used("planter", -1)
	save()
	say("Plant pot taken up. You have " .. have.planter .. "." .. lost)
end

-- ---- Time -----------------------------------------------------------------------------------------
-- How long this tick was: the game's own clock (it stops while the game is paused), else what
-- VISE says, else a thirtieth of a second.
local function real_step(dt)
	local s = (type(dt) == "number" and dt > 0.0005 and dt < 0.5) and dt or 1 / CONFIG.ticks_per_second
	local ok, ms = pcall(N, "MISC::GET_GAME_TIMER", "->i32")
	if ok and type(ms) == "number" then
		if timer_ms ~= nil and ms > timer_ms and ms - timer_ms < 2000 then
			s = (ms - timer_ms) / 1000
		elseif timer_ms ~= nil and ms == timer_ms then
			s = 0
		end
		timer_ms = ms
	end
	return s
end

-- The plants grow. A plant that enters a new stage, or is grown, is said once for all of them.
local function grow(seconds)
	local dry, ready = 0, 0
	for _, p in pots do
		if p.age >= 0 and p.age < 3 * STAGE then
			local before = stage(p)
			p.age = math.min(3 * STAGE, p.age + seconds)
			dirty = true      -- (kept every half minute: a plant's age outlives the game closing)
			local now = stage(p)
			if now ~= before then
				dirty = true
				if tended(p) then
					-- set 147: his to see to (tend)
				elseif now == 4 then
					ready += 1
				else
					dry += 1
				end
				for i, q in near do
					if q == p then
						ask(i)
					end
				end
			end
		end
	end
	if ready > 0 then
		say(ready == 1 and "A plant of yours is grown: harvest it at its drug lab." or (ready .. " plants of yours are grown: harvest them."))
	elseif dry > 0 and clock - stage_said > 120 then
		stage_said = clock
		say("Your plants have grown a stage: they want water again.")
	end
end

-- ---- The grower (set 147) -----------------------------------------------------------------------
-- In a grow room every empty pot is planted, every stage watered and every grown plant
-- harvested and planted again; drug_cook.luau is told what he bought and what he harvested.
local function tend()
	for _, p in pots do
		if tended(p) then
			local s, changed = stage(p), false
			if s == 4 then
				local grams = math.floor((CONFIG.base_ounces + CONFIG.care_ounces * care(p)) * CONFIG.grams_per_ounce + 0.5)
				pcall(vise.events.emit, "drug_cook", "crop|" .. p.k .. "|" .. grams)
				vise.log(TAG .. string.format("grower: harvest %d g at %s", grams, p.k))
				p.age = -1
				s = 0
			end
			if s == 0 then
				pcall(vise.events.emit, "drug_cook", "seed|" .. p.k)
				p.age, p.w, p.f = 0, 0, 0
				s, changed = 1, true
			end
			if not watered(p, s) then
				p.w = bit32.bor(p.w, bit32.lshift(1, s - 1))
				changed = true
			end
			if changed then
				dirty = true
				for i, q in near do
					if q == p then
						ask(i)
					end
				end
			end
		end
	end
end

-- He stands at the first pot of the grow room you are near, facing it, working. Set 153: a grow
-- room has up to 3 growers (worker slots 4 to 6; 5 and 6 need plugin 0.46.0), each at the first of
-- the 5 pots that are his.
local function grower_keep(x, y)
	local n = near_key ~= nil and growers[near_key] or 0
	for i = 1, 3 do
		local p = i <= n and near[(i - 1) * CONFIG.grower_pots + 1] or nil
		local spot = nil
		if p ~= nil and x ~= nil and (p.x - x) ^ 2 + (p.y - y) ^ 2 <= CONFIG.grower_range ^ 2 then
			local rad = math.rad(p.h)
			spot = string.format("%.2f %.2f %.2f %.1f", p.x - math.sin(rad) * CONFIG.grower_back, p.y + math.cos(rad) * CONFIG.grower_back,
				p.z, (p.h + 180) % 360)
		end
		local slot = 3 + i
		if spot == nil then
			if grower_sent[i] ~= nil then
				grower_sent[i] = nil
				vise.log("drug_dealer: WORK D " .. slot)
			end
		elseif spot ~= grower_sent[i] or tick % 1800 == 13 then
			grower_sent[i] = spot
			vise.log(string.format("drug_dealer: WORK S %d %s %s %08x %08x", slot, spot, CONFIG.grower_model, CONFIG.grower_clip[1], CONFIG.grower_clip[2]))
		end
	end
end

-- ---- The timers (set 137) ------------------------------------------------------------------------
-- Where each near plant's timer goes on screen is worked out every tick (the game's own
-- projection, GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD) and drawn on the HUD.
local function timer_text(p)
	local left = 3 * STAGE - (p.age + grown)
	if stage(p) == 4 or left <= 0 then
		return "Ready"
	end
	left = math.ceil(left)
	return string.format("%d:%02d", left // 60, left % 60)
end

local function timers_step()
	table.clear(shown)
	if not CONFIG.timer or not CONFIG.timer_overlay or not close or place ~= nil then
		return
	end
	local x, y = where()
	if x == nil then
		return
	end
	local rx, ry = 1, 0      -- set 156: the camera's right
	local okc, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if okc and type(rz) == "number" and rz == rz then
		if math.abs(rz) > 6.4 then
			rz = math.rad(rz)
		end
		rx, ry = math.cos(rz), math.sin(rz)
	end
	for _, p in near do
		if p.age >= 0 and (p.x - x) ^ 2 + (p.y - y) ^ 2 <= CONFIG.timer_range ^ 2 then
			local side = CONFIG.timer_sides[math.clamp(stage(p), 1, 3)]
			local ok, on = pcall(N, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", p.x + rx * side[2], p.y + ry * side[2],
				p.z + side[1], bx, by)
			if timer_said < 3 then      -- set 158: also where the pot itself is on screen, for the gap
				timer_said += 1
				local ex, ey = buffer.readf32(bx, 0), buffer.readf32(by, 0)
				local okp, onp = pcall(N, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", p.x, p.y, p.z + side[1], bx, by)
				vise.log(TAG .. string.format("timer: the game's projection answered %s %s (%.3f, %.3f), screen %dx%d; the pot at (%.3f, %.3f) %s, %.0f px apart",
					tostring(ok), tostring(on), ex, ey, scr_w, scr_h, buffer.readf32(bx, 0), buffer.readf32(by, 0), tostring(okp and onp),
					math.sqrt(((ex - buffer.readf32(bx, 0)) * scr_w) ^ 2 + ((ey - buffer.readf32(by, 0)) * scr_h) ^ 2)))
				buffer.writef32(bx, 0, ex)
				buffer.writef32(by, 0, ey)
			end
			if ok and on == true then
				local sx, sy = buffer.readf32(bx, 0), buffer.readf32(by, 0)
				if sx > 0 and sx < 1 and sy > 0 and sy < 1 then
					table.insert(shown, { x = sx * scr_w, y = sy * scr_h, t = timer_text(p) })
				end
			end
		end
	end
end

local hud_said = false
local function hud_draw()
	local rect, text = vise.ui.draw_rect, vise.ui.draw_text
	local u = math.max(1, scr_h / 1080)
	for _, s in shown do
		local ok, w, h = pcall(vise.ui.measure_text, s.t)
		if not ok or type(w) ~= "number" or w <= 0 then
			w, h = #s.t * 8, 14
		end
		rect(s.x + 4 * u, s.y - h / 2 - 3 * u, w + 12 * u, h + 6 * u, 0, 0, 0, 0.55, 4 * u)      -- set 156: it starts beside the plant
		local g = s.t == "Ready" and 1 or 0.95
		text(s.x + 10 * u, s.y - h / 2, s.t, s.t == "Ready" and 0.55 or 1, g, s.t == "Ready" and 0.55 or 1, 0.95)
	end
end
pcall(vise.ui.on_hud, function()
	if #shown == 0 then
		return
	end
	local ok, why = pcall(hud_draw)
	if not hud_said then      -- set 138: the first drawing is logged (and why, if it failed)
		hud_said = true
		vise.log(TAG .. "timer drawn: " .. (ok and string.format("%s at %.0f, %.0f", shown[1] and shown[1].t or "?", shown[1] and shown[1].x or 0,
			shown[1] and shown[1].y or 0) or ("failed: " .. tostring(why))))
	end
end)

pcall(vise.on_unload, function(why)
	save()
	if why ~= "shutdown" then
		near_drop()
	end
end)

vise.log(TAG .. string.format("loaded: %d pots; a plant takes %d min and gives %s to %s ounces", #pots, CONFIG.grow_minutes,
	tostring(CONFIG.base_ounces), tostring(CONFIG.base_ounces + (CONFIG.fertiliser and 4 or 3) * CONFIG.care_ounces)))

vise.on_tick(function(dt)
	CONFIG.sv_step()      -- set 220: one waiting save a tick
	if not CONFIG.enabled then
		return
	end
	tick += 1
	local step = real_step(dt)
	clock += step
	grown += step
	local pressed = nil
	for p, t in tips do
		if Prompt.pressed(t.id) then
			pressed = p
		end
	end
	if raided then      -- the police tore the plants out; the pots stay
		raided = false
		local n = 0
		for _, p in pots do
			if p.age >= 0 then
				p.age, p.w, p.f = -1, 0, 0
				n += 1
			end
		end
		if n > 0 then
			for i in near do
				ask(i)
			end
			save()
			say("The police tore out " .. (n == 1 and "your plant" or ("your " .. n .. " plants")) .. ". The pots are still there.")
		end
	end
	if place == nil and pressed == nil and #asks == 0 and not close and tick % 30 ~= 13 then
		if #shown > 0 then
			table.clear(shown)
		end
		return
	end
	local ok, h = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	ped = ok and vise.native.handle_valid(h) and h or nil
	if tick % 30 == 13 then
		grow(grown)
		grown = 0
		tend()      -- set 147
		local n = 0
		for _, p in pots do
			n += p.age >= 0 and 1 or 0
		end
		pcall(vise.events.emit, "drug_grow_n", tostring(n))
		if dirty and clock - saved_at > 30 then
			save()
		end
	end
	near_keep()
	while #asks > 0 do
		local a = table.remove(asks, 1)
		if place ~= nil then
			-- one at a time
		elseif a == "place" then
			place_begin()
		elseif a == "take" then
			take_up()
		end
	end
	if place ~= nil then
		place_step(step)
		pcall(vise.events.emit, "drug_busy", "place")      -- set 238: A puts it down, so A alone takes no text (drug_menu)
	end
	if pressed ~= nil and place == nil and table.find(near, pressed) and words(pressed) ~= nil then      -- set 159: "Growing" does nothing
		pot_use(pressed)
	end
	if tick % 30 == 13 or pressed ~= nil then
		local x, y = where()
		tips_keep(x, y)
		if tick % 30 == 13 then
			grower_keep(x, y)      -- set 147
		end
		close = false       -- a growing plant near enough for its timer
		if CONFIG.timer and x ~= nil then
			for _, p in near do
				if p.age >= 0 and (p.x - x) ^ 2 + (p.y - y) ^ 2 <= (CONFIG.timer_range + 5) ^ 2 then
					close = true
				end
			end
		end
	end
	if tick % 300 == 13 then
		local bw, bh = buffer.create(8), buffer.create(8)
		local ok = pcall(N, "GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", bw, bh)
		local w, h = buffer.readi32(bw, 0), buffer.readi32(bh, 0)
		if ok and w >= 640 and w <= 16384 and h >= 480 and h <= 8640 then
			scr_w, scr_h = w, h
		end
	end
	timers_step()
end)
