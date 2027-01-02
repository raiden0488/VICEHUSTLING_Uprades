-- Drug Dealer: the drop-off (VISE Luau script, GTA VI 1.0.2.1).
--
-- The drop-off: orders, customers, the hand-over, money put aside (the turf: lib\drug_turf.luau).
-- Cash and peds are the helper plugin's job (drug-inv.asi, asked through vise.log lines);
-- the events shared with the other scripts are listed in drug_orders.luau.
--
-- Edit CONFIG below and save: the file reloads live (an order under way is dropped).

local CONFIG = {
	enabled = true,
	key_yes = 0x59,          -- Y (Windows virtual-key codes)
	key_no = 0x4E,           -- N
	delivery_seconds = 360,      -- how long a customer waits at the drop-off
	handover_range = 6.0,        -- metres from the drop-off that count as "there"
	customer_ped = true,         -- a customer stands at the drop-off (needs drug-inv.asi 0.5)
	customer_range = 120.0,      -- he appears when you are this close
	settle_seconds = 10,         -- but after a teleport only this much later: the game is still
								 -- loading the place, and a customer made right then closed it
	cust_off = 0x99,             -- the helper plugin's "no customer will be made" (0 = not asked)
	car = true,                  -- stop a car near him and he gets in (needs drug-inv.asi 0.9)
	car_range = 15.0,            -- how near the car has to stop, in metres
	-- With the customer in your car: car_aim held (0xC9, the left trigger) and car_sell pressed
	-- (0xC6, Triangle / Y) hands over. 0 for car_sell = only the quick button and the menu.
	-- While the trigger is held with him in the car, car_hold (the helper plugin's 0xDA) keeps
	-- the game's own controls still, or Triangle would have you get out. 0 = they stay on.
	car_aim = 0xC9,
	car_sell = 0xC6,
	car_hold = 0xDA,
	-- Selling by locking on. The helper plugin answers these two key codes: lock_alive is "down"
	-- while it can tell a lock-on; lock_key, asked while you stand with the customer, puts the
	-- prompt on him while you are locked on and is "down" once when you press it. 0 = the old way.
	lock_key = 0x97,
	lock_customer = true,        -- set 56: back on ("it should be l2 triangle"); set 48: false = the customer is not sold to by locking on (a
								 -- floating prompt over him does it: drug_orders.luau); the Plug's lock-on stays
	lock_alive = 0x98,
	-- The prompt, as the plugin takes it: the game's name for the button (09a92b8b is
	-- input_interact_lockon_y, Triangle / Y while locked on; the game wants the hash of the
	-- name in small letters), its press mode, the prompt attributes switched on (hex mask: 14
	-- active beside other prompts, 17 and 18 no group needed), and its text (14 letters at most).
	lock_prompt = "09a92b8b 1 64000 Sell",
	-- More of it, for trying out where the prompt shows: its type (the game's ePromptType, 0 to
	-- 18; -1 leaves it), its priority (-1 leaves it), and 1 to tie it to the customer.
	lock_options = "-1 -1 0",
	buckme_cut = 10,             -- FORK CHANGE: percent BuckMe keeps of the cash you send it (switched on and off in the TRAP app)
	ticks_per_second = 43,       -- roughly; it follows the game's frame rate
	-- Set 65: undercover police. The hotter you are (drug_dealer.luau's heat), the more often a
	-- customer is an officer: sell to one and the drugs are gone, no money, and the game's
	-- wanted stars are on you. Regulars are never police.
	-- Set 70 ("for undercovers there should be no warning"): nothing gives an officer away any
	-- more. undercover_tell and nervous are 0; numbers above 0 bring the "something is off"
	-- message back (of 100 officers / of 100 real customers from HOT up).
	undercover = { 0, 4, 10, 20 },   -- of 100 orders, by heat: COLD, WARM, HOT, BURNING; {} = never
	undercover_loyal = 3,        -- a customer of this loyalty or more (the app's LINE page) is never police
	undercover_tell = 0,         -- of 100 officers, how many give themselves away
	nervous = 0,                 -- of 100 real customers, how many look shifty too, from HOT up
	tell_range = 25,             -- metres from the spot at which you notice
	-- Set 66: stop and search. From this heat level up (3 = HOT) this script looks, about once
	-- a second while you are on foot, whether the person nearest to you within police_range
	-- metres is a police officer, and tells drug_dealer.luau ("drug_police"), which does the rest.
	search_from = 3,
	police_range = 9.0,
	-- Set 200 ("select on the app post up and it lets customers come to you"): a walk-up order
	-- (drug_orders.luau says "drug_job_walk" just before the order). Its customer is made at the
	-- order's spot, a little way off, and walks up to you (the helper plugin's "CUST u"); there
	-- is no waypoint and no marker. He counts as "there" within walk_near metres of you.
	walk_stop = 1.6,             -- metres in front of you where he is sent
	walk_pace = 1.0,             -- 1 = a walk
	walk_hurry = 1.4,            -- FORK CHANGE (was 2.0, a jog): his pace once he has fallen behind
	walk_near = 4.5,             -- metres between you and him that count as "there"
	walk_seconds = 160,          -- FORK CHANGE (was 100: he comes from further off now): how long he keeps at it before he gives up
	-- "make it so that undercovers can come up": of 100 walk-ups, how many are officers, by
	-- heat (COLD, WARM, HOT, BURNING). A little over the orders' own odds: you stand in the open.
	-- Customers on your line of loyalty undercover_loyal or more are never police, as before.
	walk_undercover = { 3, 7, 13, 22 },
	-- Set 203 ("the undercover cop walks off and doesnt try to arrest me"): sold to, the officer
	-- stays and is given the game's own arrest task on you (TASK::TASK_ARREST_PED: him, you; read
	-- from the game's code, two handles). drug_dealer.luau puts one star on you for that time, so
	-- the game's police are after an arrest too; the full stars come after it. He lets go after
	-- arrest_seconds, or once you are arrest_far metres off, arrested or dead. Told up to
	-- arrest_tries times, four seconds apart, while the game does not show him arresting; after
	-- that he runs after you instead. arrest = false: he walks off, as before.
	arrest = true, arrest_seconds = 30, arrest_far = 70, arrest_tries = 3,
	-- Set 207 ("if a undercover cop gets you and you knock them out or kill them and loot them you
	-- can get your drugs back"): the officer carries what he took off you. Put him down (dead or
	-- knocked out) and loot him the game's own way: the grams are yours again. He is watched for
	-- loot_watch seconds after the sale; down, he waits loot_seconds to be looted (no new customer
	-- comes meanwhile); loot_far metres off and it is over. loot_back = false: gone for good.
	loot_back = true, loot_watch = 300, loot_seconds = 180, loot_far = 80,
	-- Set 208 ("undercover cops should drag you out the car and arrest you"): sold to in your car,
	-- the officer gets out of his seat, comes round to your door and gets in at the driver's seat:
	-- the game's own way of pulling you out (its get-in through a taken seat; seen when customers
	-- were sent through your door). Out of the car, he arrests you as on foot. arrest_pulls: how
	-- often he is sent to your door, arrest_pull_gap seconds apart. arrest_car = false: he walks
	-- off, as before.
	arrest_car = true, arrest_pulls = 3, arrest_pull_gap = 8,
	-- Set 236 ("I want to add border checks at the toll zones on the motorways"): lib\drug_border.luau.
	-- Drive a vehicle into a toll plaza and the police there may wave you over. Of 100 drives in:
	-- base, plus carry_add by the grams on you (under carry_under[1], [2], [3]; the last for more
	-- still), plus heat_add by heat (COLD, WARM, HOT, BURNING), most at the most. Stop (stop_speed
	-- m/s or slower for stop_seconds, or get out) and you are searched: clean, you go on; carrying,
	-- all of it is taken and you are busted as by an undercover officer. Leave the plaza by
	-- run_metres or do not stop within decide_seconds and you ran it: run_stars on you (run_stars_clean
	-- with nothing on you), run_heat heat, your drugs kept. A toll that checked you leaves you alone
	-- for again_seconds, one that let you pass for pass_seconds, and after any check no toll checks
	-- for gap_seconds. on = false: nothing of this runs.
	-- Set 240 ("The tolls don't work. I don't get a check. And there's no one at the border"):
	-- * the odds: carrying anything, 85 to 100 of 100 (the 6 to 80 of set 236 let a drive through
	--   with 448 g pass unchecked); clean, 35 of 100 COLD up to 65 BURNING.
	-- * officers: `officers` (0 to 3) police officers of officer_models and, with car = true, a
	--   car_model car stand at the toll while you drive within post_metres of it; taken away once
	--   you are post_leave metres off. Stopped for a check, the one nearest walks up to your car and
	--   you are searched once he is within search_metres (or after search_wait seconds). They do
	--   nothing to you unless you run or they find drugs (then the stars, as before).
	-- * near_log: the log's "near" / "left" lines for any toll you come this close to.
	-- zones: name, x, y, z, radius in metres, height window (0 = any; else only within this many
	-- metres of z, for a toll on a road above others). The places are the game's own toll buildings
	-- in levels.rpf (their map placements, read in set 240); where no toll building was found, the
	-- middle of the game's spawn area for that toll's booth staff (set 236). z is the ground there.
	border = {
		on = true,
		base = 35, carry_under = { 28, 250, 1000 }, carry_add = { 50, 55, 60, 65 }, heat_add = { 0, 10, 20, 30 }, most = 100,
		stop_speed = 1.5, stop_seconds = 2, decide_seconds = 25, run_metres = 40,
		search_metres = 4.5, search_wait = 12,
		run_stars = 2, run_stars_clean = 1, run_heat = 10,
		again_seconds = 300, pass_seconds = 180, gap_seconds = 120,
		near_log = 300,
		officers = 2, officer_models = { "95b5ea049863cc93", "c3710a826b814ad4", "59d92c7037b22b6b" },   -- Leonida County patrol (M, F), Leonida Keys patrol (M)
		car = true, car_model = "0bb9fdefc4bde3db",      -- Brute Police Riot (a police vehicle by its own model)
		post_metres = 250, post_leave = 350,
		zones = {
			{ "DS 18", -894.47, -1635.14, 6.0, 70, 0 },          -- ds_18_tollbooth (attendants' area -894.05 -1635.06)
			{ "Marina", -2483.75, -3961.38, 7.1, 80, 0 },        -- ma_mar_01_toll (attendants' area -2484.83 -3962.87)
			{ "SS 03 freeway", -1918.51, 254.04, 22.0, 60, 10 },  -- ss_fw_03_toll_gantry, over the freeway (z 25.2)
			{ "SS 03 east", -1861.15, 58.42, 2.35, 90, 0 },      -- SS_03_TOLL_BOOTH_ATTENDANT_1's area
			{ "SS 03 west", -1973.71, 177.60, 7.83, 90, 0 },     -- SS_03_TOLL_BOOTH_ATTENDANT_2's area
			{ "SS 38 north", -1749.75, -619.42, 1.06, 90, 0 },   -- SS_38_TOLL_BOOTH_ATTENDANT_1's area
			{ "SS 38 south", -1750.64, -751.29, 2.00, 90, 0 },   -- SS_38_TOLL_BOOTH_ATTENDANT_2's area
			{ "bridge", 116.43, 1142.94, 0, 100, 0 },            -- VI_17_BRIDGE_TOLL_BOOTH_GUARD_1-5's area (z unknown)
			{ "VI 10", 658.48, 360.65, 6.2, 60, 0 },             -- vi_10_entry_toll_01
			{ "north road", 723.87, 2976.90, 8.0, 60, 0 },       -- nb_road_tollbooth_01
		},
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

local TAG = "drug_dropoff: "
local ASK = "drug_dealer: "   -- what the helper plugin listens for
local COMPASS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }

if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; mod idle")
	return
end

local N = vise.native.call
local pack = nil      -- set 183: scripts\lib\drug_pack.luau, the package hand-over (loaded below)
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
local TPS = CONFIG.ticks_per_second

local tick = 0
local job = nil            -- { who, model, name, qty, price, x, y, z, left }
local pay = nil            -- { before = cash carried, wait, left = grams left after } while the plugin pays you
local job_note, stop_note, stash_text = nil, false, nil
local px, py, pz = 0, 0, 0
local at_spot, on_foot = false, true
local lock = false               -- the helper plugin tells lock-ons: on foot the sale is done that way
local customer_asked = -100000   -- the tick the customer's ped was last asked for
local blip = nil                 -- the drop-off's marker, when the game gave this script one
-- Another one: the customer hands you the money with the game's own hand-over (2 or 3 pick
-- its kind, 0 = none). Needs drug-inv.asi 0.11.
local HAND_OVER = 9
local last_d = nil               -- how far the drop-off was a tick ago: a jump is a teleport
-- The customer and your car, once he was called over: { veh, seat (nil = none free), at = the
-- tick he was called, seated, failed }.
local ride = nil
local released = false           -- a ped left over from before this load has been sent off
local want = nil                 -- what the menu asked for: "hand", "way" or "cancel"
local was_y, was_n = false, false
local was_tri = false            -- Triangle / Y last tick, with the customer in your car
local dirty = true               -- the screen scripts need telling

-- Handlers only take note; the tick does the work.
pcall(vise.events.on, "drug_job", function(text)
	job_note = text
end)
pcall(vise.events.on, "drug_job_model", function(text)      -- FORK CHANGE: he looks like the people there (drug_orders.luau)
	local who, model = string.match(tostring(text), "^(.-)|(%x+)$")
	if job ~= nil and job.who == who and #model == 16 and customer_asked < 0 then
		job.model = model
	end
end)
local walk_note = false          -- set 200: the order that comes next is a walk-up
local taken = nil                  -- set 207: the officer who has your drugs: { him, who, name, qty, t0, down, told }
local arrest = nil               -- set 203: the officer you sold to: { who, x, y, z, him, t0, tries, sent, on, chase }
pcall(vise.events.on, "drug_job_walk", function(text)
	-- FORK CHANGE: a passer-by's handle (32 hex digits) when he is a real one from around you
	walk_note = type(text) == "string" and #text == 32 and text or true
end)
local STREET = select(2, pcall(require, "drug_street"))      -- FORK CHANGE: real passers-by as customers
if type(STREET) ~= "table" then
	vise.log(TAG .. "no real passers-by: scripts\\lib\\drug_street.luau " .. tostring(STREET))
	STREET = nil
end
if STREET then      -- FORK CHANGE: a passer-by who robs you (lib\drug_stickup.luau); set up further down
	local ok, m = pcall(require, "drug_stickup")
	STREET.rob = ok and type(m) == "table" and m or nil
	if not STREET.rob then
		vise.log(TAG .. "nobody robs you: scripts\\lib\\drug_stickup.luau " .. tostring(m))
	end
	STREET.rob_pct = 0
	pcall(vise.events.on, "drug_job_rob", function(text)
		STREET.rob_pct = tonumber(text) or 0
	end)
end
if STREET then      -- FORK CHANGE: customers in cars (lib\drug_driveup.luau)
	local ok, m = pcall(require, "drug_driveup")
	STREET.car = ok and type(m) == "table" and m or nil
	if not STREET.car then
		vise.log(TAG .. "no customers in cars: scripts\\lib\\drug_driveup.luau " .. tostring(m))
	end
end
-- Set 57: a big deal (he has guards): he stays with them at the spot, not called to your car.
local guarded = false
pcall(vise.events.on, "drug_job_guards", function(text)
	guarded = text ~= "0"
end)
pcall(vise.events.on, "drug_job_stop", function(text)
	-- "later": drug_orders.luau put the order back on its list (you went to another one).
	stop_note = text == "later" and "later" or true
end)
pcall(vise.events.on, "drug_stash", function(text)
	stash_text = text
end)
pcall(vise.events.on, "drug_cmd", function(text)
	if text == "d|cut" then            -- FORK CHANGE: BuckMe's cut on or off
		CONFIG.cut_flip()
	elseif type(text) == "string" and string.sub(text, 1, 2) == "d|" then
		want = string.sub(text, 3)
	end
end)
pcall(vise.events.on, "drug_ui", function(text)
	if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
		dirty = true
	end
end)

local function say(text)
	vise.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

-- ---- Undercover police (set 65) -----------------------------------------------------------
-- cop.heat: the heat's level 1-4 ("H|<heat>|<level>|..."); cop.line: drug_orders.luau's line
-- ("L|<count>|<name>:<loyalty>:...", for who is a regular); cop.next: the admin menu asked for one.
local cop = { heat = 1, line = "", next = false, said = false }
local TELLS = { "%s keeps looking over at a parked car.", "%s looks too clean for this corner.", "%s won't look at you and talks too loud." }
pcall(vise.events.on, "drug_state", function(text)
	if type(text) == "string" then
		local k = string.sub(text, 1, 2)
		if k == "H|" then
			cop.heat = tonumber(string.match(text, "^H|%d+|(%d)")) or 1
		elseif k == "L|" then
			cop.line = text
		end
	end
end)
pcall(vise.events.on, "drug_job_risk", function(text)       -- set 237 (risk): drug_orders.luau weighed the order that comes next
	cop.risk = tonumber(text)
end)
pcall(vise.events.on, "drug_admin", function(text)
	if text == "cop" then
		cop.next, cop.said = true, false
	end
end)
-- The game's patrol, dispatch, bike, beach, airport and boat officers, by model key
-- (menyooStuff\names.json): no call the game has not already answered is needed to know one.
local POLICE = " 027e03fe868f7130 02db487381e8c063 04a809e3ac04cbc5 0919d05fdcaf3819 0956ba27f24bbcb1 0baf7d0d002f6ffe 104fc936332e200b 14d45c85ef35f23e "
	.. "16073856c0bac7f1 19bb042a267e2a4f 1a9f44711fcc6bce 1d37423fbf83f041 1dbef8dde258d670 201899b2a249f0fc 2078e097d8983d22 21ada89b44b3b02c "
	.. "22e42094ed6623d4 2521655e94e6119f 291d791ac94a7815 2b13d818f3e5e50d 2b5d69dd7dec6241 2e713f3a837dde71 3242bde393884576 350eec4e368cd615 "
	.. "3544d53f5e91b166 36cb5213a45139f9 3b070ee77eacce7e 3bb4bb9607ae1c3f 3fe601453841b7c1 40b1153dd19cb3bd 40f1169ccd744a82 420981563abb7f00 "
	.. "48fa43a3052a9f80 4f0306372e5cb13c 51e85dcde2e476a1 59d92c7037b22b6b 5e3ea50245dd7619 5eaa8db4e0d4c9eb 5f3ce8b799b5fdbd 68d3b7254cb437f4 "
	.. "6b3726ae056e0a24 72c8f87830f72363 72ead83e260c5ace 76a541ab1fd878b1 771f3f79d38015c0 7b01df1013d9f4d7 83d0a21e7ffbcd25 8b7c3775d51ad4d4 "
	.. "8d0ab576048238d2 8dd19707ad86545d 905a787467808668 94158a5f6b0c450a 94d07ef2a436a0d3 95b5ea049863cc93 98de1b2a94c0e721 9a48388b0ad1e29f "
	.. "9df406f147147eed 9fe46b49f4d9a5ea a91b05ecad039f4c abf1e9208e7f21ea b16cfc6294dbbbdc b626fc185e068812 b647837703bbc0bb b6cc503e51e60839 "
	.. "bb5f3e457c416d71 bc5f27fd146c4dc7 bd638a89425a3a0e bfd119ed676ed92e c3710a826b814ad4 c98208540e810aba ca1803977eebcb17 cd43f95909c75ebe "
	.. "cd467d8b83531447 cd6de0990eee91c2 d65ce02a47b24b92 d7514b926f90f07d d76b8c486afe330f d958ff6a147a4dfc daac0ef73e8c7ce7 dff477347fac5072 "
	.. "e0d227a44387b3e9 e91a0b195db4537f eaf0f93068c22048 ed75019ec9f6e151 ef6b3ffb9c2fc569 f9f15f93b83ee75d fb38739e1536b27f fcd7e3a6de7a1ca3 "
local police_said = -100000
local function police_look()
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		return
	end
	local okf, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not okf or foot ~= true or not okc or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return
	end
	local out = buffer.create(16)
	local okn, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, CONFIG.police_range,
		true, true, out, false, true, true, true)
	local h = buffer.tostring(out)
	if not okn or found ~= true or not vise.native.handle_valid(h) then
		return
	end
	local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	m = (okm and m ~= nil) and string.lower(string.gsub(tostring(m), "^0[xX]", "")) or ""
	m = string.rep("0", math.max(0, 16 - #m)) .. m
	if string.find(POLICE, " " .. m .. " ", 1, true) then
		pcall(vise.events.emit, "drug_police", "near")
		if tick - police_said > 30 * TPS then
			police_said = tick
			vise.log(TAG .. "police: an officer is next to you (model " .. m .. ")")
		end
	end
end

-- A stick-up, a trap (the helper plugin says so) or a big deal with guards: trouble enough.
local function trouble()
	local ok, risky = pcall(vise.input.is_key_down, 0x87)
	return guarded or (ok and risky == true)
end
-- Is this order's customer an officer? Decided when the order starts.
local function undercover(who, walk)
	if cop.next then
		cop.next = false
		return true
	end
	local loyalty = tonumber(string.match(cop.line, "[|,]" .. who .. ":(%d+)")) or 0
	local odds = walk and CONFIG.walk_undercover or CONFIG.undercover       -- set 200
	if cop.risk ~= nil then      -- set 237 (risk): the heat's odds times what you did (lib\drug_risk.luau); who he is is in it
		local f = cop.risk
		cop.risk = nil
		return math.random() * 100 < (odds[cop.heat] or 0) * f
	end
	return loyalty < CONFIG.undercover_loyal and math.random(100) <= (odds[cop.heat] or 0)
end

local function down(key)
	local ok, value = pcall(vise.input.is_key_down, key)
	return ok and value == true
end

local function hex(handle)
	return string.format("%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x", string.byte(handle, 1, 16))
end

local function compass(dx, dy)
	return COMPASS[math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1]
end

-- The cash you carry (item 7c407083), or nil when the game does not say.
local function cash_of(ped)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	-- The player's inventory number is a large negative one; only -1 and 0 mean "none".
	if not ok or type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local best = nil
	local ok2, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, 0x7c407083, false)
	if ok2 and type(n) == "number" and n >= 0 then
		best = n
	end
	ok2, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, 0x7c407083, true)
	if ok2 and type(n) == "number" and n >= 0 and (best == nil or n > best) then
		best = n
	end
	return best
end

-- The way to the drop-off: a marker on the map, one of the game's, made here, with the game's
-- dollar sign on it, and a path on the satnav, asked of the helper plugin with ROUT (0.15.1
-- on). Your map waypoint is never touched. If the game gives no marker, the plugin's plain
-- one is asked for, as before. A marker that is there is kept: made anew it flashes.
-- (Up to set 32 one of the game's routes for scripts was asked for too. The game drops such
-- a route after four seconds and, asked again, draws a red marker of its own over this one
-- each time: that was the icon turning red.)
-- (Two functions: as one it is of a size that costs this script a 32 KB page.)
local function unmark()
	if blip then
		local b = buffer.fromstring(string.pack("<i4", blip))
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then      -- set 109: the plugin takes it off (see drug-inv.asi 0.32)
			vise.log(ASK .. "UNBL " .. blip)
		end
		blip = nil
	end
end
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196c: the order marker's own picture
local function mark(on)
	if on and blip then
		return
	end
	unmark()
	local at = on and string.format(" %.2f %.2f %.2f", job.x, job.y, job.z) or " off"
	vise.log(ASK .. "ROUT 1" .. at)
	if on then
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
			DM_ok and DMAP.style("order", "blip_style_objective") or vise.joaat("blip_style_objective"), job.x, job.y, job.z)
		if ok and type(id) == "number" and id ~= 0 then
			blip, at = id, " off"
			if not (DM_ok and DMAP.own("order")) then
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_ambient_cash"), true)
			end
		end
	end
	vise.log(ASK .. "MARK 1" .. at)
end

-- The customer's ped is the helper plugin's job: S puts him at the drop-off (asked again
-- every few seconds, it keeps the one it has), W lets him walk away. The drop-off's marker
-- on the map goes with him.
-- Set 202 ("the customers waypoints arent workinh"): after a sale he leaves once the hand-over
-- is over, three seconds on (lib\drug_pack.luau calls this then, with nothing). By then the
-- next order may be under way, and its waypoint and marker were taken off here. Now they stay:
-- only `now` (the order just ended, or this script just loaded) clears them.
local function customer_leave(now)
	if CONFIG.customer_ped and arrest == nil then        -- (set 203: an officer arresting you stays)
		vise.log(ASK .. "CUST W")
	end
	if not now and job ~= nil then
		vise.log(TAG .. "the last customer leaves; " .. job.who .. "'s order is under way: its waypoint stays")
		return
	end
	mark(false)
	customer_asked = -100000
end

-- (Several functions here are cut in two on purpose: a function's size decides which kind of
-- memory page it lands in, and a lone big one costs this script a 32 KB page of its 1 MiB.
-- mods/drug_dealer/offline-test/who.sh shows what costs what.)
-- Does the helper plugin tell lock-ons (it may have been swapped, or have given up)?
local function lock_look()
	local alive = CONFIG.lock_key ~= 0 and CONFIG.lock_customer == true and down(CONFIG.lock_alive)
	if alive ~= lock then
		lock, dirty = alive, true
	end
end

local function begin_job()
	lock_look()
	pay, ride = nil, nil
	at_spot, on_foot = false, true
	customer_asked, last_d = -100000, nil
	dirty = true
	unmark()                     -- set 202: the last order's marker, if its customer has not left yet
	mark(job.walk == nil)        -- set 200: a walk-up has no waypoint
	pcall(vise.events.emit, "drug_job_alive", "")
	pcall(vise.events.emit, "drug_stash_ask", "")
	if job.walk ~= nil then
		say(job.who .. " is coming over for " .. job.qty .. " g of " .. job.name .. ".")
	else
		say("Order taken: bring " .. job.qty .. " g of " .. job.name .. " to " .. job.who .. ". The waypoint is set.")
	end
	if CONFIG.customer_ped and CONFIG.cust_off ~= 0 and down(CONFIG.cust_off) then
		say("Nobody will be standing there: customers are switched off (bin\\vise.log says why). Hand over at the spot with Y or the menu.")
	end
end

local function start_job(text, walk)
	local who, model, name, qty, price, x, y, z = string.match(text, "^(.-)|(.-)|(.-)|(%d+)|(%d+)|([-%d.]+)|([-%d.]+)|([-%d.]+)$")
	x, y, z = tonumber(x), tonumber(y), tonumber(z)
	if who == nil or x == nil or y == nil or z == nil then
		vise.log(TAG .. "could not read the order: " .. text)
		pcall(vise.events.emit, "drug_job_done", "dropped")
		return
	end
	job = { who = who, model = model, name = name, qty = tonumber(qty), price = tonumber(price), x = x, y = y, z = z,
		left = (walk and CONFIG.walk_seconds or CONFIG.delivery_seconds) * TPS, cop = undercover(who, walk), told = false }
	job.all = CONFIG.delivery_seconds
	if not walk then      -- FORK CHANGE: customers live where you met them: a long drive gets more time
		local ok, m = pcall(require, "drug_regulars")
		local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")      -- (px, py are only kept while an order is on)
		local okc, mx, my = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b,b->v3", okm and me or "", true, false)
		local more = ok and type(m) == "table" and okm and okc and type(mx) == "number" and type(my) == "number"
			and math.floor(m.extra(math.sqrt((x - mx) ^ 2 + (y - my) ^ 2))) or 0
		if more > 0 then
			job.left += more * TPS
			job.all += more
			vise.log(TAG .. "a long way: " .. more .. " s more for it")
		end
	end
	if type(walk) == "string" then      -- FORK CHANGE: he is there already, and nobody else than he looks
		local him = STREET and STREET.unhex(walk)
		job.cop, job.told = false, true
		if him == nil then
			job = nil
			vise.log(TAG .. "walk-up: " .. who .. " is gone already")
			pcall(vise.events.emit, "drug_job_done", "dropped")
			return
		end
		job.walk = { t0 = tick, sent = -100000, stall = 0, stood = false, him = him, real = true, hx = x, hy = y, hz = z }
		if STREET.car and STREET.car.car(him) then
			job.walk.car = STREET.car.begin(him, px, py, pz, tick)
			if job.walk.car == nil then
				job = nil
				vise.log(TAG .. "drive-up: " .. who .. " can not pull over here")
				pcall(vise.events.emit, "drug_job_done", "dropped")
				return
			end
		else
			STREET.hold(him)
			if STREET.rob then
				job.walk.rob = STREET.rob.roll(who, STREET.rob_pct, x, y)
			end
		end
		vise.log(TAG .. string.format("walk-up: %s is a passer-by at %.1f %.1f %.1f", who, x, y, z))
	elseif walk then
		-- set 200: t0 when it began; him, hx hy hz his ped and where it is; sent when he was last
		-- told to walk up; far how far he was then; stall how often he had not come nearer
		job.walk = { t0 = tick, sent = -100000, stall = 0, stood = false }
		vise.log(TAG .. string.format("walk-up: %s is made at %.1f %.1f %.1f and sent over to you", who, x, y, z))
	end
	if not walk and CONFIG.SU and CONFIG.SU.begin(job) then      -- FORK CHANGE: a set-up (lib\drug_setup.luau)
		job.cop = false
	end
	if job.cop then
		vise.log(TAG .. "undercover: " .. who .. " is police (heat level " .. cop.heat .. ")")
	end
	if type(walk) ~= "string" then      -- FORK CHANGE: for the dirty cop's word (lib\drug_badge_help.luau); nothing is shown
		pcall(vise.events.emit, "drug_uc", who .. "|" .. (job.cop and 1 or 0) .. "|" .. (walk and 1 or 0))
	end
	begin_job()
end

-- result: "sold|dollars" or "dropped", for drug_orders.luau.
-- ---- Set 75: money your wallet cannot hold ------------------------------------------------
-- ("handing over in a car is bugged": the game's wallet holds $20,000. A sale into a full
-- wallet was refused and never finished; one into a nearly full wallet paid short.)
-- What does not fit is put aside (AS.n, saved) and asked of the helper plugin again whenever
-- the cash you carry has stood still for a second below the most the wallet was seen to
-- hold (AS.cap). Other scripts pay you through the event "drug_aside" ("<dollars>").
-- "drug_cash_hold" from a script that is taking a payment holds this back for three seconds;
-- "drug_cash_busy" ("1" / "0") tells the others while money is on its way to you;
-- "drug_aside_now" ("<dollars>") is what waits (the app's row, drug_plug.luau).
local AS = { n = 0, cap = 20000, wait = nil, last = -1, same = 0, hold = 0, next = 0, told = -1 }
do
	local ok, n = pcall(CONFIG.sv_get, "aside")
	local ok2, c = pcall(CONFIG.sv_get, "cap")
	AS.n = ok and math.max(0, math.floor(tonumber(n) or 0)) or 0
	-- set 117 ("it still goes over the 20000 limit"): the wallet holds $20,000 at most, whatever
	-- the game lets in (its own limit can be lifted, e.g. by a trainer), so the learned value never
	-- goes above it
	AS.cap = math.min(ok2 and tonumber(c) or 20000, 20000)
end
local function aside_busy(on)
	pcall(vise.events.emit, "drug_cash_busy", on and "1" or "0")
end
local function aside_save()
	pcall(CONFIG.sv_set, "aside", tostring(AS.n))
	pcall(CONFIG.sv_set, "cap", tostring(AS.cap))
	AS.told = -1
end
local function aside_add(n)
	AS.n += n
	aside_save()
	vise.log(TAG .. "$" .. n .. " put aside: $" .. AS.n .. " waits for room in your wallet")
end
pcall(vise.events.on, "drug_aside", function(text)
	local n = tonumber(string.match(tostring(text), "^(%d+)"))
	if n ~= nil and n > 0 then
		aside_add(n)
	end
end)
-- Set 107/108 (drug-inv.asi 0.31): the app's row sends what waits to BuckMe, the bank. The
-- plugin moves dollars from your wallet into the bank account with the game's own move (as
-- Menyoo's bank balance does); what was put aside then refills the wallet, and again, until
-- all of it is in the bank. Key code 0xE8 from the plugin: moved; 0x07: not.
local BANK = nil            -- { left = dollars still to move, moved, ask = { n, t } }
-- FORK CHANGE: when this is on, BuckMe keeps
-- CONFIG.buckme_cut percent of what you send. On until you switch it off in the TRAP app (below "Cash to BuckMe"; "d|cut"), saved.
local CUT = { on = select(2, pcall(CONFIG.sv_get, "buckme_cut")) ~= "off" }
function CUT.of(n)
	return CUT.on and math.floor(n * CONFIG.buckme_cut / 100 + 0.5) or 0
end
function CUT.tell()
	pcall(vise.events.emit, "drug_buckme_cut", CONFIG.buckme_cut .. "|" .. (CUT.on and "1" or "0"))
end
function CONFIG.cut_flip()
	CUT.on = not CUT.on
	pcall(CONFIG.sv_set, "buckme_cut", CUT.on and "on" or "off")
	say(CUT.on and "BuckMe keeps " .. CONFIG.buckme_cut .. "% of what you send now." or "BuckMe takes no cut now.")
	CUT.tell()
end
pcall(vise.events.on, "drug_aside_bank", function()
	if BANK ~= nil then
		say("Sending to BuckMe: $" .. BANK.left .. " to go.")
	else
		-- set 116: what is put aside (straight in), then the wallet's cash
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		local cash = ok and vise.native.handle_valid(ped) and cash_of(ped) or 0
		if AS.n + cash <= 0 then
			say("You have no cash to send.")
		else
			local all = AS.n + cash
			local fee = CUT.of(all)      -- FORK CHANGE: what the app keeps is taken last, from what is left over
			BANK = { left = all - fee, moved = 0, direct = AS.n > 0, all = all - fee, fee = fee }
			say(fee > 0 and "Sending $" .. all .. " to BuckMe: the app keeps $" .. fee .. " (" .. CONFIG.buckme_cut .. "%)."
				or "Sending $" .. all .. " to BuckMe.")
		end
	end
end)
local function bank_done(text)
	if BANK.moved > 0 then
		vise.log(TAG .. "$" .. BANK.moved .. " moved to BuckMe")
	end
	say(text)
	BANK = nil
	aside_busy(false)
end
-- FORK CHANGE: the app's cut of what did go in: from what is put aside, then from your wallet (the plugin's
-- "INV P", as the Plug is paid). True while it waits for the wallet; nothing went in = no cut.
function CUT.take(cash, ped)
	local B = BANK
	if B.due == nil then
		B.due = B.moved >= B.all and B.fee or math.min(B.fee, math.floor(B.fee * B.moved / math.max(1, B.all) + 0.5))
		B.kept = math.min(B.due, AS.n)
		if B.kept > 0 then
			AS.n -= B.kept
			aside_save()
		end
	end
	local rest = B.due - B.kept
	if B.cut_ask ~= nil then
		B.cut_ask.t += 1
		if cash < B.cut_ask.before then
			B.kept += math.min(rest, B.cut_ask.before - cash)
		elseif B.cut_ask.t <= 6 then
			return true
		else
			vise.log(TAG .. "BuckMe's cut: $" .. rest .. " was not taken from the wallet")
		end
		return false
	end
	if rest > 0 and cash > 0 then
		B.cut_ask = { before = cash, t = 0 }
		aside_busy(true)
		vise.log(ASK .. "INV P 7c407083 " .. math.min(rest, cash) .. " " .. hex(ped) .. " 0 " .. cash)
		return true
	end
	return false
end
function CUT.said()
	return BANK.kept > 0 and "$" .. BANK.moved .. " sent to BuckMe. The app kept $" .. BANK.kept .. "." or "$" .. BANK.moved .. " sent to BuckMe."
end
pcall(vise.events.on, "drug_cash_hold", function()
	AS.hold = tick + 130
end)
-- Once a second.
local function aside_step()
	if job ~= nil and blip and tick % 5 == 0 then     -- set 109: a marker gone with its game script is made again
		local ok, there = blip_there(blip)
		if ok and there == false then
			blip = nil
			mark(true)
		end
	end
	if AS.told ~= AS.n or AS.toldc ~= AS.last or tick % 430 == 30 then
		AS.told, AS.toldc = AS.n, AS.last
		pcall(vise.events.emit, "drug_aside_now", AS.n .. "|" .. math.max(0, AS.last or 0))
		CUT.tell()
	end
	local q = BANK and BANK.ask
	if q ~= nil then
		q.t += 1
		local moved, no = q.t >= 2 and down(0xE8), q.t >= 2 and down(0x07)
		if moved then
			BANK.left -= q.n
			BANK.moved += q.n
			BANK.ask = nil
			if q.direct then
				AS.n = math.max(0, AS.n - q.n)
				aside_save()
			end
			aside_busy(false)
		elseif q.direct and (no or q.t > 8) then
			-- set 115: the game took nothing straight from what waits: a wallet at a time instead
			BANK.direct, BANK.ask = false, nil
			aside_busy(false)
			vise.log(TAG .. "BuckMe took nothing straight away: a wallet at a time")
		elseif (no or q.t > 8) and BANK.moved > 0 then     -- FORK CHANGE: the cut first (of what went in), then it is said
			BANK.ask, BANK.full = nil, true
			aside_busy(false)
		elseif no or q.t > 8 then
			bank_done("BuckMe did not take it: it needs a balance above $0 and room to spare (vise.log's buckme lines say which). Your cash stays put aside.")
		else
			return
		end
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	local cash = ok and vise.native.handle_valid(ped) and cash_of(ped) or nil
	if cash == nil then
		return
	end
	local w = AS.wait
	if w ~= nil then
		if cash > w.before then
			local got = math.min(cash - w.before, AS.n)
			AS.n -= got
			if got < w.asked then
				AS.cap = math.min(cash, 20000)
			end
			AS.wait, AS.next = nil, tick + 130
			aside_save()
			aside_busy(false)
			vise.log(TAG .. "$" .. got .. " of what was put aside is in your wallet; $" .. AS.n .. " still waits")
		else
			w.t -= 1
			if w.t <= 0 then            -- refused (trouble at a drop-off, or no room after all)
				AS.wait, AS.next = nil, tick + 1300
				aside_busy(false)
			end
		end
		return
	end
	if cash ~= AS.last then
		AS.last, AS.same = cash, 0
	else
		AS.same += 1
	end
	if BANK ~= nil and BANK.ask == nil and w == nil then
		if BANK.left <= 0 or BANK.full then
			if BANK.due == nil and BANK.fee > 0 and (AS.same < 1 or pay ~= nil or tick < AS.hold) then
				return      -- FORK CHANGE: the wallet stands still first
			elseif CUT.take(cash, ped) then
				return
			end
			bank_done(BANK.full and "$" .. BANK.moved .. " went to BuckMe; the rest stays with you: BuckMe took no more (it may be full)."
				.. (BANK.kept > 0 and " The app kept $" .. BANK.kept .. "." or "") or CUT.said())
		elseif BANK.direct and pay == nil then
			-- set 115 ("it just adds 20000 cash and removes it then adds it again"): all that waits
			-- goes into BuckMe in one go (drug-inv.asi 0.38), not through the $20,000 wallet
			local n = math.min(BANK.left, AS.n)
			if n > 0 then
				BANK.ask = { n = n, t = 0, direct = true }
				aside_busy(true)
				vise.log(ASK .. "INV K 7c407083 " .. n .. " " .. hex(ped) .. " 0 1")
				return
			end
			BANK.direct = false     -- nothing more waits: the wallet's cash next
		elseif cash <= 0 and AS.n <= 0 then
			BANK.kept = 0
			bank_done(CUT.said())
		elseif cash > 0 and AS.same >= 1 and pay == nil and tick >= AS.hold then
			local n = math.min(BANK.left, cash)
			BANK.ask = { n = n, t = 0 }
			aside_busy(true)
			vise.log(ASK .. "INV K 7c407083 " .. n .. " " .. hex(ped) .. " 0")
			return
		end
	end
	if AS.n <= 0 or pay ~= nil or tick < AS.hold or tick < AS.next or AS.same < 1 or cash >= AS.cap or not down(0x86) or down(0x87) then
		return
	end
	local n = math.min(AS.n, AS.cap - cash)
	AS.wait = { before = cash, asked = n, t = 5 }
	aside_busy(true)
	vise.log(ASK .. "INV A 7c407083 " .. n .. " " .. hex(ped) .. " 0")
end

if STREET and STREET.rob then      -- FORK CHANGE
	STREET.rob.setup({ street = STREET, say = say, cash = cash_of, hex = hex, ask = ASK,
		save = function(t) CONFIG.sv_set("rob_back", t) end, load = function() return CONFIG.sv_get("rob_back") end })
end
local function end_job(result, text)
	if CONFIG.SU then      -- FORK CHANGE
		CONFIG.SU.ended(job, string.sub(tostring(result), 1, 4) == "sold")
	end
	local w = job ~= nil and job.walk or nil
	if w ~= nil and w.real then      -- FORK CHANGE: a passer-by goes his own way, after the hand-over
		local function leave()
			STREET.release(w.him)
		end
		STREET.sell_off()
		if w.car then
			STREET.car.leave(w.car, tick, result == "dropped")
		elseif w.robs then
			STREET.robbing = true      -- (lib\drug_stickup.luau has him now)
		elseif not (pack and pack.busy(leave)) then
			leave()
		end
	elseif not (pack and pack.busy(customer_leave)) then     -- set 183: he walks off once the hand-over is done
		customer_leave(true)
	end
	if STREET and STREET.car then      -- FORK CHANGE
		STREET.car.sell(false)
	end
	job, pay, ride = nil, nil, nil
	at_spot = false
	dirty = true
	pcall(vise.events.emit, "drug_job_done", result)
	if text then      -- FORK CHANGE
		say(text)
	end
end

-- Set 237 (customers on tick, "I get paid Friday"): lib\drug_tick.luau has all of it. Not there:
-- one line in the log; switched off there: nothing; either way everything is as it was.
do
	local ok, m = pcall(require, "drug_tick")
	if ok and type(m) == "table" and type(m.dropoff) == "function" then
		ok, m = pcall(m.dropoff, { say = say, done = end_job, pack = function() return pack end, where = function() return px, py, pz end })
	else
		ok = false
	end
	CONFIG.tk = ok and m or false
	if not ok then
		vise.log(TAG .. "no tick: scripts\\lib\\drug_tick.luau " .. tostring(m))
	end
end

-- Y, or the button.
-- At the spot and on foot, or the customer in your car? Says what is missing otherwise.
local function in_place()
	if ride ~= nil and not ride.failed then
		if not ride.seated then
			say(job.who .. " is still getting in.")
		end
		return ride.seated == true
	end
	if not at_spot and job.walk ~= nil then
		say(job.who .. " is not with you yet.")
		return false
	end
	if not at_spot then
		local dx, dy = job.x - px, job.y - py
		if dx * dx + dy * dy < 60 * 60 then
			say("Not there yet: " .. job.who .. " is " .. math.floor(math.sqrt(dx * dx + dy * dy)) .. " m " .. compass(dx, dy) .. " of you.")
		end
		return false
	end
	if not on_foot then
		say("Get out and walk up to " .. job.who .. ".")
		return false
	end
	return true
end

-- With the helper plugin telling lock-ons, a sale on foot is the game's way: hold the left
-- trigger on the customer and press the prompt. The pad's quick button (`quick`, from the menu
-- script) then only says how it is done.
local function lock_foot()
	return lock and at_spot and on_foot and (ride == nil or ride.failed) and not (CONFIG.SU and CONFIG.SU.block(job))      -- FORK CHANGE
end

local function hand_over(ped, quick)
	if pay ~= nil or not in_place() then
		return
	end
	if CONFIG.SU and CONFIG.SU.block(job) then      -- FORK CHANGE: he is still counting his money
		CONFIG.SU.ask()
		return
	end
	if quick and lock_foot() then
		say("Hold the left trigger on " .. job.who .. " and press Triangle (Y on an Xbox pad).")
		return
	end
	local have = type(stash_text) == "string" and tonumber(string.match(stash_text, job.name .. "=(%d+)")) or nil
	if have ~= nil and have < job.qty then
		say("You no longer have " .. job.qty .. " g of " .. job.name .. " in the stash. N cancels the order.")
		return
	end
	if job.cop and not trouble() then
		-- Set 65: sold to an officer. The grams go (drug_dealer.luau takes them, and brings the police).
		pcall(vise.events.emit, "drug_bust", job.name .. "=" .. job.qty)
		if CONFIG.arrest and CONFIG.customer_ped and on_foot and (ride == nil or ride.failed) then      -- set 203
			local w = job.walk
			arrest = { who = job.who, t0 = tick, tries = 0, sent = -100000, on = false, him = w ~= nil and w.him or nil,
				name = job.name, qty = job.qty,
				x = w ~= nil and (w.hx or px) or job.x, y = w ~= nil and (w.hy or py) or job.y, z = w ~= nil and (w.hz or pz) or job.z + 1.0 }
		elseif CONFIG.arrest and CONFIG.arrest_car and CONFIG.customer_ped and ride ~= nil and not ride.failed and ride.seated
			and ride.veh ~= nil then                 -- set 208: in your car: he pulls you out first
			arrest = { who = job.who, t0 = tick, tries = 0, sent = -100000, on = false, him = nil, name = job.name, qty = job.qty,
				x = px, y = py, z = pz, veh = ride.veh, seat = ride.seat, car = true, pulls = 0 }
		end
		end_job("dropped", job.who .. " is an undercover cop! The " .. job.qty .. " g of " .. job.name .. " are gone and you get nothing. "
			.. (arrest ~= nil and ((arrest.car and "You're under arrest: he pulls you out of the car." or "You're under arrest: give up or run.")
				.. (CONFIG.loot_back and " Put him down and loot him to take it back." or "")) or "Run."))
		return
	end
	if CONFIG.tk and CONFIG.tk.hand(job, ped, tick) then      -- set 237: he asks to pay later; pressed again, it is owed
		return
	end
	local cash = cash_of(ped)
	if cash == nil then
		say("Could not read your cash.")
		return
	elseif AS.wait ~= nil then          -- set 75: money put aside is on its way to you
		say("Counting your cash: one second.")
		return
	end
	-- One request only: asking twice could pay twice. (Set 75: a wallet that looks full is
	-- still asked, with a short wait: what does not arrive is put aside.)
	-- Set 117: only what fits under $20,000 is asked for; paying() puts the rest aside.
	local fit = math.max(0, math.min(job.price, AS.cap - cash))
	pay = { before = cash, wait = fit == 0 and 1 or 70, left = have ~= nil and have - job.qty or nil, none = fit == 0 }
	dirty = true
	aside_busy(true)
	if fit > 0 then
		vise.log(ASK .. "INV A 7c407083 " .. fit .. " " .. hex(ped) .. " 0")
	end
	-- Set 183: on foot, the package goes from your hand to his and his cash to yours.
	local packed = false
	if job.walk ~= nil and job.walk.car then      -- FORK CHANGE: through the window
		packed = STREET.car.deal(job.walk.car, ped, tick)
	elseif pack and on_foot and (ride == nil or ride.failed) then
		local sx, sy, sz, w = job.x, job.y, job.z, job.walk
		if w ~= nil then            -- set 200: he is where he walked to, not at his spot
			sx, sy, sz = w.hx or px, w.hy or py, (w.hz or pz) - 1.0
		end
		local okp, r = pcall(pack.start, ped, job.name, job.qty, job.price, px, py, pz, sx, sy, sz, w ~= nil and w.real and w.him or nil)      -- FORK CHANGE: him
		packed = okp and r == true
	end
	if HAND_OVER ~= 0 and not packed and not (job.walk ~= nil and job.walk.real) then
		vise.log(ASK .. "CUST H " .. hex(ped) .. " " .. HAND_OVER)
	end
	if pack and not packed and ride ~= nil and ride.seated then      -- set 189z21: in your car, the product in his hand
		-- FORK CHANGE: asked of the seat (the nearest person to you was not always him)
		local okh, him = pcall(N, "VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32,b->h", ride.veh, ride.seat or 0, false)
		him = okh and him ~= ped and vise.native.handle_valid(him) and him or nil
		pcall(pack.car, job.name, job.qty, px, py, pz, him)
	end
end

-- Watches your cash while the helper plugin pays you; the grams leave the stash when it arrives.
local function paying(ped)
	local cash = cash_of(ped)
	pay.wait -= 1
	-- Set 75: nothing arrived, though the helper plugin pays and there is no trouble: the wallet is full.
	local full = (pay.none or (pay.wait <= 0 and down(0x86) and not down(0x87))) and cash ~= nil and cash >= pay.before
	if cash ~= nil and (cash > pay.before or full) then
		local text = job.who .. " paid $" .. job.price .. " for " .. job.qty .. " g of " .. job.name .. "."
		local got = math.min(cash - pay.before, job.price)
		aside_busy(false)
		if got < job.price then
			aside_add(job.price - got)
			text ..= " Your wallet is full: $" .. (job.price - got) .. " is put aside and comes to you as you make room."
		end
		local ok, heard = pcall(vise.events.emit, "drug_sold", job.name .. "=" .. job.qty)
		if not ok or type(heard) ~= "number" or heard < 1 then
			text ..= " drug_dealer.luau is not running: the stash was not updated."
		elseif pay.left ~= nil then
			text ..= " " .. pay.left .. " g left in the stash."
		end
		pcall(vise.events.emit, "drug_sold_cash", tostring(job.price))     -- set 177: lib\drug_turf.luau pays more on your turf
		end_job("sold|" .. job.price, text)
		return
	end
	if pay.wait <= 0 then
		pay = nil
		dirty = true
		aside_busy(false)
		if pack then
			pcall(pack.stop)
		end
		say("The money did not arrive. Is bin\\plugins\\drug-inv.asi installed? (it loads when the game starts)")
	end
end

-- Set 242 ("The customers should walk through the car door"): standing on your side of the car he
-- first jogs round it (lib\drug_carside.luau), so the game's get-in takes his own door; the
-- plugin is told ("CUST V") once he is round. No module: told at once, as before.
local carside = nil
do
	local ok, make = pcall(require, "drug_carside")
	local ok2, c = false, nil
	if ok and type(make) == "function" then
		ok2, c = pcall(make, { call = N, valid = vise.native.handle_valid, log = function(s) vise.log(s) end })
	end
	carside = ok2 and type(c) == "table" and c or nil
	if not carside then
		vise.log(TAG .. "no walk round the car: scripts\\lib\\drug_carside.luau " .. tostring(ok2 and "gave nothing" or c or make))
	end
end

-- The car you sit in, once it stands still, and its first free passenger seat (0 is the one
-- next to the driver, 1 and 2 are in the back). No car, or still rolling: nothing.
local seat_told = false    -- the log says once a session what this car allows
local function free_seat(ped)
	local ok, veh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
	if not ok or not vise.native.handle_valid(veh) then
		return nil
	end
	local ok2, speed = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", veh)
	if not ok2 or type(speed) ~= "number" or speed > 1.0 then
		return nil
	end
	-- The back seats only in a car with four side doors (the game counts the bonnet and the
	-- boot too: six). In a two-door car the way to the back is through a front door, and a
	-- customer sent there pulled you out of your seat.
	local ok4, doors = pcall(N, "VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", veh)
	local last = (ok4 and type(doors) == "number" and doors >= 6) and 2 or 0
	if seat_told ~= veh then
		seat_told = veh
		vise.log(TAG .. "your car has " .. tostring(doors) .. " doors: " .. (last == 2 and "back seats used too" or "the front seat only"))
	end
	-- set 176w ("customers should smoothly get int the passanger side of the car"): the front
	-- passenger seat, else the back seat on the passenger side (2); never 1, behind you
	for _, seat in (last == 2 and { 0, 2 } or { 0 }) do
		local ok3, free = pcall(N, "VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", veh, seat)
		if ok3 and free == true then
			return veh, seat, last == 0
		end
	end
	return veh, nil
end

-- You stopped a car near the customer: he is called over.
local function call_over(ped)
	local veh, seat, two = free_seat(ped)
	if veh == nil then
		return
	end
	-- set 111: " 1" = a two-door car: the plugin (0.34) puts him in the seat once he is at the
	-- car, before the game's get-in can go through your door and pull you out
	ride = { veh = veh, seat = seat, at = tick, seated = false, failed = seat == nil, two = two and " 1" or " 0" }
	dirty = true
	if seat ~= nil and carside then          -- set 242: round the car first, when he stands on your side
		local w = job.walk
		local him = w ~= nil and w.him or carside.find(job.x, job.y, job.z + 1.0, ped)
		local okr, r, why = pcall(carside.start, veh, seat, him, tick, TPS)
		if okr and type(r) == "table" then
			ride.round = r
		else
			vise.log(TAG .. "to your car: " .. tostring(okr and why or r) .. ": he is sent to his door now")
		end
	end
	if seat ~= nil and ride.round == nil then
		vise.log(ASK .. "CUST V " .. hex(veh) .. " " .. seat .. ride.two)
	end
	say(seat and job.who .. " is coming over to your car." or "Your front seat is taken: get out and walk up to " .. job.who .. ".")
end

-- And watched until he sits in it. The helper plugin is asked again every few seconds: it only
-- acts once, and the customer may not have been there yet the first time.
local function watch_ride()
	if ride.round ~= nil then                -- set 242: still on his way round the car
		local okr, done = pcall(carside.step, ride.round, tick)
		if okr and done == false then
			return
		end
		ride.round, ride.at = nil, tick
		vise.log(ASK .. "CUST V " .. hex(ride.veh) .. " " .. ride.seat .. (ride.two or ""))
		return
	end
	local ok, free = pcall(N, "VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", ride.veh, ride.seat)
	if ok and free == false then
		ride.seated, ride.failed, dirty = true, false, true
		say(job.who .. " got in.")
		return
	end
	if (tick - ride.at) % 300 < 15 then
		vise.log(ASK .. "CUST V " .. hex(ride.veh) .. " " .. ride.seat .. (ride.two or ""))
	end
	if not ride.failed and tick - ride.at > 30 * TPS then
		ride.failed, dirty = true, true
		say(job.who .. " is not getting in: get out and walk up.")
	end
end

-- In a car near the customer (`d2` is the distance to him, squared)?
local function watch_car(ped, d2)
	if ride ~= nil then
		if ride.seat ~= nil and not ride.seated then
			watch_ride()
		end
	elseif not on_foot and CONFIG.car and CONFIG.customer_ped and customer_asked >= 0
		and d2 <= CONFIG.car_range * CONFIG.car_range then
		local okr, risky = pcall(vise.input.is_key_down, 0x87)     -- set 58: the plugin says a stick-up or a trap
		if guarded or (okr and risky == true) or (CONFIG.SU and CONFIG.SU.waits(job)) then      -- FORK CHANGE: SU
			-- set 57: "they shouldnt run to the car ... wait for me to go over if its a big deal";
			-- set 58: "the rival gang also it says they are coming to the car": nor robbers and traps
			ride = { veh = nil, seat = nil, at = tick, seated = false, failed = true }
			say(job.who .. (guarded and " waits with his guards" or " waits for you") .. ": get out and walk over to him.")
			return
		end
		call_over(ped)
	end
end

-- Once a tick while an order is under way.
-- Are you at the spot, on foot; and the customer, once you are near.
-- The customer's ped. Not right after a teleport (a jump in how far the spot is): he waits
-- until you have been there a while. Its own function: watch_spot must stay small.
local function ask_customer(d2)
	if pack and pack.running() then      -- set 183: the last one is still handing over
		return
	end
	if arrest ~= nil then                -- set 203: the officer is still on you: the next customer waits
		return
	end
	if taken ~= nil and taken.down ~= nil then      -- set 207: he lies there with your drugs: nobody takes his place yet
		return
	end
	if pack and d2 < 60 * 60 then        -- set 185: the hand-over's clips load while you walk up
		pcall(pack.warm, job.qty, job.name)
	end
	local d = math.sqrt(d2)
	if last_d ~= nil and math.abs(d - last_d) > 40 then
		customer_asked = tick + CONFIG.settle_seconds * TPS - 300
	end
	last_d = d
	if d2 < CONFIG.customer_range * CONFIG.customer_range and tick - customer_asked >= 300 then
		customer_asked = tick
		-- He faces the way you are coming from. The spot is on the ground; a ped's position is its middle.
		vise.log(ASK .. string.format("CUST S %.2f %.2f %.2f %.1f %s", job.x, job.y, job.z + 1.0,
			math.deg(math.atan2(job.x - px, py - job.y)) % 360, job.model))
	end
end

-- Set 65: walking up, you may notice something about the customer (once an order).
local function look_over()
	local dx, dy = job.x - px, job.y - py
	if job.told or dx * dx + dy * dy > CONFIG.tell_range * CONFIG.tell_range then
		return
	end
	job.told = true
	if trouble() then
		job.cop = false
	elseif math.random(100) <= (job.cop and CONFIG.undercover_tell or (cop.heat >= 3 and CONFIG.nervous or 0)) then
		job.said = true
		say(string.format(TELLS[math.random(#TELLS)], job.who) .. " Something is off: sell, or cancel the order and walk away.")
	end
end

local function watch_spot(ped)
	local dx, dy = job.x - px, job.y - py
	local d2 = dx * dx + dy * dy
	local there = d2 <= CONFIG.handover_range * CONFIG.handover_range and math.abs(pz - job.z) < 5
	if there ~= at_spot then
		at_spot, dirty = there, true
	end
	if d2 < 30 * 30 then
		local ok, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
		local walking = not ok or foot ~= false
		if walking ~= on_foot then
			on_foot, dirty = walking, true
		end
		watch_car(ped, d2)
	end
	if CONFIG.customer_ped then
		ask_customer(d2)
	end
end

-- ---- Set 200: a walk-up (post up) ---------------------------------------------------------
-- His ped is looked for at his spot once the plugin has had time to make him, then followed:
-- where he is decides "there", not the spot. Found, he is told to walk up to you; arrived, to
-- stand; when you move off, to come again. Not found in 12 s (the game would not say who
-- stands there), he is sent anyway and counted as there after the time the walk takes.
local function walk_find(ped, x, y, z, r)
	local out = buffer.create(16)
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, r,
		true, true, out, false, true, true, true)
	local h = buffer.tostring(out)
	if ok and found == true and vise.native.handle_valid(h) and h ~= ped then
		return h
	end
	return nil
end

local function walk_where(ped, w)
	local age = tick - w.t0
	if w.him == nil and age > 2 * TPS then
		if w.blind == nil then
			w.him = walk_find(ped, job.x, job.y, job.z + 1.0, 2.0)
		else
			w.him = walk_find(ped, px, py, pz, CONFIG.walk_near)      -- by now he should be beside you
		end
		if w.him ~= nil then
			vise.log(TAG .. "walk-up: " .. job.who .. " found " .. (w.blind and "beside you" or "at his spot") .. " after " .. age // TPS .. " s")
		elseif w.blind == nil and age > 12 * TPS then
			local d = math.sqrt((job.x - px) ^ 2 + (job.y - py) ^ 2)
			w.blind = tick + math.floor((d / 1.3 + 3) * TPS)
			vise.log(TAG .. "walk-up: " .. job.who .. " was not found at his spot: sent over unseen, counted as there in " .. (w.blind - tick) // TPS .. " s")
		end
	end
	if w.him ~= nil then
		local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", w.him, true)
		if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
			w.hx, w.hy, w.hz = x, y, z
		else
			w.him, w.hx = nil, nil
			w.blind = w.blind or tick
			vise.log(TAG .. "walk-up: " .. job.who .. "'s ped is gone")
		end
	end
	if w.hx ~= nil then
		local d2 = (w.hx - px) ^ 2 + (w.hy - py) ^ 2
		return d2 <= CONFIG.walk_near * CONFIG.walk_near and math.abs(pz - w.hz) < 3, d2
	end
	return w.blind ~= nil and tick >= w.blind, nil
end

local function walk_step(ped)
	local w = job.walk
	local ok, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	local walking = not ok or foot ~= false
	if walking ~= on_foot then
		on_foot, dirty = walking, true
	end
	if CONFIG.customer_ped then
		ask_customer(0)
	end
	if not job.told and tick - w.t0 > 3 * TPS then
		job.told = true
		if trouble() then
			job.cop = false         -- a robber is no officer
		end
	end
	local there, d2 = walk_where(ped, w)
	if there ~= at_spot then
		at_spot, dirty = there, true
		if there then
			vise.log(TAG .. "walk-up: " .. job.who .. " is with you" .. (d2 and string.format(" (%.1f m)", math.sqrt(d2)) or " (unseen)"))
		end
	end
	if ride ~= nil or (not on_foot and d2 ~= nil) then
		watch_car(ped, d2 or 1e9)       -- in a car he comes to its door, as at a drop-off
	end
	if ride ~= nil or not CONFIG.customer_ped then
		return
	end
	-- A robber (the plugin's "trouble") draws on you 7 m off: from 10 m in he is left alone, or
	-- a new walk order would take his gun down again. Unseen, he is sent once only.
	if trouble() and ((d2 == nil and w.sent > 0) or (d2 ~= nil and d2 < 10 * 10)) then
		return
	end
	if there and d2 ~= nil then
		if not w.stood then
			w.stood = true
			vise.log(ASK .. "CUST u 0")     -- arrived: he stands (he would follow you about otherwise)
		end
		return
	end
	-- on his way: told once he is seen (or unseen, every five seconds), and again when he stalls
	local d = d2 and math.sqrt(d2) or nil
	if w.stood then                 -- set 201: he stood with you and you walked on: he comes after you at once
		w.sent = -100000
	end
	local due = (w.him ~= nil or w.blind ~= nil) and tick - w.sent >= 5 * TPS
	if due and d ~= nil and w.far ~= nil and not w.stood and d < w.far - 1.0 then
		w.far, w.sent, due = d, tick, false     -- he is coming nearer: left alone
	end
	if due then
		if d ~= nil and w.far ~= nil and not w.stood then
			w.stall += 1
		end
		local hurry = w.stood or w.stall > 2        -- FORK CHANGE (was > 0): a way round a building is no reason to hurry
		w.far, w.sent, w.stood = d, tick, false
		vise.log(ASK .. string.format("CUST u %.2f %.1f", CONFIG.walk_stop, hurry and CONFIG.walk_hurry or CONFIG.walk_pace))
		if w.stall == 10 and w.him ~= nil then      -- FORK CHANGE (was 4): longer ways round
			-- fifty seconds and no nearer: that ped is not him (or he is stuck)
			vise.log(TAG .. "walk-up: " .. job.who .. " is not coming nearer: looking for him beside you from now on")
			w.him, w.hx = nil, nil
			w.blind = tick + 10 * TPS
		end
	end
end

-- FORK CHANGE: a passer-by comes over: one of the game's own people, led from here (the helper
-- plugin only leads customers it made).
local function street_step(ped)
	local w = job.walk
	local ok, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	local walking = not ok or foot ~= false
	if walking ~= on_foot then
		on_foot, dirty = walking, true
	end
	if pack and not pack.running() then
		pcall(pack.warm, job.qty, job.name)
	end
	local x, y, z = nil, nil, nil
	local car = w.car      -- he drives up instead: "come", "wait" or "at" (you are at his window)
	if car then
		local st, why = STREET.car.step(car, px, py, pz, tick)
		if st == nil then
			vise.log(TAG .. "drive-up: over: " .. tostring(why))
			end_job("dropped", job.who .. " changed their mind and left.")
			return
		end
		car.now = st
		x, y, z = STREET.at(w.him)
	elseif vise.native.handle_valid(w.him) and STREET.well(w.him, ped) then
		x, y, z = STREET.at(w.him)
	end
	if x == nil then
		end_job("dropped", job.who .. " changed their mind and left.")
		return
	end
	w.hx, w.hy, w.hz = x, y, z
	local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	local there = d <= CONFIG.walk_near and math.abs(pz - z) < 3
	if car then
		there = car.now == "at"
		if not w.stood and car.now ~= "come" and d < 9 then
			w.stood = true
		end
	end
	if w.rob and not car then      -- FORK CHANGE: he came to rob you
		if d < 14 then
			STREET.rob.ready(w, w.him)
		end
		if d <= STREET.CONFIG.stop + 1.0 and math.abs(pz - z) < 2 then
			local have = type(stash_text) == "string" and tonumber(string.match(stash_text, job.name .. "=(%d+)")) or nil
			if STREET.rob.start(w.him, ped, { who = job.who, name = job.name, qty = job.qty, have = have }, px, py, pz) then
				w.robs = true
				end_job("dropped")
				return
			end
			w.rob = nil
		else
			there = false      -- (no "Sell" on him)
		end
	end
	if there ~= at_spot then
		at_spot, dirty = there, true
	end
	if w.voice == nil then      -- he says something when he reaches you (lib\drug_hail.luau)
		local okv, v = pcall(require, "drug_hail")
		w.voice = okv and type(v) == "table" and type(v.approach) == "function" and v or false
		if not w.voice then
			vise.log(TAG .. "walk-up: nothing to say: lib\\drug_hail.luau: " .. tostring(v))
		end
	end
	if w.voice then
		local okv, e = pcall(function()
			STREET.voice = w.voice      -- (its step runs every tick, below)
			if not w.spoke and not w.stood and d > (car and 9 or 3.5) then
				w.voice.listen(w.him)
			elseif not w.spoke then      -- (with his last steps, so before you can sell to him)
				w.spoke_by = w.spoke_by or tick + 5 * TPS
				if (pack and pack.running()) or tick > w.spoke_by then
					w.spoke = true
				else
					w.spoke = w.voice.approach(w.him, ped, tick) ~= "busy"
				end
			end
		end)
		if not okv then
			vise.log(TAG .. "walk-up: voice: " .. tostring(e))
			w.voice = false
		end
	end
	if d > (car and 160 or 70) or (car and w.stood and d > 25) then
		end_job("dropped", "You left " .. job.who .. " behind.")
	elseif car then
		return
	elseif d <= STREET.CONFIG.stop + 0.4 then
		if not w.stood then
			w.stood, w.stall, w.far = true, 0, nil
			STREET.stand(w.him)
			vise.log(TAG .. string.format("walk-up: %s is with you (%.1f m)", job.who, d))
		end
	elseif not (w.stood and d < 3.5) then
		if w.stood then
			w.stood, w.sent = false, -100000
		end
		if tick - w.sent >= 5 * TPS then
			w.stall = (w.far ~= nil and d > w.far - 1.0) and w.stall + 1 or 0
			w.sent, w.far = tick, d
			if w.stall >= (d > 6 and 2 or 6) then      -- (said nowhere: he was never seen coming)
				vise.log(TAG .. string.format("walk-up: %s does not get to you: %.1f m off at %.1f %.1f %.1f, building %s, yours %s", job.who, d, x, y, z,
					tostring(STREET.inside(w.him)), tostring(STREET.inside(ped))))
				end_job("dropped")
				return
			end
			STREET.come(w.him, ped)
		end
	end
end

-- ---- Set 203: the officer you sold to arrests you -------------------------------------------
-- A few times a second while it lasts. What the game makes of it is logged ("arrest:" lines).
local function arrest_over(why, leave)
	vise.log(TAG .. "arrest: over (" .. why .. ")" .. (leave and ": " .. arrest.who .. " walks off" or ""))
	arrest = nil
	if leave and CONFIG.customer_ped and job == nil then
		vise.log(ASK .. "CUST W")
	end
end

-- Set 207: is he out of it: dead, in the game's downed state, or knocked out and limp (the
-- helper plugin's test for a robber you may loot).
local function cop_out(h)
	local ok, v = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", h)
	if ok and v == true then
		return true
	end
	ok, v = pcall(N, "PED::_IN_DOWNED_MOTION_STATE", "h->b", h)
	if ok and v == true then
		return true
	end
	ok, v = pcall(N, "PED::WAS_PED_KNOCKED_OUT", "h->b", h)
	if ok and v == true then
		ok, v = pcall(N, "PED::IS_PED_RAGDOLL", "h->b", h)
		return ok and v == true
	end
	return false
end

local function cop_over(why)
	vise.log(TAG .. "undercover: over (" .. why .. "): the " .. taken.qty .. " g of " .. taken.name .. " stay gone")
	local down = taken.down ~= nil
	taken = nil
	if down and CONFIG.customer_ped and job == nil and arrest == nil then
		vise.log(ASK .. "CUST W")      -- the helper plugin lets go of him
	end
end

-- A few times a second while the officer who took your drugs is about ("undercover:" lines in
-- vise.log). The game's own looting sets its "fully looted" mark on him: that is the sign.
local function cop_step(ped)
	local c = taken
	local okx, there = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", c.him)
	local okc, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", c.him, true)
	if not vise.native.handle_valid(c.him) or (okx and there ~= true) or not okc or type(x) ~= "number" or type(y) ~= "number"
		or (x == 0 and y == 0) then
		return cop_over("he is gone")
	end
	local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	if d > CONFIG.loot_far then
		return cop_over(string.format("you are %.0f m from him", d))
	end
	local out = cop_out(c.him)
	if c.down == nil then
		if out then
			c.down = tick
			vise.log(TAG .. string.format("undercover: %s is down (%.1f m): waiting for you to loot him", c.who, d))
			if not c.told then
				c.told = true
				say(c.who .. " is down. Loot him to take your " .. c.qty .. " g of " .. c.name .. " back.")
			end
		elseif tick - c.t0 > CONFIG.loot_watch * TPS then
			return cop_over("time")
		end
		return
	end
	local okl, looted = pcall(N, "ENTITY::_IS_ENTITY_FULLY_LOOTED", "h,b->b", c.him, false)
	if c.asked == nil then
		c.asked = true
		vise.log(TAG .. "undercover: the game's looted mark reads " .. (okl and tostring(looted) or "an error: " .. tostring(looted)))
	end
	if okl and looted == true then
		pcall(vise.events.emit, "drug_give", c.name .. "=" .. c.qty)
		vise.log(TAG .. "undercover: you looted " .. c.who .. ": " .. c.qty .. " g of " .. c.name .. " back to you")
		say("You took your " .. c.qty .. " g of " .. c.name .. " back off " .. c.who .. ".")
		taken = nil
	elseif not out then
		c.down = nil       -- knocked out only, and up again
		vise.log(TAG .. "undercover: " .. c.who .. " is up again")
	elseif tick - c.down > CONFIG.loot_seconds * TPS then
		cop_over("he was not looted in time")
	end
end

-- Set 208: while you sit in your car. He is told to get out, then to get in at your seat, which
-- pulls you out. True while this is what he is doing; false once you are out (or he has given
-- up on the door): from there on he arrests you as on foot ("arrest: car:" lines in vise.log).
local function arrest_car(ped, a)
	local oki, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
	if not (oki and inside == true) then
		a.car, a.t0, a.sent = nil, tick, -100000
		vise.log(TAG .. "arrest: car: you are out of the car after " .. a.pulls .. " pull(s): he arrests you on foot")
		return false
	end
	local okh, his = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", a.him, false)
	local sits = okh and his == true
	if tick - a.sent < (sits and 3 or CONFIG.arrest_pull_gap) * TPS then
		return true
	end
	a.sent = tick
	if sits then
		local ok, why = pcall(N, "TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", a.him, 0, 0)
		vise.log(TAG .. "arrest: car: " .. a.who .. " told to get out of his seat: " .. (ok and "the game took it" or tostring(why)))
	elseif a.pulls < CONFIG.arrest_pulls then
		a.pulls += 1
		local ok, why = pcall(N, "TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", a.him, a.veh, 20000, -1, 2.0, 1)
		vise.log(TAG .. string.format("arrest: car: %s sent to your door to pull you out (%d of %d): %s", a.who, a.pulls, CONFIG.arrest_pulls,
			ok and "the game took it" or tostring(why)))
	else
		a.car, a.t0, a.sent = nil, tick, -100000
		vise.log(TAG .. "arrest: car: you were not pulled out: he arrests you where you sit")
		return false
	end
	return true
end

-- Set 208: who is he. The game's "nearest person" call does not see people sitting in cars (the
-- log: "the customer was not found in the seat"), so the seat itself is asked first. If that
-- gives nobody, the helper plugin has him get out as after any sale, and he is looked for
-- beside your car.
local function car_find(ped, a, age)
	if not a.out then
		local ok, h = pcall(N, "VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32,b->h", a.veh, a.seat or 0, false)
		if ok and type(h) == "string" and vise.native.handle_valid(h) and h ~= ped then
			vise.log(TAG .. "arrest: car: " .. a.who .. " was found in seat " .. tostring(a.seat) .. " of your car")
			return h
		end
		if not a.seat_told then
			a.seat_told = true
			vise.log(TAG .. "arrest: car: the seat gave nobody (" .. tostring(ok) .. ", " .. tostring(h) .. ")")
		end
		if age > TPS then
			a.out = true
			vise.log(ASK .. "CUST W")
			vise.log(TAG .. "arrest: car: he gets out as after a sale, and is looked for beside your car")
		end
		return nil
	end
	local h = walk_find(ped, px, py, pz, 6.0)
	if h ~= nil then
		vise.log(TAG .. "arrest: car: " .. a.who .. " was found beside your car")
	end
	return h
end

local function arrest_step(ped)
	local a = arrest
	local age = tick - a.t0
	if a.him == nil then
		if a.car then
			a.him = car_find(ped, a, age)
		else
			a.him = walk_find(ped, a.x, a.y, a.z, 3.5)
		end
		if a.him == nil then
			if age > (a.car and 12 or 3) * TPS then
				arrest_over("his ped was not found", true)
			end
			return
		end
		if a.car then
			a.t0 = tick
		end
	end
	if CONFIG.loot_back and a.name ~= nil and not a.kept then      -- set 207: he has your drugs
		a.kept = true
		taken = { him = a.him, who = a.who, name = a.name, qty = a.qty, t0 = tick }
	end
	local okd, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
	local okb, held = pcall(N, "PLAYER::IS_PLAYER_BEING_ARRESTED", "h,b->b", ped, true)
	if (okd and dead == true) or (okb and held == true) then
		arrest_over(okb and held == true and "you are under arrest" or "you are dead", true)
		return
	end
	local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", a.him, true)
	local okh, his_end = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", a.him)
	if not okc or type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) or (okh and his_end == true)
		or (CONFIG.loot_back and cop_out(a.him)) then       -- set 207: knocked out counts too
		arrest_over("the officer is gone or down", false)
		return
	end
	local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	if age > (a.car and CONFIG.arrest_seconds + CONFIG.arrest_pulls * CONFIG.arrest_pull_gap + 10 or CONFIG.arrest_seconds) * TPS
		or d > CONFIG.arrest_far then
		arrest_over(d > CONFIG.arrest_far and string.format("you got %.0f m away", d) or "time", true)
		return
	end
	if a.car and arrest_car(ped, a) then       -- set 208
		return
	end
	local oka, on = pcall(N, "TASK::_IS_PED_ARRESTING_ANY_PED", "h->b", a.him)
	on = oka and on == true
	if on ~= a.on then
		a.on = on
		vise.log(TAG .. string.format("arrest: the game says %s is %s you (%.1f m, %d s)", a.who, on and "arresting" or "no longer arresting", d, age // TPS))
	end
	if on or tick - a.sent < 4 * TPS then
		return
	end
	a.sent = tick
	if a.tries < CONFIG.arrest_tries then
		a.tries += 1
		local ok, why = pcall(N, "TASK::TASK_ARREST_PED", "h,h->", a.him, ped)
		vise.log(TAG .. string.format("arrest: %s told to arrest you (%d of %d, %.1f m): %s", a.who, a.tries, CONFIG.arrest_tries, d,
			ok and "the game took it" or tostring(why)))
	else
		if not a.chase then
			a.chase = true
			vise.log(TAG .. "arrest: the game never showed him arresting: he runs after you instead")
		end
		vise.log(ASK .. "CUST u 1.00 2.0")
	end
end

local function run_job(ped)
	local real = job.walk ~= nil and job.walk.real == true      -- FORK CHANGE
	if pay ~= nil then
		if not real and STREET and STREET.car then
			STREET.car.sell(false)
		end
		if real then
			STREET.sell_off()
			if job.walk.car then
				STREET.car.sell(false)
			end
		end
		if tick % 3 == 0 then
			paying(ped)
		end
		return
	end
	job.left -= 1
	if job.left <= 0 then
		end_job("dropped", job.walk ~= nil and (job.who .. " gave up and walked off.") or ("Too slow: " .. job.who .. " got tired of waiting and left."))
		return
	end
	if tick % 215 == 0 then
		pcall(vise.events.emit, "drug_job_alive", "")
		lock_look()
	end
	-- The customer sits in your car: the left trigger held and Triangle / Y pressed sells.
	-- FORK CHANGE: the game's own prompt "Sell" (X / Square) shows from a second after he got in
	if ride ~= nil and not ride.failed and ride.seated and not real then
		ride.sat = ride.sat or tick
		local ask = tick - ride.sat > TPS
		local hit = STREET ~= nil and STREET.car ~= nil and STREET.car.sell(ask, "input_frontend_x")
		local x = down(0xC5) and not down(0xC8)
		hit = hit or (ask and x and ride.was_x == false)
		ride.was_x = x
		if hit then
			hand_over(ped)
			return
		end
	end
	if ride ~= nil and not ride.failed and ride.seated and CONFIG.car_sell ~= 0 then
		local aim, tri = down(CONFIG.car_aim), down(CONFIG.car_sell)
		if aim and CONFIG.car_hold ~= 0 then
			down(CONFIG.car_hold)
		end
		local hit = aim and tri and not was_tri
		was_tri = tri
		if hit then
			hand_over(ped)
			return
		end
	end
	-- Asking for lock_key is what puts the prompt on the customer; "down" is your press.
	if real then      -- FORK CHANGE: the plugin's prompt only goes on a customer of its own
		if STREET.sell(job.walk.him, at_spot and on_foot) or (job.walk.car and STREET.car.sell(at_spot and on_foot)) then
			hand_over(ped)
			return
		end
	elseif lock_foot() and down(CONFIG.lock_key) then
		hand_over(ped)
		return
	end
	if tick % 15 == 2 then
		if real then
			street_step(ped)
		elseif job.walk ~= nil then
			walk_step(ped)          -- set 200
		else
			watch_spot(ped)
			look_over()
		end
	end
end

-- ---- Telling the screen ----------------------------------------------------------------
-- "T|<seconds left>|<seconds in all>|<metres to the drop-off>|<compass 1-8>": how long the
-- customer still waits, and how far it is.
local function tell_time()
	local dx, dy = job.x - px, job.y - py
	if job.walk ~= nil then         -- set 200: how far he is, not his spot
		dx, dy = (job.walk.hx or px) - px, (job.walk.hy or py) - py
	end
	pcall(vise.events.emit, "drug_state", "T|" .. job.left // TPS .. "|" .. (job.all or CONFIG.delivery_seconds) .. "|"
		.. math.floor(math.sqrt(dx * dx + dy * dy)) .. "|" .. math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1)
end

-- Where the hand-over stands: 0 on the way, 1 it can be done (at the drop-off on foot, or the
-- customer sits in your car), 2 there but not on foot, 3 the customer is coming over to your car,
-- 4 as 1 on foot, but done by locking on to the customer, 5 as 1 with the customer in your car
-- (the left trigger and Triangle / Y).
local function stage()
	if ride ~= nil and not ride.failed then
		return ride.seated and (CONFIG.car_sell ~= 0 and "5" or "1") or "3"
	end
	return at_spot and (on_foot and (lock and "4" or "1") or "2") or "0"
end

-- "J|<who>|<grams>|<drug>|<dollars>|<stage, see above>|<being paid 0/1>", or "J|" when no
-- order is under way.
local function tell()
	dirty = false
	if job == nil then
		pcall(vise.events.emit, "drug_state", "J|")
		return
	end
	pcall(vise.events.emit, "drug_state", "J|" .. job.who .. "|" .. job.qty .. "|" .. job.name .. "|" .. job.price .. "|"
		.. stage() .. (pay ~= nil and "|1" or "|0") .. (job.walk ~= nil and "|w" or ""))
	tell_time()
end

vise.log(TAG .. "loaded")

-- FORK CHANGE: set-ups by the gang of the place, customers who stall, and voices (lib\drug_setup.luau, drug_voices.luau).
-- The chance comes from drug_orders.luau ("drug_job_setup", just before the order).
do
	local ok, m = pcall(require, "drug_setup")
	local okv, v = pcall(require, "drug_voices")
	local okr, r = pcall(require, "drug_rivals")
	if STREET and ok and type(m) == "table" and m.CONFIG.on then
		local ok2, e = pcall(m.init, { say = say, street = STREET, voices = okv and type(v) == "table" and v or nil,
			rivals = okr and type(r) == "table" and r or nil, tps = TPS, cash = cash_of, hex = hex, ask = ASK, me = STREET.me, key = down,
			emit = function(k, t) pcall(vise.events.emit, k, t) end,
			save = function(t) CONFIG.sv_set("setup_back", t) end, load = function() return CONFIG.sv_get("setup_back") end,
			stash = function() return stash_text end, done = function(how) end_job(how) end,
			find = walk_find, where = function() return px, py, pz end,
			moved = function(j, x, y, z)
				if j ~= job or customer_asked >= 0 or pay ~= nil then
					return false
				end
				job.x, job.y, job.z = x, y, z
				mark(false)
				mark(true)
				pcall(vise.events.emit, "drug_job_moved", string.format("%s|%.2f|%.2f|%.2f", job.who, x, y, z))
				dirty = true
				return true
			end })
		if ok2 then
			CONFIG.SU = m
			pcall(vise.events.on, "drug_job_setup", m.note)
			if STREET.rob then
				STREET.rob.voices = m.voices
			end
		else
			vise.log(TAG .. "no set-ups: " .. tostring(e))
		end
	else
		vise.log(TAG .. "no set-ups of our own (the plugin's trap stays): " .. tostring(not ok and m or "switched off"))
	end
end

-- ---- Set 99: the turf (gangs' zones, turf wars, dealer tips) is scripts\lib\drug_turf.luau --
-- (Set 177b: the gang neighbourhoods' turf map; saving this file loads drug_turf.luau anew.)
-- It runs from this script's tick and keeps its saved data here, as before set 98.
local turf = nil
do
	local ok, make = pcall(require, "drug_turf")
	if ok and type(make) == "function" then
		local ok2, t = pcall(make, { call = N, valid = vise.native.handle_valid, key = vise.input.is_key_down,
			log = function(s) vise.log(s) end, save = CONFIG.sv_set, load = CONFIG.sv_get })      -- set 220: its saves, through this script's queue
		turf = ok2 and t or nil
		if not ok2 then
			vise.log(TAG .. "drug_turf.luau would not start: " .. tostring(t))
		end
	else
		vise.log(TAG .. "no turf: scripts\\lib\\drug_turf.luau is missing (" .. tostring(make) .. ")")
	end
end
do      -- set 183: the package hand-over
	local ok, make = pcall(require, "drug_pack")
	local ok2, p = false, nil
	if ok and type(make) == "function" then
		ok2, p = pcall(make, { call = N, log = function(s) vise.log(s) end, save = CONFIG.sv_set, load = CONFIG.sv_get })      -- FORK CHANGE: save, load
	end
	pack = ok2 and type(p) == "table" and p or nil
	if not pack then
		vise.log(TAG .. "no package hand-over: scripts\\lib\\drug_pack.luau " .. tostring(ok2 and "gave nothing" or p or make))
	end
end

local border = nil      -- set 236: border checks at the toll zones (lib\drug_border.luau)
if type(CONFIG.border) == "table" and CONFIG.border.on == true then
	local ok, make = pcall(require, "drug_border")
	local ok2, b = false, nil
	if ok and type(make) == "function" then
		ok2, b = pcall(make, { call = N, valid = vise.native.handle_valid, log = function(s) vise.log(s) end, say = say,
			emit = function(k, v) pcall(vise.events.emit, k, v) end, cfg = CONFIG.border, tps = TPS,
			heat = function() return cop.heat end, mission = function() return DM_ok and DMAP.mission() end,
			busy = function() return arrest ~= nil end })
	end
	border = ok2 and type(b) == "table" and b or nil
	if not ok or not ok2 then
		vise.log(TAG .. "no border checks: scripts\\lib\\drug_border.luau " .. tostring(not ok and make or b))
	end
end

vise.on_tick(function()
	CONFIG.sv_step()      -- set 220: one waiting save a tick
	if not CONFIG.enabled then
		return
	end
	tick += 1
	if border then
		border.step(tick)
	end
	-- Set 202 ("they look like the old ones"): this script's copy of lib\drug_map.luau learns the
	-- mod's own marker styles from drug_ui.luau, but only asked for them through other scripts. Loaded
	-- anew while the game runs (an update), it never heard them and its markers had the game's old
	-- picture. Now it asks itself, until it has been told.
	if DM_ok then
		DMAP.ready(tick)
	end
	if not released and tick >= 120 then
		-- A customer left standing by an earlier load of this script may walk off.
		released = true
		customer_leave(true)
		if CONFIG.lock_key ~= 0 then
			vise.log(ASK .. "CUST P " .. CONFIG.lock_prompt)
			vise.log(ASK .. "CUST O " .. CONFIG.lock_options)
		end
	end

	-- What drug_orders.luau said since the last tick.
	if stop_note then
		local later = stop_note == "later"
		stop_note = false
		if job ~= nil and pay == nil then
			end_job("dropped", later and (job.who .. " will wait for you.") or "Order cancelled.")
		end
	end
	if tick % 40 == 9 and cop.heat >= CONFIG.search_from then
		police_look()
	end
	if cop.next and not cop.said then
		cop.said = true
		say("Admin: the next order you take is an undercover officer.")
	end
	if job_note ~= nil then
		if job == nil and type(job_note) == "string" then
			start_job(job_note, walk_note)
		end
		job_note, walk_note = nil, false
	end

	if tick % 43 == 30 then
		aside_step()
	end
	if STREET then      -- FORK CHANGE: the customer you just served takes no notice of you for a while
		pcall(STREET.ease_step)
	end
	if STREET and STREET.rob and (STREET.robbing or tick % 43 == 11 or tick < 500) then      -- FORK CHANGE
		local okp, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		local ok, e = pcall(STREET.rob.step, okp and me or nil)
		if not ok and tick % 43 == 11 then
			vise.log(TAG .. "stick-up: " .. tostring(e))
		end
		STREET.robbing = STREET.rob.busy()
	end
	if CONFIG.SU then      -- FORK CHANGE: set-ups, and who robs you speaks
		local ok, e = pcall(CONFIG.SU.step)
		if not ok and (tick % 43 == 12 or CONFIG.SU.err ~= e) then
			CONFIG.SU.err = e
			vise.log(TAG .. "set-up: " .. tostring(e))
		end
	end
	if STREET and STREET.voice then      -- FORK CHANGE
		pcall(STREET.voice.step, tick)
	end
	if STREET and STREET.car then      -- FORK CHANGE
		local ok, e = pcall(STREET.car.tick, tick)
		if not ok and tick % 430 == 3 then
			vise.log(TAG .. "drive-up: " .. tostring(e))
		end
	end
	if pack and tick == 200 then       -- set 186: where your hand's bones are (once a load)
		local okp, pp = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if okp and vise.native.handle_valid(pp) then
			pcall(pack.probe, pp, "you, standing")
			pcall(pack.measure, pp)
			pcall(pack.carry_test, pp)
		end
	end
	if pack and pack.active() then
		local okp, pp = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		local ok, e = pcall(pack.step, okp and vise.native.handle_valid(pp) and pp or nil)
		if not ok and tick % 430 == 2 then
			vise.log(TAG .. "pack: " .. tostring(e))
		end
	end
	if turf then
		local ok, e = pcall(turf.step)
		if not ok and tick % 430 == 1 then
			vise.log(TAG .. "turf: " .. tostring(e))
		end
	end
	local y = down(CONFIG.key_yes)
	local n = down(CONFIG.key_no)
	local act = want
	want = nil
	if y and not was_y then
		act = "hand"
	elseif n and not was_n then
		act = "cancel"
	end
	was_y, was_n = y, n

	if (arrest ~= nil or taken ~= nil) and job == nil and tick % 15 == 6 then       -- set 203 (with an order under way its own tick reads where you are)
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if ok and vise.native.handle_valid(ped) then
			local ok2, x, y2, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
			if ok2 and type(x) == "number" and type(y2) == "number" and type(z) == "number" then
				px, py, pz = x, y2, z
			end
			if arrest ~= nil then
				arrest_step(ped)
			end
			if taken ~= nil then           -- set 207
				cop_step(ped)
			end
		end
	end
	if job ~= nil then
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if ok and vise.native.handle_valid(ped) then
			if arrest ~= nil and tick % 15 == 6 then
				arrest_step(ped)
			end
			if taken ~= nil and tick % 15 == 9 then      -- set 207
				cop_step(ped)
			end
			if tick % 15 == 1 or (px == 0 and py == 0) then
				local ok2, x, y2, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
				if ok2 and type(x) == "number" and type(y2) == "number" and type(z) == "number" then
					px, py, pz = x, y2, z
				end
			end
			if act == "hand" or act == "quick" then
				hand_over(ped, act == "quick")
			elseif act == "cancel" and pay == nil then
				end_job("dropped", job.cop and job.said and not trouble() and ("Order cancelled. Good call: " .. job.who .. " was police.")
					or ("Order cancelled. " .. job.who .. " will find someone else."))
			elseif act == "way" and job.walk ~= nil then
				say(job.who .. " is coming to you: there is no waypoint.")
			elseif act == "way" then
				mark(true)
				say("Waypoint set to the drop-off.")
			end
			if job ~= nil then
				run_job(ped)
			end
		end
	end
	if dirty then
		tell()
	elseif job ~= nil and tick % TPS == 0 then
		tell_time()
	end
end)

-- A reload or a removal of this script takes its marker along (the game would keep it).
pcall(vise.on_unload, function()
	mark(false)
	if STREET and job ~= nil and job.walk ~= nil and job.walk.real then      -- FORK CHANGE
		pcall(STREET.sell_off)
		if not job.walk.car then
			pcall(STREET.release, job.walk.him, true)
		end
	end
	if STREET then
		pcall(STREET.ease_off)
		if STREET.rob then
			pcall(STREET.rob.stop)
		end
	end
	if CONFIG.SU then      -- FORK CHANGE
		pcall(CONFIG.SU.stop)
	end
	if STREET and STREET.car then
		pcall(STREET.car.stop, job ~= nil and job.walk ~= nil and job.walk.car or nil)
	end
	if pack then
		pcall(pack.stop)
	end
	if turf then
		pcall(turf.unload)
	end
end)
