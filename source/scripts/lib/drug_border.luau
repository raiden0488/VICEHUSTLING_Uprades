-- Drug Dealer: border checks at the toll plazas (a VISE Luau module in scripts\lib, GTA VI 1.0.2.1).
-- Set 236 ("I want to add border checks at the toll zones on the motorways"); set 240 ("The tolls
-- don't work. I don't get a check. And there's no one at the border apart from attendants sitting
-- in their offices").
--
-- Drive a vehicle into a toll plaza and the police there may wave you over: the more you carry
-- (drug_dealer.luau's "drug_stash") and the hotter you are, the likelier (carrying, nearly always).
-- Then it is your call:
--   * stop the car (or get out): an officer walks up to your car and you are searched. Clean, you
--     are waved through. Carrying, all of it is taken and you are busted, by the way a sale to an
--     undercover officer does it ("drug_bust": the grams go, heat, the game's wanted stars), and
--     the officer arrests you;
--   * keep driving out of the plaza, or do not stop in time: you ran it. You keep what you carry,
--     the game puts wanted stars on you and heat is added ("drug_heat").
-- Set 240: police officers (and a police car) stand at the toll while you drive near it, made with
-- VISE's own VISE::_CREATE_PED / VISE::_CREATE_VEHICLE (no helper plugin line); they are taken away
-- once you are post_leave metres off, or when this script stops. They stand still and do nothing
-- to you unless you run or they find drugs; then they are left to the game's own police ways.
-- Not while a story mission runs, the screen is faded out, you are wanted already or an officer
-- is arresting you. Every number is in drug_dropoff.luau's CONFIG.border; it runs from that
-- script's tick.
-- vise.log ("drug_dropoff: border: " lines): "near <toll>" when you come within near_log metres,
-- "left <toll>: closest N m", one line for every drive into a plaza (the roll, or why none),
-- "check ..." / "result ..." for a check, "post ..." for the officers.

return function(api)        -- api: call, valid, log, say, emit, cfg, tps, heat(), mission(), busy()
	local C, N = api.cfg, api.call
	local TAG = "drug_dropoff: border: "
	if type(C) ~= "table" or C.on ~= true then
		return nil
	end
	local Z = {}
	for _, z in (type(C.zones) == "table" and C.zones or {}) do
		if type(z) == "table" and type(z[1]) == "string" and type(z[2]) == "number" and type(z[3]) == "number"
			and type(z[5]) == "number" and z[5] > 0 then
			table.insert(Z, { name = z[1], x = z[2], y = z[3], z = type(z[4]) == "number" and z[4] or 0, r = z[5],
				h = type(z[6]) == "number" and z[6] or 0, inside = nil, free = 0, near = false, best = 0, d2 = 0, left = -100000 })
		end
	end
	if type(N) ~= "function" or #Z == 0 then
		api.log(TAG .. "off: " .. (#Z == 0 and "no toll zone in CONFIG.border.zones" or "no game calls"))
		return nil
	end
	local TPS = tonumber(api.tps) or 43
	local NEAR = tonumber(C.near_log) or 300
	local stash, grams = {}, 0          -- what you carry: { { name, grams }, ... }
	local check = nil                   -- the check under way: { z, t0, slow, stopped, cop }
	local post = nil                    -- the officers at a toll: { z, t0, stage, wait, peds = { { m, h, x, y, z } }, car }
	local free_all = 0                  -- no check anywhere before this tick
	local broken, asked, now = 0, false, 0

	pcall(vise.events.on, "drug_stash", function(text)       -- drug_dealer.luau: "Weed=12,Cocaine=139,..."
		local list, sum = {}, 0
		for name, n in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
			n = tonumber(n) or 0
			if n > 0 then
				table.insert(list, { name, n })
				sum += n
			end
		end
		stash, grams = list, sum
	end)

	local function odds()
		local c = C.base or 0
		if grams > 0 then
			local add, under, more = C.carry_add or {}, C.carry_under or {}, 0
			more = add[#under + 1] or 0
			for i = #under, 1, -1 do
				if grams < under[i] then
					more = add[i] or 0
				end
			end
			c += more
		end
		local h = C.heat_add
		c += type(h) == "table" and (h[api.heat()] or 0) or 0
		return math.clamp(c, 0, C.most or 100)
	end

	-- ---- small game helpers ----------------------------------------------------------------
	local function hex16(v)             -- a model key as 16 lower-case hex digits
		local s = string.lower((string.gsub(tostring(v or ""), "^0[xX]", "")))
		return string.rep("0", math.max(0, 16 - #s)) .. s
	end
	local function exists(h)
		local ok, e = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
		return ok and e == true
	end
	local function where(h)
		local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
		if ok and type(x) == "number" and type(y) == "number" then
			return x, y, type(z) == "number" and z or 0
		end
		return nil
	end
	local function wanted(ped)
		local ok, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
		return ok and type(n) == "number" and n or 0
	end
	local function not_now(ped)         -- why there is no check (and no post) now, or nil
		if wanted(ped) > 0 then
			return "you are wanted"
		end
		local okf, faded = pcall(N, "CAMERA::IS_SCREEN_FADED_OUT", "->b")
		if okf and faded == true then
			return "the screen is faded out"
		end
		if api.mission() then
			return "a story mission runs"
		end
		if api.busy() then
			return "an officer is arresting you"
		end
		return nil
	end
	local function stars(ped, want)
		if want > 0 and wanted(ped) < want then
			pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, want)
		end
	end

	-- ---- set 240: the officers at the toll ---------------------------------------------------
	local function ground(x, y, z, r)
		local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, r, 3)
		if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and not (gx == 0 and gy == 0) then
			return gx, gy, gz
		end
		return nil
	end
	local function on_road(x, y, z)
		local ok, r = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z)
		return ok and r == true
	end
	-- n places around the toll at the distances in `dists`, on the side you come from first, off
	-- the road where the game has room (on it when it has none), `apart` metres from each other
	-- and from the places in `keep`.
	local function places(z, gz, px, py, dists, n, apart, keep)
		local a0 = math.atan2(py - z.y, px - z.x)
		local out, road = {}, {}
		local function free(x, y)
			if (x - z.x) ^ 2 + (y - z.y) ^ 2 < 9 then
				return false
			end
			for _, l in { out, road, keep } do
				for _, s in l do
					if (x - s[1]) ^ 2 + (y - s[2]) ^ 2 < apart * apart then
						return false
					end
				end
			end
			return true
		end
		for _, d in dists do
			for k = 0, 7 do
				if #out >= n then
					break
				end
				local a = a0 + (k % 2 == 1 and 1 or -1) * ((k + 1) // 2) * math.pi / 4      -- 0, +45, -45, +90 ...
				local x, y, zz = ground(z.x + d * math.cos(a), z.y + d * math.sin(a), gz, 4.0)
				if x and free(x, y) then
					table.insert(on_road(x, y, zz) and road or out, { x, y, zz })
				end
			end
		end
		while #out < n and #road > 0 do
			table.insert(out, table.remove(road, 1))
		end
		return out
	end
	local function face(h, x, y, tx, ty)   -- radians, as SET_ENTITY_HEADING takes them (set 189)
		pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", h, math.atan2(-(tx - x), ty - y))
	end
	local function gone(h, car, mine)   -- take one of ours away (one you sit in is only let go)
		if type(h) ~= "string" or not exists(h) then
			return
		end
		if car and h == mine then
			pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(h))
			return
		end
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
		local ok = pcall(N, car and "VEHICLE::DELETE_VEHICLE" or "PED::DELETE_PED", "buf->", buffer.fromstring(h))
		if not ok then
			pcall(N, "ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
		end
		if exists(h) then      -- the game kept it: out of sight and out of the way, then left to the game
			local x, y = where(h)
			pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
			pcall(N, "ENTITY::SET_ENTITY_COLLISION", "h,b,b->", h, false, false)
			if x then
				pcall(N, "ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b,f32->", h, x, y, -180.0, false, false, false, false, 0.0)
			end
			pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
			pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(h))
		end
	end
	local function models_off()
		if post and not post.freed then
			post.freed = true
			for m in post.models do
				pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", "0x" .. m)
			end
		end
	end
	local function drop_post(why, veh)
		if post == nil then
			return
		end
		local n = 0
		for _, s in post.peds do
			if s.h then
				gone(s.h, false, veh)
				n += 1
			end
		end
		if post.car and post.car.h then
			gone(post.car.h, true, veh)
			n += 1
		end
		models_off()
		post.z.left = now
		api.log(TAG .. "post at " .. post.z.name .. ": " .. n .. " taken away (" .. why .. ")")
		post = nil
	end
	local function make_post(z, d)
		local n = math.clamp(math.floor(tonumber(C.officers) or 0), 0, 3)
		local list = type(C.officer_models) == "table" and C.officer_models or {}
		post = { z = z, t0 = now, stage = "load", peds = {}, car = nil, models = {} }
		for i = 1, (#list > 0 and n or 0) do
			local m = hex16(list[(i - 1) % #list + 1])
			table.insert(post.peds, { m = m })
			post.models[m] = true
		end
		if C.car == true and type(C.car_model) == "string" then
			post.car = { m = hex16(C.car_model) }
			post.models[post.car.m] = true
		end
		for m in post.models do
			pcall(N, "STREAMING::REQUEST_MODEL", "u64->", "0x" .. m)
		end
		api.log(TAG .. string.format("post at %s: %d officer(s)%s asked for, you are %d m off", z.name, #post.peds,
			post.car and " and a car" or "", math.floor(d)))
	end
	local function found(s, car)        -- the one asked for at its place, once the game has made it
		local h = nil
		if car then
			local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", s.x, s.y, s.z, 6.0, "0x" .. s.m, 70)
			h = ok and api.valid(v) and v or nil
		else
			local out = buffer.create(16)
			local ok, yes = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", s.x, s.y, s.z + 1.0, 3.0,
				true, true, out, false, true, true, true)
			h = buffer.tostring(out)
			h = ok and yes == true and api.valid(h) and h or nil
		end
		if h == nil then
			return nil
		end
		for _, o in post.peds do
			if o.h == h then
				return nil
			end
		end
		local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
		if not okm or hex16(m) ~= s.m then
			return nil
		end
		return h
	end
	local function stand(h, s, px, py, car)
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
		pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
		pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
		pcall(N, "ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", h, false)
		if car then
			face(h, s.x, s.y, post.z.x, post.z.y)
			return
		end
		face(h, s.x, s.y, px, py)
		pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
		pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
		pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
	end
	local function loose()              -- the officers are the game's again: it is a chase now
		if post == nil or post.loose then
			return
		end
		post.loose = true
		for _, s in post.peds do
			if s.h and exists(s.h) then
				pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", s.h, false)
				pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", s.h, false)
				pcall(N, "TASK::CLEAR_PED_TASKS", "h->", s.h)
			end
		end
	end
	-- The post a few times a second: models, then the ask, then finding what the game made.
	local function post_step(ped, veh, px, py, pz)
		local z = post.z
		local d = math.sqrt((px - z.x) ^ 2 + (py - z.y) ^ 2)
		if d > (C.post_leave or 350) and check == nil then
			return drop_post("you are " .. math.floor(d) .. " m off", veh)
		end
		if post.stage == "load" then
			local all = true
			for m in post.models do
				local ok, yes = pcall(N, "STREAMING::HAS_MODEL_LOADED", "u64->b", "0x" .. m)
				if not (ok and yes == true) then
					all = false
				end
			end
			if not all and now - post.t0 < 8 * TPS then
				return
			end
			local gz = z.z
			if gz == 0 or z.h > 0 then
				gz = pz
			end
			local spots = places(z, gz, px, py, { 6, 9 }, #post.peds, 2.5, {})
			if #spots < #post.peds and gz ~= pz then
				spots = places(z, pz, px, py, { 6, 9 }, #post.peds, 2.5, {})
			end
			local asked_n, failed = 0, nil
			for i, s in post.peds do
				local p = spots[i]
				if p then
					s.x, s.y, s.z = p[1], p[2], p[3]
					local ok, yes = pcall(N, "VISE::_CREATE_PED", "u64,v3,f32->i32", "0x" .. s.m, s.x, s.y, s.z, math.atan2(-(px - s.x), py - s.y))
					s.asked = ok and yes == 1
					if s.asked then
						asked_n += 1
					else
						failed = tostring(yes)
					end
				end
			end
			if post.car then
				local c = places(z, gz, px, py, { 14, 20 }, 1, 6.0, spots)[1]
				if c then
					local s = post.car
					s.x, s.y, s.z = c[1], c[2], c[3]
					local ok, yes = pcall(N, "VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", "0x" .. s.m, s.x, s.y, s.z, math.atan2(-(z.x - s.x), z.y - s.y))
					s.asked = ok and yes == 1
					if not s.asked then
						failed = tostring(yes)
					end
				end
			end
			api.log(TAG .. string.format("post at %s: models %s, %d place(s) for officers, %d officer(s)%s asked of the game%s", z.name,
				all and "loaded" or "not all loaded after 8 s", #spots, asked_n, post.car and post.car.asked and " and the car" or "",
				failed and (" (refused: " .. failed .. ")") or ""))
			post.stage, post.wait = "find", now
			return
		end
		if post.stage == "find" then
			local left = 0
			for _, s in post.peds do
				if s.asked and not s.h then
					s.h = found(s, false)
					if s.h then
						stand(s.h, s, px, py, false)
					else
						left += 1
					end
				end
			end
			local c = post.car
			if c and c.asked and not c.h then
				c.h = found(c, true)
				if c.h then
					stand(c.h, c, px, py, true)
				else
					left += 1
				end
			end
			if left == 0 or now - post.wait > 8 * TPS then
				local got = 0
				for _, s in post.peds do
					got += s.h and 1 or 0
				end
				api.log(TAG .. string.format("post at %s: %d of %d officer(s)%s stand there", z.name, got, #post.peds,
					c and (c.h and ", and the car" or ", no car") or ""))
				post.stage = "up"
				models_off()
			end
			return
		end
		if not post.loose and wanted(ped) > 0 then
			loose()
		end
	end
	-- The officer nearest your car, alive.
	local function nearest_cop(veh)
		if post == nil then
			return nil
		end
		local vx, vy = where(veh)
		local best, bd = nil, 1e12
		for _, s in post.peds do
			if s.h and exists(s.h) then
				local okd, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", s.h)
				local x, y = where(s.h)
				if x and vx and not (okd and dead == true) then
					local d = (x - vx) ^ 2 + (y - vy) ^ 2
					if d < bd then
						best, bd = s.h, d
					end
				end
			end
		end
		return best
	end
	local function walk_up(cop, veh)
		pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", cop, true)
		pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", cop, veh, -1, 2.5, 1.2)
	end

	-- ---- the check ----------------------------------------------------------------------------
	local function finish(tick, ped, how)
		local z = check.z
		local cop = check.cop
		check = nil
		z.free = tick + (C.again_seconds or 300) * TPS
		free_all = tick + (C.gap_seconds or 120) * TPS
		if how == "searched" and grams > 0 then
			local took = grams
			for _, s in stash do
				api.emit("drug_bust", s[1] .. "=" .. s[2])
			end
			loose()
			if cop and exists(cop) then
				pcall(N, "TASK::TASK_ARREST_PED", "h,h->", cop, ped)
			end
			api.log(TAG .. "result at " .. z.name .. ": searched, " .. took .. " g seized, busted" .. (cop and ", the officer arrests you" or ""))
			api.say("Border check: they found " .. took .. " g on you and took all of it. Give yourself up, or run.")
		elseif how == "searched" then
			if cop and exists(cop) then
				pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", cop, -1)
			end
			api.log(TAG .. "result at " .. z.name .. ": searched, clean, waved through")
			api.say("Border check: nothing on you. They wave you through.")
		elseif how == "ran" then
			local want = grams > 0 and (C.run_stars or 2) or (C.run_stars_clean or 1)
			stars(ped, want)
			loose()
			if (C.run_heat or 0) > 0 then
				api.emit("drug_heat", "add|" .. C.run_heat .. "|ran a border check")
			end
			api.log(TAG .. "result at " .. z.name .. ": ran it, " .. want .. " star(s) asked of the game, " .. grams .. " g kept")
			api.say("You ran the border check. The police are after you.")
		else
			if cop and exists(cop) then
				pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", cop, -1)
			end
			api.log(TAG .. "result at " .. z.name .. ": called off (" .. how .. ")")
		end
	end

	-- The check under way, a few times a second.
	local function waiting(tick, ped, veh, x, y)
		local z = check.z
		local okd, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
		if okd and dead == true then
			return finish(tick, ped, "you are down")
		end
		if veh == nil then
			return finish(tick, ped, "searched")        -- out of the car: they have you
		end
		if check.cop and not exists(check.cop) then
			check.cop = nil
		end
		if check.cop == nil and not check.stopped and post and post.z == z and post.stage == "up" then
			check.cop = nearest_cop(veh)       -- the officers came after the check began
		end
		local oks, speed = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", veh)
		local slow = oks and type(speed) == "number" and speed <= (C.stop_speed or 1.5)
		if check.stopped then           -- stopped: the officer comes to your car
			if not slow and speed > 2 * (C.stop_speed or 1.5) then
				check.stopped, check.slow = nil, nil      -- driving off again
			else
				local there = check.cop == nil
				if check.cop then
					local cx, cy = where(check.cop)
					local vx, vy = where(veh)
					there = cx ~= nil and vx ~= nil and (cx - vx) ^ 2 + (cy - vy) ^ 2 <= (C.search_metres or 4.5) ^ 2
				end
				if there or tick - check.stopped >= (C.search_wait or 12) * TPS then
					return finish(tick, ped, "searched")
				end
				return
			end
		end
		if slow then
			check.slow = check.slow or tick
			if tick - check.slow >= (C.stop_seconds or 2) * TPS then
				check.stopped = tick
				if check.cop then
					walk_up(check.cop, veh)
					api.log(TAG .. "check at " .. z.name .. ": you stopped, the officer comes to your car")
				end
			end
			return
		end
		check.slow = nil
		if (x - z.x) ^ 2 + (y - z.y) ^ 2 > (z.r + (C.run_metres or 40)) ^ 2 or tick - check.t0 > (C.decide_seconds or 25) * TPS then
			return finish(tick, ped, "ran")
		end
	end

	local function look(tick)
		now = tick
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if not ok or not api.valid(ped) then
			return
		end
		local okc, x, y, pz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
		if not okc or type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then
			return
		end
		pz = type(pz) == "number" and pz or 0
		local okv, veh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
		veh = okv and api.valid(veh) and veh or nil
		-- the log's word on every toll you come near (set 240: the first report could not be read)
		for _, z in Z do
			z.d2 = (x - z.x) ^ 2 + (y - z.y) ^ 2
			local d = math.sqrt(z.d2)
			if d <= NEAR then
				if not z.near then
					z.near, z.best = true, d
					api.log(TAG .. string.format("near %s: %d m, %s, carrying %d g", z.name, math.floor(d),
						veh and "in a vehicle" or "on foot", grams))
				end
				z.best = math.min(z.best, d)
			elseif z.near and d > NEAR + 50 then
				z.near = false
				api.log(TAG .. string.format("left %s: closest %d m", z.name, math.floor(z.best)))
			end
		end
		if post ~= nil then
			post_step(ped, veh, x, y, pz)
		end
		if check ~= nil then
			return waiting(tick, ped, veh, x, y)
		end
		if post == nil and veh ~= nil and ((tonumber(C.officers) or 0) > 0 or C.car == true) then
			for _, z in Z do
				if z.d2 <= (C.post_metres or 250) ^ 2 and tick - z.left > 20 * TPS and not_now(ped) == nil then
					make_post(z, math.sqrt(z.d2))
					break
				end
			end
		end
		for _, z in Z do
			local was = z.inside
			z.inside = z.d2 <= z.r ^ 2 and (z.h <= 0 or math.abs(pz - z.z) <= z.h)
			-- only on the way in (was == nil: where you stood when this loaded)
			if z.inside and was == false and check == nil then
				if veh == nil then
					api.log(TAG .. "into " .. z.name .. " on foot: no check")
				elseif tick < z.free or tick < free_all then
					api.log(TAG .. string.format("into %s: no check, a toll checks again in %d s", z.name,
						math.ceil((math.max(z.free, free_all) - tick) / TPS)))
				else
					local why = not_now(ped)
					if why then
						z.free = tick + (C.pass_seconds or 180) * TPS       -- not now, and not on the way back either
						api.log(TAG .. "into " .. z.name .. ": no check, " .. why)
					else
						local c, roll = odds(), math.random(100)
						if roll <= c then
							check = { z = z, t0 = tick, cop = post and post.z == z and nearest_cop(veh) or nil }
							api.log(TAG .. string.format("check at %s: carrying %d g, heat level %d, chance %d of 100 (rolled %d)%s", z.name, grams,
								api.heat(), c, roll, check.cop and ", an officer waves you over" or ", no officer here"))
							api.say("Border check at the " .. z.name .. " toll: the police wave you over. Stop the car to be searched, or drive on and they come after you.")
						else
							z.free = tick + (C.pass_seconds or 180) * TPS
							api.log(TAG .. string.format("into %s: carrying %d g, heat level %d, chance %d of 100 (rolled %d): waved on", z.name,
								grams, api.heat(), c, roll))
						end
					end
				end
			end
		end
	end

	pcall(vise.on_unload, function()
		pcall(drop_post, "the script stops", nil)
	end)

	api.log(TAG .. "on: " .. #Z .. " toll plazas, " .. math.floor(tonumber(C.officers) or 0) .. " officer(s)" .. (C.car == true and " and a car" or "") .. " at each")
	return {
		step = function(tick)
			if broken >= 3 or tick % 20 ~= 7 then
				return
			end
			if not asked then       -- what you carry right now (told again whenever it changes)
				asked = true
				api.emit("drug_stash_ask", "")
			end
			local ok, e = pcall(look, tick)
			if not ok then
				broken += 1
				check = nil
				pcall(drop_post, "an error", nil)
				if broken == 3 then
					api.log(TAG .. "off: " .. tostring(e))
				else
					api.log(TAG .. "error: " .. tostring(e))
				end
			end
		end,
		active = function()
			return check ~= nil
		end,
	}
end
