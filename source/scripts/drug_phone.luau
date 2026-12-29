-- VICEHUSTLING, script set 119: the game's phone, beyond the TRAP tile (VISE 0.5.0 and later).
--
--   * The Plug is a contact in the phone's own contact list. Pick him and he "answers": a ring,
--     the game's call screen with his name where the game shows one, and his words in the
--     game's help box (where he is, what he has today). There are no voices.
--   * The phone's wallpaper is the mod's (CONFIG.wallpaper = false leaves yours alone).
--   * Once a session vise.log gets what this VISE's phone can do (the "status:" lines).
--   * Set 233 (VISE 0.9.1 and later): the game's own name of a drug item reads as the mod's
--     ("Pills" as "Percocets"), see CONFIG.names. On an older VISE the game's names stay.
--
-- Everything here is asked of VISE and may be refused: a refusal is logged once and that part
-- stays off. Nothing is written into the save. On an older VISE this file does nothing.

local CONFIG = {
	enabled = true,
	contact = true,                          -- the Plug in the contact list
	contact_name = "The Plug",
	contact_sub = "Supplier",
	contact_pic = "drug_plug_contact.png",   -- in the scripts folder
	ring_secs = 1.9,                         -- he picks up after the ring
	call_secs = 8,                           -- then the call lasts this long
	call_sound = true,                       -- scripts\drug_sounds\call.wav
	wallpaper = true,
	wallpaper_pic = "drug_wallpaper.png",
	wallpaper_blur = "drug_wallpaper_blurred.png",
	retry_secs = 10,                         -- between tries while the phone says "not yet"
	-- Set 233 ("Pills" to "Percocets"): where the mod calls one of the game's items something
	-- else, the game shows the mod's name too (vise.gameui.text_override, VISE 0.9.1; a screen
	-- reads its words when it builds). A row: the game's words, the mod's words, the text label
	-- (its hash, or its name for vise.joaat). The label is not known for sure: the one tried is
	-- the item's own id (COMMODITY_PHARMACEUTICALS), and it is only changed when the game's
	-- words under it are the row's first words (capitals aside), read with VISE::_GET_TEXT_LABEL.
	-- If they are not, nothing is changed and vise.log says what was read. false: the game's
	-- names stay.
	names = true,
	names_list = {
		{ "Pills", "Percocets", 0x8f9d8cfa },
		-- The mod calls these three items by the game's names (the stash names differ): off.
		-- { "Ecstasy", "MDMA", 0xed5fee9f },
		-- { "Anabolics", "Steroids", 0xb86e6a13 },
		-- { "Cannabis Vape Oil", "THC Vapes", 0xb09043fb },
	},
	names_tries = 6,                         -- looks (one every retry_secs) before it gives up
	names_sure = false,                      -- true: the label is trusted without reading it first
}

local TAG = "drug_phone: "
local COMPASS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }
local said = {}
local probed, off = false, false
local wait = 2.0
local C = { id = nil, key = nil, off = false }                -- the contact
local W = { done = false, off = false }                       -- the wallpaper
local CALL = { t = -1, id = nil, live = false, up = false }   -- a call under way (t: seconds in)
local PLUG = { spot = 0, near = false, m = 0, dir = 1, stock = "" }
local T = { off = false, tries = 0, set = {} }                -- set 233: the labels given the mod's words

local function say(what, text)
	if said[what] ~= text then
		said[what] = text
		vise.log(TAG .. text)
	end
end

-- drug_plug.luau tells where the Plug is ("P|...") and what he has ("S|name:price:left,...").
pcall(vise.events.on, "drug_state", function(text)
	if type(text) ~= "string" then
		return
	end
	local kind = string.sub(text, 1, 2)
	if kind == "P|" then
		local spot, near, m, dir = string.match(text, "^P|(%d)|(%d)|(%d+)|(%d)")
		if spot ~= nil then
			PLUG.spot, PLUG.near, PLUG.m, PLUG.dir = tonumber(spot), near == "1", tonumber(m), tonumber(dir)
		end
	elseif kind == "S|" then
		PLUG.stock = string.sub(text, 3)
	end
end)

-- FORK CHANGE: drug_calls.luau asks for his row's number, to put his texts in Messages.
pcall(vise.events.on, "drug_contact_ask", function()
	if C.id ~= nil then
		pcall(vise.events.emit, "drug_contact", CONFIG.contact_name .. "|" .. C.id)
	end
end)

-- What the Plug says on the phone: where he is, and the dearest things he has left today.
local function plug_words()
	if PLUG.spot == 0 then
		return "The Plug: I'm not set up anywhere yet. Hit me up later."
	end
	local items = {}
	for name, price, left in string.gmatch(PLUG.stock, "([^:,]+):(%d+):(%d+)") do
		if tonumber(left) > 0 then
			table.insert(items, { name = name, price = tonumber(price) })
		end
	end
	table.sort(items, function(a, b)
		return a.price > b.price
	end)
	local where = PLUG.near and "I'm right here with you." or
		("I'm " .. PLUG.m .. " m " .. (COMPASS[PLUG.dir] or "north") .. " of you, same spot as always.")
	if #items == 0 then
		return "The Plug: " .. where .. " I'm out for today. Come back tomorrow."
	end
	local parts = {}
	for i = 1, math.min(4, #items) do
		parts[i] = items[i].name .. " $" .. items[i].price
	end
	return "The Plug: " .. where .. " Today I've got " .. table.concat(parts, ", ")
		.. (#items > 4 and (" and " .. #items - 4 .. " more.") or ".") .. " Prices are an ounce."
end

-- Once: what this VISE says its game UI can do, in pieces a log line holds.
local function probe(g)
	probed = true
	local ok, status = pcall(g.status)
	status = ok and tostring(status) or "?"
	for i = 1, #status, 200 do
		vise.log(TAG .. "status: " .. string.sub(status, i, i + 199))
	end
	local p = g.phone
	vise.log(TAG .. "status: contacts " .. type(g.phone_contact_add) .. ", call screen " .. type(p.call_show)
		.. ", wallpaper " .. type(p.wallpaper_set) .. ", reminders " .. type(p.reminder_add) .. ", feed " .. type(p.feed_post))
end

local function picture(g, path, name)
	local ok, key, why = pcall(g.picture_load, path, name)
	if ok and (type(key) == "string" or type(key) == "number") then
		return key
	end
	return nil, tostring(ok and why or key)
end

-- The Plug's row in the contact list.
local function contact_make(g)
	if type(g.phone_contact_add) ~= "function" or type(g.phone_contact_poll) ~= "function" then
		C.off = true
		say("c", "this VISE has no phone contacts: the Plug is not in the contact list")
		return
	end
	if C.key == nil then
		local key, why = picture(g, CONFIG.contact_pic, "vicehustling_plug_contact")
		if key == nil then
			say("c", "the picture " .. CONFIG.contact_pic .. " was not loaded: " .. why)
			return
		end
		C.key = key
	end
	local ok, id, why = pcall(g.phone_contact_add, CONFIG.contact_name, CONFIG.contact_sub, C.key)
	if ok and type(id) == "number" and id ~= 0 then
		C.id = id
		say("c", CONFIG.contact_name .. " is in the phone's contacts (contact " .. id .. ")")
		pcall(vise.events.emit, "drug_contact", CONFIG.contact_name .. "|" .. id)      -- FORK CHANGE: for drug_calls.luau's texts
	elseif tostring(ok and why or id) == "not_supported" then
		C.off = true
		say("c", "the game takes no new contacts (not_supported): the Plug is not in the contact list")
	else
		say("c", "no contact yet: " .. tostring(ok and why or id))
	end
end

local function wallpaper_make(g)
	if type(g.phone.wallpaper_set) ~= "function" then
		W.off = true
		say("w", "this VISE cannot set the phone's wallpaper")
		return
	end
	picture(g, CONFIG.wallpaper_blur, "phone_home_background_01_blurred")
	local key, why = picture(g, CONFIG.wallpaper_pic, "phone_home_background_01")
	if key == nil then
		say("w", "the picture " .. CONFIG.wallpaper_pic .. " was not loaded: " .. why)
		return
	end
	local ok, done, err = pcall(g.phone.wallpaper_set, key)
	if ok and done == true then
		W.done = true
		say("w", "the phone's wallpaper is the mod's")
	elseif tostring(ok and err or done) == "not_supported" then
		W.off = true
		say("w", "the game takes no wallpaper (not_supported)")
	else
		say("w", "no wallpaper yet: " .. tostring(ok and err or done))
	end
end

-- You picked the Plug in the contact list. The game's call screen gets his name only where
-- the game has that screen up: a name left waiting would land on the next real call, so one
-- that was not taken at once is given back.
local function call_start(g)
	if CALL.t >= 0 then
		return
	end
	CALL.t, CALL.id, CALL.live, CALL.up = 0, nil, false, false
	vise.log(TAG .. "calling " .. CONFIG.contact_name)
	if CONFIG.call_sound and type(vise.audio) == "table" then
		pcall(vise.audio.play, "drug_sounds/call.wav")
	end
	if type(g.phone.call_show) == "function" and type(g.phone.call_end) == "function" then
		local ok, id, why = pcall(g.phone.call_show, CONFIG.contact_name, "Calling...", C.key, nil, "ringing")
		if ok and type(id) == "number" and id ~= 0 then
			if why == nil then
				CALL.id, CALL.live = id, true
			else
				pcall(g.phone.call_end, id)
			end
		end
		say("k", "the game's call screen: " .. (CALL.live and "shown" or ("not shown (" .. tostring(ok and why or id) .. ")")))
	end
end

local function call_step(g, dt)
	CALL.t += dt
	if not CALL.up and CALL.t >= CONFIG.ring_secs then
		CALL.up = true
		if CALL.live then
			pcall(g.phone.call_update, CALL.id, CONFIG.contact_name, "Connected", C.key, nil, "connected")
		end
		pcall(vise.events.emit, "drug_state", "M|" .. plug_words())
	elseif CALL.t >= CONFIG.ring_secs + CONFIG.call_secs then
		if CALL.live then
			pcall(g.phone.call_end, CALL.id)
		end
		CALL.t, CALL.id, CALL.live = -1, nil, false
	end
end

-- Set 233: the game's words under a text label ("" when it has none), and why not.
local function label_words(key)
	local b = buffer.create(129)
	local ok, n = pcall(function()
		return vise.native.call("VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", key, b, 128)
	end)
	if not ok then
		return "", tostring(n)
	end
	local words = buffer.readstring(b, 0, 128)
	return string.sub(words, 1, (string.find(words, "\0", 1, true) or 129) - 1), "answer " .. tostring(n)
end

-- Each row of CONFIG.names_list once: the label gets the mod's words when the game's words
-- under it are the row's. A row that cannot be done is looked at again, names_tries times.
local function names_make(g)
	if type(g.text_override) ~= "function" or type(g.text_clear) ~= "function" then
		T.off = true
		say("n", "this VISE has no text override (0.9.1 has): the game's item names stay")
		return
	end
	T.tries += 1
	local left = false
	for i, row in CONFIG.names_list do
		local key = type(row[3]) == "string" and vise.joaat(row[3]) or row[3]
		if T.set[i] == nil and type(key) == "number" then
			local words, why = label_words(key)
			local low = string.lower(words)
			if low == string.lower(row[1]) or low == string.lower(row[2]) or CONFIG.names_sure == true then
				local ok, done, err = pcall(g.text_override, key, row[2])
				if ok and done == true then
					T.set[i] = key
					say("n" .. i, string.format("the game's \"%s\" reads \"%s\" (text label %08x)", row[1], row[2], key))
				else
					why = "text_override said " .. tostring(ok and err or done)
				end
			elseif words ~= "" then
				why = "it reads \"" .. string.sub(words, 1, 60) .. "\""
			else
				why = "no words under it (" .. why .. ")"
			end
			if T.set[i] == nil then
				left = true
				if T.tries >= CONFIG.names_tries then
					say("n" .. i, string.format("the game's \"%s\" stays: text label %08x: %s", row[1], key, why))
				end
			end
		end
	end
	T.off = not left or T.tries >= CONFIG.names_tries
end

vise.on_tick(function(dt)
	if not CONFIG.enabled or off then
		return
	end
	local g = vise.gameui
	if type(g) ~= "table" or type(g.phone) ~= "table" or type(g.picture_load) ~= "function" then
		off = true
		say("o", "this VISE has no phone extras (0.5.0 has)")
		return
	end
	dt = type(dt) == "number" and dt or 1 / 60
	if CALL.t >= 0 then
		call_step(g, dt)
	end
	if C.id ~= nil then
		local ok, picked, why = pcall(g.phone_contact_poll, C.id)
		if ok and picked == C.id then
			call_start(g)
		elseif ok and why == "not_found" then
			C.id = nil      -- the game dropped the row (a save was loaded): made again
			said.c = nil
		end
	end
	wait -= dt
	if wait > 0 then
		return
	end
	wait = CONFIG.retry_secs
	local ok, here = pcall(g.available)
	if not (ok and here) then
		return
	end
	if not probed then
		probe(g)
		pcall(vise.events.emit, "drug_ui", "ask")     -- drug_plug.luau tells where he is, what he has
	end
	if CONFIG.contact and C.id == nil and not C.off then
		contact_make(g)
	end
	if CONFIG.wallpaper and not W.done and not W.off then
		wallpaper_make(g)
	end
	if CONFIG.names and not T.off then
		names_make(g)
	end
end)

-- A reload of this file takes its contact and any call away first.
if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function(reason)
		local g = vise.gameui
		if reason == "shutdown" or type(g) ~= "table" then
			return
		end
		if CALL.live then
			pcall(g.phone.call_end, CALL.id)
		end
		if C.id ~= nil and type(g.phone_contact_remove) == "function" then
			pcall(g.phone_contact_remove, C.id)
		end
		for i, key in T.set do
			pcall(g.text_clear, key)
			T.set[i] = nil
		end
	end)
end

vise.log(TAG .. "loaded")
