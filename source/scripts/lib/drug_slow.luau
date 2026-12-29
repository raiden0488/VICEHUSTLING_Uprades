-- drug_slow: set 237, "slow" (the realism rework): what is made is not ready the moment it is made.
--
-- drug_cook.luau and drug_grow.luau each load this file (pcall(require, "drug_slow")); with the
-- file missing, or CONFIG.on = false below, both behave as they did before set 237.
--
--   The rack     What you collect from a piece of gear, and what you cut off a plant, is laid out at
--                that drug lab (dried, cured, left to set) and gets right by itself over hours of the
--                game's own clock, also while you are away and across a restart. A cook left sitting
--                in its piece after it is done has been setting there all along. The Cook list's
--                "What I have" shows what lies at the lab you stand at, each with how it looks.
--   Taken early  Picking one that is not right yet asks once, then hands it over as loose grams
--                with part of it counted as cut (drug_dealer.luau's purity, set 218): customers
--                notice. Left to finish, it is handed over exactly as before set 237.
--   Being told   A worker of yours at that lab (a cook or a grower, not on a break) says when one is
--                right, and when a cook is done. With no worker nobody says anything: you look.
--   Plants       No time on a pot's prompt: it says how the plant looks. A plant wants water twice,
--                when it is planted and once more any time after its first third, not three times
--                on a five-minute clock. (A hired grower waters his pots himself, as before.)
--
-- Nothing here changes how long a cook or a plant takes, a recipe, an amount or a price: the same
-- is made in a day as before, it is ready later.

local S = {}

S.CONFIG = {
	on = true,
	-- How long each drug lies before it is right, in hours of the game's clock (0 or not listed:
	-- handed over at once, as before), the notice when it is laid out, and how it looks on the
	-- list: under a third done, under two thirds, nearly, right.
	cure = {
		Weed = { hours = 12, put = "Weed's cut and hung up at the lab. Let it dry.", looks = { "wet", "damp", "nearly dry", "dry" } },
		Shrooms = { hours = 8, put = "Shrooms are picked and laid out. Let them dry.", looks = { "wet", "limp", "nearly dry", "cracker dry" } },
		Crystal = { hours = 6, put = "Crystal's poured out at the lab. Leave it to set.", looks = { "still liquid", "clouding", "nearly hard", "hard" } },
		MDMA = { hours = 4, put = "MDMA's out on the tray. Leave it to dry.", looks = { "damp", "crumbly", "nearly dry", "dry" } },
		Acid = { hours = 3, put = "Sheets are dipped and hung. Leave them to dry.", looks = { "wet", "tacky", "nearly dry", "dry" } },
		Percocets = { hours = 2, put = "Pills are pressed. Leave them to set.", looks = { "soft", "chalky", "nearly set", "set" } },
		Steroids = { hours = 2, put = "Vials are filled. Leave them to settle.", looks = { "cloudy", "hazy", "nearly clear", "clear" } },
		Crack = { hours = 1, put = "Rock's out of the pot. Leave it to dry.", looks = { "wet", "soft", "nearly hard", "hard" } },
	},
	hour_seconds = 120,      -- only when the game's clock cannot be read: an hour of it is this many seconds of play
	jump_most = 720,         -- the game's clock moving on by more than this many minutes at once is not counted (an older save loaded)
	early_share = 0.6,       -- taken the moment it is laid out, this much of it counts as the drug; the rest rises evenly to all of it
	early_tag = "|cut",      -- how the rest is handed to drug_dealer.luau ("drug_give" "<drug>=<n>|cut")
	ask_seconds = 12,        -- an early one is taken on the second pick within this long
	rack_most = 10,          -- lots lying at one lab (the list holds 12 rows)
	merge_under = 0.25,      -- a new lot joins one of the same drug there that is less done than this
	raid_takes = true,       -- a police raid on a lab ("drug_heat" "raid|...") takes what lies there, as it tears out the plants
	count = { Acid = true, Percocets = true, Steroids = true, ["THC Vapes"] = true, ["Purple Drank"] = true },      -- counted, not weighed
	-- A cook that is on (the prompt at its piece, where the time left was): over two thirds to go, over a fifth, less.
	cooking = { "just on", "cooking", "nearly done" },
	-- A plant that wants nothing (the prompt on its pot, where the time left was), by how far it is.
	plant = { "just a sprout", "a seedling", "leafy", "getting tall", "budding", "buds fattening" },
	thirsty = "Water plant (soil is dry)",
	-- What drug_grow.luau says, by how the text starts, and what is said in its place (false:
	-- nothing; a second text: only said when a grower of yours is at work somewhere, else nothing).
	grow_says = {
		{ "^Seed planted%.", "Seed's in the dirt. Give it a drink." },
		{ "^Watered[%. %(]", "It's had its drink." },        -- set 237 merge: the notices piece says "Watered." now
		{ "^Your plants have grown a stage", false },
		{ "^A plant of yours is grown", false, "Your grower says one's ready to cut." },
		{ "^%d+ plants of yours are grown", false, "Your grower says a few are ready to cut." },
		{ "^Harvested ", false },
	},
	say_ready = "Your man at the lab says the %s is %s.",
	say_ask = "The %s is %s. Take it like this and they'll know. Pick it again if you can't wait.",
	say_early = "You bag the %s %s. It's not what it could be.",
	say_full = "No room left to lay the %s out. You bag it as it is.",
	say_raid = "They took what was laid out at the lab too.",
	row_have = "What I have",
}

local C = S.CONFIG
local TAG = "drug_slow: "

-- ---- Plants (drug_grow.luau) -----------------------------------------------------------------------
-- Has the plant had the water stage s wants (w: the stages watered, bits)? The first third wants
-- its own; after that one watering does for the rest.
function S.watered(w, s)
	if s <= 1 then
		return bit32.band(w, 1) ~= 0
	end
	return bit32.band(w, 6) ~= 0
end

-- The words on a pot's prompt: `w` is what drug_grow.luau would have it do (nil: nothing).
function S.plant_words(w, s, age, total)
	if w == "Water plant" then
		return C.thirsty
	elseif w ~= nil or s < 1 or s > 3 then
		return w
	end
	local n = #C.plant
	return "Growing, " .. C.plant[math.clamp(math.floor(age / math.max(1, total) * n) + 1, 1, n)]
end

function S.grow_say(text, growers)
	for _, g in C.grow_says do
		if string.find(text, g[1]) then
			if g[3] ~= nil and type(growers) == "table" then
				for _, n in growers do
					if type(n) == "number" and n > 0 then
						return g[3]
					end
				end
			end
			return g[2] or nil
		end
	end
	return text
end

-- ---- The rack (drug_cook.luau) -----------------------------------------------------------------------
local H = nil              -- the host: { say, N, get, set, staff(lab key), hand(drug, grams, word) }
local rack = {}            -- each: { k = lab key, d = drug, g = grams, at = when laid out (minutes of S.now), n = minutes it takes, told, word }
local now = 0              -- minutes of the game's clock that have gone by while the mod ran
local now_saved, last_min, last_clock = 0, nil, nil
local cook_at = nil        -- `now` when the cook in the piece was done
local says = {}            -- what waits to be said (one a second)
local shown = {}           -- the list's rows as last made: the lots
local asked, asked_at = nil, -100
local raided = false
local over = {}            -- lots there was no room for: { drug, grams, how far done }
local dirty = false

local function log(text)
	vise.log(TAG .. text)
end

local function done(b)      -- 0 to 1
	return b.n <= 0 and 1 or math.clamp((now - b.at) / b.n, 0, 1)
end

local function look(b)
	local c, f = C.cure[b.d], done(b)
	local l = c and c.looks or { "wet", "drying", "nearly there", "ready" }
	return l[f >= 1 and 4 or f >= 2 / 3 and 3 or f >= 1 / 3 and 2 or 1]
end

local function save()
	local parts = {}
	for _, b in rack do
		table.insert(parts, string.format("%s;%s;%d;%d;%d;%d;%s", b.k, b.d, b.g, math.floor(b.at), b.n, b.told and 1 or 0, b.word or ""))
	end
	pcall(H.set, "slow_rack", table.concat(parts, "|"))
	pcall(H.set, "slow_now", string.format("%d", math.floor(now)))
	now_saved, dirty = now, false
end

local function minutes(drug)
	local c = C.cure[drug]
	return c and type(c.hours) == "number" and c.hours > 0 and math.floor(c.hours * 60) or 0
end

-- Handed over before it was right: loose grams, part of them counted as cut.
local function give_early(drug, grams, f)
	local good = math.clamp(math.floor(grams * (C.early_share + (1 - C.early_share) * f) + 0.5), 0, grams)
	if good > 0 then
		pcall(vise.events.emit, "drug_give", drug .. "=" .. good)
	end
	if grams - good > 0 then
		pcall(vise.events.emit, "drug_give", drug .. "=" .. (grams - good) .. C.early_tag)
	end
	return good
end

-- drug_cook.luau: the host's functions. Returns false when the piece is switched off (what was
-- lying about is handed over as it would have been before, so nothing is lost).
function S.cook_init(h)
	H = h
	local ok, text = pcall(h.get, "slow_rack")
	if ok and type(text) == "string" then
		for _, one in string.split(text, "|") do
			local f = string.split(one, ";")
			local g, at, n = tonumber(f[3]), tonumber(f[4]), tonumber(f[5])
			if f[1] ~= nil and f[1] ~= "" and f[2] ~= nil and f[2] ~= "" and g and g > 0 and at and n then
				table.insert(rack, { k = f[1], d = f[2], g = math.floor(g), at = at, n = n, told = f[6] == "1", word = (f[7] ~= nil and f[7] ~= "") and f[7] or "Cooked" })
			end
		end
	end
	local ok2, v = pcall(h.get, "slow_now")
	now = ok2 and tonumber(v) or 0
	for _, b in rack do
		now = math.max(now, b.at)      -- (a clock that was lost: nothing was laid out in the future)
	end
	now_saved = now
	local ok3, c = pcall(h.get, "slow_cook")
	cook_at = ok3 and tonumber(c) or nil
	if not C.on then
		if #rack > 0 then
			for _, b in rack do
				h.hand(b.d, b.g, b.word)
			end
			log("switched off: " .. #rack .. " lots that were laid out are handed over")
			table.clear(rack)
			save()
		end
		return false
	end
	pcall(vise.events.on, "drug_heat", function(text)
		if C.raid_takes and string.sub(tostring(text), 1, 5) == "raid|" then
			raided = true
		end
	end)
	pcall(vise.on_unload, function()
		if dirty or now ~= now_saved then
			save()
		end
	end)
	log(string.format("on: %d lots laid out, the clock at %d", #rack, math.floor(now)))
	return true
end

-- Once a second (clock: the host's seconds of play).
function S.step(clock)
	local okh, hh = pcall(H.N, "CLOCK::GET_CLOCK_HOURS", "->i32")
	local okm, mm = pcall(H.N, "CLOCK::GET_CLOCK_MINUTES", "->i32")
	if okh and okm and type(hh) == "number" and type(mm) == "number" then
		local m = hh * 60 + mm
		if last_min ~= nil then
			local d = (m - last_min) % 1440
			if d > 0 and d <= C.jump_most then
				now += d
			end
		end
		last_min = m
	elseif last_clock ~= nil and clock > last_clock and clock - last_clock < 5 then
		now += (clock - last_clock) / C.hour_seconds * 60
	end
	last_clock = clock
	if raided then
		raided = false
		if #rack > 0 then
			log("a raid: " .. #rack .. " lots that were laid out are gone")
			table.clear(rack)
			dirty = true
			table.insert(says, C.say_raid)
		end
	end
	while #over > 0 do
		local o = table.remove(over, 1)
		give_early(o[1], o[2], o[3])
	end
	for _, b in rack do
		if not b.told and done(b) >= 1 then
			b.told, dirty = true, true
			local staff = H.staff(b.k)
			log(b.d .. " at " .. b.k .. " is " .. look(b) .. (staff and ": a worker says so" or ": nobody there to say so"))
			if staff then
				table.insert(says, string.format(C.say_ready, b.d, look(b)))
			end
		end
	end
	if #says > 0 then
		H.say(table.remove(says, 1))
	end
	if dirty or now - now_saved >= 15 then
		save()
	end
end

-- The cook in its piece is done (lab key k). True: nobody is there to tell you.
function S.ready(k)
	if cook_at == nil then
		cook_at = now
		pcall(H.set, "slow_cook", string.format("%d", math.floor(now)))
	end
	return not H.staff(k or "")
end

-- A lot comes off a piece (sat: it has been setting in the piece since the cook was done) or off
-- a plant. True: it is taken care of here (laid out, or handed over); false: as before set 237.
function S.put(k, drug, grams, word, sat)
	local n = minutes(drug)
	local at = now
	if sat then
		at = cook_at or now
		cook_at = nil
		pcall(H.set, "slow_cook", "")
	end
	if n <= 0 or type(k) ~= "string" or k == "" or type(grams) ~= "number" or grams < 1 then
		return false
	end
	if now - at >= n then
		log(drug .. " sat in the piece long enough: handed over")
		H.hand(drug, grams, word)
		return true
	end
	local here, join = 0, nil
	for _, b in rack do
		if b.k == k then
			here += 1
			if b.d == drug and (join == nil or b.at > join.at) then
				join = b      -- the freshest of the same drug there
			end
		end
	end
	if join ~= nil and (done(join) < C.merge_under or here >= C.rack_most) then
		join.at = (join.at * join.g + at * grams) / (join.g + grams)      -- as done as the two together
		join.g += grams
		join.n, join.told = n, false
	elseif here >= C.rack_most then
		table.insert(over, { drug, grams, math.clamp((now - at) / n, 0, 1) })      -- (handed over on the next step, not from inside an event)
		log("no room at " .. k .. ": " .. grams .. " of " .. drug .. " handed over as it is")
		table.insert(says, string.format(C.say_full, drug))
		return true
	else
		table.insert(rack, { k = k, d = drug, g = math.floor(grams), at = at, n = n, told = false, word = word })
	end
	dirty = true
	log(string.format("laid out at %s: %d of %s, right in %d minutes of the game's clock", k, grams, drug, math.ceil(n - (now - at))))
	table.insert(says, C.cure[drug].put)
	return true
end

function S.any(k)
	for _, b in rack do
		if b.k == k then
			return true
		end
	end
	return false
end

-- The list at a lab: a row a lot, then "What I have".
function S.rows(out, k)
	table.clear(shown)
	for _, b in rack do
		if b.k == k and #shown < C.rack_most then
			table.insert(shown, b)
			local amount = C.count[b.d] and tostring(b.g) or (b.g .. " g")
			local text = b.d .. " " .. amount .. ", " .. look(b)
			table.insert(out, #text <= 28 and text or (b.d .. ", " .. look(b)))
		end
	end
	table.insert(out, C.row_have)
end

-- A row was picked. nil: the last row ("What I have"); true: the lot is handed over; false: asked first.
function S.pick(row, clock)
	local b = shown[row]
	if b == nil then
		return nil
	end
	local i = table.find(rack, b)
	if i == nil then
		return true      -- (gone meanwhile: the list is made again)
	end
	local f = done(b)
	if f < 1 and (asked ~= b or clock - asked_at > C.ask_seconds) then
		asked, asked_at = b, clock
		H.say(string.format(C.say_ask, b.d, look(b)))
		return false
	end
	asked = nil
	table.remove(rack, i)
	dirty = true
	if f >= 1 then
		log(b.g .. " of " .. b.d .. " taken at " .. b.k .. ", " .. look(b))
		H.hand(b.d, b.g, b.word)
	else
		local l = look(b)
		local good = give_early(b.d, b.g, f)
		log(string.format("%d of %s taken early at %s (%s): %d of it counts as the drug", b.g, b.d, b.k, l, good))
		H.say(string.format(C.say_early, b.d, l))
	end
	save()
	return true
end

-- The words on a cook's prompt while it is on (nil: as before).
function S.cook_words(drug, left, total)
	local f = left / math.max(1, total)
	return drug .. ", " .. C.cooking[f > 2 / 3 and 1 or f > 0.2 and 2 or 3]
end

return S
