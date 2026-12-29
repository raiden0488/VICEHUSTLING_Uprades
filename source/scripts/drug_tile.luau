-- VICEHUSTLING, script set 120 (from set 118): the TRAP app as a real tile on the game's phone.
--
-- VISE 0.5.0 can put an app on the phone's home screen (vise.gameui.phone.app_add) and say
-- when it is opened (app_poll). This file asks for that tile, with the plug picture beside it
-- (drug_tile_round.png), and tells drug_menu.luau to open the app when the tile is picked.
-- Set 120 ("remove triangle as trap only use the app"): while the tile is there it is the only
-- way into the app (drug_menu.luau is told "tile"). On an older VISE, or when the game
-- refuses, this says so once in vise.log and the app opens from its bottom-right prompt as
-- before ("notile").

local CONFIG = {
	enabled = true,
	label = "TRAP",                  -- the name under the tile
	id = "vicehustling_trap",        -- the tile's name for VISE (one tile per name)
	icon = "drug_tile_round.png",    -- in the scripts folder (set 120: round)
	every = 600,                     -- ticks between tries while the tile is not there yet
}

local TAG = "drug_tile: "
local tick, wait, id, key, off, said = 0, 120, nil, nil, false, ""

-- drug_menu.luau (and drug_ui.luau's tutorial) are told whether the tile is there: when it
-- changes, and now and then for a script that was reloaded.
local told = nil
local function tell(force)
	local word = id ~= nil and "tile" or "notile"
	if force or word ~= told then
		told = word
		pcall(vise.events.emit, "drug_menu_open", word)
	end
end

local function say(text)
	if text ~= said then
		said = text
		vise.log(TAG .. text)
	end
end

-- The tile: the picture first, then the app. A phone that is put away answers "unavailable";
-- VISE keeps the request, and this asks again until it has the tile's number.
local function make(g)
	local ok, here = pcall(g.available)
	if not (ok and here) then
		local _, why = pcall(g.status)
		say("the game's UI is not ready: " .. tostring(why))
		return
	end
	if key == nil then
		local done, k, why = pcall(g.picture_load, CONFIG.icon, CONFIG.id .. "_icon_round")
		if not done or (type(k) ~= "string" and type(k) ~= "number") then
			say("the picture " .. CONFIG.icon .. " was not loaded: " .. tostring(done and why or k))
			return
		end
		key = k
	end
	local done, n, why = pcall(g.phone.app_add, CONFIG.id, CONFIG.label, key)
	if done and type(n) == "number" then
		id = n
		say("the " .. CONFIG.label .. " tile is on the phone (app " .. n .. ")")
	elseif tostring(done and why or n) == "not_supported" then
		off = true
		say("this game or VISE takes no phone tiles (not_supported): the app opens from its prompt")
	else
		say("no tile yet: " .. tostring(done and why or n))
	end
end

vise.on_tick(function()
	tick += 1
	tell(tick % 300 == 0)
	if not CONFIG.enabled or off then
		return
	end
	local g = vise.gameui
	if type(g) ~= "table" or type(g.phone) ~= "table" or type(g.phone.app_add) ~= "function"
		or type(g.phone.app_poll) ~= "function" or type(g.picture_load) ~= "function" then
		off = true
		say("this VISE has no phone tiles (0.5.0 has): the app opens from its prompt")
		return
	end
	if id == nil then
		wait -= 1
		if wait <= 0 then
			wait = CONFIG.every
			make(g)
		end
		return
	end
	local done, opened, why = pcall(g.phone.app_poll, id)
	if done and opened == id then
		vise.log(TAG .. "the tile was picked: opening the app")
		pcall(vise.events.emit, "drug_menu_open", "app")
	elseif done and why == "not_found" then
		id, wait = nil, 60      -- the game dropped it (a save was loaded): made again
		said = ""
	end
end)

-- A reload of this file takes its tile away first, so there are never two.
if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function(reason)
		if reason ~= "shutdown" and id ~= nil and type(vise.gameui) == "table" then
			pcall(vise.gameui.phone.app_remove, id)
		end
	end)
end

vise.log(TAG .. "loaded")
