-- VICEHUSTLING, script set 176: trap houses, bought at the house, with a door you can lock.
--
-- The user (2026-12-14): "use the way [PandaMart] does properties in my dealing mod so that you
-- can buy traphouses", kept in the mod's own save, "the trap houses [should] have map markers
-- and use ... houses good for growing and cooking", and "limit [drug labs] to traphouses bought".
-- Set 175: the old four (Key Lento, Key Lento Beach, Southside garage, Pegassi; teleport doors)
-- are gone. The user walked into a house in Little Cuba ("the one i went into was good i need
-- more like that"), and chose "Replace all 4 with House A ones": every trap house is now a real
-- building of that layout (interior type 58ccc69c, found by the map scan in zz_interiors.luau).
--
-- You walk in and out through the building's own door: nothing teleports. You are "in" a house
-- when the game puts you in its interior (GET_INTERIOR_FROM_ENTITY equals the interior at the
-- house's place). Inside one of yours, TRAP's SPOTS page can set up drug labs (drug_dealer.luau
-- refuses them anywhere else), and plant pots and cook gear go at those labs as before. What you
-- stash at a lab in a house is that house's own stash.
--
-- Buying: walk into a house for sale (or stand right at it) and pick "Buy <its name>" on TRAP's
-- SPOTS page. It is paid from BuckMe (drug_plug.luau, "p|tpay|<n>", answered on
-- "drug_trap_paid"). The rows reach the app through "drug_trap_rows"; drug_dealer.luau is told
-- which house you are in ("drug_house").
--
-- Set 176 (user: "make them actually buyable and once bought the door is your and you can lock
-- and unlock the door with a prompt"): inside a house for sale the game's own prompt says
-- "Buy <name> $<price>" (the SPOTS row stays too). Set 176c (user: "it should be a prompt over the
-- door you need to hold triangle to lock or first time hold triangle to buy"): the mod finds each
-- house's front door itself (see "The front doors" below) and puts the prompt over it: hold
-- Triangle to buy, then to lock / unlock. Where the model search finds none, short rays around
-- you find it as you walk up to it (set 176e). Locking sets the game's own door flag 0x10
-- (OBJECT::_SET_DOOR_FLAG_ENABLED; OBJECT::_IS_LOCKED_DOOR reads the same bit, both read out of the
-- exe 2026-12-14) and closes the door; the lock is put back whenever the game has let it go.
-- UNSEEN in the game: whether the search finds the doors, and whether the flag holds them shut.
--
-- Edit CONFIG below and save: the file reloads live. What you own is kept (storage "owned2"),
-- the doors found too (storage "doors2").

local CONFIG = {
	enabled = true,
	-- The houses: the interior's place (x, y, z; from the map scan; for a building with an upstairs
	-- unit, the downstairs one). The marker goes there. A saved house names its place by its number
	-- here: add new places at the end.
	spots = {
		{ name = "Little Cuba Trap House", price = 40000, at = { -1164.80, -204.41, 5.08 } },      -- the one the user went into
		{ name = "Southside Trap House", price = 10000, at = { -1453.07, -1291.68, 2.62 } },       -- by Slator Towing
		{ name = "Midtown Trap House", price = 15000, at = { -980.80, 1487.21, 6.54 } },           -- by Ziggy's Auto Shop
		{ name = "Airport Trap House", price = 20000, at = { -1643.93, -580.18, 5.16 } },          -- by Hangar Services Vice
		{ name = "Downtown South Trap House", price = 25000, at = { -1297.75, -769.05, 2.63 } },    -- by Velvet Palm Motel
		{ name = "South Beach Trap House", price = 60000, at = { 1805.97, 24.03, 5.06 } },          -- by Sixth & Harper
	},
	-- What you had paid for a house of the old four (storage "owned") goes to this house, once.
	carry_to = 1,
	buy_range = 20,                    -- metres from a house's place within which you can buy it from outside (the TRAP row; the door prompt is the main way)
	icon = "blip_cash_stash",          -- the markers' picture: a house with a dollar sign
	buy_prompt = false,                -- set 176f: "you should buy the traphouse through the app": no Buy prompt                 -- set 176: the game's prompt "Buy <name> $<price>" inside a house for sale
	door_prompt = 3,                   -- the door's prompt shows within this many metres of the door
	scan_range = 70,                   -- a house's door is looked for once you are this close (the game has loaded it)
	scan_close = 15,                   -- and once more from this close if it was not found from farther
	scan_per_tick = 150,               -- door models asked about each tick while looking
	rays = true,                       -- set 176e: find front doors with short rays around you
	ray_range = 30,
	front_near = 8,                    -- a door hit from outside within this many metres of a house's place is its front door
	ray_find = 6,                      -- a found door is looked for again with rays from this close                    -- near a house whose front door is not known, within this many metres of its place
	ray_length = 4,
	ray_flags = -1,                    -- what the rays hit: everything
	ray_options = 0,
	hold_key = 0xC6,                   -- Triangle / Y (Windows' gamepad code, answered by the plugin)
	hold_seconds = 1.0,
	flash_ticks = 90,                  -- set 176j: how long "Locked" / "Unlocked" shows after a hold
	start_locked = true,               -- set 176j: "it should be locked at the start": doors of yours locked at every load and when bought
	route_end = 20,
	in_house = 15,                     -- set 176i: in an interior this close to a house's place = in that house
	stove_ray = 8,                     -- set 176h: how far the rays look for the cooker inside
	lab_up = 0.9,                      -- the drug lab's mark over the cooker's foot (a lab you mark is at your waist)                    -- the GPS route to a house of yours goes when you are this close
	home_away = 25,                    -- set 176p: no home lab looked for this near a trap house
	home_known = 15,                   -- nor this near a home cooker already found
	home_rays = 270,                   -- rays from one 4 m square of a building before it is given up on (about 3 s)
	clear_near = 60,                   -- set 176o: people inside a trap house are taken away while you are this near
	clear_r = 11,                      -- within this of its place, in an interior (176x: was 10; the grid reaches 10 m)
	clear_batch = 12,                  -- set 176x: grid points asked a step
	mission_wait = 430,                -- set 176y: a mission person goes only after 10 s inside (not your side by then)
	prompt_up = 0.95,                  -- the lock prompt's height over the door's foot (was 1.2: "abit to high"; 0.8 -> 0.95: "a tiny bit up")                -- how long to hold it
	door_flag = 0x10,                  -- the game's "locked" door flag (bit 0 of the door's flags)
	door_tip_every = 600,              -- (unused since set 176e)
	style = "blip_style_objective",
	ticks_per_second = 30,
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

local TAG = "drug_trap: "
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
local P_ok, Prompt = pcall(require, "prompt_helpers")
local D_ok, DOORS = pcall(require, "drug_doors")
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
if not D_ok or type(DOORS) ~= "table" then
	DOORS = {}
	vise.log("drug_trap: lib\\drug_doors.luau is missing: front doors are not looked for")
end
local COMPASS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }

local tick = 0
local own = {}             -- [spot number] = what was paid
local blips = {}           -- [spot number] = the marker
local marked = {}          -- [spot number] = "o" (owned) or "s" (for sale): what its marker shows
local inn_of = {}          -- [spot number] = its interior (0: the game has none there now)
local px, py, pz = 0, 0, 0
local have_pos, in_car = false, false
local here = nil           -- the house of yours you are in (spot number)
local inside = nil         -- the house you are in, yours or not (spot number; set 176)
local at_door = nil        -- the house you are in or right at, yours or not (spot number)
local want = nil           -- what the app asked for: "tbuy", "tw<letter>"
local pending = nil        -- { spot, price, at }: a house being paid for
local answer = nil         -- drug_plug.luau's word on the payment: "1" or "0"
local rows_sent, house_sent = nil, nil
local doors = {}           -- [spot number] = { locked, list = { { model = "0x...", x, y, z }, ... } }: its front door
local scanned = {}         -- [spot number] = true: looked for this session
local stoves = {}          -- [spot number] = { x, y, z }: its cooker, with its drug lab (set 176h)
local learned = {}         -- door models learned by a ray (storage "door_models"): looked for first
do
	local ok, text = pcall(CONFIG.sv_get, "door_models")
	if ok and type(text) == "string" then
		for m in string.gmatch(text, "0x%x+") do
			table.insert(learned, m)
		end
	end
end
local SC = { k = nil, i = 1, found = {} }      -- the house being looked at for its door
local frozen = {}          -- [door handle] = true: frozen by the mod this session (set 176j)
-- Set 176m ("move the unlock prompt to the middle of the door"): a map door's origin is its hinge,
-- so the prompt went on the door's edge. Its model's size (MISC::GET_MODEL_DIMENSIONS, the two
-- corners as floats: 4 or 8 bytes apart, whichever gives a door's size) gives its middle, turned
-- into the world with the door: the prompt stands there, `prompt_up` over the door's foot.
local mids = {}            -- [door handle] = { x, y, z }
local function door_mid(ent)
	if mids[ent] == false then
		return nil
	elseif mids[ent] then
		return mids[ent][1], mids[ent][2], mids[ent][3]
	end
	local okm, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", ent)
	if not okm or model == nil then
		return nil
	end
	local lo, hi = buffer.create(32), buffer.create(32)
	local ok = pcall(N, "MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, lo, hi)
	if not ok then
		return nil
	end
	for _, step in { 4, 8 } do
		local a = { buffer.readf32(lo, 0), buffer.readf32(lo, step), buffer.readf32(lo, 2 * step) }
		local b = { buffer.readf32(hi, 0), buffer.readf32(hi, step), buffer.readf32(hi, 2 * step) }
		local wide = math.max(b[1] - a[1], b[2] - a[2])
		local tall = b[3] - a[3]
		if wide > 0.3 and wide < 2.5 and tall > 1.4 and tall < 3.6 then
			local okw, x, y, z = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ent,
				(a[1] + b[1]) / 2, (a[2] + b[2]) / 2, a[3] + CONFIG.prompt_up)
			if okw and type(x) == "number" and (x ~= 0 or y ~= 0) then
				mids[ent] = { x, y, z }
				vise.log(TAG .. string.format("the door is %.2f m wide, %.2f m tall: its prompt in the middle, at %.2f %.2f %.2f",
					wide, tall, x, y, z))
				return x, y, z
			end
		end
	end
	vise.log(TAG .. "the door's size was not read: its prompt stays on the door's edge")
	mids[ent] = false
	return nil
end
local D = { ent = nil, spot = nil, id = nil, words = nil, held = 0, tipped = {}, aim_said = false }
local B = { id = nil, spot = nil, said = nil }      -- the Buy prompt shown now

local function save()
	local parts = {}
	for k, paid in own do
		table.insert(parts, k .. ":" .. paid)
	end
	pcall(CONFIG.sv_set, "owned2", table.concat(parts, ";"))
end

do
	local ok, text = pcall(CONFIG.sv_get, "owned2")
	if ok and type(text) == "string" then
		for k, paid in string.gmatch(text, "(%d+):(%d+)") do      -- "<spot>:<paid>;..."
			if CONFIG.spots[tonumber(k)] then
				own[tonumber(k)] = tonumber(paid)
			end
		end
	else
		-- First load of set 175: a house of the old four bought is carried over (the user owned the
		-- old Southside garage, $40,000).
		local ok2, old = pcall(CONFIG.sv_get, "owned")
		local paid = 0
		if ok2 and type(old) == "string" then
			for _, p in string.gmatch(old, "(%d+):(%d+)") do
				paid += tonumber(p) or 0
			end
		end
		if paid > 0 and CONFIG.spots[CONFIG.carry_to] then
			own[CONFIG.carry_to] = paid
			vise.log(TAG .. string.format("the old trap house (%d paid) carried over to %s", paid, CONFIG.spots[CONFIG.carry_to].name))
		end
		save()
	end
end

local function doors_save()
	local parts = {}
	for k, d in doors do
		local p = { k .. "|" .. (d.locked and 1 or 0) }
		for _, it in d.list do
			table.insert(p, string.format("%s,%.2f,%.2f,%.2f", it.model, it.x, it.y, it.z))
		end
		table.insert(parts, table.concat(p, "|"))
	end
	pcall(CONFIG.sv_set, "doors2", table.concat(parts, ";"))
end

do
	local ok, text = pcall(CONFIG.sv_get, "doors2")
	if ok and type(text) == "string" then
		for entry in string.gmatch(text, "[^;]+") do
			local k, l, rest = string.match(entry, "^(%d+)|(%d)(.*)$")
			k = tonumber(k)
			if k and CONFIG.spots[k] then
				local list = {}
				for m, x, y, z in string.gmatch(rest, "|(0x%x+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)") do
					table.insert(list, { model = m, x = tonumber(x), y = tonumber(y), z = tonumber(z) })
				end
				if #list > 0 then
					-- set 176j: a door of yours starts every load locked ("it should be locked at the start")
					doors[k] = { locked = l == "1" or (CONFIG.start_locked and own[k] ~= nil), list = list }
				end
			end
		end
	end
end

local function say(text)
	vise.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

local function money(n)
	local s = string.reverse(tostring(math.floor(n)))
	s = string.reverse((string.gsub(s, "(%d%d%d)", "%1,")))
	return "$" .. (string.sub(s, 1, 1) == "," and string.sub(s, 2) or s)
end

-- A house's id for its stash in drug_dealer.luau ("kept<id>_..."): apart from the old houses' 1-6.
-- (The old four were 101-104 and held nothing.)
local function id_of(k)
	return 100 + k
end

local function metres(k)
	local a = CONFIG.spots[k].at
	return math.sqrt((a[1] - px) ^ 2 + (a[2] - py) ^ 2)
end

-- Each house's interior, asked of the game now and then (the same number across game restarts
-- in the tests, but not counted on).
local function interiors()
	for k, s in CONFIG.spots do
		local ok, inn = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", s.at[1], s.at[2], s.at[3])
		inn_of[k] = (ok and type(inn) == "number") and inn or 0
	end
end

-- ---- The markers ---------------------------------------------------------------------------
-- One of the game's own at each house: "<name> (for sale)", or "<name>" once yours.
-- drug_ui.luau gives it its name. Made once and kept (a new one shows "new" effects), made again
-- when the game dropped it or when the house changed hands.
local function blip_drop(k)
	local id = blips[k]
	if id then
		local b = buffer.create(4)
		buffer.writei32(b, 0, id)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then
			vise.log("drug_dealer: UNBL " .. id)      -- the plugin takes it off
		end
		blips[k], marked[k] = nil, nil
	end
end

local function blip_make(k)
	local s = CONFIG.spots[k]
	-- set 176m ("i want the traphouse markers to be on the door"): every house is marked at its
	-- front door once that is found (176k put yours on the drug lab, on top of the lab's own
	-- "Drug lab" marker: two markers in one place); the GPS route still goes to the drug lab.
	local d = doors[k]
	local at = d and { d.list[1].x, d.list[1].y, d.list[1].z } or s.at
	if DM_ok and not DMAP.ready(tick) then
		return      -- set 196: the markers' styles are not known yet
	end
	local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
		DM_ok and DMAP.style("trap", CONFIG.style) or vise.joaat(CONFIG.style), at[1], at[2], at[3])
	if ok and type(id) == "number" and id ~= 0 then
		blips[k], marked[k] = id, own[k] and "o" or "s"
		if not (DM_ok and DMAP.own("trap")) then      -- (set 196c: the style has its own picture)
			pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat(CONFIG.icon), true)
		end
		pcall(vise.events.emit, "drug_map", "n|" .. id .. "|" .. (own[k] and s.name or (s.name .. " (for sale)")) .. "|trap" .. k)
		vise.log(TAG .. string.format("marker %d at %s (%s)", id, s.name, own[k] and "yours" or "for sale"))
	end
end

local function blips_keep()
	for k in CONFIG.spots do
		local ok, there = blip_there(blips[k] or 0)
		if blips[k] and marked[k] ~= (own[k] and "o" or "s") then
			blip_drop(k)
		end
		if not blips[k] or (ok and there == false) then
			blips[k] = nil
			blip_make(k)
		end
	end
end

-- ---- Where you are -------------------------------------------------------------------------
local function look(ped)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	have_pos = ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and x == x
	if not have_pos then
		return
	end
	px, py, pz = x, y, z
	local ok2, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	in_car = ok2 and foot == false
	local ok3, inn = pcall(N, "INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped)
	inn = (ok3 and type(inn) == "number") and inn or 0
	here, at_door, inside = nil, nil, nil
	for k, s in CONFIG.spots do
		-- Set 176i: the interior at a house's place is the one of the floor it was taken on (Little
		-- Cuba's ground floor and kitchen are another), so any interior within in_house metres of
		-- the place counts as being in it.
		local near = inn ~= 0 and metres(k) <= CONFIG.in_house and math.abs(s.at[3] - pz) < 6
		-- set 176p: the same interior number counts only near the house (a far home could share it)
		if inn ~= 0 and ((inn_of[k] == inn and metres(k) <= 60) or near) then
			at_door, inside = k, k
			if own[k] then
				here = k
			end
		elseif at_door == nil and metres(k) <= CONFIG.buy_range and math.abs(s.at[3] - pz) < 6 then
			at_door = k
		end
	end
end

-- ---- The app's rows (page SPOTS) ------------------------------------------------------------
-- "|@<name>:<number>:<kind>:<word>": kind 1 a price to pay, 0 the same but not now, 2 metres
-- away, 3 you are there. The word comes back as "drug_cmd" "p|<word>". No ":" in a name.
local function rows()
	local out = ""
	if at_door ~= nil and not own[at_door] then
		local s = CONFIG.spots[at_door]
		out = "|@Buy " .. s.name .. ":" .. s.price .. ((in_car or pending ~= nil) and ":0" or ":1") .. ":tbuy"
	end
	for k, s in CONFIG.spots do
		if own[k] then
			out ..= "|@" .. s.name .. ":" .. (math.floor(metres(k) / 10 + 0.5) * 10) .. (k == here and ":3" or ":2")
				.. ":tw" .. string.char(96 + k)
		elseif k ~= at_door then
			out ..= "|@" .. s.name .. " (for sale):" .. (math.floor(metres(k) / 10 + 0.5) * 10) .. ":2:tw" .. string.char(96 + k)
		end
	end
	return out
end

-- ---- Buying ----------------------------------------------------------------------------------
local function buy(k)
	k = k or at_door
	local s = k and CONFIG.spots[k]
	if not s or own[k] then
		say("Walk into a trap house for sale to buy it: they are on your map (the houses with a dollar sign).")
	elseif pending ~= nil then
		say("Still paying for the last one...")
	elseif in_car then
		say("Get out of the vehicle first.")
	else
		pending = { spot = k, price = s.price, at = tick }
		pcall(vise.events.emit, "drug_cmd", "p|tpay|" .. s.price)
	end
end

local function bought()
	local p = pending
	pending = nil
	if p == nil or own[p.spot] then
		return
	end
	own[p.spot] = p.price
	save()
	if doors[p.spot] ~= nil and CONFIG.start_locked then
		doors[p.spot].locked = true       -- set 176j: locked from the start
		doors_save()
	end
	blip_drop(p.spot)
	blip_make(p.spot)
	local s = CONFIG.spots[p.spot]
	vise.log(TAG .. string.format("bought %s for %d", s.name, p.price))
	say(s.name .. " is yours (" .. money(p.price) .. " from BuckMe). Its drug lab is on the cooker inside: "
		.. "go in and it is there.")
end

-- ---- The front doors (set 176c) ---------------------------------------------------------------
-- The mod is not told where a house's door is. Near a house it asks the game for the nearest
-- object of each door model the game has (lib\drug_doors.luau, about 1,200), keeps those within
-- 25 m, and takes as the front door the one with the house's interior on one side and not on the
-- other (a door between two rooms has the house on both sides); of several, the one nearest the
-- house's place, with its other half if it is a double door. Every door found is logged.
-- Over the door of a house of yours the game's prompt "Hold to lock" / "Hold to unlock" (houses are bought in the app, set 176f);
-- The game's world prompt only knows presses: the hold is the mod's,
-- Triangle (pad code 0xC6, answered by the plugin) held for CONFIG.hold_seconds; on a keyboard the
-- prompt's own press does it.
local function prompt_drop(P)
	if P.id ~= nil and P_ok then
		pcall(Prompt.remove, P.id)
	end
	P.id = nil
end

local function door_no(ent)
	-- 64 bits (set 176f): as a Luau number it lost its last digits and named no door, so the lock
	-- never took ("locked false" in the game); kept as the "0x..." text VISE gives for u64.
	local ok, no = pcall(N, "OBJECT::_GET_DOOR_FROM_ENTITY", "h->u64", ent)
	return (ok and type(no) == "string" and no ~= "0x0000000000000000") and no or nil
end

local function is_locked(no)
	local ok, is = pcall(N, "OBJECT::_IS_LOCKED_DOOR", "u64->b", no)
	return ok and is == true
end

-- Locks (closes first) or unlocks one door; answers what the game says afterwards.
local LOCKWAY = {}       -- [door number] = the masks that locked it this session (set 176f; per door since 176n)
local OPENWAY = {}       -- [door number] = the masks that unlocked it (set 176n)

local function lock_set(ent, on)
	local no = door_no(ent)
	if no == nil then
		vise.log(TAG .. "the game gave no door number for the door")
		return nil
	end
	if on then
		pcall(N, "OBJECT::_CLOSE_DOOR", "u64,b,i32->", no, true, 2)
	end
	-- Set 176f: _SET_DOOR_FLAG_ENABLED writes the door's priority layer 4, and a map door is held
	-- unlocked by a higher layer, so the game kept saying "locked false". The game's own scripts
	-- use 0x395269F19E3F424E (handler 0x3cd5ff0): door, layer (false 7 / true 8), then three
	-- masks of the door's own bits: which to set, their values, which to let go (bit 0 = locked;
	-- layers resolve from 12 down, read out of the exe 0x5504c00). Locking sets bit 0 on layer 8;
	-- unlocking lets it go, so the door is the game's again.
	-- _IS_LOCKED_DOOR answers "not locked" while the door's bit 19 is on and bit 21 off, so where
	-- bit 0 alone does not lock it, bit 19 is turned off, then bit 21 on (each logged; the first
	-- that locks is kept in LOCKWAY for this session).
	local ok, err
	if on then
		-- set 176n: layer 8 is let go first (an unlock may have left bits on it), and the way that
		-- works is kept per door (the Airport house's door is not Little Cuba's)
		pcall(N, "0x395269F19E3F424E", "u64,b,i32,i32,i32->", no, true, 0, 0, 0x2C0001)
		local ways = LOCKWAY[no] and { LOCKWAY[no] } or { { 0x1, 0x1 }, { 0x80001, 0x1 }, { 0x200001, 0x200001 } }
		for _, w in ways do
			ok, err = pcall(N, "0x395269F19E3F424E", "u64,b,i32,i32,i32->", no, true, w[1], w[2], 0)
			if not ok then
				vise.log(TAG .. "setting the door's lock failed: " .. tostring(err))
				break
			end
			local is = is_locked(no)
			if LOCKWAY[no] == nil then
				vise.log(TAG .. string.format("lock try: set 0x%X to 0x%X on layer 8: locked %s", w[1], w[2], tostring(is)))
			end
			if is then
				LOCKWAY[no] = w
				break
			end
		end
	else
		pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ent, false)
		frozen[ent] = nil
		ok, err = pcall(N, "0x395269F19E3F424E", "u64,b,i32,i32,i32->", no, true, 0, 0, 0x2C0001)
		if not ok then
			vise.log(TAG .. "letting the door's lock go failed: " .. tostring(err))
		end
		-- Set 176n ("the new trap house doesnt unlock"): the Airport house's door is locked by the
		-- game itself on a lower layer, so letting layer 8 go left it locked. Then layer 8 says
		-- "unlocked" over it: bit 0 off; then bit 21 off as well; then bit 19 on (which the game
		-- reads as not locked). Each try is logged; the first that opens it is kept for the door.
		if ok and is_locked(no) then
			local ways = OPENWAY[no] and { OPENWAY[no] } or { { 0x1, 0x0 }, { 0x200001, 0x0 }, { 0x280001, 0x80000 } }
			for _, w in ways do
				ok, err = pcall(N, "0x395269F19E3F424E", "u64,b,i32,i32,i32->", no, true, w[1], w[2], 0)
				local is = is_locked(no)
				if OPENWAY[no] == nil then
					vise.log(TAG .. string.format("unlock try: set 0x%X to 0x%X on layer 8: locked %s", w[1], w[2], tostring(is)))
				end
				if not ok or is == false then
					if ok then
						OPENWAY[no] = w
					end
					break
				end
			end
		end
	end
	return is_locked(no), no
end

-- The models looked for: those learned by a ray first, then the game's door models.
local function model_at(i)
	if i <= #learned then
		return learned[i], "learned " .. learned[i]
	end
	local d = DOORS[i - #learned]
	return d[1], d[2]
end

local ped_now = nil       -- your ped this tick (rays ignore it)

local function closest(model, x, y, z)
	local ok, h = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", x, y, z, 30.0, model, false, false, false)
	if not ok or not vise.native.handle_valid(h) then
		return nil
	end
	local ok2, ex, ey, ez = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok2 and type(ex) == "number" and type(ey) == "number" and type(ez) == "number" then
		return h, ex, ey, ez
	end
	return nil
end

local ray     -- below

-- One door of a house's list, found again where it was: by its model (script objects), else, as
-- in the game for a house's own door, by rays from you toward it (within ray_find metres).
local function door_find(item)
	local h, x, y, z = closest(item.model, item.x, item.y, item.z)
	if h and (x - item.x) ^ 2 + (y - item.y) ^ 2 + (z - item.z) ^ 2 < 4 then
		return h
	end
	if ped_now == nil or (item.x - px) ^ 2 + (item.y - py) ^ 2 > CONFIG.ray_find ^ 2 then
		return nil
	end
	for _, o in { { 0, 0 }, { 0.4, 0 }, { -0.4, 0 }, { 0, 0.4 }, { 0, -0.4 } } do
		local tx, ty = item.x + o[1], item.y + o[2]
		local dx, dy = tx - px, ty - py
		local len = math.sqrt(dx * dx + dy * dy)
		if len > 0.05 then
			local k = (len + 1) / len
			local zz = item.z + 1.0
			local e = ray(ped_now, px, py, zz, px + dx * k, py + dy * k, zz)
			if e then
				local okc, ex, ey, ez = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
				if okc and type(ex) == "number" and type(ey) == "number" and (ex - item.x) ^ 2 + (ey - item.y) ^ 2 < 0.3 ^ 2 then
					return e
				end
			end
		end
	end
	return nil
end

local function inn_at(x, y, z)
	local ok, inn = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	return (ok and type(inn) == "number") and inn or 0
end

-- Whether a door has the house's interior on one side only (tried at the door's middle, both ways
-- the hinge may be).
local function outside_door(f, inn)
	local r = math.rad(f.h)
	local fx, fy, rx, ry = -math.sin(r), math.cos(r), math.cos(r), math.sin(r)
	for _, off in { 0.45, -0.45, 0 } do
		local cx, cy, cz = f.x + off * rx, f.y + off * ry, f.z + 1.0
		local a = inn_at(cx + 0.9 * fx, cy + 0.9 * fy, cz)
		local b = inn_at(cx - 0.9 * fx, cy - 0.9 * fy, cz)
		if (a == inn) ~= (b == inn) then
			return true
		end
	end
	return false
end

local function scan_end()
	local k, found = SC.k, SC.found
	local s, inn = CONFIG.spots[k], inn_of[k] or 0
	local best, bd = nil, math.huge
	for _, f in found do
		f.out = inn ~= 0 and outside_door(f, inn)
		local d = math.sqrt((f.x - s.at[1]) ^ 2 + (f.y - s.at[2]) ^ 2)
		vise.log(TAG .. string.format("%s: door %s at %.2f %.2f %.2f heading %.0f, %.1f m from the place, %s", s.name,
			select(2, model_at(f.i)), f.x, f.y, f.z, f.h, d, f.out and "FRONT (inside on one side only)" or "inside door"))
		if f.out and d < bd then
			best, bd = f, d
		end
	end
	scanned[k] = best ~= nil or SC.from <= CONFIG.scan_close or SC.from   -- a number: looked for again from close by
	SC.k = nil
	if best == nil then
		vise.log(TAG .. string.format("%s: no front door found (%d doors seen, interior %d)", s.name, #found, inn))
		return
	end
	local list = { { model = model_at(best.i), x = best.x, y = best.y, z = best.z } }
	for _, f in found do
		if f ~= best and f.out and (f.x - best.x) ^ 2 + (f.y - best.y) ^ 2 < 2.5 ^ 2 then
			table.insert(list, { model = model_at(f.i), x = f.x, y = f.y, z = f.z })      -- its other half
		end
	end
	doors[k] = { locked = false, list = list }
	doors_save()
	vise.log(TAG .. string.format("%s: front door is %s at %.2f %.2f %.2f (%d part%s)", s.name, select(2, model_at(best.i)),
		best.x, best.y, best.z, #list, #list == 1 and "" or "s"))
end

-- A few hundred models a tick, around the house's place and, for a model seen, four points
-- around it (GET_CLOSEST_OBJECT_OF_TYPE gives the nearest one only).
local function scan_step()
	if SC.k == nil then
		return
	end
	local at = CONFIG.spots[SC.k].at
	local total = #learned + #DOORS
	local last = math.min(total, SC.i + CONFIG.scan_per_tick - 1)
	for i = SC.i, last do
		local model = model_at(i)
		local h, x, y, z = closest(model, at[1], at[2], at[3])
		if h and (x - at[1]) ^ 2 + (y - at[2]) ^ 2 <= 25 ^ 2 and math.abs(z - at[3]) < 8 then
			for _, o in { { 0, 0 }, { 12, 0 }, { -12, 0 }, { 0, 12 }, { 0, -12 } } do
				local h2, x2, y2, z2 = h, x, y, z
				if o[1] ~= 0 or o[2] ~= 0 then
					h2, x2, y2, z2 = closest(model, at[1] + o[1], at[2] + o[2], at[3])
				end
				if h2 and (x2 - at[1]) ^ 2 + (y2 - at[2]) ^ 2 <= 25 ^ 2 and math.abs(z2 - at[3]) < 8 then
					local new = true
					for _, f in SC.found do
						if f.i == i and (f.x - x2) ^ 2 + (f.y - y2) ^ 2 < 0.25 then
							new = false
						end
					end
					if new then
						local okh, hd = pcall(N, "ENTITY::GET_ENTITY_HEADING", "h->f32", h2)
						table.insert(SC.found, { i = i, x = x2, y = y2, z = z2, h = (okh and type(hd) == "number") and hd or 0 })
					end
				end
			end
		end
	end
	SC.i = last + 1
	if SC.i > total then
		scan_end()
	end
end

-- Which house to look at next: the nearest within scan_range whose door is not known yet.
local function scan_pick()
	if SC.k ~= nil or #DOORS + #learned == 0 then
		return
	end
	local k, best = nil, CONFIG.scan_range
	for i in CONFIG.spots do
		local again = scanned[i] ~= nil and scanned[i] ~= true and scanned[i] > CONFIG.scan_close and metres(i) <= CONFIG.scan_close
		if doors[i] == nil and (scanned[i] == nil or again) and (inn_of[i] or 0) ~= 0 and metres(i) < best then
			k, best = i, metres(i)
		end
	end
	if k ~= nil then
		SC.k, SC.i, SC.found, SC.from = k, 1, {}, metres(k)
		vise.log(TAG .. string.format("%s: looking for its front door among %d door models, you %.0f m away", CONFIG.spots[k].name,
			#DOORS + #learned, metres(k)))
	end
end

-- Rays (set 176e). The model search above finds nothing at Little Cuba in the game, and aiming
-- gives no door (the game's free-aim target is never a door). So, near a house whose front door
-- is not known, the mod casts short rays around you at door height
-- (START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE: start, end, flags, entity to ignore, options
-- -> id; GET_SHAPE_TEST_RESULT: id, hit, end point, normal, entity, only peds/cars/objects ->
-- status, 2 = ready; read from the exe, handlers 0x4462e00 and 0x445f390). A door object hit with
-- the house inside on one side only is its front door. Its model is learned too, and looked for
-- first at the other houses.
local RS = { turn = 0, rays = 0, hits = 0, ents = 0, seen = {}, said = 0, err = false }

local function learn_model(model, k)
	if type(model) ~= "string" or table.find(learned, model) then
		return
	end
	table.insert(learned, 1, model)
	pcall(CONFIG.sv_set, "door_models", table.concat(learned, ","))
	for i in CONFIG.spots do
		if doors[i] == nil and i ~= k then
			scanned[i] = nil      -- looked for again with this model first
		end
	end
end

function ray(ped, x1, y1, z1, x2, y2, z2)
	local ok, id = pcall(N, "0x5CE1AA79C886F927", "v3,v3,i32,h,i32->i32",
		x1, y1, z1, x2, y2, z2, CONFIG.ray_flags, ped, CONFIG.ray_options)
	if not ok then
		if not RS.err then
			RS.err = true
			vise.log(TAG .. "the ray could not be cast: " .. tostring(id))
		end
		return nil
	end
	local hit, at, nrm, ent = buffer.create(16), buffer.create(32), buffer.create(32), buffer.create(32)
	local ok2, status = pcall(N, "0xAEF704E212175383", "i32,buf,buf,buf,buf,b->i32", id, hit, at, nrm, ent, false)
	RS.rays += 1
	if not ok2 then
		if not RS.err then
			RS.err = true
			vise.log(TAG .. "the ray's result could not be read: " .. tostring(status))
		end
		return nil
	end
	if status ~= 2 or buffer.readi32(hit, 0) == 0 then
		return nil
	end
	RS.hits += 1
	local h = buffer.readstring(ent, 0, 16)
	if not vise.native.handle_valid(h) then
		return nil
	end
	RS.ents += 1
	return h
end

local function ray_door(k, h)
	local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if not (okc and type(x) == "number" and type(y) == "number" and type(z) == "number") then
		return
	end
	local key = string.format("%.1f,%.1f", x, y)
	if RS.seen[key] then
		return
	end
	RS.seen[key] = true
	local oko, obj = pcall(N, "ENTITY::IS_ENTITY_AN_OBJECT", "h->b", h)
	local okd, isdoor = pcall(N, "OBJECT::_IS_PROP_A_DOOR", "h->b", h)
	local okm, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	local okh, hd = pcall(N, "ENTITY::GET_ENTITY_HEADING", "h->f32", h)
	local name = "a name not in the door list"
	for _, d in DOORS do
		if okm and d[1] == model then
			name = d[2]
		end
	end
	local s, inn = CONFIG.spots[k], inn_of[k] or 0
	local door = oko and obj == true and okd and isdoor == true
	local f = { x = x, y = y, z = z, h = (okh and type(hd) == "number") and hd or 0 }
	local okp0, pin0 = pcall(N, "INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped_now)
	local you_out = okp0 and pin0 == 0
	local near = math.sqrt((x - s.at[1]) ^ 2 + (y - s.at[2]) ^ 2) <= CONFIG.front_near and math.abs(z - s.at[3]) < 5
	-- In the game the interior at a point covers the whole house's box (both sides of the front
	-- door read as inside), so: a door within front_near of the house's place, hit while you are
	-- outside, is its front door; or one with the house inside on one side only.
	local front = door and ((you_out and near) or (inn ~= 0 and outside_door(f, inn)))
	if door then
		local r = math.rad(f.h)
		local fx, fy, rx, ry = -math.sin(r), math.cos(r), math.cos(r), math.sin(r)
		local parts = {}
		for _, off in { 0.45, -0.45, 0 } do
			local cx, cy, cz = f.x + off * rx, f.y + off * ry, f.z + 1.0
			table.insert(parts, string.format("%d/%d", inn_at(cx + 0.9 * fx, cy + 0.9 * fy, cz), inn_at(cx - 0.9 * fx, cy - 0.9 * fy, cz)))
		end
		local okp, pin = pcall(N, "INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped_now)
		vise.log(TAG .. string.format("%s: that door's sides (house %d): %s; you %.2f %.2f %.2f in interior %s", s.name, inn,
			table.concat(parts, ", "), px, py, pz, tostring(okp and pin)))
	end
	vise.log(TAG .. string.format("%s: a ray hit an entity at %.2f %.2f %.2f: object %s, door %s, model %s (%s), heading %.0f%s",
		s.name, x, y, z, tostring(oko and obj), tostring(okd and isdoor), tostring(okm and model), name, f.h,
		door and (front and ", FRONT DOOR" or ", an inside door") or ""))
	if not front or not okm then
		return
	end
	local d = doors[k]
	if d == nil then
		doors[k] = { locked = CONFIG.start_locked and own[k] ~= nil, list = { { model = model, x = x, y = y, z = z } } }
		vise.log(TAG .. string.format("%s: front door is %s at %.2f %.2f %.2f (found by a ray)", s.name, tostring(model), x, y, z))
		blip_drop(k)
		blip_make(k)          -- set 176m: its marker moves onto the door
		if own[k] then
			say(s.name .. ": front door found. Hold Triangle at it to lock or unlock it.")
		end
	elseif #d.list < 2 and (d.list[1].x - x) ^ 2 + (d.list[1].y - y) ^ 2 < 2.5 ^ 2
		and (d.list[1].x - x) ^ 2 + (d.list[1].y - y) ^ 2 > 0.3 ^ 2 then
		table.insert(d.list, { model = model, x = x, y = y, z = z })      -- its other half
		vise.log(TAG .. s.name .. ": the front door's other half added")
		if d.locked then
			lock_set(h, true)
		end
	else
		return
	end
	doors_save()
	learn_model(model, k)
end

-- Every few ticks near a house whose front door is not known (or is one half so far): 8 rays
-- out from you, 4 m long, at two heights, turning a little each time.
local function ray_step(ped)
	if in_car or not CONFIG.rays then
		return
	end
	local k, best = nil, CONFIG.ray_range
	for i in CONFIG.spots do
		local d = doors[i]
		local open = d == nil or (#d.list < 2 and (d.list[1].x - px) ^ 2 + (d.list[1].y - py) ^ 2 < 4 ^ 2)
		if open and (inn_of[i] or 0) ~= 0 and metres(i) < best and math.abs(CONFIG.spots[i].at[3] - pz) < 8 then
			k, best = i, metres(i)
		end
	end
	if k == nil then
		return
	end
	RS.turn = (RS.turn + 1) % 6
	for j = 0, 7 do
		local a = math.rad(j * 45 + RS.turn * 7.5)
		local z = pz + ((j % 2 == 0) and 0.1 or -0.4)
		local h = ray(ped, px, py, z, px + CONFIG.ray_length * math.cos(a), py + CONFIG.ray_length * math.sin(a), z)
		if h ~= nil then
			ray_door(k, h)
		end
	end
	if tick - RS.said > 30 * CONFIG.ticks_per_second then
		RS.said = tick
		vise.log(TAG .. string.format("rays near %s so far: %d cast, %d hit something, %d hit an entity",
			CONFIG.spots[k].name, RS.rays, RS.hits, RS.ents))
	end
end

-- ---- The drug lab on the cooker (set 176h) ------------------------------------------------------
-- User: "now the drugs lab should already be on the cooker of each apartment". In a trap house of
-- yours whose cooker is not known, rays go out around you at hob height (as for the front doors);
-- an entity of a cooker model is its cooker. drug_dealer.luau is told ("drug_lab_add") to put a
-- drug lab there; it does nothing where one is already within 1.5 m. The cooker is kept (storage
-- "stoves") and the lab asked for again at every load and when the house is bought, so each house
-- of yours has its lab on the cooker without you marking it. Every model the rays meet inside is
-- logged once, so another cooker model can be added to STOVES.
local STOVES = {
	{ "0x4A70766539FE247D", "prop_am_cooker_01a" },
	{ "0xFCE18225E27D6129", "prop_am_cooker_01b" },
	{ "0x60B30B164BD23978", "prop_am_cooker_02a" },
	{ "0x4AEF7292A8ED2B43", "mint_cooker_hob_01a" },
	{ "0x303045D9B448FA5E", "prop_am_stove_electric_01a" },
	{ "0x979724B5F4A90638", "mint_oven_com_01a" },
	{ "0xAEAFA769CFC5DFFD", "prop_am_oven_convection_01a" },
	{ "0x7654DCEBC1A350CE", "tw10_04_stp1b_kitchen_cooker" },
}
-- Set 176p: the cookers a home has (not the commercial ovens of a restaurant's kitchen)
local HOME_STOVE = { ["0x4A70766539FE247D"] = true, ["0xFCE18225E27D6129"] = true, ["0x60B30B164BD23978"] = true,
	["0x4AEF7292A8ED2B43"] = true, ["0x303045D9B448FA5E"] = true, ["0x7654DCEBC1A350CE"] = true }
-- Set 176r ("Nothing there"): Boobie's apartment (interior 17153, -467.9 1236.2) has no cooker of
-- its own: its kitchen is one model, nm16_apt1b_lounge_kitchen_default, the cooker built in. These
-- are the game's whole-kitchen models (names with "kitchen" from its files, keys by MurmurHash3).
-- Their middle stands for the cooker when it is within 5 m of you, the lab at worktop height.
local HOME_KITCHEN = {
	["0x041AA8ACF4B06277"] = "bk04_apt1b_kitchen_01",
	["0x141FF0C405703566"] = "bk04_apt1b_kitchen_02",
	["0xA431C4119919AED6"] = "bk04_apt1b_kitchen_03",
	["0x0C8739FD0769931E"] = "bk04_apt1b_kitchen_04",
	["0xDF9B5952A08BE129"] = "bk04_apt1b_kitchen_fixtures",
	["0xD2FEE1B2B6D05B2B"] = "bk_04_int_ph_kitchen_furniture_intact",
	["0xF431444B20C8ECBA"] = "bk_04_int_ph_kitchen_intact",
	["0x57BBD9F747E09EAD"] = "bk_04_int_ph_kitchen_props_intact",
	["0xDB01D8F42FA76209"] = "fh_shl01_psy1b_kitchen",
	["0x57800203DAB0B020"] = "fh_shl01_trl1b_inhabited_kitchen_01",
	["0x675D538C26CC9513"] = "fh_shl01_trl1b_ransacked_kitchen_01",
	["0xC28DE45BF9B72712"] = "fh_shl05_trl1b_inhabited_kitchen_01",
	["0x905F83F1C0EFF9B6"] = "fh_shl05_trl1b_ransacked_kitchen_01",
	["0x6499C47623432FC7"] = "int_con_1_gfa_kitchen_counter",
	["0xB9132232317832EC"] = "int_con_1_gfa_kitchen_counter_2",
	["0xA67B0F5D6E0DB20F"] = "int_con_2_gfa_kitchen_counter",
	["0xA2A3E28C64298436"] = "int_con_2_gfa_kitchen_counter_a",
	["0x0835C7EB59043D03"] = "int_con_3b_kitchen_1",
	["0xB7BCBDC6CF0ACD20"] = "int_con_3b_kitchen_counters_1",
	["0xB84692D800B66D22"] = "int_con_3b_kitchen_dressing_1",
	["0x89CA38274E556961"] = "int_con_3b_kitchen_dressing_dated_1",
	["0x160D0981D0E2E842"] = "int_con_3b_kitchen_dressing_party_1",
	["0x7B89CFCEBB8E760B"] = "int_con_3b_kitchen_dressing_reno_1",
	["0x5978DA1F3A064A58"] = "int_con_3b_kitchen_dressing_squatter_1",
	["0x52B3BB637E2CF379"] = "int_con_3b_kitchen_dressing_ss14_2",
	["0x3149067B8D8E787D"] = "int_con_3b_kitchen_sn23_1",
	["0x4CD6173D250DA488"] = "int_con_3b_kitchen_sn38_1",
	["0xB3E9B58AAADA4CBB"] = "int_hng_2_gfa_kitchen_01",
	["0x532CA6A792DDDB02"] = "int_hsb1b_kitchen_units",
	["0xF09047A63D263BF2"] = "int_hse9b_kliv_kitchen",
	["0xBA0B8AE9C4D65FFE"] = "int_hse_10_gfa_kitchen_1",
	["0x4FCFDA4DF6012A95"] = "int_hse_10_gfa_kitchen_counter_1",
	["0x846BF9629DA54766"] = "int_hse_10_gfa_kitchen_fittings_1",
	["0x34C79465BAAD6664"] = "int_hse_16_gfa_kitchen_shl_01",
	["0xB9A0E455D0489C2E"] = "int_hse_16_kitchen_counter_01a",
	["0x217586056D608005"] = "int_hse_17_gfa_kitchen_counter",
	["0xAF40404455C08C4B"] = "int_hse_17_gfa_kitchen_shell",
	["0x030F4945B838E1BF"] = "int_hse_1_kitchen_counter",
	["0xE7F0BFD17AA989CD"] = "int_hse_2_gfa_kitchen_fracking",
	["0x57D3683341AFAB5B"] = "int_hse_2_gfa_kitchen_movedout",
	["0x37DA9232DE93C923"] = "int_hse_2_gfa_kitchen_poor",
	["0x8FD7680A51A04743"] = "int_hse_2_gfa_kitchen_ptty_gang",
	["0xED805A2CDF3DC8BC"] = "int_hse_2_gfa_kitchen_renovation_01",
	["0xFEDCF68B0B2E6FA0"] = "int_hse_2_gfa_kitchen_weathering",
	["0x9FF0227F6E83CDC8"] = "int_hse_2_gfa_kitchen_weedgrow01",
	["0xA44890CC5B3DC2F5"] = "int_hse_3_gfa_kitchen_counter_01",
	["0xFD9710A629E33796"] = "int_hse_3_gfa_kitchen_counter_02",
	["0x74BBBA6D5197A1F9"] = "int_hse_3_gfa_kitchen_counter_03",
	["0x9C21EE9BA198FDC0"] = "int_hse_6_gfa_kitchen_1",
	["0x034BB3413BCC36BA"] = "int_hse_7_gfa_klv_1_kitchenrobbery",
	["0xA18C4FCFA15D1A78"] = "int_lab1b_kitchen",
	["0x24937AEC2991A30D"] = "int_man_7_kitchen",
	["0x4D9A477DB9349867"] = "int_man_7_kitchen_03",
	["0x4CFC3C152B231A6B"] = "int_pot2b_kitchen_1",
	["0xB8332C16405D4483"] = "int_pot2b_kitchen_2",
	["0x91E9785BBCBB2A8E"] = "int_pot2b_kitchen_3",
	["0xB584D6E0FCD2FAFA"] = "int_ter2b_kitchen_shell",
	["0xE270064F5C3751B7"] = "int_trl1b_lroom_kitchen_furniture",
	["0x9122D5A122017652"] = "int_trl1b_lroom_kitchen_furniture_02",
	["0xE56A45697B482485"] = "int_trl1b_lroom_kitchen_hollowearth_01",
	["0x376393E9A144AFA3"] = "int_trl1b_lroom_kitchen_residential_01",
	["0x0086A052CF74DBCA"] = "int_trl1b_lroom_kitchen_weed_01",
	["0x977CEEACB8B42772"] = "int_trl1b_lroom_kitchen_weed_hook_01",
	["0x205273F9A2C15BBA"] = "int_trl_2_gfa_kitchen_counter_01",
	["0x5CC535DF7852FCBD"] = "int_trl_2_gfa_kitchen_counter_02",
	["0xF06069F2B3695C0E"] = "int_trl_2_gfa_kitchen_counter_03",
	["0x13342DCAAFEEEA7A"] = "int_trl_5_gfa_house_kitchen_1",
	["0x5C55BC265F74A5FC"] = "int_trl_5_gfa_kitchen_counter_1",
	["0x03662AB00584D7FE"] = "ky34_hse_1_kitchen_fittings_1",
	["0x06D6430E84864F6B"] = "ky34_hse_1_kitchen_water",
	["0xFAE751A4C5865558"] = "ky35_hse1b_kitchen",
	["0x328028A652D5E73C"] = "ky35_hse1b_kitchen_ransacked",
	["0x6C5FAC16C4740FBB"] = "lo_dhl01_utl1b_rv_kitchen_unit",
	["0x63FB7D4BD41053FD"] = "lo_int101_mot1_gfd_kitchen",
	["0xD1DA4DA93EA65265"] = "lo_int101_mot1_gfd_kitchen_fixing",
	["0x781C264BF626ACF0"] = "lo_int101_mot1_gfd_kitchen_vicki",
	["0x6D154C3A3D51E56B"] = "lo_int101_mot1_gff_kitchen",
	["0x397ED25E2BAC3D6D"] = "lo_int101_mot_1_gfa_commonroom_kitchen",
	["0x5DA157D469249F5E"] = "lo_lkl04_bar1b_kitchen_roomshell",
	["0x6D83A7CCA6E88B80"] = "lo_pri_01_kitchen_01",
	["0x7739B663D5D2B66B"] = "lo_pri_01_kitchen_02",
	["0x304BFB6A054F0044"] = "ma_cfm04_hse_1_klv_kitchen",
	["0x1C6A2689419786D3"] = "ma_mar02_mot1b_motelroom_kitchen_01",
	["0x14D793DB194C9774"] = "ma_mar02_mot1b_motelroom_kitchen_02",
	["0x2A5BA1FC45A0926C"] = "ma_mar03_cab1b_kitchen_1",
	["0x7DB02F143CFDCC03"] = "ma_mar03_off1b_kitchen",
	["0xE380A8EBB5448D06"] = "ma_mar05_trl_1_gfa_kitchen_fittings_1",
	["0xE6756A7435E270E4"] = "mint_kitchen_01a",
	["0xEBD0755607FF96DA"] = "mint_kitchen_low_01a",
	["0x233CE94081168C76"] = "mint_kitchen_units_01a",
	["0x4E5AE16DBC178C5C"] = "nm01b_har_1_kitchen",
	["0x91F6A6E86701F6D8"] = "nm16_apt1b_lounge_kitchen",
	["0x7EDBDFF12B9811AD"] = "nm16_apt1b_lounge_kitchen_default",
	["0xF307214F6C7C13B2"] = "nm16_apt1b_lounge_kitchen_tidy",
	["0x029E217909F1E6D7"] = "nm18_fen1b_kitchen",
	["0xEFE3399E3D80A177"] = "sb01_hot1b_kitchen_1",
	["0xCA95D606D8A2DE13"] = "sb01_hot1b_kitchen_2",
	["0xDD13092A083B9542"] = "sb_30_am_e_boat_calypso_kitchen_cln",
	["0xDC2EB9D5163769F5"] = "sn11_fen1b_kitchen",
	["0xF882040C3B11E518"] = "sn18_whs1b_kitchen_facings",
	["0xC5A671D52F89A756"] = "sn39_blb1b_int_bailbond_01_kitchenunits",
	["0xB75986D7589460D2"] = "sn42_apt1b_1_f1_apt_1_kitchen_01",
	["0xAB6137275882DB1E"] = "sn42_apt1b_1_f1_apt_1_kitchen_02",
	["0x59CEB07191F163B4"] = "sn42_apt_2_apt_2_besp_kitchen",
	["0x47AF64C4E4F77676"] = "ss27_con_1_gfa_kitchen_counter",
	["0x710A8C5B0002C095"] = "ss58_abd1b_kitchen_1",
	["0xD7ED14BB7681CF3B"] = "tr_mari03_str_2_kitchen_unit_motel001",
	["0x3090A7B71CA61D5D"] = "tr_sby01_del1b_kitchen_01",
	["0x68BD8542D52F2B5E"] = "tw10_08_trl1b_kitchen",
	["0xCDAB9C7D97980510"] = "tw10_08d_pot1b_kitchen",
	["0xB17C627582718D00"] = "tw2_05_con_1_gfa_kitchen_counter",
	["0xAC3B7576BD3224ED"] = "tw5_02_hse_2_gfa_kitchen_counter_02",
	["0xAB406BEC5187E115"] = "vi07b_man2b_kitchen",
	["0x1A59AB854158FEEF"] = "vi13_pot1b_kitchen_2_merged",
	["0x278859071172F783"] = "vi_12b_am_e_boat_calypso_kitchen_cln",
}
local ST = { turn = 0, seen = {}, rays = 0, said = 0 }

local function stoves_save()
	local parts = {}
	for k, s in stoves do
		table.insert(parts, string.format("%d|%.2f|%.2f|%.2f", k, s[1], s[2], s[3]))
	end
	pcall(CONFIG.sv_set, "stoves", table.concat(parts, ";"))
end

do
	local ok, text = pcall(CONFIG.sv_get, "stoves")
	if ok and type(text) == "string" then
		for k, x, y, z in string.gmatch(text, "(%d+)|([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)") do
			k = tonumber(k)
			if k and CONFIG.spots[k] then
				stoves[k] = { tonumber(x), tonumber(y), tonumber(z) }
			end
		end
	end
end

-- Asks drug_dealer.luau for the lab on a cooker of a house of yours.
local function lab_ask(k)
	local s = stoves[k]
	if s ~= nil and own[k] then
		pcall(vise.events.emit, "drug_lab_add", string.format("%.2f|%.2f|%.2f|%s", s[1], s[2], s[3] + CONFIG.lab_up,
			CONFIG.spots[k].name))
	end
end

local function stove_step(ped)
	if here == nil or stoves[here] ~= nil or in_car then
		return
	end
	local k = here
	ST.turn = (ST.turn + 1) % 6
	for j = 0, 7 do
		local a = math.rad(j * 45 + ST.turn * 7.5)
		local z = pz + ((j % 2 == 0) and -0.3 or -0.6)
		local h = ray(ped, px, py, z, px + CONFIG.stove_ray * math.cos(a), py + CONFIG.stove_ray * math.sin(a), z)
		if h ~= nil then
			local okm, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
			local okc, x, y, sz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
			if okm and type(model) == "string" and okc and type(x) == "number" and type(y) == "number" and type(sz) == "number" then
				local name = nil
				for _, st in STOVES do
					if st[1] == model then
						name = st[2]
					end
				end
				if not ST.seen[model] then
					ST.seen[model] = true
					vise.log(TAG .. string.format("%s: inside, a ray met model %s%s at %.2f %.2f %.2f", CONFIG.spots[k].name, model,
						name and (" (" .. name .. ", a COOKER)") or "", x, y, sz))
				end
				if name ~= nil then
					stoves[k] = { x, y, sz }
					stoves_save()
					vise.log(TAG .. string.format("%s: its cooker is %s at %.2f %.2f %.2f", CONFIG.spots[k].name, name, x, y, sz))
					lab_ask(k)
					return
				end
			end
		end
	end
	ST.rays += 8
	if tick - ST.said > 30 * CONFIG.ticks_per_second then
		ST.said = tick
		vise.log(TAG .. string.format("%s: looking for its cooker, %d rays so far, you at %.1f %.1f %.1f", CONFIG.spots[k].name,
			ST.rays, px, py, pz))
	end
end

-- ---- A drug lab on the cooker of the story's homes (set 176p) -----------------------------------
-- User: "i also want it so that the vanilla properties used in the story mode like boobies apartment
-- get a drugslab on the stove". Their places are not known to the mod, so: whenever you are on foot
-- inside a building, away from the trap houses, with no lab of this kind near, rays go out around
-- you at hob height as in a trap house; a home's cooker they meet gets a drug lab (drug_dealer.luau,
-- "drug_lab_add", which keeps it for good). The cookers found are kept (storage "homes"); a
-- building with none is given up on after `home_rays` rays this session. Named after the story's
-- safehouse within 50 m, if there is one.
local HOME_NAMES = {
	{ "Jason's House", -2351.63, -5522.83 }, { "Starlet Motel", -5338.86, 3504.67 }, { "the Watson Bay Safehouse", -4582.7, -2945.79 },
	{ "Raul's Houseboat", -785.47, -1984.69 }, { "the San4San Stash House", -785.29, 1703.52 },
	{ "the Port Gellhorn Stash House", -6364.7, 4329.2 }, { "the Kingfishers Stilt House", 79.04, -3049.01 },
	{ "Cecilia's Mansion", -1417.3, 3367.7 }, { "the Pegassi Residences", -27.99, -940.54 }, { "the Sunlite Motel", 1914.7, 415.46 },
	{ "the Velvet Palm Motel", -1139.6, -971.8 }, { "the Manatee Motel", -3018.1, -4118.74 }, { "the Grayson Motel", -4238.5, 7337.77 },
	{ "the Big Day Motel", -2787.2, 4519.99 },
}
-- Set 198 ("THERES NO COOKER IN BOOBIES HOUSE"): the Cooker came only once you stood within 5 m of
-- the kitchen's middle, and then a metre off the hob. A whole kitchen whose hob is known is taken
-- as soon as a ray meets it on your floor, the Cooker on the hob. { model, its middle x, y, the
-- hob x, y }: Boobie's is where the user moved the Cooker to (four saves agree to 5 cm).
-- FORK CHANGE: Jason's House too (ky35_hse1b_kitchen): his stove is its own prop_am_cooker_01b in the counter's gap.
local HOME_HOB = { { "0x7EDBDFF12B9811AD", -467.86, 1236.15, -467.36, 1237.01 },
	{ "0xFAE751A4C5865558", -2347.82, -5531.20, -2347.82, -5532.62 } }
local homes = {}           -- { { x, y, z }, ... }: home cookers with a drug lab
local HM = { turn = 0, inn = 0, rays = 0, gave_up = {}, said = 0, seen = {}, seen_n = 0, far = {} }
do
	local ok, text = pcall(CONFIG.sv_get, "homes")
	if ok and type(text) == "string" then
		for x, y, z in string.gmatch(text, "([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)") do
			table.insert(homes, { tonumber(x), tonumber(y), tonumber(z) })
		end
	end
end
local function homes_save()
	local parts = {}
	for _, o in homes do
		table.insert(parts, string.format("%.2f|%.2f|%.2f", o[1], o[2], o[3]))
	end
	pcall(CONFIG.sv_set, "homes", table.concat(parts, ";"))
end
-- Set 176s: drug_dealer.luau moved a Cooker to where you stood ("ox|oy|x|y|z", z the lab's own).
pcall(vise.events.on, "drug_home_moved", function(text)
	local ox, oy, x, y, z = string.match(tostring(text), "^([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)$")
	ox, oy, x, y, z = tonumber(ox), tonumber(oy), tonumber(x), tonumber(y), tonumber(z)
	if not (ox and oy and x and y and z) then
		return
	end
	for _, c in homes do
		-- the lab stood at the cooker + lab_up (a kitchen's middle on your floor)
		if (c[1] - ox) ^ 2 + (c[2] - oy) ^ 2 < 1.5 * 1.5 then
			c[1], c[2], c[3] = x, y, z - CONFIG.lab_up
			homes_save()
			vise.log(TAG .. string.format("a home's Cooker moved to %.2f %.2f %.2f", x, y, z))
			return
		end
	end
end)
local function home_name(x, y)
	for _, h in HOME_NAMES do
		if (h[2] - x) ^ 2 + (h[3] - y) ^ 2 < 50 * 50 then
			return h[1]
		end
	end
	return "this home"
end
local function home_ask(c)
	-- "just call them cookers": named Cooker on the map (drug_dealer.luau)
	pcall(vise.events.emit, "drug_lab_add", string.format("%.2f|%.2f|%.2f|Cooker", c[1], c[2], c[3] + CONFIG.lab_up))
end
local function home_step(ped)
	if here ~= nil or in_car then
		return
	end
	for _, s in CONFIG.spots do
		if (s.at[1] - px) ^ 2 + (s.at[2] - py) ^ 2 < CONFIG.home_away ^ 2 then
			return            -- a trap house: its own lab (set 176h)
		end
	end
	for _, c in homes do
		if (c[1] - px) ^ 2 + (c[2] - py) ^ 2 < CONFIG.home_known ^ 2 and math.abs(c[3] - pz) < 6 then
			return
		end
	end
	local ok, inn = pcall(N, "INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped)
	-- set 176r ("Nothing there"): given up per 4 m square of the building, not the whole building,
	-- so walking on through it keeps looking (the first try gave up on interior 17153 where you
	-- stood); every model the rays meet is logged once, to see the cooker's model if it is not known
	local cell = type(inn) == "number" and (inn .. ":" .. math.floor(px / 4) .. ":" .. math.floor(py / 4)) or ""
	if not ok or type(inn) ~= "number" or inn == 0 or HM.gave_up[cell] then
		return
	end
	if cell ~= HM.inn then
		HM.inn, HM.rays = cell, 0
	end
	HM.turn = (HM.turn + 1) % 6
	for j = 0, 8 do
		local a = math.rad(j * 40 + HM.turn * 6.67)
		local z = pz + ({ 0.0, -0.3, -0.6 })[j % 3 + 1]
		local h = ray(ped, px, py, z, px + CONFIG.stove_ray * math.cos(a), py + CONFIG.stove_ray * math.sin(a), z)
		if h ~= nil then
			local okm, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
			if okm and type(model) == "string" and not HM.seen[model] and HM.seen_n < 80 then
				HM.seen[model], HM.seen_n = true, HM.seen_n + 1
				local okc, x, y, sz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
				vise.log(TAG .. string.format("in a building (interior %d): a ray met model %s%s at %s", inn, model,
					HOME_STOVE[model] and " (a home COOKER)" or HOME_KITCHEN[model] and (" (a KITCHEN, " .. HOME_KITCHEN[model] .. ")") or "",
					(okc and type(x) == "number") and string.format("%.2f %.2f %.2f", x, y, sz) or "?"))
			end
			if okm and (HOME_STOVE[model] or HOME_KITCHEN[model]) then
				local okc, x, y, sz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
				local whole = not HOME_STOVE[model]
				local hob = nil
				if whole and okc and type(x) == "number" and type(y) == "number" and type(sz) == "number" and math.abs(sz - pz) <= 2.5 then
					for _, hb in HOME_HOB do
						if hb[1] == model and (x - hb[2]) ^ 2 + (y - hb[3]) ^ 2 < 4 then
							hob = hb
						end
					end
				end
				if hob == nil and whole and okc and type(x) == "number" and type(y) == "number"
					and ((x - px) ^ 2 + (y - py) ^ 2 > 25 or math.abs(sz - pz) > 2.5) then
					if not HM.far[model] then
						HM.far[model] = true
						vise.log(TAG .. string.format("a kitchen (%s) whose middle is %.1f m from you: not taken for a cooker",
							HOME_KITCHEN[model], math.sqrt((x - px) ^ 2 + (y - py) ^ 2)))
					end
					okc = false
				end
				if okc and type(x) == "number" and type(y) == "number" and type(sz) == "number" then
					if hob ~= nil then
						x, y = hob[4], hob[5]       -- set 198: on the hob
					end
					local c = { x, y, whole and (pz - 1.0) or sz }      -- a kitchen: its foot on your floor
					table.insert(homes, c)
					homes_save()
					vise.log(TAG .. string.format("a home's cooker (%s, interior %d, %s) at %.2f %.2f %.2f: a drug lab on it",
						home_name(x, y), inn, (HOME_KITCHEN[model] or "a cooker") .. (hob and ", its hob known" or ""), x, y, c[3]))
					home_ask(c)
					pcall(vise.events.emit, "drug_tut", "cooker")
					return
				end
			end
		end
	end
	HM.rays += 9
	if HM.rays >= CONFIG.home_rays then
		HM.gave_up[cell] = true
		vise.log(TAG .. string.format("no home cooker seen from %.1f %.1f %.1f (interior %d): this spot not looked from again this session",
			px, py, pz, inn))
	end
end

-- The prompt over a front door, and the hold.
local function door_act(k)
	if not own[k] then
		return             -- bought in the app only (set 176f)
	end
	local d = doors[k]
	d.locked = not d.locked
	doors_save()
	for _, item in d.list do
		local h = door_find(item)
		local is, no = nil, nil
		if h then
			is, no = lock_set(h, d.locked)
		end
		vise.log(TAG .. string.format("%s %s: door %s, the game says locked %s (door number %s)",
			d.locked and "locked" or "unlocked", CONFIG.spots[k].name, h and "found" or "NOT found", tostring(is), tostring(no)))
	end
end

-- The door's words. While you hold Triangle they count up ("Locking 40%"), then say what
-- happened ("Locked" / "Unlocked") for a moment (set 176j: "so you can see it holding"). The
-- prompt keeps its place: its words are changed in it, not made again.
local function door_words(k)
	if D.flash ~= nil and tick < (D.flash_until or 0) then
		return D.flash
	end
	return doors[k].locked and "Hold to unlock" or "Hold to lock"
end

local function show(words)
	if D.id == nil or D.words == words then
		return
	end
	local ok, done = pcall(Prompt.set_text, D.id, words)
	if ok and done ~= false then
		D.words = words
	else
		prompt_drop(D)       -- made again with these words below
	end
end

local function door_done(k)
	door_act(k)
	pcall(vise.events.emit, "drug_tut", "door")      -- set 176q: the tutorial's door step
	D.flash, D.flash_until = doors[k].locked and "Locked" or "Unlocked", tick + CONFIG.flash_ticks
	D.held = 0
	show(D.flash)
end

local function door_step()
	if not P_ok or type(Prompt) ~= "table" then
		return
	end
	if D.id ~= nil and D.spot ~= nil and doors[D.spot] ~= nil then
		local k = D.spot
		local ok, held = pcall(vise.input.is_key_down, CONFIG.hold_key)
		held = ok and held == true
		local pressed = Prompt.pressed(D.id)
		local need = math.max(1, math.floor(CONFIG.hold_seconds * CONFIG.ticks_per_second))
		if held and not (D.flash ~= nil and tick < (D.flash_until or 0)) then
			D.down_at = tick
			D.held += 1
			if D.held >= need then
				door_done(k)
			else
				local pct = math.floor(D.held * 10 / need) * 10
				show((doors[k].locked and "Unlocking " or "Locking ") .. pct .. "%")
			end
		elseif not held then
			D.held = 0
			if pressed and tick - (D.down_at or -999) > 30 then   -- a keyboard's press, not a pad tap
				door_done(k)
			else
				show(door_words(k))
			end
		end
	end
	if tick % 10 ~= 4 then
		return
	end
	local k, kd = nil, CONFIG.door_prompt ^ 2
	if not in_car then
		for i, d in doors do
			local m = d.list[1]
			if not own[i] then
				continue       -- the lock prompt only once the house is yours (bought in the app)
			end
			local dd = (m.x - px) ^ 2 + (m.y - py) ^ 2
			if dd <= kd and math.abs(m.z - pz) < 3 then
				k, kd = i, dd
			end
		end
	end
	if k ~= D.spot or k == nil then
		prompt_drop(D)
		D.ent, D.spot, D.held = nil, k, 0
	end
	if k == nil then
		return
	end
	-- The door is kept while it exists (rays from where you stand can miss it now and then).
	if D.ent ~= nil and tick % 100 == 4 then
		local oke, there = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", D.ent)
		if not (oke and there == true) then
			D.ent = nil
		end
	end
	if D.ent == nil then
		D.ent = door_find(doors[k].list[1])
		local st = D.ent and "found" or "not found"
		if D.said ~= st then
			D.said = st
			vise.log(TAG .. CONFIG.spots[k].name .. ": your door is " .. st .. " again from where you stand")
		end
	end
	if D.ent == nil then
		prompt_drop(D)
		return
	end
	if D.id ~= nil and tick % 100 == 4 and not Prompt.exists(D.id) then
		D.id = nil
	end
	if D.id == nil then
		local words = door_words(k)
		local mx, my, mz = door_mid(D.ent)
		local ok, id
		if mx then
			ok, id = pcall(Prompt.at, mx, my, mz, words)
		else
			ok, id = pcall(Prompt.on, D.ent, words, 0, 0, CONFIG.prompt_up)
		end
		if ok and type(id) == "number" then
			D.id, D.words, D.held = id, words, 0
		end
		vise.log(TAG .. string.format("door prompt \"%s\": %s", words, (ok and type(id) == "number") and "made" or ("not made: " .. tostring(id))))
	end
end

-- A locked door is held shut (set 176j, "make the door actually lock and unlock"): the game's lock
-- flag alone let it be pushed open. Near a locked door of yours, every few ticks: open (the game's
-- IS_DOOR_CLOSED says no) -> shut again (_CLOSE_DOOR); shut and not yet frozen -> frozen in place
-- (FREEZE_ENTITY_POSITION, handled for objects), so it cannot be pushed; the lock flag put back
-- if the game let it go. Unlocking unfreezes it (lock_set).

local function door_hold(k, h)
	local no = door_no(h)
	if no == nil then
		return
	end
	local okc, shut = pcall(N, "OBJECT::IS_DOOR_CLOSED", "u64->b", no)
	if okc and shut == false then
		if frozen[h] then
			pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, false)
			frozen[h] = nil
		end
		pcall(N, "OBJECT::_CLOSE_DOOR", "u64,b,i32->", no, true, 2)
		if not D.open_said or tick - D.open_said > 600 then
			D.open_said = tick
			vise.log(TAG .. CONFIG.spots[k].name .. ": the locked door was open: shut again")
		end
	elseif okc and shut == true and not frozen[h] then
		local okf = pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
		frozen[h] = okf or nil
		vise.log(TAG .. CONFIG.spots[k].name .. ": the locked door is shut and held (frozen " .. tostring(okf) .. ")")
	end
	if not is_locked(no) then
		local is = lock_set(h, true)
		vise.log(TAG .. CONFIG.spots[k].name .. ": the lock was put back (locked " .. tostring(is) .. ")")
	end
end

local function doors_keep()
	for k, d in doors do
		if own[k] and d.locked and (d.list[1].x - px) ^ 2 + (d.list[1].y - py) ^ 2 < CONFIG.ray_find ^ 2 then
			for i, item in d.list do
				local h = (i == 1 and D.spot == k and D.ent) or door_find(item)
				if h ~= nil then
					door_hold(k, h)
				end
			end
		end
	end
end

-- Fallback where no front door was found: "Buy ..." on you, near or in a house for sale.
local function buy_step(ped)
	if not P_ok or type(Prompt) ~= "table" or not CONFIG.buy_prompt then
		return
	end
	if B.id ~= nil and Prompt.pressed(B.id) then
		prompt_drop(B)
		want = "tbuy"
	end
	if tick % 10 ~= 6 then
		return
	end
	local k = (at_door ~= nil and not own[at_door] and doors[at_door] == nil and scanned[at_door] == true and not in_car
		and pending == nil) and at_door or nil
	if k ~= B.spot or k == nil then
		prompt_drop(B)
		B.spot = k
	end
	if k == nil then
		return
	end
	if B.id ~= nil and tick % 100 == 6 and not Prompt.exists(B.id) then
		B.id = nil
	end
	if B.id == nil then
		local s = CONFIG.spots[k]
		local ok, id = pcall(Prompt.on, ped, "Buy " .. s.name .. " " .. money(s.price), 0, 0, 0.3)
		if ok and type(id) == "number" then
			B.id = id
		end
	end
end

-- Set 176g ("allow in the app to select a traphouse you own and get a waypoint to it"): a press
-- on a house of yours in SPOTS puts a route to its front door (or its place) on the satnav, through
-- drug-inv.asi's "ROUT 3" (the Cook's number: the plugin has three, one route shows at a time, the
-- one asked for last). A second press takes it off; it goes by itself within route_end metres.
-- Never the map waypoint of your own.
local route_k = nil

local function route(k)
	if k == nil then
		if route_k ~= nil then
			vise.log("drug_dealer: ROUT 3 off")
		end
		route_k = nil
		return
	end
	local a = CONFIG.spots[k].at
	local d = doors[k]
	local x, y, z = a[1], a[2], a[3]
	if stoves[k] ~= nil then
		x, y, z = stoves[k][1], stoves[k][2], stoves[k][3]      -- set 176k: to the drug lab inside
	elseif d ~= nil then
		x, y, z = d.list[1].x, d.list[1].y, d.list[1].z
	end
	route_k = k
	vise.log("drug_dealer: ROUT 3 " .. string.format("%.2f %.2f %.2f", x, y, z))
end

local function where(k)
	local s = CONFIG.spots[k]
	if s == nil then
		return
	elseif own[k] and k ~= here then
		if route_k == k then
			route(nil)
			say("The route to " .. s.name .. " is off. It is still on your map.")
		else
			route(k)
			say(s.name .. " is " .. math.floor(metres(k) / 10 + 0.5) * 10 .. " m away. The route to its "
				.. (stoves[k] and "drug lab" or "front door") .. " is on your GPS.")
		end
	elseif k == here then
		say("You are in " .. s.name .. ". Set up drug labs here on this page.")
	else
		local a = s.at
		local deg = math.deg(math.atan2(a[1] - px, a[2] - py))
		say(s.name .. " is " .. math.floor(metres(k) / 10 + 0.5) * 10 .. " m " .. COMPASS[math.floor((deg + 382.5) / 45) % 8 + 1]
			.. " of you: the house with the dollar sign on your map."
			.. (own[k] and " Walk in through its door." or (" For sale for " .. money(s.price)
			.. " from BuckMe: walk in and pick Buy on this page.")))
	end
end

-- ---- What the other scripts say ----------------------------------------------------------------
pcall(vise.events.on, "drug_cmd", function(text)
	local word = string.match(tostring(text), "^p|(t%a+)$")
	if word == "tbuy" or (word ~= nil and string.sub(word, 1, 2) == "tw" and #word == 3) then
		want = word
	end
end)
pcall(vise.events.on, "drug_trap_paid", function(text)
	answer = tostring(text)
end)
pcall(vise.events.on, "drug_ui", function(text)       -- a screen script has just loaded
	if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
		rows_sent, house_sent = nil, nil
	end
end)

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function(reason)
		if reason ~= "shutdown" then
			for k in CONFIG.spots do
				blip_drop(k)
			end
			prompt_drop(D)
			route(nil)
			prompt_drop(B)
		end
	end)
end

do
	local n = 0
	for _ in own do
		n += 1
	end
	vise.log(TAG .. "loaded: " .. n .. " of " .. #CONFIG.spots .. " trap houses yours")
end

-- Set 176o ("clear any people from spawning in the trap houses"): while you are within `clear_near`
-- of a trap house, the people the game puts inside it are taken away. Asked around its place, its
-- drug lab and its door (PED::GET_CLOSEST_PED gives one at a time); a person counts when the game
-- has them in an interior and within `clear_r` of the place. Never you, anyone in a car, or a
-- mission person: your crew, workers, customers and the plugin's people are all mission people.
local cleared = 0
local clear_seen, clear_said = {}, 0     -- set 176x: people left alone, logged once each
local mission_first = {}                 -- set 176y: [person] = the tick a mission person was first seen inside
local function clear_one(h, ped, k)
	if h == ped or not vise.native.handle_valid(h) then
		return
	end
	local _, player = pcall(N, "PED::IS_PED_A_PLAYER", "h->b", h)
	if player == true then
		return
	end
	local ok1, mission = pcall(N, "ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
	local ok2, in_car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false)
	local ok3, inn = pcall(N, "INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", h)
	if not (ok1 and ok2 and ok3) or in_car == true or type(inn) ~= "number" or inn == 0 then
		return
	end
	-- Set 176x ("traphouses still have npcs in them that arent growers or cooks"): people the
	-- game's own scripts put in a house are mission people too. In a house of yours they go as
	-- well, but never your side: your relationship group (your hired cooks and growers are in it,
	-- drug-inv.asi 0.47.5, as bodyguards are), your group, or anyone who likes you more (a partner).
	local _, mine_rel = pcall(N, "PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", ped)
	local _, rel = pcall(N, "PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
	local _, likes = pcall(N, "PED::GET_RELATIONSHIP_BETWEEN_PEDS", "h,h->i32", h, ped)
	local _, grp = pcall(N, "PED::GET_PED_GROUP_INDEX", "h->i32", ped)
	local _, member = pcall(N, "PED::IS_PED_GROUP_MEMBER", "h,i32,b->b", h, type(grp) == "number" and grp or -1, false)
	local side = (type(rel) == "number" and rel ~= 0 and rel == mine_rel) or member == true
		or (type(likes) == "number" and likes >= 0 and likes <= 2)
	-- Set 176y ("my worker gets despawned"): the sweep took a grower the moment the game made
	-- him, before the plugin had put him on your side. A mission person now goes only once seen
	-- inside for CONFIG.mission_wait ticks and still not on your side (drug-inv.asi 0.47.6 also
	-- puts a worker on your side as he is made).
	local young = false
	if mission ~= false and not side then
		local first = mission_first[h]
		if first == nil then
			mission_first[h], first = tick, tick
		end
		young = tick - first < CONFIG.mission_wait
	end
	if young then
		return
	end
	if side or (mission ~= false and own[k] == nil) then
		if mission ~= false and clear_seen[h] == nil and clear_said < 20 then
			clear_seen[h], clear_said = true, clear_said + 1
			vise.log(TAG .. string.format("%s: left a person inside alone (%s; group %s, relationship %s)", CONFIG.spots[k].name,
				side and "your side" or "the game's, in a house not yours", tostring(rel), tostring(likes)))
		end
		return
	end
	local okp, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
	local at = CONFIG.spots[k].at
	if not okp or type(x) ~= "number" or (x - at[1]) ^ 2 + (y - at[2]) ^ 2 > CONFIG.clear_r ^ 2 or math.abs(z - at[3]) > 6 then
		return
	end
	pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	local b = buffer.fromstring(h)
	local ok = pcall(N, "PED::DELETE_PED", "buf->", b)
	if not ok then
		ok = pcall(N, "ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
	end
	cleared += 1
	local _, still = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
	if still == true then
		-- the game would not delete them (they are not this script's): out of the house and out of
		-- the world, then left to the game to clear away
		pcall(N, "ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b,f32->", h, x, y, -180.0, false, false, false, false, 0.0)
		pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
		pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(h))
	end
	if cleared <= 30 then
		local hex = string.gsub(string.sub(h, 9, 16), ".", function(c) return string.format("%02X", string.byte(c)) end)
		vise.log(TAG .. string.format("%s: a person inside taken away at %.1f %.1f %.1f (%s; still there %s; person %s; %d so far)",
			CONFIG.spots[k].name, x, y, z, ok and "deleted" or "the delete failed", tostring(still), hex, cleared)
			.. (mission ~= false and " (the game's mission person)" or ""))
	end
end
-- Set 176x: the game gives only the closest person to a point, and that was often you or a worker
-- of yours, so anyone behind them was never seen. Now a grid: points 2.5 m apart over the
-- house at three heights, each asking within 1.8 m, CONFIG.clear_batch points a step.
local GRID = {}
for _, dz in { -2.0, 1.0, 4.0 } do
	for gx = -4, 4 do
		for gy = -4, 4 do
			table.insert(GRID, { gx * 2.5, gy * 2.5, dz })
		end
	end
end
local grid_at = 0
local function clear_step(ped)
	for k, s in CONFIG.spots do
		if (s.at[1] - px) ^ 2 + (s.at[2] - py) ^ 2 < CONFIG.clear_near ^ 2 then
			for _ = 1, CONFIG.clear_batch do
				grid_at = grid_at % #GRID + 1
				local g = GRID[grid_at]
				local out = buffer.create(16)
				local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", s.at[1] + g[1], s.at[2] + g[2], s.at[3] + g[3],
					1.8, true, true, out, false, true, true, true)
				if ok and found == true then
					clear_one(buffer.tostring(out), ped, k)
				end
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
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		return
	end
	if tick % 450 == 5 then
		interiors()
	end
	ped_now = ped
	door_step()
	buy_step(ped)
	scan_step()
	if tick % 5 == 2 and have_pos then
		ray_step(ped)
	end
	if tick % 5 == 4 and have_pos then
		stove_step(ped)
	end
	if tick % 5 == 1 and have_pos then
		home_step(ped)
	end
	if tick % 3 == 2 and have_pos then
		clear_step(ped)     -- set 176x: a few grid points every 3 ticks (the house in about 3 s)
	end
	if tick == 300 then
		for k in stoves do
			lab_ask(k)        -- once after loading: drug_dealer.luau is up by then
		end
		for _, c in homes do
			home_ask(c)       -- set 176p: a home's lab put back if it was taken away
		end
		-- set 176t: the tutorial's Cooker and trap house steps are told what is there already
		if #homes > 0 then
			pcall(vise.events.emit, "drug_tut", "cooker")
		end
		if next(own) ~= nil then
			pcall(vise.events.emit, "drug_tut", "own")
		end
	end
	local act = want ~= nil or answer ~= nil
	if not act and tick % 20 ~= 7 then
		return
	end
	look(ped)
	if tick % 20 == 7 then
		scan_pick()
	end
	if tick % 15 == 7 then
		doors_keep()
	end
	if route_k ~= nil and tick % 20 == 7 and have_pos and metres(route_k) < CONFIG.route_end then
		route(nil)
	end
	if answer ~= nil then
		local a = answer
		answer = nil
		if a == "1" then
			bought()
		else
			pending = nil       -- drug_plug.luau has said why
		end
	end
	if pending ~= nil and tick - pending.at > 60 * CONFIG.ticks_per_second then
		pending = nil
	end
	if want ~= nil then
		local w = want
		want = nil
		if w == "tbuy" then
			buy()
		else
			where(string.byte(w, 3) - 96)
		end
	end
	if tick % 430 == 27 or (tick < 430 and tick % 60 == 7) then
		blips_keep()
	end
	local r = rows()
	if r ~= rows_sent then
		rows_sent = r
		pcall(vise.events.emit, "drug_trap_rows", r)
	end
	-- set 189z8: the houses you own, for drug_plugs.luau's import deliveries ("name|x,y,z;...")
	-- (set 189z17: this part of the tick only runs when tick % 20 == 7, so "tick % 430 == 113" never
	-- came true and the list was never sent: every import package went to the Plug)
	if tick % 420 == 107 then
		local t = {}
		for k, sp in CONFIG.spots do
			if own[k] then
				-- (set 191: and its stash number, for lib\drug_turf.luau: a gang may rob it)
				table.insert(t, string.format("%s|%.2f,%.2f,%.2f|%d", sp.name, sp.at[1], sp.at[2], sp.at[3], id_of(k)))
			end
		end
		pcall(vise.events.emit, "drug_traps_own", table.concat(t, ";"))
	end
	local h = here and tostring(id_of(here)) or "0"
	if h ~= house_sent then
		house_sent = h
		pcall(vise.events.emit, "drug_house", h)
	end
end)
