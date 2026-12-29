-- drug_ring: a customer's call rings with the game's own phone ringtone (script set 233, "The
-- game's own phone ring for customer calls"; needs VISE 0.9.1 or later). Off unless
-- CONFIG.ring_game.on is true.
--
-- How the game rings its phone, read from its own phone script (the call card's "incoming"
-- state): it asks for the ringtone soundset "cellphone_ringtones", makes a sound in it by the
-- ringtone's name ("cellphone_ringtone_01" to "_10", the ten of the phone's Settings) and plays
-- it on the player. The same calls are made here, by the names VISE 0.9.1 gives them:
--   AUDIO::_AUDIO_SOUNDBANK_CREATE (soundset, false) -> slot, _AUDIO_SOUNDBANK_LOAD (slot),
--   _AUDIO_SOUNDBANK_IS_LOADED (slot), _AUDIO_SOUNDBANK_SOUND_CREATE (slot, name, struct) -> id,
--   _AUDIO_SOUNDBANK_SOUND_PLAY (id, struct), _AUDIO_SOUNDBANK_SOUND_IS_PLAYING (id),
--   _AUDIO_SOUNDBANK_SOUND_CLEANUP (id), _AUDIO_SOUNDBANK_CLEANUP (slot).
-- The two structs go as "sbuf": the game reads the play struct's 16 bytes at +0x28 with an
-- aligned load, which a plain "buf" does not promise.
--
-- Only its own sound, never the phone's. The phone makes its ringtone with +0x18 = 1 in the
-- create struct: the game then looks for a live sound of that name in that soundset, whoever
-- made it, stops it and hands out the same one. Here +0x18 is 2, as the game's scripts have it
-- for their one-off sounds: no such look, always a sound of its own. And this lib never calls
-- _AUDIO_SOUNDBANK_SOUND_STOP: a ring ends by giving the sound back (SOUND_CLEANUP). With the
-- create struct's byte +0x1C = 1 (as the phone's wrapper sets it) the game frees a sound nobody
-- holds any more at its next update, and freeing stops it. Should the phone take this sound
-- over for a call of its own in that second (its look goes by name), the phone holds it too:
-- giving it back here then leaves the phone's ring alone.
--
-- What was asked for is given back, once each: the sound at the end of every ring; the
-- soundset (and a bank named in CONFIG.ring_game.bank) when dealing goes off, when the game's
-- ringtone is given up and when the script goes. The game counts who holds a soundset or a
-- sound and frees neither while the count is above 0: a script ending does not do it for it.
--
-- On a VISE without the 0.9.1 audio bank interface nothing of this runs. A call that fails, a
-- soundset that does not load or a ringtone the game does not report as playing at two rings
-- in a row turns it off until the script is loaded again: drug_orders.luau then rings with its
-- own file, as before. The game's calls and vise.audio come from the calling script (as the
-- offline host fakes them).

local R = {}
local st = { slot = nil, id = nil, k0 = 0, t0 = nil, secs = 1.1, tps = 43, heard = false, looks = 0,
	bank = nil, miss = 0, mute = 0, dead = false, said = false, warned = false }
local NAT, AUD = nil, nil        -- the calling script's native call and vise.audio, as last handed in

local function say(text)
	pcall(vise.log, "drug_orders: ring: " .. text)
end

-- The lib's own sound goes back to the game (which ends it).
local function drop_sound()
	if st.id ~= nil then
		pcall(NAT, "AUDIO::_AUDIO_SOUNDBANK_SOUND_CLEANUP", "i32->", st.id)
		st.id = nil
	end
end

-- The soundset the lib asked for goes back, and the bank it registered.
local function drop_set()
	if st.slot ~= nil then
		pcall(NAT, "AUDIO::_AUDIO_SOUNDBANK_CLEANUP", "i32->", st.slot)
		st.slot = nil
	end
	if st.bank ~= nil and type(AUD) == "table" and type(AUD.bank_unregister) == "function" then
		pcall(AUD.bank_unregister, st.bank)
		st.bank = nil
	end
end

-- The game's ringtone is given up (said once): false, for "ring as before".
local function off(why)
	if not st.dead then
		st.dead = true
		drop_sound()
		drop_set()
		say("the game's ringtone is off (" .. tostring(why) .. "): the mod's own ring, as before")
	end
	return false
end

-- A name's hash (a number is taken as the hash itself); nil for nothing usable.
local function hash(v)
	if type(v) == "number" then
		return v % 0x100000000
	elseif type(v) == "string" and v ~= "" then
		local ok, h = pcall(vise.joaat, v)
		if ok and type(h) == "number" then
			return h
		end
	end
	return nil
end

-- Switched on, with a soundset and a sound named? (cfg: CONFIG.ring_game)
local function wanted(cfg)
	return not st.dead and type(cfg) == "table" and cfg.on == true and hash(cfg.set) ~= nil and hash(cfg.sound) ~= nil
end

-- VISE 0.9.1's audio bank interface (a: vise.audio).
local function banks(a)
	return type(a) == "table" and type(a.bank_register) == "function" and type(a.bank_loaded) == "function"
end

-- The extra audio bank, when one is named: registered once, true when it has loaded.
local function bank_ready(cfg, a)
	local b = cfg.bank
	if b == nil or b == "" or b == false then
		return true
	end
	if st.bank == nil then
		local ok, did = pcall(a.bank_register, b)
		if not ok or did ~= true then
			return off("audio bank " .. tostring(b) .. " not registered: " .. tostring(did))
		end
		st.bank = b
	end
	local ok, there = pcall(a.bank_loaded, b)
	if not ok then
		return off("audio bank: " .. tostring(there))
	end
	return there == true
end

-- The soundset asked for (once) and loaded: true when a ringtone can be played from it.
-- again: have the game look at its banks once more (LOAD only looks; it holds nothing).
local function ready(cfg, a, N, again)
	if not bank_ready(cfg, a) then
		return false
	end
	if st.slot == nil then
		local ok, slot = pcall(N, "AUDIO::_AUDIO_SOUNDBANK_CREATE", "u32,b->i32", hash(cfg.set), false)
		if not ok or type(slot) ~= "number" or slot < 0 or slot >= 40 then
			return off("no soundset " .. tostring(cfg.set) .. ": " .. tostring(slot))
		end
		st.slot = slot
		pcall(N, "AUDIO::_AUDIO_SOUNDBANK_LOAD", "i32->", slot)
	end
	local ok, there = pcall(N, "AUDIO::_AUDIO_SOUNDBANK_IS_LOADED", "i32->b", st.slot)
	if not ok then
		return off("soundset: " .. tostring(there))
	elseif there ~= true and again then
		pcall(N, "AUDIO::_AUDIO_SOUNDBANK_LOAD", "i32->", st.slot)
	end
	return there == true
end

-- A sound of the lib's own made and started on the player: its id, or nil and why.
local function start(cfg, N)
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or type(ped) ~= "string" or #ped ~= 16 then
		return nil, "no player"
	end
	local make = buffer.create(0x20)        -- +0x18 = 2: a sound of its own; +0x1C = 1: freed once nobody holds it
	buffer.writeu32(make, 0x18, 2)
	buffer.writeu8(make, 0x1C, 1)
	local ok2, id = pcall(N, "AUDIO::_AUDIO_SOUNDBANK_SOUND_CREATE", "i32,u32,sbuf->i32", st.slot, hash(cfg.sound), make)
	if not ok2 or type(id) ~= "number" or id < 0 or id >= 100 then
		return nil, "sound not made: " .. tostring(id)
	end
	st.id = id
	local play = buffer.create(0x50)        -- the phone's: +0x08 = 0, +0x0C who it plays on; +0x44 as +0x18 above
	buffer.writestring(play, 0x0C, ped)
	buffer.writeu32(play, 0x44, 2)
	local ok3, why = pcall(N, "AUDIO::_AUDIO_SOUNDBANK_SOUND_PLAY", "i32,sbuf->", id, play)
	if not ok3 then
		drop_sound()
		return nil, "sound not played: " .. tostring(why)
	end
	return id
end

-- A ring begins now: the tick, and the game's own clock where it gives one (MISC::GET_GAME_TIMER,
-- milliseconds, as drug_cook.luau times a cook).
local function mark(N, tick)
	local ok, ms = pcall(N, "MISC::GET_GAME_TIMER", "->i32")
	st.k0, st.t0 = tick, (ok and type(ms) == "number") and ms or nil
end

-- Seconds since the ring began: by the game's clock alone once it has moved on (ticks follow the
-- frame rate); by ticks only when the game gives no clock, or it has not moved since the ring began.
local function since(N, tick)
	if st.t0 ~= nil then
		local ok, ms = pcall(N, "MISC::GET_GAME_TIMER", "->i32")
		if ok and type(ms) == "number" and ms > st.t0 then
			return (ms - st.t0) / 1000
		end
	end
	return (tick - st.k0) / st.tps
end

-- A ring is due. True: the game's ringtone rings (for cfg.secs seconds); false: ring as before.
function R.ring(cfg, a, N, tick, tps)
	NAT, AUD = N, a
	if not wanted(cfg) then
		return false
	elseif not banks(a) then
		return off("this VISE has no audio bank interface")
	end
	st.secs = (type(cfg.secs) == "number" and cfg.secs > 0) and cfg.secs or 1.1
	st.tps = (type(tps) == "number" and tps > 0) and tps or 43
	if st.id ~= nil then        -- still ringing (secs as long as the gap between rings): it goes on
		mark(N, tick)
		return true
	end
	if not ready(cfg, a, N, true) then
		st.miss += 1
		if st.miss >= 3 then
			off("its soundset did not load")
		end
		return false
	end
	local id, why = start(cfg, N)
	if id == nil then
		return off(why)
	end
	st.miss, st.heard, st.looks = 0, false, 0
	mark(N, tick)
	return true
end

-- Every tick. The ringtone ends after its time, and at once when the text is answered or gone
-- (calling: a text is on screen). Until the game says it plays it is asked every tick; not once
-- in the first 0.6 s (half a short ring): the mod's own file (wav) rings in its place this
-- time, and after two such rings in a row the game's ringtone is given up. With dealing on, the
-- soundset is asked for ahead of the first text; with dealing off it is given back.
function R.step(cfg, a, N, tick, dealing, calling, wav)
	NAT, AUD = N, a
	if st.id ~= nil then
		local e = since(N, tick)
		if not calling or e >= st.secs then
			drop_sound()
		elseif not st.heard then
			st.looks += 1
			local ok, on = pcall(N, "AUDIO::_AUDIO_SOUNDBANK_SOUND_IS_PLAYING", "i32->b", st.id)
			if ok and on == true then
				st.heard, st.mute = true, 0
				if not st.said then
					st.said = true
					say("the game's ringtone plays (" .. tostring(cfg.sound) .. "; a ring's length by " .. (st.t0 ~= nil and "the game's clock)" or "ticks)"))
				end
			elseif st.looks >= 3 and e >= math.min(0.6, st.secs * 0.55) then
				drop_sound()
				st.mute += 1
				if st.mute >= 2 then
					off("the game does not play " .. tostring(cfg.sound))
				elseif not st.warned then
					st.warned = true
					say("the game's ringtone was not playing after " .. st.looks .. " looks: the mod's own ring this time")
				end
				if type(wav) == "string" and type(a) == "table" and type(a.play) == "function" then
					pcall(a.play, wav)
				end
			end
		end
	elseif not dealing and not calling then
		drop_set()
	elseif st.slot == nil and tick % 64 == 5 and wanted(cfg) and banks(a) then
		ready(cfg, a, N, false)
	end
end

-- The script is going: everything the lib asked the game for is given back.
function R.stop(N)
	NAT = N or NAT
	drop_sound()
	drop_set()
end

return R
