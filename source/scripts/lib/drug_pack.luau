-- drug_pack: the package hand-over at the drop-off (script set 183, "i want to add physical
-- packages ... like handing over packages"). Required by drug_dropoff.luau.
--
-- When a sale on foot goes through, you and the customer turn to each other, a package is in your
-- right hand and a roll of cash in his. You hand the package over (the game's own hand-over clips,
-- give and receive, on you and on him), he hands the cash back, it goes in your pocket and he walks
-- off holding the package. The props are the helper plugin's (prop slots `slot` and `cash_slot`,
-- "PROP S" then "PROP A" on the hand bone; "... C" = on the customer: drug-inv.asi 0.51.0).
--
-- Set 185 ("the handing over animations look buggy ... the cash doesnt go into my characters hand
-- and the bag they get looks weird also it takes to long"): the times come from the clips' own
-- tags (read from anim.rpf: the "object" tag, when the thing changes hands, and "interruptible",
-- when the next clip may start); both clips start together, at once (the dictionaries are loaded
-- while you walk up: warm()); the customer's clip is played from here on the person found at the
-- drop-off (plugin 0.51.0's "CUST G" never reached him: G was the bodyguards' letter already);
-- the package is one small baggie, a bag of weed or crystal for ounces, the duffel for pounds; the
-- cash stays in your hand longer.

local CONFIG = {
	on = true,
	slot = 28,                  -- the plugin's prop slot for the package (29 import crate, 30 bag)
	cash_slot = 31,
	-- Set 189z18 ("the items are lower than the hands by alot"): SKEL_R_Hand, the hand itself. Until
	-- now it was PH_R_Hand ("81d2d8be"), the game's bone for a held thing. Measured in the game with
	-- one thing on each bone: standing, the two bones are in the same place and turned the same way
	-- (so the grips below fit both), but in the hand-over clips the game moves PH_R_Hand on its own:
	-- 0.12 m under the hand as it reaches, and it stays out in front while the hand goes back.
	hand = "b35aba83",
	off = { 0, 0, 0 },          -- metres from that bone, for a model with no grip below
	rot = { 0, 0, 0 },          -- degrees
	-- Set 187 ("it still isnt in either characters hand"): the models' origins are at their base,
	-- not where a hand holds them, and they stood on the bone's axes. Measured on your hand in the
	-- game: PH_R_Hand's +X runs from the wrist (-0.075) to the fingers, +Y to the index finger and
	-- thumb, -Z is the palm side (finger tips curl to -Z). Each model gets an offset (metres, in
	-- those axes) and a turn (degrees) that lay it in the palm.
	-- Set 189z20 ("i did one that didnt have an irem": 5 g, a baggie and a cash roll): the small
	-- things lay flat on the palm, and in the hand-over clips the fingers close over the palm and
	-- the palm faces down, so nothing showed. Measured in the clips, in the hand's axes: the index
	-- finger's last joint is at 0.121 / 0.042 / -0.056 and the thumb's at 0.066 / 0.072 / -0.067,
	-- so finger and thumb tips meet near 0.10 / 0.064 / -0.082. The small things are pinched there
	-- by one end and stick out past the fingertips (their long side along the fingers, +X).
	-- Their boxes: baggies 2 x 5 x 7.6 cm with the origin at the bottom, the roll 5.6 cm across and
	-- 7.7 long with the origin in its middle.
	grip = {
		c8ebed70abe6c7a3 = { off = { 0.125, 0.062, -0.088 }, rot = { 90, 90, 0 } },     -- cash roll, held by one end
		e80fa4f45c021b76 = { off = { 0.050, 0.015, -0.035 }, rot = { 0, 0, 0 } },       -- cash envelope, flat
		-- Set 196d ("the product is slightly off from the hand"): round things are held in the
		-- fist, lying across the palm with the top at the thumb's side (the model's up along the
		-- hand's +Y: a turn of -90 about X), the middle of their length on the palm's middle
		-- (0.075 along the hand) and their side against the palm (2 cm under the bone).
		["62345dc1b7f06d8e"] = { off = { 0.030, 0, -0.010 }, rot = { 180, 0, 0 } },     -- paper bag, standing on the palm
		["56708eb2fd556351"] = { off = { 0.030, 0.0, -0.240 }, rot = { 90, 0, 0 } },      -- duffel by its middle, hanging below the hand (unmeasured)          -- duffel, hanging from the hand by its strap (set 189, unmeasured)
		-- Set 196e: every model of `ladder`, worked out from its measured box (make_grips.py). Flat bags are
		-- pinched by one end at the fingertips and thin things at their middle (for the clips);
		-- bottles, jars and cups lie in the fist; packs and boxes sit with their underside on the palm.
		a4fe543e93438211 = { off = { 0.090, 0.064, -0.082 }, rot = { 0, -90, -90 } },      -- joint_thc_01a (pinched at its middle)
		["69439c8c64e86f64"] = { off = { 0.094, 0.064, -0.082 }, rot = { 0, -90, -90 } },      -- blunt_01a (pinched at its middle)
		b044a4e8456d5a52 = { off = { 0.030, 0.000, -0.010 }, rot = { 180, 0, 0 } },      -- weed_bag_01a (on the palm)
		def3ce73c3797d54 = { off = { 0.075, -0.090, -0.068 }, rot = { -90, 0, 0 } },      -- drugs_jar_01a (in the fist)
		["6617d8869e9fb710"] = { off = { 0.030, 0.000, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_weed_bagged_01a (on the palm)
		["79849da26d240df5"] = { off = { 0.030, 0.069, -0.010 }, rot = { 180, 0, 90 } },      -- weed_box_01a (on the palm)
		["13079b41246ad0f4"] = { off = { 0.100, 0.064, -0.082 }, rot = { 180, 0, 90 } },      -- coke_bullet_01a (pinched at its middle)
		a1360bd78b054a34 = { off = { 0.090, 0.064, -0.082 }, rot = { 90, 90, 0 } },      -- coke_bag_01a (pinched by one end)
		f2accc956add5ac5 = { off = { 0.090, 0.064, -0.082 }, rot = { 90, 90, 0 } },      -- coke_bag_01b (pinched by one end)
		["016d1aeb8a3e48d9"] = { off = { 0.030, 0.000, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_coke_bagged_01b (on the palm)
		["700a7b9c80f38305"] = { off = { 0.032, -0.000, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_coke_bagged_01a (on the palm)
		d7bd2cd40c0e1bec = { off = { 0.112, 0.063, -0.083 }, rot = { 90, 90, 0 } },      -- pill_bag_small_01a (pinched by one end)
		["4158aedb885b1b90"] = { off = { 0.062, -0.078, -0.063 }, rot = { -90, 0, 0 } },      -- crack_bag_01a (in the fist)
		["4e62bdd06053df86"] = { off = { 0.041, 0.021, -0.010 }, rot = { 180, 0, 90 } },      -- drugs_crack_cake_01a (on the palm)
		["6ce1c77fc589bb0a"] = { off = { 0.055, 0.064, -0.082 }, rot = { 0, 90, 0 } },      -- com_drugs_meth_cellerica_01a (pinched at its middle)
		fb944fcd54e3723e = { off = { 0.129, 0.059, -0.082 }, rot = { 0, -90, -90 } },      -- drugs_bag_crystals_01a (pinched by one end)
		["5851f11690fb670d"] = { off = { 0.075, -0.034, -0.039 }, rot = { -90, 0, 0 } },      -- drugs_bottle_crystals_01a (in the fist)
		["4622341466e1fc28"] = { off = { 0.038, -0.001, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_meth_bagged_01a (on the palm)
		["93769c689317ac12"] = { off = { 0.100, 0.060, -0.082 }, rot = { 0, -90, -90 } },      -- cs_pill_01a (pinched at its middle)
		ab291f1a62bea86e = { off = { 0.090, 0.064, -0.082 }, rot = { 90, 90, 0 } },      -- com_drugs_molly_bag_small_01a (pinched by one end)
		["2c48ec052b629f3f"] = { off = { 0.030, -0.000, -0.010 }, rot = { 180, 0, 90 } },      -- pill_bag_01a (on the palm)
		["99b4d5245434442a"] = { off = { 0.030, 0.000, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_ecstacy_bagged_01a (on the palm)
		["4ccc9a8adc9cf09d"] = { off = { 0.100, 0.064, -0.082 }, rot = { 180, 0, 90 } },      -- pill_ralladol_01a (pinched at its middle)
		["48dcb755d37a3398"] = { off = { 0.090, 0.064, -0.082 }, rot = { 90, 90, 0 } },      -- pill_bag_medium_01a (pinched by one end)
		["87b78a0d9358bbe5"] = { off = { 0.159, 0.060, -0.082 }, rot = { -90, 0, 0 } },      -- pill_zombix_blister_01a (pinched by one end)
		b1dbbdcb99195042 = { off = { 0.075, -0.035, -0.038 }, rot = { -90, 0, 0 } },      -- com_pills_bottle_02a (in the fist)
		["0e1581dc72d008cb"] = { off = { 0.075, -0.062, -0.053 }, rot = { -90, 0, 0 } },      -- pills_bottle_01a (in the fist)
		fd9524db2f9e8205 = { off = { 0.038, -0.001, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_pharma_bagged_01a (on the palm)
		["2ae19e0e982fd945"] = { off = { 0.156, 0.063, -0.081 }, rot = { 0, -90, -90 } },      -- drug_bag_empty_01a (pinched by one end)
		d272163847a7e566 = { off = { 0.032, -0.003, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_acid_bagged_01a (on the palm)
		f43d452fccff45db = { off = { 0.101, 0.051, -0.082 }, rot = { 0, -90, -90 } },      -- shroom_01a (pinched at its middle)
		["7c650d86a63addb5"] = { off = { 0.100, 0.064, -0.066 }, rot = { 180, 0, 90 } },      -- shroom_01b (pinched at its middle)
		["9ad3eb944f58d23c"] = { off = { 0.100, 0.056, -0.065 }, rot = { 180, 0, 90 } },      -- shroom_01d (pinched at its middle)
		e7d795d3670a8d9b = { off = { 0.034, -0.000, -0.010 }, rot = { 180, 0, 90 } },      -- food_box_shrooms_01a (on the palm)
		b70b0947ad626e7b = { off = { 0.038, -0.001, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_mushrooms_bagged_01a (on the palm)
		c5e048f2ddc454fc = { off = { 0.075, -0.066, -0.064 }, rot = { -90, 0, 0 } },      -- drugs_lean_cup_01b (in the fist)
		["984f3de9f93ee2cd"] = { off = { 0.075, -0.074, -0.056 }, rot = { -90, 0, 0 } },      -- com_drugs_lean_bagged_01a (in the fist)
		e2c8c68c208eb2ff = { off = { 0.075, -0.066, -0.073 }, rot = { -90, 0, 0 } },      -- syrup_jug_01a (in the fist)
		["61fdfe01fa2a792a"] = { off = { 0.020, 0.064, -0.082 }, rot = { 0, 90, 0 } },      -- vape_thc_01a (pinched at its middle)
		e39523add46ab9cd = { off = { 0.037, 0.064, -0.082 }, rot = { 0, 90, 0 } },      -- vape_02a (pinched at its middle)
		c25c9dd07a13dc13 = { off = { 0.030, 0.000, -0.010 }, rot = { 180, 0, 0 } },      -- ld_vapebox_cellerica_01a (on the palm)
		["2af8b1bd67eecb61"] = { off = { 0.030, 0.000, -0.010 }, rot = { 180, 0, 0 } },      -- ld_vapebox_mlm_initi_01a (on the palm)
		db571ec1d236377b = { off = { 0.028, 0.001, -0.011 }, rot = { 180, 0, 0 } },      -- com_drugs_vape_bagged_01a (on the palm)
		["509e858fb43cb953"] = { off = { 0.132, 0.064, -0.082 }, rot = { 90, 90, 0 } },      -- syringe_01a (pinched at its middle)
		["306268a59aaedad4"] = { off = { 0.030, -0.000, -0.010 }, rot = { 180, 0, 90 } },      -- vials_box_01b (on the palm)
		["553beffb450cb227"] = { off = { 0.020, -0.000, -0.010 }, rot = { 180, 0, 90 } },      -- vials_box_01a (on the palm)
		["4be895b7477aa36d"] = { off = { 0.028, -0.003, -0.010 }, rot = { 180, 0, 0 } },      -- com_drugs_steroids_bagged_01a (on the palm)
		-- set 233: the mod's own models (CONFIG.addon), by the same method
		["9f8bcfd3bd64896e"] = { off = { 0.030, 0.000, -0.010 }, rot = { 180, 0, 90 } },      -- vh_brick_01a (on the palm)
		["37ce2eeeaebb35e0"] = { off = { 0.074, -0.033, -0.048 }, rot = { -90, 0, 0 } },      -- vh_crack_bag_01a (in the fist)
	},
	-- Set 196d: how he holds it once the clips are over (walking off, or after a deal through the
	-- car window, which has no clips). The pinch above is right while fingers and thumb meet in
	-- the hand-over clips; in a hand that hangs open the baggie hung 8 cm off the palm ("slightly
	-- off from the hand"). Here it lies flat in the palm, its length along the fingers. Models
	-- not listed keep their grip.
	carry = {
		-- (set 196e: flat bags in the palm along the fingers, thin things across the palm in the fist)
		a4fe543e93438211 = { off = { 0.075, -0.010, -0.025 }, rot = { 0, 0, 0 } },      -- joint_thc_01a
		["69439c8c64e86f64"] = { off = { 0.075, -0.006, -0.026 }, rot = { 0, 0, 0 } },      -- blunt_01a
		["13079b41246ad0f4"] = { off = { 0.075, -0.000, -0.029 }, rot = { 0, 0, 0 } },      -- coke_bullet_01a
		a1360bd78b054a34 = { off = { 0.045, 0.005, -0.018 }, rot = { 0, 90, 0 } },      -- coke_bag_01a
		f2accc956add5ac5 = { off = { 0.045, 0.005, -0.018 }, rot = { 0, 90, 0 } },      -- coke_bag_01b
		d7bd2cd40c0e1bec = { off = { 0.067, 0.004, -0.016 }, rot = { 0, 90, 0 } },      -- pill_bag_small_01a
		["6ce1c77fc589bb0a"] = { off = { 0.075, -0.045, -0.025 }, rot = { -90, 0, 0 } },      -- com_drugs_meth_cellerica_01a
		fb944fcd54e3723e = { off = { 0.084, 0.005, -0.013 }, rot = { 180, 0, 90 } },      -- drugs_bag_crystals_01a
		["93769c689317ac12"] = { off = { 0.075, -0.000, -0.027 }, rot = { 0, 0, 0 } },      -- cs_pill_01a
		ab291f1a62bea86e = { off = { 0.045, 0.005, -0.018 }, rot = { 0, 90, 0 } },      -- com_drugs_molly_bag_small_01a
		["4ccc9a8adc9cf09d"] = { off = { 0.075, -0.000, -0.025 }, rot = { 0, 0, 0 } },      -- pill_ralladol_01a
		["48dcb755d37a3398"] = { off = { 0.045, 0.005, -0.018 }, rot = { 0, 90, 0 } },      -- pill_bag_medium_01a
		["87b78a0d9358bbe5"] = { off = { 0.085, 0.005, -0.020 }, rot = { 0, 0, 0 } },      -- pill_zombix_blister_01a
		["2ae19e0e982fd945"] = { off = { 0.085, 0.006, -0.013 }, rot = { 180, 0, 90 } },      -- drug_bag_empty_01a
		f43d452fccff45db = { off = { 0.075, 0.001, -0.046 }, rot = { 0, 0, 0 } },      -- shroom_01a
		["7c650d86a63addb5"] = { off = { 0.075, -0.000, -0.053 }, rot = { 0, 0, 0 } },      -- shroom_01b
		["9ad3eb944f58d23c"] = { off = { 0.067, -0.000, -0.054 }, rot = { 0, 0, 0 } },      -- shroom_01d
		["61fdfe01fa2a792a"] = { off = { 0.075, -0.080, -0.029 }, rot = { -90, 0, 0 } },      -- vape_thc_01a
		e39523add46ab9cd = { off = { 0.075, -0.063, -0.042 }, rot = { -90, 0, 0 } },      -- vape_02a
		["509e858fb43cb953"] = { off = { 0.075, 0.032, -0.037 }, rot = { -90, 0, 0 } },      -- syringe_01a
	},
	regrip = 4.0,       -- seconds after a hand-over's end (its last clip runs on about 3 s) that his grip changes to `carry`
	bag_test = { off = { 0.018, -0.087, -0.002 }, rot = { 65.9, -147.1, 25.1 } },
	bag_test_model = "ea4bee3a1ce77fe8",   -- (another model than the worn bag, so the measure finds the test one)   -- set 189h: veh_bag_duffle_01a_sm, a duffel with no strap
	-- Set 189d ("JUST MAKE IT WORK LIKE THE VANILLA DUFFELBAG"): the game carries its duffel through
	-- its carriable system: TASK::TASK_CARRIABLE(bag, config 0xf381087c, ped, slot 0x831e3be5, 0)
	-- (found in the store robbery script). A test, once a load: the game's duffel is made beside
	-- you (prop slot 31, not attached) and handed to that system; the result is logged.
	carry_test = false,
	carry_model = "cc8b2ec5037e818d",   -- prop_am_con_bag_player_duffle_01a
	carry_config = 0xf381087c,
	carry_slot = 0x831e3be5,
	measure_bag = false,        -- set 189: once a load, the duffel on each of its holder bones a second, logged
	measure = false,            -- once a load: the baggie and the cash roll in your hand a second, logged
	turn = true,                -- the customer turns to face you as it starts (you are not turned: set 188)
	-- Set 188 ("the camera goes weird when I handover"): SET_ENTITY_HEADING takes RADIANS; set 185
	-- gave it degrees, so you (and the camera with you) were spun to a wrong way at every press.
	-- You are left as you stand now; the customer comes to stand in front of you when he is far.
	near = 1.45,                -- metres: farther than this, he steps up to you first (set 189z3: 1.3)
	step_up = 0.75,             -- metres from you he stops (on the line from you to him: set 189; 189z3: 0.85)
	step_wait = 9.0,            -- seconds he may take to get there (set 189z3: no set-down, so he gets time)
	stall = 1.5,                -- set 189z4: seconds without coming 0.15 m closer before his walk is sent again
	-- Set 189z ("make the handing over animation cleaner"): the game log showed him never getting
	-- there (1.8-1.9 m apart, both hands reaching into the air). Not there in time: he is set
	-- down at `step_up` in front of you as the clips start, so the two hands meet.
	place = false,              -- set 189z3 ("no teleporting please"): never set down
	-- Set 189z12 ("the hand over looks weird"), measured in the game on a bystander:
	-- * the point command's offset is in YOUR axes (right, ahead), and with time -1 the game puts
	--   him on the point at once: that was the pop to 0.5 m. With a time in ms he walks (pace 1.0
	--   is 0.54 m/s), so the time is always given.
	-- * the small give clip reaches 0.48 m ahead and 0.10 m right of the giver's middle at
	--   0.67 s; the receive clip holds the hand 0.14 m ahead, 0.05 m right. So hands meet with
	--   him 0.62 m ahead of you and 0.15 m to your right, facing you. The duffel clips hardly
	--   move the arm, so the small pair is played for a duffel too (duffel_clips).
	walk_right = 0.29,          -- the point he walks to, in your axes; the game stops him
	walk_ahead = 0.73,         -- (set 189z15: 1.34 m ahead of you; was 0.12)          -- 0.5 m short of it (so about 0.62 m ahead of you); `close` stops him too
	walk_time = 30000,          -- ms; never -1 (see above)
	walk_pace = 1.2,            -- 1 a slow walk, 2 a jog
	close = 1.25,               -- he is there at this many metres, or standing still within `near`
	duffel_clips = false,       -- the duffel's own clips (they show almost nothing)
	-- Set 189z3 ("the handover should never have floating items"): the package and the cash
	-- change hands only when the two right hands are within `meet` m (watched every tick from
	-- `watch` s into the clips), or at the closest they get if that is under `meet_max`. Hands
	-- that never come that close: nothing changes hands in the air; the package goes in his
	-- pocket and the cash in yours, out of sight, as the clips end. Farther than `reach` m when
	-- he stops: no clips at all (he takes it and pays without the hand-over).
	meet = 0.15, meet_max = 0.30, watch = 0.25, reach = 1.15,
	-- Set 189z13 ("she drops the bag and i never gat the cash in hand and the items float abit"):
	-- the hands were measured between the hand bones, which stay 0.6 m apart in these clips, so
	-- nothing ever changed hands: the bag was taken out of your hand and the cash out of hers.
	-- Now the thing ALWAYS changes hands: from `pass_from` s into the clips, at the moment the two
	-- prop bones (where the thing hangs) are closest, and at `swap` s at the latest.
	pass_from = 0.18,
	track = true,               -- the bones through each pass, in the log
	-- Set 189z15 ("the handing over animation is still abit off because it looks like its
	-- floating"). Measured on you in the game: the "partial" clips used until now start 1.3 s late
	-- on you and never move your arm, while the thing's bone drifts 0.58 m out in front of you: the
	-- cash hung there. The game's full-body clips do move your arm: "enter" (0.55 s) lifts the
	-- hand, "base" is the hand-over itself. Giving: the hand is out 0.49 m ahead / 0.22 right at
	-- 0.2-0.4 s into base and lets go of the thing at 0.61 / 0.19. Taking: the hand is at 0.64 /
	-- 0.07 at 0.25 s into base, on the thing at 0.73 / -0.01. Those two points are the same place
	-- when the other stands `stand` away, facing you: 1.34 m ahead, 0.18 m to your right.
	-- The money comes first now, then the package: a hand that has just taken something gives
	-- nothing after it (while a hand gives, the thing's bone stays out where it let go, and a bag
	-- already in that hand would hang in the air).
	full = { give = 0x8402ed7d, take = 0xec1487e9,       -- ...hand@give@default@stand@to_stand@hold_rh_mid@rh, ...hand@receive@default@stand@from_stand@hold_rh_mid@rh
		-- Set 189z21 ("make it so that the animations are fluid with no random jumps from one animation
		-- to another"). Hand, feet, hips and head were recorded every tick while the clips played on
		-- you. What it showed:
		-- * "enter" is the step in: 0.77 s (taking) / 0.80 s (giving), the right foot goes 16 cm
		--   forward and the hand comes up, and its LAST frame is base's first (hand 66 cm out, feet
		--   set). But the mod played it with a 0.3 s fade-out, and the game starts that fade 0.3 s
		--   before the clip's end: the hand never got there, it went back to the hip, and base then
		--   threw it out 50 cm in a tenth of a second (6.5 m/s) while both feet slid into place.
		--   That was the jump. Enter now has no fade-out and base joins it just before its end.
		-- * taking's base ends its hand-over in the hold pose (hand at the hip, 13 cm up) from 0.77 s
		--   with the left foot still back; giving's base starts in that same pose. So the second
		--   half needs no enter: your taking clip goes straight into your giving clip (feet do not
		--   move), and his giving clip into his taking clip with a longer blend that is his reach.
		-- * giving: the hand is furthest out 0.22-0.35 s into base; taking: the hand waits out
		--   there until 0.25 s and then pulls back. So the first pass is at 0.27 s at the latest.
		-- The numbers 3 and 4 of a side: how long its enter clip is, taking and giving (clip files).
		front = { 0xaf031548, 0xbea50ddf, 0.767, 0.800 }, left = { 0x6b5e913c, 0xc3c6506b, 1.033, 1.100 }, right = { 0x6a8e8066, 0x420c2fc8, 0.800, 0.933 },
		lead = 0.03,            -- s before enter's end that base is started
		join = 0.10,            -- s of blend from enter into base
		swap_you = 0.25,        -- s of blend from your taking clip into your giving clip
		swap_him = 0.35,        -- s of blend from his giving clip into his taking clip: his reach
		latest1 = 0.27,         -- s into the first base: the cash has changed hands by now
		latest = 0.31,          -- s into the second base: the package has
		kept = 0.80,            -- s into base: the cash leaves your hand, the package comes out, the second half starts
		done = 1.35 },          -- s into the second base: over, he may go (his feet are back under him by then)
	-- (set 189z18, hand to hand: yours out at 0.49 ahead / 0.22 right when giving, 0.64 / 0.07 when
	-- taking, and the thing between them: he belongs 1.23 m ahead, 0.29 m to your right)
	stand = { 1.23, 0.29 },
	-- The game's hand-over clips (dictionary and clip: joaat of their names; front_0 = to someone
	-- in front). obj: seconds into the clip the thing changes hands ("object" tag); free: seconds
	-- in when the next clip may start ("interruptible" tag). Duffel: no object tag, a guess.
	small = { give = 0xf2caefc3, take = 0x9a819d31, clip = 0x196657fe, obj = 0.50, free = 1.27,
		left = 0xfb45181b, right = 0x777e4434 },   -- set 189: left_0 / right_0, for someone beside you
	duffel = { give = 0x35bfb752, take = 0x461fb67a, clip = 0x196657fe, obj = 0.55, free = 1.47 },
	duffel_over = 448,          -- grams (a pound)
	bag_over = 28,              -- grams (an ounce)
	-- What is handed over: the props' 64-bit model keys (Murmur3 of the model name), sizes measured.
	baggie = "a1360bd78b054a34",    -- prop_am_coke_bag_01a: one small zip baggie, 5 x 8 cm
	pills = "48dcb755d37a3398",     -- prop_am_pill_bag_medium_01a: the same size, for pills
	-- Set 196e ("there should be different model for each weight of each item over a pound should be
	-- a duffel no matter what but under a pound should all have different models"): for each drug
	-- the game's own props, smallest first: { from this many grams (deuces, vapes), the model's key }.
	-- The last step that is not above the amount is the one handed over. Every model was read from
	-- the game's files and drawn; where the game has no prop for
	-- a weight, neighbouring weights share one. "Even one deuce of lean should be a cup": the cup
	-- from 1, the bottle from a pint (10 deuces), the syrup jug from 28. Written by
	-- a script of the author's (not part of the mod), as are these models' lines in `grip` and `carry`.
	ladder = {
		Weed = {
			{ 1, "a4fe543e93438211" },      -- prop_am_joint_thc_01a, 1 x 9 x 1 cm
			{ 2, "69439c8c64e86f64" },      -- prop_am_blunt_01a, 1 x 8 x 1 cm
			{ 5, "b044a4e8456d5a52" },      -- prop_am_weed_bag_01a, 13 x 15 x 4 cm
			{ 14, "def3ce73c3797d54" },      -- prop_am_drugs_jar_01a, 10 x 10 x 18 cm
			{ 28, "6617d8869e9fb710" },      -- prop_am_com_drugs_weed_bagged_01a, 14 x 26 x 7 cm
			{ 112, "79849da26d240df5" },      -- prop_am_weed_box_01a, 31 x 19 x 17 cm
		},
		Cocaine = {
			{ 1, "13079b41246ad0f4" },      -- prop_am_coke_bullet_01a, 2 x 6 x 2 cm
			{ 2, "a1360bd78b054a34" },      -- prop_am_coke_bag_01a, 1 x 5 x 8 cm
			{ 5, "f2accc956add5ac5" },      -- prop_am_coke_bag_01b, 1 x 5 x 8 cm
			{ 28, "016d1aeb8a3e48d9" },      -- prop_am_com_drugs_coke_bagged_01b, 7 x 13 x 2 cm
			-- set 241 ("why is my customers not holding bricks of cocaine", sold 56 g): the brick from
			-- 2 oz (an Ounce dealer's biggest order), was from 112 g; CONFIG.addon.swap makes it vh_brick_01a
			{ 56, "700a7b9c80f38305" },       -- prop_am_com_drugs_coke_bagged_01a, 15 x 27 x 5 cm
			{ 112, "700a7b9c80f38305" },      -- prop_am_com_drugs_coke_bagged_01a, 15 x 27 x 5 cm
		},
		Crack = {
			{ 1, "d7bd2cd40c0e1bec" },      -- prop_am_pill_bag_small_01a, 0.8 x 3 x 4 cm
			{ 5, "f2accc956add5ac5" },      -- prop_am_coke_bag_01b, 1 x 5 x 8 cm
			{ 28, "4158aedb885b1b90" },      -- prop_am_crack_bag_01a, 13 x 11 x 16 cm
			-- set 218 ("the crack model which is crack split up looks bad ... how are they carrying little
			-- pieces like that"): the broken slab (prop_am_drugs_crack_cake_01a, 4e62bdd06053df86, loose on
			-- the palm from 112 g) is out: the bag of it up to a pound, where the duffel takes over
		},
		Crystal = {
			{ 1, "6ce1c77fc589bb0a" },      -- prop_am_com_drugs_meth_cellerica_01a, 1 x 1 x 9 cm
			{ 2, "fb944fcd54e3723e" },      -- prop_am_drugs_bag_crystals_01a, 5 x 8 x 1 cm
			{ 7, "5851f11690fb670d" },      -- prop_am_drugs_bottle_crystals_01a, 4 x 4 x 7 cm
			{ 28, "4622341466e1fc28" },      -- prop_am_com_drugs_meth_bagged_01a, 14 x 26 x 7 cm
		},
		MDMA = {
			{ 1, "93769c689317ac12" },      -- prop_am_cs_pill_01a, 0.7 x 2 x 0.7 cm
			{ 2, "d7bd2cd40c0e1bec" },      -- prop_am_pill_bag_small_01a, 0.8 x 3 x 4 cm
			{ 5, "ab291f1a62bea86e" },      -- prop_am_com_drugs_molly_bag_small_01a, 1 x 5 x 8 cm
			{ 14, "2c48ec052b629f3f" },      -- prop_am_pill_bag_01a, 15 x 6 x 10 cm
			{ 28, "99b4d5245434442a" },      -- prop_am_com_drugs_ecstacy_bagged_01a, 14 x 26 x 6 cm
		},
		Percocets = {
			{ 1, "4ccc9a8adc9cf09d" },      -- prop_am_pill_ralladol_01a, 1 x 2 x 0.4 cm
			{ 2, "48dcb755d37a3398" },      -- prop_am_pill_bag_medium_01a, 1 x 5 x 8 cm
			{ 5, "87b78a0d9358bbe5" },      -- prop_am_pill_zombix_blister_01a, 14 x 7 x 0.7 cm
			{ 14, "b1dbbdcb99195042" },      -- prop_am_com_pills_bottle_02a, 4 x 4 x 7 cm
			{ 28, "0e1581dc72d008cb" },      -- prop_am_pills_bottle_01a, 7 x 7 x 12 cm
			{ 112, "fd9524db2f9e8205" },      -- prop_am_com_drugs_pharma_bagged_01a, 14 x 26 x 7 cm
		},
		Acid = {
			{ 1, "d7bd2cd40c0e1bec" },      -- prop_am_pill_bag_small_01a, 0.8 x 3 x 4 cm
			{ 5, "48dcb755d37a3398" },      -- prop_am_pill_bag_medium_01a, 1 x 5 x 8 cm
			{ 14, "2ae19e0e982fd945" },      -- prop_am_drug_bag_empty_01a, 9 x 13 x 0.2 cm
			{ 28, "d272163847a7e566" },      -- prop_am_com_drugs_acid_bagged_01a, 14 x 25 x 6 cm
		},
		Shrooms = {
			{ 1, "f43d452fccff45db" },      -- prop_am_shroom_01a, 2 x 5 x 3 cm
			{ 2, "7c650d86a63addb5" },      -- prop_am_shroom_01b, 3 x 9 x 3 cm
			{ 5, "9ad3eb944f58d23c" },      -- prop_am_shroom_01d, 4 x 8 x 3 cm
			{ 14, "e7d795d3670a8d9b" },      -- prop_am_food_box_shrooms_01a, 22 x 15 x 9 cm
			{ 112, "b70b0947ad626e7b" },      -- prop_am_com_drugs_mushrooms_bagged_01a, 14 x 26 x 7 cm
		},
		["Purple Drank"] = {
			{ 1, "c5e048f2ddc454fc" },      -- prop_am_drugs_lean_cup_01b, 9 x 9 x 13 cm
			{ 8, "984f3de9f93ee2cd" },      -- prop_am_com_drugs_lean_bagged_01a, 7 x 7 x 15 cm (set 215: a pint is 8 deuces, was 10)
			{ 28, "e2c8c68c208eb2ff" },      -- prop_am_syrup_jug_01a, 8 x 11 x 13 cm
		},
		["THC Vapes"] = {
			{ 1, "61fdfe01fa2a792a" },      -- prop_am_vape_thc_01a, 2 x 2 x 16 cm
			{ 2, "e39523add46ab9cd" },      -- prop_am_vape_02a, 2 x 4 x 13 cm
			{ 5, "c25c9dd07a13dc13" },      -- prop_am_ld_vapebox_cellerica_01a, 10 x 15 x 5 cm
			{ 14, "2af8b1bd67eecb61" },      -- prop_am_ld_vapebox_mlm_initi_01a, 10 x 15 x 5 cm
			{ 28, "db571ec1d236377b" },      -- prop_am_com_drugs_vape_bagged_01a, 17 x 24 x 3 cm
		},
		Steroids = {
			{ 1, "509e858fb43cb953" },      -- prop_am_syringe_01a, 3 x 2 x 20 cm
			{ 5, "48dcb755d37a3398" },      -- prop_am_pill_bag_medium_01a, 1 x 5 x 8 cm
			{ 14, "306268a59aaedad4" },      -- prop_am_vials_box_01b, 11 x 8 x 5 cm
			{ 28, "553beffb450cb227" },      -- prop_am_vials_box_01a, 14 x 11 x 14 cm
			{ 112, "4be895b7477aa36d" },      -- prop_am_com_drugs_steroids_bagged_01a, 14 x 25 x 6 cm
		},
	},
	pill_drugs = { Percocets = true, MDMA = true, Steroids = true, Acid = true },
	ounce = {                       -- an ounce and more
		Weed = "6617d8869e9fb710",          -- prop_am_com_drugs_weed_bagged_01a, 14 x 26 cm
		-- Set 196 ("is there not already a brick?"): the game's own packaged cocaine, a wrapped
		-- brick 15 x 27 x 5 cm lying flat with its origin under its middle, as the crystal bag
		-- has (read from the game's files). It was the crystal bag (ounce_other) until now.
		Cocaine = "700a7b9c80f38305",       -- prop_am_com_drugs_coke_bagged_01a
		-- Set 196b ("use all of these"): every drug the game has a packaged model for gets its
		-- own (sizes read from the game's files; all lie flat with the origin under the middle,
		-- but the lean, a bottle 7 cm across and 15 tall standing on its base).
		Acid = "d272163847a7e566",          -- prop_am_com_drugs_acid_bagged_01a, 14 x 25 x 6 cm
		MDMA = "99b4d5245434442a",          -- prop_am_com_drugs_ecstacy_bagged_01a, 14 x 26 x 6 cm
		Shrooms = "b70b0947ad626e7b",       -- prop_am_com_drugs_mushrooms_bagged_01a, 14 x 26 x 7 cm
		Percocets = "fd9524db2f9e8205",     -- prop_am_com_drugs_pharma_bagged_01a, 14 x 26 x 7 cm
		Steroids = "4be895b7477aa36d",      -- prop_am_com_drugs_steroids_bagged_01a, 14 x 26 x 7 cm
		["THC Vapes"] = "db571ec1d236377b",  -- prop_am_com_drugs_vape_bagged_01a, 17 x 25 x 3 cm (was prop_am_paper_bag_01a, 62345dc1b7f06d8e)
		["Purple Drank"] = "984f3de9f93ee2cd",   -- prop_am_com_drugs_lean_bagged_01a (was the paper bag too)
		Crack = "4158aedb885b1b90",         -- prop_am_crack_bag_01a (set 218: was the broken slab, prop_am_drugs_crack_cake_01a)
	},
	ounce_pills = "2c48ec052b629f3f",   -- prop_am_pill_bag_01a, 15 x 10 cm
	ounce_other = "4622341466e1fc28",   -- prop_am_com_drugs_meth_bagged_01a, 14 x 26 cm
	duffel_model = "56708eb2fd556351",  -- set 189h: veh_bag_duffle_01a_sm (no strap); was  -- prop_am_bag_player_duffle_gym_02a (set 189c: the bag you wear; the con_ duffel crumples)
	cash = "c8ebed70abe6c7a3",      -- prop_am_com_cash_roll_pocket_01a, 4 x 8 cm
	envelope = "e80fa4f45c021b76",  -- prop_am_com_cash_envelope_pocket_01a, 20 x 10 cm, from envelope_over dollars
	envelope_over = 1000,
	-- Set 186 ("it floats in the air for a second then he grabs it"): in the receive clip the
	-- receiver's prop bone (PH_R_Hand) starts where the thing is offered and his hand reaches it
	-- later, so a thing put on him early floats. It stays on the giver's bone (which carries it
	-- all the way to the other hand) until `swap` seconds into the clips, and the cash is made
	-- in his hand only as he starts handing it to you.
	swap = 0.95,
	start_wait = 0.6,           -- seconds the first clips may wait for their dictionaries
	cash_held = 1.2,            -- seconds the cash is in your hand before it goes in your pocket
	buy_reach = 4.0,            -- set 189z23: metres from a plug within which buying has a hand-over
	buy_kept = 0.9,             -- seconds what you bought stays in your hand before it is in your bag
	sample_kept = 12,           -- seconds a sample's packet stays in the passer-by's hand
	-- Set 199: items are fitted to the holder's fingers as the game shows them (see `fit` below).
	fit = { on = true,
		every = 0.15, every_held = 0.4,     -- seconds between looks at the fingers: in a hand-over, and after
		move = 0.007, turn = 0.2,           -- the item is put again when the fit moved this far (metres, radians)
		thumb = 0.010, finger = 0.008, palm = 0.016 },      -- half a thumb's and a finger's thickness, the palm's skin under the bone
	-- Each model's kind and box (low corner, high corner; from the game's meshes):
	-- "bag" = flat, held by one end; "stick" = thin, across the fingers; "fist" = round, in the bend
	-- of the fingers; "pack" = held by one end, or by its long edge when over 21 cm.
	shape = {
		["69439c8c64e86f64"] = { "stick", -0.006, -0.034, -0.006, 0.006, 0.046, 0.006 },      -- blunt_01a
		["a1360bd78b054a34"] = { "bag", -0.005, -0.026, 0.000, 0.005, 0.025, 0.076 },      -- coke_bag_01a
		["f2accc956add5ac5"] = { "bag", -0.005, -0.026, 0.000, 0.005, 0.025, 0.076 },      -- coke_bag_01b
		["13079b41246ad0f4"] = { "stick", -0.009, -0.027, -0.008, 0.009, 0.028, 0.008 },      -- coke_bullet_01a
		["d272163847a7e566"] = { "pack", -0.070, -0.128, 0.000, 0.066, 0.123, 0.056 },      -- com_drugs_acid_bagged_01a
		["700a7b9c80f38305"] = { "pack", -0.076, -0.135, 0.000, 0.072, 0.134, 0.051 },      -- com_drugs_coke_bagged_01a
		["016d1aeb8a3e48d9"] = { "pack", -0.037, -0.067, 0.000, 0.037, 0.067, 0.025 },      -- com_drugs_coke_bagged_01b
		["99b4d5245434442a"] = { "pack", -0.071, -0.129, -0.000, 0.071, 0.129, 0.064 },      -- com_drugs_ecstacy_bagged_01a
		["984f3de9f93ee2cd"] = { "fist", -0.036, -0.036, 0.000, 0.036, 0.036, 0.149 },      -- com_drugs_lean_bagged_01a
		["4622341466e1fc28"] = { "pack", -0.080, -0.130, 0.000, 0.063, 0.128, 0.065 },      -- com_drugs_meth_bagged_01a
		["6ce1c77fc589bb0a"] = { "stick", -0.005, -0.005, -0.000, 0.005, 0.005, 0.089 },      -- com_drugs_meth_cellerica_01a
		["ab291f1a62bea86e"] = { "bag", -0.005, -0.026, 0.000, 0.005, 0.025, 0.076 },      -- com_drugs_molly_bag_small_01a
		["b70b0947ad626e7b"] = { "pack", -0.079, -0.129, 0.000, 0.063, 0.126, 0.065 },      -- com_drugs_mushrooms_bagged_01a
		["fd9524db2f9e8205"] = { "pack", -0.079, -0.129, 0.000, 0.063, 0.128, 0.065 },      -- com_drugs_pharma_bagged_01a
		["4be895b7477aa36d"] = { "pack", -0.069, -0.130, 0.000, 0.074, 0.125, 0.064 },      -- com_drugs_steroids_bagged_01a
		["db571ec1d236377b"] = { "pack", -0.083, -0.121, -0.001, 0.087, 0.124, 0.032 },      -- com_drugs_vape_bagged_01a
		["6617d8869e9fb710"] = { "pack", -0.071, -0.129, 0.000, 0.071, 0.129, 0.067 },      -- com_drugs_weed_bagged_01a
		["b1dbbdcb99195042"] = { "fist", -0.018, -0.019, 0.000, 0.018, 0.019, 0.069 },      -- com_pills_bottle_02a
		["4158aedb885b1b90"] = { "fist", -0.050, -0.043, 0.000, 0.076, 0.065, 0.156 },      -- crack_bag_01a
		["93769c689317ac12"] = { "stick", -0.004, -0.011, -0.000, 0.004, 0.011, 0.007 },      -- cs_pill_01a
		["2ae19e0e982fd945"] = { "bag", -0.044, -0.066, 0.000, 0.043, 0.067, 0.002 },      -- drug_bag_empty_01a
		["fb944fcd54e3723e"] = { "bag", -0.026, -0.039, 0.000, 0.026, 0.038, 0.010 },      -- drugs_bag_crystals_01a
		["5851f11690fb670d"] = { "fist", -0.019, -0.019, 0.000, 0.019, 0.019, 0.068 },      -- drugs_bottle_crystals_01a
		["4e62bdd06053df86"] = { "pack", -0.117, -0.104, 0.000, 0.076, 0.082, 0.014 },      -- drugs_crack_cake_01a
		["def3ce73c3797d54"] = { "fist", -0.048, -0.048, 0.000, 0.048, 0.048, 0.179 },      -- drugs_jar_01a
		["c5e048f2ddc454fc"] = { "fist", -0.044, -0.044, 0.000, 0.044, 0.044, 0.131 },      -- drugs_lean_cup_01b
		["e7d795d3670a8d9b"] = { "pack", -0.110, -0.081, 0.000, 0.110, 0.074, 0.085 },      -- food_box_shrooms_01a
		["a4fe543e93438211"] = { "stick", -0.005, -0.034, -0.005, 0.005, 0.054, 0.005 },      -- joint_thc_01a
		["c25c9dd07a13dc13"] = { "pack", -0.051, -0.077, -0.000, 0.052, 0.077, 0.052 },      -- ld_vapebox_cellerica_01a
		["2af8b1bd67eecb61"] = { "pack", -0.051, -0.076, 0.000, 0.051, 0.076, 0.051 },      -- ld_vapebox_mlm_initi_01a
		["2c48ec052b629f3f"] = { "pack", -0.075, -0.030, 0.000, 0.076, 0.030, 0.104 },      -- pill_bag_01a
		["48dcb755d37a3398"] = { "bag", -0.005, -0.026, 0.000, 0.006, 0.025, 0.076 },      -- pill_bag_medium_01a
		["d7bd2cd40c0e1bec"] = { "bag", -0.003, -0.016, -0.022, 0.005, 0.018, 0.022 },      -- pill_bag_small_01a
		["4ccc9a8adc9cf09d"] = { "stick", -0.005, -0.009, -0.002, 0.005, 0.009, 0.002 },      -- pill_ralladol_01a
		["87b78a0d9358bbe5"] = { "bag", -0.069, -0.035, 0.000, 0.069, 0.035, 0.007 },      -- pill_zombix_blister_01a
		["0e1581dc72d008cb"] = { "fist", -0.033, -0.033, 0.000, 0.033, 0.033, 0.123 },      -- pills_bottle_01a
		["f43d452fccff45db"] = { "stick", -0.012, -0.024, 0.000, 0.012, 0.022, 0.026 },      -- shroom_01a
		["7c650d86a63addb5"] = { "stick", -0.017, -0.043, 0.000, 0.018, 0.043, 0.032 },      -- shroom_01b
		["9ad3eb944f58d23c"] = { "stick", -0.009, -0.040, 0.000, 0.026, 0.041, 0.033 },      -- shroom_01d
		["509e858fb43cb953"] = { "stick", -0.017, -0.008, -0.132, 0.017, 0.008, 0.068 },      -- syringe_01a
		["e2c8c68c208eb2ff"] = { "fist", -0.041, -0.066, 0.000, 0.041, 0.041, 0.133 },      -- syrup_jug_01a
		["e39523add46ab9cd"] = { "stick", -0.012, -0.022, -0.000, 0.012, 0.022, 0.126 },      -- vape_02a
		["61fdfe01fa2a792a"] = { "stick", -0.009, -0.009, -0.000, 0.009, 0.010, 0.159 },      -- vape_thc_01a
		["553beffb450cb227"] = { "pack", -0.070, -0.043, 0.000, 0.070, 0.063, 0.144 },      -- vials_box_01a
		["306268a59aaedad4"] = { "pack", -0.054, -0.042, 0.000, 0.054, 0.042, 0.054 },      -- vials_box_01b
		["b044a4e8456d5a52"] = { "pack", -0.065, -0.075, 0.000, 0.065, 0.075, 0.041 },      -- weed_bag_01a
		["79849da26d240df5"] = { "pack", -0.222, -0.094, 0.000, 0.083, 0.094, 0.170 },      -- weed_box_01a
		["c8ebed70abe6c7a3"] = { "bag", -0.028, -0.028, -0.038, 0.028, 0.028, 0.038 },      -- cash roll
		["e80fa4f45c021b76"] = { "pack", -0.102, -0.061, -0.003, 0.098, 0.036, 0.023 },      -- cash envelope
		["9f8bcfd3bd64896e"] = { "pack", -0.080, -0.051, 0.000, 0.080, 0.051, 0.041 },      -- vh_brick_01a (set 233; its body, without the two thin fins)
		["37ce2eeeaebb35e0"] = { "fist", -0.034, -0.028, 0.000, 0.035, 0.028, 0.066 },      -- vh_crack_bag_01a (up to its knot; the tail sticks out of the fist)
	},
	drop = 25,                  -- seconds he walks with the package before it goes
	-- Set 233 (add-on models): the mod's own props, streamed by vise-vfs from mods\stream\addon
	-- (<name>.zdr and <name>.ztyp; no game file is changed). `swap`: the game's prop (its key) =
	-- { the mod's model, its key (vise.mm3_64 of the name) } that is handed over in its place.
	-- Only on a VISE whose scripts have vise.vehicle_addons (0.9.1; not in 0.6.2 or 0.7.0): on
	-- an older one nothing here is called. There, only when the game knows the model
	-- (STREAMING::IS_MODEL_VALID) and it was seen in memory once (asked for as you walk up
	-- with an order it fits, let go again at once: the plugin loads what it makes). Its object
	-- is looked for from `look` seconds after it was asked of the plugin, every `again`
	-- seconds, until it is seen or the package is taken away again; not seen in `look_for`
	-- seconds, or in `misses` hand-overs running, or never in memory: left alone for the
	-- session. In every other case: the game's prop, as before. Who hands what, and when,
	-- is unchanged. `on = false`: nothing of this is called or written.
	addon = { on = true,      -- (switched on 2026-12-20 with the model files in mods\stream\addon; false: the game's own props)
		loaded = true,      -- false: IS_MODEL_VALID alone decides (the plugin loads the model as it makes the object)
		every = 5,          -- seconds between asks for a model that is not in memory yet
		tries = 6,          -- asked for this often and never in memory: not used again this session
		look = 5,           -- seconds after "PROP S" with one of these to the first look for its object
		again = 3,          -- seconds between the looks after that
		look_for = 42,      -- seconds in all: the plugin's own limits (10 s for the model's number, 10 s for "loaded", 20 s for the object) and 2
		misses = 2,         -- hand-overs running that ended sooner than that with no object seen: as much
		swap = {
			["700a7b9c80f38305"] = { "vh_brick_01a", "9f8bcfd3bd64896e" },        -- for prop_am_com_drugs_coke_bagged_01a (Cocaine from 56 g, set 241): a wrapped brick, 16 x 10 x 4 cm
			["4158aedb885b1b90"] = { "vh_crack_bag_01a", "37ce2eeeaebb35e0" },    -- for prop_am_crack_bag_01a (Crack from 28 g): a knotted bag, 7 x 6 x 9 cm
		} },
}

-- (prop_am_coke_baggies_01a, used in set 183, is a pile of baggies 17 cm across: "looks weird".)

return function(api)
	local N, log = api.call, api.log
	local ASK = "drug_dealer: "
	local TAG = "drug_pack: "
	local run = nil          -- the hand-over under way
	local held = nil         -- the package he walks off with: { t0 }
	local after = nil        -- what to do once he may go (drug_dropoff's customer_leave)
	local ticks = 0
	local warm_at = -100
	local look = nil        -- set 233: the mod's model just asked of the plugin: { key, x, y, z (where it was made), t0, next }
	local look_step = nil   -- (given further down; drop() calls it)
	-- FORK CHANGE: sales on foot and samples are a handshake (lib\drug_shake.luau), with nothing to see in
	-- the hands. Not there, or it could not be played: the hand-over with items, as before.
	local SHAKE = nil
	do
		local ok, make = pcall(require, "drug_shake")
		local ok2, h = pcall(function() return make({ call = N, log = log, save = api.save, load = api.load }) end)
		SHAKE = ok and ok2 and type(h) == "table" and h or nil
		if not SHAKE then
			log(TAG .. "no handshake: scripts\\lib\\drug_shake.luau " .. tostring(ok and h or make))
		end
	end

	local function now()
		local ok, ms = pcall(N, "MISC::GET_GAME_TIMER", "->i32")
		if ok and type(ms) == "number" and ms > 0 then
			return ms / 1000
		end
		return ticks / 43
	end

	-- Set 199 ("THE ITEMS SHOULD BE BETTER PLACED IN HAND"): an item is no longer put at a fixed
	-- place worked out for one finger pose. Where the holder's thumb and finger joints are is read
	-- from the game as the item is put in the hand and several times a second after, in the hand
	-- bone's own axes (its turn comes from ENTITY::_GET_WORLD_ROTATION_OF_ENTITY_BONE, order 2 =
	-- Rz * Rx * Ry in radians, checked in the game against the knuckles), and the item is laid on
	-- the inner side of the last index and middle finger joints with its long side out of the
	-- hand; a thing thicker than the room up to the thumb is squeezed evenly by both; cups and
	-- bottles go in the bend of the fingers under the palm, their top under the thumb. The grips
	-- in CONFIG stay for when the fingers cannot be read. Worked out and drawn outside the mod
	-- (hand_fit.py gives the same numbers as `fit` here).
	local FIT = CONFIG.fit
	local fits = {}          -- per prop slot: { ped, who, s = its CONFIG.shape row, f = the fit last sent, t = next look }
	local JOINTS = { { "t1", 0xf3d56a94 }, { "t2", 0xe1974618 }, { "i1", 0x664f4c02 }, { "i2", 0x48509005 }, { "i3", 0x3f3e7de1 },
		{ "m1", 0xf60d682c }, { "m2", 0xc8638cd9 }, { "m3", 0xd9922f36 } }

	local function unit3(x, y, z)
		local d = math.sqrt(x * x + y * y + z * z)
		if d < 1e-6 then
			return 1, 0, 0
		end
		return x / d, y / d, z / d
	end

	-- The ped's thumb, index and middle finger joints in its right hand bone's axes, or nil.
	local function joints(ped)
		if ped == nil then
			return nil
		end
		local okh, hi = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, tonumber(CONFIG.hand, 16))
		if not okh or type(hi) ~= "number" or hi < 0 then
			return nil
		end
		local okp, hx, hy, hz = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, hi)
		local okr, rx, ry, rz = pcall(N, "ENTITY::_GET_WORLD_ROTATION_OF_ENTITY_BONE", "h,i32,i32,i32->v3", ped, hi, 0, 2)
		if not okp or type(hx) ~= "number" or type(hz) ~= "number" or not okr or type(rx) ~= "number" or type(rz) ~= "number" then
			return nil
		end
		local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
		local ax, ay, az = cz * cy - sz * sx * sy, sz * cy + cz * sx * sy, -cx * sy      -- the hand's X, Y and Z in the world
		local bx, by, bz = -sz * cx, cz * cx, sx
		local dx, dy, dz = cz * sy + sz * sx * cy, sz * sy - cz * sx * cy, cx * cy
		local J = {}
		for _, b in JOINTS do
			local ok, i = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, b[2])
			if not ok or type(i) ~= "number" or i < 0 then
				return nil
			end
			local ok2, x, y, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
			if not ok2 or type(x) ~= "number" or type(z) ~= "number" then
				return nil
			end
			x, y, z = x - hx, y - hy, z - hz
			J[b[1]] = { x * ax + y * ay + z * az, x * bx + y * by + z * bz, x * dx + y * dy + z * dz }
		end
		local k = J.i1
		local d = math.sqrt(k[1] * k[1] + k[2] * k[2] + k[3] * k[3])
		if d < 0.06 or d > 0.14 or k[1] < 0.04 then      -- (measured: the index knuckle is 0.097 m from the bone, 0.089 along X)
			return nil
		end
		return J
	end

	-- Where a thing of shape <s> = { kind, its box's low corner, its high corner } goes in a hand
	-- with joints <J>: { offset x, y, z, turn x, y, z (radians), e = where its three axes point }.
	local function fit(J, s)
		local kind = s[1]
		local lo, hi = { s[2], s[3], s[4] }, { s[5], s[6], s[7] }
		local ext = { hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3] }
		local held = { (hi[1] + lo[1]) / 2, (hi[2] + lo[2]) / 2, (hi[3] + lo[3]) / 2 }     -- the model's point that is put at g
		local t1, t2, i1, i2, i3, m1, m2, m3 = J.t1, J.t2, J.i1, J.i2, J.i3, J.m1, J.m2, J.m3
		local ux, uy, uz = unit3(t2[1] - t1[1], t2[2] - t1[2], t2[3] - t1[3])      -- the way the thumb points
		local e = {}
		local gx, gy, gz
		if kind == "fist" then
			local r, h = math.min(ext[1], ext[2]) / 2, ext[3]
			local cz = -FIT.palm - r
			local cx = 0.090
			for _, q in { i2, i3, m2, m3 } do       -- as far into the bend of the fingers as they let it
				local dz, R = cz - q[3], r + FIT.finger
				if math.abs(dz) < R then
					cx = math.min(cx, q[1] - math.sqrt(R * R - dz * dz))
				end
			end
			cx = math.max(cx, 0.045)
			local top = (i1[2] + m1[2]) / 2 - 0.030 + h / 2
			local tx, ty, tz = t2[1] + ux * 0.020, t2[2] + uy * 0.020, t2[3] + uz * 0.020
			if math.sqrt((tx - cx) ^ 2 + (tz - cz) ^ 2) < r - 0.004 and top > ty - FIT.thumb then
				top = math.max(ty - FIT.thumb, i1[2] - 0.004)        -- its top under the thumb, not around it
			end
			e[1], e[2], e[3] = { 1, 0, 0 }, { 0, 0, -1 }, { 0, 1, 0 }      -- its up to the thumb's side
			gx, gy, gz = cx, top - h / 2, cz
		else
			local ax, ay, az = unit3(i3[1] - i2[1], i3[2] - i2[2], i3[3] - i2[3])
			local bx, by, bz = unit3(m3[1] - m2[1], m3[2] - m2[2], m3[3] - m2[3])
			local dx, dy, dz = unit3(ax + bx, ay + by, az + bz)
			local px, py, pz = (i3[1] + ax * 0.011 + m3[1] + bx * 0.011) / 2, (i3[2] + ay * 0.011 + m3[2] + by * 0.011) / 2,
				(i3[3] + az * 0.011 + m3[3] + bz * 0.011) / 2
			local nx, ny, nz = dz, 0, -dx          -- the side of the last finger joints that faces the palm
			if math.sqrt(nx * nx + nz * nz) > 0.2 then
				nx, ny, nz = unit3(nx, ny, nz)
			else
				nx, ny, nz = 0, 0, -1
			end
			local sx, sy, sz = px + nx * FIT.finger, py + ny * FIT.finger, pz + nz * FIT.finger
			local a, b, c = 1, 2, 3                -- its thin, middle and long side
			if ext[b] < ext[a] then a, b = b, a end
			if ext[c] < ext[b] then b, c = c, b end
			if ext[b] < ext[a] then a, b = b, a end
			local t = ext[a]
			local vx, vy, vz = t2[1] + ux * 0.016 - sx, t2[2] + uy * 0.016 - sy, t2[3] + uz * 0.016 - sz
			local along = vx * nx + vy * ny + vz * nz
			local room = along - FIT.thumb         -- between the finger pads and the thumb
			local side = math.sqrt((vx - nx * along) ^ 2 + (vy - ny * along) ^ 2 + (vz - nz * along) ^ 2)
			local cn = t / 2                       -- lying on the finger pads
			if room > 0 and room < t and side < 0.06 then
				cn = room / 2                      -- thicker than the room: squeezed evenly by fingers and thumb
			end
			gx, gy, gz = sx + nx * cn, sy + ny * cn, sz + nz * cn
			local qx, qy, qz = gx - (i1[1] + m1[1]) * 0.3, gy - (i1[2] + m1[2]) * 0.3, gz - (i1[3] + m1[3]) * 0.3     -- out, from the palm's middle
			local k = qx * nx + qy * ny + qz * nz
			qx, qy, qz = qx - nx * k, qy - ny * k, qz - nz * k
			if math.sqrt(qx * qx + qy * qy + qz * qz) < 0.01 then
				k = dx * nx + dy * ny + dz * nz
				qx, qy, qz = dx - nx * k, dy - ny * k, dz - nz * k
			end
			qx, qy, qz = unit3(qx, qy, qz)
			local a_t, a_o = a, c                  -- held by one end, the long side out of the hand
			if kind == "stick" or ext[c] > 0.21 then
				a_o = b                            -- a stick lies across the fingers; a big pack is held by its long edge
			end
			local a_3 = 6 - a_t - a_o
			local wx, wy, wz = ny * qz - nz * qy, nz * qx - nx * qz, nx * qy - ny * qx
			if not ((a_t == 1 and a_o == 2) or (a_t == 2 and a_o == 3) or (a_t == 3 and a_o == 1)) then
				wx, wy, wz = -wx, -wy, -wz
			end
			e[a_t], e[a_o], e[a_3] = { nx, ny, nz }, { qx, qy, qz }, { wx, wy, wz }
			local L = ext[a_o]
			held[a_o] = lo[a_o] + (kind == "stick" and L / 2 or math.max(0.012, math.min(0.032, 0.4 * L)))
		end
		local ex, ey, ez = e[1], e[2], e[3]
		local out = { gx - (ex[1] * held[1] + ey[1] * held[2] + ez[1] * held[3]), gy - (ex[2] * held[1] + ey[2] * held[2] + ez[2] * held[3]),
			gz - (ex[3] * held[1] + ey[3] * held[2] + ez[3] * held[3]), 0, 0, 0, e = e }
		if math.abs(ey[3]) > 0.99995 then           -- (the turn is Rz * Rx * Ry, as the game's attach reads it)
			if ey[3] > 0 then
				out[4], out[5] = math.pi / 2, math.atan2(ex[2], ex[1])
			else
				out[4], out[5] = -math.pi / 2, math.atan2(-ex[2], ex[1])
			end
		else
			out[4], out[5], out[6] = math.asin(ey[3]), math.atan2(-ex[3], ez[3]), math.atan2(-ey[1], ey[2])
		end
		for k = 1, 6 do
			if out[k] ~= out[k] or math.abs(out[k]) > (k <= 3 and 0.6 or 3.2) then       -- (not a number, or nowhere near a hand)
				return nil
			end
		end
		return out
	end

	local function send(slot, who, ox, oy, oz, rx, ry, rz)
		log(ASK .. string.format("PROP A %d %s %.3f %.3f %.3f %.4f %.4f %.4f%s", slot, CONFIG.hand, ox, oy, oz, rx, ry, rz, who and " C" or ""))
	end

	-- The person nearest <x, y, z> who sits in a car and is not you (a car deal's customer), or nil.
	local function seated(you, x, y, z)
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, 3.0, true, true, out, false, true, true, true)
		local h = buffer.tostring(out)
		if not (ok and found == true and vise.native.handle_valid(h) and h ~= you) then
			return nil
		end
		local okv, inv = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false)
		return okv and inv == true and h or nil
	end

	local function hold(slot, who, model, carry, ped)
		local g = carry and CONFIG.carry[model or ""] or CONFIG.grip[model or ""] or CONFIG
		local s = FIT.on and CONFIG.shape[model or ""] or nil
		local old = fits[slot]
		fits[slot] = nil
		if s then
			if ped == nil and who then
				ped = run and run.him or (old and old.who and old.ped) or nil
			elseif ped == nil then
				local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
				ped = run and run.you or (okm and me) or nil
			end
			local J = joints(ped)
			local f = J and fit(J, s) or nil
			if ped ~= nil then
				fits[slot] = { ped = ped, who = who, s = s, f = f, t = now() + FIT.every, model = model }
			end
			if f then
				send(slot, who, f[1], f[2], f[3], f[4], f[5], f[6])
				log(TAG .. string.format("slot %d (%s, %s) fitted to %s fingers: index tip %.3f %.3f %.3f, thumb %.3f %.3f %.3f", slot, tostring(model), s[1],
					who and "their" or "your", J.i3[1], J.i3[2], J.i3[3], J.t2[1], J.t2[2], J.t2[3]))
				return
			end
		end
		-- set 189h: the game's attach reads the turn in RADIANS (order Rz * Rx * Ry, measured); CONFIG is in degrees
		send(slot, who, g.off[1], g.off[2], g.off[3], math.rad(g.rot[1]), math.rad(g.rot[2]), math.rad(g.rot[3]))
	end

	-- The fingers move through the clips and when he walks off: the item is put again when the
	-- fit has moved by more than a little (FIT.move metres, FIT.turn radians).
	local function refit()
		local t = now()
		for slot, f in fits do
			if t >= f.t then
				f.t = t + (run and FIT.every or FIT.every_held)
				local J = joints(f.ped)
				local g = J and fit(J, f.s) or nil
				if g then
					local p = f.f
					local move, turn = 1, 4
					if p then
						move = math.sqrt((g[1] - p[1]) ^ 2 + (g[2] - p[2]) ^ 2 + (g[3] - p[3]) ^ 2)
						local tr = 0
						for k = 1, 3 do
							tr += g.e[k][1] * p.e[k][1] + g.e[k][2] * p.e[k][2] + g.e[k][3] * p.e[k][3]
						end
						turn = math.acos(math.max(-1, math.min(1, (tr - 1) / 2)))
					end
					if move > FIT.move or turn > FIT.turn then
						send(slot, f.who, g[1], g[2], g[3], g[4], g[5], g[6])
						f.f = g
						f.n = (f.n or 0) + 1
					end
				end
			end
		end
	end
	local function drop(slot)
		local f = fits[slot]
		if f then
			log(TAG .. string.format("slot %d: %s, put again %d times as the fingers moved", slot, f.f and "it was fitted to the fingers" or "the fingers could not be read (the old grip)", f.n or 0))
		end
		fits[slot] = nil
		if slot == CONFIG.slot and look ~= nil then      -- set 233: a last look, then nothing to look for any more
			if look_step then
				look_step(true)
			end
			look = nil
		end
		log(ASK .. "PROP D " .. slot)
	end

	local function loaded(d)
		local ok, there = pcall(N, "STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", d)
		return ok and there == true
	end
	local function ask(d)
		pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", d)
	end

	-- A clip once, on a ped (you or him). True when the game took it.
	-- set 189z4 ("this time no handover happened": he stood 2.4 -> 2.3 m for 7 s): his stand-still
	-- order is cleared before the walk, and the walk is sent again when he stalls
	-- set 189z9 ("the handover doesnt work": he and you were each sent it 3 times and neither
	-- moved; clearing tasks in the same frame likely undid the walk): no clearing, and the walk is
	-- the helper plugin's ("CUST u", drug-inv.asi 0.53.0: the command that walks customers to
	-- your car door); this script's own call is only a fallback for an older plugin.
	-- Set 189z11 ("theres still no animation or items shown please sort this out and make it look
	-- perfect"). Three sales in a row he stopped 2.3 m off: TASK_FOLLOW_TO_OFFSET_OF_ENTITY keeps a
	-- following distance, whatever is asked. He is now sent with the game's go-to-a-point command,
	-- TASK_GO_STRAIGHT_TO_COORD_RELATIVE_TO_ENTITY, read from the game's code (rva 0x044C5B20):
	-- ped, entity, offset (one 16-byte vector: x and y floats in the first cell, z in the second),
	-- pace (+0x30), time in ms or -1 (+0x38), a flag (+0x40). It stops 0.5 m from the point (fixed
	-- in the game). Set 189z12: see CONFIG.walk_right for what was measured since.
	local function f32bits(v)
		local b = buffer.create(4)
		buffer.writef32(b, 0, v)
		return buffer.readu32(b, 0)
	end
	-- A stalled walk is sent the other way: TASK_GO_TO_ENTITY (rva 0x044C6440: ped, entity, time
	-- (+0x20), then two floats, taken as GTA V has them: how near to stop, and the pace).
	local function walk_to(him, you, other)
		if other then
			return pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", him, you, -1, CONFIG.close, CONFIG.walk_pace)
		end
		local cell = string.format("0x%08x%08x", f32bits(CONFIG.walk_ahead), f32bits(CONFIG.walk_right))
		return pcall(N, "TASK::TASK_GO_STRAIGHT_TO_COORD_RELATIVE_TO_ENTITY", "h,h,u64,u64,f32,i32,b->", him, you,
			cell, "0x0", CONFIG.walk_pace, CONFIG.walk_time, false)
	end

	-- set 189z3: metres between your right hand and his
	local function hand_gap(a, b)
		if a == nil or b == nil then
			return nil
		end
		local function at(ped)
			-- set 189z13: the bone the thing hangs on (PH_R_Hand), not the hand's own: in these
			-- clips the receiver's goes out to where the thing is offered before his hand does
			-- (set 189z18: the hand's own bone again: the things hang on it now)
			local ok, i = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, tonumber(CONFIG.hand, 16))
			if not ok or type(i) ~= "number" or i < 0 then
				return nil
			end
			local ok2, x, y, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
			return ok2 and type(x) == "number" and { x, y, z } or nil
		end
		local p, q = at(a), at(b)
		if p == nil or q == nil then
			return nil
		end
		return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2)
	end
	-- set 189z3: is now the moment to pass it? (w: this pass's watch state)
	local function meet_now(w, a, b, e, last)
		if e < CONFIG.pass_from then
			return false
		end
		local g = hand_gap(a, b)
		if g and (w.min == nil or g < w.min) then
			w.min, w.at = g, e
		end
		w.g = g
		if g and g <= CONFIG.meet then
			return true, "touch"
		end
		if g and w.min and w.min <= CONFIG.meet_max and g > w.min + 0.05 then
			return true, "closest"
		end
		if e >= last then
			return true, "late"
		end
		return false
	end

	-- Set 189z13: where a bone of `ped` is in YOUR axes (ahead / right / up of your middle), as words.
	local function spot(you, ped, bone)
		local okp, px, py, pz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", you, true)
		local okf, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", you)
		local oki, i = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, bone)
		if not (okp and okf and oki) or type(px) ~= "number" or type(fx) ~= "number" or type(i) ~= "number" or i < 0 then
			return "?"
		end
		local okb, x, y, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
		if not okb or type(x) ~= "number" then
			return "?"
		end
		local dx, dy = x - px, y - py
		return string.format("%.2f/%.2f/%.2f", dx * fx + dy * fy, dx * fy - dy * fx, z - pz)
	end
	-- The two things' bones and the two hands through a pass, ten times a second, for the log.
	local function track(r, t)
		local k = r.trk
		if k == nil or r.him == nil or #k.rows >= 14 or t - k.t0 < #k.rows * 0.1 then
			return
		end
		k.rows[#k.rows + 1] = string.format("%.1fs you %s hand %s, him %s hand %s", t - k.t0,
			spot(r.you, r.you, 0x81d2d8be), spot(r.you, r.you, 0xb35aba83), spot(r.you, r.him, 0x81d2d8be), spot(r.you, r.him, 0xb35aba83))
	end
	local function track_out(r)
		local k = r.trk
		r.trk = nil
		if k and CONFIG.track then
			for a = 1, #k.rows, 3 do
				log(TAG .. k.tag .. " (ahead/right/up of you): " .. table.concat(k.rows, "; ", a, math.min(#k.rows, a + 2)))
			end
		end
	end

	local function play(ped, d, c, who, blend_in, blend_out)
		if ped == nil then
			return false
		end
		local p = buffer.create(0x90)
		buffer.writeu32(p, 0x08, d)
		buffer.writeu32(p, 0x0C, c)
		buffer.writef32(p, 0x14, 1.0)
		buffer.writef32(p, 0x18, 1.0)
		buffer.writef32(p, 0x20, blend_in or 0.2)
		buffer.writef32(p, 0x24, blend_out or 0.3)      -- (the fade-out starts this long BEFORE the clip's end: set 189z21)
		buffer.writei32(p, 0x28, -1)
		buffer.writeu32(p, 0x38, 0)          -- once, not looped
		local ok = pcall(N, "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", ped, p)
		log(TAG .. string.format("%s clip %08x %08x: %s", who, d, c, ok and "played" or "the game would not play it"))
		return ok
	end

	-- The customer: the person standing at the drop-off who is not you.
	local function find_him(you, x, y, z, px, py)
		local dx, dy = x - px, y - py
		local d = math.sqrt(dx * dx + dy * dy)
		local cx, cy = x, y
		if d > 0.1 then          -- looked for a little past the spot, away from you
			cx, cy = x + dx / d * 0.5, y + dy / d * 0.5
		end
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", cx, cy, z + 1.0, 3.0,
			true, true, out, false, true, true, true)
		local h = buffer.tostring(out)
		if ok and found == true and vise.native.handle_valid(h) and h ~= you then
			return h
		end
		return nil
	end

	local function face(ped, from_x, from_y, to_x, to_y)
		if ped == nil then
			return
		end
		pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, math.atan2(-(to_x - from_x), to_y - from_y))
	end

	-- Set 189z12: where he stands in your axes (metres ahead, metres to your right), or nil.
	local function in_your_axes(you, him)
		local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", him, true)
		local okp, px, py = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", you, true)
		local okf, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", you)
		if okc and okp and okf and type(hx) == "number" and type(px) == "number" and type(fx) == "number" then
			local dx, dy = hx - px, hy - py
			return dx * fx + dy * fy, dx * fy - dy * fx, fx, fy
		end
		return nil
	end
	-- In front of you he faces the way you came from (the clips are made for two people facing
	-- each other squarely); beside you he faces you.
	local function face_you(you, him)
		local ahead, right, fx, fy = in_your_axes(you, him)
		if ahead and ahead > 0 and math.abs(right) <= ahead then
			pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", him, math.atan2(fx, -fy))
			return ahead, right
		end
		local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", him, true)
		local okp, px, py = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", you, true)
		if okc and okp and type(hx) == "number" and type(px) == "number" then
			face(him, hx, hy, px, py)
		end
		return ahead, right
	end

	local function let_go()
		if after then
			local f = after
			after = nil
			pcall(f)
		end
	end

	-- Set 189z19 ("the camera glitches abit"): what the camera does through a hand-over, in the log.
	-- Each tick the camera's place against you; a move of more than `jolt` m in one tick is a jolt.
	local camw = nil
	local car = nil          -- set 189z21: a car deal's short wait before he gets out: { t0 }
	local function cam_mark(what)
		if camw then
			table.insert(camw.marks, string.format("%s %.2f", what, now() - camw.t0))
		end
	end
	local function cam_watch(you)
		local w = camw
		if w == nil or you == nil then
			return
		end
		local t = now() - w.t0
		local okc, cx, cy, cz = pcall(N, "CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
		local okp, px, py, pz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", you, true)
		local okf, fov = pcall(N, "CAMERA::GET_FINAL_RENDERED_CAM_FOV", "->f32")
		if okc and okp and type(cx) == "number" and type(px) == "number" then
			local v = { cx - px, cy - py, cz - pz }
			local d = math.sqrt(v[1] ^ 2 + v[2] ^ 2 + v[3] ^ 2)
			fov = (okf and type(fov) == "number") and fov or 0
			if w.last then
				local step = math.sqrt((v[1] - w.last[1]) ^ 2 + (v[2] - w.last[2]) ^ 2 + (v[3] - w.last[3]) ^ 2)
				local moved = math.sqrt((px - w.at[1]) ^ 2 + (py - w.at[2]) ^ 2)
				if step > w.max then
					w.max, w.max_t = step, t
				end
				if (step > 0.04 or math.abs(fov - w.fov) > 1.5) and #w.rows < 16 then
					table.insert(w.rows, string.format("%.2fs %.2f m (now %.2f m from you, fov %.0f, you moved %.2f)", t, step, d, fov, moved))
				end
			else
				w.at, w.d0, w.fov0 = { px, py }, d, fov
			end
			w.last, w.fov, w.d1 = v, fov, d
		end
		if w.stop and now() >= w.stop then
			log(TAG .. string.format("camera: %d jolts in %.1f s, the biggest %.2f m at %.2f s; from you %.2f m at the start, %.2f m at the end; fov %.0f then %.0f; clips: %s",
				#w.rows, t, w.max, w.max_t or -1, w.d0 or -1, w.d1 or -1, w.fov0 or -1, w.fov or -1, table.concat(w.marks, ", ")))
			for k = 1, #w.rows, 4 do
				log(TAG .. "camera jolts: " .. table.concat(w.rows, "; ", k, math.min(#w.rows, k + 3)))
			end
			camw = nil
		end
	end

	local P = {}
	function P.fit(J, model)       -- (for the offline check against hand_fit.py)
		local s = CONFIG.shape[model]
		return s and fit(J, s) or nil
	end

	-- Set 186 ("its still floating away from his hand"): where the hand's bones are, logged.
	local BONES = { { "SKEL_R_Hand", 0xb35aba83 }, { "PH_R_Hand", 0x81d2d8be }, { "IK_R_Hand", 0x04666f78 },
		{ "XH_R_Hand00", 0x06832474 }, { "SKEL_R_Finger21", 0xf60d682c }, { "SKEL_R_Finger11", 0x664f4c02 },
		{ "RB_R_Wrist01", 0x0c818530 } }
	function P.probe(ped, who)
		if ped == nil then
			return
		end
		local base, out = nil, {}
		for _, b in BONES do
			local ok, i = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, b[2])
			if ok and type(i) == "number" and i >= 0 then
				local ok2, x, y, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
				if ok2 and type(x) == "number" then
					base = base or { x, y, z }
					local d = math.sqrt((x - base[1]) ^ 2 + (y - base[2]) ^ 2 + (z - base[3]) ^ 2)
					table.insert(out, string.format("%s #%d %.2f,%.2f,%.2f (%.2f m from the first)", b[1], i, x, y, z, d))
				else
					table.insert(out, b[1] .. " #" .. i .. " no position")
				end
			else
				table.insert(out, b[1] .. " none")
			end
		end
		log(TAG .. "bones of " .. who .. ": " .. table.concat(out, "; "))
	end

	-- Set 233: the model handed over for the game's <model>: the mod's own (CONFIG.addon) when the
	-- game has it, else <model> itself.
	local ADD = CONFIG.addon
	local AD = { s = {}, own = {}, n = 0, t = 0 }      -- s: per model of the mod { t = the next ask, n = asks, asked, seen, off, said, made };
	                                                   -- own: its key = { name, the game's prop }; n: models asked for and not let go; t: the next look at those
	local gate = nil         -- is this a VISE with add-on models (asked once)
	local function gated()
		if gate == nil then
			-- vise.vehicle_addons: the scripts' side of the add-ons under mods\stream, new with the
			-- runtime that came with VISE 0.9.1 (0.6.2's and 0.7.0's have no such table)
			local ok, yes = pcall(function()
				local va = vise.vehicle_addons
				return type(va) == "table" and type(va.has) == "function"
			end)
			gate = ok and yes == true
			if not gate then
				log(TAG .. "add-on models: left alone (this VISE has no vise.vehicle_addons: older than 0.9.1); the game's own props")
			end
		end
		return gate
	end
	local function unask(s, key)
		if s.asked then
			s.asked = false
			AD.n -= 1
			pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", "0x" .. key)
		end
	end
	local function addon(model)
		local a = ADD and ADD.on and ADD.swap[model or ""] or nil
		if a == nil or not gated() then
			return model
		end
		local name, key = a[1], a[2]
		local s = AD.s[key]
		if s == nil then
			s = { t = -1, n = 0 }
			AD.s[key] = s
		end
		if s.off then
			return model
		end
		local why = nil
		local okv, valid = pcall(N, "STREAMING::IS_MODEL_VALID", "u64->b", "0x" .. key)
		if not (okv and valid == true) then
			why = okv and "the game does not know it (no files in mods\\stream\\addon, or they were not taken)" or "the game's model check failed"
			unask(s, key)
		elseif ADD.loaded and not s.seen then
			local okl, there = pcall(N, "STREAMING::HAS_MODEL_LOADED", "u64->b", "0x" .. key)
			if okl and there == true then
				s.seen = true
				unask(s, key)
			else
				local t = now()
				if t >= s.t then
					s.t = t + ADD.every
					s.n += 1
					if s.n > ADD.tries then
						s.off = true
						unask(s, key)
						log(TAG .. "add-on model " .. name .. " never came into memory: the game's own prop from now on")
						return model
					end
					if not s.asked then
						s.asked = true
						AD.n += 1
					end
					pcall(N, "STREAMING::REQUEST_MODEL", "u64->", "0x" .. key)
				end
				why = "it is not in memory yet (asked for)"
			end
		end
		if why then
			if s.said ~= false then      -- (one line when it falls back)
				s.said = false
				log(TAG .. "add-on model " .. name .. " not used: " .. why .. "; the game's own prop " .. model)
			end
			return model
		end
		if s.said ~= true then           -- (one line the first time it is used)
			s.said = true
			log(TAG .. "add-on model " .. name .. " (" .. key .. ") is used in place of the game's " .. model)
		end
		return key
	end
	if ADD then
		for stock, a in ADD.swap do
			AD.own[a[2]] = { a[1], stock }
		end
	end
	-- "PROP S" went out with <model>, made at x y z: one of the mod's is looked for from `look` seconds on.
	local function sent(model, x, y, z)
		look = nil
		if AD.own[model] then       -- (nothing is called for a prop of the game's)
			local t = now()
			look = { key = model, x = x, y = y, z = z, t0 = t, next = t + ADD.look }
		end
	end
	-- A look for that object: where it was made (out of sight, 30 m under the hand-over), then round the
	-- hand-over itself. `ended`: the package is being taken away (drop(): the hand-over is over).
	-- The plugin may take 10 s for the model's number, 10 s for "loaded" and 20 s for the object.
	look_step = function(ended)
		local l, t = look, now()
		local s = AD.s[l.key]
		if s == nil then
			look = nil
			return
		elseif t - l.t0 < ADD.look then      -- (over before the first look: nothing is known)
			return
		end
		local found, asked = false, false
		for k, q in { { l.x, l.y, l.z, 3.0 }, { l.x, l.y, l.z + 30.0, 30.0 } } do
			local ok, o = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", q[1], q[2], q[3], q[4], "0x" .. l.key, false, false, false)
			asked = asked or ok
			if ok and type(o) == "string" and #o == 16 and o ~= string.rep("\0", 16) then
				found = true
				break
			end
		end
		local name, why = AD.own[l.key][1], nil
		if found then
			look = nil
			s.miss = 0
			if not s.made then
				s.made = true
				log(TAG .. string.format("add-on model %s: its object is there (%.0f s after it was asked of the plugin)", name, t - l.t0))
			end
		elseif not asked then
			look = nil           -- (the game cannot be asked: nothing is known)
		elseif t - l.t0 >= ADD.look_for then
			why = string.format("no object of it in %d s", ADD.look_for)
		elseif ended then
			s.miss = (s.miss or 0) + 1
			if s.miss >= ADD.misses then
				why = string.format("no object of it in %d hand-overs running", s.miss)
			else
				log(TAG .. string.format("add-on model %s: no object of it seen in this hand-over (%.0f s)", name, t - l.t0))
			end
		else
			l.next = t + ADD.again
		end
		if why then              -- (the game could be asked, and has none: the plugin could not make it)
			look = nil
			s.off = true
			log(TAG .. string.format("add-on model %s: %s (the plugin's \"prop %d:\" lines say why): the game's own prop from now on", name, why, CONFIG.slot))
		end
	end
	-- Every tick while a model is asked for or looked for (P.step).
	local function addon_step()
		local t = now()
		if look and t >= look.next then
			look_step(false)
		end
		if AD.n > 0 and t >= AD.t then      -- asked for, not seen yet: looked at once a second, with or without an order
			AD.t = t + 1
			for key, o in AD.own do
				local s = AD.s[key]
				if s and s.asked then
					addon(o[2])
				end
			end
		end
	end

	-- What is handed over for <grams> of <drug>, and whether it is the duffel.
	local function what(drug, grams)
		grams = tonumber(grams) or 1
		if grams >= CONFIG.duffel_over then      -- set 196e: a pound and more is a duffel, whatever it is (the bale is gone)
			return CONFIG.duffel_model, true
		end
		local L = CONFIG.ladder[drug or ""]
		if L then      -- set 196e: this drug's own prop for this weight
			local model = L[1][2]
			for i = 2, #L do
				if grams >= L[i][1] then
					model = L[i][2]
				end
			end
			return model, false
		end
		if grams >= CONFIG.bag_over then
			return CONFIG.ounce[drug] or (CONFIG.pill_drugs[drug] and CONFIG.ounce_pills) or CONFIG.ounce_other, false
		end
		return (CONFIG.pill_drugs[drug] and CONFIG.pills) or CONFIG.baggie, false
	end
	function P.what(drug, grams)
		local model, big = what(drug, grams)
		return big and model or addon(model), big
	end

	-- While you walk up to a customer: his and your clips are loaded, so the press acts at once.
	function P.warm(grams, drug)
		ticks += 1
		local t = now()
		if not CONFIG.on or t - warm_at < 5 then
			return
		end
		warm_at = t
		if ADD and ADD.on and drug ~= nil then      -- set 233: only the model this order would be handed over as
			local model, big = what(drug, grams or 0)
			if not big then
				addon(model)
			end
		end
		if SHAKE then      -- FORK CHANGE
			SHAKE.warm()
		end
		ask(CONFIG.small.give)
		ask(CONFIG.small.take)
		if (grams or 0) >= CONFIG.duffel_over then
			ask(CONFIG.duffel.give)
			ask(CONFIG.duffel.take)
		end
	end

	-- A sale on foot: <ped> is you at <px py pz>; <x y z> the drop-off.
	-- FORK CHANGE: <real>: his handle when he is a passer-by (not made by the plugin: only the handshake
	-- can be done with him); <old>: the handshake was tried already.
	function P.start(ped, drug, grams, dollars, px, py, pz, x, y, z, real, old)
		if not CONFIG.on then
			return false
		end
		P.stop()
		local model, big = P.what(drug, grams)
		local set = (big and CONFIG.duffel_clips) and CONFIG.duffel or CONFIG.small
		local cash = dollars >= CONFIG.envelope_over and CONFIG.envelope or CONFIG.cash
		-- set 189z12: where you are NOW (the caller's place for you is up to half a second old,
		-- which read as "2.9 m away" with you 0.5 m from him)
		local okn, nx, ny, nz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		if okn and type(nx) == "number" and type(ny) == "number" and type(nz) == "number" then
			px, py, pz = nx, ny, nz
		end
		local him = real or find_him(ped, x or px, y or py, z or pz, px, py)
		if SHAKE and him and not old and (not big or real) and SHAKE.start(ped, him) then      -- FORK CHANGE
			run = { t0 = now(), t00 = now(), you = ped, him = him, shake = true,
				again = real == nil and function() return P.start(ped, drug, grams, dollars, px, py, pz, x, y, z, nil, true) end or nil }
			log(TAG .. string.format("handing over %d g of %s, $%d back, in a handshake", grams, drug, dollars))
			return true
		elseif real then
			return false
		end
		-- set 189z2 ("the item floats for a second"): made out of sight now, and put in your hand
		-- only as your clip starts (it hung in your idle hand while he walked up)
		log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.slot, model, px, py, pz - 30.0))
		sent(model, px, py, pz - 30.0)
		ask(CONFIG.full.give)
		ask(CONFIG.full.take)
		local far = false
		if him then
			local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", him, true)
			if okc and type(hx) == "number" and type(hy) == "number" then
				if (hx - px) ^ 2 + (hy - py) ^ 2 > CONFIG.near * CONFIG.near then
					-- he walks up to the spot in front of you where the hands meet
					far = walk_to(him, ped)
					log(TAG .. string.format("the customer is %.1f m away: %s", math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2),
						far and "he steps up to you" or "the game would not walk him"))
				elseif CONFIG.turn then
					face_you(ped, him)
				end
			end
		end
		run = { t0 = now(), t00 = now(), set = set, step = 0, far = far, you = ped, him = him, cash = cash, model = model, at = { px, py, pz } }
		log(TAG .. string.format("handing over %d g of %s (%s), $%d back; the customer %s", grams, drug,
			big and "a duffel" or model, dollars, him and "found" or "not found (no clip for him)"))
		return true
	end

	-- Set 189z21 ("add handovers to samples but small packets"): a sample to a passer-by. The same
	-- step in and hand-over as a sale's second half, with one small baggie and no money. The
	-- plugin can only put a thing on you or on the drop-off customer, so the packet is put in the
	-- passer-by's hand from here (the game's own attach call; tried on your hand first: it landed
	-- 0.138 m from the bone for a 0.137 m offset).
	local function put_on(you, ped, model, at)
		local g = CONFIG.grip[model or ""] or CONFIG
		local bone = tonumber(CONFIG.hand, 16)
		local oki, mine = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", you, bone)
		local okb, hx, hy, hz = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", you, mine)
		local okj, his = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, bone)
		if not (oki and okb and okj) or type(hx) ~= "number" or type(his) ~= "number" or his < 0 then
			return false, "no hand bone"
		end
		if at then          -- (set 189z23: a thing that was made out of sight and has not been in a hand yet)
			hx, hy, hz = at[1], at[2], at[3]
		end
		local oko, o = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", hx, hy, hz, at and 3.0 or 1.5, "0x" .. model, false, false, false)
		if not oko or type(o) ~= "string" or not vise.native.handle_valid(o) then
			return false, at and "the thing was not found where it was made" or "the packet was not found in your hand"
		end
		local okp, ox, oy, oz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", o, true)
		if not okp or type(ox) ~= "number" or (ox - hx) ^ 2 + (oy - hy) ^ 2 + (oz - hz) ^ 2 > (at and 9.0 or 1.0) then
			return false, "the thing found is not the one meant"
		end
		if at then
			pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", o, false)
			pcall(N, "ENTITY::SET_ENTITY_COLLISION", "h,b,b->", o, false, false)
		end
		-- set 199: fitted to their fingers as they are now (once: this one is not the plugin's to put again)
		local sh = FIT.on and CONFIG.shape[model or ""] or nil
		local J = sh and joints(ped) or nil
		local f = J and fit(J, sh) or nil
		local ok, e
		if f then
			ok, e = pcall(N, "ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,i32,i32,i32,i32,i32->", o, ped, his,
				f[1], f[2], f[3], f[4], f[5], f[6], 0, 0, 0, 0, 2)
		else
			ok, e = pcall(N, "ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,i32,i32,i32,i32,i32->", o, ped, his,
				g.off[1], g.off[2], g.off[3], math.rad(g.rot[1]), math.rad(g.rot[2]), math.rad(g.rot[3]), 0, 0, 0, 0, 2)
		end
		if ok then
			for sl, ft in fits do      -- it is no longer in your hand: not put there again
				if ft.model == model and not ft.who then
					fits[sl] = nil
				end
			end
		end
		return ok, ok and ("bone index " .. his .. (f and ", fitted to their fingers" or "")) or tostring(e)
	end

	function P.sample(ped, him, drug, old)      -- FORK CHANGE: old, as for P.start
		if not CONFIG.on or ped == nil or him == nil then
			return false
		end
		P.stop()
		if SHAKE and not old and SHAKE.start(ped, him) then      -- FORK CHANGE
			run = { t0 = now(), t00 = now(), you = ped, him = him, shake = true, sample = true,
				again = function() return P.sample(ped, him, drug, true) end }
			return true
		end
		local model = P.what(drug, 1)      -- set 196e ("even one deuce of lean should be a cup"): a sample is the smallest of that drug
		local okn, px, py, pz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", him, true)
		if not (okn and okc) or type(px) ~= "number" or type(hx) ~= "number" then
			return false
		end
		log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.cash_slot, model, px, py, pz - 30.0))
		ask(CONFIG.full.give)
		ask(CONFIG.full.take)
		local d = math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2)
		local far = false
		if d > CONFIG.near then
			far = walk_to(him, ped)
		end
		if not far then
			pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", him, 15000)
			face_you(ped, him)
		end
		run = { t0 = now(), t00 = now(), step = 0, far = far, you = ped, him = him, model = model, at = { px, py, pz },
			sample = true, slot = CONFIG.cash_slot }
		log(TAG .. string.format("sample: %s (%s); they are %.1f m away: %s", tostring(drug), model, d,
			far and "they step up to you" or "they stand where they are"))
		return true
	end

	-- Set 189z23 ("give the plugs handover animations aswell"): buying from a plug. A sale with the
	-- roles swapped: you step in and give the cash, he takes it; then he gives what you bought and
	-- you take it. `x y z` is where he stands (drug_plug.luau knows; his handle is the plugin's).
	-- He does not walk off afterwards: he is told to stand still again. More than buy_reach m from
	-- him there is no hand-over here (false: the caller falls back on the plugin's old gesture).
	function P.buy(ped, x, y, z, drug, grams, dollars)
		if not CONFIG.on or ped == nil or run ~= nil or car ~= nil then
			return false
		end
		local okn, px, py, pz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		if not okn or type(px) ~= "number" then
			return false
		end
		local him = find_him(ped, x, y, z, px, py)
		local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", him, true)
		if him == nil or not okc or type(hx) ~= "number" then
			log(TAG .. "buying: the plug was not found where he stands")
			return false
		end
		local d = math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2)
		if d > CONFIG.buy_reach then
			log(TAG .. string.format("buying: the plug is %.1f m away: no hand-over", d))
			return false
		end
		P.stop()
		local model = P.what(drug, grams)
		local cash = dollars >= CONFIG.envelope_over and CONFIG.envelope or CONFIG.cash
		local made = { px, py, pz - 30.0 }
		local front = dollars <= 0      -- set 218: fronted: no cash changes hands, he only gives
		if not front then
			log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.cash_slot, cash, px, py, pz - 30.0))
		end
		log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.slot, model, made[1] + 1.0, made[2], made[3]))
		sent(model, made[1] + 1.0, made[2], made[3])
		made[1] += 1.0
		ask(CONFIG.full.give)
		ask(CONFIG.full.take)
		local far = false
		if d > CONFIG.near then
			far = walk_to(him, ped)
		end
		if not far then
			pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", him, -1)
			face_you(ped, him)
		end
		run = { t0 = now(), t00 = now(), step = 0, far = far, you = ped, him = him, model = front and model or cash, at = { px, py, pz },
			sample = true, buy = true, slot = front and CONFIG.slot or CONFIG.cash_slot, pack = model, made = made, front = front }
		log(TAG .. string.format("buying: $%d (%s) for %d g of %s (%s); the plug is %.1f m away: %s", dollars, cash, grams, tostring(drug),
			model, d, far and "he steps up to you" or "he stands where he is"))
		return true
	end

	-- drug_dropoff asks before the customer walks off: true = wait, <f> is called when he may.
	-- Set 189z21 ("also after a deal in a car they should leave with the product in hand"): a sale
	-- through the car window has no hand-over clips; what he bought is put in his hand as he sits
	-- there, he gets out and walks off with it, and it goes after `drop` seconds like any other.
	function P.car(drug, grams, px, py, pz, who)      -- FORK CHANGE: who: him, when it is known
		if not CONFIG.on then
			return false
		end
		P.stop()
		local model = P.what(drug, grams)
		log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.slot, model, px, py, pz - 30.0))
		sent(model, px, py, pz - 30.0)
		-- set 199 ("when a npc leaves the car after a sale they should have it in their hands"): it lay
		-- flat in his palm, where nothing of a small bag shows; now it is fitted to his fingers like
		-- any other (the old grip, pinched at the fingertips, if he cannot be found)
		local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		local him = who or seated(okm and me or nil, px, py, pz)
		hold(CONFIG.slot, true, model, false, him)
		log(TAG .. (him and "car deal: the customer was found in the seat" or "car deal: the customer was not found in the seat: the old grip"))
		held = { t0 = now() }
		car = { t0 = now() }       -- he stays in the seat a second: the plugin puts it in his hand only while he is the customer
		log(TAG .. string.format("car deal: %s g of %s (%s) is in the customer's hand", tostring(grams), tostring(drug), model))
		return true
	end

	function P.busy(f)
		if run == nil and car == nil then
			return false
		end
		after = f
		return true
	end

	-- Set 187 ("it still isnt in either characters hand"): a roll of cash is put on your hand bone
	-- for a second, with no offset or turn, so the object takes the bone's own axes; the bone's axes
	-- (from GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS on the object) and where your thumb and fingers
	-- are, in those axes, are logged. Once a load.
	local FINGERS = { { "SKEL_R_Hand", 0xb35aba83 }, { "Thumb0", 0xd70d3104 }, { "Thumb2", 0xe1974618 },
		{ "Index0", 0x74a5e8af }, { "Index1", 0x664f4c02 }, { "Index3", 0x3f3e7de1 }, { "Middle0", 0x20103c31 },
		{ "Middle1", 0xf60d682c }, { "Ring0", 0xb5a06cff }, { "Pinky0", 0xd2b32788 } }
	local meas = nil
	local function bone_at(ped, hash)
		local ok, i = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, hash)
		if not ok or type(i) ~= "number" or i < 0 then
			return nil
		end
		local ok2, x, y, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
		if ok2 and type(x) == "number" then
			return { x, y, z }
		end
		return nil
	end
	local meas_left = nil
	local BODY = { { "Pelvis", 0x8133de19 }, { "Spine3", 0x2b3fa955 }, { "Head", 0x34c53e77 }, { "L_Clavicle", 0xfb61fbb5 },
		{ "R_Clavicle", 0xb13045dc }, { "L_Thigh", 0x3314f242 }, { "R_Thigh", 0x364e7f26 }, { "R_Hand", 0xb35aba83 } }
	-- <what> = { model, bone (hex), bones to log } or nil for the hand set (CONFIG.measure)
	function P.measure(ped, what)
		if meas or run or ped == nil then
			return
		end
		if what == nil then
			if not CONFIG.measure_bag and not CONFIG.measure then
				return
			end
			if CONFIG.measure_bag then     -- set 189: the duffel on its two holder bones
				meas_left = {}
				what = { CONFIG.bag_test_model or CONFIG.duffel_model, "f3089a5f", BODY, CONFIG.bag_test }
			else
				meas_left = { { CONFIG.cash, CONFIG.hand, FINGERS } }
				what = { CONFIG.baggie, CONFIG.hand, FINGERS }
			end
		end
		local model = what[1]
		local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		if not okc or type(x) ~= "number" then
			return
		end
		log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.cash_slot, model, x, y, z + 1.0))
		if what[2] == CONFIG.hand then
			hold(CONFIG.cash_slot, false, model)
		else
			local g = what[4] or { off = { 0, 0, 0 }, rot = { 0, 0, 0 } }
			log(ASK .. string.format("PROP A %d %s %.3f %.3f %.3f %.4f %.4f %.4f", CONFIG.cash_slot, what[2],
				g.off[1], g.off[2], g.off[3], math.rad(g.rot[1]), math.rad(g.rot[2]), math.rad(g.rot[3])))
		end
		meas = { t0 = now(), ped = ped, model = model, bone = tonumber(what[2], 16), list = what[3] }
	end
	local function measure_step()
		local m = meas
		if now() - m.t0 < 1.0 then
			return
		end
		meas = nil
		local hp = bone_at(m.ped, m.bone)
		local said = "no hand bone"
		if hp then
			local ok, o = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", hp[1], hp[2], hp[3], 0.6,
				"0x" .. m.model, false, false, false)
			if ok and type(o) == "string" and #o == 16 and o ~= string.rep("\0", 16) then
				local okp, ox, oy, oz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", o, true)
				local ax = {}
				for k, v in { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } } do
					local oka, x, y, z = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", o, v[1], v[2], v[3])
					ax[k] = oka and type(x) == "number" and { x - ox, y - oy, z - oz } or nil
				end
				if okp and type(ox) == "number" and ax[1] and ax[2] and ax[3] then
					local parts = { string.format("object at %.3f from the hand bone; axes X %.2f,%.2f,%.2f Y %.2f,%.2f,%.2f Z %.2f,%.2f,%.2f",
						math.sqrt((ox - hp[1]) ^ 2 + (oy - hp[2]) ^ 2 + (oz - hp[3]) ^ 2),
						ax[1][1], ax[1][2], ax[1][3], ax[2][1], ax[2][2], ax[2][3], ax[3][1], ax[3][2], ax[3][3]) }
					local okf, fx, fy, fz = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", m.ped)
					if okf and type(fx) == "number" then
						local F = { fx, fy, fz }
						local function dd(a) return F[1] * a[1] + F[2] * a[2] + F[3] * a[3] end
						log(TAG .. string.format("hand measure, your forward in its axes %.2f %.2f %.2f", dd(ax[1]), dd(ax[2]), dd(ax[3])))
					end
					-- set 189m: where your own origin and axes are, in its axes
					local okm, mx, my, mz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", m.ped, true)
					if okm and type(mx) == "number" then
						local d0 = { mx - ox, my - oy, mz - oz }
						local function dt(a, v) return v[1] * a[1] + v[2] * a[2] + v[3] * a[3] end
						log(TAG .. string.format("hand measure, your origin %.3f %.3f %.3f", dt(ax[1], d0), dt(ax[2], d0), dt(ax[3], d0)))
						for k, v in { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } } do
							local okw, wx, wy, wz = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", m.ped, v[1], v[2], v[3])
							if okw and type(wx) == "number" then
								local e = { wx - mx, wy - my, wz - mz }
								log(TAG .. string.format("hand measure, your axis %d %.3f %.3f %.3f", k, dt(ax[1], e), dt(ax[2], e), dt(ax[3], e)))
							end
						end
					end
					for _, f in m.list do
						local b = bone_at(m.ped, f[2])
						if b then
							local d = { b[1] - ox, b[2] - oy, b[3] - oz }
							local function dot(a) return d[1] * a[1] + d[2] * a[2] + d[3] * a[3] end
							table.insert(parts, string.format("%s %.3f %.3f %.3f", f[1], dot(ax[1]), dot(ax[2]), dot(ax[3])))
						else
							table.insert(parts, f[1] .. " none")
						end
					end
					for i = 2, #parts do         -- a line each (the log cuts lines at 256)
						log(TAG .. "hand measure, " .. parts[i])
					end
					said = parts[1]
				else
					said = "object found, no position or axes"
				end
			else
				said = "the object was not found near the hand"
			end
		end
		log(TAG .. string.format("hand measure (%s on %08x): ", m.model, m.bone) .. said)
		drop(CONFIG.cash_slot)
		if meas_left and #meas_left > 0 then
			local nxt = table.remove(meas_left, 1)
			P.measure(m.ped, nxt)
		end
	end

	local ct = nil
	function P.carry_test(ped)
		if ct or run or ped == nil or not CONFIG.carry_test then
			return
		end
		local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		if not okc or type(x) ~= "number" then
			return
		end
		log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.cash_slot, CONFIG.carry_model, x, y, z + 0.5))
		pcall(N, "TASK::_REQUEST_CARRIABLE_CONFIG", "u32,h->", CONFIG.carry_config, ped)
		ct = { t0 = now(), ped = ped, step = 0, at = { x, y, z } }
		log(TAG .. "carry test: the game's duffel asked for")
	end
	local function carry_step()
		local c, t = ct, now()
		if c.step == 0 then
			local okl, ready = pcall(N, "TASK::_HAS_REQUESTED_CARRIABLE_CONFIG_LOADED", "u32,h->b", CONFIG.carry_config, c.ped)
			local ok, o = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", c.at[1], c.at[2], c.at[3] + 0.5, 3.0,
				"0x" .. CONFIG.carry_model, false, false, false)
			local found = ok and type(o) == "string" and #o == 16 and o ~= string.rep("\0", 16)
			if found and okl and ready == true then
				c.bag = o
				pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", o, false)
				pcall(N, "ENTITY::_SET_SHOULD_PHYSICS_PROTECT_ENTITY", "h,b->", o, true)
				local okt, err = pcall(N, "TASK::TASK_CARRIABLE", "h,u32,h,u32,i32->", o, CONFIG.carry_config, c.ped, CONFIG.carry_slot, 0)
				log(TAG .. "carry test: TASK_CARRIABLE " .. (okt and "called" or ("failed: " .. tostring(err))))
				c.step, c.t1 = 1, t
			elseif t - c.t0 > 8 then
				log(TAG .. string.format("carry test: gave up (bag %s, config loaded %s)", found and "found" or "not found", tostring(okl and ready)))
				ct = nil
			end
		elseif c.step == 1 and t - c.t1 > 3 then
			local buf = buffer.create(40)
			local okq, on = pcall(N, "ENTITY::_QUERY_ENTITY_ATTACHED_AT_SLOT", "h,u32,buf->b", c.ped, CONFIG.carry_slot, buf)
			local okk, kind = pcall(N, "ENTITY::_GET_CARRIABLE_ENTITY_CARRY_TYPE", "h->i32", c.bag)
			local okd, dist = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", c.bag, true)
			log(TAG .. string.format("carry test: in the slot %s, carry type %s, bag %s", tostring(okq and on),
				tostring(okk and kind), okd and type(dist) == "number" and "has a position" or "no position"))
			ct = nil
		end
	end

	-- A hand-over under way (the customer must not be sent off or swapped)?
	function P.running()
		return run ~= nil
	end

	-- Anything to do this tick? (drug_dropoff then looks your ped up and calls step.)
	function P.active()
		return run ~= nil or held ~= nil or meas ~= nil or ct ~= nil or car ~= nil or look ~= nil or AD.n > 0
	end

	-- Every tick while active, with your ped (or nil).
	function P.step(ped)
		ticks += 1
		if look ~= nil or AD.n > 0 then      -- set 233
			addon_step()
			if not (run or held or meas or ct or car) then
				return
			end
		end
		refit()
		if meas then
			measure_step()
			return
		end
		if ct then
			carry_step()
			return
		end
		cam_watch(ped or (run and run.you))
		if car and now() - car.t0 >= 1.0 then
			car = nil
			let_go()         -- (drug_dropoff's customer_leave: he gets out and walks off with it)
		end
		if run and run.shake then      -- FORK CHANGE
			local r, how = run, SHAKE.step(ped)
			if how ~= nil then
				run = nil
				local f = after
				after = nil
				if how == "failed" and r.again and r.again() then
					after = f         -- (he goes when that one is over)
					return
				end
				if r.sample then
					pcall(N, "TASK::CLEAR_PED_TASKS", "h->", r.him)
				end
				after = f
				let_go()
			end
			return
		end
		if run then
			local r, t = run, now()
			local set, small = run.set, CONFIG.small
			if ped then
				r.you = ped
			end
			track(r, t)
			if r.step == 0 and r.far then
				-- he is still walking up: on when he is near or the time is up
				local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.him, true)
				local okp, px, py = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.you, true)
				local d = (okc and okp and type(hx) == "number" and type(px) == "number") and math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2) or nil
				-- there: close, or within `near` and no longer coming closer (he has stopped)
				if d and (r.best == nil or d < r.best - 0.05) then
					r.best, r.moved = d, t
				end
				local there = d ~= nil and (d <= CONFIG.close or (d <= CONFIG.near and t - (r.moved or t) >= 0.35))
				if d and not there and t - (r.moved or r.t0) >= CONFIG.stall and (r.tries or 0) < 3 then
					r.moved, r.tries = t, (r.tries or 0) + 1
					local other = r.tries % 2 == 1
					local ok = walk_to(r.him, r.you, other)
					log(TAG .. string.format("he stalled at %.1f m: sent %s (%s)", d, other and "with the go-to-you command" or "to the point again",
						ok and "sent" or "refused"))
				end
				if there or t - r.t0 >= CONFIG.step_wait then
					r.far = false
					r.t0 = t - CONFIG.start_wait     -- the clips start at once
					-- he stops here, from this script and in this frame (the plugin's "CUST u 0" clears
					-- his tasks a frame or two later, which could cut the clip that starts now)
					pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", r.him, (r.sample and not r.buy) and 15000 or -1)
					if not there and CONFIG.place and okc and okp and type(hx) == "number" and type(px) == "number" then
						local dx, dy = hx - px, hy - py
						local d = math.sqrt(dx * dx + dy * dy)
						if d > 0.05 and d < 6 then
							local _, _, _, hz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.him, true)
							local okz, _, _, pz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.you, true)
							local nx, ny = px + dx / d * CONFIG.step_up, py + dy / d * CONFIG.step_up
							local nz = (okz and type(pz) == "number") and pz or hz
							-- (GET_ENTITY_COORDS gives the middle of the body, and so does this)
							local okm = pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b->", r.him, nx, ny, nz, false, false, false)
							if okm then
								hx, hy = nx, ny
								log(TAG .. string.format("he was %.1f m away: set down %.2f m in front of you", d, CONFIG.step_up))
								there = true
							end
						end
					end
					local ahead, right = face_you(r.you, r.him)
					local gap = (okc and okp and type(hx) == "number" and type(px) == "number") and math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2) or -1
					-- set 189z11: the clips always play; things only change hands if the hands meet
					r.noclip = false
					log(TAG .. string.format("%s (%.2f m after %.1f s; %.2f m ahead of you, %.2f m to your right; the hands meet at 1.23 and 0.29)",
						there and "he is next to you" or "he did not get there in time; the clips play where he is", gap, t - (r.t00 or t),
						ahead or -1, right or -1))
				end
			elseif r.step == 0 then
				-- set 189z15: the money first. Both enter clips at once, as soon as both sets are in
				local F = CONFIG.full
				local ready = loaded(F.give) and loaded(F.take)
				if ready or t - r.t0 >= CONFIG.start_wait then
					-- which way you hand it, by where he stands (you are not turned)
					r.side = F.front
					if r.him then
						local okc, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.him, true)
						local okp, px, py = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.you, true)
						local okf, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", r.you)
						if okc and okp and okf and type(hx) == "number" and type(px) == "number" and type(fx) == "number" then
							local dx, dy = hx - px, hy - py
							local a = math.deg(math.atan2(dx * fy - dy * fx, dx * fx + dy * fy))   -- 0 ahead, + to your right
							if a > 45 then
								r.side = F.right
							elseif a < -45 then
								r.side = F.left
							end
							log(TAG .. string.format("he is %.0f degrees %s of ahead, %.2f m away", math.abs(a), a >= 0 and "right" or "left",
								math.sqrt(dx * dx + dy * dy)))
							face_you(r.you, r.him)
						end
					end
					if r.noclip then
						drop(CONFIG.slot)
						log(TAG .. "done without the hand-over clips")
						held = nil
						run = nil
						let_go()
						return
					end
					camw = { t0 = t, marks = {}, rows = {}, max = 0 }
					if r.front then
						-- set 218: fronted: what you get is in his hand; he steps in giving, you taking
						local ok, why = put_on(r.you, r.him, r.pack, r.made)
						log(TAG .. "fronted: what he fronts is " .. (ok and "in his hand" or "not in his hand") .. " (" .. tostring(why) .. ")")
						r.len_you, r.len_him = r.side[3] or 0.767, F.front[4]
						r.T = math.max(r.len_you, r.len_him)
						r.go_you, r.go_him = false, false
						r.s, r.step = t, 31
					elseif r.sample then
						-- a sample: you step in giving, they step in taking, both ending together
						r.len_you, r.len_him = r.side[4] or 0.80, F.front[3]
						r.T = math.max(r.len_you, r.len_him)
						r.go_you, r.go_him = false, false
						r.s, r.step = t, 11
					elseif r.him then
						-- the cash, made out of sight, in his hand as he starts to give it
						log(ASK .. string.format("PROP S %d %s %.2f %.2f %.2f 0", CONFIG.cash_slot, r.cash, r.at[1], r.at[2], r.at[3] - 30.0))
						hold(CONFIG.cash_slot, true, r.cash)
						-- both step in so that both enter clips end at the same moment
						r.len_you, r.len_him = r.side[3] or 0.767, F.front[4]
						r.T = math.max(r.len_you, r.len_him)
						r.go_you, r.go_him = false, false
						r.s, r.step = t, 1
					else
						r.b, r.step = t - F.kept, 3          -- (nobody found: only your side, the package)
					end
				end
			elseif r.step == 1 then
				local F = CONFIG.full
				local e = t - r.s
				if not r.go_him and e >= r.T - r.len_him then
					r.go_him = true
					play(r.him, F.give, F.front[1], "his", 0.2, 0)
				end
				if not r.go_you and e >= r.T - r.len_you then
					r.go_you = true
					play(r.you, F.take, r.side[1], "your", 0.2, 0)
					cam_mark("take enter")
				end
				if e >= r.T - F.lead then
					play(r.him, F.give, F.front[2], "his", F.join)
					play(r.you, F.take, r.side[2], "your", F.join)
					cam_mark("take base")
					r.b, r.w, r.step = t, {}, 2
					r.trk = { t0 = t, rows = {}, tag = "cash" }
				end
			elseif r.step == 2 and meet_now(r.w, r.him, r.you, t - r.b, CONFIG.full.latest1) then
				local w = r.w
				hold(CONFIG.cash_slot, false, r.cash)      -- the cash is yours
				log(TAG .. string.format("cash: passed at %.2f s, its two bones %.2f m apart (closest %.2f m at %.2f s)",
					t - r.b, w.g or -1, w.min or -1, w.at or -1))
				r.step = 3
			elseif r.step == 3 and t - r.b >= CONFIG.full.kept then
				-- the cash is put away and the package is in your hand, which is in the hold pose
				local F = CONFIG.full
				track_out(r)
				hold(CONFIG.slot, false, r.model)
				if r.him then
					drop(CONFIG.cash_slot)
					-- no second step in: each goes from the one clip straight into the other
					play(r.you, F.give, r.side[2], "your", F.swap_you)
					cam_mark("give base")
					play(r.him, F.take, F.front[2], "his", F.swap_him)
					r.b, r.w, r.step = t, {}, 5
					r.trk = { t0 = t, rows = {}, tag = "package" }
				else
					play(r.you, F.give, r.side[1], "your", 0.2, 0)      -- (nobody found: you step in alone)
					cam_mark("give enter")
					r.s, r.step = t, 4
				end
			elseif r.step == 4 and t - r.s >= (r.side[4] or 0.80) - CONFIG.full.lead then
				local F = CONFIG.full
				play(r.you, F.give, r.side[2], "your", F.join)
				cam_mark("give base")
				r.b, r.w, r.step = t, {}, 5
				r.trk = { t0 = t, rows = {}, tag = "package" }
			elseif r.step == 11 then
				local F = CONFIG.full
				local e = t - r.s
				if not r.go_you and e >= r.T - r.len_you then
					r.go_you = true
					hold(r.slot, false, r.model)
					play(r.you, F.give, r.side[1], "your", 0.2, 0)
					cam_mark("give enter")
				end
				if not r.go_him and e >= r.T - r.len_him then
					r.go_him = true
					play(r.him, F.take, F.front[1], "their", 0.2, 0)
				end
				if e >= r.T - F.lead then
					play(r.you, F.give, r.side[2], "your", F.join)
					play(r.him, F.take, F.front[2], "their", F.join)
					cam_mark("give base")
					r.b, r.w, r.step = t, {}, 12
					r.trk = { t0 = t, rows = {}, tag = "sample" }
				end
			elseif r.step == 12 and meet_now(r.w, r.you, r.him, t - r.b, CONFIG.full.latest1) then
				local ok, why = put_on(r.you, r.him, r.model)
				if not ok then
					drop(r.slot)        -- (it could not go to their hand: it goes as the hands meet)
				end
				log(TAG .. string.format("sample: passed at %.2f s, the hands %.2f m apart: %s (%s)", t - r.b, r.w.g or -1,
					ok and "in their hand" or "taken away", tostring(why)))
				r.put, r.step = ok, r.buy and 21 or 13
			elseif r.step == 31 then      -- set 218: fronted: both enter clips, ending together, then as a purchase's second half
				local F = CONFIG.full
				local e = t - r.s
				if not r.go_him and e >= r.T - r.len_him then
					r.go_him = true
					play(r.him, F.give, F.front[1], "his", 0.2, 0)
				end
				if not r.go_you and e >= r.T - r.len_you then
					r.go_you = true
					play(r.you, F.take, r.side[1], "your", 0.2, 0)
					cam_mark("take enter")
				end
				if e >= r.T - F.lead then
					play(r.him, F.give, F.front[2], "his", F.join)
					play(r.you, F.take, r.side[2], "your", F.join)
					cam_mark("take base")
					r.b, r.w, r.step = t, {}, 22
					r.trk = { t0 = t, rows = {}, tag = "fronted" }
				end
			elseif r.step == 21 and t - r.b >= CONFIG.full.kept then
				-- buying: he has put the cash away; what you bought is in his hand, and each goes
				-- from the one clip straight into the other
				local F = CONFIG.full
				track_out(r)
				drop(r.slot)
				local ok, why = put_on(r.you, r.him, r.pack, r.made)
				log(TAG .. "buying: what you bought is " .. (ok and "in his hand" or "not in his hand") .. " (" .. tostring(why) .. ")")
				play(r.him, F.give, F.front[2], "his", F.swap_you)
				play(r.you, F.take, r.side[2], "your", F.swap_him)
				cam_mark("take base")
				r.b, r.w, r.step = t, {}, 22
				r.trk = { t0 = t, rows = {}, tag = "bought" }
			elseif r.step == 22 and meet_now(r.w, r.him, r.you, t - r.b, CONFIG.full.latest) then
				hold(CONFIG.slot, false, r.pack)       -- it is yours
				log(TAG .. string.format("buying: passed at %.2f s, the hands %.2f m apart", t - r.b, r.w.g or -1))
				r.step = 23
			elseif r.step == 23 and t - r.b >= CONFIG.full.done then
				track_out(r)
				pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", r.him, -1)       -- he stays where he is
				log(TAG .. string.format("buying: done in %.1f s", t - r.t0))
				cam_mark("done")
				if camw then
					camw.stop = t + 3.5
				end
				held = { t0 = now() - CONFIG.drop + CONFIG.buy_kept, slot = CONFIG.slot }     -- then it is in your bag
				run = nil
				let_go()
			elseif r.step == 13 and t - r.b >= CONFIG.full.done then
				track_out(r)
				pcall(N, "TASK::CLEAR_PED_TASKS", "h->", r.him)      -- they go their own way again
				log(TAG .. string.format("sample: done in %.1f s", t - r.t0))
				cam_mark("done")
				if camw then
					camw.stop = t + 3.5
				end
				held = r.put and { t0 = now() - CONFIG.drop + CONFIG.sample_kept, slot = r.slot } or nil
				run = nil
				let_go()
			elseif r.step == 5 and (r.him == nil and t - r.b >= CONFIG.full.latest
				or r.him ~= nil and meet_now(r.w, r.you, r.him, t - r.b, CONFIG.full.latest)) then
				local w = r.w
				hold(CONFIG.slot, true, r.model)     -- the package is his
				r.gave = true
				log(TAG .. string.format("package: passed at %.2f s, its two bones %.2f m apart (closest %.2f m at %.2f s)",
					t - r.b, w.g or -1, w.min or -1, w.at or -1))
				r.step = 6
			elseif r.step == 6 and t - r.b >= CONFIG.full.done then
				track_out(r)
				log(TAG .. string.format("done in %.1f s", t - r.t0))
				cam_mark("done")
				if camw then
					camw.stop = t + 3.5      -- (the last clip runs on about 3 s: its end is watched too)
				end
				held = { t0 = r.t0, his = r.model, at = t }
				run = nil
				let_go()
			end
		elseif held and held.his and now() - held.at >= CONFIG.regrip then      -- set 196d: his clips are over
			if CONFIG.carry[held.his] and not FIT.on then      -- (set 199: it stays where it shows; the fit follows his fingers)
				hold(CONFIG.slot, true, held.his, true)
			end
			held.his = nil
		elseif held and now() - held.t0 >= CONFIG.drop then
			drop((held.slot or CONFIG.slot))
			held = nil
		end
	end

	-- The sale fell through, an order was dropped, or the script goes: nothing is left in a hand.
	function P.stop()
		if run and run.far and run.him then
			pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", run.him, -1)     -- he was still walking up
		end
		if run and run.shake then      -- FORK CHANGE
			SHAKE.stop()
			run = nil
		end
		if run or held then
			drop(CONFIG.slot)
			drop(CONFIG.cash_slot)
		end
		run, held = nil, nil
		camw, car = nil, nil
		fits = {}
		let_go()
	end

	return P
end
