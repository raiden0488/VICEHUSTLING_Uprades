-- drug_loyalty: how a customer's standing reads and sounds (script set 237, "loyalty").
--
-- drug_orders.luau keeps a loyalty of 0 to 10 for everyone on your line (c.loy), saved and
-- logged as before. Nothing of that changes here. This lib is only what the player gets to
-- see and hear of it:
--   - the TRAP app's LINE page shows a word for the number (drug_menu.luau: L.row, L.note);
--   - a customer's text is worded by standing (L.text): a new one is wary, a regular is brief,
--     one who is slipping away says so. Someone who has bought before and sits in the middle
--     keeps the texts the mod always had;
--   - at the hand-over they sometimes say a word (L.sold), always when their standing went up;
--   - the first time someone drops to the lowest standing they tell you (L.moved);
--   - a text you did not answer costs nothing when you were plainly busy (L.let): a hand-over
--     going on, orders already waiting for you, or the quiet time of a mission or a load.
--     Before, every unanswered text cost a point.
-- With CONFIG.on = false (or this file missing) both scripts do exactly what they did before.
-- Every number is my pick.

local L = {}

L.CONFIG = {
	on = true,
	-- Standing by loyalty. slip and cool: this or less. regular, solid, family: this or more
	-- (regular = drug_orders.luau's CONFIG.trusted, 5: they never rob you). In between: "new"
	-- with no sale yet, "comes back" after one.
	slip = 1, cool = 2, regular = 5, solid = 7, family = 9,
	words = { "slipping", "cooling", "new", "comes back", "regular", "solid", "family" },
	note = "Regulars never rob you.",        -- the LINE page's second line (was "Loyalty 5+ never robs you.")
	talk = 35,          -- of 100 sales to someone on your line: they say a word at the hand-over
	                    -- (always when their standing went up)
	busy_queue = 1,     -- orders waiting for you (not the one under way) from which a text you
	                    -- left unanswered costs nothing
}
local C = L.CONFIG

-- Their texts: the order ("3 g of Weed") and the dollars go in. No "|" (the screen scripts
-- split on it). Band 4 (comes back) has none: drug_orders.luau's own lines stay.
local TEXTS = {
	{ "last time I'm asking. %s, $%d", "you still doing this or what? %s, $%d", "been hitting you up. %s for $%d, yes or no" },
	{ "you been hard to reach. %s, $%d", "you around this time? need %s, $%d" },
	{ "this the right number? looking for %s. got $%d", "got your number off a friend. %s, $%d. where at?",
		"hey. can I get %s? $%d. somewhere open" },
	{},
	{ "it's me again. %s, $%d", "%s for $%d. easy one", "need %s, $%d ready. say when" },
	{ "%s. $%d. on my way", "%s, $%d. pull up whenever", "you know who. %s, $%d" },
	{ "fam. %s when you get a sec. $%d", "it's me. %s, $%d", "%s. $%d. take your time" },
}
-- At the hand-over, by the standing they have after it.
local SOLD = {
	{ "about time.", "finally. thought you forgot about me." },
	{ "finally. thought you forgot about me.", "aight. better." },
	{ "it's all there. count it if you want.", "we good? aight. I was never here." },
	{ "good looking out.", "appreciate it. I'll hit you again." },
	{ "always on time.", "easy as ever." },
	{ "you never miss.", "don't even need to check it." },
	{ "my guy.", "love, fam." },
}
-- Their standing went up to this.
local UP = {
	nil,
	"aight. we talking again.",
	"aight. we good again.",
	"that's what's up. keeping this number.",
	"you my guy now. not calling nobody else.",
	"we been doing this a minute. you solid.",
	"you family at this point.",
}
-- Down to the lowest.
local SLIP = {
	"you been ghosting me. I got other numbers.",
	"one more time and I'm done calling.",
	"starting to think you don't want my money.",
}

local st = { hand = false, watched = false }

local function log(text)
	pcall(vise.log, "drug_orders: " .. text)
end

-- 1 slipping, 2 cooling, 3 new, 4 comes back, 5 regular, 6 solid, 7 family.
local function band(loy, n)
	loy, n = tonumber(loy) or 0, tonumber(n) or 0
	if loy <= C.slip then
		return 1
	elseif loy <= C.cool then
		return 2
	elseif loy >= C.family then
		return 7
	elseif loy >= C.solid then
		return 6
	elseif loy >= C.regular then
		return 5
	end
	return n > 0 and 4 or 3
end

local function one(list)
	return list[math.random(#list)]
end

-- The word for a loyalty and a number of sales.
function L.word(loy, n)
	return C.words[band(loy, n)] or ""
end

-- The LINE page: a row's right side, and the page's second line.
function L.row(n, loy)
	return tostring(n) .. " sold  " .. L.word(loy, n)
end
L.note = C.note

-- What customer c writes for `what` at `price`; `was` is drug_orders.luau's own line, kept
-- when there is nothing else to say.
function L.text(c, what, price, was)
	local ok, text = pcall(function()
		local set = TEXTS[band(c.loy, c.n)]
		return #set > 0 and string.format(one(set), what, price) or was
	end)
	return ok and type(text) == "string" and text or was
end

-- A sale to c went well (the point is already added, the sale counted).
function L.sold(c, say)
	pcall(function()
		local now, was = band(c.loy, c.n), band(c.loy - 1, c.n - 1)
		if now > was and UP[now] ~= nil then
			log(c.who .. " is '" .. C.words[now] .. "' now (loyalty " .. c.loy .. ")")
			say(c.who .. ": " .. UP[now])
		elseif math.random(100) <= C.talk then
			say(c.who .. ": " .. one(SOLD[now]))
		end
	end)
end

-- c's loyalty moved by d (already done). Down to the lowest standing: they say so, once.
function L.moved(c, d, say)
	pcall(function()
		if d < 0 and c.loy > 0 and band(c.loy, c.n) == 1 and band(c.loy - d, c.n) > 1 then
			log(c.who .. " is '" .. C.words[1] .. "' now (loyalty " .. c.loy .. ")")
			say(c.who .. ": " .. one(SLIP))
		end
	end)
end

-- drug_dropoff.luau says where the order under way stands ("J|...|<stage>|<paid>", "|w" behind
-- it for a walk-up): a hand-over is going on from the moment you are at the spot (or he is at
-- your car, or walking up) until it is over.
function L.watch()
	if st.watched then
		return
	end
	st.watched = true
	pcall(vise.events.on, "drug_state", function(text)
		if type(text) == "string" and string.sub(text, 1, 2) == "J|" then
			local stage, paid = string.match(text, "|(%d)|(%d)|?w?$")
			st.hand = stage ~= nil and (stage ~= "0" or paid == "1" or string.sub(text, -2) == "|w")
		end
	end)
end

-- A text from `who` was left unanswered. True: you were plainly busy, it costs nothing.
function L.let(who, queued, quiet)
	local why = quiet and "quiet time" or st.hand and "a hand-over was going on"
		or (tonumber(queued) or 0) >= C.busy_queue and (queued .. " waiting for you") or nil
	if why == nil then
		return false
	end
	log(tostring(who) .. "'s text went unanswered while you were busy (" .. why .. "): no loyalty lost")
	return true
end

return L
