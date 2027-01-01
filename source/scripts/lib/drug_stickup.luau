-- FORK ADDITION (not in sylvester's VICEHUSTLING): now and then a passer-by who walks up to you while you are posted
-- up does not want to buy: he pulls a gun. Stand still and he takes what he came for and some of your cash; put
-- a gun on him and he may back down; hurt him, or shoot, and he fights; walk off and he mostly lets you go.
-- Put him down soon after he robbed you and loot him the game's own way: you get it all back.
-- Used by drug_dropoff.luau (street_step), the odds come from drug_orders.luau (risk_line, "drug_job_rob").
-- The customers the helper plugin makes (texted orders) have the plugin's own stick-ups, as before.
local N = vise.native.call
local TPS = 43
local TAG = "drug_stickup: "
local R = {}

R.CONFIG = {
	on = true,
	-- the chance: CONFIG.post.rob in drug_orders.luau (8 of 100) times who, where and when (lib\drug_risk.luau),
	-- times the area: { police calls of the place (lib\drug_area.luau) from which, factor }
	area = { { 25, 0.3 }, { 18, 0.5 }, { 14, 0.7 }, { 10, 0.8 }, { 7, 1.0 }, { 5, 1.3 }, { 0, 1.1 } },
	most = 15,             -- of 100, never more
	cop = 40,              -- metres: with an officer in view this close he does not try it
	gun = 0x5875B5DC,      -- the Klose K17 (only if he has no gun of his own)
	wait = 5.5,            -- seconds you have, from the gun coming out
	cash = 30, max_cash = 5000,      -- percent of your cash, and at most
	backs_down = 60,       -- of 100: you put a gun on him and he runs
	leave = 9,             -- metres: further off you have walked away from it
	shoots = 25,           -- of 100: and he shoots at you then
	fight = 60,            -- seconds he fights at most
	back = 180,            -- seconds in which you can take it back
	lost = 220,            -- metres: further off he is gone
	reach = 2.3,           -- metres from his body (only where the game's looted mark says nothing: standing there does then)
}
local C = R.CONFIG
local E = nil              -- from setup(): { street, say, cash, hex, ask, save }
local r = nil              -- the one under way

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
local function log(s)
	vise.log(TAG .. s)
end
local function valid(h)
	return type(h) == "string" and #h == 16 and vise.native.handle_valid(h) == true
end
local function armed(h)
	local out = buffer.create(16)
	local ok, has = pcall(N, "WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", h, C.gun, 0, false)
	if ok and yes(has) then
		return C.gun
	end
	return nil
end
-- (the lines of the street voices, named by an unfinished joaat: see lib\drug_voice.luau)
local PULL = { { "threaten_mug", 0x00E91EDA }, { "threaten_mug_hurry_up_money", 0x65B0A1A3 }, { "challenge_threaten", 0x7544FF0B },
	{ "generic_insult_high", 0x5B2027A1 } }
local HURRY = { PULL[2], PULL[1], PULL[3], PULL[4] }
local function speak(h, me, list)
	if R.voices and r ~= nil then      -- (lib\drug_voices.luau, through lib\drug_setup.luau)
		r.voice = r.voice or R.voices.cast(h, r.at_x, r.at_y)
		if R.voices.say(h, me, list, r.voice) then
			r.heard = true
			return "said: " .. tostring(list)
		end
	end
	list = list == "gun" and PULL or list == "hurry" and HURRY or nil
	if list == nil then
		return "nothing"
	end
	for _, l in list do
		if yes(q("AUDIO::DOES_CONTEXT_EXIST_FOR_THIS_PED", "h,u32,b->b", h, l[2], false)) then
			local b = buffer.create(0x60)
			buffer.writeu32(b, 0x10, l[2])
			buffer.writei32(b, 0x18, -1)
			buffer.writeu32(b, 0x1C, 0xF85DD899)
			buffer.writei32(b, 0x24, 4)
			buffer.writei32(b, 0x28, 2)
			buffer.writestring(b, 0x2C, me)
			buffer.writei32(b, 0x3C, 2)
			buffer.writei32(b, 0x40, 2)
			buffer.writeu32(b, 0x44, 0x00010101)
			local ok, took = pcall(N, "AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,sbuf->b", h, b)
			return l[1] .. " " .. tostring(ok and took)
		end
	end
	return "no such line in this voice"
end

-- What the place does to the odds.
function R.area(x, y)
	local ok, A = pcall(require, "drug_area")
	if not ok or type(A) ~= "table" or type(A.at) ~= "function" then
		return 1, "?"
	end
	local name, calls = A.at(x, y)
	for _, a in C.area do
		if calls >= a[1] then
			return a[2], name
		end
	end
	return 1, name
end

function R.setup(e)
	E = e
	local ok, old = pcall(E.load)      -- the script was loaded anew, or the game stopped, before you could get it back
	if ok and type(old) == "string" and old ~= "" then
		R.owed = old
	end
	return R
end

-- Does this one mean to rob you? pct: of 100 (100: for certain).
function R.roll(who, pct, x, y)
	if not C.on or E == nil or r ~= nil or type(pct) ~= "number" or pct <= 0 then
		return nil
	end
	local f, place = R.area(x, y)
	local p = pct >= 100 and 100 or math.min(C.most, pct * f)
	local hit = math.random() * 100 < p
	log(string.format("%s in %s: %.1f of 100, %s", who, place, p, hit and "means to rob you" or "wants to buy"))
	return hit and { asked = false } or nil
end

-- On his way: he gets his gun (out of sight), in time for the game to hand it over.
function R.ready(w, him)
	if not w.rob.asked and valid(him) then
		w.rob.asked = true
		if armed(him) == nil then
			local ok, v = pcall(N, "VISE::_GIVE_ITEM_TO_PED", "h,u32,i32,i32->i32", him, C.gun, 1, 3)
			log("a gun for him: " .. tostring(ok and v or "no: " .. tostring(v)))
		end
	end
end

local TURN = "TASK::TASK_TURN_PED_TO_FACE_ENTITY"
local function draw(h)
	pcall(N, "WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", h, C.gun, false, 0, false, false, 4)
end
local function aim(h, me)
	return pcall(N, "TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY", "h,h,h,f32,f32,i32,i32,u32->", h, me, me, 1.0, 2.5, 0, 0, 0)
end
local function flee(h, me)
	pcall(N, "TASK::TASK_FLEE_PED", "h,h,i32,u64->", h, me, 0, "0x0000000000000000")
end

-- He is with you. True: it is a stick-up now, he is no customer any more. o: { who, name, qty, have }.
function R.start(h, me, o, x, y, z)
	if r ~= nil or not valid(h) or not valid(me) then
		return false
	end
	if armed(h) == nil then
		log(o.who .. " has no gun: he buys after all")
		return false
	end
	local d = E.street.police(x, y, z, true)
	if d ~= nil and d <= C.cop then
		log(string.format("%s sees police %.0f m off: he buys after all", o.who, d))
		return false
	end
	r = { h = h, o = o, t = 0, at = 0, phase = "pull", at_x = x, at_y = y }
	E.street.hold(h)
	pcall(N, "TASK::CLEAR_PED_TASKS", "h->", h)
	pcall(N, TURN, "h,h,i32,f32,f32,f32->", h, me, 700, 0.0, 0.0, 0.0)
	q("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
	draw(h)
	log(o.who .. " pulls a gun: " .. speak(h, me, "gun"))
	if r.heard then
		return true
	end
	E.say(o.who .. " pulls a gun: it's a stick-up! Stand still to give up the stuff, or fight back.")
	return true
end
function R.busy()
	return r ~= nil
end

local function phase(name)
	r.phase, r.at = name, r.t
end
local function over(why, wander)
	log("over: " .. why)
	local h = r.h
	r = nil
	pcall(E.save, "")
	if valid(h) then
		pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
		pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, false)
	end
end
local function fight(me, why)
	log(r.o.who .. " fights: " .. why .. "; " .. speak(r.h, me, "fight"))
	phase("fight")
	pcall(N, "TASK::CLEAR_PED_TASKS", "h->", r.h)
	pcall(N, "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", r.h, me, 0, 16, 0, 0)
end
local function runs(me, why)
	log(r.o.who .. " runs: " .. why .. "; " .. speak(r.h, me, "back"))
	phase("run")
	flee(r.h, me)
end
local function rob(me)
	local o, what = r.o, {}
	local n = math.min(o.qty, math.max(0, o.have or o.qty))
	if n > 0 then
		pcall(vise.events.emit, "drug_give", o.name .. "=-" .. n)
		table.insert(what, n .. " g of " .. o.name)
	end
	local cash = E.cash(me) or 0
	local take = math.min(C.max_cash, math.floor(cash * C.cash / 100))
	if take > 0 then
		pcall(vise.events.emit, "drug_cash_hold", "")
		vise.log(E.ask .. string.format("INV P 7c407083 %d %s 0 %d", take, E.hex(me), cash))
		table.insert(what, "$" .. take)
	end
	r.took = { name = o.name, n = n, cash = take }
	speak(r.h, me, #what == 0 and "empty" or "took")
	if #what == 0 then
		E.say(o.who .. " found nothing on you.")
	else
		pcall(E.save, o.name .. "=" .. n .. "|" .. take)
		E.say(o.who .. " got away with " .. table.concat(what, " and ") .. ".")
	end
	log(o.who .. " took " .. (#what > 0 and table.concat(what, " and ") or "nothing"))
	phase("gone")
	flee(r.h, me)
end
local function give_back(t)
	if t.n > 0 then
		pcall(vise.events.emit, "drug_give", t.name .. "=" .. t.n)
	end
	if t.cash > 0 then
		pcall(vise.events.emit, "drug_aside", tostring(t.cash))
	end
end

-- The game's mark that he has been looted: true, false, or nil (it does not say).
local function looted(h)
	local ok, v = pcall(N, "ENTITY::_IS_ENTITY_FULLY_LOOTED", "h,b->b", h, false)
	if ok and (v == true or v == false) then
		return v
	end
	return nil
end

-- Every tick of the script.
function R.step(me)
	if R.owed ~= nil then
		R.wait = (R.wait or 0) + 1
		if R.wait > 8 * TPS then
			local name, n, cash = string.match(R.owed, "^(.-)=(%d+)|(%d+)$")
			R.owed = nil
			pcall(E.save, "")
			if name then
				log("what was taken before the script stopped comes back")
				give_back({ name = name, n = tonumber(n), cash = tonumber(cash) })
			end
		end
	end
	if r == nil then
		return
	end
	r.t += 1
	if r.t % 5 ~= 0 then
		return
	end
	local h, s = r.h, (r.t - r.at) / TPS
	if not valid(h) or not valid(me) then
		return over("he is gone")
	end
	local x, y, z = E.street.at(h)
	local px, py, pz = E.street.at(me)
	if x == nil or px == nil then
		return over("he is gone")
	end
	local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
	local down = yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", h))
	if yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", me)) then
		return over("you are dead")
	end
	if r.phase == "gone" then
		local got = looted(h)
		if r.mark == nil then
			r.mark = got == false          -- (read while he runs: up already = it cannot tell)
		elseif got == nil then
			r.mark = false
		end
		local some = r.took.n > 0 or r.took.cash > 0
		if r.mark and got and d <= 15 then
			if some then
				give_back(r.took)
				E.say("You took back what you carried.")
			end
			return over("you looted him")
		elseif down or (s > 2 and yes(q("PED::IS_PED_RAGDOLL", "h->b", h)) and d < C.reach) then
			if down and some and not r.told then
				r.told = true
				E.say("Down. Loot him (dead or knocked out) to take your drugs back.")
			end
			if not r.mark and d <= C.reach and E.street.on_foot(me) and some then
				give_back(r.took)
				E.say("You took back what you carried.")
				return over("you took it back")
			end
		elseif d > C.lost then
			return over("he got away")
		end
		if s > C.back then
			return over("too late to get it back")
		end
		return
	end
	if down then
		return over("he is dead, he got nothing")
	end
	if r.phase == "run" then
		if s > 15 or d > 60 then
			over("he ran")
		end
		return
	elseif r.phase == "fight" then
		if s > C.fight or d > 90 then
			runs(me, "enough of it")
		end
		return
	end
	-- "pull": his gun is out and on you
	local hurt = yes(q("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, me, true, true))
	if hurt or yes(q("PED::IS_PED_SHOOTING", "h->b", me)) then
		return fight(me, hurt and "you hurt him" or "you fired")
	end
	if yes(q("PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY", "i32,h->b", 0, h)) then
		if math.random(100) <= C.backs_down then
			E.say(r.o.who .. " backs down and runs.")
			return runs(me, "you put a gun on him")
		end
		return fight(me, "you put a gun on him")
	end
	if d > C.leave or not E.street.on_foot(me) then
		if math.random(100) <= C.shoots then
			return fight(me, "you walked off")
		end
		E.say(r.o.who .. " lets you go.")
		return runs(me, "you walked off")
	end
	if not r.aims and s >= 0.7 then
		r.aims = true
		local ok, e = aim(h, me)
		if not ok then
			log("aiming: " .. tostring(e))
		end
	elseif not r.seen and s >= 2.4 then
		r.seen = true
		log("he aims at you: " .. tostring(q("PED::_IS_PED_AIMING", "h->b", h)) .. string.format(", %.1f m off; ", d) .. speak(h, me, "hurry"))
	elseif s >= C.wait then
		rob(me)
	end
end

function R.stop()          -- the script unloads
	if r ~= nil then
		local h = r.h
		if valid(h) then
			pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
			if r.phase == "pull" then
				pcall(N, "TASK::CLEAR_PED_TASKS", "h->", h)
			end
		end
		r = nil          -- (what he took stays noted, and comes back on the next load)
	end
end

return R
