-- drug_reach: set 237, "reach" instead of levels.
--
-- drug_orders.luau keeps its reputation tier (1 to 4) and every script that reads it ("drug_rep")
-- works as before. What changes is how you get there and how you hear of it:
--   * the tier rises from the people you deal with as well as from the dollars earned: the plugs
--     you paid, the debts to a plug you paid back in time, the regulars on your line who are
--     loyal, the gang people who bought from you (CONFIG.need);
--   * nobody says "level": the Plug, a regular, the blocks say in their own words what opens up;
--   * the app shows how people talk about you ("Y|<standing>|<what they ask for>" on
--     "drug_state"; drug_menu.luau and drug_ui.luau show it instead of the dollars to the next).
-- A tier once reached is kept (saved as "reach"); a save from before starts at the tier its
-- dollars gave it. With CONFIG.on = false nothing here is used and the scripts are as before.
--
-- The module is a table: CONFIG, words (what the other scripts say at a closed door), and
-- make(api) for drug_orders.luau. api: log, say, on (vise.events.on), emit, get, set (the save),
-- tps, line (the customers), look (drug index, name -> model, kind), drugs.

local M = {}
local PC_ok, PC = pcall(require, "drug_plugcall")      -- FORK CHANGE: the Plug reaches you by phone (drug_calls.luau)

local CONFIG = {
	on = true,
	money = true,           -- dollars earned alone still open things, as before (false: only people do)
	-- What it takes to get to tier 2, 3 and 4 without the dollars. buys: times you paid a plug;
	-- fronts: debts to a plug paid off before his time ran out; loyal: customers on your line at
	-- loyalty `loy` or more; gang: sales to gang people. All of a row must be there.
	need = {
		[2] = { buys = 4, fronts = 0, loyal = 3, loy = 5, gang = 0 },
		[3] = { buys = 8, fronts = 3, loyal = 6, loy = 6, gang = 5 },
		[4] = { buys = 15, fronts = 8, loyal = 10, loy = 8, gang = 20 },
	},
	check_seconds = 2,      -- how often the people are counted
	first_seconds = 3,      -- after a rise, the first word comes this much later
	gap_seconds = 10,       -- and the next people's this far apart
	-- The app's line, by tier, and what people ask you for.
	standing = { "A new face out here", "People know your name", "They say you move weight", "The town runs through you" },
	asks = { "they want grams", "they want ounces", "they want pounds", "they want kilos" },
	-- Who says what when a tier is reached (%s: the name). plug: the Plug; reg: a regular;
	-- gang: the blocks; know: whoever "knows somebody" (the Plug, or the regular).
	lines = {
		[2] = {
			plug = "%s: you come back and you pay. I'll bring more for you from here on. Short one day? I can put a little on the arm.",
			reg = "%s: everybody's asking who my guy is. Can you do ounces?",
		},
		[3] = {
			plug = "%s: you've been good for my money. I'll go heavier with you now.",
			reg = "%s: my people want pounds off you.",
			gang = "Word from the blocks: their people buy from you. The boss will hear you out. Ask his men.",
			know = "%s: I know somebody. A few people looking for work: muscle, a cook, boys who'd hold a corner for you.",
		},
		[4] = {
			plug = "%s: nobody moves it like you. Whatever you need, I'll have it.",
			reg = "%s: I got people asking for kilos. Serious people.",
			know = "%s: more boys want to stand on a corner for you.",
		},
	},
}
M.CONFIG = CONFIG

-- What the other scripts say at a door that is still closed (they fall back on their own words
-- when this file is missing or switched off). Row names: 28 letters at most, no ":" or "|".
M.words = {
	corner = "Nobody will hold a corner for you yet. Somebody has to put in a word for you first.",
	corner_row = "No one to hold a corner yet",
	front_no = "%s doesn't front to people he barely knows. Come back with cash a few more times.",
	front_cap = "%s trusts you for $%d so far, and %s is $%d.",
	work = "You don't know anybody who would work for you yet.",
	supply = "The %s don't know your name. Their people have to buy from you before the boss hears it.",
	supply_boss = "%s The %s don't know your name yet. Their tax buys you their leave till then.",
	supply_row = "The boss won't see you yet",
	tut = "your name grows with the people who trust you: pay the Plug, keep your regulars, sell to the crews' people. "
		.. "Money talks too. Bigger orders and more doors follow. TRAP, ORDERS shows where you stand.",
	tut_end = "Tutorial done. Pay the Plug and keep your regulars: doors open as people trust you (TRAP, ORDERS shows where you stand).",
}

function M.make(api)
	local R = { on = CONFIG.on == true }
	local floor = nil                       -- the tier you reached, kept; nil: nothing saved yet
	local buys, fronts, gang = 0, 0, 0
	local spent, f_note, s_note = 0, nil, nil       -- kept for the step: handlers only store
	local owed, left = nil, 0               -- the debt as last heard, and the minutes it had left
	local plug_name = "The Plug"
	local why, last_who = "sale", nil       -- what happened last, and the last buyer
	local queue, next_say, next_check = {}, 0, 0
	local now = 0

	local function save()
		pcall(api.set, "reach", string.format("%d|%d|%d|%d", floor or 1, buys, fronts, gang))
	end
	do
		local ok, v = pcall(api.get, "reach")
		local a, b, c, d = string.match(type(v) == "string" and v or "", "^(%d+)|(%d+)|(%d+)|(%d+)$")
		if ok and a ~= nil then
			floor, buys, fronts, gang = math.clamp(tonumber(a), 1, 4), tonumber(b), tonumber(c), tonumber(d)
		end
	end
	pcall(api.on, "drug_plug_spent", function()
		spent += 1
	end)
	pcall(api.on, "drug_state", function(text)
		if type(text) == "string" then
			local k = string.sub(text, 1, 2)
			if k == "F|" then
				f_note = text
			elseif k == "S|" and string.sub(text, 3, 3) == "@" then
				s_note = text
			end
		end
	end)

	-- The tier for these dollars' tier `t`: never below what you reached.
	function R.of(t)
		if floor == nil then
			floor = t                       -- a save from before: it keeps what its dollars gave it
			save()
		end
		return math.max(floor, CONFIG.money and t or 1)
	end

	local function loyal(at)
		local n, best = 0, nil
		for _, c in api.line do
			if type(c) == "table" and type(c.loy) == "number" then
				n += c.loy >= at and 1 or 0
				if best == nil or c.loy > best.loy then
					best = c
				end
			end
		end
		return n, best
	end

	-- A sale went through: to whom, and "drug=grams".
	function R.sold(who, what)
		why, last_who = "sale", who
		local name = string.match(tostring(what), "^(.-)=")
		for i, d in api.drugs do
			if d.name == name then
				local ok, _, kind = pcall(api.look, i, tostring(who))
				if ok and kind == "gang" then
					gang += 1
					save()
				end
				break
			end
		end
	end

	-- Tier `t` was reached: the people say so, one after the other. True: said here.
	function R.rise(t)
		local L = CONFIG.lines[t]
		if not R.on or L == nil then
			return false
		end
		if floor == nil or t > floor then
			floor = t
			save()
		end
		local _, best = loyal(0)
		local reg = best ~= nil and best.who or (last_who ~= nil and last_who ~= "" and last_who) or "A customer"
		for _, c in api.line do
			if type(c) == "table" and c.who == last_who and best ~= nil and c.loy >= best.loy then
				reg = c.who                 -- the one you just served, if he is as loyal as any
			end
		end
		local order = why == "plug" and { "plug", "know", "reg", "gang" } or { "reg", "know", "plug", "gang" }
		local at = now + math.floor(CONFIG.first_seconds * api.tps)
		for _, k in order do
			if L[k] ~= nil then
				local who = (k == "plug" or (k == "know" and why == "plug")) and plug_name or reg
				table.insert(queue, { at = math.max(at, next_say), text = string.format(L[k], who) })
				at = math.max(at, next_say) + math.floor(CONFIG.gap_seconds * api.tps)
				next_say = at
			end
		end
		api.log("reach: " .. t .. " now, by " .. why .. " (" .. buys .. " buys, " .. fronts .. " debts paid in time, "
			.. (loyal((CONFIG.need[t] or {}).loy or 5)) .. " loyal, " .. gang .. " gang sales)")
		return true
	end

	-- The admin page moved you to tier `t`: what you reached is that, and the count starts again.
	function R.set(t)
		floor, buys, fronts, gang = t, 0, 0, 0
		queue = {}
		save()
	end

	-- The app's line.
	function R.tell(t)
		pcall(api.emit, "drug_state", "Y|" .. (CONFIG.standing[t] or "") .. "|" .. (CONFIG.asks[t] or ""))
	end

	-- Every tick, with the tier as it is. A number: the tier the people have taken you to.
	function R.step(tick, t)
		now = tick
		if spent > 0 then
			buys += spent
			spent, why = 0, "plug"
			save()
		end
		if s_note ~= nil then
			plug_name = string.match(s_note, "^S|@([^,|]+)") or plug_name
			s_note = nil
		end
		if f_note ~= nil then
			local o, m = string.match(f_note, "^F|%d|(%d+)|%d|(%d+)")
			f_note = nil
			o, m = tonumber(o), tonumber(m)
			if o ~= nil then
				if o == 0 and owed ~= nil and owed > 0 and left > 0 then
					fronts += 1             -- paid off with time to spare
					why = "plug"
					save()
				end
				owed, left = o, m or 0
			end
		end
		if queue[1] ~= nil and tick >= queue[1].at then
			local text = table.remove(queue, 1).text
			if not (PC_ok and type(PC) == "table" and PC.send(text)) then      -- FORK CHANGE: the Plug calls
				api.say(text)
			end
		end
		if tick < next_check then
			return nil
		end
		next_check = tick + math.floor(CONFIG.check_seconds * api.tps)
		if floor ~= nil and t > floor then
			floor = t
			save()
		end
		local need = CONFIG.need[t + 1]
		if need ~= nil and buys >= need.buys and fronts >= need.fronts and gang >= need.gang
			and (loyal(need.loy)) >= need.loyal then
			return t + 1
		end
		return nil
	end

	return R
end

return M
