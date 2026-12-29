-- drug_arrest: what an arrest costs you (script set 237, the realism rework: "a bad night is a
-- setback you can come back from"). Used by drug_plug.luau only.
--
-- drug_dealer.luau still takes what you carry when the police have you (CONFIG.lose_when_arrested
-- there) and says so on "drug_lost" "arrested". This lib hears that, and when drugs were on you:
--   1. the lawyer who got you out sends his bill. It is paid in parts from the app (the row
--      "Lawyer's bill, pay some", from BuckMe as his retainer is), whenever you have it.
--   2. a case is open for case_days in-game days. While it is, your heat does not cool below
--      heat_floor (asked of drug_dealer.luau with its own "drug_heat" "add"), and the lawyer takes
--      no new retainer. The case is not closed while his bill is unpaid.
--   3. if you owe no plug anything, the Plug offers once to put a little in your hand on credit:
--      the app's row "Plug's re-up, on credit", picked while you stand with any plug. It is a
--      front like any other (drug_plug.luau's FRONT: his fee, his deadline, his men).
-- Arrested again with a case open: the new bill is bigger and the case starts over.
-- Arrested with nothing on you, or with the lawyer's retainer paid (drug_dealer.luau then keeps
-- your drugs and sends no "drug_lost"): nothing of this happens. Dying is as it was.
--
-- Saved as "arrest" in drug_plug.luau's save: "<bill>|<case open 0/1>|<case minutes>|<arrests in
-- this case>|<offer 0 none, 1 to be told, 2 told>|<offer minutes>|<told: 1 the lawyer's word>".
-- The numbers are my picks. on = false: none of this, arrests are as before.

local CONFIG = {
	on = true,
	ticks_per_second = 43,
	-- The lawyer's bill: bill_base dollars and bill_share percent of what the seized drugs were
	-- worth on the street, rounded up to bill_round, at most bill_max. Arrested again while a case
	-- is open: bill_again percent of that. All you owe him is at most bill_cap. One pick of the
	-- app's row pays pay_step dollars (or the rest).
	bill_base = 1500, bill_share = 10, bill_round = 50, bill_max = 10000, bill_again = 150, bill_cap = 20000,
	pay_step = 1000,
	-- The open case: in-game days (one is 48 minutes of play), and the heat it holds you at
	-- (30 = WARM, drug_dealer.luau's CONFIG.heat): topped up when it is heat_slack under, at most
	-- every heat_gap seconds. retainer_blocked: no "Lawyer clears heat" while the case is open or
	-- his bill unpaid.
	case_days = 2,
	heat_floor = 30, heat_slack = 3, heat_gap = 20,
	retainer_blocked = true,
	-- Seconds after the arrest until the lawyer's word, and the Plug's after it.
	lawyer_after = 25, plug_after = 60,
	-- The Plug's re-up, by your reputation level (1 to 4): which of his drugs and how many (an
	-- ounce each). A plug who does not sell it gives one of the dearest thing he has that costs no
	-- more. The offer stands reup_days in-game days. reup = false: no offer.
	reup = true, reup_days = 2,
	reup_pick = { { "Weed", 1 }, { "Weed", 2 }, { "Crystal", 2 }, { "Cocaine", 1 } },
}

local A = {}
local X = nil        -- what drug_plug.luau handed in (init)
local st = { bill = 0, open = 0, age = 0, n = 0, offer = 0, oage = 0, said = 0,
	last = nil, unsaved = 0, pend = nil, t_law = 0, t_plug = 0, heat_next = 0 }
local TAG = "drug_plug: arrest: "

local function save()
	st.unsaved = 0
	local live = st.bill > 0 or st.open > 0 or st.offer > 0
	pcall(X.sv_set, "arrest", live and string.format("%d|%d|%d|%d|%d|%d|%d", st.bill, st.open, st.age, st.n, st.offer, st.oage, st.said) or "")
end

local function load()
	local ok, text = pcall(X.sv_get, "arrest")
	local p = {}
	for n in string.gmatch((ok and type(text) == "string") and text or "", "%d+") do
		table.insert(p, tonumber(n))
	end
	st.bill, st.open, st.age, st.n = math.max(0, p[1] or 0), (p[2] or 0) > 0 and 1 or 0, p[3] or 0, p[4] or 0
	st.offer, st.oage, st.said = math.clamp(p[5] or 0, 0, 2), p[6] or 0, p[7] or 0
	if st.bill > 0 or st.open > 0 or st.offer > 0 then
		vise.log(TAG .. "loaded: lawyer's bill $" .. st.bill .. ", case " .. (st.open > 0 and ("open, " .. st.age .. " game minutes in") or "closed")
			.. (st.offer > 0 and ", the Plug's re-up stands" or ""))
	end
end

local function fronting()
	local C = X.CONFIG.front
	return type(C) == "table" and C.enabled == true and C or nil
end

-- What the game's own drug items you carry would cost at the plug you last stood with.
local function carried(inv)
	local v = 0
	if inv ~= nil then
		for i, item in X.STOCK do
			if item.hash ~= nil then
				local q = X.quantity(inv, item.hash)
				v += q * (item.g or X.CONFIG.unit_grams) / (item.u or X.CONFIG.unit_grams) * X.price_of(i)
			end
		end
	end
	return math.floor(v)
end

-- The police took `value` dollars of drugs off you.
local function bust(value)
	local C = CONFIG
	local again = st.open > 0
	local bill = math.min(C.bill_max, math.ceil((C.bill_base + value * C.bill_share / 100) / C.bill_round) * C.bill_round)
	if again then
		bill = math.floor(bill * C.bill_again / 100)
	end
	st.bill = math.min(C.bill_cap, st.bill + bill)
	st.open, st.age, st.n, st.said = 1, 0, st.n + 1, 0
	st.t_law = X.tick() + C.lawyer_after * C.ticks_per_second
	st.t_plug = st.t_law + C.plug_after * C.ticks_per_second
	st.offer, st.oage = 0, 0
	if C.reup and fronting() ~= nil and X.FRONT.owed <= 0 then
		st.offer = 1
	end
	save()
	vise.log(TAG .. "arrested with about $" .. value .. " of drugs on you: the lawyer's bill is $" .. bill .. " ($" .. st.bill
		.. " owed), a case is open for " .. C.case_days .. " game days" .. (again and " (arrest " .. st.n .. " in this case)" or "")
		.. (st.offer > 0 and ", the Plug will offer a re-up" or ", no re-up (you owe a plug, or fronting is off)"))
end

-- What the Plug you stand with would hand you: STOCK index, how many, dollars owed for it.
local function reup_pick()
	local F = fronting()
	local want = CONFIG.reup_pick[math.clamp(X.tier(), 1, #CONFIG.reup_pick)]
	if F == nil or type(want) ~= "table" then
		return nil
	end
	local pick, n, most = nil, 1, 0
	for i, item in X.STOCK do
		if item.name == want[1] then
			most = X.price_of(i) * want[2]
			if X.sold_here(i) then
				pick, n = i, want[2]
			end
		end
	end
	if pick == nil then
		local best = 0
		for i, item in X.STOCK do
			local p = X.price_of(i)
			if X.sold_here(i) and item.name ~= "Molly" and p <= most and p > best then
				pick, n, best = i, 1, p
			end
		end
	end
	if pick == nil then
		return nil
	end
	return pick, n, math.floor(X.price_of(pick) * n * (100 + F.fee) / 100 + 0.5)
end

local function reup_take(ped)
	local F = X.FRONT
	local P, near = X.plug()
	if st.offer < 1 then
		return X.say("Nobody's holding anything for you.")
	elseif F.owed > 0 or fronting() == nil then
		st.offer = 0
		save()
		return X.say(P.name .. ": not while you owe " .. (F.owed > 0 and F.name or "people") .. " money.")
	elseif not near then
		return X.say("He's holding something for you. Go see him.")
	elseif not P.open then
		return X.say(P.name .. " isn't out yet. Come back after dark.")
	elseif X.busy() then
		return X.say("Still counting the last deal...")
	end
	local i, n, owed = reup_pick()
	if i == nil then
		return X.say(P.name .. ": I've got nothing for you today.")
	end
	local item = X.STOCK[i]
	local units = n * (item.u or X.CONFIG.unit_grams)
	pcall(vise.events.emit, "drug_give", (item.to or item.name) .. "=" .. units)
	-- a front like any other (FRONT.got): his fee on top, his deadline from now
	F.owed, F.base, F.id, F.name, F.age, F.last, F.warned, F.next, F.turn, F.hit, F.lost = owed, X.price_of(i) * n, P.id, P.name, 0, nil, 0, 0, 0, nil, nil
	pcall(F.save)
	pcall(F.hand, ped, item.name, units)
	st.offer = 0
	save()
	vise.log(TAG .. "re-up taken from " .. P.name .. ": " .. X.amount(item, n) .. " on credit, $" .. owed .. " owed to him")
	X.say(P.name .. ": here. On the arm, this once. Bring me mine before I have to come asking.")
end

-- The app's rows (drug_plug.luau's cool_rows): the bill and the re-up on the first page, the
-- case on TURF WARS ("d": days).
function A.rows()
	if X == nil then
		return ""
	end
	local rows = ""
	if st.bill > 0 then
		rows = "|Lawyer's bill, pay some:" .. st.bill .. ":1:lawpay"
	end
	if st.offer == 2 then
		local ok, i, _, owed = pcall(reup_pick)
		local _, near = X.plug()
		if ok and i ~= nil then
			rows ..= "|Plug's re-up, on credit:" .. owed .. (near and ":1" or ":0") .. ":reup"
		end
	end
	if st.open > 0 then
		local days = math.ceil((CONFIG.case_days * 1440 - st.age) / 1440)
		rows ..= days > 0 and ("|#Open case, days left:" .. days .. ":3:none") or ("|#Open case, lawyer unpaid:" .. st.bill .. ":0:none")
	end
	return rows
end

-- What the app asked for ("p|lawpay", "p|reup"; and "p|lawyer", his retainer, while a case is
-- open). true: it was dealt with here.
function A.act(act, inv, ped)
	if X == nil then
		return false
	end
	if act == "lawpay" then
		if st.bill <= 0 then
			X.say("You don't owe the lawyer anything.")
		else
			X.pay_for("lawbill", math.min(st.bill, CONFIG.pay_step), inv, ped, true)
		end
		return true
	elseif act == "reup" then
		reup_take(ped)
		return true
	elseif act == "lawyer" and CONFIG.retainer_blocked and (st.bill > 0 or st.open > 0) then
		X.say(st.bill > 0 and "Lawyer: pay what you owe me first." or "Lawyer: not while your case is open. Let it run its course.")
		return true
	end
	return false
end

-- The money went (drug_plug.luau's paid()).
function A.paid(price)
	st.bill = math.max(0, st.bill - price)
	save()
	vise.log(TAG .. "the lawyer was paid $" .. price .. ": $" .. st.bill .. " still owed")
	X.say(st.bill > 0 and "Lawyer: got it. The rest when you have it." or "Lawyer: that settles my bill.")
end

-- About once a second, from drug_plug.luau's tick.
function A.step(inv, ped)
	if X == nil then
		return
	end
	local C = CONFIG
	if st.pend ~= nil then        -- "drug_lost" "arrested" was heard
		local value = st.pend + carried(inv)
		st.pend = nil
		if value > 0 then
			bust(value)
		else
			vise.log(TAG .. "arrested with nothing on you: no case")
		end
	end
	if st.bill <= 0 and st.open < 1 and st.offer < 1 then
		st.last = nil
		return
	end
	local h, m = X.clock("GET_CLOCK_HOURS"), X.clock("GET_CLOCK_MINUTES")
	if h == nil or m == nil then
		return
	end
	local now = h * 60 + m
	local d = st.last ~= nil and (now - st.last) % 1440 or 0
	st.last = now
	if d > 0 and d <= 720 then        -- (a bigger jump is a load or a set clock, not time gone by)
		st.age += st.open > 0 and d or 0
		st.oage += st.offer > 0 and d or 0
		st.unsaved += d
	end
	local tick = X.tick()
	if tick < 900 or X.mission() then
		return      -- just loaded, or a story mission: nothing is said or done
	end
	if st.said % 2 < 1 then
		if tick >= st.t_law then
			st.said += 1
			save()
			X.say(st.n > 1 and "Lawyer: again, with a case still open? I got you out, but this one costs you more. Stay off the corners."
				or "Lawyer: you're out. They kept what you had on you and the case stays open. Keep your head down, and settle with me when you can.")
		end
		return
	end
	if st.offer == 1 and tick >= st.t_plug then
		if X.FRONT.owed > 0 or fronting() == nil then
			st.offer = 0
			vise.log(TAG .. "no re-up: you owe a plug by now")
		else
			local P = X.plug()
			st.offer = 2
			vise.log(TAG .. "the Plug offers a re-up on credit")
			X.say(P.name .. ": heard they cleaned you out. Come see me, I'll put something in your hand. You pay me after.")
		end
		save()
	elseif st.offer > 0 and st.oage >= C.reup_days * 1440 then
		st.offer = 0
		save()
		vise.log(TAG .. "the Plug's re-up was not taken: the offer is gone")
	end
	if st.open > 0 then
		local K = X.COOL
		if K.known and K.v < C.heat_floor - C.heat_slack and tick >= st.heat_next then
			st.heat_next = tick + C.heat_gap * C.ticks_per_second
			pcall(vise.events.emit, "drug_heat", "add|" .. (C.heat_floor - K.v) .. "|an open case")
		end
		if st.age >= C.case_days * 1440 and st.bill <= 0 then
			st.open, st.age, st.n = 0, 0, 0
			save()
			vise.log(TAG .. "the case is closed")
			X.say("Lawyer: they dropped it. You're clear. Try to stay that way.")
		end
	end
	if st.unsaved >= 30 then
		save()
	end
end

-- drug_plug.luau hands in what this lib works with. false: switched off (or something is
-- missing): arrests are as before.
function A.init(ctx)
	if CONFIG.on ~= true or type(ctx) ~= "table" then
		return false
	end
	for _, k in { "say", "sv_get", "sv_set", "clock", "quantity", "price_of", "sold_here", "amount", "pay_for", "plug", "tier", "tick", "mission", "busy" } do
		if type(ctx[k]) ~= "function" then
			return false
		end
	end
	if type(ctx.FRONT) ~= "table" or type(ctx.COOL) ~= "table" or type(ctx.STOCK) ~= "table" or type(ctx.CONFIG) ~= "table" then
		return false
	end
	X = ctx
	load()
	pcall(vise.events.on, "drug_lost", function(why)      -- drug_dealer.luau: the stash on you is gone
		if tostring(why) == "arrested" then
			st.pend = math.max(0, tonumber(X.FRONT.held) or 0)      -- (what the grams on you were worth, before they went)
		end
	end)
	return true
end

-- A mistake in here must not stop drug_plug.luau: each call is guarded, and the first failure is logged.
local failed = false
for name, none in { rows = "", act = false, paid = false, step = false } do
	local f = A[name]
	A[name] = function(...)
		local ok, a = pcall(f, ...)
		if ok then
			return a
		end
		if not failed then
			failed = true
			vise.log(TAG .. name .. " failed: " .. tostring(a))
		end
		return none
	end
end

return A
