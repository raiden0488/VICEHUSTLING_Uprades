-- FORK ADDITION (not in sylvester's VICEHUSTLING): what the dirty cop does for you, and how he falls.
-- Parts 2 and 3 of the plan; drug_badge.luau (who he is, the meets, the envelope) loads this file
-- and works without it, as part 1 did.
--
-- His help, by trust (CONFIG.need), all of it on hold after a missed envelope until you pay one:
--   * a text when a raid on a lab or corner is under way, up to two minutes ahead;
--   * a text when the customer of your next order is an undercover officer;
--   * on the phone: the police leave one lab or corner alone for now; who of yours is talking to
--     them, and burying it; and, while you are wanted, calling off the chase (call him, then call
--     again to say yes).
-- How often a tip is right goes by his habit (CONFIG.tips). A bad one is silence, or now and then a
-- warning about a customer who was fine.
--
-- His fall: at habit 9 he is burned. You have CONFIG.burn_days to call him and choose: dry him out,
-- cut him off, or leave it. After that every game day may be the one he is caught and gives you up.
-- Cash envelopes that bring his habit back under 9 end it too.
--
-- What it hears: "drug_raid_due", "drug_watch" (lib\drug_raids.luau), "drug_uc" (drug_dropoff.luau),
-- "drug_snitch_told" (lib\drug_snitch.luau). What it sends: "drug_raids" "list|" / "stall|<key>" /
-- "eyes|<key>|<n>", "drug_snitch_ask" "" / "bury|<who>", "drug_heat", "drug_aside" (money back).

local H = {}

local CONFIG = {
	-- used while drug_badge.luau's own test mode is on: trust and habit he starts with, shorter days
	test = { trust = 8, habit = 6, day = 360, burn_days = 1, dry_days = 0.5, chase_days = 0.25 },

	need = { raid = 2, buyer = 4, stall = 5, snitch = 6, chase = 8 },
	tips = { 95, 80, 60, 40 },   -- of 100 tips, how many are right: steady, slipping, messy, burned
	false_alarm = 15,            -- of 100 fine customers, times how often he is wrong: warned about anyway
	buyer_wait = { 6, 14 },      -- seconds after an order starts until he texts about its customer
	raid_wait = { 2, 8 },        -- and after a raid is under way
	stall = 3000, bury = 4000,
	look_minutes = 1440,         -- game minutes until he looks again for who is talking
	-- on = false: he never offers it. What the police do when the stars go is not known for sure:
	-- vise.log's "chase:" lines say it.
	chase = { on = true, price = 5000, stars = 2, days = 3, yes_seconds = 60, hold = 5, back = 15 },

	burn_from = 9, burn_days = 2,
	dry = { price = 10000, days = 3, habit = 3, trust = -2 },
	clean_cut = 5,               -- trust from which he goes quietly when you cut him off
	caught = 33,                 -- of 100 game days after that
	heat = 100, eyes = 60,       -- he gives you up: your heat, and how closely your places are watched
	gossip = 35,                 -- of 100 game days while he is messy, a customer says so
	put_away = 30,               -- seconds to put the phone away before the list is dropped
}
H.CONFIG = CONFIG

local E = nil                    -- what drug_badge.luau hands in
local st = nil                   -- its saved numbers. Ours: burn (game minutes left to choose), ride, away, look, chase, roll
local ListMenu = nil
local LAW = 0x11CA4541           -- joaat("law")
local CASH = 0x7c407083

local places, talkers = {}, {}   -- the last "drug_watch" and "drug_snitch_told"
local nudged = {}                -- who he already told you about
local due = {}                   -- texts to come: { at, text } or { at, job, text }
local job = 0                    -- counts orders: a text about one that is over is dropped
local want = nil                 -- a list to show: { rows, acts, t }
local shown = nil                -- the acts of the list on screen
local bill = nil                 -- a payment under way: { n, before, t, done }
local offer = -1000              -- when he last named his price for the chase
local chase = nil                -- the stars being kept off: { t, next, was, told }
H.FIELDS = { "burn", "ride", "away", "look", "chase", "roll" }

local SAY = {
	raid = {
		{ "They're about to hit %s. Two minutes, maybe less. Clear it out.", "It's %s. Now. They're suiting up. You didn't hear it from me." },
		{ "yo they going to %s. like now. move ur stuff", "%s is getting hit. go go" },
		{ "its %s i think. its tonight. its now. go", "they said %s on the radio. get out of there" },
		{ "%s. theyre coming. dont be there. please", "they got %s on the board. go" },
	},
	buyer = {
		{ "%s is one of ours. Don't sell to that one.", "Your next one, %s. That's a badge. Walk away." },
		{ "dont sell to %s. thats a cop", "%s works with me man. cancel it" },
		{ "%s is a cop. i think. no yeah. a cop", "who u meeting. %s? no no no" },
		{ "%s is one of them. theyre all one of them", "not %s. trust me. not that one" },
	},
	nudge = {
		{ "One of yours is in a room downtown, talking. Call me." }, { "hey one of ur people is talking to us. call me" },
		{ "somebodys talking about u. a lot. call me" }, { "they got one of yours. hes saying your name. or mine. call" },
	},
	none = {
		{ "Nobody's talking about you. I checked." }, { "nah nobody. i looked. mostly" },
		{ "nobody. i think. i didnt see nothing" }, { "i cant look right now. theyre watching what i open" },
	},
	stalled = {
		{ "Done. They got a better tip across town. Won't last forever." }, { "ok its handled. for now" },
		{ "i moved the file. its under something. ur good" }, { "ok. ok i did it. nobody saw. i think nobody saw" },
	},
	buried = {
		{ "What statement? Exactly." }, { "its gone. shredder. easy" }, { "i got it. its in my car. ill burn it" }, { "i took it. it was right there and i took it" },
	},
	menu = {
		{ "Talk to me. What do you need?" }, { "yeah whats up. what u need" }, { "what. what is it. talk" }, { "quick. what do you want" },
	},
	short = {
		{ "Not for that kind of money. Have it on you." }, { "u dont have it on u. call when u do" }, { "wheres the money tho" }, { "i need the money first. i need it" },
	},
	price = {
		{ "$%d and I send them the wrong way. Call me right back if that's a yes." }, { "$%d and i lose them for u. call back if u want it" },
		{ "i can do it. $%d. call me back. quick" }, { "$%d. call back. hurry before they ask me where you are" },
	},
	seen = {
		{ "They're looking right at you. Get out of sight, then call." }, { "bro they can SEE u. hide first" }, { "no they see you. lose them a second" }, { "they see you they see you hang up" },
	},
	called = {
		{ "All units, suspect's northbound. Stay south. Lay low." }, { "ok i sent them the other way lol. get out of there" },
		{ "told them its a different guy. go home" }, { "i said it was nothing. they looked at me weird. go" },
	},
	failed = {
		{ "Didn't stick. They've still got you. Money's coming back." }, { "didnt work man. sending it back" }, { "they didnt buy it. take ur money" }, { "it didnt work. nothing works. take it back" },
	},
	burned = { "someone at work is asking me questions. about my locker. about you. call me. we got to figure this out" },
	stay = { "ok. ok we just keep going. it'll blow over. it'll blow over right" },
	better = { "I slept. First time in a while. I think they dropped it." },
	dry = { "Okay. Okay, I'll go. Few days. Don't call, I won't have a phone in there." },
	back = { "I'm back. Clear head. Let's not do that again." },
}
local function words(what)
	local set = SAY[what]
	set = type(set[1]) == "table" and set[E.band()] or set
	return set[math.random(#set)]
end
local function rint(p)
	return math.random(p[1], p[2])
end
local function emit(name, text)
	local ok, n = pcall(vise.events.emit, name, text)
	return ok and type(n) == "number" and n or 0
end
local function right()
	return math.random(100) <= CONFIG.tips[E.band()]
end
-- He is around, paid up, and trusts you this far.
local function helps(what)
	return st.known == 1 and st.away <= 0 and st.missed == 0 and st.trust >= CONFIG.need[what]
end
local function days(n, test)
	return math.floor(E.TEST and test * 1440 or n * 1440)
end
local function soon(wait, text, about)
	table.insert(due, { at = E.now() + rint(wait), text = text, job = about })
end

-- ---- What the other scripts say: only noted, looked at in step() ------------------------------------
local notes = {}
local function hear(name)
	pcall(vise.events.on, name, function(text)
		if #notes < 40 then
			table.insert(notes, { name, tostring(text) })
		end
	end)
end
local function note(name, text)
	if name == "drug_raid_due" then
		local _, place = string.match(text, "^([^|]*)|([^|]*)|(%d+)$")
		if place and helps("raid") then
			local ok = right()
			E.log("a raid on " .. place .. " is under way: " .. (ok and "he tells you" or "he misses it"))
			if ok then
				soon(CONFIG.raid_wait, string.format(words("raid"), place))
			end
		end
	elseif name == "drug_watch" then
		places = {}
		for key, place, w in string.gmatch(text, "([^=;]+)=([^=;]+)=(%d+)") do
			table.insert(places, { key = key, name = place, w = tonumber(w) })
		end
	elseif name == "drug_uc" then
		local who, cop, walk = string.match(text, "^(.*)|(%d)|(%d)$")
		job += 1
		if who and helps("buyer") then
			local ok = right()
			local warn = cop == "1" and ok or cop == "0" and not ok and math.random(100) <= CONFIG.false_alarm
			if cop == "1" or warn then
				E.log("the next customer is " .. (cop == "1" and "police" or "fine") .. ": " .. (warn and "he warns you" or "he says nothing"))
			end
			if warn then
				soon(walk == "1" and { 2, 4 } or CONFIG.buyer_wait, string.format(words("buyer"), who), job)
			end
		end
	elseif name == "drug_job_done" then
		job += 1
	elseif name == "drug_snitch_told" then
		talkers = {}
		local still = {}
		for who in string.gmatch(text, "[^,]+") do
			table.insert(talkers, who)
			still[who] = nudged[who]
			if not nudged[who] and helps("snitch") then
				still[who] = true
				if right() then
					st.look = 0
					soon(CONFIG.buyer_wait, words("nudge"))
				else
					E.log(who .. " is talking: he does not notice")
				end
			end
		end
		nudged = still
	end
end

-- ---- Money: out of your wallet, wherever you are -------------------------------------------------------
local function charge(n, done)
	local have, low = E.cash()
	if bill then
		return
	elseif have == nil or have < n then
		return E.he(words("short") .. " ($" .. n .. ")")
	elseif E.cash_busy() then
		return E.say("Still counting the last deal. One second, then call again.")
	elseif not E.key(0x86) then
		return E.say("Paying him needs the mod's helper plugin: close the game and start it again once.")
	end
	emit("drug_cash_hold", "")
	bill = { n = n, before = have, t = E.now(), done = done }
	vise.log(string.format("%sINV P %x %d %s 0 %d %d", E.ASK, CASH, n, E.hex(E.me()), have, low))
end
local function bill_step()
	local have = E.cash()
	if have ~= nil and have < bill.before then
		local b = bill
		bill = nil
		E.log("$" .. b.n .. " paid")
		b.done()
		E.save()
	elseif E.now() - bill.t > 4 then
		E.log("the cash did not go: $" .. bill.n)
		bill = nil
		E.say("The cash did not go through. Call him again.")
	end
end

-- ---- How it ends -------------------------------------------------------------------------------------------
local function point(n, all)
	local p = nil
	for _, o in places do
		if p == nil or o.w > p.w then
			p = o
		end
	end
	if all or p then
		emit("drug_raids", "eyes|" .. (all and "*" or p.key) .. "|" .. n)
	end
	return p and p.name or nil
end
-- He is gone for good: another one may come along later.
local function gone(why, how)
	due, want, chase, offer = {}, nil, nil, -1000
	E.forget(why, how)
end
local function gives_up()
	local name = E.name()
	E.log("he is caught and gives you up")
	emit("drug_heat", "add|" .. CONFIG.heat .. "|the dirty cop gave you up")
	point(CONFIG.eyes, true)
	E.say(name .. " got caught, and he gave you up. They know your name and they'll be watching everything you own.")
	gone("he was caught", "lost")
end
-- Three envelopes in a row missed (drug_badge.luau asks).
function H.walks_out()
	E.he("That's three. I'm done covering for you.")
	local place = point(CONFIG.eyes, false)
	if place then
		E.say("Word is " .. E.name() .. " told them about " .. place .. " on his way out.")
	end
	gone("three envelopes missed", "angry")
end
local function cut_off()
	local name, quiet = E.name(), st.trust >= CONFIG.clean_cut
	if quiet then
		E.he("Yeah. Probably smart. You never knew me.")
	else
		E.he("After everything? Fine. See how you like it without me.")
		local place = point(CONFIG.eyes, false)
		if place then
			E.say("Word is " .. name .. " told them about " .. place .. ".")
		end
	end
	gone("you cut him off", quiet and "clean" or "angry")
end
local function dry_out()
	charge(CONFIG.dry.price, function()
		st.away = days(CONFIG.dry.days, CONFIG.test.dry_days)
		st.burn, st.ride = 0, 0
		E.he(words("dry"))
	end)
end

-- ---- The list ------------------------------------------------------------------------------------------------
local function ask(rows, acts)
	table.insert(rows, "Never mind")
	table.insert(acts, false)
	want = { rows = rows, acts = acts, t = E.now(), told = false }
end
local function stall_ask()
	local rows, acts = {}, {}
	for i, p in places do
		if i <= 10 then
			table.insert(rows, (string.gsub(string.gsub(p.name, "^your ", ""), "^%l", string.upper)))
			table.insert(acts, function()
				charge(CONFIG.stall, function()
					emit("drug_raids", "stall|" .. p.key)
					for i = #due, 1, -1 do      -- (a warning still to come about it)
						if string.find(due[i].text, p.name, 1, true) then
							table.remove(due, i)
						end
					end
					E.he(words("stalled"))
				end)
			end)
		end
	end
	ask(rows, acts)
end
local function snitch_ask()
	st.look = CONFIG.look_minutes
	E.save()
	local who = talkers[1]
	if who == nil or not right() then
		return E.he(words("none"))
	end
	E.he(who .. " is talking. I can make the statement disappear, for $" .. CONFIG.bury .. ".")
	st.look = 0
	ask({ "Bury it for $" .. CONFIG.bury }, { function()
		charge(CONFIG.bury, function()
			emit("drug_snitch_ask", "bury|" .. who)
			E.he(words("buried"))
		end)
	end })
end
local function menu()
	local rows, acts = {}, {}
	local function add(row, act)
		table.insert(rows, row)
		table.insert(acts, act)
	end
	if st.asked == 1 or st.missed > 0 then
		add("Pay the envelope", E.envelope)
	end
	if st.beg > 0 then
		add("Bring him something extra", E.extra)
	end
	if st.burn > 0 or st.ride == 1 then
		add("Dry him out for $" .. CONFIG.dry.price, dry_out)
		add("Cut him off for good", cut_off)
	end
	if helps("stall") and #places > 0 then
		add("Stall the police for $" .. CONFIG.stall, stall_ask)
	end
	if helps("snitch") and st.look <= 0 then
		add("Who is talking?", snitch_ask)
	end
	if #rows == 0 then
		return false
	end
	ask(rows, acts)
	E.he(words("menu"))
	return true
end

-- ---- Calling off a chase -----------------------------------------------------------------------------------------
local function unwant(first)
	local me = E.me()
	E.q("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", me)
	if first then      -- what the law holds on you goes with the stars
		E.q("LAW::_ABSOLVE_PED_FROM_WITNESSES", "h,u32,b->", me, 0, true)
		E.q("AUDIO::CANCEL_ALL_POLICE_REPORTS", "->")
		E.q("LAW::_CLEAR_PED_LAW_JURISDICTION", "h,u32->", me, LAW)
		E.q("LAW::_CLEAR_PED_LAW_JURISDICTION", "h,u32->", me, 0)
	end
end
local function seen()
	local v = E.q("LAW::_ARE_ANY_LAW_PEDS_AWARE_OF_PED", "h->b", E.me())
	return v == true or v == 1
end
local function chase_call(stars)
	local C = CONFIG.chase
	if not C.on or not helps("chase") or st.chase > 0 or stars > C.stars or chase then
		return false
	elseif seen() then
		E.he(words("seen"))
	elseif E.now() - offer > C.yes_seconds then
		offer = E.now()
		E.he(string.format(words("price"), C.price))
	else
		charge(C.price, function()
			offer = -1000
			local s = E.stars()
			chase = { t = E.now(), next = E.now() + 0.5, was = s, told = false }
			st.chase = days(C.days, CONFIG.test.chase_days)
			unwant(true)
			E.he(words("called"))
			E.log("chase: stars " .. s .. " -> " .. E.stars() .. ", police aware of you: " .. tostring(seen()))
		end)
	end
	return true
end
local function chase_step()
	local C, t = CONFIG.chase, E.now()
	if t < chase.next then
		return
	end
	chase.next = t + 0.5
	local s, age = E.stars(), t - chase.t
	if age <= C.hold then
		if s > 0 then
			unwant(false)
		end
		return
	elseif not chase.told then
		chase.told = true
		E.log("chase: after " .. C.hold .. " s stars " .. s .. ", police aware of you: " .. tostring(seen()))
	end
	if s > 0 then
		E.log(string.format("chase: %d stars again after %.1f s: he pays you back", s, age))
		chase, st.chase = nil, 0
		emit("drug_aside", tostring(C.price))
		E.he(words("failed"))
		E.save()
	elseif age > C.back then
		E.log("chase: over, police aware of you: " .. tostring(seen()))
		chase = nil
	end
end

-- ---- What drug_badge.luau calls ------------------------------------------------------------------------------------
-- You call him, he picks up. True: this file has answered. early: he has nothing else to talk about.
function H.answer(stars)
	if st.away > 0 then
		E.say(E.name() .. "'s phone is off. He's drying out for " .. (st.away > 1440 and "a few more days." or "a little longer."))
		return true
	elseif bill then
		return true
	elseif stars > 0 then
		return chase_call(stars)
	elseif st.burn <= 0 and st.ride == 0 and (st.asked == 1 or st.missed > 0 or st.beg > 0) then
		return false      -- the envelope or the extra comes first
	end
	return menu()
end

-- Game minutes went by. True: he is away, nothing else of his moves.
function H.days(d, with)
	st.look, st.chase = math.max(0, st.look - d), math.max(0, st.chase - d)
	if st.away > 0 then
		st.away -= d
		if st.away <= 0 then
			st.away, st.habit = 0, CONFIG.dry.habit
			E.move({ CONFIG.dry.trust, 0 }, "back from drying out")
			E.fresh()
			E.he(words("back"))
			E.save()
		end
		return true
	end
	if with then
		return false
	end
	if st.habit < CONFIG.burn_from then
		if st.burn > 0 or st.ride == 1 then
			st.burn, st.ride = 0, 0
			E.log("no longer burned")
			E.he(words("better"))
			E.save()
		end
	elseif st.burn <= 0 and st.ride == 0 then
		st.burn = days(CONFIG.burn_days, CONFIG.test.burn_days)
		E.log("burned: " .. st.burn .. " game minutes to choose")
		E.he(words("burned"))
		E.say(E.name() .. " is burned. Call him to dry him out or cut him off, or leave it and hope.")
		E.save()
	elseif st.burn > 0 then
		st.burn -= d
		if st.burn <= 0 then
			st.burn, st.ride = 0, 1
			E.log("you ride it out")
			E.he(words("stay"))
			E.save()
		end
	end
	st.roll += d
	if st.roll >= (E.TEST and CONFIG.test.day or 1440) then      -- his day
		st.roll = 0
		if st.ride == 1 and math.random(100) <= CONFIG.caught then
			gives_up()
			return true
		elseif E.band() == 3 and math.random(100) <= CONFIG.gossip then
			E.say(E.someone() .. ": that friend of yours with the badge? He's talking too much. Everybody sees it.")
		end
		E.save()
	end
	return false
end

-- He has just met you.
function H.met()
	if E.TEST then
		st.trust, st.habit = CONFIG.test.trust, CONFIG.test.habit
		E.log("test: trust " .. st.trust .. ", habit " .. st.habit)
	end
end

local function list_step()
	if ListMenu.is_open() then
		local event, row = ListMenu.update()
		if event == "picked" then
			local act = shown and shown[row]
			shown = nil
			if act then
				act()
			end
		elseif event == "back" then
			shown = nil
		elseif E.stars() > 0 then
			shown = nil
			ListMenu.close()
		end
		return
	end
	if want == nil then
		return
	end
	if E.now() - want.t > CONFIG.put_away or E.stars() > 0 or E.busy() then
		want = nil
		return
	end
	local phone = E.q("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", E.me())
	local car = E.q("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", E.me(), false)
	if (type(phone) == "number" and phone ~= -1) or car == true or car == 1 then
		if not want.told and E.now() - want.t > 1.5 then
			want.told = true
			E.say((car == true or car == 1) and "Get out of the car and put the phone away to choose." or "Put the phone away to choose.")
		end
		return
	end
	local w = want
	want = nil
	local ok, why = ListMenu.open(w.rows)
	if ok then
		shown = w.acts
	else
		E.log("no list: " .. tostring(why))
		E.he("Bad line. Call me again.")
	end
end

-- Every tick.
local asked_at = -1000
function H.step()
	local t = E.now()
	if bill then
		bill_step()
	end
	if chase then
		chase_step()
	end
	while #notes > 0 do
		local n = table.remove(notes, 1)
		note(n[1], n[2])
	end
	for i = #due, 1, -1 do
		local o = due[i]
		if o.job ~= nil and o.job ~= job or st.known ~= 1 then
			table.remove(due, i)
		elseif t >= o.at then
			table.remove(due, i)
			E.he(o.text)
		end
	end
	if st.known == 1 and t - asked_at >= 10 then      -- what is watched, who is talking
		asked_at = t
		emit("drug_raids", "list|")
		emit("drug_snitch_ask", "")
	end
	list_step()
end

function H.stop()
	want, shown = nil, nil
	if ListMenu and ListMenu.is_open() then
		ListMenu.close()
	end
end

function H.init(env)
	local ok, lib = pcall(require, "list_menu_helpers")
	if not ok or type(lib) ~= "table" then
		env.log("list_menu_helpers.luau is missing: he only takes his envelope")
		return nil
	end
	E, st, ListMenu = env, env.st, lib
	for _, name in { "drug_raid_due", "drug_watch", "drug_uc", "drug_job_done", "drug_snitch_told" } do
		hear(name)
	end
	return H
end

return H
