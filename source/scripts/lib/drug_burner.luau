-- Drug Dealer: a new number (set 237, "burner"). Used by drug_orders.luau (M.orders: the work)
-- and drug_menu.luau (M.menu: the row on the app's LINE page and its "sure?").
--
-- When the police are on to you (heat HOT or worse) the LINE page's "Drop this number" gets you
-- a new phone. The people on your line who hardly know you never hear the new number; the ones
-- who do get it by word of mouth over the next game day and are back one by one; heat comes
-- down; for a while a new number sticks less often; and it cannot be done again for some days.
-- Every number is in drug_orders.luau's CONFIG.burner. Nothing here calls the game.
--
--   drug_menu  -> "drug_cmd" "b|burn|<heat level the app shows>"
--   here       -> "drug_cmd" "p|npay|<dollars>"     drug_plug.luau takes the money (BuckMe, as the app's other buys)
--   drug_plug  -> "drug_burner_paid" "1" / "0"
--   here       -> "drug_heat" "add|-<n>|a new number"     drug_dealer.luau's heat
--   here       -> "drug_state" "B|<dollars>|<too soon 0/1>|<heat level it takes>|<ticks to say yes>"
--
-- Saved by drug_orders.luau as "burner": "1;<minutes until it can be done again>;<minutes new
-- numbers stay slow>;who|model|drug|loyalty|sales|x|y|z|<minutes until they are back>;...".
local M = {}

-- x: { B = CONFIG.burner, C = CONFIG, line, DRUGS, TAG, save = line_save, find = line_find, say,
--      now = function() return tick, gm, TPS end, busy = function(c) end }
function M.orders(x)
	local B, C, line, TAG = x.B, x.C, x.line, x.TAG .. "burner: "
	-- T: game minutes counted here; cool, slow: the T until which; back: { c, at }; gm: the
	-- script's count when last looked; heat: the level drug_dealer.luau last said.
	local S = { T = 0, cool = 0, slow = 0, back = {}, gm = nil, saved = 0, last = nil, heat = nil,
		ask = nil, pay = nil, paid = nil, tell = true, was = nil }
	local U = {}

	local function save()
		local parts = { "1", tostring(math.max(0, math.ceil(S.cool - S.T))), tostring(math.max(0, math.ceil(S.slow - S.T))) }
		for _, b in S.back do
			local c = b.c
			table.insert(parts, string.format("%s|%s|%s|%d|%d|%s|%d", c.who, c.model, x.DRUGS[c.fav].name, c.loy, c.n,
				c.hx ~= nil and string.format("%.1f|%.1f|%.1f", c.hx, c.hy, c.hz) or "||", math.max(0, math.ceil(b.at - S.T))))
		end
		local text = table.concat(parts, ";")
		S.saved = S.T
		if text ~= S.last then
			S.last = text
			pcall(C.sv_set, "burner", text)
		end
	end

	do      -- what was saved; anything that does not read is left out
		local ok, text = pcall(C.sv_get, "burner")
		if ok and type(text) == "string" and string.sub(text, 1, 2) == "1;" then
			local cool, slow, rest = string.match(text, "^1;(%d+);(%d+);?(.*)$")
			S.cool, S.slow = tonumber(cool) or 0, tonumber(slow) or 0
			for item in string.gmatch(rest or "", "[^;]+") do
				local who, model, drug, loy, n, hx, hy, hz, left =
					string.match(item, "^(.-)|(.-)|(.-)|(%d+)|(%d+)|([-%d.]*)|([-%d.]*)|([-%d.]*)|(%d+)$")
				for i, d in x.DRUGS do
					if who ~= nil and d.name == drug then
						table.insert(S.back, { at = tonumber(left), c = { who = who, model = model, fav = i,
							loy = math.min(10, tonumber(loy)), n = tonumber(n), at = 0,
							hx = tonumber(hx), hy = tonumber(hy), hz = tonumber(hz) } })
					end
				end
			end
			S.last = text
		end
	end

	pcall(vise.events.on, "drug_state", function(text)      -- handlers only take note
		if type(text) == "string" and string.sub(text, 1, 2) == "H|" then
			S.heat = tonumber(string.match(text, "^H|%d+|(%d)")) or S.heat
		end
	end)
	pcall(vise.events.on, "drug_cmd", function(text)
		if type(text) == "string" and string.sub(text, 1, 7) == "b|burn|" then
			S.ask = tonumber(string.sub(text, 8)) or 0
		end
	end)
	pcall(vise.events.on, "drug_burner_paid", function(text)
		S.paid = text == "1"
	end)
	pcall(vise.events.on, "drug_ui", function(text)
		if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
			S.tell = true
		end
	end)

	-- The number goes. Whoever you are doing business with right now keeps you (they get the
	-- new one from you at the meet); of the rest the loyal come back, the others are gone.
	local function burn()
		local keep, gone = {}, 0
		for i = #line, 1, -1 do
			local c = line[i]
			if not x.busy(c) then
				table.remove(line, i)
				if c.loy >= B.keep then
					table.insert(keep, math.random(#keep + 1), c)
				else
					gone += 1
				end
			end
		end
		for i, c in keep do
			local at = i == 1 and math.random(B.back_first[1], B.back_first[2])
				or math.random(B.back_first[2], math.max(B.back_first[2], B.back_minutes))
			table.insert(S.back, { c = c, at = S.T + at })
		end
		S.cool, S.slow = S.T + B.cool_days * 1440, S.T + B.slow_days * 1440
		x.save()
		pcall(vise.events.emit, "drug_heat", "add|-" .. B.heat_drop .. "|a new number")
		vise.log(TAG .. "new number: " .. gone .. " gone for good, " .. #keep .. " will find you, " .. #line .. " kept")
		x.say(#keep > 0 and "New number. The ones who matter will find you." or "New number. Nobody has it. Start over.")
		save()
		S.tell = true
	end

	local function ask(tick, TPS)
		local level = S.heat or S.ask
		S.ask = nil
		if S.pay ~= nil then
			return
		elseif S.T < S.cool then
			x.say("You just switched numbers. Do it again and nobody keeps up.")
		elseif level < B.heat_from then
			x.say("Nobody is watching this number. Keep it.")
		elseif B.price <= 0 then
			burn()
		else
			S.pay, S.paid = tick + B.pay_wait * TPS, nil
			pcall(vise.events.emit, "drug_cmd", "p|npay|" .. B.price)
		end
	end

	-- Once a tick (drug_orders.luau's line_step).
	function U.step()
		local tick, gm, TPS = x.now()
		if S.gm ~= nil and gm > S.gm then
			S.T += gm - S.gm
		end
		S.gm = gm
		if S.ask ~= nil then
			ask(tick, TPS)
		end
		if S.pay ~= nil or S.paid == true then      -- (a payment that came in late still counts)
			if S.paid == true then
				S.pay = nil
				burn()
			elseif S.paid == false or tick > S.pay then
				if S.paid == nil then
					vise.log(TAG .. "nothing came back about the money: the number stays")
				end
				S.pay = nil
			end
			S.paid = nil
		end
		if tick % 20 ~= 7 then
			return
		end
		-- One of the loyal has the new number.
		for i = #S.back, 1, -1 do
			local b = S.back[i]
			if S.T >= b.at and #line < C.line_max then
				table.remove(S.back, i)
				if x.find(b.c.who) == nil then
					b.c.at = tick + math.random(B.back_text[1], B.back_text[2]) * TPS
					table.insert(line, b.c)
					x.save()
					vise.log(TAG .. b.c.who .. " has the new number: " .. #line .. " on your line, " .. #S.back .. " still to hear")
					x.say(b.c.who .. " got the new number. " .. #line .. " on your line.")
				else
					vise.log(TAG .. b.c.who .. " is on your line already")
				end
				save()
				break
			end
		end
		local cooling = S.T < S.cool
		if S.tell or cooling ~= S.was then
			S.tell, S.was = false, cooling
			pcall(vise.events.emit, "drug_state", string.format("B|%d|%d|%d|%d", B.price, cooling and 1 or 0, B.heat_from,
				math.floor(B.sure_seconds * TPS)))
		end
		if S.T - S.saved >= B.save_minutes and (S.last ~= nil and S.last ~= "1;0;0") then
			save()
		end
	end

	-- line_add asks: true = this one did not keep your number (new numbers are slow for a while).
	function U.slow()
		if S.T < S.slow and math.random(100) <= B.slow_pct then
			vise.log(TAG .. "someone did not keep the new number")
			return true
		end
		return false
	end

	-- Set 237 merge: true while `who` is one of the loyal ones still finding the new number.
	function U.away(who)
		for _, b in S.back do
			if b.c.who == who then
				return true
			end
		end
		return false
	end

	-- Set 234's refill asks: true while loyal ones are still on their way back.
	function U.wait()
		return #S.back > 0
	end

	return U
end

-- drug_menu.luau: the LINE page's row. The first press asks, the second within the time does it.
function M.menu()
	local U = { till = -1, can = false, level = 0 }

	function U.row(row, AT, inbox, tick, money)
		local price, cool, from, sure = string.match(inbox.B or "", "^B|(%d+)|(%d)|(%d)|(%d+)")
		if price == nil then
			return      -- drug_orders.luau has the piece switched off, or is an older one
		end
		U.level = tonumber(string.match(inbox.H or "", "^H|%d+|(%d)")) or 1
		U.can, U.sure = cool == "0" and U.level >= tonumber(from), tonumber(sure)
		if U.can and tick < U.till then
			row(AT.text, "Sure? Casuals won't follow", "again", "ui|burn2")
		else
			row(AT.text, "Drop this number", money(tonumber(price)), "ui|burn", not U.can)
		end
	end

	function U.press(cmd, tick, send)
		if U.can and not (cmd == "ui|burn2" and tick < U.till) then
			U.till = tick + (U.sure or 300)
		else
			U.till = -1
			send("b|burn|" .. U.level)
		end
	end

	return U
end

return M
