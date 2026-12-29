-- drug_drought: supply droughts (script set 237, "feel really realistic, like real-life drug
-- dealing": the supply side is not a shop that is always full).
--
-- Now and then, for a few game days, one drug runs dry. One plug you know has none of it (he
-- was hit, his connect is locked up, a load was seized), and the plugs who still have it hold
-- less of it. A regular tells you a day ahead, so holding stock is a choice. While it lasts,
-- customers ask for that drug more often and pay a bit more for it. The Plug's price list is
-- never touched. One drought at a time, quiet days between, only on a drug you have held.
--
-- Two scripts use this file, each with its own copy:
--   drug_plug.luau   own():    keeps the drought (saved), counts the days, cuts the stock, the
--                              plugs' own words; sends "drug_drought" = "<phase>|<drug>|<why>"
--   drug_orders.luau listen(): hears "drug_drought"; premium(), want(), sold()
-- phase: 0 none, 1 coming (a day ahead), 2 on.
--
-- Edit CONFIG and save (then save the two scripts too: a lib alone does not reload them).

local CONFIG = {
	on = true,
	first = { 3, 6 },    -- game days before the first one
	quiet = { 5, 9 },    -- game days between two (after one ends, before word of the next)
	days = { 2, 4 },     -- game days one lasts
	short = 35,          -- percent of his usual amount a plug who still has it holds a day
	premium = 15,        -- percent more a customer pays for it while it lasts (the cap)
	want = 50,           -- percent: a customer who texts asks for it instead, when you hold it
	regular = 4,         -- loyalty from which a customer passes word on
	tell = 2,            -- customers who tell you a day ahead, at most
}

local D = {}
local TAG = "drug_drought: "
-- the street's names (drug_orders.luau's DRUGS, drug_dealer.luau's stash) and how people say them
local NAMES = { "Weed", "Cocaine", "Acid", "Crystal", "MDMA", "Shrooms", "Percocets", "Purple Drank", "THC Vapes", "Steroids", "Crack" }
local SLANG = { "weed", "coke", "acid", "ice", "molly", "shrooms", "percs", "lean", "carts", "roids", "crack" }

-- why 1: he was hit; 2: his connect is locked up; 3: a load was seized
local DRY = {
	"%s: Got run up on last night. They took all my %s.",
	"%s: My connect's locked up. No %s till he's out.",
	"%s: Feds took the load at the port. I got no %s.",
}
local AHEAD = {
	"%s: Heard somebody's plug got robbed. Gonna be hard to find %s soon.",
	"%s: Word is a big connect got locked up. The %s is about to dry up.",
	"%s: Feds grabbed a load, I heard. Might wanna hold your %s.",
}
local TIGHT = "%s: The %s is tight right now. I can only do a little."
local GONE = "%s: That's all the %s I could get. Try me tomorrow."
local NOWHERE = "%s: Can't find %s nowhere right now."
local BACK = "Word is the %s is back on the street."

-- ph, drug (index of NAMES), plug (the dry one's id, "" = nobody you know), left (days), why,
-- q (quiet days still to go), last (the drug before)
local S = { ph = 0, drug = 0, plug = "", left = 0, why = 1, q = 0, last = 0 }
local E = nil              -- the owner's: { cfg, say, stock }
local had, seen = {}, { a = "*" }      -- drugs you have held; plugs you came by and what they sell
local told = {}            -- plugs who said it this drought (owner), customers who did (listener)
local told_n, told_on = 0, false
local say_to = nil

local function rnd(r)
	return math.random(r[1], r[2])
end

-- ---- The owner (drug_plug.luau) ------------------------------------------------------------
local function send()
	pcall(vise.events.emit, "drug_drought", S.ph .. "|" .. (NAMES[S.drug] or "") .. "|" .. S.why)
end
local function save()
	pcall(E.cfg.sv_set, "dro", table.concat({ 1, S.ph, S.drug, S.plug, S.left, S.why, S.q, S.last }, "|"))
end
local function save_known()
	local h, s = {}, {}
	for i in NAMES do
		if had[i] then table.insert(h, i) end
	end
	for id, sells in seen do
		if id ~= "a" then table.insert(s, id .. "=" .. sells) end
	end
	table.sort(s)
	pcall(E.cfg.sv_set, "dro_had", table.concat(h, ","))
	pcall(E.cfg.sv_set, "dro_seen", table.concat(s, ";"))
end
local function load()
	local _, t = pcall(E.cfg.sv_get, "dro")
	local p = string.split(tostring(t or ""), "|")
	if p[1] == "1" and #p >= 8 then
		S.ph, S.drug, S.plug = math.clamp(tonumber(p[2]) or 0, 0, 2), tonumber(p[3]) or 0, p[4]
		S.left, S.why = math.max(0, tonumber(p[5]) or 0), math.clamp(tonumber(p[6]) or 1, 1, #DRY)
		S.q, S.last = math.max(0, tonumber(p[7]) or 0), tonumber(p[8]) or 0
		if NAMES[S.drug] == nil then
			S.ph, S.drug = 0, 0
		end
	else
		S.q = rnd(CONFIG.first)      -- nothing saved (or an old save): the first quiet stretch
	end
	local _, h = pcall(E.cfg.sv_get, "dro_had")
	for n in string.gmatch(tostring(h or ""), "%d+") do
		had[tonumber(n)] = NAMES[tonumber(n)] ~= nil or nil
	end
	local _, s = pcall(E.cfg.sv_get, "dro_seen")
	for id, sells in string.gmatch(tostring(s or ""), "(%a)=([^;]*)") do
		seen[id] = sells
	end
end

-- STOCK[i] is the drought's drug
local function is_it(i)
	local item = E.stock[i]
	return S.ph == 2 and item ~= nil and (item.to or item.name) == NAMES[S.drug]
end
-- a plug (by what he sells: "*" or ",1,4,") has the drug NAMES[d]
local function has_it(sells, d)
	for i, item in E.stock do
		if (item.to or item.name) == NAMES[d] and (sells == "*" or string.find(sells, "," .. i .. ",", 1, true) ~= nil) then
			return true
		end
	end
	return false
end

local function begin()
	local list = {}
	for i in NAMES do
		if had[i] and i ~= S.last then table.insert(list, i) end
	end
	if #list == 0 and had[S.last] then
		list[1] = S.last
	end
	if #list == 0 then
		S.q = 1          -- you have held nothing yet: look again tomorrow
		return
	end
	S.drug = list[math.random(#list)]
	-- the one who runs dry: a plug you know, when you know two or more with it; with one, he
	-- only gets short (it is somebody else who was hit)
	local who = {}
	for id, sells in seen do
		if has_it(sells, S.drug) then table.insert(who, id) end
	end
	table.sort(who)
	S.plug = #who >= 2 and who[math.random(#who)] or ""
	S.ph, S.why, S.left = 1, math.random(#DRY), rnd(CONFIG.days)
	vise.log(TAG .. "word is out: " .. NAMES[S.drug] .. " runs dry tomorrow for " .. S.left .. " days (plug "
		.. (S.plug ~= "" and S.plug or "nobody you know") .. ", reason " .. S.why .. ")")
end

-- A new game day (before the plugs restock).
function D.day()
	if S.ph == 0 then
		S.q -= 1
		if S.q <= 0 then
			begin()
		end
	elseif S.ph == 1 then
		S.ph, told = 2, {}
		vise.log(TAG .. NAMES[S.drug] .. " is dry: " .. (S.plug ~= "" and "plug " .. S.plug .. " has none, " or "") .. "the others hold "
			.. CONFIG.short .. "% of it, for " .. S.left .. " days")
	else
		S.left -= 1
		if S.left <= 0 then
			vise.log(TAG .. NAMES[S.drug] .. " is back")
			E.say(string.format(BACK, SLANG[S.drug]))
			S.ph, S.last, S.plug, S.q, told = 0, S.drug, "", rnd(CONFIG.quiet), {}
		end
	end
	save()
	send()
end

-- What a plug has left, cut for the drought: none at the dry one, a part at the others.
function D.clamp(left, plug, times)
	if S.ph ~= 2 then
		return
	end
	for i, item in E.stock do
		if is_it(i) and (left[i] or 0) > 0 then
			if plug.id == S.plug then
				left[i] = 0
			else
				local usual = math.max(1, math.floor(item.daily * times * (plug.daily or 100) / 100 + 0.5))
				left[i] = math.min(left[i], math.max(1, math.ceil(usual * CONFIG.short / 100)))
			end
		end
	end
end

-- What he says when he has none of STOCK[i] left (nil: as always).
function D.out(plug, i)
	if not is_it(i) then
		return nil
	end
	told[plug.id] = true
	return string.format(plug.id == S.plug and DRY[S.why] or GONE, plug.name, SLANG[S.drug])
end

-- The plug whose body stands now: noted, with what he sells.
function D.seen(plug)
	local sells = plug.sells or "*"
	if plug.id ~= "a" and seen[plug.id] ~= sells then
		seen[plug.id] = sells
		save_known()
	end
end

-- You walked up to him: he says it himself, once.
function D.at(plug)
	if S.ph ~= 2 or told[plug.id] or not has_it(plug.sells or "*", S.drug) then
		return
	end
	told[plug.id] = true
	E.say(string.format(plug.id == S.plug and DRY[S.why] or TIGHT, plug.name, SLANG[S.drug]))
end

function D.own(cfg, say, stock)
	if not CONFIG.on then
		return nil
	end
	E = { cfg = cfg, say = say, stock = stock }
	load()
	pcall(vise.events.on, "drug_stash", function(text)       -- what you hold: a drug you have had can run dry
		local new = false
		for name, g in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
			local i = table.find(NAMES, name)
			if i ~= nil and not had[i] and tonumber(g) > 0 then
				had[i], new = true, true
			end
		end
		if new then
			save_known()
		end
	end)
	pcall(vise.events.on, "drug_drought_ask", send)
	send()
	return D
end

-- ---- The listener (drug_orders.luau) -------------------------------------------------------
function D.listen(say)
	if not CONFIG.on then
		return nil
	end
	say_to = say
	pcall(vise.events.on, "drug_drought", function(text)
		local ph, name, why = string.match(tostring(text), "^(%d)|([^|]*)|(%d+)$")
		local d = table.find(NAMES, name) or 0
		ph = d > 0 and tonumber(ph) or 0
		if ph ~= S.ph or d ~= S.drug then
			told, told_n, told_on = {}, 0, false
		end
		S.ph, S.drug, S.why = ph, d, math.clamp(tonumber(why) or 1, 1, #AHEAD)
	end)
	pcall(vise.events.emit, "drug_drought_ask", "")
	return D
end

-- What a customer pays for DRUGS[..].name, times this (1 = as always).
function D.premium(name)
	if S.ph == 2 and name == NAMES[S.drug] then
		return 1 + CONFIG.premium / 100
	end
	return 1
end

-- The drug a texting customer asks for: now and then the dry one, when you hold and sell it.
function D.want(d, drugs, avail, selling)
	if S.ph ~= 2 or d == nil then
		return d
	end
	for i, e in drugs do
		if e.name == NAMES[S.drug] then
			if i ~= d and avail(i) >= 1 and selling(i) and math.random(100) <= CONFIG.want then
				return i
			end
			break
		end
	end
	return d
end

-- A sale went through: a regular passes word on (a day ahead; once while it lasts).
function D.sold(who, loy)
	if S.ph == 0 or (loy or 0) < CONFIG.regular or told[who] then
		return
	end
	if S.ph == 1 and told_n < CONFIG.tell then
		told[who], told_n = true, told_n + 1
		vise.log(TAG .. who .. " passed word: " .. NAMES[S.drug] .. " is about to run dry")
		say_to(string.format(AHEAD[S.why], who, SLANG[S.drug]))
	elseif S.ph == 2 and not told_on then
		told[who], told_on = true, true
		say_to(string.format(NOWHERE, who, SLANG[S.drug]))
	end
end

return D
