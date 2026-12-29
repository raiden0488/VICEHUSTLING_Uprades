-- Drug Dealer: customers on tick (a VISE Luau module in scripts\lib, GTA VI 1.0.2.1). Script
-- set 237 ("I get paid Friday").
--
-- Now and then a regular has no money on him at the hand-over and asks to pay later. You press
-- the hand-over once: he asks. Press it again and he takes the product and owes you; cancel the
-- order and he walks, no hard feelings. Whoever you let owe you thinks more of you. Later most
-- pay it all with their next order, some pay a part, a few stop answering. Who does what goes by
-- how well you know him (his loyalty, how often he bought, how he paid before, how much it is),
-- with a little luck on top: the app's LINE page is where you read that before you say yes.
-- LINE also lists who owes you ("Owes you": the name and the dollars). Someone who has gone
-- quiet can be cut off there (pick the name twice): he leaves your line and the money is gone,
-- and he may talk about you, which costs you standing with one other customer. Or you wait: he
-- may turn up again with money. Nothing is collected by force.
--
-- Three scripts use this file, each its own part of it:
--   drug_orders.luau   T.orders(ctx): who asks, who owes what, who pays (saved: "tick")
--   drug_dropoff.luau  T.dropoff(ctx): the ask and your answer at the hand-over
--   drug_menu.luau     T.menu(): the rows of "Owes you"
-- They talk through vise.events:
--   drug_job_tick  orders -> drop-off, just before "drug_job": "<who>" will ask
--   drug_tick      drop-off -> orders: "ask|<who>" he has asked
--   drug_state     orders -> the app: "Z|<who>:<dollars>:<gone quiet 0/1>,..." (set 237 merge: was Y, which reach uses)
--   drug_cmd       the app -> orders: "tk|<who>" the row was picked
-- A sale on tick ends as "sold|0" (drug_job_done): the grams go, no money comes.
--
-- on = false: every part answers false and the three scripts do what they did before.
-- All numbers are picks of the one who wrote this, none is the author's.

local CONFIG = {
	on = true,
	tps = 43,                -- ticks a second, roughly (as the scripts have it)
	-- Who asks. Only someone on your line with at least `loy_min` loyalty and `sales_min` sales,
	-- for an order of `g_max` grams or less that costs `amt_min` to `amt_max` dollars, who owes
	-- you nothing yet; not while `open_max` people owe you or it would bring what you are owed
	-- over `total_max` dollars; not within `gap_sales` sales of the last one who asked. Then
	-- `ask` of 100 such orders, `ask_drop` less for each point of loyalty over `loy_min` (the ones
	-- who are doing well ask less), never under `ask_floor`.
	loy_min = 4, sales_min = 3, g_max = 28, amt_min = 20, amt_max = 300,
	open_max = 4, total_max = 600, gap_sales = 4,
	ask = 14, ask_drop = 1, ask_floor = 6,
	-- At the hand-over: seconds after his ask before a second press counts as your yes (a
	-- double press says nothing); loyalty he gains for the favour, on top of the sale's own
	-- point; prop: what he took is put in his hand as he leaves (lib\drug_pack.luau, the way a
	-- sale through a car window does it; no cash comes back).
	again = 1.5, favour = 1, prop = true,
	-- Who pays. His score: loyalty x `w_loy` + sales (`sales_cap` at most) x `w_sales` + debts
	-- he paid in full x `w_paid` - times he paid late or short x `w_late` - times he went quiet
	-- x `w_dodge` - a point for every `w_amt` dollars owed, and `luck` either way. `full` or
	-- more: all of it with his next order. `part` or more: `part_lo` to `part_hi` per cent of it
	-- then, the rest stays owed. Less: he goes quiet (no texts, no walk-ups). It is looked at
	-- when he would next get in touch (`soon` seconds before), so what happened since counts.
	w_loy = 7, w_sales = 2, sales_cap = 15, w_paid = 8, w_late = 6, w_dodge = 20, w_amt = 40, luck = 10,
	full = 56, part = 42, part_lo = 40, part_hi = 70, soon = 15,
	-- Gone quiet: after `note_after` more sales of yours you notice. Every `back_after` sales he
	-- is looked at again, `back_drop` points lower each time: he may turn up with money (then he
	-- texts again `back_wait` seconds later). After `back_tries` looks he is gone for good, though
	-- his row stays until you cut him off.
	note_after = 2, back_after = 5, back_drop = 15, back_tries = 3, back_wait = 30,
	-- Cut off (the row picked twice within `pick_secs` seconds): of 100, `mouth` + `mouth_sale`
	-- for each sale he ever made with you (`mouth_max` at most), he talks: one other customer of
	-- loyalty `cool_min` or more loses `cool`.
	pick_secs = 20, mouth = 30, mouth_sale = 3, mouth_max = 80, cool = 2, cool_min = 3,
	rows = 12,               -- rows of "Owes you" at most, its heading counted
}

local ASK = {
	"%s: I'm short today. I get paid Friday. Let me owe you this one?",
	"%s: money's funny right now. Give me till Friday, you know I'm good.",
	"%s: I'm light till Friday. Let me get this one on tick?",
}
local YES = { "%s: good looking out. Friday.", "%s: I won't forget this. Friday, my word." }
local HOW = " Sell again and it's owed. Cancel and that's a no."

local T = {}

local function log(tag, text)
	pcall(vise.log, tag .. "tick: " .. text)
end

-- What a script calls never stops that script: an error is logged (once a place) and false is
-- the answer, which is "nothing to do with tick" everywhere.
local function safe(tag, name, f)
	local said = false
	return function(...)
		local ok, a = pcall(f, ...)
		if ok then
			return a
		end
		if not said then
			said = true
			log(tag, name .. " failed: " .. tostring(a))
		end
		return false
	end
end

-- ---- drug_orders.luau ---------------------------------------------------------------------
-- ctx: line (the script's own list: { who, loy, n, at, ... }), loy(c, d), drop(c), say(text),
-- get(key), set(key, value), ready() the line has been read, sales() your sales so far,
-- earn(dollars) money that counts for your reputation.
function T.orders(ctx)
	if not CONFIG.on then
		return false
	end
	local TAG = "drug_orders: "
	local TPS = CONFIG.tps
	-- debts: { who, amt, st, s0, r, n }. st: "o" owes, not looked at yet; "f" pays all with his
	-- next order; "p" pays a part then; "q" gone quiet; "g" gone for good. s0: your sales when
	-- he went quiet; r: looks since; n: 1 once you have noticed.
	-- hist[who]: { paid, late, dodged }.
	local debts, hist = {}, {}
	local last_ask = -1000       -- your sales when someone last asked
	local now, loaded, news = 0, false, true
	local asked, armed = nil, nil      -- the order under way: he has asked; he is going to
	local cmd_note = nil
	local cut_who, cut_till = nil, 0

	local function find(who)
		for _, d in debts do
			if d.who == who then
				return d
			end
		end
		return nil
	end
	local function on_line(who)
		for _, c in ctx.line do
			if c.who == who then
				return c
			end
		end
		return nil
	end
	local function away(who)        -- set 237 merge: inside, or finding your new number: still owes you
		return type(ctx.away) == "function" and ctx.away(who) == true
	end
	local function past(who)
		local h = hist[who]
		if h == nil then
			h = { paid = 0, late = 0, dodged = 0 }
			hist[who] = h
		end
		return h
	end
	local function total()
		local n = 0
		for _, d in debts do
			n += d.amt
		end
		return n
	end

	-- Saved as "<last ask>#who|dollars|state|s0|r|n;...#who|paid|late|dodged;...".
	local function save()
		local a, b = table.create(#debts), {}
		for i, d in debts do
			a[i] = string.format("%s|%d|%s|%d|%d|%d", d.who, d.amt, d.st, d.s0, d.r, d.n)
		end
		for who, h in hist do
			if h.paid + h.late + h.dodged > 0 and (on_line(who) ~= nil or away(who)) then
				table.insert(b, string.format("%s|%d|%d|%d", who, h.paid, h.late, h.dodged))
			end
		end
		table.sort(b)
		pcall(ctx.set, "tick", last_ask .. "#" .. table.concat(a, ";") .. "#" .. table.concat(b, ";"))
		news = true
	end
	local function load()
		loaded = true
		local ok, text = pcall(ctx.get, "tick")
		if not ok or type(text) ~= "string" then
			return
		end
		local n, a, b = string.match(text, "^(%-?%d+)#([^#]*)#([^#]*)$")
		if n == nil then
			log(TAG, "the saved list could not be read: nobody owes you")
			return
		end
		last_ask = math.min(tonumber(n) or -1000, ctx.sales())
		local lost = 0
		for who, amt, st, s0, r, k in string.gmatch(a, "([^|;]+)|(%d+)|(%a)|(%-?%d+)|(%d+)|(%d+)") do
			amt = tonumber(amt)
			if (on_line(who) == nil and not away(who)) or find(who) ~= nil or amt < 1 or #debts >= CONFIG.rows - 1 then
				lost += 1       -- (a line begun anew, or a save that was cut: said in the log only)
			else
				table.insert(debts, { who = who, amt = amt, st = string.find("ofpqg", st, 1, true) and st or "o",
					s0 = math.min(tonumber(s0) or 0, ctx.sales()), r = tonumber(r) or 0, n = tonumber(k) == 1 and 1 or 0 })
			end
		end
		for who, p, l, d in string.gmatch(b, "([^|;]+)|(%d+)|(%d+)|(%d+)") do
			if on_line(who) ~= nil or away(who) then
				hist[who] = { paid = tonumber(p), late = tonumber(l), dodged = tonumber(d) }
			end
		end
		if #debts > 0 or lost > 0 then
			log(TAG, #debts .. " owe you $" .. total() .. " from before" .. (lost > 0 and (" (" .. lost .. " no longer on your line: dropped)") or ""))
		end
		if lost > 0 then
			save()
		end
	end

	local function tell()
		news = false
		local parts = table.create(#debts)
		for i, d in debts do
			parts[i] = d.who .. ":" .. d.amt .. ":" .. d.n
		end
		pcall(vise.events.emit, "drug_state", "Z|" .. table.concat(parts, ","))
	end

	local function score(c, d)
		local h = past(c.who)
		return c.loy * CONFIG.w_loy + math.min(c.n, CONFIG.sales_cap) * CONFIG.w_sales + h.paid * CONFIG.w_paid
			- h.late * CONFIG.w_late - h.dodged * CONFIG.w_dodge - d.amt // CONFIG.w_amt - d.r * CONFIG.back_drop
			+ math.random(-CONFIG.luck, CONFIG.luck)
	end
	local function fate(c, d)
		local s = score(c, d)
		return s >= CONFIG.full and "f" or s >= CONFIG.part and "p" or "q", s
	end

	-- Money from him: into your wallet the way the other scripts pay (drug_dropoff.luau puts
	-- aside what does not fit), and it counts as earned.
	local function pay(n)
		pcall(vise.events.emit, "drug_aside", tostring(n))
		pcall(ctx.earn, n)
	end
	local function drop(d)
		local i = table.find(debts, d)
		if i ~= nil then
			table.remove(debts, i)
		end
	end
	-- He pays what he decided: "f" all of it, "p" a part (in fives). True when nothing is owed after.
	local function settle(c, d, st)
		local part = math.max(5, math.floor(d.amt * math.random(CONFIG.part_lo, CONFIG.part_hi) / 100 / 5 + 0.5) * 5)
		if st == "f" or part >= d.amt then
			pay(d.amt)
			log(TAG, c.who .. " paid the $" .. d.amt .. " he owed")
			past(c.who).paid += 1
			drop(d)
			return true
		end
		pay(part)
		d.amt -= part
		d.st, d.n, d.r = "o", 0, 0
		past(c.who).late += 1
		log(TAG, c.who .. " paid $" .. part .. " of what he owed: $" .. d.amt .. " still owed")
		return false
	end
	-- Quiet: he does not text and does not walk up (the script asks nobody whose `at` is ahead).
	local function hush(c)
		if c.at < now + 100000000 then
			c.at = now + 1000000000
		end
	end

	-- Once a second: the people who owe you.
	local function look()
		for i = #debts, 1, -1 do
			local d = debts[i]
			local c = on_line(d.who)
			if c == nil and away(d.who) then
				-- inside, or finding your new number: the debt waits for him
			elseif c == nil then
				-- he left your line some other way (found another plug)
				table.remove(debts, i)
				hist[d.who] = nil
				log(TAG, d.who .. " is off your line: the $" .. d.amt .. " he owed is lost")
				ctx.say(d.who .. " is gone. So is what you were owed.")
				save()
			elseif d.st == "o" then
				if c.at - now <= CONFIG.soon * TPS then
					local s
					d.st, s = fate(c, d)
					log(TAG, c.who .. " (loyalty " .. c.loy .. ", " .. c.n .. " sales, score " .. s .. ") "
						.. (d.st == "f" and "will pay the $" .. d.amt .. " with his next order" or d.st == "p" and "will pay a part of the $" .. d.amt
							or "goes quiet on the $" .. d.amt))
					if d.st == "q" then
						d.s0, d.r, d.n = ctx.sales(), 0, 0
						past(c.who).dodged += 1
						hush(c)
					end
					save()
				end
			elseif d.st == "q" or d.st == "g" then
				hush(c)
				local k = ctx.sales() - d.s0
				if d.n == 0 and k >= CONFIG.note_after then
					d.n = 1
					ctx.say(c.who .. " ain't picking up. Still owes you.")
					save()
				end
				if d.st == "q" and k >= CONFIG.back_after * (d.r + 1) then
					d.r += 1
					local st, s = fate(c, d)
					if st == "q" then
						if d.r >= CONFIG.back_tries then
							d.st = "g"
						end
						log(TAG, c.who .. " stays quiet (look " .. d.r .. ", score " .. s .. ")" .. (d.st == "g" and ": gone for good" or ""))
					else
						c.at = now + CONFIG.back_wait * TPS
						log(TAG, c.who .. " turns up again (look " .. d.r .. ", score " .. s .. ")")
						ctx.say(settle(c, d, st) and (c.who .. ": my bad, I been ducking you. Here's all of it.")
							or (c.who .. ": my bad, I been ducking you. Here's some, rest is coming."))
					end
					save()
				end
			end
		end
	end

	-- The app's row: who owes what is on the screen already; a word on him. Someone you know
	-- has gone quiet: the second pick cuts him off.
	local function pick(who)
		local d = find(who)
		local c = d ~= nil and on_line(who) or nil
		if c == nil then
			return
		end
		if d.n ~= 1 then
			ctx.say(who .. " said Friday. Give it time.")
			return
		end
		if cut_who ~= who or now > cut_till then
			cut_who, cut_till = who, now + CONFIG.pick_secs * TPS
			ctx.say(who .. " ain't picking up. Pick the name again to cut " .. who .. " off, or wait.")
			return
		end
		cut_who = nil
		local odds = math.min(CONFIG.mouth_max, CONFIG.mouth + c.n * CONFIG.mouth_sale)
		drop(d)
		hist[who] = nil
		log(TAG, "you cut " .. who .. " off: the $" .. d.amt .. " he owed is gone")
		ctx.drop(c)
		ctx.say("You cut " .. who .. " off. That money's gone.")
		if math.random(100) <= odds then
			local other, n = nil, 0
			for _, e in ctx.line do
				if e.loy >= CONFIG.cool_min then
					n += 1
					if math.random(n) == 1 then
						other = e
					end
				end
			end
			if other ~= nil then
				log(TAG, who .. " talks about you: " .. other.who .. " cools (loyalty " .. other.loy .. " less " .. CONFIG.cool .. ")")
				ctx.loy(other, -CONFIG.cool)
				ctx.say(who .. " is running their mouth about you. " .. other.who .. " went cold.")
			end
		end
		save()
	end

	pcall(vise.events.on, "drug_tick", function(text)
		asked = type(text) == "string" and string.match(text, "^ask|(.+)$") or asked
	end)
	pcall(vise.events.on, "drug_cmd", function(text)
		if type(text) == "string" and string.sub(text, 1, 3) == "tk|" then
			cmd_note = string.sub(text, 4)
		end
	end)
	pcall(vise.events.on, "drug_ui", function(text)
		if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
			news = true
		end
	end)

	local O = {}
	-- An order starts (o: the script's own order, o.c its customer; job: the admin menu made
	-- it something else): does he ask to pay later? drug_dropoff.luau is told.
	O.offer = safe(TAG, "offer", function(o, job)
		asked, armed = nil, nil
		local c = o.c
		if not loaded or job ~= nil or c == nil or on_line(c.who) ~= c then
			return false
		end
		if c.loy < CONFIG.loy_min or c.n < CONFIG.sales_min or o.qty > CONFIG.g_max
			or o.price < CONFIG.amt_min or o.price > CONFIG.amt_max then
			return false
		end
		if find(c.who) ~= nil or #debts >= math.min(CONFIG.open_max, CONFIG.rows - 1) or total() + o.price > CONFIG.total_max
			or ctx.sales() - last_ask < CONFIG.gap_sales then
			return false
		end
		if math.random(100) > math.max(CONFIG.ask_floor, CONFIG.ask - (c.loy - CONFIG.loy_min) * CONFIG.ask_drop) then
			return false
		end
		local ok, heard = pcall(vise.events.emit, "drug_job_tick", c.who)
		if ok and type(heard) == "number" and heard > 0 then
			armed = c.who
			log(TAG, c.who .. " (loyalty " .. c.loy .. ", " .. c.n .. " sales) will ask to owe you the $" .. o.price)
		end
		return armed ~= nil
	end)
	-- A sale to someone on your line is done (price 0: on tick; j: the order).
	O.sold = safe(TAG, "sold", function(c, price, j)
		local did = asked == c.who
		asked, armed = nil, nil
		if price == 0 then
			if did and j ~= nil and (j.price or 0) > 0 and find(c.who) == nil then
				table.insert(debts, { who = c.who, amt = j.price, st = "o", s0 = ctx.sales(), r = 0, n = 0 })
				last_ask = ctx.sales()
				log(TAG, c.who .. " owes you $" .. j.price .. " (" .. #debts .. " owe you $" .. total() .. ")")
				ctx.loy(c, CONFIG.favour)
				save()
			end
			return true
		end
		local d = find(c.who)
		if d == nil then
			return false
		end
		-- He bought again: now is when he pays. Not looked at yet, or quiet and here all the
		-- same: looked at now, and "quiet" is only "next time".
		local st = d.st
		if st ~= "f" and st ~= "p" then
			st = fate(c, d)
			if d.st ~= "o" then
				c.at = now + CONFIG.back_wait * TPS
			end
		end
		if st == "q" then
			d.st, d.n = "o", 0
			past(c.who).late += 1
			log(TAG, c.who .. " bought again and paid nothing of the $" .. d.amt .. " he owes")
			ctx.say(c.who .. ": I got you next time, I swear.")
		elseif settle(c, d, st) then
			ctx.say(c.who .. " squared up. All of it.")
		else
			ctx.say(c.who .. " paid some of it back. Says the rest is coming.")
		end
		save()
		return true
	end)
	-- An order fell through: true when he had asked to owe you (your no: no loyalty is lost).
	O.refused = safe(TAG, "refused", function(c)
		local did = asked == c.who
		asked, armed = nil, nil
		if did then
			log(TAG, "you said no to " .. c.who .. ": he walks, no loyalty lost")
		end
		return did
	end)
	-- Every tick.
	O.step = safe(TAG, "step", function(tick)
		now = tick
		if not ctx.ready() then
			return false
		end
		if not loaded then
			load()
		end
		if cmd_note ~= nil then
			local who = cmd_note
			cmd_note = nil
			pick(who)
		end
		if tick % TPS == 11 then
			look()
		end
		if (news and tick % 20 == 9) or tick % 1200 == 650 then
			tell()
		end
		return true
	end)
	return O
end

-- ---- drug_dropoff.luau --------------------------------------------------------------------
-- ctx: say(text), done(result, text) the order is over, pack() lib\drug_pack.luau's table or
-- nil, where() -> x, y, z you.
function T.dropoff(ctx)
	if not CONFIG.on then
		return false
	end
	local TAG = "drug_dropoff: "
	local mark, armed, asked_at = nil, nil, nil
	pcall(vise.events.on, "drug_job_tick", function(text)
		mark = type(text) == "string" and text or nil
	end)
	pcall(vise.events.on, "drug_job", function(text)
		local who = type(text) == "string" and string.match(text, "^(.-)|") or nil
		armed = (mark ~= nil and mark == who) and who or nil
		mark, asked_at = nil, nil
	end)
	local D = {}
	-- The hand-over was pressed (job: the script's order; ped: you; tick). True: tick has it,
	-- no money is asked for. The first press is his ask, a later one your yes.
	D.hand = safe(TAG, "hand", function(job, ped, tick)
		if armed == nil or job == nil or job.who ~= armed or job.cop then
			return false
		end
		if asked_at == nil then
			asked_at = tick
			pcall(vise.events.emit, "drug_tick", "ask|" .. job.who)
			log(TAG, job.who .. " asks to pay later for " .. job.qty .. " g of " .. job.name .. " ($" .. job.price .. ")")
			ctx.say(string.format(ASK[math.random(#ASK)], job.who) .. HOW)
			return true
		end
		if tick - asked_at < CONFIG.again * CONFIG.tps then
			return true
		end
		armed = nil
		local who, name, qty, price = job.who, job.name, job.qty, job.price
		local ok, heard = pcall(vise.events.emit, "drug_sold", name .. "=" .. qty)
		if not ok or type(heard) ~= "number" or heard < 1 then
			log(TAG, "drug_dealer.luau is not running: the stash was not updated")
		end
		local p = CONFIG.prop and ctx.pack() or nil
		if type(p) == "table" and type(p.car) == "function" then
			local x, y, z = ctx.where()
			pcall(p.car, name, qty, x, y, z)
		end
		log(TAG, who .. " takes " .. qty .. " g of " .. name .. " and owes $" .. price)
		ctx.done("sold|0", string.format(YES[math.random(#YES)], who))
		return true
	end)
	return D
end

-- ---- drug_menu.luau -----------------------------------------------------------------------
function T.menu()
	if not CONFIG.on then
		return false
	end
	local M = {}
	-- The rows of "Owes you" (text: the last "Z|..."; row: the script's row maker; at: the
	-- rows' picture; money: its way of writing dollars). Nobody owes: no rows.
	M.rows = safe("drug_menu: ", "rows", function(text, row, at, money)
		local who, amt, quiet, n, sum = {}, {}, {}, 0, 0
		for w, a, q in string.gmatch(type(text) == "string" and string.sub(text, 3) or "", "([^,:|]+):(%d+):(%d)") do
			if n < CONFIG.rows - 1 then
				n += 1
				who[n], amt[n], quiet[n] = string.sub(w, 1, 28), tonumber(a), q == "1"
				sum += amt[n]
			end
		end
		if n == 0 then
			return false
		end
		row(at, "Owes you", money(sum), nil, true)
		for i = 1, n do
			row(at, who[i], money(amt[i]) .. (quiet[i] and "   quiet" or ""), "tk|" .. who[i], false)
		end
		return true
	end)
	return M
end

return T
