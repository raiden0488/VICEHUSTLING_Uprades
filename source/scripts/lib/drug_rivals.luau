-- drug_rivals.luau (FORK CHANGE; for drug_orders.luau): what the rival dealers of a set-up carry.
-- A small random amount, of the drugs that are common in the area. When a phone order turns out to be a rival gang's trap, the people standing at the spot are noted.
-- Loot one of them the game's own way (dead or knocked out): what he had goes into the stash you carry, as plain
-- numbers of the mod (event "drug_give"); no item of the game is involved. The sign is the game's "fully looted"
-- mark, as with the undercover officer of drug_dropoff.luau. Only where that mark says nothing (an error, or it
-- was up while he was alive) standing by the body for a second does instead.
-- R.areas: weights by area. From player guides (what each gang hideout holds, and the drugs in hidden packages),
-- looked up 2026-12-31; the game's files hold no such list. Crystal in Port Gellhorn is set higher by hand; Crack
-- is a guess everywhere (the game has no such item).
local N = vise.native.call
local R = {}
R.CONFIG = {
	on = true,
	has = 75,              -- of 100 rivals, how many carry something (one of them always does)
	second = 35,           -- of 100 of those, how many carry a second kind (half as much of it)
	reach = 1.7,           -- metres from the body (only without the mark)
	hold = 1.0,            -- seconds beside it (the same)
	far = 15,              -- metres: looted further off than this was not you
	spot = 4.5,            -- metres round the order's spot: who stands there when it starts is one of them
	minutes = 5,           -- that long after the start the bodies can be searched
}
local C = R.CONFIG

-- least and most on one of them: grams (Purple Drank: deuces, THC Vapes: vapes)
R.size = {
	Weed = { 14, 60 }, Cocaine = { 5, 20 }, Acid = { 5, 25 }, Crystal = { 8, 35 }, MDMA = { 5, 20 }, Shrooms = { 10, 45 },
	Percocets = { 8, 35 }, ["Purple Drank"] = { 1, 4 }, ["THC Vapes"] = { 3, 12 }, Steroids = { 5, 20 }, Crack = { 5, 18 },
}

local gell = { Percocets = 5, Crystal = 4, Weed = 3, ["Purple Drank"] = 1, Shrooms = 1 }
local swampy = { Shrooms = 5, Weed = 2, Crystal = 1 }
local bikers = { Crystal = 5, Weed = 3, Cocaine = 2, Percocets = 2, Shrooms = 1 }
local hamlet = { Crystal = 4, ["Purple Drank"] = 4, Weed = 4, Percocets = 1, ["THC Vapes"] = 1 }
local keys = { Weed = 5, Cocaine = 3, Shrooms = 1, Crystal = 1, MDMA = 1 }
local gloriana = { Cocaine = 4, Weed = 2, ["Purple Drank"] = 1, Acid = 1 }
local west = { Cocaine = 5, Weed = 3, Percocets = 2, Acid = 1 }
local grass = { Cocaine = 5, Weed = 3, Shrooms = 1, Crystal = 1 }
local north = { Weed = 5, Cocaine = 3, Shrooms = 2, Percocets = 1, Acid = 1 }
local beach = { MDMA = 5, Cocaine = 4, ["Purple Drank"] = 2, Weed = 2, Steroids = 2 }
local capri = { Weed = 4, ["Purple Drank"] = 1, Percocets = 1, Steroids = 1, Cocaine = 1 }
local perle = { Cocaine = 5, Weed = 3, ["Purple Drank"] = 3, Crack = 2, Crystal = 1 }
local rich = { Cocaine = 5, MDMA = 2, ["THC Vapes"] = 1 }
local cuba = { Cocaine = 5, Weed = 1 }
R.city = { ["Purple Drank"] = 4, Weed = 4, Cocaine = 3, Crystal = 1, Percocets = 1 }      -- the rest of Vice City
R.rich = rich            -- places of 25 calls and more in drug_area.luau
R.areas = {
	["Port Gellhorn"] = gell, Gellhorn = gell, ["Draper Island"] = gell, ["Gellhorn International Raceway"] = gell,
	["Kelly County"] = gell, ["South Kelly County"] = gell, ["Leonida State Prison"] = gell, Sandbars = gell,
	["Crude Islands"] = gell, ["Wild Hog Point"] = gell, ["Zephyr Islands"] = gell,
	Frogswater = swampy,
	Ambrosia = bikers, ["Emerald Springs"] = bikers, Belville = bikers, ["Leonard County"] = bikers,
	["South Leonard County"] = bikers, ["North Kelly County"] = bikers, ["Thrillbilly Mud Club"] = bikers,
	Hamlet = hamlet, ["Boone Speedway"] = hamlet, ["South Vice Dale County"] = hamlet, ["Tortoise Head Power Plant"] = hamlet,
	["Key Lento"] = keys, ["Shoeless Keys"] = keys, ["Corsair Key"] = keys, ["Maroon Key"] = keys, ["Abismo Key"] = keys,
	["Permit Keys"] = keys, ["Riquezas Keys"] = keys, Southwind = keys, ["Mile Zero Air Station"] = keys,
	["Gloriana Key"] = gloriana, ["Catalan Key"] = gloriana,
	["Watson Bay"] = west, ["Bobcat Key"] = west,
	Grassrivers = grass, ["Big Pine"] = grass, ["Pelican Valley"] = grass, ["Mariana County"] = grass,
	["North Mariana County"] = grass, ["Buckskin Swamp"] = grass, ["Breakwater Quarry"] = grass, ["West Vice-Dale County"] = grass,
	["Kalaga National Park"] = north, ["Dawson Dam"] = north, ["Richard Barebone National Park"] = north, Grayson = north,
	Tallaloko = north, ["East Lummox County"] = north, ["Lummox County"] = north, ["South West Lummox County"] = north,
	Bonanza = north, Moreau = north, ["MacAlister Gold Mine"] = north, Millport = north, ["Manifest Canyon"] = north,
	["North Leonard County"] = north, ["Blackrock Beach"] = north, ["Mount Hailes Country Club"] = north,
	["Featherstone Islands"] = north, ["Saint Attaway Islands"] = north, ["Hyde Island"] = north, ["Frampton Islands"] = north,
	["Little Hardin Island"] = north, ["Sharktooth Island"] = north,
	["Ocean Beach"] = beach, ["Vice Beach"] = beach, ["Washington Beach"] = beach, ["Vinewood Beach"] = beach,
	Capri = capri, Belpoint = capri,
	["La Perle"] = perle, Rockridge = perle, Stockyard = perle, Crosstown = perle,
	Southside = { Weed = 4, MDMA = 3, ["Purple Drank"] = 3, Crack = 2 },
	["Little Cuba"] = cuba, Balsero = cuba,
	["Waning Sands"] = { ["Purple Drank"] = 5, Weed = 3, Cocaine = 2, Crystal = 1 },
}

local api, AREA = nil, nil
local run = nil          -- { x, y, z, t0, men = { { h, has = { { name, n } }, near, done } }, place }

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
local function at(h)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
		return x, y, z
	end
	return nil
end

-- api: { log, say, emit, tps }
function R.init(a)
	api = a
	local ok, m = pcall(require, "drug_area")
	AREA = ok and type(m) == "table" and type(m.at) == "function" and m or nil
end

function R.weights(x, y)
	if AREA == nil then
		return R.city, "an unknown place"
	end
	local place, calls = AREA.at(x, y)
	return R.areas[place] or (calls or 0) >= 25 and R.rich or R.city, place
end

local function draw(w, but)
	local names, sum = {}, 0
	for name, k in w do
		if name ~= but then
			table.insert(names, name)
			sum += k
		end
	end
	table.sort(names)
	local r = math.random() * sum
	for _, name in names do
		r -= w[name]
		if r < 0 then
			return name
		end
	end
	return names[#names]
end
-- What one of them carries at x, y.
function R.pockets(x, y)
	local w = R.weights(x, y)
	local a = draw(w)
	local s = R.size[a]
	local has = { { a, math.random(s[1], s[2]) } }
	if math.random(100) <= C.second then
		local b = draw(w, a)
		if b ~= nil then
			s = R.size[b]
			table.insert(has, { b, math.max(1, math.random(s[1], s[2]) // 2) })
		end
	end
	return has
end
local function words(has)
	local t = {}
	for i, p in has do
		t[i] = p[1] == "Purple Drank" and p[2] .. (p[2] == 1 and " deuce" or " deuces") .. " of Purple Drank"
			or p[1] == "THC Vapes" and p[2] .. " THC Vapes" or p[2] .. " g of " .. p[1]
	end
	return table.concat(t, " and ")
end

-- The game's mark that somebody has been looted: true, false, or nil (it does not say).
local function looted(h)
	local ok, v = pcall(N, "ENTITY::_IS_ENTITY_FULLY_LOOTED", "h,b->b", h, false)
	if ok and (v == true or v == false) then
		return v
	end
	return nil
end

local function find(me)
	local partner = q("PLAYER::_GET_PARTNER_PED", "->h")
	for i = 0, 8 do
		local a = i / 8 * 2 * math.pi
		local r = i == 0 and 0 or 2.5
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", run.x + math.sin(a) * r, run.y + math.cos(a) * r,
			run.z + 1.0, 3.0, true, true, out, false, true, true, true)
		local h = buffer.tostring(out)
		if ok and yes(found) and h ~= me and h ~= partner and vise.native.handle_valid(h) == true and #run.men < 5
			and q("PED::IS_PED_HUMAN", "h->b", h) ~= false and not yes(q("PED::_IS_PED_A_COP", "h->b", h)) then
			local known = false
			for _, m in run.men do
				known = known or m.h == h
			end
			local x, y = at(h)
			if not known and x ~= nil and (x - run.x) ^ 2 + (y - run.y) ^ 2 <= C.spot ^ 2 then
				local first = #run.men == 0
				table.insert(run.men, { h = h, near = 0, mark = looted(h) == false, has = (first or math.random(100) <= C.has) and R.pockets(run.x, run.y) or {} })
			end
		end
	end
end

-- The trap is sprung at the order's spot.
-- men (for lib\drug_setup.luau): { { h }, ... }, when it is known who they are.
function R.start(x, y, z, me, men)
	if not C.on or api == nil or type(me) ~= "string" then
		return
	end
	if run ~= nil and run.x == x and run.y == y then       -- (it goes on: from holding you up to shooting)
		return
	end
	run = { x = x, y = y, z = z, t = 0, men = {}, place = select(2, R.weights(x, y)) }
	if men then
		run.known = true
		for i, m in men do
			table.insert(run.men, { h = m.h, near = 0, mark = looted(m.h) == false, has = (i == 1 or math.random(100) <= C.has) and R.pockets(x, y) or {} })
		end
	else
		find(me)
	end
	local n = 0
	for _, m in run.men do
		n += m.mark and 1 or 0
	end
	api.log("rivals: " .. #run.men .. " of them at the spot, in " .. run.place .. ", the looted mark can be read on " .. n)
end

-- Is one of them down, with you near (the message then says so).
function R.down()
	for _, m in run and run.men or {} do
		if not m.done and vise.native.handle_valid(m.h) == true and yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", m.h)) then
			return true
		end
	end
	return false
end

-- Every tick.
function R.step(me)
	if run == nil then
		return
	end
	run.t += 1
	if not run.known and (run.t == 20 or run.t == 60) then
		find(me)                    -- (who stood behind another one)
	end
	if run.t % 10 ~= 0 then
		return
	end
	if run.t > C.minutes * 60 * api.tps or type(me) ~= "string" or yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", me)) then
		run = nil
		return
	end
	local x, y, z = at(me)
	if x == nil or q("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false) ~= false then
		return
	end
	local left = 0
	for _, m in run.men do
		if m.done then
			continue
		end
		if vise.native.handle_valid(m.h) ~= true then
			m.done = true
			continue
		end
		left += 1
		local hx, hy, hz = at(m.h)
		local far = hx ~= nil and math.sqrt((hx - x) ^ 2 + (hy - y) ^ 2) or math.huge
		local out = far <= C.far and (yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", m.h)) or yes(q("PED::IS_PED_RAGDOLL", "h->b", m.h)))
		local got = far <= C.far and m.mark and looted(m.h)
		if m.mark and got == nil then
			m.mark = false
		end
		if got or (out and not m.mark and far <= C.reach and math.abs(hz - z) < 2) then
			m.near += 10
			if got or m.near >= C.hold * api.tps then
				m.done = true
				api.log("rivals: " .. (got and "looted" or "stood by (the game's looted mark says nothing)") .. ": " .. (#m.has > 0 and words(m.has) or "nothing"))
				for _, p in m.has do
					api.emit("drug_give", p[1] .. "=" .. p[2])
				end
				api.say(#m.has > 0 and "You found " .. words(m.has) .. " on the rival dealer." or "This rival dealer had nothing on him.")
			end
		else
			m.near = 0
		end
	end
	if left == 0 and run.t > 60 then
		run = nil
	end
end

return R
