-- drug_area.luau: how likely the people of a place are to call the police when you offer them a sample.
-- FORK ADDITION (not in sylvester's VICEHUSTLING). Used by heat_sale in drug_dealer.luau, and by the street deals in lib\drug_turf.luau.
-- Port Gellhorn low, wealthy places like Capri high, fewer calls out of fear where a gang is strong.
local A = {}

A.on = true
-- Of 100 people who turn a sample down, how many call: the number of the place, times this for the heat you
-- have (COLD, WARM, HOT, BURNING), times the fear of the gang there. Never more than `most`.
A.heat = { 1, 1.3, 1.7, 2.2 }
A.most = 60

-- name, middle x, y, calls of 100 (and its own `most`, if it has one). You are in the place whose middle is nearest.
A.places = {
    -- the strictest of all, its overbearing police keep everyone on their toes: 40, up to 85 with heat
    { "Capri", -6848, 393, 40, 85 },
    -- rich, private or guarded: 30
    { "Starfish Island", 772, 459, 30 },
    { "Vespucci Island", 558, 1222, 30 },
    { "Leaf Links", 589, 2494, 30 },
    { "Dalton Island", 1814, -1304, 30 },
    { "Mile Zero Air Station", -6906, -6686, 30 },
    -- wealthy: 25
    { "Rialto Islands", 509, 1400, 25 },
    { "Casanova Island", 851, 1328, 25 },
    { "Tequesta", -889, -1078, 25 },
    { "Tequesta Retreat", -145, -1088, 25 },
    { "Peacock Bay", -1149, -1938, 25 },
    { "Peacock Estates", -1151, -2543, 25 },
    { "Mount Hailes Country Club", -1031, 5346, 25 },
    { "Flamingo Island", 1059, 3050, 25 },
    { "Atlantic Island", 845, 2940, 25 },
    { "Washington Island", 1428, 2188, 25 },
    { "Penmarch Isle", 1052, 2006, 25 },
    { "Oldby Island", 1570, 1691, 25 },
    -- smart, touristy, or full of guards and cameras: 18
    { "Decor District", -164, 2185, 18 },
    { "Catalan Key", -174, -1998, 18 },
    { "Belpoint", -8489, -129, 18 },
    { "Vinewood Beach", 604, 4405, 18 },
    { "Washington Beach", 1763, 1987, 18 },
    { "VCIA", -2600, -681, 18 },
    { "VCIA Runway 1", -2849, -254, 18 },
    { "VCIA Runway 2", -2890, -951, 18 },
    { "VCIA Terminals", -2153, -820, 18 },
    { "Leonida State Prison", -5112, 1651, 18 },
    -- comfortable suburbs, busy beaches, the business centre: 14
    { "Waning Sands", -141, 4524, 14 },
    { "Belville", -848, 2870, 14 },
    { "Ocean Beach", 1764, 483, 14 },
    { "Vice Beach", 1279, 1168, 14 },
    { "Downtown", -506, 21, 14 },
    { "Panos Plaza", -267, 705, 14 },
    { "Catalan Island", 219, 1189, 14 },
    { "Salton Memorial Island", 814, 940, 14 },
    { "Waxman Island", 591, 107, 14 },
    { "Gloriana Key", 820, -1552, 14 },
    { "Blackrock Beach", -245, 5922, 14 },
    -- ordinary: 10
    { "Bayside", -310, 1213, 10 },
    { "Port VC", 742, -538, 10 },
    { "Bluegrass", -2559, -1982, 10 },
    { "Southwind", -6237, -6390, 10 },
    { "Leonard County", -812, 4157, 10 },
    { "Watson Bay", -4672, -3273, 10 },
    { "Hamlet", -2752, -3248, 10 },
    { "Stockyard", -320, 1883, 10 },
    { "Rockridge", -1306, 892, 10 },
    { "Little Cuba", -1240, 129, 10 },
    { "Millport", -1209, 6470, 10 },
    -- working people, rougher streets, quiet country: 7
    { "Crosstown", -725, 918, 7 },
    { "Balsero", -2319, 904, 7 },
    { "Salton", -1803, 2, 7 },
    { "La Perle", -892, 1540, 7 },
    { "Southside", -1843, -2123, 7 },
    { "Key Lento", -2506, -6086, 7 },
    { "Ambrosia", -2766, 3923, 7 },
    { "Grayson", -5494, 6844, 7 },
    { "Tallaloko", -1844, 7322, 7 },
    { "Gellhorn International Raceway", -6854, 1918, 7 },
    { "South Kelly County", -5580, 829, 7 },
    { "Kelly County", -5145, 3475, 7 },
    { "North Leonard County", -2092, 5711, 7 },
    { "South Leonard County", -2012, 2194, 7 },
    { "East Lummox County", -1539, 7666, 7 },
    { "Lummox County", -4425, 7040, 7 },
    { "South West Lummox County", -5482, 6199, 7 },
    { "South Vice Dale County", -2122, -2707, 7 },
    { "West Vice-Dale County", -4222, 141, 7 },
    { "Emerald Springs", -4267, 2589, 7 },
    -- poor, or wild with hardly anyone who would ring: 5
    { "Port Gellhorn", -6621, 3915, 5 },
    { "Gellhorn", -5880, 2147, 5 },
    { "Draper Island", -7442, 4984, 5 },
    { "Bonanza", -4131, 8394, 5 },
    { "Moreau", -3396, 7898, 5 },
    { "MacAlister Gold Mine", -3770, 7735, 5 },
    { "North Kelly County", -3688, 5448, 5 },
    { "Thrillbilly Mud Club", -3850, 4600, 5 },
    { "Frogswater", -4509, 4210, 5 },
    { "Boone Speedway", -3073, -3391, 5 },
    { "Breakwater Quarry", -4339, -1118, 5 },
    { "Tortoise Head Power Plant", -1533, -3559, 5 },
    { "Corsair Key", -931, -4093, 5 },
    { "Shoeless Keys", -2109, -4618, 5 },
    { "Maroon Key", -4374, -6736, 5 },
    { "Abismo Key", -4428, -7263, 5 },
    { "Permit Keys", -5721, -6180, 5 },
    { "Riquezas Keys", -7964, -5865, 5 },
    { "Bobcat Key", -6206, -2112, 5 },
    { "Buckskin Swamp", -3844, 1257, 3 },
    { "Grassrivers", -4323, -2560, 3 },
    { "Big Pine", -4823, -2051, 3 },
    { "Pelican Valley", -3699, -4026, 3 },
    { "Mariana County", -4727, -3806, 3 },
    { "North Mariana County", -4664, -850, 3 },
    { "Manifest Canyon", -5358, 5172, 3 },
    { "Kalaga National Park", -3705, 6446, 3 },
    { "Dawson Dam", -2845, 6802, 3 },
    { "Richard Barebone National Park", -243, 5629, 3 },
    { "Sandbars", -9037, 2947, 3 },
    { "Crude Islands", -8417, 2281, 3 },
    { "Wild Hog Point", -7500, 3215, 3 },
    { "Zephyr Islands", -7204, 5815, 3 },
    { "Featherstone Islands", -5518, 8079, 3 },
    { "Saint Attaway Islands", -3190, 8567, 3 },
    { "Hyde Island", -2442, 8923, 3 },
    { "Frampton Islands", -1529, 8258, 3 },
    { "Little Hardin Island", 558, 6120, 3 },
    { "Sharktooth Island", 154, 5250, 3 },
}

-- The game's own gangs: the places they run (1 = no fear, 0.4 = four calls where there would be ten).
A.gangs = {
    ["Port Gellhorn"] = { "Kolt & Associates", 0.4 },
    ["Draper Island"] = { "Kolt & Associates", 0.6 },
    ["Ambrosia"] = { "Final Chapter", 0.4 },
    ["Leonard County"] = { "Final Chapter", 0.7 },
    ["Hamlet"] = { "M7", 0.4 },
    ["Boone Speedway"] = { "M7", 0.6 },
    ["Tallaloko"] = { "M7", 0.6 },
    ["La Perle"] = { "San4San", 0.4 },
    ["Rockridge"] = { "San4San", 0.6 },
    ["Stockyard"] = { "San4San", 0.7 },
    ["Southside"] = { "PTT Youngin$", 0.4 },
    ["Little Cuba"] = { "Guardia Brothers", 0.4 },
    ["Balsero"] = { "Guardia Brothers", 0.6 },
    ["Watson Bay"] = { "La Polilla Negra", 0.5 },
    ["Grassrivers"] = { "Kingfishers", 0.5 },
    ["Pelican Valley"] = { "Kingfishers", 0.4 },
    ["Mariana County"] = { "Kingfishers", 0.4 },
}
-- And this close (metres) to one of their hideouts hardly anyone dares, whatever the place.
A.near = 200
A.near_fear = 0.25
A.hideouts = {
    { "Kingfishers", -3479, -4494 }, { "Kingfishers", -3017, -4114 }, { "Kingfishers", -4505, -4432 },
    { "Kolt & Associates", -6556, 4334 }, { "Kolt & Associates", -6388, 3216 }, { "Kolt & Associates", -6864, 3958 },
    { "Kolt & Associates", -6359, 4321 }, { "Kolt & Associates", -6501, 3558 },
    { "M7", -2482, -3408 }, { "M7", -1384, 7131 },
    { "La Polilla Negra", -5356, -3132 }, { "La Polilla Negra", -4576, -2932 },
    { "Final Chapter", -2777, 4068 }, { "Final Chapter", -3023, 3966 }, { "Final Chapter", -1201, 3728 },
    { "Final Chapter", -2019, 3916 },
    { "San4San", -789, 1709 }, { "San4San", -1270, 1206 }, { "San4San", -398, 1923 }, { "San4San", -1340, 702 },
    { "San4San", -1001, 1489 },
    { "PTT Youngin$", -1692, -1956 }, { "PTT Youngin$", -1720, -2157 }, { "PTT Youngin$", -1712, -1814 },
    { "Guardia Brothers", -1422, 182 }, { "Guardia Brothers", -1541, 579 }, { "Guardia Brothers", -1134, 389 },
}

function A.at(x, y)
    local best, d = nil, math.huge
    for _, p in A.places do
        local e = (p[2] - x) ^ 2 + (p[3] - y) ^ 2
        if e < d then
            best, d = p, e
        end
    end
    local gang, fear = nil, 1
    local g = A.gangs[best[1]]
    if g then
        gang, fear = g[1], g[2]
    end
    for _, h in A.hideouts do
        if (h[2] - x) ^ 2 + (h[3] - y) ^ 2 < A.near ^ 2 and A.near_fear < fear then
            gang, fear = h[1], A.near_fear
        end
    end
    return best[1], best[4], gang, fear, best[5]
end

-- Whose street this is, for the street deals of drug_turf.luau: the gang of a hideout close by, else the gang
-- that runs the place, else the one with the nearest hideout. Second: where that comes from, for the log.
function A.gang_at(x, y)
    local place, _, gang = A.at(x, y)
    if gang then
        return gang, place
    end
    local best, d = nil, math.huge
    for _, h in A.hideouts do
        local e = (h[2] - x) ^ 2 + (h[3] - y) ^ 2
        if e < d then
            best, d = h[1], e
        end
    end
    return best, place .. ", no gang of its own"
end

-- The number of that gang in drug_turf.luau's list, whose names are a little different; nil: none fits.
function A.gang_number(x, y, list)
    local function plain(n)
        return (string.gsub(string.lower(n), "[^%w]", ""))
    end
    local gang, why = A.gang_at(x, y)
    local want = plain(gang)
    for i, g in list do
        local n = plain(g.name)
        if string.sub(want, 1, #n) == n or string.sub(n, 1, #want) == want then
            return i, why
        end
    end
    return nil, why
end

-- The chance of 100 at x, y with heat step t (1 to 4), and a few words for the log.
function A.sample(x, y, t)
    local name, base, gang, fear, most = A.at(x, y)
    local c = math.min(base * (A.heat[t] or 1) * fear, most or A.most)
    return c, string.format("%s: %.1f of 100 call%s", name, c, gang and " (" .. gang .. " there)" or "")
end

return A
