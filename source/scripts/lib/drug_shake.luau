-- FORK ADDITION (not in sylvester's VICEHUSTLING): the hand-over as a handshake. The game's own
-- two-person greeting (4.07 s): what changes hands is in the palms, so no items are shown.
-- Used by lib\drug_pack.luau for sales on foot and samples.
-- His clip walks him about 0.57 m towards you before the hands meet, so he starts further off. Where
-- exactly he ends up depends on you standing still as the clips begin, so that is waited for.
-- He can't be moved once his clip plays: setting his position ends it (seen in the game 2026-12-26).
return function(api)
	local N, log = api.call, api.log
	local TAG = "drug_shake: "
	local C = {
		on = true,
		dict = 0xa37992fa,        -- scripted@non_interactive_events@gang@greet_handshake@elaborate@stand@2_male
		you = 0x2a83707a,         -- action_2_male_ped_00
		him = 0x21395de6,         -- action_2_male_ped_01
		len = 4.067,
		ahead = 1.30, right = 0.02,    -- where he stands in your axes as the clips begin (metres): from two measured handshakes, your own drift taken out (2026-12-26)
		still = 0.05, settle = 0.8,    -- the clips wait until you move slower than this (m/s), but no longer than this (s)
		from = 1.0, to = 2.8,     -- seconds into the clip in which the palms are measured (later the arms go down again)
		pace = 1.2, near = 1.8, stop = 1.35, wait = 8.0,
		slide = 0.35,             -- seconds in which the two are turned and set right
		hand = 0xb35aba83, knuckle = 0xf60d682c, head = 0x34c53e77,
		taller = { -0.05, 0.17 },     -- metres he may be taller than she is for the clips made for a man and a woman
	}
	-- The greetings. C is the first one; each of the others has its own clips and its own place for him,
	-- measured in the game: how far the palms were from meeting is read each time and the place
	-- corrected by it (drops to nothing after a few), kept in the script's save ("shake_<id>") and told
	-- to the other script that greets (event "drug_shake_at").
	-- who: { you a man, him a man }. share: how often, against the others that fit the two.
	-- gap: metres left between the two palms when the hands meet (fists: knuckles, not palms).
	-- peak: the hands only touch for a moment: measured when both arms are furthest out.
	-- (NIE: scripted@non_interactive_events@)
	C.share = 55
	C.id = "greet"
	C.others = {
		{ id = "bye", dict = 0x70156547, you = 0x2a83707a, him = 0x21395de6, len = 5.167, who = { true, true }, share = 0, gap = 0.02 },   -- not used: the two do not start face to face in it (your arm goes out to the side, seen 2026-12-30). NIE gang@goodbye_handshake@elaborate@2_male
		{ id = "shake_mf", dict = 0x63fdca74, you = 0x615e042d, him = 0xe2c086f4, who = { true, false }, share = 50, gap = 0.02 },          -- NIE interaction@conversation_end@hand-shake@stand@1m_1f, action_ped_00 / _01
		{ id = "bump_mf", dict = 0xee26d31e, you = 0x615e042d, him = 0xe2c086f4, who = { true, false }, share = 50, gap = 0.05, peak = true, key = "bump_mf2", ahead = 0.90, right = 0.05 },  -- NIE interaction@conversation_end@fist-bump@stand@1m_1f
		{ id = "bump_fm", dict = 0x7f033cd2, you = 0x615e042d, him = 0xe2c086f4, who = { false, true }, share = 45, gap = 0.05, peak = true, key = "bump_fm2", ahead = 0.88, right = 0.05, total = 6.26, skip = 2.66 }, -- NIE interaction@conversation_end@fist-bump@stand@1f_1m
	}
	C.most_len = 6.5          -- seconds at most for a clip whose length is not known: it is over when the arms are down again
	local H = { CONFIG = C }
	local s = nil

	local function now()
		local ok, ms = pcall(N, "MISC::GET_GAME_TIMER", "->i32")
		return (ok and type(ms) == "number") and ms / 1000 or 0
	end
	local function pos(h)
		local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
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
	local function bone(h, hash)
		local ok, i = pcall(N, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, hash)
		if not ok or type(i) ~= "number" or i < 0 then
			return nil
		end
		local ok2, x, y, z = pcall(N, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, i)
		if ok2 and type(x) == "number" and type(y) == "number" and type(z) == "number" then
			return x, y, z
		end
		return nil
	end
	local function palm(h)
		local ax, ay, az = bone(h, C.hand)
		local bx, by, bz = bone(h, C.knuckle)
		if ax == nil or bx == nil then
			return nil
		end
		return (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2
	end
	local function play(h, dict, clip, phase)
		local p = buffer.create(0x90)        -- (as lib\drug_pack.luau's play)
		buffer.writef32(p, 0x10, phase or 0)      -- where in the clip it starts (0 to 1)
		buffer.writeu32(p, 0x08, dict)
		buffer.writeu32(p, 0x0C, clip)
		buffer.writef32(p, 0x14, 1.0)
		buffer.writef32(p, 0x18, 1.0)
		buffer.writef32(p, 0x20, 0.25)
		buffer.writef32(p, 0x24, 0.3)
		buffer.writei32(p, 0x28, -1)
		buffer.writeu32(p, 0x38, 0)
		return (pcall(N, "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", h, p))
	end
	local function place(g, text)      -- "ahead|right|times measured"
		local a, r, n = string.match(tostring(text), "^([%-%d%.]+)|([%-%d%.]+)|(%d+)$")
		a, r, n = tonumber(a), tonumber(r), tonumber(n)
		if a and r and n and n > (g.n or 0) then
			g.ahead, g.right, g.n = math.clamp(a, 0.7, 2.2), math.clamp(r, -0.6, 0.6), n
		end
	end
	-- Some clips begin with seconds of standing about: once the length of a clip and the moment the
	-- first arm comes up are known, it starts just before that. "length|skip", saved as "skip_<id>".
	local function cut(g, text)
		local a, b = string.match(tostring(text), "^([%d%.]+)|([%d%.]+)$")
		a, b = tonumber(a), tonumber(b)
		if a and b and a > 1 and a < 30 and b < a * 0.7 then
			g.total, g.skip = a, b
		end
	end
	for _, g in C.others do
		g.ahead, g.right, g.n = g.ahead or C.ahead, g.right or C.right, 0
		g.key = g.key or g.id
		if api.load then
			local ok, t = pcall(api.load, "skip_" .. g.id)
			if ok and t ~= nil then
				cut(g, t)
			end
		end
		if api.load then
			local ok, t = pcall(api.load, "shake_" .. g.key)
			if ok and t ~= nil then
				place(g, t)
			end
		end
	end
	pcall(vise.events.on, "drug_shake_cut", function(text)
		local id, rest = string.match(tostring(text), "^([%w_]+)|(.+)$")
		for _, g in C.others do
			if g.id == id then
				cut(g, rest)
				if api.save then
					pcall(api.save, "skip_" .. g.id, rest)
				end
			end
		end
	end)
	pcall(vise.events.on, "drug_shake_at", function(text)
		local id, rest = string.match(tostring(text), "^([%w_]+)|(.+)$")
		for _, g in C.others do
			if g.id == id then
				local n = g.n
				place(g, rest)
				if g.n ~= n and api.save then
					pcall(api.save, "shake_" .. g.key, rest)
				end
			end
		end
	end)

	function H.warm()
		if C.on then
			pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", C.dict)
			for _, g in C.others do
				pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", g.dict)
			end
		end
	end
	local function there(g)
		local ok, v = pcall(N, "STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", g.dict)
		return ok and v == true
	end
	local function man(h)
		local ok, v = pcall(N, "PED::IS_PED_MALE", "h->b", h)
		return not ok or v ~= false
	end
	local force = false      -- the cheat menu's test page: a fist bump as soon as the two fit
	pcall(vise.events.on, "drug_admin", function(text)
		if text == "t|bump" and not force then
			force = true
		end
	end)
	local function pick(you, him)
		local a, b = man(you), man(him)
		-- The first one fits everybody. Those for a man and a woman only fit when he is not much taller:
		-- the hands go to a set height, and his would pass over hers (seen in the game 2026-12-29).
		local list, sum, fits = { C }, C.share, true
		if a ~= b then
			local _, _, z1 = bone(a and you or him, C.head)
			local _, _, z2 = bone(a and him or you, C.head)
			if z1 and z2 then
				fits = z1 - z2 >= C.taller[1] and z1 - z2 <= C.taller[2]
				log(TAG .. string.format("he is %.2f m taller%s", z1 - z2, fits and "" or ": the usual one"))
			end
		end
		for _, g in C.others do
			if fits and g.who[1] == a and g.who[2] == b and g.share > 0 then
				table.insert(list, g)
				sum += g.share
			end
		end
		for _, g in force and list or {} do
			if string.sub(g.id, 1, 4) == "bump" then
				force = false
				return g
			end
		end
		local n = math.random() * sum
		for _, g in list do
			n -= g.share
			if n <= 0 then
				return g
			end
		end
		return C
	end
	function H.start(you, him)
		if not C.on or you == nil or him == nil then
			return false
		end
		H.warm()
		s = { you = you, him = him, t0 = now(), stage = "walk", sent = -10, rows = {}, g = pick(you, him) }
		log(TAG .. "on: " .. s.g.id)
		return true
	end
	function H.stop()
		s = nil
	end

	-- The moment the palms stay together is the third of a second in which the gap between them
	-- changes least, with both arms out. What gap is left then is how far off he was put.
	local function learn(rows, g)
		local best, ea, er, gap = nil, 0, 0, 0
		local up = nil
		local line, last = {}, -1       -- for the log: his palm from yours, through the clip
		for _, q in rows do
			if q.t - last >= 0.2 then
				last = q.t
				table.insert(line, string.format("%.1f:%.2f/%.2f%s", q.t, q.a, q.r, q.out and "" or "-"))
			end
		end
		log(TAG .. "through the clip " .. table.concat(line, " "))
		if g.peak then      -- the moment both arms are furthest out
			local far = 0
			for _, q in rows do
				if q.out and q.far > far then
					best, far, ea, er, gap = 0, q.far, q.a, q.r, q.t
					up = q.z
				end
			end
		end
		for i = 1, g.peak and 0 or #rows do
			local j, sa, sr, n = i, 0, 0, 0
			while j <= #rows and rows[j].t - rows[i].t <= 0.33 and rows[j].out and rows[i].t >= (g == C and C.from or 0.5) and (g ~= C or rows[j].t <= C.to) do
				sa, sr, n = sa + rows[j].a, sr + rows[j].r, n + 1
				j += 1
			end
			if n >= 6 and rows[j - 1].t - rows[i].t >= 0.25 then
				local ma, mr, v = sa / n, sr / n, 0
				for k = i, j - 1 do
					v += (rows[k].a - ma) ^ 2 + (rows[k].r - mr) ^ 2
				end
				v = v / n + (ma * ma + mr * mr) * 0.02       -- (of two still moments, the closer one)
				if best == nil or v < best then
					best, ea, er, gap = v, ma, mr, rows[i].t
				end
			end
		end
		if best == nil then
			log(TAG .. "the palms could not be measured this time (" .. #rows .. " readings)")
			return
		end
		log(TAG .. string.format("palms at %.2f s: off by %.2f m ahead, %.2f m to the right; he stood at %.2f / %.2f", gap, ea, er, g.ahead, g.right))
		if up then
			log(TAG .. string.format("his hand is %.2f m higher", up))
		end
		if g == C then
			return        -- (measured and settled)
		end
		ea, er = ea - g.gap, er
		if math.abs(ea) > 0.9 or math.abs(er) > 0.6 then
			log(TAG .. g.id .. ": too far off to go by")
		elseif g.n < 6 and (math.abs(ea) > 0.04 or math.abs(er) > 0.04) then
			local k = g.n == 0 and 1 or 0.6
			local text = string.format("%.3f|%.3f|%d", g.ahead - ea * k, g.right - er * k, g.n + 1)
			place(g, text)
			log(TAG .. string.format("%s: next time he stands at %.2f / %.2f", g.id, g.ahead, g.right))
			if api.save then
				pcall(api.save, "shake_" .. g.key, text)
			end
			pcall(vise.events.emit, "drug_shake_at", g.id .. "|" .. text)
		end
	end

	-- Every tick: nil while it runs, "done", or "failed" (the caller does it the old way).
	function H.step(ped)
		if s == nil then
			return "failed"
		end
		local t = now()
		s.you = ped or s.you
		local x, y, z = pos(s.you)
		local hx, hy, hz = pos(s.him)
		if x == nil or hx == nil then
			s = nil
			return "failed"
		end
		local dx, dy = hx - x, hy - y
		local d = math.sqrt(dx * dx + dy * dy)
		local g = s.g
		if s.stage == "walk" then
			local loaded = there(g)
			if not loaded and g ~= C and t - s.t0 > 3 and there(C) then
				log(TAG .. g.id .. " did not load: the usual one")
				s.g, g, loaded = C, C, true
			end
			if s.best == nil or d < s.best - 0.05 then
				s.best, s.moved = d, t
			end
			if t >= (s.told or 0) then      -- for the log: how the two come together
				s.told = t + 1
				s.way = (s.way or "") .. string.format(" %.1f", d)
			end
			if d > 6 and d > s.best + 2 then      -- you walked off: nothing more to do
				log(TAG .. "you walked off; apart, each second:" .. s.way)
				s = nil
				return "done"
			end
			if not s.nudged and t - s.t0 > 1.2 and t - s.moved > 1.0 and d > C.near then
				-- he does not come (leaning on something, or busy): out of what he was at, and you step up too
				s.nudged, s.sent = true, -10
				pcall(N, "TASK::CLEAR_PED_TASKS", "h->", s.him)
				if d <= 5 then
					pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", s.you, s.him, 4000, C.stop, C.pace)
				end
				log(TAG .. string.format("he does not come (%.1f m): you step up too", d))
			end
			local close = d <= C.near or (d <= 2.2 and t - s.moved > 0.5)
			if close and loaded then
				pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", s.him, 15000)
				pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", s.you, 1500)
				local fx, fy = fwd(s.you)
				local gx, gy = fwd(s.him)
				if d < 0.05 or fx == nil or gx == nil then
					s = nil
					return "failed"
				end
				s.stage, s.t1 = "slide", t
				s.f0, s.g0, s.d0 = math.atan2(-fx, fy), math.atan2(-gx, gy), { dx, dy }
				-- your heading so that he, C.ahead before you and C.right to the side, is where he already is
				s.f1 = math.atan2(-dx, dy) + math.atan2(g.right, g.ahead)
				return nil
			elseif t - s.t0 > C.wait then
				log(TAG .. string.format("not done: %s, he is %.1f m away; apart, each second:%s", loaded and "loaded" or "the clips did not load", d, s.way))
				s = nil
				return "failed"
			elseif not close and t - s.sent > 1.5 then
				s.sent = t
				pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", s.him, s.you, -1, C.stop, C.pace)
			end
			return nil
		end
		if s.stage == "slide" then
			local k = math.min(1, (t - s.t1) / C.slide)
			k = k * k * (3 - 2 * k)
			local function turned(a, b)
				return a + ((b - a + math.pi) % (2 * math.pi) - math.pi) * k
			end
			local fx, fy = -math.sin(s.f1), math.cos(s.f1)
			local tx, ty = fx * g.ahead + fy * g.right, fy * g.ahead - fx * g.right
			pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", s.you, turned(s.f0, s.f1))
			pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", s.him, turned(s.g0, s.f1 + math.pi))
			pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b->", s.him,
				x + s.d0[1] + (tx - s.d0[1]) * k, y + s.d0[2] + (ty - s.d0[2]) * k, hz, false, false, false)
			local dt, v = t - (s.pt or t), nil      -- how fast you still move
			if s.px and dt > 0 then
				v = math.sqrt((x - s.px) ^ 2 + (y - s.py) ^ 2) / dt
				s.quiet = v < C.still and (s.quiet or 0) + 1 or 0
			end
			s.px, s.py, s.pt = x, y, t
			if t - s.t1 >= C.slide and ((s.quiet or 0) >= 4 or t - s.t1 >= C.slide + C.settle) then
				log(TAG .. string.format("set after %.2f s, you at %.2f m/s", t - s.t1, v or -1))
				local skip = g.total and g.skip or 0
				local ph = skip > 0 and skip / g.total or 0
				local a, b = play(s.you, g.dict, g.you, ph), play(s.him, g.dict, g.him, ph)
				log(TAG .. "clips: yours " .. (a and "played" or "refused") .. ", his " .. (b and "played" or "refused"))
				if not (a and b) then
					s = nil
					return "failed"
				end
				s.stage, s.t2, s.skip = "play", t - skip, skip      -- (the times below are times in the clip)
				s.axes, s.at = { fx, fy }, { x, y }
			end
			return nil
		end
		local e = t - s.t2
		if g ~= C and not s.len and e > s.skip + 0.5 then      -- how long is the clip, and did it start where it was told to?
			local ok, ph = pcall(N, "ENTITY::GET_ENTITY_ANIM_CURRENT_TIME", "h,u32,u32->f32", s.you, g.dict, g.you)
			if ok and type(ph) == "number" and ph > 0.02 and ph < 1 then
				s.len = s.skip > 0 and g.total or e / ph
				log(TAG .. string.format("%s: %.2f through at %.2f s", g.id, ph, e))
				if s.skip > 0 and math.abs(ph * g.total - e) > 0.4 then      -- it began at the start after all
					s.t2, e = s.t2 + e - ph * g.total, ph * g.total
				end
			else
				s.len = 0
				log(TAG .. g.id .. ": no telling how far it is: " .. tostring(ph))
			end
		end
		if e > s.skip + 0.4 and e < (g.len or C.most_len) - 0.4 then
			local ax, ay, az = palm(s.you)
			local bx, by, bz = palm(s.him)
			if ax and bx then
				local fx, fy = s.axes[1], s.axes[2]
				local gx, gy = bx - ax, by - ay
				local reach_you, reach_him = (ax - x) * fx + (ay - y) * fy, -((bx - hx) * fx + (by - hy) * fy)
				if e >= (s.next or 0) then      -- for the log: his body, both palms and both headings in your axes as it began
					s.next = e + 0.2
					local ux, uy = fwd(s.you)
					local vx, vy = fwd(s.him)
					local bx0, by0 = hx - x, hy - y
					s.path = s.path or {}
					table.insert(s.path, string.format("%.1f:b%.2f/%.2f y%.2f/%.2f h%.2f/%.2f mv%.2f/%.2f d%.0f,%.0f", e, bx0 * fx + by0 * fy, bx0 * fy - by0 * fx,
						(ax - x) * fx + (ay - y) * fy, (ax - x) * fy - (ay - y) * fx, -((bx - hx) * fx + (by - hy) * fy), -((bx - hx) * fy - (by - hy) * fx),
						(x - s.at[1]) * fx + (y - s.at[2]) * fy, (x - s.at[1]) * fy - (y - s.at[2]) * fx,
						ux and math.deg(math.atan2(ux * fy - uy * fx, ux * fx + uy * fy)) or 999, vx and math.deg(math.atan2(-vx * fy + vy * fx, -vx * fx - vy * fy)) or 999))
				end
				local out = reach_you > 0.2 and reach_him > 0.2
				if not s.first and (reach_you > 0.14 or reach_him > 0.2) then
					s.first = e
				end
				s.any = s.any or (out and e > (g == C and 1.2 or 0.5))
				s.up = (out or s.up == nil) and e or s.up
				table.insert(s.rows, { t = e, a = gx * fx + gy * fy, r = gx * fy - gy * fx, out = out, far = reach_you + reach_him, z = bz - az })
			end
		end
		if e > s.skip + 1.9 and g.len and not s.any and not s.again and d <= 2.2 then      -- no arm came up: once more from the start
			log(TAG .. "the clips did not show, once more")
			s = { you = s.you, him = s.him, t0 = t, stage = "walk", sent = -10, rows = {}, again = true, g = g }
			return nil
		end
		if e >= (g.len or C.most_len) - 0.15 or (not g.len and s.any and e > s.skip + 1.8 and e - s.up > 0.8) then
			local rows, path = s.rows, s.path or {}
			if s.len and s.len > 1 and s.first and s.skip == 0 and not g.total and s.first > 1.0 then
				local text = string.format("%.2f|%.2f", s.len, s.first - 0.5)
				cut(g, text)
				log(TAG .. g.id .. ": the first arm comes up at " .. string.format("%.1f", s.first) .. " s: from now on it starts just before that")
				if api.save then
					pcall(api.save, "skip_" .. g.id, text)
				end
				pcall(vise.events.emit, "drug_shake_cut", g.id .. "|" .. text)
			end
			s = nil
			for i = 1, #path, 5 do
				log(TAG .. "path " .. table.concat(path, " | ", i, math.min(#path, i + 4)))
			end
			if not g.len then
				log(TAG .. string.format("%s: over after %.1f s", g.id, e))
			end
			pcall(learn, rows, g)
			return "done"
		end
		return nil
	end

	return H
end
