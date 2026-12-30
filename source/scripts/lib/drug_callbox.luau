-- FORK ADDITION (not in sylvester's VICEHUSTLING): the box for a call or a text, on the left under the heat bar, in the
-- mod's own letters and as large as its words need. Used by drug_ui.luau, which hands it its drawing functions.
-- It shows, in this order of importance: a voiced call (drug_calls.luau, event "drug_call_box"), a customer's order,
-- then what a gang or somebody else wrote, and the mod's own short news. The game's small card at the top right cut the words off.
local B = {}
B.CONFIG = {
	chars = 44,            -- letters in a line
	note_secs = 14,        -- how long a text that wants no answer stays
	size = 720,             -- one step of size for every so many pixels of screen height (never under 2: the heat bar's size)
}
local C = B.CONFIG
local E = nil              -- { R, T, scale = function(s, x, y), was = function() -> s, x, y, viewport }
local order, call, seat = nil, nil, nil
local notes = {}         -- the first three are on the screen

local function wrap(text)
	local list, now = {}, ""
	for word in string.gmatch(text, "%S+") do
		while #word > C.chars do
			if now ~= "" then
				table.insert(list, now)
				now = ""
			end
			table.insert(list, string.sub(word, 1, C.chars))
			word = string.sub(word, C.chars + 1)
		end
		if now ~= "" and #now + 1 + #word > C.chars then
			table.insert(list, now)
			now = word
		else
			now = now == "" and word or now .. " " .. word
		end
	end
	if now ~= "" then
		table.insert(list, now)
	end
	return list
end

-- keys: { word, button, word, button, ... }. They go on as many lines as they need.
local function make(title, words, info, keys)
	local b = { title = string.sub(string.upper(title), 1, C.chars - 6), body = wrap(words), info = {}, keys = {} }
	for _, part in info or {} do
		for _, t in wrap(part) do
			table.insert(b.info, t)
		end
	end
	local x, y = 0, 0
	for i = 1, #(keys or {}), 2 do
		local w = (#keys[i] + #keys[i + 1]) * 6 + 13
		if x > 0 and x + w > C.chars * 6 then
			x, y = 0, y + 1
		end
		table.insert(b.keys, { x = x, y = y, word = keys[i], button = keys[i + 1] })
		x += w + 10
	end
	b.h = (title ~= "" and 26 or 10) + #b.body * 12 + (#b.info > 0 and 4 + #b.info * 12 or 0) + (#b.keys > 0 and 8 + (y + 1) * 18 or 0)
	return b
end

-- A customer's order waits for an answer. who = nil: no more. calls: he rings, else he writes.
function B.order(who, calls, words, what, where, keys)
	if who == nil then
		order = nil
		return
	end
	local id = table.concat({ who, tostring(calls), words, what, where, table.concat(keys, "|") }, "|")
	if order == nil or order.id ~= id then
		order = make(who .. (calls and " is calling" or " texted you"), words, { (string.gsub(what, "%s%s+", ", ")), where }, keys)
		order.id = id
	end
end
-- A customer sits in your car and waits for his stuff. who = nil: no more.
function B.ride(who, what, keys)
	if who == nil then
		seat = nil
		return
	end
	local id = who .. "|" .. what .. "|" .. table.concat(keys, "|")
	if seat == nil or seat.id ~= id then
		seat = make(who .. " is in your car", what, nil, keys)
		seat.id = id
		vise.log("drug_callbox: " .. who .. " is in the car: the box says what to press")
	end
end
-- What somebody wrote that needs no answer.
function B.note(who, words)
	local b = make(who ~= "" and who .. " texted you" or "", words)
	b.left = who ~= "" and C.note_secs or math.clamp(3 + #words / 14, 4, 10)
	if #notes >= 8 then
		table.remove(notes, 4)      -- the oldest of those that nobody has seen yet
	end
	table.insert(notes, b)
end

local pad = false
function B.init(e)
	E = e
	-- (here, not above: who tells of a call or a text asks whether anybody listens, and shows it himself if not)
	pcall(vise.events.on, "drug_call_box", function(text)
		local kind, who, clock = string.match(tostring(text), "^(%a+)|([^|]*)|?(.*)$")
		if kind == nil then
			call = nil
		elseif kind == "ring" then
			call = make(who .. " is calling", "Incoming call...", nil, pad and { "ANSWER", "D-pad up", "IGNORE", "D-pad down" }
				or { "ANSWER", "Up", "IGNORE", "Down" })
			call.left = 3
		else
			call = make(who, "On the phone  " .. clock, nil, { "HANG UP", pad and "hold B" or "Down" })
			call.left = 3
		end
	end)
	-- "<who>|<words>": a text, or without a name just a line of news. From lib\drug_say.luau and drug_calls.luau.
	pcall(vise.events.on, "drug_box_note", function(text)
		local who, words = string.match(tostring(text), "^([^|]*)|(.*)$")
		if words ~= nil and words ~= "" then
			B.note(who, words)
		end
	end)
	return B
end
-- Every tick.
function B.step(dt, with_pad)
	pad = with_pad
	if call ~= nil then            -- (drug_calls.luau says it again every half second)
		call.left -= dt
		if call.left <= 0 then
			call = nil
		end
	end
	for i = math.min(3, #notes), 1, -1 do
		notes[i].left -= dt
		if notes[i].left <= 0 then
			table.remove(notes, i)
		end
	end
end
-- Drawn at <px, py>, pixels. bar, right: the order's time. Gives the height it took, in pixels.
local function one(b, px, py, bar, right)
	local ok, _, vh = pcall(E.viewport)
	local s = math.clamp(math.floor((ok and type(vh) == "number" and vh > 0 and vh or 1440) / C.size), 2, 5)
	local s0, x0, y0 = E.was()
	E.scale(s, px, py)
	local ok2, e = pcall(function()
		local R, T = E.R, E.T
		local w = C.chars * 6 + 24
		local timed = b == order
		R(0, 0, w, b.h + (timed and 7 or 0), 0, 0, 0, 170, 2)
		T(12, 7, b.title, 245, 96, 160, 255)
		if timed and right ~= nil then
			T(w - 12 - #right * 6, 7, right, 200, 200, 205, 255)
		end
		local y = b.title ~= "" and 22 or 5
		for _, t in b.body do
			T(12, y, t, 255, 255, 255, 255)
			y += 12
		end
		if #b.info > 0 then
			y += 4
			for _, t in b.info do
				T(12, y, t, 200, 200, 205, 255)
				y += 12
			end
		end
		y += 6
		for _, k in b.keys do
			local x, ky = 12 + k.x, y + k.y * 18
			T(x, ky, k.word, 255, 255, 255, 255)
			x += #k.word * 6 + 4
			R(x, ky - 1, #k.button * 6 + 7, 14, 255, 255, 255, 235, 3)
			T(x + 4, ky, k.button, 24, 24, 28, 255)
		end
		if timed then
			R(12, b.h + 1, w - 24, 2, 255, 255, 255, 40, 1)
			if bar > 0 then
				R(12, b.h + 1, (w - 24) * math.min(1, bar), 2, bar > 0.25 and 255 or 235, bar > 0.25 and 255 or 70, bar > 0.25 and 255 or 80, 255, 1)
			end
		end
	end)
	E.scale(s0, x0, y0)
	if not ok2 then
		error(e, 0)
	end
	return (b.h + (b == order and 7 or 0)) * s
end

-- A call and an order can be there at the same time: one under the other.
function B.draw(px, py, bar, right)
	local h = 0
	for _, b in { seat or false, call or false, order or false, notes[1] or false, notes[2] or false, notes[3] or false } do
		if b then
			h += (h > 0 and 12 or 0) + one(b, px, py + h + (h > 0 and 12 or 0), bar, right)
		end
	end
	return h
end

return B
