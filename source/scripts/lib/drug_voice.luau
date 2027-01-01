-- FORK ADDITION (not in sylvester's VICEHUSTLING): a passer-by who turns down a sample says so, with the
-- game's own street voices. Not every voice has every line: the first kind below that this
-- person's voice has is said; none: only the text on screen, as before.
-- The request is filled as the game's own scripts fill it (their constructor, and VISE's notes
-- docs/re-deep/ambient-speech-1.0.2.1.md). Lines are named by an unfinished joaat of the name.
local N = vise.native.call
local TAG = "drug_voice: "
local V = { on = true }

local NO = {      -- clear refusals first (not known whether any voice has them)
	{ "not_interested", 0xA1E708D8 }, { "no_thanks", 0x33A2FFCC }, { "greet_reject", 0xA37EB533 },
	{ "generic_no", 0xDD3574DF }, { "generic_disagree", 0x3D77AE56 },
}
local BRUSH = {   -- else one of these brush-offs
	{ "whatever", 0x7AC8B040 }, { "whats_your_problem", 0x03D9E730 }, { "goodbye_response", 0x9AE2B3FC },
}
local check = nil      -- { ped, name, t }: was anything said? (for the log)

local function has(ped, line)
	local ok, v = pcall(N, "AUDIO::DOES_CONTEXT_EXIST_FOR_THIS_PED", "h,u32,b->b", ped, line[2], false)
	return ok and v == true
end

-- <ped> turns <me> down. True when the game took the line.
function V.refuse(ped, me, tick)
	if not V.on or type(ped) ~= "string" or type(me) ~= "string" or #me ~= 16 or not vise.native.handle_valid(ped)
		or not vise.native.handle_valid(me) then
		return false
	end
	local ok, busy = pcall(N, "AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", ped)
	if not ok or busy == true then
		vise.log(TAG .. "nothing said: " .. (ok and "they are talking already" or tostring(busy)))
		return false
	end
	local line, names, brush = nil, {}, {}
	for _, l in NO do
		if has(ped, l) then
			line = line or l
			table.insert(names, l[1])
		end
	end
	for _, l in BRUSH do
		if has(ped, l) then
			table.insert(brush, l)
			table.insert(names, l[1])
		end
	end
	if line == nil and #brush > 0 then
		line = brush[math.random(#brush)]
	end
	if line == nil then
		vise.log(TAG .. "this voice has none of the refusals")
		return false
	end
	local b = buffer.create(0x60)              -- (+0x08 is a pointer: always 0)
	buffer.writeu32(b, 0x10, line[2])
	buffer.writei32(b, 0x18, -1)               -- any variation
	buffer.writeu32(b, 0x1C, 0xF85DD899)       -- said for sure (the game's usual 0xA7D938A5 leaves it to chance)
	buffer.writei32(b, 0x24, 4)
	buffer.writei32(b, 0x28, 2)
	buffer.writestring(b, 0x2C, me)            -- said to you
	buffer.writei32(b, 0x3C, 2)
	buffer.writei32(b, 0x40, 2)
	buffer.writeu32(b, 0x44, 0x00010101)
	local okp, took = pcall(N, "AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,sbuf->b", ped, b)
	vise.log(TAG .. "asked for " .. line[1] .. ": " .. tostring(took) .. " (this voice has: " .. table.concat(names, ", ") .. ")")
	check = { ped, line[1], (tick or 0) + 17 }
	return okp and took == true
end

-- Now and then: was it heard?
function V.step(tick)
	if check ~= nil and tick >= check[3] then
		local c = check
		check = nil
		if vise.native.handle_valid(c[1]) then
			local ok, now = pcall(N, "AUDIO::_GET_PLAYING_SPEECH_CONTEXT", "h->u32", c[1])
			vise.log(TAG .. c[2] .. ": " .. (ok and type(now) == "number" and (now ~= 0 and string.format("being said (%08x)", now) or "silent") or "not known"))
		end
	end
end

return V
