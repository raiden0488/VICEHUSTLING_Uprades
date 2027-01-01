-- drug_selftest.luau (FORK ADDITION, not in sylvester's VICEHUSTLING): the set-up tried out in the real game at one press.
-- F12 menu, "Admin: more tests", "Test: SELF-TEST, run or stop it". Stand somewhere quiet and out of traffic; again stops it.
-- It plays one whole set-up round you with the very code of the real one (lib\drug_setup.luau, a copy of its own), and
-- writes what worked to vise.log ("drug_selftest: PASS / FAIL / SKIP ..."), with a trace of what everybody did.
-- Nothing of yours is at stake: the drugs "taken" are made up, no order, contact or cash is touched, a death in it costs no
-- drugs (drug_dealer.luau), your health is topped up, and everybody it made is taken away again.
local N = vise.native.call
local TAG, TPS = "drug_selftest: ", 43
local BARE, ZERO = 0x5595784F, string.rep("\0", 16)
local HIM = "d224e0da84676162"                 -- who plays the customer
local STASH = { Weed = 20, Percocets = 15 }    -- what you "carry"
local ok1, S = pcall(require, "drug_setup")
local ok2, V = pcall(require, "drug_voices")
if ok2 and type(V) == "table" then
	V.sample = false               -- (the sample line of the menu comes from drug_dropoff.luau)
end
local ok3, STREET = pcall(require, "drug_street")
local tick, T, job = 0, nil, false
local ready = false

-- Kept in scripts\.data\drug_selftest.json too, the last three runs: vise.log is empty again once the game starts, and so
-- the run of 2027-01-01 18:56 was lost.
local kept = nil
local function keep(t)
	if kept and #kept < 400 then
		table.insert(kept, string.format("%.1f %s", tick / TPS, t))
	end
end
local function save()
	if kept then
		pcall(vise.storage.set, "run1", table.concat(kept, "\n"))
	end
end
local function log(t)
	vise.log(TAG .. t)
	keep(t)
end
local function say(t)
	log(t)
	pcall(vise.events.emit, "drug_state", "M|Self-test: " .. t)
end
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
	return type(h) == "string" and #h == 16 and h ~= ZERO and vise.native.handle_valid(h) == true
end
local function at(h)
	if not valid(h) then
		return nil
	end
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return x, y, z
	end
	return nil
end
local function gap(h, x, y)
	local hx, hy = at(h)
	return hx and math.sqrt((hx - x) ^ 2 + (hy - y) ^ 2) or 999
end
local function dead(h)
	return not valid(h) or yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", h))
end
local function held(h)
	local w = q("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", h)
	return type(w) == "number" and w ~= 0 and w ~= BARE and w or nil
end
local function gun(h)          -- a knife is none
	return S.shooter and S.shooter(h) or nil
end
local function health(h)
	return tonumber(q("ENTITY::GET_ENTITY_HEALTH", "h->i32", h)) or 0
end
local function shown(h)
	local a = q("ENTITY::GET_ENTITY_ALPHA", "h->i32", h)
	return q("ENTITY::IS_ENTITY_VISIBLE", "h->b", h) ~= false and (type(a) ~= "number" or a > 200)
end
local function secs(t)
	return (tick - t) / TPS
end

-- One finding. ok: true, false, or nil (could not be looked at).
local function note(name, ok, why)
	if T.seen[name] then
		return
	end
	T.seen[name] = true
	table.insert(T.list, { name = name, ok = ok })
	log((ok == nil and "SKIP " or ok and "PASS " or "FAIL ") .. name .. (why and " (" .. why .. ")" or ""))
end
local function remove(h)
	if valid(h) then
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
		pcall(N, "PED::DELETE_PED", "buf->", buffer.fromstring(h))
		if valid(h) then
			pcall(N, "ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
		end
	end
end
local function mine(h)
	if h and not table.find(T.people, h) then
		table.insert(T.people, h)
	end
end

local function finish(why)
	local t = T
	if t.ended then
		return
	end
	t.ended, t.why = tick, why
	S.stop()                                   -- marks off, everybody let go
	if V and ok2 then
		pcall(V.hush, nil)
	end
	for _, h in t.people do
		remove(h)
	end
	if t.req then
		pcall(N, "VISE::_CREATE_RELEASE", "u32->b", t.req)
	end
	if t.me and valid(t.me) and not dead(t.me) and t.hp and health(t.me) < t.hp then
		pcall(N, "ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", t.me, t.hp, ZERO, false, false)
	end
end
local function report()
	local left = 0
	for _, h in T.people do
		-- (a name can outlive the man: then he stands at 0, 0)
		left += valid(h) and q("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= false and gap(h, T.x, T.y) < 1000 and 1 or 0
	end
	local _, g, bait = S.peek()
	if not T.after then
		note("everybody it made is gone again", left == 0 and g == nil and bait == nil, #T.people .. " made, " .. left .. " left")
	end
	local good, bad, skip = 0, {}, 0
	for _, e in T.list do
		if e.ok then
			good += 1
		elseif e.ok == nil then
			skip += 1
		else
			table.insert(bad, e.name)
		end
	end
	log(string.format("RESULT: %d passed, %d failed, %d not looked at; %s", good, #bad, skip, T.why))
	say((T.why == "done" and "" or T.why .. ". ") .. good .. " of " .. good + #bad .. " checks passed"
		.. (#bad > 0 and ". Failed: " .. table.concat(bad, "; ", 1, math.min(3, #bad)) .. (#bad > 3 and " and " .. #bad - 3 .. " more" or "") or "") .. ".")
	save()
	if T.after then                            -- (they stay: see after())
		return
	end
	pcall(vise.events.emit, "drug_selftest", "off")
	T = nil
end
-- You have your things back, or not: the score is told, and everybody stays and goes on, as in a real one.
-- Over when they are down or far off, after three
-- minutes, or when the test is started again; nobody is taken away then but by that new start.
local function after(why)
	T.after, T.why = tick, why
	report()
end
local function over(away)
	local t = T
	T = nil
	S.stop()
	if away then
		for _, h in t.people do
			remove(h)
		end
	end
	log("everybody is let go" .. (away and " and taken away" or ""))
	save()
	pcall(vise.events.emit, "drug_selftest", "off")
end

local function env()
	S.on_log = keep
	S.CONFIG.crew = { 3, 3 }
	S.CONFIG.backs_down, S.CONFIG.move_bad, S.CONFIG.runs = 0, 0, 100
	local voices = nil
	if ok2 and type(V) == "table" then
		voices = V
		local was = V.say
		V.say = function(h, me, kind, voice, o)
			local r = was(h, me, kind, voice, o)
			if T and r then
				T.said[kind] = (T.said[kind] or 0) + 1
				if h == T.him then
					T.lines += 1
				end
			end
			return r
		end
	end
	S.init({ say = function(t) log("it would say: " .. tostring(t)) end, street = STREET, voices = voices, rivals = nil, tps = TPS,
		cash = function() return 0 end, hex = STREET.hex, ask = "drug_dealer: ", me = STREET.me, key = function() return false end,
		emit = function(k, t)                  -- (nothing of this leaves the test)
			if k == "drug_give" and T then
				local name, n = string.match(tostring(t), "^(.-)=(-?%d+)$")
				n = tonumber(n)
				if name and n then
					T.have[name] = (T.have[name] or 0) + n
					if n < 0 and not T.taken then
						T.taken = tick
					elseif n > 0 then
						T.back = tick
					end
				end
			end
		end,
		save = function() end, load = function() return nil end,
		stash = function()
			local t = {}
			for k, n in T and T.have or {} do
				table.insert(t, k .. "=" .. n)
			end
			return table.concat(t, ",")
		end,
		done = function()
			if T and valid(T.him) then
				pcall(N, "TASK::CLEAR_PED_TASKS", "h->", T.him)
				pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", T.him, 10.0, 10)
			end
		end,
		find = function()                      -- the customer is there once the crew is
			return T and T.made and T.him_ok and T.him or nil
		end,
		where = function()
			local x, y, z = at(STREET.me())
			return x or 0, y or 0, z or 0
		end,
		moved = function() return false end })
end

-- Is the line between you and that place free, at the chest and at the knee?
local function clear(x, y, z, tx, ty)
	for _, up in { 0.3, -0.5 } do
		local ok, id = pcall(N, "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,u32,h,u32->i32",
			x, y, z + up, tx, ty, z + up, 19, STREET.me(), 0)
		if ok and type(id) == "number" and id ~= 0 then
			local hit, v1, v2, e = buffer.create(8), buffer.create(32), buffer.create(32), buffer.create(32)
			local ok2, st = pcall(N, "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, v1, v2, e, false)
			if ok2 and st == 2 and buffer.readi32(hit, 0) ~= 0 then
				return false
			end
		end
	end
	return true
end
-- Where the customer stands: 3.5 m in front of you, else another side. The game's map of walkable ground is asked, but it
-- is no condition: on 2027-01-01 it gave nothing in five places running, an open runway among them. What it says is logged.
local function place(x, y, z, fx, fy)
	local len = math.sqrt(fx * fx + fy * fy)
	if len < 0.1 then
		fx, fy, len = 0, 1, 1
	end
	fx, fy = fx / len, fy / len
	for _, t in { { 3, 0 }, { 3, -1 }, { 8, 0 }, { 8, -1 }, { 40, -1 } } do
		local ok, nx, ny, nz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x + fx * 3.5, y + fy * 3.5, z + t[2], t[1], 3)
		log(string.format("walkable ground within %d m, height %+d: %s %s %s %s (you: %.1f %.1f %.1f, facing %.2f %.2f)", t[1], t[2], tostring(ok), tostring(nx), tostring(ny), tostring(nz), x, y, z, fx, fy))
	end
	for _, turn in { 0, 40, -40, 80, -80, 130, -130, 180 } do
		local a = math.rad(turn)
		local dx, dy = fx * math.cos(a) - fy * math.sin(a), fx * math.sin(a) + fy * math.cos(a)
		local tx, ty = x + dx * 3.5, y + dy * 3.5
		if clear(x, y, z, x + dx * 4.1, y + dy * 4.1) then
			local ok, nx, ny, nz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", tx, ty, z - 1, 3.0, 3)
			if ok and type(nx) == "number" and type(ny) == "number" and type(nz) == "number" and (nx - tx) ^ 2 + (ny - ty) ^ 2 < 2.3 and math.abs(nz - z) < 2.5 then
				return nx, ny, nz
			end
			return tx, ty, z - 1                  -- level with your feet
		end
	end
	return nil
end
local function start()
	if not (ok1 and type(S) == "table" and type(S.peek) == "function" and ok3 and type(STREET) == "table") then
		return say("the set-up code could not be loaded.")
	end
	local me = STREET.me()
	local x, y, z = at(me)
	if x == nil or dead(me) then
		return
	elseif job then
		return say("finish or drop your order first.")
	elseif not STREET.on_foot(me) then
		return say("get out of the car first.")
	elseif (tonumber(q("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me)) or 0) > 0 then
		return say("lose the police first.")
	end
	if not ready then
		env()
		ready = true
	end
	local ok, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", me)
	if not ok or type(fx) ~= "number" then
		fx, fy = 0, 1
	end
	local cx, cy, cz = place(x, y, z, fx, fy)
	if cx == nil then
		return say("something is in the way all round you. Try a more open spot.")
	end
	T = { at = tick, me = me, x = x, y = y, z = z, cx = cx, cy = cy, cz = cz, hp = health(me), list = {}, seen = {}, people = {}, said = {}, lines = 0, have = {} }
	for k, n in STASH do
		T.have[k] = n
	end
	pcall(function()
		vise.storage.set("run3", vise.storage.get("run2") or "")
		vise.storage.set("run2", vise.storage.get("run1") or "")
	end)
	kept = {}
	log(string.format("begin at %.1f %.1f %.1f, health %d", x, y, z, T.hp))
	pcall(vise.events.emit, "drug_selftest", "on")
	S.note("100||")
	T.job = { x = cx, y = cy, z = cz, who = "The test customer", price = 100 }
	if not S.begin(T.job) then
		note("a set-up begins", false)
		return finish("no crew for this place")
	end
	local s = S.peek()
	T.want = #s.men
	say("running. Stand still until it tells you otherwise, about a minute.")
end

-- The customer, 3.5 m in front of you.
local function customer()
	if T.him_ok then
		return
	elseif T.req == nil then
		if not T.asked then
			T.asked = tick
			pcall(N, "STREAMING::REQUEST_MODEL", "u64->", "0x" .. HIM)
		end
		if yes(q("STREAMING::HAS_MODEL_LOADED", "u64->b", "0x" .. HIM)) then
			local a = math.deg(math.atan2(-(T.x - T.cx), T.y - T.cy))
			local r = q("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", "0x" .. HIM, T.cx, T.cy, T.cz, math.rad(a))
			if type(r) == "number" and r ~= 0 then
				T.req, T.req_at = r, tick
			end
		elseif secs(T.asked) > 15 then
			note("the customer is made", false, "his model does not load")
			finish("no customer")
		end
		return
	end
	local ok, state, h = pcall(N, "VISE::_CREATE_RESULT", "u32->i32,h", T.req)
	if ok and state == 2 and valid(h) then
		T.him, T.him_ok = h, true
		mine(h)
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
		pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
		pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
		pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
		pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
		note("the customer is made", true, string.format("%.1f s", secs(T.req_at)))
	elseif not ok or state == 3 or secs(T.req_at) > 5 then
		pcall(N, "VISE::_CREATE_RELEASE", "u32->b", T.req)
		T.req = nil
		T.fails = (T.fails or 0) + 1
		if T.fails >= 4 then
			note("the customer is made", false, "asked four times")
			finish("no customer")
		end
	end
end

local function trace(men, px, py)
	local t = {}
	for i, m in men do
		if m.h and valid(m.h) then
			table.insert(t, string.format("%d%s %.1fm %s%s", i, m.hands and "h" or "", gap(m.h, px, py), held(m.h) and string.format("%08x", held(m.h)) or "-", dead(m.h) and " dead" or ""))
		end
	end
	log(string.format("trace %.1f s: you %d; %s", secs(T.at), health(T.me), table.concat(t, ", ")))
end

local function step()
	local me = STREET.me()
	local px, py = at(me)
	local s, g = S.peek()
	if T.ended then
		if secs(T.ended) > 1.5 then
			report()
		end
		return
	end
	for _, m in s and s.men or {} do
		if m.h then
			mine(m.h)
		end
	end
	for _, m in g and g.men or {} do
		mine(m.h)
	end
	if T.robbed and tick - (T.saved or 0) > 10 * TPS then
		T.saved = tick
		save()
	end
	if T.after then
		if tick % 21 == 0 then
			trace(T.men or {}, px or 0, py or 0)
		end
		local near = false
		for _, h in T.people do
			near = near or not dead(h) and gap(h, px or T.x, py or T.y) < 130
		end
		if not near or secs(T.after) > 180 or job or px == nil or dead(me) or me ~= T.me then
			over(false)
		end
		return
	end
	if px == nil or dead(me) then
		note("you lived", T.robbed == nil and false or nil)
		return finish("You died. Nothing is lost")
	elseif me ~= T.me then
		return finish("You changed character")
	elseif not T.robbed and not STREET.on_foot(me) then
		return finish("Stopped: you got into a car")
	elseif job then
		return finish("Stopped: an order began")
	elseif not T.robbed and math.sqrt((px - T.x) ^ 2 + (py - T.y) ^ 2) > 45 then
		return finish("Stopped: you walked away")
	elseif not T.robbed and secs(T.at) > 210 then
		return finish("Stopped: it took too long")
	end
	-- the blow is read off your health, before it is filled up again
	local hp = health(me)
	if T.last_hp and hp < T.last_hp then
		T.hurt, T.loss = tick, T.last_hp - hp
		log(string.format("your health fell by %d", T.loss))
	end
	if not T.robbed and T.hp > 0 and hp < T.hp * 0.8 then
		pcall(N, "ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", me, T.hp, ZERO, false, false)
		hp = health(me)
	end
	T.last_hp = hp
	if tick % 20 == 0 and (T.met or g) then
		trace(g and g.men or s and s.men or {}, px, py)
	end

	if s and not T.made then                   -- 1: they are made
		if not s.made then
			return
		end
		T.made = tick
		local n, vis, tries, near = 0, 0, {}, 999
		for _, m in s.men do
			n += 1
			vis += shown(m.h) and 1 or 0
			table.insert(tries, m.tries)
			near = math.min(near, gap(m.h, px, py))
		end
		note("the whole crew is made", n == T.want, n .. " of " .. T.want .. ", tries " .. table.concat(tries, " ") .. string.format(", %.1f s", secs(T.at)))
		if n > 0 then
			note("the game shows all of them", vis == n, vis .. " of " .. n)
			note("they wait far enough off", near >= 18, string.format("the nearest %.1f m", near))
		end
		return n == 0 and finish("Nobody could be made here. Try a street with houses round it") or nil
	end
	if s and not T.met then                    -- 2: the customer, and no gun on the one with bare hands
		customer()
		if T == nil or T.ended then
			return
		end
		if s.met then
			T.met = tick
		elseif T.him_ok and secs(T.made) > 20 then
			note("the customer starts talking", false)
			finish("The meet did not begin")
		end
		return
	end
	if s and s.sprung ~= true then
		if s.bad == false or s.free then
			note("the guns come out", false, "they did not get to you")
			finish("Nobody came")
		end
		return
	end
	if g and not T.guns then                   -- 3: the guns are out
		T.guns = tick
		T.men = table.clone(g.men)
		note("the customer stalls out loud", T.lines >= 2, T.lines .. " lines")
		note("the guns come out", true, string.format("%.1f s after the meet began, %d of them, the nearest %.1f m", secs(T.met or tick), #g.men, g.men[1].d))
		for _, m in g.men do
			if m.hands then
				T.fist = m
			end
		end
		note("one of them comes with bare hands", T.fist ~= nil)
	end
	if T.guns == nil then
		return
	end
	if T.fist and not T.taken and gun(T.fist.h) then      -- (for a blink, when the game hands him one: put away again at once)
		T.drawn = T.drawn or tick
	elseif T.drawn and not T.drew then
		log(string.format("he had a gun in his hand for %.1f s", secs(T.drawn)))
		T.drawn = nil
	end
	if T.drawn and secs(T.drawn) > 1.5 and not T.drew then
		T.drew = tick
		note("he keeps no gun in his hand", false, string.format("%08x, %.1f s after the guns", held(T.fist.h), secs(T.guns)))
	end
	if secs(T.guns) > 3.5 and not T.held then
		T.held = true
		local n, armed, near = 0, 0, 999
		for _, m in T.men do
			if not m.hands and not dead(m.h) then
				n += 1
				armed += held(m.h) and 1 or 0
				near = math.min(near, gap(m.h, px, py))
			end
		end
		if T.taken or n == 0 then
			note("the others hold guns", nil)
		else
			note("the others hold guns", armed == n, armed .. " of " .. n)
			note("and keep their distance", near >= 3.5, string.format("the nearest %.1f m", near))
		end
	end
	local d = S.drawn
	if not T.marks and secs(T.guns) > 1 then
		if d.n > 0 then
			T.marks = true
			local ok, w, h = pcall(vise.ui.viewport_size)
			if ok and type(w) == "table" then
				w, h = w.w or w.width or w.x or w[1], w.h or w.height or w.y or w[2]
			end
			note("the arrows fit your screen", ok and type(w) == "number" and math.abs(d.x - d.fx * w) < 3 and math.abs(d.y - d.fy * h) < 3, string.format("drawn at %.0f %.0f on %.0f x %.0f", d.x, d.y, d.w, d.h))
		elseif T.taken or secs(T.guns) > 12 then
			T.marks = true
			note("the arrows fit your screen", nil, "nobody was in the picture")
		end
	end
	if g and g.phase == "fight" and not T.taken and not T.calm then      -- shots: the ones with guns go, so that nobody gets hurt
		T.calm = true
		log("it came to a fight: the ones with guns are taken away")
		for _, m in T.men do
			if not m.hands then
				remove(m.h)
			end
		end
	end
	if not T.taken then                        -- 4: nothing goes before he lands one
		if secs(T.guns) > 40 or g == nil or g.phase == "run" then
			note("he lands a blow", false, string.format("%.0f s, %s", secs(T.guns), g == nil and "it was over" or g.phase))
			return finish("No blow landed")
		end
		return
	end
	if not T.robbed then
		T.robbed = tick
		note("he keeps no gun in his hand", true)
		note("he lands a blow", T.hurt ~= nil and secs(T.hurt) < 1.5, T.hurt and string.format("%.1f s after the guns, %d health", secs(T.guns), T.loss) or "your health did not fall")
		note("it was his fist or a blade, not a gun", T.fist ~= nil and gun(T.fist.h) == nil)
		local n = 0
		for _, v in T.have do
			n += math.abs(v)
		end
		note("they take everything you \"carry\"", n == 0)
		note("the one who has it is known", g ~= nil and g.lead ~= nil)
		say("they have your pretend drugs. From here it is like a real one: stop the one with the red mark and loot him.")
		return
	end
	local L = g and g.lead
	if not T.ran then                          -- 5: they make off
		if L and not dead(L.h) then
			T.fast = math.max(T.fast or 0, tonumber(q("ENTITY::GET_ENTITY_SPEED", "h->f32", L.h)) or 0)
		end
		if secs(T.robbed) > 4.5 or L and dead(L.h) then
			T.ran = tick
			local early = secs(T.robbed) < 3     -- (you were quicker)
			note("the customer runs off", T.him_ok and (gap(T.him, T.cx, T.cy) > 3 or early and nil), string.format("%.1f m", gap(T.him, T.cx, T.cy)))
			note("the one who has it runs", (T.fast or 0) >= 2.8 or early and nil, string.format("%.1f m a second at most", T.fast or 0))
			note("only he is marked now", S.drawn.lead ~= nil or nil)
		end
	end
	if T.back then                             -- 6: you loot him
		local all = true
		for k, n in STASH do
			all = all and T.have[k] == n
		end
		note("looting him gives everything back", all, string.format("%.0f s", secs(T.robbed)))
		return after("done")
	elseif secs(T.robbed) > 170 or g == nil then
		note("looting him gives everything back", nil, g == nil and "he got away" or "not looted in time")
		return after("done")
	end
end

pcall(vise.events.on, "drug_selftest", function(text)
	if text == "go" then
		if T == nil then
			start()
		elseif T.after then
			over(true)
			start()
		elseif not T.ended then
			finish("Stopped")
		end
	end
end)
pcall(vise.events.on, "drug_job", function()
	job = true
end)
pcall(vise.events.on, "drug_job_done", function()
	job = false
end)
pcall(vise.events.on, "drug_job_stop", function()
	job = false
end)
vise.on_tick(function()
	tick += 1
	if T == nil then
		return
	end
	local ok, err = pcall(function()
		if not T.ended then
			S.step()
		end
		if tick % 3 == 0 then
			step()
		end
	end)
	if not ok then
		log("ERROR " .. tostring(err))
		if T and not T.ended then
			pcall(finish, "An error stopped it")
			T.ended = T.ended or tick
			note("the script ran without errors", false, tostring(err))
		elseif T then
			T = nil
		end
	end
end)
if vise.on_unload then
	vise.on_unload(function()
		if T and T.after then
			pcall(over, true)
		elseif T and not T.ended then
			pcall(finish, "unloaded")
		end
	end)
end
log("ready: F12 menu, more tests, SELF-TEST")
