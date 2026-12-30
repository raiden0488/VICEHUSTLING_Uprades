-- FORK ADDITION (not in sylvester's VICEHUSTLING): customers in cars. Posted up beside a road, a driver
-- who is passing by pulls over next to you, the windows go down and you sell through the window.
-- Car and driver are the game's own traffic: nothing is made here, and both drive on afterwards.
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
	reach = 45,            -- metres: a car this close may be asked ...
	least = 14,            -- ... but not one that is nearly past already
	fast = 20,             -- metres a second: one faster than this drives on
	kerb = 14,             -- metres from you to the side of the road, at most
	pace = 9.0,            -- metres a second on the way to you
	arrive = 50,           -- seconds until he gives up getting to you
	stay = 60,             -- seconds he waits at the kerb
	door = 0.45,           -- metres you stand from the side of the car
	near = 3.0,            -- metres from that place that count as "at the window" (you walk the rest yourself)
	clip = 7.0,            -- seconds at most for the clip
	flags = 0xC0036,       -- how he drives to you: as lib police_ems' ambulance, without its haste
	wander = 0x36,
	man = 0x095FB2C6,      -- scripted@non_interactive_events@vehicle@gang@lean_in_window@drug_deal@2_male
	woman = 0x881CD11F,    -- the same, @2_female
	parts = { 0x615E042D, 0xE2C086F4 },      -- action_ped_00, action_ped_01: which one stands is found out by looking (the other one sits)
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

-- One of the drivers around who can pull over by you: { h, x, y, z, d, male, model } or nil.
-- people: drug_street.luau's list (handle -> { cop, human }); st: that module.
local asked = {}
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
	for h, e in people do
		if e.human and not e.cop and asked[h] == nil and valid(h) then
			local x, y, z = at(h)
			local d = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			local veh = d and d <= C.reach and d >= C.least and math.abs(z - pz) < 4 and D.car(h) or nil
			if veh and speed(veh) <= C.fast and not yes(q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h))
				and not yes(q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", veh)) and not yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", h))
				and not yes(q("PED::IS_PED_FLEEING", "h->b", h)) and (rel == nil or q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h) ~= rel) then
				local fx, fy = fwd(veh)
				local kx, ky
				if fx then
					kx, ky = kerb(px, py, pz, fx, fy)
				end
				if kx and (kx - x) * fx + (ky - y) * fy > 9 then      -- the place is ahead of him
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
	local fx, fy = nil, nil
	if veh then
		fx, fy = fwd(veh)
	end
	local x, y, z = nil, nil, nil
	if fx then
		x, y, z = kerb(px, py, pz, fx, fy)
	end
	if x == nil then
		return nil
	end
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", him, true)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", him, true)
	for _, d in { C.man, C.woman } do
		pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", d)
	end
	log(string.format("he pulls over %.0f m from you", math.sqrt((x - px) ^ 2 + (y - py) ^ 2)))
	return { him = him, veh = veh, stage = "come", x = x, y = y, z = z, t0 = tick, sent = -100000 }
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
	if r.stage == "come" then
		local fx, fy = fwd(r.veh)
		local past = fx ~= nil and (r.x - x) * fx + (r.y - y) * fy < 1.0
		if d < 3.0 or (past and d < 8 and you < 13) or (r.brake and v > 0.3) then
			if not r.brake then
				r.brake = tick
				log(string.format("brakes at %.1f m from the place, %.1f m/s, after %d s", d, v, (tick - r.t0) // TPS))
			end
			pcall(N, "TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", r.him, r.veh, 1, 4000)
		end
		if r.brake and v < 0.3 then
			r.stage, r.t1 = "wait", tick
			pcall(N, "TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", r.him, r.veh, 1, (C.stay + 30) * 1000)
			pcall(N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", r.veh, 2)
			for i = 0, 1 do
				pcall(N, "VEHICLE::ROLL_DOWN_WINDOW", "h,i32->", r.veh, i)
			end
			pcall(N, "VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", r.veh, 250)
			log(string.format("stands %.1f m from you, %d s after he was asked", you, (tick - r.t0) // TPS))
			return "wait"
		end
		if tick - r.t0 > C.arrive * TPS then
			return nil, string.format("he did not get to you in %d s (%.0f m from the place, %.1f m/s)", C.arrive, d, v)
		end
		if not r.brake and fx and (px - r.x) ^ 2 + (py - r.y) ^ 2 > (C.kerb - 3) ^ 2 and tick - (r.moved or 0) > 2 * TPS then
			r.moved = tick      -- you walked on: he comes to where you are now, if that is still ahead of him
			local nx, ny, nz = kerb(px, py, pz, fx, fy)
			if nx and (nx - x) * fx + (ny - y) * fy > 9 then
				r.x, r.y, r.z, r.sent = nx, ny, nz, -100000
				log("you walked on: he follows")
			end
		end
		if not r.brake and tick - r.sent > 9 * TPS then
			r.sent = tick
			local ok, e = pcall(N, "TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u32,i32,f32,f32->", r.him, r.veh, r.x, r.y, r.z,
				C.pace, 0, 0, C.flags, 2.0, 8.0)
			log(string.format("on his way: %.0f m to go, %.1f m/s%s", d, v, ok and "" or (": " .. tostring(e))))
		end
		return "come"
	end
	if v > 2.5 then
		return nil, "he drove on"
	end
	if tick - r.t1 > C.stay * TPS and not r.deal then
		return nil, "he waited long enough"
	end
	local _, _, _, off = window(r, px, py)
	return off ~= nil and off <= C.near and math.abs(z - pz) < 2 and "at" or "wait"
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
	log("hand-over at the window, " .. (side == 1 and "right" or "left") .. " side")
	return true
end
local function away(r)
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
-- Every tick.
function D.tick(tick)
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
