-- drug_locals.luau (FORK CHANGE; for drug_orders.luau): the people who are normally in an area.
-- A customer who texts or calls is made at his spot by the helper plugin. Until now his looks came from a
-- fixed list by drug and name, wherever the spot was. Now they come from the game's own crowd:
--   1. while you walk and drive about, the ordinary people around you are noted, by place of the map
--      (lib\drug_area.luau) and man / woman, and kept from one game to the next;
--   2. an order at a place takes one of the people seen there, the same one each time for that name;
--   3. with nobody noted there, the spot itself is asked just before he is made (people walk there by then);
--   4. with nobody there either, the old list.
-- Never noted: officers, staff and guards (a faction or a work group), the dead, animals, drivers, your
-- partner, the story's characters, and people a script or a mission made.
local N = vise.native.call
local L = {}
L.CONFIG = {
	on = true,             -- false: the old list, always
	keep = 8,              -- so many men and so many women a place
	every = 12,            -- ticks between two looks around you (one look asks the game once)
	near = 150,            -- metres from the spot at which it is asked itself
	save = 60,             -- seconds between two saves, at least
}
local C = L.CONFIG
local GANG = 0x15EC0179                                    -- a faction, but they do stand on their corners
local WORK = { [0x6B0618A6] = true, [0xA49E591C] = true, [0x1C02219E] = true, [0xB85C6736] = true }   -- staff, police, builders, guards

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
local function u32(v)
	return type(v) == "number" and bit32.band(v, 0xFFFFFFFF) or 0
end

local AREA, STORY = nil, nil
local seen = {}          -- place -> { m = { model, ... }, f = { ... } }
local who_is = {}        -- "place/name" -> model (this game)
local RING = {}
for k, r in { 7, 18, 32, 50, 70 } do
	local n = ({ 4, 6, 8, 8, 8 })[k]
	for i = 1, n do
		local a = (i + k * 0.5) / n * 2 * math.pi
		table.insert(RING, { math.sin(a) * r, math.cos(a) * r, 5 + r * 0.15 })
	end
end
local turn, news, saved, api = 0, false, 0, nil

-- api: { get, set, log, tps }
function L.init(a)
	api = a
	local ok, m = pcall(require, "drug_area")
	AREA = ok and type(m) == "table" and type(m.at) == "function" and m or nil
	ok, m = pcall(require, "contractor_story")
	STORY = ok and type(m) == "table" and type(m.name) == "function" and m or nil
	local okg, text = pcall(a.get, "locals")
	local n, p = 0, 0
	if okg and type(text) == "string" then
		for place, men, women in string.gmatch(text, "([^=;]+)=([%x,]*)/([%x,]*)") do
			local e = { m = {}, f = {} }
			for k, list in { m = men, f = women } do
				for h in string.gmatch(list, "%x+") do
					if #h == 16 and #e[k] < C.keep then
						table.insert(e[k], h)
						n += 1
					end
				end
			end
			seen[place] = e
			p += 1
		end
	end
	a.log("locals: " .. n .. " kinds of people known at " .. p .. " places" .. (AREA and "" or " (no lib\\drug_area.luau: off)")
		.. (STORY and "" or " (no list of the story's characters: off)"))
end
local function ready()
	return C.on and api ~= nil and AREA ~= nil and STORY ~= nil      -- (without the story list nobody is noted)
end

local function save()
	local parts = {}
	for place, e in seen do
		table.insert(parts, place .. "=" .. table.concat(e.m, ",") .. "/" .. table.concat(e.f, ","))
	end
	table.sort(parts)
	pcall(api.set, "locals", table.concat(parts, ";"))
	news = false
end

local function model_of(h)
	local m = q("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	if m == nil then
		return nil
	end
	m = string.lower((string.gsub(tostring(m), "^0[xX]", "")))
	if #m > 16 or string.find(m, "%X") or string.find(m, "^0*$") then
		return nil
	end
	return string.rep("0", 16 - #m) .. m
end

-- The person nearest to a point, when an ordinary one: model, "m" or "f".
local function person(x, y, z, r, me)
	local out = buffer.create(16)
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, r, true, true, out, false, true, true, true)
	local h = buffer.tostring(out)
	if not ok or not yes(found) or h == me or vise.native.handle_valid(h) ~= true then
		return nil
	end
	if q("PED::IS_PED_HUMAN", "h->b", h) == false or q("PED::_IS_PED_A_COP", "h->b", h) ~= false
		or q("ENTITY::IS_ENTITY_DEAD", "h->b", h) ~= false or q("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h) ~= false
		or q("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false) ~= false then
		return nil
	end
	local fac = u32(q("ENTITY::_GET_ENTITY_FACTION", "h->u32", h))
	if (fac ~= 0 and fac ~= GANG) or WORK[u32(q("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h))] then
		return nil
	end
	local okn, name = pcall(STORY.name, h)
	if not okn or name ~= nil or h == q("PLAYER::_GET_PARTNER_PED", "->h") then
		return nil
	end
	local male = q("PED::IS_PED_MALE", "h->b", h)
	local model = model_of(h)
	if model == nil or male == nil then
		return nil
	end
	return model, yes(male) and "m" or "f"
end

local function note(place, model, sex)
	local e = seen[place]
	if e == nil then
		e = { m = {}, f = {} }
		seen[place] = e
	end
	if table.find(e[sex], model) then
		return
	end
	table.insert(e[sex], model)
	if #e[sex] > C.keep then
		table.remove(e[sex], 1)
	end
	news = true
end

-- Every tick, with where you are.
function L.step(tick, me, px, py, pz)
	if not ready() then
		return
	end
	if tick % C.every == 5 and type(me) == "string" then
		turn = turn % #RING + 1
		local p = RING[turn]
		local model, sex = person(px + p[1], py + p[2], pz, p[3], me)
		if model then
			note(AREA.at(px + p[1], py + p[2]), model, sex)
		end
	elseif news and tick - saved > C.save * api.tps then
		saved = tick
		save()
	end
end

local function pick(list, who)
	local h = 7
	for i = 1, #who do
		h = (h * 31 + string.byte(who, i)) % 100003
	end
	return list[h % #list + 1]
end

-- Who comes to x, y under this name; nil: nobody known there (yet).
function L.model(who, girl, x, y)
	if not ready() then
		return nil
	end
	local place = AREA.at(x, y)
	local key, sex = place .. "/" .. who, girl and "f" or "m"
	if who_is[key] == nil then
		local e = seen[place]
		if e == nil or #e[sex] == 0 then
			return nil, place
		end
		who_is[key] = pick(e[sex], who)
	end
	return who_is[key], place
end

-- All the men and women known at a place (for a set-up's crew: drug_orders.luau, lib\drug_setup.luau).
function L.all(x, y)
	local e = ready() and seen[(AREA.at(x, y))] or nil
	return e and e.m or {}, e and e.f or {}
end

-- The same, but the spot itself is asked first (you are near: its people are there).
function L.live(who, girl, x, y, z, me)
	if not ready() then
		return nil
	end
	local place = AREA.at(x, y)
	for _, p in { { 0, 0, 20 }, { 30, 0, 14 }, { -30, 0, 14 }, { 0, 30, 14 }, { 0, -30, 14 } } do
		local model, sex = person(x + p[1], y + p[2], z, p[3], me)
		if model then
			note(place, model, sex)
		end
	end
	return L.model(who, girl, x, y)
end

return L
