-- drug_voices.luau (FORK ADDITION, not in sylvester's VICEHUSTLING): spoken lines for robbers, set-ups and customers.
-- Voices instead of a text that says "they are attacking", with so many of them that no two robberies sound
-- alike, about 75 men to 25 women, and the game's own lines where they work.
-- Every line is a small file, scripts\drug_sounds\rob\<voice>_<kind><number>.wav, played from where the speaker stands
-- and moved along with him. 12 voices of 39 lines each (ElevenLabs). Where a speaker is one of the game's gang
-- members, his own street voice is asked first: does it have such a line, and is it really playing a third of a second
-- later? Only then no file is played. What each kind of person could say is in the log ("drug_voices: own lines").
-- The sound files are optional. Without them (or without sound) the same lines are shown as subtitles, one after
-- the other as they would be spoken: their words are in lib\drug_voice_text.luau.
local N = vise.native.call
local V = {}
V.CONFIG = {
	on = true,
	volume = 0.6,          -- 0 to 4, at 100 percent in the menu. 1.5 was 8 to 12 dB over the game's own voices, 0.85 still a bit too loud; at 0.55 a quiet line went unheard by day, so talk gets the lift below
	quiet = 1.18,          -- lines that are talked, not shouted, are lifted by this
	fade = 0.45,           -- seconds in which a line that is cut short dies away
	near = 3, far = 40,    -- metres: full volume within, silent from
	wall = 0.45,           -- that much of the way to silence when something solid is between you and him (duller too)
	game_lines = true,     -- try the game's own lines first (gang members only)
	check = 15,            -- ticks after which the game's own line must be playing
	remember = 60,         -- that many lines back none is heard twice (where there is a choice)
	dir = "drug_sounds/rob/",
	text = "auto",         -- the lines as subtitles: "auto" only where no sound can be had, true always, false never
	text_wait = 3,         -- seconds longer a line waits for its turn when the lines are read (reading takes longer than hearing)
	read = 15,             -- letters a second somebody reads; a subtitle stays 2 to 8 seconds, and never shorter than its recording
}
local C = V.CONFIG

-- tenths of a second of each line; m: says "him", "he" or "boy" about you, so not to Lucia
V.LINES = {
	tyrone = "gun:28,24,18,20,20,32 hurry:15,13,32,25 took:22,25,18,15 fight:11,20,14,16 back:23,22,19 empty:18,15 count:21 search:32 alone:14 phone:23 look:20 friend:18 sorry:24 call:17m far:14 box:18m block:21 car:20 chase:13 give:32 made:18 bye:20",
	chris = "gun:23,21,23,29,19,18 hurry:24,14,32,23 took:14,19,18,22 fight:16,14,15,16 back:19,24,17 empty:18,18 count:20 search:22 alone:12 phone:15 look:13 friend:16 sorry:18 call:16m far:11 box:12 block:20 car:18m chase:10 give:27 made:14 bye:15",
	cesar = "gun:22,23,18,22,24m,24 hurry:16,13,29,19 took:21,28,20,17 fight:13,26,15,14 back:19,20,18 empty:20,17 count:19 search:26 alone:11 phone:16 look:15 friend:26 sorry:21 call:23m far:13m box:14m block:22 car:16m chase:14 give:27 made:18 bye:16",
	santi = "gun:37,19,20,16,22,23 hurry:16,17,25,17 took:12,18,14,13 fight:13,20,15,19 back:20,15,23 empty:20,17 count:20 search:27 alone:17 phone:17 look:18 friend:19 sorry:21 call:20m far:19 box:15m block:22 car:18m chase:12 give:24 made:24 bye:17",
	franco = "gun:28,16,19,30,18,27 hurry:22,16,25,18 took:19,22,16,24 fight:20,20,15,14 back:21,22,20 empty:19,16 count:21 search:28 alone:9 phone:21 look:15 friend:25 sorry:12 call:15m far:17 box:23 block:18 car:16m chase:18 give:27 made:20 bye:20",
	dale = "gun:31,27,18,27,26,22m hurry:22,22,33,18 took:13,25,16,16 fight:13,21,13m,18 back:21,19,26 empty:19,27 count:21 search:24 alone:17 phone:19 look:15 friend:21 sorry:21 call:13 far:14 box:17m block:21m car:16m chase:12 give:26 made:18 bye:20",
	boone = "gun:19,17,20,20,18,25 hurry:16,24,31,15 took:18,23,16,18m fight:19,16,14,20 back:16,20,22 empty:24,20 count:24 search:25 alone:12 phone:23 look:17 friend:23 sorry:18 call:21m far:20 box:16m block:22 car:20 chase:11 give:31 made:15 bye:18",
	michael = "gun:30,22,19,26,15,23 hurry:16,18,23,18 took:17,22,19,23 fight:15,20,16,16 back:22,18,21 empty:18,16 count:25 search:25 alone:19 phone:16 look:13 friend:14 sorry:15 call:18m far:17 box:14 block:16 car:16m chase:16 give:29 made:16 bye:20",
	kaiser = "gun:31,24,10,16,28,23 hurry:16,22,25,19 took:10,18,19,19 fight:14,18,24,15 back:21,12,20 empty:16,19 count:20 search:26 alone:9 phone:17 look:13 friend:17 sorry:20 call:14m far:17 box:10 block:20 car:17m chase:16 give:30 made:24 bye:15",
	san = "gun:17,18,16,16,22,18 hurry:25,22,23,18 took:10,16,12,18 fight:17,19,14,20 back:19,17,19 empty:22,17 count:18 search:23 alone:14 phone:16 look:16 friend:22 sorry:23 call:16m far:15 box:13m block:15 car:18m chase:16 give:32 made:14 bye:18",
	kass = "gun:17,20,20,27,18,20 hurry:19,19,24,20 took:17m,23,19,17 fight:20,19,18,16 back:22,18,19 empty:21,17 count:22 search:28 alone:12 phone:21 look:12 friend:18 sorry:21 call:16m far:16 box:11m block:16 car:16m chase:19 give:32 made:20 bye:22",
	kathie = "gun:22,19,20,39,16,26 hurry:15,21,27,20 took:15,16,18,28 fight:12,22,22,12 back:20,23,25 empty:19,17 count:26 search:28 alone:12 phone:18 look:18 friend:22 sorry:23 call:17m far:16 box:20m block:18 car:20m chase:20 give:39 made:16 bye:17",
}
-- How far each of those lines is from the same loudness (-18 LUFS), in their order: a letter each, half a decibel a step, m = none.
V.LEVEL = {
	tyrone = "kjkpmkkkkmlkklklkilkjmklilkkllkkllkjilj",
	chris = "skklkklkklmllllkjklkjklmrlolmljkjkjjhkm",
	cesar = "kmlkkklkjlmkklmklklllljmjmllmklmllkljmm",
	santi = "hmlmlkklijmlmmmljmmmlkmmomnnllkmlljklkl",
	franco = "nilmmlllkklmimjljklllkmpklomnmkllljlimn",
	dale = "kjjmmkjhkijljlhhjlkkljlmmlllnmklklkkhkk",
	boone = "okimnjjjmlkjimhkhjiikmkllkkkmmkljjljikn",
	michael = "llmmlklkikmkjllkljmjjmklklmknijjlkjkhlk",
	kaiser = "fjkmnkjikjklkljkjikmkmmllllhmlkkjkjlilo",
	san = "jiimmjiigjokmklijikkiiimjlojolhkhjiifhi",
	kass = "nhgjjijhiilhhhjiifiihujjkkiiljhjhighgjk",
	kathie = "ljkkljhkkjmkgjijjiijikllkkllmmhkijjkgij",
}
V.TALK = { count = true, search = true, alone = true, phone = true, look = true, friend = true }
-- who sounds like where; the women are marked
V.GROUP = { urban = { "tyrone", "chris" }, latin = { "cesar", "santi", "franco" }, south = { "dale", "boone", "san" },
	any = { "michael", "kaiser", "kass", "kathie" } }
V.WOMAN = { san = true, kass = true, kathie = true }
V.GANG = { ["Kingfishers"] = "south", ["Kolt & Associates"] = "south", ["Final Chapter"] = "south", ["PTT"] = "urban", ["San 4 San"] = "urban",
	["Guardia"] = "latin", ["La Polilla Negra"] = "latin", ["M7 Mara"] = "latin" }

-- The game's own lines by kind: names as its tables have them (an unfinished joaat of the name asks for them).
V.OWN = {
	gun = { "threaten_mug", "threaten_mug_hurry_up_money", "crime_threaten", "hands_up", "challenge_threaten", "intimidate" },
	hurry = { "threaten_mug_hurry_up_money", "threaten_mug", "drop_bag", "hands_up", "crime_threaten" },
	far = { "intimidate", "challenge_threaten", "provoke_generic", "challenge" },
	block = { "provoke_generic", "intimidate", "challenge" },
	fight = { "combat_taunt", "challenge_threaten", "generic_insult_high", "generic_insult" },
	back = { "generic_frightened_high", "generic_frightened", "generic_shocked_high", "generic_shocked" },
	chase = { "generic_frightened_high", "generic_frightened" },
}
V.OWN.box, V.OWN.car = V.OWN.far, V.OWN.far

local api, tick = nil, 0
-- The lines of one voice and kind, made when asked for (all 468 at once would cost this script 100 KB).
local function lines(v, kind)
	local t = {}
	local all = " " .. (V.LINES[v] or "")
	local from = string.find(all, " " .. kind .. ":", 1, true)
	if from == nil then
		return t
	end
	local _, n = string.gsub(string.sub(all, 1, from), "%d+", "")      -- the lines before these
	for d, m in string.gmatch(string.match(all, "^ " .. kind .. ":(%S+)", from) or "", "(%d+)(m?)") do
		local c = string.byte(V.LEVEL[v] or "", n + #t + 1) or 109
		table.insert(t, { file = v .. "_" .. kind .. (#t + 1), secs = tonumber(d) / 10, m = m == "m", gain = 10 ^ ((c - 109) / 40) })
	end
	return t
end
V.lines = lines

local function q(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	if ok then
		return v
	end
	return nil
end
local function yes(v)
	return v == true or v == 1
end
local function at(h)
	if type(h) ~= "string" or vise.native.handle_valid(h) ~= true then
		return nil
	end
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
		return x, y, z + 0.6
	end
	return nil
end
function V.hash(s)
	local h = 0
	for i = 1, #s do
		h = bit32.band(h + string.byte(s, i), 0xFFFFFFFF)
		h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF)
		h = bit32.bxor(h, bit32.rshift(h, 6))
	end
	return h
end

-- a: { log, tps }
function V.init(a)
	api = a
	return V
end

-- A voice for somebody: woman or man, `group` (a key of V.GROUP), not one of `taken` (a list) when another fits.
local last_cast = {}
function V.cast(woman, group, taken)
	local best, top = {}, -1
	for g, names in V.GROUP do
		for _, v in names do
			if (V.WOMAN[v] == true) == (woman == true) then
				local s = (g == group and g ~= "any" and 4 or (g == "any" or group == "any") and 2 or 0)
				if not woman and s == 0 then
					continue                         -- (a man from another part of the map: not at all)
				end
				if taken and table.find(taken, v) then
					s -= 10
				end
				if table.find(last_cast, v) then       -- (heard lately)
					s -= 3
				end
				if s > top or #best == 0 then
					best, top = { v }, s
				elseif s == top then
					table.insert(best, v)
				end
			end
		end
	end
	table.sort(best)
	local v = best[math.random(#best)]
	table.insert(last_cast, v)
	if #last_cast > 4 then
		table.remove(last_cast, 1)
	end
	return v
end

-- How loud, in percent: set in the F12 menu (drug_dealer.luau keeps it and tells us), heard at once on a line.
local level, sample = 90, false
pcall(vise.events.on, "drug_voice_level", function(s)
	local n, hear = string.match(tostring(s), "^(%d+)|?(%a*)")
	level = math.clamp(tonumber(n) or 90, 0, 300)
	sample = hear == "hear"
end)
pcall(vise.events.emit, "drug_voice_ask", "")
local function loud(l, kind)
	return math.min(4, C.volume * level / 100 * (l.gain or 1) * (V.TALK[kind] and C.quiet or 1))
end

-- Where a sound is put: where he stands, or further off on the same line when a wall is between. VISE has no volume for a
-- sound that is already playing, but makes it quieter and duller with distance.
local function placed(e, x, y, cx, cy)
	if cx == nil then
		return x, y
	end
	if tick >= (e.los or 0) then
		e.los = tick + 9
		e.behind = e.me ~= nil and q("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32,i32->b", e.me, e.h, 1, 1) == false
	end
	local want = e.behind and C.wall or 0
	e.wall = e.wall == nil and want or e.wall + math.clamp(want - e.wall, -0.06, 0.06)
	if e.wall <= 0 then
		return x, y
	end
	local dx, dy = x - cx, y - cy
	local d = math.max(0.5, math.sqrt(dx * dx + dy * dy))
	local a = d + math.max(0, C.far - math.max(d, C.near)) * e.wall
	return cx + dx / d * a, cy + dy / d * a
end
local function cam()
	local ok, cx, cy, cz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
	local ok2, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if ok and ok2 and type(cx) == "number" and type(rz) == "number" then
		if type(vise.audio) == "table" then
			pcall(vise.audio.listener, cx, cy, cz, math.abs(rz) > 6.4 and math.rad(rz) or rz)
		end
		return cx, cy, cz
	end
	return nil
end

local heard = {}         -- files lately played, the oldest first
local function pick(voice, kind, woman_listens)
	local t, fresh, old, oldest = lines(voice, kind), {}, nil, math.huge
	for _, l in t do
		if not (l.m and woman_listens) then
			local i = table.find(heard, l.file)
			if i == nil then
				table.insert(fresh, l)
			elseif i < oldest then
				old, oldest = l, i
			end
		end
	end
	return #fresh > 0 and fresh[math.random(#fresh)] or old
end

-- One at a time: our lines never talk over each other, nor over a line of the game's own on the same person
-- (they overlapped: "Drinks are on you tonight, buddy!" ran into "All right, dammit!").
-- Seconds a line may wait for its turn; then it is left out. The others: 2.
local PATIENT = { gun = 6, took = 6, empty = 6, give = 8, made = 9, far = 4, count = 4, search = 4, alone = 4, phone = 4, look = 4, friend = 4, bye = 4 }
local gate = nil               -- a game line we asked for: { h, till }
local live, wait = {}, {}      -- sounds on air: { id, h, ends }; what is still to come: { at, h, me, kind, voice, own }
local bad = 0
V.silent = false               -- neither sound nor subtitles: the text boxes of the callers do it then
local mute = false             -- the recordings do not play (no files, no sound device)
local TEXT = nil               -- lib\drug_voice_text.luau, once it is needed; false: not there
local function can_text()
	if C.text == false or type(vise.subtitle) ~= "table" or type(vise.subtitle.show) ~= "function" then
		return false
	end
	if TEXT == nil then
		local ok, m = pcall(require, "drug_voice_text")
		TEXT = ok and type(m) == "table" and m or false
		if TEXT == false and api then
			api.log("drug_voices: no lib\\drug_voice_text.luau: no subtitles")
		end
	end
	return TEXT ~= false
end
local function hear(on)        -- the recordings play, or they do not
	mute = not on
	V.silent = mute and not can_text()
end
local function sound()
	return type(vise.audio) == "table" and type(vise.audio.play_at) == "function"
end
local function words(l)
	local v, k = string.match(l.file, "^(%a+)_(%a+%d+)$")
	local all = v and TEXT and TEXT[v]
	if type(all) ~= "string" then
		return nil
	end
	local a, b = string.find(all, "\n" .. k .. "=", 1, true)
	if a == nil and string.sub(all, 1, #k + 1) == k .. "=" then
		b = #k + 1
	end
	return b and string.match(all, "^[^\n]+", b + 1) or nil
end
-- The line as a subtitle. It takes its turn like a spoken one: { h, ends, text }, no sound id.
local function show(w, l, also)
	local s = can_text() and words(l) or nil
	if s == nil then
		return false
	end
	local secs = math.max(l.secs, math.clamp(1.6 + #s / C.read, 2, 8))
	local ok, did = pcall(vise.subtitle.show, s, math.floor(secs * 1000))
	if not ok or did == false then
		api.log("drug_voices: no subtitle for " .. l.file .. ": " .. tostring(did))
		return false
	end
	if not also then
		table.insert(live, { h = w.h, me = w.me, text = true, ends = tick + math.floor(secs * api.tps) + 5 })
		api.log(string.format("drug_voices: %s as text, %.1f s: %s", l.file, secs, s))
	end
	return true
end
local function noted(l)
	local was = table.find(heard, l.file)
	if was then
		table.remove(heard, was)
	end
	table.insert(heard, l.file)
	if #heard > C.remember then
		table.remove(heard, 1)
	end
end
local function play(w)
	local x, y, z = at(w.h)
	if x == nil then
		return false
	end
	local l = pick(w.voice, w.kind, w.girl)
	if l == nil then
		return false
	end
	if mute or not sound() then
		if show(w, l) then
			noted(l)
			return true
		end
		return false
	end
	local e = { h = w.h, me = w.me }
	local cx, cy = cam()
	x, y = placed(e, x, y, cx, cy)
	local ok, id = pcall(vise.audio.play_at, C.dir .. l.file .. ".wav", x, y, z, { volume = loud(l, w.kind), near = C.near, far = C.far })
	if not ok or type(id) ~= "number" then
		bad += 1
		api.log("drug_voices: " .. l.file .. " does not play: " .. tostring(id))
		if bad >= 2 then
			hear(false)
			V.again = tick + 90 * api.tps      -- (tried again then)
		end
		if show(w, l) then               -- (this one is read, then)
			noted(l)
			return true
		end
		return false
	end
	bad = 0
	hear(true)
	noted(l)
	if C.text == true then
		show(w, l, true)
	end
	e.id, e.ends = id, tick + math.floor(l.secs * api.tps) + 10
	table.insert(live, e)
	api.log(string.format("drug_voices: %s, volume %.2f%s", l.file, loud(l, w.kind), e.behind and ", behind a wall" or ""))
	return true
end

-- ---- the game's own lines -----------------------------------------------------------------
local own = {}           -- model -> { kind -> the names this person's voice has }; `no`: asked and nothing was heard
local function model(h)
	return string.lower((string.gsub(tostring(q("ENTITY::GET_ENTITY_MODEL", "h->u64", h)), "^0[xX]", "")))
end
local function own_lines(h)
	local m = model(h)
	if own[m] == nil then
		own[m] = { no = {}, name = m }
		local all = {}
		for kind, names in V.OWN do
			own[m][kind] = {}
			for _, n in names do
				if yes(q("AUDIO::DOES_CONTEXT_EXIST_FOR_THIS_PED", "h,u32,b->b", h, V.hash(n), false)) then
					table.insert(own[m][kind], n)
					all[n] = true
				end
			end
		end
		local t = {}
		for n in all do
			table.insert(t, n)
		end
		table.sort(t)
		api.log("drug_voices: own lines of " .. m .. ": " .. (#t > 0 and table.concat(t, ", ") or "none of those asked for"))
	end
	return own[m]
end
local function ask_game(w)
	local o = own_lines(w.h)
	local can = {}
	for _, n in o[w.kind] or {} do
		if not o.no[n] then
			table.insert(can, n)
		end
	end
	if #can == 0 or yes(q("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", w.h)) then
		return false
	end
	local n = can[math.random(#can)]
	local b = buffer.create(0x60)
	buffer.writeu32(b, 0x10, V.hash(n))
	buffer.writei32(b, 0x18, -1)
	buffer.writeu32(b, 0x1C, 0xF85DD899)
	buffer.writei32(b, 0x24, 4)
	buffer.writei32(b, 0x28, 2)
	buffer.writestring(b, 0x2C, w.me)
	buffer.writei32(b, 0x3C, 2)
	buffer.writei32(b, 0x40, 2)
	buffer.writeu32(b, 0x44, 0x00010101)
	pcall(N, "AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,sbuf->b", w.h, b)
	w.name, w.list, w.look = n, o, tick + C.check
	return true
end

-- Somebody says a line of this kind. o: { own = a gang member (the game's line first), wait = seconds from now }.
-- False: no sound can be had (say it in a text box then).
function V.say(h, me, kind, voice, o)
	if not C.on or api == nil or V.silent or not (sound() or can_text()) then
		return false
	end
	o = o or {}
	table.insert(wait, { at = tick + math.floor((o.wait or 0) * api.tps), h = h, me = me, kind = kind, voice = voice, own = o.own == true and C.game_lines,
		girl = type(me) == "string" and q("PED::IS_PED_MALE", "h->b", me) == false })
	return true
end
function V.busy(h)       -- is he (or, with nothing, anybody) speaking, or about to
	for _, t in { live, wait } do
		for _, e in t do
			if (h == nil or e.h == h) and e.fade == nil then
				return true
			end
		end
	end
	return false
end
-- What he still had to say is off; what he is saying dies away (now: stops at once). The sound is carried off into the
-- distance for that, as VISE has no volume for one that is already playing.
function V.hush(h, now)
	for i = #wait, 1, -1 do
		if h == nil or wait[i].h == h then
			table.remove(wait, i)
		end
	end
	for i = #live, 1, -1 do
		if h == nil or live[i].h == h then
			if live[i].text then             -- (a subtitle: the next one may come, it writes over this)
				table.remove(live, i)
			elseif now or C.fade <= 0 then
				pcall(vise.audio.stop, live[i].id)
				table.remove(live, i)
			elseif live[i].fade == nil then
				live[i].fade = tick
				live[i].ends = math.min(live[i].ends, tick + math.ceil(C.fade * api.tps))
			end
		end
	end
end

-- Every tick.
function V.step()
	tick += 1
	if tick == 150 or (mute and tick >= (V.again or 0)) then      -- a line nobody can hear: are the files there, and does the sound system play at all?
		local ok, id = false, "no sound in this VISE"
		if sound() then
			ok, id = pcall(vise.audio.play_at, C.dir .. "chris_bye1.wav", 0, 0, -500, { volume = 0.001, near = 1, far = 2 })
		end
		local was = mute
		hear(ok and type(id) == "number")
		V.again = tick + 90 * api.tps
		if ok and type(id) == "number" then
			pcall(vise.audio.stop, id)
		end
		if tick == 150 or was ~= mute then
			api.log("drug_voices: sound: " .. (not mute and "yes" or "no (" .. tostring(id) .. "): " .. (V.silent and "text boxes instead" or "the lines as subtitles")))
		end
	end
	if sample then
		sample = false
		if V.sample ~= false and api ~= nil and not mute and type(vise.audio) == "table" and type(vise.audio.play_at) == "function" then
			local cx, cy, cz = cam()
			local l = lines("dale", "gun")[1]
			if cx and l then
				pcall(vise.audio.stop, V.sampled or 0)
				local ok, id = pcall(vise.audio.play_at, C.dir .. l.file .. ".wav", cx, cy, cz, { volume = loud(l, "gun"), near = C.near, far = C.far })
				V.sampled = ok and type(id) == "number" and id or nil
			end
		end
	end
	if #live == 0 and #wait == 0 then
		return
	end
	local cx, cy, cz = cam()
	for i = #live, 1, -1 do
		local e = live[i]
		local x, y, z = at(e.h)
		if e.text then
			if tick >= e.ends then
				table.remove(live, i)
			end
		elseif x == nil or tick >= e.ends or yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", e.h)) then
			pcall(vise.audio.stop, e.id)
			table.remove(live, i)
		elseif e.fade ~= nil then
			if cx then
				local dx, dy = x - cx, y - cy
				local d = math.max(0.5, math.sqrt(dx * dx + dy * dy))
				local far = math.max(d, C.near) + (C.far - C.near) * math.min(1, (tick - e.fade) / (C.fade * api.tps))
				pcall(vise.audio.move, e.id, cx + dx / d * far, cy + dy / d * far, z)
			end
		elseif tick % 2 == 0 then
			x, y = placed(e, x, y, cx, cy)
			pcall(vise.audio.move, e.id, x, y, z)
		end
	end
	if gate and (tick >= gate.till or not yes(q("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", gate.h))) then
		gate = nil
	end
	local taken, first = gate ~= nil, nil
	for _, e in live do
		taken = taken or e.fade == nil
	end
	for i = #wait, 1, -1 do                  -- whose turn is it? The one asked for first
		local w = wait[i]
		taken = taken or w.look ~= nil
		if w.look == nil and tick > w.at + ((PATIENT[w.kind] or 2) + (mute and C.text_wait or 0)) * api.tps then
			table.remove(wait, i)
			api.log("drug_voices: left out (too late): " .. tostring(w.voice) .. "_" .. w.kind)
		elseif w.look == nil and tick >= w.at and (first == nil or w.at <= first.at) then
			first = w
		end
	end
	if first ~= nil and not taken and yes(q("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", first.h)) then
		first.held = first.held or tick
		if tick - first.held < 1.5 * api.tps then
			taken = true                     -- (he is in the middle of a line of the game's)
		else
			pcall(N, "AUDIO::STOP_CURRENT_PLAYING_SPEECH", "h,i32->", first.h, 0)
		end
	end
	for i = #wait, 1, -1 do
		local w = wait[i]
		if w.look ~= nil then                -- the game was asked: does he speak?
			if tick >= w.look then
				table.remove(wait, i)
				local now = q("AUDIO::_GET_PLAYING_SPEECH_CONTEXT", "h->u32", w.h)
				local on = (type(now) == "number" and now ~= 0) or yes(q("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", w.h))
				api.log("drug_voices: the game's own " .. w.name .. " (" .. w.list.name .. "): " .. (on and "plays" or "not heard, a recording instead"))
				if not on then
					w.list.no[w.name] = true
					play(w)
				else
					gate = { h = w.h, till = tick + 5 * api.tps }
				end
			end
		elseif w == first and not taken then
			if at(w.h) == nil or yes(q("ENTITY::IS_ENTITY_DEAD", "h->b", w.h)) then
				table.remove(wait, i)
			elseif not (w.own and ask_game(w)) then
				table.remove(wait, i)
				play(w)
			end
		end
	end
end
function V.stop()
	V.hush(nil, true)
end

return V
