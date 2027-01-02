-- FORK ADDITION (not in sylvester's VICEHUSTLING): the real people and the real police around you.
-- Used by drug_orders.luau (posted up: who of the passers-by comes over), drug_dropoff.luau (he
-- walks to you; the lock-on "Sell" prompt on him) and drug_dealer.luau (did an officer see the sale).
-- Nobody is made here: everyone is the game's own, and is let go again afterwards.
local N = vise.native.call
local TPS = 43
local S = {}

S.CONFIG = {
	-- customers
	reach = 32,            -- metres: a passer-by this close may come over ...
	least = 5,             -- ... but not one already standing next to you
	want = 45,             -- of 100 people asked, how many want something
	again = 600,           -- seconds before the same person is asked again
	remember = 7,          -- seconds someone seen counts as still being around
	pace = { { 2, 1.6 }, { 5, 1.0 }, { 9, 0.7 }, { 999, 0.5 } },   -- up to so many people around: the usual wait times this
	shy = 28,              -- metres: with an officer in sight this close nobody comes over
	stop = 2.0,            -- metres from you he stops
	walk = 1.0,            -- 1 = a walk
	grace = 5,             -- seconds after the hand-over in which he takes no notice of you and goes back to his own things
	-- the police at a sale
	foot = 20,             -- metres: an officer on foot this close who looks your way saw it
	car_near = 14,         -- metres: a police car this close with you in view saw it
	car_far = 40,          -- metres: one further off only got curious (heat, no star)
	-- an ordinary person who could have seen a sale (and may call the police: how likely is the heat's)
	stander = 30,          -- metres
	party = 4,             -- metres: who is this close at the start is part of the deal, not a witness
}
local C = S.CONFIG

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
local function at(h)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
		return x, y, z
	end
	return nil
end
S.at = at

local ok_eye, EYE = pcall(require, "drug_unseen")
local function clear(ax, ay, az, bx, by, bz)       -- no wall between two points (heads: 0.6 over the middle)
	if not ok_eye or type(EYE) ~= "table" or type(EYE.walled) ~= "function" then
		return true
	end
	return not EYE.walled(ax, ay, az + 0.6, bx, by, bz + 0.6, N)
end

function S.me()
	local h = q("PLAYER::PLAYER_PED_ID", "->h")
	return valid(h) and h or nil
end
function S.on_foot(h)
	return not yes(q("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false))
end
function S.model(h)
	local m = q("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	m = m ~= nil and string.lower((string.gsub(tostring(m), "^0[xX]", ""))) or ""
	return string.rep("0", math.max(0, 16 - #m)) .. m
end
function S.hex(h)
	return (string.gsub(h, ".", function(c) return string.format("%02x", string.byte(c)) end))
end
function S.unhex(t)
	if type(t) ~= "string" or #t ~= 32 then
		return nil
	end
	local h = string.gsub(t, "%x%x", function(p) return string.char(tonumber(p, 16)) end)
	return valid(h) and h or nil
end

-- ---- Who is around ----------------------------------------------------------------------
-- The game only tells "the person nearest to a point", so a few points round you are asked at a
-- time, and who was found is remembered for a few seconds. An officer in a car is found the same
-- way, as a person. Do NOT ask VEHICLE::GET_CLOSEST_VEHICLE here: with the flags that let police
-- cars through (71, 127) it read from an empty record and froze the game (2026-12-26, 0x4AAD563).
local people = {}                  -- handle -> { t, cop, human }
local turn = 0
local RING = {}
for k, r in { 5, 13, 22, 30 } do
	local n = ({ 4, 6, 8, 8 })[k]
	for i = 1, n do
		local a = (i + k * 0.5) / n * 2 * math.pi
		table.insert(RING, { math.sin(a) * r, math.cos(a) * r, k == 1 and 5 or 8 })
	end
end
table.insert(RING, { 0, 0, 8 })
-- (asked in a spread order, so that a part of a round already looks everywhere)
local ORDER = {}
for i = 0, #RING - 1 do
	table.insert(ORDER, i * 10 % #RING + 1)
end
S.round = #RING

local function probe(me, px, py, pz, now)
	turn = turn % #RING + 1
	local p = RING[ORDER[turn]]
	local x, y = px + p[1], py + p[2]
	local out = buffer.create(16)
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, pz, p[3], true, true, out, false, true, true, true)
	local h = buffer.tostring(out)
	if ok and yes(found) and h ~= me and valid(h) then
		local e = people[h]
		if e == nil then
			e = { cop = yes(q("PED::_IS_PED_A_COP", "h->b", h)), human = q("PED::IS_PED_HUMAN", "h->b", h) ~= false }
			people[h] = e
		end
		e.t = now
	end
end
-- now: the script's tick; n: how many points to ask this time.
function S.scan(me, px, py, pz, now, n)
	for _ = 1, n or 2 do
		probe(me, px, py, pz, now)
	end
	for h, e in people do
		if now - e.t > C.remember * TPS or now < e.t then
			people[h] = nil
		end
	end
end
function S.clear()
	people = {}
end
function S.people()      -- handle -> { t, cop, human } (for lib\drug_driveup.luau)
	return people
end

local function dead(h)
	return yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", h))
end

-- How many ordinary people are around you.
function S.crowd(px, py)
	local n = 0
	for h, e in people do
		if e.human and not e.cop and valid(h) then
			local x, y = at(h)
			if x and (x - px) ^ 2 + (y - py) ^ 2 <= C.reach ^ 2 then
				n += 1
			end
		end
	end
	return n
end
function S.pace(n)
	for _, p in C.pace do
		if n <= p[1] then
			return p[2]
		end
	end
	return 1
end

-- ---- The police -------------------------------------------------------------------------
-- Does he look your way? `wide`: how far round (the cosine), -1 = all round.
local function faces(h, x, y, px, py, wide)
	local ok, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h)
	if not ok or type(fx) ~= "number" or type(fy) ~= "number" then
		return true
	end
	local dx, dy = px - x, py - y
	local d = math.sqrt(dx * dx + dy * dy)
	return d < 1 or (dx * fx + dy * fy) / d >= wide
end
-- The nearest officer with you in view: metres, "foot" or "car"; or nil.
-- `any`: whichever way he looks (is there police about at all).
function S.police(px, py, pz, any)
	local best, kind = nil, nil
	for h, e in people do
		if e.cop and valid(h) and not dead(h) then
			local x, y, z = at(h)
			local d = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			if d and d <= C.car_far and math.abs(z - pz) < 8 and (best == nil or d < best) then
				local foot = S.on_foot(h)      -- in a car he sees further round
				if (any or faces(h, x, y, px, py, foot and 0.1 or -0.35)) and clear(x, y, z, px, py, pz) then
					best, kind = d, foot and "foot" or "car"
				end
			end
		end
	end
	return best, kind
end
-- For a sale: "saw" (a star), "curious" (more heat) or nil; and metres, on foot or in a car.
function S.witness(px, py, pz)
	local d, kind = S.police(px, py, pz, false)
	if d == nil then
		return nil
	elseif kind == "foot" and d <= C.foot or kind == "car" and d <= C.car_near then
		return "saw", d, kind
	end
	return "curious", d, kind
end

-- Who stands with you when it changes hands: the customer, whoever sits in your car. Added to `list`.
function S.party(px, py, list)
	for h in people do
		if not list[h] and valid(h) then
			local x, y = at(h)
			if x and (x - px) ^ 2 + (y - py) ^ 2 <= C.party ^ 2 then
				list[h] = true
			end
		end
	end
end
-- An ordinary person with you in view, not one of `list` and not your partner: metres, or nil.
function S.stander(px, py, pz, list)
	local best, mate = nil, q("PLAYER::_GET_PARTNER_PED", "->h")
	for h, e in people do
		if e.human and not e.cop and not list[h] and h ~= mate and valid(h) and not dead(h) then
			local x, y, z = at(h)
			local d = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			if d and d <= C.stander and math.abs(z - pz) < 8 and (best == nil or d < best)
				and faces(h, x, y, px, py, S.on_foot(h) and 0 or -0.35) and clear(x, y, z, px, py, pz) then
				best = d
			end
		end
	end
	return best
end

-- ---- Who comes over ---------------------------------------------------------------------
local asked = {}         -- handle -> the tick
local function calm_and_well(h, me)
	return not dead(h) and S.on_foot(h) and not yes(q("PED::IS_PED_FLEEING", "h->b", h)) and not yes(q("PED::IS_PED_RAGDOLL", "h->b", h))
		and not yes(q("PED::IS_PED_IN_COMBAT", "h,h->b", h, me))
end
S.well = calm_and_well
-- Which building he is in: 0 = outdoors, nil = the game does not say.
function S.inside(h)
	local i = q("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", h)
	return type(i) == "number" and i or nil
end
-- One of the people around is asked. Gives { h, x, y, z, d, male, model } when they want
-- something; false when they said no; nil when there was nobody (left) to ask.
function S.pick(me, px, py, pz, now)
	local rel = q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", me)
	local list, room = {}, S.inside(me)
	for h, t in asked do
		if now - t > C.again * TPS or now < t then
			asked[h] = nil
		end
	end
	for h, e in people do
		if e.human and not e.cop and asked[h] == nil and valid(h) then
			local x, y, z = at(h)
			local d = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			if d and d >= C.least and d <= C.reach and math.abs(z - pz) < 3 then
				table.insert(list, { h = h, x = x, y = y, z = z, d = d })
			end
		end
	end
	while #list > 0 do
		local e = table.remove(list, math.random(#list))
		local r = q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", e.h)
		if q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", e.h) == false and (rel == nil or r ~= rel) and calm_and_well(e.h, me)
			and S.inside(e.h) == room      -- (behind a door that may be locked he could not get to you)
			and clear(e.x, e.y, e.z, px, py, pz) then
			asked[e.h] = now
			if math.random(100) > C.want then
				return false
			end
			e.male = yes(q("PED::IS_PED_MALE", "h->b", e.h))
			e.model = S.model(e.h)
			return e
		end
	end
	return nil
end

-- ---- Leading him ------------------------------------------------------------------------
function S.hold(h)         -- he is a customer: small things around him do not send him off
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
function S.come(h, me)
	return pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", h, me, -1, C.stop, C.walk)
end
function S.stand(h)
	pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
end
-- And goes his own way again. For C.grace seconds he still takes no notice of you: people used to turn on you at
-- once, for standing too close to them. Not when you hurt him, aim at him or shoot: then he may react right away.
local easy = {}          -- handle -> { t = ticks left, x, y }
local function let_go(h)
	if valid(h) then
		pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
	end
end
function S.release(h, now)
	if valid(h) then
		pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, false)
		pcall(N, "TASK::CLEAR_PED_TASKS", "h->", h)
		if now or C.grace <= 0 then
			easy[h] = nil
			let_go(h)
		else
			local x, y = at(h)
			easy[h] = { t = C.grace * TPS, x = x, y = y }
		end
	end
end
function S.ease_step()      -- every tick
	if next(easy) == nil then
		return
	end
	pcall(N, "EVENT::SUPPRESS_AGITATION_EVENTS_NEXT_FRAME", "->")      -- nobody minds you standing close or looking
	local me = S.me()
	for h, e in easy do
		e.t -= 1
		local why = nil
		if not valid(h) then
			easy[h] = nil
		elseif e.t <= 0 then
			why = "over"
		elseif not e.sent and e.t <= (C.grace - 1.5) * TPS then      -- still standing there: off he goes
			e.sent = true
			local x, y = at(h)
			if x and e.x and (x - e.x) ^ 2 + (y - e.y) ^ 2 < 0.5 ^ 2 then
				local ok = pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)
				vise.log("drug_street: he still stood there: sent on his way (" .. tostring(ok) .. ")")
			end
		elseif e.t % 5 == 0 and me ~= nil and (yes(q("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, me, true, true))
			or yes(q("PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY", "i32,h->b", 0, h)) or yes(q("PED::IS_PED_SHOOTING", "h->b", me))) then
			why = "cut short, you threatened him or fired"
		end
		if why then
			easy[h] = nil
			let_go(h)
			local x, y = at(h)
			if x and e.x and not e.sent and (x - e.x) ^ 2 + (y - e.y) ^ 2 < 0.5 ^ 2 and me ~= nil and not yes(q("PED::IS_PED_IN_COMBAT", "h,h->b", h, me))
				and not yes(q("PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY", "i32,h->b", 0, h)) then
				pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)      -- (he stood there for good)
			end
			vise.log(string.format("drug_street: grace time %s: he went %.1f m, fighting you: %s", why,
				x and e.x and math.sqrt((x - e.x) ^ 2 + (y - e.y) ^ 2) or -1, tostring(me ~= nil and yes(q("PED::IS_PED_IN_COMBAT", "h,h->b", h, me)))))
		end
	end
end
function S.ease_off()      -- the script unloads
	for h in easy do
		let_go(h)
	end
	easy = {}
end

-- ---- "Sell" while you are locked on to him ------------------------------------------------
-- The same lock-on kind of prompt as drug_orders.luau's "Offer a sample" (the helper plugin's own
-- "Sell" only goes on a customer it made).
local sp = { id = nil, show = nil, bad = 0, t = 0 }
local function U(name, sig, ...)
	return pcall(N, "HUD::_UI_PROMPT_" .. name, sig, ...)
end
local function prompt(show)
	if sp.id ~= nil then
		local ok, there = U("IS_VALID", "i32->b", sp.id)
		if not (ok and there == true) then
			sp.id, sp.show = nil, nil
		else
			if sp.show ~= show then
				U("SET_VISIBLE", "i32,b->", sp.id, show)
				U("SET_ENABLED", "i32,b->", sp.id, show)
				sp.show = show
			end
			return
		end
	end
	if not show or sp.bad > 2 then
		return
	end
	local label, words = vise.joaat("INTERACT_GREET"), buffer.create(16)
	buffer.writestring(words, 0, "Sell")
	local okl, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", label, words)
	local ok, id = U("REGISTER_BEGIN", "->i32")
	if okl and set == true and ok and type(id) == "number" and id ~= 0 then
		U("SET_CONTROL_ACTION", "i32,u32->i32", id, 0x09A92B8B)     -- input_interact_lockon_y
		pcall(N, "HUD::UI_PROMPT_SET_TEXT", "i32,u32->", id, label)
		U("SET_STANDARD_MODE", "i32,i32->", id, 1)
		for _, a in { 14, 17, 18 } do
			U("SET_ATTRIBUTE", "i32,i32,b->", id, a, true)
		end
		U("SET_VISIBLE", "i32,b->", id, true)
		U("SET_ENABLED", "i32,b->", id, true)
		U("END_REGISTRATION", "i32->", id)
		sp.id, sp.show, sp.bad = id, true, 0
		vise.log("drug_street: sell prompt " .. id .. " made")
	else
		sp.bad += 1
		vise.log("drug_street: no sell prompt (" .. tostring(set) .. ", " .. tostring(id) .. ")")
	end
	pcall(N, "VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
end
-- Every tick while he is with you: true when you are locked on to him and pressed it.
function S.sell(h, can)
	sp.t += 1
	if sp.t % 5 == 1 or not can then
		local on = false
		if can then
			local out = buffer.create(16)
			local ok, found = pcall(N, "PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,i32,b->b", 0, out, 0, true)
			on = ok and yes(found) and buffer.tostring(out) == h
		end
		sp.on = on
		if on or sp.show then
			prompt(on)
		end
	end
	if not sp.on or sp.id == nil then
		return false
	end
	local ok, hit = U("IS_JUST_PRESSED", "i32->b", sp.id)
	return ok and hit == true
end
function S.sell_off()
	sp.on = false
	if sp.show then
		prompt(false)
	end
end

return S
