-- Drug Dealer: the texts and your reputation (VISE Luau script, GTA VI 1.0.2.1).
--
-- With dealing switched on, customers text you orders from your stash (the one
-- drug_dealer.luau fills in a kitchen). Take one and drug_dropoff.luau leads you to the
-- customer and handles the sale.
--
-- Every dollar you earn builds your reputation: grams first; past the amounts in TIER_AT
-- people ask for ounces, pounds, kilos (set 75: up to 10), and the Plug stocks more. A bigger
-- order pays less per gram, and only comes when the stash holds that much.
--
-- Customers only ask for the drugs you chose to sell (the menu's page SELLING).
--
-- Keys:  Y                 take the order on screen
--        N                 ignore it
--        Ctrl+O or Alt+O   start / stop dealing
-- The same three are rows of the menu (key O, page ORDERS; see drug_menu.luau), and what
-- this file has to say is shown by drug_ui.luau. It draws nothing itself.
--
-- The drug mod is several small files (VISE's memory budget per script). They talk through
-- vise.events:
--   drug_stash     from drug_dealer.luau: "Weed=12,Cocaine=139,..."
--   drug_stash_ask to drug_dealer.luau: send the stash again
--   drug_job       to drug_dropoff.luau: "who|model|drug|grams|dollars|x|y|z"
--   drug_job_stop  to drug_dropoff.luau: cancel the order
--   drug_job_alive from drug_dropoff.luau, while an order is under way
--   drug_job_done  from drug_dropoff.luau: "sold|dollars" or "dropped"
--   drug_lost      from drug_dealer.luau: killed or arrested, the drugs are gone
--   drug_rep       to drug_plug.luau: your reputation tier, "1" to "4"
--   drug_rep_ask   from drug_plug.luau: send the tier again
--   drug_state     to the screen scripts: what to show
--   drug_cmd       from drug_menu.luau: the row you picked ("o|deal", "o|yes", "o|no", ...)
--   drug_ui        from drug_ui.luau: "ask...": every note again
--
-- Trouble (needs the helper plugin drug-inv.asi 0.12.0 or newer): now and then the customer
-- is a robber who pulls a gun on you at the drop-off, or a rival gang is waiting there instead
-- of a customer. How often is in CONFIG; 0 for both switches it off.
--
-- Weight (plugin 0.13.0 or newer): who buys pounds and kilos comes with armed guards and an SUV,
-- its trunk open. Hurt him or them and the guards open fire.
--
-- Your line (set 39): only people who have your number text you. The Plug gives you a few to
-- start; more come from samples (lock on to a passer-by on foot: "Offer a sample") and from
-- loyal customers' friends. Each has a favourite drug, a part of town (drop-offs are near it)
-- and a loyalty from 0 to 10: a sale raises it, an ignored text or a dropped order lowers it,
-- and at 0 they find another plug. Loyal ones order more, bigger, and tip; from CONFIG.trusted
-- on they never rob you. The more people on your line, the more often texts come. Saved
-- (vise.storage "line"); the app gets "L|<count>|<name>:<loyalty>:<drug>:<sales>,...".
--
-- Your orders (set 41): take a text now (Y) or book it for later (the app: "Book it for 9 pm",
-- 1 to 6 game hours on). You can have CONFIG.orders_max orders at once: one is under way
-- (drug_dropoff.luau has it: waypoint, customer, sale), the others wait, each with a dollar
-- sign on the map, and their customers stand at their spots once it is time (helper plugin
-- 0.17.0: "CUST Q/E/X"). When nothing is under way, the nearest order that is due starts. Walk
-- up to another due one and it becomes the one under way (the other is put back); the app's
-- ORDERS page lists them and picking one starts it. A booked customer waits
-- CONFIG.wait_minutes game minutes past the time. Saved (vise.storage "queue"); the app gets
-- "Q|<the clock 1 to 6 hours on, by commas>|<who;drug;what;when;metres;compass>|...".
--
-- Edit CONFIG below and save: the file reloads live.

local CONFIG = {
    enabled = true,
    key_dealing = 0x4F,      -- O, with Ctrl or Alt held (Windows virtual-key codes)
    key_yes = 0x59,          -- Y
    key_no = 0x4E,           -- N
    key_later = 0x48,        -- H: book the text on screen for later_hours on (a pad: LB + X, in drug_menu.luau)
    later_hours = 2,
    first_order_seconds = 12,    -- from switching dealing on to the first text
    -- Set 201 ("make spaces inbetween calls longer"): 50 to 120 (was 25 to 70), and a long line
    -- speeds it up far less: the wait is divided by people on your line / line_speed[1], kept
    -- between line_speed[2] and [3] (was line / 6, between 0.5 and 4: with 15 people a text
    -- every 10 to 28 s; now every 40 to 96 s).
    order_gap_min = 50,          -- seconds between one order ending and the next text
    order_gap_max = 120,
    line_speed = { 12, 0.75, 1.5 },
    offer_seconds = 45,          -- how long a text waits for your answer
    -- Set 197 ("there should also be a ringing sound when customers call"): a ring when a
    -- customer gets in touch, again every `ring_every` seconds until you answer, `ring_times`
    -- times at most. The file is in the scripts folder (made for this mod; VISE plays it,
    -- vise.audio.play). ring = false: silent.
    ring = "drug_ring.wav", ring_every = 4, ring_times = 4,
    -- Set 233 ("The game's own phone ring for customer calls", VISE 0.9.1): with on = true, and
    -- where the game can play it, the ring is the game's own ringtone (lib\drug_ring.luau). With
    -- on = false (as it comes), on an older VISE, or when a call fails, the file above rings as
    -- before. sound: cellphone_ringtone_01 to _10 (the ten of the phone's Settings); set: their
    -- soundset; secs: how long one ring sounds (the file's 1.1 s); bank: a script audio bank to
    -- register first (none is needed).
    ring_game = { on = true, set = "cellphone_ringtones", sound = "cellphone_ringtone_01", secs = 1.1, bank = "" },
    meet_clear = 120,            -- FORK CHANGE: metres from you no meet is ever set within
    drop_min = 150,              -- metres from you to the drop-off
    drop_max = 380,
    -- Set 189z ("all the customers keep spawning exactly on the plugs"): no meeting spot this
    -- close to a plug, the Plug or the import port (drug_plugs / drug_plug send "drug_plug_spots").
    plug_clear = 60,             -- metres
    ticks_per_second = 43,       -- roughly; it follows the game's frame rate
    rob_chance = 7,              -- of 100 orders, how many customers turn out to be robbers (0 = none; set 179: 7, was 12)
    gang_chance = 4,             -- of 100 orders, how many are a rival gang's trap (0 = none; set 179: 4, was 8)
    gang_size = 2,               -- shooters in a trap, 1 to 3
    rob_cash = 50,               -- what a robber takes of the cash you carry, in percent
    guards_from = 448,           -- an order this big (a pound) or bigger: the customer brings armed
                                 -- guards and an SUV with its trunk open (0 = never)
    line_start = 3,              -- numbers the Plug gives you to start your line
    line_max = 30,               -- people on your line at most
    reorder_seconds = 240,       -- a customer texts again this long after the last time at the soonest
                                 -- (12 s less for each point of loyalty)
    trusted = 5,                 -- loyalty from which a customer never robs you or sets you up
    -- Set 200 ("select on the app post up and it lets customers come to you often for smaller
    -- sized orders the bigger orders by delivery ... undecovers can come up and robbers can try
    -- and rob aswell"; "posting up in your corner means you get more customers"). The app's
    -- ORDERS page has "Post up here". While you are posted up (and stay within `range` metres),
    -- customers walk up to you one after the other for `max_g` grams or less: no text, no
    -- waypoint (drug_dropoff.luau: a walk-up). Texts still come, but only for more than that,
    -- and those are deliveries as before. Who walks up: someone on your line whose turn it is
    -- (`line` of 100), else a stranger. Robbers come at `rob` of 100 (never trusted customers; no
    -- gang traps: nobody waits anywhere); officers are drug_dropoff.luau's (CONFIG.walk_undercover).
    -- Within `corner_range` metres of a corner of yours (TRAP SPOTS) the waits are `corner_gap`
    -- of the usual: half = twice the customers.
    -- Set 201 ("you should be able to be posted up walking around"): range 0 = no spot to stay
    -- at: you stay posted up wherever you walk, walk-ups come to where you are, and the corner
    -- counts while you are on it. (A number of metres brings the old rule back.) Nobody sets
    -- out while you move more than `fast` metres between two looks (a third of a second or so:
    -- driving or sprinting), he would be left behind.
    -- Set 202 ("make posted up customers come more"): the next sets out 5 to 15 s after the last
    -- one left (was 15 to 40), the first 4 s after you post up (was 8), and they appear 20 to 32 m
    -- off (was 28 to 45: a shorter walk, so less waiting for each).
    -- FORK CHANGE: they start 45 to 75 m off (was 20 to 32), only
    -- where you cannot see them (lib\drug_unseen.luau), 25 to 90 s apart and mostly the shorter waits (was 5 to 15),
    -- the first after 12 s (was 4).
    post = { range = 0, fast = 3.5, max_g = 28, first = 12, gap_min = 25, gap_max = 90, from_min = 45, from_max = 75,
        line = 40, rob = 8, corner_range = 40, corner_gap = 0.5,
        text_first = { 45, 90 }, text_gap = { 150, 300 },      -- FORK CHANGE: seconds, posted up, to the first text for an ordinary amount, and between two
        bust_wait = 60 },       -- set 203: seconds nobody walks up after you sold to an officer (he is arresting you)
    sample_range = 2.5,          -- FORK CHANGE (was 10.0, then 4.0). metres: a passer-by you lock on to this close gets "Offer a sample"
    sample_join = 35,            -- of 100 offered a sample: take it and save your number (set 48: 35, was 25)
    sample_join_low = 70,        -- the same for vagrants and junkies
    sample_join_gang = 60,       -- and for gang members (model keys: KINDS below)
    sample_aim = 0xC9,           -- set 49: samples by locking on: hold this (LT / L2; the helper plugin
    sample_btn = 0xC6,           -- answers the pad's codes) and press this (Y / Triangle); the right
    sample_mouse = 0x02,         -- mouse button locks on too (then the prompt's own key gives it)
    -- Set 189z15 ("also i cant give people samles"): the greet was only seen on a pad's Triangle,
    -- so on mouse and keyboard nobody ever counted as greeted and no sample was offered. The
    -- keyboard's key for Y / Triangle (bindings.ini: Y = F) counts as well.
    sample_key = 0x46,
    -- Set 178 (a player: "once the offer sample option shows, which is almost instant, I can't
    -- [greet or call out] anymore"): the game's own Greet is on the same lock-on Triangle. Now
    -- the first Triangle on someone is the game's (greet / call out); "Offer a sample" shows
    -- this many seconds after it, and the next Triangle offers it.
    sample_greet_first = false,      -- set 189z21 ("also remove the greet to give sample"): the offer shows at once again
    sample_after_greet = 1.5,
    hand_prompt = false,         -- set 56: off again (L2 + Triangle sells, with its animation); set 48: at the drop-off on foot, the game's floating prompt over
                                 -- the customer ("Hand over", Triangle / the game's interact key)
    sample_calm = 16,
    -- Set 190 (a player: "the greet/taunt bug is back"): since set 189z21 the offer shows the
    -- moment you lock on, and with it came the calm-down below, which makes the game treat them
    -- as busy: its own Greet and Taunt stopped working on them. Now they are left alone while
    -- you are only locked on, and kept calm from the moment a sample is really offered.
    sample_calm_lock = false,
    -- Set 190 (a player: "when i reloaded my save all my buyers left for another plug"): nothing
    -- is asked of you while the screen is faded out or the game is loading, nor for this many
    -- seconds after; a text on screen then is taken back and an order lost then costs nobody's
    -- loyalty. The same after the game's clock jumps (a save loaded, a sleep).
    quiet_seconds = 45,
    quiet_jump = 30,             -- game minutes in one second that count as a jump
    -- Set 189z23 ("the player should pull the phone to his ear whilst answering a customer"):
    -- taking an order (now or for later) with the phone away brings the game's own phone to your
    -- ear for phone_secs seconds. phone_state 7 is the game's "on a call" pose (measured in game:
    -- the phone ends 10 cm right of the head at head height after 2 s; state 4 looks at the screen
    -- first, state 8 lowers it again). Not when the phone is already out or the game says no.
    phone_call = true, phone_state = 7, phone_secs = 4.5,            -- set 169 ("whilst offering people a sample they become aggressive"): seconds the one
                                 -- you offered to keeps ignoring threats after the offer (being locked on to is one)
    sample_take = 0,             -- take it, no number (the rest say no and you keep the gram)
    -- Set 233 ("Drugs or a sample as real items in the game's wheel"): with VISE 0.9.1 the game's
    -- own item wheel gets a row "Sample" (lib\drug_wheel.luau; a copy of the camera's row under a
    -- name of ours). Picked there while "Offer a sample" is up for someone you are locked on to, it
    -- is that prompt's press; picked with nobody the prompt is for, it does nothing. One pick, then
    -- none until you have held something else and sample_calm seconds have gone by; the Sample
    -- coming back within `redraw` seconds of a ride or a hand-over is the game's, not a pick.
    -- on = false: no row, nothing watched (a row made earlier stays in the wheel until the game
    -- closes: VISE cannot take one out). near = true (not asked for, off): with nobody locked on
    -- to, the nearest passer-by within sample_range is offered it. trace: the first so many changes
    -- of what you hold are logged (0 = none). template, icon, model (names the game knows) are
    -- left out: the camera's row, icon and model.
    wheel = { on = false, name = "Sample", near = false, trace = 6, redraw = 6 },
    referral = 25,               -- in 100 sales to a trusted customer: they bring a friend
    orders_max = 5,              -- orders at once, the one under way included (5 at most)
    wait_minutes = 180,          -- game minutes a customer waits past the time (2 real seconds each)
    stand_range = 110,           -- metres: a waiting customer is there when you are this close
    switch_range = 40,           -- metres: this close to another order that is due, it is the one under way
    walk_switch = 12,            -- set 53: walk this close to any waiting customer and he is the deal (any order)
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

local TAG = "drug_orders: "

-- What customers pay, from the game's own value of what the Plug sells (his price): a gram
-- twice his price a gram, an ounce 1.6 times, a pound 1.4, a kilo 1.3. For each drug: 1 g, 28 g,
-- 448 g, 1000 g; sizes in between along the line. A gram of Acid is a tab, of THC Vapes a vape.
local UNIT = { 1, 28, 448, 1000 }
-- Set 213 ("i want it top mimick real life profit margins", answered "Real prices everywhere"):
-- a gram is now its rough real street price in the United States (my figures, from memory; a
-- set of Purple Drank, a vape, a pill, a tab count as the gram), no longer twice the Plug's
-- price. An ounce pays 0.8 of the gram price a gram, a pound 0.7, a kilo 0.65, as before.
-- Was: Weed 32, Cocaine 86, Acid 40, Crystal 59, MDMA 120, Shrooms 32, Percocets 56, Purple
-- Drank 90, THC Vapes 92, Steroids 49, Crack 71 (set 212; 105 before that).
-- Set 215 ("i want it to be exact like real life", "Real bulk prices"): an ounce, a pound and a
-- kilo no longer pay 0.8, 0.7 and 0.65 of the gram price but about what such a buyer pays for
-- real (my figures, from memory): a little over the Plug's ounce price for an ounce, and less a
-- gram the more they take. Selling weight only pays when you buy under the Plug's price (the
-- other plugs, the port) or make it. Purple Drank counts in deuces of 2 oz (8 to a pint) at
-- $200. Was: Weed 10, 220, 3140, 6500; Cocaine 80, 1790, 25090, 52000; Purple Drank 160 a set.
local DRUGS = {
    { name = "Weed", 10, 200, 1900, 3800 },
    { name = "Cocaine", 80, 1300, 16500, 32000 },
    { name = "Acid", 10, 150, 1700, 3000 },
    { name = "Crystal", 30, 350, 3800, 7000 },
    { name = "MDMA", 60, 1000, 11500, 22000 },
    { name = "Shrooms", 9, 180, 1750, 3500 },
    { name = "Percocets", 30, 650, 9000, 19000 },
    { name = "Purple Drank", 200, 4100, 60500, 130000, sets = true },
    { name = "THC Vapes", 30, 560, 7200, 14000, each = true },
    { name = "Steroids", 50, 1000, 13000, 26000 },
    { name = "Crack", 90, 1250, 15500, 31000 },
}

-- Who texts you: the name, then the ped model that waits at the drop-off.
local CUSTOMERS = {
    "Marcus|13bb5f7616899f6d", "Dre|2a183feb65e84a8c", "Tony|6f4a92e77592f563", "Jay|2d0764b63ae0cb7e",
    "Kyle|f1b508c8730603af", "Rico|cb497456903293de", "Eddie|f77e3d519688c722", "Travis|d224e0da84676162",
    "Nico|f404154f7cfdecae", "Benny|d13b84fea300d58a", "Tasha|09ba59df13c72376", "Mia|9a3a5aaaee35d3e4",
    "Carmen|359c45c3dc9c9e9c", "Jade|da38b803052ade88", "Kayla|0fffdd3e009c810b", "Roxy|462ca4008ce9cb29",
    "Dee|3def2922a3d1af6b", "Lexi|2eba96a1a9ca9c32",
    "Kev|f1b508c8730603af", "Andre|2a183feb65e84a8c", "Luis|cb497456903293de", "Malik|6f4a92e77592f563",
    "Chris|13bb5f7616899f6d", "Omar|f404154f7cfdecae", "Danny|d224e0da84676162", "Ray|d13b84fea300d58a",
    "Shay|09ba59df13c72376", "Bri|9a3a5aaaee35d3e4", "Nia|359c45c3dc9c9e9c", "Gabi|da38b803052ade88",
}

-- Set 204 ("make it vagrants who buy crack and meth gangsters who buy coke or businessmen white
-- people aswell make it hippies and stuff who get weed and shrooms and gangsters who buy lean"):
-- who comes for an order goes by its drug, not by the name's own model above (that one is kept
-- for the line's saved rows only). All of them are the game's own street people, by the names
-- in bin\menyooStuff\names.json:
--   street  Vagrant, Junkie, Tweaker (men and women)                      Crack, Crystal
--   gang    FAP, San4San, La Polilla Negra, M7 Mara, Guardia; the women    Cocaine, Purple Drank
--           of Cash City, FAP, Final Chapter, Guardia, Kingfishers, M7 Mara
--   suit    Upscale Corporate Formal, Yacht Club                           Cocaine
--   hippie  Rural Hippie, Skater, Streetartist, Surf Trucker                Weed, Shrooms, Acid
--   party   Raver, Nightlife, Club Scene                                    MDMA
--   tweak   Tweaker (set 205)                                               Percocets (with gang)
--   muscle  Bodybuilder (set 205; four men, four women)                     Steroids
--   any     the everyday people from before                                 the rest (THC Vapes)
-- Set 205 ("make percocets gang members aswell and tweakers make steroids muscle people").
-- (Acid, MDMA and the rest are my picks; Yacht Club beside the suits too.) Where a drug has two
-- kinds, a name is always the same kind, and within the kind always the same person, so Kev
-- for Crack looks the same every time. A woman's name gets a woman. The game's models are
-- "mixed": it picks the face and skin itself, the script cannot.
local LOOKS = {
    girls = " Tasha Mia Carmen Jade Kayla Roxy Dee Lexi Shay Bri Nia Gabi ",
    street = { m = { "e020ef3a1a48776f", "f77e3d519688c722", "d13b84fea300d58a" },
        f = { "7a9f50487ff0af05", "3def2922a3d1af6b", "10300286a890fa8a" } },
    gang = { m = { "db2b16ea614df668", "206af37d527cb3e0", "344fa2b9a6aea164", "bc50b64d025b33b9", "b71ca950f8eadfe5",
            "99aab817c549b47e", "738d7dea1347ccc9", "704825b738d59ad6", "3a978560bd62cde3" },
        f = { "bd770653856867a6", "2565ff1b35c166f7", "1fbf3726a9b86031", "d507b1e6ed90a635", "e04258f0c2377648", "e0c62e31266a361a" } },
    suit = { m = { "37e46824de0001a9", "a2efdcfd54060a34" }, f = { "05fe32fb3876d61d", "f445696978a971d6" } },
    hippie = { m = { "6ef4793c748a91fe", "f1b508c8730603af", "7c560de7dd8b77c6", "1535286548f31f9b" },
        f = { "546cbe12770f487b", "0fffdd3e009c810b", "ab56d0ef8532666b" } },
    party = { m = { "b197486ab760eb5d", "f404154f7cfdecae", "cddd32ee706d9886" }, f = { "2eba96a1a9ca9c32", "462ca4008ce9cb29" } },
    tweak = { m = { "d13b84fea300d58a" }, f = { "10300286a890fa8a" } },
    muscle = { m = { "444a3c58ad0f621e", "542f18b85d3d83ee", "781360111f14c414", "9225e8c47d8b20ff" },
        f = { "13c00a129419acf3", "3813024236a7df99", "4693ec1a4f1dea29", "9849708444bd7373" } },
    any = { m = { "13bb5f7616899f6d", "2a183feb65e84a8c", "6f4a92e77592f563", "2d0764b63ae0cb7e", "cb497456903293de", "d224e0da84676162" },
        f = { "09ba59df13c72376", "9a3a5aaaee35d3e4", "359c45c3dc9c9e9c", "da38b803052ade88" } },
    by = { Crack = { "street" }, Crystal = { "street" }, Cocaine = { "gang", "suit" }, ["Purple Drank"] = { "gang" },
        Weed = { "hippie" }, Shrooms = { "hippie" }, Acid = { "hippie" }, MDMA = { "party" },
        Percocets = { "gang", "tweak" }, Steroids = { "muscle" } },
}

-- The model that comes for this drug under this name, and the kind's name (for the log).
local function look(drug, who)
    local h = 0
    for i = 1, #who do
        h = (h * 31 + string.byte(who, i)) % 100003
    end
    local kinds = LOOKS.by[DRUGS[drug].name]
    local kind = kinds ~= nil and kinds[h % #kinds + 1] or "any"
    local set = LOOKS[kind][string.find(LOOKS.girls, " " .. who .. " ", 1, true) and "f" or "m"]
    return set[(h // 7) % #set + 1], kind
end

-- FORK CHANGE: do they go for this drug: the kind of person it is (the lists above, as in the tutorial), or the area
-- (the weights of lib\drug_rivals.luau: its favourite, and what comes close to it). Second: the words for the log.
-- as: a kind that is known already ("street", "gang"). Third: 2 for the person, 1 for the area, 0 for neither.
function LOOKS.likes(drug, model, x, y, as)
    for _, kind in LOOKS.by[drug] or {} do
        if kind == as then
            return true, "what " .. kind .. " people like", 2
        end
        for _, list in LOOKS[kind] do
            if table.find(list, model) then
                return true, "what " .. kind .. " people like", 2
            end
        end
    end
    if LOOKS.rv then
        local w, place = LOOKS.rv.weights(x, y)
        local top = 0
        for _, n in w do
            top = math.max(top, n)
        end
        if (w[drug] or 0) >= top * 0.6 then
            return true, "popular in " .. tostring(place), 1
        end
        return false, "not what they or " .. tostring(place) .. " go for", 0
    end
    return false, "not what they go for", 0
end

-- What they write: the order ("3 g of Weed") and the dollars go in.
local LINES = {
    "yo you around? need %s, got $%d on me",
    "you holding? %s for $%d",
    "can you bring me %s? $%d cash",
    "need %s asap. $%d, come through",
}

-- Order sizes, smallest first: grams, and how a customer puts it.
local SIZE_G = { 1, 2, 3, 5, 7, 14, 28, 56, 112, 224, 448, 500, 1000, 2000, 3000, 5000, 10000 }
local SIZE_NAME = { "1 g", "2 g", "3 g", "5 g", "7 g", "half an ounce", "an ounce", "2 oz",
    "a quarter pound", "half a pound", "a pound", "half a kilo", "a kilo", "2 kilos", "3 kilos", "5 kilos", "10 kilos" }

-- Reputation tiers: the dollars earned at which each starts, what people ask for from then
-- on, and the first entry of SIZE_G that belongs to it.
local TIER_AT = { 0, 2500, 25000, 150000 }
local TIER_NAME = { "Corner dealer", "Ounce dealer", "Weight mover", "Kingpin" }
local TIER_SELLS = { "grams", "ounces", "pounds", "kilos" }
local TIER_FIRST = { 1, 6, 9, 12 }
local MODIFIERS = { 0x11, 0xA2, 0xA3, 0x12, 0xA4, 0xA5 }   -- Ctrl and Alt
-- Set 148 ("a tutorial overhaul so people know what they unlocked"): what each level opens up
-- (drug_plug.luau's stock and corners, its bodyguards, drug_cook.luau's workers), said once
-- when you reach it, with what the next one needs.
local TIER_NEW = {
    "",
    "customers buy ounces, the Plug stocks 3x",
    "customers buy pounds, corners (TURF WARS), bodyguards (lock on to your crew), cooks and grow rooms (TRAP, SPOTS, at a drug lab), supplying gangs (ask their men for the boss)",
    "customers buy kilos, 3 corners, the Plug stocks 20x",
}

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
local TPS = CONFIG.ticks_per_second

local tick = 0
local grams = {}           -- a copy of the stash, by drug index
local stash_note = nil     -- the stash text as it arrived, read in the tick
local have_stash = false
local has_any, has_stock = false, false   -- something in the stash; something you chose to sell
local skip = 0             -- the drugs you chose not to sell: 2^(i-1) added for DRUGS[i]
local px, py, pz = 0, 0, 0
local have_pos = false
local dealing = false
local offer = nil          -- the text on screen: { who, model, drug, qty, price, x, y, z, left, line, what }
local busy = false         -- an order you took is under way (drug_dropoff.luau has it)
local busy_until = 0       -- no sign of life from drug_dropoff.luau by this tick: the order is gone
local alive_note, done_note = false, nil
local next_order = 0       -- the tick at which the next text may come
local tries = 0            -- drop-off spots tried for the next text
local sales, earned = 0, 0
local tier = 1             -- your reputation tier, from the dollars earned
local rep_news = true      -- drug_plug.luau has not been told the tier yet
local want = nil           -- what the menu asked for: "deal", "yes" or "no"
local was_o, was_y, was_n, was_h = false, false, false, false
local dirty = true         -- the screen scripts need telling
local job_who, job_drug = "", ""   -- the order under way: who, and "drug=grams"
local risk, risk_text = 0, nil     -- the plugin's last word on trouble; what to say about it next
-- Set 45 ("looting someone after they robbed me doesnt give the drugs back"): after a robbery the
-- next waiting order started at once, and a new order near you made the plugin count what the
-- robbers took as gone. Until you have looted them (0x8C) or lost it (0x89), no order starts.
local rob_hold = 0
-- Set 47, the admin menu (drug_dealer.luau sends "drug_admin"): `next` is what the next order
-- will be ("rob", "gang", "crew"), `job` what the one under way was made.
local admin = { next = nil, job = nil }
local line = {}            -- your line: { who, model, fav (drug), loy, n (sales), hx, hy, hz (their part of town), at }
local line_ready = false   -- read from the save (or started) once the stash is known
local line_news = true     -- the screen scripts need the line again
local pending = nil        -- who texts next: { c, drug } (kept while a meeting spot is looked for)
local job_c = nil          -- the customer of the order under way, and where you meet
local job_x, job_y, job_z = 0, 0, 0
local job_safe = false     -- a trusted customer's order: the plugin is told no trouble
local line_step            -- (further down)
local queue = {}           -- orders taken and waiting: { c, who, model, drug, qty, price, x, y, z, what, due, slot, blip, q, q_next }
local job_o = nil          -- the order under way, as it was in the queue
local gm, last_mod = 0, nil   -- game minutes counted since this script loaded; the clock's minute of the day
local switching = nil      -- the order under way is being put back for this one
local go_next = nil        -- and once it is, this one starts
-- Set 200: posted up. on; x y z where; next the tick of the next walk-up; n served; miss spots
-- that failed; corner: on a corner of yours; mine your corners { x, y }; note drug_plug.luau's list
local post = { on = false, x = 0, y = 0, z = 0, next = 0, n = 0, miss = 0, corner = false, mine = {}, note = nil, ask = 0 }
local q_news = true        -- the app needs the list again
local q_loaded = false     -- the saved list has been read

for i = 1, #DRUGS do
    grams[i] = 0
end

-- Set 218 ("add stretching ... in a realistic way"): how pure each drug on you is, as
-- drug_dealer.luau says. A regular you sold cut product may notice: of 100, `notice` for every
-- per cent that is not the drug (80% pure: 30 of 100; 64%: 54), and then loses `loss` loyalty
-- instead of gaining one. Strangers and walk-ups say nothing. My picks.
CONFIG.cut = { notice = 1.5, loss = 2, pct = {} }
pcall(vise.events.on, "drug_cut", function(text)
    for name, n in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
        CONFIG.cut.pct[name] = tonumber(n)
    end
end)
-- Handlers only take note; the tick does the work.
pcall(vise.events.on, "drug_stash", function(text)
    stash_note = text
end)
pcall(vise.events.on, "drug_job_alive", function()
    alive_note = true
end)
pcall(vise.events.on, "drug_job_done", function(text)
    done_note = text
end)
pcall(vise.events.on, "drug_lost", function()
    want = "lost"
end)
pcall(vise.events.on, "drug_rep_ask", function()
    rep_news = true
end)
pcall(vise.events.on, "drug_cmd", function(text)
    if type(text) == "string" and string.sub(text, 1, 2) == "o|" then
        want = string.sub(text, 3)
    end
end)
pcall(vise.events.on, "drug_mine", function(text)       -- set 200: drug_plug.luau: your corners, "x,y,z|...;..."
    post.note = text
end)
pcall(vise.events.on, "drug_bust", function()           -- set 203: sold to an officer: he arrests you; nobody walks up for a while
    post.bust = true
end)
pcall(vise.events.on, "drug_ui", function(text)
    if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
        dirty, line_news = true, true
    end
end)

local function stored_number(key)
    local ok, value = pcall(CONFIG.sv_get, key)
    return (ok and type(value) == "number" and value >= 0) and math.floor(value) or 0
end

local level_note
local function say(text)
    vise.log(TAG .. text)
    pcall(vise.events.emit, "drug_state", "M|" .. text)
end

-- FORK CHANGE: the looks of a customer who has a
-- spot come from the game's own people there (scripts\lib\drug_locals.luau); look() above is left for when nobody is
-- known there. `near`: you are close, so the spot itself is asked. Not once he stands there, nor for a walk-up.
do      -- FORK CHANGE: one look and one area for everyone on your line (scripts\lib\drug_regulars.luau)
    local ok, m = pcall(require, "drug_regulars")
    LOOKS.re = ok and type(m) == "table" and type(m.init) == "function" and m or nil
    if LOOKS.re then
        LOOKS.re.init({ get = CONFIG.sv_get, set = CONFIG.sv_set, log = function(t) vise.log(TAG .. t) end, line = line })
    else
        vise.log(TAG .. "no lib\\drug_regulars.luau: customers change looks and meet you anywhere (" .. tostring(m) .. ")")
    end
end
function LOOKS.far(c)
    return LOOKS.re ~= nil and have_pos and LOOKS.re.far(c, px, py)
end
-- He is made as he is now: that is him from now on.
function LOOKS.keep(o)
    if LOOKS.re and o.c ~= nil and o.him == nil and LOOKS.re.look(o.who) == nil then
        LOOKS.re.keep(o.who, o.model)
        o.c.model = o.model
    end
end
function LOOKS.fit(o, near)
    if o.fit or o.q or o.him ~= nil then
        return false
    end
    local own = LOOKS.re and o.c ~= nil and LOOKS.re.look(o.who) or nil
    if own then
        o.model, o.fit = own, true
        vise.log(TAG .. "look: " .. o.who .. " as always (" .. own .. ")")
        return true
    end
    if not LOOKS.lo then
        return false
    end
    local girl = string.find(LOOKS.girls, " " .. o.who .. " ", 1, true) ~= nil
    local model, place
    if near then
        local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
        model, place = LOOKS.lo.live(o.who, girl, o.x, o.y, o.z, ok and me or nil)
    else
        model, place = LOOKS.lo.model(o.who, girl, o.x, o.y)
    end
    if model == nil then
        return false
    end
    o.model, o.fit = model, true
    LOOKS.keep(o)
    vise.log(TAG .. "look: " .. o.who .. " is one of the people seen " .. (near and "at the spot, in " or "in ") .. place .. " (" .. model .. ")")
    return true
end

do      -- FORK CHANGE: what rival dealers have on them (scripts\lib\drug_rivals.luau)
    local ok, m = pcall(require, "drug_rivals")
    LOOKS.rv = ok and type(m) == "table" and type(m.init) == "function" and m or nil
    if LOOKS.rv then
        LOOKS.rv.init({ tps = TPS, say = say, emit = function(k, v) pcall(vise.events.emit, k, v) end, log = function(t) vise.log(TAG .. t) end })
    else
        vise.log(TAG .. "scripts\\lib\\drug_rivals.luau did not load: " .. tostring(m))
    end
end
do      -- FORK CHANGE: the people of each area
    local ok, m = pcall(require, "drug_locals")
    LOOKS.lo = ok and type(m) == "table" and type(m.init) == "function" and m or nil
    if LOOKS.lo then
        LOOKS.lo.init({ get = CONFIG.sv_get, set = CONFIG.sv_set, tps = TPS, log = function(t) vise.log(TAG .. t) end })
    else
        vise.log(TAG .. "scripts\\lib\\drug_locals.luau did not load: " .. tostring(m))
    end
end

do      -- set 237: lib\drug_reach.luau (reach instead of levels); without it the levels are as before
    local ok, m = pcall(require, "drug_reach")
    local ok2, r = pcall(function()
        return m.make({ log = function(s) vise.log(TAG .. s) end, say = say, on = vise.events.on, emit = vise.events.emit,
            get = CONFIG.sv_get, set = CONFIG.sv_set, tps = TPS, line = line, look = look, drugs = DRUGS })
    end)
    admin.RE = (ok and ok2 and type(r) == "table" and r.on) and r or nil
    if not (ok and ok2) then
        vise.log(TAG .. "no reach, levels as before (scripts\\lib\\drug_reach.luau)")
    end
end
level_note = function()
    if admin.RE and admin.RE.rise(tier) then return end      -- set 237: the people say it
    say("Level up: " .. TIER_NAME[tier] .. ". New: " .. TIER_NEW[tier] .. "."
        .. (TIER_AT[tier + 1] and (" Next: " .. TIER_NAME[tier + 1] .. " at $" .. TIER_AT[tier + 1] .. " earned.") or ""))
end

pcall(vise.events.on, "drug_admin", function(text)
    admin.ask = type(text) == "string" and (text == "t|runs" and "gang" or text) or nil      -- FORK CHANGE: that test is a set-up too
end)

local function down(key)
    local ok, value = pcall(vise.input.is_key_down, key)
    return ok and value == true
end

local function modifier_down()
    for _, key in MODIFIERS do
        if down(key) then
            return true
        end
    end
    return false
end

-- The pause before the next text: shorter the more people have your number (6 = as it was,
-- 3 or fewer twice as long, 24 or more a quarter).
local function gap()
    local f = math.clamp(#line / CONFIG.line_speed[1], CONFIG.line_speed[2], CONFIG.line_speed[3])
    return tick + math.floor(math.random(CONFIG.order_gap_min, CONFIG.order_gap_max) / f * TPS)
end

local function tier_of(dollars)
    local t = 1
    for i = 2, #TIER_AT do
        if dollars >= TIER_AT[i] then
            t = i
        end
    end
    return admin.RE and admin.RE.of(t) or t
end

-- True when you chose to sell DRUGS[i] (the menu's page SELLING).
local function selling(i)
    return skip // 2 ^ (i - 1) % 2 < 1
end

-- What of DRUGS[i] is not promised yet: the stash less the orders you took.
local function avail(i)
    local g = grams[i] - (job_o ~= nil and job_o.drug == i and job_o.qty or 0)
    for _, o in queue do
        if o.drug == i then
            g -= o.qty
        end
    end
    return g
end

-- Is there anything in the stash, and anything in it that you chose to sell?
local function count_stock()
    has_any, has_stock = false, false
    for i = 1, #DRUGS do
        if grams[i] > 0 then
            has_any = true
            has_stock = has_stock or selling(i)
        end
    end
end

local function read_stash(text)
    for i, drug in DRUGS do
        grams[i] = tonumber(string.match(text, drug.name .. "=(%d+)")) or 0
    end
    have_stash = true
    count_stock()
end

-- (The functions from here on are kept small on purpose: a lone big one costs this script
-- a 32 KB page of its 1 MiB. mods\drug_dealer\offline-test\who.sh shows what costs what.)
-- set 237: supply droughts (lib\drug_drought.luau; nil = none, as before)
CONFIG.dro = (function() local ok, m = pcall(require, "drug_drought") if ok and type(m) == "table" then return m.listen(say) end vise.log(TAG .. "lib drug_drought missing: no droughts") return nil end)()
local spot_ok, SPOT = pcall(require, "drug_spot")
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
local GR_ok, GR = pcall(require, "drug_ring")       -- set 233: the game's own ringtone
GR_ok = GR_ok and type(GR) == "table" and type(GR.ring) == "function" and type(GR.step) == "function"
-- A walkable spot some way off, or nothing.
-- Near the customer's part of town when it is known and not too far (two tries in three),
-- else around you.
-- Set 189z: the plugs' spots, by who sent them ("a" the Plug, "p" the plugs to find and the port).
local AVOID = {}
pcall(vise.events.on, "drug_plug_spots", function(text)
    local src, list = string.match(tostring(text), "^(%w+)|(.*)$")
    if src then
        local t = {}
        for x, y in string.gmatch(list, "([-%d%.]+),([-%d%.]+)") do
            table.insert(t, { tonumber(x), tonumber(y) })
        end
        AVOID[src] = t
    end
end)
-- FORK CHANGE: gang blocks (lib\drug_turf.luau tells them every 5 s: "x|y|side|leave;..."). A phone meet stays off a block
-- a gang holds, and 30 m round it, unless you sell there with that gang's leave. After 16 tries without a place it may be
-- on one after all (somebody who lives in the middle of a block still has to meet you somewhere).
-- A meet by a gang's ground may be a set-up, and the player can tell so going in. But turf is a sign, not a giveaway: `share` of 100 texts from somebody who lives near a block (and is
-- not yet trusted) ask for a meet right beside it, in the strip of `margin` metres round the block that no other meet
-- uses; `bad` of 100 of those are a set-up, the rest are honest. Saying no to such a text, or leaving it, costs nothing.
local TURF = { blocks = {}, margin = 30, said = 0, share = 8, bad = 35, reach = 450, aim = nil, test = false }
pcall(vise.events.on, "drug_turf_blocks", function(text)
    local t = {}
    for part in string.gmatch(tostring(text), "[^;]+") do
        local x, y, side, leave, gang = string.match(part, "^([-%d%.]+)|([-%d%.]+)|([%d%.]+)|(%d)|?([^|]*)")
        if x and leave == "0" then
            table.insert(t, { tonumber(x), tonumber(y), tonumber(side) / 2 + TURF.margin, gang ~= "" and gang or nil })
        end
    end
    TURF.blocks = t
end)
-- On a gang's block or the strip round it (whatever try it is).
local function turf_at(x, y)
    for _, b in TURF.blocks do
        if math.abs(x - b[1]) < b[3] and math.abs(y - b[2]) < b[3] then
            return b
        end
    end
    return nil
end
-- In the strip round block b: outside the block itself (9 m clear), so its men do not take it for a sale on their ground.
local function turf_strip(b, x, y)
    local d = math.max(math.abs(x - b[1]), math.abs(y - b[2]))
    return d > b[3] - TURF.margin + 9 and d < b[3]      -- (9 m: the turf part goes by where YOU stand, up to a second late)
end
local function on_turf(x, y)
    if tries >= 16 or TURF.aim then      -- (a meet beside turf: drug_orders looks at the strip itself)
        return false
    end
    if turf_at(x, y) then
        TURF.said += 1
        if TURF.said % 40 == 1 then
            vise.log(TAG .. "meeting spot: not on a gang's block (" .. TURF.said .. " places passed over so far)")
        end
        return true
    end
    return false
end
local function near_plug(x, y)
    if on_turf(x, y) then
        return true
    end
    local r2 = CONFIG.plug_clear * CONFIG.plug_clear
    for k, t in AVOID do
        for _, q in (k == "open" and {} or t) do
            if (q[1] - x) ^ 2 + (q[2] - y) ^ 2 < r2 then
                return true
            end
        end
    end
    return false
end

-- (Set 200: with near_lo and near_hi, a spot that many metres from you for a walk-up to come from.)
local function find_spot(c, near_lo, near_hi)
    local home = near_lo == nil and c ~= nil and c.hx ~= nil and not admin.here
        and (LOOKS.re ~= nil or (c.hx - px) ^ 2 + (c.hy - py) ^ 2 < 1500 * 1500 and tries % 3 ~= 2)      -- FORK CHANGE: always where they live
    local cx, cy, cz, lo, hi = px, py, pz, near_lo or CONFIG.drop_min, near_hi or CONFIG.drop_max
    if home then
        cx, cy, cz, lo, hi = c.hx, c.hy, c.hz, 20, 140
        if LOOKS.re ~= nil and LOOKS.re.CONFIG.home_hi then      -- FORK CHANGE: a wider round (the same beach four times)
            lo, hi = LOOKS.re.CONFIG.home_lo, LOOKS.re.CONFIG.home_hi
        end
        local d2 = (c.hx - px) ^ 2 + (c.hy - py) ^ 2      -- in their area but the map round their home may not be there: round you as well
        if d2 > 350 * 350 and d2 < 700 * 700 and tries % 2 == 1 then
            home, cx, cy, cz, lo, hi = false, px, py, pz, CONFIG.drop_min, CONFIG.drop_max
        end
    end
    if TURF.aim and near_lo == nil then      -- FORK CHANGE: beside a gang's block: round a point of the strip
        home, cx, cy, cz, lo, hi = false, TURF.aim[1], TURF.aim[2], TURF.aim[3], 0, 20
    end
    local angle = math.random() * 2 * math.pi
    local far = lo + math.random() * (hi - lo)
    local ok, x, y, z = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3",
        cx + math.sin(angle) * far, cy + math.cos(angle) * far, cz, 100.0, 3)
    tries += 1
    if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or x ~= x or (x == 0 and y == 0) then
        return nil
    end
    local _, i = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
    if type(i) == "number" and i ~= 0 then      -- set 70: never inside a building
        -- Set 189z14 ("no one is ordering", at the port): the whole port is one "interior" to the
        -- game (the same number hundreds of metres apart), so every spot around it was thrown
        -- out and nobody could text. A building is small: where the ground 60 m off on three
        -- sides or more has the same number, it is open ground and the spot is kept.
        local open = AVOID.open
        if open == nil then
            open = {}
            AVOID.open = open
        end
        if open[i] == nil then
            local same = 0
            for k = 0, 3 do
                local a = k * math.pi / 2
                local _, j = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x + math.sin(a) * 60, y + math.cos(a) * 60, z)
                same += (j == i) and 1 or 0
            end
            open[i] = same >= 3
            vise.log(TAG .. "interior " .. i .. (open[i] and " is open ground (" .. same .. " of 4 sides 60 m off are the same): spots there are fine"
                or " is a building: no spots inside"))
        end
        if not open[i] then
            return nil
        end
    end
    local dx, dy = x - cx, y - cy
    local d = math.sqrt(dx * dx + dy * dy)
    if d < lo * 0.6 or d > hi * 1.4 + (TURF.aim and 12 or 0) or (home and (x - px) ^ 2 + (y - py) ^ 2 < CONFIG.meet_clear ^ 2) then
        return nil
    end
    if near_lo ~= nil then          -- set 200: on your level, or he could not walk to you
        if math.abs(z - pz) > 6 then
            return nil
        end
        return x, y, z
    end
    if near_plug(x, y) then         -- set 189z
        return nil
    end
    return x, y, z
end

-- A drug you have and sell, or nothing.
local function pick_drug()
    local pick, n = nil, 0
    for i = 1, #DRUGS do
        if avail(i) >= 1 and selling(i) then
            n += 1
            if math.random(n) == 1 then
                pick = i
            end
        end
    end
    return pick
end

-- How much they want and what they pay: the entry of SIZE_G, and the dollars.
-- Up to the biggest size your reputation and your stash allow, big ones more often.
-- (Set 200: `cap`: no more grams than this, for a walk-up; `over`: more grams than this, for a
-- text while you are posted up, and nothing when your reputation or stash has no such size.)
local function size_and_price(pick, loy, cap, over)
    local top = tier < #TIER_AT and TIER_FIRST[tier + 1] - 1 or #SIZE_G
    while top > 1 and (SIZE_G[top] > avail(pick) or (cap ~= nil and SIZE_G[top] > cap)) do
        top -= 1
    end
    -- A loyal customer leans to the bigger sizes.
    local k = math.max(1, math.ceil(top * math.random() ^ (1 / (2 + loy / 3))))
    if over ~= nil then
        local lo = 1
        while lo <= top and SIZE_G[lo] <= over do
            lo += 1
        end
        if lo > top then
            return nil
        end
        k = math.max(lo, k)
    end
    -- The going rate for that much (see DRUGS), a tenth under to 15% over, in round money.
    local g, d, t = SIZE_G[k], DRUGS[pick], 1
    while t < 3 and g >= UNIT[t + 1] do
        t += 1
    end
    local a, b = d[t] / UNIT[t], d[t + 1] / UNIT[t + 1]
    local p = g * a * (b / a) ^ (math.log(g / UNIT[t]) / math.log(UNIT[t + 1] / UNIT[t]))
    if g > UNIT[4] then      -- set 215: past a kilo the kilo rate, 2% less each doubling (the line fell too far)
        p = g * b * 0.98 ^ (math.log(g / UNIT[4]) / math.log(2))
    end
    p *= 0.9 + math.random() * 0.25
    p *= CONFIG.dro and CONFIG.dro.premium(d.name) or 1      -- set 237: scarce, so a bit more
    local step = p < 20 and 1 or p < 200 and 5 or p < 1000 and 10 or p < 5000 and 50 or 100
    return k, math.max(1, math.floor(p / step + 0.5) * step)
end

local function what_of(pick, k)
    local name = DRUGS[pick].name
    if DRUGS[pick].sets then      -- set 166
        return SIZE_G[k] .. (SIZE_G[k] == 1 and " deuce of " or " deuces of ") .. name
    end
    if not DRUGS[pick].each then
        return SIZE_NAME[k] .. " of " .. name
    end
    return SIZE_G[k] .. " " .. (SIZE_G[k] == 1 and string.sub(name, 1, -2) or name)
end

-- ---- Your line ------------------------------------------------------------------------
local function line_find(who)
    for _, c in line do
        if c.who == who then
            return c
        end
    end
    return nil
end

-- Saved as "who|model|drug|loyalty|sales|x|y|z;...", and told to the screen scripts.
local line_save
if LOOKS.re then      -- FORK CHANGE: lib\drug_regulars.luau moves customers who share one home point apart, and keeps that
    LOOKS.re.hook = { keep = function() line_save() end, off = function(x, y) return turf_at(x, y) ~= nil end }
end
function line_save()
    local parts, tell = table.create(#line), table.create(#line)
    for i, c in line do
        parts[i] = string.format("%s|%s|%s|%d|%d|%s", c.who, c.model, DRUGS[c.fav].name, c.loy, c.n,
            c.hx ~= nil and string.format("%.1f|%.1f|%.1f", c.hx, c.hy, c.hz) or "")
        tell[i] = c.who .. ":" .. c.loy
    end
    pcall(CONFIG.sv_set, "line", table.concat(parts, ";"))
    vise.log(TAG .. "line: " .. table.concat(tell, ","))
    line_news = true
end

local function line_load(text)
    for item in string.gmatch(text, "[^;]+") do
        local who, model, drug, loy, n, rest = string.match(item, "^(.-)|(.-)|(.-)|(%d+)|(%d+)|?(.*)$")
        for i, d in DRUGS do
            if d.name == drug and not line_find(who) then
                local c = { who = who, model = model, fav = i, loy = math.min(10, tonumber(loy)), n = tonumber(n), at = 0 }
                local x, y, z = string.match(rest, "^([-%d.]+)|([-%d.]+)|([-%d.]+)$")
                c.hx, c.hy, c.hz = tonumber(x), tonumber(y), tonumber(z)
                table.insert(line, c)
            end
        end
    end
end

-- Set 237 (snitch, lib\drug_snitch.luau): people on your line get locked up, and some talk.
CONFIG.sn = select(2, pcall(require, "drug_snitch"))
if type(CONFIG.sn) ~= "table" or type(CONFIG.sn.step) ~= "function" or type(CONFIG.sn.init) ~= "function"
    or not CONFIG.sn.init({ sv_get = CONFIG.sv_get, sv_set = CONFIG.sv_set, say = say, line_save = line_save, drugs = DRUGS, tps = TPS, tag = TAG }) then
    CONFIG.sn = nil
    vise.log(TAG .. "lib\\drug_snitch.luau is missing: nobody on your line gets locked up")
end

-- Someone new has your number: a name nobody on your line has. Nil when the line is full.
-- (FORK CHANGE: seen: { model, girl, who } of the person you met, when it is one.)
local function line_add(fav, x, y, z, loy, seen)
    local free = {}
    for _, s in CUSTOMERS do
        local name = string.match(s, "^(.-)|")
        if seen and ((seen.who and seen.who ~= name) or (seen.girl ~= nil and seen.girl ~= (string.find(LOOKS.girls, " " .. name .. " ", 1, true) ~= nil))) then
            continue
        end
        if not line_find(string.match(s, "^(.-)|")) and not (CONFIG.away and CONFIG.away(string.match(s, "^(.-)|"))) then      -- (set 237 merge: not the name of someone away)
            table.insert(free, s)
        end
    end
    if #line >= CONFIG.line_max or #free == 0 or (CONFIG.burner.m and CONFIG.burner.m.slow()) then      -- (set 237: after a new number)
        return nil
    end
    local who, model = string.match(free[math.random(#free)], "(.-)|(.*)")
    local c = { who = who, model = model, fav = fav, loy = loy or 3, n = 0, hx = x, hy = y, hz = z, at = tick + 60 * TPS }
    if seen and seen.model then
        c.model = seen.model
    end
    if LOOKS.re then
        LOOKS.re.keep(who, seen and seen.model or nil)
    end
    table.insert(line, c)
    line_save()
    return c
end

-- Set 237 ("burner"): a new number when the police are on to you (the app's LINE page, "Drop
-- this number"; the work is lib\drug_burner.luau). The people on your line with less than `keep`
-- loyalty never hear the new number; the others get it by word of mouth, the first after
-- back_first game minutes, the rest within back_minutes (a game day), and text again
-- back_text seconds later. Heat goes down by heat_drop (drug_dealer.luau's). For slow_days
-- game days slow_pct of 100 new numbers do not stick, and for cool_days it cannot be done
-- again. It takes heat level heat_from (3 = HOT) and `price` dollars (0 = free), asked of
-- drug_plug.luau, which has pay_wait seconds to answer; the app waits sure_seconds for the
-- second press. Saved every save_minutes game minutes while something runs. All my picks.
-- on = false: none of it.
CONFIG.burner = { on = true, price = 150, heat_from = 3, heat_drop = 35, keep = 5, back_first = { 20, 60 }, back_minutes = 1440,
    back_text = { 20, 90 }, cool_days = 5, slow_days = 2, slow_pct = 50, pay_wait = 6, sure_seconds = 8, save_minutes = 30 }
CONFIG.burner.m = CONFIG.burner.on and (function()
    local ok, m = pcall(require, "drug_burner")
    if ok and type(m) == "table" and type(m.orders) == "function" then
        return m.orders({ B = CONFIG.burner, C = CONFIG, line = line, DRUGS = DRUGS, TAG = TAG, save = line_save, find = line_find, say = say,
            now = function()
                return tick, gm, TPS
            end,
            busy = function(c)
                local has = c == job_c or (offer ~= nil and offer.c == c) or (pending ~= nil and pending.c == c)
                for _, o in queue do
                    has = has or o.c == c
                end
                return has
            end })
    end
    vise.log(TAG .. "lib\\drug_burner.luau is not there: no new number to get, as before")
    return false
end)()
-- Set 237 merge: off the line for now, not gone (inside: lib\drug_snitch.luau; finding the new
-- number: lib\drug_burner.luau). Used by lib\drug_tick.luau and line_add.
CONFIG.away = function(who)
    return (CONFIG.sn ~= nil and type(CONFIG.sn.away) == "function" and CONFIG.sn.away(who))
        or (CONFIG.burner.m and CONFIG.burner.m.away and CONFIG.burner.m.away(who)) or false
end

local function line_drop(c)
    local i = c ~= nil and table.find(line, c) or nil
    if i ~= nil then
        table.remove(line, i)
        line_save()
    end
    return i ~= nil
end

-- Set 237 (loyalty): how standing reads and sounds, and a text left unanswered while you were
-- plainly busy costs nothing (lib\drug_loyalty.luau; its CONFIG.on = false: all as before).
post.sd = select(2, pcall(require, "drug_loyalty"))
if type(post.sd) ~= "table" or type(post.sd.let) ~= "function" then
    post.sd = nil
    vise.log(TAG .. "standing: lib\\drug_loyalty.luau is missing: loyalty shows and counts as before")
elseif not post.sd.CONFIG.on then
    post.sd = nil
else
    post.sd.watch()
end

-- Loyalty up or down; at nothing they leave.
local function line_loy(c, d)
    if c == nil or table.find(line, c) == nil then
        return
    end
    c.loy = math.clamp(c.loy + d, 0, 10)
    if post.sd then post.sd.moved(c, d, say) end        -- set 237
    if c.loy > 0 then
        line_save()
    elseif line_drop(c) then
        say(c.who .. " found another plug. " .. #line .. " left on your line.")
    end
end

-- The first time the stash is known: the saved line, or a new one from the Plug (bigger for
-- whoever had sales before set 39).
local function line_begin()
    line_ready = true
    math.randomseed(math.floor(math.abs(px * 1000 + py * 3571 + pz * 17) + tick * 7919) % 2147483647)
    local ok, text = pcall(CONFIG.sv_get, "line")
    if ok and type(text) == "string" then
        line_load(text)
        line_save()
        return
    end
    local n = math.min(CONFIG.line_start + sales // 6, 10)
    for _ = 1, n do
        local c = line_add(pick_drug() or 1, nil, nil, nil, sales == 0 and 3 or math.random(3, 6))
        if c ~= nil then
            c.at = 0
        end
    end
    say(sales == 0 and ("The Plug gave you " .. #line .. " numbers. Offer samples to get more.")
        or (#line .. " regulars have your number. Offer samples to get more."))
end

-- Who texts next, likelier the more loyal; their drug, or another you have (seven times in
-- ten) when you are out of theirs. Nil: nobody, or they wanted what you have not got.
local function choose_next()
    local c, total = nil, 0
    for _, e in line do
        local has = job_c == e
        for _, o in queue do
            has = has or o.c == e
        end
        if (tick >= e.at or admin.now) and not has then      -- (set 189z14: the admin row asks anyone)
            local w = (2 + e.loy) / (LOOKS.far(e) and LOOKS.re.CONFIG.far_share or 1)      -- FORK CHANGE: people near you first
            if admin.now and LOOKS.far(e) then
                w /= 1000
            end
            total += w
            if math.random() * total < w then
                c = e
            end
        end
    end
    -- Set 234 ("make sure that I get calls from customers"): a line that has shrunk below the
    -- Plug's first numbers (robbers and lost regulars leave it) fills up again by word of mouth,
    -- one number at a time, so there is always somebody who can text.
    if c == nil and #line < CONFIG.line_start and not (CONFIG.burner.m and CONFIG.burner.m.wait()) then      -- (set 237: not while your loyal ones are still finding the new number)
        local f = LOOKS.re and line[math.random(math.max(1, #line))] or nil      -- FORK CHANGE: a friend lives where they live
        local e = line_add(pick_drug() or 1, f and f.hx, f and f.hy, f and f.hz, 3)
        if e ~= nil then
            e.at = tick + 20 * TPS
            vise.log(TAG .. e.who .. " got your number from a friend: " .. #line .. " on your line")
            say(e.who .. " got your number from a friend. " .. #line .. " on your line.")
        end
    end
    if c == nil then
        next_order = tick + 15 * TPS
        return nil
    end
    -- Set 189z14: they wait for their next text only once this one has come. Before, a text
    -- that found no place to meet still made them wait four minutes, so a bad area (or a few
    -- presses of the admin row) left nobody to text.
    local d = (avail(c.fav) >= 1 and selling(c.fav)) and c.fav or nil
    if d == nil then        -- (set 234: always another you have; it was seven times in ten)
        d = pick_drug()
    end
    d = CONFIG.dro and CONFIG.dro.want(d, DRUGS, avail, selling) or d      -- set 237
    if d == nil then
        c.at = tick + math.floor((CONFIG.reorder_seconds - c.loy * 12) * (0.75 + math.random() * 0.5) * TPS)
        vise.log(TAG .. c.who .. " wanted " .. DRUGS[c.fav].name .. " and you had none")
        if admin.now then
            admin.now = nil
            say("Admin: you have nothing you sell right now.")
        end
        line_loy(c, -1)
        next_order = tick + 10 * TPS
        return nil
    end
    return { c = c, drug = d }
end

-- One try at a new text: who, a spot, a size and a price.
local function try_new_offer()
    pending = pending or choose_next()
    local p = pending
    if p == nil or avail(p.drug) < 1 then
        pending = nil
        return
    end
    -- Set 200: posted up, the small orders walk up to you. A text is for more than that, and
    -- none comes when your reputation or stash has nothing that big (they keep their turn).
    local over = post.on and CONFIG.post.max_g or nil
    local small = false
    if over ~= nil and size_and_price(p.drug, p.c.loy, nil, over) == nil then
        -- FORK CHANGE: under $2,500 earned nobody asks for more than 7 g, so posted up no text ever came. Now one
        -- comes for an ordinary amount, only not as often.
        post.text = post.text or tick + math.random(CONFIG.post.text_first[1], CONFIG.post.text_first[2]) * TPS
        if tick < post.text and not admin.now then
            pending = nil
            next_order = post.text
            return
        end
        over, small = nil, true
    end
    -- FORK CHANGE: a test text while nobody on your line lives around here: they come over to you, this once.
    local far = LOOKS.far(p.c)
    admin.here = nil      -- (a test text meets where they live too: you drive there)
    local x, y, z = nil, nil, nil
    local known_n = nil
    -- FORK CHANGE: now and then beside a gang's block (see TURF above). Rolled once a text; given up after 10 tries.
    if p.turf == nil then
        p.turf = false
        local c = p.c
        if LOOKS.re ~= nil and c.hx ~= nil and (TURF.test or (c.loy < CONFIG.trusted and admin.job == nil and math.random(100) <= TURF.share)) then
            local best, bd = nil, TURF.reach
            for _, b in TURF.blocks do
                local d = math.max(0, math.max(math.abs(c.hx - b[1]), math.abs(c.hy - b[2])) - b[3])
                if d < bd then
                    best, bd = b, d
                end
            end
            p.turf = best or false
            if TURF.test then
                say(best and "Test: this text asks for a meet beside gang turf." or "Test: no gang block within " .. TURF.reach .. " m of where " .. c.who .. " lives.")
                TURF.test = false
            end
        end
    end
    if p.turf and tries >= 10 then
        vise.log(TAG .. "meeting spot: no place beside the gang's block for " .. p.c.who .. " in 10 tries: an ordinary one")
        p.turf = false
    end
    if p.turf then
        local b = p.turf
        local h, side, along = b[3] - TURF.margin / 2 + 4, math.random(4), (math.random() * 2 - 1) * (b[3] - TURF.margin / 2)
        local ax = side == 1 and b[1] + h or side == 2 and b[1] - h or b[1] + along
        local ay = side == 3 and b[2] + h or side == 4 and b[2] - h or b[2] + along
        if (ax - px) ^ 2 + (ay - py) ^ 2 < 350 ^ 2 then      -- the map is there: the game finds the ground
            TURF.aim = { ax, ay, pz }
            x, y, z = find_spot(p.c)
            TURF.aim = nil
        else
            tries += 1
            local s, n = LOOKS.re.spot({ who = p.c.who, hx = b[1], hy = b[2] }, function(kx, ky)
                return not turf_strip(b, kx, ky)
            end)
            if s then
                x, y, z, known_n = s[1], s[2], s[3], n
            end
        end
        if x ~= nil and (not turf_strip(b, x, y) or (x - px) ^ 2 + (y - py) ^ 2 < 60 ^ 2) then
            x = nil
        end
        if x == nil then
            return
        end
    end
    -- The map is only there for a few hundred metres round you: further off the game finds no ground to meet on
    -- ("no place to meet" when you were 1,100 m from everybody's home). So: places known to work there.
    local off = LOOKS.re ~= nil and p.c.hx ~= nil and (p.c.hx - px) ^ 2 + (p.c.hy - py) ^ 2 > 350 * 350
    if x == nil and LOOKS.re ~= nil and p.c.hx ~= nil and (off and (tries == 0 or tries >= 6) or tries >= 22) then
        local s, n = LOOKS.re.spot(p.c, function(ax, ay)
            -- (never right by you: one meet was the very place you had just sold at)
            local hit = near_plug(ax, ay) or (busy and (job_x - ax) ^ 2 + (job_y - ay) ^ 2 < 15 ^ 2) or (ax - px) ^ 2 + (ay - py) ^ 2 < CONFIG.meet_clear ^ 2

            for _, o in queue do
                hit = hit or (o.x - ax) ^ 2 + (o.y - ay) ^ 2 < 15 ^ 2
            end
            return hit
        end)
        if s and (n >= 3 or tries >= 6) then
            x, y, z = s[1], s[2], s[3]
            known_n = n
            vise.log(TAG .. "meeting spot: one of " .. n .. " known where " .. p.c.who .. " lives")
        end
    end
    if x == nil then
        x, y, z = find_spot(p.c)
        if spot_ok then     -- set 113: alleys and quiet corners first (lib\drug_spot.luau)
            x, y, z = SPOT.pick(p, x, y, z, tries, N)
        end
    end
    local found = x ~= nil and known_n == nil and not p.turf
    if x ~= nil and known_n == nil and not p.turf and tries < 12 and LOOKS.re ~= nil and LOOKS.re.stale ~= nil and (LOOKS.re.stale(p.c.who, x, y)) then
        x = nil      -- FORK CHANGE: not where you met them the last few times
    end
    if x == nil then
        return
    end
    if LOOKS.re ~= nil and LOOKS.re.met ~= nil then
        local _, near = LOOKS.re.stale(p.c.who, x, y)
        vise.log(TAG .. string.format("meeting spot: %s at %.0f %.0f, %s, %s; %d places known round their home", p.c.who, x, y,
            known_n and "one of " .. known_n .. " known places" or "found by the game on try " .. tries,
            near and string.format("%.0f m from the nearest of their last meets", near) or "their first remembered meet", LOOKS.re.count(p.c)))
        if p.turf then
            vise.log(TAG .. "meeting spot: beside " .. (p.turf[4] or "a gang") .. "'s block (the strip round it)")
        end
        LOOKS.re.met(p.c.who, x, y)
        if found then
            LOOKS.re.found(x, y, z)
        end
    end
    pending = nil
    local c, pick = p.c, p.drug
    c.at = tick + math.floor((CONFIG.reorder_seconds - c.loy * 12) * (0.75 + math.random() * 0.5) * TPS)
    if admin.here then
        vise.log(TAG .. "a test: nobody on your line lives around here, so " .. c.who .. " comes over")
    end
    local there = LOOKS.re and LOOKS.re.place(admin.here and x or c.hx or x, admin.here and y or c.hy or y) or nil
    admin.now, admin.here = nil, nil
    local k, price = size_and_price(pick, c.loy, nil, over)
    if c.loy >= 8 then
        price = math.floor(price * 1.1 + 0.5)       -- a tip
    end
    local model, kind = look(pick, c.who)       -- set 204: who comes goes by the drug
    offer = { who = c.who, model = model, c = c, drug = pick, qty = SIZE_G[k], price = price, x = x, y = y, z = z,
        left = CONFIG.offer_seconds * TPS, turf = p.turf or nil,
        what = what_of(pick, k) }
    vise.log(TAG .. "look: " .. c.who .. " for " .. DRUGS[pick].name .. " is one of the " .. kind .. " people (" .. model .. ")")
    LOOKS.fit(offer)        -- FORK CHANGE: or one of the people of that area
    offer.line = string.format(LINES[math.random(#LINES)], offer.what, price)
    if post.sd then offer.line = post.sd.text(c, offer.what, price, offer.line) end        -- set 237
    if post.po then post.po.offer(offer) end        -- set 237 (poach): one of his asks his price
    if c.out then       -- set 237 (snitch): "I'm out."
        offer.line, c.out = c.out .. offer.line, nil
    end
    if there then       -- FORK CHANGE: where it is, before you say yes
        offer.line = offer.line .. (string.find(offer.line, "[%.%?!]$") and " " or ". ") .. (offer.turf
            and "Meet me over by " .. (offer.turf[4] and offer.turf[4] .. " turf" or "the gang's block") .. " in " .. there .. "."
            or "Meet me in " .. there .. ".")
    end
    tries = 0
    dirty = true
    if small then
        post.text = tick + math.random(CONFIG.post.text_gap[1], CONFIG.post.text_gap[2]) * TPS
    end
    vise.log(TAG .. "text from " .. offer.who .. " (loyalty " .. c.loy .. "): " .. offer.line)
end

-- After a sale, a trusted customer sometimes gives a friend your number.
local function referral(c)
    if math.random(100) > (LOOKS.re and LOOKS.re.word(c.loy, CONFIG.trusted) or c.loy < CONFIG.trusted and 0 or CONFIG.referral) then      -- FORK CHANGE
        return
    end
    local new = line_add(math.random(2) == 1 and c.fav or (pick_drug() or c.fav), c.hx, c.hy, c.hz)
    if new ~= nil then
        if CONFIG.RISK then pcall(CONFIG.RISK.joined, new.who, c.who) end      -- set 237 (risk): vouched for
        say(c.who .. ": my friend " .. new.who .. " wants in, I gave them your number. " .. #line .. " on your line.")
    end
end

-- Set 237 (risk): who turns out to be police or a robber follows from what you did
-- (lib\drug_risk.luau, with its own CONFIG). Without the file: the flat odds, as before.
CONFIG.RISK = select(2, pcall(require, "drug_risk"))
if type(CONFIG.RISK) == "table" and type(CONFIG.RISK.setup) == "function" then
    CONFIG.RISK = select(2, pcall(CONFIG.RISK.setup, { N = N, down = down, say = say, find = line_find, line = line,
        CONFIG = CONFIG, TPS = TPS, TAG = TAG }))
end
if type(CONFIG.RISK) == "string" then
    vise.log(TAG .. "no lib\\drug_risk.luau, trouble comes by the flat odds (" .. CONFIG.RISK .. ")")
end
CONFIG.RISK = type(CONFIG.RISK) == "table" and CONFIG.RISK or nil
CONFIG.rob_of = CONFIG.RISK and CONFIG.RISK.rob or function(base) return base end
-- For the plugin: how often trouble comes. None at a trusted customer's order.
local function risk_line()
    local f, safe = admin.job, job_safe or admin.job == "crew"
    if CONFIG.own_trap == "bad" then      -- FORK CHANGE: a set-up of lib\drug_setup.luau: the plugin keeps out of it
        f, safe = nil, true
    end
    local walk = job_o ~= nil and job_o.walk == true        -- set 200: a walk-up has its own odds, and no gang trap
    -- FORK CHANGE: a real passer-by may rob you too (lib\drug_stickup.luau, in drug_dropoff.luau)
    pcall(vise.events.emit, "drug_job_rob", tostring(f == "rob" and 100 or (safe or f == "gang" or not walk) and 0
        or CONFIG.rob_of(CONFIG.post.rob, job_o)))
    vise.log(string.format("drug_dealer: RISK %d %d %d %d",
        f == "rob" and 100 or (safe or f == "gang") and 0 or CONFIG.rob_of(walk and CONFIG.post.rob or CONFIG.rob_chance, job_o),      -- (set 237: times the order's factor)
        f == "gang" and 100 or (safe or f == "rob" or walk or CONFIG.own_trap) and 0 or CONFIG.gang_chance, CONFIG.gang_size, CONFIG.rob_cash))
end

-- Set 200: no longer posted up.
local function post_end(why, text)
    if not post.on then
        return
    end
    post.on, post.corner = false, false
    dirty = true
    vise.log(TAG .. "post up: over (" .. why .. "), " .. post.n .. " walk-ups came")
    if text ~= nil then
        say(text)
    end
end

-- Set 237 (customers on tick, "I get paid Friday"): lib\drug_tick.luau has all of it. Not there:
-- one line in the log; switched off there: nothing; either way everything is as it was.
CONFIG.tk = (function()
    local ok, m = pcall(require, "drug_tick")
    if ok and type(m) == "table" and type(m.orders) == "function" then
        ok, m = pcall(m.orders, { line = line, loy = line_loy, drop = line_drop, say = say, get = CONFIG.sv_get, set = CONFIG.sv_set, away = CONFIG.away,
            ready = function() return line_ready end, sales = function() return sales end,
            earn = function(n) earned += n; pcall(CONFIG.sv_set, "earned", earned); dirty = true end })
        if ok then
            return m or false
        end
    end
    vise.log(TAG .. "no tick: scripts\\lib\\drug_tick.luau " .. tostring(m))
    return false
end)()

local q_clear              -- (further down)

local function toggle_dealing()
    dealing = not dealing
    dirty = true
    if dealing then
        -- No clock to seed from: where you stand and when you pressed the key will do.
        math.randomseed(math.floor(math.abs(px * 1000 + py * 3571 + pz * 17) + tick * 7919) % 2147483647)
        next_order = tick + CONFIG.first_order_seconds * TPS
        tries = 0
        if not have_stash then
            say("Dealing is on, but the stash is unknown: is drug_dealer.luau running?")
        elseif has_stock then
            say("Dealing is on. " .. #line .. (#line == 1 and " person has" or " people have") .. " your number.")
        elseif has_any then
            say("Dealing is on, but everything in your stash is switched off: see STASH on your phone.")
        else
            say("Dealing is on, but your stash is empty: break down an ounce in a drug lab first.")
        end
    else
        offer, pending = nil, nil
        if busy then
            pcall(vise.events.emit, "drug_job_stop", "")
        end
        q_clear()
        post_end("dealing switched off")        -- set 200
        say("Dealing is off.")
    end
end

-- For the plugin, before the customer is made: how many guards he brings, with his car.
local function crew_tell(qty)
    local n = CONFIG.own_trap == "bad" and 0 or admin.job == "crew" and 2 or (CONFIG.guards_from > 0 and qty >= CONFIG.guards_from) and (qty >= 1000 and 3 or 2) or 0
    vise.log("drug_dealer: CREW " .. n)
    pcall(vise.events.emit, "drug_job_guards", tostring(n))    -- set 57: drug_dropoff.luau: he waits, no car
end

-- ---- Your orders ------------------------------------------------------------------------
-- The clock as people say it: "9:30 pm".
local function clock_text(m)
    m = math.floor(m) % 1440
    local h = m // 60
    return string.format("%d:%02d %s", (h + 11) % 12 + 1, m % 60, h < 12 and "am" or "pm")
end

-- Set 237 (poach): someone undercuts you (lib\drug_poach.luau; without it: as before).
pcall(function()
    post.po = require("drug_poach").line({ line = line, say = say, log = function(s) vise.log(s) end, tag = TAG, drop = line_drop,
        sv_get = CONFIG.sv_get, sv_set = CONFIG.sv_set, TPS = TPS, has = function(c)      -- an order or a text of his is open
            for _, o in queue do
                if o.c == c then return true end
            end
            return job_c == c or (offer ~= nil and offer.c == c) or (pending ~= nil and pending.c == c)
        end })
end)
if post.po == nil then
    vise.log(TAG .. "poach: scripts\\lib\\drug_poach.luau is missing: nobody undercuts you")
end

-- Set 190: are you away (the screen faded out, the game loading, no ped)? Then, and for
-- CONFIG.quiet_seconds after, no text comes or runs out and nothing costs loyalty.
local quiet = { till = 0, said = 0 }
local function quiet_start(why)
    if tick >= quiet.till and tick > quiet.said then
        quiet.said = tick + 60 * TPS
        vise.log(TAG .. "quiet time (" .. why .. "): no texts, and nothing counts against you, for " .. CONFIG.quiet_seconds .. " s")
    end
    quiet.till = tick + CONFIG.quiet_seconds * TPS
end
local function quiet_look()
    local ok1, out = pcall(N, "CAMERA::IS_SCREEN_FADED_OUT", "->b")
    local ok2, going = pcall(N, "CAMERA::IS_SCREEN_FADING_OUT", "->b")
    if (ok1 and out == true) or (ok2 and going == true) then
        quiet_start("the screen is faded out")
        quiet.away = tick     -- set 233 (the wheel's Sample): when this was last seen
    elseif line_ready and not have_pos then
        quiet_start("no player")
        quiet.away = tick
    elseif DM_ok and DMAP.mission() then     -- set 196 (VISE 0.6.0 and later)
        quiet_start("a story mission is running")
        -- Set 197 ("during a mission make sure that all customer orders are cleared"): the order
        -- under way, the ones waiting and the text on screen are all called off, once, when a
        -- mission starts or an order turns up in one. Quiet time is on: no loyalty is lost.
        local n = #queue + (busy and 1 or 0)
        if n > 0 or offer ~= nil or pending ~= nil then
            if offer ~= nil then
                offer.c.at = 0
            end
            offer, pending = nil, nil
            if busy then
                pcall(vise.events.emit, "drug_job_stop", "")
            end
            q_clear(true)
            dirty = true
            vise.log(TAG .. "a story mission is running: " .. n .. " orders called off, no loyalty lost")
            if n > 0 then
                say("Mission on: your " .. (n == 1 and "order is" or n .. " orders are") .. " called off. Nobody holds it against you.")
            end
        end
    end
end

-- The game's clock, counted on (a jump of more than ten hours is taken as none).
local function clock_step()
    local ok, h = pcall(N, "CLOCK::GET_CLOCK_HOURS", "->i32")
    local ok2, m = pcall(N, "CLOCK::GET_CLOCK_MINUTES", "->i32")
    if not (ok and ok2 and type(h) == "number" and type(m) == "number") then
        return
    end
    local mod = h * 60 + m
    if last_mod ~= nil then
        local d = (mod - last_mod) % 1440
        if d < 600 then
            gm += d
        end
        if d >= CONFIG.quiet_jump then      -- set 190: a save loaded, or you slept
            quiet_start("the clock jumped " .. d .. " minutes")
        end
    end
    last_mod = mod
end

local function q_save()
    local parts = table.create(#queue)
    for i, o in queue do
        parts[i] = string.format("%s|%s|%d|%d|%d|%.2f|%.2f|%.2f|%s|%d", o.who, o.model, o.drug, o.qty, o.price, o.x, o.y, o.z,
            o.what, math.floor(o.due - gm))
    end
    pcall(CONFIG.sv_set, "queue", table.concat(parts, ";"))
    q_news, dirty = true, true
end

local function q_mark(o)
    local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
        DM_ok and DMAP.style("order", "blip_style_objective") or vise.joaat("blip_style_objective"), o.x, o.y, o.z)
    if ok and type(id) == "number" and id ~= 0 then
        o.blip = id
        if not (DM_ok and DMAP.own("order")) then      -- (set 196c: the style has its own picture)
            pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_ambient_cash"), true)
        end
    end
end

local function q_unmark(o)
    if o.blip ~= nil then
        local b = buffer.fromstring(string.pack("<i4", o.blip))
        pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
        if buffer.readi32(b, 0) ~= 0 then vise.log("drug_dealer: UNBL " .. o.blip) end
        o.blip = nil
    end
end

-- Out of the list; `walk`: their customer, if standing there, walks off.
local function q_drop(o, walk)
    local i = table.find(queue, o)
    if i ~= nil then
        table.remove(queue, i)
    end
    q_unmark(o)
    if walk and o.q then
        vise.log("drug_dealer: CUST E " .. o.slot)
    end
    o.q = false
    q_save()
end

-- A waiting customer's number at the plugin, 1 to 4, that no other order has.
local function q_slot()
    for n = 1, 4 do
        local used = false
        for _, o in queue do
            used = used or o.slot == n
        end
        if not used then
            return n
        end
    end
    return nil
end

local function q_add(o)
    o.slot = q_slot()
    if o.slot == nil then
        return false
    end
    o.q, o.q_next = false, 0
    table.insert(queue, o)
    q_mark(o)
    q_save()
    return true
end

local function far2(o)
    return (o.x - px) ^ 2 + (o.y - py) ^ 2
end

-- For the plugin, before the customer is made: how many guards he brings, with his car.
local function crew_tell(qty)
    local n = CONFIG.own_trap == "bad" and 0 or admin.job == "crew" and 2 or (CONFIG.guards_from > 0 and qty >= CONFIG.guards_from) and (qty >= 1000 and 3 or 2) or 0
    vise.log("drug_dealer: CREW " .. n)
    pcall(vise.events.emit, "drug_job_guards", tostring(n))    -- set 57: drug_dropoff.luau: he waits, no car
end

-- FORK CHANGE: is it a set-up? Rolled here and played by lib\drug_setup.luau (in drug_dropoff.luau), with the area's
-- own gang; the helper plugin's trap is off then. Nobody listens (the lib is missing or off): the plugin's, as before.
-- A big order from somebody new is the likelier one (lib\drug_risk.luau's factor, as for the robbers).
local function setup_roll(o)
    CONFIG.own_trap, CONFIG.forced, CONFIG.tested = nil, false, admin.job ~= nil
    if o.walk then
        return
    end
    local f, bad, p = admin.job, false, 0
    -- Seen 2027-01-02 03:47 UTC: "Test: next order is a stick-up" took a customer of loyalty 10 off the line, and with him the
    -- $154 he owed. Whatever the admin menu asks for costs you nobody.
    CONFIG.forced = f == "gang"
    if f == "gang" then
        bad = true
    elseif f == nil and not (o.c ~= nil and o.c.loy >= CONFIG.trusted) and not (CONFIG.guards_from > 0 and o.qty >= CONFIG.guards_from) then
        p = o.turf and TURF.bad or CONFIG.rob_of(CONFIG.gang_chance, o)
        bad = math.random() * 100 < p
    end
    local men, women = {}, {}
    if LOOKS.lo and LOOKS.lo.all then
        men, women = LOOKS.lo.all(o.x, o.y)
    end
    local ok, heard = pcall(vise.events.emit, "drug_job_setup", (bad and "100" or "0") .. "|" .. table.concat(men, ",") .. "|" .. table.concat(women, ","))
    if ok and type(heard) == "number" and heard > 0 then
        CONFIG.own_trap = bad and "bad" or "no"
        vise.log(TAG .. string.format("set-up: %s (%s)", bad and "yes" or "no", f == "gang" and "asked for" or string.format("%.1f of 100", p)))
    end
end
pcall(vise.events.on, "drug_setup_sprung", function(text)      -- he set you up: off your line
    if job_c ~= nil and text == job_c.who and line_drop(job_c) then
        vise.log(TAG .. text .. " set you up: off your line")
    end
end)
pcall(vise.events.on, "drug_job_moved", function(text)         -- the meet is somewhere else now
    local who, x, y, z = string.match(tostring(text), "^(.-)|([-%d.]+)|([-%d.]+)|([-%d.]+)$")
    if job_o ~= nil and job_o.who == who and tonumber(z) then
        job_x, job_y, job_z = tonumber(x), tonumber(y), tonumber(z)
        job_o.x, job_o.y, job_o.z = job_x, job_y, job_z
    end
end)
pcall(vise.events.on, "drug_voiced", function(text)            -- robbers can be heard: no box for it
    CONFIG.voiced = text == "1"
end)

-- The order is the one under way: drug_dropoff.luau gets it (waypoint, customer, sale).
local function activate(o)
    if far2(o) < 150 * 150 then
        LOOKS.fit(o, true)      -- FORK CHANGE: before he is made
    end
    q_drop(o, far2(o) > 115 * 115)
    job_who, job_drug = o.who, DRUGS[o.drug].name .. "=" .. o.qty
    job_o, job_c, job_x, job_y, job_z = o, o.c, o.x, o.y, o.z
    job_safe = o.c ~= nil and o.c.loy >= CONFIG.trusted
    admin.job, admin.next = admin.next, nil
    if CONFIG.RISK then pcall(CONFIG.RISK.order, o, px, py) end        -- set 237 (risk)
    setup_roll(o)           -- FORK CHANGE
    risk_line()
    crew_tell(o.qty)
    if CONFIG.tk then CONFIG.tk.offer(o, admin.job) end      -- set 237: he may ask to pay later (lib\drug_tick.luau)
    if o.walk then              -- set 200: drug_dropoff.luau: the order that follows walks up to you
        pcall(vise.events.emit, "drug_job_walk", o.him or "1")      -- FORK CHANGE: him, a passer-by's handle
    end
    local ok, heard = pcall(vise.events.emit, "drug_job", string.format("%s|%s|%s|%d|%d|%.2f|%.2f|%.2f",
        o.who, o.model, DRUGS[o.drug].name, o.qty, o.price, o.x, o.y, o.z))
    if ok and type(heard) == "number" and heard > 0 then
        busy = true
        busy_until = tick + 20 * TPS
    else
        job_o, job_c = nil, nil
        say("Cannot take orders: drug_dropoff.luau is not running.")
    end
end

local ear = nil        -- set 189z23: { ped, off } while the phone is at your ear
local function ear_off()
    local e = ear
    ear = nil
    if e == nil then
        return
    end
    local ok, st = pcall(N, "MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", e.ped)
    if ok and st == CONFIG.phone_state then        -- (still on that call: not if you took the phone out yourself since)
        pcall(N, "MOBILE::_DESTROY_MOBILE_PHONE_FOR_PED", "h,b,b->", e.ped, false, false)
    end
end
local function ear_on()
    if not CONFIG.phone_call or ear ~= nil then
        return
    end
    local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok or type(ped) ~= "string" or not vise.native.handle_valid(ped) then
        return
    end
    local ok1, st = pcall(N, "MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped)
    local ok2, can = pcall(N, "MOBILE::_CAN_PED_ENTER_MOBILE_PHONE_STATE", "h,i32,b->b", ped, CONFIG.phone_state, false)
    local ok3, model = pcall(N, "MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u64", ped)
    if not (ok1 and ok2 and ok3) or st ~= -1 or can ~= true or model == nil then
        vise.log(TAG .. "phone to the ear: not now (phone state " .. tostring(st) .. ", the game allows it " .. tostring(can) .. ")")
        return
    end
    local ok4, e = pcall(N, "MOBILE::_CREATE_MOBILE_PHONE_FOR_PED", "h,i32,i32,f32,b,u64,b->", ped, 0, CONFIG.phone_state, -1.0, false, model, false)
    if ok4 then
        ear = { ped = ped, off = tick + math.floor(CONFIG.phone_secs * TPS) }
    end
    vise.log(TAG .. "phone to the ear: " .. (ok4 and "asked" or tostring(e)))
end

-- Y, or the app: the text on screen is an order now (`hours` on, 0 = now).
local function take_offer(hours)
    local o = offer
    offer = nil
    dirty = true
    next_order = gap()
    o.due = gm + hours * 60
    if not q_add(o) then
        say("You have too many orders already.")
        return
    end
    if LOOKS.re and o.c ~= nil and o.c.hx == nil then      -- FORK CHANGE: one of the Plug's first numbers: this is their part of town
        o.c.hx, o.c.hy, o.c.hz = o.x, o.y, o.z
        line_save()
    end
    pcall(ear_on)
    if hours > 0 then
        say(o.who .. ": bet, " .. clock_text((last_mod or 0) + hours * 60) .. " then. " .. o.what .. ", $" .. o.price .. ".")
    elseif busy then
        say(o.who .. " is waiting: " .. o.what .. ". It's on your map and in ORDERS.")
    end
end

-- The order under way is put back on the list, and `o` is started instead.
local function switch_to(o)
    local j = job_o
    if j == nil or switching ~= nil or risk ~= 0 then
        return
    end
    if j.walk then              -- set 200: a walk-up does not wait: he goes, and `o` starts
        switching = o
        pcall(vise.events.emit, "drug_job_stop", "")
        return
    end
    j.due = math.min(j.due, gm)
    if not q_add(j) then
        return
    end
    -- His customer, if he is there, waits on (the plugin keeps him); then the order stops.
    vise.log(string.format("drug_dealer: CUST Q %d %.2f %.2f %.2f %.1f %s", j.slot, j.x, j.y, j.z + 1.0, 0, j.model))
    j.q, j.q_next = true, tick + 300
    switching = o
    pcall(vise.events.emit, "drug_job_stop", "later")
end

-- The order you took has ended, one way or the other.
local function job_done(text)
    busy = false
    dirty = true
    local j, price = job_o, tonumber(string.match(text, "^sold|(%d+)$"))
    job_o = nil
    local walk = j ~= nil and j.walk == true        -- set 200
    if walk then
        local f = post.corner and CONFIG.post.corner_gap or 1
        if post.st then      -- FORK CHANGE: the more people around, the sooner the next one
            f *= post.st.pace(post.st.crowd(px, py))
        end
        -- FORK CHANGE: uneven waits, the short ones more often
        post.next = tick + math.floor((CONFIG.post.gap_min + (CONFIG.post.gap_max - CONFIG.post.gap_min) * math.random() ^ 1.6) * f * TPS)
    end
    if switching ~= nil then
        go_next, switching = switching, nil
        if price == nil then
            -- Put back for later: no loss.
            job_c, job_safe = nil, false
            risk_line()
            return
        end
        q_drop(j, false)        -- the hand-over was already under way: sold after all
    end
    local c = job_c
    job_c, job_safe = nil, false
    risk_line()
    if c ~= nil and price == nil and tick < quiet.till then
        vise.log(TAG .. c.who .. "'s order was lost in the quiet time: no loyalty lost")     -- set 190
    elseif c ~= nil and price == nil and CONFIG.forced then
        vise.log(TAG .. c.who .. "'s order was a set-up you asked for in the admin menu: no loyalty lost")      -- FORK CHANGE
    elseif c ~= nil and price == nil and walk then
        vise.log(TAG .. c.who .. " walked up and left with nothing: no loyalty lost")        -- set 200
    elseif c ~= nil and price == nil and CONFIG.tk and CONFIG.tk.refused(c) then
        -- set 237: he asked to owe you and you said no: he walks, no loyalty lost (lib\drug_tick.luau says so)
    elseif c ~= nil and price == nil then
        line_loy(c, -2)         -- the order fell through
    elseif c ~= nil then
        c.n += 1
        if CONFIG.tk then CONFIG.tk.sold(c, price, j) end      -- set 237: on tick he owes it; someone who owes pays
        if CONFIG.dro then CONFIG.dro.sold(c.who, c.loy) end      -- set 237: word of a drought
        if post.po then post.po.sold(c, price) end      -- set 237 (poach)
        if LOOKS.re and not walk then
            LOOKS.re.sold(job_x, job_y, job_z)      -- FORK CHANGE: a spot that works
        end
        if c.hx == nil and not walk then
            c.hx, c.hy, c.hz = job_x, job_y, job_z      -- where they live, more or less
        end
        local cut_of = string.match(tostring(job_drug), "^(.-)=") or ""
        local cut_at = CONFIG.cut.pct[cut_of] or 100
        if cut_at < 100 and math.random(100) <= math.min(90, (100 - cut_at) * CONFIG.cut.notice) then
            vise.log(TAG .. c.who .. " noticed the " .. cut_of .. " was cut (" .. cut_at .. "% pure): loyalty down")
            say(c.who .. ": that " .. cut_of .. " was stepped on. Don't play me.")
            line_loy(c, -CONFIG.cut.loss)
        else
            line_loy(c, 1)
            if post.sd then post.sd.sold(c, say) end        -- set 237
            referral(c)
        end
    end
    -- FORK CHANGE: a stranger who bought from you posted up may save your number: as he is, where he is.
    -- (1 in 4 when it is a drug that they or the area go for, else less: LOOKS.likes, as the tutorial has it.)
    local odds = 0
    if walk and c == nil and price ~= nil and LOOKS.re then
        local keen, why = LOOKS.likes(DRUGS[j.drug].name, j.model, px, py)
        local n
        odds, n = LOOKS.re.odds(keen, px, py)
        vise.log(TAG .. string.format("%s bought %s: %s; %d customers around here, saves your number %.1f of 100", j.who, DRUGS[j.drug].name, why, n, odds))
    end
    if walk and c == nil and price ~= nil and LOOKS.re and math.random() * 100 < odds then
        local new = line_add(j.drug, px, py, pz, nil, { model = j.him ~= nil and j.model or nil, who = j.who })
        if new ~= nil then
            if CONFIG.RISK then pcall(CONFIG.RISK.joined, new.who) end
            say(new.who .. " saved your number. " .. #line .. " on your line.")
        end
    end
    if price ~= nil then
        sales += 1
        earned += price
        pcall(CONFIG.sv_set, "sales", sales)
        pcall(CONFIG.sv_set, "earned", earned)
        if admin.RE then admin.RE.sold(job_who, job_drug) end      -- set 237
        local now = tier_of(earned)
        if now > tier then
            tier, rep_news = now, true
            level_note()
        end
    end
end

-- ---- Set 200: posted up -------------------------------------------------------------------
-- Who walks up: someone on your line whose turn it is, or a stranger (a name nobody on your
-- line has). The customer (or nothing for a stranger), the name, the model.
local function post_who()
    local c, n = nil, 0
    if math.random(100) <= CONFIG.post.line then
        for _, e in line do
            local has = job_c == e or (offer ~= nil and offer.c == e) or (pending ~= nil and pending.c == e)
            for _, o in queue do
                has = has or o.c == e
            end
            if tick >= e.at and not has and not LOOKS.far(e) then
                n += 1
                if math.random(n) == 1 then
                    c = e
                end
            end
        end
    end
    if c ~= nil then
        return c, c.who, c.model
    end
    local free = {}
    for _, s in CUSTOMERS do
        if not line_find(string.match(s, "^(.-)|")) and not (CONFIG.away and CONFIG.away(string.match(s, "^(.-)|"))) then      -- (set 237 merge: not the name of someone away)
            table.insert(free, s)
        end
    end
    if #free == 0 then
        return nil, nil, nil
    end
    local who, model = string.match(free[math.random(#free)], "(.-)|(.*)")
    return nil, who, model
end

-- FORK CHANGE: who walks up is one of the game's own people around you (lib\drug_street.luau). Few
-- people, few customers; an officer in sight, none.
function post.real()
    local st = post.st
    local me = st.me()
    if me == nil or not st.on_foot(me) then
        post.next = tick + 3 * TPS
        if me ~= nil and tick >= (post.told_car or 0) then
            post.told_car = tick + 180 * TPS
            say("Get out of the car: people come up to you on foot.")
        end
        return
    end
    local cop = st.police(px, py, pz, true)
    if cop ~= nil and cop <= st.CONFIG.shy then
        post.next, post.last = tick + 4 * TPS, tick
        if tick >= (post.told_cop or 0) then
            post.told_cop = tick + 120 * TPS
            say("Police close by: nobody comes up to you while they are in sight.")
        end
        return
    end
    local e = nil
    if post.cars == nil then      -- somebody in a car this time? (lib\drug_driveup.luau)
        local ok, m = pcall(require, "drug_driveup")
        post.cars = ok and type(m) == "table" and m or false
    end
    if post.cars and post.cars.CONFIG.on then
        if post.car_t == nil then
            post.car_t = math.random(100) <= post.cars.CONFIG.share and tick + post.cars.CONFIG.look * TPS or 0
        end
        if post.cars.making and post.cars.making() and post.car_t > 0 then      -- his car is being made: that is waited for
            post.car_t = math.max(post.car_t, tick + 2 * TPS)
        end
        if tick < post.car_t then
            post.cars.look(st, me, px, py, pz, tick, 10)
            e = post.cars.pick(st, st.people(), me, px, py, pz, tick)
            if e == nil then
                post.next = tick + 8
                return
            end
        end
    end
    if e == nil then
        e = st.pick(me, px, py, pz, tick)
    end
    if e == nil then
        post.next, post.car_t = tick + 3 * TPS, nil
        if tick - (post.last or 0) > 45 * TPS then
            post.last = tick + 120 * TPS
            say("Not enough people around here. Find a busier spot.")
        end
        return
    end
    post.last = math.max(post.last or 0, tick)
    post.car_t = nil
    if post.test and e and e.car then
        post.test = nil
        say(string.format("Test: a driver %.0f m away is on his way to you. Stay where you are.", e.d))
    end
    if e == false then          -- asked, and not interested
        post.next = tick + math.random(3, 9) * TPS
        return
    end
    local d, free = pick_drug(), {}
    for _, s in CUSTOMERS do
        local who = string.match(s, "^(.-)|")
        local girl = string.find(LOOKS.girls, " " .. who .. " ", 1, true) ~= nil
        if girl ~= e.male and not line_find(who) and not (CONFIG.away and CONFIG.away(who)) then
            table.insert(free, who)
        end
    end
    if d == nil or #free == 0 then
        post.next = tick + 20 * TPS
        return
    end
    local k, price = size_and_price(d, 0, CONFIG.post.max_g)
    local o = { who = free[math.random(#free)], model = e.model, c = nil, drug = d, qty = SIZE_G[k], price = price, x = e.x, y = e.y, z = e.z,
        what = what_of(d, k), due = gm, walk = true, him = st.hex(e.h) }
    vise.log(TAG .. string.format("post up: a %s (%s, model %s) comes over for %s, $%d, from %.0f m off; %d people around", e.car and "driver" or "passer-by", o.who, e.model,
        o.what, price, e.d, st.crowd(px, py)))
    activate(o)
    if busy then
        post.n += 1
    else
        post.next = tick + 30 * TPS
    end
end

-- The test "next customer by car" says how it stands, every 12 seconds: waiting and not working look the same otherwise.
function post.car_test()
    if not post.test or tick < post.test_at then
        return
    end
    post.test_at = tick + 12 * TPS
    local me = post.st and post.st.me() or nil
    local cars = post.cars
    local cop = me and post.st.police(px, py, pz, true) or nil
    local n, why = 0, ""
    if cars then
        n, why = cars.tally()
    end
    local left = math.max(0, (post.test - tick) // TPS)
    local text
    if tick >= post.test then
        post.test = nil
        text = "Test over: nobody pulled over in 3 minutes" .. (n > 0 and " (" .. n .. " drivers seen: " .. why .. ")." or ", no driver came close.") .. " Pick it again where there is some traffic within 150 m."
    elseif busy then
        text = "Test waits: finish the customer you have first."
    elseif not dealing or not has_stock then
        text = not dealing and "Test waits: dealing is off." or "Test waits: you have nothing to sell."
    elseif me ~= nil and not post.st.on_foot(me) then
        text = "Test waits: get out of the car. Drivers only pull over for you on foot."
    elseif post.fast then
        text = "Test waits: stand still."
    elseif cop ~= nil and cop <= post.st.CONFIG.shy then
        text = "Test waits: police are close by."
    elseif cars and not cars.side(px, py, pz) then
        text = "Test: no curb within " .. cars.CONFIG.kerb .. " m of you, nobody can stop here. Move closer to a road."
    else
        text = string.format("Test: looking for a driver, %d s left. %s", left, n == 0 and "None close enough so far." or n .. " seen: " .. why .. ".")
    end
    if cars and cars.seen then
        vise.log(TAG .. "car test: " .. cars.seen())
    end
    say(text)
end

-- One try at a walk-up: who, what, and a place a little way off for him to come from.
local function post_try()
    if post.st then      -- FORK CHANGE
        return post.real()
    end
    local c, who, model = post_who()
    local d = (c ~= nil and avail(c.fav) >= 1 and selling(c.fav)) and c.fav or pick_drug()
    if who == nil or d == nil then
        post.next = tick + 20 * TPS
        return
    end
    local was = tries
    local x, y, z = find_spot(nil, CONFIG.post.from_min, CONFIG.post.from_max)
    tries = was
    if x ~= nil then            -- FORK CHANGE: truly that far off, off the road and out of your sight
        if post.eye == nil then
            local ok, m = pcall(require, "drug_unseen")
            post.eye = ok and type(m) == "table" and type(m.ok) == "function" and m or false
            if not post.eye then
                vise.log(TAG .. "post up: scripts\\lib\\drug_unseen.luau did not load: " .. tostring(m))
            end
        end
        local far = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
        if far < CONFIG.post.from_min * 0.9 or far > CONFIG.post.from_max * 1.1 or (post.eye and not post.eye.ok(x, y, z, N)) then
            x = nil
        end
    end
    if x == nil then
        post.miss += 1
        if post.miss % 25 == 0 then
            vise.log(TAG .. "post up: no place for a walk-up to come from in " .. post.miss .. " tries")
            post.next = tick + 5 * TPS      -- FORK CHANGE: was 15 (more places are turned down now)
        end
        return
    end
    post.miss = 0
    local k, price = size_and_price(d, c ~= nil and c.loy or 0, CONFIG.post.max_g)
    if c ~= nil then
        c.at = tick + math.floor((CONFIG.reorder_seconds - c.loy * 12) * (0.75 + math.random() * 0.5) * TPS)
        if c.loy >= 8 then
            price = math.floor(price * 1.1 + 0.5)       -- a tip
        end
    end
    local kind
    model, kind = look(d, who)          -- set 204: who comes goes by the drug
    local o = { who = who, model = model, c = c, drug = d, qty = SIZE_G[k], price = price, x = x, y = y, z = z,
        what = what_of(d, k), due = gm, walk = true }
    LOOKS.fit(o, true)      -- FORK CHANGE: one of the people of this area
    vise.log(TAG .. string.format("post up: %s (%s, %s) walks up for %s, $%d, from %.0f m off", who,
        c ~= nil and ("loyalty " .. c.loy) or "a stranger", kind, o.what, price, math.sqrt((x - px) ^ 2 + (y - py) ^ 2)))
    activate(o)
    if busy then
        post.n += 1
    else
        post.next = tick + 30 * TPS
    end
end

-- Your corners, from drug_plug.luau's list; and whether you stand on one.
local function post_corner()
    if post.note ~= nil then
        local t = {}
        for part in string.gmatch(tostring(post.note), "[^;]+") do
            local x, y = string.match(part, "^([-%d%.]+),([-%d%.]+),")
            if tonumber(x) ~= nil and tonumber(y) ~= nil then
                table.insert(t, { tonumber(x), tonumber(y) })
            end
        end
        post.mine, post.note = t, nil
    end
    local r2 = CONFIG.post.corner_range * CONFIG.post.corner_range
    for _, q in post.mine do
        if (q[1] - px) ^ 2 + (q[2] - py) ^ 2 < r2 then      -- set 201: where you are now
            return true
        end
    end
    return false
end

-- The app's row "Post up here" / "Stop posting up".
local function post_toggle()
    if post.on then
        post_end("the app's row", "No longer posted up.")
        return
    end
    if not have_pos then
        return
    end
    if not dealing then
        toggle_dealing()
    end
    if not has_stock then
        say("Nothing to sell: nobody would walk up.")
        return
    end
    post.on, post.x, post.y, post.z = true, px, py, pz
    post.text = nil      -- FORK CHANGE
    post.n, post.miss, post.corner, post.ask = 0, 0, false, 0
    post.next = tick + CONFIG.post.first * TPS
    if post.st == nil then      -- FORK CHANGE
        local ok, m = pcall(require, "drug_street")
        post.st = ok and type(m) == "table" and m or false
        if not post.st then
            vise.log(TAG .. "post up: scripts\\lib\\drug_street.luau did not load: " .. tostring(m))
        end
    end
    post.last = tick
    dirty = true
    vise.log(TAG .. string.format("post up: at %.1f %.1f %.1f", px, py, pz))
    post.lx, post.ly, post.fast = px, py, false
    say(post.st and "Posted up. People passing by may come over: the busier the spot, the more. Bigger orders still text."
        or "Posted up. Small orders walk up to you; bigger ones still text.")
end

-- Once a tick while you are posted up.
local function post_step()
    if post.st and have_pos and tick % 5 == 2 then      -- FORK CHANGE: who is around
        local me = post.st.me()
        if me ~= nil then
            post.st.scan(me, px, py, pz, tick, 2)
        end
    end
    if tick % 15 == 3 then
        if have_pos and CONFIG.post.range > 0 and (px - post.x) ^ 2 + (py - post.y) ^ 2 > CONFIG.post.range * CONFIG.post.range then
            post_end("you left the spot", "You left your spot: no longer posted up.")
            return
        end
        if have_pos then            -- set 201: how fast you move
            post.fast = (px - post.lx) ^ 2 + (py - post.ly) ^ 2 > CONFIG.post.fast * CONFIG.post.fast
            post.lx, post.ly = px, py
            if post.fast then
                post.next = math.max(post.next, tick + 4 * TPS)
            end
        end
        if tick >= post.ask then            -- drug_plug.luau is asked where your corners are
            post.ask = tick + 30 * TPS
            pcall(vise.events.emit, "drug_mine_ask", "")
        end
        local on = post_corner()
        if on ~= post.corner then
            post.corner, dirty = on, true
            if on then
                post.next = math.min(post.next, tick + math.floor(CONFIG.post.first * CONFIG.post.corner_gap * TPS))
                vise.log(TAG .. "post up: this is a corner of yours: walk-ups come " .. CONFIG.post.corner_gap .. " of the usual wait apart")
                say("This is your corner: more customers come by.")
            end
        end
    end
    if post.bust then           -- set 203
        post.bust = false
        post.next = math.max(post.next, tick + CONFIG.post.bust_wait * TPS)
        vise.log(TAG .. "post up: sold to an officer: nobody walks up for " .. CONFIG.post.bust_wait .. " s")
    end
    if has_stock then       -- FORK CHANGE: run dry while posted up: said once, until you have something again
        post.dry = nil
    elseif post.on and have_stash and not busy and rob_hold == 0 and dealing and not post.dry then
        post.dry = true
        say(has_any and "All you have left is switched off: nobody comes up to you." or "You're out: nobody comes up to you till you have more.")
    end
    post.car_test()
    if busy or switching ~= nil or rob_hold ~= 0 or not dealing or not has_stock or not have_pos or post.fast then
        return
    end
    if tick < quiet.till then
        post.next = math.max(post.next, quiet.till + 5 * TPS)
        return
    end
    if tick >= post.next and tick % 8 == 4 then
        post_try()
    end
end

-- The menu's page SELLING: switch one drug on or off, or with 0 all of them.
local function choose(i)
    if i == 0 then
        skip = skip == 0 and 2 ^ #DRUGS - 1 or 0
    elseif i >= 1 and i <= #DRUGS then
        skip += selling(i) and 2 ^ (i - 1) or -2 ^ (i - 1)
    else
        return
    end
    pcall(CONFIG.sv_set, "skip", skip)
    count_stock()
    if offer ~= nil and not selling(offer.drug) then
        -- The text on screen is for a drug you just switched off.
        offer = nil
        next_order = gap()
    end
    dirty = true
end

-- ---- Telling the screen ----------------------------------------------------------------
-- "T|<seconds left>|<seconds in all>": the countdown of the text on screen.
local function tell_time()
    pcall(vise.events.emit, "drug_state", "T|" .. offer.left // TPS .. "|" .. CONFIG.offer_seconds)
end

-- "O|<who>|<what they wrote>|<the order>|<dollars>|<metres away>|<compass 1-8>", or "O|"
-- when no text is waiting for an answer.
local function tell_offer()
    if offer == nil then
        pcall(vise.events.emit, "drug_state", "O|")
        return
    end
    local dx, dy = offer.x - px, offer.y - py
    pcall(vise.events.emit, "drug_state", string.format("O|%s|%s|%s|%d|%d|%d", offer.who, offer.line, offer.what, offer.price,
        math.floor(math.sqrt(dx * dx + dy * dy) / 5 + 0.5) * 5, math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1))
    tell_time()
end

-- "D|<dealing 0/1>|<order under way 0/1>|<dollars earned>|<sales>|<dollars at which this
-- tier began>|<dollars for the next, or 0>|<tier name>|<what people ask for>|<and at the
-- next>|<the drugs switched off, as a number: 2^(i-1) added for drug i>"
local function tell()
    dirty = false
    pcall(vise.events.emit, "drug_state", "D|" .. (dealing and "1|" or "0|") .. (busy and "1|" or "0|") .. earned .. "|" .. sales
        .. "|" .. TIER_AT[tier] .. "|" .. (TIER_AT[tier + 1] or 0) .. "|" .. TIER_NAME[tier] .. "|" .. TIER_SELLS[tier]
        .. "|" .. (TIER_SELLS[tier + 1] or "") .. "|" .. skip)
    -- set 200: "U|<posted up 0/1>|<on a corner of yours 0/1>"
    pcall(vise.events.emit, "drug_state", "U|" .. (post.on and "1|" or "0|") .. (post.corner and "1" or "0"))
    if admin.RE then admin.RE.tell(tier) end        -- set 237: "Y|<how people talk about you>|<what they ask for>"
    tell_offer()
end

sales = stored_number("sales")
earned = stored_number("earned")
tier = tier_of(earned)
skip = stored_number("skip") % 2 ^ #DRUGS

vise.log(TAG .. "loaded: " .. sales .. " sales, $" .. earned .. " earned so far")

-- drug_dropoff.luau says an order is under way.
-- Also how a freshly loaded copy of this script learns that there is one.
local function heard_alive()
    alive_note = false
    if not busy then
        busy, offer, dirty = true, nil, true
        if not dealing then
            dealing = true
            math.randomseed(math.floor(math.abs(px * 1000 + py * 3571) + tick * 7919) % 2147483647)
        end
    end
    busy_until = tick + 20 * TPS
end

-- What the other scripts said since the last tick.
local function read_notes()
    if stash_note ~= nil then
        if type(stash_note) == "string" then
            read_stash(stash_note)
        end
        stash_note = nil
    elseif not have_stash and tick % 215 == 30 then
        pcall(vise.events.emit, "drug_stash_ask", "")
    end
    if alive_note then
        heard_alive()
    end
    if admin.RE and (admin.RE.step(tick, tier) or 0) > tier then      -- set 237: the people took you further
        tier, rep_news, dirty = tier + 1, true, true
        level_note()
    end
    if rep_news and tick % 20 == 7 then
        rep_news = false
        pcall(vise.events.emit, "drug_rep", tostring(tier))
    end
    if done_note ~= nil then
        -- A sale counts even if this script was reloaded while the order was under way.
        if type(done_note) == "string" and (busy or string.find(done_note, "sold", 1, true) == 1) then
            job_done(done_note)
        end
        done_note = nil
    elseif busy and tick > busy_until then
        job_done("")
    end
end

-- Trouble at the drop-off. The helper plugin holds one key code down: 0x92 the customer has a
-- gun on you, 0x93 he is shooting, 0x91 a rival gang is there, 0x94 he robbed you, 0x90 they
-- are dead or you got away; 0x8E a customer's guards are shooting, 0x8D that is over.
-- Plugin 0.16.0 (it holds 0x8A all the time): 0x91 is the gang holding you up, 0x8F the gang
-- shooting, and whoever robs you takes everything and then shoots; drug_dealer.luau takes the
-- drugs and gives them back at the body.
local function crew_look(now)
    if now == 0x8E then
        say(job_who .. "'s guards open fire on you!")
    elseif now == 0x8D then
        pcall(vise.events.emit, "drug_job_stop", "")
        risk_text = "The deal is off."
    end
    return now < 0x8F and now > 0
end

local gang = false      -- the trouble is a rival gang's
-- What is said when they have robbed you; `new`: by the plugin of 0.16.0.
local function robbed_text(new)
    if not new then
        return job_who .. " robbed you: the order's drugs are gone, and cash with them."
    end
    return (gang and "The rival dealers" or job_who) .. " robbed you: all your drugs are gone, and cash with them. Now "
        .. (gang and "they shoot: put them down and loot one" or "he shoots: put him down and loot him")
        .. " to take the drugs back."
end

local function risk_look()
    if risk_text ~= nil then
        say(risk_text)          -- now, so that it comes after "Order cancelled."
        risk_text = nil
    end
    local now = 0
    for key = 0x8D, 0x94 do
        if down(key) then
            now = key
        end
    end
    if now == risk then
        return
    end
    risk = now
    if not busy or crew_look(now) then
        return
    end
    local new = down(0x8A)
    if now == 0x91 or now == 0x8F then
        gang = true
    elseif now == 0x92 then
        gang = false
    end
    if gang and (now == 0x91 or now == 0x8F) and LOOKS.rv then      -- FORK CHANGE: who they are, for their pockets
        LOOKS.rv.start(job_x, job_y, job_z, LOOKS.me)
    end
    if (now == 0x91 or now == 0x92) and CONFIG.tested then
        vise.log(TAG .. tostring(job_who) .. " set you up, but it was asked for: stays on your line")
    elseif (now == 0x91 or now == 0x92) and line_drop(job_c) then
        vise.log(TAG .. job_who .. " set you up: off your line")
    end
    if now == 0x94 then
        if new then
            rob_hold = tick + 15 * 60 * TPS
        end
        if not new then
            pcall(vise.events.emit, "drug_sold", job_drug)
        end
        pcall(vise.events.emit, "drug_job_stop", "")
        risk_text = robbed_text(new)
    elseif now == 0x90 then
        pcall(vise.events.emit, "drug_job_stop", "")
        risk_text = "That order was a set-up. It is off."
            .. (gang and LOOKS.rv and LOOKS.rv.down() and " Loot them: they may have drugs on them." or "")      -- FORK CHANGE
    elseif now == 0x91 then
        say(new and "Set-up! Rival dealers have guns on you: stand still to hand it over, or fight."
            or "Set-up! Rival dealers are waiting: kill them or get out.")
    elseif CONFIG.voiced and (now == 0x92 or now == 0x93) and not gang then      -- FORK CHANGE: he says it himself
        vise.log(TAG .. job_who .. (now == 0x92 and " pulls a gun" or " is shooting"))
    elseif now == 0x92 then
        say(job_who .. " pulls a gun: it's a stick-up! Stand still to give up the stuff, or fight back.")
    elseif now == 0x93 or now == 0x8F then
        say(gang and "The rival dealers are shooting at you!" or (job_who .. " is shooting at you!"))
    end
end

-- Where you are.
local function where()
    local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if ok and vise.native.handle_valid(ped) then
        local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        have_pos = ok2 and type(x) == "number" and type(y) == "number" and type(z) == "number"
        if have_pos then
            px, py, pz = x, y, z
            LOOKS.wn = (LOOKS.wn or 0) + 1
            if LOOKS.re and LOOKS.re.found and LOOKS.wn % 28 == 14 then      -- FORK CHANGE: and every 10 s one place round you where people could meet
                local t0 = tries
                local ax, ay, az = find_spot(nil, 70, 300)
                tries = t0
                local b = ax ~= nil and turf_at(ax, ay) or nil      -- (the strip round a gang's block too: for the meets beside turf)
                if ax ~= nil and (not near_plug(ax, ay) or (b ~= nil and turf_strip(b, ax, ay))) then
                    LOOKS.re.found(ax, ay, az)
                end
            end
            if LOOKS.re and LOOKS.wn % 28 == 0 then      -- FORK CHANGE: every 10 s: where you walk, somebody can meet you later
                LOOKS.re.walked(ped, x, y, z)
            end
        end
    else
        have_pos = false
    end
end

-- What the menu asked for, or a key: "deal", "yes", "no", "lost", "sell|<n>", or nothing.
local function wanted()
    local act = want
    want = nil
    local o = down(CONFIG.key_dealing)
    local y = down(CONFIG.key_yes)
    local n = down(CONFIG.key_no)
    local h = down(CONFIG.key_later)
    if o and not was_o then
        if modifier_down() then
            act = "deal"
        end
    elseif offer ~= nil and y and not was_y then
        act = "yes"
    elseif offer ~= nil and n and not was_n then
        act = "no"
    elseif offer ~= nil and h and not was_h then
        act = "later|" .. CONFIG.later_hours
    end
    was_o, was_y, was_n, was_h = o, y, n, h
    return act
end

local function act_on(act)
    if act == "deal" then
        toggle_dealing()
    elseif act == "post" then       -- set 200
        post_toggle()
    elseif act == "lost" then
        post_end("killed or arrested")          -- set 200
        -- Killed or arrested: the text on screen and the order under way are off.
        if offer ~= nil then
            offer, dirty = nil, true
            next_order = gap()
        end
        if busy then
            pcall(vise.events.emit, "drug_job_stop", "")
        end
    elseif act ~= nil and string.sub(act, 1, 5) == "sell|" then
        choose(tonumber(string.sub(act, 6)) or -1)
    elseif offer ~= nil and act == "yes" then
        take_offer(0)
    elseif offer ~= nil and act ~= nil and string.sub(act, 1, 6) == "later|" then
        take_offer(math.clamp(tonumber(string.sub(act, 7)) or 2, 1, 6))
    elseif act ~= nil and string.sub(act, 1, 3) == "go|" then
        local o = queue[tonumber(string.sub(act, 4)) or 0]
        if o ~= nil and o.due > gm then
            say(o.who .. " said " .. clock_text((last_mod or 0) + o.due - gm) .. ".")
        elseif o ~= nil and busy then
            switch_to(o)
        elseif o ~= nil and rob_hold > 0 then
            say("Get your drugs back off the robbers first: " .. o.who .. " can wait.")
        elseif o ~= nil then
            activate(o)
        end
    elseif offer ~= nil and act == "no" then
        if not (post.sd and post.sd.let(offer.who, #queue, tick < quiet.till)) and not LOOKS.far(offer.c) and not offer.turf then     -- set 237 (FORK CHANGE: nothing lost while you are away, or for a meet beside gang turf)
        line_loy(offer.c, -1)
        end
        offer = nil
        next_order = gap()
        dirty = true
    end
end

-- ---- Samples ---------------------------------------------------------------------------
-- On foot, a passer-by you lock on to (the left trigger) within CONFIG.sample_range gets a
-- prompt: "Offer a sample". Pressed, they get a gram of the drug you have most of (that you
-- sell): some save your number, some only take it, some say no. Each is asked once. Also
-- during a deal, but not a customer within 5 m of their spot.
local P_ok, Prompt = pcall(require, "prompt_helpers")
-- Set 189z21 ("add handovers to samples but small packets"): lib\drug_pack.luau, this script's own
-- copy of it (drug_dropoff.luau has its own for sales): PACK.sample(you, them, drug).
local PACK = nil
do
    local ok, make = pcall(require, "drug_pack")
    if ok and type(make) == "function" then
        local ok2, p = pcall(make, { call = N, log = function(s) vise.log(s) end, save = CONFIG.sv_set, load = CONFIG.sv_get })
        PACK = (ok2 and type(p) == "table" and type(p.sample) == "function") and p or nil
    end
    if not PACK then
        vise.log("drug_orders: no sample hand-over (scripts\\lib\\drug_pack.luau)")
    end
end
-- Set 189z23 ("give the plugs handover animations aswell"): drug_plug.luau says what you bought
-- and where the plug stands: "x|y|z|drug|grams|dollars|<the plugin's old gesture, if this fails>".
local buy_ask = nil       -- (kept for the tick: a handler only stores what it was told)
pcall(vise.events.on, "drug_pack_buy", function(text)
    buy_ask = tostring(text)
end)
local function buy_step()
    local text = buy_ask
    buy_ask = nil
    local x, y, z, drug, grams, dollars, old = string.match(text, "^([-%d.]+)|([-%d.]+)|([-%d.]+)|(.-)|(%d+)|(%d+)|(.*)$")
    local started = false
    if x ~= nil and PACK and type(PACK.buy) == "function" then
        local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
        if okm and type(me) == "string" and vise.native.handle_valid(me) then
            local ok, s = pcall(PACK.buy, me, tonumber(x), tonumber(y), tonumber(z), drug, tonumber(grams), tonumber(dollars))
            started = ok and s == true
            if not ok then
                vise.log("drug_orders: plug hand-over: " .. tostring(s))
            end
        end
    end
    if not started and old ~= nil and old ~= "" then
        vise.log(old)
    end
end
local s_id, s_ped = nil, nil
-- Set 169: who is kept calm (the game's threat events blocked) and until which tick; while you
-- are locked on to them for a sample, and CONFIG.sample_calm seconds after.
local calm, calm_n = {}, 0
local function calm_set(h, on)
    local ok = pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, on)
    if calm_n < 6 then
        calm_n += 1
        vise.log(TAG .. "sample: " .. (on and "keeps calm" or "let go") .. (ok and "" or " (the call failed)"))
    end
end
local function calm_step()
    if next(calm) == nil then
        return
    end
    pcall(N, "EVENT::SUPPRESS_AGITATION_EVENTS_NEXT_FRAME", "->")      -- FORK CHANGE: nor do they mind you standing close
    local out = buffer.create(16)      -- still locked on to them: still calm
    local ok, found = pcall(N, "PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,i32,b->b", 0, out, 0, true)
    local still = ok and found == true and buffer.tostring(out) or nil
    for h, t in calm do
        if t > 0 and h == still then
            calm[h] = tick + CONFIG.sample_calm * TPS
        elseif t > 0 and tick >= t then
            calm[h] = nil
            if vise.native.handle_valid(h) then
                calm_set(h, false)
            end
        end
    end
end
-- Set 48: who is more willing, by the game's ped model key (bin\menyooStuff\names.json):
-- [1] the vagrants and junkies, [2] the gangs' people (story and mission characters left out).
local KINDS = { " 3def2922a3d1af6b 7a9f50487ff0af05 f77e3d519688c722 e020ef3a1a48776f ", " 7bce7b2aaa533b99 115a9525c1dfc0f3 9c51eed34759da18 6cca299c1f0295f1 bd770653856867a6 2565ff1b35c166f7 1fbf3726a9b86031 d507b1e6ed90a635 e04258f0c2377648 e0c62e31266a361a 339426c6c267f239 5529c79ea27cf837 b2a113b6cb2e9761 724abb11bf7f968f e530e201d561e896 708b2157705df8bc 24ebde8c8d81e063 0e84b9588f32d6cf 932b9be7de2f92f8 e3a6ddd7804ad39d bebfdb72998d5e23 ac60c214edb55ab7 604bdcad272422b4 8b26cebe69d22564 0c97856545cc05f1 7a0c70b1a3894e98 68db25f75050b20c 78887fe89f963ae0 052c28dd4e645be0 db2b16ea614df668 206af37d527cb3e0 344fa2b9a6aea164 f409f72cee49ede6 760b47539ccb62ef 82ce64edb982f29b e018217ad4c1af4f 412877577e3d366f fb846ff0c0c37648 21976fde3ad55f1d 3a978560bd62cde3 47a40fb31d871395 ad1e45f84bbcb6c0 c6781efa67d2dae7 9bf5447492aeefe2 259b29e87849afee 575ab5e9b00466e4 28a737e2064ed4dc 738d7dea1347ccc9 704825b738d59ad6 6ee1534010e24b98 3a9068264b217056 54351b947580fcb9 e3a74c7b8720055e 7905f33ccfc2e4e3 304ba43af11ffcd4 cd6d751ba0862bf7 bc50b64d025b33b9 9f0f8592f1316c90 b878414f80df5b42 ac15c475079db8c2 7bf0a84891a9a1cd 197266ab6312a9b4 b819506b9d465953 7ac80b661528f312 43824ac80c07459e 44afa1663d7f14b7 909b55a2813e2660 35bf247557b3778b f51fb8723773133e f579563aa27e13c6 e536778459b4f7d7 " }
local offered, offered_n = {}, 0
local greeted, s_look, s_told = {}, nil, false     -- set 178: who you greeted (and when), who you look at

-- Set 51: the game hides world prompts while you are locked on, so the offer is the lock-on
-- kind of prompt (as the helper plugin's "Sell": the lock-on Triangle, standard mode,
-- attributes 14, 17, 18), made once and shown while you are locked on to someone who can
-- have one. s_id is -1 while it is that prompt; a world prompt is the fall-back (3 failed makes).
local sp = { gp = nil, gshow = nil, gbad = 0 }
-- Set 233: the "Sample" row in the game's wheel (CONFIG.wheel). sp.wheel is nil when it is switched
-- off or the module is missing; on a VISE without vise.item the module says so once and does nothing.
if type(CONFIG.wheel) == "table" and CONFIG.wheel.on then
    local okv, it = pcall(function() return vise.item end)
    local ok, make = pcall(require, "drug_wheel")
    local ok2, w = pcall(function()
        return make({ call = N, log = function(s) vise.log(s) end, item = okv and it or nil, row = CONFIG.wheel,
            valid = vise.native.handle_valid, cool = CONFIG.sample_calm * TPS, soon = (tonumber(CONFIG.wheel.redraw) or 6) * TPS })
    end)
    sp.wheel = (ok and ok2 and type(w) == "table" and type(w.step) == "function" and type(w.used) == "function") and w or nil
    if not sp.wheel then
        vise.log(TAG .. "wheel: no Sample in the wheel (scripts\\lib\\drug_wheel.luau): samples by lock-on only")
    end
end
local function sample_ui(show)
    local function U(name, sig, ...)
        return pcall(N, "HUD::_UI_PROMPT_" .. name, sig, ...)
    end
    if sp.gp then
        local ok, valid = U("IS_VALID", "i32->b", sp.gp)
        if not (ok and valid == true) then
            sp.gp, sp.gshow = nil, nil
        elseif sp.gshow ~= show or tick % 60 == 0 then
            U("SET_VISIBLE", "i32,b->", sp.gp, show)
            U("SET_ENABLED", "i32,b->", sp.gp, show)
            sp.gshow = show
            return true
        else
            return true
        end
    end
    if not show or (sp.gbad or 0) > 2 then
        return sp.gp ~= nil
    end
    local label = vise.joaat("INTERACT_GREET")
    local words = buffer.create(16)
    buffer.writestring(words, 0, "Offer a sample")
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
        sp.gp, sp.gshow, sp.gbad = id, true, 0
        vise.log(TAG .. "sample prompt " .. id .. " made (the lock-on kind)")
    else
        sp.gbad = (sp.gbad or 0) + 1
        vise.log(TAG .. "no lock-on sample prompt (" .. tostring(set) .. ", " .. tostring(id) .. ")"
            .. ((sp.gbad > 2) and ": the floating kind instead" or ""))
    end
    pcall(N, "VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
    return sp.gp ~= nil
end

local function sample_drop()
    if s_id ~= nil and s_id >= 0 then
        pcall(Prompt.remove, s_id)
    end
    if s_id == -1 then
        sample_ui(false)
    end
    if s_ped ~= nil and calm[s_ped] ~= nil then      -- set 169: calm a little longer, then let go
        calm[s_ped] = tick + CONFIG.sample_calm * TPS
    end
    s_id, s_ped = nil, nil
end

-- Set 49: whoever you are locked on to (the left trigger), if they are a passer-by on foot,
-- within CONFIG.sample_range and not yet asked.
local function sample_who(near)
    local out = buffer.create(16)
    local ok, found
    if near then        -- set 233, only with CONFIG.wheel.near: the nearest one within range, never you
        ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", px, py, pz, CONFIG.sample_range,
            true, true, out, false, true, true, true)
        local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
        ok = ok and okm and buffer.tostring(out) ~= me
    else
        ok, found = pcall(N, "PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,i32,b->b", 0, out, 0, true)
    end
    local h = buffer.tostring(out)
    if not (ok and found == true) or offered[h] or not vise.native.handle_valid(h) then
        return nil
    end
    local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if not okc or type(x) ~= "number" or (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 > CONFIG.sample_range ^ 2 then
        return nil
    end
    -- Set 52: samples during a deal too, but not to a customer at their spot.
    if busy and (x - job_x) ^ 2 + (y - job_y) ^ 2 < 25 then
        return nil
    end
    -- Set 200: nor while a walk-up is on his way or with you (he is not at his spot: locked on
    -- to, he would get "Offer a sample" beside "Sell").
    if busy and job_o ~= nil and job_o.walk then
        return nil
    end
    for _, o in queue do
        if (x - o.x) ^ 2 + (y - o.y) ^ 2 < 25 then
            return nil
        end
    end
    local okp, cop = pcall(N, "PED::_IS_PED_A_COP", "h->b", h)      -- FORK CHANGE: no samples for officers
    if okp and cop == true then
        return nil
    end
    -- FORK CHANGE: nor for the story's characters (a model of their own). The list is The Contractor's,
    -- scripts\lib\contractor_story.luau; without that mod only the mission check below is left.
    if CONFIG.STORY == nil then
        local oks, list = pcall(require, "contractor_story")
        CONFIG.STORY = oks and type(list) == "table" and type(list.name) == "function" and list or false
        vise.log(TAG .. "sample: " .. (CONFIG.STORY and "never for the story's characters (" .. tostring(CONFIG.STORY.count) .. " known)"
            or "no list of the story's characters (scripts\\lib\\contractor_story.luau)"))
    end
    if CONFIG.STORY then
        local okn, name = pcall(CONFIG.STORY.name, h)
        if okn and name ~= nil then
            if CONFIG.story_last ~= name then
                CONFIG.story_last = name
                vise.log(TAG .. "sample: not offered, a story character (" .. name .. ")")
            end
            return nil
        end
    end
    local ok1, mission = pcall(N, "ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
    local ok2, in_car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false)
    local ok3, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", h)
    local _, human = pcall(N, "PED::IS_PED_HUMAN", "h->b", h)
    if not (ok1 and ok2 and ok3) or mission == true or in_car == true or dead == true or human == false then
        return nil
    end
    return h
end

local function sample_give()
    local ped = s_ped
    if calm[ped] == nil then        -- set 190: calm from here on, for the hand-over and a while after
        calm_set(ped, true)
        calm[ped] = 0
    end
    offered[s_ped] = true
    offered_n += 1
    if offered_n > 60 then
        offered, offered_n = { [s_ped] = true }, 1
    end
    sample_drop()
    local r, join, kind = math.random(100), CONFIG.sample_join, "someone"
    local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
    m = (okm and m ~= nil) and string.lower(string.gsub(tostring(m), "^0[xX]", "")) or "unknown"
    m = string.rep("0", 16 - #m) .. m
    if string.find(KINDS[1], " " .. m .. " ", 1, true) then
        join, kind = CONFIG.sample_join_low, "a vagrant"
    elseif string.find(KINDS[2], " " .. m .. " ", 1, true) then
        join, kind = CONFIG.sample_join_gang, "a gang member"
    end
    -- FORK CHANGE (one button, and it picks): what they like, else what the area goes for, else what you have
    -- most of. They take it as often as before; the number is saved at the odds of a stranger who buys from you.
    local pick, most, rank, words = nil, 0, -1, ""
    for i = 1, #DRUGS do
        if selling(i) and grams[i] >= 1 then
            local _, w, k = LOOKS.likes(DRUGS[i].name, m, px, py, kind == "a vagrant" and "street" or kind == "a gang member" and "gang" or nil)
            if k > rank or (k == rank and grams[i] > most) then
                pick, most, rank, words = i, grams[i], k, w
            end
        end
    end
    local take = CONFIG.sample_take
    if LOOKS.re then
        local odds = LOOKS.re.odds(rank > 0, px, py)
        take, join = math.max(0, join + take - odds), odds
    end
    vise.log(TAG .. "sample to " .. kind .. " (model " .. m .. "): " .. (pick and DRUGS[pick].name or "nothing") .. ", " .. words .. "; "
        .. string.format("%d, number up to %.1f, takes it up to %.0f", r, join, join + take))
    if pick ~= nil and kind == "a gang member" then      -- FORK CHANGE: their gang minds, taken or not (lib\drug_turf.luau)
        pcall(vise.events.emit, "drug_gang_sample", string.format("%s|%.1f|%.1f", m, px, py))
    end
    if pick == nil then
        return
    elseif r > join + take + 0.001 then
        say("Not interested.")
        if sp.voice == nil then      -- FORK CHANGE: and they say so (lib\drug_voice.luau)
            local okv, v = pcall(require, "drug_voice")
            sp.voice = okv and type(v) == "table" and v or false
        end
        if sp.voice then
            local okv, e = pcall(sp.voice.refuse, ped, select(2, pcall(N, "PLAYER::PLAYER_PED_ID", "->h")), tick)
            if not okv then
                vise.log(TAG .. "sample: voice: " .. tostring(e))
            end
        end
        pcall(vise.events.emit, "drug_sold", "=0|s")     -- set 64: heat for the offer
        return
    end
    pcall(vise.events.emit, "drug_sold", DRUGS[pick].name .. "=1|s")
    grams[pick] -= 1
    -- Set 69: a customer's hand-over (+0x10 to whom, +0x34 2 = an entity)
    local f, _, me = buffer.create(0x60), pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    local okp, started = false, false
    if PACK and type(me) == "string" then      -- set 189z21: a small packet from your hand to theirs
        okp, started = pcall(PACK.sample, me, ped, DRUGS[pick].name)
    end
    if type(me) == "string" and not (okp and started == true) then
        buffer.writestring(f, 0x10, me)
        buffer.writei32(f, 0x34, 2)
        vise.log(TAG .. "sample: hand-over " .. tostring(select(2, pcall(N, "TASK::_TASK_HANDOVER", "h,buf->b", ped, f))))
    end
    local girl = select(2, pcall(N, "PED::IS_PED_MALE", "h->b", ped)) == false
    local c = r <= join and line_add(pick, px, py, pz, nil, { model = m ~= "0000000000unknown" and not string.find(m, "%X") and m or nil, girl = girl }) or nil
    if c ~= nil then
        if CONFIG.RISK then pcall(CONFIG.RISK.joined, c.who) end       -- set 237 (risk): from a sample
        c.open = true       -- set 237 (snitch): you met in the open
        say(c.who .. " liked the " .. DRUGS[pick].name .. " and saved your number. " .. #line .. " on your line.")
    else
        say("They took the " .. DRUGS[pick].name .. " but didn't want your number.")
    end
end

-- Set 233: "Sample" picked in the game's wheel. With "Offer a sample" up for someone (you are
-- locked on to them: sample_step has just looked) it is that prompt's press. With nobody the
-- prompt is for it does nothing and says nothing, unless CONFIG.wheel.near asks for the nearest.
function sp.pick(hv)
    if s_ped ~= nil then
        sample_give()
        sp.wheel.used(tick)     -- (only a pick that made an offer starts the module's wait)
        return
    elseif not CONFIG.wheel.near or hv.plug or not (P_ok and type(Prompt) == "table" and line_ready and have_pos)
        or #line >= CONFIG.line_max then
        return
    end
    local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    local ok2, in_car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false)
    if not (ok and ok2) or in_car == true then
        return
    end
    local h = sample_who(true)
    local g = h and greeted[h]
    if h == nil then
        say("Nobody close enough to offer a sample to.")
    elseif not has_stock then
        say("No sample to offer: you have no loose grams of a drug you sell.")
    elseif CONFIG.sample_greet_first and (g == nil or tick < g + CONFIG.sample_after_greet * TPS) then
        say("Greet them first (Triangle / Y, F on a keyboard), then you can offer a sample.")
    else
        s_ped = h
        sample_give()
        sp.wheel.used(tick)
    end
end

-- Set 48, the hand-over at the drop-off: drug_dropoff.luau says the stage ("J|...", see its
-- stage()); at "1" (there, on foot, nobody being paid) the customer standing at the spot gets
-- the game's floating prompt, which hands over ("d|hand"). hv: { stage, id }.
local hv = { stage = "0", id = nil, tri = false, plug = false }
pcall(vise.events.on, "drug_state", function(text)
    if type(text) == "string" and string.sub(text, 1, 2) == "J|" then
        local st, paid = string.match(text, "|(%d)|(%d)$")
        hv.stage = (st == "1" and paid == "0") and "1" or "0"
        hv.st, hv.paid = st, paid
    elseif type(text) == "string" and string.sub(text, 1, 2) == "P|" then
        hv.plug = string.sub(text, 5, 5) == "1"        -- with the Plug: L2 + Triangle is his menu
    end
end)
local function hand_drop()
    if hv.id ~= nil then
        pcall(Prompt.remove, hv.id)
        hv.id = nil
    end
end
local function hand_step()
    if hv.id ~= nil and Prompt.pressed(hv.id) then
        hand_drop()
        hv.stage = "0"
        pcall(vise.events.emit, "drug_cmd", "d|hand")
        return
    end
    if tick % 20 ~= 5 then
        return
    end
    local want = busy and hv.stage == "1" and CONFIG.hand_prompt and P_ok and type(Prompt) == "table"
        and not (job_o ~= nil and job_o.walk)       -- set 200: a walk-up is not at his spot
    if not want or (hv.id ~= nil and tick % 100 == 5 and not Prompt.exists(hv.id)) then
        hand_drop()
    end
    if want and hv.id == nil then
        local out = buffer.create(16)
        local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", job_x, job_y, job_z + 1.0, 2.5,
            true, true, out, false, true, true, true)
        local h = buffer.tostring(out)
        local ok2, id
        if ok and found == true and vise.native.handle_valid(h) then
            ok2, id = pcall(Prompt.on, h, "Hand over", 0, 0, 0.4)
        else
            ok2, id = pcall(Prompt.at, job_x, job_y, job_z + 1.0, "Hand over")
        end
        hv.id = ok2 and type(id) == "number" and id or nil
    end
end

local function sample_step()
    if sp.voice then      -- FORK CHANGE
        pcall(sp.voice.step, tick)
    end
    hand_step()
    if buy_ask ~= nil then        -- set 189z23: a plug's hand-over was asked for
        buy_step()
    end
    if ear ~= nil and tick >= ear.off then      -- set 189z23: the call is over, the phone goes away
        pcall(ear_off)
    end
    if PACK and PACK.active() then      -- set 189z21: a sample's hand-over under way
        local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
        local oks, e = pcall(PACK.step, (okm and vise.native.handle_valid(me)) and me or nil)
        if not oks and tick > (sp.err or 0) then
            sp.err = tick + 430
            vise.log(TAG .. "sample hand-over: " .. tostring(e))
        end
    end
    local aim = down(CONFIG.sample_aim) or down(CONFIG.sample_mouse)
    local tri = down(CONFIG.sample_btn) or down(CONFIG.sample_key)
    local hit = tri and not hv.tri
    hv.tri = tri
    local press = false
    if s_id == -1 then
        local okp, p = pcall(N, "HUD::_UI_PROMPT_IS_JUST_PRESSED", "i32->b", sp.gp)
        press = okp and p == true
    elseif s_id ~= nil then
        press = Prompt.pressed(s_id)
    end
    if s_id ~= nil and (press or hit and aim) then
        sample_give()
        return
    end
    if hit and aim and s_id == nil and s_look ~= nil and greeted[s_look] == nil then
        greeted[s_look] = tick      -- set 178: this Triangle was the game's greet
        vise.log(TAG .. "sample: greeted; the offer comes in " .. CONFIG.sample_after_greet .. " s")
    end
    if tick % 10 ~= 1 then
        return
    end
    calm_step()
    local h = nil
    s_look = nil
    if aim and not hv.plug and P_ok and type(Prompt) == "table" and line_ready and have_pos
        and #line < CONFIG.line_max then
        local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
        local ok2, in_car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false)
        if ok and ok2 and in_car ~= true then
            h = sample_who()
            s_look = h
            if h and CONFIG.sample_greet_first then      -- set 178: greet first, then the offer
                local g = greeted[h]
                if g == nil or tick < g + CONFIG.sample_after_greet * TPS then
                    if g == nil and not s_told and has_stock then
                        s_told = true
                        say("Greet them first (Triangle / Y, F on a keyboard), then you can offer a sample.")
                    end
                    h = nil
                end
            end
            if h and not has_stock then     -- set 69
                h = nil
                -- Set 227 (a player: "everytime I speak with PNJ, it says that I do not have drugs to
                -- give them ... like it think I'm always with Dealing ON"): locking on is also how you
                -- talk to people, so this is only said while Dealing is on.
                if dealing and tick > (sp.t or 0) then
                    sp.t = tick + 2580
                    say("No sample to offer: you have no loose grams of a drug you sell.")
                end
            end
        end
    end
    if h ~= s_ped or (s_id ~= nil and s_id >= 0 and tick % 100 == 11 and not Prompt.exists(s_id))
        or (s_id == -1 and not sample_ui(true)) then
        sample_drop()
        if h ~= nil and sample_ui(true) then
            s_id, s_ped = -1, h
        elseif h ~= nil then
            local ok, id = pcall(Prompt.on, h, "Offer a sample", 0, 0, 0.4)
            if ok and type(id) == "number" then
                s_id, s_ped = id, h
            end
        end
        if s_ped ~= nil and CONFIG.sample_calm_lock then      -- set 169 (off since set 190)
            if calm[s_ped] == nil then
                calm_set(s_ped, true)
            end
            calm[s_ped] = 0
        end
    end
    -- Set 233: "Sample" picked in the game's wheel (after the look above: s_ped is who the prompt is for now)
    if sp.wheel ~= nil and sp.wheel.step(tick, (quiet.away ~= nil and tick < quiet.away + TPS) or (PACK ~= nil and PACK.active())) then
        sp.pick(hv)
    end
end

-- Once a tick: the line begins when the stash is known; the screen scripts are told about it.
function line_step()
    if not line_ready then
        if have_stash then
            line_begin()
        end
        return
    end
    if (line_news or tick % 1200 == 613) and tick % 20 == 13 then
        line_news = false
        local parts = table.create(#line)
        for i, c in line do
            parts[i] = c.who .. ":" .. c.loy .. ":" .. DRUGS[c.fav].name .. ":" .. c.n
        end
        pcall(vise.events.emit, "drug_state", "L|" .. #line .. "|" .. table.concat(parts, ","))
    end
    if CONFIG.burner.m then     -- set 237: a new number
        CONFIG.burner.m.step()
    end
    sample_step()
end

-- Once a second: the clock; customers out of patience; waiting customers standing at their
-- spots (when it is time and you are near); the next order to start, or one you walked up to.
local function q_stand(o, d2, alive)
    local _, e = blip_there(o.blip or 0)
    if e == false and tick % 5 == 0 then q_mark(o) end  -- set 109: gone with its game script
    local near = alive and gm >= o.due - 10 and d2 < CONFIG.stand_range ^ 2
    if near and tick >= o.q_next then
        LOOKS.fit(o, true)      -- FORK CHANGE: before he is made
        o.fit = true            -- (he stands there as he is from now on)
        LOOKS.keep(o)
        o.q, o.q_next = true, tick + 300
        vise.log(string.format("drug_dealer: CUST Q %d %.2f %.2f %.2f %.1f %s", o.slot, o.x, o.y, o.z + 1.0,
            math.deg(math.atan2(o.x - px, py - o.y)) % 360, o.model))
    elseif o.q and d2 > (CONFIG.stand_range + 60) ^ 2 then
        o.q, o.q_next = false, 0
        vise.log("drug_dealer: CUST E " .. o.slot)
    end
end

local function queue_step()
    clock_step()
    if busy and job_o ~= nil and not job_o.fit and not job_o.walk and have_pos and far2(job_o) < 150 * 150 then
        if LOOKS.fit(job_o, true) then      -- FORK CHANGE: drug_dropoff.luau makes him at 120 m
            pcall(vise.events.emit, "drug_job_model", job_o.who .. "|" .. job_o.model)
        else
            job_o.fit = true                -- (asked once)
            LOOKS.keep(job_o)
        end
    end
    if rob_hold > 0 and (down(0x8C) or down(0x89) or tick > rob_hold) then
        rob_hold = 0
    end
    local alive = down(0x88)
    local best, best_d = nil, math.huge
    for i = #queue, 1, -1 do
        local o = queue[i]
        if o.more == nil and have_pos then      -- FORK CHANGE: a long drive gets more time (a game minute is 2 seconds)
            o.more = LOOKS.re and LOOKS.re.extra(math.sqrt(far2(o))) / 2 or 0
        end
        if gm > o.due + CONFIG.wait_minutes + (o.more or 0) and tick < quiet.till then
            o.due = gm      -- set 190: the time went by while you were away: they wait from now
            q_save()
        elseif gm > o.due + CONFIG.wait_minutes + (o.more or 0) then
            q_drop(o, true)
            line_loy(o.c, -1)
            say(o.who .. " got tired of waiting.")
        else
            local d2 = far2(o)
            q_stand(o, d2, alive)
            if gm >= o.due and d2 < best_d then
                best, best_d = o, d2
            end
        end
    end
    if go_next ~= nil and not busy then
        best, go_next = table.find(queue, go_next) and go_next or best, nil
    end
    if best == nil or not have_pos then
        return
    end
    if not busy and switching == nil and rob_hold == 0 then
        activate(best)
    elseif busy and job_o ~= nil and best_d < CONFIG.switch_range ^ 2 and (job_x - px) ^ 2 + (job_y - py) ^ 2 > 120 * 120 then
        switch_to(best)
    elseif busy and job_o ~= nil and best_d < CONFIG.walk_switch ^ 2 and best_d < (job_x - px) ^ 2 + (job_y - py) ^ 2
        and hv.st ~= "5" and hv.paid ~= "1" then
        switch_to(best)         -- set 53: you walked up to another waiting customer: sell to him first
    end
end

-- "Q|..." for the app: the clock 1 to 6 hours on, and every waiting order.
local function tell_queue()
    q_news = false
    local t = table.create(6)
    for h = 1, 6 do
        t[h] = clock_text((last_mod or 0) + h * 60)
    end
    local parts = { "Q", table.concat(t, ",") }
    for _, o in queue do
        local dx, dy = o.x - px, o.y - py
        table.insert(parts, string.format("%s;%s;%s;%s;%d;%d", o.who, DRUGS[o.drug].name, o.what,
            o.due <= gm and "now" or clock_text((last_mod or 0) + o.due - gm), math.floor(math.sqrt(dx * dx + dy * dy) / 5 + 0.5) * 5,
            math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1))
    end
    pcall(vise.events.emit, "drug_state", table.concat(parts, "|"))
end

function q_clear(silent)      -- (silent, set 197: the caller says it)
    for _, o in queue do
        q_unmark(o)
    end
    if #queue > 0 and not silent then
        say("Your " .. #queue .. " other orders are off.")
    end
    queue = {}
    vise.log("drug_dealer: CUST X")
    q_save()
end

-- The saved list, once the line is known (gm is 0 then: the times are kept as minutes to go).
local function q_load()
    local ok, text = pcall(CONFIG.sv_get, "queue")
    if not ok or type(text) ~= "string" then
        return
    end
    for item in string.gmatch(text, "[^;]+") do
        local who, model, drug, qty, price, x, y, z, what, left = string.match(item,
            "^(.-)|(.-)|(%d+)|(%d+)|(%d+)|([-%d.]+)|([-%d.]+)|([-%d.]+)|(.-)|(-?%d+)$")
        if who ~= nil and DRUGS[tonumber(drug)] ~= nil then
            q_add({ c = line_find(who), who = who, model = model, drug = tonumber(drug), qty = tonumber(qty), price = tonumber(price),
                x = tonumber(x), y = tonumber(y), z = tonumber(z), what = what, due = gm + tonumber(left) })
        end
    end
    vise.log(TAG .. #queue .. " orders waiting")
end

pcall(vise.on_unload, function()
    if GR_ok then
        pcall(GR.stop, N)       -- set 233
    end
    pcall(ear_off)
    sample_drop()
    if sp.gp then
        pcall(N, "HUD::_UI_PROMPT_DELETE", "i32->", sp.gp)
    end
    hand_drop()
    for _, o in queue do
        q_unmark(o)
    end
    vise.log("drug_dealer: CUST X")
end)

-- Set 197: the ring of a customer getting in touch (VISE's own player; said once in the log).
local function ring()
    local a = vise.audio
    if type(CONFIG.ring) ~= "string" or type(a) ~= "table" or type(a.play) ~= "function" then
        return
    end
    if GR_ok and select(2, pcall(GR.ring, CONFIG.ring_game, a, N, tick, TPS)) == true then     -- set 233: the game's own ringtone rings
        return
    end
    local ok, played = pcall(a.play, CONFIG.ring)
    if not quiet.ring_said then
        quiet.ring_said = true
        vise.log(TAG .. "ring: " .. (ok and played == true and "played " .. CONFIG.ring or "not played (" .. tostring(played) .. ")"))
    end
end

-- The text on screen runs out; or it is time for a new one.
local function run_offers()
    if tick < quiet.till then       -- set 190
        if offer ~= nil then
            vise.log(TAG .. offer.who .. "'s text is taken back (quiet time): no loyalty lost")
            offer.c.at = 0
            offer = nil
            dirty = true
        end
        next_order = math.max(next_order, quiet.till)
        return
    end
    if dealing and #queue + (busy and 1 or 0) < CONFIG.orders_max then
        if offer ~= nil then
            -- set 197: it rings as it comes in, and again while it waits
            local age, every = CONFIG.offer_seconds * TPS - offer.left, math.max(1, math.floor(CONFIG.ring_every * TPS))
            if age % every == 0 and age // every < CONFIG.ring_times then
                ring()
            end
            offer.left -= 1
            if offer.left <= 0 then
                if not (post.sd and post.sd.let(offer.who, #queue, false)) and not LOOKS.far(offer.c) and not offer.turf then     -- set 237 (FORK CHANGE: nothing lost while you are away, or for a meet beside gang turf)
                line_loy(offer.c, -1)       -- a text left unanswered
                end
                offer = nil
                next_order = gap()
                dirty = true
            end
        elseif has_stock and have_pos and tick >= next_order and tick % 8 == 0 then
            try_new_offer()
            if offer == nil and tries >= 25 then
                -- Nowhere to meet around here (indoors, out at sea): try again in a while.
                vise.log(TAG .. "no place to meet found around here in 25 tries" .. (pending and (" for " .. pending.c.who) or ": nobody could text"))
                if admin.now then
                    admin.now = nil
                    say("Admin: no place to meet was found around here. Move on a bit and ask again.")
                end
                tries, pending = 0, nil
                next_order = tick + 20 * TPS
            end
        end
    end
end

-- The admin menu's word, on the tick after it came.
local function admin_step()
    local a = admin.ask
    admin.ask = nil
    if a == "text" then
        if not dealing then
            say("Admin: turn dealing on first.")
        elseif offer ~= nil then
            say("Admin: a text is already on your screen.")
        elseif not has_stock then
            say("Admin: you have nothing to sell: give yourself some drugs first.")
        elseif #queue + (busy and 1 or 0) >= CONFIG.orders_max then
            say("Admin: you have " .. CONFIG.orders_max .. " orders already.")
        else
            next_order, pending, tries = tick, nil, 0
            admin.now = true        -- set 189z14: anyone on your line, waiting or not, any drug you have
            say("Admin: a customer texts you now.")
        end
    elseif a == "lvl|1" or a == "lvl|-1" then
        local to = math.clamp(tier + (a == "lvl|1" and 1 or -1), 1, #TIER_AT)
        if to == tier then
            say("Admin: you are " .. TIER_NAME[tier] .. " already, the " .. (to == 1 and "lowest" or "highest") .. " level.")
        else
            earned, tier, rep_news, dirty = TIER_AT[to], to, true, true
            if admin.RE then admin.RE.set(to) end       -- set 237
            pcall(CONFIG.sv_set, "earned", earned)
            if a == "lvl|1" then
                level_note()
            else
                say("Admin: your rep is " .. TIER_NAME[tier] .. " now.")
            end
        end
    elseif a == "add" then      -- set 72: someone new on your line
        local c = line_add(math.random(#DRUGS), px, py, pz)
        say(c and ("Admin: " .. c.who .. " has your number now. " .. #line .. " on your line.") or "Admin: your line is full.")
    elseif a == "t|turf" then     -- FORK CHANGE: the next text asks for a meet beside a gang's block
        TURF.test = true
        say(#TURF.blocks > 0 and "Test: the next text asks to meet beside gang turf, if the customer lives near a block. Pick \"customer text now\" to get one."
            or "Test: no gang holds a block right now (or the turf part is not loaded).")
    elseif a == "t|car" then      -- FORK CHANGE: the test page
        if post.on then
            post.car_t, post.next = tick + 180 * TPS, tick
            post.test, post.test_at = post.car_t, tick + 5 * TPS
            if post.cars then
                post.cars.tally(true)
            end
            say("Test: the next customer comes by car, from out of sight to where you stand. Stay put, on foot.")
        else
            say("Test: post up by a road first, then pick this again.")
        end
    elseif a == "none" then
        admin.next = nil
        say("Admin: the next order is an ordinary one again.")
    elseif a == "rob" or a == "gang" or a == "crew" then
        admin.next = a
        say("Admin: the next order you start is " .. (a == "rob" and "a stick-up" or a == "gang" and "a rival gang's trap"
            or "a big customer with guards") .. (busy and " (not the one under way)." or "."))
    end
end

-- FORK CHANGE: loaded anew while the game runs (an update of this script or one of its libs), dealing and
-- posting up carry on by themselves; they used to end without a word. After a game restart both are off, as before.
do
    local hot = type(vise.hot) == "table" and vise.hot or nil
    local ok, was = false, nil
    if hot then
        ok, was = pcall(hot.take)
    end
    local back = ok and type(was) == "table" and was.dealing == true and { post = was.post == true } or nil
    if hot then
        pcall(hot.keep, function()
            return { dealing = dealing or back ~= nil, post = post.on or (back ~= nil and back.post) }
        end)
    end
    function CONFIG.carry_on()
        if back == nil or tick % 10 ~= 5 then
            return
        end
        if tick > 30 * TPS then
            vise.log(TAG .. "loaded anew: dealing not switched on again (no stash or no position for 30 s)")
            back = nil
        elseif have_stash and have_pos and line_ready then
            local up = back.post
            back = nil
            vise.log(TAG .. "loaded anew: carrying on, dealing" .. (up and " and posted up" or ""))
            if not dealing then
                toggle_dealing()
            end
            if up and not post.on then
                post_toggle()
            end
        end
    end
end

vise.on_tick(function()
    CONFIG.sv_step()      -- set 220: one waiting save a tick
    if not CONFIG.enabled then
        return
    end
    tick += 1
    -- Set 202 ("they look like the old ones"): this script's copy of lib\drug_map.luau learns the
    -- mod's own marker styles from drug_ui.luau, but only asked for them through other scripts. Loaded
    -- anew while the game runs (an update), it never heard them and its markers had the game's old
    -- picture. Now it asks itself, until it has been told.
    if DM_ok then
        DMAP.ready(tick)
    end
    if admin.ask ~= nil then
        admin_step()
    end
    read_notes()
    CONFIG.carry_on()     -- FORK CHANGE
    if tick % 12 == 4 or LOOKS.me == nil then      -- FORK CHANGE
        local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
        LOOKS.me = ok and me or nil
    end
    if LOOKS.rv then LOOKS.rv.step(LOOKS.me) end      -- FORK CHANGE
    if have_pos and LOOKS.lo then     -- FORK CHANGE: who is about here (scripts\lib\drug_locals.luau)
        LOOKS.lo.step(tick, LOOKS.me, px, py, pz)
    end
    if tick % 15 == 1 then
        where()
        quiet_look()        -- set 190
    elseif tick % 15 == 8 then
        risk_look()
    elseif tick % 1290 == 140 then
        risk_line()
    end
    line_step()
    if CONFIG.tk then CONFIG.tk.step(tick) end      -- set 237
    if CONFIG.sn ~= nil and line_ready and tick % TPS == 30 then     -- set 237 (snitch)
        CONFIG.sn.step(line, queue, job_c, offer, pending, gm, tick, dealing, quiet.till, sales)
    end
    if post.po then post.po.step(tick, gm, px, py, line_ready and have_pos and tick >= quiet.till, post.on, dealing) end      -- set 237 (poach)
    if line_ready and tick % TPS == 21 then
        if not q_loaded then
            q_loaded = true
            q_load()
        end
        queue_step()
    end
    if q_news and tick % 20 == 17 or tick % (5 * TPS) == 40 then
        tell_queue()
    end
    local act = wanted()
    if act ~= nil then
        act_on(act)
    end
    if GR_ok then       -- set 233: the game's ringtone ends in time, or with the text
        pcall(GR.step, CONFIG.ring_game, vise.audio, N, tick, dealing, offer ~= nil, CONFIG.ring)
    end
    run_offers()
    if post.on then         -- set 200
        post_step()
    end
    if dirty or tick % 600 == 300 then
        tell()
    elseif offer ~= nil and tick % TPS == 0 then
        -- The countdown every second, and where the meeting is every five.
        if tick % (5 * TPS) == 0 then
            tell_offer()
        else
            tell_time()
        end
    end
end)
