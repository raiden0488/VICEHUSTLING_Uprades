-- Drug Dealer: the customer walks round your car to his own door (a VISE Luau module in
-- scripts\lib, GTA VI 1.0.2.1). Set 242 ("The customers should walk through the car door").
--
-- What the log showed before (vise.log of 2026-12-21, four car deals): three times out of four
--   drug_inv: customer: not at his door after 5 s (4.2 m off)
--   drug_inv: customer: told to get into the car, seat 0 (from where he is)
--   drug_inv: customer: put in seat 0 (the game had him pulling somebody out)
-- He stood on YOUR side of the car. The helper plugin's walk to his door (a follow-the-car order
-- that goes straight at the point) did not get him round the car in its 5 s, the game's get-in
-- from there went for your door, and the plugin then put him in the seat at once: no door, no
-- getting in. Only the customer who already stood on the passenger side got in through his door.
--
-- Now drug_dropoff.luau asks here first, when it calls him over: is he on your side of the car,
-- he jogs round the nearer end of it (the game's go-to-a-point order, the one drug_pack.luau
-- uses for the hand-over walk, with points in the car's own terms), and only then is the plugin
-- told ("CUST V"): from the passenger side the game's get-in takes his own door and plays the
-- door and the getting-in. Getting out was always the game's own (out through his door, then he
-- walks off): unchanged.
--
-- Anything that does not work (he is not found, the car's place cannot be read) answers "send
-- now": the plugin's way, as before, warp included.
--
-- drug_dropoff.luau:
--   local C = require("drug_carside")({ call = N, valid = vise.native.handle_valid, log = ... })
--   C.find(x, y, z, you)          -> his handle or nil (the person standing at his spot)
--   C.start(veh, seat, him, now)  -> a round (table) or nil, why (nil = tell the plugin now)
--   C.step(r, now)                -> true once he is round (tell the plugin now)

local CONFIG = {
	on = true,
	find_r = 2.5,            -- metres round his spot that he is looked for in
	side = 0.4,              -- metres to the right of the car's middle that count as the passenger side
	out = 0.8,               -- metres outside the car's side and ends that he walks along
	pace = 2.0,              -- 1 a walk, 2 a jog (the plugin's get-in jogs too)
	leg_ms = 10000,          -- the game's time for one leg (never -1: see drug_pack.luau)
	near = 1.2,              -- metres from a leg's point that count as there (the game stops him 0.5 short)
	leg_s = 6,               -- seconds a leg may take before the next one is sent anyway
	all_s = 15,              -- seconds for the whole round; then the plugin is told anyway
	look = 5,                -- ticks between looks at where he is
	-- the car's size when the game does not give it: half its width, its front and back from the middle
	hw = 1.0, front = 2.5, back = -2.5,
}
local TAG = "drug_carside: "

return function(api)
	local N, valid, log = api.call, api.valid, api.log or function() end
	local C = {}

	local function f32bits(v)
		local b = buffer.create(4)
		buffer.writef32(b, 0, v)
		return buffer.readu32(b, 0)
	end

	-- The car's half width and how far its front and back are from its middle, in metres.
	local function size(veh)
		local okm, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", veh)
		if okm and model ~= nil then
			local lo, hi = buffer.create(32), buffer.create(32)
			if pcall(N, "MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, lo, hi) then
				for _, step in { 4, 8 } do      -- 4 or 8 bytes apart, as drug_trap.luau found
					local x0, y0 = buffer.readf32(lo, 0), buffer.readf32(lo, step)
					local x1, y1 = buffer.readf32(hi, 0), buffer.readf32(hi, step)
					local w, l = x1 - x0, y1 - y0
					if w > 1.2 and w < 3.4 and l > 2.4 and l < 10 and y1 > 0.5 and y0 < -0.5 then
						return math.max(-x0, x1), y1, y0, true
					end
				end
			end
		end
		return CONFIG.hw, CONFIG.front, CONFIG.back, false
	end

	-- Where he stands in the car's own terms: x to its right (the passenger side), y ahead.
	local function local_of(veh, him)
		local ok0, ox, oy = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", veh, 0.0, 0.0, 0.0)
		local ok1, rx, ry = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", veh, 1.0, 0.0, 0.0)
		local ok2, fx, fy = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", veh, 0.0, 1.0, 0.0)
		local ok3, hx, hy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", him, true)
		if not (ok0 and ok1 and ok2 and ok3) then
			return nil
		end
		local function num(v)
			return type(v) == "number"
		end
		if not (num(ox) and num(oy) and num(rx) and num(ry) and num(fx) and num(fy) and num(hx) and num(hy)) then
			return nil      -- (a table of them would stop at the first nil)
		end
		if (ox == 0 and oy == 0) or (hx == 0 and hy == 0) then
			return nil
		end
		rx, ry, fx, fy = rx - ox, ry - oy, fx - ox, fy - oy
		local dx, dy = hx - ox, hy - oy
		return dx * rx + dy * ry, dx * fx + dy * fy
	end

	local function send(r)
		local p = r.legs[r.i]
		local cell = string.format("0x%08x%08x", f32bits(p[2]), f32bits(p[1]))
		local ok, why = pcall(N, "TASK::TASK_GO_STRAIGHT_TO_COORD_RELATIVE_TO_ENTITY", "h,h,u64,u64,f32,i32,b->", r.him, r.veh,
			cell, "0x0", CONFIG.pace, CONFIG.leg_ms, false)
		r.leg_t0 = r.now
		log(TAG .. string.format("leg %d of %d: to %.1f %.1f of the car (%s): %s", r.i, #r.legs, p[1], p[2], p[3],
			ok and "the game took it" or tostring(why)))
		return ok
	end

	function C.find(x, y, z, you)
		if not CONFIG.on then
			return nil
		end
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, CONFIG.find_r,
			true, true, out, false, true, true, true)
		local h = buffer.tostring(out)
		if ok and found == true and valid(h) and h ~= you then
			return h
		end
		return nil
	end

	-- `now` is the caller's tick count; `tps` its ticks a second.
	function C.start(veh, seat, him, now, tps)
		if not CONFIG.on then
			return nil, "switched off"
		end
		if him == nil then
			return nil, "he was not found at his spot"
		end
		local lx, ly = local_of(veh, him)
		if lx == nil then
			return nil, "where he stands could not be read"
		end
		if lx > CONFIG.side then
			return nil, string.format("he is on the passenger side already (%.1f m right, %.1f m ahead)", lx, ly)
		end
		local hw, front, back, read = size(veh)
		local w, lf, lb = hw + CONFIG.out, front + CONFIG.out + 0.2, back - CONFIG.out - 0.2
		local door = seat == 0 and 0.2 or -0.9          -- the plugin's door points (ride_door)
		-- round the front or the back: whichever way is shorter
		local by_front = math.abs(lf - ly) + math.abs(lf - door)
		local by_back = math.abs(ly - lb) + math.abs(door - lb)
		local e, name = lf, "front"
		if by_back < by_front then
			e, name = lb, "back"
		end
		local legs = {}
		if ly < lf - 0.3 and ly > lb + 0.3 then        -- alongside: first to your corner at that end
			table.insert(legs, { -w, e, "your side, " .. name })
		end
		table.insert(legs, { w, e, "his side, " .. name })
		-- and along his side to just short of his door (the game stops him 0.5 m before the point):
		-- from there the get-in can only take his door
		table.insert(legs, { w, door + (e > 0 and 0.8 or -0.8), "beside his door" })
		local r = { veh = veh, him = him, legs = legs, i = 1, t0 = now, now = now, tps = tps or 43, last = now }
		log(TAG .. string.format("he stands on your side (%.1f m right, %.1f m ahead); the car is %.1f m wide, %.1f m long (%s): round the %s",
			lx, ly, 2 * hw, front - back, read and "read from its model" or "not read: a car's usual size", name))
		if not send(r) then
			return nil, "the walk order failed"
		end
		return r
	end

	function C.step(r, now)
		r.now = now
		local tps = r.tps
		if now - r.t0 > CONFIG.all_s * tps then
			log(TAG .. "not round after " .. CONFIG.all_s .. " s: the plugin takes him from where he is")
			return true
		end
		if now - r.last < CONFIG.look then
			return false
		end
		r.last = now
		local p = r.legs[r.i]
		local lx, ly = local_of(r.veh, r.him)
		if lx == nil then
			log(TAG .. "lost sight of him: the plugin takes over")
			return true
		end
		local d = math.sqrt((lx - p[1]) ^ 2 + (ly - p[2]) ^ 2)
		local late = now - r.leg_t0 > CONFIG.leg_s * tps
		if d > CONFIG.near and not late then
			return false
		end
		if r.i >= #r.legs then
			log(TAG .. string.format("round after %.1f s (%.1f m right, %.1f m ahead%s): the plugin tells him to get in",
				(now - r.t0) / tps, lx, ly, late and ", the last leg timed out" or ""))
			return true
		end
		r.i += 1
		if late then
			log(TAG .. string.format("leg %d timed out %.1f m short: the next one", r.i - 1, d))
		end
		if not send(r) then
			return true
		end
		return false
	end

	return C
end
