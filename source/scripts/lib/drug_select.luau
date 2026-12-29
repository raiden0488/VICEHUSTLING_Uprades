-- Drug Dealer: the TRAP app's rows on the phone's own Select (a VISE Luau module in scripts\lib,
-- GTA VI 1.0.2.1). Script set 233, for what VISE 0.9.1 offers; on an older VISE, or when a
-- call is refused, this says so once and drug_menu.luau reads the buttons alone, as before.
--
-- While the app is up on the game's phone, that phone is still on its home screen under it.
-- VISE 0.9.1 can take the phone's Select events with one parameter away from the game and
-- count them (vise.gameui.phone.select_watch / select_poll). drug_menu.luau takes the home
-- screen's Select that way for as long as the app is up:
--   - hold(want, hash, tick), every tick: takes it when the app comes up, gives it back when
--     the app goes. A watch is game-wide (no tile on the home screen can be picked while it
--     is held), so it is never left behind: given back on close, by off() when the script is
--     reloaded or its tick stops, and when a call fails; a give-back that is refused is asked
--     again until done.
--   - take(key, a, tick), every tick the app reads its keys: true when the row is to be
--     done. The buttons are still read as before (`key`: the controller's A or the
--     keyboard's U went down this tick, `a`: one is down); a press that arrives both ways,
--     as a button and as a Select, counts once, whichever comes first. A Select alone (no
--     helper plugin, or the keyboard's own Select) does the row too. Selects counted while
--     the app was not reading its keys (the game's list menu up over it) are thrown away.
local S = {}
local CONFIG = {
	pair = 20,       -- ticks within which a button press and a Select are the same press
	again = 120,     -- ticks between tries after a refusal; three failures: off for the session
}
local TAG = "drug_menu: "
local held, off, fails, wait, hash = false, false, 0, 0, 0
-- owe: presses of A already done whose Select may still come; lead: the tick a Select did
-- a row before its button press was seen; a_last: the last tick A was down.
local owe, lead, a_last = 0, -9999, -9999
local seen = -9999      -- the last tick take() read the count
local said = {}

local function say(k, text)
	if not said[k] then
		said[k] = true
		vise.log(TAG .. text)
	end
end

local function phone()
	local g = vise.gameui
	local p = type(g) == "table" and g.phone or nil
	if type(p) == "table" and type(p.select_watch) == "function" and type(p.select_poll) == "function" then
		return p
	end
	return nil
end

-- Gives the Select back to the game. False while the game still has to be asked again.
local function let_go(tick)
	local p = phone()
	local ok, done, why = false, "no such call", nil
	if p ~= nil then
		ok, done, why = pcall(p.select_watch, hash, false)
	end
	if ok and (done == true or why == "not_found") then
		held = false
		return true
	end
	wait = tick + 10
	say("back", "the phone's Select was not given back (" .. tostring(ok and why or done) .. "): asked again until it is")
	return false
end

function S.hold(want, h, tick)
	if held then
		if (not want or off) and tick >= wait then
			let_go(tick)
		end
		return held
	end
	if not want or off or tick < wait then
		return false
	end
	local p = phone()
	if p == nil or type(h) ~= "number" or h <= 0 then
		off = true
		say("off", p == nil and "this VISE has no phone Select to take (0.9.1 has): the app's rows read the buttons, as before"
			or "CONFIG.select_hash is no number: the app's rows read the buttons, as before")
		return false
	end
	hash = h
	local ok, done, why = pcall(p.select_watch, hash, true)
	if ok and done == true then
		held, owe, lead, seen = true, 0, -9999, tick
		pcall(p.select_poll, hash)      -- presses from before the app came up are not its
		say("on", "the app's rows take the phone's own Select while the app is up (VISE's phone Select watch)")
		return true
	end
	why = tostring(ok and why or done)
	fails += 1
	if why == "not_supported" or fails >= 3 then
		off = true
	else
		wait = tick + CONFIG.again
	end
	say("off", "the phone's Select was not taken (" .. why .. "): the app's rows read the buttons, as before")
	return false
end

function S.take(key, a, tick)
	if not held or off then
		return key
	end
	local p = phone()
	local ok, n, why = false, "no such call", nil
	if p ~= nil then
		ok, n, why = pcall(p.select_poll, hash)
	end
	if not ok or type(n) ~= "number" then
		-- The count cannot be read: the buttons alone again. "not_found": VISE no longer
		-- holds the watch (nothing to give back); three of those and it is left alone.
		why = tostring(ok and why or n)
		fails += 1
		if ok and why == "not_found" then
			held = false
		else
			fails = 3
			let_go(tick)
		end
		off = fails >= 3
		say("off", "the phone's Select count could not be read (" .. why .. "): the app's rows read the buttons, as before")
		return key
	end
	if tick - seen > 1 then
		n, owe, lead = 0, 0, -9999        -- not read for a while: those presses were not the app's
	end
	seen = tick
	if a then
		a_last = tick
	end
	if key then
		if tick - lead <= CONFIG.pair then
			key, lead = false, -9999      -- this press did its row already, as a Select
			say("pair", "a press came as a Select and as a button: counted once")
		elseif owe < 2 then
			owe += 1
		end
	end
	if owe > 0 and tick - a_last > CONFIG.pair then
		owe = 0                           -- no Select came for that press
	end
	if n > 0 and owe > 0 then
		local k = math.min(n, owe)
		n, owe = n - k, owe - k
		say("pair", "a press came as a button and as a Select: counted once")
	end
	if n > 0 and not key then
		lead = tick
		say("sel", "a row was done by the phone's own Select")
		return true
	end
	return key
end

-- The script is going (a reload), or its tick has stopped (`why`): the Select back to the
-- game, now, and not taken again.
function S.off(why)
	if held then
		let_go(0)
		if why then
			say("stop", why .. ": the phone's Select was given back")
		end
	end
	off = true
end

return S
