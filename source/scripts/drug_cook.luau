-- VICEHUSTLING, script set 133: cooking at your kitchens, with the cook gear.
--
-- Set 132 ("remove trap houses instead just use kitchens placed to cook"): there are no trap
-- houses any more. You cook at any kitchen of yours (a stove you marked). At the stove, the
-- kitchen's list has a row "Cook". It opens this script's list: one row a recipe, "Where is
-- the Cook?", "What I have" and "Set up the gear".
--   The Cook       (set 133, "a npc who sells supplies from the back of his van ... add a
--                  waypoint for this npc and call him the cook") sells everything on the
--                  supplies list. He stands at CONFIG.seller.home with his van behind him,
--                  its back open; his marker (a lab icon, set 140) is always on the map,
--                  and "Where is the Cook?" puts a route to him on the satnav (never your own
--                  map waypoint). With him: lock on (hold the left trigger) and press Triangle
--                  / Y, as with the Plug; his list opens. His body, van, prompt and route are
--                  the helper plugin's (drug-inv.asi 0.42.0); with an older plugin there is no
--                  Cook and the kitchen's row is "Buy supplies" as before.
--   Crack          (set 129) is cooked from 28 g of the Cocaine on you and a Baking soda: 28 g (set 215: one to one; 7 g made 56 g before).
--   The cook gear  (set 132) a Pill press, Lab glass and a Crack pot: the game's own lab props.
--                  Each is bought once (from the Cook) and then put down at every kitchen of
--                  yours where you want it: stand at the stove and pick it on "Set up the
--                  gear". Set 133 ("pressing place item places the item where your mouse is
--                  facing like fallout 4 settlement building"): the piece then goes where you
--                  look, on the floor you stand on, and follows your view until you press X / A
--                  (Space) to put it down; O / B takes it back. A cross in the middle of the
--                  screen is green where it can stand. Then ("the appliance needs to place
--                  directly infront of where the player is standing"): the piece stands a step
--                  in front of you and goes with you as you walk and turn, until you put it
--                  down; the view no longer moves it (CONFIG.place_look brings that back, with
--                  the cross). (The helper plugin makes the prop, and
--                  makes it again whenever you come back.) Set 133 ("once you place an item you
--                  hold triangle which is prompted on the thing you placed to use it in order
--                  to craft the thing that it crafts"): a piece that stands has the game's own
--                  Triangle / Y prompt on it ("Use Pill press"), the kind the stove has. Used,
--                  the piece makes what it makes: the glass Acid, the pot Crack; the press
--                  makes two things, so it asks which. MDMA and Percocets are made at the press,
--                  Acid at the glass, Crack at the pot; the rest at the stove itself. Pick the
--                  recipe at the stove; if you are not at its piece the cook starts when you
--                  get there. You work at it (the press has the game's own animation for it).
--                  Set 133 ("remove the tray"): nothing is put out beside it any more.
--   Supplies       paid with the cash you carry. A Tub of Chemicals is the game's own item
--                  and goes into your inventory; the rest the game has no items for, so the
--                  mod keeps them (they are at hand at every kitchen of yours).
--   Cook           takes the ingredients and starts the cook: a bar comes up, a marker runs
--                  along it, and you press X / A (Space on a keyboard) when it is inside the
--                  bright part. Three times: mix, heat, finish. Set 133 ("the cooking minigame
--                  doesnt work"): the marker runs on real time now (the game's own clock, or
--                  the time VISE gives each tick). It used to move a fixed step every tick,
--                  which at a high frame rate was far too fast to hit.
--   The result     goes into the stash on you. Three good presses: PURE (full amount, and it
--                  sells for more: the extra is paid when you sell it). Mostly good: GOOD
--                  (full amount). Poor: LOW (half the amount). All missed: ruined, the
--                  ingredients are gone, and a ruined Crystal cook brings heat.
--   Set 136 ("there should be no minigame for cooking"): with CONFIG.minigame = false (as it
--                  is) there is no bar and nothing to press. You work at the stove or the
--                  piece for cook_seconds, then the full amount goes into the stash on you.
--                  Walking away still ruins it (and a ruined Crystal cook still brings heat).
--
-- The list is drawn by drug_dealer.luau (the game's own list: "drug_list" "7|rows", picks
-- come back on "drug_cook"); drug_plug.luau takes the payment ("p|cpay|<dollars>", answered on
-- "drug_cook_paid"); what is made goes to drug_dealer.luau on "drug_give". While a stage runs
-- the bar's state goes out on "drug_cook_at" ("<stage>|<marker 0..1>|<middle 0..1>"). Needs VISE 0.5.0.
--
-- Set 135 (growing weed, drug_grow.luau): the Cook's list ends with "Growing supplies" (plant
-- pots, weed seeds: a list of its own; set 138: no fertiliser), "Set up the gear" has "Put a plant pot
-- here" and "Take up a plant pot", and drug_grow.luau is told what you have ("drug_supply")
-- and says what it used ("drug_supply_use").
--
-- Edit CONFIG below and save: the file reloads live. Supplies are kept.

local CONFIG = {
	enabled = true,
	-- What you can buy. `item`: the game's own item (it goes into your inventory; if the game
	-- will not take it, the mod keeps it like the others). `once`: a tool, bought one time.
	-- Set 213 (real prices, the user: "i want it top mimick real life profit margins"): what goes
	-- into a batch costs about what it does for real, so making a drug earns far more than
	-- dealing a bought ounce: a Tub of Chemicals $60 (was 400: Crystal and MDMA at about $2 a
	-- gram), Blank sheets $10 (60), Pill powder $25 (350: under $1 a pill), Empty carts $25 (50).
	-- The Baking soda, the gear, the Plant pot and the Weed seed are as they were.
	-- Set 214 ("make the two standouts and cooking make sense aswell"): the Codeine syrup is $600
	-- and the Promethazine syrup $50 (both were $40): the codeine is the dear part of a pint for
	-- real, so a pint you mix costs $650 against the Plug's $1,000 (about $95 a set earned, $60
	-- on his). My picks.
	-- Set 215 ("i want it to be exact like real life", all four gaps picked, "all the pricing"):
	-- the Codeine syrup is $950 (a pint mixed costs the Plug's $1,000: codeine cannot be made, so
	-- mixing no longer beats buying), the Crack pot $50 (was 500: it is a pot), the Weed seed
	-- $150 (was 300: about $1 to $2 a gram grown); new: Hormone powder $140 (Steroids at about $5
	-- a vial) and, under Growing supplies, Shroom spores $50 (Shrooms at under $1 a gram).
	supplies = {
		{ key = "tub", name = "Tub of Chemicals", price = 60, item = 0x9a821808 },
		{ key = "sheets", name = "Blank sheets", price = 10 },
		{ key = "powder", name = "Pill powder", price = 25 },
		{ key = "syrup", name = "Codeine syrup", price = 950 },      -- set 170 ("lean should be made from codiene syrup and promethazine syrup"): was Cough syrup
		{ key = "soda", name = "Promethazine syrup", price = 50 },  -- set 170: was Soda ($10); the key stays so what you have keeps
		{ key = "carts", name = "Empty carts", price = 25 },
		{ key = "baking", name = "Baking soda", price = 15 },
		{ key = "press", name = "Pill press", price = 5000, once = true },
		{ key = "glass", name = "Lab glass", price = 3000, once = true },
		{ key = "pot", name = "Crack pot", price = 50, once = true },
		{ key = "raws", name = "Hormone powder", price = 140 },      -- set 215: for Steroids (last, so the rows above keep their places)
		-- Set 135, growing weed (drug_grow.luau): `grow` supplies have their own list at the
		-- Cook ("Growing supplies"), and drug_grow.luau uses them up.
		{ key = "planter", name = "Plant pot", price = 500, grow = true },
		{ key = "seed", name = "Weed seed", price = 150, grow = true },
		{ key = "spores", name = "Shroom spores", price = 50, grow = true },
		{ key = "cut", name = "Cut", price = 20, more = true },      -- set 218: for stretching (on the second list: the first is full at 12 rows)      -- set 215: for Shrooms (drug_grow.luau has no use for it)
		-- set 138: no Fertiliser any more (watering is all a plant needs)
	},
	-- The recipes: what comes out (grams; vapes for THC Vapes), what goes in (supplies by
	-- key), `at`: the piece of gear it is made at (it has to be yours and set up at the kitchen;
	-- none: the stove), grams of a drug from the stash on you, how fast the marker runs (1 =
	-- across in about a second and a half), heat when it is ruined.
	-- Set 217 (after "this is not what i meant" on set 216): the batches are those of set 215
	-- again. What a batch makes goes in as the game's items only where it fills whole ones (an
	-- item holds its game price's worth, CONFIG.items below); the rest, or all of it, goes into
	-- the stash on you as grams.
	recipes = {
		-- Set 156 ("add waiting to all the drugs ... around 5 minutes", "but crack you have to wait for
		-- 30 seconds whilst interacting"): `seconds` each; `stay`: you stay at it (walking away ruins
		-- it), else it cooks while you are away and waits at the drug lab till you come for it.
		{ drug = "Crystal", out = 28, needs = { tub = 1 }, at = "glass", speed = 1.5, heat = 15, seconds = 300 },      -- set 164: "meth should be made in the lab glass"
		{ drug = "MDMA", out = 28, needs = { tub = 1 }, at = "press", speed = 1.2, seconds = 300 },
		{ drug = "Acid", out = 112, needs = { tub = 1, sheets = 1 }, at = "glass", speed = 1.1, seconds = 300 },
		{ drug = "Percocets", out = 28, needs = { powder = 1 }, at = "press", speed = 1.0, seconds = 300 },
		{ drug = "Purple Drank", out = 8, needs = { syrup = 1, soda = 1 }, speed = 0.8, seconds = 300 },      -- set 167: one Purple Drank, 10 sets; set 215: a pint is 8 deuces of 2 oz
		{ drug = "THC Vapes", out = 15, needs = { carts = 1 }, uses = { "Weed", 28 }, speed = 1.0, each = true, seconds = 300 },
		-- Set 176z ("THERE SHOULD BE ALOT OF CRACK MADE FROM A SMALL AMOUNT OF COCAINE"): 7 g in, 56 g out (was 28 and 28).
		-- Set 214 ("make the two standouts and cooking make sense aswell", after the real prices of
		-- set 213): an ounce of Cocaine in, 36 g out: for real the weight hardly grows (the soda
		-- whipped in adds a little), and the money is in a gram of Crack selling above a gram of
		-- Cocaine. An ounce cooked clears about $2,100, the Plug's ounce of Crack $1,500, the ounce
		-- sold as powder $1,100. My pick.
		-- Set 215 ("exact like real life", "Crack 1 to 1"): 28 g out. An ounce cooked clears about
		-- $1,400 sold by the gram, a little under the Plug's ready-made ounce ($1,520).
		{ drug = "Crack", out = 28, needs = { baking = 1 }, uses = { "Cocaine", 28 }, at = "pot", speed = 1.3, heat = 10, seconds = 30, stay = true },
		-- Set 215 ("Shrooms and Steroids": two more things to make, as real dealers do). They come
		-- after `main` recipes, so they are on the first list's "More to make" row (the game's list
		-- holds 12 rows). Shrooms grow in a tub at the lab itself, Steroids are brewed at the Lab
		-- glass. Amounts and prices are my picks.
		{ drug = "Shrooms", out = 56, needs = { spores = 1 }, speed = 0.9, seconds = 300 },
		{ drug = "Steroids", out = 28, needs = { raws = 1 }, at = "glass", speed = 1.1, seconds = 300 },
	},
	-- Set 218 ("add stretching to the whole game in a realistic way", "allow stretching on the
	-- cooker and drug lab"): what can be cut once it is made, with what, and how far. For every
	-- `per` of the drug on you one of the supply goes in and `add` comes out on top (a quarter
	-- more; lean half as much again with plain Promethazine syrup). Weed, Shrooms, Acid tabs and
	-- pills cannot be cut once they are made, for real. drug_dealer.luau keeps how pure the stash
	-- is, and under `cut_floor` per cent nothing more goes in; customers notice (drug_orders.luau).
	-- Amounts, the Cut's price and the floor are my picks.
	cuts = {
		{ drug = "Cocaine", key = "cut", per = 28, add = 7, row = "Cocaine +7 g an oz (Cut)", unit = " g" },
		{ drug = "Crack", key = "baking", per = 28, add = 7, row = "Crack +7 g an oz (soda)", unit = " g" },
		{ drug = "Crystal", key = "cut", per = 28, add = 7, row = "Crystal +7 g an oz (Cut)", unit = " g" },
		{ drug = "MDMA", key = "cut", per = 28, add = 7, row = "MDMA +7 g an oz (Cut)", unit = " g" },
		{ drug = "Purple Drank", key = "soda", per = 8, add = 4, row = "Purple Drank +4 a pint", unit = " deuces" },
	},
	cut_floor = 50,
	cut_pct = {},      -- how pure each is, as drug_dealer.luau says ("drug_cut")
	main = 7,      -- set 215: this many recipes are rows of the first list; the rest are behind "More to make"
	-- The cook gear: `key` is its line in supplies (where it is bought), `model` the 64-bit hash
	-- of the prop's name, `anim` what you do at it (dictionary and clip hash; none: CONFIG.anim).
	gear = {
		{ key = "press", name = "Pill press", model = "161e368cef03f9cd",      -- prop_am_pill_press_01a
			anim = { 0xe59c9798, 0xe58ba1fc } },   -- ambient@scenarios@prop@pillpress@male_a@average@idles@idle_lo, idle_a
		-- Set 158 ("the lab glass doesnt render", again): both LSD apparatus models (01a, 04a) are made but
		-- never drawn, nor was the test-tube rack (set 158): all mostly glass, while the solid pill press and
		-- crack pot show. Set 159: a steel lab vat; set 160 back to the acid glass, with a look at why (glass_check).
		{ key = "glass", name = "Lab glass", model = "5ff5cb47ed20d850", up = 1.45 },     -- prop_am_lsd_apparatus_04a, 0.29 x 0.63 x 1.29 m (set 160: "i want the actual acid lab glass"; set 159 had the steel lab vat 7d752a78b0fbb01d, set 158 the test tubes cd7689579ba73ca5, before that prop_am_lsd_apparatus_04a; set 154: the 01a rack, 1.7 m wide, was made but not drawn in game)
		-- Set 145 ("the crack pots prompt is too high"): the pot is 0.11 m high (the game's
		-- files), so its Triangle is up = 0.35 m over it, not use_up.
		-- Set 189z23 ("make the crack pot be put directly on top of the stove"): on_stove: picked
		-- at a drug lab it goes straight onto the hob (the nearest counter-high flat top at the
		-- drug lab's mark); only where none is found is it walked to a spot like the others.
		{ key = "pot", name = "Crack pot", model = "9c09a1d8fae85964", up = 0.35, on_stove = true },       -- prop_am_crack_pot_02a
	},
	put_ahead = 1.1,     -- a piece goes this far in front of you
	place_look = false,  -- true: it goes where you look instead (the camera), with a cross on screen
	put_apart = 0.9,     -- a piece stands no nearer than this to the stove or another piece
	-- Set 143 ("make it so appliances get put ontop of any surface your facing so whilst your
	-- facing it it hovers over"): in front of you the game's ground probe looks for the top of
	-- a counter, a table or anything else (surface_from to surface_to metres in front, over the
	-- floor by surface_low to surface_high); the piece goes on the first one, else on the floor
	-- a step in front of you. While you place it, it hovers place_hover over that spot.
	surface = true,
	surface_from = 0.55,
	surface_to = 1.75,
	surface_step = 0.15,
	surface_in = 0.2,    -- pushed this much further onto the surface, if it goes on that far
	surface_low = 0.25,
	surface_high = 1.5,
	place_hover = 0.15,
	-- Set 149 ("make placing the drug items more smooth so you can finely choose where it goes"):
	-- while you walk it about the piece glides after the spot (place_glide: how quickly), and A /
	-- Space there starts the fine-tune: the game's controls are held, the D-pad or the arrow keys
	-- slide it the way you look (fine_speed m/s, fine_fast after holding 0.6 s), LT / RT or Q / E
	-- turn it (fine_turn degrees a second), up to fine_reach m from where the fine-tune began.
	place_glide = 14,
	fine_speed = 0.25,
	fine_fast = 0.8,
	fine_turn = 90,
	fine_reach = 3,
	follow_near = -0.5,  -- set 152, walking while placing: nearer than put_ahead by this at most
	follow_far = 2.5,    -- further by this at most
	follow_side = 2,     -- to either side by this at most
	stove_apart_on = 0.6, -- on a counter a piece may stand this near the stove
	-- Set 133: a piece goes where you look.
	place_min = 0.9,     -- no nearer to you than this
	place_max = 5.0,     -- and no further (looking level or up puts it this far out)
	place_reach = 10,    -- and no further from the stove than this
	use_up = 1.0,        -- the Triangle on a piece that stands: this high over the floor
	hob_up = 0.02,       -- set 189z24: a hob the ground probe does not meet is taken as this high over the worktop beside it
	stove_tip = -0.15,   -- set 165 ("the prompt for collecting is far from the stove"): a stove cook's prompt this high over the drug lab's mark (your waist, 0.6 m ahead): on the hob, under the Drug lab prompt
	use_words = "Use ",  -- its words, before the piece's name
	use_range = 15,      -- the prompts are made when you are this close to a piece
	use_leave = 4.0,     -- this far from the piece, its list of what to make goes
	key_place = { 0xC3, 0x20, 0x0D },    -- puts it down: A / X, Space, Enter
	key_cancel = { 0xC4, 0x4F, 0x08 },   -- takes it back: B / O, the O key, Backspace
	-- Set 133: the Cook.
	seller = {
		on = true,
		name = "The Cook",
		-- Where he stands: x, y, z (a metre above the ground, as your own position reads) and
		-- the way he faces. Set 138 ("move the cooks location to outside somewhere"): the game's
		-- Ziggy's Auto Shop, out in the open (was the Synthetics Lab, -1034.26,95.49,2.73, indoors).
		-- Set 140 ("move the cook and van somewhere where theres space for them", "just place
		-- him somewhere good"): Ziggy's had no free spot within 30 m. Now the game's Vice Vinyl
		-- (a wrap and mod shop, built for cars to drive up), searched up to 60 m in six rings.
		-- Set 142 ("the cook should be in a car park"): the car park the user stood in (near
		-- Dynamix Fitness), facing the way they faced. A spot there is looked for only if this
		-- one is taken.
		home = "-313.13,1526.93,3.04,1",
		search = 30,
		rings = 3,           -- the search's rings, search / rings metres apart         -- the first time you come by, a spot with room for him and the van, off
		                     -- the road, is looked for this far around `home` (0: exactly at `home`)
		ped_model = "f1c824b3d7bb9ed1",   -- com_deal_cook_m_00, the game's "Deal Cook"
		van_model = "fbe64412fd712ce6",   -- Vapid Speedo ("6d2e53bdc0867be1" Declasse '98 Burrito, "f1f7ff01f23fe089" Vapid Rumpo)
		van_back = 3.8,      -- metres behind him where the van's middle goes, its rear to him
		van_door = 11,       -- the door that stands open (a van has no 11: the game's last door, the back, opens)
		-- Set 235 ("he spawns WAY too late. his van crushes you half the time"): was 60, which a
		-- car covers in two or three seconds while he and then the van took four to six.
		ped_range = 150,     -- he and the van are made when you come this close
		search_from = 80,    -- set 235: the first-time spot search starts this far off (a "no spot" verdict only counts within 40 m)
		van_keep = 4.5,      -- set 235: the van is not asked for while you stand this close to where its middle goes,
		van_keep_car = 9,    -- or this close in a vehicle,
		van_other = 5,       -- or while another vehicle stands this close to it
		range = 4.0,         -- this close you are with him
		lock_reach = 10,     -- set 238: this close his prompt ("The Cook") is up while you lock on to him, and a press opens his list (my pick)
		route_end = 20,      -- the satnav route goes when you are this close
		icon = "blip_ambient_trunk",      -- his map marker: a car with its boot open (until the lab icon comes)
		-- Set 140 ("give the cook a lab icon"): the game's lab icon has no name a script can
		-- know, so the helper plugin (0.43.0 on) looks it up and puts it on his marker
		-- ("drug_dealer: ICON <id> lab"). An older plugin leaves the icon above.
		lab_icon = true,
		style = "blip_style_objective",
		lock_text = "The Cook",           -- the prompt on him (14 letters at most); set 141 ("his name when you hold l2 on him"): was "Supplies"
		tag_name = "",                    -- set 140 ("why does the cook have a label"): no name over his head; set 138 had "The Cook"
		-- Key codes the helper plugin answers from 0.42.0 on: "down" once when you locked on to
		-- him and pressed; while he has a body; while the plugin is one that knows him.
		lock_key = 0x0E, lock_alive = 0x0F, known = 0x0A,
	},
	reach = 2.0,         -- within this of a piece you are at it: the cook starts
	leave = 4.0,         -- this far from it for three seconds: you walked away
	go_seconds = 60,     -- how long you have to get to the piece after picking the recipe
	face = true,         -- you are turned to the piece (the stove) when the cook starts
	-- What you do while cooking where a piece has no animation of its own (the game's
	-- "grilling at a barbecue": hands at a worktop). nil: none.
	anim = { 0xe686a6d7, 0xe58ba1fc },
	-- The game's lab props to look at ("Set up the gear", last row). At most 11 rows.
	props = {
		{ name = "Pill press", model = "161e368cef03f9cd" },            -- prop_am_pill_press_01a
		{ name = "Pill press (second kind)", model = "fab944d40b0f10b9" },  -- prop_am_pill_press_02a
		{ name = "Cooker", model = "4a70766539fe247d" },                -- prop_am_cooker_01a
		{ name = "Cooker (second kind)", model = "60b30b164bd23978" },  -- prop_am_cooker_02a
		{ name = "Crack pot", model = "9c09a1d8fae85964" },             -- prop_am_crack_pot_02a
		{ name = "Crack pan", model = "1ff4e16224a75c03" },             -- prop_am_crack_pan_01a
		{ name = "Crack plate", model = "bfdf65770fcbd8f1" },           -- prop_am_crack_plate_01a
		{ name = "Hotplate", model = "618271ded32fff5c" },              -- prop_am_lsd_hotplate_01a
		{ name = "Lab glass", model = "5ff5cb47ed20d850" },             -- prop_am_lsd_apparatus_04a (set 160)
		{ name = "Scale", model = "6298ba34f77fa735" },                 -- prop_am_coke_scale_01a
		{ name = "Microwave", model = "532b410d06463303" },             -- prop_am_microwave_01a
	},
	admin_give = 5,      -- the admin menu's "Cooking items": this many of each supply (and every piece of gear)
	gear_ahead = 1.6,    -- a prop to look at: metres in front of you
	gear_gone = 60,      -- this far from a prop or a piece of gear, it is taken away
	minigame = false,    -- set 136: no timing game; true brings the bar below back
	-- Set 139 ("make it so that each thing thats cooked becomes the vanilla ounce of each drug
	-- ready to be broken down"): a finished cook goes into your inventory as the game's own
	-- item (an ounce, 28 g; Cannabis Vape Oil holds 5 vapes), through the helper plugin, with a
	-- Stash Bag first if you have none; you break it down at your stove as one from the Plug.
	-- What the game will not take goes into the stash on you as grams. Crack has no game item.
	as_item = true,
	items = {
		Crystal = { 0x446b2ffd, nil, 93 }, MDMA = { 0xed5fee9f, "Ecstasy", 35 }, Acid = { 0x1447376b, nil, 185 },      -- set 217: what an item holds (drug_dealer.luau DRUGS)
		Percocets = { 0x8f9d8cfa, nil, 45 }, ["Purple Drank"] = { 0x2344ad8c, nil, 2 },
		Shrooms = { 0x849efa14, nil, 97 }, Steroids = { 0xb86e6a13, "Anabolics", 34 },      -- set 215
		["THC Vapes"] = { 0xb09043fb, "Cannabis Vape Oil", 20 },
		-- Set 147 ("each ounce of weed harvested should be one ingame weed given"): a harvest
		-- (drug_grow.luau) comes here as "hand|Weed|<grams>" and goes in as these, an ounce each.
		Weed = { 0xbefb879f, "Weed", 84 },
	},
	-- Set 147, workers ("i want cooks and a grow room aswell it should be that one you get to a
	-- certain dealer lever you unlock cooks who you can hire and they work the machine and buy
	-- the products you just leave them and pay them and you can see them working"). From dealer
	-- level `level` the stove's list has "Workers": a cook for each piece of gear set up at that
	-- kitchen, and a grower for its pots (that makes it a grow room: room_pots pots, in
	-- drug_grow.luau). A cook makes one batch of his drug every `minutes` of play, also while
	-- you are away, and buys what goes into it himself (the Cook's prices; a drug a recipe uses
	-- up at `buy` a gram); a grower waters, harvests and plants again, buying each seed at
	-- `seed`. What they make waits at the kitchen (a cook stops at `most` batches). "Collect
	-- what they made" pays them from your cash, what they bought plus `wage` a batch or a
	-- harvest, and hands it over as the game's own items. They stand at the piece (the grower
	-- at the pots) working: the helper plugin's "WORK" lines (0.44.0).
	-- Set 148 ("fix the balancing", "make the grow room cost alot of money"): a cook costs
	-- more and works slower; the grow room (its grower) is `room` dollars and takes grow_wage a
	-- harvest. What a cook clears a batch since sets 213 to 217, roughly, sold by the gram: MDMA
	-- $1,470, Steroids $1,110, Crack $1,095, Acid $900, Percocets $665, Crystal $630, THC Vapes
	-- $100; a grower $390 to $1,230 a plant.
	work = {
		level = 3,             -- 3: Weight mover (1 Corner dealer, 2 Ounce dealer, 4 Kingpin)
		hire = 10000,          -- to take a cook on, once
		room = 100000,         -- to make a kitchen a grow room (its grower), once
		-- Set 214: with real prices (set 213) a batch brings $560 to $2,880 and a plant $1,680 at
		-- most, so the old cuts (1000 and 2000) and buy-in prices (Cocaine 50, Weed 20 a gram) lost
		-- money on nearly every batch. Now: a cook's cut 150, the grower's 300 a plant; Cocaine a
		-- little above the Plug's price a gram, Weed likewise. My picks.
		wage = 150,            -- a cook's cut of each batch
		grow_wage = 300,       -- the grower's cut of each harvest
		-- Set 153 ("it should be one grower for 5 plants"): a grower tends grower_pots pots; the grow
		-- room comes with one, more are hired in the app (grower_hire each, growers_most at most).
		grower_pots = 5,
		retry = 60,            -- set 157: a refused restock is asked again after this many seconds
		charge_every = 60,     -- growers' plants are paid for together this often
		grower_hire = 10000,
		growers_most = 3,
		minutes = 10,
		most = 6,
		buy = { Cocaine = 45, Weed = 6 },
		seed = 150,
		range = 90,            -- they stand at the kitchen while you are this close
		back = 0.8,            -- a cook stands this far from his piece, on the side you put it down from
		model = "f1c824b3d7bb9ed1",      -- com_deal_cook_m_00, the game's "Deal Cook"
	},
	cook_seconds = 15,   -- without it, a cook takes this long at the stove or the piece (a recipe's `seconds` overrides it)
	stages = { "Mix", "Heat", "Finish" },
	ok = 0.11,           -- half the width of the part of the bar that counts (the bar is 1 wide)
	perfect = 0.05,      -- half the width of its bright middle
	sweeps = 3,          -- the marker crosses this many times before a stage counts as missed
	low_yield = 0.5,     -- a LOW batch gives this much of the amount
	pure_bonus = 0.3,    -- PURE grams sell for this much more
	-- What a gram (a vape) sells for, to work the bonus out (drug_orders.luau's gram prices).
	gram = { Crystal = 30, MDMA = 60, Acid = 10, Percocets = 30, ["Purple Drank"] = 200, ["THC Vapes"] = 30, Crack = 90, Shrooms = 9, Steroids = 50 },      -- (set 213: real prices; set 215: a deuce 200)
	key_press = 0x20,    -- Space
	pad_press = 0xC3,    -- A / X
	game_press = { "INPUT_GAME_MENU_ACCEPT", "INPUT_FRONTEND_ACCEPT", "INPUT_SPRINT", "INPUT_JUMP" },   -- the game's controls that count too
	cross_seconds = 1.5, -- the marker crosses the bar in this long at speed 1
	grace = 0.25,        -- seconds at the start of a stage in which a press does not count
	flash = 0.6,         -- seconds a press is shown before the next stage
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

local TAG = "drug_cook: "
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
local have = {}            -- supplies the mod keeps, by key
local pure = {}            -- grams of each drug you hold that are PURE, by drug name
local on_me = {}           -- the stash on you, by drug name (as drug_dealer.luau says)
local in_kitchen = false
local pad, ps = false, false
local menu = nil           -- the list that is up: "main", "buy", "buyg" (growing supplies), "gear", "look" or "use"
local SHOP, GROW = {}, {}  -- the supplies on the "buy" list, and those on "buyg"
local grow_said = nil      -- what drug_grow.luau was last told you have of its supplies
local shop = false         -- the list stays up away from a stove (the Cook's "buy", a piece's "use")
local place = nil          -- a piece being put down where you look: { g, slot, row, spot, wrong, ... }
local tips = {}            -- the Triangle on each piece that stands, by its key: { id, x, y }
local use = nil            -- the piece whose "what to make" list is up: { g, list = recipe numbers }
local P_ok, Prompt = pcall(require, "prompt_helpers")
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
local SLOW_ok, SLOW = pcall(require, "drug_slow")      -- set 237: what is made lies at the lab before it is right (lib\drug_slow.luau)
local placed = {}          -- the gear set up at the kitchen you are near (gear_key): by key, { x, y, z, h }
local gear_key, gear_sent = nil, 0
local stove = nil          -- the kitchen within 60 m, as drug_dealer.luau says: { x, y, z, key }
local anim = nil           -- what you are doing at the gear: { a = { dictionary, clip }, at, on, fell }
local clock = 0            -- seconds since this file loaded, as far as it can tell (see real_step)
local timer_ms, timer_ok, timer_still = nil, nil, 0      -- the game's own clock: last reading, whether it can be used
local gear_at = nil        -- where the prop you are looking at stands: { x, y }
local menu_row = 1
local resend, sent_at = false, -100
local asks = {}            -- what came in on "drug_cook" since the last tick
local closed = false       -- drug_dealer.luau said its list is closed
local pay = nil            -- a supply being paid for: { s = supply, at = tick }
local paid = nil           -- drug_plug.luau's word: "1" or "0"
local add = nil            -- a game item being put into your inventory: { s, before, attempt, wait }
local hand = nil           -- set 139: a cook's items on their way into your inventory
local take_rows = {}       -- set 139: the gear list's "Take up the <piece>" rows, by row
local cook = nil           -- the cook under way
local sold = {}            -- sales heard of since the last tick ("<drug>=<grams>")
local scr_w, scr_h = 1920, 1080
local ped, inv = nil, nil
-- Set 147: the workers. Each: { k = kitchen, g = piece key or "grow", r = recipe number,
-- x, y, z, h = his piece, held = batches (a grower: grams) waiting, owed = dollars, t = seconds
-- into the batch }.
local W = CONFIG.work
do local ok, m = pcall(require, "drug_reach") CONFIG.RW = (ok and type(m) == "table" and m.CONFIG.on == true) and m.words or nil end      -- set 237: reach, the words at a closed door
local TIERS = { "Corner dealer", "Ounce dealer", "Weight mover", "Kingpin" }
local workers = {}
local work_clock = nil
local work_shown = {}      -- the plugin's worker slots 1 to 3: what each was last sent
local work_map = {}        -- the Workers list's rows: what each does
local work_dirty, work_saved = false, 0
local work_collect      -- set 163 (defined with the workers' payments)
local work_at, work_near, work_was = {}, false, {}      -- set 163: who stands in the plugin's worker slots 1 to 3; any worker near you
local CREW_ok, CREW = pcall(require, "drug_crew")      -- set 237 (crew): the workers are people (lib\drug_crew.luau)
if not CREW_ok or type(CREW) ~= "table" then
	vise.log(TAG .. "crew: lib\\drug_crew.luau is missing: the workers are as before")
	CREW = nil
end
local tier, tier_known = 1, false
local hands = {}           -- what waits to be handed over: { drug, grams, word }
do
	local ok, text = pcall(CONFIG.sv_get, "workers")
	if ok and type(text) == "string" then
		for _, one in string.split(text, "|") do
			local f = string.split(one, ";")
			local x, y, z = tonumber(f[4]), tonumber(f[5]), tonumber(f[6])
			if f[1] ~= nil and f[1] ~= "" and (f[2] == "grow" or (x and y and z)) then
				table.insert(workers, { k = f[1], g = f[2], r = tonumber(f[3]) or 1, x = x or 0, y = y or 0, z = z or 0,
					h = tonumber(f[7]) or 0, held = tonumber(f[8]) or 0, owed = tonumber(f[9]) or 0, t = tonumber(f[10]) or 0,
					stock = f[11] == "1", debt = tonumber(f[12]) or 0, rest = f[13] == "1" })      -- set 157; set 229: rest
			end
		end
	end
end
local function work_save()
	local parts = {}
	for _, w in workers do
		table.insert(parts, string.format("%s;%s;%d;%.2f;%.2f;%.2f;%.1f;%d;%d;%d;%d;%d;%d", w.k, w.g, w.r, w.x, w.y, w.z, w.h,
			w.held, w.owed, math.floor(w.t), w.stock and 1 or 0, w.debt or 0, w.rest and 1 or 0))
	end
	pcall(CONFIG.sv_set, "workers", table.concat(parts, "|"))
	work_dirty, work_saved = false, clock
end
local function growers_of(w)      -- set 153: a grow room's growers (r; 0 from before = 1)
	return math.clamp(math.floor(w.r or 1), 1, W.growers_most)
end

local function work_find(k, g)
	for _, w in workers do
		if w.k == k and w.g == g then
			return w
		end
	end
	return nil
end

for _, s in CONFIG.supplies do
	local ok, n = pcall(CONFIG.sv_get, "s_" .. s.key)
	have[s.key] = ok and tonumber(n) or 0
	table.insert((s.grow or s.more) and GROW or SHOP, s)
end
for _, r in CONFIG.recipes do
	local ok, n = pcall(CONFIG.sv_get, "pure_" .. r.drug)
	pure[r.drug] = ok and tonumber(n) or 0
end

local function keep(key)
	pcall(CONFIG.sv_set, "s_" .. key, have[key])
end

-- Set 135: drug_grow.luau is told what you have of the growing supplies ("drug_supply":
-- "planter=2,seed=5,fert=0"), when it changes and every few seconds.
local function grow_tell(again)
	local parts = {}
	for _, s in GROW do
		if s.grow then
			table.insert(parts, s.key .. "=" .. have[s.key])
		end
	end
	local text = table.concat(parts, ",")
	if again or text ~= grow_said then
		grow_said = text
		pcall(vise.events.emit, "drug_supply", text)
	end
end

local function say(text)
	vise.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

-- Set 237 ("slow"): lib\drug_slow.luau keeps what is laid out at each lab. It is given this
-- script's say, game calls and saves, whether a worker is at a lab, and the way to hand a lot
-- over. Missing, failing or switched off (its CONFIG.on): SLOW is nil and all is as before.
if SLOW_ok and type(SLOW) == "table" and type(SLOW.cook_init) == "function" then
	local ok, on = pcall(SLOW.cook_init, { say = say, N = N, get = CONFIG.sv_get, set = CONFIG.sv_set,
		staff = function(k)
			for _, w in workers do
				if w.k == k and not w.rest then
					return true
				end
			end
			return false
		end,
		hand = function(drug, grams, word)
			table.insert(hands, { drug = drug, grams = grams, word = word })
		end })
	if not ok then
		vise.log(TAG .. "lib\\drug_slow.luau failed to start (" .. tostring(on) .. "): cooks as before set 237")
	end
	if not ok or on ~= true then
		SLOW = nil
	end
else
	SLOW = nil
	vise.log(TAG .. "lib\\drug_slow.luau is missing: cooks as before set 237")
end

local function supply(key)
	for _, s in CONFIG.supplies do
		if s.key == key then
			return s
		end
	end
	return nil
end

-- How many of a game item you carry (the larger of the game's two answers, as drug_dealer.luau).
local function quantity(hash)
	local best = 0
	if inv ~= nil then
		for _, flag in { false, true } do
			local ok, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, hash, flag)
			if ok and type(n) == "number" and n > best and n < 1000000 then
				best = n
			end
		end
	end
	return best
end

-- What you have of a supply: the mod's, and for a game item what is in your inventory too.
local function count(key)
	local s = supply(key)
	return (have[key] or 0) + (s ~= nil and s.item ~= nil and quantity(s.item) or 0)
end

local function ped_hex()
	return string.format("%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x", string.byte(ped, 1, 16))
end

-- "1 Tub of Chemicals + 1 Blank sheets", and what is missing for a recipe (nil: nothing).
local function needs_text(r)
	local parts = {}
	for _, s in CONFIG.supplies do
		if r.needs[s.key] then
			table.insert(parts, r.needs[s.key] .. " " .. s.name)
		end
	end
	if r.uses then
		table.insert(parts, r.uses[2] .. " g of " .. r.uses[1])
	end
	return table.concat(parts, " + ") .. (r.at and (", at the " .. supply(r.at).name) or "")
end

local function missing(r)
	for _, s in CONFIG.supplies do
		if (r.needs[s.key] or 0) > count(s.key) then
			return s.name
		end
	end
	if r.at and count(r.at) < 1 then
		return "the " .. supply(r.at).name .. " (the Cook sells it)"
	end
	if r.at and placed[r.at] == nil then
		return "the " .. supply(r.at).name .. " set up at this drug lab (pick Set up the gear)"
	end
	if r.uses and (on_me[r.uses[1]] or 0) < r.uses[2] then
		return r.uses[2] .. " g of " .. r.uses[1] .. " on you"
	end
	return nil
end

-- Is the helper plugin one that makes the Cook (0.42.0 on)? An older one: supplies are sold
-- at the kitchens, as before.
local function key_down(k)
	local ok, d = pcall(vise.input.is_key_down, k)
	return ok and d == true
end
local function cook_known()
	return CONFIG.seller.on and key_down(CONFIG.seller.known)
end

-- ---- The lists --------------------------------------------------------------------------------
-- Rows keep the same words whatever you have: a row
-- you cannot use is grey ("~"), and picking it says what is missing.
-- Set 147: the Workers list at a stove. A row's words stay the same (VISE keeps every row it
-- was given): the amounts are said when a row is picked.
local function work_rows(out)
	table.clear(work_map)
	local k = stove ~= nil and stove.key or nil
	for _, g in CONFIG.gear do
		local w = k and work_find(k, g.key)
		if w then
			table.insert(out, g.name .. " cook: " .. CONFIG.recipes[w.r].drug)
			work_map[#out] = { "make", w }
			if CREW then CREW.rows(out, work_map, w, CONFIG.recipes[w.r].drug) end      -- set 237 (crew)
		end
	end
	local gw = k and work_find(k, "grow")
	if gw then
		local n = growers_of(gw)      -- set 153
		table.insert(out, (n > 1 and (n .. " growers") or "Grower") .. " at the pots (" .. n * W.grower_pots .. ")")
		work_map[#out] = { "make", gw }
		if CREW then CREW.rows(out, work_map, gw, n * W.grower_pots .. " pots") end      -- set 237 (crew)
	end
	-- Set 148 ("you should buy the cook and grower from your phone"): hired in the TRAP app.
	if #out == 0 then
		table.insert(out, "~Hire workers in TRAP (SPOTS)")
		work_map[1] = { "phone" }
	end
	local any = false
	for _, w in workers do
		any = any or (w.k == k and w.held > 0)
	end
	table.insert(out, (any and "" or "~") .. "Collect what they made")
	work_map[#out] = { "collect" }
	-- Set 229 ("a way to be able to stop the cooks from cooking. Like, let them have a break"):
	-- one row for the workers of this drug lab (then "Add the grower": him too). On a break the
	-- cooks make nothing, the grower tends no pot (drug_grow.luau is told 0 growers, as when
	-- BuckMe is short), no restock is paid and they step away; what they made stays to be
	-- collected, and the plants in the pots grow on by themselves.
	local staff, resting = 0, 0
	for _, w in workers do
		if w.k == k then
			staff += 1
			resting += w.rest and 1 or 0
		end
	end
	if CREW then staff, resting = CREW.count(workers, k, staff, resting) end      -- set 237 (crew)
	if staff > 0 then
		table.insert(out, resting > 0 and "Put the workers back to work" or "Give the workers a break")
		work_map[#out] = { "rest", resting == 0 }
	end
	for _, w in workers do
		if w.k == k then
			local name = (w.g == "grow" and growers_of(w) > 1) and "growers" or "grower"      -- (work_name comes later)
			for _, g in CONFIG.gear do
				name = g.key == w.g and (g.name .. " cook") or name
			end
			table.insert(out, "Let the " .. name .. " go")
			work_map[#out] = { "go", w }
			if CREW then CREW.rows(out, work_map, w) end      -- set 237 (crew)
		end
	end
end

local function rows()
	local out = {}
	if menu == "buy" or menu == "buyg" then
		for i, s in (menu == "buy" and SHOP or GROW) do
			out[i] = ((s.once and have[s.key] > 0) and "~" or "") .. s.name .. " $" .. s.price
		end
		if menu == "buy" and #GROW > 0 then
			table.insert(out, "Growing and cutting")      -- (set 218: was "Growing supplies")
		end
	elseif menu == "gear" then
		for i, g in CONFIG.gear do
			out[i] = (count(g.key) < 1 and "~" or "") .. "Put the " .. g.name .. " here"
		end
		table.insert(out, (have.planter < 1 and "~" or "") .. "Put a plant pot here")
		table.insert(out, "Take up a plant pot")
		table.insert(out, "Look at the game's lab props")
		-- set 139 ("the player can remove each appliance and pot easy"): a row for each piece set up here
		table.clear(take_rows)
		for _, g in CONFIG.gear do
			if placed[g.key] and in_kitchen and stove ~= nil and gear_key == stove.key then
				table.insert(out, "Take up the " .. g.name)
				take_rows[#out] = g
			end
		end
	elseif menu == "look" then
		for i, g in CONFIG.props do
			out[i] = g.name
		end
		table.insert(out, "Take it away")
	elseif menu == "cut" then      -- set 218
		for i, c in CONFIG.cuts do
			out[i] = (((on_me[c.drug] or 0) < c.per or count(c.key) < 1) and "~" or "") .. c.row
		end
		table.insert(out, "How pure is what I carry")
	elseif menu == "rack" then      -- set 237: what lies at this lab
		SLOW.rows(out, stove ~= nil and stove.key or nil)
	elseif menu == "work" then
		work_rows(out)
	elseif menu == "use" then
		for i, n in use.list do
			local r = CONFIG.recipes[n]
			out[i] = (missing(r) and "~" or "") .. r.drug .. " (" .. needs_text(r) .. ")"
		end
	else
		-- set 151 ("setup gear should be at the top of the cook list"): Set up the gear first;
		-- main_row turns a row as shown back into the order below it was written for
		out[1] = "Set up the gear"
		for i = 1, math.min(CONFIG.main, #CONFIG.recipes) do
			local r = CONFIG.recipes[i]
			out[i + 1] = (missing(r) and "~" or "") .. r.drug .. " (" .. needs_text(r) .. ")"
		end
		table.insert(out, cook_known() and "Where is the Cook?" or "Buy supplies")
		table.insert(out, "What I have")
		table.insert(out, "Workers")      -- set 147
		if #CONFIG.recipes > CONFIG.main then      -- set 215: the recipes the 12 rows have no room for
			table.insert(out, "More to make")
		end
	end
	return table.concat(out, "|")
end

-- ("7!": this list stays up away from a kitchen: the Cook's.)
local function show()
	resend, sent_at = false, tick
	pcall(vise.events.emit, "drug_list", "7" .. (shop and "!" or "") .. "@" .. menu_row .. "|" .. rows())
end

local function hide()
	menu, shop = nil, false
	pcall(vise.events.emit, "drug_list", "7x")
end

local function have_text()
	local parts = {}
	for _, s in CONFIG.supplies do
		local n = count(s.key)
		if n > 0 then
			table.insert(parts, s.once and (s.name .. (placed[s.key] and " (set up here)" or "")) or (n .. " " .. s.name))
		end
	end
	return #parts > 0 and ("Supplies: " .. table.concat(parts, ", ") .. ".") or "You have no supplies. The Cook sells them."
end

-- ---- The cook gear, to look at ------------------------------------------------------------------
-- One prop at a time (the plugin's slot 0), on the ground in front of you and facing you.
local function gear_drop()
	if gear_at ~= nil then
		gear_at = nil
		vise.log("drug_dealer: PROP D 0")
	end
end

local function gear_put(g)
	local ok, x, y, z, ok2, fx, fy = false, 0, 0, 0, false, 0, 1
	if ped ~= nil then
		ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		ok2, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
	end
	if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		say("Could not read where you stand.")
		return
	end
	if not ok2 or type(fx) ~= "number" or type(fy) ~= "number" then
		fx, fy = 0, 1
	end
	gear_at = { x = x + fx * CONFIG.gear_ahead, y = y + fy * CONFIG.gear_ahead }
	-- (A heading is in degrees, 0 = north, turning left; the ground is a metre under you.)
	vise.log(string.format("drug_dealer: PROP S 0 %s %.2f %.2f %.2f %.1f", g.model, gear_at.x, gear_at.y, z - 1.0,
		(math.deg(math.atan2(-fx, fy)) + 180) % 360))
	say(g.name .. ": asked for, on the ground in front of you. If nothing shows in a few seconds the game would not make it"
		.. " (vise.log says why). Pick another to swap it.")
end

-- ---- The cook gear at a kitchen ------------------------------------------------------------------
-- A piece is yours once bought; where it stands is kept for each kitchen ("gear_<x>_<y>" of
-- its stove: "key:x:y:z:heading;..."). The plugin's slots: 2, 3, 4 the pieces. They are made
-- when you come within 60 m of the kitchen and go when you leave.
local function station(key)
	for i, g in CONFIG.gear do
		if g.key == key then
			return g, i
		end
	end
	return nil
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

local function within(p, x, y, d)
	return (p.x - x) ^ 2 + (p.y - y) ^ 2 <= d * d
end

-- Set 140 ("taking up the things doesnt remove them"): the plugin makes its objects belonging to
-- nobody, and the game deletes an object only for the script that owns it, so the plugin's "PROP D"
-- leaves them standing (and a new one is made beside or into the old). This script finds each
-- one of a model near a spot (OBJECT::GET_CLOSEST_OBJECT_OF_TYPE), claims it
-- (SET_ENTITY_AS_MISSION_ENTITY) and deletes it, as VISE's own lib\npc_director does with peds;
-- one the game still keeps is put out of sight under the ground. Up to 8 a call.
local function sweep(x, y, z, r, model)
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

local function placed_load(id)
	placed = {}
	local ok, text = pcall(CONFIG.sv_get, "gear_" .. id)
	if ok and type(text) == "string" then
		for _, one in string.split(text, ";") do
			local f = string.split(one, ":")
			local x, y, z = tonumber(f[2]), tonumber(f[3]), tonumber(f[4])
			if station(f[1]) and x and y and z then
				placed[f[1]] = { x = x, y = y, z = z, h = tonumber(f[5]) or 0 }
			end
		end
	end
end

local function placed_save(id)
	local parts = {}
	for _, g in CONFIG.gear do
		local p = placed[g.key]
		if p then
			table.insert(parts, string.format("%s:%.2f:%.2f:%.2f:%.1f", g.key, p.x, p.y, p.z, p.h))
		end
	end
	pcall(CONFIG.sv_set, "gear_" .. id, table.concat(parts, ";"))
end

-- The plugin is asked for the pieces (one that is there already is left alone).
local function placed_ask()
	gear_sent = clock
	for i, g in CONFIG.gear do
		local p = placed[g.key]
		if p and not (place ~= nil and place.g == g) then
			vise.log(string.format("drug_dealer: PROP S %d %s %.2f %.2f %.2f %.1f", 1 + i, g.model, p.x, p.y, p.z, p.h))
		end
	end
end

local function placed_drop()
	for i, g in CONFIG.gear do
		if placed[g.key] or (place ~= nil and place.g == g) then
			vise.log("drug_dealer: PROP D " .. (1 + i))
		end
	end
	gear_key, placed, place = nil, {}, nil
end

local function gear_keep()
	local key = stove ~= nil and stove.key or nil
	if key ~= gear_key then
		if gear_key ~= nil then
			placed_drop()
		end
		gear_key = key
		if key ~= nil then
			placed_load(key)
			for i, g in CONFIG.gear do      -- set 140: what earlier visits left standing (the plugin
				vise.log("drug_dealer: PROP D " .. (1 + i))      -- lets go of its own first, so it makes them anew)
				sweep(stove.x, stove.y, stove.z, CONFIG.place_reach + 3, g.model)
			end
			placed_ask()
		end
	elseif key ~= nil and clock - gear_sent > 60 then
		placed_ask()
	end
end

-- Is the button down? The pad's code (answered by the helper plugin) or the key; and when the
-- plugin is not reading a PlayStation pad itself (0xD9), the game's own controls are asked
-- too, as drug_dealer.luau's list does (set 133: the press must not hang on one way of reading).
local function press_now()
	if key_down(CONFIG.pad_press) or key_down(CONFIG.key_press) then
		return true
	end
	if not key_down(0xD9) then
		for _, c in CONFIG.game_press do
			local ok, hit = pcall(N, "PAD::IS_CONTROL_JUST_PRESSED", "i32,u32->b", 0, vise.joaat(c))
			if ok and hit == true then
				return true
			end
		end
	end
	return false
end

-- ---- Putting a piece down where you look (set 133) ------------------------------------------------
local function any_down(keys)
	for _, k in keys do
		if key_down(k) then
			return true
		end
	end
	return false
end

-- Set 143: the top of whatever is at x, y below `top` (the game's ground probe; nil: none).
local zbuf, nbuf = buffer.create(8), buffer.create(32)
local function surface_at(x, y, top)
	buffer.writef32(zbuf, 0, 0)
	local ok, hit = pcall(N, "MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, top, zbuf, nbuf)
	if not ok or hit ~= true then
		return nil
	end
	local g = buffer.readf32(zbuf, 0)
	if g ~= g or g > top or g < top - 20 then
		return nil
	end
	return g
end

-- Set 143: a step in front of you, on the first surface there (see CONFIG.surface).
local function front_spot(x, y, floor)
	local ok3, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
	if not ok3 or type(fx) ~= "number" or type(fy) ~= "number" or fx ~= fx then
		fx, fy = 0, 1
	end
	local n = math.sqrt(fx * fx + fy * fy)
	if n < 0.01 then
		fx, fy, n = 0, 1, 1
	end
	fx, fy = fx / n, fy / n
	local h = math.deg(math.atan2(fx, -fy)) % 360      -- it faces you (as look_spot turns it)
	if CONFIG.surface then
		local top = floor + CONFIG.surface_high + 0.2
		local d = CONFIG.surface_from
		while d <= CONFIG.surface_to + 0.001 do
			local g = surface_at(x + fx * d, y + fy * d, top)
			if g ~= nil and g >= floor + CONFIG.surface_low and g <= floor + CONFIG.surface_high then
				local d2 = d + CONFIG.surface_in
				local g2 = surface_at(x + fx * d2, y + fy * d2, top)
				if g2 ~= nil and math.abs(g2 - g) < 0.05 then
					d = d2
				end
				return { x = x + fx * d, y = y + fy * d, z = g, h = h, on = true, floor = floor }
			end
			d += CONFIG.surface_step
		end
	end
	local tx, ty = x + fx * CONFIG.put_ahead, y + fy * CONFIG.put_ahead
	local g = CONFIG.surface and surface_at(tx, ty, floor + 0.6) or nil
	return { x = tx, y = ty, z = (g ~= nil and math.abs(g - floor) < 0.5) and g or floor, h = h, floor = floor }
end

-- Where your view meets the floor you stand on, kept between place_min and place_max metres
-- from you, and the way the piece faces there: towards you. The view is the game's camera
-- (CAMERA::GET_GAMEPLAY_CAM_COORD and _ROT, which gives radians in this game); if the game
-- gives none, the spot is a step in front of you.
local function look_spot()
	local x, y, z = where()
	if x == nil then
		return nil
	end
	local floor = z - 1.0
	if not CONFIG.place_look then      -- set 143: in front of you, on a surface there
		return front_spot(x, y, floor)
	end
	local tx, ty = nil, nil
	local ok, cx, cy, cz, ok2, rx, rz = false, nil, nil, nil, false, nil, nil
	if CONFIG.place_look then
		ok, cx, cy, cz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
		local _
		ok2, rx, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	end
	if ok and ok2 and type(cx) == "number" and type(cy) == "number" and type(cz) == "number" and type(rx) == "number"
		and type(rz) == "number" and cx == cx and rx == rx and rz == rz and (cx ~= 0 or cy ~= 0) then
		if math.abs(rx) > 3.2 or math.abs(rz) > 6.4 then
			rx, rz = math.rad(rx), math.rad(rz)      -- degrees after all
		end
		local dx, dy, dz = -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx)
		if dz < -0.03 and cz > floor then
			local t = (floor - cz) / dz
			tx, ty = cx + dx * t, cy + dy * t
		else      -- looking level or up: as far out as it goes, the way you look
			local n = math.sqrt(dx * dx + dy * dy)
			if n > 0.01 then
				tx, ty = x + dx / n * CONFIG.place_max, y + dy / n * CONFIG.place_max
			end
		end
	end
	local cam = tx ~= nil
	if tx == nil then
		local ok3, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
		if not ok3 or type(fx) ~= "number" or type(fy) ~= "number" then
			fx, fy = 0, 1
		end
		tx, ty = x + fx * CONFIG.put_ahead, y + fy * CONFIG.put_ahead
	end
	local ox, oy = tx - x, ty - y
	local d = math.sqrt(ox * ox + oy * oy)
	if d < 0.01 then
		ox, oy, d = 0, 1, 1
	end
	local want = math.clamp(d, CONFIG.place_min, CONFIG.place_max)
	-- (A heading is in degrees, 0 = north, turning left.)
	return { x = x + ox / d * want, y = y + oy / d * want, z = floor, h = math.deg(math.atan2(ox, -oy)) % 360, cam = cam }
end

-- Why the piece cannot stand there (nil: it can).
local function spot_wrong(g, at)
	if stove == nil then
		return "not at a drug lab of yours"
	elseif not within(stove, at.x, at.y, CONFIG.place_reach) then
		return "too far from the drug lab"
	elseif not g.on_stove and within(stove, at.x, at.y, at.on and CONFIG.stove_apart_on or CONFIG.put_apart) then
		return "on top of the drug lab"
	end
	for _, other in CONFIG.gear do
		if other ~= g and placed[other.key] and within(placed[other.key], at.x, at.y, CONFIG.put_apart) then
			return "on top of the " .. other.name
		end
	end
	return nil
end

-- It is not put down: one that stood somewhere goes back there, a new one is taken away.
-- `again`: the gear list comes back (you took it back yourself, at the stove).
local function place_stop(text, again)
	local p = place
	place = nil
	vise.log("drug_dealer: PROP D " .. p.slot)      -- set 140: the one in your hands goes for good
	if p.sent ~= nil then
		sweep(p.sent.x, p.sent.y, p.sent.z + 0.3, 1.2, p.g.model)
	end
	if placed[p.g.key] then
		local o = placed[p.g.key]
		sweep(o.x, o.y, o.z + 0.3, 1.2, p.g.model)
		placed_ask()
	end
	say(text)
	if again and in_kitchen then
		menu, menu_row = "gear", p.row
		resend = true
	end
end

-- ---- Set 149: smooth placing and the fine-tune ---------------------------------------------------
local FINE_UP, FINE_DOWN, FINE_LEFT, FINE_RIGHT = { 0xCB, 0x26 }, { 0xCC, 0x28 }, { 0xCD, 0x25 }, { 0xCE, 0x27 }
local FINE_TURN_L, FINE_TURN_R = { 0xC9, 0x51 }, { 0xCA, 0x45 }      -- LT / Q, RT / E

-- The way the camera looks, flat (else the way given).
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

-- What is shown eases towards the spot (s is changed; a new one when there is none).
local function glide(s, at, step)
	if s == nil then
		return { x = at.x, y = at.y, z = at.z, h = at.h }
	end
	local k = 1 - math.exp(-CONFIG.place_glide * step)
	local dh = (at.h - s.h + 540) % 360 - 180
	s.x, s.y, s.z, s.h = s.x + (at.x - s.x) * k, s.y + (at.y - s.y) * k, s.z + (at.z - s.z) * k, (s.h + dh * k) % 360
	return s
end

local function fine_start(at)
	local ok, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
	if not ok or type(fx) ~= "number" or type(fy) ~= "number" or fx ~= fx then
		fx, fy = 0, 1
	end
	return { x = at.x, y = at.y, z = at.z, h = at.h, floor = at.floor or at.z, ox = 0, oy = 0, held = 0, fx = fx, fy = fy,
		follow = key_down(0x9D), of = 0, os = 0 }
end

-- Set 149b ("it rotates by itself and i cant rotate it"): placing starts in the fine-tune, and
-- the piece keeps the way you turned it while you walk it about.
local function fine_say(name)
	if key_down(0x9D) then      -- set 152: walking while placing
		if pad then
			say("Placing the " .. name .. ": walk it where it goes. D-pad moves it, " .. (ps and "L2 / R2" or "LT / RT") .. " turn it. "
				.. (ps and "X" or "A") .. ": put it down. " .. (ps and "Circle" or "B") .. ": cancel.")
		else
			say("Placing the " .. name .. ": walk it where it goes. Arrow keys move it, Q / E turn it. Space: put it down. O: cancel.")
		end
	elseif pad then
		say("Placing the " .. name .. ": D-pad moves it, " .. (ps and "L2 / R2" or "LT / RT") .. " turn it. "
			.. (ps and "X" or "A") .. ": put it down. " .. (ps and "Circle" or "B") .. ": walk it about.")
	else
		say("Placing the " .. name .. ": arrow keys move it, Q / E turn it. Space: put it down. O: walk it about.")
	end
end

-- Set 152 ("you should be able to walk whilst placing items"): with plugin 0.46.0 (key 0x9D) the
-- game's controls are held but walking (key 0xBA), and the piece stays in front of you as you
-- walk: the D-pad puts it further or nearer (follow_near to follow_far m on top of put_ahead) and
-- to the side (follow_side m at most), LT / RT turn it, and it keeps the way it faces.
local function follow_spot(f, step, ax, ay)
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
	if ax ~= 0 or ay ~= 0 then
		local v = (f.held > 0.6 and CONFIG.fine_fast or CONFIG.fine_speed) * step
		f.of = math.clamp(f.of + ay * v, CONFIG.follow_near, CONFIG.follow_far)
		f.os = math.clamp(f.os + ax * v, -CONFIG.follow_side, CONFIG.follow_side)
	end
	local d = CONFIG.put_ahead + f.of
	local x, y = x0 + fx * d + fy * f.os, y0 + fy * d - fx * f.os
	local floor = z0 - 1.0
	local z = floor
	if CONFIG.surface then
		local g = surface_at(x, y, floor + CONFIG.surface_high + 0.2)
		if g ~= nil and g >= floor + CONFIG.surface_low and g <= floor + CONFIG.surface_high then
			z = g
		else
			g = surface_at(x, y, floor + 0.6)
			if g ~= nil and math.abs(g - floor) < 0.5 then
				z = g
			end
		end
	end
	return { x = x, y = y, z = z, h = f.h, floor = floor, on = z > floor + CONFIG.surface_low }
end

-- The fine-tune's spot this frame (f is changed).
local function fine_spot(f, step)
	key_down(f.follow and 0xBA or 0xDA)      -- the game's controls stay off this frame (0xBA: but walking)
	local ay = (any_down(FINE_UP) and 1 or 0) - (any_down(FINE_DOWN) and 1 or 0)
	local ax = (any_down(FINE_RIGHT) and 1 or 0) - (any_down(FINE_LEFT) and 1 or 0)
	local t = (any_down(FINE_TURN_R) and 1 or 0) - (any_down(FINE_TURN_L) and 1 or 0)
	f.h = (f.h - t * CONFIG.fine_turn * step) % 360
	if f.follow then
		f.held = (ax ~= 0 or ay ~= 0) and f.held + step or 0
		return follow_spot(f, step, ax, ay)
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
	local x, y = f.x + f.ox, f.y + f.oy
	if CONFIG.surface then      -- onto a counter, off it to the floor
		local g = surface_at(x, y, f.floor + CONFIG.surface_high + 0.2)
		if g ~= nil and g >= f.floor - 0.3 and g <= f.floor + CONFIG.surface_high then
			f.z = g
		end
	end
	return { x = x, y = y, z = f.z, h = f.h, floor = f.floor, on = f.z > f.floor + CONFIG.surface_low }
end

local function place_step(step)
	local p = place
	if stove == nil or gear_key ~= stove.key or cook ~= nil or ped == nil then
		place_stop("The " .. p.g.name .. " is not put down: you left the drug lab.")
		return
	end
	p.age += step
	local at = p.fine ~= nil and fine_spot(p.fine, step) or look_spot()
	if at == nil then
		return
	end
	if p.fine == nil and p.walk_h ~= nil then      -- set 149b: it keeps facing the way you turned it
		at.h = p.walk_h
	end
	if p.fine == nil and p.auto then      -- set 149b: it starts in the fine-tune
		p.auto = nil
		p.fine = fine_start(at)
	end
	p.spot, p.wrong = at, spot_wrong(p.g, at)
	-- The piece itself shows where it would stand. The plugin moves it (0.42.0 on); an older one
	-- makes it anew at every spot, so there it is only asked for once your view rests.
	if p.last ~= nil and (at.x - p.last.x) ^ 2 + (at.y - p.last.y) ^ 2 > 0.0064 then
		p.still = 0
	else
		p.still += step
	end
	p.last = at
	p.wait -= step
	if p.live then      -- set 149: it glides there, moved often and in small steps
		local s = glide(p.show, at, step)
		p.show = s
		local far = p.sent == nil and 1 or (s.x - p.sent.x) ^ 2 + (s.y - p.sent.y) ^ 2 + (s.z - p.sent.z) ^ 2
			+ ((s.h - p.sent.h + 540) % 360 - 180) ^ 2 * 0.0001
		if p.wait <= 0 and far > 0.0001 then
			p.sent, p.wait = { x = s.x, y = s.y, z = s.z, h = s.h }, 0.03
			vise.log(string.format("drug_dealer: PROP S %d %s %.3f %.3f %.3f %.1f", p.slot, p.g.model, s.x, s.y,
				s.z + CONFIG.place_hover, s.h))
		end
	end
	local far = p.sent == nil and 1 or (at.x - p.sent.x) ^ 2 + (at.y - p.sent.y) ^ 2 + (at.z - p.sent.z) ^ 2
	if not p.live and p.wait <= 0 and far > 0.0625 and p.still > 0.35 then
		p.sent, p.wait = at, 0.5
		vise.log(string.format("drug_dealer: PROP S %d %s %.2f %.2f %.2f %.1f", p.slot, p.g.model, at.x, at.y,
			at.z + CONFIG.place_hover, at.h))      -- set 143: it hovers over the spot
	end
	if p.sent ~= nil then
		if at.on ~= p.on then
			p.on = at.on
			vise.log(TAG .. (at.on and string.format("over a surface %.2f m up", at.z - (at.floor or at.z)) or "over the floor"))
		end
	end
	-- Set 143: the piece in your hands lets the probe through (else it would stand on itself).
	if p.ghost == nil and p.sent ~= nil and p.age - (p.ghost_try or -1) > 0.3 then
		p.ghost_try = p.age
		local ok, h = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", p.sent.x, p.sent.y,
			p.sent.z + CONFIG.place_hover + 0.2, 1.5, "0x" .. p.g.model, false, false, false)
		if ok and type(h) == "string" and #h == 16 and h ~= string.rep("\0", 16) then
			p.ghost = h
			pcall(N, "ENTITY::SET_ENTITY_COLLISION", "h,b,b->", h, false, false)
		end
	end
	local yes, no = any_down(CONFIG.key_place) or (p.fine == nil and press_now()), any_down(CONFIG.key_cancel)
	local hit, out = yes and not p.yes and p.age > 0.3, no and not p.no and p.age > 0.3
	p.yes, p.no = yes, no
	if out and p.fine ~= nil and not p.fine.follow then      -- set 149: back to walking it about
		p.walk_h = p.fine.h
		p.fine = nil
		say("Walk the " .. p.g.name .. " to a spot. " .. (pad and (ps and "X" or "A") or "Space") .. ": place it there. "
			.. (pad and (ps and "Circle" or "B") or "O") .. ": cancel.")
	elseif hit and p.fine == nil then
		p.fine = fine_start(at)
		fine_say(p.g.name)
	elseif out then
		place_stop(placed[p.g.key] and ("The " .. p.g.name .. " stays where it was.") or ("The " .. p.g.name .. " is not put down."), true)
	elseif hit and p.wrong ~= nil then
		say("Not there: that is " .. p.wrong .. ".")
	elseif hit then
		if p.ghost ~= nil then      -- set 143: solid again
			pcall(N, "ENTITY::SET_ENTITY_COLLISION", "h,b,b->", p.ghost, true, true)
		end
		local moved = placed[p.g.key] ~= nil
		local old = placed[p.g.key]
		if old ~= nil and (old.x - at.x) ^ 2 + (old.y - at.y) ^ 2 > 2.25 then      -- set 140: where it stood before
			sweep(old.x, old.y, old.z + 0.3, 1.2, p.g.model)
		end
		placed[p.g.key] = { x = at.x, y = at.y, z = at.z, h = at.h }
		placed_save(gear_key)
		place = nil
		placed_ask()
		vise.log(TAG .. string.format("%s set up at kitchen %s: %.2f %.2f %.2f (%s)", p.g.name, gear_key, at.x, at.y, at.z,
			at.cam and "where you looked" or (at.on and "on a surface in front of you" or "a step in front of you")))
		say("The " .. p.g.name .. (moved and " is moved: it" or "") .. " stands there now.")
		if in_kitchen then
			menu, menu_row = "gear", p.row
			resend = true
		end
	end
end

-- Set 189z24 ("the crack pot is abit off the stove"): the game's ground probe goes straight
-- through a cooker (mapped at the Midtown trap house: worktop 0.86 m up on both sides, the floor
-- in a 0.7 m gap where the cooker stands, nothing where the wall is; rays straight down miss it
-- too), so set 189z23 took the nearest worktop, 0.6 m to the side. Now the cooker is that gap:
-- the wall is the side of the mark with nothing under the probe; 0.3 m into the room the probe
-- is followed along the worktop both ways to where the worktop starts; the pot goes in the
-- middle of the gap, half the worktop's depth from the wall, at the worktop's height. A cooker
-- the probe does meet is used as it is.
local function top_kind(x, y, floor, old)
	local g = surface_at(x, y, floor + 1.3)
	if g ~= nil and old ~= nil and (old.x - x) ^ 2 + (old.y - y) ^ 2 < 0.0625 and g > old.z + 0.03 and g < old.z + 0.4 then
		g = old.z                                       -- the pot itself, standing there already
	end
	if g == nil then
		return 0, nil                                   -- nothing: a wall
	elseif g < floor + 0.3 then
		return 1, g                                     -- the floor
	elseif g >= floor + 0.6 and g <= floor + 1.25 then
		return 2, g                                     -- a worktop
	end
	return 3, g
end
local function stove_wall(floor)
	local wx, wy, n = 0, 0, 0
	for k = 0, 15 do
		local a = k * math.pi / 8
		local dx, dy = math.sin(a), math.cos(a)
		if top_kind(stove.x + dx * 0.3, stove.y + dy * 0.3, floor) == 0 then
			wx, wy, n = wx + dx, wy + dy, n + 1
		end
	end
	local l = math.sqrt(wx * wx + wy * wy)
	if n == 0 or n == 16 or l < 0.5 then
		return nil
	end
	return -wx / l, -wy / l                               -- the way into the room
end
local function stove_gap(floor, old)
	local nx, ny = stove_wall(floor)
	if nx == nil then
		return nil, "no wall at the mark"
	end
	local sx, sy = -ny, nx                                -- along the worktop
	local k0, g0 = top_kind(stove.x + nx * 0.3, stove.y + ny * 0.3, floor, old)
	if k0 == 2 then
		return { x = stove.x + nx * 0.3, y = stove.y + ny * 0.3, z = g0 }, "the cooker's own top, 0.3 m from the wall", nx, ny
	elseif k0 ~= 1 then
		return nil, "neither a top nor a gap in front of the wall", nx, ny
	end
	local edge, top = {}, nil
	for _, sign in { 1, -1 } do
		for i = 1, 18 do
			local k = sign * i * 0.05
			local kk, g = top_kind(stove.x + nx * 0.3 + sx * k, stove.y + ny * 0.3 + sy * k, floor, old)
			if kk == 2 then
				edge[sign], top = k, top or g
				break
			elseif kk ~= 1 then
				break
			end
		end
	end
	if top == nil then
		return nil, "no worktop beside the gap", nx, ny
	end
	local a, b = edge[-1] or (edge[1] - 0.75), edge[1] or (edge[-1] + 0.75)
	if b - a < 0.4 or b - a > 1.3 then
		return nil, string.format("a gap of %.2f m is no cooker", b - a), nx, ny
	end
	-- how deep the worktop is, beside the gap
	local side = edge[1] and (edge[1] + 0.15) or (edge[-1] - 0.15)
	local d0, d1 = nil, nil
	for i = -8, 24 do
		local d = i * 0.05
		if top_kind(stove.x + nx * d + sx * side, stove.y + ny * d + sy * side, floor, old) == 2 then
			d0, d1 = d0 or d, d
		elseif d0 ~= nil and d > 0.3 then
			break
		elseif d <= 0.3 then
			d0, d1 = nil, nil
		end
	end
	local mid, deep = (a + b) / 2, (d0 and d1 and d1 - d0 >= 0.3) and (d0 + d1) / 2 or 0.3
	return { x = stove.x + nx * deep + sx * mid, y = stove.y + ny * deep + sy * mid, z = top + CONFIG.hob_up },
		string.format("the middle of a %.2f m gap in the worktop, %.2f m from the mark towards the room", b - a, deep), nx, ny
end

-- The cooker itself, when a ray from the room meets it (as drug_trap.luau found it: its place is
-- the drug lab's mark): the middle of its model's box, and the box's top.
local function stove_box(floor, nx, ny)
	local px, py = where()
	if px == nil then
		return nil
	end
	local fx, fy = px, py
	if nx ~= nil then
		fx, fy = stove.x + nx * 1.2, stove.y + ny * 1.2
	end
	for _, up in { 0.45, 0.25, 0.7 } do
		local ok, id = pcall(N, "0x5CE1AA79C886F927", "v3,v3,i32,h,i32->i32", fx, fy, floor + up,
			stove.x + (stove.x - fx) * 0.05, stove.y + (stove.y - fy) * 0.05, floor + up, -1, ped, 0)
		local hit, at, nrm, ent = buffer.create(16), buffer.create(32), buffer.create(32), buffer.create(32)
		local ok2, status = false, nil
		if ok and type(id) == "number" then
			ok2, status = pcall(N, "0xAEF704E212175383", "i32,buf,buf,buf,buf,b->i32", id, hit, at, nrm, ent, false)
		end
		local e = (ok2 and status == 2 and buffer.readi32(hit, 0) ~= 0) and buffer.readstring(ent, 0, 16) or nil
		if e ~= nil and vise.native.handle_valid(e) then
			local okc, ex, ey, ez = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
			local okm, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", e)
			if okc and okm and type(ex) == "number" and type(ey) == "number" and type(ez) == "number" and type(model) == "string"
				and (ex - stove.x) ^ 2 + (ey - stove.y) ^ 2 < 0.36 then
				local a, b = buffer.create(16), buffer.create(16)
				local okd = pcall(N, "MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, a, b)
				local x0, y0, x1, y1, z1 = buffer.readf32(a, 0), buffer.readf32(a, 4), buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8)
				if okd and x1 - x0 > 0.3 and x1 - x0 < 1.3 and y1 - y0 > 0.3 and y1 - y0 < 1.3 then
					local oko, mx, my, mz = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, (x0 + x1) / 2, (y0 + y1) / 2, z1)
					if oko and type(mx) == "number" and type(my) == "number" and type(mz) == "number" then
						vise.log(TAG .. string.format("the cooker is model %s at %.2f %.2f %.2f: %.2f by %.2f m, its top %.2f m over the floor, its middle %.2f %.2f",
							model, ex, ey, ez, x1 - x0, y1 - y0, mz - floor, mx, my))
						return { x = mx, y = my, z = mz }
					end
				end
			end
		end
	end
	return nil
end

-- Set 189z23: the hob. Rings of spots around the drug lab's mark, nearest first: the first one
-- that is a counter's height over the floor you stand on (0.6 to 1.25 m; looked for from 1.3 m
-- up, under a cooker hood) and flat for 10 cm around.
local function stove_top(g)
	local x, y, z = where()
	if x == nil or stove == nil then
		return nil
	end
	local floor, old = z - 1.0, placed[g.key]
	local gap, how, nx, ny = stove_gap(floor, old)        -- set 189z24
	local box = stove_box(floor, nx, ny)
	if box ~= nil then
		-- the cooker's own middle; its box's top where that is a hob's height (a cooker with a
		-- raised back is higher than its hob: then the worktop's height)
		local z = nil
		if gap ~= nil and math.abs(box.z - gap.z) <= 0.08 then
			z = box.z
		elseif gap ~= nil then
			z = gap.z
		elseif box.z >= floor + 0.6 and box.z <= floor + 1.1 then
			z = box.z
		end
		if z ~= nil then
			gap, how = { x = box.x, y = box.y, z = z }, "the middle of the cooker itself (" .. tostring(how) .. ")"
		end
	end
	vise.log(TAG .. "the stove's top: " .. tostring(how))
	if gap ~= nil then
		return { x = gap.x, y = gap.y, z = gap.z, h = math.deg(math.atan2(gap.x - x, -(gap.y - y))) % 360,
			r = math.sqrt((gap.x - stove.x) ^ 2 + (gap.y - stove.y) ^ 2), up = gap.z - floor }
	end
	for r = 0, 5 do
		for k = 0, (r == 0 and 0 or 7) do
			local a = k * math.pi / 4
			local sx, sy = stove.x + math.sin(a) * r * 0.2, stove.y + math.cos(a) * r * 0.2
			local top = surface_at(sx, sy, floor + 1.3)
			if top ~= nil and old ~= nil and (old.x - sx) ^ 2 + (old.y - sy) ^ 2 < 0.09 and top > old.z + 0.05 then
				top = old.z         -- (that was the pot itself, standing there already)
			end
			if top ~= nil and top >= floor + 0.6 and top <= floor + 1.25 then
				local flat = 0
				for _, o in { { 0.1, 0 }, { -0.1, 0 }, { 0, 0.1 }, { 0, -0.1 } } do
					local t2 = surface_at(sx + o[1], sy + o[2], floor + 1.3)
					if t2 ~= nil and math.abs(t2 - top) < 0.04 then
						flat += 1
					end
				end
				if flat >= 3 or old ~= nil then
					return { x = sx, y = sy, z = top, h = math.deg(math.atan2(sx - x, -(sy - y))) % 360, r = r * 0.2, up = top - floor }
				end
			end
		end
	end
	return nil
end
-- Set 189z23: it stands there at once (what putting it down by hand ends in).
local function gear_put(g, row, at)
	local old = placed[g.key]
	if old ~= nil and (old.x - at.x) ^ 2 + (old.y - at.y) ^ 2 > 2.25 then
		sweep(old.x, old.y, old.z + 0.3, 1.2, g.model)
	end
	placed[g.key] = { x = at.x, y = at.y, z = at.z, h = at.h }
	placed_save(gear_key)
	placed_ask()
	vise.log(TAG .. string.format("%s set up at kitchen %s: %.2f %.2f %.2f (on the stove: %.2f m over the floor, %.1f m from the drug lab's mark)",
		g.name, gear_key, at.x, at.y, at.z, at.up, at.r))
	say("The " .. g.name .. " is on the stove.")
	menu, menu_row = "gear", row
	resend = true
end

-- "Put the <piece> here": the list goes and the piece follows your view until it is put down.
local function gear_set(g, row)
	if count(g.key) < 1 then
		say("You have no " .. g.name .. " yet. The Cook sells it ($" .. supply(g.key).price .. ", bought once).")
		return
	elseif not in_kitchen or stove == nil or gear_key ~= stove.key then
		say("The gear is set up at a drug lab of yours: stand at it.")
		return
	elseif cook ~= nil then
		say("Not during a cook.")
		return
	end
	if g.on_stove then         -- set 189z23
		local at = stove_top(g)
		if at ~= nil then
			return gear_put(g, row, at)
		end
		vise.log(TAG .. "no stove top found at the drug lab's mark: the " .. g.name .. " is placed by hand")
	end
	local _, i = station(g.key)
	hide()
	place = { g = g, slot = 1 + i, row = row, age = 0, wait = 0, still = 0, yes = true, no = true, live = cook_known(), auto = true }
	fine_say(g.name)
end

-- Set 139: "Take up the <piece>": it goes from this kitchen and stays yours, to put down here or
-- at any kitchen again.
local function gear_take(g)
	if not in_kitchen or stove == nil or gear_key ~= stove.key or not placed[g.key] then
		say("Stand at the drug lab where the " .. g.name .. " is set up.")
		return
	elseif cook ~= nil then
		say("Not during a cook.")
		return
	end
	local _, i = station(g.key)
	local o = placed[g.key]
	placed[g.key] = nil
	placed_save(gear_key)
	vise.log("drug_dealer: PROP D " .. (1 + i))
	sweep(o.x, o.y, o.z + 0.3, 1.2, g.model)      -- set 140: the game keeps it otherwise
	hide()
	say("The " .. g.name .. " is taken up. It is still yours: \"Put the " .. g.name .. " here\" sets it up again, at any drug lab.")
end

-- ---- What you do at the gear -----------------------------------------------------------------------
-- The animation is the game's, played as drug_dealer.luau plays the breaking down
-- (TASK::PLAY_ENTITY_SCRIPTED_ANIM with a block of settings; the dictionary is loaded first).
-- A piece's own that does not load in three seconds gives way to CONFIG.anim.
local function anim_end()
	if anim ~= nil and ped ~= nil then
		pcall(N, "TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", ped, anim.a[1], anim.a[2], -4.0)
		pcall(N, "STREAMING::REMOVE_ANIM_DICT", "u32->", anim.a[1])
	end
	anim = nil
end

local function anim_begin(a, fell)
	anim = nil
	if type(a) == "table" and pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", a[1]) then
		anim = { a = a, at = clock, on = false, fell = fell }
	end
end

local function anim_step()
	if anim.on or ped == nil then
		return
	end
	local a = anim.a
	local ok, there = pcall(N, "STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", a[1])
	if ok and there == true then
		local p = buffer.create(0x90)
		buffer.writeu32(p, 0x08, a[1])
		buffer.writeu32(p, 0x0C, a[2])
		buffer.writef32(p, 0x14, 1.0)
		buffer.writef32(p, 0x18, 1.0)
		buffer.writef32(p, 0x20, 0.25)
		buffer.writef32(p, 0x24, 0.25)
		buffer.writei32(p, 0x28, -1)
		buffer.writeu32(p, 0x38, 1)
		anim.on = pcall(N, "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", ped, p)
		vise.log(TAG .. string.format("animation %08x %08x: %s", a[1], a[2], anim.on and "played" or "the game would not play it"))
		if not anim.on then
			anim = nil
		end
	elseif clock - anim.at > 3 then
		vise.log(TAG .. string.format("animation %08x did not load", a[1]))
		if not anim.fell and a ~= CONFIG.anim then
			anim_begin(CONFIG.anim, true)
		else
			anim = nil
		end
	end
end

-- The cook is over, however it went: you stop working.
local function cook_end()
	cook = nil
	anim_end()
	pcall(CONFIG.sv_set, "cook_run", "")      -- set 156
end

-- Set 163 ("after each cook for each drug you have to collect it from the appliance once its done"):
-- where the cook waits: its piece of gear, else the drug lab.
local function cook_where()
	local g = cook.g
	if g == nil and cook.r.at then
		for _, x in CONFIG.gear do
			if x.key == cook.r.at then
				g = x
			end
		end
	end
	return g and g.name or "drug lab"
end

local function cook_ready_say()
	cook.ready, cook.left = true, 0
	if SLOW ~= nil and SLOW.ready(cook.k) then      -- set 237: it sets in its piece from now; with no worker at the lab nobody says it is done
		cook.told = true
	end
	if not cook.told then
		cook.told = true
		say("Your " .. cook.r.drug .. " is done: collect it from the " .. cook_where() .. " (" .. ((pad and ps) and "Triangle" or "Y") .. " on it).")
	end
end

-- Set 156: a cook that runs while you are away is kept ("<recipe>|<seconds left>|<lab key>|x|y|z|up"),
-- so it goes on after the scripts reload or the game restarts.
local function cook_keep()
	if cook == nil or (cook.r.stay and not cook.ready) or cook.spot == nil then      -- set 163: a done one is kept too
		return
	end
	local ri = table.find(CONFIG.recipes, cook.r) or 0
	pcall(CONFIG.sv_set, "cook_run", string.format("%d|%d|%s|%.2f|%.2f|%.2f|%.1f", ri, math.ceil(cook.left), cook.k or "",
		cook.spot.x, cook.spot.y, cook.spot.z, cook.spot.up))
end

-- ---- The Triangle on a piece that stands (set 133) -----------------------------------------------
-- The game's own world prompt (VISE's scripts\lib\prompt_helpers.luau), as over the stove: made
-- when you come within use_range of the piece, taken away when you leave, while a piece is being
-- put down and during a cook. The game decides when it shows and how it is pressed.
local function tips_keep(x, y)
	if not P_ok or type(Prompt) ~= "table" then
		return
	end
	for _, g in CONFIG.gear do
		local p, t = placed[g.key], tips[g.key]
		local want = p ~= nil and place == nil and cook == nil and x ~= nil and within(p, x, y, CONFIG.use_range)
		if t ~= nil and (not want or t.x ~= p.x or t.y ~= p.y or (tick % 120 == 11 and not Prompt.exists(t.id))) then
			pcall(Prompt.remove, t.id)
			tips[g.key], t = nil, nil
		end
		if want and t == nil and clock - (g.tip_failed or -100) > 10 then
			local ok, id = pcall(Prompt.at, p.x, p.y, p.z + (g.up or CONFIG.use_up), CONFIG.use_words .. g.name)
			if ok and type(id) == "number" then
				tips[g.key] = { id = id, x = p.x, y = p.y }
				vise.log(TAG .. string.format("the %s's prompt (%d) is at %.1f %.1f %.1f", g.name, id, p.x, p.y, p.z + (g.up or CONFIG.use_up)))
			else
				g.tip_failed = clock
				vise.log(TAG .. "the game made no prompt for the " .. g.name .. ": " .. tostring(id))
			end
		end
	end
end

-- ---- The Cook (set 133) ---------------------------------------------------------------------------
local SELL = CONFIG.seller
local DIRS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }
local man = nil      -- { x, y, z, h: where he stands; hx, hy, hh: his place as set; found, blip, near, route, ... }
do
	local x, y, z, h = string.match(SELL.home, "^%s*(-?[%d.]+)%s*,%s*(-?[%d.]+)%s*,%s*(-?[%d.]+)%s*,%s*(-?[%d.]+)%s*$")
	x, y, z, h = tonumber(x), tonumber(y), tonumber(z), tonumber(h)
	if SELL.on and x and y and z and h then
		man = { x = x, y = y, z = z, h = h, hx = x, hy = y, hh = h, found = SELL.search <= 0, near = false, n = 0 }
		-- a free spot found for this place before
		local ok, text = pcall(CONFIG.sv_get, "cook_spot")
		local home, fx, fy, fh = string.match(type(text) == "string" and text or "", "^(.-)|(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)$")
		if ok and home == SELL.home and tonumber(fx) and tonumber(fy) and tonumber(fh) then
			man.x, man.y, man.h, man.found = tonumber(fx), tonumber(fy), tonumber(fh), true
		end
	end
end

-- How far he is and which way (x runs east, y north).
local function man_far(x, y)
	local dx, dy = man.x - x, man.y - y
	return math.sqrt(dx * dx + dy * dy), DIRS[math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1]
end

-- Walkable ground at this point (the game's navmesh within a metre of it)? nil: no answer.
local function ground_at(x, y, z)
	local ok, nx, ny = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, 3.0, 3)
	if not ok or type(nx) ~= "number" or type(ny) ~= "number" then
		return nil
	end
	return not (nx == 0 and ny == 0) and (nx - x) ^ 2 + (ny - y) ^ 2 <= 1.0
end

-- Room for him, for you in front of him and for the van behind him, and none of it a road?
local function spot_free(x, y, z, h)
	local rad = math.rad(h)
	local fx, fy, back = -math.sin(rad), math.cos(rad), SELL.van_back
	for _, o in { { 0, 0 }, { -back, 0 } } do
		local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x + fx * o[1], y + fy * o[1], z)
		if ok and road == true then
			return false
		end
	end
	for _, o in { { 0, 0 }, { 1.5, 0 }, { -back, 0 }, { -back - 2.5, 0 }, { -back, 1.3 }, { -back, -1.3 }, { -back - 2.5, 1.3 }, { -back - 2.5, -1.3 } } do
		local g = ground_at(x + fx * o[1] - fy * o[2], y + fy * o[1] + fx * o[2], z)
		if g ~= true then
			return g
		end
	end
	return true
end

-- One try a tick: his place as set, then three rings of eight spots around it, each facing four ways.
local function man_search(d)
	local i = man.try or 0
	local ring, dir, turn = 0, 0, i
	if i >= 4 then
		ring, dir, turn = 1 + math.floor((i - 4) / 32), math.floor((i - 4) / 4) % 8, (i - 4) % 4
	end
	man.try = i + 1
	local done, hit = nil, false
	if ring > (SELL.rings or 3) then
		done = "no free spot within " .. SELL.search .. " m: he stands at his place as it is set"
	else
		local a, r = dir * math.pi / 4, ring * SELL.search / (SELL.rings or 3)
		local x, y, h = man.hx + math.sin(a) * r, man.hy + math.cos(a) * r, (man.hh + turn * 90) % 360
		local free = spot_free(x, y, man.z, h)
		if free == nil then
			done = "the game gave no answer about the ground: he stands at his place as it is set"
		elseif free then
			hit = true
			man.x, man.y, man.h = x, y, h
			pcall(CONFIG.sv_set, "cook_spot", string.format("%s|%.2f,%.2f,%.1f", SELL.home, x, y, h))
			done = string.format("a free spot %.0f m from his place as set: %.2f %.2f, facing %.0f (try %d)", r, x, y, h, i + 1)
		end
	end
	if done ~= nil and not hit and d ~= nil and d >= 40 then
		-- set 235: looked for from further off, where the game may not know the ground yet:
		-- no verdict; the search runs once more when you are within 40 m
		man.try, man.far_tried = nil, true
		vise.log(TAG .. "the Cook: no spot found from " .. math.floor(d) .. " m off; looked for again closer by")
	elseif done ~= nil then
		man.try, man.found = nil, true
		vise.log(TAG .. "the Cook: " .. done)
	end
end

-- Set 235: is there room for the van now? Not while you (4.5 m on foot, 9 m in a vehicle) or
-- another vehicle (5 m) are where its middle goes: it is asked for again with the next ask.
-- (Plugin 0.59.0 looks once more, at you, the moment it makes it.)
local function van_clear(x, y)
	local rad = math.rad(man.h)
	local vx, vy = man.x + math.sin(rad) * SELL.van_back, man.y - math.cos(rad) * SELL.van_back
	local d2 = (vx - x) ^ 2 + (vy - y) ^ 2
	if d2 > 30 * 30 then
		return true      -- you are far off: whatever stands there is the game's own business, as before
	end
	local okc, in_car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
	local keep = (okc and in_car == true) and (SELL.van_keep_car or 9) or (SELL.van_keep or 4.5)
	if d2 < keep * keep then
		return false
	end
	local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", vx, vy, man.z, SELL.van_other or 5, "0x0", 70)
	if ok and v ~= nil and vise.native.handle_valid(v) then
		local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", v)
		m = (okm and m ~= nil) and string.lower(string.gsub(tostring(m), "^0[xX]", "")) or ""
		m = string.rep("0", math.max(0, 16 - #m)) .. m
		if okm and m ~= string.lower(SELL.van_model) then
			return false      -- somebody's car stands there (his own van does not count)
		end
	end
	return true
end

-- His marker: one of the game's own, made once and kept (drug_ui.luau gives it its name).
local function man_blip_off()
	if man.blip then
		local b = buffer.create(4)
		buffer.writei32(b, 0, man.blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then
			vise.log("drug_dealer: UNBL " .. man.blip)      -- the plugin takes it off
		end
		man.blip = nil
	end
end

local function man_blip()
	if man.blip then
		local ok, there = blip_there(man.blip)
		if ok and there == false then
			man.blip = nil      -- the game dropped it
		elseif man.bx ~= man.x or man.by ~= man.y then
			man_blip_off()      -- he stands somewhere else now
		else
			return
		end
	end
	if DM_ok and not DMAP.ready(tick) then
		return      -- set 196: the markers' styles are not known yet
	end
	local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
		DM_ok and DMAP.style("cook", SELL.style) or vise.joaat(SELL.style), man.x, man.y, man.z)
	if ok and type(id) == "number" and id ~= 0 then
		man.blip, man.bx, man.by = id, man.x, man.y
		if not (DM_ok and DMAP.own("cook")) then      -- set 196c: the Cook's style has a picture of its own
			pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat(SELL.icon), true)
		end
		if SELL.lab_icon then
			vise.log("drug_dealer: ICON " .. id .. " lab")
		end
		pcall(vise.events.emit, "drug_map", "n|" .. id .. "|" .. SELL.name)
		vise.log(TAG .. string.format("the Cook's marker %d at %.1f %.1f %.1f", id, man.x, man.y, man.z))
	end
end

local function man_route(on)
	man.route = on
	vise.log("drug_dealer: ROUT 3" .. (on and string.format(" %.2f %.2f %.2f", man.x, man.y, man.z) or " off"))
end

-- Every tick while you are with him or a spot is being looked for, else about once a second.
-- Set 219 ("the cook gets agro at me"; the log: another mod's look at him said he was down
-- just before): he was only told to stand still, so whoever knocked him down had a fight
-- coming when he got up, and trouble around him could send him off. As the Plug since set 218:
-- every two seconds while you are near his spot, the nearest person there with his model is
-- him. The first time he is seen his tasks are cleared, he is told to stand still and what goes
-- on around him no longer moves him. Dead, or off his spot at two looks running, or (once he
-- was seen) nobody of his model there at five: his body is taken away, and the plugin's next
-- look puts a new one at the spot, who holds nothing against you. 30 seconds between two.
local function cook_stay()
	local K = CONFIG.keep
	if K == nil then
		K = { gone = 0, off = 0, last = -100000, calm = nil, seen = false }
		CONFIG.keep = K
	end
	if tick % 60 ~= 41 or man == nil or ped == nil or not cook_known() then
		return
	end
	local x, y = where()
	if x == nil or (man.x - x) ^ 2 + (man.y - y) ^ 2 > 60 * 60 then
		K.gone, K.off = 0, 0
		return
	end
	local again = function(why)
		if tick - K.last > 900 then
			K.gone, K.off, K.last, K.calm = 0, 0, tick, nil
			vise.log(TAG .. "the Cook " .. why .. ": his body is taken away and asked for again at his spot")
			vise.log("drug_dealer: COOK D")
			man.asked, man.n = nil, 0
		end
	end
	local out = buffer.create(16)
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", man.x, man.y, man.z + 0.5, 8.0,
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
		if m ~= string.lower(SELL.ped_model) then
			return      -- somebody else is closer to it
		end
		K.gone, K.seen = 0, true
		local okd, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", h)
		if okd and dead == true then
			return again("is dead")
		end
		local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		if okc and type(hx) == "number" and (hx - man.x) ^ 2 + (hy - man.y) ^ 2 > 2.5 * 2.5 then
			K.off += 1
			if K.off >= 2 then
				return again(string.format("is %.1f m off his spot", math.sqrt((hx - man.x) ^ 2 + (hy - man.y) ^ 2)))
			end
		else
			K.off = 0
		end
		if K.calm ~= h then
			K.calm = h
			pcall(N, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h->", h)
			pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
			local okb = pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
			vise.log(TAG .. "the Cook stays put: what goes on around him no longer moves him" .. (okb and "" or " (the call failed)"))
		end
		return
	end
	K.gone += 1
	if K.seen and K.gone >= 5 then
		again("is not at his spot")
	end
end

-- Set 238: while you are within his lock_reach, is the game's lock-on on him? Looked at every
-- 15 ticks; what changes is logged (30 lines a session), with whether the plugin's prompt is
-- asked for at that moment, so the log tells what you saw on him. (The plugin's own lock-on
-- lines stop after a few in a session.)
local lock_seen = { on = false, said = 0, at = 0 }
local function lock_look(d, can)
	if tick - lock_seen.at < 15 or lock_seen.said >= 30 then
		return
	end
	lock_seen.at = tick
	local out = buffer.create(16)
	local ok, found = pcall(N, "PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,i32,b->b", 0, out, 0, true)
	local h = buffer.tostring(out)
	local on = false
	if ok and found == true and vise.native.handle_valid(h) then
		local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
		m = (okm and m ~= nil) and string.lower(string.gsub(tostring(m), "^0[xX]", "")) or ""
		m = string.rep("0", math.max(0, 16 - #m)) .. m
		if m == string.lower(SELL.ped_model) then
			local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
			on = okc and type(hx) == "number" and type(hy) == "number" and (hx - man.x) ^ 2 + (hy - man.y) ^ 2 < 3 * 3
		end
	end
	if on ~= lock_seen.on then
		lock_seen.on = on
		lock_seen.said += 1
		vise.log(string.format("%sthe Cook: %s at %.1f m (his list %s)", TAG, on and "you are locked on to him" or "no longer locked on to him",
			d, can and "opens on a press" or menu ~= nil and ("thought up: " .. tostring(menu)) or place ~= nil and "waits: a piece is being put down"
				or "waits: you are in the middle of a cook"))
	end
end

local function man_step()
	man.reach = false      -- set 238: set again below while you are within his lock_reach
	if not cook_known() then
		return
	end
	if man.blip == nil or tick % 150 == 11 then
		man_blip()
	end
	local x, y = where()
	if x == nil then
		return
	end
	local d = man_far(x, y)
	if man.route and d < SELL.route_end then
		man_route(false)
	end
	if d > SELL.ped_range then
		man.near, man.asked, man.n = false, nil, 0
		return
	end
	if not man.found then
		-- set 235: four tries a tick (was one: up to 100 ticks), and from search_from metres off
		if d < 40 or (d < (SELL.search_from or 40) and not man.far_tried) then
			for _ = 1, 4 do
				if not man.found and (d < 40 or not man.far_tried) then
					man_search(d)
				end
			end
		end
		return
	end
	-- Set 138: his name over his head while he has a body (drug_ui.luau draws it).
	local t = (key_down(SELL.lock_alive) and SELL.tag_name ~= "") and string.format("cook|%s|%.2f|%.2f|%.2f", SELL.tag_name, man.x, man.y, man.z) or "cook|"
	if t ~= man.tag or clock - (man.tag_at or 0) > 10 then
		man.tag, man.tag_at = t, clock
		pcall(vise.events.emit, "drug_tag", t)
	end
	-- He and his van: asked of the plugin, which leaves what is there alone. (The van comes
	-- once he stands there, so the first asks follow each other quickly.)
	if man.asked == nil or clock - man.asked > (man.n < 8 and 1.5 or 8) then
		man.asked, man.n = clock, man.n + 1
		vise.log(string.format("drug_dealer: COOK S %.2f %.2f %.2f %.1f %s", man.x, man.y, man.z, man.h, SELL.ped_model))
		if van_clear(x, y) then      -- set 235
			vise.log(string.format("drug_dealer: COOK C %s %.1f %d", SELL.van_model, SELL.van_back, SELL.van_door))
			man.van_held = nil
		elseif not man.van_held then
			man.van_held = true
			vise.log(TAG .. "the Cook's van is not asked for: you or a vehicle are where it goes")
		end
		if man.n == 1 then
			vise.log("drug_dealer: COOK T " .. SELL.lock_text)
		end
	end
	local near = d <= SELL.range
	if near ~= man.near then
		man.near, man.since, man.offered = near, clock, false
		if near and menu == nil then
			say("The Cook: lock on to him (hold the left trigger) and press " .. ((pad and ps) and "Triangle" or "Y") .. " for supplies.")
		end
	end
	-- Set 238: his list goes when you walk off: past `range`, or (opened from further off, see
	-- below) a few metres past where you stood when it opened. (Was: only as you crossed `range`.)
	if menu == "buy" and shop and d > ((man.open_d or 0) > SELL.range and man.open_d + 2 or SELL.range) then
		hide()
	end
	-- Set 235 ("cook just comes up as guard after interacting with him once", "i cant buy
	-- anything from him"): `cook == nil` stood here, so with a batch cooking at the lab (five
	-- minutes, set 156) or done and not yet collected (kept for good, over restarts too, set
	-- 163) his prompt was never asked for and a press did nothing. Only a cook you are in the
	-- middle of with your hands (on your way to the piece, taking, staying for it) still does.
	local hands_free = cook == nil or (cook.go == nil and cook.take == nil and (cook.ready or (not cook.r.stay and not CONFIG.minigame)))
	-- Set 238 ("The cook is called guard for some reason"): the helper plugin shows its prompt
	-- ("The Cook") on him, and hears the press, only while this script asks for it (lock_key,
	-- every tick: the plugin keeps it 250 ms). It was asked only within `range` (4 m), with no
	-- list up, hands free and nothing being put down. Locked on to him at any other moment (from
	-- 5 m or more, while one of this script's lists was thought up, mid-cook, placing a piece)
	-- there was no prompt of ours: what showed is presumably what the game itself puts on him
	-- ("Guard"; no text of the mod's says it), and Triangle did nothing.
	-- Now it is asked whenever he has a body and you are within `lock_reach`, and a press is
	-- always answered: his list (shown again if it is thought up), or why not.
	local alive = key_down(SELL.lock_alive)
	man.reach = alive and d <= math.max(SELL.range, SELL.lock_reach or 0)
	if man.reach then
		lock_look(d, alive and menu == nil and hands_free and place == nil)
		if key_down(SELL.lock_key) then
			local why = ((menu == "buy" or menu == "buyg") and shop) and "list again"
				or menu ~= nil and "another list is up"
				or place ~= nil and "putting a piece down"
				or not hands_free and "in the middle of a cook"
				or "list"
			vise.log(string.format("%sthe Cook: locked on and pressed at %.1f m: %s", TAG, d, why))
			if why == "list again" then
				show()
			elseif why == "list" then
				man.offered, man.open_d = true, d
				menu, menu_row, shop = "buy", 1, true
				return true      -- the list is shown by the tick routine
			elseif clock - (man.no_at or -100) > 3 then
				man.no_at = clock
				say(why == "in the middle of a cook" and "The Cook: finish the cook you started first."
					or why == "putting a piece down" and "The Cook: put the piece down first (or back out of it)."
					or "The Cook: close the list that is up first.")
			end
		end
	end
	if near and menu == nil and hands_free and place == nil and not alive and not man.offered and clock - man.since > 6 then
		vise.log(TAG .. "the Cook has no body the plugin can tell a lock-on to: his list opens by itself")
		man.offered, man.open_d = true, d
		menu, menu_row, shop = "buy", 1, true
		return true      -- the list is shown by the tick routine
	end
end

-- ---- Buying -------------------------------------------------------------------------------------
local function buy(s)
	if s.once and have[s.key] > 0 then
		say("You already have a " .. s.name .. ".")
	elseif pay ~= nil or add ~= nil then
		say("Still paying for the last one...")
	else
		pay = { s = s, at = clock }
		pcall(vise.events.emit, "drug_cmd", "p|cpay|" .. s.price)
	end
end

local function got(s, kept_by_mod)
	if kept_by_mod then
		have[s.key] += 1
		keep(s.key)
		grow_tell(false)
	end
	say("Bought " .. s.name .. " for $" .. s.price .. ". " .. (s.once and (station(s.key)
			and "Set it up at a drug lab: Set up the gear." or "It is yours for good.")
		or ("You have " .. count(s.key) .. (s.item ~= nil and not kept_by_mod and " (in your inventory)." or "."))))
	resend = menu ~= nil
end

-- A game item on its way into your inventory: asked of the helper plugin, one way at a time
-- (as drug_dealer.luau packs a joint); if the game takes none of them the mod keeps it.
local function add_step()
	if quantity(add.s.item) > add.before then
		local s = add.s
		add = nil
		got(s, false)
		return
	end
	add.wait -= 1
	if add.wait > 0 then
		return
	end
	add.attempt += 1
	if add.attempt > 8 or ped == nil then
		local s = add.s
		add = nil
		vise.log(TAG .. "the game took no " .. s.name .. " into the inventory: kept by the mod")
		got(s, true)
		return
	end
	add.wait = 30
	vise.log("drug_dealer: INV A " .. string.format("%08x", add.s.item) .. " 1 " .. ped_hex() .. " " .. add.attempt)
end

-- Set 139: the cooked items go into your inventory one at a time (a Stash Bag first, as the
-- Plug's deals do); after 8 tries without one, the rest goes into the stash on you as grams.
local BAG = 0x8c703474
local function hand_ask()
	hand.wait = 30
	local what = hand.bag and BAG or hand.hash
	vise.log("drug_dealer: INV A " .. string.format("%08x", what) .. " 1 " .. ped_hex() .. " " .. hand.attempt)
end
local function hand_done(kept)
	local h = hand
	hand = nil
	local given = h.n - h.left
	if kept and h.left > 0 then
		pcall(vise.events.emit, "drug_give", h.drug .. "=" .. h.left * h.per)
		vise.log(TAG .. "the game took " .. given .. " of " .. h.n .. " " .. h.label .. " into the inventory: the rest kept as grams")
	end
	local word = h.word or "Cooked"
	local count = h.drug == "THC Vapes" or h.drug == "Acid" or h.drug == "Percocets" or h.drug == "Steroids" or h.drug == "Purple Drank"      -- (set 216)
	if given == 0 then
		say(word .. ": " .. h.n * h.per .. (count and " " or " g of ") .. h.drug .. " is in the stash on you (the game took no " .. h.label .. ").")
	else
		say(word .. ": " .. given .. " " .. h.label .. " in your inventory" .. (h.per > 1 and (" (" .. h.per .. (count and "" or " g") .. " each)") or "") .. "."
			.. (h.left > 0 and (" The rest is in the stash on you.") or ""))
	end
end
local function hand_step()
	if ped == nil or inv == nil then
		return
	end
	if hand.bag then
		if quantity(BAG) > 0 then
			hand.bag, hand.attempt, hand.before = false, 0, quantity(hand.hash)
			hand_ask()
			return
		end
	else
		local q = quantity(hand.hash)
		if q > hand.before then
			hand.left -= q - hand.before
			hand.before, hand.attempt = q, 0
			if hand.left <= 0 then
				hand.left = 0
				hand_done(false)
				return
			end
			hand_ask()
			return
		end
	end
	hand.wait -= 1
	if hand.wait > 0 then
		return
	end
	hand.attempt += 1
	if hand.attempt > 8 then
		hand_done(true)
		return
	end
	hand_ask()
end

-- ---- Workers (set 147; see CONFIG.work) ------------------------------------------------------------
local function batch_cost(r)
	local c = W.wage
	for key, n in r.needs do
		local sp = supply(key)
		c += (sp and sp.price or 0) * n
	end
	if r.uses then
		c += (W.buy[r.uses[1]] or 0) * r.uses[2]
	end
	return c
end

local function work_name(w)
	return w.g == "grow" and (growers_of(w) > 1 and "growers" or "grower") or (station(w.g).name .. " cook")
end
if CREW then      -- set 237 (crew): "your Pill press cook Deon"
	local plain = work_name
	work_name = function(w) return CREW.title(w, plain(w)) end
end

-- What waits at a worker, in words.
local function work_what(w)
	if w.g == "grow" then
		return w.held // 28 .. " oz of Weed"
	end
	local r = CONFIG.recipes[w.r]
	return w.held .. (w.held == 1 and " batch" or " batches") .. " of " .. r.drug .. " (" .. w.held * r.out .. (r.each and "" or " g") .. ")"
end

-- The growers' kitchens, for drug_grow.luau (it waters, harvests and plants there).
local function growers_tell()
	local keys = {}
	for _, w in workers do
		if w.g == "grow" then
			table.insert(keys, w.k .. ":" .. ((w.broke or w.rest) and 0 or growers_of(w)))      -- set 153: "<kitchen>:<growers>" (set 157: 0 while BuckMe is short; set 229: and on a break)
		end
	end
	pcall(vise.events.emit, "drug_grow", "growers|" .. table.concat(keys, ","))
end

-- Paid: what it was for happens.
local function work_paid(job)
	if job.act == "hire" then
		local g, p = job.g, placed[job.g.key]
		if g == nil or work_find(job.k, g.key) then
			return
		end
		local first = 1
		for i, r in CONFIG.recipes do
			if r.at == g.key then
				first = i
				break
			end
		end
		table.insert(workers, { k = job.k, g = g.key, r = first, x = p and p.x or job.x, y = p and p.y or job.y,
			z = p and p.z or job.z, h = p and p.h or 0, held = 0, owed = 0, t = 0 })
		local r = CONFIG.recipes[first]
		say(g.name .. " cook hired: he turns out " .. r.drug .. " batch after batch, even while you're away."
			.. " Each restock comes from your BuckMe. Collect here (Workers).")
	elseif job.act == "grow" then
		if work_find(job.k, "grow") then
			return
		end
		table.insert(workers, { k = job.k, g = "grow", r = 1, x = job.x, y = job.y, z = job.z, h = 0, held = 0, owed = 0, t = 0 })
		growers_tell()
		say("Grow room ready: up to 12 pots. Your grower tends " .. W.grower_pots .. " of them; hire more in TRAP (SPOTS). Each plant is paid from your BuckMe. Collect here (Workers).")
	elseif job.act == "grower" then      -- set 153
		local w = work_find(job.k, "grow")
		if w == nil or growers_of(w) >= W.growers_most then
			return
		end
		w.r = growers_of(w) + 1
		growers_tell()
		say("Another grower hired: " .. w.r .. " growers tend up to " .. w.r * W.grower_pots .. " pots here.")
	elseif job.act == "collect" then
		local n = 0
		for _, w in workers do
			if w.k == job.k and w.held > 0 and (job.w == nil or job.w == w) then      -- set 163: job.w, one worker (locked on to)
				if w.g == "grow" then
					table.insert(hands, { drug = "Weed", grams = w.held, word = "Collected from your grower" })
				else
					local r = CONFIG.recipes[w.r]
					table.insert(hands, { drug = r.drug, grams = w.held * r.out, word = "Collected from your " .. work_name(w) })
				end
				if CREW then CREW.collected(w, hands[#hands]) end      -- set 237 (crew)
				w.held, w.owed, w.full = 0, 0, false
				n += 1
			end
		end
		vise.log(TAG .. "workers: collected from " .. n .. " at " .. job.k)
	elseif job.act == "bail" and CREW then      -- set 237 (crew): his lawyer is paid
		CREW.bailed(job.w)
	end
	work_dirty = true
	work_save()
	resend = menu ~= nil
end

local function work_pay(job, dollars)
	if pay ~= nil or add ~= nil then
		say("Still paying for the last one...")
		return
	end
	pay = { work = job, at = clock }
	-- set 149: hiring from the app is paid from BuckMe; collecting at the stove from your cash
	pcall(vise.events.emit, "drug_cmd", (job.act == "collect" and "p|cpay|" or "p|bpay|") .. dollars)
end

-- Collecting at drug lab k: everybody's (the Workers list) or one worker's (set 163: locked on to him).
work_collect = function(k, only)
	local owed, what = 0, {}
	for _, w in workers do
		if w.k == k and w.held > 0 and (only == nil or only == w) then
			owed += w.owed
			table.insert(what, work_what(w))
		end
	end
	if #what == 0 then
		if only ~= nil then
			local why = only.g == "grow" and "no Weed harvested yet"
				or only.broke and "he stopped: BuckMe is short for his restock"
				or only.away and "his " .. station(only.g).name .. " is not set up"
				or string.format("his next batch isn't done yet", math.max(1, math.ceil((W.minutes * 60 - (only.t or 0)) / 60)))
			say("Your " .. work_name(only) .. " has nothing for you yet: " .. why .. ".")
		else
			say("Nothing waits for you here yet.")
		end
	elseif owed > 0 then      -- (from before set 157)
		say("Collecting " .. table.concat(what, ", ") .. " for $" .. owed .. ".")
		work_pay({ act = "collect", k = k, w = only }, owed)
	else
		say("Collected " .. table.concat(what, ", ") .. ".")
		work_paid({ act = "collect", k = k, w = only })
	end
end


local function work_pick(row)
	local a = work_map[row]
	local k = stove ~= nil and stove.key or nil
	if a == nil or k == nil then
		return
	end
	local x, y, z = where()
	if a[1] == "hire" then
		if gear_key ~= k or placed[a[2].key] == nil then
			say("Set up the " .. a[2].name .. " here first (Set up the gear).")
		else
			work_pay({ act = "hire", k = k, g = a[2], x = x, y = y, z = z }, W.hire)
		end
	elseif a[1] == "grow" then
		work_pay({ act = "grow", k = k, x = stove.x, y = stove.y, z = stove.z }, W.room)
	elseif a[1] == "phone" then
		say("Hire cooks and grow rooms in the TRAP app, page SPOTS, while you're at this drug lab.")
	elseif a[1] == "make" then
		local w = a[2]
		if w.g == "grow" then
			local one = growers_of(w) == 1
			say("Your " .. work_name(w) .. (one and " tends " or " tend ") .. growers_of(w) * W.grower_pots .. " pots and " .. (one and "has " or "have ")
				.. work_what(w) .. " for you"
				.. (w.owed > 0 and (" (you pay $" .. w.owed .. ")") or "") .. ".")
			return
		end
		local list = {}
		for i, r in CONFIG.recipes do
			if r.at == w.g then
				table.insert(list, i)
			end
		end
		local i = table.find(list, w.r) or 0
		if #list > 1 and w.held > 0 then      -- what he made is collected first, as what it is
			say("Your " .. work_name(w) .. " makes " .. CONFIG.recipes[w.r].drug .. ". Collect his " .. work_what(w)
				.. " first, then he can make " .. CONFIG.recipes[list[i % #list + 1]].drug .. ".")
		elseif #list > 1 then
			w.r, w.t = list[i % #list + 1], 0
			work_dirty = true
			work_save()
			say("Your " .. work_name(w) .. " makes " .. CONFIG.recipes[w.r].drug .. " now.")
			resend = true
		else
			say("Your " .. work_name(w) .. " makes " .. CONFIG.recipes[w.r].drug .. ". Waiting for you: " .. work_what(w)
				.. (w.owed > 0 and (", you pay him $" .. w.owed) or "") .. ".")
		end
	elseif (a[1] == "bail" or a[1] == "swap") and CREW then      -- set 237 (crew)
		resend = CREW.pick(a, work_pay, k) or resend
	elseif a[1] == "collect" then
		work_collect(k, nil)
	elseif a[1] == "rest" then      -- set 229
		local n, grow = 0, false
		for _, w in workers do
			if w.k == k then
				w.rest = a[2]
				n += 1
				grow = grow or w.g == "grow"
			end
		end
		if CREW then CREW.hold(workers) end      -- set 237 (crew)
		work_dirty = true
		work_save()
		if grow then
			growers_tell()
		end
		vise.log(TAG .. "workers: " .. n .. " at " .. k .. (a[2] and " on a break" or " back to work"))
		if a[2] then
			say("Your workers at this drug lab are on a break: nothing is made" .. (grow and " or planted" or "")
				.. " and no restock is paid. What they made stays to collect.")
		else
			say("Your workers at this drug lab are back at work.")
		end
		resend = true
	elseif a[1] == "go" then
		local w = a[2]
		if w.held > 0 then
			say("Collect what your " .. work_name(w) .. " made first.")
			return
		end
		table.remove(workers, table.find(workers, w))
		work_save()
		if w.g == "grow" then
			growers_tell()
		end
		say("Your " .. work_name(w) .. " is gone.")
		menu_row = 1
		resend = true
	end
end

-- Set 148: the TRAP app's rows for hiring (page SPOTS, "@name:dollars:can:word"), sent when they
-- change. At a kitchen of yours: a cook for each piece without one (grey until it is set up
-- there) and the grow room; elsewhere one grey row saying where.
local phone_sent = nil
local function phone_rows()
	local rows = ""
	if tier >= W.level then
		local k = stove ~= nil and stove.key or nil
		if k == nil then
			rows = "|@Hire workers at a drug lab:" .. W.hire .. ":0:none"
		else
			for _, g in CONFIG.gear do
				if not work_find(k, g.key) then
					rows ..= "|@Hire " .. g.name .. " cook:" .. W.hire .. ":" .. ((gear_key == k and placed[g.key]) and "1" or "0") .. ":w" .. g.key
				end
			end
			local gw = work_find(k, "grow")
			if not gw then
				rows ..= "|@Make grow room:" .. W.room .. ":1:wroom"
			elseif growers_of(gw) < W.growers_most then      -- set 153
				rows ..= "|@Hire another grower:" .. W.grower_hire .. ":1:wgrower"
			end
		end
	end
	if rows ~= phone_sent then
		phone_sent = rows
		pcall(vise.events.emit, "drug_work_rows", rows)
	end
end

-- A hiring row of the app was picked ("w" and the piece's key, or "room").
local function phone_hire(what)
	local k = stove ~= nil and stove.key or nil
	if tier < W.level then
		say(CONFIG.RW and CONFIG.RW.work or "Nobody works for you yet. Make a bigger name first.")
	elseif k == nil then
		say("Go to a drug lab of yours to hire workers for it.")
	elseif what == "room" then
		if not work_find(k, "grow") then
			work_pay({ act = "grow", k = k, x = stove.x, y = stove.y, z = stove.z }, W.room)
		end
	elseif what == "grower" then      -- set 153
		local gw = work_find(k, "grow")
		if gw == nil then
			say("Make this drug lab a grow room first.")
		elseif growers_of(gw) >= W.growers_most then
			say("This grow room has its " .. W.growers_most .. " growers.")
		else
			work_pay({ act = "grower", k = k }, W.grower_hire)
		end
	else
		local g = station(what)
		if g == nil or work_find(k, g.key) then
			return
		elseif gear_key ~= k or placed[g.key] == nil then
			say("Set up the " .. g.name .. " at this drug lab first (Set up the gear).")
		else
			local x, y, z = where()
			work_pay({ act = "hire", k = k, g = g, x = x, y = y, z = z }, W.hire)
		end
	end
end

-- Set 157 ("give them wages they take from me everytime they restock"): each restock (a cook's
-- supplies for a batch and his cut; a grower's seed and cut for each plant) is paid from BuckMe
-- as it happens. A worker whose BuckMe payment is refused stops (a grow room's growers stop
-- tending) and asks again every retry seconds. Growers' plants are paid for together, every
-- charge_every seconds.
local charges = {}      -- { w, dollars }: one at a time, through drug_plug.luau ("p|bpay|<dollars>")
local function charge(w, dollars)
	if dollars <= 0 or clock < (w.retry or 0) or w.rest then      -- set 229: nothing is asked for on a break
		return
	end
	for _, c in charges do
		if c.w == w then
			return
		end
	end
	table.insert(charges, { w = w, dollars = dollars })
end

local function charge_step()
	for _, w in workers do      -- growers: what they planted since the last payment
		if w.g == "grow" and (w.debt or 0) > 0 and clock >= (w.next or 0) then
			w.next = clock + W.charge_every
			charge(w, w.debt)
		end
	end
	local c = charges[1]
	if c == nil or pay ~= nil or add ~= nil then
		return
	end
	if table.find(workers, c.w) == nil then      -- let go meanwhile
		table.remove(charges, 1)
		return
	end
	pay = { charge = c, at = clock }
	pcall(vise.events.emit, "drug_cmd", "p|wpay|" .. c.dollars)
end

local function charge_done(c, ok)
	table.remove(charges, table.find(charges, c) or 1)
	local w = c.w
	local was = w.broke
	if ok then
		w.broke, w.fails, w.told = false, 0, false
		if w.g == "grow" then
			w.debt = math.max(0, (w.debt or 0) - c.dollars)
			say("Your " .. work_name(w) .. " restocked: $" .. c.dollars .. " from BuckMe.")
		else
			w.stock = true
			say("Your " .. work_name(w) .. " restocked: $" .. c.dollars .. " from BuckMe.")
		end
	else
		w.fails = (w.fails or 0) + 1
		w.retry = clock + W.retry
		if w.fails >= 2 then      -- (one refusal may be drug_plug.luau busy with another payment)
			w.broke = true
			if not w.told then
				w.told = true
				say("Your " .. work_name(w) .. " stopped: BuckMe does not have $" .. c.dollars .. " for the restock. Back to work when it does.")
			end
		end
	end
	if w.g == "grow" and was ~= w.broke then
		growers_tell()
	end
	work_dirty = true
end

pcall(vise.events.on, "drug_raids_ask", function()      -- set 237
	W.rd_ask = true
end)
if CREW then      -- set 237 (crew)
	CREW.start({ tag = TAG, N = N, say = say, sv_get = CONFIG.sv_get, sv_set = CONFIG.sv_set, most = W.most, secs = W.minutes * 60,
		drug = function(w) return CONFIG.recipes[w.r].drug end, tell = growers_tell, touch = function() work_dirty = true end })
end
-- Once a second: the batches, and the cooks at their pieces while you are near.
local function work_step()
	local dt = work_clock ~= nil and clock - work_clock or 0
	work_clock = clock
	if CREW then CREW.cook_step(workers, dt, DM_ok and DMAP.mission) end      -- set 237 (crew)
	do      -- set 163: any worker of yours near (his lock-on prompt is asked for every tick then)
		local x, y = where()
		work_near = false
		for _, w in workers do
			if x ~= nil and ((w.g == "grow" and stove ~= nil and stove.key == w.k)
				or (w.g ~= "grow" and not w.away and not w.rest and (w.x - x) ^ 2 + (w.y - y) ^ 2 <= W.range ^ 2)) then
				work_near = true
			end
		end
	end
	if W.rd_ask then      -- set 237: lib\drug_raids.luau (in drug_plug.luau) asked how many work and how many are on a break
		local a, b = 0, 0
		for _, w in workers do
			a, b = a + ((w.rest or w.broke or w.away) and 0 or 1), b + (w.rest and 1 or 0)
		end
		W.rd_ask = nil
		pcall(vise.events.emit, "drug_raids", "w|" .. a .. "|" .. b)
	end
	charge_step()
	for _, w in workers do
		if w.g ~= "grow" then
			if gear_key == w.k and stove ~= nil and stove.key == w.k then      -- his piece as it stands now
				local p = placed[w.g]
				w.away = p == nil
				if p and (math.abs(p.x - w.x) > 0.01 or math.abs(p.y - w.y) > 0.01 or math.abs(p.z - w.z) > 0.01 or p.h ~= w.h) then
					w.x, w.y, w.z, w.h, w.fz = p.x, p.y, p.z, p.h, nil
					work_dirty = true
				end
			end
			if not w.away and not w.rest and w.held < W.most and not w.stock then      -- set 157: he restocks first, paid from BuckMe
				charge(w, batch_cost(CONFIG.recipes[w.r]))
			end
			if not w.away and not w.rest and w.stock and w.held < W.most and dt > 0 and dt < 600 then
				local r, secs = CONFIG.recipes[w.r], W.minutes * 60
				w.t += dt
				if w.t >= secs then
					w.t = 0
					w.held += 1
					w.stock = false      -- set 157: the next batch is restocked (and paid) again
					work_dirty = true
					vise.log(TAG .. "workers: the " .. work_name(w) .. " made a batch of " .. r.drug .. " (" .. w.held .. " wait)")
				end
				if w.held >= W.most then
					w.t = 0
					if not w.full then
						w.full = true
						say("Your " .. work_name(w) .. ": " .. work_what(w) .. " waiting. He stops till you collect.")
					end
				end
			end
		end
	end
	if work_dirty and clock - work_saved > 20 then
		work_save()
	end
	phone_rows()
	-- The cooks you are near stand at their pieces (slots 1 to 3).
	local x, y = where()
	local near = {}
	if x ~= nil then
		for _, w in workers do
			if w.g ~= "grow" and not w.away and not w.rest and (w.x - x) ^ 2 + (w.y - y) ^ 2 <= W.range ^ 2 then
				table.insert(near, w)
			end
		end
		table.sort(near, function(a, b)
			return (a.x - x) ^ 2 + (a.y - y) ^ 2 < (b.x - x) ^ 2 + (b.y - y) ^ 2
		end)
	end
	for slot = 1, 3 do
		local w = near[slot]
		work_at[slot] = w      -- set 163
		if w == nil then
			if work_shown[slot] ~= nil then
				work_shown[slot] = nil
				vise.log("drug_dealer: WORK D " .. slot)
			end
		else
			local rad = math.rad(w.h)
			local wx, wy = w.x - math.sin(rad) * W.back, w.y + math.cos(rad) * W.back
			if w.fz == nil and (w.x - x) ^ 2 + (w.y - y) ^ 2 < 40 ^ 2 then      -- the floor he stands on
				local g = surface_at(wx, wy, w.z + 0.3)
				w.fz = (g ~= nil and g > w.z - 1.6) and g or w.z
			end
			local g = station(w.g)
			local a = g.anim or CONFIG.anim
			local spot = string.format("%.2f %.2f %.2f %.1f", wx, wy, w.fz or w.z, (w.h + 180) % 360)
			if work_shown[slot] ~= spot or tick % 1800 == 11 then
				work_shown[slot] = spot
				vise.log(string.format("drug_dealer: WORK S %d %s %s %08x %08x", slot, spot, W.model, a[1], a[2]))
			end
		end
	end
end

-- What waits to be handed over goes in as the game's own items, one lot at a time (set 147).
local function hands_step()
	local h = table.remove(hands, 1)
	if CREW then CREW.handed(h) end      -- set 237 (crew)
	local it = CONFIG.as_item and CONFIG.items[h.drug]
	if it and ped ~= nil and inv ~= nil then
		local per = it[3] or 28
		local n = h.grams // per
		if n >= 1 then
			if h.grams - n * per > 0 then
				pcall(vise.events.emit, "drug_give", h.drug .. "=" .. (h.grams - n * per))
			end
			hand = { drug = h.drug, hash = it[1], label = it[2] or h.drug, per = per, n = n, left = n, attempt = 0, wait = 0,
				bag = quantity(BAG) < 1, before = quantity(it[1]), word = h.word }
			vise.log(TAG .. h.word .. ": " .. h.drug .. ", " .. n .. " " .. hand.label .. " into the inventory")
			hand_ask()
			return
		end
	end
	pcall(vise.events.emit, "drug_give", h.drug .. "=" .. h.grams)
	say(h.word .. ": " .. h.grams .. (h.drug == "THC Vapes" and " " or " g of ") .. h.drug .. " is in the stash on you.")
end

local function pay_step()
	if paid ~= nil then
		local ok, s, job, c = paid == "1", pay.s, pay.work, pay.charge
		paid, pay = nil, nil
		if c ~= nil then      -- set 157
			charge_done(c, ok)
		elseif not ok then
			return      -- drug_plug.luau has said why
		elseif job ~= nil then
			work_paid(job)
		elseif s.item ~= nil and ped ~= nil and inv ~= nil then
			add = { s = s, before = quantity(s.item), attempt = 0, wait = 30 }
			vise.log("drug_dealer: INV A " .. string.format("%08x", s.item) .. " 1 " .. ped_hex() .. " 0")
		else
			got(s, true)
		end
	elseif clock - pay.at > 20 then
		if pay.charge ~= nil then
			charge_done(pay.charge, false)
		end
		pay = nil
	end
end

-- ---- The cook -----------------------------------------------------------------------------------
local function button()
	return pad and (ps and "X" or "A") or "Space"
end

local function stage_start()
	cook.pos, cook.dir, cook.turns, cook.age, cook.ticks = 0, 1, 0, 0, 0
	cook.mid = 0.25 + math.random() * 0.5
	cook.flash = nil
end

-- The cook begins: the ingredients go, you turn to the piece and work at it.
local function begin()
	local r = cook.r
	cook.go = nil
	-- The supplies go now: the mod's own first, a game item out of your inventory otherwise.
	for _, s in CONFIG.supplies do
		local n = r.needs[s.key] or 0
		local mine = math.min(n, have[s.key])
		have[s.key] -= mine
		keep(s.key)
		if n > mine and s.item ~= nil then
			cook.take = { item = s.item, before = quantity(s.item), attempt = 0, wait = 30, name = s.name }
			vise.log("drug_dealer: INV R " .. string.format("%08x", s.item) .. " " .. (n - mine) .. " " .. ped_hex() .. " 0 " .. cook.take.before)
		end
	end
	if r.uses then
		pcall(vise.events.emit, "drug_give", r.uses[1] .. "=-" .. r.uses[2])
	end
	-- Which way the piece (the stove) is from you; without one, the way you face.
	local x, y = where()
	local at = cook.at or stove
	if x ~= nil then
		local fx, fy, known = 0, 1, false
		if at ~= nil then
			local d = math.sqrt((at.x - x) ^ 2 + (at.y - y) ^ 2)
			if d > 0.2 then
				fx, fy, known = (at.x - x) / d, (at.y - y) / d, true
			end
		end
		if not known then
			local ok, ax, ay = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
			if ok and type(ax) == "number" and type(ay) == "number" then
				fx, fy = ax, ay
			end
		elseif CONFIG.face then
			-- set 189: SET_ENTITY_HEADING takes radians (degrees spun you, and the camera, a wrong way)
			pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, math.atan2(-fx, fy))
		end
	end
	anim_begin(cook.g and cook.g.anim or CONFIG.anim, false)
	if CONFIG.minigame then
		say("Cooking " .. r.drug .. ": press " .. button() .. " when the marker is in the bright part of the bar. Three times: "
			.. string.lower(table.concat(CONFIG.stages, ", ")) .. ".")
	else
		cook.left = r.seconds or CONFIG.cook_seconds
		local long = cook.left >= 60 and (math.floor(cook.left / 60 + 0.5) .. " minutes") or (cook.left .. " seconds")
		if r.stay then
			say("Cooking " .. r.drug .. ": stay at the " .. (cook.g and cook.g.name or "drug lab") .. " for " .. long .. ".")
		else      -- set 156
			say("Cooking " .. r.drug .. ": ready in " .. long .. ". You can leave; come back to the drug lab for it.")
		end
	end
	vise.log(TAG .. "cook started: " .. r.drug .. (cook.g and (" at the " .. cook.g.name) or " at the stove"))
	local lab = cook.at or stove      -- set 156: where it cooks, for its timer and for coming back
	if lab ~= nil then
		cook.spot = { x = lab.x, y = lab.y, z = lab.z, up = cook.g and 1.0 or 1.2,
			tip = cook.g and (cook.g.up or CONFIG.use_up) or CONFIG.stove_tip }      -- set 159: its timer prompt this high (set 165: on the hob)
	end
	cook.k, cook.ran = stove and stove.key or nil, 0
	cook_keep()
	if cook.take == nil and CONFIG.minigame then
		cook.stage = 1
		stage_start()
	end
end

local function start(r, here)
	local what = missing(r)
	if cook ~= nil then
		say("One cook at a time: the " .. cook.r.drug .. (cook.ready and (" is done: collect it from the " .. cook_where() .. ".") or " is still cooking."))
	elseif not in_kitchen and not here then
		say("Cooking is done at a drug lab of yours: pick the recipe there.")
	elseif what ~= nil then
		say("To cook " .. r.drug .. " you need " .. needs_text(r) .. ". Missing: " .. what .. ".")
	else
		hide()
		cook = { r = r, stage = 0, score = 0, take = nil, held = true }
		if r.at then
			cook.g, cook.at = station(r.at), placed[r.at]
			cook.go = clock + CONFIG.go_seconds
			local x, y = where()
			if x ~= nil and within(cook.at, x, y, CONFIG.reach) then
				begin()
			else
				say(r.drug .. " is made at the " .. cook.g.name .. ": go to it and the cook starts.")
			end
		else
			begin()
		end
	end
end

-- A piece's prompt was pressed: it makes what it makes. One that makes several things asks which.
local function piece_use(g)
	if cook ~= nil or place ~= nil or placed[g.key] == nil then
		return
	end
	local list = {}
	for i, r in CONFIG.recipes do
		if r.at == g.key then
			table.insert(list, i)
		end
	end
	vise.log(TAG .. "the " .. g.name .. "'s prompt was pressed")
	if #list == 1 then
		start(CONFIG.recipes[list[1]], true)
	elseif #list > 1 then
		use = { g = g, list = list }
		menu, menu_row, shop = "use", 1, true
		show()
	end
end

-- The game item is leaving your inventory: the cook waits for it.
local function take_step()
	local t = cook.take
	if quantity(t.item) < t.before then
		cook.take = nil
		if CONFIG.minigame then
			cook.stage = 1
			stage_start()
		end
		return
	end
	t.wait -= 1
	if t.wait > 0 then
		return
	end
	t.attempt += 1
	if t.attempt > 2 then
		say("Could not take the " .. t.name .. " out of your inventory: no cook. (Nothing else was used up.)")
		for _, s in CONFIG.supplies do      -- the mod's own supplies back
			if s.item == nil and (cook.r.needs[s.key] or 0) > 0 then
				have[s.key] += cook.r.needs[s.key]
				keep(s.key)
			end
		end
		cook_end()
		return
	end
	t.wait = 30
	vise.log("drug_dealer: INV R " .. string.format("%08x", t.item) .. " 1 " .. ped_hex() .. " " .. t.attempt .. " " .. t.before)
end

local function finish(walked)
	local r, score, g = cook.r, walked and 0 or cook.score, cook.g
	local slow_k = cook.k or (stove ~= nil and stove.key or nil)      -- set 237
	cook_end()
	if not walked and in_kitchen and r.stay then      -- the list again, on the row you cooked (set 156: a cook you stayed for)
		menu, resend = "main", true
	end
	if SLOW ~= nil and not walked and not CONFIG.minigame and SLOW.put(slow_k, r.drug, r.out, "Cooked", true) then      -- set 237: laid out at the lab, not handed over yet
		return
	end
	local unit = r.each and " " or " g of "
	local it = CONFIG.as_item and CONFIG.items[r.drug]
	if not walked and not CONFIG.minigame and it and hand == nil and ped ~= nil and inv ~= nil and r.out >= (it[3] or 28) then      -- set 139 (set 217: only what fills a whole item)
		local per = it[3] or 28
		local n = r.out // per
		if r.out - n * per > 0 then
			pcall(vise.events.emit, "drug_give", r.drug .. "=" .. (r.out - n * per))
		end
		hand = { drug = r.drug, hash = it[1], label = it[2] or r.drug, per = per, n = n, left = n, attempt = 0, wait = 0,
			bag = quantity(BAG) < 1, before = quantity(it[1]) }
		vise.log(TAG .. "cook over: " .. r.drug .. ", " .. n .. " " .. hand.label .. " into the inventory")
		hand_ask()
		return
	end
	if not walked and not CONFIG.minigame then      -- set 136: no timing game, the full amount
		pcall(vise.events.emit, "drug_give", r.drug .. "=" .. r.out)
		vise.log(TAG .. "cook over: " .. r.drug .. ", " .. r.out .. (r.each and "" or " g"))
		say("Cooked: " .. r.out .. unit .. r.drug .. " is in the stash on you.")
		return
	end
	local grade = score >= 5 and "PURE" or score >= 3 and "GOOD" or score >= 1 and "LOW" or nil
	vise.log(TAG .. "cook over: " .. r.drug .. ", score " .. score .. " of 6, " .. (grade or "ruined"))
	if grade == nil then
		if r.heat then
			pcall(vise.events.emit, "drug_heat", "add|" .. r.heat .. "|a cook went wrong")
		end
		say((walked and ("You walked away from the " .. (g and g.name or "drug lab") .. ": the ") or "The ") .. r.drug .. " is ruined and the ingredients are gone."
			.. (r.heat and " The smoke brought heat." or ""))
		return
	end
	local n = grade == "LOW" and math.floor(r.out * CONFIG.low_yield) or r.out
	pcall(vise.events.emit, "drug_give", r.drug .. "=" .. n)
	if grade == "PURE" then
		pure[r.drug] = (pure[r.drug] or 0) + n
		pcall(CONFIG.sv_set, "pure_" .. r.drug, pure[r.drug])
	end
	say(grade .. " batch: " .. n .. unit .. r.drug .. " is in the stash on you." .. (grade == "PURE"
		and " Clean work: it sells for more." or grade == "LOW" and " A weak one: half the amount." or ""))
end

-- How long this tick was, in seconds. While a cook runs the game's own clock is asked
-- (MISC::GET_GAME_TIMER, milliseconds); if the game does not give one, the time VISE hands the
-- tick; failing both, CONFIG.ticks_per_second.
local function real_step(dt)
	local s = (type(dt) == "number" and dt > 0.0005 and dt < 0.5) and dt or 1 / CONFIG.ticks_per_second
	if cook == nil or timer_ok == false then
		timer_ms = nil
		return s
	end
	local ok, ms = pcall(N, "MISC::GET_GAME_TIMER", "->i32")
	if not ok or type(ms) ~= "number" then
		timer_ok = false
		vise.log(TAG .. "the game gave no clock: the cook runs on the time VISE gives each tick")
		return s
	end
	if timer_ms ~= nil then
		local d = ms - timer_ms
		if d > 0 and d < 1000 then
			if timer_ok == nil then
				vise.log(TAG .. "the cook runs on the game's clock")
			end
			timer_ok, timer_still = true, 0
			s = math.min(d / 1000, 0.25)
		elseif timer_ok then
			s = 0      -- the same millisecond, or the game is paused
		else
			timer_still += 1
			if timer_still > 120 then
				timer_ok = false
				vise.log(TAG .. "the game's clock does not move: the cook runs on the time VISE gives each tick")
			end
		end
	end
	timer_ms = ms
	return s
end

-- Set 156: where the cook's timer goes on screen, this tick (cook_tm; nil: none).
local tmx, tmy = buffer.create(8), buffer.create(8)
local cook_tm = nil      -- (the overlay box; set 159: off, never set)
-- Set 159 ("the timers are still moving and look far away"): the time left is in a game prompt at
-- the piece (or over the drug lab's), "Acid  4:32" / "Acid  ready", which the game keeps in place.
local cook_tip, cook_tip_failed = nil, -100
local function cook_tip_drop()
	if cook_tip ~= nil then
		pcall(Prompt.remove, cook_tip.id)
		cook_tip = nil
	end
end
local function cook_timer()
	cook_tm = nil
	local text = nil
	if P_ok and type(Prompt) == "table" and cook ~= nil and cook.go == nil and cook.take == nil and cook.spot ~= nil and cook.left ~= nil
		and place == nil then
		local x, y = where()
		local s = cook.spot
		if x ~= nil and (s.x - x) ^ 2 + (s.y - y) ^ 2 <= CONFIG.use_range ^ 2 then
			local left = math.max(0, math.ceil(cook.left))
			text = cook.ready and ("Collect " .. cook.r.drug) or (cook.r.drug .. "  " .. string.format("%d:%02d", left // 60, left % 60))
			if SLOW ~= nil and not cook.ready then      -- set 237: how it looks, not the time left
				text = SLOW.cook_words(cook.r.drug, cook.left, cook.r.seconds or CONFIG.cook_seconds)
			end
		end
	end
	if text == nil then
		cook_tip_drop()
		return
	end
	if cook_tip ~= nil and (cook_tip.spot ~= cook.spot or (tick % 120 == 17 and not Prompt.exists(cook_tip.id))) then
		cook_tip_drop()
	end
	if cook_tip ~= nil and cook.ready and Prompt.pressed(cook_tip.id) then      -- set 163: collected
		vise.log(TAG .. "the " .. cook.r.drug .. " is collected from the " .. cook_where())
		cook_tip_drop()
		finish(false)
		return
	end
	if cook_tip ~= nil then
		if text ~= cook_tip.text then
			pcall(Prompt.set_text, cook_tip.id, text)
			cook_tip.text = text
		end
	elseif clock - cook_tip_failed > 10 then
		local s = cook.spot
		local ok, id = pcall(Prompt.at, s.x, s.y, s.z + (s.tip or (s.up == 1.0 and CONFIG.use_up or CONFIG.stove_tip)), text)
		if ok and type(id) == "number" then
			cook_tip = { id = id, text = text, spot = s }
			vise.log(TAG .. string.format("the cook's prompt (%s) is at %.1f %.1f %.2f", text, s.x, s.y, s.z + (s.tip or (s.up == 1.0 and CONFIG.use_up or CONFIG.stove_tip))))      -- set 165
		else
			cook_tip_failed = clock
			vise.log(TAG .. "the game made no prompt for the cook's timer: " .. tostring(id))
		end
	end
end

local function cook_step()
	if cook.ready and cook.go == nil then      -- set 163: done, it waits at the piece to be collected (cook_timer)
		anim_end()
		if not cook.told and tick > 200 then      -- one kept from before a reload: said once
			cook_ready_say()
		end
		return
	end
	if cook.go ~= nil then      -- on your way to the piece
		if tick % 5 == 0 then
			local x, y = where()
			if x ~= nil and within(cook.at, x, y, CONFIG.reach) then
				begin()
			elseif clock > cook.go or stove == nil then
				say("You did not go to the " .. cook.g.name .. ": no cook. Nothing was used up.")
				cook_end()
			end
		end
		return
	end
	if not cook.r.stay and not CONFIG.minigame then      -- set 156: it cooks while you are away
		if cook.take ~= nil then
			take_step()
			return
		end
		cook.ran = (cook.ran or 0) + cook.step
		if anim ~= nil and cook.ran > 4 then
			anim_end()      -- it is on: you are free
		end
		if cook.left > 0 then
			cook.left -= cook.step
			if tick % 300 == 7 then
				cook_keep()
			end
			if cook.left > 0 then
				return
			end
			cook.left, cook.ready = 0, true
			cook_keep()
		end
		cook_ready_say()      -- set 163: collected from the piece, not given by itself
		cook_keep()
		return
	end
	local away = not in_kitchen
	if cook.at ~= nil then      -- at a piece: how far you are from it
		if tick % 10 == 0 or cook.far == nil then
			local x, y = where()
			cook.far = x ~= nil and not within(cook.at, x, y, CONFIG.leave)
		end
		away = cook.far
	end
	if away then
		cook.away = (cook.away or 0) + cook.step
		if cook.away > 3 then
			finish(true)
		end
		return
	end
	cook.away = 0
	if cook.take ~= nil then
		take_step()
		return
	end
	if not CONFIG.minigame then      -- set 136: it cooks while you stay
		cook.left -= cook.step
		if cook.left <= 0 then
			cook_ready_say()      -- set 163: it waits at the piece to be collected
			cook_keep()
			anim_end()
		end
		return
	end
	if cook.flash ~= nil then      -- the last press is shown for a moment, then the next stage
		cook.flash -= cook.step
		if cook.flash <= 0 then
			if cook.stage >= #CONFIG.stages then
				finish(false)
			else
				cook.stage += 1
				stage_start()
			end
		end
		return
	end
	cook.age += cook.step
	cook.ticks += 1
	cook.pos += cook.dir * cook.r.speed * cook.step / CONFIG.cross_seconds
	if cook.pos >= 1 or cook.pos <= 0 then
		cook.pos = math.clamp(cook.pos, 0, 1)
		cook.dir = -cook.dir
		cook.turns += 1
	end
	pcall(vise.events.emit, "drug_cook_at", string.format("%d|%.3f|%.3f", cook.stage, cook.pos, cook.mid))
	local down = press_now()
	local hit = down and not cook.held and cook.age > CONFIG.grace
	cook.held = down
	cook.downs = (cook.downs or 0) + (down and 1 or 0)
	if hit or cook.turns >= CONFIG.sweeps then
		local off = math.abs(cook.pos - cook.mid)
		local got_n = hit and (off <= CONFIG.perfect and 2 or off <= CONFIG.ok and 1 or 0) or 0
		cook.score += got_n
		cook.last, cook.flash = got_n, CONFIG.flash
		vise.log(TAG .. "stage " .. cook.stage .. " (" .. CONFIG.stages[cook.stage] .. "): " .. (hit and "pressed" or "not pressed")
			.. string.format(" at %.2f, the middle at %.2f: %d (the stage ran %.1f s, %d ticks, the button read down on %d of them; %s)", cook.pos, cook.mid, got_n, cook.age,
				cook.ticks, cook.downs, timer_ok and "the game's clock" or "tick time"))
		cook.downs = 0
	end
end

-- The bar, drawn over the game while a stage runs: no words (the help box has them).
pcall(vise.ui.on_hud, function()
	if place ~= nil and place.spot ~= nil and CONFIG.place_look then      -- set 133: a cross where you look, green where the piece can stand
		local rect, u = vise.ui.draw_rect, math.max(1, scr_h / 540)
		local r, g = place.wrong and 1 or 0.3, place.wrong and 0.3 or 1
		rect(scr_w / 2 - 8 * u, scr_h / 2 - u, 16 * u, 2 * u, r, g, 0.3, 0.9, u)
		rect(scr_w / 2 - u, scr_h / 2 - 8 * u, 2 * u, 16 * u, r, g, 0.3, 0.9, u)
		return
	end
	if cook_tm ~= nil then      -- set 156: the cook's timer beside the piece (the drug lab)
		local u = math.max(1, scr_h / 1080)
		local ok, w, h = pcall(vise.ui.measure_text, cook_tm.t)
		if not ok or type(w) ~= "number" or w <= 0 then
			w, h = #cook_tm.t * 8, 14
		end
		local ready = cook_tm.t == "Ready"
		vise.ui.draw_rect(cook_tm.x, cook_tm.y - h / 2 - 3 * u, w + 12 * u, h + 6 * u, 0, 0, 0, 0.55, 4 * u)
		vise.ui.draw_text(cook_tm.x + 6 * u, cook_tm.y - h / 2, cook_tm.t, ready and 0.55 or 1, ready and 1 or 0.95, ready and 0.55 or 1, 0.95)
	end
	if cook == nil or cook.stage < 1 then
		return
	end
	local rect = vise.ui.draw_rect
	local w, h = scr_w * 0.3, math.max(10, scr_h * 0.014)
	local x, y = (scr_w - w) / 2, scr_h * 0.8
	local u = h / 10
	rect(x - 4 * u, y - 10 * u, w + 8 * u, h + 14 * u, 0, 0, 0, 0.6, 3 * u)
	-- the stages: one dot each, filled as they are done
	for i = 1, #CONFIG.stages do
		local on = i < cook.stage or (i == cook.stage and cook.flash ~= nil)
		rect(x + (i - 1) * 9 * u, y - 7 * u, 6 * u, 4 * u, 1, 1, 1, on and 0.95 or (i == cook.stage and 0.6 or 0.25), u)
	end
	rect(x, y, w, h, 1, 1, 1, 0.18, u)
	rect(x + (cook.mid - CONFIG.ok) * w, y, 2 * CONFIG.ok * w, h, 1, 1, 1, 0.45, u)
	rect(x + (cook.mid - CONFIG.perfect) * w, y, 2 * CONFIG.perfect * w, h, 1, 0.25, 0.6, 1, u)
	local r, g, b = 1, 1, 1
	if cook.flash ~= nil then
		r, g, b = cook.last == 2 and 0.3 or 1, cook.last == 0 and 0.25 or 1, cook.last == 1 and 1 or 0.3
	end
	rect(x + cook.pos * w - 1.5 * u, y - 3 * u, 3 * u, h + 6 * u, r, g, b, 1, u)
end)

-- ---- What the other scripts say -------------------------------------------------------------------
pcall(vise.events.on, "drug_rep", function(text)      -- set 147: your dealer level
	local t = tonumber(text)
	if t ~= nil and t >= 1 and t <= #TIERS then
		tier, tier_known = t, true
	end
end)
pcall(vise.events.on, "drug_cmd", function(text)      -- set 148: the app's hiring rows ("p|w<piece>", "p|wroom")
	local w8 = string.match(tostring(text), "^p|w(%a+)$")
	if (w8 == "press" or w8 == "glass" or w8 == "pot" or w8 == "room" or w8 == "grower") and #asks < 8 then      -- ("p|way" is the Plug's)
		table.insert(asks, "w|" .. w8)
	end
end)
pcall(vise.events.on, "drug_cook", function(text)
	if type(text) ~= "string" then
		return
	end
	-- Set 147: drug_grow.luau's harvests ("hand|Weed|<grams>") and its grower's work
	-- ("seed|<kitchen>", "crop|<kitchen>|<grams>") are taken here, not queued.
	local drug, g = string.match(text, "^hand|(.-)|(%d+)$")
	if drug ~= nil then
		if SLOW ~= nil and stove ~= nil and SLOW.put(stove.key, drug, tonumber(g), "Harvested") then      -- set 237: it hangs at the lab first
			return
		end
		if #hands < 40 then
			table.insert(hands, { drug = drug, grams = tonumber(g), word = "Harvested" })
		end
		return
	end
	local k = string.match(text, "^seed|(.+)$")
	local ck, cg = string.match(text, "^crop|(.-)|(%d+)$")
	local w = work_find(ck or k or "", "grow")
	if k ~= nil or ck ~= nil then
		if w ~= nil then
			if k ~= nil then      -- set 157: a plant planted is restocked: its seed and his cut, from BuckMe
				w.debt = (w.debt or 0) + W.seed + W.grow_wage
			else
				w.held += tonumber(cg)
			end
			work_dirty = true
		end
		return
	end
	if #asks < 8 then
		table.insert(asks, text)
	end
end)
pcall(vise.events.on, "drug_cook_paid", function(text)
	if pay ~= nil then
		paid = tostring(text)
	end
end)
pcall(vise.events.on, "drug_lists", function(s)
	if s == "c" then
		closed = true
	end
end)
-- The kitchen within 60 m of you ("x|y|z" of its stove; "": none), from drug_dealer.luau.
pcall(vise.events.on, "drug_stove", function(text)
	local x, y, z = string.match(tostring(text), "^(-?[%d.]+)|(-?[%d.]+)|(-?[%d.]+)$")
	x, y, z = tonumber(x), tonumber(y), tonumber(z)
	stove = (x and y and z) and { x = x, y = y, z = z, key = string.format("%.0f_%.0f", x, y) } or nil
end)
pcall(vise.events.on, "drug_state", function(text)
	if type(text) == "string" and string.sub(text, 1, 2) == "K|" then
		in_kitchen = string.sub(text, 3, 3) == "1"
	end
end)
pcall(vise.events.on, "drug_cut", function(text)      -- set 218: how pure the stash on you is
	for name, n in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
		CONFIG.cut_pct[name] = tonumber(n)
	end
end)
pcall(vise.events.on, "drug_stash", function(text)
	for name, n in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
		on_me[name] = tonumber(n)
	end
end)
pcall(vise.events.on, "drug_menu", function(text)
	local v = tonumber(string.match(tostring(text), "^[%d.]+")) or 0
	pad, ps = v % 1 > 0, v % 1 > 0.6
end)
-- PURE grams sold: the extra is paid (drug_dropoff.luau puts it in the wallet as room allows).
pcall(vise.events.on, "drug_sold", function(text)
	if type(text) == "string" and #sold < 20 then
		table.insert(sold, text)
	end
end)
local function sold_step()
	local name, n, sample = string.match(table.remove(sold, 1), "^(.-)=(%d+)(.*)$")
	n = tonumber(n)
	if n == nil or sample ~= "" or (pure[name] or 0) < 1 then
		return
	end
	local m = math.min(n, pure[name])
	pure[name] -= m
	pcall(CONFIG.sv_set, "pure_" .. name, pure[name])
	local extra = math.floor(m * (CONFIG.gram[name] or 0) * CONFIG.pure_bonus)
	if extra > 0 then
		pcall(vise.events.emit, "drug_aside", tostring(extra))
		say("Pure " .. name .. ": $" .. extra .. " more on that sale.")
	end
end
-- Set 135: drug_grow.luau used some up ("seed|1"), or gives a pot back ("planter|-1").
pcall(vise.events.on, "drug_supply_use", function(text)
	local key, n = string.match(tostring(text), "^(%a+)|(-?%d+)$")
	n = tonumber(n)
	if n ~= nil and have[key] ~= nil and supply(key).grow then
		have[key] = math.max(0, have[key] - n)
		keep(key)
		grow_tell(true)
		resend = menu ~= nil
	end
end)
-- Set 135 ("add an admin command to give myself cooking items"): the admin menu (F3, or L1 +
-- D-pad down), "give me drugs, cook items", last row. Every supply, and each piece of gear once.
pcall(vise.events.on, "drug_admin", function(text)
	if text ~= "kit" then
		return 0
	end
	for _, s in CONFIG.supplies do
		have[s.key] = s.once and 1 or have[s.key] + CONFIG.admin_give
		keep(s.key)
	end
	grow_tell(true)
	resend = menu ~= nil
	say("Admin: +" .. CONFIG.admin_give .. " of every cooking and growing supply, and the Pill press, Lab glass and Crack pot are yours.")
end)
pcall(vise.events.on, "drug_lost", function()
	for name in pure do
		pure[name] = 0
		pcall(CONFIG.sv_set, "pure_" .. name, 0)
	end
end)

pcall(vise.on_unload, function()
	anim_end()
	if place ~= nil and not placed[place.g.key] then
		vise.log("drug_dealer: PROP D " .. place.slot)
	end
	if man ~= nil then      -- his marker is made again by the file that loads next
		man_blip_off()
		if man.route then
			vise.log("drug_dealer: ROUT 3 off")
		end
	end
end)

do      -- set 156: a cook that was running while you were away goes on
	local ok, text = pcall(CONFIG.sv_get, "cook_run")
	local ri, left, k, x, y, z, up = string.match(ok and type(text) == "string" and text or "", "^(%d+)|(%d+)|([^|]*)|([-%d.]+)|([-%d.]+)|([-%d.]+)|([-%d.]+)$")
	local r = ri and CONFIG.recipes[tonumber(ri)]
	if r ~= nil and (not r.stay or tonumber(left) <= 0) then      -- set 163: a done one (also Crack) waits to be collected
		cook = { r = r, stage = 0, score = 0, left = tonumber(left), k = k ~= "" and k or nil, ran = 99, ready = tonumber(left) <= 0,
			spot = { x = tonumber(x), y = tonumber(y), z = tonumber(z), up = tonumber(up) } }
		vise.log(TAG .. "a cook goes on: " .. r.drug .. ", " .. left .. " s left")
	end
end

vise.log(TAG .. "loaded: " .. #CONFIG.recipes .. " recipes, " .. #CONFIG.gear .. " pieces of gear"
	.. (man ~= nil and string.format("; the Cook at %.1f %.1f%s", man.x, man.y, man.found and "" or " (a free spot is looked for when you come by)") or "; no Cook"))

-- Set 151: the first list's rows as shown (1 Set up the gear, 2.. the recipes, then Where is the
-- Cook / Buy supplies, What I have, Workers) and as picked() reads them (the recipes, Where is
-- the Cook, What I have, Set up the gear, Workers).
local function main_row(row)
	local n = math.min(CONFIG.main, #CONFIG.recipes)      -- (set 215: row n + 5 is "More to make", as shown and as picked)
	if row == 1 then
		return n + 3
	elseif row <= n + 3 then
		return row - 1
	end
	return row
end
local function main_shown(old)
	local n = math.min(CONFIG.main, #CONFIG.recipes)
	if old == n + 3 then
		return 1
	elseif old <= n + 2 then
		return old + 1
	end
	return old
end

-- Set 218: a row of the Stretch list. Every `per` you carry takes one of the supply, as far as
-- the supply goes and the floor lets it.
local function cut_pick(row)
	local c = CONFIG.cuts[row]
	if c == nil then
		local parts = {}
		for _, k in CONFIG.cuts do
			if (on_me[k.drug] or 0) > 0 then
				table.insert(parts, k.drug .. " " .. (CONFIG.cut_pct[k.drug] or 100) .. "%")
			end
		end
		say(#parts > 0 and ("How pure: " .. table.concat(parts, ", ") .. ". Everything else you carry is as it came.")
			or "You carry nothing that can be stretched (Cocaine, Crack, Crystal, MDMA, Purple Drank).")
		return
	end
	local g, s, p = on_me[c.drug] or 0, supply(c.key), CONFIG.cut_pct[c.drug] or 100
	local n = math.min(count(c.key), g // c.per)
	-- the most that keeps it at the floor: p * g / (g + n * add) >= floor
	n = math.min(n, math.floor((p * g / CONFIG.cut_floor - g) / c.add + 0.0001))
	if g < c.per then
		say("You need " .. c.per .. c.unit .. " of " .. c.drug .. " on you to stretch it (grams in the stash, not the game's items: break those down first).")
	elseif count(c.key) < 1 then
		say("You have no " .. s.name .. ". The Cook sells it" .. (s.more and " (Growing and cutting)." or "."))
	elseif n < 1 then
		say("Your " .. c.drug .. " is stepped on enough already. Cut it more and nobody will take it.")
	else
		have[c.key] -= n
		keep(c.key)
		pcall(vise.events.emit, "drug_give", c.drug .. "=" .. n * c.add .. "|cut")
		pcall(vise.events.emit, "drug_anim", "")
		vise.log(TAG .. "stretched: " .. c.drug .. " +" .. n * c.add .. " with " .. n .. " " .. s.name .. " (" .. g .. " on you at " .. p .. "%)")
		resend = true
	end
end

local function picked(row)
	menu_row = row
	if menu == "rack" then      -- set 237: a lot that lies at this lab, or (the last row) "What I have"
		local took = SLOW.pick(row, clock)
		if took == nil then
			say(have_text())
		elseif took then
			hide()
		end
		return
	end
	if menu ~= "buy" and menu ~= "buyg" and menu ~= "gear" and menu ~= "work" and menu ~= "use" and menu ~= "look" and menu ~= "cut" then
		row = main_row(row)
	end
	if menu == "buy" or menu == "buyg" then
		local list = menu == "buy" and SHOP or GROW
		if list[row] then
			buy(list[row])
		elseif menu == "buy" and row == #SHOP + 1 then
			menu, menu_row = "buyg", 1
			show()
		end
	elseif menu == "gear" then
		if CONFIG.gear[row] then
			gear_set(CONFIG.gear[row], row)
		elseif row == #CONFIG.gear + 1 or row == #CONFIG.gear + 2 then      -- set 135: drug_grow.luau's
			if row == #CONFIG.gear + 1 and have.planter < 1 then
				say("You have no plant pot. The Cook sells them (Growing and cutting).")
			else
				hide()
				pcall(vise.events.emit, "drug_grow", row == #CONFIG.gear + 1 and "place" or "take")
			end
		elseif take_rows[row] then
			gear_take(take_rows[row])
		else
			menu, menu_row = "look", 1
			show()
		end
	elseif menu == "cut" then      -- set 218
		cut_pick(row)
	elseif menu == "work" then
		work_pick(row)
	elseif menu == "use" then
		if use ~= nil and use.list[row] then
			start(CONFIG.recipes[use.list[row]], not use.main)      -- (set 215: from the first list it is as a row there)
		end
	elseif menu == "look" then
		if CONFIG.props[row] then
			gear_put(CONFIG.props[row])
		elseif gear_at ~= nil then
			gear_drop()
			say("Taken away.")
		else
			say("Nothing of the gear is out.")
		end
	elseif row <= CONFIG.main and CONFIG.recipes[row] then
		start(CONFIG.recipes[row])
	elseif row == CONFIG.main + 5 and #CONFIG.recipes > CONFIG.main then      -- set 215: "More to make"
		local list = {}
		for i = CONFIG.main + 1, #CONFIG.recipes do
			table.insert(list, i)
		end
		use = { list = list, main = true }
		menu, menu_row = "use", 1
		show()
	elseif row == math.min(CONFIG.main, #CONFIG.recipes) + 1 then
		if man ~= nil and cook_known() then      -- the Cook sells them: where he is, and a route
			if man.route then
				man_route(false)
				say("The route to the Cook is off. He is still on your map.")
			else
				local x, y = where()
				local d, dir = man_far(x or man.x, y or man.y)
				man_route(true)
				say(string.format("The Cook is at his van, %d m to the %s. Route set on your map.", math.floor(d / 10 + 0.5) * 10, dir))
			end
		else
			menu, menu_row, shop = "buy", 1, false
			show()
		end
	elseif row == math.min(CONFIG.main, #CONFIG.recipes) + 3 then
		menu, menu_row = "gear", 1
		show()
	elseif row == math.min(CONFIG.main, #CONFIG.recipes) + 4 then      -- set 147
		if tier < W.level then
			say(CONFIG.RW and CONFIG.RW.work or "Nobody works for you yet. Make a bigger name first.")
		else
			menu, menu_row = "work", 1
			show()
		end
	elseif SLOW ~= nil and stove ~= nil and SLOW.any(stove.key) then      -- set 237: "What I have": first what lies at this lab
		menu, menu_row = "rack", 1
		show()
	else
		say(have_text())
	end
end

-- Set 160: the acid Lab glass is made by the plugin ("there") but has not been seen. While you are
-- within 20 m of it, every 5 s, the game is asked about it (and the pill press, to compare) and
-- the answers are logged, a few times a load; an object the game holds hidden is made visible.
local glass_said, glass_at = 0, -100
local function glass_check()
	if glass_said >= 8 or clock - glass_at < 5 then
		return
	end
	local x, y = where()
	if x == nil then
		return
	end
	for _, g in CONFIG.gear do
		local p = placed[g.key]
		if (g.key == "glass" or g.key == "press") and p ~= nil and within(p, x, y, 20) then
			glass_at = clock
			glass_said += 1
			local ok, h = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", p.x, p.y, p.z + 0.3, 1.5, "0x" .. g.model, false, false, false)
			if not ok or type(h) ~= "string" or #h ~= 16 or h == string.rep("\0", 16) then
				vise.log(TAG .. string.format("look: no %s object found at %.2f %.2f %.2f (%s)", g.name, p.x, p.y, p.z, tostring(h)))
			else
				local _, vis = pcall(N, "ENTITY::IS_ENTITY_VISIBLE", "h->b", h)
				local _, scr = pcall(N, "ENTITY::IS_ENTITY_ON_SCREEN", "h->b", h)
				local _, occ = pcall(N, "ENTITY::IS_ENTITY_OCCLUDED", "h->b", h)
				local okc, ex, ey, ez = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
				vise.log(TAG .. string.format("look: the %s: visible %s, on screen %s, hidden behind something %s, at %s %s %s",
					g.name, tostring(vis), tostring(scr), tostring(occ), tostring(okc and ex), tostring(okc and ey), tostring(okc and ez)))
				if vis == false then
					local oks = pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
					vise.log(TAG .. "look: the " .. g.name .. " was hidden by the game: made visible (" .. tostring(oks) .. ")")
				end
			end
		end
	end
end

vise.on_tick(function(dt)
	CONFIG.sv_step()      -- set 220: one waiting save a tick
	if not CONFIG.enabled then
		return
	end
	tick += 1
	local step = real_step(dt)
	clock += step
	while #sold > 0 do
		sold_step()
	end
	if tick % 90 == 50 then
		grow_tell(true)
	end
	local used = nil      -- a piece's Triangle, asked every tick
	for key, t in tips do
		if Prompt.pressed(t.id) then
			used = key
		end
	end
	if work_near and key_down(0xEE) then      -- set 163: lock on to a worker, Triangle: collect what he made
		for slot = 1, 6 do
			local down = key_down(0xEF + slot)
			local fresh = down and not work_was[slot]
			work_was[slot] = down
			if fresh then
				local w = slot <= 3 and work_at[slot] or (stove ~= nil and work_find(stove.key, "grow")) or nil
				vise.log(TAG .. "workers: locked on to worker " .. slot .. " and pressed" .. (w and (" (" .. work_name(w) .. ")") or " (nobody known)"))
				if w ~= nil and pay == nil then
					work_collect(w.k, w)
				end
			end
		end
	end
	local busy = cook ~= nil or pay ~= nil or add ~= nil or menu ~= nil or #asks > 0 or place ~= nil or used ~= nil or work_near
		or hand ~= nil or #hands > 0
		or (man ~= nil and (man.near or man.reach or man.try ~= nil))      -- set 238: man.reach
	if not busy and tick % 30 ~= 11 then
		closed = false
		return
	end
	pcall(glass_check)      -- set 160
	local ok, p = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	ped = ok and vise.native.handle_valid(p) and p or nil
	if gear_at ~= nil and ped ~= nil and tick % 90 == 11 then     -- walked off: the prop goes
		local ok4, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		if ok4 and type(x) == "number" and type(y) == "number" and (x - gear_at.x) ^ 2 + (y - gear_at.y) ^ 2 > CONFIG.gear_gone ^ 2 then
			gear_drop()
		end
	end
	inv = nil
	if ped ~= nil then
		local ok2, id = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
		inv = ok2 and type(id) == "number" and id ~= -1 and id ~= 0 and id or nil
	end
	gear_keep()
	if tick % 30 == 11 then      -- set 147
		work_step()
		if SLOW ~= nil then      -- set 237: the game's clock, what got right, what a worker says
			SLOW.step(clock)
		end
		if not tier_known and tick % 210 == 11 then
			pcall(vise.events.emit, "drug_rep_ask", "")
		end
		if tick % 300 == 11 then
			growers_tell()
		end
	end
	if hand == nil and #hands > 0 and add == nil then
		hands_step()
	end
	if tick % 30 == 11 or used ~= nil then
		local x, y = where()
		tips_keep(x, y)
		if menu == "use" and not (use ~= nil and use.main) and (use == nil or placed[use.g.key] == nil or x == nil or not within(placed[use.g.key], x, y, CONFIG.use_leave)) then
			hide()      -- you walked off from the piece
		end
	end
	if used ~= nil and menu == nil then
		piece_use(station(used))
	end
	if man ~= nil and (man.near or man.reach or man.try ~= nil or tick % 30 == 11) and man_step() then      -- set 238: man.reach
		show()
	end
	cook_stay()      -- set 219
	if place ~= nil then
		place_step(step)
		pcall(vise.events.emit, "drug_busy", "place")      -- set 238: A puts it down, so A alone takes no text (drug_menu)
	end
	if tick % 300 == 11 or (cook ~= nil or place ~= nil) and tick % 90 == 0 then
		local bw, bh = buffer.create(8), buffer.create(8)
		local ok3 = pcall(N, "GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", bw, bh)
		local w, h = buffer.readi32(bw, 0), buffer.readi32(bh, 0)
		if ok3 and w >= 640 and w <= 16384 and h >= 480 and h <= 8640 then
			scr_w, scr_h = w, h
		end
	end
	-- What the list said. A "back" and the "closed" that follows it are one thing.
	local back = false
	while #asks > 0 do
		local a = table.remove(asks, 1)
		local row = tonumber(string.match(a, "^pick|(%d+)$"))
		if string.sub(a, 1, 2) == "w|" then
			phone_hire(string.sub(a, 3))
		elseif a == "open" then
			menu, menu_row = "main", 1
			show()
		elseif a == "cut" then      -- set 218: "Stretch your product", at a Cooker or a drug lab
			menu, menu_row = "cut", 1
			show()
		elseif a == "back" then
			back = true
			if menu == "look" then
				menu, menu_row = "gear", #CONFIG.gear + 3
				show()
			elseif menu == "buyg" then
				menu, menu_row = "buy", #SHOP + 1
				show()
			elseif menu == "work" then      -- set 147
				menu, menu_row = "main", main_shown(math.min(CONFIG.main, #CONFIG.recipes) + 4)
				show()
			elseif menu == "rack" then      -- set 237
				menu, menu_row = "main", main_shown(math.min(CONFIG.main, #CONFIG.recipes) + 2)
				show()
			elseif (menu == "buy" and not shop) or menu == "gear" then
				menu, menu_row = "main", main_shown(math.min(CONFIG.main, #CONFIG.recipes) + (menu == "buy" and 1 or 3))
				show()
			elseif menu == "use" and use ~= nil and use.main then      -- set 215: back from "More to make"
				use = nil
				menu, menu_row = "main", CONFIG.main + 5
				show()
			else
				menu, shop = nil, false
			end
		elseif row ~= nil and menu ~= nil then
			picked(row)
		end
	end
	if closed and not back and menu ~= nil and tick - sent_at > 10 then
		menu, shop = nil, false      -- drug_dealer.luau took the list away (you left the stove)
	end
	closed = false
	if pay ~= nil then
		pay_step()
	end
	if add ~= nil then
		add_step()
	end
	if hand ~= nil then
		hand_step()
	end
	if cook ~= nil then
		cook.step = step
		cook_step()
	end
	cook_timer()      -- set 156
	if anim ~= nil then
		if cook == nil then
			anim_end()
		else
			anim_step()
		end
	end
	if resend and menu ~= nil then
		show()
	end
end)
