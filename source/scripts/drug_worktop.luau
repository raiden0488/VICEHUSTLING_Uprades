-- drug_worktop.luau (FORK ADDITION): the Cooker's and the drug lab's menu as ONE panel,
-- in place of the three lists inside each other (what to do, which drug, how much).
--   one row for each drug you have anything of: in your bag (the game's items), loose on you, stashed here
--   D-pad left / right   take out of the stash / stash, the amount set with LB / RB (1, 5, 25, 100, all)
--   X                    break one of the bag's down (held: all of them)      Y   pack one (joint, baggie)
--   the rows under the drugs: Cook, Stretch your product, Move this Cooker / Remove this drug lab
-- Drawn with VISE's scripts\lib\ui_kit.luau (the game's own font and button icons).
-- drug_dealer.luau asks for it ("drug_worktop" "open") and sends what there is ("s|..."); this file only sends back
-- what the old list sent ("drug_cmd" "k|...") and "drug_worktop_cmd". Delete this file and the old lists are back.
local CONFIG = {
	size = 3,                          -- which amount a press moves to start on (kept between visits); the amounts
	                                   -- follow your dealer level: lib\drug_units.luau
	width = 700,                       -- in the kit's units: the screen is 1080 high
	right = 80,                        -- the gap to the screen's right edge
	row = 50,                          -- a row's height
	rows = 6,                          -- drug rows shown at once (more: the list moves along; the game shows 400 pieces a frame)
	hold = 0.5,                        -- seconds X is held for "all of them"
}
local TAG = "drug_worktop: "
-- In drug_dealer.luau's order. pack: what Y makes of a gram; whole = false: the game has no item to break down.
local DRUGS = {
	{ name = "Weed", pack = "Roll a joint" }, { name = "Cocaine", pack = "Pack a baggie" }, { name = "Acid", pack = "Pack a baggie" },
	{ name = "Crystal" }, { name = "MDMA" }, { name = "Shrooms" }, { name = "Percocets" }, { name = "Purple Drank", each = true },
	{ name = "THC Vapes", each = true }, { name = "Steroids" }, { name = "Crack", whole = false },
}

local ok_ui, UI = pcall(require, "ui_kit")
if not ok_ui or type(UI) ~= "table" then
	vise.log(TAG .. "VISE's scripts\\lib\\ui_kit.luau did not load (" .. string.sub(tostring(UI), 1, 120) .. "): the old lists stay")
	return
end
local Draw, Input, Look, Parts = UI.draw, UI.input, UI.look, UI.parts
-- Weights as your dealer level reads them (grams, then ounces, pounds, kilos).
local ok_u, UNITS = pcall(require, "drug_units")
if not ok_u or type(UNITS) ~= "table" then
	vise.log(TAG .. "scripts\\lib\\drug_units.luau did not load: weights stay in grams")
	UNITS = { show = function(n) return n .. " g" end,
		steps = function() return { { 1, "1 g" }, { 5, "5 g" }, { 25, "25 g" }, { 100, "100 g" }, { 0, "ALL" } } end }
end

local S = {
	open = false, ready = false, cooker = true, busy = false,
	bag = {}, loose = {}, kept = {}, pct = {},
	rows = {}, seen = {}, at = 1, top = 1, size = CONFIG.size,
	tier = 1, asked = 0, linger = 0, x_held = false, x_all = false, note = "", note_t = 0,
}
for i in DRUGS do
	S.bag[i], S.loose[i], S.kept[i], S.pct[i] = 0, 0, 0, 100
end
do
	local ok, v = pcall(vise.storage.get, "size")
	v = ok and tonumber(v) or nil
	if v ~= nil and v >= 1 and v <= 5 then
		S.size = v
	end
	ok, v = pcall(vise.storage.get, "tier")
	S.tier = math.clamp(ok and tonumber(v) or 1, 1, 4)
end
-- Your dealer level (drug_orders.luau says it when it changes; kept, as this file may load after it was said).
pcall(vise.events.on, "drug_rep", function(text)
	local t = tonumber(text)
	if t ~= nil and t >= 1 and t <= 4 and t ~= S.tier then
		S.tier = t
		pcall(vise.storage.set, "tier", t)
	end
end)
local tick = 0

local function send(event, text)
	local ok, heard = pcall(vise.events.emit, event, text)
	return ok and type(heard) == "number" and heard >= 1
end

-- The rows as they stand: the drugs you have anything of (one that runs out stays until the panel closes, so the
-- rows do not jump under your thumb), then what else the place does.
local function rows_build()
	local rows = {}
	for i in DRUGS do
		if S.bag[i] > 0 or S.loose[i] > 0 or S.kept[i] > 0 then
			S.seen[i] = true
		end
		if S.seen[i] then
			table.insert(rows, { drug = i })
		end
	end
	S.drugs = #rows
	if not S.cooker then
		table.insert(rows, { act = "cook", t = "Cook" })
	end
	table.insert(rows, { act = "cut", t = "Stretch your product" })
	table.insert(rows, S.cooker and { act = "move", t = "Move the Cooker to where you stand" } or { act = "mark", t = "Remove this drug lab" })
	S.rows = rows
	S.at = math.clamp(S.at, 1, #rows)
end

local function csv(text, into)
	local i = 0
	for n in string.gmatch(text, "[^,]+") do
		i += 1
		if into[i] ~= nil then
			into[i] = tonumber(n) or 0
		end
	end
end

local panel = { blur = false }

local function close(tell)
	if not S.open then
		return
	end
	S.open, S.linger = false, 40
	if tell then
		send("drug_worktop_cmd", "close")
	end
	pcall(UI.unfocus, panel)
end

pcall(vise.events.on, "drug_worktop", function(text)
	text = tostring(text)
	if text == "open" then
		send("drug_worktop_cmd", "here")
		if not S.open then
			S.open, S.ready, S.asked, S.at, S.top = true, false, tick, 1, 1
			S.x_held, S.x_all, S.note, S.note_t = false, false, "", 0
			table.clear(S.seen)
			pcall(UI.focus, panel)
		end
	elseif text == "x" then
		close(false)
	elseif string.sub(text, 1, 2) == "s|" then
		local kind, bag, loose, kept, pct, busy = string.match(text, "^s|(%a)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|(%d)")
		if kind == nil then
			return
		end
		S.cooker, S.busy = kind == "C", busy == "1"
		csv(bag, S.bag)
		csv(loose, S.loose)
		csv(kept, S.kept)
		csv(pct, S.pct)
		local first = not S.ready
		S.ready = true
		rows_build()
		if first then      -- stand on the first drug there is something to do with
			S.at = 1
		end
	end
end)

local function note(text)
	S.note, S.note_t = text, 2.5
end

local function amount(i, n)
	return DRUGS[i].each and tostring(n) or UNITS.show(n, S.tier)
end

-- One tick of buttons; false closes the panel. At most one thing is sent a tick (drug_dealer.luau keeps one).
function panel:update(dt)
	if not S.open then
		return false
	end
	S.note_t = math.max(0, S.note_t - dt)
	if Input.pressed("back") then
		close(true)
		return false
	end
	if not S.ready then
		return true
	end
	local n = #S.rows
	if Input.pressed("up") then
		S.at = (S.at - 2) % n + 1
	elseif Input.pressed("down") then
		S.at = S.at % n + 1
	end
	if S.at <= S.drugs then
		if S.at < S.top then
			S.top = S.at
		elseif S.at > S.top + CONFIG.rows - 1 then
			S.top = S.at - CONFIG.rows + 1
		end
	end
	if Input.pressed("tab_left") or Input.pressed("tab_right") then
		S.size = math.clamp(S.size + (Input.pressed("tab_right") and 1 or -1), 1, #UNITS.steps(S.tier))
		pcall(vise.storage.set, "size", S.size)
		return true
	end
	local row = S.rows[S.at]
	if row == nil then
		return true
	end
	if row.act then
		if Input.pressed("accept") then
			if row.act == "mark" then
				UI.confirm("Remove this drug lab?", "What is stashed in it stays with the place. You can set a lab up here again from the TRAP app.", function(yes)
					if yes then
						send("drug_worktop_cmd", "mark")
						close(true)
					end
				end, { options = { "Remove it", "Keep it" }, background = false })
			else
				local act = row.act
				close(false)      -- (drug_dealer.luau closes its side as it hears the row)
				send("drug_worktop_cmd", act)
				return false
			end
		end
		return true
	end
	local i = row.drug
	local steps = UNITS.steps(S.tier)
	local size = (steps[S.size] or steps[#steps])[1]
	local by = size > 0 and "|" .. size or ""
	if Input.pressed("right") or Input.pressed("accept") then
		if S.loose[i] > 0 then
			send("drug_cmd", "k|store|" .. i .. by)
		else
			note("No loose " .. DRUGS[i].name .. " on you" .. (S.bag[i] > 0 and ": break some down first." or "."))
		end
		return true
	elseif Input.pressed("left") then
		if S.kept[i] > 0 then
			send("drug_cmd", "k|take|" .. i .. by)
		else
			note("No " .. DRUGS[i].name .. " is stashed here.")
		end
		return true
	elseif Input.pressed("extra") then
		if DRUGS[i].pack == nil then
			note(DRUGS[i].name .. " has no smaller size to pack into.")
		elseif S.loose[i] < 1 then
			note("No loose " .. DRUGS[i].name .. " on you to pack.")
		elseif S.busy then
			note("Still working on the last one...")
		else
			send("drug_cmd", "k|pack|" .. i)
		end
		return true
	end
	-- X: let go soon = one, held = all of them
	local held = Input.state.held.alt
	if held ~= nil then
		if not S.x_held then
			S.x_held, S.x_all = true, false
		elseif not S.x_all and held >= CONFIG.hold then
			S.x_all = true
			if S.bag[i] > 0 and not S.busy then
				send("drug_cmd", "k|all|" .. i)
			end
		end
	elseif S.x_held then
		S.x_held = false
		if not S.x_all then
			if DRUGS[i].whole == false then
				note("Crack is cooked, not bought: there is nothing to break down.")
			elseif S.bag[i] < 1 then
				note("No " .. DRUGS[i].name .. " in your bag to break down.")
			elseif S.busy then
				note("Still working on the last one...")
			else
				send("drug_cmd", "k|break|" .. i)
			end
		end
	end
	return true
end

-- A button's picture with its words after it; returns where the next one starts.
local function hint(button, words, x, mid, color)
	local H = 26
	local bw, bh = Draw.button_size(button, H)
	Draw.icon(button, x, mid - bh / 2, bw, bh)
	local size = Draw.cap_size(13, "plain")
	local w = Draw.text(words, x + bw + 8, mid - 6.5, { size = size, color = color, capline = true })
	return x + bw + 8 + w + 22
end

function panel:draw(on_top)
	if not S.open or on_top == false then      -- (under the "remove it?" question nothing is drawn: the game shows 400 pieces a frame)
		return
	end
	local C = Look.colors
	local W, RH, PAD = CONFIG.width, CONFIG.row, 28
	local shown = math.min(S.drugs or 0, CONFIG.rows)
	local acts = #S.rows - (S.drugs or 0)
	local head, cols, strip, foot = 84, 40, 62, 56
	local body = math.max(shown, 1) * RH
	local h = head + cols + body + strip + acts * RH + 12 + foot
	local x = Draw.width() - CONFIG.right - W
	local y = math.max(30, (Draw.height() - h) / 2)
	local pink, dim, text, ink = C.pink, C.off, C.text, C.ink
	Draw.shadow(x, y, W, h, 26, { 0, 0, 0, 0.5 })
	Draw.rect(x, y, W, h, { 18, 18, 26, 0.93 })
	-- the name, and the game's pink rule under it
	Draw.text(S.cooker and "COOKER" or "DRUG LAB", x + PAD, y + 26, { size = Draw.cap_size(30, "condensed"), face = "condensed",
		color = text, capline = true, tracking = 1.6 })
	Draw.rect(x, y + head - 4, W * 0.5, 4, pink)
	Draw.shape("fade_right", x + W * 0.5, y + head - 4, W * 0.5, 4, pink)
	if not S.ready then
		return
	end
	-- the three piles
	local c1, c2, c3 = x + 340, x + 500, x + W - PAD      -- right edges: bag, loose, stashed
	local small = Draw.cap_size(11, "condensed")
	local cy = y + head + 17
	for _, c in { { "BAG", c1 }, { "ON YOU", c2 }, { "STASHED HERE", c3 } } do
		Draw.text(c[1], c[2], cy, { size = small, face = "condensed", color = dim, capline = true, align = "right", tracking = 1.4 })
	end
	local ry = y + head + cols
	local rsize = Draw.cap_size(17, "plain")
	if shown == 0 then
		Draw.text("Nothing on you and nothing stashed here.", x + PAD, ry + RH / 2 - 8.5, { size = rsize, color = dim, capline = true })
	end
	for k = 1, shown do
		local r = S.top + k - 1
		local i = S.rows[r].drug
		local top = ry + (k - 1) * RH
		local on = r == S.at
		local col = on and ink or text
		local off = on and { 32, 32, 44, 0.45 } or { 255, 255, 255, 0.3 }
		if on then
			Draw.rect(x, top, W, RH, text)      -- (plain white: the game's bar runs out to grey under the right-hand numbers)
		end
		local ty = top + RH / 2 - 8.5
		Draw.text(DRUGS[i].name, x + PAD, ty, { size = rsize, color = col, capline = true })
		if DRUGS[i].whole == false then
			Draw.rect(c1 - 14, top + RH / 2 - 1, 14, 2, off)
		else
			Draw.text(tostring(S.bag[i]), c1, ty, { size = rsize, color = S.bag[i] > 0 and col or off, capline = true, align = "right" })
		end
		Draw.text(amount(i, S.loose[i]), c2, ty, { size = rsize, color = S.loose[i] > 0 and col or off, capline = true, align = "right" })
		Draw.text(amount(i, S.kept[i]), c3, ty, { size = rsize, color = S.kept[i] > 0 and col or off, capline = true, align = "right" })
		if on then
			-- which way product can go from here: out of the bag (X), and between you and the stash
			local mid = top + RH / 2
			local hot = { 200, 50, 110, 1 }
			if S.bag[i] > 0 and DRUGS[i].whole ~= false then
				Draw.shape("arrow", c1 + 24, mid - 7, 14, 14, hot)
			end
			local gx = (c2 + c3) / 2 - 34
			Draw.shape("chevron_left", gx - 20, mid - 10, 20, 20, S.kept[i] > 0 and hot or off)
			Draw.shape("chevron_right", gx + 4, mid - 10, 20, 20, S.loose[i] > 0 and hot or off)
			if S.pct[i] < 100 and S.loose[i] > 0 then      -- stepped on: how pure what you carry is
				Draw.text(S.pct[i] .. "%", c2 - 86, top + RH / 2 - 5.5, { size = small, face = "condensed", color = off, capline = true, align = "right" })
			end
		end
	end
	if (S.drugs or 0) > CONFIG.rows then
		Parts.thumb(x + W - 8, ry, ry + body, S.top - 1, CONFIG.rows, S.drugs)
	end
	-- how much a press moves
	local sy = ry + body
	Draw.rect(x + PAD, sy, W - PAD * 2, 1, C.divider)
	local mid = sy + strip / 2
	local bw, bh = Draw.button_size("btn_lb", 26)
	Draw.icon("btn_lb", x + PAD, mid - bh / 2, bw, bh)
	local bx = x + PAD + bw + 14
	for k, step in UNITS.steps(S.tier) do
		local word = step[2]
		local w = math.max(54, Draw.measure(word, rsize, "plain") + 28)
		if k == S.size then
			Draw.round_rect(bx, mid - 17, w, 34, 5, pink)
		else
			Draw.frame(bx, mid - 17, w, 34, 1.5, C.tab_edge)
		end
		Draw.text(word, bx + w / 2, mid - 8.5, { size = rsize, color = k == S.size and ink or text, capline = true, align = "center" })
		bx += w + 8
	end
	local rw, rh = Draw.button_size("btn_rb", 26)
	Draw.icon("btn_rb", bx + 6, mid - rh / 2, rw, rh)
	Draw.text("PER PRESS", c3, mid - 5.5, { size = small, face = "condensed", color = dim, capline = true, align = "right", tracking = 1.4 })
	-- what else the place does
	local ay = sy + strip
	Draw.rect(x + PAD, ay, W - PAD * 2, 1, C.divider)
	ay += 6
	for k = 1, acts do
		local r = (S.drugs or 0) + k
		local top = ay + (k - 1) * RH
		if r == S.at then
			Parts.highlight(x, top, W, RH)
		end
		Draw.text(S.rows[r].t, x + PAD, top + RH / 2 - 8.5, { size = rsize, color = r == S.at and ink or text, capline = true })
	end
	-- the buttons (or a word on why nothing happened)
	local fy = ay + acts * RH + 6
	Draw.rect(x + PAD, fy, W - PAD * 2, 1, C.divider)
	local fm = fy + foot / 2
	if Draw.full() then
		return
	end
	if S.note_t > 0 then
		Draw.text(S.note, x + PAD, fm - 6.5, { size = Draw.cap_size(13, "plain"), color = text, capline = true, max_width = W - PAD * 2 })
		return
	end
	local hx = x + PAD
	local row = S.rows[S.at]
	if row ~= nil and row.drug then
		hx = hint("btn_dpad", "Take out / Stash", hx, fm, text)
		if DRUGS[row.drug].whole ~= false then
			hx = hint("btn_x", "Break down", hx, fm, S.bag[row.drug] > 0 and text or dim)
		end
		if DRUGS[row.drug].pack then
			hx = hint("btn_y", DRUGS[row.drug].pack, hx, fm, S.loose[row.drug] > 0 and text or dim)
		end
	else
		hx = hint("btn_a", "Select", hx, fm, text)
	end
	hint("btn_b", "Close", hx, fm, text)
end

vise.on_tick(function(dt)
	tick += 1
	if S.open and not S.ready and tick - S.asked > 90 then
		vise.log(TAG .. "drug_dealer.luau did not say what there is: closed")
		close(true)
	end
	if S.open or S.linger > 0 then
		S.linger = math.max(0, S.linger - 1)
		UI.tick(type(dt) == "number" and dt or nil)
	end
end)
vise.log(TAG .. "ready: the Cooker's and the drug lab's menu is one panel (delete scripts\\drug_worktop.luau for the old lists)")
