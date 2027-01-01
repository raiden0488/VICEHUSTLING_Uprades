-- FORK ADDITION: which of the plugs' messages reach you by phone (drug_calls.luau) instead of the
-- help box. Used by drug_plug.luau and lib\drug_reach.luau. Only what they send you out of the blue
-- is listed: what a plug says while you stand with him stays where it was.
-- send(text): true when drug_calls.luau took it; false: say it as before.
local M = {}
-- The start of what he says (after "Name: "), and the row of VOICE in drug_calls.luau.
local ROWS = {
	{ "^you come back and you pay", "rep2" },
	{ "^you've been good for my money", "rep3" },
	{ "^I know somebody", "know3" },
	{ "^nobody moves it like you", "rep4" },
	{ "^more boys want", "know4" },
	{ "^they are on ", "raid_watch" },
	{ "^police raid your drug lab in", "raid_lab" },
	{ "^police hit your corner", "raid_corner" },
	{ "^the raid on your", "raid_off" },
	{ "^don't forget what you owe me", "owe" },
	{ "left to bring me my", "owe_last" },
	{ "^time's up", "owe_up" },
	{ "^you were told", "owe_hit" },
}
function M.send(text)
	local who, words = string.match(tostring(text), "^([^:]+): (.+)$")
	if who == nil then
		return false
	end
	for _, row in ROWS do
		if string.find(words, row[1]) then
			local m = { who = who, words = string.upper(string.sub(words, 1, 1)) .. string.sub(words, 2) }
			if who == "The Plug" then      -- the voice is his; the other plugs text
				m.key = row[2]
			end
			local ok, heard = pcall(vise.events.emit, "drug_call", m)
			return ok and type(heard) == "number" and heard > 0
		end
	end
	return false
end
return M
