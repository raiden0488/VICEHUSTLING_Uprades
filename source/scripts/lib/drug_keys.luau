-- FORK ADDITION: the buttons of the mod, in one place (VISE Luau library, used by drug_menu, drug_orders,
-- drug_dropoff, drug_dealer and drug_ui).
--
-- Every action has two bindings, one for a controller and one for the keyboard. They are changed in the
-- TRAP app (page SPOTS, "Change the buttons"); drug_menu.luau keeps them (vise.storage "binds") and tells the
-- other scripts ("drug_binds"). A binding is a list of Windows key codes: the last one is pressed, the ones
-- before it are held. The controller's are the gamepad codes the helper plugin answers.
--
-- The defaults are 1.7.1's, and what came after it follows them (LB held). Buttons somebody picks himself, with one that is held, do not reach the game while a
-- customer waits for an answer (K.guard); with LB held the game's weapon wheel opens as it always did.

-- .new(): one for each script, as each has to see every press itself.
local function new()

local K = {}

K.ACTIONS = {
	-- (also: works beside the controller's default, for as long as that is not changed)
	{ id = "take", name = "Take an order", pad = "C3", key = "59", also = "C8+C3" },       -- A, or LB + A; Y
	{ id = "later", name = "Book it for later", pad = "C8+C5", key = "48" },               -- LB + X; H
	{ id = "no", name = "Ignore or cancel", pad = "C8+C4", key = "4E" },                   -- LB + B; N
	{ id = "sell", name = "Sell from the car", pad = "C9+C6", key = "59", also = "C8+C3" },   -- LT + Y, or LB + A; Y
	{ id = "deal", name = "Start/stop dealing", pad = "C8+CD", key = "11+4F" },            -- LB + D-pad left (ours: 1.7.1 has none); Ctrl + O
	{ id = "app", name = "Close TRAP", pad = "C8+CE", key = "4F" },                        -- LB + D-pad right; O
	{ id = "admin", name = "Admin menu", pad = "C8+CC", key = "72" },                      -- LB + D-pad down; F3
}
K.wait = 6           -- seconds the app waits for the new buttons

local PAD_X = { [0xC3] = "A", [0xC4] = "B", [0xC5] = "X", [0xC6] = "Y", [0xC7] = "RB", [0xC8] = "LB", [0xC9] = "LT", [0xCA] = "RT",
	[0xCB] = "Up", [0xCC] = "Down", [0xCD] = "Left", [0xCE] = "Right", [0xCF] = "Menu", [0xD0] = "View", [0xD1] = "LS", [0xD2] = "RS" }
local PAD_P = { [0xC3] = "X", [0xC4] = "O", [0xC5] = "Square", [0xC6] = "Triangle", [0xC7] = "R1", [0xC8] = "L1", [0xC9] = "L2", [0xCA] = "R2",
	[0xCF] = "Options", [0xD0] = "Create", [0xD1] = "L3", [0xD2] = "R3" }
local KEY = { [0x08] = "Backspace", [0x09] = "Tab", [0x0D] = "Enter", [0x10] = "Shift", [0x11] = "Ctrl", [0x12] = "Alt", [0x20] = "Space",
	[0x21] = "PgUp", [0x22] = "PgDn", [0x23] = "End", [0x24] = "Home", [0x25] = "Left key", [0x26] = "Up key", [0x27] = "Right key",
	[0x28] = "Down key", [0x2D] = "Insert", [0x2E] = "Delete" }
for c = 0x30, 0x39 do KEY[c] = string.char(c) end
for c = 0x41, 0x5A do KEY[c] = string.char(c) end
for c = 0x60, 0x69 do KEY[c] = "Num " .. c - 0x60 end
for c = 0x70, 0x7B do KEY[c] = "F" .. c - 0x6F end

-- What the game does with a button by itself: said when somebody picks it. (With the defaults nobody sees these.)
local GAME = { [0xC3] = "A also jumps", [0xC4] = "B also crouches", [0xC5] = "X also hits", [0xC6] = "Y also gets in and out",
	[0xC7] = "RB also takes cover", [0xC8] = "LB also opens the weapons", [0xC9] = "LT also aims", [0xCA] = "RT also shoots",
	[0xCB] = "Up also opens the phone", [0xCC] = "Down also shows the map", [0xCD] = "Left is also the radio",
	[0xCE] = "Right also sets off bombs", [0xCF] = "Menu also pauses", [0xD0] = "View also opens the map",
	[0xD1] = "LS also runs", [0xD2] = "RS also looks behind" }

local function is_pad(c)
	return c >= 0xC3 and c <= 0xD2
end
K.is_pad = is_pad

local function parse(s)
	local t = {}
	for h in string.gmatch(s or "", "%x+") do
		local c = tonumber(h, 16)
		if #t < 3 and (is_pad(c) or KEY[c] ~= nil) then
			table.insert(t, c)
		end
	end
	return t
end
local function write(t)
	local o = {}
	for i, c in t do
		o[i] = string.format("%02X", c)
	end
	return table.concat(o, "+")
end

local binds = {}         -- [id] = { pad = codes, key = codes }
local function defaults()
	for _, a in K.ACTIONS do
		binds[a.id] = { pad = parse(a.pad), key = parse(a.key) }
	end
end
defaults()

function K.encode()
	local o = {}
	for i, a in K.ACTIONS do
		o[i] = a.id .. "=" .. write(binds[a.id].pad) .. ";" .. write(binds[a.id].key)
	end
	return table.concat(o, "|")
end
function K.decode(text)
	for id, p, k in string.gmatch(tostring(text), "(%a+)=([%x+]*);([%x+]*)") do
		if binds[id] ~= nil then
			binds[id] = { pad = parse(p), key = parse(k) }
		end
	end
end
-- The buttons an action has beside its own: 1.7.1's second way, while the first is the default.
local also = {}
for _, a in K.ACTIONS do
	also[a.id] = a.also and { pad = a.pad, codes = parse(a.also) } or nil
end
function K.default(id)
	return also[id] ~= nil and write(binds[id].pad) == also[id].pad
end
local function second(id, slot)
	local s = slot == "pad" and also[id] or nil
	return s ~= nil and write(binds[id].pad) == s.pad and s.codes or nil
end

-- "RS+Down" ("R3+Down" on a PlayStation controller), "Ctrl+O"; "not set" without one.
function K.label(id, pad, ps)
	local t = binds[id][pad and "pad" or "key"]
	if #t == 0 then
		return "not set"
	end
	local o = {}
	for i, c in t do
		o[i] = (ps and PAD_P[c]) or PAD_X[c] or KEY[c] or "?"
	end
	return table.concat(o, "+")
end
-- The same for a sentence: "hold RS and press Down"; "" without one.
function K.words(id, pad, ps)
	local s = K.label(id, pad, ps)
	if s == "not set" then
		return ""
	end
	local a, b = string.match(s, "^(.+)%+([^+]+)$")
	return a ~= nil and "hold " .. a .. " and press " .. b or "press " .. s
end

-- ---- Reading them ----
local busy, menu = false, false      -- new buttons are being picked; the app or a list is open
K.hits = { pad = {}, key = {} }
local was = { pad = {}, key = {}, also = {} }

local function held(t, down)
	for i = 1, #t - 1 do
		if not down(t[i]) then
			return false
		end
	end
	return true
end
local function has(t, c)
	for _, v in t do
		if v == c then
			return true
		end
	end
	return false
end
-- Something else held too makes it another chord: Ctrl or Alt for a key, LB or a stick for a button.
local function alone(t, down)
	for _, c in is_pad(t[#t]) and { 0xC8, 0xD1, 0xD2 } or { 0x11, 0x12 } do
		if not has(t, c) and down(c) then
			return false
		end
	end
	return true
end
local function pressed(t, mem, id, down)
	local hit = false
	if #t > 0 then
		local last = t[#t]
		local now = down(last)
		if now and mem[id] == false and not busy and held(t, down) and alone(t, down) then
			-- (the open app moves with these keys; on a controller it has all the buttons. What closes it still does.)
			hit = not (menu and id ~= "app" and #t == 1 and (is_pad(last) or string.find("IJKLUO", KEY[last], 1, true) ~= nil))
		end
		mem[id] = now
	end
	return hit
end
-- Once a tick: K.hits[slot][id] is true in the tick its buttons are pressed ("one" for a single button of a
-- controller, which the game may have a use for as well; "two" for an action's second way).
function K.poll(down, slots)
	for _, slot in slots do
		for _, a in K.ACTIONS do
			local t, two = binds[a.id][slot], second(a.id, slot)
			local hit = pressed(t, was[slot], a.id, down)
			if hit and #t == 1 and is_pad(t[1]) then
				hit = "one"
			end
			if two ~= nil and pressed(two, was.also, a.id, down) then
				hit = "two"
			end
			K.hits[slot][a.id] = hit
		end
	end
	return K.hits
end

-- Was a button of the controller's pressed in this tick?
function K.any()
	for _, hit in K.hits.pad do
		if hit then
			return true
		end
	end
	return false
end

-- A controller's button that is held for one of `ids` is down: the game's own controls have to wait. Not with LB
-- (1.7.1's own, and the weapon wheel has to open).
function K.guard(down, ids)
	for _, id in ids do
		local t = binds[id].pad
		if #t > 1 and is_pad(t[1]) and not has(t, 0xC8) and held(t, down) and (has(t, 0xC9) or not down(0xC9)) then
			return true
		end
	end
	return false
end

-- ---- Telling the other scripts ----
pcall(vise.events.on, "drug_binds", function(text)
	if text == "busy" or text == "done" then
		busy = text == "busy"
	else
		K.decode(text)
		if K.changed then
			K.changed()
		end
	end
end)
pcall(vise.events.on, "drug_menu", function(text)
	menu = (tonumber(string.match(tostring(text), "|(%d+)")) or 0) > 0
end)
function K.ask()
	pcall(vise.events.emit, "drug_binds_ask", "")
end
local function tell(text)
	pcall(vise.events.emit, "drug_binds", text)
end

-- ---- Keeping and changing them (drug_menu.luau only) ----
function K.keep()
	local ok, text = pcall(vise.storage.get, "binds")
	if ok and type(text) == "string" then
		K.decode(text)
	end
	pcall(vise.events.on, "drug_binds_ask", function()
		tell(K.encode())
	end)
	tell(K.encode())
end
local function saved()
	pcall(vise.storage.set, "binds", K.encode())
	tell(K.encode())
	vise.log("drug_keys: " .. K.encode())
end

local SCAN = {}
for c = 0xC3, 0xD2 do table.insert(SCAN, c) end
for c in KEY do table.insert(SCAN, c) end
table.sort(SCAN)

-- What may not share a button: they can be wanted at the same moment.
local function taken(id, slot, text)
	for _, a in K.ACTIONS do
		local pair = (a.id == "take" and id == "sell") or (a.id == "sell" and id == "take")
		local two = second(a.id, slot)
		if a.id ~= id and not pair and text ~= "" and (write(binds[a.id][slot]) == text or two ~= nil and write(two) == text) then
			return a.name
		end
	end
	return nil
end

local cap = nil
K.note = ""
function K.pick(id, slot, now)
	cap = { id = id, slot = slot, till = now + K.wait, order = {}, clear = false }
	K.note = "Press the new buttons now."
	tell("busy")
end
function K.picking()
	return cap ~= nil and cap.id or nil
end
local function finish(note)
	cap = nil
	K.note = note
	tell("done")
end
-- Every tick while picking. First everything has to be let go (the press that chose the row); then the
-- buttons count in the order they go down, until one is let go. True when it is over.
function K.pick_step(down, now)
	local c = cap
	if c == nil then
		return true
	end
	local any, up = false, false
	for _, code in SCAN do
		local d = down(code)
		any = any or d
		if c.clear then
			local i = table.find(c.order, code)
			if d and i == nil and #c.order < 3 and not (c.slot == "key" and is_pad(code)) then
				table.insert(c.order, code)
				K.note = "Let go to keep it."
			elseif not d and i ~= nil then
				up = true
			end
		end
	end
	if not c.clear then
		c.clear = not any
		if now > c.till then
			finish("Nothing was changed.")
			return true
		end
		return false
	end
	if up then
		local t, text = c.order, write(c.order)
		local last = t[#t]
		local other = taken(c.id, c.slot, text)
		if last >= 0x10 and last <= 0x12 then
			finish("Not just Ctrl, Alt or Shift.")
		elseif c.slot == "pad" and c.id == "sell" and t[1] == 0xC6 then
			finish("Y alone gets you out.")
		elseif other ~= nil then
			finish("That is: " .. other .. ".")
		else
			binds[c.id][c.slot] = t
			saved()
			finish(is_pad(last) and #t == 1 and GAME[last] or has(t, 0xC8) and GAME[0xC8] or "Saved.")
		end
		return true
	elseif #c.order == 0 and now > c.till then
		finish("Nothing was changed.")
		return true
	end
	return false
end
function K.reset()
	defaults()
	saved()
	K.note = "The buttons are as they came."
end

return K

end

return { new = new }
