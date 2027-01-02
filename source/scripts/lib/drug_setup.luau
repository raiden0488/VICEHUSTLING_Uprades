-- drug_setup.luau (FORK ADDITION, not in sylvester's VICEHUSTLING; for drug_dropoff.luau): texted meets that are set-ups.
-- A set-up gave itself away (two armed dealers in body armour right beside the customer, and a text saying
-- "they are attacking"). Now:
--   * the crew is the gang of that part of the map (lib\drug_area.luau, lib\drug_turf.luau); where no gang is at home,
--     people who look like the area's own. They stand about 20 to 34 m off, spread out, all but one behind something, and do nothing;
--   * the customer behaves like any other, and stalls: counts the money, looks for it, asks if you are alone;
--   * while he does, they stroll over. Only then the guns come out, and they say so themselves (lib\drug_voices.luau);
--   * honest customers stall now and then too, or have a friend standing about, or move the meet: none of it is proof;
--   * the one who set you up runs. Catch him (get to him, or put a gun on him) and he pays you off.
-- Nothing is taken from a distance: only once they physically hit you, or you die.
-- One of the crew carries no gun: he walks up to you and swings. When that lands they take the drugs you
-- carry and part of your cash; if you die, your drugs are gone as with any death (drug_dealer.luau). Fight them off, keep him off you or get
-- away, and nothing is lost. Once the guns are out the crew has red marks (over their heads and on the map), afterwards
-- only the one who has your things; loot him to get it all back.
-- The helper plugin's own trap is off while this runs (drug_orders.luau, risk_line). CONFIG.on = false: the old trap.
local N = vise.native.call
local TAG = "drug_setup: "
local S = {}
S.CONFIG = {
	on = true,
	crew = { 2, 3 },       -- how many, least and most
	women = 0,             -- of 100 of the crew, where a woman of the area is known (was 25: the area's people are
	                       -- civilians to the game and panic)
	make = 190,            -- metres from the spot at which they are made (out of your sight if you are nearer than 60)
	ring = { 20, 34 },     -- metres from the customer where they stand about (10 to 20 was too close and obvious)
	friend = { 5, 8 },     -- and an honest one's friend
	apart = 14,            -- and from each other
	meet = 5.0,            -- metres from him: the meet begins, he stalls
	come = { 0.0, 5.0 },   -- seconds after that until each of them comes over
	close = 9.0,           -- metres from you: near enough, the guns come out
	hold = { 5.0, 7.0 },   -- metres: so near those with guns come, no nearer
	stall = { 9, 15 },     -- seconds he stalls for them, least and most
	cop = 35,              -- metres: with police about this near they wait, and then leave it
	gun = 0x5875B5DC,      -- the Klose K17
	wait = 3.0,            -- seconds from the guns coming out until the one with bare hands goes for you
	touch = 2.5,           -- metres: a blow from nearer than this is one he landed himself
	late = 22,             -- seconds he tries; then they leave it
	tags = true,           -- red marks over the crew's heads, once the guns are out
	settle = 5,            -- seconds after the robbery before you can catch the one who set you up
	cash = 50, max_cash = 5000,      -- percent of your cash, and at most
	leave = 11,            -- metres from the nearest: further off you have walked away from it
	shoots = 60,           -- of 100: and then they shoot
	fight = 180,           -- seconds they fight at most
	back = 180,            -- seconds in which you can take it back
	knocked = 3,           -- seconds he lies knocked out, not dead, until standing over him is enough to take it back
	keep = 8,              -- seconds his friends hold their guns on you after it, while he gets away
	lost = 260,            -- metres: further off he is gone
	runs = 60,             -- of 100 who set you up: run for it (the others just walk off)
	catch = 2.6,           -- metres: you have him
	pays = { 25, 60 },     -- percent of what he had promised, when you catch him
	-- honest customers, of 100
	h_stall = 25, h_secs = { 2.5, 4.5 }, h_friend = 12, h_bye = 50,
	h_wait = 50,            -- of the honest ones who stall or have a friend there, percent who wait for you to get out of the car
	                        -- (who sets you up always waits: if nobody else did, that would give him away)
	-- the meet is moved while you are on your way: of 100 set-ups / of 100 honest ones, by so many metres
	move_bad = 35, move_good = 6, move = { 45, 110 },
}
local C = S.CONFIG
local E, V, R, AREA, EYE = nil, nil, nil, nil, nil
-- the game's gangs and their people, as in lib\drug_turf.luau
local GANGS = {
	{ name = "Kingfishers", models = { "c6781efa67d2dae7", "9bf5447492aeefe2", "259b29e87849afee" } },
	{ name = "Guardia", models = { "3a978560bd62cde3", "47a40fb31d871395", "ad1e45f84bbcb6c0" } },
	{ name = "PTT", models = { "304ba43af11ffcd4", "cd6d751ba0862bf7", "7bf0a84891a9a1cd", "197266ab6312a9b4" } },
	{ name = "Final Chapter", models = { "f409f72cee49ede6", "760b47539ccb62ef", "82ce64edb982f29b" } },
	{ name = "San 4 San", models = { "9f0f8592f1316c90", "b878414f80df5b42", "ac15c475079db8c2" } },
	{ name = "La Polilla Negra", models = { "052c28dd4e645be0", "e3a74c7b8720055e", "7905f33ccfc2e4e3" } },
	{ name = "Kolt & Associates", models = { "575ab5e9b00466e4", "28a737e2064ed4dc" } },
	{ name = "M7 Mara", models = { "6ee1534010e24b98", "3a9068264b217056" } },
}
local s = nil              -- the meet under way
local g = nil              -- what came of it: the crew out in the open { men, bait, phase, ... }
local bait = nil           -- the one who set you up, on the run { h, voice, price, runs, who, t0 }
local runs = {}            -- who is running from you: [h] = { t, way, ... } (run_step)
local old = {}             -- people of ours who are no longer needed: { h, t }
local note, tick = nil, 0

local function q(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	if ok then
		return v
	end
	return nil
end
local function yes(v)
	return v == true or v == 1
end
-- What was said of the last meet is kept in the save file of the script too: vise.log is empty again once the game starts.
local lines = {}
local function log(t)
	vise.log(TAG .. t)
	if S.on_log then
		S.on_log(t)
	elseif #lines < 200 then
		table.insert(lines, string.format("%.1f %s", tick / 43, t))
	end
end
local function keep_log()
	if S.on_log == nil then
		pcall(vise.storage.set, "setup_log", table.concat(lines, "\n"))
	end
end
local function valid(h)
	return type(h) == "string" and #h == 16 and vise.native.handle_valid(h) == true
end
local function at(h)
	if not valid(h) then
		return nil
	end
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
		return x, y, z
	end
	return nil
end
local function dead(h)
	return not valid(h) or yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", h))
end
local function out(h)      -- dead or knocked out
	return dead(h) or yes(q("PED::IS_PED_RAGDOLL", "h->b", h))
end
local function dist(h, x, y)
	local hx, hy, hz = at(h)
	return hx and math.sqrt((hx - x) ^ 2 + (hy - y) ^ 2) or math.huge, hz
end
-- Nothing between you and him, neither at the head nor below the top of a garden fence (walls, fences, things; no cars).
local function probe(ax, ay, az, bx, by, bz)
	local ok, id = pcall(N, "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,u32,h,u32->i32",
		ax, ay, az, bx, by, bz, 17, string.rep("\0", 16), 0)
	if not ok or type(id) ~= "number" or id == 0 then
		return true
	end
	local hit, v1, v2, e = buffer.create(4), buffer.create(16), buffer.create(16), buffer.create(16)
	local ok2, st = pcall(N, "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, v1, v2, e, false)
	return not (ok2 and st == 2 and buffer.readi32(hit, 0) ~= 0)
end
local function open_to(h, x, y, z)
	local hx, hy, hz = at(h)
	return hx ~= nil and math.abs(hz - z) < 2.5 and probe(x, y, z + 0.6, hx, hy, hz + 0.6) and probe(x, y, z - 0.2, hx, hy, hz - 0.2)
end
-- A red mark on the map that goes with him.
local function unmark(m)
	if m.blip then
		local b = buffer.create(4)
		buffer.writei32(b, 0, m.blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then      -- (the plugin takes it off: see drug_dropoff.luau)
			vise.log(E.ask .. "UNBL " .. m.blip)
		end
		m.blip = nil
	end
end
local function mark(m)
	local x, y, z = at(m.h)
	if x == nil then
		return unmark(m)
	elseif m.blip == nil then
		local id = q("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", vise.joaat("blip_style_objective"), x, y, z)
		m.blip = type(id) == "number" and id ~= 0 and id or false
		if m.blip then
			pcall(N, "MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", m.blip, true, 0x333FC632)      -- color_red
		end
	elseif m.blip then
		pcall(N, "MAP::SET_BLIP_COORDS", "i32,v3->", m.blip, x, y, z)
	end
end
local function rnd(t)
	return t[1] + math.random() * (t[2] - t[1])
end
local function woman(h)
	return q("PED::IS_PED_MALE", "h->b", h) == false
end

-- A customer's own voice: cast once and kept with the name (the same woman or man, that is).
function S.voice_of(who, girl, group)
	local ok, text = pcall(vise.storage.get, "voices")
	text = ok and type(text) == "string" and text or ""
	local was = type(who) == "string" and string.match(";" .. text, ";" .. string.gsub(who, "%p", "%%%0") .. "=([^;]+)") or nil
	local known = false
	for _, names in V.GROUP do
		known = known or table.find(names, was) ~= nil
	end
	if known and (V.WOMAN[was] == true) == (girl == true) then
		return was
	end
	local v = V.cast(girl, group)
	if type(who) == "string" then
		local parts = {}
		for name, old in string.gmatch(text, "([^=;]+)=([^;]+)") do
			if name ~= who then
				table.insert(parts, name .. "=" .. old)
			end
		end
		table.insert(parts, who .. "=" .. v)
		pcall(vise.storage.set, "voices", table.concat(parts, ";"))
		log(who .. " has the voice " .. v .. " from now on")
	end
	return v
end

-- e: { say, emit, street, voices, rivals, tps, cash, hex, ask, save, load, stash, done, find, moved }
function S.init(e)
	E, V, R = e, e.voices, e.rivals
	local ok, m = pcall(require, "drug_area")
	AREA = ok and type(m) == "table" and type(m.gang_at) == "function" and m or nil
	ok, m = pcall(require, "drug_unseen")
	EYE = ok and type(m) == "table" and m or nil
	if V then
		V.init({ log = function(t) vise.log(t) end, tps = e.tps })
	end
	if R then
		R.init({ tps = e.tps, say = e.say, emit = e.emit, log = function(t) log(t) end })
	end
	if V then                  -- for lib\drug_stickup.luau: the passer-by who robs you
		S.voices = { cast = function(h, x, y) return V.cast(woman(h), S.group(x or 0, y or 0)) end,
			say = function(h, me, kind, voice) return V.say(h, me, kind, voice, { own = true }) end }
	end
	local okl, was = pcall(e.load)
	if okl and type(was) == "string" and was ~= "" then       -- the script was loaded anew before you could take it back
		S.owed = was
	end
	log("ready: " .. #GANGS .. " gangs" .. (AREA and "" or ", no lib\\drug_area.luau") .. (V and "" or ", no voices"))
	return S
end
-- From drug_orders.luau before an order: "<chance of 100>|<men>|<women>", models of the people of that place.
function S.note(text)
	local p, m, f = string.match(tostring(text), "^(%d+)|([%x,]*)|([%x,]*)$")
	note = { p = tonumber(p) or 0, m = {}, f = {} }
	for k, t in { m = m or "", f = f or "" } do
		for h in string.gmatch(t, "%x+") do
			if #h == 16 then
				table.insert(note[k], h)
			end
		end
	end
end

-- Which voices fit there (a key of drug_voices' GROUP).
function S.group(x, y)
	if AREA == nil or V == nil then
		return "any"
	end
	local i, why = AREA.gang_number(x, y, GANGS)
	return i and not string.find(tostring(why), "no gang of its own", 1, true) and V.GANG[GANGS[i].name] or "any"
end

-- ---- people of ours ----------------------------------------------------------------------
local function ground(x, y, z, wide)
	local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, wide or 4.0, 3)
	if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and not (gx == 0 and gy == 0) then
		return gx, gy, gz
	end
	return nil
end
-- Where the game's map of walkable ground is empty (Port Gellhorn's shore and runway: 9 of 10 places asked gave nothing,
-- self-test of 2027-01-01 18:27): the ground itself, found by a look straight down, about as high as the meet.
local function bottom(x, y, z)
	local ok, id = pcall(N, "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,u32,h,u32->i32",
		x, y, z + 3.0, x, y, z - 3.0, 1, string.rep("\0", 16), 0)
	if not ok or type(id) ~= "number" or id == 0 then
		return nil
	end
	local hit, v1, v2, e = buffer.create(8), buffer.create(32), buffer.create(32), buffer.create(32)
	local ok2, st = pcall(N, "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, v1, v2, e, false)
	if not ok2 or st ~= 2 or buffer.readi32(hit, 0) == 0 then
		return nil
	end
	local hx, hy, hz = buffer.readf32(v1, 0), buffer.readf32(v1, 4), buffer.readf32(v1, 8)
	local up = buffer.readf32(v2, 8)
	if math.abs(hx - x) > 0.5 or math.abs(hy - y) > 0.5 or math.abs(hz - z) > 1.6 or up < 0.85 then      -- (a slope, a roof, the sea bed)
		return nil
	end
	return hx, hy, hz
end
local function room(x, y, z)
	local i = q("INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	return type(i) == "number" and i or 0
end
local function road(x, y, z)
	return yes(q("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z))
end
-- At a kerb stand signs, lamps and hydrants: nobody waits there (the man of 2027-01-01 18:16 stood by a stop sign).
local function kerb(x, y, z)
	for i = 0, 7 do
		local a = i * math.pi / 4
		if road(x + math.sin(a) * 6, y + math.cos(a) * 6, z) then
			return true
		end
	end
	return false
end
-- May somebody of ours appear here? age: seconds he has been looked a place for; what is asked gets less with time (at
-- 18:16 the second man never got one). no: what was wrong with the places, for the log.
local function free_spot(x, y, z, px, py, age, no)
	local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	local why = nil
	if d < (age > 8 and 16 or 22) then
		why = "near you"
	elseif math.abs(z - s.z) > (age > 4 and 7 or 3.5) then
		why = "height"
	elseif road(x, y, z) or age < 8 and kerb(x, y, z) then
		why = "road"
	elseif room(x, y, z) ~= s.room then
		why = "indoors"
	elseif d < 60 and not (EYE and EYE.ok(x, y, z, N)) then
		why = "in sight"
	else
		local apart = age > 8 and 2 or age > 4 and 8 or C.apart
		for _, m in s.men do
			if m.x and (m.x - x) ^ 2 + (m.y - y) ^ 2 < apart ^ 2 then
				why = "the other one"
			end
		end
	end
	if why then
		no[why] = (no[why] or 0) + 1
		return false
	end
	return true
end
local function keep(h)
	pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
-- The game makes people unseen: whoever makes one has to show him. (Forgotten at first: in the first two tests
-- the crew was there and talked, but nobody could see it.)
local function appear(h)
	pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
	pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
end
local function seen(h)
	return q("ENTITY::IS_ENTITY_VISIBLE", "h->b", h) ~= false
end
local function calm(h, x, y, z, stroll)      -- stands about, or strolls a few metres; stroll: somebody you may see, always on his way
	if stroll then
		pcall(N, "TASK::TASK_WANDER_IN_AREA", "h,v3,f32,f32,f32,b->", h, x, y, z, 10.0, 4.0, 3.0, false)
	elseif math.random(2) == 1 then
		pcall(N, "TASK::TASK_WANDER_IN_AREA", "h,v3,f32,f32,f32,b->", h, x, y, z, 4.0, 2.0, 8.0, false)
	else
		pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
	end
end
local function let_go(h, flee)        -- the game's again, and off he goes
	if not valid(h) then
		return
	end
	runs[h] = nil
	if not dead(h) then
		pcall(N, "TASK::CLEAR_PED_TASKS", "h->", h)
		if not flee then
			pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)
		end
	end
	table.insert(old, { h = h, t = tick })
end
local function free_old(all)
	local px, py = E.where()
	for i = #old, 1, -1 do
		local o = old[i]
		if all or not valid(o.h) or dist(o.h, px, py) > 130 or tick - o.t > 300 * E.tps then
			if valid(o.h) then
				pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", o.h, false)
				pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", o.h, false)
				pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(o.h))
			end
			table.remove(old, i)
		end
	end
end

-- A woman of the area among them is a civilian to the game: killing her cost morality though she had held a gun on
-- them (group 9d85f5d4, no gang). So she gets the group of the gang man beside her.
local GROUP = 0xCC7D7358       -- Kolt & Associates' own, where no gang man is there to ask
local function group_of(h)
	local v = q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
	return type(v) == "number" and v ~= 0 and v or nil
end
local function side(men)
	local g0 = nil
	for _, m in men do
		g0 = g0 or m.own and m.h and valid(m.h) and group_of(m.h) or nil
	end
	for _, m in men do
		if m.h and not m.own and not m.friend and not m.sided and valid(m.h) then
			local was = group_of(m.h)
			pcall(N, "PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", m.h, g0 or GROUP)
			m.sided = true
			log(string.format("one of the area's people joins the crew: group %08x, was %08x", group_of(m.h) or 0, was or 0))
		end
	end
end

-- Who they are: the gang of the place, else the one with the nearest hideout; never the area's ordinary people. (They
-- cowered and ran in the middle of the robbery.)
local function pick_crew(x, y)
	local i, why = nil, "no map of the areas"
	if AREA then
		i, why = AREA.gang_number(x, y, GANGS)
	end
	local gang = GANGS[i or math.random(#GANGS)]
	return gang.models, gang.name, gang.name .. " (" .. tostring(why) .. ")"
end

-- ---- a meet ---------------------------------------------------------------------------------
-- An order begins. job: the order of drug_dropoff.luau. True: it is a set-up (he is then no officer either).
local want = nil      -- the cheat menu's test page
pcall(vise.events.on, "drug_admin", function(text)
	local w = string.match(tostring(text), "^t|(%l+)$")
	if E and (w == "stall" or w == "friend" or w == "move" or w == "runs") then
		want = w
		-- ("runs": drug_orders.luau makes the next order a set-up. Telling it from in here came too early: the event
		-- itself reached it after that and wiped it out.)
		E.say(w == "runs" and "Test: your next texted order is a set-up, and the customer runs from it."
			or "Test: your next texted order is an honest one, and " .. (w == "stall" and "the customer takes their time. Get out of the car to meet them." or w == "friend" and "a friend stands about. Get out of the car to meet them."
			or "the customer moves the meet."))
	end
end)
function S.begin(job)
	s = nil
	if not C.on or note == nil or E == nil then
		return false
	end
	table.clear(lines)
	local p = note.p
	local bad = p > 0 and math.random() * 100 < p
	s = { job = job, x = job.x, y = job.y, z = job.z, room = room(job.x, job.y, job.z), bad = bad, men = {}, models = {}, t0 = tick }
	local a, test = math.random(100), false
	if want == "runs" and bad then
		s.runs, want = true, nil
	elseif want and want ~= "runs" and p < 100 then
		bad, s.bad = false, false
		a = want == "friend" and 1 or want == "stall" and C.h_friend + 1 or 100
		want, test = nil, true
	end
	if bad then
		local models, gang, who = pick_crew(job.x, job.y)
		if models == nil then
			s.bad = false
			log(job.who .. ": nobody to do it with")
			return false
		end
		s.gang, s.group = gang, gang and V and V.GANG[gang] or "any"
		local n = math.random(C.crew[1], C.crew[2])
		for k = 1, n do            -- (the first one is always of the gang itself: see side())
			local girl = (gang == nil or k > 1) and #note.f > 0 and math.random(100) <= C.women
			local list = girl and note.f or models
			table.insert(s.men, { model = list[math.random(#list)], own = gang ~= nil and not girl })
		end
		s.move = a <= C.move_bad
		log(string.format("%s sets you up (%.1f of 100): %d of %s%s", job.who, p, n, who, s.move and ", and moves the meet" or ""))
	else
		s.friend = a <= C.h_friend and #note.m > 0
		s.stall = not s.friend and a <= C.h_friend + C.h_stall
		s.move = a > 100 - C.move_good
		s.wait = (s.friend or s.stall) and (test or math.random(100) <= C.h_wait)
		if s.friend then
			table.insert(s.men, { model = note.m[math.random(#note.m)], friend = true })
		end
		log(string.format("%s is honest (%.1f of 100)%s", job.who, p, s.friend and ", with a friend standing about" or s.stall and ", and takes his time"
			or s.move and ", and moves the meet" or "") .. (s.wait and "; waits for you to get out" or ""))
		s.group = S.group(job.x, job.y)
	end
	return bad
end
local function drop(why)
	if s == nil then
		return
	end
	for _, m in s.men do
		if m.h then
			let_go(m.h)
		end
		if m.req then
			pcall(N, "VISE::_CREATE_RELEASE", "u32->b", m.req)
		end
	end
	for m in s.models do
		pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", "0x" .. m)
	end
	if why and #s.men > 0 then
		log("over: " .. why)
	end
	s = nil
end
-- The order has ended. sold: he bought (an honest one says goodbye).
function S.ended(job, sold)
	if s == nil or s.job ~= job then
		return
	end
	if sold and s.him and V and not s.sprung and math.random(100) <= C.h_bye then
		V.say(s.him, E.me(), "bye", s.voice, { wait = 1.5 })
	end
	drop(sold and "sold" or "the order is off")
end

-- While he stalls nothing can be sold to him.
function S.block(job)
	return s ~= nil and s.job == job and s.met ~= nil and not s.free
end
function S.waits(job)          -- he does not come over to your car
	return s ~= nil and s.job == job and (s.bad or s.wait) and not s.free
end
function S.ask()               -- "Sell" pressed while he stalls
	if s and s.him and V and not V.busy(s.him) then
		V.say(s.him, E.me(), ({ "count", "search", "phone" })[math.random(3)], s.voice)
	end
end

local BARE = 0x5595784F       -- nothing in hand, as this game names it
local function gun_out(h)     -- what he has in his hand, nil: nothing
	local w = q("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", h)
	return type(w) == "number" and w ~= 0 and w ~= BARE and w or nil
end
-- A knife is no gun: it stays in his hand, and a cut is a blow like a punch. (On 2027-01-01 18:17 his was put away again
-- and again: his hand hung in the air, and he could not hit.)
local BLADE, is_blade = { [0xBB98E9A9] = true, [0xA17B7528] = true }, { [C.gun] = false, [0xA0F6D6A7] = false, [0x63701876] = false }      -- (the last three: guns seen in hands)
local function shooter(w)     -- w: what gun_out said; nil unless it is something that shoots
	if w == nil or BLADE[w] then
		return nil
	end
	if is_blade[w] == nil then
		-- (not only blades: what the area's man "had" in the ninth try was no gun, he stood there with empty hands)
		is_blade[w] = yes(q("WEAPON::IS_WEAPON_MELEE_WEAPON", "u32->b", w)) or q("WEAPON::IS_WEAPON_A_GUN", "u32->b", w) == false
	end
	return not is_blade[w] and w or nil
end
S.shooter = function(h) return shooter(gun_out(h)) end
local function fighting(h)
	return yes(q("PED::IS_PED_IN_MELEE_COMBAT", "h->b", h))
end
local function bare(h)
	pcall(N, "WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", h, BARE, true, 0, false, false, 4)
end
-- The game's gang people bring a gun of their own. In one test the one with "bare hands" drew
-- his, and his shot from 1.4 m counted as the blow. While he is still far off and unseen he draws it and drops it.
-- Gang people bring a gun of their own, people of the area don't, and the one we give does not always arrive (eighth try,
-- 2027-01-01 19:17: a woman of the crew stood there with empty hands). So: looked at again and again on the way over,
-- another gun each time, until he has one.
local GUNS = { C.gun, 0xA0F6D6A7, 0x63701876 }
local function own_gun(h)
	local best = q("WEAPON::GET_BEST_PED_WEAPON", "h,b,b->u32", h, false, false)
	best = type(best) == "number" and best ~= 0 and best ~= BARE and shooter(best) or nil
	if best then
		return best
	end
	for _, w in GUNS do
		if yes(q("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", h, w, 0, false)) then
			return w
		end
	end
	return nil
end
local function arm(m)
	if m.hands or m.friend or m.gun or (m.gifts or 0) >= 9 or tick < (m.gift_at or 0) or dead(m.h) then
		return
	end
	m.gun = own_gun(m.h)
	if m.gun then
		log(string.format("gun %08x is his%s", m.gun, m.gifts and ", after " .. m.gifts .. " given" or ""))
		return
	end
	m.gifts, m.gift_at = (m.gifts or 0) + 1, tick + math.floor(1.5 * E.tps)
	local w = GUNS[(m.gifts - 1) % #GUNS + 1]
	local ok, v = pcall(N, "VISE::_GIVE_ITEM_TO_PED", "h,u32,i32,i32->i32", m.h, w, 1, 3)
	if m.gifts <= 3 or m.gifts == 9 then
		log(string.format("no gun on one of them: %08x given, try %d: %s", w, m.gifts, tostring(v)))
	end
end
local function bare_step(m)
	if m.strip == nil or tick % 20 ~= 0 then
		return
	end
	m.strip += 1
	local w = gun_out(m.h)
	local best = q("WEAPON::GET_BEST_PED_WEAPON", "h,b,b->u32", m.h, false, false)
	best = type(best) == "number" and best ~= 0 and best ~= BARE and best or nil
	m.none = w == nil and best == nil and (m.none or 0) + 1 or 0
	if m.none > 0 and m.none < 4 then
		return                     -- (the game may only be about to hand it to him)
	elseif m.none >= 4 then
		log("the one with bare hands has no gun" .. (m.dropped and " any more" or ""))
		m.strip = nil
	elseif m.strip > 14 then
		log(string.format("the one with bare hands keeps his own gun (%08x): it is kept out of his hand", w or best or 0))
		bare(m.h)
		m.strip = nil
	elseif w then
		m.dropped = true
		pcall(N, "WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", m.h, false, 0, false, false)
	else
		pcall(N, "WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", m.h, best, true, 0, false, false, 4)
	end
end
local PENDING, READY = 1, 2      -- what VISE::_CREATE_RESULT answers
local function make_step(px, py)
	local d = math.sqrt((s.x - px) ^ 2 + (s.y - py) ^ 2)
	if #s.men == 0 or s.made then
		return
	end
	if s.load == nil then
		if d > (s.move and 150 or C.make) then      -- (a meet that is to be moved first)
			return
		end
		s.load = tick
		for _, m in s.men do
			s.models[m.model] = true
		end
		for m in s.models do
			pcall(N, "STREAMING::REQUEST_MODEL", "u64->", "0x" .. m)
		end
		return
	end
	-- One after another (asked for two in one go the game made one, in both tests).
	-- First VISE's own request that answers with the very person; then the plain one, and a look round the spot. Three
	-- tries each, every one at a new spot, and all of it in the log.
	local left, age = 0, tick - s.load
	local busy = false
	for i, m in s.men do
		if m.h or m.no then
			continue
		end
		left += 1
		if busy then
			continue
		end
		busy = true
		if m.x == nil then
			m.t0 = m.t0 or tick
			if yes(q("STREAMING::HAS_MODEL_LOADED", "u64->b", "0x" .. m.model)) then
				-- the far side of him from you first, then round; further out, and then beside one who is there, when
				-- nothing fits. Several places a look.
				local since = (tick - m.t0) / E.tps
				local first, mate = true, nil
				for _, o in s.men do
					first = first and not o.hands
					mate = mate or o ~= m and o.h and o
				end
				m.bad = m.bad or {}
				local x, y, z
				for try = 1, 5 do
					local c = s
					local a = math.atan2(s.x - px, s.y - py) + (i - 1) * (2 * math.pi / #s.men) + (math.random() - 0.5) * (1.6 + math.min(4.6, since))
					local r = rnd(m.friend and C.friend or C.ring) + (not m.friend and since > 4 and math.random() * 14 or 0)
					if mate and not m.friend and since > 6 and try > 3 then
						a, r = math.random() * 2 * math.pi, 2.5 + math.random() * 4
						c = mate
					end
					x, y, z = ground(c.x + math.sin(a) * r, c.y + math.cos(a) * r, c.z, since > 4 and 9.0 or 4.0)
					-- (no map of walkable ground: then only where nothing stands between that place and the meet)
					if x == nil and since > 1.5 and not m.friend then
						local gx, gy, gz = bottom(c.x + math.sin(a) * r, c.y + math.cos(a) * r, c.z)
						if gx and probe(s.x, s.y, s.z + 0.9, gx, gy, gz + 0.9) then
							x, y, z = gx, gy, gz
						end
					end
					if x == nil then
						m.bad["no ground"] = (m.bad["no ground"] or 0) + 1
					-- At first: the one with bare hands where nothing (a fence, a wall) is between that place and him, so
					-- that he can surely walk over; the others where something is, so that you don't see them stand there.
					elseif not m.friend and since < 1.5 and probe(s.x, s.y, s.z + 0.7, x, y, z + 0.7) ~= first then
						m.bad.view = (m.bad.view or 0) + 1
						x = nil
					elseif (x - s.x) ^ 2 + (y - s.y) ^ 2 <= (m.friend and 9 or 49) or not free_spot(x, y, z, px, py, m.friend and 0 or since, m.bad) then
						x = nil
					end
					if x then
						break
					end
				end
				if x then
					m.tries = (m.tries or 0) + 1
					m.req = nil
					local hd = math.random() * 2 * math.pi
					local ok, v
					if m.tries % 2 == 1 then
						ok, v = pcall(N, "VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", "0x" .. m.model, x, y, z, hd)
						if ok and type(v) == "number" and v ~= 0 then
							m.req = v
						else
							log("crew " .. i .. ": no tracked request (" .. tostring(v) .. "), the plain one")
						end
					end
					if m.req == nil then
						ok, v = pcall(N, "VISE::_CREATE_PED", "u64,v3,f32->i32", "0x" .. m.model, x, y, z, hd)
						ok = ok and v == 1
					end
					if ok then
						m.x, m.y, m.z, m.t = x, y, z, tick
					elseif m.tries >= 6 then
						m.no = true
						log("crew " .. i .. ": refused (" .. tostring(v) .. ")")
					end
				end
			end
			if m.x == nil and tick - m.t0 > 6 * E.tps and not m.told then
				m.told = true
				local why = {}
				for k, n in m.bad or {} do
					table.insert(why, n .. " " .. k)
				end
				log("crew " .. i .. ": " .. (yes(q("STREAMING::HAS_MODEL_LOADED", "u64->b", "0x" .. m.model)) and "no spot yet (" .. table.concat(why, ", ") .. ")" or "the model is not loaded yet"))
			end
		else
			local h, how, over = nil, "found at the spot", tick - m.t > 3 * E.tps
			if m.req then
				local ok, state, got = pcall(N, "VISE::_CREATE_RESULT", "u32->i32,h", m.req)
				if ok and state == READY and valid(got) then
					h, how = got, "tracked"
				elseif not ok or state ~= PENDING then
					log("crew " .. i .. ": the tracked request ended with " .. tostring(state))
					pcall(N, "VISE::_CREATE_RELEASE", "u32->b", m.req)
					m.req = nil
				end
				if m.req and (h or over) then
					pcall(N, "VISE::_CREATE_RELEASE", "u32->b", m.req)
					m.req = nil
				end
			end
			if h == nil and m.req == nil then
				local buf = buffer.create(16)
				local wide = (tick // 5) % 2 == 0      -- (both ways of asking that are known to find such people)
				local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", m.x, m.y, m.z + (wide and 0 or 1.0), wide and 4.0 or 2.5, true, true, buf, false, not wide, not wide, not wide)
				local c = buffer.tostring(buf)
				if ok and yes(found) and valid(c) and c ~= E.me() and c ~= s.him and E.street.model(c) == m.model then
					h = c
				end
			end
			for _, o in s.men do
				if h ~= nil and o.h == h then
					h = nil
				end
			end
			if h ~= nil then
				if m.req then
					pcall(N, "VISE::_CREATE_RELEASE", "u32->b", m.req)
					m.req = nil
				end
				m.h = h
				m.woman = woman(h)
				local was = tostring(q("ENTITY::IS_ENTITY_VISIBLE", "h->b", h))
				keep(h)
				appear(h)
				pcall(N, "ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", h, false)
				if not m.friend then           -- the first one who is really there is the one without a gun
					m.hands = true
					for _, o in s.men do
						if o ~= m and o.hands then
							m.hands = false
						end
					end
				end
				if m.hands then
					m.strip = 0                -- a gun the game gave him goes (bare_step)
				end
				calm(h, m.x, m.y, m.z, m.hands)
				m.gift_at = tick + E.tps       -- (time for the gun of his own: arm)
				log(string.format("crew %d: %s, model %s, try %d, %.1f s, %.0f m from you; visible was %s, now %s%s", i, how, m.model, m.tries, (tick - m.t) / E.tps,
					dist(h, px, py), was, tostring(q("ENTITY::IS_ENTITY_VISIBLE", "h->b", h)), m.hands and "; bare hands" or ""))
			elseif over then
				log(string.format("crew %d: nobody came at try %d, %.0f m from you", i, m.tries, math.sqrt((m.x - px) ^ 2 + (m.y - py) ^ 2)))
				m.x = nil
				if m.tries >= 6 then
					m.no = true
				end
			end
		end
	end
	if left == 0 or age > (s.met and 20 or 40) * E.tps then
		s.made = true
		for i = #s.men, 1, -1 do
			if not s.men[i].h then
				table.remove(s.men, i)
			end
		end
		for m in s.models do
			pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", "0x" .. m)
		end
		s.models = {}
		local shown = 0
		for _, m in s.men do
			shown += seen(m.h) and 1 or 0
		end
		log(#s.men .. (s.bad and " of them stand about, " or " friend stands about, ") .. math.floor(d) .. " m from you, " .. shown .. " of them shown")
		if s.bad and #s.men == 0 then
			s.bad = false                -- nobody came: he buys after all
			log("nobody could be made: he buys after all")
		elseif not s.bad and #s.men == 0 then
			s.friend = false
		end
	end
end

-- The meet is moved a little while you are still on your way.
local function move_step(px, py)
	if not s.move or s.load ~= nil then
		return
	end
	local d = math.sqrt((s.x - px) ^ 2 + (s.y - py) ^ 2)
	if d < 140 then
		s.move = false
		return
	elseif tick - s.t0 < 4 * E.tps or d > 400 then
		return
	end
	s.tries = (s.tries or 0) + 1
	if s.tries > 20 then
		s.move = false
		return
	end
	local a, r = math.random() * 2 * math.pi, rnd(C.move)
	local x, y, z = ground(s.x + math.sin(a) * r, s.y + math.cos(a) * r, s.z)
	if x == nil or math.abs(z - s.z) > 6 or road(x, y, z) or room(x, y, z) ~= s.room or (x - s.x) ^ 2 + (y - s.y) ^ 2 < 30 ^ 2
		or (x - px) ^ 2 + (y - py) ^ 2 < 125 ^ 2 then
		return
	end
	s.move = false
	if E.moved(s.job, x, y, z) then
		s.x, s.y, s.z = x, y, z
		log(string.format("the meet is moved %.0f m, to %.1f %.1f %.1f", r, x, y, z))
		E.say(s.job.who .. ": " .. ({ "change of plans, meet me round the corner. Look at your map.", "too many people here. I moved a bit, check the map.",
			"not here. I'm down the block now, see the map." })[math.random(3)])
	end
end

local spring
local function meet_step(me, px, py, pz, foot)
	local d = math.sqrt((s.x - px) ^ 2 + (s.y - py) ^ 2)
	if s.him == nil then
		if d < 40 then
			local h = E.find(me, s.x, s.y, s.z + 1.0, 2.5)
			for _, m in s.men do
				if m.h == h then
					h = nil
				end
			end
			if h then
				s.him = h
				if V then
					s.voice = S.voice_of(s.job.who, woman(h), s.group)
				end
			end
		end
		if s.him == nil then
			return
		end
	end
	local hx, hy, hz = at(s.him)
	if hx == nil or dead(s.him) then
		return
	end
	d = math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2)
	local near = d <= C.meet and math.abs(hz - pz) < 3 and foot or (not foot and not s.bad and not s.wait and d < 7 and (q("ENTITY::GET_ENTITY_SPEED", "h->f32", me) or 9) < 1.0)
	if s.met == nil then
		if not near then
			return
		end
		s.met = tick
		if not (s.bad or s.stall or s.friend) or (not foot and not s.bad) then
			s.free = true
			return
		end
		s.secs = s.bad and rnd(C.stall) or s.friend and 1.5 or rnd(C.h_secs)
		if V then
			s.line = s.friend and "friend" or ({ "count", "alone", "look" })[math.random(3)]
			V.say(s.him, me, s.line, s.voice, { wait = 0.4 })
		end
		for _, m in s.men do
			m.go = tick + math.floor(rnd(C.come) * E.tps)
		end
		log(string.format("the meet: %s %s, %.1f s", s.job.who, s.bad and "stalls for them" or "takes his time", s.secs))
		return
	end
	if s.free then
		return
	end
	local age = (tick - s.met) / E.tps
	if not s.bad then
		s.free = age >= s.secs
		return
	end
	-- it is a set-up: they come over
	if not s.again and age > 3.2 and (V == nil or not V.busy(s.him)) then
		s.again = true
		if V then
			V.say(s.him, me, ({ "search", "phone", "friend" })[math.random(s.men[1] and not s.men[1].woman and 3 or 2)], s.voice)
		end
	end
	local best, fist = math.huge, math.huge      -- the nearest one who stands in the open with you; the one with bare hands
	for _, m in s.men do
		if not dead(m.h) then
			local md = dist(m.h, px, py)
			if not seen(m.h) then
				appear(m.h)                     -- (asked again until the game shows him; he counts only then)
				if not m.ghost then
					m.ghost = true
					log("one of them is not shown yet")
				end
			elseif md <= C.close and open_to(m.h, px, py, pz) then
				best = math.min(best, md)
			end
			if m.hands then
				fist = md
			end
			if tick >= (m.go or 0) and tick - (m.sent or -100000) > 5 * E.tps then      -- (they hurry when he runs out of excuses)
				m.sent = tick
				pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", m.h, me, -1, m.hands and 5.0 or 7.0, age > s.secs and 2.0 or 1.0)
			end
		end
	end
	if age > s.secs and not s.third then
		s.third = true
		if V and not V.busy(s.him) then
			V.say(s.him, me, s.line ~= "look" and "look" or "count", s.voice)
		end
	end
	local cop = E.street.police(px, py, pz, true)
	if cop and cop <= C.cop then
		if age > 20 then
			log("police about: they leave it, he buys")
			s.free, s.bad = true, false
			for _, m in s.men do
				if m.h and not dead(m.h) then
					pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", m.h, 10.0, 10)
				end
			end
		end
		return
	end
	local heard = V == nil or V.silent or s.again and age > 5 and not V.busy(s.him)      -- he has said his two lines
	if best <= C.close and heard and (s.made or age > 12) and (fist < 14 or fist == math.huge or age > s.secs + 8) then
		return spring(me, px, py, pz, "you are with him")
	elseif age > s.secs + 20 then
		log("they did not get to you: he buys")
		s.free, s.bad = true, false
		for _, m in s.men do
			if not dead(m.h) then
				pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", m.h, 10.0, 10)
			end
		end
		return
	end
	if d > 18 then
		for _, m in s.men do
			if dist(m.h, px, py) < 14 and open_to(m.h, px, py, pz) then
				return spring(me, px, py, pz, "you walk off")
			end
		end
		if d > 30 then                 -- (they never got near you: that was it)
			log("you left before they were there")
			s.free, s.bad = true, false
		end
	end
end

-- ---- the guns are out -----------------------------------------------------------------------
local function phase(name)
	g.phase, g.at = name, tick
	g.said = nil
end
local function alive()
	local t = {}
	for _, m in g.men do
		if not dead(m.h) then
			table.insert(t, m)
		end
	end
	return t
end
local function speak(m, me, kind, wait)
	return m ~= nil and V ~= nil and V.say(m.h, me, kind, m.voice, { own = m.own, wait = wait })
end
-- No fear: what the game's own missions set on people who are to fight to the end, and take back when they may run.
local function brave(h, on)
	for a, v in { [7] = on, [8] = not on, [43] = on, [75] = on } do      -- always fight; flee; stand their ground; the same four as there
		pcall(N, "PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", h, a, v)
	end
	pcall(N, "PED::SET_PED_CONFIG_FLAG", "h,i32,b->", h, 375, not on)
end
-- He goes for you with his fists: what the helper plugin tells its own men before a fist fight (fight, never flee, also
-- unarmed, chase, no gun first).
local function swing(h, me)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
	pcall(N, "TASK::CLEAR_PED_TASKS", "h->", h)
	if shooter(gun_out(h)) then
		bare(h)
	end
	brave(h, true)
	for a, on in { [17] = true, [23] = true, [85] = true } do      -- (85: fists first)
		pcall(N, "PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", h, a, on)
	end
	pcall(N, "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", h, me, 0, 16, 0, 0)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
local function kill(m, me)      -- a gang man's own fighting, from the game: one order, and then he is left to it
	runs[m.h], m.flee, m.halt, m.stood, m.draw, m.aim = nil, nil, nil, nil, nil, nil
	m.sent_k = tick
	if m.hands then
		if not (m.swing and fighting(m.h)) then      -- (he is at it already: not to be disturbed)
			m.swing = tick
			swing(m.h, me)
		end
		return
	end
	brave(m.h, true)
	pcall(N, "PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", m.h, 17, true)
	pcall(N, "TASK::CLEAR_PED_TASKS", "h->", m.h)
	pcall(N, "WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", m.h, m.gun or C.gun, false, 0, false, false, 4)
	pcall(N, "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", m.h, me, 0, 16, 0, 0)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", m.h, true)
end
local function fight(me, why)
	log("they fight: " .. why)
	phase("fight")
	if V then
		for _, m in g.men do
			V.hush(m.h)
		end
	end
	local t = alive()
	for _, m in t do
		kill(m, me)
	end
	speak(t[math.random(math.max(1, #t))], me, "fight", 0.1)
	g.next = tick + math.random(5, 8) * E.tps
end
-- From the guns coming out until it is over: you hit one of them, shoot, or have a gun in your hand, and all of them try
-- to kill you, before the robbery and after it. 
local function provoked(me, px, py)
	local why = nil
	for _, m in g.men do
		local hp = valid(m.h) and tonumber(q("ENTITY::GET_ENTITY_HEALTH", "h->i32", m.h)) or 0
		if m.hp0 and hp < m.hp0 and (dist(m.h, px, py) < 4 or yes(q("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", m.h, me, true, true))) then
			why = "you hurt one of them"
		end
		m.hp0 = hp
	end
	if why == nil and yes(q("PED::IS_PED_SHOOTING", "h->b", me)) then
		why = "you shoot"
	elseif why == nil and tick - g.sprung > 1.5 * E.tps then
		local w = shooter(gun_out(me))
		why = w and string.format("you have a gun in your hand (%08x)", w) or nil
	end
	return why
end
local function ham(me, why)
	g.ham = tick
	if g.phase ~= "gone" then
		return fight(me, why .. ", all of them want you dead")
	end
	log("after the robbery " .. why .. ": " .. #alive() .. " of them want you dead")
	for _, m in alive() do
		if not out(m.h) then
			kill(m, me)
		end
	end
	if g.lead then
		g.lead.scrap = tick
	end
	local t = alive()
	speak(t[math.random(math.max(1, #t))], me, "fight", 0)
end
-- Somebody who has lost heart or his task all the same is sent again; the others are left alone.
local function steady(me)
	for _, m in alive() do
		if tick - (m.sent_k or 0) > 3 * E.tps and not out(m.h) then
			local afraid = yes(q("PED::IS_PED_FLEEING", "h->b", m.h)) or yes(q("PED::_IS_PED_COWERING", "h->b", m.h))
			if afraid or not m.hands and q("PED::IS_PED_IN_COMBAT", "h,h->b", m.h, me) == false then
				m.again_k = (m.again_k or 0) + 1
				if m.again_k <= 3 then
					log((afraid and "one of them is afraid" or "one of them is not fighting") .. ": sent again, " .. m.again_k)
				end
				m.swing = nil
				kill(m, me)
			end
		end
	end
end
-- Away from you, and at a run. (TASK_FLEE_PED alone left them strolling off: 8 m in 5 s in the self-tests.)
-- Three ways of asking; whoever is still slow a second later gets the next one.
local function away(h, me, way)
	local x, y, z = at(h)
	local px, py = at(me)
	if x == nil or px == nil then
		return
	end
	-- What made him go for you (swing: always fight, never flee, hear every punch) has to go first: with it he stood in
	-- front of you, neither running nor fighting, for a minute (self-test of 2027-01-01 18:49).
	brave(h, false)
	for _, a in { 17, 23, 85 } do
		pcall(N, "PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", h, a, false)
	end
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	pcall(N, "TASK::CLEAR_PED_TASKS", "h->", h)
	if way == 1 then
		local a, best, far = math.atan2(x - px, y - py), nil, 0
		for _, o in { 0, 0.5, -0.5, 1.0, -1.0 } do      -- the first way out that is open for a bit
			local dx, dy = math.sin(a + o), math.cos(a + o)
			if probe(x, y, z, x + dx * 12, y + dy * 12, z) then
				best, far = a + o, 45
				break
			end
		end
		best = best or a
		far = far > 0 and far or 30
		pcall(N, "TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x + math.sin(best) * far, y + math.cos(best) * far, z, 3.0, string.rep("\0", 16), false, 0, 0.0)
	elseif way == 2 then
		pcall(N, "TASK::TASK_FLEE_PED", "h,h,i32,i32->", h, me, 4, 0)
	else
		pcall(N, "TASK::TASK_FLEE_PED", "h,h,i32,u64->", h, me, 0, "0x0000000000000000")
	end
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
local function flee(h, me)
	away(h, me, 1)
	runs[h] = { t = tick, t0 = tick, way = 1 }
end
local function run_step(me)
	for h, r in runs do
		local d = valid(h) and not dead(h) and dist(h, E.where()) or 999
		if d > 120 or tick - r.t0 > 45 * E.tps then
			runs[h] = nil
		elseif tick - r.t >= 1.2 * E.tps and not out(h) then
			local v = tonumber(q("ENTITY::GET_ENTITY_SPEED", "h->f32", h)) or 0
			if not r.told then
				r.told = r.way >= 3 or v >= 2.8
				log(string.format("running off, way %d: %.1f m a second, %.0f m from you", r.way, v, d))
			end
			if v < 2.8 then
				r.way = r.way % 3 + 1
				away(h, me, r.way)
				r.t = tick
			elseif r.way == 1 and tick - r.t > 6 * E.tps then      -- there, or nearly
				away(h, me, 1)
				r.t = tick
			end
		end
	end
end
local function run_off(me, why)
	log("they run: " .. why)
	phase("run")
	if V then
		for _, m in g.men do
			V.hush(m.h)
		end
	end
	local t = alive()
	speak(t[1], me, "back", 0)
	for _, m in t do
		flee(m.h, me)
	end
end
local function give_back(t)
	for name, n in t.drugs do
		E.emit("drug_give", name .. "=" .. n)
	end
	if t.cash > 0 then
		E.emit("drug_aside", tostring(t.cash))
	end
end
local function finish(why)
	log("over: " .. why)
	keep_log()
	pcall(E.save, "")
	if g.took and (why == "they got away with it" or why == "too late to take it back" or why == "he is gone with it") then
		E.say("They got away with your stuff.")
	end
	for _, m in g.men do
		unmark(m)
		if g.phase == "run" or g.phase == "gone" then
			table.insert(old, { h = m.h, t = tick })
		else
			let_go(m.h)
		end
	end
	g = nil
end
local function rob(me, lead)
	local t = alive()
	local took, text, parts = { drugs = {}, cash = 0 }, {}, {}
	E.emit("drug_snatched", "")          -- drug_dealer.luau: the backpack is gone at once, you don't take it off for him
	for name, n in string.gmatch(tostring(E.stash() or ""), "([%a][%w ]*)=(%d+)") do
		n = tonumber(n) or 0
		if n > 0 then
			took.drugs[name] = n
			E.emit("drug_give", name .. "=-" .. n)
			table.insert(text, n .. " " .. name)
			table.insert(parts, name .. "=" .. n)
		end
	end
	local cash = E.cash(me) or 0
	local take = math.min(C.max_cash, math.floor(cash * C.cash / 100))
	if take > 0 then
		E.emit("drug_cash_hold", "")
		vise.log(E.ask .. string.format("INV P 7c407083 %d %s 0 %d", take, E.hex(me), cash))
		took.cash = take
		table.insert(text, "$" .. take)
	end
	log("they took " .. (#text > 0 and table.concat(text, ", ") or "nothing"))
	if #text > 0 then
		pcall(E.save, table.concat(parts, ",") .. "|" .. take)
		g.took, g.lead = took, lead
		E.say("They snatched " .. (#parts > 0 and "your drugs" or "") .. (#parts > 0 and take > 0 and " and " or "") .. (take > 0 and "$" .. take or "") .. ". Stop the one with the red mark!")
	end
	for _, m in g.men do
		if m ~= g.lead then
			unmark(m)
		end
	end
	local said = speak(lead, me, #text > 0 and "took" or "empty", 0)
	if not said and #text == 0 then
		E.say("They found nothing on you.")
	end
	phase("gone")
	if g.ham then                          -- you fought back: nobody leaves, he neither
		lead.scrap = tick
		return
	end
	for i, m in t do
		-- He grabs it and is off; those with guns stay on you, so that you let him go.
		local armed = m ~= lead and not m.hands
		m.flee = tick + math.floor((m == lead and 0.5 or armed and C.keep + i * 0.6 or 1.5) * E.tps)
		if armed then
			m.halt, m.stood = nil, nil
			pcall(N, "TASK::CLEAR_PED_TASKS", "h->", m.h)
			pcall(N, "TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY", "h,h,h,f32,f32,i32,i32,u32->", m.h, me, me, 1.0, 6.0, 0, 0, 0)
		end
	end
end

function spring(me, px, py, pz, why)
	local job, him = s.job, s.him
	s.sprung = true
	g = { men = {}, phase = "pull", at = tick, sprung = tick, px = px, py = py, x = s.x, y = s.y, z = s.z, job = job }
	local taken = { s.voice }
	for _, m in s.men do
		if not dead(m.h) and seen(m.h) then
			m.voice = V and V.cast(m.woman, s.group, taken) or nil
			table.insert(taken, m.voice)
			m.d = dist(m.h, px, py)
			table.insert(g.men, m)
		elseif valid(m.h) then
			let_go(m.h)
		end
	end
	table.sort(g.men, function(a, b) return a.d < b.d end)
	if #g.men == 0 then
		g = nil
		s.free, s.bad = true, false
		return
	end
	side(g.men)
	for _, m in g.men do
		brave(m.h, true)
	end
	log(string.format("%d guns on you (%s), the nearest %.1f m off", #g.men, why, g.men[1].d))
	if him and not dead(him) then
		bait = { h = him, voice = s.voice, price = job.price or 0, runs = s.runs or math.random(100) <= C.runs, who = job.who, t0 = tick }
	end
	s.men = {}
	s = nil
	E.emit("drug_setup_sprung", job.who)
	E.done("dropped")                     -- (the plugin lets the customer walk; ours runs a moment later)
	local wait = 0
	if bait and bait.h == him and V then
		V.hush(him)
		if math.random(2) == 1 then
			V.say(him, me, "call", bait.voice)
			wait = 0.9
		else
			V.say(him, me, "sorry", bait.voice, { wait = 2.6 })
		end
	end
	local first = g.men[1]
	for _, m in g.men do
		if open_to(m.h, px, py, pz) then      -- the one you can see does the talking
			first = m
			break
		end
	end
	local said = speak(first, me, why == "you walk off" and "far" or "gun", wait)
	if not said then
		E.say("Set-up! Rival dealers have guns on you: stand still to lose what you carry, or fight.")
	elseif #g.men > 1 then
		speak(first == g.men[1] and g.men[2] or g.men[1], me, math.random(2) == 1 and "box" or "block", wait + 2.4)
	end
	for i, m in g.men do
		m.draw = tick + math.floor((i - 1) * 0.45 * E.tps)
		q("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", m.h)
	end
	q("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", me)
	if R then
		R.start(g.x, g.y, g.z, me, g.men)
	end
end

local function bait_step(me, px, py, foot)
	local b = bait
	if b.done or dead(b.h) then
		table.insert(old, { h = b.h, t = tick })
		bait = nil
		return
	end
	local t = (tick - b.t0) / E.tps
	if not b.gone then
		if t > 1.3 then
			b.gone = true
			if b.runs then
				keep(b.h)
				flee(b.h, me)
				if V and math.random(2) == 1 then
					V.say(b.h, me, "chase", b.voice, { wait = 2.5 })
				end
			else
				b.done = true
			end
		end
		return
	end
	local d = dist(b.h, px, py)
	if b.caught then
		if tick >= b.caught + math.floor(4.5 * E.tps) then
			b.done = true
			flee(b.h, me)
		end
		return
	end
	b.far = b.far or d > 6
	if g ~= nil and (g.phase == "pull" or (g.phase == "gone" and tick - g.at < C.settle * E.tps)) then
		return
	end
	if d > 120 or t > 120 then
		b.done = true
		log(b.who .. " got away")
	elseif (foot and b.far and d <= C.catch) or (d < 15 and yes(q("PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY", "i32,h->b", 0, b.h))) then
		b.caught = tick
		runs[b.h] = nil
		local n = math.max(20, math.floor(b.price * rnd(C.pays) / 100))
		pcall(N, "TASK::CLEAR_PED_TASKS", "h->", b.h)
		pcall(N, "TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", b.h, 4500, me, -1, 0)
		if V then
			V.hush(b.h)
			V.say(b.h, me, "give", b.voice, { wait = 0.1 })
			V.say(b.h, me, "made", b.voice, { wait = 3.0 })
		end
		E.emit("drug_aside", tostring(n))
		E.say("You caught " .. b.who .. ", who set you up: $" .. n .. " to leave them alone.")
		log("you caught " .. b.who .. ": $" .. n)
	end
end

-- The one with bare hands is at it until he lands one.
local function fists(t, me, close, secs)
	for _, m in t do
		if m.hands and not m.swing then
			m.swing = tick
			log(string.format("one of them goes for you, %.1f m off, %.1f s after the guns", close, secs))
			swing(m.h, me)
		elseif m.hands and fighting(m.h) and tick - m.swing < 9 * E.tps then
			-- the game has him fighting: every order of ours would stop the punch he is throwing
		elseif m.hands and tick - m.swing > 2 * E.tps and close < 2.3 then      -- he only stands there: straight into a punch
			m.swing = tick
			local b = buffer.create(72)
			buffer.writestring(b, 0x00, m.h)
			buffer.writestring(b, 0x10, me)
			buffer.writef32(b, 0x34, 1.0)
			m.hits = (m.hits or 0) + 1
			local ok, v = pcall(N, "TASK::TASK_MELEE", "buf->i32", b)
			if m.hits <= 8 then
				log(string.format("no blow yet, %.1f m off, in melee %s: the game's melee task %d: %s", close, tostring(q("PED::IS_PED_IN_MELEE_COMBAT", "h->b", m.h)), m.hits, tostring(v)))
			end
		elseif m.hands and tick - m.swing > 6 * E.tps then      -- you moved off: after you again
			m.swing = tick
			swing(m.h, me)
		end
	end
end
local function halt(m, me, px, py)
	-- The game does not keep to the distance it is given (self-test of 2027-01-01 18:34: one came up to 0.9 m).
	-- Near enough: the place he is to go to is his own, the one he aims at is you. If he still comes, he just stands.
	local md = dist(m.h, px, py)
	if m.halt == nil and md < C.hold[1] + 0.8 then
		m.halt = tick
		pcall(N, "TASK::CLEAR_PED_TASKS", "h->", m.h)
		pcall(N, "TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY", "h,h,h,f32,f32,i32,i32,u32->", m.h, m.h, me, 1.0, 2.0, 0, 0, 0)
		m.halt_d = md
		log(string.format("one with a gun stops, %.1f m off", md))
	elseif m.halt and not m.stood and tick - m.halt > 0.7 * E.tps and md < m.halt_d - 1.2 then
		m.stood = true
		pcall(N, "TASK::CLEAR_PED_TASKS", "h->", m.h)
		pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", m.h, -1)
		log(string.format("he came on (%.1f m off): told to stand still", md))
	end
end
-- After the robbery. The one with your things runs, and fights back where he can't get away; his friends with guns cover
-- him. Hit one of them, shoot or draw a gun and nobody runs any more (ham). He never hands anything over by himself: put him down and loot him.
local function friends(px, py)
	local list = {}
	for _, m in g.men do
		if m ~= g.lead and not m.hands and not dead(m.h) and dist(m.h, px, py) < 90 then
			table.insert(list, m)
		end
	end
	return list
end
local function thief_step(me, px, py)
	local L = g.lead
	local n = 0
	if L and not dead(L.h) then
		local hp, d = tonumber(q("ENTITY::GET_ENTITY_HEALTH", "h->i32", L.h)) or 0, dist(L.h, px, py)
		if L.hp and hp < L.hp and d < 4 and shooter(gun_out(me)) == nil then
			g.beat = (g.beat or 0) + 1
			if g.beat <= 12 then
				log(string.format("blow %d on him: %d health, he has %d%s", g.beat, L.hp - hp, hp, out(L.h) and ", he is down" or ""))
			end
		end
		L.hp = hp
		if L.scrap then                    -- he fights back: nothing disturbs him, until he can get away
			local secs = (tick - L.scrap) / E.tps
			if not g.ham and (not out(L.h) and not out(me) and (d > 4.5 or secs > 10) or out(me) and not out(L.h)) then
				L.scrap = nil
				flee(L.h, me)
			elseif secs > 4 and not fighting(L.h) and not out(L.h) and tick - (L.again or 0) > 4 * E.tps then
				L.again = tick
				swing(L.h, me)
			end
		elseif runs[L.h] and d < 2.6 and tick - runs[L.h].t0 > 1.6 * E.tps and not out(L.h) then
			if (tonumber(q("ENTITY::GET_ENTITY_SPEED", "h->f32", L.h)) or 0) < 2.0 then
				runs[L.h] = nil
				L.scrap = tick
				if not g.told_scrap then
					g.told_scrap = true
					log(string.format("he can't get away from you (%.1f m): he fights back", d))
				end
				swing(L.h, me)
			end
		end
	end
	if g.ham then
		return
	end
	for _, m in friends(px, py) do         -- the first seconds: they stand there and aim
		if m.flee then
			halt(m, me, px, py)
		end
	end
end
local function crew_step(me, px, py, pz, foot)
	local t, secs = alive(), (tick - g.at) / E.tps
	local why = provoked(me, px, py)
	if why and not g.ham and #t > 0 then
		return ham(me, why)
	elseif g.ham and tick % 40 == 0 then
		steady(me)
	end
	if tick % 10 == 0 then
		for _, m in g.men do
			if g.phase == "gone" and m ~= g.lead or g.phase ~= "gone" and dead(m.h) or g.phase == "run" then
				unmark(m)
			else
				mark(m)
			end
		end
	end
	if g.phase == "gone" then
		thief_step(me, px, py)
		if g == nil then
			return
		end
		for _, m in t do
			if m.flee and tick >= m.flee then
				m.flee = nil
				flee(m.h, me)
			end
		end
		local L = g.lead
		if L == nil then
			return secs > 10 and finish("they left with nothing")
		end
		if not valid(L.h) then
			return finish("he is gone with it")
		end
		local d = dist(L.h, px, py)
		local mark = nil
		local ok, v = pcall(N, "ENTITY::_IS_ENTITY_FULLY_LOOTED", "h,b->b", L.h, false)
		if ok and (v == true or v == false) then
			mark = v
		end
		if L.mark == nil then
			L.mark = mark == false
		end
		L.down = out(L.h) and (L.down or tick) or nil
		local cold = L.down ~= nil and not dead(L.h) and tick - L.down > C.knocked * E.tps      -- knocked out, not only off his feet
		if (dead(L.h) or cold) and not L.told then
			L.told = true
			E.say(cold and "Out cold. Loot them, or stand over them, to take your drugs back." or "Down. Loot the body to take your drugs back.")
		end
		if (L.mark and mark and d < 15) or (not L.mark and dead(L.h) and foot and d < 2) or (cold and foot and d < 1.8) then
			give_back(g.took)
			local list, more = {}, 0
			for name, n in g.took.drugs do
				if #list < 3 then
					table.insert(list, n .. (name == "Purple Drank" and (n == 1 and " deuce of " or " deuces of ") or " g of ") .. name)
				else
					more += 1
				end
			end
			if more > 0 then
				table.insert(list, more .. " more")
			end
			if g.took.cash > 0 then
				table.insert(list, "$" .. g.took.cash)
			end
			local last = table.remove(list)
			E.say("You took back what they took: " .. (#list > 0 and table.concat(list, ", ") .. " and " or "") .. tostring(last) .. ".")
			return finish("you took it back")
		elseif not L.mark and mark == false then
			L.mark = true
		end
		if not dead(L.h) and d > C.lost then
			return finish("they got away with it")
		elseif secs > C.back then
			return finish("too late to take it back")
		end
		return
	end
	if #t == 0 then
		return finish("all of them are down")
	end
	local close = 99
	for _, m in t do
		if m.hands then
			close = dist(m.h, px, py)
		end
	end
	local near = math.huge
	for _, m in t do
		if not m.hands or #t == 1 then
			near = math.min(near, (dist(m.h, px, py)))
		end
	end
	-- Whom the game names as the one who hurt you is not to be relied on: in the self-test of 2027-01-01 18:27 his first
	-- hit took 20 health and was named nobody's; only the fourth counted. So your health is watched as well.
	local hp = tonumber(q("ENTITY::GET_ENTITY_HEALTH", "h->i32", me)) or 0
	local fell = g.hp ~= nil and g.hp - hp or 0
	g.hp = hp
	for _, m in t do                   -- (a shot of theirs is no blow; looked for every tick in S.step too)
		if not m.hands and fell > 0 and yes(q("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", me, m.h, true, true)) then
			g.shot = tick
		end
	end
	local punched = fell >= 2 and tick - (g.shot or -100000) > 1.5 * E.tps and foot
	if g.phase ~= "run" then           -- he landed one: now they have your things
		for _, m in t do
			local hurt = yes(q("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", me, m.h, true, true))
			local w = m.hands and shooter(gun_out(m.h))
			if w then                  -- a gun after all: away with it, and a shot is no blow
				m.armed = tick
				if tick - (m.away or -100000) > 1.5 * E.tps then
					m.pulls = (m.pulls or 0) + 1
				end
				if m.pulls <= 4 and m.told_pull ~= m.pulls then
					m.told_pull = m.pulls
					log(string.format("the one with bare hands has %08x in his hand: put away%s", w, hurt and "; you were shot, that is no blow" or ""))
				end
				if tick - (m.away or -100000) > 1.5 * E.tps then      -- (not in the middle of the move: his hand would hang)
					m.away = tick
					if m.pulls > 2 then
						pcall(N, "WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", m.h, false, 0, false, false)
					else
						bare(m.h)
					end
				end
			end
			local his = hurt and tick - (m.armed or -100000) > E.tps or punched and m.swing ~= nil and fighting(m.h)
			if his and m.hands and not w and dist(m.h, px, py) <= C.touch then
				log(string.format("he hit you, %.1f m off, %d health, %.1f s after the guns, %s", (dist(m.h, px, py)), fell, (tick - g.sprung) / E.tps,
					gun_out(m.h) and "a blade in his hand" or "nothing in his hand"))
				return rob(me, m)
			elseif hurt then           -- a shot, or from too far off: nothing is taken, they go on
				q("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", me)
				if g.phase == "pull" then
					return fight(me, "you were shot, nothing taken")
				end
			end
		end
	end
	if g.phase == "run" then
		if secs > 20 or near > 70 then
			finish("they ran")
		end
		return
	elseif g.phase == "fight" then
		if secs > C.fight or near > 110 then
			return run_off(me, "enough of it")
		end
		if tick >= g.next then
			g.next = tick + math.random(6, 11) * E.tps
			speak(t[math.random(#t)], me, "fight", 0)
		end
		fists(t, me, close, secs)
		return
	end
	-- "pull"
	for _, m in t do
		if m.draw and tick >= m.draw then
			m.draw, m.aim = nil, not m.hands and tick + math.floor(0.6 * E.tps)
			pcall(N, "TASK::CLEAR_PED_TASKS", "h->", m.h)
			pcall(N, "WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", m.h, m.hands and BARE or m.gun or C.gun, false, 0, false, false, 4)
			if m.hands then                -- bare hands: he comes right up to you
				pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", m.h, me, -1, 1.4, 1.0)
			end
		elseif m.aim and tick >= m.aim then
			m.aim = nil
			pcall(N, "TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY", "h,h,h,f32,f32,i32,i32,u32->", m.h, me, me, dist(m.h, px, py) > 9 and 2.0 or 1.0, rnd(C.hold), 0, 0, 0)
		elseif not m.hands and not m.draw and not m.aim then
			halt(m, me, px, py)
		end
		if yes(q("PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY", "i32,h->b", 0, m.h)) then
			return ham(me, "you aim at one of them")
		end
	end
	if (px - g.px) ^ 2 + (py - g.py) ^ 2 > C.leave ^ 2 and near > C.leave + (g.men[1].d > 8 and secs < 3 and 8 or 0) then
		if math.random(100) <= C.shoots then
			return fight(me, "you walked off")
		end
		return run_off(me, "you walked off")
	end
	if not g.said and secs > 3.6 then
		g.said = true
		speak(t[math.random(#t)], me, "hurry", 0)
	end
	if secs >= C.wait or secs >= 1.5 and close < 2.2 then
		fists(t, me, close, secs)
		if secs >= C.wait + C.late then
			fight(me, "he could not land one")
		end
	end
end

local me, foot = nil, true
-- The helper plugin's own robber (a customer on his own who pulls a gun) is silent: he speaks here. Its key codes:
-- 0x92 he has a gun on you, 0x93 he shoots, 0x94 he robbed you.
local rb = { now = 0 }
function S.plugin()
	if V == nil then
		return
	end
	if V.silent ~= rb.told then
		rb.told = V.silent
		E.emit("drug_voiced", V.silent and "0" or "1")
	end
	local now = E.key(0x94) and 0x94 or E.key(0x93) and 0x93 or E.key(0x92) and 0x92 or 0
	if now == 0x92 and rb.h and rb.at and tick - rb.at > 2.8 * E.tps then
		rb.at = nil
		V.say(rb.h, me, "hurry", rb.voice)
	end
	if now == rb.now then
		return
	end
	rb.now = now
	if now == 0x92 and s ~= nil then
		rb.h = s.him or E.find(me, s.x, s.y, s.z + 1.0, 4.0)
		rb.voice = s.voice or rb.h and V.cast(woman(rb.h), s.group)
		rb.at = tick
	end
	if now ~= 0 and rb.h and valid(rb.h) then
		V.hush(rb.h)
		V.say(rb.h, me, now == 0x92 and "gun" or now == 0x94 and "took" or "fight", rb.voice, { wait = 0.1 })
	end
end

-- Every tick of the script.
function S.step()
	tick += 1
	if tick % 5 == 0 or me == nil then
		me = E.me()
		foot = me ~= nil and E.street.on_foot(me)
	end
	if V then
		V.step()
	end
	if S.owed ~= nil and tick > 8 * E.tps then
		local drugs, cash = string.match(S.owed, "^(.*)|(%d+)$")
		S.owed = nil
		pcall(E.save, "")
		if drugs then
			local t = { drugs = {}, cash = tonumber(cash) or 0 }
			for name, n in string.gmatch(drugs, "([%a][%w ]*)=(%d+)") do
				t.drugs[name] = tonumber(n)
			end
			log("what was taken before the script stopped comes back")
			give_back(t)
		end
	end
	if R then
		R.step(me)
	end
	if tick % 5 == 0 and me ~= nil then
		S.plugin()
	end
	if tick % 10 == 3 and next(runs) ~= nil and me ~= nil then
		run_step(me)
	end
	if tick % 43 == 21 and #old > 0 then
		free_old(false)
	end
	if S.tags then
		S.tags()
	end
	if g ~= nil and (g.phase == "pull" or g.phase == "fight") then
		for _, m in g.men do
			if valid(m.h) and yes(q("PED::IS_PED_SHOOTING", "h->b", m.h)) then
				g.shot = tick
			end
		end
	end
	if tick % 5 ~= 0 or (s == nil and g == nil and bait == nil) or not valid(me) then
		return
	end
	local px, py, pz = at(me)
	if px == nil then
		return
	end
	if bait ~= nil then
		bait_step(me, px, py, foot)
	end
	if g ~= nil then
		if dead(me) then
			if V then
				V.hush(nil)
			end
			return finish("you are dead")
		end
		crew_step(me, px, py, pz, foot)
	elseif s ~= nil then
		-- a shot, or your gun on one of them, before they were ready
		if s.bad and s.made and s.him then
			for _, m in s.men do
				if m.h and (yes(q("PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY", "i32,h->b", 0, m.h))
					or yes(q("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", m.h, me, true, true))) then
					return spring(me, px, py, pz, "you saw them")
				end
			end
		end
		move_step(px, py)
		make_step(px, py)
		for _, m in s.men do
			if m.h and m.strip and not dead(m.h) then
				bare_step(m)
			end
			if m.h and s.bad then
				arm(m)
			end
		end
		meet_step(me, px, py, pz, foot)
	end
end
-- The marks over their heads: where the game's own projection puts them each tick, drawn on its HUD.
do
	local shown, bx, by = {}, buffer.create(8), buffer.create(8)
	local w, h, said = 1920, 1080, false
	function S.tags()
		if #shown > 0 then
			table.clear(shown)
		end
		if g == nil or g.phase == "run" or not C.tags or me == nil then
			return
		end
		local px, py = at(me)
		for _, m in g.men do
			local lead = g.phase == "gone" and m == g.lead
			if px and (lead or g.phase ~= "gone" and not dead(m.h)) then
				local x, y, z = at(m.h)
				if x and (x - px) ^ 2 + (y - py) ^ 2 < 120 ^ 2 then
					local ok, on = pcall(N, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z + (dead(m.h) and 0.5 or 1.15), bx, by)
					local sx, sy = buffer.readf32(bx, 0), buffer.readf32(by, 0)
					if ok and yes(on) and sx > 0 and sx < 1 and sy > 0 and sy < 1 then
						table.insert(shown, { x = sx, y = sy, lead = lead and (dead(m.h) and "LOOT: YOUR STUFF" or "HAS YOUR STUFF") })
					end
				end
			end
		end
	end
	pcall(vise.ui.on_hud, function()
		if #shown == 0 then
			return
		end
		-- The overlay's own size, not the game's: on one PC the game said 3840 x 2160 and the overlay is 2560 x 1440,
		-- so the marks stood half as far again to the right and down, over nobody.
		local ok, a, b = pcall(vise.ui.viewport_size)
		if ok and type(a) == "table" then
			a, b = a.w or a.width or a.x or a[1], a.h or a.height or a.y or a[2]
		end
		if ok and type(a) == "number" and type(b) == "number" and a > 300 then
			w, h = a, b
		end
		if not said then
			said = true
			log(string.format("marks are drawn on %.0f x %.0f", w, h))
		end
		local rect, u = vise.ui.draw_rect, math.max(1, h / 1080)
		for _, e in shown do
			local p = { x = e.x * w, y = e.y * h, lead = e.lead }
			local seen_at = S.drawn
			seen_at.n, seen_at.x, seen_at.y, seen_at.w, seen_at.h, seen_at.fx, seen_at.fy, seen_at.lead = seen_at.n + 1, p.x, p.y, w, h, e.x, e.y, e.lead or nil
			local k = p.lead and 1.7 or 1
			for i = 0, 5 do                    -- a small triangle, pointing down at him
				rect(p.x - (6 - i) * k * u, p.y - (12 - i * 2) * k * u, (12 - i * 2) * k * u, 2.4 * k * u, 0.92, 0.16, 0.16, 0.95, 0)
			end
			if p.lead then
				local ok, tw, th = pcall(vise.ui.measure_text, p.lead)
				if not ok or type(tw) ~= "number" or tw <= 0 then
					tw, th = #p.lead * 8, 14
				end
				local y = p.y - 24 * u - th
				rect(p.x - tw / 2 - 6 * u, y - 3 * u, tw + 12 * u, th + 6 * u, 0.55, 0.05, 0.05, 0.8, 4 * u)
				vise.ui.draw_text(p.x - tw / 2, y, p.lead, 1, 1, 1, 1)
			end
		end
	end)
end
-- For scripts\drug_selftest.luau: what is going on, and where the marks were last drawn.
S.drawn = { n = 0 }
function S.peek()
	return s, g, bait, old
end
function S.busy()
	return g ~= nil and (g.phase == "pull" or g.phase == "fight")
end
function S.stop()              -- the script unloads
	drop(nil)
	table.clear(runs)
	if bait then
		table.insert(old, { h = bait.h, t = tick })
		bait = nil
	end
	if g then
		for _, m in g.men do
			unmark(m)
			let_go(m.h)
		end
		g = nil                    -- (what they took stays noted, and comes back on the next load)
	end
	free_old(true)
	if V then
		V.stop()
	end
end

return S
