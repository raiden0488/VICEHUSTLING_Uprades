-- FORK ADDITION (not in sylvester's VICEHUSTLING): customers in cars. Posted up beside a road, a driver
-- who is passing by pulls over next to you, the windows go down and you sell through the window.
-- Car and driver are made by the mod out of your sight where that can be done, else taken from the game's own
-- traffic. Both drive on afterwards.
-- Used by drug_orders.luau (D.pick: which car) and drug_dropoff.luau (the rest).
-- D.CONFIG.on = false: customers only come on foot.
local N = vise.native.call
local TPS = 43
local TAG = "drug_driveup: "
local D = {}
D.CONFIG = {
	on = true,
	share = 35,            -- of 100 customers, how many are to come by car (when one passes)
	look = 15,             -- seconds a passing car is waited for, then somebody on foot comes
	-- A car is to drive up to you from out of sight, as naturally as it can be made, and to where you are when you are
	-- not at a road (in an alley, say). So first a car of the area's own
	-- traffic that is well away from you (out of view where there is one) is fetched: it is kept by the mod for the drive (no
	-- getting out, windows down on the way), comes to the curb by you or, with no curb, to a few metres from you, and is
	-- given back to the traffic afterwards. Only with no such car around: one that is just passing by, as before.
	-- Before that, the mod's own car: a car and a driver as the traffic here has them are made at the side of a road 70 to 145 m
	-- from you, where the camera does not look or behind a wall, he is put at the wheel and drives to you. Afterwards he
	-- drives off and the game takes both away as it does with its own traffic. Not possible (no road, no place out of
	-- view, the game refuses): the fetched car below.
	own = true,
	own_near = 70,
	own_far = 145,
	own_wait = 14,         -- seconds at most for making one
	own_names = { "caracara4x4" },      -- (VISE's own example car) when no traffic has been seen to copy
	fetch = true,
	far = 150,             -- metres at most (drug_dropoff.luau drops a customer 160 m off) ...
	far_least = 60,        -- ... and at least
	stop = 5.0,            -- metres from you he stops where there is no curb
	slow = 4.0,            -- metres a second for his last 30 m
	reach = 60,            -- (was 45) metres: a car this close may be asked ...
	least = 14,            -- ... but not one that is nearly past already
	fast = 20,             -- metres a second: one faster than this drives on
	kerb = 20,             -- (was 14: at a wide corner no driver ever fitted) metres from you to the side of the road, at most
	pace = 9.0,            -- metres a second on the way to you
	arrive = 50,           -- seconds until he gives up getting to you
	stay = 60,             -- seconds he waits at the kerb
	door = 0.2, -- (was 0.45: "jason was like a bit too far from the car", 2027-01-02; the width counts the mirrors)           -- metres you stand from the side of the car
	near = 3.0,            -- metres from that place that count as "at the window" (you walk the rest yourself)
	clip = 7.0,            -- seconds at most for the clip
	flags = 0xC0036,       -- how he drives to you: as lib police_ems' ambulance, without its haste
	wander = 0x36,
	man = 0x095FB2C6,      -- scripted@non_interactive_events@vehicle@gang@lean_in_window@drug_deal@2_male
	woman = 0x881CD11F,    -- the same, @2_female
	-- action_ped_01, action_ped_00. Seen in a clip of 2027-01-01 22:25 UTC: action_ped_00 is the one who SITS (the player sat in
	-- the air beside a buggy for 7 s, and the hips did not drop, so it was not noticed). So the other one first.
	parts = { 0xE2C086F4, 0x615E042D },
}
local C = D.CONFIG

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
local function valid(h)
	return type(h) == "string" and #h == 16 and vise.native.handle_valid(h) == true
end
local function log(s)
	vise.log(TAG .. s)
end
local function at(h)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
		return x, y, z
	end
	return nil
end
local function fwd(h)
	local ok, x, y = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h)
	if ok and type(x) == "number" and type(y) == "number" then
		local d = math.sqrt(x * x + y * y)
		if d > 0.01 then
			return x / d, y / d
		end
	end
	return nil
end
local function speed(h)
	local v = q("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
	return type(v) == "number" and v or 99
end

-- The car he drives (nil: on foot, only a passenger, or no ordinary car).
function D.car(him)
	if not valid(him) or not yes(q("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", him, false)) then
		return nil
	end
	local veh = q("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", him, false)
	if not valid(veh) or q("VEHICLE::GET_DRIVER_OF_VEHICLE", "h->h", veh) ~= him then
		return nil
	end
	local doors = q("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", veh)
	if type(doors) ~= "number" or doors < 2 or doors > 7 then      -- (bikes and boats have none)
		return nil
	end
	return veh
end

-- The side of the road by you, for a car that comes with this heading: x, y, z or nil.
local function kerb(px, py, pz, fx, fy)
	local out, dir = buffer.create(16), buffer.create(4)
	local ok, v = pcall(N, "PATH::_GET_POSITION_BY_SIDE_OF_ROAD_USING_HEADING", "v3,f32,buf,buf->b", px, py, pz, math.atan2(-fx, fy), out, dir)
	if not ok or not yes(v) then
		return nil
	end
	local x, y, z = buffer.readf32(out, 0), buffer.readf32(out, 4), buffer.readf32(out, 8)
	if x ~= x or y ~= y or z ~= z or (x == 0 and y == 0) or (x - px) ^ 2 + (y - py) ^ 2 > C.kerb ^ 2 or math.abs(z - pz) > 3 then
		return nil
	end
	return x, y, z
end
local asked = {}
-- Where this driver can stop by you: x, y, z or nil, and why not (1 already past, 2 no room). First the side of the road
-- as he drives now, by you or a little before or after you. Else (he comes from a side street, turns at the corner or is
-- on the other side) the nearest side of any road by you, when it is well ahead of him.
local function place(veh, px, py, pz)
	local x, y = at(veh)
	local fx, fy = fwd(veh)
	if x == nil or fx == nil then
		return nil, 2
	end
	local why = 2
	for _, s in { 0, -9, 9 } do
		local kx, ky, kz = kerb(px + fx * s, py + fy * s, pz, fx, fy)
		if kx and (kx - px) ^ 2 + (ky - py) ^ 2 <= C.kerb ^ 2 then
			if (kx - x) * fx + (ky - y) * fy > 9 then
				return kx, ky, kz
			end
			why = 1
		end
	end
	local best, bx, by, bz = C.kerb ^ 2, nil, nil, nil
	for i = 0, 7 do
		local a = i * math.pi / 4
		local kx, ky, kz = kerb(px, py, pz, math.sin(a), math.cos(a))
		local d = kx and (kx - px) ^ 2 + (ky - py) ^ 2 or 1e9
		if d < best then
			best, bx, by, bz = d, kx, ky, kz
		end
	end
	if bx == nil then
		return nil, why
	end
	if (bx - x) ^ 2 + (by - y) ^ 2 > 18 ^ 2 and (bx - x) * fx + (by - y) * fy > 12 then
		return bx, by, bz
	end
	return nil, 1
end

-- While a driver is looked for: the road further out is searched too. drug_street.luau only looks 38 m round you, 2 places
-- at a time: a car is past before its turn comes ("hard to tell if i'm waiting for a random car or if its not working").
local OUT = {}
for k, r in { 22, 36, 50 } do
	for i = 1, ({ 10, 14, 18 })[k] do
		local a = (i + k * 0.5) / ({ 10, 14, 18 })[k] * 2 * math.pi
		table.insert(OUT, { math.sin(a) * r, math.cos(a) * r })
	end
end
local out_i = 0
-- Better where VISE has it (1.0.2.1 on): its list of every vehicle in the game, and who drives the ones near you. Twice a
-- second. (Looking for the drivers point by point found nobody in 50 s at a curb in Port Gellhorn, 2027-01-01.)
local pool = { ok = nil, t = -1000, cars = 0, near = 0, drivers = 0, at = {} }
-- What drives around here, to copy: the last 8 kinds of car and of driver (as the game names them).
local known = { cars = {}, men = {}, n = 0, bad = {}, made = {} }
function D.note(v, h)
	known.n += 1
	if known.n % 5 ~= 1 then      -- (every fifth one will do)
		return
	end
	if D.car(h) ~= v or yes(q("PED::_IS_PED_A_COP", "h->b", h)) or q("PED::IS_PED_HUMAN", "h->b", h) == false
		or yes(q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", v)) then
		return
	end
	local c, m = q("ENTITY::GET_ENTITY_MODEL", "h->u64", v), q("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	if c == nil or m == nil then
		return
	end
	-- Seen 2027-01-02 03:53 UTC: a copied car (model 0xB93E52D4DD9036FF) stood at 0.0 m/s for 50 s, twice. Only what is a
	-- car and is driving right now is copied, and never a model that would not drive for us before.
	if known.bad[tostring(c)] or known.bad[tostring(m)] or q("VEHICLE::IS_THIS_MODEL_A_CAR", "u64->b", c) == false or (speed(v) or 0) < 3 then
		return
	end
	for _, t in { { known.cars, c }, { known.men, m } } do
		local have = false
		for _, o in t[1] do
			have = have or tostring(o) == tostring(t[2])
		end
		if not have then
			table.insert(t[1], t[2])
			if #t[1] > 8 then
				table.remove(t[1], 1)
			end
		end
	end
end
local function look_all(people, me, px, py, now)
	if pool.ok == false or now - pool.t < 20 then
		return pool.ok == true
	end
	pool.t = now
	local ok, n = pcall(N, "VISE::_POOL_SNAPSHOT", "i32->i32", 1)
	if not ok or type(n) ~= "number" or n < 1 then
		pool.bad = (pool.bad or 0) + 1
		if pool.bad >= 3 and pool.ok == nil then
			pool.ok = false
			log("VISE's list of vehicles can't be had (" .. tostring(n) .. "): drivers are looked for point by point")
		end
		return false
	end
	if pool.ok == nil then
		log("drivers are found through VISE's list of vehicles (" .. n .. " right now)")
	end
	pool.ok, pool.bad, pool.cars, pool.near, pool.drivers, pool.at = true, 0, n, 0, 0, {}
	for i = 0, math.min(n, 400) - 1 do
		local okh, v = pcall(N, "VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 1, i)
		if okh and valid(v) then
			local x, y = at(v)
			if x and (x - px) ^ 2 + (y - py) ^ 2 <= math.max(C.reach + 10, C.fetch and C.far or 0) ^ 2 then
				pool.near += 1
				local h = q("VEHICLE::GET_DRIVER_OF_VEHICLE", "h->h", v)
				table.insert(pool.at, { x, y })
				if h ~= me and valid(h) then
					pool.drivers += 1
					D.note(v, h)
					people[h] = people[h] or { cop = yes(q("PED::_IS_PED_A_COP", "h->b", h)), human = q("PED::IS_PED_HUMAN", "h->b", h) ~= false }
					people[h].t = now
				end
			end
		end
	end
	return true
end
-- for the log of the test
function D.seen()
	return pool.ok and string.format("%d vehicles in the game, %d within %d m, %d with a driver", pool.cars, pool.near, math.max(C.reach + 10, C.fetch and C.far or 0), pool.drivers)
		or "no list of vehicles"
end
function D.look(st, me, px, py, pz, now, n)
	local people = st.people()
	if look_all(people, me, px, py, now) then
		return
	end
	for _ = 1, n do
		out_i = (out_i + 17) % #OUT
		local p = OUT[out_i + 1]
		local b = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", px + p[1], py + p[2], pz, 9.0, true, true, b, false, true, true, true)
		local h = buffer.tostring(b)
		if ok and yes(found) and h ~= me and valid(h) then
			people[h] = people[h] or { cop = yes(q("PED::_IS_PED_A_COP", "h->b", h)), human = q("PED::IS_PED_HUMAN", "h->b", h) ~= false }
			people[h].t = now
		end
	end
end
-- Is there a road side by you at all where somebody could stop?
-- (and for the log how far it is, asked all the way round)
function D.side(px, py, pz)
	local any, t, far = false, {}, C.kerb
	C.kerb = 60
	for i = 0, 7 do
		local a = i * math.pi / 4
		local x, y = kerb(px, py, pz, math.sin(a), math.cos(a))
		local d = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
		any = any or (d ~= nil and d <= far)
		table.insert(t, d and string.format("%.0f", d) or "-")
	end
	C.kerb = far
	log(string.format("curbs round you at %.1f %.1f %.1f: %s m", px, py, pz, table.concat(t, " ")))
	return any or C.fetch == true      -- (with no curb he comes to where you stand)
end
-- What became of the drivers seen since D.tally(true), for the test: how many, and the words.
local tally = {}
local WHY = { "driving away from you or already past", "no room to stop beside you", "too fast", "not an ordinary car", "busy, or on your side" }
function D.tally(clear)
	if clear then
		tally = {}
	end
	local n, by = 0, {}
	for _, k in tally do
		n += 1
		by[k] = (by[k] or 0) + 1
	end
	local t = {}
	for k, w in WHY do
		if by[k] then
			table.insert(t, by[k] .. " " .. w)
		end
	end
	return n, table.concat(t, ", ")
end

-- Where a fetched car stops: the nearest side of a road by you, else C.stop metres from you on his side. x, y, z, "curb" | "spot"
local function target(veh, px, py, pz)
	local best, bx, by, bz = C.kerb ^ 2, nil, nil, nil
	for i = 0, 7 do
		local a = i * math.pi / 4
		local kx, ky, kz = kerb(px, py, pz, math.sin(a), math.cos(a))
		local d = kx and (kx - px) ^ 2 + (ky - py) ^ 2 or 1e9
		if d < best and d > 2.0 ^ 2 then
			best, bx, by, bz = d, kx, ky, kz
		end
	end
	if bx then
		return bx, by, bz, "curb"
	end
	local x, y = at(veh)
	if x == nil then
		return nil
	end
	local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	if d < C.stop + 1 then
		return nil
	end
	return px + (x - px) / d * C.stop, py + (y - py) / d * C.stop, pz, "spot"
end
local function fit(h, veh, rel)
	return not yes(q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)) and not yes(q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", veh))
		and not yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", h)) and not yes(q("PED::IS_PED_FLEEING", "h->b", h))
		and (rel == nil or q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h) ~= rel)
end
-- A car well away from you, best one you can't see and about 110 m off.
local fetched, far_t = {}, -1000
local function pick_far(st, people, me, px, py, pz, now, rel)
	if not C.fetch or (now - far_t < 20 and now >= far_t) then
		return nil
	end
	far_t = now
	local best, score = nil, 1e9
	for h, e in people do
		if e.human and not e.cop and asked[h] == nil and valid(h) then
			local x, y, z = at(h)
			local d = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			if d and d >= C.far_least and d <= C.far and math.abs(z - pz) < 15 then
				local veh = D.car(h)
				if veh and speed(veh) <= C.fast * 1.5 and fit(h, veh, rel) then
					local seen = yes(q("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", veh))
					local sc = math.abs(d - 110) + (seen and 60 or 0)
					if sc < score then
						best, score = { h = h, x = x, y = y, z = z, d = d, veh = veh, seen = seen }, sc
					end
				end
			end
		end
	end
	if best == nil or target(best.veh, px, py, pz) == nil then
		return nil
	end
	asked[best.h], fetched[best.h] = now, now
	tally[best.h] = 1
	log(string.format("a car %.0f m away is fetched (%s)", best.d, best.seen and "in your view" or "out of your view"))
	return { h = best.h, x = best.x, y = best.y, z = best.z, d = best.d, male = yes(q("PED::IS_PED_MALE", "h->b", best.h)), model = st.model(best.h), car = true }
end

-- ---- The mod's own car ------------------------------------------------------------------------
local mk, mk_off = nil, -100000
local PENDING, READY = 1, 2      -- what VISE::_CREATE_RESULT answers
local unseen_lib = nil
local function hidden(x, y, z)      -- the camera looks elsewhere, or a wall is between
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
	if d > 1 and (dx * -math.sin(rz) + dy * math.cos(rz)) / d < 0.26 then
		return true
	end
	if unseen_lib == nil then
		local okr, m = pcall(require, "drug_unseen")
		unseen_lib = okr and type(m) == "table" and type(m.walled) == "function" and m or false
	end
	return unseen_lib ~= false and unseen_lib.walled(cx, cy, cz, x, y, z + 0.6, N) and unseen_lib.walled(cx, cy, cz, x, y, z + 1.8, N)
end
local function del(h, car)
	if valid(h) then
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
		pcall(N, car and "VEHICLE::DELETE_VEHICLE" or "PED::DELETE_PED", "buf->", buffer.fromstring(h))
	end
end
local function mk_end(why, now)
	if mk == nil then
		return
	end
	for _, k in { "req_c", "req_p" } do
		if mk[k] then
			pcall(N, "VISE::_CREATE_RELEASE", "u32->b", mk[k])
		end
	end
	del(mk.him, false)
	del(mk.veh, true)
	for _, m in { mk.cm, mk.pm } do
		pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", m)
	end
	log("own car: given up: " .. why)
	mk, mk_off = nil, now + 45 * TPS
end
local function show(h)      -- (what VISE makes starts unseen)
	pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
	pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
end
local RING = {}
for _, r in { 105, 85, 125, 140 } do
	for i = 0, 11 do
		table.insert(RING, { math.sin(i * math.pi / 6 + r) * r, math.cos(i * math.pi / 6 + r) * r })
	end
end
-- A place for it: the side of a road, far enough, out of view, nothing standing there. Six looks a go.
local function mk_spot(px, py, pz, now)
	local out, dir = buffer.create(16), buffer.create(4)
	for _ = 1, 6 do
		mk.i = (mk.i or 0) % #RING + 1
		local p = RING[mk.i]
		local ax, ay = px + p[1], py + p[2]
		local ok, v = pcall(N, "PATH::_GET_POSITION_BY_SIDE_OF_ROAD_USING_HEADING", "v3,f32,buf,buf->b", ax, ay, pz, math.atan2(p[1], -p[2]), out, dir)
		local x, y, z = buffer.readf32(out, 0), buffer.readf32(out, 4), buffer.readf32(out, 8)
		if ok and yes(v) and x == x and y == y and z == z and not (x == 0 and y == 0) and math.abs(z - pz) < 25 then
			local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			local free = d >= C.own_near and d <= C.own_far
			mk.bad.far = mk.bad.far + (free and 0 or 1)
			for _, c in pool.at do
				if free and (c[1] - x) ^ 2 + (c[2] - y) ^ 2 < 9 ^ 2 then
					free, mk.bad.taken = false, mk.bad.taken + 1
				end
			end
			if free and not hidden(x, y, z) and not (now - mk.t0 > 6 * TPS and d >= 115) then
				free, mk.bad.seen = false, mk.bad.seen + 1
			end
			if free then
				return x, y, z, d
			end
		else
			mk.bad.road = mk.bad.road + 1
		end
	end
	return nil
end
-- One step, about five times a second while a customer by car is wanted: nil (not yet, or not at all) or the driver.
local function make(st, me, px, py, pz, now)
	if not C.own or now < mk_off then
		return nil
	end
	if mk ~= nil and (now - mk.last > 5 * TPS or now < mk.last) then
		mk_end("nobody asked for it any more", now)
		mk_off = now
	end
	if mk == nil then
		local cm, pm = known.cars[math.random(math.max(1, #known.cars))], known.men[math.random(math.max(1, #known.men))]
		local copied = cm ~= nil
		if cm == nil then
			local ok, m = pcall(vise.mm3_64, C.own_names[math.random(#C.own_names)])
			cm = ok and m or nil
		end
		if pm == nil then      -- nobody seen at a wheel yet: somebody of the street
			for h, e in st.people() do
				if e.human and not e.cop and h ~= me and valid(h) then
					pm = q("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
					break
				end
			end
		end
		if cm == nil or pm == nil then
			mk_off = now + 10 * TPS
			return nil
		end
		mk = { stage = "load", t0 = now, last = now, cm = cm, pm = pm, bad = { road = 0, far = 0, taken = 0, seen = 0 } }
		pcall(N, "STREAMING::REQUEST_MODEL", "u64->", cm)
		pcall(N, "STREAMING::REQUEST_MODEL", "u64->", pm)
		log(string.format("own car: car %s (%s), driver %s", tostring(cm), copied and "as seen in the traffic here" or "none seen here, a stock one", tostring(pm)))
	end
	mk.last, mk.idle = now, 0
	if now - mk.t0 > C.own_wait * TPS then
		mk_end(string.format("not ready in %d s, at \"%s\" (places: %d no road, %d too near or far, %d taken, %d in view)", C.own_wait, mk.stage,
			mk.bad.road, mk.bad.far, mk.bad.taken, mk.bad.seen), now)
		return nil
	end
	if mk.stage == "load" then
		if not (yes(q("STREAMING::HAS_MODEL_LOADED", "u64->b", mk.cm)) and yes(q("STREAMING::HAS_MODEL_LOADED", "u64->b", mk.pm))) and now - mk.t0 < 4 * TPS then
			return nil
		end
		local x, y, z, d = mk_spot(px, py, pz, now)
		if x == nil then
			return nil
		end
		mk.x, mk.y, mk.z, mk.hd = x, y, z, math.atan2(-(px - x), py - y)
		local ok, v = pcall(N, "VISE::_CREATE_VEHICLE_TRACKED", "u64,v3,f32->u32", mk.cm, x, y, z + 0.4, mk.hd)
		if not ok or type(v) ~= "number" or v == 0 then
			mk_end("the game takes no request for a car (" .. tostring(v) .. ")", now)
			return nil
		end
		mk.req_c, mk.stage, mk.t1 = v, "car", now
		log(string.format("own car: asked for at the road side %.0f m from you, %.1f s after the start", d, (now - mk.t0) / TPS))
		return nil
	end
	for _, k in { { "car", "req_c", "veh" }, { "ped", "req_p", "him" } } do
		if mk.stage == k[1] then
			local ok, state, got = pcall(N, "VISE::_CREATE_RESULT", "u32->i32,h", mk[k[2]])
			if ok and state == READY and valid(got) then
				pcall(N, "VISE::_CREATE_RELEASE", "u32->b", mk[k[2]])
				mk[k[2]], mk[k[3]] = nil, got
				pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", got, true, true)
				show(got)
				if k[1] == "car" then
					pcall(N, "VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", got, true, 0, false)
					local okp, v = pcall(N, "VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", mk.pm, mk.x + 2.5 * math.cos(mk.hd), mk.y + 2.5 * math.sin(mk.hd), mk.z + 0.3, mk.hd)
					if not okp or type(v) ~= "number" or v == 0 then
						mk_end("the game takes no request for a driver (" .. tostring(v) .. ")", now)
						return nil
					end
					mk.req_p, mk.stage = v, "ped"
				else
					pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", got, true)
					pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", got, true)
					mk.stage, mk.t2 = "seat", now
				end
			elseif not ok or (state ~= PENDING and state ~= READY) then
				mk_end("the request for the " .. (k[1] == "car" and "car" or "driver") .. " ended with " .. tostring(state), now)
			end
			return nil
		end
	end
	if mk.stage == "seat" then
		if not valid(mk.him) or not valid(mk.veh) then
			mk_end("car or driver is gone again", now)
			return nil
		end
		if D.car(mk.him) ~= mk.veh then
			mk.seat = (mk.seat or 0) + 1
			if mk.seat > 20 then
				mk_end("he could not be put at the wheel (" .. tostring(mk.err) .. ")", now)
				return nil
			end
			local ok, e = pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", mk.him, mk.veh, -1)
			mk.err = ok and "asked " .. mk.seat .. " times" or e
			return nil
		end
		pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", mk.veh, true, true, false)
		local x, y, z = at(mk.him)
		if x == nil then
			mk_end("no place read for him", now)
			return nil
		end
		local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
		local e = { h = mk.him, x = x, y = y, z = z, d = d, male = yes(q("PED::IS_PED_MALE", "h->b", mk.him)), model = st.model(mk.him), car = true }
		log(string.format("own car: ready %.1f s after the start, %.0f m from you, %s: he sets off", (now - mk.t0) / TPS, d,
			hidden(x, y, z) and "out of your view" or "IN your view"))
		asked[mk.him], fetched[mk.him], tally[mk.him] = now, now, 1
		known.made[mk.him] = { mk.cm, mk.pm }
		log("own car: the game calls it class " .. tostring(q("VEHICLE::GET_VEHICLE_CLASS", "h->i32", mk.veh)) .. ", a car: " .. tostring(q("VEHICLE::IS_THIS_MODEL_A_CAR", "u64->b", mk.cm)))
		for _, m in { mk.cm, mk.pm } do
			pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", m)
		end
		mk, mk_off = nil, now + 20 * TPS
		return e
	end
	return nil
end
function D.making()
	return mk ~= nil
end
-- (drug_dropoff.luau's clock, every tick: a car begun that nobody waits for any more is taken away again)
function D.idle()
	if mk ~= nil then
		mk.idle = (mk.idle or 0) + 1
		if mk.idle > 8 * TPS then
			mk_end("nobody asked for it any more", 0)
			mk_off = -100000
		end
	end
end

-- One of the drivers around who can pull over by you: { h, x, y, z, d, male, model } or nil.
-- people: drug_street.luau's list (handle -> { cop, human }); st: that module.
function D.pick(st, people, me, px, py, pz, now)
	if not C.on then
		return nil
	end
	for h, t in asked do
		if now - t > 300 * TPS or now < t then
			asked[h] = nil
		end
	end
	local rel = q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", me)
	local made = make(st, me, px, py, pz, now)
	if made or mk ~= nil then
		return made
	end
	local far = pick_far(st, people, me, px, py, pz, now, rel)
	if far then
		return far
	end
	for h, e in people do
		if e.human and not e.cop and asked[h] == nil and valid(h) then
			local x, y, z = at(h)
			local d = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			local veh = d and d <= C.reach and d >= C.least and math.abs(z - pz) < 6 and D.car(h) or nil
			if d and d <= C.reach and veh == nil and d >= C.least and yes(q("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false)) then
				local v2 = q("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false)
				if valid(v2) and q("VEHICLE::GET_DRIVER_OF_VEHICLE", "h->h", v2) == h then
					tally[h] = tally[h] or 4
				end
			elseif veh then
				tally[h] = speed(veh) > C.fast and 3 or 5
			end
			if veh and speed(veh) <= C.fast and not yes(q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h))
				and not yes(q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", veh)) and not yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", h))
				and not yes(q("PED::IS_PED_FLEEING", "h->b", h)) and (rel == nil or q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h) ~= rel) then
				local kx, why = place(veh, px, py, pz)
				tally[h] = kx == nil and why or 1
				if kx then
					asked[h] = now
					return { h = h, x = x, y = y, z = z, d = d, male = yes(q("PED::IS_PED_MALE", "h->b", h)), model = st.model(h), car = true }
				end
			end
		end
	end
	return nil
end

-- ---- One customer --------------------------------------------------------------------------
-- r = { him, veh, stage = "come" | "wait", ... }, kept by drug_dropoff.luau as job.walk.car
function D.begin(him, _, _, _, tick)
	local px, py, pz = at(q("PLAYER::PLAYER_PED_ID", "->h") or "")
	if px == nil then
		return nil
	end
	local veh = D.car(him)
	local x, y, z, kind = nil, nil, nil, nil
	local far = fetched[him] ~= nil
	fetched[him] = nil
	if veh and not far then
		x, y, z = place(veh, px, py, pz)
	end
	if veh and x == nil and C.fetch then
		x, y, z, kind = target(veh, px, py, pz)
		far = x ~= nil
	end
	if x == nil then
		return nil
	end
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", him, true)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", him, true)
	for _, d in { C.man, C.woman } do
		pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", d)
	end
	local r = { him = him, veh = veh, stage = "come", x = x, y = y, z = z, t0 = tick, sent = -100000 }
	if far then
		local cx, cy = at(veh)
		local d = cx and math.sqrt((cx - px) ^ 2 + (cy - py) ^ 2) or 100
		r.far, r.kind, r.arrive = true, kind, C.arrive + d / 5
		-- his for the drive: the game does not take car or driver away, and he stays at the wheel
		local ok1, e1 = pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", veh, true, true)
		local ok2 = pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", him, true, true)
		r.kept = ok1 and ok2
		pcall(N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", veh, 2)
		D.windows(r, true)
		log(string.format("he comes from %.0f m off to %s %.0f m from you, %d s for it; kept for the drive: %s", d, kind == "spot" and "a spot" or "the curb",
			math.sqrt((x - px) ^ 2 + (y - py) ^ 2), r.arrive // 1, r.kept and "yes" or "refused (" .. tostring(e1) .. ")"))
	else
		log(string.format("he pulls over %.0f m from you", math.sqrt((x - px) ^ 2 + (y - py) ^ 2)))
	end
	return r
end

-- The car's own axes: its middle, ahead and right, and half its width.
local function axes(r)
	local x, y, z = at(r.veh)
	local fx, fy = fwd(r.veh)
	if x == nil or fx == nil then
		return nil
	end
	if r.hw == nil then
		r.hw = 1.0
		local lo, hi = buffer.create(32), buffer.create(32)
		local m = q("ENTITY::GET_ENTITY_MODEL", "h->u64", r.veh)
		if m ~= nil and pcall(N, "MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", m, lo, hi) then
			local w = (buffer.readf32(hi, 0) - buffer.readf32(lo, 0)) / 2
			if w > 0.6 and w < 1.4 then
				r.hw = w
			end
		end
	end
	return x, y, z, fx, fy
end
-- Where you stand for him: beside his seat, on the side of the car you are on. x, y, side (1 = right), metres to it
local function window(r, px, py)
	local x, y, _, fx, fy = axes(r)
	local hx, hy = at(r.him)
	if x == nil or hx == nil then
		return nil
	end
	local side = (px - x) * fy - (py - y) * fx >= 0 and 1 or -1
	local ahead, out = (hx - x) * fx + (hy - y) * fy, side * (r.hw + C.door)
	local wx, wy = x + fx * ahead + fy * out, y + fy * ahead - fx * out
	return wx, wy, side, math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
end

-- The front windows down. Asked again while he waits: in a clip of 2027-01-01 22:34 UTC the window stayed up ("it
-- was raining so they kept the window up": the driver shuts it again, or the one call did nothing).
function D.windows(r, first)
	local ok1, e1, ok2, e2
	for i = 0, 1 do
		ok1, e1 = pcall(N, "VEHICLE::ROLL_DOWN_WINDOW", "h,i32->", r.veh, i)
	end
	if first or not ok1 then
		ok2, e2 = pcall(N, "VEHICLE::ROLL_DOWN_WINDOWS", "h->", r.veh)
	end
	-- Seen 2027-01-02 03:27 UTC: both calls went through and the glass stayed up. So the two front panes are taken out
	-- (no shards, no sound), which looks like a window that is down; for a car that comes from far off this happens out there.
	if first and not r.cut then
		r.cut = true
		local was, now, ok3, e3 = {}, {}, nil, nil
		for i = 0, 1 do
			was[i + 1] = tostring(q("VEHICLE::IS_VEHICLE_WINDOW_INTACT", "h,i32->b", r.veh, i))
			ok3, e3 = pcall(N, "VEHICLE::REMOVE_VEHICLE_WINDOW", "h,i32->", r.veh, i)
			now[i + 1] = tostring(q("VEHICLE::IS_VEHICLE_WINDOW_INTACT", "h,i32->b", r.veh, i))
		end
		log("front glass taken out: " .. (ok3 and "asked" or "refused (" .. tostring(e3) .. ")") .. "; whole before: " .. table.concat(was, "/") .. ", after: " .. table.concat(now, "/"))
	end
	if first then
		log("windows down: one by one " .. (ok1 and "asked" or "refused (" .. tostring(e1) .. ")") .. ", all at once " .. (ok2 and "asked" or "refused (" .. tostring(e2) .. ")"))
	end
end

-- Every 15 ticks: "come", "wait" (he stands there), "at" (and you are at the window) or nil and why.
function D.step(r, px, py, pz, tick)
	if D.car(r.him) ~= r.veh or yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", r.him)) or yes(q("PED::IS_PED_FLEEING", "h->b", r.him)) then
		return nil, "he is no longer driving it"
	end
	local x, y, z = at(r.veh)
	if x == nil then
		return nil, "the car is gone"
	end
	r.cx, r.cy, r.cz = x, y, z
	local v = speed(r.veh)
	local d = math.sqrt((x - r.x) ^ 2 + (y - r.y) ^ 2)
	local you = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	if r.stage == "come" and not r.brake and known.made[r.him] ~= nil then      -- our own car that does not get going
		r.idle = (v < 0.3 and d > 20) and (r.idle or tick) or nil
		if r.idle and tick - r.idle > 10 * TPS then
			local mm = known.made[r.him]
			known.bad[tostring(mm[1])], known.bad[tostring(mm[2])] = true, true
			for _, t in { known.cars, known.men } do
				for i = #t, 1, -1 do
					if known.bad[tostring(t[i])] then
						table.remove(t, i)
					end
				end
			end
			return nil, string.format("his car never got going (car %s, driver %s: not used again)", tostring(mm[1]), tostring(mm[2]))
		elseif r.idle and tick - r.idle > 4 * TPS and not r.kick then
			r.kick, r.sent = true, -100000      -- once: engine on, wheels on the ground, and told again
			pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", r.veh, true, true, false)
			pcall(N, "VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", r.veh, false, 0, false)
			pcall(N, "VEHICLE::SET_VEHICLE_UNDRIVEABLE", "h,b->", r.veh, false)
			log("own car: still standing after 4 s: engine on and told again")
		end
	end
	if r.stage == "come" then
		local fx, fy = fwd(r.veh)
		local past = fx ~= nil and (r.x - x) * fx + (r.y - y) * fy < 1.0
		if d < 3.0 or (past and d < 8 and you < 13) or (r.brake and v > 0.3) or (r.far and you < C.stop + 2.5 + v * v / 12) then
			if not r.brake then
				r.brake = tick
				log(string.format("brakes at %.1f m from the place, %.1f m/s, after %d s", d, v, (tick - r.t0) // TPS))
			end
			pcall(N, "TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", r.him, r.veh, 1, 4000)
		end
		-- A clip of 2027-01-01 22:39 UTC: a pickup stood still beside the player, but short of the place asked for, so it never
		-- counted as arrived: no window, no sale ("Dee is not with you yet"), and he left. Standing still near you is arriving.
		if not r.brake and v < 0.3 and you < C.kerb and tick - r.t0 > 3 * TPS then
			r.still = (r.still or 0) + 1
			if r.still >= 3 then
				r.brake = tick
				log(string.format("stands still %.1f m short of the place, %.1f m from you: that will do", d, you))
			end
		elseif not r.brake and r.far and v < 0.3 and you < 45 and tick - r.t0 > 6 * TPS then
			r.still = (r.still or 0) + 1      -- he can't get any closer (a wall, a fence, a jam): he waits there, you walk over
			if r.still >= 24 then
				r.brake = tick
				log(string.format("can't get closer than %.1f m to you: he waits there", you))
			end
		elseif v >= 0.3 then
			r.still = 0
		end
		if r.far then
			D.windows(r)
		end
		if r.brake and v < 0.3 then
			r.stage, r.t1 = "wait", tick
			pcall(N, "TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", r.him, r.veh, 1, (C.stay + 30) * 1000)
			pcall(N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", r.veh, 2)
			D.windows(r, true)
			pcall(N, "VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", r.veh, 250)
			log(string.format("stands %.1f m from you, %d s after he was asked", you, (tick - r.t0) // TPS))
			return "wait"
		end
		if tick - r.t0 > (r.arrive or C.arrive) * TPS then
			return nil, string.format("he did not get to you in %d s (%.0f m from the place, %.1f m/s)", (r.arrive or C.arrive) // 1, d, v)
		end
		if not r.brake and fx and (px - r.x) ^ 2 + (py - r.y) ^ 2 > (C.kerb + 2) ^ 2 and tick - (r.moved or 0) > 2 * TPS then
			r.moved = tick      -- you walked on: he comes to where you are now, if that is still ahead of him
			local nx, ny, nz
			if r.far then
				nx, ny, nz = target(r.veh, px, py, pz)
			else
				nx, ny, nz = place(r.veh, px, py, pz)
			end
			if nx then
				r.x, r.y, r.z, r.sent = nx, ny, nz, -100000
				log("you walked on: he follows")
			end
		end
		if r.far and not r.near and you < 30 then
			r.near, r.sent = true, -100000      -- the last stretch slowly: he is never to run you over
		end
		if not r.brake and tick - r.sent > 9 * TPS then
			r.sent = tick
			local ok, e = pcall(N, "TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u32,i32,f32,f32->", r.him, r.veh, r.x, r.y, r.z,
				r.near and C.slow or (r.far and 13.0 or C.pace), 0, 0, C.flags, 2.0, r.far and 3.0 or 8.0)
			log(string.format("on his way: %.0f m to go, %.1f m/s%s", d, v, ok and "" or (": " .. tostring(e))))
		end
		return "come"
	end
	if v > 2.5 then
		return nil, "he drove on"
	end
	D.windows(r)
	if tick - r.t1 > C.stay * TPS and not r.deal then
		return nil, "he waited long enough"
	end
	local _, _, _, off = window(r, px, py)
	local hx, hy = at(r.him)      -- beside him counts too, whatever the car's measures say
	local by = hx ~= nil and math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2) or 99
	if tick - (r.said or 0) > 10 * TPS then
		r.said = tick
		log(string.format("waits: you are %.1f m from the window place, %.1f m from him, %.1f m up or down", off or -1, by, pz - z))
	end
	return ((off ~= nil and off <= C.near) or by <= C.near + 0.5) and math.abs(z - pz) < 3 and "at" or "wait"
end

-- ---- "Sell" at the window -------------------------------------------------------------------
-- (Locking on to him works too, as with a customer on foot: drug_street.luau's own prompt.)
local sp = { id = nil, bad = 0 }
local function U(name, sig, ...)
	return pcall(N, "HUD::_UI_PROMPT_" .. name, sig, ...)
end
-- (also drug_dropoff.luau, with a customer who sits in your car: control is then the button's name)
function D.sell(can, control)
	if sp.id ~= nil then
		local ok, there = U("IS_VALID", "i32->b", sp.id)
		if not (ok and there == true) then
			sp.id = nil
		elseif not can then
			U("DELETE", "i32->", sp.id)
			sp.id = nil
		end
	end
	if not can then
		return false
	end
	if sp.id == nil then
		if sp.bad > 2 then
			return false
		end
		local label, words = vise.joaat("INTERACT_GREET"), buffer.create(16)
		buffer.writestring(words, 0, "Sell")
		local okl, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", label, words)
		local ok, id = U("REGISTER_BEGIN", "->i32")
		if okl and set == true and ok and type(id) == "number" and id ~= 0 then
			U("SET_CONTROL_ACTION", "i32,u32->i32", id, vise.joaat(control or "input_context_x"))
			pcall(N, "HUD::UI_PROMPT_SET_TEXT", "i32,u32->", id, label)
			U("SET_STANDARD_MODE", "i32,i32->", id, 1)
			for _, a in { 14, 17, 18 } do
				U("SET_ATTRIBUTE", "i32,i32,b->", id, a, true)
			end
			U("SET_VISIBLE", "i32,b->", id, true)
			U("SET_ENABLED", "i32,b->", id, true)
			U("END_REGISTRATION", "i32->", id)
			sp.id, sp.bad = id, 0
			log("sell prompt made")
		else
			sp.bad += 1
			log("no sell prompt (" .. tostring(set) .. ", " .. tostring(id) .. ")")
		end
		pcall(N, "VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
		return false
	end
	local ok, hit = U("IS_JUST_PRESSED", "i32->b", sp.id)
	return ok and hit == true
end

-- ---- The hand-over: you lean in at the window -------------------------------------------------
local run, off = nil, nil      -- run: the clip under way; off: { r, t }: drives on at that tick
local role = nil               -- 1 or 2: the clip of the one who stands
local function bone(h, hash)
	local i = q("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, hash)
	if type(i) ~= "number" or i < 0 then
		return nil
	end
	local ok, x, y, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, i)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return x, y, z
	end
	return nil
end
local PELVIS, HEAD, HAND = 0x8133DE19, 0x34C53E77, 0xB35ABA83
local function play(h, dict, clip)
	local p = buffer.create(0x90)        -- (as lib\drug_shake.luau's play)
	buffer.writeu32(p, 0x08, dict)
	buffer.writeu32(p, 0x0C, clip)
	buffer.writef32(p, 0x14, 1.0)
	buffer.writef32(p, 0x18, 1.0)
	buffer.writef32(p, 0x20, 0.25)
	buffer.writef32(p, 0x24, 0.3)
	buffer.writei32(p, 0x28, -1)
	return (pcall(N, "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", h, p))
end
local function GO(me, veh, right, ahead)
	local b = buffer.create(8)
	buffer.writef32(b, 0, right)
	buffer.writef32(b, 4, ahead)
	return pcall(N, "TASK::TASK_GO_STRAIGHT_TO_COORD_RELATIVE_TO_ENTITY", "h,h,u64,u64,f32,i32,b->", me, veh,
		string.format("0x%08x%08x", buffer.readu32(b, 4), buffer.readu32(b, 0)), "0x0", 1.0, 5000, false)
end
function D.deal(r, me, tick)
	local px, py, pz = at(me)
	if px == nil then
		return false
	end
	local wx, wy, side = window(r, px, py)
	local fx, fy = fwd(r.veh)
	local gx, gy = fwd(me)
	if wx == nil or fx == nil or gx == nil then
		return false
	end
	r.deal = true
	-- you face the car: to its left when you stand on its right
	local tx, ty = -fy * side, fx * side
	run = { r = r, me = me, t = tick, stage = "go", x = px, y = py, z = pz, wx = wx, wy = wy, side = side,
		h0 = math.atan2(-gx, gy), h1 = math.atan2(-tx, ty), tx = tx, ty = ty, dict = yes(q("PED::IS_PED_MALE", "h->b", me)) and C.man or C.woman, rows = {} }
	if (wx - px) ^ 2 + (wy - py) ^ 2 > 0.6 ^ 2 then      -- the last steps to the window (as lib\drug_carside.luau's)
		local ok, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.veh, true)
		local dx, dy = wx - (ok and x or wx), wy - (ok and y or wy)
		local ok2, e = GO(me, r.veh, dx * fy - dy * fx, dx * fx + dy * fy)
		log("you walk to the window" .. (ok2 and "" or (": " .. tostring(e))))
	end
	log(string.format("hand-over at the window, %s side; you stand %.2f m from the middle of the car (half its width %.2f)", side == 1 and "right" or "left", r.hw + C.door, r.hw))
	return true
end
local function away(r)
	if r.kept then      -- back to the traffic: the game takes them away by itself once you are far off
		r.kept = nil
		for _, h in { r.veh, r.him } do
			if valid(h) then
				pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(h))
			end
		end
	end
	if valid(r.veh) then
		pcall(N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", r.veh, 1)
		for i = 0, 1 do
			pcall(N, "VEHICLE::ROLL_UP_WINDOW", "h,i32->", r.veh, i)
		end
	end
	if valid(r.him) then
		pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", r.him, false)
		if D.car(r.him) == r.veh then
			pcall(N, "TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", r.him, r.veh, 14.0, C.wander, false)
		end
		pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", r.him, false)
	end
end
-- He drives on: at once, or a moment after the hand-over.
function D.leave(r, tick, now)
	D.sell(false)
	if now or run == nil then
		away(r)
		if run ~= nil and run.r == r then
			run = nil
		end
	else
		off = { r = r }
	end
end
function D.busy()      -- a clip is under way (lib\drug_window.luau)
	return run ~= nil
end
-- Every tick.
function D.tick(tick)
	if D.idle then
		D.idle()
	end
	local s = run
	if s == nil then
		if off ~= nil then
			off.t = off.t or tick + TPS
			if tick >= off.t then
				away(off.r)
				off = nil
				log("he drives on")
			end
		end
		return
	end
	if not valid(s.me) or yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", s.me)) then
		run = nil
		return
	end
	if yes(q("PED::IS_PED_RAGDOLL", "h->b", s.me)) then      -- knocked over: no clip on somebody who lies there
		log("knocked down: the clip is off")
		run = nil
		return
	end
	local e = (tick - s.t) / TPS
	if s.stage == "go" then
		local x, y, z = at(s.me)
		local d = x and math.sqrt((s.wx - x) ^ 2 + (s.wy - y) ^ 2) or 0
		if x and (d < 0.6 or e > 4) then
			if d > 1.6 then
				log(string.format("you did not get to the window (%.1f m): no clip", d))
				run = nil
				return
			end
			local gx, gy = fwd(s.me)
			s.x, s.y, s.z, s.stage, s.t = x, y, z, "slide", tick
			s.h0 = gx and math.atan2(-gx, gy) or s.h0
			pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", s.me, 1500)
		end
		return
	end
	if s.stage == "slide" then
		local k = math.min(1, e / 0.5)
		k = k * k * (3 - 2 * k)
		pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", s.me, s.h0 + ((s.h1 - s.h0 + math.pi) % (2 * math.pi) - math.pi) * k)
		pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b->", s.me, s.x + (s.wx - s.x) * k, s.y + (s.wy - s.y) * k, s.z, false, false, false)
		if e >= 0.6 then
			if yes(q("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", s.dict)) then
				local _, _, bz = bone(s.me, PELVIS)
				s.pelvis, s.part = bz, role or s.part or 1
				if play(s.me, s.dict, C.parts[s.part]) then
					s.stage, s.t = "play", tick
					log("clip " .. s.part .. " played")
					return
				end
				log("the clip was refused")
				run = nil
			elseif e > 3 then
				log("the clip did not load")
				run = nil
			end
		end
		return
	end
	local on = yes(q("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", s.me, s.dict, C.parts[s.part], 1))
	s.seen = s.seen or on
	if tick % 9 == 0 then      -- for the log: hips and head up from the start, right hand towards the car and along it
		local _, _, b = bone(s.me, PELVIS)
		local _, _, hz = bone(s.me, HEAD)
		local x, y, z = bone(s.me, HAND)
		if b and hz and x and s.pelvis then
			table.insert(s.rows, string.format("%.1f:p%.2f h%.2f r%.2f/%.2f/%.2f", e, b - s.pelvis, hz - s.pelvis, (x - s.wx) * s.tx + (y - s.wy) * s.ty,
				(x - s.wx) * s.ty - (y - s.wy) * s.tx, z - s.pelvis))
			if e > 0.45 and e < 1.4 and role == nil and not s.other and b - s.pelvis < -0.3 then
				s.other, s.part = true, 3 - s.part      -- that is the one who sits in the car: the other clip
				log("that clip sits down: the other one")
				pcall(N, "TASK::CLEAR_PED_TASKS", "h->", s.me)
				s.stage, s.x, s.y, s.t = "slide", s.wx, s.wy, tick - TPS // 4
				s.h0 = s.h1
				return
			end
		end
	end
	if e > C.clip or (s.seen and not on and e > 0.6) or (not s.seen and e > 1.5) then
		if s.seen and e > 1.4 then
			role = s.part
		end
		for i = 1, #s.rows, 8 do
			log("path " .. table.concat(s.rows, " | ", i, math.min(#s.rows, i + 7)))
		end
		log(string.format("clip over after %.1f s%s", e, s.seen and "" or " (it never showed)"))
		if on then
			pcall(N, "TASK::CLEAR_PED_TASKS", "h->", s.me)
		end
		run = nil
	end
end
-- The script goes away.
function D.stop(r)
	D.sell(false)
	mk_end("the script stops", 0)
	if run ~= nil then
		pcall(N, "TASK::CLEAR_PED_TASKS", "h->", run.me)
		run = nil
	end
	if off ~= nil then
		away(off.r)
		off = nil
	elseif r then
		away(r)
	end
end
return D
