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
		hand = 0xb35aba83, knuckle = 0xf60d682c,
	}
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
	local function play(h, clip)
		local p = buffer.create(0x90)        -- (as lib\drug_pack.luau's play)
		buffer.writeu32(p, 0x08, C.dict)
		buffer.writeu32(p, 0x0C, clip)
		buffer.writef32(p, 0x14, 1.0)
		buffer.writef32(p, 0x18, 1.0)
		buffer.writef32(p, 0x20, 0.25)
		buffer.writef32(p, 0x24, 0.3)
		buffer.writei32(p, 0x28, -1)
		buffer.writeu32(p, 0x38, 0)
		return (pcall(N, "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", h, p))
	end
	function H.warm()
		if C.on then
			pcall(N, "STREAMING::REQUEST_ANIM_DICT", "u32->", C.dict)
		end
	end
	function H.start(you, him)
		if not C.on or you == nil or him == nil then
			return false
		end
		H.warm()
		s = { you = you, him = him, t0 = now(), stage = "walk", sent = -10, rows = {} }
		log(TAG .. "on")
		return true
	end
	function H.stop()
		s = nil
	end

	-- The moment the palms stay together is the third of a second in which the gap between them
	-- changes least, with both arms out. What gap is left then is how far off he was put.
	local function learn(rows)
		local best, ea, er, gap = nil, 0, 0, 0
		local line, last = {}, -1       -- for the log: his palm from yours, through the clip
		for _, q in rows do
			if q.t - last >= 0.2 then
				last = q.t
				table.insert(line, string.format("%.1f:%.2f/%.2f%s", q.t, q.a, q.r, q.out and "" or "-"))
			end
		end
		log(TAG .. "through the clip " .. table.concat(line, " "))
		for i = 1, #rows do
			local j, sa, sr, n = i, 0, 0, 0
			while j <= #rows and rows[j].t - rows[i].t <= 0.33 and rows[j].out and rows[i].t >= C.from and rows[j].t <= C.to do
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
		log(TAG .. string.format("palms at %.2f s: off by %.2f m ahead, %.2f m to the right; he stood at %.2f / %.2f", gap, ea, er, C.ahead, C.right))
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
		if s.stage == "walk" then
			local ok, there = pcall(N, "STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", C.dict)
			local loaded = ok and there == true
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
				s.f1 = math.atan2(-dx, dy) + math.atan2(C.right, C.ahead)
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
			local tx, ty = fx * C.ahead + fy * C.right, fy * C.ahead - fx * C.right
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
				local a, b = play(s.you, C.you), play(s.him, C.him)
				log(TAG .. "clips: yours " .. (a and "played" or "refused") .. ", his " .. (b and "played" or "refused"))
				if not (a and b) then
					s = nil
					return "failed"
				end
				s.stage, s.t2 = "play", t
				s.axes, s.at = { fx, fy }, { x, y }
			end
			return nil
		end
		local e = t - s.t2
		if e > 0.4 and e < C.len - 0.4 then
			local ax, ay = palm(s.you)
			local bx, by = palm(s.him)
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
				s.any = s.any or (out and e > 1.2)
				table.insert(s.rows, { t = e, a = gx * fx + gy * fy, r = gx * fy - gy * fx, out = out })
			end
		end
		if e > 1.9 and not s.any and not s.again and d <= 2.2 then      -- no arm came up: once more from the start
			log(TAG .. "the clips did not show, once more")
			s = { you = s.you, him = s.him, t0 = t, stage = "walk", sent = -10, rows = {}, again = true }
			return nil
		end
		if e >= C.len - 0.15 then
			local rows, path = s.rows, s.path or {}
			s = nil
			for i = 1, #path, 5 do
				log(TAG .. "path " .. table.concat(path, " | ", i, math.min(#path, i + 4)))
			end
			pcall(learn, rows)
			return "done"
		end
		return nil
	end

	return H
end
