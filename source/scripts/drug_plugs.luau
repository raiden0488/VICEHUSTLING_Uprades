-- VICEHUSTLING, set 182: more plugs to find (VISE Luau script, GTA VI 1.0.2.1).
--
-- The user: "i want to make it so that you have to find a plug and theres multiple of them".
-- The Plug of drug_plug.luau is the first one you know. Four more stand somewhere on the map,
-- each with his own drugs, prices and amounts. You hear of one from a customer now and then
-- (after a delivery), or buy a tip in the app (SPOTS, paid from BuckMe): a marker goes on the
-- map round where he is. Walk up to him and he is yours for good: his marker stays on the map
-- and the app routes you to him. The more you spend with a plug, the cheaper he gets.
--
-- Only one plug has a body at a time: the one nearest you, of those you know or have heard
-- of. This file tells drug_plug.luau which one ("drug_plug_at"); that script stands him there,
-- sells his drugs and says what you spent ("drug_plug_spent").
--
-- Edit PLUGS and save: the file reloads live. Where a plug stands: x, y, z, heading.

local CONFIG = {
	enabled = true,
	pick = 150,          -- metres: a plug nearer than this stands there instead of the starter
	meet = 6,            -- metres: this close to one you have heard of and you know him
	rumour = 20,         -- percent: a delivery that brings word of a plug
	rumour_gap = 600,    -- seconds between two rumours at least
	tip = 5000,          -- dollars from BuckMe: a plug tip in the app
	trust_every = 10000, -- each this many dollars spent with a plug takes 1 percent off his prices
	trust_max = 15,      -- percent at most
	-- night: he deals between these hours only (24-hour clock)
	night_from = 20, night_to = 5,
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

-- sells: the numbers of drug_plug.luau's STOCK (1 Weed, 2 Purple Drank, 3 Cannabis Vape Oil,
-- 4 Shrooms, 5 Percocets, 6 Acid, 7 Ecstasy, 8 Anabolics, 9 Molly, 10 Crystal, 11 Cocaine,
-- 12 Crack (set 206: "the plugs dont sell crack"; the Dock Worker has it beside his coke));
-- "*" everything. price / daily: percent of the starter's. tier: the dealer level he needs
-- (3 weight mover). heat: heat each deal with him adds. at: PROVISIONAL spots (places the game
-- stood its own people on); the user can stand where one should be and have it moved there.
local PLUGS = {
	{ id = "a", name = "The Plug", start = true },
	{ id = "b", name = "Dock Worker", at = "-2544.20,688.50,3.80,0", model = "2f222615661d4881", sells = ",10,11,12,",
		price = 80, daily = 200, tier = 1, heat = 0, what = "a dock worker selling cheap coke, crack and crystal" },
	{ id = "c", name = "The Chemist", at = "-1000.45,1708.53,2.40,216", model = "206af37d527cb3e0", sells = ",2,5,6,7,9,",
		price = 85, daily = 150, tier = 1, heat = 0, night = true, what = "a chemist who sells pills and lean at night" },
	{ id = "d", name = "The Grower", at = "-2883.10,806.50,3.60,0", model = "db2b16ea614df668", sells = ",1,3,4,",
		price = 75, daily = 300, tier = 1, heat = 0, what = "a grower with cheap weed out of town" },
	-- set 189z ("make the cartel mans location better and with armed guards"): Wild Hog Airfield,
	-- the remote dirt airstrip in the northwest (was -2752.30,957.30, by the road, where customers
	-- were sent too). The spot is put on walkable ground the first time you come near.
	{ id = "e", name = "Cartel Man", at = "-7241.46,3421.12,7.47,0", model = "b71ca950f8eadfe5", sells = "*",
		price = 70, daily = 400, tier = 3, heat = 2, what = "a cartel man who sells weight from a dirt airstrip out west, to weight movers only" },
}

-- Set 189z: the Cartel Man's armed guards. While you are within `range` m of him, `n` of them
-- stand in a ring round him (`ring` m out), rifles in hand, facing out. They leave you alone
-- until you or yours hurt one: then they all come for you. They go when you are `leave` m off.
-- The helper plugin's rival places `slot` on (turf crews use the low ones, far from here);
-- role 5 = a guard, armed while calm (plugin 0.52.0; an older one makes them unarmed).
local GUARDS = {
	on = true, plug = "e", n = 4, slot = 21, ring = { 5, 8 }, range = 180, leave = 260,
	models = { "bc50b64d025b33b9", "99aab817c549b47e", "a7612a347c55134d" },
}

-- Set 182b (part two): imports at the port. Open once you know the Cartel Man. In the app
-- (ORDERS since set 189v) pick the drug and the size, then order: paid from BuckMe at the lowest price per gram
-- in the mod. The shipment lands at the port after `wait` seconds (a range); its marker shows
-- and the app routes you there. Walk up to the bales and the drugs go into the stash on you
-- (a duffel past a pound). The bigger the shipment, the likelier trouble: a gang waiting at the
-- port (ambush percent: base + per_kg a kilo, men: 2 + a kilo, at most 8) or the police tipped
-- off when you take it (stars). Die and it is gone with the rest of your stash; leave it at the
-- port for `keep` seconds and it is seized. at: Port Vice City (set 189z6), 1.7 km from any gang turf
-- (turf crews and this ambush share the plugin's slots, so it must stay over 300 m from turf).
local IMPORT = {
	on = true, needs = "e",
	-- set 189z6 ("the import should be at the port not where you have put it"): Port Vice City's
	-- cruise and cargo terminal (Menyoo's "Port VC Terminal"; was -2817.70,881.90, an industrial lot
	-- by the Grower). Put on walkable ground the first time you come near.
	at = "384.45,-387.78,5.00",
	model = "fea9400351925f69",      -- prop_am_coke_bales_coa_raid_01a: bales of coke
	slot = 29,                       -- the helper plugin's prop slot
	-- dollars a kilo, where it comes from and how it gets here (set 182m: realistic origins)
	drugs = { { "Cocaine", 21000, "Colombia", "on a go-fast boat through the Bahamas" },
		{ "Weed", 2500, "Jamaica", "on a fishing boat across the Caribbean" },           -- set 213 (real prices): was 8000
		{ "Crystal", 4000, "Mexico", "on a freighter out of Veracruz" },                -- was 15000
		{ "MDMA", 14000, "the Netherlands", "in a shipping container from Rotterdam" } },   -- was 17500
	sizes = { 1, 2, 5, 10 },         -- kilos
	wait = { 180, 360 }, keep = 1200,
	ambush = { base = 10, per_kg = 5, most = 60, range = 120,
		models = { "bc50b64d025b33b9", "b71ca950f8eadfe5", "99aab817c549b47e", "a7612a347c55134d" } },
	police = { base = 10, per_kg = 3, most = 40, stars = 3, heat = 10 },
	-- Set 189z8 ("for the import you collect an actual package and you have to drive it to your
	-- stashouse to actually recieve it but make it so police can find out or you can get robbed"):
	-- at the port you take the package (a duffel on your back); the drugs are yours only when you
	-- bring it within `near` m of the trap house of yours nearest to you (the Plug's spot if you
	-- own none; the route and a marker show the way). On the way, rolled when you take it:
	-- police: someone tips them off (percent base + per_kg a kilo, at most `most`), between
	-- `after` seconds into the drive; stars and heat as above.
	-- rob: a crew waits ahead on your way (percent as above), `men` of them, `ahead` m in front of
	-- you once you are `from`..`to` of the way there; they shoot.
	-- Killed with it, the package is gone.
	deliver = { near = 9,
		police = { base = 12, per_kg = 3, most = 45, after = { 20, 90 } },
		rob = { base = 15, per_kg = 4, most = 55, men = { 3, 5 }, ahead = 130, from = 0.3, to = 0.7,
			models = { "bc50b64d025b33b9", "99aab817c549b47e", "a7612a347c55134d", "b71ca950f8eadfe5" } } },
	-- Set 189z14 ("for the imports it should be a much smaller package and you should have to pick
	-- it up with a triangle prompt and you have to put it in the boot of your car and drive it back
	-- to your traphouse without getting caught by feds or opps" + "and actual pickup animations and
	-- it stays inhand"):
	-- * the package is one wrapped bag (14 x 26 cm) lying at the port, by drug;
	-- * "Pick up the package" (the game's Triangle prompt) plays the game's own pick-up clip; the
	--   bag goes into your right hand at the bottom of the reach and stays there;
	-- * at the back of the car you were last in, "Put the package in the boot" (the boot opens, the
	--   game's stow clip, the boot shuts); "Take the package out" gives it back to your hand;
	-- * it is yours when you carry it to the trap house on foot, with no police after you. A
	--   package that sat in your hand in a car has to go through the boot first;
	-- * arrested or killed with it, or the car wrecked with it inside: it is gone.
	-- Set 189z16 ("the package should be bit bigger"): a box, 47 x 21 x 19 cm (prop_am_coke_box_01d;
	-- the bags were 15 x 26 x 7). Its offset and turn were worked out in the game from the hand
	-- bone's own axes, and read back: long side ahead, top up, its base 0.21 m below your hand.
	pack = { other = "bd1775334162f3b8" },
	old_packs = { "6617d8869e9fb710", "2c48ec052b629f3f", "4622341466e1fc28" },      -- (set 189z14's bags: cleared at the port)
	grip = { off = { 0.199, -0.057, -0.045 }, rot = { -55.2, -54.5, 18.6 } },
	hand = "81d2d8be", hand_bone = 0xb35aba83,                       -- PH_R_Hand (the thing), SKEL_R_Hand (watched)
	pick = { dict = "gameplay@interaction_prop@pickup@sml_item_generic@default@stand@rh@hold_rh_mid@ground",
		clip = "rf_enter", reach = 1.6, show = 14, dip = 0.10, latest = 1.8 },      -- (set 189z16: your hand goes 0.15 m down in it, lowest at 0.5 s)
	stow = { dict = "gameplay@interaction_prop@veh_storage@storage@no_tg_60cm@sml_item_generic@stow@stand@hold_rh",
		clip = "rf_enter", at = 0.75 },
	take = { dict = "gameplay@interaction_prop@veh_storage@storage@no_tg_60cm@sml_item_generic@remove@stand@hold_rh",
		clip = "rf_enter", at = 0.65 },
	boot = { door = 5, back = 2.5, up = 0.5, reach = 3.0, show = 14, shut = 2.4, any = 9.0 },
}

local TAG = "drug_plugs: "
if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; mod idle")
	return
end
local N = vise.native.call

local tick, px, py, pz, have = 0, 0, 0, 0, false
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
local cur = nil            -- the plug standing now
local sent = ""            -- what drug_plug.luau was told last
local tier = 1
local known, heard, spent, blip, mid = {}, {}, {}, {}, {}      -- mid: a rumour's marker (set 182g)
local last_rumour, route = -1e9, nil      -- (ticks: VISE has no os library)
local tip_wait = nil
local rows_sent = nil       -- the app's rows as last sent

local function num(text)
	local t = {}
	for n in string.gmatch(text or "", "[-%d%.]+") do
		table.insert(t, tonumber(n) or 0)
	end
	return t
end
for _, p in PLUGS do
	p.pos = num(p.at)
end

local function say(text)
	vise.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

-- ---- Saved: who you know, who you heard of (and the circle's middle), what you spent ----
local function save()
	local k, h, s = {}, {}, {}
	for _, p in PLUGS do
		if known[p.id] then table.insert(k, p.id) end
		if heard[p.id] then table.insert(h, string.format("%s:%.0f:%.0f", p.id, heard[p.id][1], heard[p.id][2])) end
		if (spent[p.id] or 0) > 0 then table.insert(s, p.id .. ":" .. spent[p.id]) end
	end
	pcall(CONFIG.sv_set, "known", table.concat(k, ","))
	pcall(CONFIG.sv_set, "heard", table.concat(h, ","))
	pcall(CONFIG.sv_set, "spent", table.concat(s, ","))
end
do
	local _, k = pcall(CONFIG.sv_get, "known")
	for id in string.gmatch(tostring(k or ""), "%a") do known[id] = true end
	local _, h = pcall(CONFIG.sv_get, "heard")
	for id, x, y in string.gmatch(tostring(h or ""), "(%a):([-%d]+):([-%d]+)") do heard[id] = { tonumber(x), tonumber(y) } end
	-- set 182l ("move them to more sensible places not the side of the road"): a spot you gave a
	-- plug in the app (SPOTS, "Move him to where you stand") replaces his spot in PLUGS
	local _, mv = pcall(CONFIG.sv_get, "moved")
	-- set 189t (the user: "i just accidently moved the dock worker"): that move undone, once;
	-- he goes back to his own spot at the docks
	if mv == "b:-537.30:1042.12:3.23:2.7" then
		mv = ""
		pcall(CONFIG.sv_set, "moved", "")
		vise.log(TAG .. "the Dock Worker's accidental move undone: back at the docks")
	end
	for id, x, y, z, h in string.gmatch(tostring(mv or ""), "(%a):([-%d%.]+):([-%d%.]+):([-%d%.]+):([-%d%.]+)") do
		for _, p in PLUGS do
			if p.id == id and not p.start then
				p.pos = { tonumber(x), tonumber(y), tonumber(z), tonumber(h) }
				p.moved = table.concat({ id, x, y, z, h }, ":")
			end
		end
	end
	-- set 182k ("the plug rumour npc should be at the marker"): the marker is on him, also for
	-- rumours heard before, which were up to 96 m off
	for _, p in PLUGS do
		if heard[p.id] and #p.pos >= 3 then heard[p.id] = { p.pos[1], p.pos[2] } end
	end
	local _, s = pcall(CONFIG.sv_get, "spent")
	for id, n in string.gmatch(tostring(s or ""), "(%a):(%d+)") do spent[id] = tonumber(n) end
end

local function by_id(id)
	for _, p in PLUGS do
		if p.id == id then return p end
	end
	return nil
end

local function open(p)
	if not p.night then return true end
	local ok, h = pcall(N, "CLOCK::GET_CLOCK_HOURS", "->i32")
	if not ok or type(h) ~= "number" then return true end
	return h >= CONFIG.night_from or h < CONFIG.night_to
end

local function discount(p)
	return math.min(CONFIG.trust_max, (spent[p.id] or 0) // CONFIG.trust_every)
end

-- ---- The map: a marker on each plug you know, a rumour marker near each you heard of ----
local function blip_there(id)
	local found, x, y, z = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", id)
	if found and type(x) == "number" and (x ~= 0 or y ~= 0 or z ~= 0) then
		return true
	end
	local ok, there = pcall(N, "MAP::DOES_BLIP_EXIST", "i32->b", id)
	return ok and there == true
end
local function unblip(t, id)
	if t[id] then
		local b = buffer.create(4)
		buffer.writei32(b, 0, t[id])
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		t[id] = nil
	end
end
local function map_step()
	for _, p in PLUGS do
		if not p.start then
			if known[p.id] then
				unblip(mid, p.id)
				if blip[p.id] and not blip_there(blip[p.id]) then blip[p.id] = nil end
				if not blip[p.id] and (not DM_ok or DMAP.ready(tick)) then
					local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", DM_ok and DMAP.style("plug", "blip_style_objective") or vise.joaat("blip_style_objective"), p.pos[1], p.pos[2], p.pos[3])
					if ok and type(id) == "number" and id ~= 0 then
						blip[p.id] = id
						if not (DM_ok and DMAP.own("plug")) then      -- (set 196c: the style has its own picture)
							pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_vehicle_battery"), true)
						end
						pcall(vise.events.emit, "drug_map", "n|" .. id .. "|" .. p.name .. "|plug" .. p.id)
					end
				end
			elseif heard[p.id] then
				-- set 182g/j: a plain marker where the rumour puts him (rings never drew; user: "forget the rings")
				if mid[p.id] and not blip_there(mid[p.id]) then mid[p.id] = nil end
				if not mid[p.id] and (not DM_ok or DMAP.ready(tick)) then
					local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", DM_ok and DMAP.style("rumour", "blip_style_objective") or vise.joaat("blip_style_objective"), heard[p.id][1], heard[p.id][2], p.pos[3])
					if ok and type(id) == "number" and id ~= 0 then
						mid[p.id] = id
						if not (DM_ok and DMAP.own("rumour")) then
							pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_vehicle_battery"), true)
						end
						pcall(vise.events.emit, "drug_map", "n|" .. id .. "|Plug rumour|plug" .. p.id)      -- (his own label slot: known later)
						vise.log(TAG .. "rumour marker for " .. p.name .. ": " .. id)
					end
				end
			end
		end
	end
end

-- ---- Hearing of a plug ----
local function hear(p, how)
	-- set 182k: the marker is where he stands
	heard[p.id] = { p.pos[1], p.pos[2] }
	save()
	map_step()
	say(how .. ": " .. p.what .. ". A marker is on your map where he is.")
end
local function unheard()
	local list = {}
	for _, p in PLUGS do
		if not p.start and not known[p.id] and not heard[p.id] and (p.tier or 1) <= math.max(tier, 2) and #p.pos >= 3 then
			table.insert(list, p)
		end
	end
	return list
end

-- ---- Which plug stands now, and what drug_plug.luau is told ----
local function tell(p)
	local x, y, z, h
	if p.start then
		x, y, z, h = 0, 0, 0, 0
	else
		x, y, z, h = p.pos[1], p.pos[2], p.pos[3], p.pos[4] or 0
	end
	local line
	if p.start then
		line = "start"
	else
		local price = math.floor((p.price or 100) * (100 - discount(p)) / 100 + 0.5)
		line = table.concat({ p.id, p.name, string.format("%.2f", x), string.format("%.2f", y), string.format("%.2f", z),
			string.format("%.1f", h), p.model or "", "0", price, p.daily or 100, p.sells or "*", p.tier or 1, open(p) and "1" or "0" }, "|")
	end
	if line ~= sent then
		sent = line
		if p.start then
			-- the starter: his own spot, as drug_plug.luau knows it
			pcall(vise.events.emit, "drug_plug_home", "")
		else
			pcall(vise.events.emit, "drug_plug_at", line)
		end
	end
end

-- Set 189z: a plug's spot on walkable ground (the spots are rough), once, when you are near.
local function settle(p)
	if p.settled or #p.pos < 3 then
		return
	end
	local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", p.pos[1], p.pos[2], p.pos[3], 40.0, 3)
	if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and not (gx == 0 and gy == 0) then
		p.settled = true
		if (gx - p.pos[1]) ^ 2 + (gy - p.pos[2]) ^ 2 + (gz - p.pos[3]) ^ 2 > 0.25 then
			vise.log(string.format("%s%s's spot put on walkable ground: %.2f,%.2f,%.2f (was %.2f,%.2f,%.2f)", TAG, p.name,
				gx, gy, gz, p.pos[1], p.pos[2], p.pos[3]))
			p.pos = { gx, gy, gz, p.pos[4] or 0 }
			sent = ""
		end
	end
end

local GS = { up = false, t = 0 }
local function guard_step(im_men)
	local G = GUARDS
	local p = by_id(G.plug)
	if not G.on or p == nil or #p.pos < 3 or not have then
		return
	end
	local d2 = (p.pos[1] - px) ^ 2 + (p.pos[2] - py) ^ 2
	if d2 < 250 * 250 then
		settle(p)
	end
	if d2 < G.range * G.range and not im_men then
		GS.t += 1
		if not GS.up or GS.t % 10 == 1 then      -- again every 10 s: the plugin skips a man who is there
			for k = 1, G.n do
				local a = (k - 0.5) / G.n * 2 * math.pi + 0.4
				local r = G.ring[1] + (k % 2) * (G.ring[2] - G.ring[1])
				local x, y, z = p.pos[1] + math.cos(a) * r, p.pos[2] + math.sin(a) * r, p.pos[3]
				local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, 6.0, 3)
				if ok and type(gz) == "number" and gz == gz and not (gx == 0 and gy == 0) then
					x, y, z = gx, gy, gz
				end
				local h = math.floor(math.deg(math.atan2(-(x - p.pos[1]), y - p.pos[2]))) % 360     -- facing out
				vise.log(string.format("drug_dealer: CUST Y %d %.2f %.2f %.2f %d %s 0 5", G.slot + k - 1, x, y, z + 1, h,
					G.models[(k - 1) % #G.models + 1]))
			end
			if not GS.up then
				GS.up = true
				vise.log(TAG .. p.name .. "'s guards are posted")
			end
		end
	elseif GS.up and (d2 > G.leave * G.leave or im_men) then
		GS.up, GS.t = false, 0
		if not im_men then
			vise.log("drug_dealer: CUST Z")
		end
		vise.log(TAG .. p.name .. "'s guards stood down")
	end
end

local function pick()
	local best, bd = PLUGS[1], CONFIG.pick * CONFIG.pick
	for _, p in PLUGS do
		if not p.start and (known[p.id] or heard[p.id]) and #p.pos >= 3 then
			local dx, dy = p.pos[1] - px, p.pos[2] - py
			local d = dx * dx + dy * dy
			if d < bd then
				best, bd = p, d
			end
		end
	end
	if best ~= cur then
		cur = best
	end
	tell(cur)
	-- meeting one you heard of
	if not cur.start and not known[cur.id] and bd <= CONFIG.meet * CONFIG.meet then
		known[cur.id] = true
		heard[cur.id] = nil
		save()
		map_step()
		say("You met " .. cur.name .. ". He's on your map now." .. (cur.night and " He deals at night only." or "")
			.. ((cur.tier or 1) > tier and " He only sells to weight movers." or ""))
	end
end

-- ---- Imports ----
-- IM: d (drug), s (size) being chosen; o: the order { d, kg, due (tick it lands), till (tick it
-- is seized), x, y, z, prop, hit (ambush rolled), paying }
local IM = { d = 1, s = 1, o = nil, paying = false }
local function im_price()
	return IMPORT.drugs[IM.d][2] * IMPORT.sizes[IM.s]
end
local function im_save()
	local o = IM.o
	local t = o and { o.d, o.kg, math.max(0, math.floor(o.left)), o.state } or nil
	if o and o.to then       -- set 189z8: where the package goes
		table.insert(t, string.format("%.2f,%.2f,%.2f,%s", o.to[1], o.to[2], o.to[3], o.to_name or "your stash house"))
	end
	pcall(CONFIG.sv_set, "import", t and table.concat(t, ",") or "")
end
do
	local _, t = pcall(CONFIG.sv_get, "import")
	local d, kg, left, st = string.match(tostring(t or ""), "^(%d+),(%d+),(%d+),(%a+)")
	if d and IMPORT.drugs[tonumber(d)] then
		IM.o = { d = tonumber(d), kg = tonumber(kg), left = tonumber(left), state = st }
		local x, y, z, name = string.match(tostring(t), "^%d+,%d+,%d+,%a+,([-%d%.]+),([-%d%.]+),([-%d%.]+),(.+)$")
		if x then
			IM.o.to, IM.o.to_name = { tonumber(x), tonumber(y), tonumber(z) }, name
		end
		if st == "carry" then
			IM.o.state = "hand"      -- (set 189z14: a package from before is in your hand)
		end
		if (IM.o.state == "hand" or IM.o.state == "boot") and not IM.o.to then
			IM.o.state = "port"      -- (no place to take it: back to the port)
		end
	end
end
-- Set 189z8: your trap houses (drug_trap.luau) and the Plug's spot (drug_plug.luau)
local HOUSES, PLUG_HOME = {}, nil
pcall(vise.events.on, "drug_traps_own", function(t)
	local h = {}
	for name, x, y, z in string.gmatch(tostring(t), "([^;|]+)|([-%d%.]+),([-%d%.]+),([-%d%.]+)") do
		table.insert(h, { name = name, x = tonumber(x), y = tonumber(y), z = tonumber(z) })
	end
	HOUSES = h
end)
pcall(vise.events.on, "drug_plug_spots", function(t)
	local x, y = string.match(tostring(t), "^a|([-%d%.]+),([-%d%.]+)")
	if x then
		PLUG_HOME = { tonumber(x), tonumber(y) }
	end
end)
local function im_open()
	return IMPORT.on and known[IMPORT.needs] == true
end
local function im_rows(r)
	if not im_open() then
		return
	end
	local o = IM.o
	if o == nil then
		-- set 189v ("also add imports to the orders tab of the app"): the import rows have no "@",
		-- so the app shows them on ORDERS, not SPOTS
		-- set 189x ("the locations are too long ... show the location without it blocking the
		-- name"): the row is just the drug; where it comes from is said when you pick it
		table.insert(r, "Import " .. IMPORT.drugs[IM.d][1] .. ":" .. IMPORT.drugs[IM.d][2] .. ":1:imdrug")
		table.insert(r, "Import size, " .. IMPORT.sizes[IM.s] .. " kg:" .. im_price() .. ":1:imsize")
		table.insert(r, "Order the import:" .. im_price() .. ":1:imbuy")
	elseif o.state == "sea" then
		table.insert(r, "At sea, minutes:" .. math.max(1, math.ceil(o.left / 60)) .. ":2:imwait")
	elseif (o.state == "hand" or o.state == "boot") and o.to then
		local m = have and math.floor(math.sqrt((o.to[1] - px) ^ 2 + (o.to[2] - py) ^ 2)) or 0
		table.insert(r, (o.state == "boot" and "Package in the boot, home" or "Take the package home") .. ":" .. m .. ":2:imway")
	else
		local p = num(IMPORT.at)
		local m = have and math.floor(math.sqrt((p[1] - px) ^ 2 + (p[2] - py) ^ 2)) or 0
		table.insert(r, "Shipment at the port:" .. m .. ":2:imway")
	end
end
-- Set 189z7 ("where the old shipment was you left a object floating"): the plugin's "PROP D"
-- cannot delete what it made (the game deletes an object only for the script that owns it: set
-- 140), so the bales stayed. They are found here, claimed and deleted, as drug_cook.luau does.
local OLD_PORTS = { { -2817.70, 881.90, 3.80 } }     -- where imports landed before (set 182b-189z5)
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
		-- (the closest-object search ignores its radius: set 162) only ones really near the spot
		local okc, ox, oy, oz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		if not okc or type(ox) ~= "number" or (ox - x) ^ 2 + (oy - y) ^ 2 > r * r then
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
			pcall(N, "ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b,f32->", h, ox, oy, oz - 60, false, false, false, false, 0.0)
			break                   -- (the same one would be found again)
		end
		n += 1
	end
	if n > 0 then
		vise.log(TAG .. string.format("cleared %d of %s at %.1f %.1f %.1f", n, model, x, y, z))
	end
	return n
end
local function im_model(o)
	return o and IMPORT.pack[IMPORT.drugs[o.d][1]] or IMPORT.pack.other
end
local function im_prop(on)
	local p = num(IMPORT.at)
	-- set 189z7: a crate already standing there (left by a reload or the last shipment) goes first
	vise.log("drug_dealer: PROP D " .. IMPORT.slot)
	IM.inhand = nil
	sweep(p[1], p[2], p[3], 8, IMPORT.model)
	for _, m in IMPORT.pack do          -- (set 189z14: and a package left lying there)
		sweep(p[1], p[2], p[3], 8, m)
	end
	for _, m in IMPORT.old_packs do
		sweep(p[1], p[2], p[3], 8, m)
	end
	if on then
		local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", p[1], p[2], p[3], 40.0, 3)
		if ok and type(gz) == "number" and gz == gz and gx ~= 0 then
			p[1], p[2], p[3] = gx, gy, gz
		end
		vise.log(string.format("drug_dealer: PROP S %d %s %.2f %.2f %.2f 0", IMPORT.slot, im_model(IM.o), p[1], p[2], p[3]))
	end
	IM.prop = on
end
local im_blip = nil
local function im_mark(on)
	if im_blip then
		local b = buffer.create(4)
		buffer.writei32(b, 0, im_blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		im_blip = nil
	end
	if on then
		local p = num(IMPORT.at)
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", DM_ok and DMAP.style("port", "blip_style_objective") or vise.joaat("blip_style_objective"), p[1], p[2], p[3])
		if ok and type(id) == "number" and id ~= 0 then
			im_blip = id
			if not (DM_ok and DMAP.own("port")) then      -- (set 196c)
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_location_drugs"), true)
			end
			pcall(vise.events.emit, "drug_map", "n|" .. id .. "|Shipment|import")
		end
	end
end
local im_home_mark
local im_drop_prompt
local function im_done(text)
	pcall(vise.events.emit, "drug_import_carry", "0")
	pcall(im_home_mark, false)
	pcall(im_drop_prompt)
	IM.o, IM.hit, IM.trip, IM.act, IM.want, IM.car = nil, nil, nil, nil, nil, nil
	IM.omen = nil
	im_save()
	im_prop(false)
	im_mark(false)
	if route == "port" then
		route = nil
		vise.log("drug_dealer: ROUT 2 off")
	end
	if IM.men then
		IM.men = nil
		vise.log("drug_dealer: CUST Z")
	end
	say(text)
end
local function im_cmd(w)
	if not im_open() then
		return
	end
	if w == "imdrug" then
		IM.d = IM.d % #IMPORT.drugs + 1
		local d = IMPORT.drugs[IM.d]
		say(string.format("%s comes from %s, %s: $%s a kilo.", d[1], d[3], d[4],
			string.reverse((string.gsub(string.reverse(tostring(d[2])), "(%d%d%d)(%d)", "%1,%2")))))
	elseif w == "imsize" then
		IM.s = IM.s % #IMPORT.sizes + 1
	elseif w == "imbuy" and IM.o == nil and not IM.paying then
		IM.paying = true
		tip_wait = tick + 2600
		pcall(vise.events.emit, "drug_cmd", "p|lpay|" .. im_price())
		return
	elseif w == "imact" then          -- (the offline test's press of the prompt)
		IM.press = true
		return
	elseif w == "imway" and IM.o and (IM.o.state == "hand" or IM.o.state == "boot") and IM.o.to then
		local d = IM.o.to
		if route == "port" then
			route = nil
			IM.noroute = true
			vise.log("drug_dealer: ROUT 2 off")
			return say("The route is off.")
		end
		IM.noroute = nil
		route = "port"
		vise.log(string.format("drug_dealer: ROUT 2 %.2f %.2f %.2f", d[1], d[2], d[3]))
		return say("Route set to " .. (IM.o.to_name or "your stash house") .. ". Ask again to take it off.")
	elseif w == "imway" and IM.o and IM.o.state == "port" then
		if route == "port" then
			route = nil
			IM.noroute = true    -- set 189z5: you took it off; it is not put back on by itself
			vise.log("drug_dealer: ROUT 2 off")
			return say("The route is off.")
		end
		local p = num(IMPORT.at)
		IM.noroute = nil
		route = "port"
		vise.log(string.format("drug_dealer: ROUT 2 %.2f %.2f %.2f", p[1], p[2], p[3]))
		return say("Route set to the port. Ask again to take it off.")
	end
	rows_sent = nil
end
local function im_paid(yes)
	IM.paying = false
	if not yes then
		return
	end
	local w = IMPORT.wait
	IM.o = { d = IM.d, kg = IMPORT.sizes[IM.s], left = math.random(w[1], w[2]), state = "sea" }
	im_save()
	rows_sent = nil
	local m = math.ceil(IM.o.left / 60)
	local D = IMPORT.drugs[IM.d]
	say(string.format("Ordered %d kg of %s from %s for $%d. It's coming %s and lands at the port in about %d minute%s.",
		IM.o.kg, D[1], D[3], im_price(), D[4], m, m == 1 and "" or "s"))
end
-- Once a second.
-- Set 189z8: the package on the way home
-- Set 189z24 ("remove the package drop by the plug"): the marker was not taken off when this
-- file was loaded anew, so each reload during a drive left one behind (three stood on the Plug's
-- spot). It is taken off on unload now, and remembered ("drop_mark" = id,x,y): one left from
-- before is taken off at load, if a marker with that number still stands on that spot.
local home_blip = nil
local function blip_off(id)
	local b = buffer.create(4)
	buffer.writei32(b, 0, id)
	pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
end
do
	local ok, v = pcall(CONFIG.sv_get, "drop_mark")
	local id, x, y = string.match(ok and type(v) == "string" and v or "", "^(%-?%d+),(%-?[%d.]+),(%-?[%d.]+)$")
	if id then
		local okc, bx, by = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", tonumber(id))
		if okc and type(bx) == "number" and type(by) == "number" and math.abs(bx - tonumber(x)) < 2 and math.abs(by - tonumber(y)) < 2 then
			blip_off(tonumber(id))
			vise.log(TAG .. "a package drop marker left from before is taken off (" .. id .. ")")
		end
		pcall(CONFIG.sv_set, "drop_mark", "")
	end
end
im_home_mark = function(on)
	if home_blip then
		blip_off(home_blip)
		home_blip = nil
		pcall(CONFIG.sv_set, "drop_mark", "")
	end
	local o = IM.o
	if on and o and o.to then
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", DM_ok and DMAP.style("package", "blip_style_objective") or vise.joaat("blip_style_objective"), o.to[1], o.to[2], o.to[3])
		if ok and type(id) == "number" and id ~= 0 then
			home_blip = id
			pcall(CONFIG.sv_set, "drop_mark", string.format("%d,%.2f,%.2f", id, o.to[1], o.to[2]))
			if not (DM_ok and DMAP.own("package")) then      -- (set 196c)
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_cash_stash"), true)
			end
			pcall(vise.events.emit, "drug_map", "n|" .. id .. "|Package drop|import")
		end
	end
end
local function home_for(x, y)
	local best, bd = nil, 1e18
	for _, h in HOUSES do
		local d = (h.x - x) ^ 2 + (h.y - y) ^ 2
		if d < bd then
			best, bd = h, d
		end
	end
	if best then
		return { best.x, best.y, best.z }, best.name
	end
	if PLUG_HOME then
		local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", PLUG_HOME[1], PLUG_HOME[2], 5.0, 40.0, 3)
		return { PLUG_HOME[1], PLUG_HOME[2], (ok and type(gz) == "number" and gz == gz) and gz or 4.0 }, "the Plug"
	end
	return nil
end
-- ---- Set 189z14: the package in your hand and in the boot --------------------------------------
local P_ok, Prompt = pcall(require, "prompt_helpers")
local PK = {}        -- the import's one prompt: id, key (what it is for and where)
im_drop_prompt = function()
	if PK.id and P_ok then
		pcall(Prompt.remove, PK.id)
	end
	PK.id, PK.key = nil, nil
	IM.want = nil
end
local function im_prompt(key, words, x, y, z)
	if not P_ok or type(Prompt) ~= "table" or (PK.id and PK.key == key) or (PK.wait and tick < PK.wait) then
		return
	end
	if PK.id then
		pcall(Prompt.remove, PK.id)
	end
	local ok, id = pcall(Prompt.at, x, y, z, words)
	PK.id, PK.key = (ok and type(id) == "number") and id or nil, key
	PK.wait = PK.id == nil and tick + 43 * 3 or nil
	vise.log(TAG .. string.format("prompt \"%s\" at %.1f %.1f %.1f: %s", words, x, y, z, PK.id and "made" or ("not made: " .. tostring(id))))
end
local function now_ms()
	local ok, t = pcall(N, "MISC::GET_GAME_TIMER", "->i32")
	return (ok and type(t) == "number") and t or tick * 23
end
local function on_foot(ped)
	local ok, car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
	if ok and type(car) == "boolean" then
		return not car
	end
	local ok2, v = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)      -- (where the first gives no answer)
	return not (ok2 and type(v) == "string" and vise.native.handle_valid(v))
end
-- The package into your right hand (made out of sight under you first when there is none).
local function im_hold(o, fresh)
	if fresh then
		vise.log(string.format("drug_dealer: PROP S %d %s %.2f %.2f %.2f 0", IMPORT.slot, im_model(o), px, py, pz - 30))
	end
	local g = IMPORT.grip
	vise.log(string.format("drug_dealer: PROP A %d %s %.3f %.3f %.3f %.4f %.4f %.4f", IMPORT.slot, IMPORT.hand,
		g.off[1], g.off[2], g.off[3], math.rad(g.rot[1]), math.rad(g.rot[2]), math.rad(g.rot[3])))
	IM.inhand = true
end
local function car_ok(car)
	if type(car) ~= "string" or not vise.native.handle_valid(car) then
		return false
	end
	local ok, there = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", car)
	return ok and there ~= false
end
-- Where you stand to reach into the boot: `back` m behind the car's middle.
local function boot_at(car)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", car, true)
	local ok2, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", car)
	if not ok or type(x) ~= "number" then
		return nil
	end
	if not ok2 or type(fx) ~= "number" or type(fy) ~= "number" then
		fx, fy = 0, 1
	end
	local B = IMPORT.boot
	return x - fx * B.back, y - fy * B.back, z + B.up
end
local function boot_door(car, open)
	local B = IMPORT.boot
	if open then
		pcall(N, "VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", car, B.door, false, false)
	else
		pcall(N, "VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", car, B.door, false)
	end
end
local function boot_ratio(car)
	local ok, r = pcall(N, "VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", car, IMPORT.boot.door)
	return (ok and type(r) == "number") and r or -1
end
-- You have it: from the port to your hand (what set 189z8 did when you walked up to it).
local function im_take(ped, o)
	local to, to_name = home_for(px, py)
	if not to then
		return false
	end
	local kg, name = o.kg, IMPORT.drugs[o.d][1]
	local P = IMPORT.police
	local cops = math.random(1, 100) <= math.min(P.most, P.base + P.per_kg * kg)
	if IM.omen then
		cops = IM.omen.cops       -- (set 189z17: as you were told when it landed)
	end
	IM.omen = nil
	if cops then
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, P.stars)
		pcall(vise.events.emit, "drug_heat", "add|" .. P.heat .. "|the port")
	end
	local men = IM.men
	IM.men = nil      -- (the gang stays to fight: they go when you are gone)
	IM.zap = men and tick + 43 * 120 or nil
	IM.prop = false   -- (the one at the port is the one in your hand now)
	im_mark(false)
	o.state, o.to, o.to_name, o.left, o.loose = "hand", to, to_name, 0, nil
	IM.trip, IM.noroute = nil, nil
	if route == "port" then route = nil end      -- (carry_step routes you home)
	im_save()
	rows_sent = nil
	say(string.format("You've got the package: %d kg of %s. Put it in the boot of a car and drive it to %s.", kg, name, to_name)
		.. (cops and " The police were tipped off: lose them first." or "") .. (men and " Get out of there." or ""))
	return true
end
-- A press of the prompt starts one of IMPORT.pick / stow / take: the clip is asked for, played
-- when the game has it (or after 1.5 s without), and the package moves at its moment.
local function act_begin(kind, car)
	local c = IMPORT[kind]
	local d = vise.joaat(c.dict)
	pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", d)
	im_drop_prompt()
	IM.act = { kind = kind, d = d, c = vise.joaat(c.clip), t0 = now_ms(), car = car }
	vise.log(TAG .. "package: " .. kind .. " started")
end
local function hand_z(ped)
	local ok, i = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, IMPORT.hand_bone)
	if not ok or type(i) ~= "number" or i < 0 then
		return nil
	end
	local ok2, _, _, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
	return (ok2 and type(z) == "number") and z or nil
end
local function act_step(ped, o)
	local a = IM.act
	local t = now_ms()
	if not a.t1 then
		local ok, there = pcall(N, "STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", a.d)
		local got = ok and there == true
		if not got and t - a.t0 < 1500 then
			return
		end
		a.t1 = t
		local played = false
		if got then
			local p = buffer.create(0x90)
			buffer.writeu32(p, 0x08, a.d)
			buffer.writeu32(p, 0x0C, a.c)
			buffer.writef32(p, 0x14, 1.0)
			buffer.writef32(p, 0x18, 1.0)
			buffer.writef32(p, 0x20, 0.2)
			buffer.writef32(p, 0x24, 0.3)
			buffer.writei32(p, 0x28, -1)
			buffer.writeu32(p, 0x38, 0)          -- once, not looped
			played = pcall(N, "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", ped, p)
		end
		vise.log(TAG .. string.format("package: %s clip %08x %08x: %s", a.kind, a.d, a.c,
			played and "played" or got and "the game would not play it" or "its set did not load in 1.5 s"))
		if a.car and car_ok(a.car) then
			boot_door(a.car, true)
		end
		a.z0 = hand_z(ped)
		return
	end
	local e = (t - a.t1) / 1000
	if a.kind == "pick" then
		if not a.got then
			-- your hand at the bottom of its reach: the package is in it
			local z = hand_z(ped)
			if z and (a.low == nil or z < a.low) then
				a.low, a.low_at = z, e
			end
			local dipped = z and a.z0 and a.low and a.low < a.z0 - IMPORT.pick.dip and z > a.low + 0.03
			if dipped or e >= IMPORT.pick.latest then
				a.got = e
				im_hold(o, false)
				vise.log(TAG .. string.format("package: in your hand at %.2f s (%s; hand went %.2f m down, lowest at %.2f s)", e,
					dipped and "at the bottom of the reach" or "no reach seen: at the latest", (a.z0 and a.low) and a.z0 - a.low or -1, a.low_at or -1))
				if not im_take(ped, o) then
					vise.log(TAG .. "package: no place to take it")
				end
			end
		elseif e >= a.got + 0.3 then
			IM.act = nil
		end
	elseif a.kind == "stow" then
		if not a.got and e >= IMPORT.stow.at then
			a.got = e
			vise.log("drug_dealer: PROP D " .. IMPORT.slot)
			IM.inhand = nil
			o.state, o.loose = "boot", nil
			IM.car = a.car
			im_save()
			rows_sent = nil
			vise.log(TAG .. string.format("package: in the boot (boot door %d at %.2f)", IMPORT.boot.door, boot_ratio(a.car)))
			say("The package is in the boot. Drive it to " .. (o.to_name or "your trap house") .. ".")
		elseif a.got and e >= IMPORT.boot.shut then
			if car_ok(a.car) then boot_door(a.car, false) end
			IM.act = nil
		end
	elseif a.kind == "take" then
		if not a.got and e >= IMPORT.take.at then
			a.got = e
			im_hold(o, true)
			o.state = "hand"
			im_save()
			rows_sent = nil
			vise.log(TAG .. string.format("package: out of the boot (boot door %d at %.2f)", IMPORT.boot.door, boot_ratio(a.car)))
		elseif a.got and e >= IMPORT.boot.shut then
			if car_ok(a.car) then boot_door(a.car, false) end
			IM.act = nil
		end
	else
		IM.act = nil
	end
end
-- Every tick while a prompt is up or a clip runs.
local function im_fast(ped)
	local o = IM.o
	if o == nil then
		return
	end
	if IM.act then
		return act_step(ped, o)
	end
	local press = IM.press == true or (PK.id ~= nil and P_ok and Prompt.pressed(PK.id))
	IM.press = nil
	local w = IM.want
	if not press or w == nil then
		return
	end
	local ok, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not ok or type(x) ~= "number" or not on_foot(ped) then
		return
	end
	if (w.x - x) ^ 2 + (w.y - y) ^ 2 > w.reach * w.reach then
		return say(w.kind == "pick" and "Get closer to the package." or "Go to the back of the car.")
	end
	act_begin(w.kind, w.car)
end
-- Set 189z23 ("you should be able to put the package in any boot aswell"): the nearest car that
-- stands still and has a boot lid (door 5), within B.any metres of you. GET_CLOSEST_VEHICLE
-- "v3,f32,u64,i32->h" (position, radius, model 0 = any, flags 70), seen working in the game.
local function any_car()
	local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", px, py, pz, IMPORT.boot.any, "0x0", 70)
	if not ok or not car_ok(v) then
		return nil
	end
	local okd, door = pcall(N, "VEHICLE::_DOES_VEHICLE_HAVE_DOOR", "h,i32->b", v, IMPORT.boot.door)
	local oks, speed = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", v)
	if (okd and door == false) or (oks and type(speed) == "number" and speed > 1.0) then
		return nil
	end
	return v
end
-- Once a second with the package on the way: the prompt at your car's boot.
local function boot_offer(ped, o, foot)
	local B = IMPORT.boot
	local car = IM.car
	if foot and o.state == "hand" then      -- set 189z23: in your hand: the boot of the car you stand at, whoever's it is
		local v = any_car()
		if v and v ~= car then
			local ax, ay = boot_at(v)
			local bx, by = nil, nil
			if car_ok(car) then
				bx, by = boot_at(car)
			end
			if ax and (bx == nil or (ax - px) ^ 2 + (ay - py) ^ 2 < (bx - px) ^ 2 + (by - py) ^ 2) then
				car = v
			end
		end
	end
	if foot and not car_ok(car) then
		-- set 189z16 ("i cant put it ion the boot"): the car was only known once you had been seen
		-- in one WITH the package, so after driving to the port there was no prompt at its boot.
		-- The game is asked which vehicle you were last in.
		local okl, v = pcall(N, "PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
		if okl and car_ok(v) then
			car, IM.car = v, v
			vise.log(TAG .. "package: your car is the one you were last in")
		elseif tick >= (IM.nocar or 0) then
			IM.nocar = tick + 43 * 600
			say("The package goes in a boot: walk to the back of any parked car.")
		end
	end
	if not foot or not car_ok(car) then
		if PK.id then im_drop_prompt() end
		IM.want = nil
		return
	end
	local bx, by, bz = boot_at(car)
	if bx == nil or (bx - px) ^ 2 + (by - py) ^ 2 > B.show * B.show then
		if PK.id then im_drop_prompt() end
		IM.want = nil
		return
	end
	local kind = o.state == "hand" and "stow" or "take"
	im_prompt(string.format("%s %.0f %.0f", kind, bx, by), kind == "stow" and "Put the package in the boot" or "Take the package out", bx, by, bz)
	IM.want = { kind = kind, x = bx, y = by, reach = B.reach, car = car }
end

local function carry_step(ped, o)
	local D = IMPORT.deliver
	local tr = IM.trip
	if tr == nil then
		-- (after a reload: the trip's trouble is rolled again)
		local kg = o.kg
		tr = { t = 0, dist0 = math.sqrt((o.to[1] - px) ^ 2 + (o.to[2] - py) ^ 2),
			cops = math.random(1, 100) <= math.min(D.police.most, D.police.base + D.police.per_kg * kg)
				and math.random(D.police.after[1], D.police.after[2]) or nil,
			rob = math.random(1, 100) <= math.min(D.rob.most, D.rob.base + D.rob.per_kg * kg)
				and (D.rob.from + math.random() * (D.rob.to - D.rob.from)) or nil }
		IM.trip = tr
		vise.log(TAG .. string.format("package trip to %s, %.0f m: police %s, robbers %s", o.to_name or "?", tr.dist0,
			tr.cops and ("after " .. tr.cops .. " s") or "no", tr.rob and string.format("at %.0f%% of the way", tr.rob * 100) or "no"))
		pcall(vise.events.emit, "drug_import_carry", "0")       -- (set 189z14: no duffel on your back for it)
		im_home_mark(true)
		-- set 189z17 ("how do i know if people are gonna come for me" / "and yeah add a head up")
		local rob = tr.rob and tr.dist0 > 300
		say(tr.cops and rob and "Heads-up: somebody talked. The police will hear about this package, and a crew is waiting on your way."
			or tr.cops and "Heads-up: somebody talked. The police will hear about this package on the drive."
			or rob and "Heads-up: a crew knows about this package and is waiting on your way."
			or "Heads-up: nobody knows about this package. The drive looks clear.")
	end
	-- set 189z17: your trap houses are known now (the list comes every 10 s): the package goes
	-- to the nearest of them, not to the Plug
	if o.to_name == "the Plug" and #HOUSES > 0 then
		local to, to_name = home_for(px, py)
		if to and to_name ~= "the Plug" then
			o.to, o.to_name = to, to_name
			tr.dist0 = math.sqrt((to[1] - px) ^ 2 + (to[2] - py) ^ 2)
			im_home_mark(false)
			im_home_mark(true)
			if route == "port" then
				vise.log(string.format("drug_dealer: ROUT 2 %.2f %.2f %.2f", to[1], to[2], to[3]))
			end
			im_save()
			rows_sent = nil
			vise.log(TAG .. "package: the drop is now " .. to_name)
			say("The package goes to your " .. to_name .. ", not to the Plug. Follow the route.")
		end
	end
	tr.t += 1
	-- set 189z14: your car is the one you were last in; the package in your hand or its boot
	local foot = on_foot(ped)
	if not foot then
		local okv, v = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
		if okv and car_ok(v) and (o.state ~= "boot" or not car_ok(IM.car)) then
			IM.car = v
		end
		if o.state == "hand" and not o.loose then
			o.loose = true
			say("The package has to ride in the boot: get out and put it in at the back of the car.")
		end
	end
	if IM.act == nil then
		if o.state == "hand" and not IM.inhand then
			im_hold(o, true)         -- (after a reload)
		end
		if o.state == "boot" then
			if not car_ok(IM.car) then
				local okl, v = pcall(N, "PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
				if okl and car_ok(v) then
					IM.car = v
				else
					o.state = "hand"
					im_hold(o, true)
					im_save()
					rows_sent = nil
					say("Your car is gone: the package is in your hand.")
				end
			else
				local okw, wreck = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", IM.car)
				if okw and wreck == true then
					if route == "port" then route = nil; vise.log("drug_dealer: ROUT 2 off") end
					return im_done("Your car is wrecked, and the package went with it.")
				end
			end
		end
		boot_offer(ped, o, foot)
	end
	if home_blip == nil then im_home_mark(true) end
	if route == nil and not IM.noroute then
		route = "port"
		vise.log(string.format("drug_dealer: ROUT 2 %.2f %.2f %.2f", o.to[1], o.to[2], o.to[3]))
	end
	-- killed with it: it is gone
	local okd, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
	if okd and dead == true then
		if route == "port" then route = nil; vise.log("drug_dealer: ROUT 2 off") end
		local men = IM.men
		IM.men = nil
		IM.zap = men and tick + 43 * 60 or nil
		return im_done("You went down with the package: it's gone.")
	end
	local name = IMPORT.drugs[o.d][1]
	if tr.cops and tr.t >= tr.cops then
		tr.cops = nil
		local P = IMPORT.police
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, P.stars)
		pcall(vise.events.emit, "drug_heat", "add|" .. P.heat .. "|the import")
		say("Somebody tipped off the police about your package. Lose them before you go home.")
	end
	local d = math.sqrt((o.to[1] - px) ^ 2 + (o.to[2] - py) ^ 2)
	if tr.rob and tr.dist0 > 300 and d < tr.dist0 * (1 - tr.rob) and not IM.men then
		tr.rob = nil
		local R = D.rob
		local n = math.random(R.men[1], R.men[2])
		-- a point `ahead` m on, towards home
		local ux, uy = (o.to[1] - px) / math.max(d, 1), (o.to[2] - py) / math.max(d, 1)
		local cx, cy = px + ux * math.min(R.ahead, d * 0.5), py + uy * math.min(R.ahead, d * 0.5)
		local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", cx, cy, pz, 40.0, 3)
		local cz = pz
		if ok and type(gz) == "number" and gz == gz and not (gx == 0 and gy == 0) then cx, cy, cz = gx, gy, gz end
		vise.log("drug_dealer: CUST Z")
		for k = 1, n do
			local a = k / n * 2 * math.pi
			local x, y, z = cx + math.cos(a) * 4, cy + math.sin(a) * 4, cz
			local ok2, hx, hy, hz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, cz, 8.0, 3)
			if ok2 and type(hz) == "number" and hz == hz and not (hx == 0 and hy == 0) then x, y, z = hx, hy, hz end
			vise.log(string.format("drug_dealer: CUST Y %d %.2f %.2f %.2f %d %s 0 0", k, x, y, z + 1,
				math.floor(math.deg(math.atan2(-(px - x), py - y))) % 360, R.models[(k - 1) % #R.models + 1]))
		end
		vise.log("drug_dealer: CUST B")
		IM.men = true
		vise.log(TAG .. string.format("robbers: %d at %.1f %.1f %.1f", n, cx, cy, cz))
		say("Word got out about your package: a crew is waiting up ahead to take it.")
	end
	local stars = 0
	if d < D.near then
		local oks, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
		stars = (oks and type(n) == "number") and n or 0
	end
	local why = d < D.near and (IM.act and "" or o.state ~= "hand" and "Take the package out of the boot and carry it in."
		or not foot and "Get out and carry the package in."
		or o.loose and "The package has to ride in the boot: put it in at the back of the car, then take it out here."
		or stars > 0 and "Lose the police before you take the package in.") or nil
	if why and why ~= "" and tick >= (IM.nag or 0) then
		IM.nag = tick + 43 * 20
		say(why)
	end
	if d < D.near and not why then
		local kg = o.kg
		pcall(vise.events.emit, "drug_give", name .. "=" .. kg * 1000)
		if route == "port" then route = nil; vise.log("drug_dealer: ROUT 2 off") end
		local men = IM.men
		IM.men = nil
		IM.zap = men and tick + 43 * 120 or nil
		return im_done(string.format("You got the package to %s: %d kg of %s from %s is in the stash on you.",
			o.to_name or "your stash house", kg, name, IMPORT.drugs[o.d][3]))
	end
	if tr.t % 30 == 0 then im_save() end
end

local function im_step(ped)
	local o = IM.o
	if o == nil then
		return
	end
	if o.state == "hand" or o.state == "boot" then
		return carry_step(ped, o)
	end
	o.left -= 1
	if o.state == "sea" then
		if o.left <= 0 then
			o.state, o.left = "port", IMPORT.keep
			im_mark(true)
			IM.noroute = nil
			say("Your shipment from " .. IMPORT.drugs[o.d][3] .. " is at the port. Go and get it before it's seized: follow the route on your map.")
		end
		if o.left % 30 == 0 then im_save() end
		return
	end
	if not im_blip then im_mark(true) end
	if IM.omen == nil and IM.hit == nil then
		-- set 189z17: what waits at the port is rolled now, and you are told
		local A, P = IMPORT.ambush, IMPORT.police
		IM.omen = { hit = math.random(1, 100) <= math.min(A.most, A.base + A.per_kg * o.kg),
			cops = math.random(1, 100) <= math.min(P.most, P.base + P.per_kg * o.kg) }
		vise.log(TAG .. string.format("port: crew waiting %s, police watching %s", tostring(IM.omen.hit), tostring(IM.omen.cops)))
		say(IM.omen.hit and IM.omen.cops and "Heads-up: a crew is waiting for your shipment at the port, and the police are watching it. Go armed."
			or IM.omen.hit and "Heads-up: a crew is waiting for your shipment at the port. Go armed."
			or IM.omen.cops and "Heads-up: the police are watching your shipment. You'll have them on you the moment you take it."
			or "Heads-up: the port looks quiet.")
	end
	local p = num(IMPORT.at)
	-- set 189z5 ("you should get a waypoint to the port where you collect the import"): the GPS
	-- route to the port goes on by itself while the shipment waits there (and again after a reload)
	if route == nil and not IM.noroute then      -- (a route you set to a plug is left alone)
		route = "port"
		vise.log(string.format("drug_dealer: ROUT 2 %.2f %.2f %.2f", p[1], p[2], p[3]))
		vise.log(TAG .. "route to the port on")
		rows_sent = nil
	end
	local d2 = have and ((p[1] - px) ^ 2 + (p[2] - py) ^ 2) or 1e12
	if d2 < 250 * 250 and not IM.settled then
		-- set 189z6: the spot on walkable ground, so the crate, the route and the pickup agree
		local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", p[1], p[2], p[3], 40.0, 3)
		if ok and type(gz) == "number" and gz == gz and not (gx == 0 and gy == 0) then
			IM.settled = true
			IMPORT.at = string.format("%.2f,%.2f,%.2f", gx, gy, gz)
			vise.log(string.format("%sthe port spot put on walkable ground: %s (was %.2f,%.2f,%.2f)", TAG, IMPORT.at, p[1], p[2], p[3]))
			p = num(IMPORT.at)
			d2 = (p[1] - px) ^ 2 + (p[2] - py) ^ 2
			if IM.prop then im_prop(true) end
			im_mark(true)
			if route == "port" then
				vise.log(string.format("drug_dealer: ROUT 2 %.2f %.2f %.2f", p[1], p[2], p[3]))
			end
		end
	end
	if d2 < 250 * 250 and not IM.prop then
		im_prop(true)
	elseif d2 > 300 * 300 and IM.prop then
		im_prop(false)
	end
	local A = IMPORT.ambush
	if IM.hit == nil and d2 < A.range * A.range then
		if IM.omen then
			IM.hit = IM.omen.hit
		else
			IM.hit = math.random(1, 100) <= math.min(A.most, A.base + A.per_kg * o.kg)
		end
		if IM.hit then
			local n = math.min(8, 2 + o.kg)
			vise.log("drug_dealer: CUST Z")
			for k = 1, n do
				local a = k / n * 2 * math.pi
				local x, y = p[1] + math.cos(a) * 12, p[2] + math.sin(a) * 12
				local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, p[3], 10.0, 3)
				local z = p[3]
				if ok and type(gz) == "number" and gz == gz and gx ~= 0 then x, y, z = gx, gy, gz end
				vise.log(string.format("drug_dealer: CUST Y %d %.2f %.2f %.2f %d %s 0 0", k, x, y, z + 1,
					math.floor(math.deg(math.atan2(-(p[1] - x), p[2] - y))) % 360, A.models[(k - 1) % #A.models + 1]))
			end
			vise.log("drug_dealer: CUST B")
			IM.men = true
			say("Somebody talked: a gang is waiting at the port for your shipment.")
		end
	end
	if IMPORT.deliver then
		-- set 189z14: you pick the package up yourself (Triangle), with the game's clip
		local K = IMPORT.pick
		if IM.act == nil then
			if d2 < K.show * K.show and IM.prop and on_foot(ped) and home_for(px, py) then
				if P_ok and type(Prompt) == "table" then
					im_prompt("pick " .. IMPORT.at, "Pick up the package", p[1], p[2], p[3] + 0.25)
					IM.want = { kind = "pick", x = p[1], y = p[2], reach = K.reach }
				elseif d2 < K.reach * K.reach then
					act_begin("pick")        -- (no prompts here: picked up as you reach it)
				end
			elseif PK.id then
				im_drop_prompt()
			end
		end
		if o.left <= 0 then
			im_done("You left your shipment at the port too long: it was seized.")
		elseif o.left % 30 == 0 then
			im_save()
		end
		return
	end
	if d2 < 4 * 4 then
		local kg, name = o.kg, IMPORT.drugs[o.d][1]
		pcall(vise.events.emit, "drug_give", name .. "=" .. kg * 1000)
		local P = IMPORT.police
		local cops = math.random(1, 100) <= math.min(P.most, P.base + P.per_kg * kg)
		if cops then
			pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, P.stars)
			pcall(vise.events.emit, "drug_heat", "add|" .. P.heat .. "|the port")
		end
		local men = IM.men
		IM.men = nil      -- (the gang stays to fight: they go when you are gone)
		im_done(string.format("You took %d kg of %s from %s off the port. It's in the stash on you.", kg, name, IMPORT.drugs[o.d][3])
			.. (cops and " The police were tipped off: lose them." or "") .. (men and " Get out of there." or ""))
		IM.zap = men and tick + 43 * 120 or nil
	elseif o.left <= 0 then
		im_done("You left your shipment at the port too long: it was seized.")
	elseif o.left % 30 == 0 then
		im_save()
	end
end

-- Set 189z14: caught with the package (drug_dealer.luau says when you are arrested or killed).
pcall(vise.events.on, "drug_lost", function(why)
	local o = IM.o
	if o and (o.state == "hand" or o.state == "boot") then
		if route == "port" then route = nil; vise.log("drug_dealer: ROUT 2 off") end
		local men = IM.men
		IM.men = nil
		IM.zap = men and tick + 43 * 60 or nil
		im_done(tostring(why) == "arrested" and "The police got you with the package: it's gone." or "You went down with the package: it's gone.")
	end
end)

-- ---- The app's SPOTS rows ("@name:n:can:word", drug_plug.luau adds them to its own) ----
local function rows()
	local r = {}
	for _, p in PLUGS do
		if not p.start and (known[p.id] or heard[p.id]) then
			local x, y = p.pos[1], p.pos[2]
			if not known[p.id] then x, y = heard[p.id][1], heard[p.id][2] end
			local m = have and math.floor(math.sqrt((x - px) ^ 2 + (y - py) ^ 2)) or 0
			table.insert(r, "@" .. (known[p.id] and ("Plug, " .. p.name) or "Rumour, find the plug") .. ":" .. m .. ":2:pway" .. p.id)
		end
	end
	if #unheard() > 0 then
		table.insert(r, "@Buy a plug tip:" .. CONFIG.tip .. ":1:ptip")
	end
	-- set 189y (the user: "remove the option to change the plugs location"): the set 182l Move
	-- rows are gone; plugs stay at their own spots
	im_rows(r)
	local t = #r > 0 and ("|" .. table.concat(r, "|")) or ""
	if t ~= rows_sent then
		rows_sent = t
		-- (the log cuts long lines)
		pcall(vise.events.emit, "drug_plugs_rows", t)
	end
end

local function way(id)
	local p = by_id(id)
	if p == nil or (not known[id] and not heard[id]) then
		return
	end
	if route == id then
		route = nil
		vise.log("drug_dealer: ROUT 2 off")
		return say("The route is off.")
	end
	local x, y = p.pos[1], p.pos[2]
	if not known[id] then x, y = heard[id][1], heard[id][2] end
	route = id
	vise.log(string.format("drug_dealer: ROUT 2 %.2f %.2f %.2f", x, y, p.pos[3]))
	say("Route set to " .. (known[id] and p.name or "the rumour's marker") .. ". Ask again to take it off.")
end

pcall(vise.events.on, "drug_cmd", function(text)
	local w = string.match(tostring(text), "^p|(%a+)$")
	if w == "ptip" then
		if #unheard() == 0 then
			return say("Nobody has a tip for you: you know every plug there is.")
		end
		tip_wait = tick + 2600
		pcall(vise.events.emit, "drug_cmd", "p|lpay|" .. CONFIG.tip)
	elseif w and string.sub(w, 1, 4) == "pway" then
		way(string.sub(w, 5))
	elseif w and string.sub(w, 1, 2) == "im" then
		im_cmd(w)
		rows()
	end
end)
pcall(vise.events.on, "drug_ptip_paid", function(text)
	if tip_wait == nil then return end
	tip_wait = nil
	if IM.paying then
		return im_paid(text == "1")
	end
	if text ~= "1" then return end
	local list = unheard()
	if #list > 0 then
		hear(list[math.random(1, #list)], "Paid $" .. CONFIG.tip .. " for a tip")
	end
end)
pcall(vise.events.on, "drug_sold_cash", function()
	local now = tick / 43
	if now - last_rumour < CONFIG.rumour_gap or math.random(1, 100) > CONFIG.rumour then
		return
	end
	local list = unheard()
	if #list > 0 then
		last_rumour = now
		hear(list[math.random(1, #list)], "Your customer told you about a plug")
	end
end)
pcall(vise.events.on, "drug_plug_spent", function(text)
	local id, n = string.match(tostring(text), "^(%a)|(%d+)")
	local p = id and by_id(id)
	if p == nil or p.start then return end
	local before = discount(p)
	spent[id] = (spent[id] or 0) + tonumber(n)
	save()
	if (p.heat or 0) > 0 then
		pcall(vise.events.emit, "drug_heat", "add|" .. p.heat .. "|" .. p.name)
	end
	if discount(p) > before then
		say(p.name .. " trusts you more. His prices come down for you from now on.")
	end
end)
pcall(vise.events.on, "drug_rep", function(text)
	tier = tonumber(text) or tier
end)
pcall(vise.events.on, "drug_ui", function(text)
	if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
		rows_sent, sent = nil, ""
	end
end)

pcall(vise.on_unload, function()
	for id in blip do unblip(blip, id) end
	for id in mid do unblip(mid, id) end
	if route then vise.log("drug_dealer: ROUT 2 off") end
	im_mark(false)
	im_home_mark(false)
	if IM.prop then vise.log("drug_dealer: PROP D " .. IMPORT.slot) end
end)

vise.log(TAG .. "loaded: " .. (#PLUGS - 1) .. " plugs to find")

vise.on_tick(function()
	CONFIG.sv_step()      -- set 220: one waiting save a tick
	if not CONFIG.enabled then
		return
	end
	tick += 1
	if tick == 40 then
		pcall(vise.events.emit, "drug_rep_ask", "")
	end
	if IM.o and (IM.act or PK.id or IM.press) then       -- set 189z14: the prompt and the clips, every tick
		local okf, pf = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if okf and vise.native.handle_valid(pf) then
			local okr, err = pcall(im_fast, pf)
			if not okr and tick % 430 == 1 then
				vise.log(TAG .. "import: " .. tostring(err))
			end
		end
	end
	if tick % 43 ~= 21 then
		return
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		return
	end
	local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	have = ok2 and type(x) == "number" and type(y) == "number"
	if have then
		px, py, pz = x, y, z
		pick()
		pcall(guard_step, IM.men)
		if tick % (43 * 5) < 43 then
			for _, o in OLD_PORTS do
				if (o[1] - px) ^ 2 + (o[2] - py) ^ 2 < 200 * 200 then
					pcall(sweep, o[1], o[2], o[3], 10, IMPORT.model)
				end
			end
		end
		if route and route ~= "port" then
			local p = by_id(route)
			local tx, ty = p.pos[1], p.pos[2]
			if not known[route] and heard[route] then tx, ty = heard[route][1], heard[route][2] end
			if (tx - px) ^ 2 + (ty - py) ^ 2 < 400 or (not known[route] and not heard[route]) then
				route = nil
				vise.log("drug_dealer: ROUT 2 off")
			end
		end
	end
	if tick % (43 * 5) == 21 then
		map_step()
		rows()
	end
	-- set 189z: the plugs' spots and the port, so drug_orders.luau sends no customer there
	if tick % (43 * 10) == 21 then
		local t = {}
		for _, p in PLUGS do
			if not p.start and #p.pos >= 2 then
				table.insert(t, string.format("%.1f,%.1f", p.pos[1], p.pos[2]))
			end
		end
		local ix, iy = string.match(IMPORT.at, "^([-%d%.]+),([-%d%.]+)")
		if ix then
			table.insert(t, ix .. "," .. iy)
		end
		pcall(vise.events.emit, "drug_plug_spots", "p|" .. table.concat(t, ";"))
	end
	if tip_wait and tick > tip_wait then
		tip_wait, IM.paying = nil, false
	end
	if tick % 43 == 21 and IM.o then      -- (this part of the tick runs once a second)
		im_step(ped)
		if tick % (43 * 10) == 21 then rows() end
	end
	if IM.zap and tick > IM.zap then
		IM.zap = nil
		vise.log("drug_dealer: CUST Z")
	end
end)
