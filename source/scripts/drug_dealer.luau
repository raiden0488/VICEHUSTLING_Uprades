-- Drug Dealer: the kitchen (VISE Luau script, GTA VI 1.0.2.1).
--
-- The drug items you get from robbing are ounces. In a kitchen you break them down into
-- grams, which this mod keeps in its own stash, and you can pack grams back into the game's
-- own small items for free. Ecstasy and Molly both become MDMA, Cannabis Vape Oil becomes
-- THC Vapes (counted in vapes, not grams) and Anabolics become Steroids.
--
-- It is worked from the kitchen's menu (in a kitchen: left trigger held + Y / Triangle, or
-- U; see drug_menu.luau), which is the game's own list menu and is shown by this file, as the
-- Plug's is (see "The game's own list menu" below). What it has to say is shown by drug_ui.luau.
-- Selling the grams is in drug_orders.luau (the texts) and drug_dropoff.luau (the drop-off).
--
-- Get killed or arrested and it is all gone: the stash, and the drugs you carry (CONFIG
-- lose_when_killed / lose_when_arrested). What you stashed in the kitchen is safe: it is not
-- on you. Every kitchen gives the same stash back; a trap house has its own (set 121).
--
-- Scripts cannot change the inventory themselves: a helper plugin, bin\plugins\drug-inv.asi,
-- does it, asked through a line in vise.log ("drug_dealer: INV ..."); the carried count is
-- then watched to see that it worked.
--
-- Edit CONFIG below and save: the file reloads live. The stash and the kitchens are kept.

local CONFIG = {
    enabled = true,
    grams_per_ounce = 28,
    grams_per_molly = 2,     -- what a Molly gives when cut down into MDMA (set 217: its $60 in the game is 2 g at $40; was 1)
    -- A kitchen is its stove: a floating Triangle (the game's own world prompt) over it opens
    -- the kitchen's menu. It is marked from the app (SPOTS) standing in front of the stove,
    -- facing it: the stove is taken to be stove_ahead metres in front of you.
    kitchen_range = 2.0,     -- metres from the stove that count as being at it
    -- Set 134 ("kitchens should get a waypoint", "the stove itself should get the waypoint"):
    -- every marked stove has a marker of the mod's own on the map, at the stove, named by
    -- drug_ui.luau. It is not your map waypoint: set that on the marker yourself for a route.
    kitchen_mark = { on = true, name = "Drugs Lab", icon = "blip_cash_stash", style = "blip_style_objective", every = 150 },
    stove_ahead = 0.6,
    stove_up = 0.1,          -- the prompt's height over the mark (the mark is at your waist)
    -- Pressed, it opens the kitchen's list: pick what to break down (or pack, stash, take out).
    stove_words = "Drug lab", -- beside the Triangle; "" for the Triangle alone (set 161: was "Break down drugs")
    lose_when_killed = true,     -- dying costs you the stash and the drugs you carry
    lose_when_arrested = true,   -- and so does getting arrested
    -- The kitchen's menu and the Plug's are the game's own list menu (it needs VISE's
    -- scripts\lib\list_menu_helpers.luau); false: drawn by drug_menu.luau, as they were.
    game_lists = true,
    bulk = 10,               -- how many the Plug's "several at a time" buys
    -- What you do while an ounce is broken down: an animation of the game's, by the hashes of
    -- its dictionary and clip, and for how many seconds at least. nil: none. Others that fit:
    -- { 0x0d6792b0, 0xe58ba1fc, 4 } rolling a joint (seated), { 0xd8d07daf, 0xe58ba1fc, 4 }
    -- rubbing lotion in. (This one is the game's "grilling at a barbecue": hands at a worktop.)
    break_anim = { 0xe686a6d7, 0xe58ba1fc, 4 },
    key_up = 0x49,           -- the list from the keyboard: I
    key_down = 0x4B,         -- K
    key_use = 0x55,          -- U
    key_back = 0x4F,         -- O
    list_release = 2,        -- set 176m: ticks a list button must be let go, over 1, before it counts again (was 1)
    list_gap = 7,            -- and ticks since that button's last press (about 43 ticks a second)
    list_rebuild = 4,        -- set 184: ticks between taking a list away and putting new rows up
    -- Set 47: the admin menu (the game's list): give yourself drugs, make the next order a
    -- stick-up, a rival gang's trap or a big customer with guards, a text now. F3, or on a
    -- controller hold LB (L1) and press D-pad down. false = no admin menu.
    admin = true,
    key_admin = 0x72,        -- F3
    -- Set 181 ("a full duffelbag and backpack system ... wearing a backpack at past one ounce on
    -- you and past 100 grams a duffelbag that goes once the drugs are gone"): the drugs on you
    -- (the stash you carry plus the ounces in your inventory, all drugs together) put a bag on
    -- your back: past backpack_over grams a backpack, past duffel_over a duffel bag, none once
    -- you are down to backpack_over or less. The bag is a real prop of the game's own player
    -- bags, worn on the bone made for it (needs drug-inv.asi 0.49.0; the plugin's prop slot
    -- `slot`). model = the prop's 64-bit name key, bone = joaat of the bone's name, off/rot =
    -- metres and degrees from that bone. Save the file and the change shows at once.
    bag = {
        on = true,
        -- set 224e ("I can't see the straps now", "I need it to work with ModMe"): the way the straps
        -- go on. 3 = as an item of your character's stored outfit, with the game's own calls (the way
        -- its glasses and hats go on: it stays through the game's re-dressing, and modmee keeps what
        -- the game adds that way). The plugin's ways (drug-inv.asi 0.58.4): 0 = through modmee's dress
        -- gate when modmee is loaded, past any hook otherwise; 1 = always past; 2 = always through.
        -- Seen in the game 2026-12-19: way 3 gets nothing onto the ped (not even a pair of glasses), so
        -- the default is the plugin's way again; way 3 is left in for trying, and as the cleanup of
        -- strap items an earlier session put into the stored outfit.
        dress = 0,
        kit_flags = 142,        -- what the game's own script hands its "put this outfit on the ped" call for the player (does nothing seen; 0 re-dresses)
        backpack_over = 28,
        duffel_over = 448,       -- set 181d: a pound (user agreed to "the duffel at a pound"); was 100
        slot = 30,
        -- set 181c ("no straps"): the straps are a clothes item of the game's ("bagstraps"), a man's
        -- and a woman's (needs drug-inv.asi 0.50.0; it picks by PED::IS_PED_MALE). Backpack:
        -- bagstrapbackpack_mr1_001 a072d96f / _fr1_001 4d577ec8 (set 181e, "the straps are too thin": a man's now
        -- the _mr1_000 mesh as a child item, eaab6b3d; 9852a780 and bb535be5 showed nothing); duffel: the cross-body canvas
        -- strap bagstrapcanvas_mr1_000 6dcd0e6f / _fr1_000 b01b8e71. "0" = no straps.
        backpack = { name = "prop_am_con_bag_player_rucksack_01a", model = "57147a01fdd70491", bone = "a807a8ee",     -- PH_BackpackPlayer
            off = { 0, 0, 0 }, rot = { 0, 0, 0 }, straps = { "eaab6b3d", "4d577ec8" } },
        -- set 189c (the user's picture: the bag bent out of shape): prop_am_con_bag_player_duffle_01a has a
        -- 186-bone strap rig the game moves itself, so as a plain object it crumples; the gym duffel
        -- prop_am_bag_player_duffle_gym_02a is the same size and shape (3 bones, solid).
        -- set 189e ("JUST MAKE IT WORK LIKE THE VANILLA DUFFELBAG"): carry = the game's own duffel, put in the
        -- game's carry slot as its store robbery does (TASK::TASK_CARRIABLE, config 0xf381087c, slot
        -- 0x831e3be5): its strap and poses are the game's. Tested 2026-12-15: in the slot, carry type 1.
        -- carry = false falls back to the gym duffel worn on the bone below.
        -- set 189f: OFF ("that is not the vanilla backpack and my characters dissapeared")
        carry = false,
        carry_was = { model = "cc8b2ec5037e818d", config = 0xf381087c, slot = 0x831e3be5 },
        -- set 189h (the user's picture: the gym duffel stood on end off your back, its own strap loop in
        -- the air): veh_bag_duffle_01a_sm, a duffel with no strap of its own (the game's strap item below
        -- runs over your shoulder), lying across your lower back. Placed from a measure in the game;
        -- the turn is in degrees here and sent in radians (the game's attach reads radians).
        -- set 189i ("it looks alright but it doesnt look like the vanilla one"): the game's own duffel model
        -- again, now that turns go in radians (189b's -23/-10 had been read as radians: the bent bag in
        -- the user's picture). Measured at no turn on this bone: it leant 23 degrees forward and sat
        -- 10 cm into your back; stood up and moved back. The strapless one is kept as duffel_flat.
        -- set 189j ("its bent and deformed": the game's duffel bends without the game's carry system):
        -- the gym duffel, the same shape with a solid strap, at the corrected angle (the 189c picture
        -- was the old wrong-units turn). The game's own is kept as duffel_rig.
        duffel_gym = { name = "prop_am_bag_player_duffle_gym_02a", model = "ea4bee3a1ce77fe8", bone = "f3089a5f",
            off = { -0.027, 0.087, -0.041 }, rot = { -23, -10, 0 }, straps = { "dbf0a6d5", "b01b8e71" } },
        duffel_rig = { name = "prop_am_con_bag_player_duffle_01a", model = "cc8b2ec5037e818d", bone = "f3089a5f",
            off = { -0.027, 0.087, -0.041 }, rot = { -23, -10, 0 }, straps = { "dbf0a6d5", "b01b8e71" } },
        -- set 189k (user: "use the duffel i said looked alright but change the straps"): the strapless
        -- duffel across your lower back, with the two shoulder straps of the game's backpack (eaab6b3d,
        -- seen working on the backpack) in place of the cross-body strap with the red pad (dbf0a6d5).
        -- set 189m (the user's picture: "theres a gap" between the strap's end and the bag): the canvas
        -- strap runs from your left shoulder to your RIGHT HIP (its mesh, read from packs.rpf, ends at
        -- x 0.17..0.24, y 0..0.17, z 0.09..0.15 from your origin); the duffel now hangs on your right hip
        -- there, long side front to back, its top at the strap's end. Placed and checked by a measure
        -- in the game (your axes in the bone's frame, then the bag's).
        duffel = { name = "veh_bag_duffle_01a_sm", model = "56708eb2fd556351", bone = "f3089a5f",
            off = { -0.005, -0.041, 0.181 }, rot = { 65.4, 173.8, 24.1 }, straps = { "dbf0a6d5", "b01b8e71" } },
        -- set 189p ("its still abit off the lower strap on the left"): 3 cm to your left (1.5 cm left of
        -- duffel_back); 189o had gone right, the strap's low end is on your left.
        -- set 189o ("the postition before last was fine the only prolem was the strap was a centimeter
        -- off"): the flat lower-back pose (duffel_back) again, 1.5 cm to your right, 1 cm lower and
        -- half a centimetre closer, towards the strap's end at your right hip. The angled one is duffel_angled.
        duffel_angled = { name = "veh_bag_duffle_01a_sm", model = "56708eb2fd556351", bone = "f3089a5f",
            off = { 0.018, -0.087, -0.002 }, rot = { 65.9, -147.1, 25.1 }, straps = { "dbf0a6d5", "b01b8e71" } },
        -- set 189n ("you have moved the bag completeley to the side"): back on your back, lower (its top
        -- level with the strap's end), 5 cm to the right and turned 40 degrees so its right end comes round
        -- to your right hip where the strap ends; measured in the game. The side pose is duffel_side.
        duffel_side = { name = "veh_bag_duffle_01a_sm", model = "56708eb2fd556351", bone = "f3089a5f",
            off = { -0.105, -0.305, 0.064 }, rot = { 66.2, -95.0, 23.0 }, straps = { "dbf0a6d5", "b01b8e71" } },
        duffel_back = { name = "veh_bag_duffle_01a_sm", model = "56708eb2fd556351", bone = "f3089a5f",
            off = { -0.022, -0.037, 0.188 }, rot = { 65.4, 173.8, 24.1 }, straps = { "dbf0a6d5", "b01b8e71" } },
        -- set 189l ("use duffel straps not backpack straps"): the canvas duffel strap again (the game's
        -- clothes list has no item for its other duffel strap mesh, bagstrapduffel_mr1_000)
        duffel_backstraps = { name = "veh_bag_duffle_01a_sm", model = "56708eb2fd556351", bone = "f3089a5f",
            off = { -0.022, -0.037, 0.188 }, rot = { 65.4, 173.8, 24.1 }, straps = { "eaab6b3d", "4d577ec8" } },
        duffel_flat = { name = "veh_bag_duffle_01a_sm", model = "56708eb2fd556351", bone = "f3089a5f",
            off = { -0.022, -0.037, 0.188 }, rot = { 65.4, 173.8, 24.1 }, straps = { "dbf0a6d5", "b01b8e71" } },
    },
    pad_admin_hold = 0xC8,   -- LB / L1
    pad_admin = 0xCC,        -- D-pad down
    -- Set 62: HEAT, 0 to 100, on the game's own police. Every sale adds to it, more for more
    -- weight and for dealing on the same corner again; being wanted adds to it; time takes it
    -- off, faster while you are off duty. COLD under 25, WARM, HOT from 50, BURNING from 75:
    -- from WARM up a sale can be called in, and the game puts its wanted stars on you.
    heat = {
        enabled = true,
        ticks_per_second = 43,   -- roughly; it follows the game's frame rate
        sale_under = { 14, 100, 400, 900 },  -- grams sold: under each of these ...
        sale = { 3, 5, 9, 14, 20 },          -- ... this much heat; the last for more still
        spot_range = 60,         -- metres: "the same corner"
        spot_minutes = 15,       -- for this long after a sale there
        spot_add = 3,            -- more heat for each earlier sale on this corner (three at most)
        -- FORK CHANGE: posted up you sell on one corner by design: less for that, but slower cooling, as the
        -- customers come further apart now. The bar creeps up over a long stay.
        post_add = 1,            -- spot_add while you are posted up
        post_cool = 0.2,         -- cooling while posted up, times the usual
        -- Set 206 ("and heat should cool way quicker"): quiet_seconds 15 (was 60), cool_seconds 6
        -- (was 30): from 100 to nothing in 10 minutes while dealing, 5 with dealing off. My picks.
        quiet_seconds = 15,      -- no cooling for this long after a sale
        cool_seconds = 6,        -- then one point goes every this many seconds ...
        off_duty = 2,            -- ... this many times as fast while you are not dealing
        wanted_seconds = 10,     -- wanted: every this many seconds ...
        wanted_add = 1,          -- ... this much heat for each star
        call = { 0, 10, 25, 45 },    -- of 100 sales, how many are called in: COLD, WARM, HOT, BURNING (FORK CHANGE: only if a bystander saw it)
        stars = { 0, 1, 2, 3 },      -- and the stars the game then puts on you
        seen_stars = 3,          -- a sale while the police are on to you: one star more, up to this
        -- FORK CHANGE: officers around you, on foot or driving by, during the hand-over (who sees what:
        -- lib\drug_street.luau). Close by: saw_add heat and a star. A patrol car further off: glance_add.
        watch_seconds = 5,
        saw_add = 8,
        glance_add = 8,
        arrested = 50,           -- heat taken off when you are arrested
        killed = 25,             -- and when you are killed
        -- Set 64 ("make giving samples add heat"): every sample you offer, taken or not; and
        -- someone who says no may call the police, 1 star: how likely is in lib\drug_area.luau.
        sample = 2,
        -- Set 65: sold to an undercover officer (drug_dropoff.luau): this much heat, and at least
        -- this many stars at once.
        bust = 20,
        bust_stars = 2,
        -- Set 203 ("the undercover cop walks off and doesnt try to arrest me"): the officer now
        -- arrests you (drug_dropoff.luau). For bust_wait seconds only bust_first star is put on
        -- you, so the game's police come to arrest too, not to shoot; then the full count, unless
        -- you were arrested or killed in between. bust_wait = 0: the full count at once, as before.
        bust_first = 1,
        bust_wait = 30,
        -- Set 66: stop and search. HOT or BURNING, on foot, drugs on you, and a police officer
        -- right next to you (drug_dropoff.luau tells): he eyes you, and you have search_seconds to
        -- get search_away metres off. If you do not, he finds the drugs: the game puts
        -- search_stars on you (one more when BURNING) with him beside you. Then not again for
        -- search_gap seconds.
        search_seconds = 7,
        search_away = 12,
        search_gap = 180,
        search_heat = 10,
        search_stars = 1,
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

local TAG = "drug_dealer: "

-- One carried item of a bulk drug is one ounce. `pack` is the game's own small item one
-- gram can be packed into. Item hashes are from the game's item table.
-- `from` is the carried item's name where the stash calls it something else, `per` what one
-- item gives when that is not an ounce of grams, `each` marks what is counted in pieces and
-- not in grams, `small` is a one-dose item that cuts down into the same thing, and `old` the
-- name the stash had before (what was saved under it is kept).
-- (drug_orders.luau, drug_menu.luau and drug_ui.luau have the same names in the same order.)
-- Set 217 (the user, on set 216: "this is not what i meant", "keep the realistic pricing but
-- change how the ingame drugs act instead of one ounce equals one ingame of that item ... make
-- the maths work"): the Plug sells ounces at real prices again (drug_plug.luau), and one of the
-- game's items is no longer an ounce: it holds its own game price's worth of the drug at those
-- real prices, `per` units (grams; tabs, pills, vapes, vials, deuces), rounded up. The game's
-- dealers pay Weed 450, Shrooms 450, Crystal 830, Ecstasy 980, Molly 60, Cocaine 1,200, Acid 560,
-- Percocets 790, Anabolics 680, Vape Oil 230, Purple Drank 150; an ounce is 150, 130, 250, 800,
-- (40 a gram), 1,100, 85, 500, 560, (12 a vape), (125 a deuce). So an item costs what the game
-- gives for it, and nothing is won by carrying the Plug's drugs to the game's dealers.
local DRUGS = {
    { name = "Weed", hash = 0xbefb879f, pack = "Joint", pack_hash = 0xa1de5a95, per = 84 },
    { name = "Cocaine", hash = 0xe60d02f5, pack = "Coke Baggie", pack_hash = 0x86c4f67d, per = 31,
        -- FORK CHANGE: the game's "Skimmed Brick of Cocaine" (a whole one with a baggie taken off) and "Half Brick Cocaine"
        -- (half of the whole one, rounded down). In this order after the whole ones.
        parts = { { hash = 0xd298fd10, per = 28, one = "skimmed brick of Cocaine", many = "skimmed bricks of Cocaine" },
            { hash = 0xc4068de5, per = 15, one = "half brick of Cocaine", many = "half bricks of Cocaine" } } },
    { name = "Acid", hash = 0x1447376b, pack = "Acid Baggie", pack_hash = 0xafe9dbaa, per = 185 },
    { name = "Crystal", hash = 0x446b2ffd, per = 93 },
    { name = "MDMA", hash = 0xed5fee9f, from = "Ecstasy", old = "Molly", per = 35,
        parts = { { hash = 0xf7e34c21, one = "Molly", many = "Molly" } } },      -- (per: CONFIG.grams_per_molly)
    { name = "Shrooms", hash = 0x849efa14, per = 97 },
    { name = "Percocets", hash = 0x8f9d8cfa, old = "Pills", per = 45 },
    { name = "Purple Drank", hash = 0x2344ad8c, from = "Purple Drank", per = 2 },      -- set 167: ten sets; set 215: a pint of 8 deuces; set 217: the game's $150 bottle is 2 deuces
    { name = "THC Vapes", hash = 0xb09043fb, from = "Cannabis Vape Oil", per = 20, each = true },
    { name = "Steroids", hash = 0xb86e6a13, from = "Anabolics", per = 34 },
    { name = "Crack" },     -- set 129: cooked from your Cocaine (drug_cook.luau); the game has no item for it
}

-- The other drug items you may carry (joints, baggies, Molly): they go too when you are
-- killed or arrested.
local EXTRA = { 0xa1de5a95, 0x86c4f67d, 0xafe9dbaa, 0xf7e34c21, 0xc4068de5, 0xd298fd10 }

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
local selected = 1
local grams = {}       -- the stash on you, by drug index
local kept = {}        -- grams stashed in the kitchen, by drug index
local carried = {}     -- ounces in your inventory, by drug index
local kitchens = {}    -- x, y, z, x, y, z, ...
local k_mark_now = false   -- a stove was marked or removed: the map markers are put right at the next tick
local in_kitchen = false
local px, py, pz = 0, 0, 0
local have_pos = false
local op = nil         -- the request the helper plugin is working on
local want = nil       -- what the menu asked for: "k|mark", "k|break|2", "k|all|2", "k|pack|2",
                       -- "k|store|2", "k|take|2"
local dirty = true     -- the screen scripts need telling
local reported = false
local down = false     -- you are dead or under arrest right now
-- Set 62, heat: v the number, shown what the screens were told, quiet the tick cooling starts
-- again, sold the sales to count, spots where they were, call/want/why a call to the police on
-- its way, stars the game's wanted level, duty whether you are dealing.
local HEAT = { v = 0, shown = -1, tier = 1, quiet = 0, sold = {}, spots = {}, call = 0, want = 0, why = "", stars = 0,
    duty = true, on = false, cop = -100000, searched = -100000, search = nil }
local held = 0         -- checks in a row that saw the police arresting you
local dead = 0         -- checks in a row that saw you dead (set 89)
local lost = 0         -- after that: the next carried item to take away (0 = nothing to do)
local smalls = {}      -- the other items carried (Molly, half and skimmed bricks), by hash: counted among the ounces above, but they hold less
local robbed = nil     -- what robbers hold: grams by drug index, .items = { item hash, how many, ... }
local back = nil       -- carried items on their way back to you: { item hash, how many, ... }
local rob_lose = false -- what is being taken from your pockets goes to the robbers
local rob_key = 0
local anim_at, anim_on = 0, false   -- the breaking-down animation: asked at this tick, playing
local anim_start                    -- (further down)

-- ---- Saved state -------------------------------------------------------------------
-- A saved number of a drug, under its name or else the name it had before.
local function stored(key, drug)
    local ok, value = pcall(CONFIG.sv_get, key .. drug.name)
    if not (ok and type(value) == "number") and drug.old ~= nil then
        ok, value = pcall(CONFIG.sv_get, key .. drug.old)
    end
    return (ok and type(value) == "number" and value >= 0) and math.floor(value) or 0
end

local function load_state()
    for i, drug in DRUGS do
        grams[i] = stored("grams_", drug)
        kept[i] = stored("kept_", drug)
        carried[i] = 0
    end
    local ok, text = pcall(CONFIG.sv_get, "kitchens")
    if ok and type(text) == "string" then
        for number in string.gmatch(text, "[-%d%.]+") do
            table.insert(kitchens, tonumber(number) or 0)
        end
        while #kitchens % 3 ~= 0 do
            table.remove(kitchens)
        end
    end
end

-- drug_orders.luau (the orders) keeps a copy of the stash. The two scripts talk through
-- vise.events: this one sends "drug_stash" ("Weed=12,Cocaine=139,...") whenever the stash
-- changed or the other asks, and takes grams out on "drug_sold" ("Cocaine=3"). Handlers
-- only take note; the tick does the work.
local stash_news = true
local sold_notes = {}

local function save_grams(i)
    pcall(CONFIG.sv_set, "grams_" .. DRUGS[i].name, grams[i])
    stash_news = true
end

-- Set 121: a trap house (drug_trap.luau) has a stash of its own. "drug_house": the one you
-- are in (0: none); "<n>x": sold, what it held is on you.
local house = 0
local function kkey()
    return house > 0 and "kept" .. house .. "_" or "kept_"
end
pcall(vise.events.on, "drug_house", function(t)
    local n, sold = string.match(tostring(t), "^(%d+)(x?)")
    n = tonumber(n) or 0
    if sold == "x" then
        for i, drug in DRUGS do
            local v = stored("kept" .. n .. "_", drug)
            if v > 0 then
                grams[i] += v
                save_grams(i)
                pcall(CONFIG.sv_set, "kept" .. n .. "_" .. drug.name, 0)
            end
        end
        n, house = 0, -1
    end
    if n ~= house then
        house = n
        for i, drug in DRUGS do
            kept[i] = stored(kkey(), drug)
        end
        dirty = true
    end
end)

pcall(vise.events.on, "drug_bust", function(text)     -- set 65: sold to an undercover officer
    if type(text) == "string" and #sold_notes < 50 then
        table.insert(sold_notes, text)      -- the grams go
        HEAT.bust = true
    end
end)
pcall(vise.events.on, "drug_police", function()        -- set 66: an officer is next to you
    HEAT.cop = tick
end)
pcall(vise.events.on, "drug_stash_ask", function()
    stash_news = true
end)

pcall(vise.events.on, "drug_sold", function(text)
    if type(text) == "string" and #sold_notes < 50 then
        table.insert(sold_notes, text)
        if #HEAT.sold < 20 and string.sub(text, -2) ~= "|c" then      -- FORK CHANGE: "|c": given to the dirty cop (drug_badge.luau), no heat
            table.insert(HEAT.sold, text)
        end
    end
end)

local function share_stash()
    while #sold_notes > 0 do
        local name, n = string.match(table.remove(sold_notes, 1), "^(.-)=(%d+)")    -- "|s" after it: a sample
        for i, drug in DRUGS do
            if drug.name == name or drug.old == name then
                grams[i] = math.max(0, grams[i] - (tonumber(n) or 0))
                save_grams(i)
                dirty = true
            end
        end
    end
    if stash_news then
        stash_news = false
        local parts = table.create(#DRUGS)
        for i, drug in DRUGS do
            parts[i] = drug.name .. "=" .. grams[i]
        end
        pcall(vise.events.emit, "drug_stash", table.concat(parts, ","))
    end
end

local function save_kitchens()
    local parts = table.create(#kitchens)
    for i, value in kitchens do
        parts[i] = string.format("%.2f", value)
    end
    pcall(CONFIG.sv_set, "kitchens", table.concat(parts, ","))
end

local function say(text)
    vise.log(TAG .. text)
    pcall(vise.events.emit, "drug_state", "M|" .. text)
end

-- Set 176p ("just call them cookers"): a drug lab drug_trap.luau put on a story home's cooker is
-- named "Cooker" on the map. Kept by its place ("x,y" to one decimal), storage "kitchen_names".
local K_NAME = {}
do
    local ok, text = pcall(CONFIG.sv_get, "kitchen_names")
    if ok and type(text) == "string" then
        for key, name in string.gmatch(text, "([^=;]+)=([^;]+)") do
            K_NAME[key] = name
        end
    end
end
local function k_name_save()
    local parts = {}
    for key, name in K_NAME do
        table.insert(parts, key .. "=" .. name)
    end
    pcall(CONFIG.sv_set, "kitchen_names", table.concat(parts, ";"))
end

-- Set 176h ("the drugs lab should already be on the cooker of each apartment"): drug_trap.luau
-- finds the cooker of a trap house of yours and asks for a drug lab on it: "x|y|z|house name".
-- Nothing is done where a lab is already within 1.5 m.
pcall(vise.events.on, "drug_lab_add", function(text)
    if type(text) ~= "string" then
        return
    end
    local x, y, z, name = string.match(text, "^([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)|(.*)$")
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not (x and y and z) or #kitchens >= 300 then
        return
    end
    for i = 1, #kitchens - 2, 3 do
        if (kitchens[i] - x) ^ 2 + (kitchens[i + 1] - y) ^ 2 + (kitchens[i + 2] - z) ^ 2 < 1.5 * 1.5 then
            return
        end
    end
    table.insert(kitchens, x)
    table.insert(kitchens, y)
    table.insert(kitchens, z)
    dirty, k_mark_now = true, true
    save_kitchens()
    if name == "Cooker" then
        K_NAME[string.format("%.1f,%.1f", x, y)] = "Cooker"
        k_name_save()
        say("This cooker is set up: press Triangle on it to break down your drugs.")
    else
        say("The drug lab of " .. tostring(name) .. " is on its cooker: press Triangle on it to cook or stash.")
    end
end)

-- "5 g of Weed", or "5 THC Vapes" for what is counted in pieces.
local function amount(i, n)
    if DRUGS[i].name == "Purple Drank" then      -- set 166: counted in sets
        return n .. (n == 1 and " deuce of " or " deuces of ") .. DRUGS[i].name
    end
    return n .. (DRUGS[i].each and " " or " g of ") .. DRUGS[i].name
end

-- The screen: drug_ui.luau and drug_menu.luau show what "drug_state" says, the menu sends
-- what you picked as "drug_cmd", and a screen script that has just loaded asks for everything.
pcall(vise.events.on, "drug_cmd", function(text)
    if type(text) == "string" and string.sub(text, 1, 2) == "k|" then
        want = text
    end
end)
pcall(vise.events.on, "drug_ui", function(text)
    if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
        dirty = true
        HEAT.shown = -1      -- the heat again too
    end
end)

-- "K|<in a kitchen 0/1>|<kitchens marked>|<ounces carried of each drug>|<grams of each
-- stashed in the kitchen>"
local function tell()
    dirty = false
    pcall(vise.events.emit, "drug_state", "K|" .. (in_kitchen and "1|" or "0|") .. (#kitchens // 3) .. "|" .. table.concat(carried, ",")
        .. "|" .. table.concat(kept, ",") .. (house > 0 and "|" .. house or ""))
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

-- How many of an item the inventory holds. The game call has a switch whose meaning is not
-- known; the larger of the two answers is used.
local function quantity(inv, hash)
    local best = 0
    if hash == nil then     -- a drug the game has no item for (Crack)
        return 0
    end
    local ok, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, hash, false)
    if ok and type(n) == "number" and n > best and n < 1000000 then
        best = n
    end
    ok, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, hash, true)
    if ok and type(n) == "number" and n > best and n < 1000000 then
        best = n
    end
    return best
end

local function nearest_kitchen()
    local best, best_d2 = 0, math.huge
    for i = 1, #kitchens, 3 do
        local dx, dy, dz = kitchens[i] - px, kitchens[i + 1] - py, kitchens[i + 2] - pz
        local d2 = dx * dx + dy * dy + dz * dz
        if d2 < best_d2 then
            best, best_d2 = i, d2
        end
    end
    return best, best_d2
end

local function update_position(ped)
    local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    local readable = ok and type(x) == "number" and type(y) == "number" and type(z) == "number"
    have_pos = readable
    if not have_pos then
        return
    end
    px, py, pz = x, y, z
    local ki, d2 = nearest_kitchen()
    local inside = d2 <= CONFIG.kitchen_range * CONFIG.kitchen_range
    if inside ~= in_kitchen then
        in_kitchen, dirty = inside, true
    end
    -- Set 132: the kitchen within 60 m of you, for drug_cook.luau's gear ("drug_stove":
    -- "x|y|z" of its stove, "" for none): said when it changes, and again every few seconds
    -- (this runs every 15 ticks).
    local sx, sy = 0, 0
    if ki > 0 and d2 <= 3600 then
        sx, sy = kitchens[ki], kitchens[ki + 1]
    end
    HEAT.st = (HEAT.st or 0) + 1
    if sx ~= HEAT.sx or sy ~= HEAT.sy or HEAT.st >= 10 then
        HEAT.sx, HEAT.sy, HEAT.st = sx, sy, 0
        pcall(vise.events.emit, "drug_stove", (ki > 0 and d2 <= 3600)
            and string.format("%.2f|%.2f|%.2f", kitchens[ki], kitchens[ki + 1], kitchens[ki + 2]) or "")
    end
end

local function update_carried(inv)
    for i, drug in DRUGS do
        local n = quantity(inv, drug.hash)
        for _, p in drug.parts or {} do
            smalls[p.hash] = quantity(inv, p.hash)
            n += smalls[p.hash]
        end
        if n ~= carried[i] then
            carried[i], dirty = n, true
        end
    end
end

-- Set 181: the bag on your back. 0 none, 1 backpack, 2 duffel bag; -1 not told yet (a copy of
-- this script loaded before may have left one on you).
local bag_now, bag_sent = -1, ""
-- Set 189e: the game's own duffel in its carry slot. cs: nil / "asked" (made beside you, the carry
-- setup loading) / "on" (carried); cb = its handle.
local cs, cb, cs_at, cs_tries, cs_clean = nil, nil, 0, 0, false
local function carry_off(B)
    if cb ~= nil then
        pcall(vise.native.call, "PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", cb, false, false)
    end
    if cs ~= nil then
        vise.log(TAG .. "PROP D " .. B.slot)
        vise.log(TAG .. "bag: the game's duffel taken off")
    end
    cs, cb = nil, nil
end
local function carry_step(B, C)
    local okp, me = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or not vise.native.handle_valid(me) then
        return
    end
    if cs == nil then
        if cs_tries >= 3 then
            return            -- it would not go on: the gym duffel is worn instead (bag_step)
        end
        if not cs_clean then       -- the one set 189d's test made (prop slot 31) goes
            cs_clean = true
            vise.log(TAG .. "PROP D 31")
        end
        vise.log(string.format("%sPROP S %d %s %.2f %.2f %.2f 0", TAG, B.slot, C.model, px, py, pz + 0.5))
        pcall(vise.native.call, "TASK::_REQUEST_CARRIABLE_CONFIG", "u32,h->", C.config, me)
        cs, cs_at = "asked", tick
    elseif cs == "asked" then
        local okl, ready = pcall(vise.native.call, "TASK::_HAS_REQUESTED_CARRIABLE_CONFIG_LOADED", "u32,h->b", C.config, me)
        local ok, o = pcall(vise.native.call, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", px, py, pz + 0.5, 4.0,
            "0x" .. C.model, false, false, false)
        local found = ok and type(o) == "string" and #o == 16 and o ~= string.rep("\0", 16)
        if found and okl and ready == true then
            pcall(vise.native.call, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", o, false)
            pcall(vise.native.call, "ENTITY::_SET_SHOULD_PHYSICS_PROTECT_ENTITY", "h,b->", o, true)
            local okt = pcall(vise.native.call, "TASK::TASK_CARRIABLE", "h,u32,h,u32,i32->", o, C.config, me, C.slot, 0)
            cb, cs, cs_at = o, "on", tick
            vise.log(TAG .. "bag: the game's duffel put in your carry slot" .. (okt and "" or " (the call failed)"))
        elseif tick - cs_at > 430 then
            cs_tries += 1
            vise.log(TAG .. string.format("bag: the game's duffel did not come (bag %s, setup %s), try %d", found and "found" or "not found",
                tostring(okl and ready), cs_tries))
            vise.log(TAG .. "PROP D " .. B.slot)
            cs = nil
        end
    elseif cs == "on" and tick - cs_at > 430 then
        cs_at = tick
        local buf = buffer.create(40)
        local okq, on = pcall(vise.native.call, "ENTITY::_QUERY_ENTITY_ATTACHED_AT_SLOT", "h,u32,buf->b", me, C.slot, buf)
        if okq and on == false then
            -- the game took it (a cutscene, a swap, dying): made again
            vise.log(TAG .. "bag: the game's duffel is no longer carried; made again")
            vise.log(TAG .. "PROP D " .. B.slot)
            cs, cb = nil, nil
        end
    end
end
-- Set 189z8 ("for the import you collect an actual package and you have to drive it to your
-- stashouse"): drug_plugs.luau says how many grams of an import you carry ("drug_import_carry");
-- they count for the bag on your back (a duffel from a pound), so the package is that duffel.
local import_carry = 0
pcall(vise.events.on, "drug_import_carry", function(t)
    import_carry = math.max(0, tonumber(t) or 0)
end)
local function grams_on_you()
    local total = import_carry
    for i = 1, #DRUGS do
        local per = DRUGS[i].per or CONFIG.grams_per_ounce
        total += (grams[i] or 0) + (carried[i] or 0) * per
        for _, p in DRUGS[i].parts or {} do      -- (the Mollys are counted among its items, but hold less)
            total += (smalls[p.hash] or 0) * ((p.per or CONFIG.grams_per_molly) - per)
        end
    end
    return total
end
-- Set 189f: once a load, undoes set 189e: the game's duffel taken out of the carry slot and deleted,
-- you made visible and let go if anything holds you; logged, before and after.
local rescued = true      -- set 189h: off again (your character is back; it cleared your tasks, which pulls you out of a car)
local function rescue(B)
    rescued = true
    local okp, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or not vise.native.handle_valid(me) then
        rescued = false
        return
    end
    local function state(when)
        local okv, vis = pcall(N, "ENTITY::IS_ENTITY_VISIBLE", "h->b", me)
        local oka, att = pcall(N, "ENTITY::IS_ENTITY_ATTACHED", "h->b", me)
        local buf = buffer.create(40)
        local okq, inslot = pcall(N, "ENTITY::_QUERY_ENTITY_ATTACHED_AT_SLOT", "h,u32,buf->b", me, 0x831e3be5, buf)
        vise.log(TAG .. string.format("bag rescue %s: you visible %s, you attached to something %s, carry slot full %s",
            when, tostring(okv and vis), tostring(oka and att), tostring(okq and inslot)))
        return okv and vis, oka and att
    end
    local _, att = state("before")
    local n = 0
    for _ = 1, 6 do
        local ok, o = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", px, py, pz, 8.0,
            "0xcc8b2ec5037e818d", false, false, false)
        if not ok or type(o) ~= "string" or #o ~= 16 or o == string.rep("\0", 16) then
            break
        end
        pcall(N, "TASK::_REMOVE_TASK_CARRIABLE", "h->", o)
        pcall(N, "PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", o, false, false)
        pcall(N, "ENTITY::DETACH_ENTITY", "h,b,b->", o, true, false)
        pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", o, true, true)
        local b = buffer.create(16)
        buffer.writestring(b, 0, o, 16)
        pcall(N, "ENTITY::DELETE_ENTITY", "buf->", b)
        local ok3, still = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", o)
        if ok3 and still == true then
            pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", o, false)
            pcall(N, "ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b,f32->", o, px, py, pz - 60, false, false, false, false, 0.0)
        end
        n += 1
    end
    if att == true then
        pcall(N, "ENTITY::DETACH_ENTITY", "h,b,b->", me, true, true)
    end
    -- set 189g ("Still gone"): the carry call may have taken you for the thing carried; undone on you too
    local oka, alpha = pcall(N, "ENTITY::GET_ENTITY_ALPHA", "h->i32", me)
    vise.log(TAG .. "bag rescue: your alpha " .. tostring(oka and alpha))
    pcall(N, "TASK::_REMOVE_TASK_CARRIABLE", "h->", me)
    pcall(N, "PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", me, false, false)
    pcall(N, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h->", me)
    pcall(N, "ENTITY::RESET_ENTITY_ALPHA", "h->", me)
    pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", me, true)
    vise.log(TAG .. "PROP D 30")
    vise.log(TAG .. "PROP D 31")
    vise.log(TAG .. string.format("bag rescue: %d of the game's duffels taken off and deleted", n))
    state("after")
end

-- Set 189l ("make sure whilst the mods bags are on the games bags dont come on"): while one of the
-- mod's bags is on you, a bag the game puts in your carry slot (its duffel or rucksack, slot
-- 0x831e3be5) is hidden; shown again when the mod's bag comes off. Looked at every bag_step.
local hidden = {}
-- Set 224 ("i have a few bugs with the backpack i go invisible"): looked at with the bag, every
-- bag_step. You not to be seen (the game's "visible" off, or alpha under 50) at two looks in a row
-- while one of the mod's bags is on: logged with what the game says about you, and you are shown
-- again; not while the screen is faded out, and five times a session at most. With no bag on it
-- is only logged, once.
local unseen = { n = 0, fixed = 0, told = false, r = 0, held = 0, hold = 0, ready = nil }
-- Set 224c: is your look still loading? (The straps are a clothes item: putting one on builds
-- your look anew, and a look that never finishes building is a body that is not drawn.)
local function look_step(me, on)
    local okr, ready = pcall(N, "PED::IS_PED_READY_TO_RENDER", "h->b", me)
    if not okr or type(ready) ~= "boolean" then
        return
    end
    if unseen.ready == nil then
        vise.log(TAG .. "bag: the game says your look is " .. (ready and "ready" or "not ready yet") .. " (watched while a bag is on)")
    end
    if ready then
        unseen.ready, unseen.r = true, 0
        return
    end
    unseen.ready = unseen.ready or false
    if not on or unseen.ready ~= true or unseen.hold ~= 0 then      -- (an answer that was never "ready" is not gone by)
        unseen.r = 0
        return
    end
    unseen.r += 1
    if unseen.r ~= 16 then
        return
    end
    unseen.r = 0
    local okf, faded = pcall(N, "CAMERA::IS_SCREEN_FADED_OUT", "->b")
    if okf and faded == true then
        return
    end
    unseen.held += 1
    unseen.hold = unseen.held >= 3 and -1 or tick + 9000
    bag_sent = ""       -- the bag's lines go out again, the straps as "0 0"
    vise.log(TAG .. "bag: your look has not finished loading for 8 s with the bag on (" .. bag_now .. ", " .. grams_on_you()
        .. " g on you): the straps come off " .. (unseen.hold == -1 and "until the scripts load again" or "for five minutes")
        .. " (" .. unseen.held .. " of 3)")
end
local function unseen_step(me, on)
    pcall(look_step, me, on)
    local okv, vis = pcall(N, "ENTITY::IS_ENTITY_VISIBLE", "h->b", me)
    local oka, alpha = pcall(N, "ENTITY::GET_ENTITY_ALPHA", "h->i32", me)
    local gone = (okv and vis == false) or (oka and type(alpha) == "number" and alpha < 50)
    if not gone then
        unseen.n = 0
        return
    end
    unseen.n += 1
    if unseen.n ~= 2 then
        return
    end
    local okf, faded = pcall(N, "CAMERA::IS_SCREEN_FADED_OUT", "->b")
    if okf and faded == true then
        unseen.n = 0
        return
    end
    local okt, att = pcall(N, "ENTITY::IS_ENTITY_ATTACHED", "h->b", me)
    local what = string.format("visible %s, alpha %s, attached to something %s, bag %d, %d g on you", tostring(okv and vis),
        tostring(oka and alpha), tostring(okt and att), bag_now, grams_on_you())
    if not on then
        if not unseen.told then
            unseen.told = true
            vise.log(TAG .. "bag: you are not to be seen with no bag of the mod's on (" .. what .. "): left alone")
        end
    elseif unseen.fixed < 5 then
        unseen.fixed += 1
        pcall(N, "ENTITY::RESET_ENTITY_ALPHA", "h->", me)
        pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", me, true)
        vise.log(TAG .. "bag: you were not to be seen with the bag on (" .. what .. "): shown again (" .. unseen.fixed .. " of 5)")
    end
end
-- Set 224e. The plugin dressed the straps onto your ped (0.50.0). The game keeps what the played
-- character wears as a stored outfit of the character's, and dresses the ped from that: every time
-- it did (glasses on, a mask off, a teleport, a load), the straps were gone, and modmee, which
-- holds its own look on the ped, never drew them at all (seen 2026-12-19: "on you" in the log,
-- nothing on the screen). Here they go where the game's own scripts put a piece: into that stored
-- outfit (PERSCHAR::_GET_HANDLE_OF_PERSCHAR_OUTFIT, MISC::_INSERT_OUTFIT_COLLECTION_ITEM), then
-- the outfit is put on the ped by the game (MISC::_FORCE_APPLY_OUTFIT_FROM_COLLECTION_TO_PED).
-- Only at a still moment (on your feet, your look loaded), ten seconds apart at least. They come
-- out again with the bag; strap items left in the outfit by a session that ended with a bag on
-- are taken out when the scripts load. The stored outfit is part of the game's save.
local kit = { known = false, want = nil, on = 0, char = 0, slot = 0, calm = 0, wait = 0, at = -100000, n = 0, k = 0,
    fail = false, first = true, err = false, capped = false }
function kit.q(name, me)
    local ok, v = pcall(N, name, "h->b", me)
    return ok and v == true
end
function kit.still(me)
    local okr, ready = pcall(N, "PED::IS_PED_READY_TO_RENDER", "h->b", me)
    if okr and ready == false and unseen.ready == true then
        return false
    end
    if kit.q("ENTITY::IS_ENTITY_IN_AIR", me) or kit.q("PED::IS_PED_FALLING", me) or kit.q("PED::IS_PED_SWIMMING", me)
        or kit.q("PED::IS_PED_RAGDOLL", me) or kit.q("PED::IS_PED_IN_PARACHUTE_FREE_FALL", me) then
        return false
    end
    local okf, faded = pcall(N, "CAMERA::IS_SCREEN_FADED_OUT", "->b")
    return not (okf and faded == true)
end
function kit.handle(char, slot)
    local okh, h = pcall(N, "PERSCHAR::_GET_HANDLE_OF_PERSCHAR_OUTFIT", "u32,u32->i32", char, slot)
    if not okh or type(h) ~= "number" or h == -1 or h == 0xffffffff then
        return nil
    end
    return h
end
-- The played character, the outfit of theirs that is the worn one (picked the way the game's own
-- script picks it) and its handle; nil and why when it is not to be had.
function kit.outfit()
    local okp, player = pcall(N, "PLAYER::GET_PLAYER_INDEX", "->i32")
    local okc, char = pcall(N, "PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", okp and type(player) == "number" and player or 0)
    if not okc or type(char) ~= "number" or char == 0 then
        return nil, "the game names no played character"
    end
    local oke, slot = pcall(N, "PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,b->u32", char, false)
    if not oke or type(slot) ~= "number" then
        return nil, "the game names no worn outfit"
    end
    if slot ~= 0xebb951c3 then
        local okb, base = pcall(N, "PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,b->u32", char, true)
        if not okb or type(base) ~= "number" then
            return nil, "the game names no worn outfit"
        end
        slot = base
    end
    if slot == 0 or slot == 0x3db5f65a then
        return nil, "no outfit of the character's is the worn one"
    end
    local h = kit.handle(char, slot)
    if h == nil then
        return nil, string.format("the character's outfit %08x cannot be opened", slot)
    end
    return h, char, slot
end
-- One item into (on) or out of that outfit. -> it went well, it was in there before
function kit.put(h, item, on)
    local okr, was = pcall(N, "MISC::_REMOVE_OUTFIT_COLLECTION_ITEM", "i32,u32->b", h, item)
    if not on then
        return okr, okr and was == true
    end
    local oka, did = pcall(N, "MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", h, string.format("0x44e21c90%08x", item))      -- (item, the "base" variant)
    return oka and did == true, okr and was == true
end
function kit.bad(why)
    kit.fail = true
    bag_sent = ""       -- the bag's lines go out again, the straps to the plugin this time
    vise.log(TAG .. "bag: straps: not to be had through your character's stored outfit (" .. why .. "): the plugin puts them on instead")
end
local function kit_step(me)
    local B = CONFIG.bag
    if not kit.known or type(B) ~= "table" then
        return
    end
    local st = ((tonumber(B.dress) or 0) == 3 and not kit.fail) and kit.want or nil
    local item = 0
    if st ~= nil then
        local okm, male = pcall(N, "PED::IS_PED_MALE", "h->b", me)
        if not okm or type(male) ~= "boolean" then
            kit.k += 1
            if kit.k >= 10 then         -- five seconds of no answer
                kit.bad("the game does not say whether your character is a man or a woman")
            end
            return
        end
        item = tonumber((male and st[1] or st[2]) or "0", 16) or 0
    end
    kit.k += 1
    local due = kit.first or item ~= kit.on
    if not due and (kit.on == 0 or kit.k % 10 ~= 0) then
        return
    end
    local h, char, slot = kit.outfit()
    if h == nil then
        if due and (tonumber(B.dress) or 0) == 3 and not kit.fail then
            if item ~= 0 then
                kit.bad(tostring(char))
            end
            kit.first = false
        end
        return
    end
    if not due and char == kit.char and slot == kit.slot then
        return      -- (looked at now and then: another outfit of yours, or the other character, is the worn one)
    end
    if not kit.still(me) then
        kit.calm = 0
        kit.wait += 1
        if kit.wait < 60 then       -- half a minute at most
            return
        end
    else
        kit.calm += 1
        if kit.calm < 3 then
            return
        end
    end
    if tick - kit.at < 300 then
        return
    end
    if kit.n >= 40 then
        if not kit.capped then
            kit.capped = true
            vise.log(TAG .. "bag: straps: your outfit was changed 40 times for them since the scripts loaded: left as they are now")
        end
        return
    end
    kit.calm, kit.wait = 0, 0
    local changed = false
    if kit.on ~= 0 then         -- what this put in, out of the outfit it was put in
        local oh = kit.handle(kit.char, kit.slot)
        if oh ~= nil then
            local _, was = kit.put(oh, kit.on, false)
            changed = changed or (was and oh == h)
            vise.log(TAG .. string.format("bag: straps %08x: taken out of your outfit %08x%s", kit.on, kit.slot, was and "" or " (they were no longer in it)"))
        end
        kit.on = 0
    end
    if kit.first then           -- left in the save by a session that ended with a bag on
        for _, b in { B.backpack, B.duffel } do
            for _, sx in (type(b) == "table" and type(b.straps) == "table") and b.straps or {} do
                local v = tonumber(sx, 16) or 0
                if v ~= 0 and v ~= item then
                    local _, was = kit.put(h, v, false)
                    if was then
                        changed = true
                        vise.log(TAG .. string.format("bag: straps %08x: in your outfit from before, with no bag for them now: taken out", v))
                    end
                end
            end
        end
    end
    kit.first = false
    if item ~= 0 then
        local ok, was = kit.put(h, item, true)
        if not ok then
            kit.bad(string.format("the game would not take item %08x into outfit %08x", item, slot))
        else
            kit.on, kit.char, kit.slot = item, char, slot
            changed = true
            vise.log(TAG .. string.format("bag: straps %08x: put into your character's outfit (character %08x, outfit %08x%s)", item, char, slot,
                was and ", they were in it already" or ""))
        end
    end
    if changed then
        local oks, r = pcall(N, "MISC::_FORCE_APPLY_OUTFIT_FROM_COLLECTION_TO_PED", "i32,u64,h,i32->b", h, "0x0", me, tonumber(B.kit_flags) or 142)
        kit.at = tick
        kit.n += 1
        vise.log(TAG .. "bag: straps: the game was asked to put that outfit on you: " .. (oks and tostring(r) or "the call failed (" .. tostring(r) .. ")"))
    end
end

local function game_bag_step(on)
    local okp, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or not vise.native.handle_valid(me) then
        return
    end
    pcall(unseen_step, me, on)
    local okk, errk = pcall(kit_step, me)
    if not okk and not kit.err then
        kit.err = true
        vise.log(TAG .. "bag: straps: " .. tostring(errk))
    end
    if on then
        local buf = buffer.create(40)
        local okq, full = pcall(N, "ENTITY::_QUERY_ENTITY_ATTACHED_AT_SLOT", "h,u32,buf->b", me, 0x831e3be5, buf)
        if okq and full == true then
            -- set 224: the handle is at 4 in the game's own scripts; the other places after it
            for _, at in { 4, 0, 8, 12, 16, 20, 24 } do
                local h = buffer.readstring(buf, at, 16)
                if h ~= me and vise.native.handle_valid(h) then
                    local oke, there = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
                    local okv, vis = pcall(N, "ENTITY::IS_ENTITY_VISIBLE", "h->b", h)
                    -- set 224: a thing only, never a person (the answer may name you another way)
                    local oko, obj = pcall(N, "ENTITY::IS_ENTITY_AN_OBJECT", "h->b", h)
                    local okd, ped = pcall(N, "ENTITY::IS_ENTITY_A_PED", "h->b", h)
                    -- and only one of the game's three carried bags: duffle_01a, duffle_01b, rucksack_01a
                    local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
                    m = (okm and m ~= nil) and string.lower(string.gsub(tostring(m), "^0[xX]", "")) or ""
                    m = string.rep("0", math.max(0, 16 - #m)) .. m
                    local bag = m == "cc8b2ec5037e818d" or m == "419a2b6c5f4cea18" or m == "57147a01fdd70491"
                    if oke and there == true and okv and vis == true and oko and obj == true and not (okd and ped == true) and bag then
                        pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
                        if not hidden[h] then
                            hidden[h] = true
                            vise.log(TAG .. "bag: the game put its own bag on you (answer offset " .. at .. "): hidden while yours is on")
                        end
                        break
                    end
                end
            end
        end
    else
        for h in hidden do
            local oke, there = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
            if oke and there == true then
                pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
                vise.log(TAG .. "bag: the game's own bag shown again")
            end
            hidden[h] = nil
        end
    end
end

local function bag_step()
    local B = CONFIG.bag
    if type(B) ~= "table" then
        return
    end
    if not rescued and have_pos then
        rescue(B)
        bag_now = -1
        return
    end
    if CONFIG.wt and CONFIG.wt.on then      -- FORK CHANGE (worktop): no bag put on or taken off while you move product about at
        return                               -- the panel (each press crossed the backpack's line); settled once it closes
    end
    local total = grams_on_you()
    local want = (B.on and not down and have_pos) and (total > B.duffel_over and 2 or total > B.backpack_over and 1 or 0) or 0
    pcall(game_bag_step, want > 0)
    local C = B.carry
    if want == 2 and type(C) == "table" and cs_tries < 3 then
        if bag_now ~= 2 or bag_sent ~= "carry" then
            if bag_now > 0 then
                vise.log(TAG .. "PROP D " .. B.slot)
            end
            vise.log(TAG .. "BAG 2 (" .. total .. " g on you, the game's duffel)")
            vise.log(TAG .. "WEAR 0 0")
            kit.known, kit.want = true, nil
            bag_now, bag_sent = 2, "carry"
        end
        carry_step(B, C)
        return
    elseif cs ~= nil then
        carry_off(B)
        bag_now = -1
    end
    local b = want == 2 and B.duffel or want == 1 and B.backpack or nil
    local key = b and (b.model .. b.bone .. table.concat(b.off, ",") .. table.concat(b.rot, ",") .. table.concat(b.straps or {}, ",")) or ""
    if want == bag_now and key == bag_sent and tick % 645 ~= 11 then      -- (set 181b: every 15 s; bag_step runs at tick % 15 == 11, so 430/99 never came)
        return
    end
    if want ~= bag_now then
        vise.log(TAG .. "BAG " .. want .. " (" .. total .. " g on you)")
    end
    if want == 0 or (bag_now > 0 and want ~= bag_now) then
        vise.log(TAG .. "PROP D " .. B.slot)
    end
    if b ~= nil then
        -- made over your head (it is put on you once the game shows it), then worn: asked again now
        -- and then, which keeps one that is on you and makes it again if the game took it away
        vise.log(string.format("%sPROP S %d %s %.2f %.2f %.2f 0", TAG, B.slot, b.model, px, py, pz + 2.5))
        vise.log(string.format("%sPROP A %d %s %.3f %.3f %.3f %.4f %.4f %.4f", TAG, B.slot, b.bone,      -- set 189h: radians
            b.off[1], b.off[2], b.off[3], math.rad(b.rot[1]), math.rad(b.rot[2]), math.rad(b.rot[3])))
    end
    local st = b and b.straps or nil
    if unseen.hold > 0 and tick >= unseen.hold then
        unseen.hold = 0
    end
    if unseen.hold ~= 0 then       -- set 224c: your look did not finish loading with them on
        st = nil
    end
    local way = tonumber(B.dress) or 0
    kit.known, kit.want = true, st
    if way == 3 and not kit.fail then       -- set 224e: the script puts them into your stored outfit; nothing for the plugin
        vise.log(TAG .. "WEAR 0 0")
    else
        vise.log(TAG .. "WEAR " .. (st and (st[1] or "0") .. " " .. (st[2] or "0") or "0 0") .. ((way == 1 or way == 2) and " " .. way or ""))      -- set 181c
    end
    bag_now, bag_sent = want, key
end

-- One line in vise.log, a few seconds after loading, showing what the game calls answer.
local function report(inv)
    local s = "status: position " .. (have_pos and string.format("%.1f %.1f %.1f", px, py, pz) or "unreadable")
        .. ", inventory " .. tostring(inv) .. ", kitchens " .. (#kitchens // 3) .. ", carried"
    if inv ~= nil then
        for _, drug in DRUGS do
            if drug.hash ~= nil then
                local _, a = pcall(N, QUANTITY, "i32,u32,b->i32", inv, drug.hash, false)
                local _, b = pcall(N, QUANTITY, "i32,u32,b->i32", inv, drug.hash, true)
                s ..= " " .. drug.name .. "=" .. tostring(a) .. "/" .. tostring(b)
            end
        end
    end
    vise.log(TAG .. s)
end

-- ---- Killed or arrested ----------------------------------------------------------------
-- "killed", "arrested" or nil. Being cuffed counts at once; the police going for you only
-- after two seconds of it, so that an arrest you get away from costs nothing.
local function trouble(ped)
    local ok, yes = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    -- Set 89: dead on 5 checks in a row (2 s and more). One "dead" answer, as the game
    -- gives while it puts your character together again, used to cost you all your drugs.
    if ok and yes == true then
        dead += 1
        if dead == 1 then
            vise.log(TAG .. "the game says you are dead")
        end
        return dead >= 5 and CONFIG.lose_when_killed and "killed" or nil
    elseif dead > 0 then
        vise.log(TAG .. "you were dead on " .. dead .. " checks" .. (dead < 5 and ": too short, nothing is lost" or ""))
        dead = 0
    end
    if not CONFIG.lose_when_arrested then
        return nil
    end
    ok, yes = pcall(N, "TASK::IS_PED_CUFFED", "h->b", ped)
    if ok and yes == true then
        return "arrested"
    end
    ok, yes = pcall(N, "PLAYER::IS_PLAYER_BEING_ARRESTED", "h,b->b", ped, true)
    held = (ok and yes == true) and held + 1 or 0
    return held >= 6 and "arrested" or nil
end

-- The stash goes at once; what you carry goes when you are back on your feet (lose_next).
local function lose(why)
    if why == "arrested" and HEAT.lawyer then      -- set 68: the Plug's lawyer, paid beforehand
        HEAT.lawyer, HEAT.shown, HEAT.call = false, -1, 0
        pcall(CONFIG.sv_set, "lawyer", 0)
        HEAT.v = math.max(0, HEAT.v - CONFIG.heat.arrested)
        say("You were arrested, but your lawyer got it thrown out: you keep your drugs. Pay him again for the next time.")
        return
    end
    local any = false
    for i = 1, #DRUGS do
        if grams[i] > 0 then
            grams[i], any = 0, true
            save_grams(i)
        end
        any = any or carried[i] > 0
    end
    lost, dirty = 1, true
    robbed, back, rob_lose = nil, nil, false
    pcall(vise.events.emit, "drug_lost", why)
    if HEAT.on and HEAT.v > 0 then     -- set 62: the police have you, or you are out of the way
        HEAT.v = math.max(0, HEAT.v - (why == "killed" and CONFIG.heat.killed or CONFIG.heat.arrested))
        HEAT.call = 0
        vise.log(TAG .. string.format("heat: you were %s: down to %.1f", why, HEAT.v))
    end
    vise.log(TAG .. "you were " .. why .. ": the stash is emptied")
    if any then
        say(why == "killed" and "You were killed: all your drugs are gone." or "You were arrested: the police took all your drugs.")
    end
end

-- ---- Kitchens ----------------------------------------------------------------------
local stove_id, stove_at = nil, 0    -- the floating prompt over the nearest stove, and which stove

local function toggle_kitchen()
    if not have_pos then
        say("Could not read your position.")
        return
    end
    -- The stove is in front of you.
    local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    local ok2, fx, fy = false, 0, 0
    if ok then
        ok2, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", me)
    end
    if not ok2 or type(fx) ~= "number" or type(fy) ~= "number" then
        fx, fy = 0, 0
    end
    px, py = px + fx * CONFIG.stove_ahead, py + fy * CONFIG.stove_ahead
    local i, d2 = nearest_kitchen()
    if i > 0 and d2 <= CONFIG.kitchen_range * CONFIG.kitchen_range then
        table.remove(kitchens, i + 2)
        table.remove(kitchens, i + 1)
        table.remove(kitchens, i)
        in_kitchen, dirty = false, true
        k_mark_now = true
        save_kitchens()
        say("Drug lab removed (" .. (#kitchens // 3) .. " left).")
    elseif house <= 100 then
        -- Set 174 ("limit it to traphouses bought"): new drug labs go only in a trap house of yours
        -- (drug_trap.luau). The ones set up before stay.
        say("Drug labs only go in a trap house of yours. Buy one in TRAP, SPOTS: they are on your map (a house with a dollar sign).")
    elseif #kitchens >= 300 then
        say("No room for more drug labs.")
    else
        table.insert(kitchens, px)
        table.insert(kitchens, py)
        table.insert(kitchens, pz)
        in_kitchen, dirty = true, true
        k_mark_now = true
        save_kitchens()
        say("Drug lab set up (" .. (#kitchens // 3) .. " in all): it is on your map. Press Triangle on it to cook or stash.")
    end
end

-- Set 218 ("add stretching to the whole game in a realistic way"): the stash on you is as pure
-- as what went into it. `real`: how much of each drug's grams is the drug itself; what comes in
-- is pure unless it is cut ("drug_give" "<drug>=<n>|cut", from drug_cook.luau's Stretch list),
-- what goes out takes its share along. Nothing else in this file is told: each look compares
-- the grams with the last look's. drug_orders.luau and drug_cook.luau hear "drug_cut"
-- ("Cocaine=80,Crack=100,...", per cent).
local CUT = { real = {}, was = {}, add = {}, tell = {}, news = true }
function CUT.pct(i)
    local g = grams[i] or 0
    if g < 1 or CUT.real[i] == nil then
        return 100
    end
    return math.clamp(math.floor(CUT.real[i] * 100 / g + 0.5), 0, 100)
end
function CUT.step()
    for i, drug in DRUGS do
        local g, was = grams[i] or 0, CUT.was[i]
        if was == nil then
            local ok, v = pcall(CONFIG.sv_get, "real_" .. drug.name)
            CUT.real[i] = math.clamp(ok and tonumber(v) or g, 0, g)
            CUT.was[i], CUT.add[i] = g, CUT.add[i] or 0
        elseif g ~= was then
            if g > was then
                local part = math.min(g - was, CUT.add[i] or 0)
                CUT.add[i] = (CUT.add[i] or 0) - part
                CUT.real[i] += g - was - part
            else
                CUT.real[i] = was > 0 and CUT.real[i] * g / was or 0
            end
            CUT.real[i] = math.clamp(CUT.real[i], 0, g)
            CUT.was[i], CUT.news = g, true
            pcall(CONFIG.sv_set, "real_" .. drug.name, string.format("%.2f", CUT.real[i]))
            if CUT.tell[i] then
                CUT.tell[i] = nil
                say("Stretched: " .. amount(i, g) .. " on you now, about " .. CUT.pct(i) .. "% pure. The more it is cut, the more customers notice.")
            end
        end
    end
    if CUT.news or stash_news then
        CUT.news = false
        local parts = table.create(#DRUGS)
        for i, drug in DRUGS do
            parts[i] = drug.name .. "=" .. CUT.pct(i)
        end
        pcall(vise.events.emit, "drug_cut", table.concat(parts, ","))
    end
end

-- The kitchen's stash: grams of the picked drug go from you into it, or back out: `ask` of
-- them (the amount chosen in the menu), or all there is when no amount came with it.
local function move(store, ask)
    local i = selected
    local name = DRUGS[i].name
    local n = store and grams[i] or kept[i]
    if n < 1 then
        say(store and ("You have no " .. name .. " on you to stash.") or ("No " .. name .. " is stashed here."))
        return
    end
    if ask ~= nil and ask >= 1 and ask < n then
        n = math.floor(ask)
    end
    do      -- set 218: what is stashed keeps how pure it was
        local kk = kkey() .. "real_" .. name
        local okr, kr = pcall(CONFIG.sv_get, kk)
        kr = math.clamp(okr and tonumber(kr) or kept[i], 0, kept[i])
        if store then
            kr += n * CUT.pct(i) / 100
        else
            local part = kept[i] > 0 and kr * n / kept[i] or n
            kr -= part
            CUT.add[i] = (CUT.add[i] or 0) + (n - part)
        end
        pcall(CONFIG.sv_set, kk, string.format("%.2f", kr))
    end
    grams[i] += store and -n or n
    kept[i] += store and n or -n
    save_grams(i)
    pcall(CONFIG.sv_set, kkey() .. name, kept[i])
    dirty = true
    local ki = nearest_kitchen()       -- set 223: a story home's Cooker stashes too
    local w = house > 0 and "trap house: "
        or (ki > 0 and K_NAME[string.format("%.1f,%.1f", kitchens[ki], kitchens[ki + 1])] == "Cooker") and "Cooker: " or "drug lab: "
    if CONFIG.wt and CONFIG.wt.on then      -- FORK CHANGE (worktop): the panel shows the numbers
        vise.log(TAG .. (store and "stashed " or "took out ") .. amount(i, n) .. ": " .. kept[i] .. " there, " .. grams[i] .. " on you")
        return
    end
    say(store and ("Stashed " .. amount(i, n) .. " in the " .. w .. kept[i] .. " there now.")
        or ("Took " .. amount(i, n) .. " out of the " .. w .. grams[i] .. " on you."))
end

-- ---- Asking the helper plugin ----------------------------------------------------------
local function send(ped)
    vise.log(TAG .. "INV " .. op.kind .. " " .. string.format("%08x", op.hash) .. " " .. op.qty .. " " .. string.format(
        "%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x", string.byte(ped, 1, 16)) .. " " .. op.attempt
        -- The carried count, so the plugin takes from the stack you carry and not one stored elsewhere.
        .. " " .. op.before)
end

local function start(kind, hash, attempts, inv, ped, qty)
    op = { kind = kind, drug = selected, hash = hash, before = quantity(inv, hash), attempt = 0, attempts = attempts, wait = 30,
        qty = qty or 1, done = 0 }
    send(ped)
end

-- One ounce, or with `all` every ounce you carry of the drug: the whole stack in one go,
-- and one at a time if the game will not have that.
-- The ounces go first; the small ones (Molly) when you carry no ounce, or after them with `all`.
-- FORK CHANGE: a drug can have several such items (DRUGS' parts). The first one from number `from` on
-- that you carry: its number, the item, how many.
local function next_part(inv, drug, from)
    for k = from, #(drug.parts or {}) do
        local n = quantity(inv, drug.parts[k].hash)
        if n > 0 then
            return k, drug.parts[k], n
        end
    end
    return nil
end
local function break_down(inv, ped, all)
    local drug = DRUGS[selected]
    local n, k, part = quantity(inv, drug.hash), 0, nil
    if n < 1 then
        k, part, n = next_part(inv, drug, 1)
    end
    if n == nil or n < 1 then
        carried[selected] = 0
        say("You are not carrying any " .. (drug.from or drug.name) .. (drug.name == "MDMA" and " or Molly" or "") .. ".")
        return
    end
    start("R", part and part.hash or drug.hash, 3, inv, ped, all and math.min(1000, n) or 1)
    op.all, op.part, op.k = all, part, k
    anim_start()
end

local function pack(inv, ped)
    local drug = DRUGS[selected]
    if drug.pack_hash == nil then
        say(drug.name .. " has no smaller size to pack into.")
    elseif grams[selected] < 1 then
        say("No " .. drug.name .. " in the stash. Break some down first.")
    else
        -- Set 194 (a player's vise.log: he had broken down all he carried, the game had taken
        -- his empty Stash Bag away, and it refused the Coke Baggie nine times): with no Stash
        -- Bag on you, one is handed over first, as the Plug does with a deal.
        if quantity(inv, 0x8c703474) < 1 then
            vise.log(TAG .. "INV A 8c703474 1 " .. string.format("%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x",
                string.byte(ped, 1, 16)) .. " 0")
            vise.log(TAG .. "packing: no Stash Bag on you, one is handed over first")
        end
        start("A", drug.pack_hash, 9, inv, ped)
    end
end

-- Watches the carried count until the request shows, or asks again in the next variant.
-- (step, and the tick further down, are cut into small functions on purpose: a function's
-- size decides which kind of memory page it lands in, and a lone big one costs this script a
-- 32 KB page of its 1 MiB. mods/drug_dealer/offline-test/who.sh shows what costs what.)
-- The plugin has not done it yet: wait, ask again, in the end give up.
local function retry(ped)
    op.wait -= 1
    if op.wait > 0 then
        return
    end
    op.attempt += 1
    if op.attempt >= op.attempts and op.qty > 1 then
        -- The whole stack at once did not work: one ounce at a time from here on.
        op.single, op.qty, op.attempt, op.wait = true, 1, 0, 20
        send(ped)
    elseif op.attempt >= op.attempts then
        local done, quiet, kind = op.done, op.lose or op.back, op.kind
        op = nil
        if quiet then
            vise.log(TAG .. "a carried drug could not be taken away, or put back")
        else
            -- Set 194: key code 0x86 is down all the time while drug-inv.asi runs: then the
            -- plugin did ask, and it is the game that would not have it.
            local okp, alive = pcall(vise.input.is_key_down, 0x86)
            say(done > 0 and ("Stopped after " .. done .. ": the rest would not come out.")
                or okp and alive == true and (kind == "A" and "The game would not take the item. Buy anything from the Plug (he hands you a Stash Bag), keep it on you, and try again."
                    or "The game would not let go of it. Try again in a moment.")
                or "Nothing happened. Is bin\\plugins\\drug-inv.asi installed? (it loads when the game starts)")
        end
    else
        op.wait = 20
        send(ped)
    end
end

-- The ounces are done and you carry the small item too: on to those, as a request of their own.
local function small_next(inv, ped)
    local k, part, n = next_part(inv, DRUGS[op.drug], op.k + 1)
    if k == nil then
        op = nil
        return
    end
    op.hash, op.before, op.part, op.k, op.done = part.hash, n, part, k, 0
    op.attempt, op.wait, op.qty = 0, 30, op.single and 1 or math.min(1000, n)
    send(ped)
end

-- "Broke down 2 oz of Weed: 56 g of Weed in the stash."
local function broke(i)
    local drug = DRUGS[i]
    local what = op.part and (op.done == 1 and op.part.one or op.part.many) or drug.from
    if drug.name == "Purple Drank" then      -- set 168: a bottle is a pint; set 217: the game's bottle is 2 deuces
        what = (op.done == 1 and "bottle" or "bottles") .. " of Purple Drank"
    end
    return "Broke down " .. op.done .. " " .. (what or drug.name) .. ": " .. amount(i, grams[i])      -- (set 216: an item is no longer always an ounce)
        .. " in the stash."
end

-- Ounces have left your pockets: into the stash with them, and on to the rest if there is more.
local function took(now, ped, inv)
    local i = op.drug
    local n = op.before - now
    if op.rob then
        -- To the robbers; if you have looted them meanwhile, straight back to you.
        local list = robbed ~= nil and robbed.items or back
        if list ~= nil then
            table.insert(list, op.hash)
            table.insert(list, n)
        end
    end
    if not op.lose then
        grams[i] += (op.part and (op.part.per or CONFIG.grams_per_molly) or DRUGS[i].per or CONFIG.grams_per_ounce) * n
        save_grams(i)
        carried[i] = math.max(0, carried[i] - n)
    end
    dirty = true
    op.done += n
    if op.all and now > 0 and op.done < 5000 then
        -- More to go: the rest of the stack (or the next single ounce).
        op.before, op.wait, op.qty = now, 30, op.single and 1 or math.min(1000, now)
        send(ped)
        return
    end
    if not op.lose then
        say(broke(i))
    end
    if op.all and not op.lose then
        small_next(inv, ped)
    else
        op = nil
    end
end

local function step(inv, ped)
    local now = quantity(inv, op.hash)
    local i = op.drug
    local drug = DRUGS[i]
    if op.kind == "R" and now < op.before then
        took(now, ped, inv)
    elseif op.kind == "A" and now > op.before and op.back then
        op, dirty = nil, true
    elseif op.kind == "A" and now > op.before then
        grams[i] = math.max(0, grams[i] - 1)
        save_grams(i)
        op = nil
        say("Packed 1 g of " .. drug.name .. " into a " .. drug.pack .. ": " .. grams[i] .. " g left.")
    else
        retry(ped)
    end
end

-- After you were killed or arrested: takes the next kind of drug you still carry away, the
-- whole stack through the helper plugin, as breaking down does but with nothing to show for it.
local function lose_next(inv, ped)
    while lost <= #DRUGS + #EXTRA do
        local hash = lost <= #DRUGS and DRUGS[lost].hash or EXTRA[lost - #DRUGS]
        lost += 1
        local n = quantity(inv, hash)
        if n > 0 then
            start("R", hash, 3, inv, ped, math.min(1000, n))
            op.all, op.lose, op.rob = true, true, rob_lose
            return
        end
    end
    lost = 0
end

-- ---- Robbed (helper plugin 0.16.0) -------------------------------------------------------
-- The plugin holds one key code down: 0x94 they have robbed you, 0x8B they are dead, 0x8C you
-- are at a body, 0x89 they got away or you left the bodies; and 0x8A always, when it is a
-- plugin that does this (an older one robs you of the order's drugs only: drug_orders.luau).
-- Robbers take everything: the stash at once, what you carry kind by kind as a death does.
-- It is all theirs until you stand at a body: then the stash is back at once, and what you
-- carried comes back item by item. Dying meanwhile, or their getting away, loses it for good.
local function key(vk)
    local ok, now = pcall(vise.input.is_key_down, vk)
    return ok and now == true
end

-- Set 218 ("once i get robbed i cant get the money back"): the plugin takes half the cash you
-- carry and looting gave back the drugs only. What you carried is looked at every second
-- (`seen`: the last few looks); four seconds after a robbery the look says what went (`took`),
-- and looting a robber pays that back into your wallet ("drug_aside", drug_dropoff.luau).
local ROB_CASH = { seen = {}, before = 0, took = 0, check = nil }
function ROB_CASH.look(inv)
    local R = ROB_CASH
    local now = quantity(inv, 0x7c407083)
    if R.check ~= nil then
        if tick >= R.check then
            R.took, R.check = math.max(0, R.before - now), nil
            vise.log(TAG .. "robbed: $" .. R.took .. " of your cash went ($" .. R.before .. " before, $" .. now .. " now)")
        end
    elseif robbed == nil then
        table.insert(R.seen, now)
        if #R.seen > 4 then
            table.remove(R.seen, 1)
        end
    end
end

local function rob_take()
    ROB_CASH.before, ROB_CASH.took, ROB_CASH.check = math.max(0, table.unpack(ROB_CASH.seen)), 0, tick + 120
    robbed = { items = {}, pct = {} }
    for i = 1, #DRUGS do
        robbed[i] = grams[i]
        robbed.pct[i] = CUT.pct(i)      -- set 218: what comes back is as cut as it was
        if grams[i] > 0 then
            grams[i] = 0
            save_grams(i)
        end
    end
    lost, rob_lose, dirty = 1, true, true
    vise.log(TAG .. "robbed: the stash is emptied, what you carry follows")
end

local function rob_back()
    local parts = {}
    for i = 1, #DRUGS do
        if robbed[i] > 0 then
            CUT.add[i] = (CUT.add[i] or 0) + robbed[i] * (100 - (robbed.pct and robbed.pct[i] or 100)) / 100
            grams[i] += robbed[i]
            save_grams(i)
            table.insert(parts, amount(i, robbed[i]))
        end
    end
    back = robbed.items
    robbed, lost, dirty = nil, 0, true
    local some = #back > 0 and "what you carried" or nil
    local money = ""      -- set 218: the cash they took comes back too
    if ROB_CASH.took > 0 then
        pcall(vise.events.emit, "drug_aside", tostring(ROB_CASH.took))
        money = " Your $" .. ROB_CASH.took .. " is back in your wallet."
        ROB_CASH.took = 0
    end
    if #parts > 0 then
        say("You took your drugs back: " .. table.concat(parts, ", ") .. (some and (", and " .. some) or "") .. "." .. money)
    elseif money ~= "" then
        say((some and "You took back what you carried." or "You took your money back.") .. money)
    else
        say(some and "You took back what you carried." or "The body had nothing of yours: you had no drugs on you.")
    end
end

local function rob_look()
    local now = key(0x94) and 0x94 or key(0x8C) and 0x8C or key(0x8B) and 0x8B or key(0x89) and 0x89 or 0
    if now == rob_key then
        return
    end
    rob_key = now
    if now == 0x94 then
        if robbed == nil and key(0x8A) then
            rob_take()
        end
    elseif robbed == nil then
        return
    elseif now == 0x8B then
        say("Down. Loot him (dead or knocked out) to take your drugs back.")
    elseif now == 0x8C then
        rob_back()
    elseif now == 0x89 then
        robbed = nil
        ROB_CASH.took, ROB_CASH.check = 0, nil
        say("Your drugs and the cash are gone: the robbers got away with them, or you left them on the bodies.")
    end
end

-- The next carried item on its way back to you.
local function back_next(inv, ped)
    local n = table.remove(back)
    local hash = table.remove(back)
    if hash == nil or n == nil then
        back = nil
        return
    end
    start("A", hash, 9, inv, ped, math.min(1000, n))
    op.back = true
end

-- ---- The breaking-down animation -----------------------------------------------------------
-- The game plays an animation on a ped through TASK::PLAY_ENTITY_SCRIPTED_ANIM, with a block of
-- settings: dictionary and clip hash at 0x08 and 0x0C, phase, rate and weight at 0x10, 0x14 and
-- 0x18, blend in and out (seconds) at 0x20 and 0x24, time to play at 0x28 (-1: until stopped),
-- flags at 0x38 (1: looping). The dictionary has to be loaded first. It runs until the
-- breaking down is done, CONFIG.break_anim[3] seconds at least, twenty at most.
local function anim_stop(ped)
    local a = CONFIG.break_anim
    anim_at, anim_on = 0, false
    pcall(N, "TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", ped, a[1], a[2], -4.0)
    pcall(N, "STREAMING::REMOVE_ANIM_DICT", "u32->", a[1])
end

local function anim_play(ped)
    local a = CONFIG.break_anim
    local p = buffer.create(0x90)
    buffer.writeu32(p, 0x08, a[1])
    buffer.writeu32(p, 0x0C, a[2])
    buffer.writef32(p, 0x14, 1.0)
    buffer.writef32(p, 0x18, 1.0)
    buffer.writef32(p, 0x20, 0.25)
    buffer.writef32(p, 0x24, 0.25)
    buffer.writei32(p, 0x28, -1)
    buffer.writeu32(p, 0x38, 1)
    anim_on = pcall(N, "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", ped, p)
    if not anim_on then
        anim_at = 0
    end
end

local function anim_step(ped)
    local a = CONFIG.break_anim
    local age = tick - anim_at
    if not anim_on then
        local ok, there = pcall(N, "STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", a[1])
        if ok and there == true then
            anim_play(ped)
        elseif age > 130 then
            anim_at = 0     -- the game does not have it, or would not load it
        end
    elseif age > 860 or (age > a[3] * 43 and (op == nil or op.kind ~= "R" or op.lose)) then
        anim_stop(ped)
    end
end

function anim_start()
    local a = CONFIG.break_anim
    if type(a) == "table" and anim_at == 0 and pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", a[1]) then
        anim_at, anim_on = tick, false
    end
end

-- ---- The game's own list menu ----------------------------------------------------------
-- The kitchen's menu and the Plug's are the game's vertical list (the kind a fridge opens),
-- through VISE's scripts\lib\list_menu_helpers.luau. drug_menu.luau asks for one ("drug_list":
-- "2" the kitchen's, "3" the Plug's) once this script has said it can ("drug_lists": "1"). It is
-- told "o" when one is open and "c" when it has closed, and "2" or "3" when the game would not
-- show it: drug_menu.luau then draws its own.
--   the kitchen   what to do, then which drug, then for the stash how much
--   the Plug      what he sells, and a last row: one at a time, or CONFIG.bulk
-- A (Cross) picks, B (Circle) goes back; on a keyboard I and K move, U picks, O goes back. A
-- row with nothing to do is grey. A row's words never change (VISE keeps every row it was ever
-- given): what you have and what it came to is in the messages.
local lib_ok, ListMenu = pcall(require, "list_menu_helpers")
local lists = CONFIG.game_lists == true and lib_ok and type(ListMenu) == "table"
if not lists then
    -- Set 209: said, so a drawn menu on someone's screen can be traced in their vise.log.
    vise.log(TAG .. "list: the game's own list menu is not used ("
        .. (CONFIG.game_lists ~= true and "game_lists is off in this file"
            or "VISE's scripts\\lib\\list_menu_helpers.luau did not load: " .. string.sub(tostring(ListMenu), 1, 140))
        .. "): the kitchen's and the Plug's menus are drawn instead")
end
local l_kind, l_level = 0, 1     -- what is open (0 nothing, 2 the kitchen's, 3 the Plug's), how deep
local l_mode, l_drug = 1, 1      -- the kitchen: what to do (a row of ACTS), and to which drug
local l_many = false             -- the Plug: CONFIG.bulk at a time
local l_ask = 0                  -- drug_menu.luau asked for this one
local l_keys = { false, false, false, false }
local plug_near = false
local s_name, s_price, s_left, s_count = {}, {}, {}, 0     -- what the Plug has ("S|...")
-- Set 209 ("thats not even the right looking menu"): the game's list holds 12 rows, and with
-- Crack (set 206) the Plug's had 13: twelve drugs and the "one at a time" row. The game's list
-- refused it, so everyone got the drawn menu at every Plug. His drugs now come in pages when
-- they do not fit: half on each, then "More drugs" (the next page, round again), then the
-- "one at a time" row. `at`: the page showing.
-- Set 210 (fronting, drug_plug.luau's "F|..."): `can`: the row "Paying cash" / "Taking it on
-- the front" is there (`front`: which it says); `pay`: you owe the plug you stand with, so
-- "Pay back what you owe" is there; `news`: the rows changed while the list is up.
local S_PAGE = { at = 1, can = false, pay = false, front = false, news = false }
-- The rows after the drugs: the "one at a time" row, and fronting's.
function S_PAGE.extras()
    return 1 + (S_PAGE.can and 1 or 0) + (S_PAGE.pay and 1 or 0)
end
-- The page showing: the stock row before its first, how many it has, whether there are pages
-- at all, and how many.
function S_PAGE.span()
    local fit = 12 - S_PAGE.extras()
    if s_count <= fit then
        return 0, s_count, false, 1
    end
    local pages = math.ceil(s_count / (fit - 1))
    local per = math.ceil(s_count / pages)
    S_PAGE.at = math.clamp(S_PAGE.at, 1, pages)
    local first = (S_PAGE.at - 1) * per
    return first, math.min(per, s_count - first), true, pages
end
-- What a row is: "drug" and its place in the stock, "more", "bulk", "front" or "pay".
function S_PAGE.what(row)
    local first, n, paged = S_PAGE.span()
    if row <= n then
        return "drug", first + row
    end
    local k = row - n - (paged and 1 or 0)
    if paged and k == 0 then
        return "more"
    elseif k == 1 then
        return "bulk"
    elseif k == 2 and S_PAGE.can then
        return "front"
    end
    return "pay"
end
-- Set 128: "Cook" (the row before the last) is for a trap house's stove: drug_cook.luau's menu.
local ACTS = { "Break down one", "Break down all of it", "Pack one gram", "Stash in the drug lab",
    "Take out of the drug lab", "Cook", "Remove this drug lab" }
local VERBS = { "k|break|", "k|all|", "k|pack|" }
-- Set 151 ("the cook option should be at the top of the stoves list"): the rows as shown, by their
-- place in ACTS (whose numbers the rest of the list goes by).
-- Set 218 ("allow stretching on the cooker and drug lab"): row 9 (not in ACTS), at both, opens
-- drug_cook.luau's Stretch list.
local ACT_ALL = { 6, 9, 1, 2, 3, 4, 5, 7 }
-- Set 176p ("in those cookers you can only break down drugs not cook"): at a story home's cooker
-- (named "Cooker", K_NAME) the list has the break-down rows only.
-- Set 176s ("the cooker prompt is kind of far from the cooker"): a home's kitchen is one model and
-- its lab stood at the model's middle; row 8 (not in ACTS) moves it to where you stand.
-- Set 223 ("the cooker no longer has the option to stash"): rows 4 and 5, the kitchens' stash, are
-- on a Cooker's list again (its words say "Cooker" there: l_words).
local ACT_COOKER = { 1, 2, 3, 4, 5, 9, 8 }
local ACT_MOVE = "Move this Cooker to where you stand"
local stove_drop          -- (further down)
-- Set 176s: the Cooker you are at goes to where you stand, a little in front of you at worktop
-- height; drug_trap.luau is told, so it does not put one back at the old place.
local function cooker_move()
    local i = nearest_kitchen()
    if i == 0 then
        return
    end
    local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    local okh, h = pcall(N, "ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    local a = math.rad((okh and type(h) == "number") and h or 0)
    local x, y, z = px - math.sin(a) * 0.45, py + math.cos(a) * 0.45, pz - 0.1
    local old = string.format("%.1f,%.1f", kitchens[i], kitchens[i + 1])
    pcall(vise.events.emit, "drug_home_moved", string.format("%.2f|%.2f|%.2f|%.2f|%.2f", kitchens[i], kitchens[i + 1], x, y, z))
    kitchens[i], kitchens[i + 1], kitchens[i + 2] = x, y, z
    K_NAME[old] = nil
    K_NAME[string.format("%.1f,%.1f", x, y)] = "Cooker"
    k_name_save()
    save_kitchens()
    dirty, k_mark_now = true, true
    if stove_drop then
        stove_drop()
    end
    say("The Cooker is here now.")
end
local function at_cooker()
    local i = nearest_kitchen()
    return i > 0 and K_NAME[string.format("%.1f,%.1f", kitchens[i], kitchens[i + 1])] == "Cooker"
end
local function act_order()
    return at_cooker() and ACT_COOKER or ACT_ALL
end
local function act_shown(a)
    return table.find(act_order(), a) or 1
end
local SIZES = { 1, 5, 10, 25, 50, 100 }
-- Set 47: the admin menu (l_kind 4): its rows, what is given, and what each row tells drug_orders.
-- Set 135 ("add an admin command to give myself cooking items"): the first row's list of drugs
-- ends with "Cooking items" (the game's list holds 12 rows: the drugs are 11), which
-- drug_cook.luau hears as "drug_admin" "kit".
local ADMIN = { rows = { "Admin: give me drugs, cook items", "Admin: next order a stick-up", "Admin: next order rival gang",
    "Admin: next order with guards", "Admin: next order normal", "Admin: customer text now",
    "Admin: dealer level up", "Admin: dealer level down",
    "Admin: heat +25", "Admin: heat to 0", "Admin: add a customer", "Admin: next customer undercover" },
    send = { false, "rob", "gang", "crew", "none", "text", "lvl|1", "lvl|-1", "heat|25", "heat|0", "add", "cop" }, give = { 7, 28, 100, 448, 1000 } }

pcall(vise.events.on, "drug_list", function(text)
    l_ask = tonumber(string.sub(tostring(text), 1, 1)) or 0
    if l_ask == 6 then      -- set 78: the crew's menu, rows from drug_plug.luau ("6|row|row|...")
        ADMIN.crew = string.split(string.sub(text, 3), "|")
    elseif l_ask == 7 then
        -- Set 128: a list of drug_cook.luau's: "7|row|row|..." (a row starting "~" is grey),
        -- "7@<row>|..." with the row to stand on, "7x" takes it away. A pick goes back as
        -- "drug_cook" "pick|<row>", O / B as "back". Set 133: "7!..." stays up away from a
        -- kitchen (the Cook's supplies, at his van).
        local any, at, rows = string.match(text, "^7(!?)@?(%d*)|(.+)$")
        ADMIN.cook, ADMIN.cook_at, ADMIN.cook_any = rows and string.split(rows, "|") or nil, tonumber(at) or 1, any == "!"
        if rows and CONFIG.wt then      -- FORK CHANGE (worktop): the cook's next list came, so B did not leave his lists
            CONFIG.wt.re = nil
        end
    end
end)
-- Set 128: what drug_cook.luau made or used goes into or out of the stash on you
-- ("<drug>=<grams, or -grams>"), and its cook plays the kitchen's animation.
pcall(vise.events.on, "drug_give", function(text)
    local name, n, how = string.match(tostring(text), "^(.-)=(-?%d+)(.*)$")
    for i, drug in DRUGS do
        if drug.name == name and tonumber(n) ~= nil then
            if how == "|cut" and tonumber(n) > 0 then      -- set 218: cut, not the drug
                CUT.add[i] = (CUT.add[i] or 0) + tonumber(n)
                CUT.tell[i] = true
            end
            grams[i] = math.max(0, grams[i] + tonumber(n))
            save_grams(i)
            dirty, stash_news = true, true
        end
    end
end)
pcall(vise.events.on, "drug_anim", function()
    anim_start()
end)
pcall(vise.events.on, "drug_state", function(text)
    if type(text) ~= "string" then
        return
    end
    local kind = string.sub(text, 1, 2)
    if kind == "P|" then
        plug_near = string.sub(text, 5, 5) == "1"
    elseif kind == "D|" then
        HEAT.duty = string.sub(text, 3, 3) == "1"
    elseif kind == "U|" then        -- FORK CHANGE: posted up or not (drug_orders.luau)
        HEAT.posted = string.sub(text, 3, 3) == "1"
    elseif kind == "F|" then        -- set 210: fronting
        local on, owed, here = string.match(text, "^F|(%d)|(%d+)|(%d)")
        local can, pay = on == "1", here == "1" and (tonumber(owed) or 0) > 0
        if can ~= S_PAGE.can or pay ~= S_PAGE.pay then
            S_PAGE.can, S_PAGE.pay, S_PAGE.news = can, pay, true
        end
    elseif kind == "S|" then
        s_count = 0
        for name, price, left in string.gmatch(text, "([^:,|]+):(%d+):(%d+)") do
            s_count += 1
            s_name[s_count], s_price[s_count], s_left[s_count] = name, tonumber(price), tonumber(left)
        end
    end
end)

local function l_tell(s)
    pcall(vise.events.emit, "drug_lists", s)
end

-- How many rows the list has, as it stands.
local function l_count()
    if l_kind == 7 then
        return #ADMIN.cook
    elseif l_kind == 6 then
        return #ADMIN.crew
    elseif l_kind == 3 then
        local _, n, paged = S_PAGE.span()
        return n + (paged and 1 or 0) + S_PAGE.extras()
    elseif l_kind == 4 then
        return l_level == 1 and #ADMIN.rows or l_level == 2 and #DRUGS + 1 or #ADMIN.give
    elseif l_level == 1 then
        return #act_order()
    end
    return l_level == 2 and #DRUGS or #SIZES + 1
end

-- What there is of the drug that is being stashed or taken out.
local function l_max()
    return l_mode == 4 and grams[l_drug] or kept[l_drug]
end

-- Is there something to do on this row right now?
local function l_can(row)
    if l_kind == 7 then
        return string.sub(ADMIN.cook[row] or "~", 1, 1) ~= "~"
    elseif l_kind == 2 and l_level == 1 then
        return true     -- (set 129: "Cook" opens at any stove; its recipes want a trap house)
    elseif l_kind == 3 then
        local what, i = S_PAGE.what(row)
        return what ~= "drug" or (s_left[i] or 0) > 0
    elseif l_level == 1 or l_kind == 4 then
        return true
    elseif l_level == 3 then
        return l_max() >= (SIZES[row] or 1)
    elseif l_mode <= 2 then
        return carried[row] > 0
    elseif l_mode == 3 then
        return DRUGS[row].pack_hash ~= nil and grams[row] > 0
    end
    return (l_mode == 4 and grams[row] or kept[row]) > 0
end

local function l_words(row)
    if l_kind == 3 then
        local what, i = S_PAGE.what(row)
        if what == "drug" then
            return s_name[i] .. " $" .. s_price[i]
        elseif what == "more" then
            return "More drugs"
        elseif what == "front" then
            return S_PAGE.front and "Taking it on the front" or "Paying cash"
        elseif what == "pay" then
            return "Pay back what you owe"
        end
        return l_many and ("Buying " .. CONFIG.bulk .. " at a time") or "Buying one at a time"
    elseif l_kind == 4 then
        return l_level == 1 and ADMIN.rows[row] or l_level == 2 and (DRUGS[row] and DRUGS[row].name or "Cooking items")
            or ("Give " .. ADMIN.give[row] .. (DRUGS[l_drug].each and "" or " g"))
    elseif l_kind == 6 then
        return ADMIN.crew[row]
    elseif l_kind == 7 then
        return (string.gsub(ADMIN.cook[row], "^~", ""))
    elseif l_level == 1 then
        local a = act_order()[row] or row
        if (a == 4 or a == 5) and at_cooker() then      -- set 223
            return a == 4 and "Stash in the Cooker" or "Take out of the Cooker"
        end
        return ACTS[a] or (a == 9 and "Stretch your product" or ACT_MOVE)
    elseif l_level == 2 then
        return DRUGS[row].name
    end
    return SIZES[row] ~= nil and tostring(SIZES[row]) or "All of it"
end

-- Set 184 ("the lists ... keep showing the same row twice"): new rows went up on the tick the
-- old list was taken away (a level deeper or back, a pick, drug_cook.luau sending its rows
-- again), at times several times running; the game empties its list later than it is told
-- to, so old rows and new stood together. Now the same rows are never put up again (only the
-- highlight moves), and new rows go up `list_rebuild` ticks after the list was taken away.
local l_shown = nil          -- the words of the rows up now ("\n" between them), nil = none
local l_closed_at = -1000    -- the tick the game's list was last taken away
local l_later = nil          -- rows waiting to go up: the row to stand on
local function l_close()
    if l_shown ~= nil or ListMenu.is_open() then
        l_closed_at = tick
    end
    l_shown = nil
    pcall(ListMenu.close)
end

-- Takes the list away.
local function l_end()
    l_later = nil
    if l_kind ~= 0 then
        l_kind = 0
        l_close()
        l_tell("c")
    end
end

-- Shows the list as it stands, on row `at`. The game will not: drug_menu.luau draws the menu,
-- now and from here on.
-- Set 81 ("when I select something it does something completely different this is for all
-- lists"): the row used to be followed through the helper, and its count and the game's own
-- highlight drifted apart (a quick second press, a held one, the d-pad press that opens the
-- admin list). Now the buttons are read here (a key, the pad's code, the game's control: each
-- as held or not, so a press counts once), the row is L.at, the game's highlight is PUT on it
-- 2, 7 and 15 ticks after a press, and A picks L.at only once the d-pad has been still for 3.
-- L.q ticks since button 1-4 (up, down, A, B) was last down; nav the same for the d-pad.
local L = { at = 1, q = { 0, 0, 0, 0 }, t = {}, said = 0, nav = 0, idle = 0, pend = false, pad = { 0xCB, 0xCC, 0xC3, 0xC4 },
    c = { vise.joaat("INPUT_GAME_MENU_UP"), vise.joaat("INPUT_GAME_MENU_DOWN"), vise.joaat("INPUT_GAME_MENU_ACCEPT"),
        vise.joaat("INPUT_GAME_MENU_CANCEL") } }
local l_fresh     -- (further down)
-- Set 189s (still "words from the list before" after 189r): each set of row words now gets a
-- label of its own from VISE (vise.gameui.text_key, checked in the game: "text=ready", the game
-- has the key's label), kept for as long as the script runs; the borrowed pool labels, which the
-- game read with a previous list's words, are no longer used for rows. Falls back to them if
-- VISE gives no key.
local row_keys = {}
local function row_key(w)
    local k = row_keys[w]
    if k ~= nil then
        return k or nil
    end
    local g = (vise :: any).gameui
    local ok, h = false, nil
    if type(g) == "table" and type(g.text_key) == "function" then
        ok, h = pcall(g.text_key, w)
    end
    if ok and type(h) == "number" and h > 0 and h < 4294967296 and h == math.floor(h) then
        row_keys[w] = h
        return h
    end
    row_keys[w] = false
    vise.log(TAG .. "list: VISE gave no text key for a row (" .. tostring(h) .. "): its words go on a borrowed label")
    return nil
end
local function row_keys_release()
    local g = (vise :: any).gameui
    if type(g) == "table" and type(g.text_key_release) == "function" then
        for _, k in row_keys do
            if k then
                pcall(g.text_key_release, k)
            end
        end
    end
    table.clear(row_keys)
end
local function l_rows()
    local n = l_count()
    local rows, words = table.create(n), table.create(n)
    for row = 1, n do
        words[row] = l_words(row)
        rows[row] = { text = row_key(words[row]) or words[row], enabled = l_can(row) }
    end
    return rows, table.concat(words, "\n"), n
end
-- Set 189q ("the lists still show duplicates"): what the game's own list holds, read back 3 and
-- 20 ticks after each build: _GET_IS_UI_LIST_MENU_ITEM_ENABLED at index 0..n+14 (row r is at
-- r + 2, so more true indexes than rows = old rows still in the game's list).
local l_probe = { at = {}, n = 0, words = "" }
-- Set 189r (the user: the rows show "words from the list before"): the game took each row's
-- words from its label before the new words had landed on it (a label keeps the last list's
-- words for a moment). Now 2 and 8 ticks after a list goes up, each row's words are put on its
-- label again, made into a new text, and the row is given that text
-- (HUD::_UPDATE_LIST_MENU_ITEM_TEXT(text, row - 1), read from the exe: arg 1 the text, arg 2 the row).
local l_fix = { at = {}, words = {}, shown = nil }
local key_probed = false
local function l_key_probe()
    if key_probed or tick < 40 then
        return
    end
    key_probed = true
    local g = (vise :: any).gameui
    if type(g) ~= "table" then
        vise.log(TAG .. "text keys: vise.gameui is " .. type(g))
        return
    end
    local ok, st = pcall(function() return g.status() end)
    vise.log(TAG .. "text keys: text_key " .. type(g.text_key) .. ", release " .. type(g.text_key_release)
        .. ", status " .. string.sub(tostring(ok and st or "?"), 1, 180))
    if type(g.text_key) == "function" then
        local okk, h, err = pcall(g.text_key, "Probe words")
        vise.log(TAG .. "text keys: a key for 'Probe words' = " .. tostring(h) .. " " .. tostring(err))
        local okd, ex = pcall(vise.native.call, "HUD::DOES_TEXT_LABEL_EXIST", "u32->b", h)
        vise.log(TAG .. "text keys: the game has that label " .. tostring(ex))
        if okk and type(h) == "number" and type(g.text_key_release) == "function" then
            pcall(g.text_key_release, h)
        end
    end
end

local function l_fix_step()     -- (189r; not called since 189s)
    local due = false
    for i, t in l_fix.at do
        if t == tick then
            due = true
            l_fix.at[i] = -1
        end
    end
    if not due or not ListMenu.is_open() or l_shown ~= l_fix.shown then
        return
    end
    local N = vise.native.call
    local fixed = 0
    for row, w in l_fix.words do
        local name = ListMenu.LABEL_POOL[row]
        if type(name) == "string" and w ~= "" then
            local label = vise.joaat(name)
            local buf = buffer.create(#w + 1)
            buffer.writestring(buf, 0, w)
            local oks, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", label, buf)
            if oks and set == true then
                local okt, text = pcall(N, "HUD::_CREATE_LOCALIZED_TEXT", "i32,u32,u64->u64", 0, label, 0)
                if okt and type(text) == "string" and text ~= "0x0000000000000000" then
                    if pcall(N, "HUD::_UPDATE_LIST_MENU_ITEM_TEXT", "u64,i32->", text, row - 1) then
                        fixed += 1
                    end
                end
            end
        end
    end
    vise.log(TAG .. "list: " .. fixed .. " of " .. #l_fix.words .. " rows given their words again")
end

local function l_probe_step()
    local due = false
    for i, t in l_probe.at do
        if t == tick then
            due = true
            l_probe.at[i] = -1
        end
    end
    if not due then
        return
    end
    local marks = table.create(l_probe.n + 15)
    local on = 0
    for k = 0, l_probe.n + 14 do
        local ok, v = pcall(vise.native.call, "HUD::_GET_IS_UI_LIST_MENU_ITEM_ENABLED", "i32->b", k)
        marks[k + 1] = not ok and "e" or v == true and "1" or "0"
        if ok and v == true then
            on += 1
        end
    end
    vise.log(TAG .. "list check: " .. l_probe.n .. " rows put up, the game says " .. table.concat(marks)
        .. " (" .. on .. " on), open " .. tostring(ListMenu.is_open()) .. ", first row " .. string.sub(l_probe.words, 1, 40))
    if not l_probe.said then       -- the rows' words, once a build
        l_probe.said = true
        local r = 0
        for w in string.gmatch(l_probe.words .. "\n", "([^\n]*)\n") do
            r += 1
            vise.log(TAG .. "list check: row " .. r .. " = " .. string.sub(w, 1, 120))
        end
    end
end

local function l_build(at)
    local rows, words, n = l_rows()
    l_probe.at, l_probe.n, l_probe.words, l_probe.said = { tick + 3, tick + 20 }, n, words, false
    l_fix.at, l_fix.shown = { tick + 2, tick + 8 }, words
    l_fix.words = table.create(n)
    for row = 1, n do
        l_fix.words[row] = type(rows[row].text) == "string" and rows[row].text or ""
    end
    L.at = math.clamp(at, 1, math.max(1, n))
    L.idle, L.pend = 0, false
    local ok, shown, why = pcall(ListMenu.open, rows, { highlight = L.at, stay_open = true })
    if ok and shown == true then
        l_shown = words
        return true
    end
    vise.log(TAG .. "the game's list menu did not open (" .. tostring(ok and why or shown) .. "): the menus are drawn instead")
    local kind = l_kind
    l_kind, lists = 0, false
    l_close()
    l_tell(tostring(kind))
    return false
end
local function l_show(at)
    local _, words, n = l_rows()
    if l_later == nil and l_shown == words and ListMenu.is_open() then
        L.at = math.clamp(at, 1, math.max(1, n))      -- the same rows: only the highlight moves
        L.idle, L.pend = 0, false
        pcall(vise.native.call, "HUD::_SET_ENTITY_LIST_MENU_HIGHLIGHT", "i32->", L.at - 1)
        l_fresh()
        return true
    end
    if l_later ~= nil or ListMenu.is_open() or tick - l_closed_at < CONFIG.list_rebuild then
        if ListMenu.is_open() then
            l_close()
        end
        l_later = at      -- l_step puts them up once the game's list has gone
        L.at = math.clamp(at, 1, math.max(1, n))
        L.idle, L.pend = 0, false
        return true
    end
    return l_build(at)
end

-- Rows go grey and white again as what you have changes.
function l_fresh()
    for row = 1, l_count() do
        local on = l_can(row)
        if on ~= ListMenu.is_enabled(row) then
            ListMenu.set_enabled(row, on)
        end
    end
end

-- The first row with something to do.
local function l_first()
    for row = 1, l_count() do
        if l_can(row) then
            return row
        end
    end
    return 1
end

-- The kitchen, a drug was picked. Breaking down and packing go the way the menu's commands do
-- (a grey row too: that says what is missing); the stash asks how much next.
local function l_drug_pick(row)
    selected = row
    if l_mode <= 3 then
        want = VERBS[l_mode] .. row
    elseif not l_can(row) then
        move(l_mode == 4, nil)
    else
        l_drug, l_level = row, 3
        say(l_mode == 4 and ("You have " .. amount(row, grams[row]) .. " on you. How much goes " .. (l_kind == 5 and "to the corner?" or "into the stash?"))
            or (amount(row, kept[row]) .. " stashed here. How much do you take out?"))
        l_show(1)
    end
end

-- The kitchen, an amount was picked.
local function l_size_pick(row, grey)
    selected = l_drug
    if grey then
        say("There is only " .. amount(l_drug, l_max()) .. (l_mode == 4 and " on you." or " in the stash here."))
        return
    end
    if l_kind == 5 then     -- set 71: to the corner's crew
        local n = math.min(SIZES[row] or grams[l_drug], grams[l_drug])
        grams[l_drug] -= n
        save_grams(l_drug)
        dirty = true
        pcall(vise.events.emit, "drug_corner", DRUGS[l_drug].name .. "=" .. n)
    else
        move(l_mode == 4, SIZES[row])
    end
    if l_max() < 1 then
        l_level = 2
        l_show(l_drug)
    end
end

-- ---- The police (sets 61, 62) ---------------------------------------------------------------
-- "police and heat should be a big part of the mod" / "use the games police". Set 61 asked
-- the game from the admin menu for stars and to clear them: in the game it took both, and
-- its own crimes showed in the same numbers ("all worked"). What is left of that probe is the
-- sight test, for the next step (undercover police, stop and search): for a minute and a half
-- the log says what the game reports about you and the police ("police probe: ...").
local LAW = { ask = nil, till = 0, last = "" }
local function law_read(ped)
    local function g(name, sig, ...)
        local ok, v = pcall(N, name, sig, ped, ...)
        return ok and (type(v) == "number" and v % 1 ~= 0 and string.format("%.0f", v) or tostring(v)) or "?"
    end
    return "stars " .. g("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32") .. ", score " .. g("LAW::GET_WANTED_SCORE", "h->i32")
        .. ", police aware of you " .. g("LAW::_ARE_ANY_LAW_PEDS_AWARE_OF_PED", "h->b")
        .. ", witnesses " .. g("LAW::ARE_WITNESSES_ACTIVE", "h->b") .. ", lost you " .. g("LAW::_HAS_LAW_LOST_TRACK_OF_PED", "h->b")
        .. ", seconds since the police saw you " .. g("LAW::_GET_TIME_SINCE_LAST_SEEN_BY_LAW", "h,i32,b->f32", 0, false)
end
local function law_step(ped)
    if LAW.ask ~= nil then
        LAW.ask, LAW.till, LAW.last = nil, tick + 5400, ""
        say("Admin: police sight test: stand where an officer can see you, then go out of sight. The log takes notes for 90 seconds.")
    end
    if tick < LAW.till and tick % 60 == 7 then
        local r = law_read(ped)
        if r ~= LAW.last then
            LAW.last = r
            vise.log(TAG .. "police probe: " .. r)
        end
    end
end

-- ---- Heat (set 62: the meter) ---------------------------------------------------------------
-- One number, 0 to 100, kept between sessions. Up: every sale, by its weight, more on a corner
-- you have just dealt on, double while the police are on to you; and while you are wanted.
-- Down: time (not for a minute after a sale, not while wanted), twice as fast off duty; an
-- arrest or your death. From WARM up a sale may be called in: some seconds later the game's own
-- wanted stars are on you (PLAYER::SET_PLAYER_WANTED_LEVEL, never downwards), and its police
-- do the rest. The screens are told "H|<heat>|<1-4>|<COLD, WARM, HOT, BURNING>".
local HEAT_NAME = { "COLD", "WARM", "HOT", "BURNING" }
local HEAT_SAY = { "Heat: back to COLD.", "Heat: WARM. People have noticed you: a deal can get called in to the police.",
    "Heat: HOT. The police are looking for a dealer like you. Move around or lie low.",
    "Heat: BURNING. Any deal can bring the police down on you. Stop dealing and let it cool." }
local function heat_tier(v)
    return v >= 75 and 4 or v >= 50 and 3 or v >= 25 and 2 or 1
end
if type(CONFIG.heat) == "table" and CONFIG.heat.enabled then
    local ok, v = pcall(CONFIG.sv_get, "heat")
    HEAT.v = math.clamp(tonumber(ok and v or 0) or 0, 0, 100)
    HEAT.tier, HEAT.on = heat_tier(HEAT.v), true
    ok, v = pcall(CONFIG.sv_get, "lawyer")
    HEAT.lawyer = ok and v == 1
end
local function heat_add(n, why)
    HEAT.v = math.clamp(HEAT.v + n, 0, 100)
    vise.log(TAG .. string.format("heat: %+d (%s): now %d", n, why, math.floor(HEAT.v + 0.5)))
end
-- Set 68, from drug_plug.luau (kitchen raids, the lawyer, corners): "add|<heat>|<why>";
-- "raid|<stars>|<why>": what is stashed in the kitchen is seized, and with stars (you were
-- there) the game's police are called; "lawyer|1|": paid, for your next arrest.
pcall(vise.events.on, "drug_heat", function(text)
    local what, n, why = string.match(tostring(text), "^(%a+)|(-?%d+)|(.*)$")
    n = tonumber(n)
    if what == "add" then
        heat_add(n, why)
    elseif what == "raid" then
        for i = 1, #DRUGS do     -- the kitchens' stash; a trap house's is left
            if house < 1 then
                kept[i] = 0
            end
            pcall(CONFIG.sv_set, "kept_" .. DRUGS[i].name, 0)
        end
        dirty = true
        if n > 0 then
            HEAT.call, HEAT.want, HEAT.why = tick, n, ""
        end
        vise.log(TAG .. "heat: the kitchen was raided (" .. why .. ")")
    elseif what == "lawyer" then
        if n == 1 then      -- set 76: "make the lawyer clear heat"
            heat_add(-100, "the lawyer")
        end
        HEAT.lawyer, HEAT.shown = n == 1, -1
        pcall(CONFIG.sv_set, "lawyer", n)
    elseif what == "rob" then       -- set 191: a gang robs trap house <why> of n percent of its stash
        local h, lost = tonumber(why), {}       -- (lib\drug_turf.luau; answered on "drug_robbed": "house|what went")
        if h ~= nil and h > 0 and h ~= house then
            for i, drug in DRUGS do
                local v = stored("kept" .. h .. "_", drug)
                local take = math.ceil(v * math.clamp(n, 0, 100) / 100)
                if v > 0 and take > 0 then
                    pcall(CONFIG.sv_set, "kept" .. h .. "_" .. drug.name, v - take)
                    if #lost < 5 then
                        table.insert(lost, take .. " g of " .. drug.name)
                    end
                end
            end
            vise.log(TAG .. "trap house " .. h .. " robbed by a gang: " .. (#lost > 0 and table.concat(lost, ", ") or "nothing there"))
        end
        pcall(vise.events.emit, "drug_robbed", tostring(why) .. "|" .. table.concat(lost, ", "))
    elseif what == "front" then     -- set 210: a plug's men take back what you owe him (n dollars)
        -- from the stashes you are not at: the drug labs' and each trap house's, counted at a
        -- gram's street price (`why`: one for each drug, in DRUGS' order). Answered on
        -- "drug_front_took": "<dollars>|<what went>".
        local price, got, lost = string.split(why, ","), 0, {}
        for h = 0, 8 do
            if h ~= house and not (h == 0 and house < 1 and in_kitchen) then
                local key = h == 0 and "kept_" or ("kept" .. h .. "_")
                for i, drug in DRUGS do
                    local p, v = tonumber(price[i]) or 0, stored(key, drug)
                    if v > 0 and p > 0 and got < n then
                        local take = math.min(v, math.ceil((n - got) / p))
                        pcall(CONFIG.sv_set, key .. drug.name, v - take)
                        if h == 0 and house < 1 then
                            kept[i] = v - take
                        end
                        got += take * p
                        if #lost < 4 then
                            table.insert(lost, take .. " g of " .. drug.name)
                        end
                    end
                end
            end
        end
        dirty = true
        vise.log(TAG .. "front: a plug's men at your stashes for $" .. n .. ": " .. (#lost > 0 and table.concat(lost, ", ") or "nothing there"))
        pcall(vise.events.emit, "drug_front_took", got .. "|" .. table.concat(lost, ", "))
    elseif what == "stars" then     -- set 73: a corner raided with you on it
        HEAT.call, HEAT.want, HEAT.why = tick, n, ""
    elseif what == "back" then      -- set 71: from the corner (drug_plug.luau)
        for i = 1, #DRUGS do
            if DRUGS[i].name == why then
                grams[i] += n
                save_grams(i)
                dirty = true
            end
        end
    end
end)
local function heat_tell(all)
    local v = math.floor(HEAT.v + 0.5)
    if v == HEAT.shown and not all then
        return
    end
    local t = heat_tier(v)
    if v ~= HEAT.shown then
        pcall(CONFIG.sv_set, "heat", v)
    end
    HEAT.shown = v
    pcall(vise.events.emit, "drug_state", "H|" .. v .. "|" .. t .. "|" .. HEAT_NAME[t] .. (HEAT.lawyer and "|1" or "|0"))
    if t ~= HEAT.tier then
        say(t > HEAT.tier and HEAT_SAY[t] or t == 1 and HEAT_SAY[1] or "Heat: cooled to " .. HEAT_NAME[t] .. ".")
        HEAT.tier = t
    end
end
local function heat_sale(ped, text)
    local C = CONFIG.heat
    local n = tonumber(string.match(text, "=(%d+)")) or 0
    if string.sub(text, -2) == "|s" then
        -- A sample offered to a stranger (drug_orders.luau): taken (1) or turned down (0).
        heat_add(C.sample, n > 0 and "a sample given" or "a sample turned down")
        HEAT.quiet = tick + C.quiet_seconds * C.ticks_per_second
        if n == 0 and HEAT.call == 0 and HEAT.stars == 0 then
            -- FORK CHANGE: how likely depends on the place and the gang there (lib\drug_area.luau).
            local t = heat_tier(HEAT.v)
            local chance, words = C.call[t] / 2, "the same everywhere"
            local ok, area = pcall(require, "drug_area")
            if ok and type(area) == "table" then
                if area.on then
                    chance, words = area.sample(px, py, t)
                end
            else
                vise.log(TAG .. "heat: scripts\\lib\\drug_area.luau did not load: " .. tostring(area))
            end
            local called = math.random() * 100 < chance
            vise.log(TAG .. "heat: sample turned down in " .. words .. (called and ", called" or ", not called"))
            if called then
                HEAT.call, HEAT.want, HEAT.why = tick + math.random(4, 10) * C.ticks_per_second, 1, "Someone you offered a sample to called the police."
                vise.log(TAG .. "heat: " .. HEAT.why)
            end
        end
        return
    end
    local add, again = C.sale[5], 0
    for i = 4, 1, -1 do
        if n < C.sale_under[i] then
            add = C.sale[i]
        end
    end
    for i = #HEAT.spots, 1, -1 do
        local s = HEAT.spots[i]
        if tick - s[3] > C.spot_minutes * 60 * C.ticks_per_second then
            table.remove(HEAT.spots, i)
        elseif (s[1] - px) ^ 2 + (s[2] - py) ^ 2 < C.spot_range ^ 2 then
            again += 1
        end
    end
    table.insert(HEAT.spots, { px, py, tick })
    again = math.min(again, 3)
    -- FORK CHANGE: the game's "police aware of you" and a star do not count as seeing it any more (they went off deep in
    -- the woods): only an officer who can see you, or a bystander who calls. Both are looked for in HEAT.watch.
    heat_add(add + again * (HEAT.posted and C.post_add or C.spot_add), text .. " sold" .. (again > 0 and ", " .. again .. " sold on this corner lately" or ""))
    HEAT.quiet = tick + C.quiet_seconds * C.ticks_per_second
    do      -- FORK CHANGE: is anyone of the police looking while it changes hands?
        HEAT.glance, HEAT.party, HEAT.from = false, {}, tick
        HEAT.eyes = tick + C.watch_seconds * C.ticks_per_second
        if HEAT.street == nil then
            local ok, m = pcall(require, "drug_street")
            HEAT.street = ok and type(m) == "table" and m or false
            if not HEAT.street then
                vise.log(TAG .. "heat: scripts\\lib\\drug_street.luau did not load: " .. tostring(m))
            end
        end
        if HEAT.street then
            HEAT.street.clear()
        end
    end
    local t = heat_tier(HEAT.v)
    HEAT.caller = nil
    if HEAT.call == 0 and HEAT.stars == 0 and math.random(100) <= C.call[t] then
        HEAT.caller = C.stars[t]      -- somebody would call, if there is somebody (HEAT.watch)
    elseif HEAT.stars == 0 and again > 0 and t > 1 and not HEAT.posted then      -- FORK CHANGE: not while posted up
        say("Same corner again: more heat. Deal somewhere else.")
    end
end
-- Set 66: stop and search, once a second (HEAT.search: where and when he began to eye you).
local function heat_search(ped)
    local C, s = CONFIG.heat, HEAT.search
    if HEAT.stars > 0 or down then
        HEAT.search = nil
    elseif s ~= nil then
        if (px - s[1]) ^ 2 + (py - s[2]) ^ 2 > C.search_away ^ 2 then
            HEAT.search = nil
            say("You walked off before the officer could stop you.")
        elseif tick - s[3] >= C.search_seconds * C.ticks_per_second then
            HEAT.search = nil
            local stars = C.search_stars + (heat_tier(HEAT.v) > 3 and 1 or 0)
            heat_add(C.search_heat, "stopped and searched")
            local ok, why = pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, stars)
            vise.log(TAG .. "heat: searched, " .. stars .. " star(s) asked of the game: " .. (ok and "taken" or tostring(why)))
            say("Stop and search: the officer found your drugs. Run, or you are going in.")
        end
    elseif tick - HEAT.cop < 3 * C.ticks_per_second and tick - HEAT.searched > C.search_gap * C.ticks_per_second
        and heat_tier(HEAT.v) >= 3 then
        local any = false
        for i = 1, #DRUGS do
            any = any or grams[i] > 0 or (carried[i] or 0) > 0
        end
        if any then
            HEAT.search, HEAT.searched = { px, py, tick }, tick
            vise.log(TAG .. "heat: an officer next to you: a search in " .. C.search_seconds .. " s unless you get away")
            say("A police officer is eyeing you. Walk away now, or he will search you.")
        end
    end
end
-- FORK CHANGE: for a few seconds after a sale: officers about, on foot or in a car?
function HEAT.watch(ped)
    local C, st = CONFIG.heat, HEAT.street
    if not st or tick >= HEAT.eyes or down then
        if HEAT.caller and st and not down then
            vise.log(TAG .. "heat: somebody would have called the police, but nobody was there to see it")
        end
        HEAT.eyes, HEAT.caller = nil, nil
        return
    end
    local x, y, z = st.at(ped)
    if x == nil then
        return
    end
    st.scan(ped, x, y, z, tick, 3)
    if tick - HEAT.from < 14 then      -- (one round of looking) who is with you is no witness
        st.party(x, y, HEAT.party)
        return
    end
    if tick % 6 ~= 0 then
        return
    end
    if HEAT.caller and HEAT.call == 0 then
        local far = st.stander(x, y, z, HEAT.party)
        if far then
            HEAT.call, HEAT.want, HEAT.why = tick + math.random(4, 10) * C.ticks_per_second, HEAT.caller, "Someone called the police on that deal."
            vise.log(TAG .. string.format("heat: a bystander %.0f m off saw it and calls: %d star(s) in %d s", far, HEAT.want, (HEAT.call - tick) // C.ticks_per_second))
            HEAT.caller = nil
        end
    end
    local what, d, kind = st.witness(x, y, z)
    if what == nil then
        return
    end
    if what == "saw" or not HEAT.glance then
        vise.log(TAG .. string.format("heat: an officer %s, %.0f m off, %s", kind == "car" and "in a car" or "on foot", d, what))
    end
    if what == "saw" then
        HEAT.eyes, HEAT.caller = nil, nil
        heat_add(C.saw_add, "the police saw a deal")
        if HEAT.stars > 0 then      -- wanted already: one star more
            if HEAT.stars < C.seen_stars then
                HEAT.call, HEAT.want, HEAT.why = tick + C.ticks_per_second, HEAT.stars + 1, "The police saw that deal."
            end
        elseif HEAT.call == 0 or HEAT.want < 1 or HEAT.call > tick + C.ticks_per_second then
            HEAT.call, HEAT.want, HEAT.why = tick + C.ticks_per_second, math.max(1, HEAT.call > 0 and HEAT.want or 0), "The police saw that deal."
        end
    elseif not HEAT.glance then      -- (once a sale; coming closer in time he may still see it)
        HEAT.glance = true
        heat_add(C.glance_add, "a patrol nearby during a deal")
        say("Police nearby noticed something. Heat is up.")
    end
end
local function heat_step(ped)
    local C = CONFIG.heat
    if HEAT.eyes then      -- FORK CHANGE
        HEAT.watch(ped)
    end
    while #HEAT.sold > 0 do
        heat_sale(ped, table.remove(HEAT.sold, 1))
    end
    if HEAT.bust then
        HEAT.bust = false
        heat_add(C.bust, "sold to an undercover officer")
        HEAT.quiet = tick + C.quiet_seconds * C.ticks_per_second
        HEAT.call, HEAT.want, HEAT.why = tick, math.max(C.bust_stars, C.stars[heat_tier(HEAT.v)]), ""
        if C.bust_wait > 0 and HEAT.want > C.bust_first then       -- set 203
            HEAT.late = { at = tick + C.bust_wait * C.ticks_per_second, want = HEAT.want }
            HEAT.want = C.bust_first
        end
    end
    if HEAT.late ~= nil then        -- set 203: the stars held back while the officer arrests you
        if down then
            vise.log(TAG .. "heat: arrested or killed: the " .. HEAT.late.want .. " stars held back are dropped")
            HEAT.late = nil
        elseif tick >= HEAT.late.at and HEAT.call == 0 then
            HEAT.call, HEAT.want, HEAT.why = tick, HEAT.late.want, ""
            HEAT.late = nil
        end
    end
    if HEAT.call > 0 and tick >= HEAT.call then
        HEAT.call = 0
        local ok, now = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
        if ok and type(now) == "number" and now < HEAT.want and not down then
            local ok2, why = pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, HEAT.want)
            vise.log(TAG .. "heat: " .. HEAT.want .. " star(s) asked of the game: " .. (ok2 and "taken" or tostring(why)))
            if HEAT.why ~= "" then
                say(HEAT.why)
            end
        end
    end
    if tick % C.ticks_per_second ~= 11 then
        return
    end
    if tick // C.ticks_per_second % 30 == 0 then
        HEAT.shown = -1      -- told again now and then: a script loaded since has not heard it
    end
    local ok, stars = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
    HEAT.stars = ok and type(stars) == "number" and stars or 0
    heat_search(ped)
    if HEAT.stars > 0 then
        if tick // C.ticks_per_second % C.wanted_seconds == 0 then
            heat_add(HEAT.stars * C.wanted_add, "wanted, " .. HEAT.stars .. " star(s)")
        end
    elseif tick >= HEAT.quiet and HEAT.v > 0 then
        HEAT.v = math.max(0, HEAT.v - (HEAT.duty and 1 or C.off_duty) * (HEAT.posted and C.post_cool or 1) / C.cool_seconds)      -- FORK CHANGE: posted up
    end
    heat_tell(false)
end

-- The admin menu, a row picked: the first row goes on to which drug and how much (added to
-- what you carry in the mod's stash); the others are told to drug_orders.luau ("drug_admin").
local function l_admin(row)
    if l_level == 3 then
        local n = ADMIN.give[row]
        grams[l_drug] += n
        save_grams(l_drug)
        dirty = true
        say("Admin: +" .. amount(l_drug, n) .. ". You have " .. amount(l_drug, grams[l_drug]) .. ".")
    elseif l_level == 2 and row > #DRUGS then
        local ok, heard = pcall(vise.events.emit, "drug_admin", "kit")
        if not ok or type(heard) ~= "number" or heard < 1 then
            say("Admin: drug_cook.luau is not running.")
        end
        l_end()
    elseif l_level == 2 then
        l_drug, l_level = row, 3
        l_show(2)
    elseif row == 1 then
        l_level = 2
        l_show(l_drug)
    elseif string.sub(ADMIN.send[row], 1, 4) == "law|" then
        LAW.ask = string.sub(ADMIN.send[row], 5)     -- the police sight test, done here
        l_end()
    elseif string.sub(ADMIN.send[row], 1, 5) == "heat|" then
        local n = tonumber(string.sub(ADMIN.send[row], 6)) or 0
        HEAT.v = n == 0 and 0 or math.min(100, HEAT.v + n)
        HEAT.call = 0
        say("Admin: heat is " .. math.floor(HEAT.v + 0.5) .. (HEAT.on and "." or " (heat is switched off)."))
        l_end()
    else
        local ok, heard = pcall(vise.events.emit, "drug_admin", ADMIN.send[row])
        if not ok or type(heard) ~= "number" or heard < 1 then
            say("Admin: drug_orders.luau is not running.")
        end
        if ADMIN.send[row] ~= "add" then     -- set 72: that row stays, for one more
            l_end()
        end
    end
end

-- A (Cross) on a row; `grey`: on one with nothing to do.
local function l_pick(row, grey)
    if l_kind == 7 then
        pcall(vise.events.emit, "drug_cook", "pick|" .. row)
    elseif l_kind == 6 then
        l_end()
        pcall(vise.events.emit, "drug_cmd", "p|crew|" .. row)
    elseif l_kind == 4 then
        l_admin(row)
    elseif l_kind == 3 then
        local _, _, _, pages = S_PAGE.span()
        local what, i = S_PAGE.what(row)
        if what == "drug" then
            pcall(vise.events.emit, "drug_cmd", "p|" .. ((S_PAGE.front and S_PAGE.can) and "front" or "buy") .. "|" .. i .. "|" .. (l_many and CONFIG.bulk or 1))
        elseif what == "more" then
            S_PAGE.at = S_PAGE.at % pages + 1
            l_show(1)
        elseif what == "front" then      -- set 210: cash, or on credit
            S_PAGE.front = not S_PAGE.front
            l_show(row)
        elseif what == "pay" then
            pcall(vise.events.emit, "drug_cmd", "p|payback")
        else
            l_many = not l_many
            l_show(row)
        end
    elseif l_level == 3 then
        l_size_pick(row, grey)
    elseif l_level == 2 then
        l_drug_pick(row)
    elseif (act_order()[row] or row) == 9 then      -- set 218
        l_end()
        pcall(vise.events.emit, "drug_cook", "cut")
    elseif (act_order()[row] or row) == 8 then
        l_end()
        cooker_move()
    elseif (act_order()[row] or row) == #ACTS then
        l_end()
        want = "k|mark"
    elseif (act_order()[row] or row) == #ACTS - 1 then
        l_end()
        pcall(vise.events.emit, "drug_cook", "open")
    else
        l_mode, l_level = act_order()[row] or row, 2
        l_show(l_first())
    end
end

-- B (Circle): one list back, or away with it. (The game's list is closed by now.)
local function l_back()
    if (l_kind == 2 or l_kind == 4) and l_level > 1 or l_kind == 5 and l_level > 2 then
        l_level -= 1
        l_show(l_level == 1 and (l_kind == 4 and 1 or act_shown(l_mode)) or l_drug)
    else
        if l_kind == 7 then
            if CONFIG.wt and CONFIG.wt.from then      -- FORK CHANGE (worktop): (before he is told: his answer may be his next list)
                CONFIG.wt.re = tick + 12
            end
            pcall(vise.events.emit, "drug_cook", "back")
        end
        l_kind = 0
        l_tell("c")
    end
end

-- True on the tick a key goes down.
local function l_key(i, vk, held)
    local ok, now = pcall(vise.input.is_key_down, vk)
    now = ok and now == true
    local hit = now and (held or not l_keys[i])
    l_keys[i] = now
    return hit
end

-- Set 209: drug_menu.luau asks whether the game's list can be had (it has just loaded, or a
-- menu is wanted before it was told); answered on the next tick.
pcall(vise.events.on, "drug_lists_ask", function()
    L.say = true
end)

-- drug_menu.luau asked for a list. The Plug's stock is not known yet: asked for, and his list
-- opens when it comes (l_step; up to 5 s). Set 209 ("thats not even the right looking menu": a
-- player who opened the Plug's menu seconds after loading in got the drawn one): his menu is
-- no longer drawn for this.
-- FORK CHANGE (worktop): the Cooker's and the drug lab's menu is one panel, drawn by scripts\drug_worktop.luau, when
-- that file is there ("drug_worktop" "open" is heard); without it the lists below open as they did. The panel is told
-- what there is ("s|<C a Cooker, L a lab>|<the bag's items>|<grams on you>|<grams stashed here>|<how pure, percent>|
-- <1 while the plugin works>", each list in DRUGS' order) whenever it changes, and "x" when you walk off or go down.
-- It answers with the menu's own "drug_cmd" "k|..." and with "drug_worktop_cmd": here (to "open"), close, move, mark,
-- cook, cut.
CONFIG.wt = { on = false, sig = "", from = false, re = nil }
function CONFIG.wt.tell()
    local pct = table.create(#DRUGS)
    for i = 1, #DRUGS do
        pct[i] = CUT.pct(i)
    end
    local sig = "s|" .. (at_cooker() and "C" or "L") .. "|" .. table.concat(carried, ",") .. "|" .. table.concat(grams, ",") .. "|"
        .. table.concat(kept, ",") .. "|" .. table.concat(pct, ",") .. "|" .. (op ~= nil and "1" or "0")
    if sig ~= CONFIG.wt.sig then
        CONFIG.wt.sig = sig
        pcall(vise.events.emit, "drug_worktop", sig)
    end
end
function CONFIG.wt.open()
    CONFIG.wt.here = false
    pcall(vise.events.emit, "drug_worktop", "open")      -- (the panel answers "here" before this comes back)
    if not CONFIG.wt.here then
        return false
    end
    CONFIG.wt.on, CONFIG.wt.sig, CONFIG.wt.from, CONFIG.wt.re = true, "", false, nil
    CONFIG.wt.tell()
    l_tell("o")
    return true
end
function CONFIG.wt.shut(tell)
    if CONFIG.wt.on then
        CONFIG.wt.on = false
        if tell then
            pcall(vise.events.emit, "drug_worktop", "x")
        end
        l_tell("c")
    end
end
pcall(vise.events.on, "drug_worktop_cmd", function(text)
    if text == "here" then
        CONFIG.wt.here = true
    end
    if not CONFIG.wt.on then
        return
    end
    if text == "close" then
        CONFIG.wt.shut(false)
    elseif text == "move" and in_kitchen then
        CONFIG.wt.shut(false)
        cooker_move()
    elseif text == "mark" and in_kitchen then
        CONFIG.wt.shut(false)
        want = "k|mark"
    elseif (text == "cook" or text == "cut") and in_kitchen then
        CONFIG.wt.shut(false)
        CONFIG.wt.from = true      -- (B on his first list brings the panel back: l_back, CONFIG.wt.step)
        pcall(vise.events.emit, "drug_cook", text == "cook" and "open" or "cut")
    end
end)

local function l_open(kind)
    if kind == 2 and CONFIG.wt.open() then      -- FORK CHANGE (worktop)
        return
    end
    if kind ~= 7 then
        CONFIG.wt.from = false
    end
    if kind == 3 and s_count < 1 then
        pcall(vise.events.emit, "drug_ui", "ask")
        if L.wait == nil then
            L.wait = tick + 150
            vise.log(TAG .. "list: the Plug's stock is not known yet: asked for, his list opens when it comes")
        end
        return
    end
    L.wait = nil
    if kind == 3 then
        S_PAGE.at, S_PAGE.front, S_PAGE.news = 1, false, false      -- (cash, each time his list opens)
    end
    l_kind, l_level = kind, 1
    L.q = { 0, 0, 0, 0 }      -- a button held as the list opens is no press
    if kind == 5 then
        l_level, l_mode = 2, 4
    end
    if l_show(kind == 7 and ADMIN.cook_at or 1) then
        l_tell("o")
    end
end

-- True on the tick button i goes down (see L). The game's control is asked only when the helper
-- plugin is not reading a PlayStation pad itself (0xD9), and then counts after 3 ticks without
-- it: the game says "pressed" on every tick of a press, and now and then once more after it.
local function l_sig(i, vk, open)
    local now, gap = key(vk) or key(L.pad[i]), 1
    if open and not now and not key(0xD9) then
        local ok, hit = pcall(vise.native.call, "PAD::IS_CONTROL_JUST_PRESSED", "i32,u32->b", 0, L.c[i])
        now, gap = ok and hit == true, 3
    end
    -- Set 176m ("the lists are still buggy": double presses and skips in every list). A press now
    -- needs the button let go for `list_release` ticks (was 2: a DualSense over Bluetooth that
    -- drops out for a few ticks read as a second press) and `list_gap` ticks since the last press
    -- of that button. A press turned away is logged, to see in the game how often it happens.
    local hit = now and L.q[i] >= gap + CONFIG.list_release
    if hit and tick - (L.t[i] or -1000) < CONFIG.list_gap then
        hit = false
        if L.said < 40 then
            L.said += 1
            vise.log(TAG .. string.format("list: button %d pressed again %d ticks after the last press (let go %d ticks): taken as the same press",
                i, tick - L.t[i], L.q[i]))
        end
    elseif now and not hit and L.q[i] > 0 and L.said < 40 then
        L.said += 1
        vise.log(TAG .. string.format("list: button %d let go for only %d ticks: taken as still held", i, L.q[i]))
    end
    if hit then
        L.t[i] = tick
    end
    L.q[i] = now and 0 or L.q[i] + 1
    return hit
end

-- Every tick: the list's buttons.
local function l_step()
    -- pcall(l_probe_step)     -- 189q's list check: off since the user saw the rows right (189s)
    if CONFIG.wt.on then      -- FORK CHANGE (worktop): the panel is up, not a list
        if down or not in_kitchen then
            CONFIG.wt.shut(true)
        else
            CONFIG.wt.tell()
        end
        if l_ask == 2 then
            l_ask = 0
        end
    elseif CONFIG.wt.re ~= nil and tick >= CONFIG.wt.re then      -- B left the cook's lists: the panel again
        CONFIG.wt.re = nil
        if l_kind == 0 and in_kitchen and not down then
            l_ask = 2
        end
    end
    local open = l_kind ~= 0
    local up, dn = l_sig(1, CONFIG.key_up, open), l_sig(2, CONFIG.key_down, open)
    local use, back = l_sig(3, CONFIG.key_use, open), l_sig(4, CONFIG.key_back, open)
    if l_ask == 7 and (ADMIN.cook == nil or open and l_kind == 7) then
        -- drug_cook.luau: its list goes away, or shows other rows
        if open and l_kind == 7 and ADMIN.cook ~= nil then
            l_show(ADMIN.cook_at)
        elseif open and l_kind == 7 then
            l_end()
        end
        l_ask = 0
        return
    end
    if not open then
        if l_ask == 2 or l_ask == 3 or l_ask >= 5 then
            l_open(l_ask)
        elseif L.wait ~= nil then
            -- set 209: the Plug's list waits for his stock
            if s_count > 0 then
                vise.log(TAG .. "list: the Plug's stock came: his list opens")
                l_open(3)
            elseif tick > L.wait then
                L.wait = nil
                vise.log(TAG .. "list: the Plug's stock did not come in 5 s (is drug_plug.luau running?): no list")
                pcall(vise.events.emit, "drug_state", "M|The Plug is not ready yet. Try again in a moment.")
            elseif tick % 20 == 0 then
                pcall(vise.events.emit, "drug_ui", "ask")
            end
        elseif CONFIG.admin == true and (l_key(5, CONFIG.key_admin) or l_key(6, CONFIG.pad_admin) and l_key(7, CONFIG.pad_admin_hold, true)) then
            l_open(4)
        end
        l_ask = 0
        return
    end
    l_ask = 0
    if S_PAGE.news then       -- set 210: fronting's rows came or went
        S_PAGE.news = false
        if l_kind == 3 then
            l_show(L.at)
        end
    end
    -- Set 155 ("all the lists are still glitchy": presses skipped or repeated): the game moved its
    -- highlight from its own reading of the pad while this script counted the plugin's, and put
    -- it back when they differed. With plugin 0.46.0 (key 0x9D) the game's controls are held while
    -- a list is open (0xDA; 0xDB in a vehicle keeps driving), so only this script moves it, at once.
    local held = key(0x9D)
    if held then
        if tick % 10 == 0 then
            local ok, veh = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
            L.veh = ok and veh == true
        end
        key(L.veh and 0xDB or 0xDA)
    end
    if l_later ~= nil then          -- set 184: new rows wait until the old list has gone
        if tick - l_closed_at >= CONFIG.list_rebuild then
            local at = l_later
            l_later = nil
            l_build(at)
        end
        return
    end
    local n = math.max(1, l_count())
    if up or dn then
        L.at = (L.at - 1 + (dn and 1 or -1)) % n + 1
        if held then
            pcall(vise.native.call, "HUD::_SET_ENTITY_LIST_MENU_HIGHLIGHT", "i32->", L.at - 1)
        end
    end
    L.nav = (L.q[1] == 0 or L.q[2] == 0) and 0 or L.nav + 1
    L.idle = (L.nav == 0 or use) and 0 or L.idle + 1
    if L.idle == 2 or L.idle == 7 or L.idle == 15 then
        pcall(vise.native.call, "HUD::_SET_ENTITY_LIST_MENU_HIGHLIGHT", "i32->", L.at - 1)
    end
    L.pend = L.pend or use
    if back then
        l_close()
        l_back()
    elseif L.pend and L.nav >= 3 then
        L.pend = false
        l_pick(L.at, not ListMenu.is_enabled(L.at))
    elseif tick % 15 == 4 then
        if down or ((l_kind == 2 or l_kind == 7 and not ADMIN.cook_any) and not in_kitchen) or (l_kind == 3 and not plug_near) then
            l_end()
        else
            l_fresh()
        end
    end
end

-- Now and then: drug_menu.luau is told the lists are there (it may have loaded later).
local function l_alive()
    if tick == 20 then
        pcall(vise.events.emit, "drug_ui", "ask")     -- the Plug's stock, and whether you are with him
    end
    if l_kind == 0 then
        l_tell("c")
    end
    l_tell("1")
end

-- ---- The stove's floating Triangle ---------------------------------------------------------
-- The game's own world prompt (VISE's scripts\lib\prompt_helpers.luau) over the nearest marked
-- stove, while you are on foot within 15 m of it; the game decides when it shows. Pressing it
-- opens the kitchen's menu (drug_menu.luau is asked: "drug_menu_open" "kitchen").
local P_ok, Prompt = pcall(require, "prompt_helpers")
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check

function stove_drop()
    if stove_id ~= nil and P_ok then
        pcall(Prompt.remove, stove_id)
    end
    stove_id, stove_at = nil, 0
end

local function stove_make(i)
    local ok, id = pcall(Prompt.at, kitchens[i], kitchens[i + 1], kitchens[i + 2] + CONFIG.stove_up,
        K_NAME[string.format("%.1f,%.1f", kitchens[i], kitchens[i + 1])] or CONFIG.stove_words)
    if ok and type(id) == "number" then
        stove_id, stove_at = id, i
        vise.log(TAG .. string.format("the stove's prompt (%d) is at %.1f %.1f %.1f", id, kitchens[i], kitchens[i + 1],
            kitchens[i + 2] + CONFIG.stove_up))
    else
        stove_at = -tick     -- no prompt: tried again in a while
        vise.log(TAG .. "the game made no prompt for the stove: " .. tostring(id))
    end
end

local function stove_step(ped)
    if not P_ok or type(Prompt) ~= "table" then
        if tick == 400 then
            say("No drug lab prompts: VISE's scripts\\lib\\prompt_helpers.luau is missing (it comes with VISE 0.3.2).")
        end
        return
    end
    if stove_id ~= nil and Prompt.pressed(stove_id) then
        if in_kitchen then
            pcall(vise.events.emit, "drug_menu_open", "kitchen")
        else
            say("Get closer to the drug lab.")
        end
    end
    if tick % 20 ~= 9 then
        return
    end
    local i, d2 = nearest_kitchen()
    local ok, veh = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
    local want = have_pos and not down and i > 0 and d2 < 15 * 15 and not (ok and veh == true)
    if not want or (stove_id ~= nil and stove_at ~= i) then
        stove_drop()
    elseif stove_id ~= nil and tick % 100 == 9 and not Prompt.exists(stove_id) then
        stove_id, stove_at = nil, 0      -- the game dropped it (a save was loaded): made again
    elseif stove_id == nil and (stove_at >= 0 or tick + stove_at > 400) then
        stove_make(i)
    end
end

-- Set 134: a marker on the map at every marked stove. Kept by the stove's place, so marking
-- or removing a stove adds or takes its marker; one the game dropped (a save was loaded) is
-- made again. Only called from the tick.
local K_MARK = {}      -- "x,y" of a stove -> its marker
local K_MADE = {}      -- how often each was made: one made over and over is no longer checked
local function k_unmark(key)
    local b = buffer.create(4)
    buffer.writei32(b, 0, K_MARK[key])
    pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
    if buffer.readi32(b, 0) ~= 0 then
        vise.log("drug_dealer: UNBL " .. K_MARK[key])
    end
    K_MARK[key] = nil
end
local function kitchen_marks()
    local M, want = CONFIG.kitchen_mark, {}
    for i = 1, M.on and #kitchens or 0, 3 do
        local key = string.format("%.1f,%.1f", kitchens[i], kitchens[i + 1])
        -- set 176u ("they shouldnt have a map marker"): a story home's Cooker has none
        if K_NAME[key] == "Cooker" then
            continue
        end
        want[key] = true
        if K_MARK[key] ~= nil and (K_MADE[key] or 0) < 6 then
            local ok, there = blip_there(K_MARK[key])
            if ok and there == false then
                K_MARK[key] = nil
            end
        end
        if K_MARK[key] == nil and (not DM_ok or DMAP.ready(tick)) then      -- (set 196: once the styles are known)
            local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
                DM_ok and DMAP.style("lab", M.style) or vise.joaat(M.style), kitchens[i], kitchens[i + 1], kitchens[i + 2])
            if ok and type(id) == "number" and id ~= 0 then
                K_MARK[key], K_MADE[key] = id, (K_MADE[key] or 0) + 1
                if not (DM_ok and DMAP.own("lab")) then      -- set 196: the lab style has a picture of its own
                    pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat(M.icon), true)
                end
                pcall(vise.events.emit, "drug_map", "n|" .. id .. "|" .. (K_NAME[key] or M.name))
                vise.log(TAG .. string.format("the kitchen's marker %d at its stove %.1f %.1f %.1f", id, kitchens[i], kitchens[i + 1], kitchens[i + 2]))
            end
        end
    end
    for key in K_MARK do
        if not want[key] then
            k_unmark(key)
        end
    end
end

-- A list left open when this file reloads would stay on the screen, with the game's controls off.
-- And the stove's prompt would stay over it.
pcall(vise.on_unload, function(why)
    for key in K_MARK do      -- (not at shutdown: the game is going)
        if why ~= "shutdown" then
            k_unmark(key)
        end
    end
    stove_drop()
    if why ~= "shutdown" and lists and l_kind ~= 0 then
        l_end()
    end
    if why ~= "shutdown" then
        row_keys_release()       -- set 189s: the rows' own labels
    end
end)

load_state()
vise.log(TAG .. "loaded: " .. (#kitchens // 3) .. " kitchens marked")

-- Where you are, whether you were killed or arrested, what you carry, and the plugin's work
-- under way. Gives back your inventory (nil when it cannot be read).
local function watch(ped)
    if tick % 15 == 1 then
        update_position(ped)
    elseif tick % 15 == 8 then
        local why = trouble(ped)
        if why ~= nil and not down then
            lose(why)
        end
        down = why ~= nil
    end
    local inv = inventory_of(ped)
    if inv ~= nil then
        if lost > 0 and not down and op == nil and tick % 45 == 20 then
            lose_next(inv, ped)
        elseif back ~= nil and lost == 0 and not down and op == nil and tick % 45 == 30 then
            back_next(inv, ped)
        end
        if tick % 45 == 2 then
            update_carried(inv)
        end
        if op ~= nil and tick % 3 == 0 then
            step(inv, ped)
        end
    end
    if not reported and tick >= 300 then
        reported = true
        report(inv)
    end
    return inv
end

-- What the menu asked for ("k|<what>|<drug>", and "|<how much>" after it to stash or take out).
local function act_on(inv, ped)
    local act, pick, ask = string.match(want, "^k|(%a+)|?(%d*)|?(%d*)")
    want = nil
    pick = tonumber(pick)
    if pick ~= nil and DRUGS[pick] ~= nil then
        selected = pick
    end
    if act == "mark" then
        toggle_kitchen()
    elseif act == "store" or act == "take" then
        if in_kitchen then
            move(act == "store", tonumber(ask))
        else
            say("You can only do that at a drug lab of yours.")
        end
    elseif act == "break" or act == "all" or act == "pack" then
        if op ~= nil then
            say("Still working on the last one...")
        elseif not in_kitchen then
            say("You can only do that at a drug lab of yours.")
        elseif inv == nil then
            say("Could not read your inventory.")
        elseif act ~= "pack" then
            break_down(inv, ped, act == "all")
        else
            pack(inv, ped)
        end
    end
end

vise.on_tick(function()
    CONFIG.sv_step()      -- set 220: one waiting save a tick
    if not CONFIG.enabled then
        return
    end
    tick += 1
    if tick % 10 == 5 then
        CUT.step()
    end
    if tick % 10 == 5 and (stash_news or #sold_notes > 0) then
        share_stash()
    end
    local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not vise.native.handle_valid(ped) then
        return
    end
    local inv = watch(ped)
    if tick % 30 == 7 and inv ~= nil then
        ROB_CASH.look(inv)
    end
    if tick % 3 == 1 then
        rob_look()
    end
    if tick % 15 == 11 and tick > 60 then
        bag_step()      -- set 181
    end
    stove_step(ped)
    if tick % CONFIG.kitchen_mark.every == 40 or k_mark_now then      -- (now: a stove was marked or removed)
        k_mark_now = false
        kitchen_marks()
    end
    if LAW.ask ~= nil or tick < LAW.till then
        law_step(ped)
    end
    if HEAT.on then
        heat_step(ped)
    end
    if anim_at > 0 then
        anim_step(ped)
    elseif tick == 3 and type(CONFIG.break_anim) == "table" then
        -- One left running by an earlier copy of this script (it was reloaded in the middle).
        pcall(N, "TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", ped, CONFIG.break_anim[1], CONFIG.break_anim[2], -4.0)
    end
    if lists then
        l_step()
        if tick % 180 == 20 or L.say then
            L.say = false
            l_alive()
        end
    elseif tick % 180 == 20 or L.say then
        L.say = false
        l_tell("0")     -- set 209: drug_menu.luau is told there is no game list, and says why it draws
    end
    if want ~= nil then
        act_on(inv, ped)
    end
    if dirty then
        tell()
    end
end)
