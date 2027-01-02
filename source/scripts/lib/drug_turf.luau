-- Drug Dealer: turf (a VISE Luau module in scripts\lib, GTA VI 1.0.2.1), loaded by
-- drug_dropoff.luau with require and run from its tick; it shares that script's saved data.
-- People, cash and keys are the helper plugin's job (drug-inv.asi, asked through vise.log lines).
--
-- Set 177 ("I WANT TO OVERHAUL THE GANG SYSTEM", "I WANT IT TO FEEL REALISTIC AND I STILL DONT
-- GET THE ZONE", "I WANT IT MORE LIKE SAN ANDREAS"): gang wars over a fixed turf map.
--   - The city is cut into territories (CONFIG.turf.places), each a gang's from the start, a ring
--     on the big map: red for a gang's, your colour for yours, flashing while it is fought over.
--   - A gang's men hang out in each of its territories. Hurt or shoot at one of them and a gang
--     war starts: kill CONFIG.turf.waves waves of them (later ones come in a car too) without
--     leaving the territory and it is yours. Leave it too long, or die, and the war is lost.
--   - A territory of yours pays CONFIG.turf.pay a game day, and a sale made on it pays sell
--     percent more. Your gang's men hang out in it (plugin places 25-30, drug-inv.asi 0.48.0);
--     lock on to one and press Triangle to recruit him as a bodyguard, free (drug_plug.luau).
--   - Now and then a gang comes for a territory of yours: be there within attack.warn seconds
--     and beat its waves, or it is theirs again.
--   - Kept from before: truces, drive-bys from angry gangs, tips on dealers.
-- Gone (sets 84-101): zones made as you went, the shot caller, the 2-minute hold, taking a zone
-- as a corner (that was capped at your corners: why the zone was never yours), the bosses.
--
--
-- Set 191 ("i want to make the gang system like real life rather than arcade like the dealing
-- system"; the user's choices: taking turf both ways, street warnings, pay or beef, slow
-- retaliation, real turf income, square zones, "IT SHOULD BE WELL PLACED IN HOODS"):
--   - The map is 22 square blocks (CONFIG.turf.places) on the hood streets of Southside, Little
--     Cuba, Rockridge, La Perle, Crosstown, Salton and Balsero, drawn as squares (drug_ui.luau).
--   - Each block has your pull on it, 0 to 100 (control). On a gang's block it grows with every
--     sale your corner crews make there, with your own sales, and with every man of theirs put
--     down; it fades by the day while nobody of yours works the block. At 100 the block is
--     yours. A block of yours loses pull when the gang hits back; at control.lose it is theirs
--     again.
--   - Sell on a gang's block without its leave and its men warn you, the next time hold you up
--     and take a share of what you carry (drug-inv.asi 0.54.0; older: a last warning), then
--     shoot. Hitting one of them is a fight with the men there, not a war: only when war_at of
--     them are down is it a shootout for the block (30 to put down, as before), which takes the
--     block at once but brings heat (gang.war_heat) and their anger (gang.war_anger).
--   - Their leave: a tax (gang.tax percent of what you and your crews sell on their blocks, your
--     own share paid from BuckMe when the day turns), or you supply them: they order weight, you
--     hand it to their men, and you sell on their blocks free for supply.pass_days. With their
--     leave your pull there does not grow. A truce (as before) ends a beef.
--   - An angry gang (gang.angry) hits back at odd times over the days (gang.hit): it robs a
--     corner of yours, shoots at its crew (no sales for a while), robs a trap house you are away
--     from (drug_dealer.luau takes it out of the stash) or pushes onto a block of yours. No
--     countdown, no "be there in 4 minutes". Each hit spends some of its anger.
--   - A block pays only through sales: your corner crews bring turf.hood percent more on a
--     block of yours, and your own sales turf.sell percent more. The flat daily pay is gone.
-- Gone with it: gangs coming for a territory with a countdown (turf.attack), turf.pay.
--
-- Edit CONFIG below and save drug_dropoff.luau too (it loads this anew when it reloads).

return function(api)        -- api: call, valid, key, log (drug_dropoff.luau's game calls)
	-- Set 220: saves go through the loading script's queue (one write a tick, none for a value that
	-- has not changed); with an older drug_dropoff.luau straight to the save file, as before.
	api.save = api.save or vise.storage.set
	api.load = api.load or vise.storage.get

local CONFIG = {
	enabled = true,
	ticks_per_second = 43,       -- roughly; it follows the game's frame rate
	turf = {
		-- { name (on the phone, 28 letters at most, no ":"), x, y, z, side in metres, gang (a number
		-- of rival.gangs) }: a square block, its sides north-south and east-west, x y its middle.
		-- Set 191: 22 blocks of 200 m on the hood streets, placed on the map of the city's places
		-- (pawn shops, liquor and thrift stores, tire shops, botanicas, bail bonds): Southside (the
		-- PTT round their store and the community centre, the Kingfishers south of them), Little Cuba
		-- (Guardia), Rockridge (M7 Mara), La Perle and the recording studio (San 4 San), Crosstown
		-- (Kolt), Salton (Final Chapter), Balsero (La Polilla Negra). Blocks of one hood share
		-- their edges. None holds a place the game keeps as a gang's own (the San4San Stash House,
		-- the Southside Trap House) or a trap house you can buy (drug_trap.luau): the nearest edge
		-- is 15 m off. z is only a first guess for the ground (the city is flat); one with no
		-- walkable ground near its middle is dropped from the map when you get there.
		places = {
			{ "La Perle Strip", -1070, 1300, 3, 200, 5 },
			{ "La Perle North", -1100, 1500, 3, 200, 5 },
			{ "Botanica Block", -900, 1700, 3, 200, 5 },
			{ "Shoot-Out Block", -1100, 1100, 3, 200, 5 },
			{ "Rockridge Strip", -1300, 1100, 3, 200, 8 },
			{ "Dollar Store Block", -1400, 850, 3, 200, 8 },
			{ "Gun & Pawn Block", -1180, 700, 3, 200, 8 },
			{ "Vice City Pawn", -660, 1200, 3, 200, 7 },
			{ "Kirkwood", -660, 1400, 3, 200, 7 },
			{ "Rideout", -860, 980, 3, 200, 7 },
			{ "Little Cuba North", -1200, 120, 3, 200, 2 },
			{ "Little Cuba South", -1200, -80, 3, 200, 2 },
			{ "Lowballers", -2244, 288, 3, 200, 6 },
			{ "Buddy's Scrap", -2520, 610, 3, 200, 6 },
			{ "Salton Pawn", -1450, -600, 3, 200, 4 },
			{ "Lucky Plucker", -1280, -890, 3, 200, 4 },
			{ "PTT Block", -1700, -1840, 3, 200, 3 },
			{ "Scrapyard", -1900, -1980, 3, 200, 3 },
			{ "WLC Centre", -2100, -1980, 3, 200, 3 },
			{ "Mami's Grocery", -1700, -2040, 3, 200, 3 },
			{ "Juicy Joes", -1980, -2240, 3, 200, 1 },
			{ "Gator Plaza", -1860, -2440, 3, 200, 1 },
			-- FORK ADDITION: Kolt & Associates at home, in Port Gellhorn. Placed on the game's own
			-- scenario points for Kolt's people (read from the game's files): where they stand about
			-- outside their hideouts. No hideout lies in a block. A seventh number: the most men the
			-- mod adds there (the game's own Kolts are about as well). New blocks go at the END of
			-- this list: the saved map is kept by position (see `older` below).
			{ "Gellhorn North Lots", -6455, 4215, 10.5, 200, 7, 14 },
			{ "Gellhorn Top End", -6300, 4500, 14, 200, 7, 14 },
			{ "Gellhorn South Yards", -6400, 3400, 4.5, 200, 7, 14 },
			-- FORK ADDITION: the same for the other gangs whose people the game's files place outside
			-- the city blocks above: M7 in Hamlet, Final Chapter in Ambrosia, the Kingfishers at Big
			-- Pine. (Guardia and PTT stand where their city blocks already are; for San 4 San and La
			-- Polilla Negra the files name nobody we know, so they get none.)
			{ "Hamlet West", -2900, -3350, 6, 200, 8, 14 },
			{ "Hamlet East", -2640, -3240, 7, 200, 8, 14 },
			{ "Ambrosia West", -3225, 4075, 26, 200, 4, 14 },
			{ "Ambrosia North", -2750, 4375, 22.5, 200, 4, 14 },
			{ "Big Pine Camp", -5110, -1830, 5, 200, 1, 14 },
		},
		-- FORK ADDITION: the game's own people of a gang, by the game's faction of theirs
		-- (ENTITY::_GET_ENTITY_FACTION), for the gangs it is known of: put one down on a block of
		-- that gang and it counts like one of the mod's men there (their anger, your heat, your pull,
		-- and towards a shootout when a fight is on). Only Kolt & Associates (7) is certain so far.
		factions = { [7] = 0x15EC0179, [4] = 0x3A6B47CB }, -- 4: seen in game on people of model f409f72cee49ede6
		own_every = 3,           -- seconds between two looks for them, while you are on such a block
		-- FORK ADDITION: maps this one grew out of, as count|first|last. A save made with one of
		-- them keeps whose each block is; the blocks added since start as their gang's.
		older = { "22|La Perle Strip|Gator Plaza", "25|La Perle Strip|Gellhorn South Yards" },
		-- Set 177b3 ("i want men spread out"): a gang's men are scattered one by one all over its
		-- territory (`groups` spots, one man each, from near the middle out to `spread` of its
		-- radius), each walking about his spot. crew: all of them (places 1-crew), and wave 1 of a war.
		-- Set 189z22 ("make gang turf fully populated with gang members"): 20 men a territory (it
		-- was 12). The plugin has 24 places for a gang's men; 21-24 are kept for a plug's guards
		-- (drug_plugs.luau), so 20 is all of them. More needs more places in drug-inv.asi.
		spread = 0.85,
		-- Set 192 ("i want each gang zone to be filled with gang members chilling and walking
		-- talking so it feels alive", "many of them"): crew men on a gang's block with drug-inv.asi
		-- 0.55.0 or later (44 places: 1-20 and 25-44), crew_old with an older one (24 places).
		crew = 40, crew_old = 20,
		-- How they are made up, group after group until the crew is full, each group at a spot of
		-- its own: "hang" n men stand in a ring and talk, "pair" two walk the block side by side,
		-- "walk" one walks about, "post" one stands by himself, on his phone or watching.
		-- (Set 193: the posts are the block's dealers: buyers walk up to them. Five in a crew of 40.)
		layout = { { "hang", 4 }, { "pair", 2 }, { "post", 1 }, { "hang", 3 }, { "walk", 1 }, { "pair", 2 }, { "hang", 4 }, { "post", 1 },
			{ "pair", 2 }, { "hang", 3 }, { "post", 1 }, { "hang", 4 }, { "pair", 2 }, { "post", 1 }, { "hang", 3 }, { "pair", 2 },
			{ "post", 1 }, { "hang", 3 } },
		ring = 1.15,             -- metres from the middle of a group that hangs out to each of its men
		walk = 45,               -- metres round his spot a walker (and a pair) goes
		crew_range = 170,        -- metres from their spot: they are there
		-- men in each wave of a war; wave 1 is the crew. Set 189z22: when a wave needs more places
		-- than are left of the 24, the fallen are cleared and their places used again (w_step).
		-- Set 192: a war is war_kills of them put down (set 189z24: "you should only have to kill
		-- 30 enemies alltogether in the gang zone"), whoever they are; when none are left standing
		-- near you before that, `wave` more come. At 30 the rest give up and walk off.
		war_kills = 30, wave = 5,
		car_from = 2,            -- from this wave on, four of them come in a car
		near = { 55, 80 },       -- metres from you a wave turns up (the plugin counts one over 100 m off as run away)
		wave_gap = 6,            -- seconds between one wave down and the next
		leave = 20,              -- seconds outside the territory in a war before it is lost
		out = 40,                -- metres past its square that count as outside
		sell = 20,               -- percent more for a sale you make on your turf
		hood = 25,               -- set 191: percent more for each sale a corner crew of yours makes on your turf
		-- Set 191: their men you put down in one fight before it is a shootout for the block.
		war_at = 5,
		-- Set 191, your pull on a block (0-100). own: a sale of yours there; crew: a sale of a
		-- corner crew of yours there (one every ~15 s while it has stock: about two game days of
		-- selling for a block); kill: each of their men put down there; rob: their dealer robbed
		-- near it. fade: lost a game day on a gang's block no corner of yours works. On a block of
		-- yours: hold comes back a game day for each corner of yours on it, hit is lost when the
		-- gang hits back there, and at lose it is theirs again (your pull then: back).
		control = { own = 2, crew = 0.2, kill = 2, rob = 6, fade = 4, hold = 5, hit = 12, lose = 40, back = 20 },
		homies = 6,              -- your men hanging out in a territory of yours (places 25-30, all the plugin has; it was 4)
		-- your men: drug_plug.luau's crew_models
		homie_models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6", "7ac80b661528f312", "e536778459b4f7d7",
			"909b55a2813e2660", "35bf247557b3778b", "738d7dea1347ccc9", "704825b738d59ad6" },
		ring_id = 900000,        -- the map square of block i is ring_id + i (drug_ui.luau draws it)
		rings = 6,               -- rings told again a second (drug_ui drops one not heard of for ~35 s)
	},
	-- Set 193 ("i want to add it so that the gang members are dealing so you can see real deals
	-- take place around the map espesially in the gang zones"). Needs drug-inv.asi 0.56.0 (key
	-- 0xED). On a gang's block a buyer turns up every `every` seconds, walks up to one of the men
	-- posted there, they hand over (goods, then money) and he walks off. On a block of yours your
	-- men sell the same way. Off the blocks, every `street` seconds, a street deal: a seller of
	-- the gang that runs the place and his buyer meet near you, then both walk off.
	deals = {
		on = true,
		every = { 10, 26 },         -- seconds between two buyers on a block
		from = { 20, 36 },          -- metres from the dealer a buyer turns up
		clear = 18,                 -- and at least this far from you
		reach = 130,                -- metres from you a dealer may be for a deal of his to be staged
		again = 70,                 -- seconds before the same dealer, or the same buyer place, is used again
		street = { 80, 200 },       -- seconds between two street deals
		street_at = { 35, 90 },     -- metres from you the seller stands (FORK CHANGE, was 32 to 55)
		-- FORK CHANGE: nobody of a deal
		-- turns up on a road or where you can see it, and a street deal is in an alley or a quiet corner (drug_spot.luau)
		quiet = 8,                  -- places weighed before the best is taken; an alley is taken at once
		quiet_min = 2,              -- the least shelter: 2 = one side closed in and no road near; none: later
		-- the buyers: the customers' models (drug_orders.luau)
		buyers = { "13bb5f7616899f6d", "2a183feb65e84a8c", "6f4a92e77592f563", "2d0764b63ae0cb7e", "f1b508c8730603af",
			"cb497456903293de", "f77e3d519688c722", "d224e0da84676162", "f404154f7cfdecae", "d13b84fea300d58a", "09ba59df13c72376",
			"9a3a5aaaee35d3e4", "359c45c3dc9c9e9c", "da38b803052ade88", "0fffdd3e009c810b", "462ca4008ce9cb29" },
	},
	-- Set 193 ("there should be a gang leader you have to ask around the gang members to find
	-- there leader and then it puts a waypoint on the leader and you can go up and ask to supply
	-- them"). Needs drug-inv.asi 0.56.0. Lock on to one of a gang's men on a block of theirs and
	-- press Triangle ("Find the boss"): after `asks` different men one tells you. The leader
	-- stands in the middle ring of the gang's first block; he gets the mod's own marker and a GPS
	-- route (off within `near` metres). Lock on to him, Triangle ("Talk business"): the supply
	-- deal, which is no longer made from the app. His block lost: he is somewhere else, ask again.
	leader = {
		on = true,
		asks = { 2, 4 },
		near = 45,
		names = { "Big Reese", "Comandante", "Trey Eight", "Deacon", "Old Man San", "La Sombra", "Mr. Kolt", "El Chino" },
		lines = { "\"Who's asking?\" He looks you over and turns away.", "\"Never heard of no boss.\" He goes back to his phone.",
			"\"You police?\" He says nothing more." },
	},
	-- The gangs, and what a dealer of theirs holds. spots: where the men of a crew stand, metres
	-- east and north of their spot; whom he faces (0 outward); idle clip; job (0 stands, 1 walks
	-- about within roam metres).
	rival = {
		roam = 40,
		kinds = 2, drugs = { 1, 2, 4, 5, 7 }, grams = { 20, 90 }, cash = { 500, 3000 },
		price = { 10, 80, 10, 30, 60, 9, 30, 200, 30, 50 },      -- set 213: real street prices a gram (drug_orders.luau); set 215: a deuce 200
		-- set 215 (real bulk prices): what a gang pays a gram for the ounces you supply, the ounce rate of drug_orders.luau
		bulk = { 7, 46, 5, 12, 36, 6, 23, 146, 20, 36 },
		-- as CORNER_DRUGS in drug_plug.luau, in that order
		drug_names = { "Weed", "Cocaine", "Acid", "Crystal", "MDMA", "Shrooms", "Percocets", "Purple Drank", "THC Vapes", "Steroids" },
		spots = { { 1.4, 0.9, 2, 1, 0 }, { -1.6, 1.0, 1, 3, 0 }, { 38, 0, 0, 2, 0 }, { 10, -6, 0, 0, 1 }, { -14, 9, 6, 1, 0 },
			{ -12.5, 10.5, 5, 2, 0 }, { -19, 33, 0, 1, 0 }, { -8, -12, 0, 0, 1 }, { 15, 12, 0, 0, 1 }, { -19, -33, 0, 3, 0 },
			{ 5, 20, 0, 0, 1 }, { -20, -3, 0, 0, 1 } },
		gangs = {
			{ name = "Kingfishers", models = { "c6781efa67d2dae7", "9bf5447492aeefe2", "259b29e87849afee" } },
			{ name = "Guardia", models = { "3a978560bd62cde3", "47a40fb31d871395", "ad1e45f84bbcb6c0" } },
			{ name = "PTT", models = { "304ba43af11ffcd4", "cd6d751ba0862bf7", "7bf0a84891a9a1cd", "197266ab6312a9b4" } },
			{ name = "Final Chapter", models = { "f409f72cee49ede6", "760b47539ccb62ef", "82ce64edb982f29b" } },
			{ name = "San 4 San", models = { "9f0f8592f1316c90", "b878414f80df5b42", "ac15c475079db8c2" } },
			{ name = "La Polilla Negra", short = "Polilla Negra", models = { "052c28dd4e645be0", "e3a74c7b8720055e", "7905f33ccfc2e4e3" } },
			{ name = "Kolt & Associates", short = "Kolt & Assoc.", models = { "575ab5e9b00466e4", "28a737e2064ed4dc" } },
			{ name = "M7 Mara", models = { "6ee1534010e24b98", "3a9068264b217056" } },
		},
	},
	-- Set 101, the gangs' standing. Each man of a gang you kill makes it angrier; at `angry` it
	-- sends drive-bys, and it cools by `cool` a game day. A truce: `truce` dollars of your cash
	-- (app, TURF WARS) and that gang leaves you be for `truce_days` game days (no attacks on your
	-- turf, no drive-bys); killing its men ends it. Drive-by (drug-inv.asi 0.28.0): while angry,
	-- `chance` percent a minute (not in a war, not in its turf, `gap` minutes apart), a car with
	-- `men` of them comes from min-max metres off; gone when you are give_up metres away or after
	-- `minutes`. defend: dollars for beating a gang that came for a territory of yours.
	gang = {
		-- Set 179 ("i keep getting attacked all the time maybe tone that down abit"): a gang
		-- war adds war_anger once (it was one point a man, 24 a war), anger tops out at
		-- max_anger and cools faster; a drive-by is looked at once a minute with `chance` in
		-- 100, never in the first `first` minutes of play, then `gap` minutes apart at least.
		-- Set 191: angry 8 (it was 15), cool 3 a day (6), war_anger 12 (5): a shootout for a block
		-- is a beef for days.
		angry = 8, cool = 3, truce = 10000, truce_days = 2, war_anger = 12, max_anger = 25, calm_down = 10,
		drive = { chance = 10, gap = 20, first = 10, men = 4, min = 90, max = 130, give_up = 400, minutes = 6 },
		-- Set 191. tax: percent of a sale on their blocks while you pay them. warn_days: game days
		-- without a sale on their blocks before a warning is forgotten. sell_anger: sales by your
		-- corner crews on their block, without their leave, that make them one point angrier.
		tax = 15, warn_days = 2, sell_anger = 40, short_anger = 4,
		-- FORK CHANGE: offering a sample to one of their men makes them angrier, taken or not: the first of
		-- a game day this much, each one after it that much (whole numbers). Not while they let you be (truce, tax, supplier).
		sample_anger = { 1, 2 },
		-- The hold-up: they take drugs percent of each drug you carry and cash percent of your cash
		-- (max_cash at most) once a gun has been on you for still seconds; run metres from where it
		-- began and they shoot; wait seconds and they have not reached you: it is off.
		rob = { drugs = 50, cash = 30, max_cash = 5000, still = 3, run = 14, wait = 30, men = 2 },
		-- Supplying a gang: it orders one of grams of a drug (rival.drugs) at pay percent of the
		-- street price (rival.price), wanted within days game days; handed to its men (within reach
		-- metres of one, on foot) you sell on its blocks free for pass_days, and it is calmer by calm.
		-- Set 195 ("supplying to gangs should unlock at a certain level"): tier is the level it takes
		-- (drug_orders.luau's "drug_rep": 1 Corner dealer, 2 Ounce dealer, 3 Weight mover, 4 Kingpin;
		-- 1: no lock). The level I picked is mine: where corners unlock too. An order open already
		-- is still taken.
		supply = { grams = { 28, 56, 112 }, pay = 65, days = 2, pass_days = 3, reach = 12, calm = 5, tier = 3,
			tier_names = { "Corner dealer", "Ounce dealer", "Weight mover", "Kingpin" }, tier_at = { 0, 2500, 25000, 150000 } },
		-- Hitting back: an angry gang, every[1]-every[2] minutes of play, does one of: rob a corner
		-- of yours (not one you stand within near metres of), shoot at its crew (no sales there for
		-- corner_off minutes), rob house percent of a trap house's stash (you more than away metres
		-- from it), push onto a block of yours (control.hit off your pull, half as much again). A
		-- hit spends `spend` of its anger.
		hit = { every = { 10, 22 }, spend = 3, corner_off = 20, house = 25, away = 150, near = 80 },
		war_heat = 35,           -- heat for a shootout for a block
		kill_heat = 2,           -- heat for each of their men you put down in a fight
	},
	-- Set 85, a tip on a dealer (needs drug-inv.asi 0.23): the app's "Buy a tip on a dealer"
	-- for `tip` dollars (from BuckMe since set 180). He stands min to max metres off, on your map (icon),
	-- with `kinds` picks of rival.drugs (grams[1]-grams[2] g each) and cash[1]-cash[2] dollars.
	-- Rob him at gunpoint or kill him and loot the body. One in `brave` draws instead. He is
	-- gone after `minutes`. One tip at a time. dealer = false: none.
	-- Set 106 (plugin 0.29.0): he is one of the gang whose zone is nearest, in its clothes, with
	-- `men` (0-2) of it, armed. Lock on to talk to any of them, or put a gun on one of his men,
	-- and they all open fire.
	dealer = {
		tip = 2000, min = 300, max = 800, minutes = 30, range = 110, icon = "blip_drugs_pack",
		kinds = 2, grams = { 40, 120 }, cash = { 1000, 4000 }, men = 2,
		-- Set 197 ("you should be able to rob the dealer like actually have a chance to rob him so he
		-- doesnt just shoot straight up there should be a high chance he surrenders and make it so
		-- that he can have no bodyguards sometimes and so that when you see him he might be dealing
		-- with a customer"; needs drug-inv.asi 0.58.0). Rolled once for each dealer and kept:
		men_odds = { 40, 30, 30 },      -- of 100 dealers: on his own, with one man, with two (never more than `men`)
		give_up = { 85, 75, 65 },       -- of 100 dealers, how many give it up at gunpoint: alone, with one man, with two.
		                                -- Then his men put their guns away too. The rest draw, as all of them did before.
		busy = 65,                      -- of 100 dealers, how many have customers coming and going
		cust_every = { 14, 30 },        -- seconds between two of his customers
		cust_near = { 13, 17 },         -- metres from him the first one turns up (the later ones: deals.from)
		names = { "Rico", "Smoke", "Paco", "Tiny", "Lalo", "Deuce", "Flaco", "Booker" },
		-- Drug Supply 1-2, Drug House 1-2, Drug Keep, Drug Distribution, Dealer
		models = { "9cdafed8c987ad1a", "7db8fe3b891eef3a", "a3d02cb148cf18ed", "d9cb08ecf7fe323d", "c8d89107f709de03",
			"47a1c2f6ab0315fb", "969b69a3803be5d5" },
	},
}

local TAG = "drug_turf: "
local ASK = "drug_dealer: "   -- what the helper plugin listens for
local COMPASS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }

local N = api.call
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
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
local RV = { x = 0, y = 0, z = 0, rows = nil, n = 0, mine = "", rowmap = {},
	dk = { 0x3A, 0x3B, 0x3C, 0x3D, 0x3F, 0xEA },      -- (0xEA: the sixth bit, drug-inv.asi 0.55.0)
	-- set 191: sales to look at (yours, your corner crews'), what you carry, your corners and trap
	-- houses, gangs whose tax is due, corner sales counted for a gang's anger, gangs that have said so
	sold = {}, csold = {}, stash = {}, corners = {}, houses = {}, due = {}, cn = {}, said = {} }
local GS, gs_kill = {}, nil     -- set 101: the gangs' standing (below)
-- Set 177: the territories (T.list), the war being fought (W) and your men (T.homies).
-- Set 191: F is a fight with a block's men that is not (yet) a shootout for the block.
local T = { list = {}, at = nil, here = nil, homies = false, near = false, ring = 0, dirty = {}, back = 0 }
local W, F = nil, nil
local t_save, t_pull = nil, nil
if not pcall(function() RV.po = require("drug_poach").street(api, RV, T, CONFIG) end) then api.log(TAG .. "poach: scripts\\lib\\drug_poach.luau is missing: nobody undercuts you") end      -- set 237
-- How many territories gang g holds.
local function t_held(g)
	local n = 0
	for _, t in T.list do
		n += t.gang == g and 1 or 0
	end
	return n
end
-- Set 191: is the spot in block t (a square)?
local function t_in(t, x, y)
	return math.abs(x - t.x) <= t.s / 2 and math.abs(y - t.y) <= t.s / 2
end
pcall(vise.events.on, "drug_cmd", function(text)
	if text == "p|tip" then
		RV.tip = true
	elseif type(text) == "string" and string.match(text, "^p|g[a-h]$") then
		RV.truce = string.byte(text, 4) - 96    -- set 101: a gang's truce row
	elseif type(text) == "string" and string.match(text, "^p|t[a-z]$") then
		RV.info = string.byte(text, 4) - 96      -- set 177: a territory's row (y the war, z your turf)
	elseif type(text) == "string" and string.match(text, "^p|zt[a-h]$") then
		RV.tax = string.byte(text, 5) - 96       -- set 191: a gang's tax row
	elseif type(text) == "string" and string.match(text, "^p|zs[a-h]$") then
		RV.sup = string.byte(text, 5) - 96       -- set 191: a gang's supply row
	end
end)
-- Set 191: what the other scripts say is kept here; the tick reads it (notes_step).
pcall(vise.events.on, "drug_stash", function(text)          -- drug_dealer.luau: "Weed=12,Cocaine=139,..."
	RV.stash_note = text
end)
pcall(vise.events.on, "drug_mine", function(text)           -- drug_plug.luau: your corners
	RV.mine_note = text
end)
pcall(vise.events.on, "drug_traps_own", function(text)      -- drug_trap.luau: your trap houses
	RV.house_note = text
end)
pcall(vise.events.on, "drug_corner_sold", function(text)    -- drug_plug.luau: a corner crew's sale, "x|y|dollars"
	if #RV.csold < 40 then
		table.insert(RV.csold, text)
	end
end)
-- Set 210 (fronting, drug_plug.luau): a plug you did not pay sends a car of his men, the
-- drive-by's car. "drug_front_hit" "<his name>|<model>,<model>,...": one sets out when it can;
-- "drug_front_off": it is called off. Answered on "drug_front_end": "fought" or "left".
pcall(vise.events.on, "drug_front_hit", function(text)
	local name, models = string.match(tostring(text), "^([^|]*)|(.+)$")
	if name ~= nil then
		RV.front = { name = name, models = string.split(models, ",") }
	end
end)
pcall(vise.events.on, "drug_front_off", function()
	RV.front, RV.front_off = nil, true
end)
pcall(vise.events.on, "drug_robbed", function(text)         -- drug_dealer.luau: what a robbed trap house lost
	RV.robbed = text
end)
do local ok, m = pcall(require, "drug_reach") RV.RW = (ok and type(m) == "table" and m.CONFIG.on == true) and m.words or nil end      -- set 237: reach, the words at a closed door
pcall(vise.events.on, "drug_rep", function(text)            -- set 195: drug_orders.luau: your level, "1" to "4"
	RV.rep_note = text
end)
do
	local ok, t = pcall(api.load, "turf_tier")
	RV.tier = ok and tonumber(t) or nil         -- nil: not heard yet (nothing is locked on a guess)
end
-- Set 195: may you supply a gang yet? And the words for when you may not.
local function sup_open()
	local need = CONFIG.gang.supply.tier or 1
	return need <= 1 or RV.tier == nil or RV.tier >= need
end
local function sup_level()
	local S = CONFIG.gang.supply
	return S.tier_names[S.tier] or "a bigger name", S.tier_at[S.tier] or 0, S.tier_names[RV.tier or 1] or "small-time"
end

local function say(text)
	api.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

local function down(key)
	local ok, value = pcall(api.key, key)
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
	if not ok or type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local best = nil
	for _, all in { false, true } do
		local ok2, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, 0x7c407083, all)
		if ok2 and type(n) == "number" and n >= 0 and (best == nil or n > best) then
			best = n
		end
	end
	return best
end

-- ---- What a gang's dealer holds, and markers -------------------------------------------
-- A fresh crew holds it, with new drugs and cash (C: CONFIG.rival, or CONFIG.dealer for a dealer).
local function rv_fill(r, C)
	local D = CONFIG.rival.drugs
	for i = 1, #CONFIG.rival.drug_names do
		r.stock[i] = 0
	end
	for _ = 1, C.kinds do
		local i = D[math.random(#D)]
		r.stock[i] += math.random(C.grams[1], C.grams[2])
	end
	r.cash = math.random(C.cash[1] // 10, C.cash[2] // 10) * 10
	local M = CONFIG.rival.men      -- (set 182c: gone since set 177's turf map, which broke dealer tips)
	r.s, r.wait, r.hit, r.left = 0, nil, false, M and math.random(M[1], M[2]) or 0
end

local function rv_gang(r)
	local G = CONFIG.rival.gangs
	return G[r.gang] or G[1]
end
local function rv_mark(r, on)
	if not r.icon then      -- set 92: a rival corner has no marker; drug_ui draws its turf ring
		r.blip = on and 1 or nil
	elseif r.blip and not on then
		local b = buffer.create(4)
		buffer.writei32(b, 0, r.blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then      -- set 109: the plugin takes it off (drug-inv.asi 0.32)
			api.log(ASK .. "UNBL " .. r.blip)
		end
		r.blip = nil
	elseif on and r.blip == nil and DM_ok and not DMAP.ready(tick) then
		return      -- set 196: the markers' styles are not known yet
	elseif on and r.blip == nil then
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
			DM_ok and DMAP.style("rival", "blip_style_objective") or vise.joaat("blip_style_objective"), r.x, r.y, r.z + 1)
		r.blip = false      -- asked; looked at again in ten seconds
		if ok and type(id) == "number" and id ~= 0 then
			r.blip = id
			if not (DM_ok and DMAP.own("rival")) then      -- (set 196c: the style has its own picture)
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat(r.icon or CONFIG.rival.icon), true)
			end
			pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat("blip_modifier_short_range"))     -- set 176y: not on the radar from afar
		end
		api.log(TAG .. (r.icon and "dealer" or "rival corner") .. ": map marker " .. tostring(ok and id))
	end
end

-- One marker a second; every ten seconds: one the game dropped (it does when you die) is made again.
local function rv_marks(list)
	local made = false
	for _, r in list do
		if RV.n % 10 == 5 and r.blip ~= nil then
			local ok, there = true, not r.icon
			if r.blip and r.icon then
				ok, there = blip_there(r.blip)
			end
			if ok and there ~= true then
				r.blip = nil
			elseif not r.icon then      -- set 92: a rival corner (id: its place); drug_ui rings it
				pcall(vise.events.emit, "drug_map", table.concat({ "c", math.floor(r.x) * 100000 + math.floor(r.y), r.x, r.y, r.z, 2 }, "|"))
			end
		elseif r.blip == nil and not made then
			made = true
			rv_mark(r, true)
		end
	end
end


-- A walkable spot on the street lo to hi metres off, clear of the corners, theirs and yours:
-- x, y, z (the ground) and how far, or nothing when this try found none.
-- set 105: apart (metres from other corners and zones) may be given: a tip's dealer only keeps 120 m.
local function rv_spot(lo, hi, apart)
	local a, far = math.random() * 2 * math.pi, lo + math.random() * (hi - lo)
	local ok, x, y, z = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3",
		RV.x + math.sin(a) * far, RV.y + math.cos(a) * far, RV.z, 100.0, 3)
	local why = RV.why      -- (a dealer tip counts why spots fail: nav, inside, off, mine)
	if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or x ~= x or (x == 0 and y == 0) then
		if why then why[1] += 1 end
		return nil
	end
	local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	local d = math.sqrt((x - RV.x) ^ 2 + (y - RV.y) ^ 2)
	if (type(inside) == "number" and inside ~= 0) or d < lo * 0.7 or d > hi * 1.3 then
		if why then why[(type(inside) == "number" and inside ~= 0) and 2 or 3] += 1 end
		return nil
	end
	apart = (apart or 300) ^ 2
	for part in string.gmatch(RV.mine, "[^;]+") do
		local mx, my = string.match(part, "^(-?[%d.]+),(-?[%d.]+),")
		if mx ~= nil and (tonumber(mx) - x) ^ 2 + (tonumber(my) - y) ^ 2 < apart then
			if why then why[4] += 1 end
			return nil
		end
	end
	return x, y, z, d
end


-- One share in `share` of what r holds is yours (the drugs go where a closed corner's go, the
-- cash into your wallet as room allows): what it was, in words.
local function rv_give(r, share)
	local what = {}
	for i, g in r.stock do
		local n = math.ceil(g / share)
		if n > 0 then
			r.stock[i] -= n
			pcall(vise.events.emit, "drug_heat", "back|" .. n .. "|" .. CONFIG.rival.drug_names[i])
			table.insert(what, n .. " g " .. CONFIG.rival.drug_names[i])
		end
	end
	local cash = math.ceil(r.cash / share)
	if cash > 0 then
		r.cash -= cash
		pcall(vise.events.emit, "drug_aside", tostring(cash))      -- drug_dropoff.luau pays it in
		table.insert(what, "$" .. cash)
	end
	return what
end

local function tf_text(g, words)
	-- Set 176l ("the text that says youve been killing my people seems to show in hints and text it
	-- only needs to be text"): a gang's words are its text only, no hint line (was say(words)).
	pcall(vise.events.emit, "drug_state", "W|" .. rv_gang(g).name .. "|" .. words)
	api.log(TAG .. "gang text: " .. words)
end

-- ---- Set 101 (phase 4c): the gangs' standing, drive-bys, stash pay and bosses -------------
-- GS[g]: a anger, t truce days left, d (unused since set 177), h 1 = met (you were in its turf).
-- Set 191: w warnings given (1 a word, 2 held up or a last word, 3 they shoot), wq game days
-- since the last one, p 1 = you pay its tax, sp game days left of your pass as its supplier, owe
-- tax dollars due, o its order to you { i drug, n grams, pay, days left }. Storage "gangs" (nine
-- numbers a gang; an older save has four) and "gorders".
local function gs_save()
	local p, o = table.create(#GS), {}
	for g, s in GS do
		p[g] = table.concat({ s.a, s.t, s.d, s.h, s.w, s.wq, s.p, s.sp, s.owe }, ",")
		if s.o then
			table.insert(o, table.concat({ g, s.o.i, s.o.n, s.o.pay, s.o.days }, ","))
		end
	end
	pcall(api.save, "gangs", table.concat(p, ";"))
	pcall(api.save, "gorders", table.concat(o, ";"))
end
do
	local ok, text = pcall(api.load, "gangs")
	local i = 0
	for part in string.gmatch(ok and type(text) == "string" and text or "", "[^;]+") do
		local f = {}
		for n in string.gmatch(part, "%d+") do
			table.insert(f, tonumber(n))
		end
		if #f >= 4 and i < #CONFIG.rival.gangs then
			i += 1
			GS[i] = { a = math.min(f[1], CONFIG.gang.max_anger), t = f[2], d = 0, h = f[4], w = math.min(f[5] or 0, 3), wq = f[6] or 0,
				p = f[7] == 1 and 1 or 0, sp = f[8] or 0, owe = f[9] or 0 }      -- set 179: anger capped
		end
	end
	for g = i + 1, #CONFIG.rival.gangs do
		GS[g] = { a = 0, t = 0, d = 0, h = 0, w = 0, wq = 0, p = 0, sp = 0, owe = 0 }
	end
	local ok2, orders = pcall(api.load, "gorders")
	for g, d, n, pay, days in string.gmatch(ok2 and type(orders) == "string" and orders or "", "(%d+),(%d+),(%d+),(%d+),(%d+)") do
		local s = GS[tonumber(g)]
		if s and CONFIG.rival.drug_names[tonumber(d)] then
			s.o = { i = tonumber(d), n = tonumber(n), pay = tonumber(pay), days = tonumber(days) }
		end
	end
end
local function gname(g)
	return (CONFIG.rival.gangs[g] or CONFIG.rival.gangs[1]).name
end
-- Set 112: the app's rows take the short name (the phone has room for 28 letters a row; no
-- ":" in a row's name).
local function sname(t)
	return t.short or t.name
end
-- Dead men of the plugin's places (two numbers in bits, as rv_visit reads them).
local function dead_now()
	local n = 0
	for b = 1, #RV.dk do
		n += down(RV.dk[b]) and 2 ^ (b - 1) or 0
	end
	return n
end
-- n of gang g's men killed: angrier; a truce with it is over.
function gs_kill(g, n)
	local s = GS[g]
	if s == nil or n <= 0 then
		return
	end
	s.a = math.min(s.a + n, CONFIG.gang.max_anger)
	if s.t > 0 then
		s.t = 0
		tf_text({ gang = g }, "You broke the truce. Nobody pays us to look away twice.")
	end
	gs_save()
end
-- A new game day: truces run down, anger cools. Set 191: no flat pay for turf; your pull on the
-- blocks fades or holds, warnings are forgotten, a supplier's pass and an order run down, and the
-- day's tax is due.
local function gs_day()
	local ok, y = pcall(N, "CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
	if not ok or type(y) ~= "number" or y == RV.day then
		return
	end
	local first = RV.day == nil
	RV.day = y
	if first then
		return
	end
	local C, G = CONFIG.turf.control, CONFIG.gang
	local took = 0
	for _, t in T.list do
		local mine = 0      -- corners of yours on the block
		for _, c in RV.corners do
			mine += t_in(t, c.x, c.y) and 1 or 0
		end
		if t.gang == 0 then
			took += t.today or 0
			t.c = math.min(100, t.c + mine * C.hold)
		elseif mine == 0 and t.c > 0 and not (W and W.t == t) then
			t.c = math.max(0, t.c - C.fade)
		end
		t.today = 0
	end
	t_save()
	if took > 0 then
		say(string.format("Your corner crews made $%d more on your turf today.", took))
	end
	for g, s in GS do
		s.a = math.max(0, s.a - G.cool)
		if s.t > 0 then
			s.t -= 1
			if s.t == 0 then
				say("The truce with the " .. gname(g) .. " is over.")
			end
		end
		s.wq += 1
		if s.w > 0 and s.wq >= G.warn_days then
			s.w, s.wq = s.w - 1, 0
		end
		if s.sp > 0 then
			s.sp -= 1
			if s.sp == 0 then
				say("The " .. gname(g) .. " have had nothing from you for a while: your pass on their blocks is over.")
			end
		end
		if s.o then
			s.o.days -= 1
			if s.o.days <= 0 then
				s.o = nil
				s.a = math.min(G.max_anger, s.a + G.short_anger)
				tf_text({ gang = g }, "We waited on that package. Don't offer what you can't bring.")
			end
		end
		if s.owe > 0 then
			table.insert(RV.due, g)
		end
	end
	gs_save()
end
-- The app's row "Truce with ...": paid from BuckMe (set 180, "everything should be paid
-- through buckme on the trap app": drug_plug.luau "p|gpay|<price>", answered on
-- "drug_truce_paid"), then the truce. Set 191: a gang's tax for the day is paid the same way
-- (RV.due); BuckMe short of it and the deal is off.
local function gs_paid(g)
	local G = CONFIG.gang
	GS[g].t, GS[g].a = G.truce_days, 0
	gs_save()
	tf_text({ gang = g }, "Money's good. We leave you and yours alone for " .. G.truce_days .. " days. Touch one of us and it's off.")
end
local function tax_paid(g, tax, paid)
	local G, s = CONFIG.gang, GS[g]
	s.owe = math.max(0, s.owe - tax)
	if paid then
		say(string.format("The %s got their $%d for the day.", gname(g), tax))
	else
		s.p, s.owe = 0, 0
		s.a = math.min(G.max_anger, s.a + G.short_anger)
		tf_text({ gang = g }, "You're short. The deal's off. Stay off our blocks.")
	end
	gs_save()
end
local function gs_pay(ped)
	local G, p = CONFIG.gang, RV.gpay
	local done = RV.paid
	RV.paid = nil
	if done ~= nil then         -- BuckMe has answered
		if done.p.tax then
			tax_paid(done.p.g, done.p.tax, done.ok)
		elseif done.ok then
			gs_paid(done.p.g)
		end
	end
	if RV.truce and p == nil then
		local g = RV.truce
		local s = GS[g]
		if s == nil then
			RV.truce = nil
			return
		elseif s.t > 0 then
			say("You have a truce with the " .. gname(g) .. ": " .. s.t .. " more day" .. (s.t == 1 and "" or "s") .. ".")
		else
			RV.gpay = { g = g, wait = 60 }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. G.truce)
		end
	elseif p ~= nil then
		p.wait -= 1
		if p.wait <= 0 then
			RV.gpay = nil
			if p.tax then
				tax_paid(p.g, p.tax, false)
			else
				say("The payment did not go through: no truce.")
			end
		end
	elseif #RV.due > 0 and RV.pay == nil then
		local g = table.remove(RV.due, 1)
		local s = GS[g]
		if s and s.owe > 0 then
			RV.gpay = { g = g, wait = 60, tax = s.owe }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. s.owe)
		end
	end
	RV.truce = nil
end
pcall(vise.events.on, "drug_truce_paid", function(text)
	local p = RV.gpay
	RV.gpay = nil
	if p ~= nil then
		RV.paid = { p = p, ok = text == "1" }
	end
end)
-- A drive-by: an angry gang's car comes for you (RV.drive while it is on).
local function gs_drive()
	local D, v = CONFIG.gang.drive, RV.drive
	if v ~= nil then
		local d = dead_now()
		if d > v.dead then
			if not v.front then
				gs_kill(v.g, d - v.dead)
			end
			v.dead = d
		end
		local far = (v.x - RV.x) ^ 2 + (v.y - RV.y) ^ 2 > D.give_up ^ 2
		if v.front and RV.front_off then        -- set 210: paid, or they got you: the car is called off
			v.told = true
		elseif v.made and tick > v.made + 5 * TPS and down(0xD5) then
			if v.front then
				v.told = true
				say("You fought off " .. v.name .. "'s shooters. He'll send more until he has his money.")
				pcall(vise.events.emit, "drug_front_end", "fought")
			else
				say("You fought off the " .. gname(v.g) .. ". They'll think twice.")
				GS[v.g].a = math.max(0, GS[v.g].a - CONFIG.gang.calm_down)
				gs_save()
			end
		elseif not far and tick < v.t0 + D.minutes * 60 * TPS then
			if v.made == nil and tick >= v.t0 + 15 * TPS then
				v.made = tick
				api.log(ASK .. "CUST Z")
				api.log(string.format("%sCUST A %.2f %.2f %.2f %d", ASK, v.x, v.y, v.z, v.h))
				local models = v.front and v.models or CONFIG.rival.gangs[v.g].models
				for k = 1, D.men do
					local a = math.rad(v.h + 90)
					api.log(string.format("%sCUST Y %d %.2f %.2f %.2f %d %s 0 4", ASK, 12 + k, v.x + math.cos(a) * (2 + k),
						v.y + math.sin(a) * (2 + k), v.z + 1, v.h, models[k % #models + 1]))
				end
				api.log(ASK .. "CUST B")
			end
			return
		end
		if v.front then       -- (a plug's car does not put the gangs' next one off)
			RV.drive, RV.front_off = nil, nil
			if not v.told then
				pcall(vise.events.emit, "drug_front_end", "left")
			end
		else
			RV.drive, RV.dnext = nil, tick + D.gap * 60 * TPS
		end
		api.log(ASK .. "CUST A 0")
		if v.made then
			api.log(ASK .. "CUST Z")
		end
		return
	end
	RV.front_off = nil
	if RV.front ~= nil then      -- set 210: a plug's men set out, where a gang's car could
		if T.at or W or (T.here and T.here.gang ~= 0) or RV.n % 5 ~= 0 or (DM_ok and DMAP.mission()) then
			return
		end
		local x, y, z = rv_spot(D.min, D.max)
		if x ~= nil then
			RV.drive = { front = true, name = RV.front.name, models = RV.front.models, g = 0, x = x, y = y, z = z,
				h = math.floor(math.deg(math.atan2(-(RV.x - x), RV.y - y))) % 360, t0 = tick, dead = 0 }
			RV.front = nil
			api.log(TAG .. "front: " .. RV.drive.name .. "'s car sets out for you")
		end
		return
	end
	if RV.dnext == nil then      -- set 179: none in the first minutes of play
		RV.dnext = tick + D.first * 60 * TPS
	end
	if T.at or W or (T.here and T.here.gang ~= 0) or tick < RV.dnext or RV.n % 60 ~= 30 then
		return
	end
	local who = nil
	for g, s in GS do
		if s.a >= CONFIG.gang.angry and s.t == 0 and t_held(g) > 0 and (who == nil or s.a > GS[who].a) then
			who = g
		end
	end
	if who == nil or math.random(100) > D.chance then
		return
	end
	local x, y, z = rv_spot(D.min, D.max)
	if x == nil then
		return
	end
	RV.drive = { g = who, x = x, y = y, z = z, h = math.floor(math.deg(math.atan2(-(RV.x - x), RV.y - y))) % 360, t0 = tick, dead = 0 }
	tf_text({ gang = who }, "You've been killing our people. We know where you are. Look behind you.")
end

-- ---- Set 177: the turf map --------------------------------------------------------------------
-- T.list[i]: { name, x, y, z, r, gang (0: yours), hx, hy, hz (where its men hang out, found on
-- the ground the first time you come near), d (metres from you) }. Saved: "terr" (whose each
-- is, in order), "terr_spot" (i:x,y,z;...).
function t_save()
	local own, pull, spot = table.create(#T.list), table.create(#T.list), {}
	for i, t in T.list do
		own[i] = tostring(t.gang)
		pull[i] = string.format("%.1f", t.c)
		if t.hx then
			table.insert(spot, string.format("%d:%.2f,%.2f,%.2f", i, t.hx, t.hy, t.hz))
		elseif t.void then
			table.insert(spot, i .. ":void")
		end
	end
	pcall(api.save, "terr", table.concat(own, ","))
	pcall(api.save, "terr_c", table.concat(pull, ","))      -- set 191: your pull on each
	pcall(api.save, "terr_spot", table.concat(spot, ";"))
end
do
	local C = CONFIG.turf
	for i, p in C.places do
		-- set 191: s its side, r half of it, home the gang whose block it is at the start, c your pull,
		-- e metres you are outside it, today what it paid your crews today
		T.list[i] = { name = p[1], x = p[2], y = p[3], z = p[4], s = p[5], r = p[5] / 2, gang = p[6], home = p[6], c = 0, d = 1e9,
			e = 1e9, i = i, today = 0, crew = p[7] }
	end
	local sig = #C.places .. "|" .. C.places[1][1] .. "|" .. C.places[#C.places][1]
	local okv, ver = pcall(api.load, "terr_v")
	local fresh = not (okv and ver == sig)
	if fresh and okv and table.find(C.older or {}, ver) then      -- FORK ADDITION: blocks were added at the end: the saved map stays
		fresh = false
		pcall(api.save, "terr_v", sig)
		api.log(TAG .. "the turf map grew (" .. tostring(ver) .. " -> " .. sig .. "): your saved blocks are kept")
	end
	if fresh then       -- set 177b: a new turf map: whose each is starts over
		pcall(api.save, "terr", "")
		pcall(api.save, "terr_spot", "")
		pcall(api.save, "terr_c", "")
		pcall(api.save, "terr_v", sig)
	end
	local ok, own = pcall(api.load, "terr")
	local i = 0
	for g in string.gmatch(ok and type(own) == "string" and own or "", "%d+") do
		i += 1
		if T.list[i] and (CONFIG.rival.gangs[tonumber(g)] or tonumber(g) == 0) then
			T.list[i].gang = tonumber(g)
		end
	end
	local ok3, pull = pcall(api.load, "terr_c")      -- set 191
	local j = 0
	for c in string.gmatch(ok3 and type(pull) == "string" and pull or "", "[%d.]+") do
		j += 1
		if T.list[j] then
			T.list[j].c = math.clamp(tonumber(c) or 0, 0, 100)
		end
	end
	for _, t in T.list do
		if t.gang == 0 and t.c <= C.control.lose then
			t.c = 100
		end
	end
	local ok2, spots = pcall(api.load, "terr_spot")
	for k, x, y, z in string.gmatch(ok2 and type(spots) == "string" and spots or "", "(%d+):(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)") do
		local t = T.list[tonumber(k)]
		if t then
			t.hx, t.hy, t.hz = tonumber(x), tonumber(y), tonumber(z)
		end
	end
	for k in string.gmatch(ok2 and type(spots) == "string" and spots or "", "(%d+):void") do
		local t = T.list[tonumber(k)]
		if t then
			t.void = true
		end
	end
	if fresh or not ok or type(own) ~= "string" or own == "" then
		-- the first load of set 177: the old zones and taken corners are gone (sets 84-101)
		pcall(api.save, "rivals", "")
		pcall(api.save, "turf", "")
		t_save()
		api.log(TAG .. "set 191: the turf map is new: " .. #T.list .. " square blocks (an older map, and whose each was, is cleared)")
	end
end

local function t_mine()
	local n, names = 0, {}
	for _, t in T.list do
		if t.gang == 0 then
			n += 1
			table.insert(names, t.name)
		end
	end
	return n, names
end
local function far_words(t)
	return string.format("%d m %s", math.floor(t.d / 10 + 0.5) * 10, compass(t.x - RV.x, t.y - RV.y))
end
-- Set 191: the block a spot is in (nil: none).
local function t_at(x, y)
	for _, t in T.list do
		if not t.void and t_in(t, x, y) then
			return t
		end
	end
	return nil
end
-- You sell on gang g's blocks with its leave: a truce, its tax, or you supply it.
local function g_leave(g)
	local s = GS[g]
	return s ~= nil and (s.t > 0 or s.p == 1 or s.sp > 0)
end
-- Set 191: your pull on block t goes up or down by n. At 100 a gang's block is yours (its men walk
-- off); a block of yours at control.lose is its first gang's again. A shootout for it decides alone.
function t_pull(t, n)
	local C = CONFIG.turf
	local was = t.c
	t.c = math.clamp(t.c + n, 0, 100)
	T.csave = true
	if W and W.t == t then
		t.c = math.min(t.c, 99)
	elseif t.gang ~= 0 and t.c >= 100 then
		local g = t.gang
		t.gang, t.c, t.men = 0, 100, nil
		T.dirty[t.i] = true
		if T.at == t then
			api.log(ASK .. "CUST Z")
			T.at = nil
		end
		if F and F.t == t then
			F = nil
		end
		t_save()
		say(string.format("%s is yours. The %s gave the block up and your people run it now. Money comes easier here. They will want it back.",
			t.name, gname(g), C.hood, C.sell))
		api.log(TAG .. "block taken over time: " .. t.name)
	elseif t.gang == 0 and t.c <= C.control.lose and CONFIG.rival.gangs[t.home] then
		t.gang, t.c, t.men = t.home, C.control.back, nil
		T.dirty[t.i] = true
		t_save()
		say(string.format("The %s are back on %s: the block is theirs again.", gname(t.home), t.name))
		api.log(TAG .. "block lost: " .. t.name)
	elseif t.gang ~= 0 and was < 50 and t.c >= 50 then
		say(string.format("%s: half the block buys from your people now. The %s have noticed.", t.name, gname(t.gang)))
	end
end
-- The square on the map: 1 yours, 2 a gang's, 3 fought over (drug_ui.luau: "q|id|x|y|z|kind|side").
-- FORK ADDITION: the squares can be switched off ("drug_turf_show" "0"/"1", from the Gang spots page of VISE's
-- menu). Only the drawing goes: turf works as before, and a block being fought over is still shown.
local SQUARES = true
pcall(vise.events.on, "drug_turf_show", function(text)
	local show = text ~= "0"
	if show ~= SQUARES then
		SQUARES = show
		api.log(TAG .. "turf squares on the map: " .. (show and "shown" or "hidden"))
	end
end)
local function t_ring(t)
	local kind = (W and W.t == t) and 3 or t.gang == 0 and 1 or 2
	if not SQUARES and kind ~= 3 then      -- (drug_ui.luau drops a square it has not heard of for a while)
		return
	end
	pcall(vise.events.emit, "drug_map", table.concat({ "q", CONFIG.turf.ring_id + t.i, t.x, t.y, t.z, kind, t.s }, "|"))
end
local function t_rings()
	for i in T.dirty do
		if not T.list[i].void then
			t_ring(T.list[i])
		end
	end
	T.dirty = {}
	for _ = 1, CONFIG.turf.rings do     -- every ring is told again every ~15 s (drug_ui drops one not heard of for ~35 s)
		T.ring = T.ring % #T.list + 1
		if not T.list[T.ring].void then
			t_ring(T.list[T.ring])
		end
	end
end

-- Set 228 ("the gang members seem to stand in the middle of the road and they block the
-- traffic"): walkable ground is also the roadway. A point is off the road when the game says so
-- of it and, with r, of the four points r metres round it (a ring of men stands that wide).
local function off_road(x, y, z, r)
	for k = 0, (r and r > 0) and 4 or 0 do
		local a, d = k * math.pi / 2, k == 0 and 0 or r
		local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x + math.sin(a) * d, y + math.cos(a) * d, z)
		if ok and road == true then
			return false
		end
	end
	return true
end

-- Where its men hang out: walkable ground near its middle, out of doors, off the road (set 228:
-- the first six tries are the old ones, twelve more follow; one on a road is only taken when
-- all eighteen are). again: a spot found earlier is looked at once more, from near by (roads
-- are only known near you), and moved when it is on a road and a better one is found.
local function t_spot(t, again)
	local wide = CONFIG.turf.ring + 0.6
	if again and (t.hx == nil or off_road(t.hx, t.hy, t.hz, wide)) then
		return true
	end
	local fall = nil
	for k = 0, 17 do
		local a = math.rad(k * 60 + t.i * 17 + (k >= 12 and 30 or 0))
		local f = k == 0 and 0 or t.r * (k < 6 and 0.35 or k < 12 and 0.2 or 0.5)
		local ok, x, y, z = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3",
			t.x + math.sin(a) * f, t.y + math.cos(a) * f, t.e < 80 and RV.z or t.z, 60.0, 3)     -- set 191: your height while you are there
		if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and x == x and not (x == 0 and y == 0)
			and (x - t.x) ^ 2 + (y - t.y) ^ 2 < (t.r * 0.7) ^ 2 then
			local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
			if not (type(inside) == "number" and inside ~= 0) then
				if off_road(x, y, z, wide) then
					if again then
						api.log(TAG .. string.format("territory %s: its spot %.1f %.1f is on a road: moved", t.name, t.hx, t.hy))
						t.spots, t.men, t.gk = nil, nil, nil
					end
					t.hx, t.hy, t.hz = x, y, z
					t_save()
					api.log(TAG .. string.format("territory %s: its men hang out at %.1f %.1f %.1f", t.name, x, y, z))
					return true
				end
				fall = fall or { x, y, z }
			end
		end
	end
	if again then
		api.log(TAG .. string.format("territory %s: its spot %.1f %.1f is on a road, and no other was found: left", t.name, t.hx, t.hy))
		return true
	elseif fall then
		t.hx, t.hy, t.hz = fall[1], fall[2], fall[3]
		t_save()
		api.log(TAG .. string.format("territory %s: its men hang out at %.1f %.1f %.1f (on a road: nothing else was found)", t.name, fall[1], fall[2], fall[3]))
		return true
	end
	t.tries = (t.tries or 0) + (t.e < 60 and 1 or 0)
	if t.tries >= 4 then        -- set 177b: you are there and there is no ground to stand on: off the map
		t.void = true
		t_save()
		api.log(TAG .. "territory " .. t.name .. ": no walkable ground near its middle: dropped from the map")
	end
	return false
end

-- Set 189z22: VISE lets one script write 16 log lines a tick and drops the rest without a word
-- (counted in the game: 40 written, 16 arrived). A territory's 20 men are 20 lines for the plugin,
-- so they are queued here and sent a few a tick (step, at the end of this file). A line is only
-- sent while it still holds: the gang's men while that territory is the one you are at and there
-- is no war or drive-by, your men while that territory is the one they hang out in.
local QUEUE = { n = 0, i = 0 }
local function later(kind, t, line)
	QUEUE.n += 1
	QUEUE[QUEUE.n] = { kind, t, line }
end
-- Set 220 (performance): one line every third tick (it was five a tick). The plugin makes a man
-- the moment his line arrives, and five people made in a frame, eight frames running, showed as a
-- run of long frames each time a crew of 40 was put on its block (seen in the game's frame times:
-- about 13 frames over 50 ms in such a 10 seconds, 4.5 otherwise). A crew of 40 is there in 4
-- seconds now, not a quarter of one. A line that no longer holds is passed over at once.
local function queue_step()
	if QUEUE.i >= QUEUE.n then
		if QUEUE.n > 0 then
			QUEUE = { n = 0, i = 0 }
		end
		return
	end
	if tick % 3 ~= 0 then
		return
	end
	while QUEUE.i < QUEUE.n do
		QUEUE.i += 1
		local q = QUEUE[QUEUE.i]
		if (q[1] == "g" and T.at == q[2] and W == nil and RV.drive == nil) or (q[1] == "h" and T.homies == q[2]) then
			api.log(q[3])
			return
		end
	end
end

-- A gang's crew (places 1-crew) or your men (places 25-), standing about their spot.
local function t_crew(t, yours)
	local C, R = CONFIG.turf, CONFIG.rival
	local models = yours and C.homie_models or rv_gang(t).models
	local seed = math.floor(math.abs(t.hx) * 7 + math.abs(t.hy) * 13)
	local a = math.rad(seed % 360)
	local n = yours and C.homies or C.crew_old
	t.men = t.men or {}
	for k = 1, math.min(n, #R.spots) do
		if t.men[k] == nil then
			local p = R.spots[k]
			for _, f in { 1, 0.7, 0.4 } do
				local x, y = t.hx + (math.cos(a) * p[1] - math.sin(a) * p[2]) * f, t.hy + (math.sin(a) * p[1] + math.cos(a) * p[2]) * f
				local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, t.hz, 6.0, 3)
				if t.men[k] == nil and ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx
					and gx ~= 0 and (gx - x) ^ 2 + (gy - y) ^ 2 < 16 and math.abs(gz - t.hz) < 4 and off_road(gx, gy, gz) then      -- set 228
					t.men[k] = { gx, gy, gz + 1 }
				end
			end
			t.men[k] = t.men[k] or { t.hx + p[1] * 0.3, t.hy + p[2] * 0.3, t.hz + 1 }
		end
	end
	for k = 1, math.min(n, #R.spots) do
		local m, p = t.men[k], R.spots[k]
		local to = t.men[p[3]]
		local dx, dy = to and to[1] - m[1] or m[1] - t.hx, to and to[2] - m[2] or m[2] - t.hy
		later(yours and "h" or "g", t, string.format("%sCUST %s %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f %d", ASK, yours and "K" or "Y",
			yours and 24 + k or k, m[1], m[2], m[3], math.floor(math.deg(math.atan2(-dx, dy))) % 360,
			models[(seed + k) % #models + 1], p[4], p[5], t.hx, t.hy, t.hz + 1, R.roam))
	end
end
-- Set 192: a gang's men all over its block, in groups that hang out, talk and walk.
-- Key 0xEC: drug-inv.asi 0.55.0 or later: 44 places for them (man k stands in place(k): 21-24
-- are a plug's guards), job 6 (he walks beside another), acts 4-6 (1-3 in talk: a gesture every
-- few seconds), "CUST Z 1" (the living walk off, the dead stay).
local VK_BIG = 0xEC
local function place(k)
	return k <= 20 and k or k + 4
end
local function places()
	return down(VK_BIG) and 44 or 24
end
local function ground(x, y, z, r)
	local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, r, 3)
	if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and not (gx == 0 and gy == 0) then
		return gx, gy, gz
	end
	return nil
end
-- The groups of a crew of n men: { kind, men } each.
local function t_groups(n)
	local list, left = {}, n
	for _, g in CONFIG.turf.layout do
		if left > 0 then
			local m = math.min(g[2], left)
			table.insert(list, { m == 1 and g[1] == "pair" and "walk" or g[1], m })
			left -= m
		end
	end
	while left > 0 do              -- (a layout too short for the crew: the rest walk about)
		table.insert(list, { "walk", 1 })
		left -= 1
	end
	return list
end
local TALK, STAND = { 4, 6, 4, 5 }, { 1, 3, 1, 2 }      -- a ring's clips: in talk (0.55.0), and as before
local function t_gang_crew(t)
	local C = CONFIG.turf
	local big = down(VK_BIG)
	local n = big and C.crew or C.crew_old
	n = t.crew and math.min(n, t.crew) or n      -- FORK ADDITION: a block with its own, smaller crew
	local groups = t_groups(n)
	local models = rv_gang(t).models
	local seed = math.floor(math.abs(t.hx) * 7 + math.abs(t.hy) * 13)
	if t.spots == nil or t.spots_for ~= #groups then        -- where each group is: the middle, then round it (out of doors)
		t.spots, t.spots_for, t.men, t.gk = { { t.hx, t.hy, t.hz } }, #groups, nil, nil
		for g = 2, #groups do     -- a sunflower spiral: evenly over the whole block
			local base = math.rad(seed % 360) + g * 2.39996
			local far = math.sqrt((g - 0.5) / #groups)
			local found = false       -- (set 189z22: a spot not found leaves no gap in the list)
			for _, turn in { 0, 0.45, -0.45 } do      -- set 228: off the road, so two more directions to try
				for _, f in { 1, 0.8, 1.1, 0.6, 0.9, 0.7 } do
					if not found then
						local x, y, z = ground(t.x + math.sin(base + turn) * t.r * C.spread * far * f, t.y + math.cos(base + turn) * t.r * C.spread * far * f, t.hz, 20.0)
						local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x or 0, y or 0, z or 0)
						if x and not (type(inside) == "number" and inside ~= 0) and (x - t.x) ^ 2 + (y - t.y) ^ 2 < t.r ^ 2
							and (x - t.hx) ^ 2 + (y - t.hy) ^ 2 > 12 ^ 2 and off_road(x, y, z, C.ring + 0.6) then
							found = true
							table.insert(t.spots, { x, y, z })
						end
					end
				end
			end
		end
		api.log(TAG .. "territory " .. t.name .. ": its " .. n .. " men are in " .. #groups .. " groups over " .. #t.spots .. " spots")
	end
	-- each man: where he stands, whom he faces, his clip, his job
	if t.gk == nil or t.gk_for ~= (big and 1 or 0) then     -- set 220: the ground points found so far, for this crew size
		t.gk, t.gk_for = {}, big and 1 or 0
	end
	local men, k = {}, 0
	for g, grp in groups do
		local a = t.spots[(g - 1) % #t.spots + 1]
		local kind, m = grp[1], grp[2]
		local turn = (seed + g * 77) % 360
		local first = k + 1
		for j = 1, m do
			k += 1
			local ang = math.rad(turn + (j - 1) * 360 / m)
			local ox, oy, face, act, job, r = 0, 0, turn, 0, 0, 15
			if kind == "hang" then              -- in a ring, each facing its middle
				ox, oy = math.sin(ang) * C.ring, math.cos(ang) * C.ring
				face = (math.deg(ang) + 180) % 360
				act = (big and TALK or STAND)[(j - 1) % 4 + 1]
			elseif kind == "pair" then          -- two side by side: the first walks about, the second beside him
				ox = (j - 1) * 1.1
				job, r = (j == 1 or not big) and 1 or 6, (j == 1 or not big) and C.walk or place(first)
			elseif kind == "walk" then
				job, r = 1, C.walk
			else                                -- a post: on his phone, or watching with his arms crossed
				act = g % 2 == 0 and 2 or 1
			end
			-- (set 220: a man's point on the ground is looked up once and kept; before, all 40 were
			-- asked of the game again in one tick at every 15-second refresh. One not found yet is
			-- asked again next time, as before.)
			local gk = t.gk[k]
			local x, y, z
			if gk then
				x, y, z = gk[1], gk[2], gk[3]
			else
				x, y, z = ground(a[1] + ox, a[2] + oy, a[3], 4.0)
				if x and (x - a[1] - ox) ^ 2 + (y - a[2] - oy) ^ 2 < 2.25 then
					t.gk[k] = { x, y, z }
				else
					x, y, z = a[1] + ox, a[2] + oy, a[3]
				end
			end
			-- (the game's headings: 0 north, counted anticlockwise; `face` is clockwise from north)
			men[k] = { x, y, z + 1, h = math.floor(360 - face) % 360, act = act, job = job, r = r, hx = a[1], hy = a[2], hz = a[3] + 1,
				deal = kind == "post", face = face }        -- (set 193: a post deals; face: clockwise from north)
		end
	end
	t.men = men
	for i, m in men do
		later("g", t, string.format("%sCUST Y %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f %d", ASK, place(i), m[1], m[2], m[3],
			m.h, models[(seed + i) % #models + 1], m.act, m.job, m.hx, m.hy, m.hz, m.r))
	end
	t.made = k
end
local function homies_off()
	for k = 1, 6 do
		api.log(ASK .. "CUST L " .. (24 + k))
	end
end

-- A wave of n of the gang's men from the side of the territory away from you, 55-80 m off;
-- with a car, four of them come in it (plugin job 4, the drive-by's car). Places W.slot on.
local function w_wave(n, car)
	local C, t = CONFIG.turf, W.t
	local models = CONFIG.rival.gangs[W.gang].models
	local dx, dy = t.x - RV.x, t.y - RV.y
	local l = math.sqrt(dx * dx + dy * dy)
	if l < 20 then
		local a = math.random() * 2 * math.pi
		dx, dy, l = math.sin(a), math.cos(a), 1
	end
	dx, dy = dx / l, dy / l
	local f = C.near[1] + math.random() * (C.near[2] - C.near[1])
	local cx, cy = RV.x + dx * f, RV.y + dy * f
	local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", cx, cy, RV.z, 20.0, 3)
	local z = RV.z
	if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and gx ~= 0 then
		cx, cy, z = gx, gy, gz
	end
	local h = math.floor(math.deg(math.atan2(-(RV.x - cx), RV.y - cy))) % 360
	local in_car = 0
	if car then
		in_car = math.min(4, n)
		api.log(string.format("%sCUST A %.2f %.2f %.2f %d", ASK, cx, cy, z, h))
	end
	for j = 0, n - 1 do
		if W.slot > places() then
			break
		end
		local side = (j - n / 2) * 3
		local x, y = cx - dy * side, cy + dx * side
		local ok2, sx, sy, sz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, 10.0, 3)
		if ok2 and type(sx) == "number" and type(sy) == "number" and type(sz) == "number" and sx == sx and sx ~= 0 then
			x, y = sx, sy
		end
		api.log(string.format("%sCUST Y %d %.2f %.2f %.2f %d %s 0 %d", ASK, W.slot, x, y, (ok2 and type(sz) == "number" and sz == sz and sz ~= 0 and sz or z) + 1,
			h, models[(W.slot + j) % #models + 1], j < in_car and 4 or 0))
		W.slot += 1
	end
	api.log(ASK .. "CUST B")
	W.pending, W.sent = true, tick
end

-- Set 189z24 ("for the gang wars there should be a counter on how many of the enemies you have
-- to kill before its yours"), set 192: the men still to put down, of turf.war_kills. W.kills
-- counts them (the plugin's count of dead rivals as it goes up). The screen (drug_ui.luau) is
-- told every second, "left|1|1|place|gang"; "" when the war is over.
local function w_left()
	return math.max(1, CONFIG.turf.war_kills - (W.kills or 0))
end
local function w_tell()
	if W == nil then
		pcall(vise.events.emit, "drug_war", "")
	else
		pcall(vise.events.emit, "drug_war", string.format("%d|1|1|%s|%s", w_left(), W.t.name, gname(W.gang)))
	end
end

-- Set 191: a shootout for block t. It starts once you have put down turf.war_at of its men in a
-- fight (kills; the plugin's count of the dead stands at dead), not at the first blow. The crew
-- there is wave 1, so those you have put down count. It brings heat and the gang's anger.
local function w_start(t, kills, dead)
	local C, G = CONFIG.turf, CONFIG.gang
	local g = t.gang
	W = { t = t, gang = g, wave = 0, slot = place(t.made or 0) + 1, out = 0, dead = dead, on = true, next = nil, kills = kills }
	T.dirty[t.i] = true
	gs_kill(g, G.war_anger)
	pcall(vise.events.emit, "drug_heat", "add|" .. G.war_heat .. "|a shootout for a gang's block")
	say(string.format("It's a shootout for %s now. Stay on their block and keep dropping the %s till they break, and it's yours. It brings police, and payback for days.",
		t.name, gname(g)))
	api.log(TAG .. string.format("war for %s against the %s (%d down in the fight before it)", t.name, gname(g), kills))
end

local function w_end()
	local t = W.t
	T.dirty[t.i] = true
	api.log(ASK .. "CUST A 0")
	W = nil
	w_tell()
	T.at, T.zap = nil, tick + 45 * TPS      -- the bodies stay a while
	T.back = tick + 90 * TPS                -- and their crew is not back at once
	return t
end

local function w_won()
	local g = W.gang
	if down(VK_BIG) then            -- set 192: those still standing give up and walk off
		api.log(ASK .. "CUST Z 1")
	end
	local t = w_end()
	t.gang, t.c, t.men = 0, 100, nil
	t_save()
	local n = t_mine()
	say(string.format("%s is yours. The %s are off the block and your people run it now. Money comes easier here. Expect them back.",
		t.name, gname(g), CONFIG.turf.hood, CONFIG.turf.sell, n, n == 1 and "" or "s"))
	if t_held(g) == 0 then
		tf_text({ gang = g }, "You took everything we had. This isn't over.")
		say("The " .. gname(g) .. " have no turf left.")
	end
	api.log(TAG .. "war won: " .. t.name)
end

local function w_lost(why)
	local g = W.gang
	local t = w_end()
	api.log(ASK .. "CUST Z")
	say(string.format("%s The %s keep %s.", why, gname(g), t.name))
	api.log(TAG .. "war lost: " .. t.name .. " (" .. why .. ")")
end

-- Once a second while a war is on.
local function w_step(ped)
	local C, t = CONFIG.turf, W.t
	local d = dead_now()
	if W.settle then             -- set 189z24: after "CUST Z" the plugin counts from nought again: wait for that
		if d == 0 or tick > W.settle then
			W.settle = nil
		end
		d = 0
	end
	if d > W.dead then
		W.kills = (W.kills or 0) + d - W.dead
		W.dead = d
	elseif d < W.dead and not W.settle then
		W.dead = d
	end
	w_tell()
	local ok, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h,b->b", ped, false)
	if ok and dead == true then
		return w_lost("You went down.")
	end
	if W.kills >= C.war_kills then      -- set 192
		return w_won()
	end
	if t.e > C.out then          -- (set 191: metres outside the square)
		W.out += 1
		if W.out >= C.leave then
			return w_lost("You left " .. t.name .. ".")
		elseif W.out == 1 or W.out % 5 == 0 then
			say(string.format("Get back onto %s, now, or the block stays theirs.", t.name, C.leave - W.out))
		end
	else
		W.out = 0
	end
	local clear = down(0xD5)
	if W.pending then           -- a wave sent: wait till it is there (or 20 s, if none came)
		if not clear or tick > W.sent + 20 * TPS then
			W.pending = false
		end
		return
	end
	if not clear then
		return
	end
	-- set 192: nobody of theirs is left standing near you and it is not turf.war_kills yet: more come
	if W.next == nil then
		W.next = tick + C.wave_gap * TPS
		say(string.format("They're not broken yet. More %s are coming%s.", gname(W.gang),
			W.wave + 2 >= C.car_from and ", some in a car" or ""))
	elseif tick >= W.next then
		W.next = nil
		W.wave += 1
		local n = math.min(C.wave, w_left())
		if W.slot + n - 1 > places() then      -- set 189z22: no places left for them
			api.log(ASK .. "CUST Z")
			W.slot, W.dead = 1, 0
			W.settle = tick + 5 * TPS
		end
		w_wave(n, W.wave + 1 >= C.car_from)
	end
end

-- ---- Set 191: a fight, warnings, the hold-up -----------------------------------------------------
-- They are fighting you on their block: you hurt one, fired or aimed near them (the plugin), or
-- they had warned you enough. A fight with the men there, not a war: each man put down adds to
-- your pull, their anger and your heat, and at turf.war_at of them it is a shootout for the block.
local function f_step(at)
	local C, G = CONFIG.turf, CONFIG.gang
	local d = dead_now()
	if F == nil or F.t ~= at then
		F = { t = at, dead = 0, kills = 0 }
		gs_kill(at.gang, 1)
		say(string.format("The %s on %s are on you. Walk off their block and it ends there. Keep dropping them and it's a shootout for the block.",
			gname(at.gang), at.name, C.war_at))
		api.log(TAG .. "a fight on " .. at.name)
	end
	if d > F.dead then
		local n = d - F.dead
		F.dead, F.kills = d, F.kills + n
		gs_kill(at.gang, n)
		pcall(vise.events.emit, "drug_heat", "add|" .. n * G.kill_heat .. "|a gang's men put down")
		t_pull(at, n * C.control.kill)
	end
	if F and T.at == at and at.gang ~= 0 and F.kills >= C.war_at then
		local kills = F.kills
		F = nil
		w_start(at, kills, d)
	end
end

-- The plugin's work for a gang's men under pressure (drug-inv.asi 0.54.0): key 0xE3 is down while
-- it knows "CUST p <place> <1 walk up to you | 2 hold you up | 0 back to his spot>", key 0xE4
-- while a man holding you up has his gun on you from close by. An older plugin: neither.
local VK_PRESS, VK_HELD = 0xE3, 0xE4
-- Key 0xE6 (the same plugin): a fist fight. You hit one of them with your bare hands: only the
-- men near him come for you, unarmed. No guns until one dies, a second is knocked out, or a
-- weapon comes out.
local VK_FISTS = 0xE6
-- Up to n of block t's men nearest you are told `mode`; their places, or nil.
local function press(t, mode, n)
	if not down(VK_PRESS) or T.at ~= t or t.men == nil then
		return nil
	end
	local list = {}
	for k, m in t.men do
		if k <= (t.made or 0) then
			table.insert(list, { k = k, d = (m[1] - RV.x) ^ 2 + (m[2] - RV.y) ^ 2 })
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local men = {}
	for i = 1, math.min(n, #list) do
		men[i] = list[i].k
		api.log(string.format("%sCUST p %d %d", ASK, place(list[i].k), mode))
	end
	return #men > 0 and men or nil
end
-- The hold-up is over; mode: what its men are told (nil: nothing).
local function hold_end(mode)
	local h = RV.hold
	RV.hold = nil
	if h ~= nil and mode ~= nil then
		for _, k in h.men do
			api.log(string.format("%sCUST p %d %d", ASK, place(k), mode))
		end
	end
end
-- They take a share of what you carry: rob.drugs percent of each drug (drug_dealer.luau takes the
-- grams out), rob.cash percent of your cash (the plugin's own "pay" takes it from the wallet).
local function rob_you(ped, g)
	local R = CONFIG.gang.rob
	local what, more = {}, 0
	for name, n in RV.stash do
		local take = math.ceil(n * R.drugs / 100)
		if n > 0 and take > 0 then
			pcall(vise.events.emit, "drug_give", name .. "=-" .. take)
			RV.stash[name] = n - take
			if #what < 4 then
				table.insert(what, take .. " g of " .. name)
			else
				more += 1
			end
		end
	end
	local cash = cash_of(ped) or 0
	local take = math.min(R.max_cash, math.floor(cash * R.cash / 100))
	if take > 0 then
		pcall(vise.events.emit, "drug_cash_hold", "")
		api.log(string.format("drug_dealer: INV P 7c407083 %d %s 0 %d", take, hex(ped), cash))
		table.insert(what, "$" .. take)
	end
	say(#what == 0 and string.format("The %s went through your pockets and found nothing worth taking. \"Next time we don't ask.\"", gname(g))
		or string.format("The %s took %s%s off you. \"Next time we don't ask. Pay us or bring us weight.\"", gname(g),
			table.concat(what, ", "), more > 0 and " and more" or ""))
	api.log(TAG .. "held up by the " .. gname(g) .. ": " .. table.concat(what, ", "))
end
-- A sale of yours on gang block t without its leave: a word, then the hold-up, then guns.
local function warn_up(t)
	local G = CONFIG.gang
	local g, s = t.gang, GS[t.gang]
	if s == nil or W or F or RV.hold or RV.drive then
		return
	end
	s.wq = 0
	if s.w == 0 then
		s.w = 1
		press(t, 1, 1)
		say(string.format("A %s man clocked that sale. \"This is our block. Sell here again and we take what's on you. You want to work it, you pay us or you bring us weight.\"",
			gname(g)))
	elseif s.w == 1 then
		s.w = 2
		local men = press(t, 2, G.rob.men)
		if men then
			RV.hold = { t = t, g = g, men = men, t0 = tick, x = RV.x, y = RV.y, still = 0 }
			say(string.format("The %s told you once. They're coming with guns out. \"Stand still and you walk away lighter. Run or reach and you don't walk away.\"", gname(g)))
		else
			say(string.format("The %s: \"Last time we ask. Sell on this block again and we shoot.\"", gname(g)))
		end
	else
		s.w = 3
		s.a = math.min(G.max_anger, s.a + 2)
		api.log(ASK .. "CUST B")
		say(string.format("The %s warned you. They open fire.", gname(g)))
	end
	gs_save()
	api.log(TAG .. "warning " .. s.w .. " from the " .. gname(g) .. " on " .. t.name)
end
-- Once a second while they hold you up.
local function hold_step(ped)
	local h = RV.hold
	if h == nil then
		return
	end
	local R, G, s = CONFIG.gang.rob, CONFIG.gang, GS[h.g]
	if T.at ~= h.t or W then
		RV.hold = nil               -- they are gone
	elseif down(0xD4) or down(VK_FISTS) then
		RV.hold = nil               -- it is a fight now: you hit one, aimed or fired
		s.w = 3
		gs_save()
	elseif (RV.x - h.x) ^ 2 + (RV.y - h.y) ^ 2 > R.run ^ 2 then
		hold_end(nil)
		s.w = 3
		s.a = math.min(G.max_anger, s.a + 2)
		gs_save()
		api.log(ASK .. "CUST B")
		say(string.format("You ran from the %s. They shoot.", gname(h.g)))
	elseif down(VK_HELD) then
		h.still += 1
		if h.still >= R.still then
			rob_you(ped, h.g)
			hold_end(0)
		end
	elseif tick > h.t0 + R.wait * TPS then
		hold_end(0)
		say(string.format("The %s let it go this time.", gname(h.g)))
	end
end

-- Once a second: where you are, the gang's crew or your men there, the start of a war.
local function t_step(ped)
	local C = CONFIG.turf
	local here = nil
	for _, t in T.list do
		local dx, dy = math.abs(t.x - RV.x), math.abs(t.y - RV.y)
		t.d = math.sqrt(dx * dx + dy * dy)
		t.e = math.max(dx, dy) - t.s / 2        -- set 191: metres outside its square (inside: 0 or less)
		if t.e <= 0 and here == nil and not t.void then
			here = t
		end
	end
	if here ~= T.here then
		T.here = here
		if here and W == nil then
			if here.gang == 0 then
				say("Your turf: " .. here.name .. ".")
			else
				if GS[here.gang] and GS[here.gang].h == 0 then
					GS[here.gang].h = 1         -- a gang you have met: its truce row
					gs_save()
				end
				local s = GS[here.gang]
				say(here.name .. ", " .. gname(here.gang) .. " turf. " .. (s == nil and "" or s.t > 0 and "You have a truce: they leave you be."
					or s.p == 1 and "You pay their tax: sell freely." or s.sp > 0 and "You supply them: sell freely."
					or s.w >= 2 and "They have warned you: sell here and it gets ugly."
					or "Sell here without their leave and they will want a word."))
			end
		end
	end
	-- set 119: drug_streets.luau puts the turf's people on the street ("" = nobody's)
	local zone = ""
	if here and here.gang == 0 then
		zone = "your gang|" .. table.concat(C.homie_models, ",")
	elseif here then
		zone = gname(here.gang) .. "|" .. table.concat(rv_gang(here).models, ",")
	end
	RV.zn = (RV.zn or 0) + 1
	if zone ~= RV.zone or RV.zn % 20 == 0 then
		RV.zone = zone
		pcall(vise.events.emit, "drug_zone", zone)
	end
	if T.zap and tick > T.zap then
		T.zap = nil
		if W == nil and T.at == nil then
			api.log(ASK .. "CUST Z")
		end
	end
	if W then
		w_step(ped)
	end
	-- the hang-out spot of the territory nearest you, found once
	-- (set 177b: the one you stand in first, then the nearest; one a second)
	local seek, sd = nil, math.huge
	if here and here.hx == nil then
		seek = here
	else
		for _, t in T.list do
			if t.hx == nil and not t.void and t.d < t.r + 300 and t.d < sd then
				seek, sd = t, t.d
			end
		end
	end
	if seek then
		t_spot(seek)
	end
	-- a gang's crew at its spot
	local at = T.at
	if at and (W == nil or W.t ~= at) and (at.gang == 0 or math.sqrt((at.hx - RV.x) ^ 2 + (at.hy - RV.y) ^ 2) > C.crew_range + 60) then
		RV.fists = nil
		if F and F.t == at then         -- set 191: you got off their block in a fight
			F = nil
			if at.gang ~= 0 then
				say(string.format("You got away from the %s. They will remember it.", gname(at.gang)))
			end
			T.back = tick + 120 * TPS
		end
		api.log(ASK .. "CUST Z")
		T.at = nil
	elseif at and W == nil and F and F.t == at and down(0xD5) then
		-- set 191: every man near you is down or has run, and it never became a shootout
		F = nil
		T.at, T.zap = nil, tick + 45 * TPS
		T.back = tick + 120 * TPS
		say(string.format("The %s on %s are down or gone. Their people will be back, and they will remember it.", gname(at.gang), at.name))
	elseif at and W == nil and down(0xD4) then
		f_step(at)          -- set 191: a fight first (it was: a war at the first blow)
	elseif at and W == nil and F == nil and at.gang ~= 0 and down(VK_FISTS) then
		if RV.fists ~= at then      -- set 191: a punch is a fist fight, not a war
			RV.fists = at
			gs_kill(at.gang, 1)
			say(string.format("You swung on a %s man. It's fists with the ones near him for now: kill one, drop a second or pull a weapon and the guns come out.",
				gname(at.gang)))
			api.log(TAG .. "a fist fight on " .. at.name)
		end
	elseif W == nil and F == nil and tick >= T.back and RV.drive == nil and (at == nil or (here and here ~= at and here.gang ~= 0 and here.hx)) then
		-- set 177b: the crew of the territory you stand in, else of the nearest gang spot in range
		local pick, pd = nil, C.crew_range ^ 2
		if here and here.gang ~= 0 and here.hx then
			pick = here
		else
			for _, t in T.list do
				local dd = t.hx and (t.hx - RV.x) ^ 2 + (t.hy - RV.y) ^ 2 or math.huge
				if t.gang ~= 0 and not t.void and dd < pd then
					pick, pd = t, dd
				end
			end
		end
		if pick and pick ~= at then
			api.log(ASK .. "CUST Z")
			T.at, pick.men, pick.gk = pick, nil, nil      -- (set 220: a new visit looks its ground points up afresh)
			if not pick.road_seen then      -- set 228: once a session, is their spot on a road?
				pick.road_seen = true
				t_spot(pick, true)
			end
			t_gang_crew(pick)
		elseif at and RV.n % 15 == 0 then
			t_gang_crew(at)
		end
	elseif at and W == nil and RV.n % 15 == 0 then
		t_gang_crew(at)
	end
	-- your men at a territory of yours (also while a gang attacks it: they fight with you)
	local mine = nil
	for _, t in T.list do
		if t.gang == 0 and t.hx and (t.hx - RV.x) ^ 2 + (t.hy - RV.y) ^ 2 < C.crew_range ^ 2 then
			mine = t
		end
	end
	if mine and (W == nil or W.t == mine) then
		if T.homies ~= mine or RV.n % 15 == 0 then
			if T.homies ~= mine then
				mine.men = nil
			end
			T.homies = mine
			t_crew(mine, true)
		end
	elseif T.homies then
		T.homies = false
		homies_off()
	end
	-- drug_plug.luau: you stand with your men (lock on + Triangle: recruit one)
	local near = T.homies ~= false and (T.homies.hx - RV.x) ^ 2 + (T.homies.hy - RV.y) ^ 2 < 35 ^ 2
	if near ~= T.near or RV.n % 10 == 0 then
		T.near = near
		pcall(vise.events.emit, "drug_homies", near and "1" or "0")
	end
end

-- ---- Set 191: sales on the blocks, a gang's leave, hitting back -------------------------------
-- What the other scripts said since the last second: what you carry, your corners, your houses.
local function notes_step()
	local n = RV.rep_note
	if n ~= nil then            -- set 195
		RV.rep_note = nil
		local t = tonumber(n)
		if t and t ~= RV.tier then
			RV.tier = t
			pcall(api.save, "turf_tier", t)
		end
	elseif RV.tier == nil and RV.n % 20 == 11 then
		pcall(vise.events.emit, "drug_rep_ask", "")
	end
	n = RV.stash_note
	if n ~= nil then
		RV.stash_note = nil
		RV.stash = {}
		for name, g in string.gmatch(tostring(n), "([^,=]+)=(%d+)") do
			RV.stash[name] = tonumber(g)
		end
	end
	n = RV.mine_note
	if n ~= nil then
		RV.mine_note = nil
		RV.mine = tostring(n)
		RV.corners = {}
		for x, y in string.gmatch(RV.mine, "(-?[%d.]+),(-?[%d.]+),[^;]*") do
			table.insert(RV.corners, { x = tonumber(x), y = tonumber(y) })
		end
	end
	n = RV.house_note
	if n ~= nil then
		RV.house_note = nil
		RV.houses = {}
		for name, x, y, id in string.gmatch(tostring(n), "([^;|]+)|(-?[%d.]+),(-?[%d.]+),-?[%d.]+|?(%d*)") do
			table.insert(RV.houses, { name = name, x = tonumber(x), y = tonumber(y), id = tonumber(id) })
		end
	end
	if RV.n % 60 == 2 then
		pcall(vise.events.emit, "drug_stash_ask", "")
	end
end

-- Set 177: a sale on your turf pays more (drug_dropoff.luau: "drug_sold_cash", the price).
-- Set 191: the sale is kept for the tick (sales_step): on a gang's block it is its tax, or your
-- pull and its warning.
pcall(vise.events.on, "drug_sold_cash", function(text)
	local price = tonumber(text)
	if price and #RV.sold < 20 then
		table.insert(RV.sold, price)
	end
end)
pcall(vise.events.on, "drug_gang_sample", function(text)      -- FORK CHANGE: drug_orders.luau: "model|x|y" of a gang member
	RV.smp = RV.smp or {}
	if #RV.smp < 20 then
		table.insert(RV.smp, tostring(text))
	end
end)
local function sample_step()
	local G = CONFIG.gang
	while RV.smp and #RV.smp > 0 do
		local model, x, y = string.match(table.remove(RV.smp, 1), "^(%x+)|(-?[%d.]+)|(-?[%d.]+)$")
		local g = nil
		for i, c in CONFIG.rival.gangs do
			g = g or table.find(c.models, model) and i or nil
		end
		if g == nil and x then      -- one of their people by another model: whoever runs the place
			local ok, A = pcall(require, "drug_area")
			local ok2, i = pcall(function()
				return A.gang_number(tonumber(x), tonumber(y), CONFIG.rival.gangs)
			end)
			g = ok and ok2 and type(i) == "number" and i or nil
		end
		local s = g and GS[g] or nil
		if s and g_leave(g) then
			api.log(TAG .. "a sample to the " .. gname(g) .. ": they let you be, no anger")
		elseif s then
			RV.smp_n = RV.smp_day == RV.day and RV.smp_n or {}
			RV.smp_day = RV.day
			local n, was = (RV.smp_n[g] or 0) + 1, s.a
			RV.smp_n[g] = n
			s.a = math.min(G.max_anger, s.a + G.sample_anger[n == 1 and 1 or 2])
			s.h = 1
			gs_save()
			api.log(string.format("%sa sample to the %s, number %d today: anger %d, was %d (they hit back from %d)", TAG, gname(g), n, s.a, was, G.angry))
			if was < G.angry and s.a >= G.angry then
				tf_text({ gang = g }, "You keep pushing your stuff on our people. Now it's a problem. Watch your back.")
			elseif n == 1 then
				tf_text({ gang = g }, "Handing out samples to our people? We sell here. Don't do it again.")
			end
		end
	end
end
local function sales_step()
	sample_step()
	local C, G = CONFIG.turf, CONFIG.gang
	while #RV.sold > 0 do
		local price = table.remove(RV.sold, 1)
		local t = T.here
		local s = t and GS[t.gang] or nil
		if t and t.gang == 0 then
			local extra = math.floor(price * C.sell / 100)
			if extra > 0 then
				pcall(vise.events.emit, "drug_aside", tostring(extra))
				say(string.format("Sold on your turf (%s): $%d more.", t.name, extra))
			end
		elseif s and s.p == 1 then
			local tax = math.floor(price * G.tax / 100)
			if tax > 0 then
				s.owe += tax
				gs_save()
				say(string.format("%s tax on that sale: $%d. You owe them $%d when the day turns.", gname(t.gang), tax, s.owe))
			end
		elseif s and not g_leave(t.gang) then
			local g = t.gang
			t_pull(t, C.control.own)
			if t.gang == g then
				warn_up(t)
			end
		end
	end
	-- your corner crews' sales ("x|y|dollars"): more on your turf, the tax or your pull on a gang's
	while #RV.csold > 0 do
		local x, y, dollars = string.match(tostring(table.remove(RV.csold, 1)), "^(-?[%d.]+)|(-?[%d.]+)|(%d+)")
		x, y, dollars = tonumber(x), tonumber(y), tonumber(dollars)
		local t = x and y and dollars and t_at(x, y) or nil
		local s = t and GS[t.gang] or nil
		pcall(vise.events.emit, "drug_block", x and y and string.format("%.2f|%.2f|%d|%d", x, y, t == nil and 9 or t.gang == 0 and 0 or g_leave(t.gang) and 1 or 2, t and t.c or 0) or "")      -- set 237: lib\drug_corners.luau
		if t and t.gang == 0 then
			local more = math.floor(dollars * C.hood / 100 + 0.5)
			if more > 0 then
				t.today = (t.today or 0) + more
				pcall(vise.events.emit, "drug_corner_fx", string.format("%.2f|%.2f|cash|%d|", x, y, more))
			end
		elseif s and s.p == 1 then
			local tax = math.floor(dollars * G.tax / 100 + 0.5)
			if tax > 0 then
				pcall(vise.events.emit, "drug_corner_fx", string.format("%.2f|%.2f|cash|%d|", x, y, -tax))
			end
		elseif s and not g_leave(t.gang) then
			local g = t.gang
			if not RV.said[g] then
				RV.said[g] = true
				tf_text({ gang = g }, "Your people are selling on " .. t.name .. ". That's our block. Move them, pay us, or we move them.")
			end
			RV.cn[g] = (RV.cn[g] or 0) + 1
			if RV.cn[g] >= G.sell_anger then
				RV.cn[g] = 0
				s.a = math.min(G.max_anger, s.a + 1)
				gs_save()
			end
			t_pull(t, C.control.crew)
		end
	end
end

-- The nearest block gang g holds.
local function g_block(g)
	local best = nil
	for _, t in T.list do
		if t.gang == g and not t.void and (best == nil or t.d < best.d) then
			best = t
		end
	end
	return best
end
local function order_words(o)
	return string.format("%d g of %s for $%d", o.n, CONFIG.rival.drug_names[o.i], o.pay)
end
-- Once a second: the app's tax and supply rows, and handing a gang its order.
local function deal_step(ped)
	local G = CONFIG.gang
	local g = RV.tax
	RV.tax = nil
	local s = g and GS[g] or nil
	if s then
		if s.p == 1 then
			s.p = 0
			if s.owe > 0 then
				table.insert(RV.due, g)
			end
			say("You stopped paying the " .. gname(g) .. ". Sell on their blocks now and it is on you.")
		elseif s.a >= G.angry then
			say("The " .. gname(g) .. " want blood, not a cut. Buy a truce first.")
		else
			s.p, s.w = 1, 0
			say(string.format("Deal. The %s take their cut of what you and your corner crews sell on their blocks: the crews' share straight off the corner, yours from BuckMe when the day turns. They leave you be there. While you pay them, the block stays theirs.",
				gname(g)))
		end
		gs_save()
	end
	g = RV.sup
	RV.sup = nil
	s = g and GS[g] or nil
	if s then
		local t = g_block(g)
		if s.o then
			say(string.format("The %s are waiting on %s, %d more day%s. Bring it to their men on any block of theirs%s, on foot.", gname(g), order_words(s.o),
				s.o.days, s.o.days == 1 and "" or "s", t and (" (nearest: " .. t.name .. ", " .. far_words(t) .. ")") or ""))
		elseif not sup_open() then          -- set 195 (the older plugin: no leader to turn you down)
			local need, at, you = sup_level()
			say(RV.RW and string.format(RV.RW.supply, gname(g)) or string.format("The %s don't buy from small-time. Move more weight and they'll know your name.", gname(g), need, at, you))
		elseif s.a >= G.angry then
			say("The " .. gname(g) .. " want blood, not your product. Buy a truce first.")
		elseif t == nil then
			say("The " .. gname(g) .. " hold no block to meet you on.")
		else
			local D, S = CONFIG.rival, G.supply
			local i = D.drugs[math.random(#D.drugs)]
			local n = S.grams[math.random(#S.grams)]
			s.o = { i = i, n = n, pay = math.max(10, math.floor(n * (D.bulk[i] or D.price[i] * S.pay / 100) / 10) * 10), days = S.days }
			gs_save()
			say(string.format("The %s will take %s. Bring it to their men on any block of theirs (nearest: %s, %s) within %d days, on foot. Keep them supplied and their blocks are open to you.",
				gname(g), order_words(s.o), t.name, far_words(t), S.days))
		end
	end
	-- the hand-over: you stand by one of their men, on foot, with the weight on you
	local at = T.at
	if RV.short ~= nil and RV.short ~= at then
		RV.short = nil
	end
	s = at and at.gang ~= 0 and GS[at.gang] or nil
	if s == nil or s.o == nil or W or F or RV.hold or at.men == nil or down(0xD4) then
		return
	end
	local near = false
	for k, m in at.men do
		if k <= (at.made or 0) and (m[1] - RV.x) ^ 2 + (m[2] - RV.y) ^ 2 < G.supply.reach ^ 2 then
			near = true
		end
	end
	local okf, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	if not near or not okf or foot ~= true then
		return
	end
	local o = s.o
	local name = CONFIG.rival.drug_names[o.i]
	local have = RV.stash[name] or 0
	if have >= o.n then
		pcall(vise.events.emit, "drug_give", name .. "=-" .. o.n)
		pcall(vise.events.emit, "drug_aside", tostring(o.pay))
		pcall(vise.events.emit, "drug_anim", "")
		RV.stash[name] = have - o.n
		s.o, s.sp, s.w = nil, G.supply.pass_days, 0
		s.a = math.max(0, s.a - G.supply.calm)
		gs_save()
		say(string.format("The %s took %d g of %s: $%d. You're their plug for the next %d days: no tax, no trouble on their blocks.",
			gname(at.gang), o.n, name, o.pay, G.supply.pass_days))
		api.log(TAG .. "supplied the " .. gname(at.gang) .. ": " .. order_words(o))
	elseif RV.short ~= at then
		RV.short = at
		say(string.format("The %s want %s. You carry %d g of it.", gname(at.gang), order_words(o), have))
	end
end

-- An angry gang hits back, at odd times over the days: no warning, no countdown.
local function hit_step()
	local G, C = CONFIG.gang, CONFIG.turf
	local H = G.hit
	if RV.robbed ~= nil then        -- drug_dealer.luau: what the trap house lost ("id|words")
		local words = string.match(tostring(RV.robbed), "^%d+|(.*)$")
		local a = RV.rob_ask
		RV.robbed, RV.rob_ask = nil, nil
		if a ~= nil and words ~= nil then
			say(words == "" and string.format("The %s kicked in the door of your %s while you were out. There was nothing to take.", gname(a.g), a.name)
				or string.format("The %s kicked in the door of your %s while you were out: %s gone.", gname(a.g), a.name, words))
		end
	end
	if RV.hnext == nil then
		RV.hnext = tick + math.random(H.every[1], H.every[2]) * 60 * TPS
	end
	if tick < RV.hnext or W or F or RV.hold or RV.drive then
		return
	end
	RV.hnext = tick + math.random(H.every[1], H.every[2]) * 60 * TPS
	local who = nil
	for g, s in GS do
		if s.a >= G.angry and s.t == 0 and CONFIG.rival.gangs[g] and (who == nil or s.a > GS[who].a) then
			who = g
		end
	end
	if who == nil then
		return
	end
	local opts = {}
	for _, c in RV.corners do
		if (c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2 > H.near ^ 2 then
			table.insert(opts, { "rob", c })
			table.insert(opts, { "off", c })
		end
	end
	for _, h in RV.houses do
		if h.id and (h.x - RV.x) ^ 2 + (h.y - RV.y) ^ 2 > H.away ^ 2 then
			table.insert(opts, { "house", h })
		end
	end
	for _, t in T.list do
		if t.gang == 0 and t.home == who and t ~= T.here then
			table.insert(opts, { "block", t })
			table.insert(opts, { "block", t })
		end
	end
	if #opts == 0 then
		return
	end
	local o = opts[math.random(#opts)]
	GS[who].a = math.max(0, GS[who].a - H.spend)
	gs_save()
	api.log(TAG .. "the " .. gname(who) .. " hit back: " .. o[1])
	if o[1] == "rob" or o[1] == "off" then
		local c = o[2]
		pcall(vise.events.emit, "drug_corner_fx", string.format("%.2f|%.2f|%s|%d|%s", c.x, c.y, o[1], H.corner_off, gname(who)))
		local t = t_at(c.x, c.y)
		if t and t.gang == 0 then
			t_pull(t, -C.control.hit)
		end
	elseif o[1] == "house" then
		RV.rob_ask = { g = who, name = o[2].name }
		pcall(vise.events.emit, "drug_heat", "rob|" .. H.house .. "|" .. o[2].id)
	else
		local t = o[2]
		say(string.format("The %s are pushing back onto %s.", gname(who), t.name))
		t_pull(t, -math.floor(C.control.hit * 1.5))
	end
end

-- ---- A tip on a dealer (set 85) ----------------------------------------------------------
-- RV.dl: { x, y, z, cash, stock, name, model, brave, left (seconds), icon, made, hot, blip, d },
-- kept in the storage ("dealer"). The plugin makes him and says how it goes (key codes):
-- 0xB9 it can, 0xC1 he is robbed or his body looted, 0xC2 he fights.
local function dl_save()
	local d = RV.dl
	pcall(api.save, "dealer", d == nil and "" or string.format("%.2f,%.2f,%.2f|%d|%d|%s|%s|%d|", d.x, d.y, d.z, d.cash,
		d.left, d.name, d.model, (d.brave and 1 or 0) + 2 * (d.gang or 0) + 64 * ((d.men or -1) + 1) + 256 * (d.busy == nil and 0 or d.busy and 2 or 1))
		.. table.concat(d.stock, ","))
end
local function load_dealer()
	RV.dl = nil
	local ok, text = pcall(api.load, "dealer")
	local x, y, z, cash, left, name, model, brave, stock = string.match(ok and type(text) == "string" and text or "",
		"^(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)|(%d+)|(-?%d+)|(.-)|(%x+)|(%d+)|(.*)$")
	if x ~= nil and type(CONFIG.dealer) == "table" and type(CONFIG.rival) == "table" then
		local d = { x = tonumber(x), y = tonumber(y), z = tonumber(z), cash = tonumber(cash), left = tonumber(left), name = name,
			model = model, brave = tonumber(brave) % 2 == 1, icon = CONFIG.dealer.icon, stock = {}, d = 100000 }
		-- set 197: the same number also holds his men (64s: 0 = a tip from before set 197, else men + 1)
		-- and whether customers come (256s: 0 = from before, 1 no, 2 yes)
		local g, m, b = (tonumber(brave) // 2) % 32, (tonumber(brave) // 64) % 4, (tonumber(brave) // 256) % 4
		d.gang = CONFIG.rival.gangs[g] and g or nil
		d.men = m > 0 and m - 1 or nil
		d.busy = b > 0 and b == 2
		for n in string.gmatch(stock, "%d+") do
			table.insert(d.stock, tonumber(n))
		end
		RV.dl = d
	end
end
load_dealer()

local function dl_gone(text)
	rv_mark(RV.dl, false)
	api.log(ASK .. "CUST F")
	RV.dl = nil
	dl_save()
	say(text)
end

-- The app's "Buy a tip on a dealer": paid from BuckMe (set 180: drug_plug.luau "p|kpay|<price>",
-- answered on "drug_tip_paid"), then he is put somewhere (twenty tries, else the money comes back).
pcall(vise.events.on, "drug_tip_paid", function(text)
	local p = RV.pay
	if p ~= nil and not p.paid then
		if text == "1" then
			p.paid = true
		else
			RV.pay = nil
		end
	end
end)
local function dl_buy(ped)
	local C, p = CONFIG.dealer, RV.pay
	if RV.tip and p == nil and RV.dl == nil then
		RV.pay = { wait = 60, tries = 20, paid = false }
		RV.why = { 0, 0, 0, 0 }
		pcall(vise.events.emit, "drug_cmd", "p|kpay|" .. C.tip)
	elseif p ~= nil and not p.paid then
		p.wait -= 1
		if p.wait <= 0 then
			RV.pay = nil
			say("The payment did not go through: no tip.")
		end
	elseif p ~= nil then
		local x, y, z, far
		-- set 182c: the last ten tries look closer (120-300 m), as the game may know no ground that far
		local lo, hi = C.min, C.max
		if p.tries <= 10 then lo, hi = 120, 300 end
		for _ = 1, 5 do         -- set 105: five spots a second, not one
			if x == nil then
				x, y, z, far = rv_spot(lo, hi, 120)
			end
		end
		p.tries -= 1
		if x ~= nil then
			local d = { x = x, y = y, z = z, cash = 0, left = C.minutes * 60, name = C.names[math.random(#C.names)],
				model = C.models[math.random(#C.models)], brave = false, icon = C.icon,
				stock = table.create(#CONFIG.rival.drug_names, 0), d = far }
			-- set 197: how many men he has with him, whether he gives it up, whether customers come
			local odds, roll = C.men_odds or { 0, 0, 100 }, math.random(100)
			d.men = roll <= odds[1] and 0 or roll <= odds[1] + odds[2] and 1 or 2
			d.men = math.min(d.men, C.men or 0)
			d.brave = math.random(100) > ((C.give_up or {})[d.men + 1] or 0)
			d.busy = math.random(100) <= (C.busy or 0)
			-- set 106: the gang of the nearest territory (set 177; any gang if none), in its clothes
			local best = math.huge
			d.gang = math.random(#CONFIG.rival.gangs)
			for _, t in T.list do
				local e = (t.x - x) ^ 2 + (t.y - y) ^ 2
				if e < best and CONFIG.rival.gangs[t.gang] then
					best, d.gang = e, t.gang
				end
			end
			local M = CONFIG.rival.gangs[d.gang].models
			d.model = M[math.random(#M)]
			rv_fill(d, C)
			d.left = C.minutes * 60  -- set 105: rv_fill sets left to a crew's head count, so he moved on at once
			RV.dl, RV.pay, RV.why = d, nil, nil
			dl_save()
			api.log(TAG .. string.format("dealer: %s at %.1f %.1f %.1f, %d m off", d.name, x, y, z, far))
			local with = d.men == 0 and "on his own" or d.men == 1 and "with one of his gang, armed" or "with 2 of his gang, armed"
			api.log(TAG .. string.format("dealer: %d men, %s, %s", d.men, d.brave and "a brave one" or "gives it up at gunpoint",
				d.busy and "customers come" or "no customers"))
			say(string.format("The tip: %s, a %s dealer, works %d m %s of here, the brick on your map, %s. Put a gun on him: most give it up, some draw. Or drop him and take it off him. He won't work that spot for long.",
				d.name, CONFIG.rival.gangs[d.gang].name, math.floor(far / 10 + 0.5) * 10, compass(x - RV.x, y - RV.y), with, C.minutes))
		elseif p.tries <= 0 then
			local w = RV.why or { 0, 0, 0, 0 }
			api.log(TAG .. string.format("dealer tip: no spot (no ground %d, inside %d, too near or far %d, by your corners %d)", w[1], w[2], w[3], w[4]))
			RV.pay, RV.why = nil, nil
			pcall(vise.events.emit, "drug_aside", tostring(C.tip))
			say("Nobody is dealing around here right now. Your $" .. C.tip .. " comes back.")
		end
	end
	RV.tip = false
end

-- Once a second while you have a tip.
local function dl_step()
	local C, d = CONFIG.dealer, RV.dl
	if d == nil then
		return
	end
	d.d = math.sqrt((d.x - RV.x) ^ 2 + (d.y - RV.y) ^ 2)
	d.left -= 1
	if d.made and down(0xC1) then
		local what = rv_give(d, 1)
		local bt, bd = nil, 300 ^ 2      -- set 191: your pull on his gang's block nearest him
		for _, t in T.list do
			local e = (t.x - d.x) ^ 2 + (t.y - d.y) ^ 2
			if t.gang ~= 0 and t.gang == d.gang and not t.void and e < bd then
				bt, bd = t, e
			end
		end
		if bt then
			t_pull(bt, CONFIG.turf.control.rob)
		end
		dl_gone("You took " .. table.concat(what, ", ") .. " off " .. d.name .. ".")
	elseif d.left <= 0 and d.d > C.range + 60 then
		dl_gone(d.name .. ", the dealer you had a tip on, has moved on.")
	elseif d.d < C.range then
		if not d.made or RV.n % 15 == 7 then
			d.made = true
			local G = CONFIG.rival.gangs[d.gang or 0]
			local M = G and G.models or C.models
			local k = math.floor(math.abs(d.x) * 7 + math.abs(d.y) * 13)
			api.log(ASK .. string.format("CUST I %.2f %.2f %.2f %d %s 2 %d %d %s %s", d.x, d.y, d.z + 1, k % 360, d.model,
				d.brave and 1 or 0, G and (d.men or C.men or 0) or 0, M[k % #M + 1], M[(k + 1) % #M + 1]))
		end
		if down(0xC2) and not d.hot then
			d.hot = true
			local G = CONFIG.rival.gangs[d.gang or 0]
			say(G and (d.name .. " and his " .. G.name .. " boys open fire on you.") or (d.name .. " is not giving it up: he draws on you."))
		end
	elseif d.made and d.d > C.range + 60 then
		d.made, d.hot, d.cust_n = false, false, nil
		api.log(ASK .. "CUST F")
	end
	if RV.dl ~= nil and RV.n % 10 == 3 then
		dl_save()
	end
end

-- ---- The app's rows (page TURF WARS; drug_plug.luau puts them on the page) ----------------------
-- "#name:number:kind:word": kind 1 dollars, 2 metres, 3 days greyed, 0 dollars greyed; picking
-- one sends "p|word". Set 191: a block's row shows your pull on it; the gang whose block is
-- nearest has a tax row (what you owe), a supply row (what its order pays) and its truce row.
local function t_rows()
	local C, G = CONFIG.turf, CONFIG.gang
	local rows = ""
	local info = RV.info
	RV.info = nil
	if W then
		local t = W.t
		rows ..= "|#" .. string.sub("War " .. t.name, 1, 19) .. ", " .. w_left() .. " left:" .. math.floor(t.d) // 10 * 10 .. ":2:ty"
		if info == 25 then
			say(string.format("A shootout for %s. Stay on the block till they break.", t.name, w_left()))
		end
	end
	local n, names = t_mine()
	local today = 0
	for _, t in T.list do
		today += t.gang == 0 and (t.today or 0) or 0
	end
	rows ..= "|#Your turf, " .. n .. " of " .. #T.list .. ":" .. today .. ":1:tz"
	if info == 26 then
		say(n == 0 and "You hold no block yet. Gang blocks are the red squares on your map. The slow way: put a corner crew on one and sell there, and day by day the block tips your way. The fast way: shoot it out with their men, and live with the police and the payback."
			or string.format("You hold %s. Your people sell more there and so do you: $%d extra so far today. A block only pays when product moves.",
				table.concat(names, ", "), today))
	end
	-- the gangs' blocks nearest you, a row each (picking one says more)
	local order = {}
	for _, t in T.list do
		if t.gang ~= 0 and not t.void then
			table.insert(order, t)
		end
	end
	table.sort(order, function(a, b)
		return a.d < b.d
	end)
	RV.rowmap = {}
	for k = 1, math.min(5, #order) do
		local t = order[k]
		RV.rowmap[k] = t
		rows ..= "|#" .. string.sub(t.name .. (t.c >= 1 and (" " .. math.floor(t.c) .. "%") or "") .. ", " .. sname(CONFIG.rival.gangs[t.gang]), 1, 28)
			.. ":" .. math.floor(t.d) // 10 * 10 .. ":2:t" .. string.char(96 + k)
	end
	if info and info <= 24 and RV.rowmap[info] then
		local t = RV.rowmap[info]
		say(string.format("%s is %s turf, %s of you, a red square on your map. %s", t.name, gname(t.gang), far_words(t),
			g_leave(t.gang) and "You sell there with their leave, so the block stays theirs."
			or "Every sale you and your corner crews make there, and every man of theirs put down, tips it your way. Leave it alone and it slips back. Tip it all the way and the block is yours."))
	end
	local near = order[1] and order[1].gang or nil
	for g, s in GS do
		local cfg = CONFIG.rival.gangs[g]
		if cfg and s.h == 1 and g <= 8 and t_held(g) > 0 then
			local letter = string.char(96 + g)
			if g == near then       -- the gang next to you: its tax and what it would buy
				rows ..= "|#" .. sname(cfg) .. " tax " .. G.tax .. "%, " .. (s.p == 1 and "on" or "off") .. ":" .. s.owe .. ":1:zt" .. letter
				if s.o or sup_open() then
					rows ..= "|#" .. string.sub(s.o and (sname(cfg) .. " " .. s.o.n .. "g " .. CONFIG.rival.drug_names[s.o.i]) or ("Supply " .. sname(cfg)), 1, 28)
						.. ":" .. (s.o and s.o.pay or 0) .. ":1:zs" .. letter
				else            -- set 195: not at your level yet (a greyed row, like the corners')
					rows ..= "|#" .. string.sub(RV.RW and RV.RW.supply_row or "Supply at " .. sup_level(), 1, 28) .. ":0:0:none"
				end
			end
			if g == near or s.a >= G.angry or s.t > 0 then     -- set 101: a truce row
				rows ..= "|#" .. sname(cfg) .. " truce" .. (s.t < 1 and s.a >= G.angry and "!" or "")
					.. ":" .. (s.t > 0 and s.t .. ":3:g" or G.truce .. ":1:g") .. letter
			end
		end
	end
	rows ..= RV.po and RV.po.row or ""      -- set 237 (poach): the man who undercuts you, once you have heard of him
	if type(CONFIG.dealer) == "table" and down(0xB9) and RV.dl == nil and RV.pay == nil then
		rows ..= "|Buy a tip on a dealer:" .. CONFIG.dealer.tip .. ":1:tip"
	end
	if rows ~= RV.rows or RV.n % 10 == 0 then
		RV.rows = rows
		pcall(vise.events.emit, "drug_rival", rows)
	end
end


-- ---- Set 193: a gang's leader -------------------------------------------------------------------
-- drug-inv.asi 0.56.0: key 0xE7 asked every tick lets its prompt show on the gang's men, and is
-- down once when you press on a man not asked before; 0xE2: on one asked already; 0xE1: on the
-- leader, whose place "CUST l <place>" names (0: none of the men here). "ROUT 4": the route.
local VK_BUY = 0xED
local VK_ASK, VK_AGAIN, VK_BOSS = 0xE7, 0xE2, 0xE1
local LD = {}       -- a gang: { n = men asked, need = men to ask, b = the block he was found on (0: not found) }
local LS = { on = false, key = {}, quiet = 0, sent = nil, mark = nil }
do
	local ok, text = pcall(api.load, "gleaders")
	local g = 0
	for n, need, b in string.gmatch(ok and type(text) == "string" and text or "", "(%d+),(%d+),(%d+)") do
		g += 1
		LD[g] = { n = tonumber(n), need = tonumber(need), b = tonumber(b) }
	end
	for i = g + 1, #CONFIG.rival.gangs do
		LD[i] = { n = 0, need = math.random(CONFIG.leader.asks[1], CONFIG.leader.asks[2]), b = 0 }
	end
end
local function lead_save()
	local p = {}
	for g, l in LD do
		p[g] = l.n .. "," .. l.need .. "," .. l.b
	end
	pcall(api.save, "gleaders", table.concat(p, ";"))
end
-- The block a gang's leader is on: its first, in the map's order.
local function lead_home(g)
	for i, t in T.list do
		if t.gang == g and not t.void then
			return t, i
		end
	end
	return nil, 0
end
local function lead_blip(m)
	local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
		DM_ok and DMAP.style("leader", "blip_style_objective") or vise.joaat("blip_style_objective"), m.t.hx, m.t.hy, m.t.hz + 1)      -- (set 196c: a crown)
	m.blip = ok and type(id) == "number" and id ~= 0 and id or nil
	return m.blip
end
-- The marker on a leader and the route to him (t nil: both off). One leader at a time.
local function lead_mark(t, g)
	local m = LS.mark
	if m and m.t ~= t then
		if m.blip then
			local b = buffer.create(4)
			buffer.writei32(b, 0, m.blip)
			pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
			if buffer.readi32(b, 0) ~= 0 then
				api.log(ASK .. "UNBL " .. m.blip)
			end
		end
		api.log(ASK .. "ROUT 4 off")
		LS.mark = nil
	end
	if t and LS.mark == nil then
		LS.mark = { t = t, g = g, route = (t.hx - RV.x) ^ 2 + (t.hy - RV.y) ^ 2 >= CONFIG.leader.near ^ 2 }
		local id = lead_blip(LS.mark)
		if LS.mark.route then
			api.log(string.format("%sROUT 4 %.2f %.2f %.2f", ASK, t.hx, t.hy, t.hz))
		end
		api.log(TAG .. "leader: marker " .. tostring(id) .. " on " .. t.name .. (LS.mark.route and ", GPS route on" or ""))
	end
end
-- Every tick: the plugin's prompt is asked for, and its presses are kept for lead_step.
local function lead_keys()
	local t = T.at
	if not LS.on or t == nil or t.gang == 0 or not t.made or W or F or RV.hold then
		return
	end
	if down(VK_ASK) then
		LS.key[1] = true
	end
	if down(VK_AGAIN) then
		LS.key[2] = true
	end
	if down(VK_BOSS) then
		LS.key[3] = true
	end
end
-- Once a second.
local function lead_step()
	local L = CONFIG.leader
	LS.on = type(L) == "table" and L.on == true and down(VK_BUY)
	if not LS.on or #T.list == 0 then
		return
	end
	-- his block fell: he is somewhere else, and what you knew is old
	for g, l in LD do
		if l.b ~= 0 then
			local _, i = lead_home(g)
			if i ~= l.b then
				l.b, l.n, l.need = 0, 0, math.random(L.asks[1], L.asks[2])
				lead_save()
				if LS.mark and LS.mark.g == g then
					lead_mark(nil)
				end
			end
		end
	end
	-- the plugin: which of the men here is the leader, once you know of him
	local t = T.at
	local boss = 0
	if t and t.gang ~= 0 and t.made and LD[t.gang] and LD[t.gang].b ~= 0 and lead_home(t.gang) == t then
		boss = place(1)
	end
	if t == nil or not t.made then
		LS.sent = nil
	elseif LS.sent ~= boss or RV.n % 10 == 3 then
		LS.sent = boss
		api.log(ASK .. "CUST l " .. boss)
	end
	local m = LS.mark
	if m and m.route and (m.t.hx - RV.x) ^ 2 + (m.t.hy - RV.y) ^ 2 < L.near ^ 2 then
		m.route = false             -- you are there: the marker shows him
		api.log(ASK .. "ROUT 4 off")
	end
	if m and m.blip and RV.n % 10 == 6 then
		local ok, there = blip_there(m.blip)
		if ok and there ~= true then        -- the game dropped it (it does when you die)
			lead_blip(m)
		end
	end
	local k = LS.key
	LS.key = {}
	-- the app's Supply row: the deal is made with the leader, in person
	if RV.sup and GS[RV.sup] and LD[RV.sup] and not GS[RV.sup].o then
		local g = RV.sup
		local home = lead_home(g)
		RV.sup = nil
		if not sup_open() then          -- set 195
			local need, at, you = sup_level()
			say(RV.RW and string.format(RV.RW.supply, gname(g)) or string.format("The %s don't buy from small-time. Move more weight and they'll know your name.", gname(g), need, at, you))
		elseif home == nil then
			say("The " .. gname(g) .. " hold no block: there is nobody to talk to.")
		elseif LD[g].b == 0 then
			local near = g_block(g) or home
			say(string.format("The %s take no weight from a stranger. Find who runs them: ask their men on a block of theirs (nearest: %s, %s). Lock on to one and press Triangle.",
				gname(g), near.name, far_words(near)))
		else
			lead_mark(home, g)
			say(string.format("%s runs the %s. He is on %s, %s: on your map and GPS. Lock on to him and press Triangle to talk business.",
				L.names[g] or "The boss", gname(g), home.name, far_words(home)))
		end
	end
	if t == nil or t.gang == 0 or tick < LS.quiet or not (k[1] or k[2] or k[3]) then
		return
	end
	local g = t.gang
	local s, l = GS[g], LD[g]
	if s == nil or l == nil then
		return
	end
	local name = L.names[g] or "The boss"
	LS.quiet = tick + 2 * TPS           -- one press counts once
	if not sup_open() and not s.o then      -- set 195: nobody takes you to the boss yet, and he has no time for you
		local need, at, you = sup_level()
		say(string.format(RV.RW and RV.RW.supply_boss or "%s The %s only buy from somebody moving real weight. Till then you pay them to work their blocks.",
			k[3] and boss ~= 0 and "\"Come back when you move real weight.\"" or "\"The boss don't meet corner boys.\"", gname(g), need, at, you))
	elseif k[3] and boss ~= 0 then
		if LS.mark and LS.mark.g == g then
			lead_mark(nil)
		end
		RV.sup = g                      -- deal_step, next, makes the deal or says why not
		api.log(TAG .. "leader: you talk business with " .. name .. " of the " .. gname(g))
	elseif k[1] or k[3] then
		if s.a >= CONFIG.gang.angry then
			say("\"Walk.\" The " .. gname(g) .. " have nothing to say to you. Buy a truce first.")
		elseif l.b ~= 0 then
			local home = lead_home(g)
			lead_mark(home, g)
			say(string.format("\"You know where he is.\" %s is on %s", name, home == t and "this block: the marker is on him."
				or (home.name .. ", " .. far_words(home) .. ": on your map and GPS.")))
		else
			l.n += 1
			if l.n >= l.need then
				local home, i = lead_home(g)
				l.b = i
				lead_mark(home, g)
				say(string.format("\"%s. He runs the %s.\" %s Lock on to him and press Triangle to talk business.", name, gname(g),
					home == t and "He nods across the block: the marker is on him."
					or string.format("He is on %s, %s: on your map and GPS.", home.name, far_words(home))))
				api.log(TAG .. "leader: " .. name .. " of the " .. gname(g) .. " found after " .. l.n .. " men asked")
			else
				say(L.lines[(l.n - 1) % #L.lines + 1] .. " Ask another of them.")
			end
			lead_save()
		end
	else
		say("He gave you his answer. Ask another of them.")
	end
end

-- ---- Set 193: deals you can watch ---------------------------------------------------------------
-- drug-inv.asi 0.56.0 (key 0xED): "CUST b <buyer place 1-6> <x> <y> <z> <heading> <model> <r a
-- gang's man | k one of yours | s a street seller | n nobody: he is a seller> <his place>";
-- "CUST b 0": they all walk off. The plugin walks him up, plays the hand-over on both and
-- sends him off; it lets them all go when the gang's men turn on you.
local DL = { next = 0, used = {}, slot = {}, at = false, s2 = nil }
local function outdoors(x, y, z)
	local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	return not (type(inside) == "number" and inside ~= 0)
end
-- FORK CHANGE: off the road, with a few metres to spare
function DL.off_road(x, y, z)
	for _, o in { { 0, 0 }, { 3.5, 0 }, { -3.5, 0 }, { 0, 3.5 }, { 0, -3.5 } } do
		local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x + o[1], y + o[2], z)
		if ok and road == true then
			return false
		end
	end
	return true
end
-- FORK CHANGE: a wall between the camera and this point? The map only: not cars or people.
DL.hit, DL.v1, DL.v2, DL.ent = buffer.create(8), buffer.create(32), buffer.create(32), buffer.create(32)
function DL.walled(cx, cy, cz, x, y, z)
	local ok, id = pcall(N, "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,u32,h,u32->i32",
		cx, cy, cz, x, y, z, 1, string.rep("\0", 16), 0)
	if not ok or type(id) ~= "number" or id == 0 then
		return false
	end
	buffer.writei32(DL.hit, 0, 0)
	local ok2, st = pcall(N, "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, DL.hit, DL.v1, DL.v2, DL.ent, false)
	return ok2 and st == 2 and buffer.readi32(DL.hit, 0) ~= 0
end
-- FORK CHANGE: out of your sight: well outside the picture, or behind a wall. Not known: taken as seen.
function DL.unseen(x, y, z)
	local ok, cx, cy, cz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
	local ok2, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if not (ok and ok2 and type(cx) == "number" and type(cy) == "number" and type(cz) == "number" and type(rz) == "number") then
		return false
	end
	if math.abs(rz) > 6.4 then
		rz = math.rad(rz)
	end
	local dx, dy = x - cx, y - cy
	local d = math.sqrt(dx * dx + dy * dy)
	if d > 1 and (dx * -math.sin(rz) + dy * math.cos(rz)) / d < 0.26 then      -- more than 75 degrees off to the side
		return true
	end
	return DL.walled(cx, cy, cz, x, y, z + 0.6) and DL.walled(cx, cy, cz, x, y, z + 1.8)
end
-- Where a buyer turns up for someone at x, y, z who faces `face` (clockwise from north; nil: any).
local function buyer_from(x, y, z, face)
	local D = CONFIG.deals
	for try = 1, 8 do
		local a = math.rad((face or math.random(0, 359)) + (try == 1 and 0 or math.random(-80, 80)))
		local d = D.from[1] + math.random() * (D.from[2] - D.from[1])
		local bx, by, bz = ground(x + math.sin(a) * d, y + math.cos(a) * d, z, 8.0)
		if bx and (bx - RV.x) ^ 2 + (by - RV.y) ^ 2 > D.clear ^ 2 and (bx - x) ^ 2 + (by - y) ^ 2 > 12 ^ 2 and outdoors(bx, by, bz)
			and DL.off_road(bx, by, bz) and DL.unseen(bx, by, bz) then
			return bx, by, bz
		end
	end
	return nil
end
local function toward(fx, fy, tx, ty)       -- the game's heading from one place to another
	return math.floor(math.deg(math.atan2(-(tx - fx), ty - fy))) % 360
end
-- Once a second.
local function deals_step()
	local D = CONFIG.deals
	if type(D) ~= "table" or not D.on or not down(VK_BUY) then
		return
	end
	-- Set 197 ("when you see him he might be dealing with a customer"): the dealer a tip led you
	-- to. While he stands there in peace a customer walks up to him now and then ("CUST b 4 ... d
	-- 0", plugin 0.58.0), buys and walks off; the first one turns up close by.
	local d, C = RV.dl, CONFIG.dealer
	if d and d.made and d.busy and not d.hot and type(C) == "table" and tick >= (d.cust or 0) and (DL.slot[4] or 0) <= tick
		and not down(0xC1) and not down(0xC2) then
		d.cust = tick + 3 * TPS
		local h = math.floor(math.abs(d.x) * 7 + math.abs(d.y) * 13) % 360       -- the heading he was made with
		local bx, by, bz
		if not d.cust_n then
			for try = 1, 6 do
				local a = math.rad((360 - h) % 360 + (try == 1 and 0 or math.random(-70, 70)))
				local far = C.cust_near[1] + math.random() * (C.cust_near[2] - C.cust_near[1])
				local gx, gy, gz = ground(d.x + math.sin(a) * far, d.y + math.cos(a) * far, d.z, 8.0)
				if bx == nil and gx and (gx - RV.x) ^ 2 + (gy - RV.y) ^ 2 > D.clear ^ 2 and outdoors(gx, gy, gz) then
					bx, by, bz = gx, gy, gz
				end
			end
		else
			bx, by, bz = buyer_from(d.x, d.y, d.z, (360 - h) % 360)
		end
		if bx then
			d.cust_n = (d.cust_n or 0) + 1
			d.cust = tick + math.random(C.cust_every[1], C.cust_every[2]) * TPS
			DL.slot[4] = d.cust
			api.log(string.format("%sCUST b 4 %.2f %.2f %.2f %d %s d 0", ASK, bx, by, bz + 1, toward(bx, by, d.x, d.y),
				D.buyers[math.random(#D.buyers)]))
			if d.cust_n == 1 then
				api.log(TAG .. "dealer: a customer walks up to him (the others follow without a line)")
			end
		end
	end
	-- other men about, or none: the buyers of the last lot go
	local where = T.at or T.homies or false
	if DL.at ~= where then
		if DL.at then
			api.log(ASK .. "CUST b 0")
		end
		DL.at, DL.used, DL.s2, DL.c = where, {}, nil, nil
		DL.next = tick + (where and 8 or math.random(D.street[1], D.street[2]) // 2) * TPS
	end
	if W or F or RV.hold or RV.drive or down(0xD4) or down(VK_FISTS) then
		return
	end
	if DL.s2 and tick >= DL.s2.t then          -- a street deal's buyer, a moment after his seller
		-- FORK CHANGE: his place is looked for now, out of your sight as you look now; none for a minute: he does not come
		local q = DL.s2
		local bx, by, bz = buyer_from(q.x, q.y, q.z, q.face)
		if bx then
			api.log(string.format("%sCUST b 6 %.2f %.2f %.2f %d %s s 5", ASK, bx, by, bz + 1, toward(bx, by, q.x, q.y),
				D.buyers[math.random(#D.buyers)]))
			DL.s2 = nil
		elseif tick > q.till then
			api.log(TAG .. "deals: no place out of your sight for the buyer: he does not come")
			DL.s2 = nil
		else
			q.t = tick + TPS
		end
	end
	if tick < DL.next then
		return
	end
	local t = T.at
	local men, kind = nil, nil
	if t and t.gang ~= 0 and t.men and t.made then
		men, kind = t.men, "r"
	elseif T.homies and T.homies.men then
		men, kind = T.homies.men, "k"
	end
	if men then
		DL.next = tick + math.random(D.every[1], D.every[2]) * TPS
		local n = nil
		for i = 1, 4 do
			if n == nil and (DL.slot[i] or 0) <= tick then
				n = i
			end
		end
		local pick, pk, count = nil, nil, 0
		for k, m in men do
			if (kind == "r" and m.deal or kind == "k" and k <= CONFIG.turf.homies) and (DL.used[k] or 0) <= tick
				and (m[1] - RV.x) ^ 2 + (m[2] - RV.y) ^ 2 < D.reach ^ 2 then
				count += 1
				if math.random(count) == 1 then
					pick, pk = m, k
				end
			end
		end
		if n == nil or pick == nil then
			return
		end
		local bx, by, bz = buyer_from(pick[1], pick[2], pick[3] - 1, pick.face)
		if bx == nil then
			return
		end
		DL.used[pk], DL.slot[n] = tick + D.again * TPS, tick + D.again * TPS
		api.log(string.format("%sCUST b %d %.2f %.2f %.2f %d %s %s %d", ASK, n, bx, by, bz + 1, toward(bx, by, pick[1], pick[2]),
			D.buyers[math.random(#D.buyers)], kind, kind == "r" and place(pk) or 24 + pk))
		if not DL.said then
			DL.said = true
			api.log(TAG .. "deals: a buyer for " .. (kind == "r" and "a gang's man on " .. t.name or "one of your men") .. " (the others follow without a line)")
		end
	elseif T.here == nil and where == false then
		-- off the blocks: a seller of the nearest gang and his buyer meet near you
		DL.next = tick + 10 * TPS
		if (DL.slot[5] or 0) > tick then
			return
		end
		local near = nil
		for _, b in T.list do
			if b.gang ~= 0 and not b.void and b.d and (near == nil or b.d < near.d) then
				near = b
			end
		end
		-- FORK CHANGE: the gang that runs this place in the game (lib\drug_area.luau); the nearest block's only without it
		if DL.area == nil then
			local ok, m = pcall(require, "drug_area")
			DL.area = ok and type(m) == "table" and type(m.gang_number) == "function" and m or false
			if not DL.area then
				api.log(TAG .. "deals: scripts\\lib\\drug_area.luau did not load: " .. tostring(m))
			end
		end
		local gang, why = near and near.gang, "nearest block"
		if DL.area then
			local g, w = DL.area.gang_number(RV.x, RV.y, CONFIG.rival.gangs)
			if g then
				gang, why = g, w
			end
		end
		if gang == nil then
			return
		end
		-- FORK CHANGE: a place a second is weighed until one is quiet enough (it was the first one, on a road or not)
		DL.next = tick + TPS
		local c = DL.c or { n = 0, tries = 0 }
		DL.c = c
		c.tries += 1
		local a = math.random() * 2 * math.pi
		local d = D.street_at[1] + math.random() * (D.street_at[2] - D.street_at[1])
		local sx, sy, sz = ground(RV.x + math.sin(a) * d, RV.y + math.cos(a) * d, RV.z, 12.0)
		if sx and (sx - RV.x) ^ 2 + (sy - RV.y) ^ 2 >= 25 ^ 2 and outdoors(sx, sy, sz) and DL.off_road(sx, sy, sz) then
			local v, sides, _, alley = 4, 2, 0, false
			if DL.spot == nil then
				local ok, m = pcall(require, "drug_spot")
				DL.spot = ok and type(m) == "table" and type(m.score) == "function" and m or false
			end
			if DL.spot then
				v, sides, _, alley = DL.spot.score(sx, sy, sz)
			end
			if v and v >= D.quiet_min then
				c.n += 1
				if c.best == nil or v > c.best.v then
					c.best = { x = sx, y = sy, z = sz, v = v, what = alley and "in an alley" or sides .. " of 8 sides closed in" }
				end
			end
		end
		local b = c.best
		if b == nil or (b.v < 8 and c.n < D.quiet and c.tries < 25) then
			if c.tries >= 25 then
				DL.c, DL.next = nil, tick + 45 * TPS      -- nothing quiet around here: another time
			end
			return
		end
		local far = (b.x - RV.x) ^ 2 + (b.y - RV.y) ^ 2
		if far < 25 ^ 2 or far > (D.street_at[2] + 15) ^ 2 or not DL.unseen(b.x, b.y, b.z) then
			c.waits = (c.waits or 0) + 1
			if far < 25 ^ 2 or far > (D.street_at[2] + 15) ^ 2 or c.waits >= 6 then
				DL.c = { n = 0, tries = c.tries < 25 and c.tries or 0 }      -- in your sight, or left behind: look again
				if c.tries >= 25 then
					DL.next = tick + 45 * TPS
				end
			end
			return
		end
		DL.c = nil
		sx, sy, sz = b.x, b.y, b.z
		local face = math.random(0, 359)
		local models = rv_gang({ gang = gang }).models
		api.log(string.format("%sCUST b 5 %.2f %.2f %.2f %d %s n 0", ASK, sx, sy, sz + 1, (360 - face) % 360, models[math.random(#models)]))
		DL.s2 = { t = tick + 3 * TPS, till = tick + 60 * TPS, x = sx, y = sy, z = sz, face = face }
		DL.slot[5] = tick + 150 * TPS
		DL.next = tick + math.random(D.street[1], D.street[2]) * TPS
		api.log(TAG .. string.format("deals: a street deal near you, a %s seller (%s) at %.0f %.0f, %s, %.0f m from you, out of sight", gname(gang), why, sx, sy, b.what, math.sqrt(far)))
	end
end

local function main_step()
	if tick % TPS ~= 17 or tick < 130 then
		return
	end
	RV.n += 1
	if not down(0xD3) then
		if RV.n == 3 then
			api.log(TAG .. "gang wars need drug-inv.asi (in place after a game restart): none for now")
		end
		return
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not api.valid(ped) then
		return
	end
	local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not ok2 or type(x) == "nil" or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or (x == 0 and y == 0) then
		return
	end
	RV.x, RV.y, RV.z = x, y, z
	if RV.rows == nil then
		pcall(vise.events.emit, "drug_rival", "?")      -- drug_plug.luau says where your corners are
	end
	t_step(ped)
	t_rings()
	if type(CONFIG.dealer) == "table" and down(0xB9) then
		dl_buy(ped)
		dl_step()
		rv_marks({ RV.dl })
	end
	if RV.po then RV.po.step(ped) end      -- set 237 (poach)
	if DM_ok and DMAP.mission() then       -- set 196: a story mission: payback and drive-bys wait
		local later = tick + 2 * 60 * TPS
		if RV.hnext ~= nil and RV.hnext < later then
			RV.hnext = later
		end
		if RV.dnext ~= nil and RV.dnext < later then
			RV.dnext = later
		end
	end
	notes_step()        -- set 191
	sales_step()
	hold_step(ped)
	lead_step()         -- set 193
	deal_step(ped)
	hit_step()
	deals_step()        -- set 193
	gs_day()
	gs_pay(ped)
	gs_drive()
	if T.csave and RV.n % 10 == 4 then
		T.csave = false
		t_save()
	end
	t_rows()
end

-- Once a tick, from drug_dropoff.luau; and when it unloads: the markers go (the game would keep them).
-- FORK ADDITION: the game's own gang people on a gang's block (CONFIG.turf.factions). A few are looked at each tick.
local OWN = { list = nil, pos = 0, at = 0, seen = {}, n = 0, t = nil, me = nil }
local function own_look(h)
	local t = OWN.t
	if OWN.seen[h] or h == OWN.me or not api.valid(h) then
		return
	end
	local ok, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h,b->b", h, false)
	if not ok or dead ~= true then
		return
	end
	if OWN.n > 3000 then
		OWN.seen, OWN.n = {}, 0
	end
	OWN.seen[h], OWN.n = true, OWN.n + 1      -- a body is looked at once
	local okf, fac = pcall(N, "ENTITY::_GET_ENTITY_FACTION", "h->u32", h)
	if not okf or type(fac) ~= "number" or bit32.band(fac, 0xFFFFFFFF) ~= CONFIG.turf.factions[t.gang] then
		return
	end
	local okm, mine = pcall(N, "ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)      -- the mod's own men are counted by the plugin
	local okk, killer = pcall(N, "PED::GET_PED_SOURCE_OF_DEATH", "h->h", h)
	local okc, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if (okm and mine == true) or not okk or killer ~= OWN.me or not okc or type(x) ~= "number" or type(y) ~= "number"
		or math.abs(x - t.x) > t.s / 2 + CONFIG.turf.out or math.abs(y - t.y) > t.s / 2 + CONFIG.turf.out then
		return
	end
	gs_kill(t.gang, 1)
	pcall(vise.events.emit, "drug_heat", "add|" .. CONFIG.gang.kill_heat .. "|a gang's men put down")
	if t.gang ~= 0 then
		t_pull(t, CONFIG.turf.control.kill)
	end
	if F and F.t == t then
		F.kills += 1
	end
	api.log(TAG .. "one of the game's own " .. gname(t.gang) .. " put down on " .. t.name .. ": counted like one of the block's men")
end
local function own_step()
	local fs = CONFIG.turf.factions
	if fs == nil then
		return
	end
	if OWN.list then
		for _ = 1, 15 do
			OWN.pos += 1
			local h = OWN.list[OWN.pos]
			if h == nil then
				OWN.list = nil
				return
			end
			own_look(h)
		end
	elseif tick >= OWN.at then
		OWN.at = tick + math.floor(CONFIG.turf.own_every * TPS)
		OWN.t = nil
		for _, t in T.list do
			if t.gang ~= 0 and fs[t.gang] and not t.void and math.abs(RV.x - t.x) <= t.s / 2 + 30 and math.abs(RV.y - t.y) <= t.s / 2 + 30 then
				OWN.t = t
			end
		end
		if OWN.t == nil then
			return
		end
		local okp, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		local okn, n = pcall(N, "VISE::_POOL_SNAPSHOT", "i32->i32", 0)
		if not okp or not okn or type(n) ~= "number" then
			return
		end
		OWN.me, OWN.list, OWN.pos = me, {}, 0
		for i = 0, math.min(n, 600) - 1 do
			local okh, h = pcall(N, "VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i)
			if okh and type(h) == "string" and #h == 16 and not OWN.seen[h] then
				table.insert(OWN.list, h)
			end
		end
	end
end
-- FORK ADDITION: where the gangs' blocks are, for scripts that pick a place (a phone meet): every few seconds
-- "drug_turf_blocks" "x|y|side|leave|gang;..." of the blocks that are a gang's (leave 1: you sell there with their leave; gang: its name).
local function blocks_tell()
	local rows = {}
	for _, t in T.list do
		if t.gang ~= 0 and not t.void then
			table.insert(rows, string.format("%d|%d|%d|%d|%s", t.x, t.y, t.s, g_leave(t.gang) and 1 or 0, (string.gsub(gname(t.gang), "[|;]", " "))))
		end
	end
	pcall(vise.events.emit, "drug_turf_blocks", table.concat(rows, ";"))
end

local function step()
	if not CONFIG.enabled then
		return
	end
	tick += 1
	if tick % (5 * TPS) == 31 then
		pcall(blocks_tell)
	end
	local oko, oerr = pcall(own_step)
	if not oko and not OWN.failed then
		OWN.failed, CONFIG.turf.factions = true, nil
		api.log(TAG .. "the game's own gang people are not counted: " .. string.sub(tostring(oerr), 1, 120))
	end
	if tick == 120 then
		api.log(ASK .. "CUST Z")       -- a gang's crew left standing by an earlier load
		api.log(ASK .. "CUST F")       -- and a dealer
		homies_off()
	end
	main_step()
	lead_keys()         -- set 193
	if tick % TPS ~= 17 then        -- (not in the tick the once-a-second work writes its own lines)
		queue_step()
	end
end

local function unload()
	lead_mark(nil)
	if RV.dl then
		rv_mark(RV.dl, false)
	end
	if W then
		api.log(ASK .. "CUST A 0")
	end
end

return { step = step, unload = unload }
end
