-- FORK ADDITION (not in sylvester's VICEHUSTLING): the TRAP app's page TEXTS, "Encrypted": the texts people
-- sent you, kept by who sent them, so they can be read later. Used by drug_menu.luau, which draws it.
--
-- What is kept:
--   "drug_inbox"      { who, words, tag } from lib\drug_say.luau (every message it shows as a text) and
--                     drug_calls.luau (tag "call": what he said on the phone, "missed call")
--   "drug_state" "O|" a customer's order text; these go first when the list is full
--   "drug_state" "W|" a gang's text
-- Another script can add one: vise.events.emit("drug_inbox", { who = "Name", words = "what he wrote" }).
--
-- The game's own Messages app only takes texts from people in the phone's contacts, and VISE keeps
-- those in memory, so this has its own save: .data\drug_menu.json, key "inbox".
-- To undo: delete this file (the page is then gone, the rest of the app as before).

local M = {}
M.CONFIG = {
	on = true,
	max = 120,          -- messages kept in all
	per = 20,           -- and from one person
	letters = 400,      -- of one message
	save_every = 5,     -- seconds between two saves at least
	again = 20,         -- the same words from the same person within this many seconds count once
}
local C = M.CONFIG
local KEY = "inbox"
local DAYS = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
local LINE = 13             -- a line's height on the page

local list = {}             -- oldest first: { who, words, tag, when, new, order }
local came = {}             -- noted by the events, taken in step
local who_open = nil        -- whose texts are on the page
local offer = nil           -- the order text on screen: noted once
local now, save_at, unsaved = 0, 0, false

local function log(text)
	pcall(vise.log, "drug_inbox: " .. text)
end
-- The phone page has the letters from space to ~ only.
local CURLY = { ["\226\128\152"] = "'", ["\226\128\153"] = "'", ["\226\128\156"] = "\"", ["\226\128\157"] = "\"",
	["\226\128\147"] = "-", ["\226\128\148"] = "-", ["\226\128\166"] = "..." }
local function plain(s, n)
	s = string.gsub(tostring(s), "\226\128[\128-\191]", CURLY)
	s = string.gsub(s, "%s+", " ")
	s = string.gsub(s, "[^ -~]", "")
	return string.sub(string.match(s, "^ *(.-) *$") or "", 1, n)
end
local function clock()
	local N = vise.native.call
	local ok, d = pcall(N, "CLOCK::GET_CLOCK_DAY_OF_WEEK", "->i32")
	local ok2, h = pcall(N, "CLOCK::GET_CLOCK_HOURS", "->i32")
	local ok3, m = pcall(N, "CLOCK::GET_CLOCK_MINUTES", "->i32")
	if not (ok2 and ok3 and type(h) == "number" and type(m) == "number") then
		return ""
	end
	local day = ok and type(d) == "number" and DAYS[d + 1]
	return (day and day .. " " or "") .. string.format("%d:%02d %s", (h + 11) % 12 + 1, m, h < 12 and "am" or "pm")
end

-- One message a line, its parts between tabs (plain() lets neither into a part).
local function load()
	local ok, text = pcall(vise.storage.get, KEY)
	for l in string.gmatch(ok and type(text) == "string" and text or "", "[^\n]+") do
		local flag, when, tag, who, words = string.match(l, "^(%d)\t([^\t]*)\t([^\t]*)\t([^\t]+)\t([^\t]+)$")
		if flag ~= nil then
			table.insert(list, { who = who, words = words, tag = tag, when = when, new = flag == "1", order = flag == "2" })
		end
	end
end
local function save()
	local t = {}
	for i, m in list do
		t[i] = table.concat({ m.order and "2" or m.new and "1" or "0", m.when, m.tag, m.who, m.words }, "\t")
	end
	unsaved, save_at = false, now + C.save_every
	local ok, did = pcall(vise.storage.set, KEY, table.concat(t, "\n"))
	if not ok or did == false then
		log("not saved: " .. tostring(did))
	end
end

-- Takes the oldest out: from `who`, or of all (order texts before anything else).
local function trim(who)
	local at = nil
	for i, m in list do
		if (who == nil or m.who == who) and (m.order or at == nil) then
			at = i
			if m.order then
				break
			end
		end
	end
	if at ~= nil then
		table.remove(list, at)
	end
end
local function add(c)
	local who, words = plain(c.who, 28), plain(c.words, C.letters)
	if who == "" or words == "" then
		return false
	end
	local n = 0
	local last = nil
	for _, m in list do
		if m.who == who then
			n += 1
			last = m
		end
	end
	if last ~= nil and last.words == words and (c.order or (last.at ~= nil and now - last.at < C.again)) then
		return false
	end
	table.insert(list, { who = who, words = words, tag = plain(c.tag or "", 16), when = clock(), at = now,
		new = not c.order and who_open ~= who, order = c.order == true })
	if n >= C.per then
		trim(who)
	end
	while #list > C.max do
		trim(nil)
	end
	unsaved = true
	return true
end

local function note(c)
	if #came < 40 then
		table.insert(came, c)
	end
end
pcall(vise.events.on, "drug_inbox", function(m)
	if type(m) == "table" and type(m.who) == "string" and type(m.words) == "string" then
		note({ who = m.who, words = m.words, tag = type(m.tag) == "string" and m.tag or nil })
	end
end)
pcall(vise.events.on, "drug_state", function(text)
	if type(text) ~= "string" then
		return
	end
	local kind = string.sub(text, 1, 2)
	if kind == "O|" then
		local who, words = string.match(text, "^O|([^|]+)|([^|]+)|")
		local id = who and who .. "|" .. words
		if id ~= offer and id ~= nil then
			note({ who = who, words = words, order = true })
		end
		offer = id
	elseif kind == "W|" then
		local who, words = string.match(text, "^W|([^|]+)|(.+)$")
		if who ~= nil then
			note({ who = who, words = words })
		end
	end
end)

-- Every tick. True: the page has to be drawn again.
function M.step(dt)
	now += dt
	local changed = false
	if #came > 0 then
		local t = came
		came = {}
		for _, c in t do
			local ok, did = pcall(add, c)
			if not ok then
				log("a message was lost: " .. tostring(did))
			end
			changed = changed or (ok and did == true)
		end
	end
	if unsaved and now >= save_at then
		save()
	end
	return changed
end

function M.unread()
	for _, m in list do
		if m.new then
			return true
		end
	end
	return false
end
function M.reading()
	return who_open ~= nil
end
function M.open(who)
	who_open = who
	for _, m in list do
		if m.who == who and m.new then
			m.new, unsaved = false, true
		end
	end
end
-- True: somebody's texts were on the page; it goes back to the names. Second: whose.
function M.close()
	local was = who_open
	who_open = nil
	return was ~= nil, was
end

local function from(who)
	local t = {}
	for _, m in list do
		if m.who == who then
			table.insert(t, m)
		end
	end
	return t
end
-- Who wrote, the latest first: { who, last = his last message, new = how many you have not read }.
function M.people()
	local t, at = {}, {}
	for i = #list, 1, -1 do
		local m = list[i]
		local p = at[m.who]
		if p == nil then
			p = { who = m.who, last = m, new = 0 }
			at[m.who] = p
			table.insert(t, p)
		end
		p.new += m.new and 1 or 0
	end
	return t
end

-- The rows (row is drug_menu.luau's): the names, or one for each message of who_open, so that up
-- and down go through them. Returns the card's four texts.
function M.rows(row, AT)
	if who_open ~= nil then
		local t = from(who_open)
		for _ = 1, #t do
			row(AT.text, "", "", nil)
		end
		return who_open, "Encrypted", #t .. (#t == 1 and " message" or " messages"), ""
	end
	local t, n = M.people(), 0
	for _, p in t do
		n += p.new
		row(p.new > 0 and AT.text or AT.dot, p.who, p.new > 0 and p.new .. " new" or p.last.when, "ui|enc|" .. p.who)
	end
	if #t == 0 then
		row(AT.dot, "No messages yet", "", nil, true)
	end
	return "Encrypted", "Only you can read these.", n > 0 and n .. " new" or "", ""
end

local function lines(words, n, wrap)
	local t = {}
	while words ~= "" and #t < 20 do
		local a
		a, words = wrap(words, n)
		if a == "" then
			break
		end
		table.insert(t, a)
	end
	return t
end
-- who_open's messages between y and bottom, the newest lowest, with number `sel` always in sight.
-- d: drug_menu.luau's own { R, T, bub, cut, wrap, n = letters in a line }. Returns where they end.
function M.draw(d, y, bottom, sel)
	local t = from(who_open)
	local cut, high = {}, {}
	local function size(i)
		cut[i] = lines(t[i].words, d.n, d.wrap)
		high[i] = LINE * (#cut[i] + 1) + 10
		return high[i]
	end
	-- From the newest up as far as it fits; if sel is above that, from sel down.
	local first, room = #t + 1, bottom - y
	while first > 1 and size(first - 1) <= room do
		first -= 1
		room -= high[first]
	end
	if sel < first then
		first = sel
	end
	for i = first, #t do
		local m = t[i]
		local h = high[i] or size(i)
		if y + h > bottom and i > first then
			break
		end
		d.bub(y, y + 3 + LINE, 1)
		if i == sel then
			d.R(16, y + 5, 2.5, LINE - 2, 245, 96, 160, 255, 0)
		end
		d.T(21, y + 2, m.when .. (m.tag ~= "" and "  " .. m.tag or ""), 112, 114, 128, 255)
		local at = y + 3 + LINE
		for k, s in cut[i] do
			local last = k == #cut[i]
			d.bub(at, at + LINE + (last and 3 or 0), last and 3 or 2)
			if i == sel then
				d.R(16, at, 2.5, LINE - (last and 2 or 0), 245, 96, 160, 255, 0)
			end
			d.T(21, at - 1, s, 255, 255, 255, 255)
			at += LINE + (last and 3 or 0)
		end
		y += h
		d.cut(y - 4)      -- the gap between two
	end
	return y
end

pcall(vise.on_unload, function()
	if unsaved then
		save()
	end
end)
load()
log("loaded: " .. #list .. " messages kept")

return M
