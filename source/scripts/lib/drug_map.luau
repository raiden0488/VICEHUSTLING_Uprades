-- Drug Dealer: the map's filter rows and the story-mission check (a VISE Luau module in
-- scripts\lib, GTA VI 1.0.2.1). Set 196, for what VISE 0.6.0 and later offer; on an older VISE
-- everything answers as before (the game's own marker styles, no mission known).
--
--   - style(kind, stock): the marker style a place marker is made with. drug_ui.luau makes the
--     pause map's "Vice Hustling" filter row, its groups and one style for each (it alone, so
--     nothing is made twice) and tells the other scripts over the "drug_style" event; until it
--     has, or when it cannot, the game's own style `stock` is the answer.
--   - ready(tick): false for the first moments after a script loads, while the styles are not
--     known yet: a marker made with the game's own style would stay that way.
--   - own(kind): true when the style carries a picture of its own (no SET_BLIP_SPRITE then).
--   - mission(): true while a story mission runs (vise.story.is_mission_active).
local M = {}
local CONFIG = {
	mission = true,     -- false: the mod never holds back for story missions
	wait = 600,         -- ticks a script waits for drug_ui.luau's styles
}
local TAG = "drug_map: "
local styles, told, ask_at = {}, false, 0

pcall(vise.events.on, "drug_style", function(text)
	local k, h, own = string.match(tostring(text), "^(%a+)|(%d+)|(%d)$")
	if k == "end" then
		told = true
	elseif k ~= nil and tonumber(h) ~= nil and tonumber(h) ~= 0 then
		styles[k] = { tonumber(h), own == "1" }
	end
end)

function M.ready(tick)
	if told then
		return true
	end
	if tick >= ask_at then
		ask_at = tick + 60
		pcall(vise.events.emit, "drug_style_ask", "?")
	end
	return tick > CONFIG.wait
end

function M.style(kind, stock)
	local s = styles[kind]
	if s then
		return s[1]
	end
	return vise.joaat(stock)
end

function M.own(kind)
	local s = styles[kind]
	return s ~= nil and s[2] == true
end

local m_last, m_said = nil, false
function M.mission()
	local s = (vise :: any).story
	if not CONFIG.mission or type(s) ~= "table" or type(s.is_mission_active) ~= "function" then
		return false
	end
	local ok, on, why = pcall(s.is_mission_active)
	if not m_said then
		m_said = true
		vise.log(TAG .. "the mission check answers " .. tostring(on) .. (why ~= nil and " (" .. tostring(why) .. ")" or ""))
	end
	on = ok and on == true
	if on ~= m_last then
		if on then
			vise.log(TAG .. "a story mission is running: no new orders, no gang payback until it is over")
		elseif m_last ~= nil then
			vise.log(TAG .. "the story mission is over")
		end
		m_last = on
	end
	return on
end

return M
