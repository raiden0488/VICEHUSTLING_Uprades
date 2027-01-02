-- lib\drug_units.luau (FORK ADDITION): one way to write a weight, for every screen of the mod.
-- The mod counts in grams. What you see follows your dealer level, as the orders do (drug_orders.luau's TIER_SELLS:
-- 1 grams, 2 ounces, 3 pounds, 4 kilos): from level 2 an ounce or more reads in ounces, from level 3 a pound or more
-- in pounds, at level 4 a kilo or more in kilos. Under the unit's size it stays in the smaller one.
--   U.show(448, 3) "1 lb"    U.show(560, 3) "1.25 lb"    U.show(70, 2) "2.5 oz"    U.show(20, 3) "20 g"
--   U.steps(tier)  the amounts a menu offers at that level: { { grams, "words" }, ... }, 0 grams = all of it
local U = { OZ = 28, LB = 448, KG = 1000 }

local function num(v, places)
	local s = string.format("%." .. places .. "f", v)
	if places > 0 then
		s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "")
	end
	return s
end

function U.show(grams, tier)
	local n, t = tonumber(grams) or 0, tonumber(tier) or 1
	if t >= 4 and n >= U.KG then
		return num(n / U.KG, 2) .. " kg"
	elseif t >= 3 and n >= U.LB then
		return num(n / U.LB, 2) .. " lb"
	elseif t >= 2 and n >= U.OZ then
		return num(n / U.OZ, 1) .. " oz"
	end
	return num(n, 0) .. " g"
end

local STEPS = {
	{ { 1, "1 g" }, { 5, "5 g" }, { 25, "25 g" }, { 100, "100 g" }, { 0, "ALL" } },
	{ { 1, "1 g" }, { 7, "7 g" }, { 28, "1 oz" }, { 112, "4 oz" }, { 0, "ALL" } },
	{ { 7, "7 g" }, { 28, "1 oz" }, { 112, "1/4 lb" }, { 448, "1 lb" }, { 0, "ALL" } },
	{ { 28, "1 oz" }, { 112, "1/4 lb" }, { 448, "1 lb" }, { 1000, "1 kg" }, { 0, "ALL" } },
}
function U.steps(tier)
	return STEPS[math.clamp(math.floor(tonumber(tier) or 1), 1, #STEPS)]
end

return U
