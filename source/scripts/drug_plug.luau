-- Drug Dealer: the Plug (VISE Luau script, GTA VI 1.0.2.1).
--
-- The Plug sells the game's own drug items for cash, at Miami's wholesale prices, but only a few of each per
-- in-game day. What you buy lands in your inventory like any other item, ready for the
-- kitchen (bin\scripts\drug_dealer.luau).
--
-- The game only lets you carry these drugs inside a Stash Bag, and it takes the bag away
-- as soon as it is empty. So when you have none, the Plug hands you one with the deal.
--
-- To buy, lock on to him (hold the left trigger) and press Triangle / Y: his own menu opens.
-- What he says is shown by drug_ui.luau; this file draws nothing. His body (a ped the helper
-- plugin makes when you come near, his car behind him, trunk open): spawn_ped / car below.
--
-- The helper plugin drug-inv.asi takes the cash and gives the item ("drug_dealer: INV B ..."
-- in vise.log); the carried count shows the deal went through. More stock with reputation:
-- STOCK_TIMES below.
--
-- Edit CONFIG and STOCK below and save: the file reloads live. Today's stock and the Plug's
-- spot are kept.

local CONFIG = {
	enabled = true,
	range = 4.0,         -- metres from the Plug's spot that count as "next to him"
	spawn_ped = true,    -- give the Plug a body
	ped_model = "9cdafed8c987ad1a", -- the game's "Drug Supply" ped (16 hex digits)
	ped_range = 80.0,    -- he is created when you come this close to his spot
	calm_range = 30.0,   -- set 221: this near his spot he is looked at three times a second: a fight with you is stopped
	place_ahead = 1.5,   -- metres in front of you where "put the Plug here" puts him
	-- His spot for everyone who installs the mod: x, y, z and the way he faces (degrees). With
	-- home_fixed he always stands there and the app cannot move him; without it this is only
	-- where he is until you put him somewhere else. "" = no spot of the mod's own.
	home = "-836.34,1442.23,3.94,0",
	home_fixed = true,
	-- His car, behind him with its rear towards him (needs drug-inv.asi 0.11). It needs about
	-- six metres of free ground behind the spot you put him at.
	car = true,
	car_model = "ac66da55bed1eb5f", -- the Gallivanter Baller ("baller2"); the Baller ST-D is "40992ee4e6b8203d"
	car_back = 3.5,      -- metres behind him where its middle goes
	car_door = 11,       -- the door that stands open: 11 the trunk, 10 the hood, -1 none
	-- Dealing by locking on. The helper plugin answers these two key codes: lock_alive is "down"
	-- while it can tell a lock-on to him; lock_key, asked while you stand with him, puts the
	-- prompt on him while you are locked on and is "down" once when you press it. 0 = the old
	-- way: buy from the O menu.
	lock_key = 0x96,
	lock_alive = 0x95,
	lock_text = "The Plug",  -- what the prompt says (14 letters at most); set 141: his name when you lock on (was "Deal")
	tag_name = "",   -- set 141 ("there was a weird name ... just floating"): none over his head; set 138 had "The Plug"
	unit_grams = 28,     -- set 189z23: one of what he sells is an ounce (the size of the package he hands you)
	hand_over = 9,       -- he hands you what you bought (1 to 5 are ways of doing it, 9 tries them in turn, 0 = none)
	-- Set 68: kitchen raids, and ways to cool off. The heat itself is drug_dealer.luau's
	-- (CONFIG.heat there); cool = false switches all of this off.
	-- A raid: while your heat is at raid_level (4 = BURNING) and drugs are stashed in a kitchen,
	-- the police may plan one: raid_chance percent every raid_check_seconds. The Plug hears of
	-- it and tells you. raid_warn_seconds later they come, unless your heat is below raid_still
	-- (3 = HOT) by then or you paid them off. What is stashed is seized; if you are in the
	-- kitchen the game puts raid_stars wanted stars on you. raid_heat is what a raid that found
	-- drugs does to your heat while you were away, raid_empty_heat one that found nothing.
	-- No other raid for raid_gap_minutes.
	-- Cooling off, from the app's first page: the lawyer costs lawyer dollars (from the cash you
	-- carry): your heat is gone (set 76), and the next time you are arrested you keep your drugs. (Set 73, "remove paying
	-- off police": there is no pay-off any more.)
	cool = {
		ticks_per_second = 43,
		raid = true, raid_level = 4, raid_still = 3, raid_check_seconds = 60, raid_chance = 25,
		raid_plant = 2,      -- set 135: each weed plant growing at a kitchen (drug_grow.luau) adds this to raid_chance
		raid_warn_seconds = 180, raid_stars = 3, raid_heat = -30, raid_empty_heat = -15, raid_gap_minutes = 20,
		lawyer = 15000,
	},
	-- Set 210 ("i want to add a fronting system where the plugs can front you ... but if you dont
	-- pay back there are reprocussions"; the user chose: drugs on credit, one in-game day to pay,
	-- warnings first, then shooters and his men taking it back). In a plug's list the row
	-- "Paying cash" turns into "Taking it on the front": what you pick then costs nothing now and
	-- goes on what you owe him, with `fee` percent on top. From reputation level `tier`; at most
	-- limit[level] dollars of drugs (before the fee) owed at a time, to one plug at a time.
	-- "Pay back what you owe" in his list takes the cash you carry, up to what you owe.
	-- `minutes` of the game's clock to pay (1440 = one in-game day, 48 minutes of play); he
	-- warns you when warn[1] and warn[2] minutes are left. After that, until it is paid or taken
	-- back: every gap[1] to gap[2] game minutes (the first `first` minutes after the deadline)
	-- his men either clean out a corner or a stash of yours that you are not at, or come for you
	-- in a car (`models`; lib\drug_turf.luau drives it). Killed while they are after you: the
	-- cash and the drugs you carried count against what you owe. What they take is counted at
	-- the street price. Nothing happens during a story mission. The numbers are my picks.
	-- front = false switches all of this off.
	front = {
		enabled = true, tier = 2, limit = { 0, 3000, 10000, 30000 }, fee = 20,
		minutes = 1440, warn = { 720, 120 }, first = 30, gap = { 90, 180 },
		models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6" },
	},
	-- Sets 71 and 73: corner crews that sell for you.
	-- From reputation tier 3 (weight mover: you sell pounds) the app's first page offers "Hire a
	-- corner here": `fee` dollars from the cash you carry, and a crew works the spot you stand
	-- on (outdoors, on foot, `apart` metres or more from your other corners). count[tier] is how
	-- many corners you may have. Within `range` metres of one the app has rows to hand its crew
	-- drugs from what you carry, to collect, and to close it (stock and cash come back to you,
	-- the fee does not). While the game runs each crew sells `sale_grams` every `sale_seconds`,
	-- at the street price of a gram below, and keeps `cut` percent.
	-- The crew you see (needs drug-inv.asi 0.18.0; five and their idle clips 0.20.0): crew_size
	-- people of crew_models (set 78: hood gang characters) while you are within crew_range
	-- metres. crew_spots: where each stands from the spot (metres east, north; whom he faces,
	-- 0 = away from the spot; his idle clip: 1 arms crossed, 2 on his phone, 3 arms crossed).
	-- Heat: every heat_grams your corners sell is one point of heat.
	-- A police raid on a corner: while your heat is at raid_level (3 = HOT) or more and a corner
	-- holds drugs or cash, raid_chance percent every check_seconds. The Plug tells you;
	-- raid_warn_seconds later they come, unless your heat is below raid_level by then. What the
	-- corner holds is seized (the cash too, if you did not collect it); if you stand there the
	-- game puts raid_stars wanted stars on you. raid_heat is what a raid does to your heat. No
	-- other raid on that corner for raid_gap_minutes.
	-- A rival crew: a corner you are not at that holds hit_from dollars or more (cash and what
	-- its drugs will bring), hit_chance percent every check_seconds. Your crew tells you; show
	-- your face there within hit_warn_seconds and the rivals back off, else they take the cash
	-- and the drugs. No other try on that corner for hit_gap_minutes.
	-- raid = false / hit = false: none of that. corner = false switches all of this off.
	corner = {
		count = { 0, 0, 1, 3 }, fee = 15000, range = 25, apart = 150, cut = 30, sale_seconds = 15, sale_grams = 2,
		icon = "blip_location_drugs",      -- its picture on the map
		crew_size = 5, crew_range = 90,
		-- Trap House, Bayview Gang 1 and 2, Gang Intimidation 1 and 2, Gang Encounter 3 and 4,
		-- M7 Mara 1 and 2. Set 80: who it is in the end you choose by eye: the crew menu's
		-- "Swap him out" (plugin 0.21.0) sends one away for good; the others stay as they are.
		crew_models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6", "7ac80b661528f312", "e536778459b4f7d7",
			"909b55a2813e2660", "35bf247557b3778b", "738d7dea1347ccc9", "704825b738d59ad6",
			-- set 82, more to choose from: FAP 1-3, San 4 San, Polilla Negra 1-3, Street Bandit
			"db2b16ea614df668", "206af37d527cb3e0", "344fa2b9a6aea164", "bc50b64d025b33b9", "b71ca950f8eadfe5",
			"99aab817c549b47e", "a7612a347c55134d", "2f222615661d4881" },
		crew_spots = { { 1.5, 0.8, 2, 1 }, { 1.7, -0.9, 1, 3 }, { -13, 8, 0, 2 }, { 9, -14, 0, 0, 1 }, { 17, 9, 0, 0, 1 },
			{ -5, -11, 7, 2 }, { -6.5, -12, 6, 1 }, { 14, 3, 0, 0, 1 } }, roam = 30,      -- 6-8: "More men"
		-- Set 100 (phase 4b): every in-game day each corner adds protection dollars to its cash,
		-- and neighbour dollars more for each other corner of yours within near metres. Upgrades,
		-- bought in the app (TURF WARS) while you stand on the corner, from the cash you carry:
		-- men (crew of 8, needs drug-inv.asi 0.27.0), guns (they shoot straighter), armour.
		protection = 300, neighbour = 100, near = 600, upgrades = { men = 5000, guns = 3000, armour = 4000 },
		heat_grams = 28, check_seconds = 60,
		raid = true, raid_level = 3, raid_chance = 15, raid_warn_seconds = 180, raid_stars = 2, raid_heat = -15,
		raid_gap_minutes = 20,
		-- Set 191 ("slow retaliation ... no countdown attack"): hit is off. A gang you have a beef
		-- with now robs a corner or shoots at its crew at odd times (lib\drug_turf.luau, "drug_corner_fx").
		hit = false, hit_from = 1000, hit_chance = 6, hit_warn_seconds = 240, hit_gap_minutes = 30,
	},
	-- Set 74 ("now build step 3"): bodyguards. Stand with the crew of one of your corners,
	-- lock on to one of them (L2) and press Triangle (set 78: the crew's menu opens: bodyguard,
	-- give them drugs, collect): for `fee` from the cash you carry he is yours. He walks with you, gets into your car and fights those who attack you (helper
	-- plugin 0.19.0 on; he is in your own group, as the game's own companions are). count: how
	-- many by dealer level. Each costs `wage` at the start of every new day, from the cash you
	-- carry: if you cannot pay, they all go. One who is killed is gone. "Send bodyguards home"
	-- on the app's first page lets them all go. In a fight of this mod (a stick-up, a rival
	-- gang, a customer's guards) the crew of a corner you stand near joins in too.
	-- key / alive / dead: the plugin's key codes. guard = false: no bodyguards.
	guard = {
		count = { 0, 0, 5, 5 }, fee = 3000, wage = 1000,      -- set 95: five ("hire five bodyguards")
		key = 0x9A, alive = 0x9B, dead = 0xE9,
		models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6" },
	},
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

-- What a corner sells, by drug_dealer.luau's names, and a gram's street price (a vape's for
-- THC Vapes): the first number of each drug in DRUGS in drug_orders.luau.
local CORNER_DRUGS = { "Weed", "Cocaine", "Acid", "Crystal", "MDMA", "Shrooms", "Percocets", "Purple Drank",
	"THC Vapes", "Steroids", "Crack" }
local CORNER_PRICE = { 10, 80, 10, 30, 60, 9, 30, 200, 30, 50, 90 }      -- set 213: real street prices a gram (was 32, 86, 40, 59, 120, 32, 56, 90, 92, 49, 71)

-- What the Plug sells and how many he has per in-game day. Item hashes are from the game's
-- item table. The price is for one item (an ounce; Cannabis Vape Oil makes 5 vapes, a Molly is
-- a gram) and is the game's dealer price of that item (set 104: its "sell_fence_dealer" price,
-- 5 times the shop value; "cocaine is around 1000", "WEED IS 450").
-- What customers pay is worked out from it (DRUGS in drug_orders.luau).
-- Set 213 ("i want it top mimick real life profit margins", answered "Real prices everywhere"):
-- the prices are no longer the game's own values but rough real street prices of a dealer's
-- ounce in the United States (my figures, from memory): Weed $150 (was 450), Shrooms $130
-- (450), Cocaine $1,100 (1,200), Crack $1,000, Crystal $250 (830), Ecstasy $800 (980), a pint
-- of Purple Drank $1,000 (150), Percocets $500 for 28 (790), Acid $85 for 28 tabs (560),
-- Anabolics $560 (680), Cannabis Vape Oil $60 for 5 vapes (230), a single Molly $40 (60).
-- Set 217 (the user, on set 216: "this is not what i meant", "keep the realistic pricing but
-- change how the ingame drugs act instead of one ounce equals one ingame of that item ... make
-- the maths work ... so the pricing adds up per ounce"): he sells by the ounce at the real
-- prices of set 213 again (`u`: what one sale holds where it is not 28: a pint is 8 deuces, the
-- vape oil 5 vapes, a Molly a gram). What you carry off is that amount as the game's items for
-- as far as it fills whole ones, and the rest as grams in the stash on you: an item holds `g`
-- units, its own game price's worth (drug_dealer.luau's DRUGS: a Weed is 3 oz, a Cocaine 31 g).
-- `to`: the stash's name for it. So an item costs what the game's dealers pay for it.
local STOCK = {
	{ name = "Weed", hash = 0xbefb879f, price = 150, daily = 5, g = 84 },
	{ name = "Purple Drank", hash = 0x2344ad8c, price = 1000, daily = 3, u = 8, g = 2 },
	{ name = "Cannabis Vape Oil", hash = 0xb09043fb, price = 60, daily = 3, u = 5, g = 20, to = "THC Vapes" },
	{ name = "Shrooms", hash = 0x849efa14, price = 130, daily = 3, g = 97 },
	{ name = "Percocets", hash = 0x8f9d8cfa, price = 500, daily = 3, g = 45 },   -- the game's item "Pills"
	{ name = "Acid", hash = 0x1447376b, price = 85, daily = 3, g = 185 },
	{ name = "Ecstasy", hash = 0xed5fee9f, price = 800, daily = 3, g = 35, to = "MDMA" },
	{ name = "Anabolics", hash = 0xb86e6a13, price = 560, daily = 2, g = 34, to = "Steroids" },
	{ name = "Molly", hash = 0xf7e34c21, price = 40, daily = 3, u = 1, g = 2, to = "MDMA" },
	{ name = "Crystal", hash = 0x446b2ffd, price = 250, daily = 2, g = 93 },
	{ name = "Cocaine", hash = 0xe60d02f5, price = 1100, daily = 2, g = 31 },
	-- Set 206 ("the plugs dont sell crack"): the game has no item for Crack, so it is not bought
	-- as an item: the cash you carry is taken (as the Cook takes it) and an ounce of grams goes
	-- straight into your stash, the way a cook's Crack does. The Plug, the Dock Worker and the
	-- Cartel Man sell it (drug_plugs.luau). Set 212 ("why is an ounce of crack more expensive
	-- than cocaine is that realistic", "crack should beat cocaine in profit if you make it
	-- yourself balance that"): his ounce is under Cocaine's now (was $1,450). Set 213 (real
	-- prices): a gram of it sells for $90, above Cocaine's $80, as rocks do on a real street.
	{ name = "Crack", price = 1000, daily = 2 },
}
-- Set 206 ("when it says bought 1 of weed or something make it 1 oz"): how much of an item, in
-- words. An item is an ounce, but Purple Drank is a pint, a Molly a gram, and the vape oil a
-- thing of its own (five vapes).
local function amount(item, n)
	if item.name == "Purple Drank" then
		return n .. (n == 1 and " pint" or " pints") .. " of Purple Drank"
	elseif item.name == "Molly" then
		return n .. " g of Molly"
	elseif item.name == "Cannabis Vape Oil" then
		return n .. " Cannabis Vape Oil"
	end
	return n .. " oz of " .. item.name
end

-- How many times the daily numbers above the Plug stocks at each reputation tier
-- (corner dealer, ounce dealer, weight mover, kingpin).
local STOCK_TIMES = { 1, 3, 8, 20 }

local STASH_BAG = 0x8c703474 -- the game's "Stash Bag" item: what loose drugs are carried in

local TAG = "drug_plug: "
local REQUEST = "drug_dealer: INV "   -- what the helper plugin listens for
local PED_REQUEST = "drug_dealer: PLUG "

if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; mod idle")
	return
end

local N = vise.native.call
-- Set 176m ("the map markers keep duplicating"): MAP::DOES_BLIP_EXIST answers only for markers the
-- running game script made, and ticks run under more than one, so a live marker could read as gone
-- and be made again on top of itself. GET_BLIP_COORDS finds a marker under any script: only when it
-- gives 0,0,0 is DOES_BLIP_EXIST asked. Returns (ok, there) like the pcall it replaces.
local function blip_there(id)
	local found, x, y, z = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", id)
	if found and type(x) == "number" and (x ~= 0 or y ~= 0 or z ~= 0) then
		return true, true
	end
	return pcall(N, "MAP::DOES_BLIP_EXIST", "i32->b", id)
end
local QUANTITY = "INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID"

local tick = 0
local left = {}            -- what the Plug still has today, by STOCK index
local day = -1             -- the in-game day the stock belongs to
local plug_x, plug_y, plug_z, plug_h = 0, 0, 0, 0
-- Set 182 (several plugs, drug_plugs.luau): the one whose body stands now. The starter, "a",
-- is this file's own Plug; another one ("drug_plug_at") sells some drugs only, at his own
-- prices and amounts. home_*: the starter's spot, where his map marker and route stay.
local PLUG = { id = "a", name = "The Plug", model = nil, car = true, price = 100, daily = 100, sells = nil, tier = 1, heat = 0, open = true }
local home_x, home_y, home_z, home_h = 0, 0, 0, 0
local left_by, said_no = {}, 0
local far_m, far_dir = -1, 0   -- distance to the Plug in tens of metres, compass index
local placed = false
local px, py, pz = 0, 0, 0
local have_pos = false
local near = false
local lock = false         -- the helper plugin tells a lock-on to him: buying is done that way
local ped_at = -1          -- the tick his body (and car) is asked for once more, soon after he was put
local route = false        -- the route to the Plug is on
local op = nil             -- the purchase the helper plugin is working on
local want = nil           -- what the menu asked for: "p|place", "p|way", "p|buy|<STOCK index>|<how many>"
local times = 1            -- how many times the daily stock he carries: STOCK_TIMES at your tier
local rep_note = nil       -- the tier drug_orders.luau sent, until the tick reads it
local rep_known = false
local dirty = true         -- where the Plug is needs telling to the screen scripts
local stock_news = true    -- and so does what he has left
local reported = false

-- ---- Saved state -------------------------------------------------------------------
local function save_stock()
	stock_news = true
	if PLUG.id ~= "a" then     -- set 182: another plug's stock, with the day it is for
		return pcall(CONFIG.sv_set, "stock_" .. PLUG.id, day .. ":" .. table.concat(left, ","))
	end
	pcall(CONFIG.sv_set, "stock", table.concat(left, ","))
	pcall(CONFIG.sv_set, "day", day)
end

local function sold_here(i)
	return PLUG.sells == nil or string.find(PLUG.sells, "," .. i .. ",", 1, true) ~= nil
end
local function price_of(i)
	return math.max(1, math.floor(STOCK[i].price * PLUG.price / 100 + 0.5))
end
local function restock()
	for i, item in STOCK do
		left[i] = sold_here(i) and math.max(1, math.floor(item.daily * times * PLUG.daily / 100 + 0.5)) or 0
	end
	if CONFIG.dro then CONFIG.dro.clamp(left, PLUG, times) end      -- set 237: a drought cuts it
end

pcall(vise.events.on, "drug_rep", function(text)
	rep_note = text
end)

local function load_state()
	local ok0, t = pcall(CONFIG.sv_get, "tier")
	if ok0 and type(t) == "number" and STOCK_TIMES[t] ~= nil then
		times = STOCK_TIMES[t]
	end
	restock()
	local ok, value = pcall(CONFIG.sv_get, "day")
	if ok and type(value) == "number" then
		day = value
		local ok2, text = pcall(CONFIG.sv_get, "stock")
		if ok2 and type(text) == "string" then
			local i = 0
			for number in string.gmatch(text, "%d+") do
				i += 1
				if STOCK[i] ~= nil then
					left[i] = math.min(STOCK[i].daily * times, tonumber(number) or 0)
				end
			end
		end
	end
	local ok3, spot = pcall(CONFIG.sv_get, "plug")
	if ok3 and type(spot) == "string" then
		local parts = {}
		for number in string.gmatch(spot, "[-%d%.]+") do
			table.insert(parts, tonumber(number) or 0)
		end
		if #parts >= 3 then
			plug_x, plug_y, plug_z, plug_h, placed = parts[1], parts[2], parts[3], parts[4] or 0, true
		end
	end
	-- The mod's own spot: always, or when you have not put him anywhere.
	local home = {}
	for number in string.gmatch(CONFIG.home, "[-%d%.]+") do
		table.insert(home, tonumber(number) or 0)
	end
	if #home >= 3 and (CONFIG.home_fixed or not placed) then
		plug_x, plug_y, plug_z, plug_h, placed = home[1], home[2], home[3], home[4] or 0, true
	end
	home_x, home_y, home_z, home_h = plug_x, plug_y, plug_z, plug_h
end

-- FORK CHANGE: what the plugs send you out of the blue comes by phone (lib\drug_plugcall.luau, drug_calls.luau).
CONFIG.by_phone = (function() local ok, m = pcall(require, "drug_plugcall") return ok and type(m) == "table" and m or nil end)()
local function say(text)
	vise.log(TAG .. text)
	if CONFIG.by_phone and CONFIG.by_phone.send(text) then
		return
	end
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end
-- set 237: supply droughts (lib\drug_drought.luau; nil = none, as before)
CONFIG.dro = (function() local ok, m = pcall(require, "drug_drought") if ok and type(m) == "table" then return m.own(CONFIG, say, STOCK) end vise.log(TAG .. "lib drug_drought missing: no droughts") return nil end)()
local AR_ok, AR = pcall(require, "drug_arrest")      -- set 237: what an arrest costs you (lib\drug_arrest.luau)
if not (AR_ok and type(AR) == "table" and type(AR.init) == "function") then
	AR_ok = false
	vise.log(TAG .. "arrest: lib\\drug_arrest.luau is missing: an arrest is as it was")
end

-- ---- Sets 71 and 73: your corners -------------------------------------------------------
-- CORNERS[i]: { x, y, z, cash (what the crew owes you), stock (of each of CORNER_DRUGS), sum and
-- worth (the grams held and what they will bring you), near, far (metres, in tens), blip, crew
-- (its people are asked of the plugin), check, raid / raid_next, hit / hit_next (ticks) }.
-- CORNER: at = the corner you stand on; notes = drugs drug_dealer.luau took out of your stash
-- for it ("drug_corner", "<name>=<n>"); get = a payout under way; sold = grams since the last
-- point of heat.
local CORNERS = {}
local CORNER = { tier = 1, at = nil, next = 0, notes = {}, get = nil, close = 0, sold = 0, loaded = false }
do local ok, m = pcall(require, "drug_reach") CORNER.RW = (ok and type(m) == "table" and m.CONFIG.on == true) and m.words or nil end      -- set 237: reach, the words at a closed door
-- Set 237: lib\drug_corners.luau (the hour, the block, cut product, a crew's count). CONFIG.real_corner.on
-- = false, or the file missing: every call answers nothing and a corner works as before.
local RC_ok, RC = pcall(require, "drug_corners")
if not RC_ok or type(RC) ~= "table" or not pcall(RC.init, CONFIG, CORNER_PRICE, CORNER_DRUGS, say, TAG) then
	vise.log(TAG .. "lib\\drug_corners.luau is missing: corners sell as before")
	RC = setmetatable({}, { __index = function() return function() end end })
end
CONFIG.real_corner = RC.CONFIG
-- Set 75: dollars put aside for you (drug_dropoff.luau keeps them), and the tick until which
-- money is on its way to your wallet: no payment is started meanwhile.
local ASIDE, cash_busy, WAL = 0, 0, 0     -- set 116: WAL, the wallet's cash
-- Set 74: your bodyguards. on[k]: bodyguard k is hired; day: the day they were last paid for.
local GUARD = { on = { false, false, false, false, false }, n = 0, day = nil, ask = 0, crew = false, told = false, sure = 0, quiet = 0,
	free = { false, false, false, false, false }, homies = false }
-- Set 177: your gang's men in a territory of yours (lib\drug_turf.luau, "drug_homies" "1" while you
-- stand with them): lock on to one + Triangle recruits him, free (no fee, no wage).
pcall(vise.events.on, "drug_homies", function(text)
	GUARD.homies = text == "1"
end)

pcall(vise.events.on, "drug_mine_ask", function()       -- set 200
	CORNER.ask = true
end)
local CREW_ok, CREW = pcall(require, "drug_crew")      -- set 237 (crew): a corner's lead and your bodyguards are people (lib\drug_crew.luau)
if CREW_ok and type(CREW) == "table" then
	CREW.start({ tag = TAG, N = N, say = say, sv_get = CONFIG.sv_get, sv_set = CONFIG.sv_set })
else
	vise.log(TAG .. "crew: lib\\drug_crew.luau is missing: the corners are as before")
	CREW = nil
end
local function corner_count(c)
	local sum, worth = 0, 0
	for i, n in c.stock do
		sum += n
		worth += n * CORNER_PRICE[i] * (100 - CONFIG.corner.cut) / 100
	end
	c.sum, c.worth = sum, math.floor(worth + 0.5)
end

-- "x,y,z|cash|n,n,...;..." (vise.storage "corners").
local function corner_save()
	local parts = table.create(#CORNERS)
	for i, c in CORNERS do
		corner_count(c)
		parts[i] = string.format("%.2f,%.2f,%.2f|%d|", c.x, c.y, c.z, c.cash) .. table.concat(c.stock, ",") .. "|" .. c.up
	end
	pcall(CONFIG.sv_set, "corners", table.concat(parts, ";"))
	pcall(CONFIG.sv_set, "cday", CORNER.day or -1)
	pcall(vise.events.emit, "drug_mine", table.concat(parts, ";"))
end

local function corner_new(x, y, z, cash, stock, up)
	local c = { x = x, y = y, z = z, cash = cash, stock = table.create(#CORNER_DRUGS, 0), sum = 0, worth = 0, near = false, up = up or 0,
		far = 0, blip = nil, crew = false, check = tick + 600, raid = 0, raid_next = 0, hit = 0, hit_next = 0 }
	local i = 0
	for n in string.gmatch(stock, "%d+") do
		i += 1
		if c.stock[i] ~= nil then
			c.stock[i] = tonumber(n)
		end
	end
	corner_count(c)
	table.insert(CORNERS, c)
	return c
end

local function corner_load()
	local ok0, t = pcall(CONFIG.sv_get, "tier")
	CORNER.tier = ok0 and type(t) == "number" and t or 1
	if type(CONFIG.corner) ~= "table" then
		return
	end
	CORNER.next = CONFIG.corner.sale_seconds * 43
	local ok, text = pcall(CONFIG.sv_get, "corners")
	if ok and type(text) == "string" then
		for x, y, z, cash, stock, up in string.gmatch(text, "([-%d%.]+),([-%d%.]+),([-%d%.]+)|(%d+)|([%d,]*)|?(%d*)") do
			corner_new(tonumber(x), tonumber(y), tonumber(z), tonumber(cash), stock, tonumber(up))
		end
		local ok2, d = pcall(CONFIG.sv_get, "cday")
		CORNER.day = ok2 and type(d) == "number" and d or nil
		return
	end
	-- Set 71's one corner ("corner", "corner_stock", "corner_cash").
	local ok1, spot = pcall(CONFIG.sv_get, "corner")
	local x, y, z = string.match(ok1 and type(spot) == "string" and spot or "", "^([-%d%.]+),([-%d%.]+),([-%d%.]+)$")
	if x ~= nil then
		local ok2, stock = pcall(CONFIG.sv_get, "corner_stock")
		local ok3, cash = pcall(CONFIG.sv_get, "corner_cash")
		corner_new(tonumber(x), tonumber(y), tonumber(z), ok3 and type(cash) == "number" and cash or 0,
			ok2 and type(stock) == "string" and stock or "")
		corner_save()
	end
end

-- "28 g of Weed", "5 THC Vapes".
local function corner_amount(i, n)
	if CORNER_DRUGS[i] == "Purple Drank" then      -- set 166
		return n .. (n == 1 and " deuce" or " deuces") .. " of Purple Drank"
	end
	return CORNER_DRUGS[i] == "THC Vapes" and (n .. " THC Vapes") or (n .. " g of " .. CORNER_DRUGS[i])
end

-- Set 92 ("I DONT WANT MARKERS ... NO PINK MARKER"): a corner has no marker of its own; drug_ui
-- draws its turf ring from the note sent every few seconds (below). c.blip only says it is on.
local function corner_mark(c, on)
	c.blip = on and 1 or nil
end

-- The crew you see: asked of the helper plugin ("CUST K <n> <x> <y> <z> <heading> <model> <clip>",
-- kept when asked again; "CUST L <n>": he walks off). Corner i has the plugin's people (i - 1) *
-- 5 + 1 and on. Set 78: scattered about the spot (crew_spots), on ground the game calls
-- walkable, two of them talking, each in an idle clip.
local function corner_crew(i, c, on)
	local C = CONFIG.corner
	if on and c.grp == nil then     -- set 98: no cap on corners: the plugin's five places a corner
		local used = {}             -- uses (of three) are given while you are near it
		for _, o in CORNERS do
			if o.grp then
				used[o.grp] = true
			end
		end
		c.grp = not used[1] and 1 or not used[2] and 2 or not used[3] and 3 or nil
		if c.grp == nil then
			return
		end
	elseif c.grp == nil then
		c.crew = false
		return
	end
	i = c.grp
	local seed = math.floor(math.abs(c.x) * 7 + math.abs(c.y) * 13)
	local r = math.rad(seed % 360)
	local at = {}
	for k = 1, 8 do     -- set 100: places (i - 1) * 8 + 1..8 (plugin 0.27.0); 6-8 with "More men"
		local n = (i - 1) * 8 + k
		if on and k > math.min(c.up % 2 == 1 and 8 or C.crew_size, #C.crew_spots) then
			-- not his
		elseif on and c.men and c.men[k] then
			at[k] = c.men[k]    -- set 82: where he stood on the ground is kept (a new place made him anew)
		elseif on then
			local p = C.crew_spots[k]
			local x, y, z = c.x + math.cos(r) * p[1] - math.sin(r) * p[2], c.y + math.sin(r) * p[1] + math.cos(r) * p[2], c.z
			local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, 6.0, 3)
			at[k] = { x, y, z }
			if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and gx ~= 0
				and (gx - x) ^ 2 + (gy - y) ^ 2 < 16 and math.abs(gz - z) < 3 then
				c.men = c.men or {}
				c.men[k] = { gx, gy, gz + 1 }   -- set 83: the ground is a metre under a ped's own height
				at[k] = c.men[k]
			end
		else
			vise.log("drug_dealer: CUST L " .. n)
		end
	end
	if on and not CORNER.pool then      -- set 82: the plugin is told everybody "Swap him out" may bring
		CORNER.pool = true
		for j = 1, #C.crew_models, 10 do
			vise.log("drug_dealer: CUST N " .. table.concat(C.crew_models, " ", j, math.min(j + 9, #C.crew_models)))
		end
	end
	for k, a in at do
		local p = C.crew_spots[k]
		local to = at[p[3]]
		-- Facing the one he talks to, or away from the spot (heading 0 is north, turning left).
		local dx, dy = to and to[1] - a[1] or a[1] - c.x, to and to[2] - a[2] or a[2] - c.y
		vise.log(string.format("drug_dealer: CUST K %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f %d %d", (i - 1) * 8 + k, a[1], a[2], a[3],
			math.floor(math.deg(math.atan2(-dx, dy))) % 360, C.crew_models[(seed + k) % #C.crew_models + 1], p[4], p[5] or 0,
			c.x, c.y, c.z + 1, C.roam, (c.up // 2) % 4))    -- set 95: job (1 walks about); set 100: kit (1 guns, 2 armour)
	end
	c.crew = on
	if not on then
		c.grp = nil
	end
end

-- How many corners your reputation allows.
local function corner_max()
	return CONFIG.corner.count[CORNER.tier] or 0
end

-- The app's rows for your corners (page TURF WARS: "#"). Standing on one: its three rows.
-- The others: one row each. And the hire, while you have none.
local function owed()     -- set 87: all your corners' cash
	local n = 0
	for _, c in CORNERS do
		n += c.cash
	end
	return n
end
local function corner_rows()
	local C = CONFIG.corner
	if type(C) ~= "table" then
		return ""
	end
	local rows, at = "", CORNER.at
	if at ~= nil then
		rows = "|#Collect corner cash:" .. owed() .. (owed() > 0 and ":1" or ":0") .. ":collect"
			.. "|#Stock the corner:" .. at.worth .. ":1:stock|#Close the corner:" .. at.cash .. ":1:close"
		for b, u in { { 1, "8 men on the crew:", C.upgrades.men, "upa" }, { 2, "Better guns:", C.upgrades.guns, "upb" },
			{ 4, "Armour for the crew:", C.upgrades.armour, "upc" } } do
			if (at.up // u[1]) % 2 == 0 then
				rows ..= "|#" .. u[2] .. u[3] .. ":1:" .. u[4]
			end
		end
	elseif #CORNERS < 1 and corner_max() > 0 then   -- set 87: the first only
		rows = "|#Hire a corner here:" .. C.fee .. ":1:hire"
	end
	for i, c in CORNERS do
		if c ~= at then
			rows ..= "|#Corner " .. i .. ", " .. c.sum .. " g:" .. c.cash .. ":1:corner"
		end
	end
	if GUARD.n > 0 then
		rows ..= "|Send bodyguards home:0:1:guards"
	end
	return rows
end

-- The cash for the crew went: they work the spot you stood on when you asked.
local function corner_hired(p)
	local c = corner_new(p.x, p.y, p.z, 0, "")
	c.near, CORNER.at = true, c
	corner_save()
	corner_mark(c, true)
	say("Paid $" .. p.price .. ": a crew works this corner now. Bring them product here. They take their cut off the top.")
end

-- The crew is paid off: what they hold comes back to you (drug_dealer.luau puts it in your stash).
local function corner_closed(c, lost)
	for i, n in c.stock do
		if n > 0 and not lost then
			pcall(vise.events.emit, "drug_heat", "back|" .. n .. "|" .. CORNER_DRUGS[i])
		end
	end
	corner_mark(c, false)
	if c.crew then      -- set 98: its people go (the others keep theirs)
		corner_crew(0, c, false)
	end
	table.remove(CORNERS, table.find(CORNERS, c))
	CORNER.at, CORNER.close = nil, 0
	corner_save()
	say(lost or "The corner is closed. What the crew still held is back on you.")
end
pcall(vise.events.on, "drug_corner", function(text)
	if type(text) == "string" and #CORNER.notes < 20 then
		table.insert(CORNER.notes, text)
	end
end)
corner_load()

-- ---- Set 68: kitchen raids, and ways to cool off ------------------------------------------
-- What drug_dealer.luau says is noted here: your heat and whether the lawyer is paid ("H|"),
-- whether you are in a kitchen and how much is stashed ("K|"); and whether you deal ("D|").
local COOL = { known = false, v = 0, t = 1, lawyer = false, here = false, kept = 0, duty = false,
	raid = 0, raid_next = 0, check = 0, rows = "", hint = 0, plants = 0 }
local pay = nil     -- a payment under way: { what, price, before, wait }
-- Set 210, fronting: owed (dollars, the fee in it), base (the drugs' price), id and name (the
-- plug you owe), age (game minutes since the first front), last (the clock at the last look),
-- warned (0, 1, 2 his warnings; 3 the deadline was told), next (the age of his men's next
-- move), turn (how many moves), hit (the age the shooters' car set out, while it is out),
-- lost ("killed": drug_dealer.luau said so), held (what the drugs on you would bring, and
-- before they went), note (answers kept for the tick). Saved as "front".
local FRONT = { owed = 0, base = 0, id = "", name = "", age = 0, last = nil, warned = 0, next = 0, turn = 0, hit = nil,
	lost = nil, held = 0, was = 0, note = nil, ended = nil, news = true, unsaved = 0, sent = "" }
pcall(vise.events.on, "drug_grow_n", function(text)      -- set 135: weed plants growing at your kitchens
	COOL.plants = tonumber(text) or 0
end)
do      -- set 237: a raid builds up with signs, no countdown (lib\drug_raids.luau; COOL.rd = nil: as before)
	local ok, m = pcall(require, "drug_raids")
	COOL.rd = ok and type(m) == "table" and type(m.init) == "function" and m.init(CONFIG, say) or nil
	if not COOL.rd then
		vise.log(TAG .. "lib\\drug_raids.luau is missing: raids are planned and told as before")
	end
end
pcall(vise.events.on, "drug_state", function(text)
	if type(text) ~= "string" then
		return
	end
	local kind = string.sub(text, 1, 2)
	if kind == "H|" then
		local v, t, law = string.match(text, "^H|(%d+)|(%d)|[^|]*|?(%d?)")
		if v ~= nil then
			COOL.known, COOL.v, COOL.t, COOL.lawyer = true, tonumber(v), tonumber(t), law == "1"
		end
	elseif kind == "K|" then
		local here, list, house = string.match(text, "^K|(%d)|%d+|[^|]*|([^|]*)|?(%d*)")
		if here ~= nil and house ~= "" then
			COOL.here = false       -- set 121: in a trap house: its stash is not the kitchens'
		elseif here ~= nil then
			local sum = 0
			for n in string.gmatch(list, "%d+") do
				sum += tonumber(n)
			end
			COOL.here, COOL.kept = here == "1", sum
		end
	elseif kind == "D|" then
		local duty = string.sub(text, 3, 3) == "1"
		if COOL.duty and not duty and COOL.t >= 2 and COOL.hint == 0 then
			COOL.hint = 1       -- said from the tick
		end
		COOL.duty = duty
	end
end)

-- The app's rows for cooling off: "C|<name>:<dollars>:<can be had now 0/1>:<word>|...".
-- Set 84, rival corners (drug_dropoff.luau): its rows for the app; one taken over is yours.
local RIVAL
pcall(vise.events.on, "drug_rival", function(t)
	local w, x, y, z, cash, stock = string.match(tostring(t), "^(%a+)|(.-)|(.-)|(.-)|(%d+)|(.*)$")
	if t == "?" then
		corner_save()
	elseif not w then
		RIVAL = t
	elseif w == "lose" then     -- set 86: the gang (z) took it back
		for _, c in CORNERS do
			if (c.x - tonumber(x)) ^ 2 + (c.y - tonumber(y)) ^ 2 < 25 then
				corner_closed(c, "The " .. z .. " took the corner back. What your crew held is theirs.")
				break
			end
		end
	elseif corner_max() == 0 then      -- set 148 ("make getting corners unlocked at a level aswell")
		say(CORNER.RW and CORNER.RW.corner or "Nobody holds a corner for you yet. Move real weight first.")
	else        -- set 98: as many as you take
		corner_mark(corner_new(tonumber(x), tonumber(y), tonumber(z), tonumber(cash), stock), true)
		corner_save()
		pcall(vise.events.emit, "drug_rival_took", "1")
	end
end)
pcall(vise.events.on, "drug_trap_rows", function(t)     -- set 121: drug_trap.luau's rows (page SPOTS)
	COOL.trap = tostring(t)
end)
pcall(vise.events.on, "drug_work_rows", function(t)     -- set 148: drug_cook.luau's hiring rows (page SPOTS)
	COOL.work = tostring(t)
end)
local function cool_rows()
	local C = CONFIG.cool
	-- Set 148: below the corner level, TURF WARS says when corners unlock. Set 177: the gang wars'
	-- rows (lib\drug_turf.luau) are there at any level.
	local rival = (corner_max() > 0 and "" or ("|#" .. (CORNER.RW and CORNER.RW.corner_row or "Corners at Weight mover") .. ":" .. CONFIG.corner.fee .. ":0:none")) .. (RIVAL or "")
	local rows = (FRONT.owed > 0 and ("|Owed to " .. string.gsub(FRONT.name, "[:|]", "") .. ":" .. FRONT.owed .. ":0:none") or "")
		.. corner_rows() .. rival .. (COOL.trap or "") .. (COOL.plugs or "") .. (COOL.work or "") .. ("|Cash to BuckMe:" .. ASIDE + WAL .. (ASIDE + WAL > 0 and ":1:aside" or ":0:aside"))
	rows = (AR_ok and AR.rows() or "") .. rows      -- set 237: the lawyer's bill, the Plug's re-up, the open case
	if type(C) ~= "table" or not COOL.known then
		return "C|" .. rows
	end
	return "C|Lawyer clears heat:" .. C.lawyer .. ((COOL.lawyer and COOL.v < 1) and ":0:lawyer" or ":1:lawyer") .. rows
end

-- Set 182: drug_plugs.luau says which plug stands where you are:
-- "id|name|x|y|z|heading|model|car 0/1|price %|daily %|sells (,1,4,) or *|tier|open 0/1",
-- and sends its rows for the app's SPOTS page.
local plug_next = nil
pcall(vise.events.on, "drug_plug_at", function(text)
	plug_next = tostring(text)
end)
pcall(vise.events.on, "drug_plug_home", function()      -- back to the starter
	plug_next = table.concat({ "a", "The Plug", home_x, home_y, home_z, home_h, CONFIG.ped_model, "1", 100, 100, "*", 1, "1" }, "|")
end)
pcall(vise.events.on, "drug_plugs_rows", function(t)
	COOL.plugs = tostring(t)
	stock_news = true
end)
local function plug_switch()
	local p = string.split(plug_next, "|")
	plug_next = nil
	local x, y, z = tonumber(p[3]), tonumber(p[4]), tonumber(p[5])
	if #p < 13 or x == nil or y == nil or z == nil or op ~= nil then
		return
	end
	local same = p[1] == PLUG.id and math.abs(x - plug_x) < 0.5 and math.abs(y - plug_y) < 0.5
	local was_open = PLUG.open
	left_by[PLUG.id] = table.clone(left)
	PLUG = { id = p[1], name = p[2], model = p[7] ~= "" and p[7] or nil, car = p[8] == "1", price = tonumber(p[9]) or 100,
		daily = tonumber(p[10]) or 100, sells = p[11] ~= "*" and p[11] or nil, tier = tonumber(p[12]) or 1, open = p[13] == "1" }
	if CONFIG.dro then CONFIG.dro.seen(PLUG) end
	if same and was_open == PLUG.open then
		stock_news = true      -- (a price that changed, his hours)
		return
	end
	plug_x, plug_y, plug_z, plug_h = x, y, z, tonumber(p[6]) or 0
	if left_by[PLUG.id] ~= nil then
		left = left_by[PLUG.id]
	else
		restock()
		local ok, t = pcall(CONFIG.sv_get, PLUG.id == "a" and "stock" or "stock_" .. PLUG.id)
		local d, list = string.match(tostring(t), "^(%d+):(.*)$")
		if PLUG.id == "a" then
			local _, dd = pcall(CONFIG.sv_get, "day")
			d, list = tostring(dd), ok and t or nil
		end
		if tonumber(d) == day and type(list) == "string" then
			local k = 0
			for n in string.gmatch(list, "%d+") do
				k += 1
				if left[k] ~= nil then
					left[k] = math.min(left[k], tonumber(n) or 0)
				end
			end
		end
	end
	near, far_m, dirty, stock_news = false, -1, true, true
	if CONFIG.spawn_ped then
		vise.log(PED_REQUEST .. "D")
		vise.log(PED_REQUEST .. "T " .. string.sub(PLUG.name, 1, 14))
		ped_at = tick + 20
	end
	vise.log(TAG .. "now at " .. PLUG.name .. string.format(" (%.0f %.0f), ", plug_x, plug_y) .. (PLUG.open and "open" or "closed"))
end

-- The screen: drug_ui.luau and drug_menu.luau show what "drug_state" says, the menu sends
-- what you picked as "drug_cmd", and a screen script that has just loaded asks for everything.
pcall(vise.events.on, "drug_cmd", function(text)
	if type(text) == "string" and string.sub(text, 1, 2) == "p|" then
		want = text
	end
end)
pcall(vise.events.on, "drug_ui", function(text)
	if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
		dirty, stock_news = true, true
		FRONT.news = true
	end
end)
pcall(vise.events.on, "drug_cash_busy", function(text)
	cash_busy = text == "1" and tick + 300 or 0
end)
pcall(vise.events.on, "drug_aside_now", function(text)
	-- set 116 ("now i dont even see the option to pay my money into buckme"): "<put aside>|<wallet>";
	-- the row stays, for the wallet's cash too
	local a, w = string.match(tostring(text), "^(%d+)|?(%d*)")
	local n, m = tonumber(a) or 0, tonumber(w) or WAL
	if n ~= ASIDE or m ~= WAL then
		ASIDE, WAL, stock_news = n, m, true
	end
end)

-- "P|<has a spot 0/1>|<you are with him 0/1>|<metres away>|<compass 1-8>|<buying is by locking on 0/1>|
-- <the route to him is on 0/1>" and
-- "S|Weed:81:5,Purple Drank:27:3,..." (name, price, how many left today).
local function tell()
	if dirty then
		dirty = false
		-- (2 for "has a spot": the mod's fixed one, which the app cannot move)
		pcall(vise.events.emit, "drug_state", "P|" .. (placed and (CONFIG.home_fixed and CONFIG.home ~= "" and "2|" or "1|") or "0|")
			.. (near and "1|" or "0|")
			.. math.max(0, far_m) * 10 .. "|" .. math.max(1, far_dir) .. (lock and "|1" or "|0") .. (route and "|1" or "|0"))
	end
	if stock_news then
		stock_news = false
		local parts = table.create(#STOCK)
		for i, item in STOCK do      -- set 182: price 0 = he does not sell it (the app leaves it out)
			parts[i] = item.name .. ":" .. (sold_here(i) and price_of(i) or 0) .. ":" .. left[i]
		end
		pcall(vise.events.emit, "drug_state", "S|@" .. PLUG.name .. "," .. table.concat(parts, ","))
		COOL.rows = cool_rows()
		pcall(vise.events.emit, "drug_state", COOL.rows)
		FRONT.news = true
	end
	if FRONT.news then
		FRONT.news = false
		pcall(vise.events.emit, "drug_state", FRONT.state())
	end
end

-- Your reputation changed (or was told for the first time): the Plug carries more, from
-- today on.
local function read_rep(text)
	local t = tonumber(text)
	local now = t ~= nil and STOCK_TIMES[t] or nil
	rep_known = true
	local C = CONFIG.corner
	if now ~= nil and type(C) == "table" then
		CORNER.tier = t
	end
	if now == nil or now == times then
		return
	end
	for i, item in STOCK do
		left[i] = math.max(0, left[i] + item.daily * (now - times))
	end
	local more = now > times
	times = now
	if CONFIG.dro then CONFIG.dro.clamp(left, PLUG, times) end
	pcall(CONFIG.sv_set, "tier", t)
	save_stock()
	-- (set 148: what a new level unlocks is said once, by drug_orders.luau)
end

-- ---- Reading the game ---------------------------------------------------------------
local function inventory_of(ped)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	-- The player's inventory number is a large negative one; only -1 and 0 mean "none".
	if ok and type(inv) == "number" and inv ~= -1 and inv ~= 0 then
		return inv
	end
	return nil
end

local function quantity(inv, hash)
	local ok, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, hash, false)
	if ok and type(n) == "number" and n > 0 and n < 1000000 then
		return n
	end
	return 0
end

local function clock(name)
	local ok, n = pcall(N, "CLOCK::" .. name, "->i32")
	if ok and type(n) == "number" and n >= 0 then
		return n
	end
	return nil
end

-- A number that changes when the in-game date does; nil while the clock cannot be read.
local function today()
	local y, m, d = clock("GET_CLOCK_YEAR"), clock("GET_CLOCK_MONTH"), clock("GET_CLOCK_DAY_OF_MONTH")
	if y == nil or m == nil or d == nil then
		return nil
	end
	return y * 10000 + m * 100 + d
end

-- Set 100: once an in-game day, each corner's protection money goes into its cash (collect it
-- from the app); more where your corners are next to each other.
local function protection()
	local C = CONFIG.corner
	if type(C) ~= "table" or day == -1 or CORNER.day == day then
		return
	end
	local first = CORNER.day == nil
	CORNER.day = day
	local n = 0
	for _, c in CORNERS do
		local m = RC.protection(c, C.protection) or C.protection      -- set 237
		for _, o in CORNERS do
			m += (o ~= c and (o.x - c.x) ^ 2 + (o.y - c.y) ^ 2 < C.near ^ 2) and C.neighbour or 0
		end
		c.cash += first and 0 or m
		n += first and 0 or m
	end
	corner_save()
	if n > 0 then
		say("Protection money: your " .. #CORNERS .. " corner" .. (#CORNERS == 1 and "" or "s") .. " took $" .. n
			.. " today. Collect it in the app (TURF WARS).")
	end
end

local function check_day()
	local now = today()
	if now ~= nil and now ~= day then
		local first = day == -1
		day = now
		if CONFIG.dro and not first then CONFIG.dro.day() end      -- set 237
		left_by = {}       -- set 182: every plug restocks
		restock()
		save_stock()
		if not first then
			say("New day: the Plug has restocked.")
		end
	end
	protection()
end

local function update_position(ped)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	local readable = ok and type(x) == "number" and type(y) == "number" and type(z) == "number"
	have_pos = readable
	if not have_pos then
		return
	end
	px, py, pz = x, y, z
	local inside = false
	if placed then
		local dx, dy, dz = plug_x - px, plug_y - py, plug_z - pz
		local d2 = dx * dx + dy * dy + dz * dz
		inside = d2 <= CONFIG.range * CONFIG.range
		-- For the "how far, which way" line: x runs east, y runs north.
		local m = math.floor(math.sqrt(d2) / 10)
		local dir = math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1
		if m ~= far_m or dir ~= far_dir then
			far_m, far_dir, dirty = m, dir, true
		end
	end
	if inside ~= near then
		near, dirty = inside, true
		if near and CONFIG.dro then CONFIG.dro.at(PLUG) end
	end
end

-- Asks the helper plugin to stand the Plug's ped at his spot, and his car behind him. It does
-- nothing if they are there.
local function ask_for_ped()
	if CONFIG.spawn_ped and placed and PLUG.open then
		vise.log(PED_REQUEST .. string.format("S %.2f %.2f %.2f %.1f ", plug_x, plug_y, plug_z, plug_h) .. (PLUG.model or CONFIG.ped_model))
		if CONFIG.car and PLUG.car then
			vise.log(PED_REQUEST .. string.format("C %s %.1f %d", CONFIG.car_model, CONFIG.car_back, CONFIG.car_door))
		end
	end
end

-- Set 218 ("the plug just walked off", "thats not supposed to happen"; the log: you had two,
-- then three stars as he went): he was only told to stand still, so trouble around him sent him
-- off, and the plugin puts him at his spot only while he has no body at all. Every two seconds
-- while you are within sight of his spot: the nearest person there with his model is him, and
-- what goes on around him no longer moves him (the game's own blocking of events). Once he
-- has been seen that way and then nobody of his model is there for ten seconds (no purchase
-- or hand-over under way), his body is asked for anew at the spot; 45 seconds between two.
-- (PLUG is a new table whenever you go to another plug: this is kept apart from it.)
local function plug_stay(ped)
	local K = CONFIG.keep
	if K == nil then
		K = { gone = 0, last = -100000, hold = 0, calm = nil, seen = false, fights = 0 }
		CONFIG.keep = K
	end
	if op ~= nil or pay ~= nil then
		K.hold = tick + 600
	end
	if not (CONFIG.spawn_ped and placed and PLUG.open and have_pos) then
		return
	end
	local dx, dy = plug_x - px, plug_y - py
	local slow = tick % 60 == 33
	-- Set 221 ("stop plugs from getting aggro after dealing": the Plug himself, with his fists):
	-- blocking his events did not keep him out of a fight with you. Three times a second while
	-- you are within CONFIG.calm_range m of his spot: is he in a fight with you, or in a fist
	-- fight at all? Then his tasks are cleared at once, he stands again and is deaf to what goes
	-- on around him as before. (The first time he is seen he is also put on your side, below.)
	if K.calm ~= nil and (slow or tick % 10 == 3) and dx * dx + dy * dy < CONFIG.calm_range * CONFIG.calm_range then
		local h = K.calm
		if not vise.native.handle_valid(h) then
			K.calm = nil
		else
			local ok1, c = pcall(N, "PED::IS_PED_IN_COMBAT", "h,h->b", h, ped)
			local ok2, m = pcall(N, "PED::IS_PED_IN_MELEE_COMBAT", "h->b", h)
			if (ok1 and c == true) or (ok2 and m == true) then
				pcall(N, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h->", h)
				pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
				pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
				pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
				K.fights += 1
				if K.fights <= 8 then
					vise.log(TAG .. "the Plug was coming for you (" .. ((ok1 and c == true) and "in a fight with you" or "in a fist fight")
						.. "): stopped, he stands again (" .. K.fights .. ")")
				end
			end
		end
	end
	if not slow then
		return
	end
	if dx * dx + dy * dy > CONFIG.ped_range * CONFIG.ped_range then
		K.gone = 0
		return
	end
	local out = buffer.create(16)
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", plug_x, plug_y, plug_z + 1.0, 5.0,
		true, true, out, false, true, true, true)
	local h = buffer.tostring(out)
	if not ok then
		return
	end
	if found == true and vise.native.handle_valid(h) then
		if h == ped then
			return      -- you stand closest to his spot: no telling
		end
		local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
		m = (okm and m ~= nil) and string.lower(string.gsub(tostring(m), "^0[xX]", "")) or ""
		m = string.rep("0", math.max(0, 16 - #m)) .. m
		if m ~= string.lower(PLUG.model or CONFIG.ped_model) then
			return      -- somebody else is closer to it
		end
		K.gone, K.seen = 0, true
		if K.calm ~= h then
			K.calm = h
			local okb = pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
			-- set 221: on your side, as a hired cook is (the game's relationship group of yours):
			-- the game has no reason to send him at you
			local okr, rel = pcall(N, "PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", ped)
			local oks = okr and type(rel) == "number" and rel ~= 0
				and pcall(N, "PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", h, rel)
			vise.log(TAG .. "the Plug stays put: what goes on around him no longer moves him" .. (okb and "" or " (the call failed)")
				.. (oks and ", and he is on your side" or ", not put on your side"))
		end
		return
	end
	K.gone += 1
	if K.seen and K.gone >= 5 and tick > K.hold and tick - K.last > 1350 then
		K.gone, K.last, K.calm = 0, tick, nil
		vise.log(TAG .. "the Plug is not at his spot: his body is asked for there again")
		vise.log(PED_REQUEST .. "D")
		ped_at = tick + 20
	end
end

local function down(key)
	local ok, value = pcall(vise.input.is_key_down, key)
	return ok and value == true
end

-- Does the helper plugin tell a lock-on to him (he has a body, and the plugin is the right one)?
local function lock_look()
	local alive = CONFIG.lock_key ~= 0 and down(CONFIG.lock_alive)
	if alive ~= lock then
		lock, dirty = alive, true
	end
end

-- With him, locked on, and the prompt pressed: his menu opens (drug_menu.luau).
local function deal_look()
	if near and lock and down(CONFIG.lock_key) then
		local no = not PLUG.open and (PLUG.name .. " deals at night only, 8 PM to 5 AM.")
			or (PLUG.tier or 1) > CORNER.tier and (PLUG.name .. " doesn't deal with small-timers. Come back when you move weight.")
		if no then      -- set 182: his hours, or the cartel's man with weight movers only
			if tick > said_no then
				said_no = tick + 430
				say(no)
			end
			return
		end
		pcall(vise.events.emit, "drug_menu_open", "plug")
	end
end

local function handle_hex(ped)
	return string.format("%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x", string.byte(ped, 1, 16))
end

-- ---- The Plug -----------------------------------------------------------------------
local function place(ped)
	if CONFIG.home_fixed and CONFIG.home ~= "" then
		say("The Plug always deals from his own spot: it's on your map.")
		return
	end
	if not have_pos then
		say("Could not read your position.")
		return
	end
	-- He goes a step in front of you, facing you.
	local ok, heading = pcall(N, "ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
	if not ok or type(heading) ~= "number" or heading ~= heading then
		heading = 0
	end
	local rad = math.rad(heading)
	plug_x = px - math.sin(rad) * CONFIG.place_ahead
	plug_y = py + math.cos(rad) * CONFIG.place_ahead
	plug_z = pz
	plug_h = (heading + 180) % 360
	placed, near, far_m, dirty = true, true, 0, true
	pcall(CONFIG.sv_set, "plug", string.format("%.2f,%.2f,%.2f,%.1f", plug_x, plug_y, plug_z, plug_h))
	if CONFIG.spawn_ped then
		vise.log(PED_REQUEST .. "D")
		ask_for_ped()
		ped_at = tick + 90       -- his car can only come once he stands there
	end
	say("The Plug deals from this spot now.")
end

-- The route to the Plug: a path on the satnav (ROUT, asked of the plugin), never your map
-- waypoint; it goes within 20 m of him or when asked again. Set 91: his marker (the game's,
-- charger-and-plug picture) stays on the map and drug_ui names it "Plug"; MARK asks the
-- plugin's plain marker when the game gives none. A marker that is there is kept.
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
local blip, blip_x, blip_y = nil, 0, 0
local function plug_blip()
	if placed and not blip and (not DM_ok or DMAP.ready(tick)) then      -- (set 196: once the styles are known)
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
			DM_ok and DMAP.style("plug", "blip_style_objective") or vise.joaat("blip_style_objective"), home_x, home_y, home_z)
		if ok and type(id) == "number" and id ~= 0 then
			blip, blip_x, blip_y = id, home_x, home_y
			if not (DM_ok and DMAP.own("plug")) then      -- (set 196c: the style has its own picture)
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_vehicle_battery"), true)
			end
			vise.log("drug_dealer: MARK 2 off")
		end
	end
end
local function mark(on, gone)
	dirty = true      -- the screen says how far he is while the route is on
	if blip and (gone or blip_x ~= home_x or blip_y ~= home_y) then
		local b = buffer.create(4)
		buffer.writei32(b, 0, blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then vise.log("drug_dealer: UNBL " .. blip) end
		blip = nil
	end
	local at = string.format(" %.2f %.2f %.2f", home_x, home_y, home_z)
	vise.log("drug_dealer: ROUT 2" .. (on and at or " off"))
	if gone or not placed then
		vise.log("drug_dealer: MARK 2 off")
	else
		plug_blip()
		if not blip then
			vise.log("drug_dealer: MARK 2" .. at)
		end
	end
end
local function route_end(text)
	route = false
	mark(false)
	say(text)
end

local function waypoint()
	if not placed then
		say("Put the Plug somewhere first.")
	elseif route then
		route_end("The route to the Plug is off.")
	else
		route = true
		mark(true)
		say("Route set to the Plug. Ask again to take it off.")
	end
end

-- Every two seconds while the route is on: there yet?
local function keep_route()
	local dx, dy = home_x - px, home_y - py
	if have_pos and dx * dx + dy * dy < 400 then
		route_end("You are at the Plug: the route is off.")
	end
end

-- (set 235: also gives what each flag answered, -1 = the game gave no number: for the log and
-- for the plugin, which tries the other count when the larger one names no cash it can find)
local function cash(inv)
	local best, got = 0, { -1, -1 }
	for k, flag in { false, true } do
		local ok, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, 0x7c407083, flag)
		if ok and type(n) == "number" then
			got[k] = n
			if n > best then
				best = n
			end
		end
	end
	return best, got[1], got[2]
end
-- "<larger count> <the other count>" for the end of an INV B / P / Q line (plugin 0.58.10 reads
-- the second number; an older plugin stops at the first, as before).
local function cash_pair(inv)
	local best, a, b = cash(inv)
	return best .. " " .. math.max(0, math.min(a, b))
end
-- Set 235 (a player: "the cook and plugs dont recognize whats in my pockets", cured by an ATM
-- deposit and withdrawal): one line that says what was read when a deal fails for cash, and the
-- plugin is asked to list every cash stack it finds (its "cash:" lines follow this one).
local function no_cash(what, need, inv, ped)
	local best, a, b = cash(inv)
	vise.log(TAG .. "NO CASH: " .. what .. " for $" .. need .. " did not go through. The game counts $" .. a .. " (flag off) / $" .. b
		.. " (flag on) of item 7c407083 in inventory " .. tostring(inv) .. "; put aside $" .. ASIDE .. ", wallet as drug_dropoff reads it $" .. WAL
		.. "; money on its way " .. (tick < cash_busy and "yes" or "no") .. ". The plugin's answer is the drug_inv line before this, its cash list follows.")
	if ped ~= nil then
		vise.log(REQUEST .. "Q 7c407083 1 " .. handle_hex(ped) .. " 0 " .. best .. " " .. math.max(0, math.min(a, b)))
	end
end

-- Asks the helper plugin for the deal itself: the item in, the cash out.
-- (set 210: `front`: on credit; the plugin's purchase with a price of 0 puts the item in
-- your inventory and takes no cash)
local function ask_for_item(i, n, inv, ped, front)
	local item = STOCK[i]
	-- set 217: `n` sales come as whole items of the game (act_on sends none here that fill no item)
	local units, holds = n * (item.u or CONFIG.unit_grams), item.g or CONFIG.unit_grams
	local items = math.max(1, units // holds)
	pcall(vise.events.emit, "drug_cash_hold", "")
	op = { i = i, n = n, before = quantity(inv, item.hash), wait = 40, front = front, items = items, loose = math.max(0, units - items * holds) }
	vise.log(REQUEST .. "B " .. string.format("%08x", item.hash) .. " " .. items .. " " .. handle_hex(ped) .. " "
		.. (front and 0 or price_of(i) * n) .. " " .. cash_pair(inv))
end

-- Buys `n` of a drug, or all the Plug has left of it if that is fewer.
local function buy(i, n, inv, ped, front)
	local item = STOCK[i]
	n = math.max(1, math.min(n, left[i]))
	if not placed then
		say("Put the Plug somewhere first.")
	elseif not near then
		say("Go and see the Plug to buy.")
	elseif op ~= nil or tick < cash_busy then
		say("Still counting the last deal...")
	elseif inv == nil then
		say("Could not read your inventory.")
	elseif not PLUG.open then
		say(PLUG.name .. " deals at night only, 8 PM to 5 AM.")
	elseif not sold_here(i) then
		say(PLUG.name .. " doesn't sell " .. item.name .. ".")
	elseif left[i] < 1 then
		say(CONFIG.dro and CONFIG.dro.out(PLUG, i) or PLUG.name .. " is out of " .. item.name .. " until tomorrow.")
	elseif quantity(inv, STASH_BAG) < 1 then
		-- No bag, no room: the bag comes first, the deal follows when it shows up.
		op = { i = i, n = n, bag = true, wait = 40, front = front }
		vise.log(REQUEST .. "A " .. string.format("%08x", STASH_BAG) .. " 1 " .. handle_hex(ped) .. " 0")
	else
		ask_for_item(i, n, inv, ped, front)
	end
end

-- Watches the carried count until the bought item shows up.
-- (step, and the tick further down, are cut into small functions on purpose: a function's
-- size decides which kind of memory page it lands in, and a lone big one costs this script a
-- 32 KB page of its 1 MiB. mods/drug_dealer/offline-test/who.sh shows what costs what.)
-- Waiting for the stash bag the drugs go in; then the drug itself is asked for.
local function wait_for_bag(inv, ped)
	if quantity(inv, STASH_BAG) > 0 then
		ask_for_item(op.i, op.n, inv, ped, op.front)
	else
		op.wait -= 1
		if op.wait <= 0 then
			local name = STOCK[op.i].name
			op = nil
			say("No deal: the game would not give you a stash bag to carry the " .. name .. " in.")
		end
	end
end

local function step(inv, ped)
	local item = STOCK[op.i]
	if op.bag then
		wait_for_bag(inv, ped)
	elseif quantity(inv, item.hash) > op.before and op.front then      -- set 210: on the front
		local i, n, loose = op.i, op.n, op.loose or 0
		op = nil
		left[i] = math.max(0, left[i] - n)
		save_stock()
		if loose > 0 then      -- set 217: what fills no whole item
			pcall(vise.events.emit, "drug_give", (item.to or item.name) .. "=" .. loose)
		end
		FRONT.got(i, n)
		FRONT.hand(ped, item.name, n * (item.u or CONFIG.unit_grams))
	elseif quantity(inv, item.hash) > op.before then
		left[op.i] = math.max(0, left[op.i] - op.n)
		save_stock()
		if (op.loose or 0) > 0 then      -- set 217: what fills no whole item goes into the stash on you
			pcall(vise.events.emit, "drug_give", (item.to or item.name) .. "=" .. op.loose)
		end
		say("Bought " .. amount(item, op.n) .. " for $" .. price_of(op.i) * op.n .. ": " .. (op.items or op.n) .. " " .. item.name .. " in your inventory"
			.. ((op.loose or 0) > 0 and ", the rest in the stash on you" or "") .. ". " .. PLUG.name .. " has " .. left[op.i] .. " left today.")
		pcall(vise.events.emit, "drug_plug_spent", PLUG.id .. "|" .. price_of(op.i) * op.n)     -- set 182: drug_plugs.luau
		local n, paid = op.n, price_of(op.i) * op.n
		op = nil
		if CONFIG.hand_over ~= 0 then
			-- set 189z23 ("give the plugs handover animations aswell"): drug_orders.luau runs the
			-- hand-over with the clips (cash from you, the drugs from him); it falls back on the
			-- plugin's gesture, as do we when nobody listens
			local old = PED_REQUEST .. "H " .. handle_hex(ped) .. " " .. CONFIG.hand_over
			local ok, heard = pcall(vise.events.emit, "drug_pack_buy", string.format("%.2f|%.2f|%.2f|%s|%d|%d|%s",
				plug_x, plug_y, plug_z, item.name, n * (item.u or CONFIG.unit_grams), paid, old))
			if not ok or heard == false or heard == 0 then
				vise.log(old)
			end
		end
	else
		op.wait -= 1
		if op.wait <= 0 then
			-- Set 190 (a player: "says I need $1200 and room in stash bag", with nothing on him):
			-- the one message for two causes told nobody which it was. It is the cash carried
			-- nearly every time: the Plug takes cash in hand, money in BuckMe does not count.
			local n, pi, front = op.n, op.i, op.front
			op = nil
			local need, got = price_of(pi) * n, cash(inv)
			if front then
				say("No front on " .. amount(item, n) .. ": the game would not let you carry it (no room)."
					.. (n > 1 and " Try one at a time." or ""))
			elseif got < need then
				say("No deal on " .. amount(item, n) .. ": it costs $" .. need .. " in cash and you carry $" .. got
					.. ". " .. PLUG.name .. ": \"Cash in my hand. BuckMe is no good here.\"")
			else
				say("No deal on " .. amount(item, n) .. ": you have the $" .. need .. ", but the game would not let you carry it (no room)."
					.. (n > 1 and " Try one at a time." or ""))
			end
			vise.log(TAG .. "no deal on " .. n .. " " .. item.name .. ": $" .. need .. " asked, $" .. got .. " carried")
			if not front then
				no_cash(n .. " " .. item.name .. " from " .. PLUG.name, need, inv, ped)
			end
		end
	end
end

load_state()
if CONFIG.dro then CONFIG.dro.clamp(left, PLUG, times) end      -- set 237: a drought that was saved
vise.log(TAG .. "loaded: the Plug " .. (placed and "has a spot" or "has no spot yet"))
mark(false)   -- a marker or a satnav path an earlier load of this script left
pcall(vise.on_unload, function()
	mark(false, true)
	for i, c in CORNERS do      -- (they stay yours: only their markers and people go)
		corner_mark(c, false)
		if c.crew then
			corner_crew(i, c, false)
		end
	end
end)

-- Set 138 ("name the plug npc the plug"): while he has a body, drug_ui.luau is told where his
-- name goes ("drug_tag" "plug|The Plug|x|y|z"; "plug|" takes it away).
local tag_sent = nil
local function tag_send()
	local t = (lock and CONFIG.tag_name ~= "") and string.format("plug|%s|%.2f|%.2f|%.2f", CONFIG.tag_name, plug_x, plug_y, plug_z) or "plug|"
	if t ~= tag_sent or tick % 300 == 1 then
		tag_sent = t
		pcall(vise.events.emit, "drug_tag", t)
	end
end

-- Where you are, the day, your reputation, and the Plug's body when you are near.
local function upkeep(ped)
	if tick % 15 == 1 then
		update_position(ped)
		lock_look()
		tag_send()
	end
	if tick % 120 == 5 then
		check_day()
	end
	if route and tick % 86 == 9 then
		keep_route()
	end
	if rep_note ~= nil then
		local note = rep_note
		rep_note = nil
		read_rep(note)
	elseif not rep_known and tick % 215 == 40 then
		pcall(vise.events.emit, "drug_rep_ask", "")
	end
	if (tick % 300 == 20 or tick == ped_at) and have_pos and placed then
		local dx, dy = plug_x - px, plug_y - py
		if dx * dx + dy * dy <= CONFIG.ped_range * CONFIG.ped_range then
			ask_for_ped()
		end
	end
end

local function report(inv, ped)
	if not reported and tick >= 300 then
		reported = true
		vise.log(TAG .. "status: day " .. tostring(today()) .. ", inventory " .. tostring(inv)
			.. ", position " .. (have_pos and "ok" or "unreadable"))
		-- Asks the helper plugin to write your cash to the log, as a check that it finds it.
		vise.log(REQUEST .. "Q 7c407083 1 " .. handle_hex(ped) .. " 0 " .. cash_pair(inv))
		vise.log(PED_REQUEST .. "T " .. CONFIG.lock_text)
	end
end

-- ---- Set 68: paying (the lawyer, a corner's crew) -----------------------------------------------------------
-- Cash for something you cannot carry: asked of the helper plugin ("INV P", 0.17.9 on: such
-- a plugin holds key code 0x86 down), which takes it from the cash you carry, all or nothing.
-- Your cash going down is the answer.

-- Set 149 ("everything paid for on the app should be paid from buckme"): bank = true pays out
-- of BuckMe (plugin 0.45.0, "INV Y"; key 0x0B: it can, 0xE0: paid, 0xE5: not). An older
-- plugin pays from your cash as before.
local pay_quiet = false      -- set 157: a worker's restock is being paid (no words from here)
local function pay_for(what, price, inv, ped, bank)
	local ok, new = pcall(vise.input.is_key_down, 0x86)
	local okb, can = pcall(vise.input.is_key_down, 0x0B)
	if bank and okb and can == true and op == nil and pay == nil then
		pay = { what = what, price = price, bank = true, t = 0 }
		vise.log(REQUEST .. "Y 7c407083 " .. price .. " " .. handle_hex(ped) .. " 0")
		return
	end
	if op ~= nil or pay ~= nil or tick < cash_busy then
		if not pay_quiet then
			say("Still counting the last deal...")
		end
	elseif inv == nil then
		say("Could not read your inventory.")
	elseif not ok or new ~= true then
		say("That needs the mod's updated helper plugin: close the game and start it again once.")
	else
		pcall(vise.events.emit, "drug_cash_hold", "")
		pay = { what = what, price = price, before = cash(inv), wait = 40 }
		vise.log(REQUEST .. "P 7c407083 " .. price .. " " .. handle_hex(ped) .. " 0 " .. cash_pair(inv))
	end
end

-- Set 206 ("the plugs dont sell crack"): Crack has no game item, so nothing is asked of the
-- game's inventory: the cash you carry is taken, and when it has gone the grams come (paid()).
local function buy_crack(i, n, inv, ped)
	local item = STOCK[i]
	n = math.max(1, math.min(n, left[i]))
	if not placed then
		say("Put the Plug somewhere first.")
	elseif not near then
		say("Go and see the Plug to buy.")
	elseif not PLUG.open then
		say(PLUG.name .. " deals at night only, 8 PM to 5 AM.")
	elseif not sold_here(i) then
		say(PLUG.name .. " doesn't sell " .. item.name .. ".")
	elseif left[i] < 1 then
		say(CONFIG.dro and CONFIG.dro.out(PLUG, i) or PLUG.name .. " is out of " .. item.name .. " until tomorrow.")
	else
		pay_for("crack", price_of(i) * n, inv, ped, false)
		if pay ~= nil and pay.what == "crack" and pay.i == nil then
			pay.i, pay.n = i, n
			pay.old = CONFIG.hand_over ~= 0 and (PED_REQUEST .. "H " .. handle_hex(ped) .. " " .. CONFIG.hand_over) or ""
		end
	end
end

-- Set 76 ("make the lawyer clear heat"): paying him also takes your heat to nothing, so he
-- can be paid again whenever you have heat; not while the police are after you.
local function lawyer(inv, ped)
	local ok, stars = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
	if COOL.lawyer and COOL.v < 1 then
		say("The lawyer is already paid and you have no heat: he steps in the next time you are arrested.")
	elseif ok and type(stars) == "number" and stars > 0 then
		say("The lawyer can do nothing while the police are after you. Lose them first.")
	else
		pay_for("lawyer", CONFIG.cool.lawyer, inv, ped, true)
	end
end

-- The cash went: the lawyer is told to drug_dealer.luau, which keeps your drugs for you at the
-- next arrest; a corner's crew starts work.
local function paid()
	local C, what, price = CONFIG.cool, pay.what, pay.price
	if what == "corner" then
		local p = pay
		pay = nil
		return corner_hired(p)
	elseif what == "trap" or what == "cook" or what == "tip" or what == "truce" or what == "ptip" then      -- set 121: drug_trap.luau makes the house; set 128: drug_cook.luau's supplies; set 180: drug_turf.luau's tip and truce
		pay = nil
		return pcall(vise.events.emit, "drug_" .. what .. "_paid", "1")
	elseif what == "up" then
		local c, b = pay.c, pay.b
		pay = nil
		if table.find(CORNERS, c) and (c.up // b) % 2 == 0 then
			c.up += b
			corner_save()
			if c.crew then
				corner_crew(nil, c, true)   -- the plugin hears his kit; three more men stand there
			end
		end
		return say("Paid $" .. price .. ". " .. (b == 1 and "Three more men work this corner." or b == 2
			and "The crew has better guns: they shoot straighter." or "The crew wears armour now."))
	elseif what == "crew" and CREW then      -- set 237 (crew): a corner lead's lawyer
		pay = nil
		return CREW.plug_paid()
	elseif what == "guard" or what == "wage" then
		pay = nil
		return GUARD.paid(what, price)
	elseif what == "front" or what == "fronttake" then      -- set 210: what you owe a plug
		pay = nil
		return FRONT.paid(price, what == "fronttake")
	elseif what == "burner" then        -- set 237: a new phone is paid for; lib\drug_burner.luau (drug_orders.luau) does the rest
		pay = nil
		return pcall(vise.events.emit, "drug_burner_paid", "1")
	elseif what == "crack" then         -- set 206: the cash went: the grams come
		local i, n, old = pay.i or #STOCK, pay.n or 1, pay.old or ""
		pay = nil
		left[i] = math.max(0, left[i] - n)
		save_stock()
		local units = n * (STOCK[i].u or CONFIG.unit_grams)      -- (set 217: any drug that fills no whole item comes this way)
		pcall(vise.events.emit, "drug_give", (STOCK[i].to or STOCK[i].name) .. "=" .. units)
		say("Bought " .. amount(STOCK[i], n) .. " for $" .. price .. (STOCK[i].hash ~= nil and ": it is in the stash on you. " or ". ") .. PLUG.name .. " has " .. left[i] .. " left today.")
		pcall(vise.events.emit, "drug_plug_spent", PLUG.id .. "|" .. price)
		stock_news = true
		if CONFIG.hand_over ~= 0 then       -- the hand-over with the clips; nothing happens when nobody listens
			pcall(vise.events.emit, "drug_pack_buy", string.format("%.2f|%.2f|%.2f|%s|%d|%d|%s",
				plug_x, plug_y, plug_z, STOCK[i].name, units, price, old))
		end
		return
	elseif what == "lawbill" and AR_ok then      -- set 237: part of the lawyer's bill
		pay = nil
		return AR.paid(price)
	end
	pay = nil
	pcall(vise.events.emit, "drug_heat", "lawyer|1|")
	say("Paid $" .. price .. ": heat cleared. Your lawyer gets you off your next arrest.")
end

local function pay_step(inv, ped)
	if pay.bank then
		pay.t += 1
		local ok1, yes = pcall(vise.input.is_key_down, 0xE0)
		local ok2, no = pcall(vise.input.is_key_down, 0xE5)
		if pay.t >= 4 and ok1 and yes == true then
			return paid()
		elseif pay.t < 40 and not (pay.t >= 4 and ok2 and no == true) then
			return
		end
		local price, what = pay.price, pay.what
		pay = nil
		if what == "trap" or what == "cook" or what == "tip" or what == "truce" or what == "ptip" or what == "burner" then      -- (set 237 merge: burner too)
			pcall(vise.events.emit, "drug_" .. what .. "_paid", "0")
		end
		return (pay_quiet ~= true) and say("No deal: BuckMe does not have $" .. price .. ".") or nil      -- (set 157: a worker's restock says it itself)
	end
	if cash(inv) < pay.before then
		paid()
	else
		pay.wait -= 1
		if pay.wait <= 0 then
			local price, what = pay.price, pay.what
			pay = nil
			no_cash("the payment '" .. what .. "'", price, inv, ped)      -- set 235
			if what == "trap" or what == "cook" or what == "tip" or what == "truce" or what == "ptip" or what == "burner" then      -- (set 237 merge: burner too)
				pcall(vise.events.emit, "drug_" .. what .. "_paid", "0")
			end
			if what == "wage" then
				GUARD.home("Your bodyguards walked: you did not have their $" .. price .. " for the day on you.")
			else
				say("No deal: you need $" .. price .. " in cash on you.")
			end
		end
	end
end

-- ---- Set 68: kitchen raids ----------------------------------------------------------------
-- The police come. What is stashed is seized by drug_dealer.luau ("drug_heat" "raid"), which
-- also asks the game for the wanted stars when you are there.
local function raid_now()
	local C = CONFIG.cool
	COOL.raid, COOL.raid_next = 0, tick + C.raid_gap_minutes * 60 * C.ticks_per_second
	if COOL.t < C.raid_still then
		say("The Plug: the raid on your drug lab is off. You cooled down in time.")
	elseif COOL.here then
		pcall(vise.events.emit, "drug_heat", "raid|" .. C.raid_stars .. "|" .. COOL.kept .. " stashed, you were there")
		say("POLICE RAID! They are at your drug lab and you are in it. " .. (COOL.kept > 0 and "The stash is lost. " or "") .. "Get out.")
	elseif COOL.kept > 0 or COOL.plants > 0 then      -- (the plants: drug_grow.luau hears the raid)
		pcall(vise.events.emit, "drug_heat", "raid|0|" .. COOL.kept .. " stashed, " .. COOL.plants .. " plants, you were away")
		pcall(vise.events.emit, "drug_heat", "add|" .. C.raid_heat .. "|the drug lab raided")
		say(COOL.kept > 0 and "The police raided your drug lab: everything stashed there is gone." or "The police raided your drug lab.")
	else
		pcall(vise.events.emit, "drug_heat", "add|" .. C.raid_empty_heat .. "|the drug lab raided, nothing found")
		say("The police raided your drug lab and found nothing. They ease off a little.")
	end
end

-- Once a second: the app's rows, laying low, and the raid: planned, on its way, or here.
local function cool_step()
	local C = CONFIG.cool
	if cool_rows() ~= COOL.rows then
		stock_news = true
	end
	if COOL.hint == 1 then
		COOL.hint = 2
		say("Laying low. With your line off, they lose interest in you quicker.")
	end
	if not C.raid or not COOL.known then
		return
	end
	if COOL.rd and COOL.raid == 0 and COOL.rd.lab(tick, COOL, C) then      -- set 237: they come now
		COOL.raid = tick
	end
	if COOL.raid > 0 then
		if tick >= COOL.raid then
			raid_now()
		end
	elseif tick >= COOL.check then
		COOL.check = tick + C.raid_check_seconds * C.ticks_per_second
		if not (COOL.rd and COOL.rd.on) and tick >= COOL.raid_next and COOL.t >= C.raid_level and (COOL.kept > 0 or COOL.plants > 0)
			and math.random(100) <= C.raid_chance + COOL.plants * (C.raid_plant or 0) then
			COOL.raid = tick + C.raid_warn_seconds * C.ticks_per_second
			vise.log(TAG .. "raid: planned, " .. C.raid_warn_seconds .. " s from now (" .. COOL.kept .. " stashed, " .. COOL.plants .. " plants)")
			say("The Plug: police raid your drug lab in " .. math.ceil(C.raid_warn_seconds / 60)
				.. " min. Move the stash or cool down." .. (COOL.plants > 0 and " They'll tear out your plants." or ""))
		end
	end
end

-- ---- Sets 71 and 73: your corners, what you do with them ----------------------------------
-- The crew hands you what it owes: asked of the helper plugin as a sale's money is ("INV A");
-- your cash going up is the answer. `closing`: the corner is closed once it is paid.
-- Set 75: a corner pays you through drug_dropoff.luau ("drug_aside"): into your wallet within
-- seconds, or put aside until the wallet has room (it holds $20,000).
local function corner_pay(inv, ped, c, closing)
	local n = closing and c.cash or owed()
	local rc_n, rc_line = RC.count(CORNERS, c, closing, n)      -- set 237: what the crew really hands over
	n = rc_n or n
	local ok, heard = pcall(vise.events.emit, "drug_aside", tostring(n))
	if not ok or type(heard) ~= "number" or heard < 1 then
		return say("drug_dropoff.luau is not running: the crew keeps your cash for now.")
	end
	for _, o in CORNERS do
		o.cash = (closing and o ~= c) and o.cash or 0
	end
	corner_save()
	say(rc_line or ("The corner paid you $" .. n .. ". It is in your wallet in a moment, or put aside until there is room."))
	if closing and table.find(CORNERS, c) then
		corner_closed(c)
	end
end

-- Set 77 ("i cant start a corner anywhere it says its indoors"): the interior you are IN, as
-- the game has it for your ped. The lookup by place (GET_INTERIOR_AT_COORDS) named an interior
-- out on the street too. The log notes both.
local function indoors(ped, why)
	local ok, inside = pcall(N, "INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped)
	local _, at = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", px, py, pz)
	vise.log(TAG .. string.format("corner: %s at %.1f %.1f %.1f: interior of your ped %s, by place %s", why, px, py, pz, tostring(inside), tostring(at)))
	return ok, inside
end
local function corner_hire(inv, ped)
	local C = CONFIG.corner
	local ok, inside = indoors(ped, "asked for")
	local ok2, car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
	local close = false
	for _, c in CORNERS do
		close = close or (c.x - px) ^ 2 + (c.y - py) ^ 2 < C.apart ^ 2
	end
	if corner_max() < 1 then
		say("No crew works for you yet: move pounds first.")
	elseif #CORNERS > 0 then
		say("More corners are taken, not hired: kill a rival crew and its corner is yours.")
	elseif not have_pos or (ok2 and car == true) then
		say("Stand on the corner you want, on foot.")
	elseif ok and type(inside) == "number" and inside ~= 0 then
		say("Not indoors: a corner is out on the street.")
	elseif close then
		say("Too close to a corner of yours. Your crews don't work on top of each other.")
	else
		pay_for("corner", C.fee, inv, ped, true)
		if pay ~= nil and pay.what == "corner" then
			pay.x, pay.y, pay.z = px, py, pz
		end
	end
end

local function corner_act(act, inv, ped)
	local at = CORNER.at
	if act == "hire" then
		corner_hire(inv, ped)
	elseif #CORNERS == 0 then
		return
	elseif act == "corner" and CREW and CREW.plug_pick(CORNERS, function(n) pay_for("crew", n, inv, ped, true) end) then      -- set 237 (crew): a lead's lawyer
		return
	elseif act == "corner" or at == nil then
		local parts = table.create(#CORNERS)
		for i, c in CORNERS do
			parts[i] = "Corner " .. i .. ": " .. c.sum .. " g left, $" .. c.cash .. " waiting, " .. (c.near and "here" or (c.far .. " m away"))
			if CREW then parts[i] = CREW.plug_part(c, parts[i], i, GUARD) end      -- set 237 (crew)
		end
		say(table.concat(parts, ". ") .. ". Go to one to collect or to stock it.")
	elseif string.sub(act, 1, 2) == "up" then     -- set 100: an upgrade for the corner you stand on
		local b = act == "upa" and 1 or act == "upb" and 2 or 4
		if (at.up // b) % 2 == 0 then
			pay_for("up", b == 1 and CONFIG.corner.upgrades.men or b == 2 and CONFIG.corner.upgrades.guns or CONFIG.corner.upgrades.armour, inv, ped, true)
			if pay ~= nil and pay.what == "up" then
				pay.c, pay.b = at, b
			end
		end
	elseif act == "collect" then
		if owed() < 1 then
			say(at.sum > 0 and "Nothing to collect yet: the crew is still selling." or "Nothing to collect: this corner has nothing to sell.")
		else
			corner_pay(inv, ped, at, false)
		end
	elseif act == "stock" then
		local ok, heard = pcall(vise.events.emit, "drug_list", "5")
		if not ok or type(heard) ~= "number" or heard < 1 then
			say("drug_dealer.luau is not running.")
		end
	elseif tick > CORNER.close then
		CORNER.close = tick + 430
		say("Close this corner? The crew goes, your cash and what they hold come back, the $" .. CONFIG.corner.fee
			.. " is gone. Pick it again to close.")
	elseif at.cash > 0 then
		corner_pay(inv, ped, at, true)
	else
		corner_closed(at)
	end
end

-- What a corner holds is gone (a raid, a rival crew): the dollars and the grams that went.
local function corner_lose(c)
	local cash, sum = c.cash, c.sum
	c.cash = 0
	for i in c.stock do
		c.stock[i] = 0
	end
	corner_save()
	return "$" .. cash .. " and " .. sum .. " g"
end

-- Set 191: what the gangs' turf does to a corner (lib\drug_turf.luau), "x|y|what|number|gang":
-- "cash": that many dollars more for its last sale (your turf) or less (a gang's tax); "rob": the
-- gang took what it held; "off": the gang shot at its crew, no sales for that many minutes.
-- Kept here; corner_fx (once a second, from corner_step) does it.
local CORNER_FX = {}
pcall(vise.events.on, "drug_corner_fx", function(text)
	if #CORNER_FX < 40 then
		table.insert(CORNER_FX, tostring(text))
	end
end)
local function corner_fx()
	while #CORNER_FX > 0 do
		local x, y, what, n, gang = string.match(table.remove(CORNER_FX, 1), "^(-?[%d.]+)|(-?[%d.]+)|(%a+)|(-?%d+)|(.*)$")
		x, y, n = tonumber(x), tonumber(y), tonumber(n)
		for i, c in CORNERS do
			if x and y and n and (c.x - x) ^ 2 + (c.y - y) ^ 2 < 25 then
				if what == "cash" then
					c.cash = math.max(0, c.cash + n)
				elseif what == "rob" then
					say("The " .. gang .. " ran up on your corner " .. i .. ": " .. corner_lose(c) .. " gone. That's payback.")
				elseif what == "off" then
					c.off = tick + n * 60 * 43
					say("The " .. gang .. " shot at your crew on corner " .. i .. ". They're keeping their heads down for a while.")
				end
				break
			end
		end
	end
end

-- Once a minute for each corner: the police (a raid planned, on its way, here) and a rival crew.
local function corner_trouble(i, c)
	local C = CONFIG.corner
	local T = 43
	if COOL.rd and c.raid == 0 and COOL.rd.corner(tick, i, #CORNERS, c, COOL, C) then      -- set 237: they come now
		c.raid = tick
	end
	if c.raid > 0 then
		if tick >= c.raid then
			c.raid, c.raid_next = 0, tick + C.raid_gap_minutes * 60 * T
			if COOL.t < C.raid_level then
				say("The Plug: the raid on your corner " .. i .. " is off. You cooled down in time.")
			elseif c.cash < 1 and c.sum < 1 then
				say("The police hit your corner " .. i .. " and found nothing.")
			else
				if c.near then
					pcall(vise.events.emit, "drug_heat", "stars|" .. C.raid_stars .. "|corner " .. i .. " raided, you were there")
				end
				pcall(vise.events.emit, "drug_heat", "add|" .. C.raid_heat .. "|corner " .. i .. " raided")
				say((c.near and "POLICE RAID on this corner! " or ("The police raided your corner " .. i .. ": ")) .. corner_lose(c)
					.. " seized." .. (c.near and " Get out." or " The crew is back on it."))
			end
		end
	elseif c.hit > 0 then
		if c.near then
			c.hit, c.hit_next = 0, tick + C.hit_gap_minutes * 60 * T
			say("The rival crew saw you on corner " .. i .. " and backed off.")
		elseif tick >= c.hit then
			c.hit, c.hit_next = 0, tick + C.hit_gap_minutes * 60 * T
			say("A rival crew ran your people off corner " .. i .. ": " .. corner_lose(c) .. " gone. Your crew is back on it now.")
		end
	elseif tick >= c.check then
		c.check = tick + C.check_seconds * T
		if C.raid and not (COOL.rd and COOL.rd.on) and COOL.known and COOL.t >= C.raid_level and (c.cash > 0 or c.sum > 0) and tick >= c.raid_next
			and math.random(100) <= C.raid_chance then
			c.raid = tick + C.raid_warn_seconds * T
			vise.log(TAG .. "corner " .. i .. ": a raid is planned, " .. C.raid_warn_seconds .. " s from now")
			say("The Plug: police hit your corner " .. i .. " in " .. math.ceil(C.raid_warn_seconds / 60) .. " min. Get the cash out or cool down.")
		elseif C.hit and not c.near and c.cash + c.worth >= C.hit_from and tick >= c.hit_next and math.random(100) <= C.hit_chance then
			c.hit = tick + C.hit_warn_seconds * T
			vise.log(TAG .. "corner " .. i .. ": a rival crew is coming, " .. C.hit_warn_seconds .. " s from now")
			say("Corner " .. i .. ": rivals are circling. Show your face there soon or the stock is gone.")
		end
	end
end

-- A corner's sale: some of one drug they hold.
local function corner_sale(i, c)
	if CREW and CREW.plug_idle(c) then return false end      -- set 237 (crew): the lead is locked up, or green
	local C = CONFIG.corner
	local have = {}
	for k, n in c.stock do
		if n > 0 then
			table.insert(have, k)
		end
	end
	if #have == 0 then
		return false
	end
	if c.off ~= nil and tick < c.off then      -- set 191: its crew was shot at: nobody sells for a while
		return false
	end
	local rc_k, rc_n = RC.sale(c, have, C.sale_grams)      -- set 237: false = nobody bought on this beat
	if rc_k == false then
		return false
	end
	local k = rc_k or have[math.random(#have)]
	local n = rc_n or math.min(C.sale_grams, c.stock[k])
	local got = math.max(1, math.floor(n * CORNER_PRICE[k] * (100 - C.cut) / 100 + 0.5))
	c.stock[k] -= n
	c.cash += got
	CORNER.sold += n
	-- set 191: lib\drug_turf.luau hears of every sale (your pull on the block, a gang's tax, more on your turf)
	pcall(vise.events.emit, "drug_corner_sold", string.format("%.2f|%.2f|%d", c.x, c.y, got))
	corner_count(c)
	if c.sum == 0 then
		say("Your corner " .. i .. " is sold out: $" .. c.cash .. " is waiting for you there.")
	end
	return true
end

-- Every tick: drugs handed to the crew. Once a second: how far each corner is, its people, the
-- sales, the heat they make, and trouble.
local function corner_step()
	local C = CONFIG.corner
	if CORNER.ask then          -- set 200: drug_orders.luau asks where your corners are (nothing is saved)
		CORNER.ask = nil
		local parts = table.create(#CORNERS)
		for i, c in CORNERS do
			parts[i] = string.format("%.2f,%.2f,%.2f|%d|", c.x, c.y, c.z, c.cash) .. table.concat(c.stock, ",") .. "|" .. c.up
		end
		pcall(vise.events.emit, "drug_mine", table.concat(parts, ";"))
	end
	while #CORNER.notes > 0 do
		local name, n = string.match(table.remove(CORNER.notes, 1), "^(.-)=(%d+)$")
		local i = name ~= nil and table.find(CORNER_DRUGS, name) or nil
		local at = CORNER.at
		n = tonumber(n) or 0
		if i == nil or n < 1 or at == nil then
			pcall(vise.events.emit, "drug_heat", "back|" .. n .. "|" .. tostring(name))     -- not theirs to take
		else
			at.stock[i] += n
			RC.stocked(at, i, n)      -- set 237
			corner_save()
			say("The crew took " .. corner_amount(i, n) .. ". This corner holds " .. at.sum .. " g now, worth $" .. at.worth .. " to you.")
		end
	end
	if tick % 43 ~= 29 or tick < 60 then
		return
	end
	corner_fx()         -- set 191
	if CREW then CREW.plug_step(CORNERS, GUARD, DM_ok and DMAP.mission) end      -- set 237 (crew)
	local at, sold = nil, false
	if tick % 430 == 29 then     -- set 91: the Plug's marker made (again) if need be; drug_ui names it
		local ok, there = blip_there(blip or 0)
		if not blip or ok and there == false then
			blip = nil
			plug_blip()
		end
		if blip then
			pcall(vise.events.emit, "drug_map", "p|" .. blip)
		end
	end
	for i, c in CORNERS do
		if c.blip and tick % 430 == 29 then     -- set 92: drug_ui rings the corner (id: its place)
			pcall(vise.events.emit, "drug_map", table.concat({ "c", math.floor(c.x) * 100000 + math.floor(c.y), c.x, c.y, c.z, 1 }, "|"))
		end
		if c.blip == nil then
			corner_mark(c, true)
		end
		if have_pos then
			local d = math.sqrt((c.x - px) ^ 2 + (c.y - py) ^ 2)
			c.near, c.far = d <= C.range and math.abs(c.z - pz) < 6, math.floor(d / 10) * 10
			at = at or (c.near and c or nil)
			-- Its people: asked for again every ten seconds while you are near (one who is there is kept).
			if d <= C.crew_range and C.crew_size > 0 then
				if not c.crew or tick % 430 == 29 then
					corner_crew(i, c, true)
				end
			elseif c.crew and d > C.crew_range + 20 then
				corner_crew(i, c, false)
			end
		end
		if tick >= CORNER.next then
			sold = corner_sale(i, c) or sold
		end
		corner_trouble(i, c)
	end
	CORNER.at = at
	RC.step(CORNERS, day, clock, tick)      -- set 237
	if tick >= CORNER.next then
		CORNER.next = tick + C.sale_seconds * 43
		if sold then
			corner_save()
		end
		while CORNER.sold >= C.heat_grams and C.heat_grams > 0 do
			CORNER.sold -= C.heat_grams
			pcall(vise.events.emit, "drug_heat", "add|1|your corners selling")
		end
	end
	if cool_rows() ~= COOL.rows then
		stock_news = true
	end
end

-- ---- Set 74: bodyguards -------------------------------------------------------------------
-- The plugin owns their bodies: "CUST J k" makes the crew man you lock on to bodyguard k;
-- "CUST G k x y z heading model" (5 s, on foot) keeps him; "CUST U k": he goes (0: all).
-- Key code dead + k - 1 is down while he is dead.
local function guard_save()
	local t, n = {}, 0
	for k = 1, 5 do
		t[k] = GUARD.on[k] and "1" or "0"
		n += GUARD.on[k] and 1 or 0
	end
	GUARD.n = n
	pcall(CONFIG.sv_set, "guards", table.concat(t, ","))
	local f = {}
	for k = 1, 5 do
		GUARD.free[k] = GUARD.on[k] and GUARD.free[k] or false
		f[k] = GUARD.free[k] and "1" or "0"
	end
	pcall(CONFIG.sv_set, "guard_free", table.concat(f, ","))
	pcall(CONFIG.sv_set, "guard_day", tostring(GUARD.day or -1))
	stock_news = true
end

GUARD.home = function(text)
	for k = 1, 5 do
		GUARD.on[k] = false
	end
	guard_save()
	vise.log("drug_dealer: CUST U 0")
	say(text)
end

GUARD.paid = function(what, price)
	if what == "wage" then
		GUARD.day = day
		guard_save()
		return say("Paid your bodyguard" .. (GUARD.n > 1 and "s" or "") .. " $" .. price .. " for the day.")
	end
	for k = 1, 5 do
		if not GUARD.on[k] then
			GUARD.on[k], GUARD.day, GUARD.ask = true, GUARD.day or day, tick + 86
			guard_save()
			vise.log("drug_dealer: CUST U " .. k)
			vise.log("drug_dealer: CUST J " .. k)
			return say("Paid $" .. price .. ": he's your bodyguard. $" .. CONFIG.guard.wage .. " a day in cash, or he leaves.")
		end
	end
end

do
	local ok, text = pcall(CONFIG.sv_get, "guards")
	local ok2, d = pcall(CONFIG.sv_get, "guard_day")
	if ok and type(text) == "string" and type(CONFIG.guard) == "table" then
		local k = 0
		for v in string.gmatch(text, "%d") do
			k += 1
			if k <= 5 and v == "1" then
				GUARD.on[k], GUARD.n = true, GUARD.n + 1
			end
		end
	end
	d = ok2 and tonumber(d) or nil
	GUARD.day = d ~= -1 and d or nil
	local ok3, f = pcall(CONFIG.sv_get, "guard_free")
	local k = 0
	for v in string.gmatch(ok3 and type(f) == "string" and f or "", "%d") do
		k += 1
		GUARD.free[k] = k <= 5 and GUARD.on[k] and v == "1"
	end
end

local function guard_step(inv, ped)
	local G = CONFIG.guard
	local n = GUARD.n
	-- Set 78: with a crew of yours, locking on to one of them + Triangle opens the crew's menu
	-- (the game's list, drug_dealer.luau; picks come back as "p|crew|<row>").
	if GUARD.crew and pay == nil and op == nil then
		if not GUARD.told then
			GUARD.told = true
			say(GUARD.at == "turf" and "Your men: lock on to one and press Triangle to recruit him." or "Your crew: lock on to one and press Triangle (bodyguard, drugs, cash).")
		end
		if down(G.key) and tick >= GUARD.quiet then
			GUARD.quiet = tick + 65         -- one press counts once
			local ok, heard
			if GUARD.at == "turf" then      -- set 177: one of your gang's men on your turf
				ok, heard = pcall(vise.events.emit, "drug_list", "6|Recruit him, free|Swap him out")
			else
				ok, heard = pcall(vise.events.emit, "drug_list", "6|Be my bodyguard $" .. G.fee .. "|Give them drugs|Collect $"
					.. (GUARD.at and owed() or 0) .. "|Swap him out")
			end
			if not ok or type(heard) ~= "number" or heard < 1 then
				want = "p|crew|1"
			end
		end
	end
	if tick % 43 ~= 35 then
		return
	end
	GUARD.crew = false
	if GUARD.homies then
		GUARD.crew, GUARD.at = true, "turf"
	end
	if down(G.alive) and not GUARD.crew then
		for _, c in CORNERS do
			if not GUARD.crew and c.crew == true and c.far ~= nil and c.far <= 30 then
				GUARD.crew, GUARD.at = true, c
			end
		end
	end
	-- The day's wage, when the day turns.
	if day ~= -1 and GUARD.day ~= day then
		if n == 0 or GUARD.day == nil then
			GUARD.day = day
		elseif pay == nil and op == nil and inv ~= nil and down(0x86) then
			local paid = 0
			for k = 1, 5 do
				paid += (GUARD.on[k] and not GUARD.free[k]) and 1 or 0
			end
			if paid == 0 then
				GUARD.day = day
			else
				pay_for("wage", G.wage * paid, inv, ped)
			end
		end
	end
	local okf, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	for k = 1, 5 do
		if GUARD.on[k] then
			if down(G.dead + k - 1) then
				GUARD.on[k] = false
				guard_save()
				vise.log("drug_dealer: CUST U " .. k)
				say("Your bodyguard is dead." .. (GUARD.n > 0 and (" " .. GUARD.n .. " left.") or ""))
			elseif tick >= GUARD.ask and have_pos and okf and foot == true then
				local a = k * 2.1
				vise.log(string.format("drug_dealer: CUST G %d %.2f %.2f %.2f 0 %s", k, px + math.cos(a) * 2.5, py + math.sin(a) * 2.5, pz,
					G.models[k] or G.models[1]))
			end
		end
	end
	if tick >= GUARD.ask then
		GUARD.ask = tick + 215
	end
end

-- What the menu asked for ("p|<what>|<item>|<how many>").
-- ---- Set 210: fronting ------------------------------------------------------------------
-- A plug gives you drugs on credit (CONFIG.front says how much, for how long, and what his men
-- do when you do not pay). drug_dealer.luau's list has the rows ("p|front|<STOCK index>|<how
-- many>", "p|payback") and is told "F|<fronting is on 0/1>|<dollars owed>|<owed to the plug
-- you stand with 0/1>|<game minutes left>". The shooters' car is lib\drug_turf.luau's
-- ("drug_front_hit" "<his name>|<models>", "drug_front_off"; it answers "drug_front_end");
-- a stash of yours is emptied by drug_dealer.luau ("drug_heat" "front|<dollars>|<a gram's
-- price of each drug>"; it answers "drug_front_took" "<dollars>|<what went>").
FRONT.levels = { "Corner dealer", "Ounce dealer", "Weight mover", "Kingpin" }
function FRONT.save()
	local F = FRONT
	F.unsaved, F.news, stock_news = 0, true, true
	pcall(CONFIG.sv_set, "front", F.owed > 0 and string.format("%d|%d|%s|%s|%d|%d|%d|%d", F.owed, F.base, F.id,
		(string.gsub(F.name, "|", "")), F.age, F.warned, F.next, F.turn) or "")
end
function FRONT.load()
	local F = FRONT
	local ok, text = pcall(CONFIG.sv_get, "front")
	local o, b, id, name, age, w, nx, turn = string.match((ok and type(text) == "string") and text or "",
		"^(%d+)|(%d+)|([^|]*)|([^|]*)|(%d+)|(%d+)|(%d+)|(%d+)$")
	if o ~= nil and tonumber(o) > 0 then
		F.owed, F.base, F.id, F.name, F.age, F.warned, F.turn = tonumber(o), tonumber(b), id, name, tonumber(age), tonumber(w), tonumber(turn)
		F.next = math.max(tonumber(nx), F.age + 10)      -- nothing in the first minutes after a load
		vise.log(TAG .. "front: you owe " .. name .. " $" .. o .. " (" .. age .. " game minutes in)")
	end
end
-- How long, in words (minutes of the game's clock).
function FRONT.span(m)
	if m >= 90 then
		return math.floor(m / 60 + 0.5) .. " hours"
	end
	return math.max(1, m) .. " minutes"
end
function FRONT.state()
	local F, C = FRONT, CONFIG.front
	local on = type(C) == "table" and C.enabled == true
	return "F|" .. (on and "1" or "0") .. "|" .. F.owed .. "|" .. ((F.owed > 0 and F.id == PLUG.id) and "1" or "0") .. "|"
		.. (on and math.max(0, C.minutes - F.age) or 0)
end
-- The debt is gone: paid, or taken back.
function FRONT.clear()
	local F = FRONT
	if F.hit ~= nil then
		pcall(vise.events.emit, "drug_front_off", "")
	end
	F.owed, F.base, F.age, F.last, F.warned, F.next, F.turn, F.hit, F.lost, F.note, F.ended = 0, 0, 0, nil, 0, 0, 0, nil, nil, nil, nil
	FRONT.save()
end
-- The fronted drugs are yours: they go on what you owe.
function FRONT.got(i, n)
	local F, C = FRONT, CONFIG.front
	local cost = price_of(i) * n
	if F.owed <= 0 then
		F.owed, F.base, F.id, F.name, F.age, F.last, F.warned, F.next, F.turn, F.hit, F.lost = 0, 0, PLUG.id, PLUG.name, 0, nil, 0, 0, 0, nil, nil
	end
	F.base += cost
	F.owed += math.floor(cost * (100 + C.fee) / 100 + 0.5)
	FRONT.save()
	say("Fronted: " .. amount(STOCK[i], n) .. ". You owe " .. F.name .. " $" .. F.owed .. ". He wants it in cash inside "
		.. FRONT.span(C.minutes - F.age) .. ". " .. F.name .. " has " .. left[i] .. " left today.")
end
-- "Taking it on the front" and a drug picked.
function FRONT.take(i, n, inv, ped)
	local F, C, item = FRONT, CONFIG.front, STOCK[i]
	if type(C) ~= "table" or C.enabled ~= true then
		return
	end
	local most, price = C.limit[CORNER.tier] or 0, price_of(i)
	local room = most - math.ceil(F.owed * 100 / (100 + C.fee))      -- (what you paid back makes room again)
	if not placed or not near then
		say("Go and see the Plug to buy.")
	elseif CORNER.tier < C.tier then
		say(CORNER.RW and string.format(CORNER.RW.front_no, PLUG.name) or PLUG.name .. " doesn't front to people he barely knows. Come back when you move more.")
	elseif F.owed > 0 and F.id ~= PLUG.id then
		say(PLUG.name .. " won't front you: word is you still owe " .. F.name .. " $" .. F.owed .. ".")
	elseif F.owed > 0 and F.age >= C.minutes then
		say(PLUG.name .. ": you're late with my money. Pay what you owe first.")
	elseif room < price then
		say(F.owed > 0 and (PLUG.name .. " won't front you more: you already owe him $" .. F.owed .. ".")
			or CORNER.RW and string.format(CORNER.RW.front_cap, PLUG.name, most, amount(item, 1), price)
			or (PLUG.name .. " won't put more than $" .. most .. " in your hands yet, and " .. amount(item, 1) .. " is $" .. price .. "."))
	elseif item.hash ~= nil and math.max(1, math.min(n, room // price, math.max(1, left[i]))) * (item.u or CONFIG.unit_grams) >= (item.g or CONFIG.unit_grams) then
		buy(i, math.max(1, math.min(n, room // price)), inv, ped, true)      -- (set 217: only what fills a whole item)
	elseif not PLUG.open then      -- Crack: no game item, the grams go straight into your stash (set 206)
		say(PLUG.name .. " deals at night only, 8 PM to 5 AM.")
	elseif not sold_here(i) then
		say(PLUG.name .. " doesn't sell " .. item.name .. ".")
	elseif left[i] < 1 then
		say(CONFIG.dro and CONFIG.dro.out(PLUG, i) or PLUG.name .. " is out of " .. item.name .. " until tomorrow.")
	else
		n = math.max(1, math.min(n, room // price, left[i]))
		left[i] -= n
		save_stock()
		pcall(vise.events.emit, "drug_give", (item.to or item.name) .. "=" .. n * (item.u or CONFIG.unit_grams))
		FRONT.got(i, n)
		FRONT.hand(ped, item.name, n * (item.u or CONFIG.unit_grams))
	end
end
-- Set 218 ("there was no handover animation when he handed over the crack for a front"): what
-- is fronted is handed over with the clips too, his side only ($0: lib\drug_pack.luau leaves
-- the cash out); the plugin's gesture when nobody listens.
function FRONT.hand(ped, name, units)
	if CONFIG.hand_over == 0 then
		return
	end
	local old = PED_REQUEST .. "H " .. handle_hex(ped) .. " " .. CONFIG.hand_over
	local ok, heard = pcall(vise.events.emit, "drug_pack_buy", string.format("%.2f|%.2f|%.2f|%s|%d|%d|%s",
		plug_x, plug_y, plug_z, name, units, 0, old))
	if not ok or heard == false or heard == 0 then
		vise.log(old)
	end
end
-- "Pay back what you owe": the cash you carry, up to what you owe.
function FRONT.pay(inv, ped)
	local F = FRONT
	if F.owed <= 0 then
		say("You don't owe anybody anything.")
	elseif F.id ~= PLUG.id or not near then
		say("Go and see " .. F.name .. " to pay what you owe him: $" .. F.owed .. ".")
	elseif inv == nil then
		say("Could not read your inventory.")
	elseif cash(inv) < 1 then
		say(F.name .. " takes cash in hand and you carry none. You owe him $" .. F.owed .. ".")
	else
		pay_for("front", math.min(cash(inv), F.owed), inv, ped, false)
	end
end
-- The cash went (paid()): you paid him, or (`taken`) his men took it off you.
function FRONT.paid(price, taken)
	local F, C = FRONT, CONFIG.front
	local name, base, id = F.name, F.base, F.id
	F.owed = math.max(0, F.owed - price)
	if taken then
		say(name .. "'s men went through your pockets: $" .. price .. " gone."
			.. (F.owed > 0 and (" You still owe him $" .. F.owed .. ".") or " That settles what you owed him."))
	elseif F.owed > 0 then
		say("Paid " .. name .. " $" .. price .. ". You still owe him $" .. F.owed
			.. (F.age < C.minutes and (", due in " .. FRONT.span(C.minutes - F.age) .. ".") or ". He wants all of it."))
	else
		say("Paid " .. name .. " $" .. price .. ". You're square: he'll front you again.")
		pcall(vise.events.emit, "drug_plug_spent", id .. "|" .. base)
	end
	if F.owed <= 0 then
		FRONT.clear()
	else
		FRONT.save()
	end
end
-- His men took `v` dollars' worth of yours.
function FRONT.settle(v, words)
	local F = FRONT
	local name = F.name
	F.owed = math.max(0, F.owed - math.max(0, math.floor(v)))
	if F.owed <= 0 then
		say(words .. " That covers what you owed " .. name .. ".")
		FRONT.clear()
	else
		say(words .. " You still owe " .. name .. " $" .. F.owed .. ".")
		FRONT.save()
	end
end
pcall(vise.events.on, "drug_lost", function(why)       -- drug_dealer.luau: you were killed (your stash is gone)
	if FRONT.hit ~= nil and tostring(why) == "killed" then
		FRONT.lost, FRONT.was = "killed", FRONT.held
	end
end)
pcall(vise.events.on, "drug_stash", function(text)      -- drug_dealer.luau: the grams on you, "Weed=12,Cocaine=139,..."
	local v = 0
	for name, g in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
		local k = table.find(CORNER_DRUGS, name)
		if k ~= nil then
			v += tonumber(g) * CORNER_PRICE[k]
		end
	end
	FRONT.held = v
end)
pcall(vise.events.on, "drug_front_took", function(text)
	FRONT.note = tostring(text)
end)
pcall(vise.events.on, "drug_front_end", function(text)
	FRONT.ended = tostring(text)
end)
-- Past the deadline: his men's moves, one at a time.
function FRONT.late(inv, ped)
	local F, C = FRONT, CONFIG.front
	if F.note ~= nil then        -- what his men found in your stashes
		local v, words = string.match(F.note, "^(%d+)|(.*)$")
		F.note = nil
		if v ~= nil and tonumber(v) > 0 then
			return FRONT.settle(tonumber(v), F.name .. "'s men hit your stash while you were out: " .. words .. " gone.")
		end
		F.next = F.age           -- nothing there to take: they come for you
	end
	if F.hit ~= nil then
		if F.lost ~= nil then    -- they got you: what you carried counts
			local v = F.was
			F.lost, F.hit, F.was, F.ended = nil, nil, 0, nil
			F.next = F.age + math.random(C.gap[1], C.gap[2])
			pcall(vise.events.emit, "drug_front_off", "")
			if v > 0 then
				FRONT.settle(v, F.name .. "'s shooters got you and took the drugs you had on you.")
			else
				say(F.name .. "'s shooters got you.")
			end
			if F.owed > 0 and inv ~= nil and cash(inv) > 0 then
				pay_for("fronttake", math.min(cash(inv), F.owed), inv, ped, false)
			end
		elseif F.ended ~= nil or F.age > F.hit + 150 then
			if F.ended == nil then
				pcall(vise.events.emit, "drug_front_off", "")
			end
			F.hit, F.ended = nil, nil
		end
		return
	end
	F.ended, F.lost = nil, nil
	if F.age < F.next then
		return
	end
	F.next = F.age + math.random(C.gap[1], C.gap[2])
	F.turn += 1
	FRONT.save()
	if F.turn % 2 == 1 then      -- a corner, else a stash, that you are not at
		for _, c in CORNERS do
			if not c.near and (c.cash > 0 or c.sum > 0) then
				local v = c.cash + c.worth
				return FRONT.settle(v, F.name .. "'s men cleaned out one of your corners: " .. corner_lose(c) .. " gone.")
			end
		end
		pcall(vise.events.emit, "drug_heat", "front|" .. F.owed .. "|" .. table.concat(CORNER_PRICE, ","))
		return
	end
	F.hit = F.age
	pcall(vise.events.emit, "drug_front_hit", (string.gsub(F.name, "|", "")) .. "|" .. table.concat(C.models, ","))
	say(F.name .. ": you were told. My people are on their way to you.")
end
-- Once a second: the game's clock is counted, he warns you, and past the deadline his men move.
function FRONT.step(inv, ped)
	local F, C = FRONT, CONFIG.front
	if type(C) ~= "table" or C.enabled ~= true or F.owed <= 0 then
		F.last = nil
		return
	end
	local h, m = clock("GET_CLOCK_HOURS"), clock("GET_CLOCK_MINUTES")
	if h == nil or m == nil then
		return
	end
	local now = h * 60 + m
	local d = F.last ~= nil and (now - F.last) % 1440 or 0
	F.last = now
	if d > 0 and d <= 720 then       -- (a bigger jump is a load or a set clock, not time gone by)
		F.age += d
		F.unsaved += d
		F.news = true
	end
	if tick < 900 or (DM_ok and DMAP.mission()) then
		return      -- just loaded, or a story mission: nothing is said or done
	end
	local left_m = C.minutes - F.age
	if left_m > 0 then
		local k = 0
		for j, at in C.warn do
			k = left_m <= at and j or k
		end
		if k > F.warned then
			F.warned = k
			say(k < #C.warn and (F.name .. ": don't forget what you owe me. $" .. F.owed .. ", " .. FRONT.span(left_m) .. " left.")
				or (F.name .. ": " .. FRONT.span(left_m) .. " left to bring me my $" .. F.owed .. ". Last warning."))
			FRONT.save()
		end
	else
		if F.warned <= #C.warn then
			F.warned = #C.warn + 1
			F.next = F.age + C.first
			say(F.name .. ": time's up. You owe me $" .. F.owed .. ". My people will take it back, one way or another.")
			FRONT.save()
		end
		FRONT.late(inv, ped)
	end
	if F.unsaved >= 30 then
		FRONT.save()
	end
end
FRONT.load()
if AR_ok then      -- set 237
	AR_ok = select(2, pcall(AR.init, { CONFIG = CONFIG, FRONT = FRONT, COOL = COOL, STOCK = STOCK, say = say, sv_get = CONFIG.sv_get,
		sv_set = CONFIG.sv_set, clock = clock, quantity = quantity, price_of = price_of, sold_here = sold_here, amount = amount,
		pay_for = pay_for, plug = function() return PLUG, placed and near end, tier = function() return CORNER.tier end,
		tick = function() return tick end, mission = function() return DM_ok and DMAP.mission() end,
		busy = function() return op ~= nil or pay ~= nil end })) == true
end

local function act_on(inv, ped)
	local act, i, n = string.match(want, "^p|(%a+)|?(%d*)|?(%d*)")
	want = nil
	i = tonumber(i)
	if act == "place" then
		place(ped)
	elseif act == "way" then
		waypoint()
	elseif act == "buy" and i ~= nil and STOCK[i] ~= nil then
		-- set 217: an amount that fills no whole item of the game goes as Crack does (cash, then grams)
		local m = math.max(1, math.min(math.clamp(tonumber(n) or 1, 1, 1000), left[i] or 1))
		if STOCK[i].hash == nil or m * (STOCK[i].u or CONFIG.unit_grams) < (STOCK[i].g or CONFIG.unit_grams) then        -- set 206: Crack
			buy_crack(i, m, inv, ped)
		else
			buy(i, m, inv, ped)
		end
	elseif act == "front" and i ~= nil and STOCK[i] ~= nil then      -- set 210
		FRONT.take(i, math.clamp(tonumber(n) or 1, 1, 1000), inv, ped)
	elseif act == "payback" then
		FRONT.pay(inv, ped)
	elseif AR_ok and AR.act(act, inv, ped) then      -- set 237: "lawpay", "reup"; no retainer while a case is open
	elseif act == "lawyer" and type(CONFIG.cool) == "table" and COOL.known then
		lawyer(inv, ped)
	elseif act == "npay" and i ~= nil then      -- set 237 ("burner"): a new phone, from BuckMe as what else the app buys
		pay_quiet = false
		pay_for("burner", i, inv, ped, true)
		if pay == nil or pay.what ~= "burner" then
			pcall(vise.events.emit, "drug_burner_paid", "0")
		end
	elseif (act == "tpay" or act == "cpay" or act == "bpay" or act == "wpay" or act == "kpay" or act == "gpay" or act == "lpay") and i ~= nil then
		pay_quiet = act == "wpay"      -- set 157: a worker's restock, from BuckMe, refused without a word
		act = act == "wpay" and "bpay" or act     -- set 121: a trap house, paid like the lawyer; set 128: cooking supplies
		-- set 180 ("everything should be paid through buckme on the trap app such as buying dealer
		-- tips"): the app's dealer tip ("kpay") and truces ("gpay") from BuckMe too
		local what = act == "tpay" and "trap" or act == "kpay" and "tip" or act == "gpay" and "truce" or act == "lpay" and "ptip" or "cook"
		pay_for(what, i, inv, ped, act ~= "cpay")      -- set 149: what the app buys (a trap house, "bpay" a worker) comes from BuckMe
		if pay == nil or pay.what ~= what then
			pcall(vise.events.emit, "drug_" .. what .. "_paid", "0")
		end
	elseif type(CONFIG.corner) == "table" and (act == "hire" or act == "corner" or act == "collect" or act == "stock" or act == "close" or act == "upa" or act == "upb" or act == "upc") then
		corner_act(act, inv, ped)
	elseif act == "aside" then
		pcall(vise.events.emit, "drug_aside_bank", "1")   -- set 107: drug_dropoff.luau sends it
	elseif act == "crew" and GUARD.at == "turf" then     -- set 177: recruit one of your gang's men
		if i == 2 then
			if down(0x9F) then
				vise.log("drug_dealer: CUST R")
				say("He's off your turf for good. Somebody else hangs out in his place.")
			else
				say("Swapping a man out works after the game is started again (the helper plugin is new).")
			end
		elseif GUARD.n >= 5 then
			say("You have all the men you can take with you: " .. GUARD.n .. ".")
		else
			for k = 1, 5 do
				if not GUARD.on[k] then
					GUARD.on[k], GUARD.free[k], GUARD.day, GUARD.ask = true, true, GUARD.day or day, tick + 86
					guard_save()
					vise.log("drug_dealer: CUST U " .. k)
					vise.log("drug_dealer: CUST J " .. k)
					say("He's rolling with you. Your own gang: no fee, no wage.")
					break
				end
			end
		end
	elseif act == "crew" and GUARD.at ~= nil and table.find(CORNERS, GUARD.at) then
		local G = CONFIG.guard
		if i == 1 then
			if GUARD.n >= (G.count[CORNER.tier] or 0) then
				say("You have all the bodyguards you can take: " .. GUARD.n .. ".")
			else
				pay_for("guard", G.fee, inv, ped)
			end
		elseif i == 4 then      -- set 80: the helper plugin puts somebody else there, and he is not picked again
			if down(0x9F) then
				vise.log("drug_dealer: CUST R")
				say("He is off your corner for good. Somebody else takes his place.")
			else
				say("Swapping a man out works after the game is started again (the helper plugin is new).")
			end
		elseif CORNER.at ~= GUARD.at then
			say("Step up to the corner first.")
		else
			corner_act(i == 2 and "stock" or "collect", inv, ped)
		end
	elseif act == "guards" and GUARD.n > 0 then     -- set 96: one pick ("a follower i cant get rid of")
		GUARD.home("Your bodyguard" .. (GUARD.n > 1 and "s are" or " is") .. " off the clock and walking off. Hire again from the crew of a corner.")
	end
end

vise.on_tick(function()
	CONFIG.sv_step()      -- set 220: one waiting save a tick
	if not CONFIG.enabled then
		return
	end
	tick += 1
	-- set 189z: where the Plug stands, so drug_orders.luau puts no customer on him
	if tick % 430 == 17 and CONFIG.home ~= "" then
		local hx, hy = string.match(CONFIG.home, "^%s*([-%d%.]+)%s*,%s*([-%d%.]+)")
		if hx then
			pcall(vise.events.emit, "drug_plug_spots", "a|" .. hx .. "," .. hy)
		end
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		return
	end
	plug_stay(ped)      -- set 218
	if plug_next ~= nil then
		plug_switch()
	end
	upkeep(ped)
	if tick == 300 and have_pos then        -- set 77: once a load, for the log
		indoors(ped, "you stand")
	end
	deal_look()
	local inv = inventory_of(ped)
	if op ~= nil and inv ~= nil and tick % 3 == 0 then
		step(inv, ped)
	end
	report(inv, ped)
	if pay ~= nil and inv ~= nil and tick % 3 == 1 then
		pay_step(inv, ped)
	end
	if tick % 43 == 17 and type(CONFIG.cool) == "table" then
		cool_step()
	elseif tick == 30 then
		pcall(vise.events.emit, "drug_ui", "ask")     -- the heat and the kitchen's stash, for this script
	end
	if type(CONFIG.corner) == "table" then
		corner_step()
		if type(CONFIG.guard) == "table" then
			guard_step(inv, ped)
		end
	end
	if (pay ~= nil or op ~= nil) and tick % 40 == 0 then
		pcall(vise.events.emit, "drug_cash_hold", "")
	end
	if tick % 30 == 11 then
		FRONT.step(inv, ped)      -- set 210
	end
	if AR_ok and tick % 30 == 19 then
		AR.step(inv, ped)      -- set 237
	end
	if want ~= nil then
		act_on(inv, ped)
	end
	if dirty or stock_news or FRONT.news then
		tell()
	end
end)
