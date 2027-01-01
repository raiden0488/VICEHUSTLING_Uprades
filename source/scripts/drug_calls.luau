-- FORK ADDITION (not in sylvester's VICEHUSTLING): people who get in touch call you, with a voice.
--
-- Another script sends the event "drug_call" with a table:
--   who    the name shown ("The Plug")
--   words  what he says; also the text you get when you do not pick up
--   key    a row of VOICE below, or
--   wav    a sound file under scripts, with secs, its length in seconds
--   pic    a picture in the scripts folder (left out: the row's, or none)
--   contact  his row's id in the phone's contacts, for the text (may be left out)
--   text   true: only a text, no call
-- vise.events.emit returns how many scripts listen: 0 means this one is not running, so say it the
-- old way. Without a sound file a call has nobody to listen to, so it comes as a text.
--
-- The phone rings with the game's own ringtone and a card like the game's own says who it is. D-pad
-- up (Up arrow) answers: the phone goes to your ear and he talks, with subtitles. D-pad down (Down
-- arrow) turns him away or hangs up; holding B hangs up too. A call you miss or turn away comes as a text. Nothing rings while you are
-- wanted, in a story mission, dead, or on the phone: it waits, and after CONFIG.patience it is a text.
--
-- VISE cannot bring up the game's own incoming-call screen while the phone is away, so the card is
-- drawn here (drug_call_*.png); if that cannot be done, a notice of the game's stands in for it.
-- It tells the event "drug_inbox" { who, words, tag } what you heard, missed or got as a text. vise.log lines begin with "drug_calls: ". To take it off: delete this file.

local CONFIG = {
	-- FOR TESTING: rings by itself after this many quiet seconds of play, each time the game is
	-- started, until it has been answered once. false: never.
	test_after = false,
	test = { who = "The Plug", key = "rep2" },
	ring_secs = 15,          -- how long it rings
	ring_every = 3.0,        -- seconds from ring to ring
	patience = 240,          -- seconds a call waits for a quiet moment before it is a text
	rush = 20,               -- the same for an urgent one
	gap = 6,                 -- seconds between two calls
	pick_up = 0.9,           -- from your press to his first word (the phone goes to your ear)
	volume = 1.0,
	phone_state = 7,         -- the game's "on a call" pose, as drug_orders.luau has it
	launch = 0x4CF871D0,     -- the game's "take the phone out" control, held back while it rings
	ring_game = { on = true, set = "cellphone_ringtones", sound = "cellphone_ringtone_01", secs = 1.9, bank = "" },
	ring_file = "drug_ring.wav",     -- when the game's ringtone cannot be had
}
-- A row with secs = 0 has no recording yet: it comes as a text. rush: it waits CONFIG.rush seconds at
-- most, not CONFIG.patience. also: the exact words (which corner, how much) follow as a text.
-- Not here on purpose, so always a text: know3, know4, raid_off and the first debt reminder (owe).
local VOICE = {
	rep2 = { wav = "drug_sounds/plug_rep2.wav", secs = 11.6, pic = "drug_plug_contact.png",
		words = "Yo, it's me. You come back, and you pay. I like that. So I'll bring more for you from here on. Short one day? I can put a little on the arm. Alright. Stay up." },
	rep3 = { wav = "drug_sounds/plug_rep3.wav", secs = 11.0, pic = "drug_plug_contact.png",
		words = "It's me. Listen. You been good for my money, every time. So I'm done playing it small with you. I'll go heavier from now on. Don't make me regret it." },
	rep4 = { wav = "drug_sounds/plug_rep4.wav", secs = 10.2, pic = "drug_plug_contact.png",
		words = "Yeah, it's me. I been doing this a long time, and nobody moves it like you. So here's the deal. Whatever you need, I'll have it. Just come see me." },
	raid_watch = { wav = "drug_sounds/plug_raid_watch.wav", secs = 10.6, pic = "drug_plug_contact.png", rush = true, also = true,
		words = "Hey. Don't say nothing, just listen. They're watching one of your spots. Get the work out, get the money out, and stay away for a while. I'll text you which one." },
	raid_lab = { wav = "drug_sounds/plug_raid_lab.wav", secs = 7.1, pic = "drug_plug_contact.png", rush = true, also = true,
		words = "Yo, pick your head up. Police are about to hit your lab. You got a few minutes, that's it. Move the stash, right now." },
	raid_corner = { wav = "drug_sounds/plug_raid_corner.wav", secs = 6.4, pic = "drug_plug_contact.png", rush = true, also = true,
		words = "Yo. Police are about to roll on one of your corners. Get the cash out of there, quick. I'm texting you which one." },
	owe_last = { wav = "drug_sounds/plug_owe_last.wav", secs = 8.1, pic = "drug_plug_contact.png", also = true,
		words = "It's me. You know why I'm calling. You're almost out of time on that money. I'm not calling again. Bring me what you owe." },
	owe_up = { wav = "drug_sounds/plug_owe_up.wav", secs = 9.1, pic = "drug_plug_contact.png", also = true,
		words = "Time's up. I gave you every chance, and you still got my money. So my people are gonna come take it back. One way or another." },
	owe_hit = { wav = "drug_sounds/plug_owe_hit.wav", secs = 5.3, pic = "drug_plug_contact.png", rush = true,
		words = "You were told. Now it's out of my hands. My people are on their way to you." },
}

local TAG = "drug_calls: "
local N = vise.native.call
local GR_ok, GR = pcall(require, "drug_ring")
local M_ok, DMAP = pcall(require, "drug_map")
local queue = {}
local cur = nil          -- the call under way
local ear = nil          -- the character with the phone at the ear
local pics = {}
local now, tick, free_at = 0, 0, 0
local quiet = 0
local contacts = {}       -- name -> his row in the phone's contacts
local got, was = pcall(vise.storage.get, "tested_card")
local tested = CONFIG.test_after == false or (got and was == true)

local function log(text)
	vise.log(TAG .. text)
end
local function q(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	if ok then
		return v
	end
	return nil
end
local function me()
	local ped = q("PLAYER::PLAYER_PED_ID", "->h")
	if ped ~= nil and vise.native.handle_valid(ped) then
		return ped
	end
	return nil
end
local function gameui()
	local g = vise.gameui
	if type(g) ~= "table" then
		return nil
	end
	local ok, here = pcall(g.available)
	return ok and here == true and g or nil
end
local function phone_state(ped)
	return q("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped)
end

-- Why it cannot ring now; nil: it can.
local function busy()
	local ped = me()
	if ped == nil then
		return "no character"
	elseif gameui() == nil then
		return "the game's screen is not ready"
	elseif q("ENTITY::IS_ENTITY_DEAD", "h->b", ped) == true then
		return "dead"
	elseif (tonumber(q("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)) or 0) > 0 then
		return "wanted"
	elseif M_ok and type(DMAP) == "table" and DMAP.mission() == true then
		return "a story mission"
	elseif phone_state(ped) ~= -1 then
		return "the phone is in use"
	end
	return nil
end

-- VISE refuses a file that is already loaded under another name, so these are the names the other
-- scripts gave theirs (drug_phone.luau, drug_badge.luau). Any other file goes by its own.
local PIC_NAME = { ["drug_plug_contact.png"] = "vicehustling_plug_contact", ["drug_badge_contact.png"] = "vicehustling_badge_contact" }
local function picture(file)
	if type(file) ~= "string" or file == "" then
		return nil
	end
	if pics[file] == nil then
		local g = gameui()
		if g == nil or type(g.picture_load) ~= "function" then
			return nil
		end
		local ok, key, why = pcall(g.picture_load, file, PIC_NAME[file])
		if ok and (type(key) == "string" or type(key) == "number") then
			pics[file] = key
		else
			pics[file] = false
			log("no picture " .. file .. ": " .. tostring(ok and why or key))
		end
	end
	return pics[file] or nil
end

local function cstr(text)
	local b = buffer.create(#text + 1)
	buffer.writestring(b, 0, text)
	return b
end

-- The words as a text message: the game's own bubble, and kept in Messages when he is a contact.
local function text_send(c)
	pcall(vise.events.emit, "drug_inbox", { who = c.who, words = c.words, tag = c.missed and "missed call" or nil })      -- for the page that keeps messages
	local row = type(c.contact) == "number" and c.contact or contacts[c.who]
	local id = row or vise.joaat(c.who)
	local words = string.sub(c.words, 1, 240)
	local kept = nil
	if row ~= nil then
		kept = q("VISE::_SMS_SEND", "u32,buf,i32,u32->u32", id, cstr(words), 0, 0)
	end
	local ok, shown = pcall(vise.events.emit, "drug_box_note", c.who .. "|" .. words)      -- FORK CHANGE: the box on the left first
	if not (ok and type(shown) == "number" and shown > 0) then
		ok, shown = pcall(N, "VISE::_PHONE_NOTIFY", "u32,buf,buf,buf,u32,u64,u32->u32",
		id, cstr(c.who), cstr(c.who), cstr(words), 1, picture(c.pic) or 0, 8000)
	end
	local up = ok and type(shown) == "number" and shown > 0
	log("text from " .. c.who .. ": " .. (up and "shown" or "not shown (" .. tostring(shown) .. ")")
		.. (kept ~= nil and ", kept in Messages: " .. tostring(kept) or ""))
	if not up then
		pcall(vise.events.emit, "drug_state", "M|" .. c.who .. ": " .. words)
	end
end

-- ---- The phone at your ear, as drug_orders.luau does it ------------------------------------------
local function ear_on()
	local ped = me()
	if ped == nil then
		return
	end
	local st = phone_state(ped)
	local can = q("MOBILE::_CAN_PED_ENTER_MOBILE_PHONE_STATE", "h,i32,b->b", ped, CONFIG.phone_state, false)
	local model = q("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u64", ped)
	if st ~= -1 or can ~= true or model == nil then
		return log("phone to the ear: not now (phone state " .. tostring(st) .. ", the game allows it " .. tostring(can) .. ")")
	end
	local ok, e = pcall(N, "MOBILE::_CREATE_MOBILE_PHONE_FOR_PED", "h,i32,i32,f32,b,u64,b->", ped, 0, CONFIG.phone_state, -1.0, false, model, false)
	if ok then
		ear = ped
	end
	log("phone to the ear: " .. (ok and "asked" or tostring(e)))
end
local function ear_off()
	local ped = ear
	ear = nil
	if ped ~= nil and vise.native.handle_valid(ped) and phone_state(ped) == CONFIG.phone_state then
		pcall(N, "MOBILE::_DESTROY_MOBILE_PHONE_FOR_PED", "h,b,b->", ped, false, false)
	end
end

-- ---- The card, as the game draws its own calls ------------------------------------------------------
-- Measured on pictures of the game (a call from Lucia, one to Joey), in units of a screen 1080 high:
-- bottom right, a dark card, a round picture with a green phone on it, the name, "Incoming Call...",
-- then how long you talk. The button to press stands at its left.
local CARD = { w = 393, h = 82, right = 34, bottom = 26, face_x = 8, face_y = 8, face_w = 72, face_h = 66,
	text_x = 90, name_y = 18, line_y = 48.5, cap = 15.5, text_w = 285, button = 28, button_x = -44, button_y = 44, fade = 0.2 }
local FACE = { ["drug_plug_contact.png"] = "drug_call_plug.png", ["drug_badge_contact.png"] = "drug_call_badge.png" }
local Draw_ok, Draw = pcall(require, "ui_kit_draw")
local card = nil          -- what it shows: name, line, icon, face, a (how far it has faded in), on
local card_bad = not (Draw_ok and type(Draw) == "table")
if card_bad then
	log("the kit that draws the card is not here: " .. tostring(Draw))
end

-- The kit chooses how it draws in its first frame (card_frame, below): a call waits for that.
local function card_waits()
	return not card_bad and Draw.backend() == nil
end
-- Everything it needs is there.
local function card_ready()
	return not card_bad and Draw.backend() == "game" and Draw.picture("drug_call_card.png", "vh_call_card") ~= nil
		and Draw.picture("drug_call_phone.png", "vh_call_phone") ~= nil
end
local function card_face(pic)
	local file = FACE[pic or ""]
	return file ~= nil and Draw.picture(file, "vh_" .. (string.gsub(file, "%W", "_"))) or Draw.picture("drug_call_phone.png", "vh_call_phone")
end
-- FORK CHANGE: first choice: drug_ui.luau's own box on the left (lib\drug_callbox.luau). True when it listens.
local function left_say(text)
	local ok, heard = pcall(vise.events.emit, "drug_call_box", text)
	return ok and type(heard) == "number" and heard > 0
end
local function left_step(dt)
	if not card.on then
		left_say("")
		card = nil
		return
	end
	card.t = (card.t or 0) - dt
	if card.t <= 0 or card.line ~= card.told then
		card.t, card.told = 0.5, card.line
		left_say(card.icon == "btn_b" and "talk|" .. card.name .. "|" .. card.line or "ring|" .. card.name)
	end
end
local function card_draw(dt)
	card.a = math.clamp(card.a + (card.on and dt or -dt) / CARD.fade, 0, 1)
	if card.a <= 0 and not card.on then
		card = nil
		return
	end
	local x = Draw.width() - CARD.right - CARD.w + (1 - card.a) * 24
	local y = Draw.height() - CARD.bottom - CARD.h
	Draw.set_alpha(card.a)
	Draw.image(Draw.picture("drug_call_card.png", "vh_call_card"), x, y, CARD.w, CARD.h)
	Draw.image(card.face, x + CARD.face_x, y + CARD.face_y, CARD.face_w, CARD.face_h)
	Draw.text(card.name, x + CARD.text_x, y + CARD.name_y, { size = Draw.cap_size(CARD.cap, "bold"), face = "bold",
		color = { 250, 250, 250, 1 }, capline = true, max_width = CARD.text_w })
	Draw.text(card.line, x + CARD.text_x, y + CARD.line_y, { size = Draw.cap_size(CARD.cap, "plain"), face = "plain",
		color = { 235, 235, 235, 1 }, capline = true, max_width = CARD.text_w })
	Draw.icon(card.icon, x + CARD.button_x, y + CARD.button_y, CARD.button, CARD.button)
	Draw.set_alpha(1)
end
local function card_frame(dt)
	if card ~= nil and card.left then      -- FORK CHANGE
		return left_step(dt)
	end
	if card_bad or (card == nil and cur == nil and #queue == 0) then
		return
	end
	local ok, e = pcall(function()
		Draw.begin_frame(dt)
		if card ~= nil then
			card_draw(dt)
		end
		Draw.end_frame()
	end)
	if not ok then
		card_bad, card = true, nil
		log("the card could not be drawn: " .. tostring(e))
	end
end

-- ---- One call -----------------------------------------------------------------------------------------
-- The words in pieces a subtitle can hold, each with when it starts (by its share of the letters).
local function pieces(words, secs)
	local list, part = {}, ""
	for s in string.gmatch(words, "[^%.%?!]+[%.%?!]*%s*") do
		if part ~= "" and #part + #s > 70 then
			table.insert(list, part)
			part = ""
		end
		part ..= s
	end
	if part ~= "" then
		table.insert(list, part)
	end
	local all, at = 0, 0
	for _, p in list do
		all += #p
	end
	local out = {}
	for i, p in list do
		local len = secs * #p / math.max(all, 1)
		out[i] = { text = (string.gsub(p, "%s+$", "")), at = at, len = len }
		at += len
	end
	return out
end

local function card_off(c)
	local g = vise.gameui
	if c.card ~= nil and type(g) == "table" then
		pcall(g.cancel, c.card)
	end
	c.card = nil
	if card ~= nil then
		card.on = false
	end
end
local function ring_step(on)
	if GR_ok then
		pcall(GR.step, CONFIG.ring_game, vise.audio, N, tick, cur ~= nil, on, CONFIG.ring_file)
	end
end
local function ring()
	local ok, done = false, false
	if GR_ok then
		ok, done = pcall(GR.ring, CONFIG.ring_game, vise.audio, N, tick, 43)
	end
	if not (ok and done == true) then
		pcall(vise.audio.play, CONFIG.ring_file)
	end
	pcall(N, "PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, 350, 120)
end
local function sound_stop(c)
	if c.sound ~= nil then
		pcall(vise.audio.stop, c.sound)
		c.sound = nil
	end
end
local function finish(how, text)
	local c = cur
	cur = nil
	free_at = now + CONFIG.gap
	card_off(c)
	sound_stop(c)
	if c.stage == "talk" and type(vise.subtitle) == "table" then
		pcall(vise.subtitle.clear)
	end
	ring_step(false)
	ear_off()
	log("call from " .. c.who .. ": " .. how)
	if c.stage == "talk" then
		pcall(vise.events.emit, "drug_inbox", { who = c.who, words = c.said or c.words, tag = "call" })
	elseif text then
		c.missed = true
	end
	if text then
		text_send(c)
	end
end

local function pad_hit(name)
	local I = vise.input
	if not I.pad_just_pressed(name) then
		return false
	end
	for _, held in { "LS", "RS", "LB", "RB" } do      -- a chord of another mod
		if I.pad_is_down(held) then
			return false
		end
	end
	return true
end

local function start(c)
	cur = c
	c.stage, c.t, c.next_ring = "ring", 0, 0.8        -- (the ringtone gets a moment to load)
	if left_say("ring|" .. c.who) then      -- FORK CHANGE
		card = { name = c.who, line = "Incoming Call...", icon = "btn_dpad_up", on = true, left = true }
		return log("ringing: " .. c.who .. " (the box on the left)")
	end
	local ready, yes = pcall(card_ready)
	if ready and yes then
		card = { name = c.who, line = "Incoming Call...", icon = "btn_dpad_up", face = card_face(c.pic), a = 0, on = true }
		return log("ringing: " .. c.who)
	end
	log("the game's notice stands in for the card (" .. (card_bad and "it failed before" or "drawing with " .. tostring(Draw.backend())) .. (ready and "" or ", " .. tostring(yes)) .. ")")
	local g = gameui()
	local ok, id, why = pcall(g.notice, "card", c.who .. " is calling", "D-pad up to answer, D-pad down to ignore.", picture(c.pic), CONFIG.ring_secs + 1)
	if ok and type(id) == "number" then
		c.card = id
	end
	log("ringing: " .. c.who .. (c.card and "" or " (no card: " .. tostring(ok and why or id) .. ")"))
end

local function talk(c)
	c.stage, c.t, c.i = "talk", -CONFIG.pick_up, 0
	c.held = 0
	if card ~= nil then
		card.line, card.icon = "00:00", "btn_b"
	else
		card_off(c)
	end
	ring_step(false)
	c.pieces = pieces(c.said or c.words, c.secs)
	log("answered: " .. c.who)
	if c.test then
		pcall(vise.storage.set, "tested_card", true)
	end
	ear_on()
end

local function speak(c)
	local ok, id = pcall(vise.audio.play_at, c.wav, 0, 0, 0, { volume = CONFIG.volume, near = 1000, far = 2000 })
	if ok and type(id) == "number" then
		c.sound = id
		log("voice: " .. c.wav)
		return
	end
	local ok2, did = pcall(vise.audio.play, c.wav)
	log("voice: play_at said " .. tostring(id) .. ", play " .. tostring(ok2 and did))
end

local function step(dt)
	local c = cur
	c.t += dt
	if me() == nil or q("ENTITY::IS_ENTITY_DEAD", "h->b", me()) == true then
		return finish("cut off", c.stage == "ring")
	end
	if c.stage == "ring" then
		pcall(N, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, CONFIG.launch, true)
		if c.t > 0.4 then
			if pad_hit("DPAD_UP") or vise.input.just_pressed("UP") then
				return talk(c)
			elseif pad_hit("DPAD_DOWN") or vise.input.just_pressed("DOWN") then
				return finish("turned away", true)
			end
		end
		if c.t >= CONFIG.ring_secs then
			return finish("missed", true)
		end
		if c.t >= c.next_ring then
			c.next_ring = c.t + CONFIG.ring_every
			ring()
		end
		ring_step(true)
		return
	end
	if card ~= nil then       -- the game's own: hold B to hang up
		local I, s = vise.input, math.floor(math.max(c.t, 0))
		card.line = string.format("%02d:%02d", s // 60, s % 60)
		c.held = I.pad_is_down("B") and not (I.pad_is_down("LS") or I.pad_is_down("RS") or I.pad_is_down("LB") or I.pad_is_down("RB")) and c.held + dt or 0
	end
	if c.t < 0 then
		return
	end
	if not c.spoke then
		c.spoke = true
		speak(c)
	end
	local nxt = c.pieces[c.i + 1]
	if nxt ~= nil and c.t >= nxt.at then
		c.i += 1
		pcall(vise.subtitle.show, c.who .. ": " .. nxt.text, math.floor(nxt.len * 1000) + 150)
	end
	if c.held >= 0.6 or pad_hit("DPAD_DOWN") or vise.input.just_pressed("DOWN") then
		return finish("hung up", c.also)
	elseif c.t >= c.secs + 0.5 then
		return finish("done", c.also)
	end
end

-- ---- Who wants to reach you ---------------------------------------------------------------------------
local function take(m)
	if type(m) ~= "table" or type(m.who) ~= "string" or m.who == "" then
		return log("a call without a name was dropped")
	end
	local v = VOICE[m.key] or {}
	local c = { who = m.who, words = m.words or v.words or "", said = v.words, pic = m.pic or v.pic, contact = m.contact,
		wav = m.wav or v.wav, secs = tonumber(m.secs or v.secs) or 0, text = m.text == true, since = now,
		patience = (m.rush or v.rush) and CONFIG.rush or CONFIG.patience, also = (m.also or v.also) == true and m.words ~= nil }
	if c.wav == nil or c.secs <= 0 then
		c.text = true
	end
	if c.words == "" then
		return log("a call without words was dropped")
	end
	if #queue >= 5 then
		table.remove(queue, 1)
	end
	table.insert(queue, c)
	log((c.text and "a text" or "a call") .. " to come from " .. c.who .. ": " .. string.sub(c.words, 1, 120))
end
pcall(vise.events.on, "drug_call", function(m)
	local ok, e = pcall(take, m)
	if not ok then
		log("a call was dropped: " .. tostring(e))
	end
end)

pcall(vise.events.on, "drug_admin", function(text)      -- the cheat menu's test page
	if text == "t|plug" then
		pcall(take, { who = "The Plug", key = "rep2" })
	end
end)
pcall(vise.events.on, "drug_contact", function(s)
	local who, id = string.match(tostring(s), "^(.+)|(%d+)$")
	if who ~= nil then
		contacts[who] = tonumber(id)
	end
end)
pcall(vise.events.emit, "drug_contact_ask", "")

local look = 0
vise.on_tick(function(dt)
	dt = (type(dt) == "number" and dt > 0 and dt < 0.5) and dt or 1 / 60
	now += dt
	tick += 1
	card_frame(dt)
	if cur ~= nil then
		return step(dt)
	end
	if now < look then
		return
	end
	look = now + 0.5
	if not tested then
		quiet += busy() == nil and 0.5 or 0
		if quiet >= CONFIG.test_after then
			tested = true
			take(CONFIG.test)
			queue[#queue].test = true
		end
	end
	if #queue == 0 or now < free_at then
		return
	end
	local at = 1              -- a text does not wait behind a call that cannot ring yet, nor an urgent call behind another
	for i, o in queue do
		if o.text or (o.patience == CONFIG.rush and not queue[at].text and queue[at].patience ~= CONFIG.rush) then
			at = i
			if o.text then
				break
			end
		end
	end
	local c = queue[at]
	if c.text then
		if gameui() ~= nil and me() ~= nil then
			table.remove(queue, at)
			free_at = now + 2
			text_send(c)
		end
		return
	end
	local why = busy()
	if why == nil and card_waits() then
		look = now             -- the next tick
	elseif why == nil then
		table.remove(queue, at)
		start(c)
	else
		if c.why ~= why then
			c.why = why
			log("the call from " .. c.who .. " waits: " .. why)
		end
		for _, o in queue do
			if now - o.since >= o.patience then
				o.text = true
			end
		end
	end
end)

pcall(vise.on_unload, function(reason)
	if reason == "shutdown" then
		return
	end
	if card ~= nil and card.left then
		left_say("")
	end
	card = nil
	if cur ~= nil then
		card_off(cur)
		sound_stop(cur)
	end
	if GR_ok then
		pcall(GR.stop, N)
	end
	ear_off()
end)

log("loaded")
