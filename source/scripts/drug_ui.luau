-- Drug Dealer: the screen (VISE Luau script, GTA VI 1.0.2.1).
--
-- Shows what the drug mod has to show without being asked: a customer's text and the mod's
-- messages as the game's own notices (the small card top right, the help box top
-- left), the order under way as the game's objective line (set 122), and drawn on the left
-- where you stand (a kitchen, the Plug). How you stand and
-- your stash are in the app on the game's phone (drug_menu.luau draws it); CONFIG.status puts
-- them on the screen for good as well.
--
-- The other drug scripts do the work and say what to show ("drug_state"); this file only draws.
-- Without it the mod still works, but shows nothing.
--
-- Edit CONFIG below and save: the file reloads live.

local CONFIG = {
    enabled = true,
    x = 40,       -- top-left corner of the cards, in pixels from the screen's top-left corner:
    y = 300,      -- a bigger y moves everything down, clear of the game's own display
    scale = 2,    -- the size of everything: 1 is small, 2 twice that, 3 three times. Whole
                  -- numbers look best; between 1 and 2 the cards grow but the letters do not.
    status = false,   -- true: whether you are dealing, what you earned and your stash are always
                      -- on the screen, as before the phone; false: they are on the phone only
    game_ui = true,   -- a customer's text and the mod's messages are the game's own notices;
                      -- false: they are drawn here, as before
    text_sound = true,   -- a tone when a customer texts (scripts\drug_sounds\text.wav)
    calls = 3,           -- set 119: one order in this many comes as a call (a ring, "calling" on the
                         -- card; scripts\drug_sounds\call.wav); 0 = every order is a text
    order_native = true,   -- set 122: an order is shown by the game itself: the customer's text is the
                           -- game's small card (top right), the order under way is the game's
                           -- objective line. The card this file used to draw on the left is only
                           -- drawn where the game gives neither. false: as before
    objective_line = false, -- set 181 ("the hud with purple on it keeps popping up even though i thought it
                           -- was gone ... it says the distance ... top left"): the order under way is
                           -- NOT put on the game's objective line (top left). It was made again every
                           -- time the distance changed, so it kept popping up. true puts it back
    order_answers = false, -- set 123 ("i dont want that page for when they call its too invasive"):
                           -- true puts Take it / Later / Ignore on the card, which the game shows
                           -- as a large page. Do not switch on unasked
    order_hold = 0.6,      -- set 189z11: on the keyboard, seconds a prompt's own key is held to answer (no L1)
    order_prompts = true,  -- set 124: while a customer waits for an answer, three of the game's own
                           -- prompts are on screen (bottom right): Accept, Later, Decline, each with
                           -- its buttons (X alone since set 238, L1 + Square / O). With a controller only
    text_card = true,      -- set 176v (2026-12-14, "there is no text for dealing anymore": card back too); set 176 ("there shouldnt be two things on the screen when i get a text"):
                           -- with the prompts up there is no card top right, only the tone; the card
                           -- still comes where the prompts cannot (keyboard, or the game made none).
                           -- true: card and prompts both, as before
    war_counter = true,      -- set 189z24: during a gang war, how many are left to kill
    war_native = true,       -- as the game's own objective line; false: drawn by the mod, top middle
    war_counter_y = 0.06,    -- the drawn one: how far down the screen (0 = the top edge, 1 = the bottom)
    heat = true,      -- FORK CHANGE (was false): the heat bar above the order's card; off since set 64 ("I dont want heat on
                      -- the actual UI"): the heat is on the phone app only
    tutorial = true,  -- set 90: a new player (no sale yet) is walked through the first deal in the
                      -- game's help box; the app's SPOTS page has "Tutorial on / off" any time
    tut_version = 239, -- set 239: steps 46-59 (the realism of set 237, border checks, stretching), stale words fixed; set 205: steps 41-45 (post up, walk-ups, undercover arrests, who buys what, story missions); set 195: steps 26-40 and the gangs' steps anew (189: set 189u, steps 19-25); set 176t: steps in a new order (176q: the trap house steps for whoever finished the 148 tutorial)
    tut_version_was = 138, -- set 138: a player whose tutorial was seen with an older mod gets it again once
    map_short = "blip_modifier_short_range",   -- set 176y: the mod's place markers on the radar only up close ("" off)
    plug_name = "The Plug",   -- set 91: the Plug's map marker is called this ("" leaves it nameless; set 138: "The Plug")
    map_name_hash = true,     -- set 243 ("the names for all the trap houses have disappeared on the map", VISE 0.9.1): a marker's name goes on by its VISE text key's hash (MAP::_BLIP_SET_TEXT_BY_HASH, as VISE's own GameUI.blip does); false: the set 189t way (a text made from the key, copied onto the marker)
    tags = false,         -- set 141: no names over their heads (the user: "a weird name ... just floating"); set 138 had them
    tag_range = 35,       -- shown within this many metres of him
    tag_up = 1.05,        -- this high over where he stands (his position is a metre over the ground)
    turf = {              -- set 91: a ring of turf on the map round every corner (the game's own
        radius = 60,      -- area markers); the size in metres, then the look of yours and theirs
        { style = "blip_style_friendly", modifier = "blip_modifier_friendly", colour = "color_friendly" },
        { style = "blip_style_radius_outline", modifier = "blip_modifier_enemy", colour = "color_red" },
        -- set 177: a territory being fought over (the drug_map line's sixth field 3; its seventh: the radius)
        { style = "blip_style_radius_flash", modifier = "blip_modifier_enemy", colour = "color_red" },
    },
    -- Set 191 ("squares"): a block of gang turf is a square on the map: a box volume and the
    -- game's area marker for it (seen in the game 2026-12-16: two red squares; the enemy modifier
    -- drew, the colour override did not). The look of yours, a gang's, and one fought over
    -- (flashing); high: the box's height in metres. Marked again every refresh seconds in case
    -- the game dropped one and does not say so.
    -- Set 193 ("i shouldnt see the gang zones on the screen or on the radar like how it is now"):
    -- the squares are for the big map alone. only: the game's own setting for that, one of its
    -- 1101 marker styles (name found by hashing guesses against the list; 0xb170e8af), put on
    -- each square before its colour. A square that does not take it is taken away again and no
    -- more are made (so none can show on the radar). show = false: no squares at all.
    -- Set 196 (VISE 0.6.0 and later; "start on all the improvements"): a filter row of the mod's
    -- own on the pause map, with a group for each kind of marker, so they can be shown and
    -- hidden like the game's. Each kind is a marker style of its own (its parent: the game's
    -- style the markers had, so they look and act as before); the other scripts hear the styles
    -- on "drug_style" (lib\drug_map.luau). image: a picture of its own in the scripts folder,
    -- for the kind's markers (the labs: the game has no lab icon by name). on = false, or a
    -- kind taken out: as before set 196.
    rows = {
        on = true, label = "Vice Hustling", tries = 15,
        -- Set 196c ("make new icons for each map marker"): every kind of marker has a picture
        -- of its own, drug_icon_<kind>.png beside the scripts (128 x 128, a white drawing on
        -- its colour), which the game side cuts to `shape` and rims in white. A kind with
        -- `label` makes a group in the row; one with `group` goes into that kind's group.
        -- The gang blocks are squares with no dot, so they have no picture.
        { "trap", label = "Trap houses", parent = "blip_style_objective", image = "drug_icon_trap.png", shape = "rounded", ground = 0x2E9E5B },
        { "lab", label = "Drug labs", parent = "blip_style_objective", image = "drug_icon_lab.png", shape = "rounded", ground = 0x7B3FBF },
        { "cook", group = "lab", parent = "blip_style_objective", image = "drug_icon_cook.png", shape = "circle", ground = 0xE07A1F },
        { "plug", label = "Plugs", parent = "blip_style_objective", image = "drug_icon_plug.png", shape = "circle", ground = 0x1F6FD0 },
        { "rumour", group = "plug", parent = "blip_style_objective", image = "drug_icon_rumour.png", shape = "circle", ground = 0x5A6B7D },
        { "port", label = "Shipments", parent = "blip_style_objective", image = "drug_icon_port.png", shape = "hexagon", ground = 0x118C8C },
        { "package", group = "port", parent = "blip_style_objective", image = "drug_icon_package.png", shape = "hexagon", ground = 0x9C6B3A },
        { "order", label = "Orders", parent = "blip_style_objective", image = "drug_icon_order.png", shape = "hexagon", ground = 0xC48E0C },
        { "rival", label = "Gang dealers", parent = "blip_style_objective", image = "drug_icon_rival.png", shape = "shield", ground = 0xC62828 },
        { "leader", group = "rival", parent = "blip_style_objective", image = "drug_icon_leader.png", shape = "shield", ground = 0x78141C },
        { "block", label = "Gang blocks", parent = "blip_style_area" },
    },
    square = {
        -- (user, after seeing it: "i should still see the squares on the minimap": only = false.
        -- "blip_modifier_pause_map_only" does what it says: big map yes, minimap no.)
        -- Then "no without the dots": each square also had the marker's own dot (on the minimap,
        -- pinned to its edge from afar, and over the world). plain: the game's setting that
        -- leaves a marker's area and takes its icon away (0x0e9d6c2b, a name found the same
        -- way); a square that does not take it stays as it is.
        show = true, only = false, plain = "blip_modifier_area_only",
        style = "blip_style_area", high = 400, refresh = 300,
        { modifier = "blip_modifier_friendly" },
        { modifier = "blip_modifier_enemy" },
        { modifier = "blip_modifier_enemy", flash = "blip_modifier_flash_forever" },
    },
}

-- ---- Set 220 (performance): saves ------------------------------------------------------------
-- vise.storage.set rewrites this script's whole save file each time (1 to 3 ms measured, more on
-- a slow disk or under a virus scanner), and several in one tick made a frame stutter. Saves go
-- through here now: a value that has not changed is not written again, at most one is written a
-- tick (the first at once, the rest on the ticks after), and what still waits is written out
-- when the script unloads. Reads see a value that is still waiting.
do
	local Q = { n = 0, i = 0, t = 0, w = -1 }
	local wait, known, val = {}, {}, {}
	local put, get = vise.storage.set, vise.storage.get
	function CONFIG.sv_get(k)
		if wait[k] then
			return val[k]
		end
		return get(k)
	end
	function CONFIG.sv_set(k, v)
		if type(v) ~= "table" and v ~= nil then
			if not known[k] then
				local ok, old = pcall(get, k)
				known[k] = ok
				val[k] = old
			end
			if known[k] and val[k] == v then
				return true      -- as it is saved already (or waits to be)
			end
		end
		known[k], val[k] = true, v
		if wait[k] then
			return true          -- waits already: the newer value goes out in its turn
		end
		if Q.w ~= Q.t and Q.i >= Q.n then
			Q.w = Q.t
			return put(k, v)     -- nothing written this tick: at once, as before
		end
		wait[k] = true
		Q.n += 1
		Q[Q.n] = k
		return true
	end
	function CONFIG.sv_step(all)     -- every tick; all: write everything that waits (unload)
		Q.t += 1
		while Q.i < Q.n do
			Q.i += 1
			local k = Q[Q.i]
			Q[Q.i] = nil
			wait[k] = nil
			Q.w = Q.t
			pcall(put, k, val[k])
			if not all then
				break
			end
		end
		if Q.i >= Q.n and Q.n > 0 then
			Q.n, Q.i = 0, 0
		end
	end
	pcall(vise.on_unload, function()
		CONFIG.sv_step(true)
	end)
end

local TAG = "drug_ui: "
local TPS = 43        -- ticks a second, about: for how long a message stays

-- ---- Set 91: the map ---------------------------------------------------------------------------
-- drug_plug.luau and drug_dropoff.luau send their markers every few seconds while they are on the
-- map ("drug_map": "p|id" the Plug, "c|id|x|y|z|kind" a corner, 1 yours, 2 a gang's). The Plug's
-- marker gets its name (the game takes no new words for a marker: they are lent to one of its
-- labels for the moment it copies them, as the app's prompt does); a corner gets a ring of turf,
-- which goes when its corner has not been heard of for half a minute. Needs no overlay.
do
    local N = vise.native.call
    -- Set 176m ("the map markers keep duplicating"): MAP::DOES_BLIP_EXIST answers only for markers the
    -- running game script made, and ticks run under more than one, so a live marker could read as gone
    -- and be made again on top of itself. GET_BLIP_COORDS finds a marker under any script: only when it
    -- gives 0,0,0 is DOES_BLIP_EXIST asked. Returns (ok, there) like the pcall it replaces.
    local function blip_there(id)
        local found, x, y, z = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", id)
        if found and type(x) == "number" and (x ~= 0 or y ~= 0 or z ~= 0) then
            return true, true
        end
        return pcall(N, "MAP::DOES_BLIP_EXIST", "i32->b", id)
    end
    local rings, named, t = {}, {}, 0
    local function drop(r)
        if r.ring then
            local b = buffer.fromstring(string.pack("<i4", r.ring))
            pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
            if buffer.readi32(b, 0) ~= 0 then      -- set 109: the plugin takes it off
                vise.log("drug_dealer: UNBL " .. r.ring)
            end
        end
        r.ring = nil
    end
    local function ring(r)
        local S = CONFIG.turf[r.k] or CONFIG.turf[2]
        local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_RADIUS", "u32,v3,f32,b->i32", vise.joaat(S.style), r.x, r.y, r.z,
            r.rad or CONFIG.turf.radius, false)
        r.ring = ok and type(id) == "number" and id ~= 0 and id or false
        if r.ring then
            local m = { pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", r.ring, vise.joaat(S.modifier)) }
            local c = { pcall(N, "MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", r.ring, true, vise.joaat(S.colour)) }
            vise.log(TAG .. "turf ring " .. r.ring .. (r.k == 1 and " (yours)" or r.k == 3 and " (fought over)" or " (a gang's)") .. ": modifier "
                .. tostring(m[2]) .. ", colour " .. tostring(c[2]))
        else
            vise.log(TAG .. "turf ring: the game gave none (" .. tostring(id) .. ")")
        end
    end
    -- Set 176y ("all the trap houses should have different names on the map", they all showed one
    -- name): a marker keeps the label it was named with and reads its words when the map is drawn,
    -- so all of them, named through INTERACT_GREET one after another, read its last words. Now each
    -- marker kind (each trap house, the Plug, the Cook, drug labs) has a label of its own, set for
    -- good. Labels the game seldom shows; the first ones are the order prompts' old spares.
    -- Set 191: the square blocks (lib\drug_turf.luau: "q|id|x|y|z|kind|side"; side: the full width).
    local squares = {}
    local function sq_drop(q)
        if q.blip then
            local b = buffer.fromstring(string.pack("<i4", q.blip))
            pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
            if buffer.readi32(b, 0) ~= 0 then
                vise.log("drug_dealer: UNBL " .. q.blip)
            end
        end
        if q.vol then
            pcall(N, "VOLUME::DELETE_VOLUME", "i32->", q.vol)
        end
        q.blip, q.vol = nil, nil
    end
    -- Set 196: the pause map's filter row, its groups and the styles (see CONFIG.rows).
    -- STY.made[kind] = { hash, own (it has its own picture) }.
    local STY = { made = {}, done = false, tries = 0, next = 0, ask = false, sq_bad = false }
    local function sty_tell()
        for k, s in STY.made do
            pcall(vise.events.emit, "drug_style", string.format("%s|%.0f|%d", k, s.hash, s.own and 1 or 0))
        end
        pcall(vise.events.emit, "drug_style", "end|0|0")
    end
    local function sty_make()
        local R = CONFIG.rows
        local g = (vise :: any).gameui
        local m = type(g) == "table" and g.map or nil
        if not R.on or type(m) ~= "table" or type(m.row_add) ~= "function" or type(m.style_add) ~= "function" then
            STY.done = true
            vise.log(TAG .. "map rows: " .. (R.on and "this VISE has none (0.6.0 and later do)" or "off") .. ": the markers stay as they were")
            return
        end
        local ok, row, why = pcall(m.row_add, "drug_row", { label = R.label })
        if not ok or type(row) ~= "number" or row == 0 then
            STY.tries += 1
            if STY.tries >= R.tries then
                STY.done = true
                vise.log(TAG .. "map rows: the game took no row (" .. tostring(ok and why or row) .. "): the markers stay as they were")
            end
            return
        end
        -- (set 196c: one line for all that went well and one for each thing refused; a
        -- script gets 16 log lines a tick)
        local n, pics, groups, bad = 0, 0, {}, 0
        for _, d in ipairs(R) do
            local group, gwhy = groups[d.group or ""], nil
            if d.label then
                local _, gr, why1 = pcall(m.row_add, "drug_row_" .. d[1], { label = d.label, parent = row })
                group, gwhy = type(gr) == "number" and gr ~= 0 and gr or nil, why1 or gr
                groups[d[1]] = group
            end
            local sprite, swhy = nil, nil
            if d.image and type(m.sprite_add) == "function" then
                local _, sp, why2 = pcall(m.sprite_add, "drug_icon_" .. d[1], { image = d.image, shape = d.shape, fit = "cover", ground = d.ground })
                if (type(sp) ~= "number" or sp == 0) and d.shape then      -- as it is, uncut
                    swhy = "as \"" .. d.shape .. "\" " .. tostring(why2 or sp)
                    _, sp, why2 = pcall(m.sprite_add, "drug_icon_" .. d[1], { image = d.image })
                end
                sprite = type(sp) == "number" and sp ~= 0 and sp or nil
                if not sprite then
                    swhy = tostring(why2 or sp)
                end
            end
            -- (the picture has its own colours: sprite_color white keeps the parent's tint off it)
            local _, style, why3 = pcall(m.style_add, "drug_style_" .. d[1],
                { parent = vise.joaat(d.parent), category = group or row, sprite = sprite, sprite_color = sprite and 0xFFFFFF or nil })
            if type(style) == "number" and style ~= 0 then
                STY.made[d[1]] = { hash = style, own = sprite ~= nil }
                n += 1
                pics += sprite and 1 or 0
            end
            local said = (not group and "group refused (" .. tostring(gwhy) .. "), in the row itself; " or "")
                .. (not STY.made[d[1]] and "style refused (" .. tostring(why3 or style) .. "); " or "")
                .. (swhy and "picture " .. d.image .. (sprite and " taken uncut, " or " refused, ") .. swhy or "")
            if said ~= "" and bad < 8 then
                bad += 1
                vise.log(TAG .. "map rows: " .. d[1] .. ": " .. said)
            end
        end
        STY.done = true
        vise.log(TAG .. "map rows: the row \"" .. R.label .. "\" is on the pause map with " .. n .. " of " .. #R .. " kinds of marker, "
            .. pics .. " with a picture of their own")
    end
    pcall(vise.events.on, "drug_style_ask", function()
        STY.ask = true
    end)
    local sq_said, sq_off = 0, false
    local function sq_make(q)
        local S = CONFIG.square
        if sq_off then
            return
        end
        local look = S[q.k] or S[2]
        local okv, vol = pcall(N, "VOLUME::_CREATE_VOLUME_BY_HASH", "u32,v3,v3,v3->i32", vise.joaat("volbox"), q.x, q.y, q.z, 0, 0, 0,
            q.side, q.side, S.high)
        q.made = t
        if not okv or type(vol) ~= "number" or vol == 0 then
            if sq_said < 4 then
                sq_said += 1
                vise.log(TAG .. "turf square: the game gave no box (" .. tostring(vol) .. ")")
            end
            return
        end
        q.vol = vol
        local own = STY.made.block and not STY.sq_bad       -- set 196: under the "Gang blocks" group
        local ok, id = pcall(N, "MAP::_BLIP_ADD_FOR_VOLUME", "u32,i32,b->i32", own and STY.made.block.hash or vise.joaat(S.style), vol, false)
        if own and (not ok or type(id) ~= "number" or id == 0) then
            STY.sq_bad = true
            vise.log(TAG .. "turf square: the game gave no marker of the Gang blocks style (" .. tostring(id) .. "): its own style from here on")
            ok, id = pcall(N, "MAP::_BLIP_ADD_FOR_VOLUME", "u32,i32,b->i32", vise.joaat(S.style), vol, false)
        elseif own and not STY.sq_said then
            STY.sq_said = true
            vise.log(TAG .. "turf square: made with the Gang blocks style")
        end
        if not ok or type(id) ~= "number" or id == 0 then
            if sq_said < 4 then
                sq_said += 1
                vise.log(TAG .. "turf square: the game gave no marker (" .. tostring(id) .. ")")
            end
            sq_drop(q)
            return
        end
        q.blip = id
        if S.only then              -- set 193: the big map alone
            local oko, took = pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat(S.only))
            if not oko or took ~= true then
                sq_drop(q)
                sq_off = true
                vise.log(TAG .. "turf square: the game did not take " .. S.only .. " (" .. tostring(took) .. "): no squares this session")
                return
            end
        end
        local plain = "-"
        if S.plain then             -- set 193: the square without the marker's dot
            local _, took = pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat(S.plain))
            plain = tostring(took)
        end
        local m = { pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat(look.modifier)) }
        if look.flash then
            pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat(look.flash))
        end
        if sq_said < 4 then         -- (the first few only: there are 22 of them)
            sq_said += 1
            vise.log(TAG .. "turf square " .. id .. (q.k == 1 and " (yours)" or q.k == 3 and " (fought over)" or " (a gang's)") .. ": box "
                .. vol .. ", modifier " .. tostring(m[2]) .. (S.only and ", big map only" or "") .. ", no dot " .. plain)
        end
    end
    local function square(id, p)
        local q = squares[id]
        local x, y, z, k, side = tonumber(p[3]), tonumber(p[4]), tonumber(p[5]), tonumber(p[6]) or 2, tonumber(p[7])
        if x == nil or y == nil or z == nil or side == nil then
            return
        end
        if q == nil or q.k ~= k or q.blip == nil then
            if q ~= nil and (q.k == k and t - q.made < 430) then
                q.seen = t      -- the game gave none a moment ago: not asked for at once
                return
            end
            if q ~= nil then
                sq_drop(q)
            end
            q = { x = x, y = y, z = z, k = k, side = side }
            squares[id] = q
            sq_make(q)
        elseif t - q.made > CONFIG.square.refresh * TPS then
            sq_drop(q)
            sq_make(q)
        end
        q.seen = t
    end
    local MAP_LABELS = { "INTERACT_DISMISS", "INTERACT_REVIVE", "INTERACT_HOGTIE", "INTERACT_PRAY", "INTERACT_DANCE",
        "INTERACT_FEED", "INTERACT_PET", "INTERACT_HUG", "INTERACT_KISS", "INTERACT_WAVE", "INTERACT_CHEER",
        "INTERACT_COMFORT", "INTERACT_THANK", "INTERACT_APOLOGIZE", "INTERACT_COMPLIMENT" }
    local map_label, map_next, short = {}, 1, {}
    local name_keys = {}      -- set 189t: a marker name -> its VISE text key (false: none given)
    local function own_label(slot, plug_name)
        local words = buffer.create(#plug_name + 1)
        buffer.writestring(words, 0, plug_name)
        local label = map_label[slot]
        if label then
            local _, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", label, words)
            if set == true then
                return label
            end
        end
        while map_next <= #MAP_LABELS do
            local try = vise.joaat(MAP_LABELS[map_next])
            map_next += 1
            local _, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", try, words)
            if set == true then
                map_label[slot] = try
                vise.log(TAG .. "map names: " .. slot .. " has the label " .. MAP_LABELS[map_next - 1])
                return try
            end
        end
        return nil
    end
    local function name(id, as, slot)      -- set 121: `as`, a trap house's name ("n|id|words|slot")
        local plug_name = as or CONFIG.plug_name
        -- Set 176y ("the map markers should act like map markers not objectives so i shouldnt be
        -- able to see them on my radar"): the game's short-range modifier, as its own shops have.
        if CONFIG.map_short ~= "" and not short[id] then
            short[id] = true
            local _, m = pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat(CONFIG.map_short))
            vise.log(TAG .. "marker " .. id .. ": " .. CONFIG.map_short .. " " .. tostring(m))
        end
        if named[id] or plug_name == "" then
            return
        end
        named[id] = true
        -- Set 189t ("why are there two dock workers": two markers read "Dock Worker"): names that
        -- went through a shared or borrowed label showed another marker's words, as the lists did
        -- (fixed there in set 189s). Now each name gets a label of its own from VISE
        -- (vise.gameui.text_key), kept while the script runs; the old ways are the fallback.
        local g = (vise :: any).gameui
        if type(g) == "table" and type(g.text_key) == "function" then
            local key = name_keys[plug_name]
            if key == nil then
                local okk, h = pcall(g.text_key, plug_name)
                key = okk and type(h) == "number" and h > 0 and h < 4294967296 and h or false
                name_keys[plug_name] = key
            end
            if key and CONFIG.map_name_hash then
                -- Set 243: under VISE 0.9.1 the copied text left the markers nameless while the
                -- log said "set true". The marker keeps the key's hash and the game looks its
                -- words up when the map is drawn (VISE serves them; the key is kept all session).
                local okh, why = pcall(N, "MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", id, key)
                vise.log(TAG .. "the name " .. plug_name .. " on marker " .. id .. " (a VISE text key, by hash): set " .. tostring(okh)
                    .. (okh and "" or " (" .. tostring(why) .. ")"))
                if okh then
                    return
                end
            end
            if key then
                local _, text = pcall(N, "HUD::_CREATE_LOCALIZED_TEXT", "i32,u32,u64->u64", 0, key, 0)
                local done = false
                if type(text) == "number" and text ~= 0 or type(text) == "string" and tonumber(text) ~= 0 then
                    done = pcall(N, "MAP::_BLIP_SET_TEXT", "i32,u64->", id, text)
                end
                vise.log(TAG .. "the name " .. plug_name .. " on marker " .. id .. " (a VISE text key): set " .. tostring(done))
                if done then
                    return
                end
            end
        end
        local mine = own_label(slot or plug_name, plug_name)
        if mine then
            local _, text = pcall(N, "HUD::_CREATE_LOCALIZED_TEXT", "i32,u32,u64->u64", 0, mine, 0)
            local done = false
            if type(text) == "number" and text ~= 0 or type(text) == "string" and tonumber(text) ~= 0 then
                done = pcall(N, "MAP::_BLIP_SET_TEXT", "i32,u64->", id, text)
            end
            vise.log(TAG .. "the name " .. plug_name .. " on marker " .. id .. " (its own label): set " .. tostring(done))
            if done then
                return
            end
        end
        local ok, last = pcall(CONFIG.sv_get, "naming")
        if ok and last == true then      -- the last try never came back: not again
            vise.log(TAG .. "the Plug's name: skipped")
            return
        end
        pcall(CONFIG.sv_set, "naming", true)
        local label, words = vise.joaat("INTERACT_GREET"), buffer.create(#plug_name + 1)
        buffer.writestring(words, 0, plug_name)
        local _, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", label, words)
        local _, text = pcall(N, "HUD::_CREATE_LOCALIZED_TEXT", "i32,u32,u64->u64", 0, label, 0)
        local done = false
        if set == true and (type(text) == "number" and text ~= 0 or type(text) == "string" and tonumber(text) ~= 0) then
            done = pcall(N, "MAP::_BLIP_SET_TEXT", "i32,u64->", id, text)
        end
        pcall(N, "VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
        pcall(CONFIG.sv_set, "naming", false)
        vise.log(TAG .. "the name " .. plug_name .. " on marker " .. id .. ": label " .. tostring(set) .. ", text "
            .. tostring(text) .. ", set " .. tostring(done))
    end
    pcall(vise.events.on, "drug_map", function(text)
        local p = string.split(tostring(text), "|")
        local id = tonumber(p[2])
        if id == nil then
            return
        elseif p[1] == "p" or p[1] == "n" then
            name(id, p[1] == "n" and p[3] or nil, p[1] == "n" and p[4] or nil)
            return
        elseif p[1] == "q" then      -- set 191: a square block
            if CONFIG.square.show then
                square(id, p)
            end
            return
        end
        local key = id .. "/" .. tostring(p[6])      -- the marker and whose corner it is
        local r = rings[key]
        if r == nil then
            local x, y, z = tonumber(p[3]), tonumber(p[4]), tonumber(p[5])
            if x == nil or y == nil or z == nil then
                return
            end
            for old, o in rings do      -- the same corner under a new marker
                if math.abs(o.x - x) < 5 and math.abs(o.y - y) < 5 then
                    drop(o)
                    rings[old] = nil
                end
            end
            r = { x = x, y = y, z = z, k = tonumber(p[6]) or 2, rad = tonumber(p[7]) }
            rings[key] = r
            ring(r)
        elseif r.ring then      -- the game drops markers (it does when you die): made again
            local ok, there = blip_there(r.ring)
            if ok and there == false then
                drop(r)     -- set 93: never two rings on one corner
                ring(r)
            end
        end
        r.seen = t
    end)
    vise.on_tick(function()
        t += 1
        if not STY.done and t >= STY.next then      -- set 196
            STY.next = t + 30
            sty_make()
            if STY.done then
                sty_tell()
            end
        elseif STY.done and STY.ask then
            STY.ask = false
            sty_tell()
        end
        if t % 300 == 0 then
            for id, r in rings do
                if t - r.seen > 1500 then
                    drop(r)
                    rings[id] = nil
                end
            end
            for id, q in squares do
                if t - q.seen > 1500 then
                    sq_drop(q)
                    squares[id] = nil
                end
            end
        end
    end)
    pcall(vise.on_unload, function()
        for _, r in rings do
            drop(r)
        end
        for _, q in squares do
            sq_drop(q)
        end
    end)
end

do
    local ok, available = pcall(vise.ui.available)
    if not ok or not available then
        vise.log(TAG .. "the overlay is off: the game's own messages only")
    end
end

-- ---- Drawing, scaled ---------------------------------------------------------------------------
-- Everything in this file is laid out for scale 1 and drawn S times as big from the corner
-- (OX, OY). The overlay takes colours from 0 to 1 (anything above 1 comes out full white); the
-- colours here are written 0 to 255.
-- The overlay's own letters come in one size only, so from scale 2 up the letters are drawn
-- here, from the rectangles in FONT: 95 glyphs (ASCII 32 to 126) on a 5 x 8 grid, two characters
-- a rectangle ("0" + x + 8 * y, then "0" + (width - 1) + 8 * (height - 1)), a "!" after each
-- glyph; GL says where each glyph starts. Read with string.byte, which leaves no garbage.
-- Made by mods\drug_dealer\offline-test\gen_font.py. (drug_menu.luau has the same.)
local FONT = "\z
    !2Pb0!1@3@!1`3`@4P4!2`93X3I2@0T0!09[9<0C0J0Q0X0!1188P8a1;0B0I0R0T0[0d0!11:0A0!A@30:0Z0c0!C@10:0Z0a0!\z
    :PI2@0D0P0T0!:PH4!Q1Z0a0!H4!Y9!<0C0J0Q0X0!8P<P12a2C0J0Q0!2`a290!`412<880K0R0Y0!04a2T8;0B0K0X0!3`P4:0A0H0!\z
    04@3L@a280X0!@HI2a221T890!04Q@<0C0J0!12I2a288<8P8T8!<H12I288a1[0!99Q9!99Q1Z0a0!30:0A0H0Q0Z0c0!@4P4!10:0C0L0S0Z0a0!\z
    12<880K0R0b0!<PJH12P8a280I0!8X<X12Q2!0`12I2a2<8T8!8P12a2<0\\0!0`D@11a1;0[0!0`13a3I2!0`13I2!8PLH12a2J1<0!\z
    0`4`I2!2`12a2!3Xa122X0!0`40;0B0I0R0[0d0!0`a3!0`4`B890;0!0`4`A0J0S0!8P<P12a2!0`12I2<8!8P<H12a1R0[0d0!\z
    0`12I2<8R0[0d0!13`3I288T8!2`04!0X4Xa2!0P4PY0[0b0!0X4XJ@a0c0!0848X8\\8A0C0J0Q0S0!0@4@R@I0K0!04`4<0C0J0Q0X0!\z
    1`21b1!80A0J0S0\\0!3`11a1!2090;0@0D0!`4!10:0C0!LHA2Q2a2X0!0`L@a2B1I0!A2H@a2\\0!4`H@a2A1K0!P4A2a2H@L0!\z
    9X21H2<0!a:DPA2H@!0`LHB1I0!BPa220A0!CPi130B0!0`C0J0Q0Z0c0!2`a210!@PLHJ8A0C0!@PLHB1I0!A2H@L@a2!@XA2L@a2!\z
    DXA2H@a2!@PB1I0L0!`3A2Q2H0\\0!1Xb1@2\\0!DP@Ha1[0!@@D@Y0[0b0!@HDHR8a0c0!@0D0I0K0R0Y0[0`0d0!@8D8Q0S0Z0a0h0!\z
    @4`4K0R0Y0!:8R830I0c0!2`!:8R810K0a0!A0H0J0L0S0!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\z
    !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\z
    !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\z
    "
local GL = table.create(95, 0)
do
    local p = 1
    for g = 1, 95 do
        GL[g] = p
        while string.byte(FONT, p) ~= 33 do
            p += 2
        end
        p += 1
    end
end
-- FP: screen pixels a dot of the font (0 = the overlay's own letters); ADV: screen pixels from
-- one letter to the next; TY: how far down in its line a text starts; CW: a letter's width in
-- layout units, for lining things up.
local S, OX, OY, FP, ADV, TY, CW = 1, 0, 0, 0, 7, 0, 7
local function set_scale(s, x, y)
    S, OX, OY = math.clamp(s, 1, 6), x, y
    FP = S >= 2 and math.floor(S) or 0
    ADV = FP > 0 and 6 * FP or 7
    TY = (13 * S - (FP > 0 and 7 * FP or 13)) / 2
    CW = ADV / S
end
local R, T, L
do
    local rect, text, line, k = vise.ui.draw_rect, vise.ui.draw_text, vise.ui.draw_line, 1 / 255
    R = function(x, y, w, h, r, g, b, a, round)
        rect(OX + x * S, OY + y * S, w * S, h * S, r * k, g * k, b * k, a * k, (round or 0) * S)
    end
    T = function(x, y, s, r, g, b, a)
        r, g, b, a = r * k, g * k, b * k, a * k
        local px, py = OX + x * S, OY + y * S + TY
        if FP == 0 then
            text(px, py, s, r, g, b, a)
            return
        end
        for i = 1, #s do
            local p = GL[string.byte(s, i) - 31]
            while p do
                local u, v = string.byte(FONT, p, p + 1)
                if u == 33 then
                    break
                end
                u -= 48
                v -= 48
                rect(px + u % 8 * FP, py + u // 8 * FP, (v % 8 + 1) * FP, (v // 8 + 1) * FP, r, g, b, a, 0)
                p += 2
            end
            px += ADV
        end
    end
    L = function(x1, y1, x2, y2, r, g, b, a, thick)
        line(OX + x1 * S, OY + y1 * S, OX + x2 * S, OY + y2 * S, r * k, g * k, b * k, a * k, (thick or 1) * S)
    end
end
set_scale(tonumber(CONFIG.scale) or 2, CONFIG.x, CONFIG.y)
-- FORK CHANGE: calls and texts in a box of the mod's own on the left (lib\drug_callbox.luau), not the game's small card
do
    local ok, m = pcall(require, "drug_callbox")
    local there, on = pcall(vise.ui.available)
    if ok and type(m) == "table" and there and on then
        CONFIG.BOX = m.init({ R = R, T = T, scale = set_scale, was = function() return S, OX, OY end, viewport = vise.ui.viewport_size })
    else
        vise.log(TAG .. "calls and texts stay on the game's card: " .. tostring(ok and (on and "" or "no overlay") or m))
    end
end
local COMPASS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }
local NAMES = { "Weed", "Cocaine", "Acid", "Crystal", "MDMA", "Shrooms", "Percocets", "Purple Drank", "THC Vapes",
    "Steroids", "Crack" }   -- the ninth, THC Vapes, is counted in vapes, not grams
local UNIT = { [8] = " deuces", [9] = "" }   -- what follows the number on a stash chip where it is not "g" (set 166: Purple Drank in sets)

-- ---- Icons -----------------------------------------------------------------------------------
-- Drawn from rounded boxes and lines inside a 22 x 22 square. Ten numbers a piece:
--   1, x, y, w, h, r, g, b, a, rounding        a box
--   2, x1, y1, x2, y2, r, g, b, a, thickness   a line
-- (drug_menu.luau has the same list, and the Plug's items besides: change an icon in both.)
-- To save memory each piece is kept as two numbers: positions to the half pixel, rounding and
-- thickness to the quarter, and the colour.
local IC, AT, ic_n = table.create(190, 0), {}, 0
local function def(name, p)
    AT[name] = ic_n + 1
    IC[ic_n + 1] = #p // 10
    ic_n += 1
    for i = 1, #p, 10 do
        local shape = math.floor(p[i + 9] * 4 + 0.5)
        for k = 4, 1, -1 do
            shape = shape * 128 + math.floor(p[i + k] * 2 + 0.5)
        end
        IC[ic_n + 1] = shape * 2 + (p[i] == 1 and 1 or 0)
        IC[ic_n + 2] = ((p[i + 5] * 256 + p[i + 6]) * 256 + p[i + 7]) * 256 + p[i + 8]
        ic_n += 2
    end
end
def("Weed", {
    2, 11, 17, 11, 21, 60, 150, 60, 255, 1.6,
    2, 11, 17, 4, 16, 86, 196, 80, 255, 1.8,
    2, 11, 17, 18, 16, 86, 196, 80, 255, 1.8,
    2, 11, 17, 2, 10, 86, 196, 80, 255, 2.2,
    2, 11, 17, 20, 10, 86, 196, 80, 255, 2.2,
    2, 11, 17, 5, 4, 86, 196, 80, 255, 2.5,
    2, 11, 17, 17, 4, 86, 196, 80, 255, 2.5,
    2, 11, 17, 11, 1, 110, 220, 100, 255, 3,
})
def("Cocaine", {
    1, 4, 3, 14, 17, 225, 235, 245, 80, 3,
    2, 5, 6.5, 17, 6.5, 90, 170, 255, 255, 1.5,
    1, 6, 11, 10, 7.5, 250, 250, 250, 255, 3,
})
def("Acid", {
    1, 3, 3, 16, 16, 245, 236, 205, 255, 2,
    1, 4.5, 4.5, 5, 5, 236, 72, 153, 255, 2.5,
    1, 12.5, 4.5, 5, 5, 56, 189, 248, 255, 2.5,
    1, 4.5, 12.5, 5, 5, 132, 204, 22, 255, 2.5,
    1, 12.5, 12.5, 5, 5, 251, 146, 60, 255, 2.5,
    2, 11, 3, 11, 19, 150, 140, 110, 255, 1,
    2, 3, 11, 19, 11, 150, 140, 110, 255, 1,
})
def("Crystal", {
    1, 7, 5, 8, 8, 125, 211, 252, 70, 2,
    2, 5, 8, 11, 2, 125, 211, 252, 255, 1.8,
    2, 11, 2, 17, 8, 125, 211, 252, 255, 1.8,
    2, 17, 8, 11, 20, 125, 211, 252, 255, 1.8,
    2, 11, 20, 5, 8, 125, 211, 252, 255, 1.8,
    2, 5, 8, 17, 8, 125, 211, 252, 255, 1.4,
    2, 8.5, 8, 11, 20, 186, 230, 253, 255, 1,
    2, 13.5, 8, 11, 20, 186, 230, 253, 255, 1,
})
def("Shrooms", {
    1, 8.5, 10, 5, 10, 235, 222, 195, 255, 2,
    1, 2, 3, 18, 9, 201, 74, 58, 255, 4.5,
    1, 5.5, 5, 3, 3, 255, 255, 255, 255, 1.5,
    1, 11, 4.5, 3.5, 3.5, 255, 255, 255, 255, 1.75,
    1, 15.5, 7.5, 2, 2, 255, 255, 255, 255, 1,
})
def("Percocets", {
    1, 2, 5, 12, 12, 245, 245, 245, 255, 6,
    2, 4.5, 11, 11.5, 11, 170, 170, 180, 255, 1.2,
    1, 11, 9, 9, 9, 251, 146, 60, 255, 4.5,
})
def("Purple Drank", {
    1, 6, 6, 10, 14, 240, 240, 245, 255, 2,
    1, 7.5, 9, 7, 9.5, 147, 51, 234, 255, 1.5,
    1, 5, 4, 12, 3, 215, 215, 225, 255, 1.5,
    2, 14, 1, 12, 8, 248, 113, 113, 255, 1.6,
})
def("MDMA", {
    1, 2.5, 11, 8, 8, 168, 85, 247, 255, 2,
    1, 9.5, 7.5, 10, 11.5, 192, 132, 252, 255, 2.5,
    1, 6, 4, 6, 6, 233, 213, 255, 255, 1.5,
    2, 12.5, 10.5, 16, 14, 255, 255, 255, 190, 1,
})
def("THC Vapes", {
    1, 9, 1, 4, 4, 40, 40, 46, 255, 1.5,
    1, 8, 5, 6, 6.5, 234, 179, 8, 240, 1,
    1, 8, 11.5, 6, 9.5, 71, 85, 105, 255, 1.5,
    1, 10, 15, 2, 2, 74, 222, 128, 255, 1,
    2, 15.5, 4, 18.5, 1.5, 220, 225, 235, 210, 1.4,
})
def("Crack", {
    1, 3, 11, 8, 7, 240, 232, 205, 255, 2,
    1, 11, 9, 8, 9, 250, 245, 225, 255, 2.5,
    1, 7, 4, 7, 6, 225, 215, 185, 255, 2,
})
def("Steroids", {
    2, 6.5, 15.5, 14, 8, 200, 225, 245, 255, 4.5,
    2, 7.5, 14.5, 11, 11, 250, 204, 21, 255, 2.5,
    2, 14, 8, 19.5, 2.5, 180, 180, 190, 255, 1,
    2, 6.5, 15.5, 3.5, 18.5, 160, 160, 170, 255, 1.5,
    2, 2, 17, 5, 20, 160, 160, 170, 255, 1.75,
})
def("cash", {
    1, 2, 6, 18, 10, 34, 160, 84, 255, 2,
    1, 8, 8, 6, 6, 20, 110, 56, 255, 3,
})
def("text", {
    1, 2, 3, 18, 13, 250, 204, 21, 255, 4,
    2, 6, 15, 5, 19, 250, 204, 21, 255, 2,
    1, 6, 8.5, 2.4, 2.4, 30, 30, 30, 255, 1.2,
    1, 9.8, 8.5, 2.4, 2.4, 30, 30, 30, 255, 1.2,
    1, 13.6, 8.5, 2.4, 2.4, 30, 30, 30, 255, 1.2,
})
def("pot", {
    1, 4, 9, 14, 9, 148, 163, 184, 255, 2,
    2, 2, 11, 4, 11, 148, 163, 184, 255, 2,
    2, 18, 11, 20, 11, 148, 163, 184, 255, 2,
    2, 5, 7.5, 17, 7.5, 203, 213, 225, 255, 2,
    1, 9.8, 4, 2.5, 2.5, 203, 213, 225, 255, 1.2,
})
def("plug", {
    1, 8, 2, 6, 6, 192, 132, 252, 255, 3,
    1, 4, 9.5, 14, 11, 168, 85, 247, 255, 5,
})
def("pin", {
    1, 6, 3, 10, 10, 96, 165, 250, 255, 5,
    2, 11, 12, 11, 19, 96, 165, 250, 255, 2,
    1, 9, 6, 4, 4, 20, 22, 28, 255, 2,
})
def("dot", {
    1, 8, 8, 6, 6, 148, 163, 184, 255, 3,
})

-- The controller's buttons, for the kitchen's prompt: Triangle (a PlayStation pad) and Y.
def("tri", {
    1, 1, 1, 20, 20, 255, 255, 255, 255, 10,
    1, 2.5, 2.5, 17, 17, 24, 24, 28, 255, 8.5,
    2, 11, 6, 5.5, 15, 64, 226, 160, 255, 1.75,
    2, 5.5, 15, 16.5, 15, 64, 226, 160, 255, 1.75,
    2, 16.5, 15, 11, 6, 64, 226, 160, 255, 1.75,
})
def("ybtn", {
    1, 1, 1, 20, 20, 255, 255, 255, 255, 10,
    1, 2.5, 2.5, 17, 17, 24, 24, 28, 255, 8.5,
    2, 7, 6, 11, 11, 255, 200, 40, 255, 2,
    2, 15, 6, 11, 11, 255, 200, 40, 255, 2,
    2, 11, 11, 11, 16.5, 255, 200, 40, 255, 2,
})

local function icon(at, ox, oy)
    for i = at + 1, at + IC[at] * 2, 2 do
        local shape, colour = IC[i], IC[i + 1]
        local box = shape % 2 == 1
        shape //= 2
        local x = shape % 128 / 2
        shape //= 128
        local y = shape % 128 / 2
        shape //= 128
        local w = shape % 128 / 2
        shape //= 128
        local h = shape % 128 / 2
        local r, g, b, a = colour // 16777216, colour // 65536 % 256, colour // 256 % 256, colour % 256
        if box then
            R(ox + x, oy + y, w, h, r, g, b, a, shape // 128 / 4)
        else
            L(ox + x, oy + y, ox + w, oy + h, r, g, b, a, shape // 128 / 4)
        end
    end
end

-- ---- What the other scripts said ---------------------------------------------------------------
local inbox = {}       -- the latest "drug_state" text of each kind, by its first letter
local stash_note = nil
local war_text = nil   -- set 97: a gang's text, for the next tick
local time_note = nil  -- the latest countdown ("T|seconds left|seconds in all")
local news = true
local tick = 0
local menu_h, menu_tick = 0, 0   -- room the menu takes under the stash, and when it last said so
local pad = false                -- the menu says a controller is in use: the hints name its buttons
local ps = false                 -- and that it is a PlayStation one: L1, X and O
-- A hint as a PlayStation pad names its buttons: every LB, LT, A, B and Y standing alone.
local PS = { LB = "L1", A = "X", B = "O", LT = "L2", Y = "Triangle", X = "Square" }
local function P(s)
    return ps and (string.gsub(s, "%f[%w]%u%u?%f[%W]", PS)) or s
end

-- Up to three messages are on screen, the oldest on top; each stays about eleven seconds.
local toasts, toast_left, toast_n = {}, {}, 0

local function drop_toast()
    for i = 1, toast_n - 1 do
        toasts[i], toast_left[i] = toasts[i + 1], toast_left[i + 1]
    end
    toasts[toast_n] = nil
    toast_n -= 1
end

-- Set 166 ("sell lean per set thats what it should be called not grams", "one set should cost 90"):
-- Purple Drank is counted in sets. The other scripts say "5 g of Purple Drank"; it is shown as
-- "5 deuces of Purple Drank" ("1 deuce of ...", and "12 deuces left"); set 168: deuces, was sets.
local function sets(text)
    if string.find(text, "Purple Drank", 1, true) == nil then
        return text
    end
    text = string.gsub(text, "(%d+) g of Purple Drank", function(n) return n .. (n == "1" and " deuce" or " deuces") .. " of Purple Drank" end)
    text = string.gsub(text, "(%d+) g left", function(n) return n .. (n == "1" and " deuce" or " deuces") .. " left" end)
    return text
end

-- Vapes are counted in vapes: drug_dropoff.luau says "3 g of THC Vapes" and "12 g left".
local function pieces(text)
    text = sets(text)
    if string.find(text, " g of THC Vapes", 1, true) == nil then
        return text
    end
    return (string.gsub(string.gsub(text, " g of THC", " THC"), " g left", " left"))
end

local line, line_n = {}, 0       -- messages waiting for a tick: for the help box, or drawn
-- Set 90: what the tutorial (further down) needs from the notes: the app open, stoves marked,
-- ounces carried, the route to the Plug, sales, whether "D|" came, and "Tutorial on / off".
local TU = { app = 0, kit = 0, oz = false, route = false, sales = 0, d = false, cmd = false, tile = false }
do local ok, m = pcall(require, "drug_reach") TU.RW = (ok and type(m) == "table" and m.CONFIG.on == true) and m.words or nil end      -- set 237: reach, the words at a closed door
-- FORK CHANGE: a message for the help box (the oldest goes when six wait), and lib\drug_say.luau.
function TU.box(text)
    if line_n == 6 then
        table.remove(line, 1)
        line_n -= 1
    end
    line_n += 1
    line[line_n] = text
end
do
    local ok, m = pcall(require, "drug_say")
    if ok and type(m) == "table" then
        TU.SAY = m.init({ box = TU.box, get = CONFIG.sv_get, set = CONFIG.sv_set })
    else
        vise.log(TAG .. "no lib\\drug_say.luau: every message goes in the help box")
    end
end
-- Set 138: what the update's tutorial steps watch for, seen in the mod's own messages.
local TN = { cook = false, bought = false, cooking = false, potdown = false, planted = false, watered = false, harvest = false,
    trap = false, troute = false, door = false, cooker = false }
pcall(vise.events.on, "drug_tut", function(t)      -- set 176q: drug_trap.luau, a door locked or unlocked
    if t == "door" then
        TN.trap, TN.door = true, true
    elseif t == "own" then          -- set 176t: drug_trap.luau after loading, a trap house is yours
        TN.trap = true
    elseif t == "cooker" then       -- a story home's Cooker is there
        TN.cooker = true
    end
end)
local function tn_hear(t)
    if string.find(t, "Trap House is yours %(") then       -- set 176q: the trap house steps
        TN.trap = true
    elseif string.find(t, "is on your GPS%.$") and string.find(t, "The route to its") then
        TN.trap, TN.troute = true, true
    elseif string.find(t, "^This cooker is set up") then
        TN.cooker = true
    elseif string.find(t, "^The Cook: lock on") then
        TN.cook = true
    elseif string.find(t, "^Bought Tub of Chemicals") or string.find(t, "^Bought Plant pot") or string.find(t, "^Bought Weed seed") then
        TN.cook, TN.bought = true, true
    elseif string.find(t, "^Cooking ") or string.find(t, "^Cooked: ") then
        TN.cooking = true
    elseif string.find(t, "^The plant pot stands there now") then      -- set 161
        TN.potdown = true
    elseif string.find(t, "^Seed planted") or string.find(t, "^Seed's in the dirt") then      -- set 239: lib\drug_slow.luau's words
        TN.potdown, TN.planted = true, true
    elseif string.find(t, "^Watered ") or string.find(t, "^It's had its drink") then      -- set 161; set 239: drug_slow
        TN.potdown, TN.planted, TN.watered = true, true, true
    elseif string.find(t, "^Harvested[ :]") or string.find(t, "^Weed's cut and hung up") or string.find(t, "^No room left to lay the Weed") then      -- set 239: drug_slow
        TN.potdown, TN.planted, TN.watered, TN.harvest = true, true, true, true
    end
end
-- Set 120: drug_tile.luau says whether the app is a tile on the phone's home screen (the
-- tutorial's first step names the way in that is there).
pcall(vise.events.on, "drug_menu_open", function(text)
    if text == "tile" or text == "notile" then
        TU.tile = text == "tile"
    end
end)
pcall(vise.events.on, "drug_cmd", function(text)
    if text == "t|tut" then
        TU.cmd = true
    end
end)

pcall(vise.events.on, "drug_state", function(text)
    if type(text) ~= "string" or #text < 2 then
        return
    end
    local kind = string.sub(text, 1, 1)
    if kind == "T" then
        time_note = text
    elseif kind == "W" then     -- set 97: a gang's text ("W|<gang>|<words>")
        war_text = text
    elseif kind == "M" then
        pcall(tn_hear, string.sub(text, 3))
        -- FORK CHANGE: lib\drug_say.luau picks where it is shown (pop-up, text, subtitle or this box)
        local words = pieces(string.sub(text, 3))
        if not (TU.SAY and TU.SAY.take(words)) then
            TU.box(words)
        end
    elseif kind ~= "S" then
        inbox[kind] = text
        news = true
    end
end)
pcall(vise.events.on, "drug_stash", function(text)
    stash_note = text
    news = true
end)
-- The menu's height (0 when closed), plus 0.5 when a controller is in use, 0.75 for a PlayStation one.
pcall(vise.events.on, "drug_menu", function(text)
    local v = tonumber(string.match(tostring(text), "^[%d.]+")) or 0
    menu_h, menu_tick, pad, ps = v // 1, tick, v % 1 > 0, v % 1 > 0.6
    TU.app = tonumber(string.match(tostring(text), "|(%d+)")) or 0
    news = true
end)

-- ---- State -------------------------------------------------------------------------------------
local grams = table.create(#NAMES, 0)
local in_kitchen, plug_near = false, false
local dealing, busy, tier_name, next_sells = false, false, "Corner dealer", ""
local earned, tier_at, next_at = 0, 0, 0
local heat, heat_t, heat_name = 0, 1, ""     -- set 62: "H|<0-100>|<1-4>|<COLD ... BURNING>" from drug_dealer.luau
local offer_on, job_on, job_there, job_paying = false, false, 0, false
local o_who, o_line, o_what, o_where = "", "", "", ""
local o_card = false     -- the customer's text is up as the game's card: the drawn card says the order
local j_what, j_price, j_icon = "", "", 0
local secs, bar = 0, 0   -- the offer's or the order's time: seconds left, and the share left (0..1)

-- What is drawn; built in rebuild(), only when something changed.
local s_title, s_money, s_next, s_frac = "", "", "", 0
local chip_icon, chip_text, chips = {}, {}, 0
local c1, c2, c3, c_right = "", "", "", ""
-- How far the drop-off is ("240 m north-east of you"), and the Plug while the route to him is on.
local j_far, plug_far = "", ""
local function far(m, dir)
    m = tonumber(m) or 0
    return (m >= 1000 and string.format("%.1f km ", m / 1000) or (m >= 100 and m - m % 10 or m) .. " m ") .. (COMPASS[tonumber(dir) or 1] or "")
end
local hint_icon, hint = 0, ""
local hint_btn = false           -- the hint is the kitchen's prompt: the trigger and the button are drawn
local c3_btn = false             -- so is the order card's last line: a sale in your car
local chip = "MENU  O"   -- how to open the menu, beside the stash

local parts = {}
local function split(text)
    local n = 0
    for piece in string.gmatch(text .. "|", "([^|]*)|") do
        n += 1
        parts[n] = piece
    end
    for i = n + 1, #parts do
        parts[i] = nil
    end
    return n
end

local function money(n)
    local s = tostring(math.floor(n))
    local out = ""
    while #s > 3 do
        out = "," .. string.sub(s, -3) .. out
        s = string.sub(s, 1, -4)
    end
    return "$" .. s .. out
end

-- Set 122: the game's objective line for the order under way (id: the line that is up, text:
-- its words, far: how far, coarser than the card had it so the line is not redone every moment),
-- and the answers on the customer's card (id: the card being asked).
local OBJ = { id = 0, text = "", miss = 0, who = "", far = "", ch = nil, ch_miss = 0 }
local function read_orders()
    local text = inbox.O
    if text ~= nil then
        inbox.O = nil
        -- who, what they wrote, the order, dollars, metres, compass
        offer_on = split(text) >= 7
        if offer_on then
            o_who, o_line = parts[2], parts[3]
            o_what = parts[4] .. "    " .. money(tonumber(parts[5]) or 0)
            o_where = parts[6] .. " m " .. (COMPASS[tonumber(parts[7]) or 1] or "") .. " of you"
        end
    end
    text = inbox.J
    if text ~= nil then
        inbox.J = nil
        -- who, grams, drug, dollars, 0 on the way / 1 there / 2 there but not on foot / 3 the
        -- customer is coming to your car / 4 there, and the sale is by locking on; being paid
        job_on = split(text) >= 7
        j_far = job_on and j_far or ""
        if job_on then
            j_what = pieces(parts[3] .. " g of " .. parts[4] .. " for " .. parts[2])
            j_price = money(tonumber(parts[5]) or 0)
            job_there, job_paying = tonumber(parts[6]) or 0, parts[7] == "1"
            j_icon = AT[parts[4]] or AT.dot
            OBJ.who = parts[2]
        end
    end
end

-- (The reading and the building below are cut into small functions on purpose: a function's
-- size decides which kind of memory page it lands in, and a lone big one costs a page of its
-- own out of this script's 1 MiB. offline-test\who.sh shows what costs what.)
local function read_place()
    if type(stash_note) == "string" then
        for i, name in NAMES do
            grams[i] = tonumber(string.match(stash_note, name .. "=(%d+)")) or 0
        end
    end
    stash_note = nil
    local text = inbox.K
    if text ~= nil then
        inbox.K = nil
        split(text)
        in_kitchen = parts[2] == "1"
        TU.kit, TU.oz = tonumber(parts[3]) or 0, string.find(parts[4] or "", "[1-9]") ~= nil
    end
    text = inbox.P
    if text ~= nil then
        inbox.P = nil
        split(text)
        plug_near = parts[3] == "1"
        plug_far = parts[7] == "1" and far(parts[4], parts[5]) or ""
        TU.route = parts[7] == "1"
    end
end

local function read_notes()
    news = false
    read_place()
    local text = inbox.D
    if text ~= nil then
        inbox.D = nil
        split(text)
        dealing, busy = parts[2] == "1", parts[3] == "1"
        earned = tonumber(parts[4]) or 0
        tier_at, next_at = tonumber(parts[6]) or 0, tonumber(parts[7]) or 0
        tier_name, next_sells = parts[8] or "", parts[10] or ""
        TU.sales, TU.d = tonumber(parts[5]) or 0, true
    end
    text = inbox.H
    if text ~= nil then
        inbox.H = nil
        split(text)
        heat, heat_t, heat_name = tonumber(parts[2]) or 0, tonumber(parts[3]) or 1, parts[4] or ""
    end
    read_orders()
end

local function build_status()
    s_title = dealing and (busy and "DEALING - order under way" or "DEALING") or "OFF DUTY"
    s_money = money(earned)
    if next_at > 0 then
        s_next = next_sells .. " at " .. money(next_at)
        s_frac = math.clamp((earned - tier_at) / math.max(1, next_at - tier_at), 0, 1)
    else
        s_next, s_frac = "top of the game", 1
    end
    if type(inbox.Y) == "string" then       -- set 237: how people talk about you, no dollars to the next
        local a, b = string.match(inbox.Y, "^Y|([^|]*)|([^|]*)")
        tier_name, s_next, s_frac = a or tier_name, b or "", 0
    end
end

-- The stash chips, and where you are standing when it matters.
local function build_stash()
    chips = 0
    for i, name in NAMES do
        if grams[i] > 0 then
            chips += 1
            chip_icon[chips], chip_text[chips] = AT[name], grams[i] .. (UNIT[i] or "g")
        end
    end
    hint, hint_btn = "", false
    if menu_h == 0 then
        -- With a controller: the trigger to hold and the button to press, as pictures.
        if plug_near then
            hint_btn, hint_icon, hint = pad, AT.plug, pad and "The Plug - aim at him to buy" or "The Plug - U to buy"
        elseif plug_far ~= "" then
            hint_icon, hint = AT.plug, "The Plug - " .. plug_far
        end
    end
end

-- The card under the stash: a customer's text, or the order under way.
-- The keys, or the controller's buttons once the menu has seen one used.
-- Which orders ring and which are texts: by the words, so the same order is always the same (set 119).
local function rings()
    local key, sum = o_who .. "|" .. o_line, 0
    for i = 1, #key do
        sum += string.byte(key, i)
    end
    return (CONFIG.calls or 0) > 0 and sum % CONFIG.calls == 0
end
local function build_card()
    if CONFIG.BOX then      -- FORK CHANGE
        if offer_on then
            CONFIG.BOX.order(o_who, rings(), o_line, o_what, o_where, pad and { "TAKE", P("A"), "LATER", P("LB+X"), "IGNORE", P("LB+B") }
                or { "TAKE", "Y", "LATER", "H", "IGNORE", "N" })
        else
            CONFIG.BOX.order(nil)
        end
        -- he sits in your car: what to press (the game's own prompt is made but does not show in a car)
        if job_on and job_there == 5 and not job_paying then
            CONFIG.BOX.ride(OBJ.who, string.gsub(j_what, " for .*$", "") .. ", " .. j_price, pad and { "SELL", P("X"), "OR", P("LB+A"), "CANCEL", P("LB+B") }
                or { "SELL", "Y", "CANCEL", "N" })
        else
            CONFIG.BOX.ride(nil)
        end
    end
    local yes, no = pad and P("LB+A") or "Y", pad and P("LB+B") or "N"
    local take = pad and P("A") or "Y"      -- set 238: a text is taken with A alone
    chip = pad and P("MENU  LB+Right") or "MENU  O"
    if offer_on then
        c1, c2 = o_who .. ": " .. o_line, o_what .. "    " .. o_where
        c3 = "TAKE IT " .. take .. "   LATER " .. (pad and P("LB+X") or "H") .. "   IGNORE " .. no
        if o_card then
            c1, c2 = o_who .. "    " .. o_what, o_where
        end
    elseif job_on then
        c1, c2 = j_what, j_price .. " when you hand it over"
        c3_btn = pad and job_there == 5 and not job_paying
        if job_paying then
            c3 = "Handing over..."
        elseif c3_btn then
            c3 = "SELL        CANCEL  " .. no
        elseif job_there == 1 or job_there == 5 then
            c3 = "HAND OVER  " .. yes .. "        CANCEL  " .. no
        elseif job_there == 4 then
            c3 = (pad and P("SELL  hold LT on them, press Y") or "HAND OVER  Y") .. "        CANCEL  " .. no
        elseif job_there == 2 then
            c3 = "Get out and walk up.        CANCEL  " .. no
        elseif job_there == 3 then
            c3 = "They are coming over to your car.        CANCEL  " .. no
        else
            c3 = (j_far ~= "" and j_far or "Follow the waypoint.") .. "        CANCEL  " .. no
        end
    else
        c1 = ""
    end
    c3_btn = c3_btn and c1 ~= "" and job_on and not offer_on
end

local function rebuild()
    build_status()
    build_stash()
    build_card()
end

-- ---- The game's own notices --------------------------------------------------------------------
-- With VISE's game UI bridge (vise.gameui, VISE 0.3.2) two things are the game's own and not
-- drawn here: a customer's text is the game's card, top right (the name, then the words), and
-- what the scripts have to say goes into the game's help box, top left, one message after the
-- other. A notice can only be asked for on a tick, so the messages wait in a line until then.
-- Where the bridge is missing, or stops answering (three refusals), all of it is drawn as before.
local G = CONFIG.game_ui == true and type(vise.gameui) == "table" and vise.gameui or nil
local native, misses = false, 0
local tip_id, tip_age, tip_for = nil, 0, 0
local card_id, said = nil, ""

local function toast(text)
    if toast_n == 3 then
        drop_toast()
    end
    toast_n += 1
    toasts[toast_n], toast_left[toast_n] = text, 480
end

local function notice(kind, title, body, secs)
    local ok, id = pcall(G.notice, kind, title, string.sub(body, 1, 250), nil, secs)
    if ok and type(id) == "number" then
        misses = 0
        return id
    end
    misses += 1
    if misses == 3 then
        native = false
        vise.log(TAG .. "the game's notices do not answer (" .. tostring(id) .. "): messages are drawn instead")
    end
    return nil
end

-- The next message in the line goes up when the box is free; one that others wait behind
-- stays for three seconds at least.
local function tips()
    if CONFIG.BOX then      -- FORK CHANGE: these too in the box on the left
        while line_n > 0 do
            CONFIG.BOX.note("", table.remove(line, 1))
            line_n -= 1
        end
        return
    end
    tip_age += 1
    if tip_id ~= nil and tip_age >= tip_for then
        tip_id = nil
    end
    if not native then
        while line_n > 0 do
            toast(table.remove(line, 1))
            line_n -= 1
        end
        return
    end
    if line_n == 0 or (tip_id ~= nil and tip_age < 3 * TPS) then
        return
    end
    local text = table.remove(line, 1)
    line_n -= 1
    if tip_id ~= nil then
        pcall(G.cancel, tip_id)
    end
    local secs = math.clamp(4 + #text // 12, 6, 14)
    tip_id = notice("tip", "", text, secs)
    tip_age, tip_for = 0, secs * TPS
    if tip_id == nil then
        toast(text)
    end
end

-- Set 97: a gang's text: the game's card and the tone, as a customer's.
local function war_in()
    local who, words = string.match(war_text or "", "^W|([^|]*)|(.*)$")
    war_text = nil
    if who ~= nil and CONFIG.BOX then      -- FORK CHANGE
        CONFIG.BOX.note(who, words)
        if CONFIG.text_sound and type(vise.audio) == "table" then
            pcall(vise.audio.play, "drug_sounds/text.wav")
        end
        return
    end
    if who ~= nil and native and notice("card", who, words, 14) ~= nil and CONFIG.text_sound and type(vise.audio) == "table" then
        pcall(vise.audio.play, "drug_sounds/text.wav")
    end
end

-- Set 122: the answer picked on the customer's card goes to drug_orders.luau as the app's row would.
local ANSWERS = { "Take it", "Later", "Ignore" }
local function answer()
    local ok, slot = pcall(G.hud_poll, OBJ.ch)
    if ok and type(slot) == "number" and slot >= 1 and slot <= 3 then
        pcall(G.cancel, OBJ.ch)
        OBJ.ch, card_id = nil, nil
        vise.log(TAG .. "the card's answer: " .. ANSWERS[slot])
        pcall(vise.events.emit, "drug_cmd", slot == 1 and "o|yes" or slot == 2 and "o|later|2" or "o|no")
    elseif not ok or slot == false then
        OBJ.ch = nil      -- the card has gone: A / LB + B and the app still answer
    end
end

-- Set 122: the order under way, on the game's objective line (bottom of the screen). Shown when
-- its words change, taken off when the order is over. Two refusals: the drawn card again.
local function objective()
    local text = ""
    if CONFIG.order_native and CONFIG.objective_line ~= false and OBJ.miss < 2 and job_on and not offer_on then
        if job_paying then
            text = "Handing over..."
        elseif job_there == 0 then
            text = "Deliver " .. j_what .. " (" .. j_price .. ")" .. (OBJ.far ~= "" and ": " .. OBJ.far or "")
        elseif job_there == 2 then
            text = "Get out and walk up to " .. OBJ.who
        elseif job_there == 3 then
            text = OBJ.who .. " is coming over to your car"
        elseif pad and job_there == 5 then      -- FORK CHANGE: drug_dropoff.luau shows the game's prompt for it
            text = P("Press X to sell to") .. " " .. OBJ.who
        elseif pad and (job_there == 4 or job_there == 5) then
            text = P("Hold LT") .. (job_there == 4 and " on " .. OBJ.who or "") .. P(" and press Y to sell")
        else
            text = "Press " .. (pad and P("LB+A") or "Y") .. " to hand it over to " .. OBJ.who
        end
    end
    if text == OBJ.text then
        return
    elseif text == "" then
        if OBJ.id ~= 0 then
            pcall(vise.native.call, "VISE::_CLEAR_OBJECTIVE", "u32->b", OBJ.id)
        end
        OBJ.id, OBJ.text = 0, ""
        return
    end
    local words = buffer.create(#text + 1)
    buffer.writestring(words, 0, text)
    local ok, id = pcall(vise.native.call, "VISE::_SHOW_OBJECTIVE", "buf,i32->u32", words, 0)
    if ok and type(id) == "number" and id > 0 then
        OBJ.id, OBJ.text, OBJ.miss = id, text, 0
    else
        OBJ.miss += 1
        vise.log(TAG .. "the game showed no objective line (" .. tostring(id) .. ")")
    end
end

-- Set 124 ("i want it to have a prompt on screen when theres a customer saying to accept decline
-- to do later"): three of the game's own prompts while an offer is open, made as the app's
-- prompt was (drug_menu.luau, set 29): each has two buttons, LB and its own, and its words
-- through a text label of the game's that is lent them while the prompts are up (the first
-- three of ASK.pool the game has; not the ones the kitchen's and the Plug's lists use first).
-- Seen in the game's log: the prompts are made, and the two buttons answer 0 and 1.
-- They only show: the buttons are read by drug_menu.luau as before.
-- Set 126 ("the prompt for accepting customers doesnt show", "the admin list is buggy and doesnt
-- show the right things"): the game's lists (admin, kitchen, the Plug) are drawn where prompts
-- are, and a text that came with a list open put the three prompts into it. Now there are none
-- while a list is open (ASK.list, from drug_dealer.luau's "drug_lists"), and they come back when
-- it closes. And their type follows the phone: the UI type (18) only shows with the phone out,
-- so with the phone away they are made without one, as the lock-on's Sell prompt is.
-- Set 127 ("it doesnt say how to cancel or do later"): with LB as every prompt's first button
-- the game showed one of the three (prompts on one button stand in for each other). Now each
-- has its own button only (X / Square / O) and says "hold L1" in its words; and the card's
-- words always name all three ways, prompts or not.
-- Set 238 ("Change the keybinds for accepting calls to just X"): Accept is X (A) alone with a
-- controller (drug_menu.luau reads it), so its words no longer say "hold L1".
local ASK = { ids = {}, lent = nil, names = nil, bad = 0, at = 0, said = {}, list = false, phone = false, ui = false,
    rows = { { "Accept", "input_frontend_accept" }, { "Later", "input_frontend_x" }, { "Decline", "input_frontend_cancel" } },
    -- Labels the game seldom shows: while lent, a label reads Accept / Later / Decline wherever
    -- the game shows it (the first try took Talk, Sit and Open: doors would have said Decline).
    -- Guesses first; the last three are the game lists' own last ones, which the game has.
    -- Set 176y: DISMISS, REVIVE, HOGTIE, PRAY, DANCE and FEED went to the map markers' names (MAP_LABELS).
    pool = { "INTERACT_SURRENDER", "INTERACT_BRIBE", "INTERACT_HIRE", "INTERACT_TAUNT", "INTERACT_INSULT", "INTERACT_FLIRT",
        "INTERACT_DRINK", "INTERACT_BUY", "INTERACT_HELP" } }
local function UP(name, sig, ...)
    return pcall(vise.native.call, "HUD::_UI_PROMPT_" .. name, sig, ...)
end
local function ask_off()
    for i = #ASK.ids, 1, -1 do
        local ok, valid = UP("IS_VALID", "i32->b", ASK.ids[i])
        if ok and valid == true then
            UP("DELETE", "i32->", ASK.ids[i])
        end
        ASK.ids[i] = nil
    end
    -- Set 146 ("the lists still glitch and show the wrong thing sometimes"): the last three
    -- labels of the pool (INTERACT_DRINK / BUY / HELP) are the game list's rows 10 to 12 too.
    -- When a list opened, these prompts went and gave their labels back, which wiped the words
    -- the list had just put on them. While a list is open its labels are its own: left alone.
    if not ASK.list then
        for _, label in ASK.lent or {} do
            pcall(vise.native.call, "VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
        end
    end
    ASK.lent = nil
end
pcall(vise.events.on, "drug_lists", function(s)
    if s == "o" or s == "c" then
        ASK.list = s == "o"
    end
end)
local function ask_phone()
    local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    local ok2, task = pcall(vise.native.call, "PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", ped, false)
    ASK.phone = ok and ok2 and task == true
end
local function ask_on()
    ASK.ui = ASK.phone
    ASK.pad, ASK.held, ASK.up = pad, {}, {}
    -- The words: a label each (the names that worked are kept for the next time).
    local lent, k, pool = {}, 1, ASK.names or ASK.pool
    for i, row in ASK.rows do
        local text = row[1] .. (pad and (i == 1 and "" or P(" (hold LB)")) or " (hold)")
        local words = buffer.create(#text + 1)
        buffer.writestring(words, 0, text)
        while lent[i] == nil and k <= #pool do
            local ok, set = pcall(vise.native.call, "VISE::_SET_TEXT_LABEL", "u32,buf->b", vise.joaat(pool[k]), words)
            if ok and set == true then
                lent[i] = pool[k]
            end
            k += 1
        end
    end
    ASK.lent = {}
    for i, name in lent do
        ASK.lent[i] = vise.joaat(name)
    end
    if #lent < #ASK.rows then
        ASK.bad = 3
        vise.log(TAG .. "the order's prompts: the game lent no words (" .. #lent .. " of " .. #ASK.rows .. " labels): none are shown")
        return ask_off()
    end
    ASK.names = lent
    local b = {}
    for i, row in ASK.rows do
        local ok, id = UP("REGISTER_BEGIN", "->i32")
        if not ok or type(id) ~= "number" or id == 0 then
            ASK.bad += 1
            vise.log(TAG .. "the order's prompts: the game made none (" .. tostring(id) .. ")")
            return ask_off()
        end
        ASK.ids[i] = id
        local _, b1 = UP("SET_CONTROL_ACTION", "i32,u32->i32", id, vise.joaat(row[2]))
        b[i] = tostring(b1)
        pcall(vise.native.call, "HUD::UI_PROMPT_SET_TEXT", "i32,u32->", id, ASK.lent[i])
        UP("SET_STANDARD_MODE", "i32,i32->", id, 1)
        for _, n in { 14, 17, 18 } do
            UP("SET_ATTRIBUTE", "i32,i32,b->", id, n, true)
        end
        if ASK.ui then
            UP("SET_TYPE", "i32,i32->", id, 18)
        end
        UP("SET_VISIBLE", "i32,b->", id, true)
        UP("SET_ENABLED", "i32,b->", id, true)
        UP("END_REGISTRATION", "i32->", id)
    end
    ASK.bad = 0
    if not ASK.said[ASK.ui] then
        ASK.said[ASK.ui] = true
        vise.log(TAG .. "the order's prompts are up, phone " .. (ASK.ui and "out" or "away") .. " (" .. table.concat(ASK.ids, ", ") .. "; words on " .. table.concat(lent, ", ")
            .. "; one button each, answered " .. table.concat(b, ", ") .. ")")
    end
end
local function ask_step()
    -- Set 189z11: on the keyboard too. There the prompt's own key answers, held for
    -- CONFIG.order_hold seconds from a fresh press (a tap is sprinting, jumping or reloading:
    -- VODKA gives those keys to the same buttons), and Y / H / N answer at once as before.
    local want = CONFIG.BOX == nil and CONFIG.order_prompts == true and offer_on and not ASK.list and ASK.bad < 3
    if want and (tick % 15 == 1 or #ASK.ids == 0) then
        ask_phone()
    end
    if want and #ASK.ids > 0 and not pad and ASK.pad == pad then
        local hit
        for i, id in ASK.ids do
            local ok, p = UP("IS_PRESSED", "i32->b", id)
            if ok and p == true then
                if ASK.up[i] then
                    -- (scripts have no os library: the game's own timer, in ms)
                    local okt, ms = pcall(vise.native.call, "MISC::GET_GAME_TIMER", "->i32")
                    local nowt = (okt and type(ms) == "number" and ms > 0) and ms / 1000 or tick / 43
                    ASK.held[i] = ASK.held[i] or nowt
                    if nowt - ASK.held[i] >= CONFIG.order_hold then
                        hit = hit or i
                    end
                end
            else
                ASK.up[i], ASK.held[i] = ok, nil
            end
        end
        if hit then
            ASK.held, ASK.up = {}, {}
            vise.log(TAG .. "the order's prompt held on the keyboard: " .. ASK.rows[hit][1])
            pcall(vise.events.emit, "drug_cmd", hit == 1 and "o|yes" or hit == 2 and "o|later|2" or "o|no")
        end
    end
    if not want or (#ASK.ids > 0 and (ASK.ui ~= ASK.phone or ASK.pad ~= pad)) then
        if #ASK.ids > 0 or ASK.lent ~= nil then
            ask_off()
        end
        ASK.at = want and 0 or ASK.at     -- the phone came out or went away: made again at once
    end
    if not want then
        return
    elseif #ASK.ids > 0 then
        if tick % 60 == 0 then      -- dropped by the game with the script they were made under: made again
            local ok, valid = UP("IS_VALID", "i32->b", ASK.ids[1])
            if not (ok and valid == true) then
                ask_off()
            end
        end
    elseif tick >= ASK.at then
        ASK.at = tick + 60
        ask_on()
    end
end

-- A customer's text: the game's card and the tone, once for each text.
local function text_in()
    local key = offer_on and (o_who .. "|" .. o_line) or ""
    if key == said then
        return
    end
    said = key
    if card_id ~= nil then
        pcall(G.cancel, card_id)
        card_id = nil
    end
    OBJ.ch = nil
    o_card = false
    OBJ.quiet = false
    if CONFIG.BOX then      -- FORK CHANGE: the box on the left has it (build_card); here only the tone
        if key ~= "" and CONFIG.text_sound and type(vise.audio) == "table" then
            pcall(vise.audio.play, rings() and "drug_sounds/call.wav" or "drug_sounds/text.wav")
        end
        return
    end
    if key ~= "" and native then
        -- set 119: some orders are calls. There are no voices: the phone rings and the card says
        -- who is calling, with their words under it. Which ones: by the words, so the same order
        -- is the same thing every time it is shown.
        local sum = 0
        for i = 1, #key do
            sum += string.byte(key, i)
        end
        local call = (CONFIG.calls or 0) > 0 and sum % CONFIG.calls == 0
        local title = o_who .. (call and " is calling" or "")
        -- set 122: the game's card that asks: its answers are the game's own prompts
        if CONFIG.order_native and CONFIG.order_answers and OBJ.ch_miss < 2 and type(G.hud_poll) == "function" then
            local ok, id, why = pcall(G.notice, "choice", title, string.sub(o_line .. " (" .. o_where .. ")", 1, 250), nil, 60, ANSWERS)
            if ok and type(id) == "number" then
                card_id, OBJ.ch, OBJ.ch_miss = id, id, 0
            else
                OBJ.ch_miss += 1
                vise.log(TAG .. "the game gave no card with answers (" .. tostring(ok and why or id) .. "): a plain card")
            end
        end
        local prompts = CONFIG.order_prompts == true and ASK.bad < 3
        if card_id == nil and CONFIG.text_card == false and prompts then
            -- set 176: the prompts are the one thing on screen; the tone below still plays
            OBJ.quiet = true
            if CONFIG.text_sound and type(vise.audio) == "table" then
                pcall(vise.audio.play, call and "drug_sounds/call.wav" or "drug_sounds/text.wav")
            end
            return
        end
        if card_id == nil then
            -- the small card: the words, how far, and the two buttons (the drawn card had them)
            -- (set 127: all three ways, whether the prompts are up or not)
            card_id = notice("card", title, CONFIG.order_native and string.sub(o_line .. " (" .. o_where .. ") "
                .. (pad and P("A take, LB+X later, LB+B ignore.") or "Y take, H later, N ignore."), 1, 250) or o_line, 14)
        end
        o_card = card_id ~= nil
        if o_card and CONFIG.text_sound and type(vise.audio) == "table" then
            pcall(vise.audio.play, call and "drug_sounds/call.wav" or "drug_sounds/text.wav")
        end
    end
end

if G ~= nil then
    pcall(vise.on_unload, function(reason)
        if reason ~= "shutdown" then
            if tip_id ~= nil and tip_age < tip_for then
                pcall(G.cancel, tip_id)
            end
            if card_id ~= nil then
                pcall(G.cancel, card_id)
            end
        end
    end)
end
pcall(vise.on_unload, function(reason)
    if reason ~= "shutdown" and OBJ.id ~= 0 then
        pcall(vise.native.call, "VISE::_CLEAR_OBJECTIVE", "u32->b", OBJ.id)
    end
    if reason ~= "shutdown" then
        ask_off()
    end
end)

-- ---- Drawing -----------------------------------------------------------------------------------
local function card(x, y, w, h)
    R(x, y, w, h, 0, 0, 0, 150, 2)
end

-- A line of text that ends at `right`.
local function text_right(right, y, s, r, g, b)
    T(right - #s * CW, y, s, r, g, b, 255)
end

-- The stash: an icon and the grams of every drug you have; beside it, how to open the menu.
-- "Hold the left trigger, press Triangle / Y" as pictures, 68 wide, beside a text at x + 68, y.
local function buttons(x, y)
    R(x, y - 3, 12 + 2 * CW, 18, 255, 255, 255, 255, 5)
    T(x + 6, y, ps and "L2" or "LT", 24, 24, 28, 255)
    T(x + 17 + 2 * CW, y, "+", 200, 200, 205, 255)
    icon(ps and AT.tri or AT.ybtn, x + 22 + 3 * CW, y - 5)
end

local function draw_stash(x, y)
    local w = 340
    if chips > 0 then
        w = 16 + chips * 66
        card(x, y, w, 30)
        for i = 1, chips do
            local cx = x + 8 + (i - 1) * 66
            icon(chip_icon[i], cx, y + 4)
            T(cx + 26, y + 9, chip_text[i], 255, 255, 255, 255)
        end
    else
        card(x, y, w, 30)
        icon(AT.dot, x + 8, y + 4)
        T(x + 34, y + 9, "Stash empty - break down an ounce in a drug lab", 200, 200, 205, 255)
    end
    if menu_h == 0 then
        card(x + w + 6, y, 24 + #chip * CW, 30)
        T(x + w + 18, y + 9, chip, 255, 255, 255, 255)
    end
end

local function draw_top(x, y)
    -- Status: dealing or not, money earned, reputation and the way to the next one.
    card(x, y, 340, 50)
    icon(AT.text, x + 10, y + 6)
    if dealing then
        T(x + 40, y + 9, s_title, 245, 96, 160, 255)
    else
        T(x + 40, y + 9, s_title, 200, 200, 205, 255)
    end
    text_right(x + 328, y + 9, s_money, 255, 255, 255)
    T(x + 12, y + 30, tier_name, 255, 255, 255, 255)
    text_right(x + 328, y + 30, s_next, 200, 200, 205)
    R(x + 12, y + 45, 316, 2, 255, 255, 255, 40, 1)
    if s_frac > 0 then
        R(x + 12, y + 45, 316 * s_frac, 2, 245, 96, 160, 255, 1)
    end
    draw_stash(x, y + 56)
end

-- Where you are standing, when it matters; then what the scripts had to say lately.
local function draw_notes(x, y)
    if hint_btn then
        card(x, y, 88 + #hint * CW, 30)
        buttons(x + 8, y + 9)
        T(x + 76, y + 9, hint, 255, 255, 255, 255)
        y += 36
    elseif hint ~= "" then
        card(x, y, 48 + #hint * CW, 30)
        icon(hint_icon, x + 8, y + 4)
        T(x + 36, y + 9, hint, 255, 255, 255, 255)
        y += 36
    end
    for i = 1, toast_n do
        card(x, y, 28 + #toasts[i] * CW, 28)
        T(x + 14, y + 8, toasts[i], 255, 255, 255, 255)
        y += 32
    end
end

-- The time left, as a line: white, red for the last quarter.
local function time_bar(x, y, w)
    R(x, y, w, 3, 255, 255, 255, 40, 1.5)
    if bar > 0.25 then
        R(x, y, w * bar, 3, 255, 255, 255, 255, 1.5)
    elseif bar > 0 then
        R(x, y, w * bar, 3, 235, 70, 80, 255, 1.5)
    end
end

local function draw_bottom(x, y)
    -- Set 62: the heat, white while cold, pink when warm, red from hot.
    -- FORK CHANGE: only while actively dealing: posted up ("U|1|...") or with an order under way.
    if heat > 0 and CONFIG.heat and (busy or string.sub(inbox.U or "", 3, 3) == "1") then
        local r, g, b = 255, 255, 255
        if heat_t == 2 then
            r, g, b = 245, 96, 160
        elseif heat_t > 2 then
            r, g, b = 235, 70, 80
        end
        card(x, y, 212, 26)
        T(x + 10, y + 8, "HEAT", 200, 200, 205, 255)
        R(x + 50, y + 11, 90, 4, 255, 255, 255, 40, 2)
        R(x + 50, y + 11, math.max(2, 0.9 * heat), 4, r, g, b, 255, 2)
        text_right(x + 202, y + 8, heat_name, r, g, b)
        y += 32
    end
    -- A customer's text, or the order under way: only where the game does not show it (set 122).
    -- Set 126 ("sometimes i see the old ui"): it showed for a third of a second each time an order
    -- began (until the objective line was up), and for a whole text when the game gave no card
    -- at the first try. Now only when the game's notices are gone, or the line was refused twice.
    if CONFIG.BOX then      -- FORK CHANGE
        local h = CONFIG.BOX.draw(OX + x * S, OY + y * S, bar, c_right)
        if h > 0 then
            y += h / S + 6
        end
    end
    if c1 ~= "" and not (CONFIG.BOX and offer_on) and not (CONFIG.order_native and (offer_on and (o_card or native) or not offer_on and OBJ.miss < 2)) then
        local w = math.max(440, 72 + (#c1 + #c_right) * CW)
        w = math.max(w, 52 + #c2 * CW)
        card(x, y, w, 76)
        if offer_on then
            icon(AT.text, x + 10, y + 6)
            T(x + 40, y + 10, c1, 255, 255, 255, 255)
        else
            icon(j_icon, x + 10, y + 6)
            T(x + 40, y + 10, c1, 245, 96, 160, 255)
        end
        text_right(x + w - 12, y + 10, c_right, 255, 255, 255)
        T(x + 40, y + 30, c2, 255, 255, 255, 255)
        if c3_btn then
            buttons(x + 40, y + 50)
            T(x + 108, y + 50, c3, 200, 200, 205, 255)
        else
            T(x + 40, y + 50, c3, 200, 200, 205, 255)
        end
        time_bar(x + 12, y + 68, w - 24)
        y += 82
    end
    draw_notes(x, y)
end

local TOP = CONFIG.status and 92 or 0     -- the room the status and the stash take
local function draw_all()
    if TOP > 0 then
        draw_top(0, 0)
    end
    draw_bottom(0, TOP + menu_h)
end

-- ---- Set 138: names over the Plug's and the Cook's heads ---------------------------------------
-- drug_plug.luau and drug_cook.luau say where each stands while he has a body ("drug_tag":
-- "plug|The Plug|x|y|z", "cook|..."; "plug|" takes it away). Each tick a name near enough is
-- put on the screen with the game's projection and drawn on the HUD like the plant timers.
local tags_step, tags_draw
do
    local N = vise.native.call
    local TAGS, shown, near = {}, {}, false
    local bx, by = buffer.create(8), buffer.create(8)
    local sw, sh, said = 1920, 1080, 0
    pcall(vise.events.on, "drug_tag", function(text)
        local key, name, x, y, z = string.match(tostring(text), "^(%a+)|([^|]*)|?(-?[%d.]*)|?(-?[%d.]*)|?(-?[%d.]*)$")
        if key ~= nil then
            x, y, z = tonumber(x), tonumber(y), tonumber(z)
            TAGS[key] = (name ~= "" and x and y and z) and { name = name, x = x, y = y, z = z } or nil
        end
    end)
    tags_step = function()
        table.clear(shown)
        if not CONFIG.tags or next(TAGS) == nil then
            near = false
            return
        end
        if tick % 15 == 2 then
            near = false
            local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
            local ok2, x, y = false, nil, nil
            if ok and vise.native.handle_valid(ped) then
                ok2, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
            end
            if ok2 and type(x) == "number" and type(y) == "number" then
                for _, g in TAGS do
                    if (g.x - x) ^ 2 + (g.y - y) ^ 2 <= CONFIG.tag_range ^ 2 then
                        near = true
                    end
                end
            end
            if tick % 300 == 2 then
                local bw, bh = buffer.create(8), buffer.create(8)
                local ok3 = pcall(N, "GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", bw, bh)
                local w, h = buffer.readi32(bw, 0), buffer.readi32(bh, 0)
                if ok3 and w >= 640 and w <= 16384 and h >= 480 and h <= 8640 then
                    sw, sh = w, h
                end
            end
        end
        if not near then
            return
        end
        for _, g in TAGS do
            local ok, on = pcall(N, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", g.x, g.y, g.z + CONFIG.tag_up, bx, by)
            if said < 2 then
                said += 1
                vise.log(TAG .. string.format("name tag %s: the game's projection answered %s %s (%.3f, %.3f)", g.name, tostring(ok), tostring(on),
                    buffer.readf32(bx, 0), buffer.readf32(by, 0)))
            end
            local sx, sy = buffer.readf32(bx, 0), buffer.readf32(by, 0)
            if ok and on == true and sx > 0 and sx < 1 and sy > 0 and sy < 1 then
                table.insert(shown, { x = sx * sw, y = sy * sh, t = g.name })
            end
        end
    end
    tags_draw = function()
        if #shown == 0 then
            return
        end
        local rect, text = vise.ui.draw_rect, vise.ui.draw_text
        local u = math.max(1, sh / 1080)
        for _, s in shown do
            local ok, w, h = pcall(vise.ui.measure_text, s.t)
            if not ok or type(w) ~= "number" or w <= 0 then
                w, h = #s.t * 8, 14
            end
            rect(s.x - w / 2 - 6 * u, s.y - h / 2 - 3 * u, w + 12 * u, h + 6 * u, 0, 0, 0, 0.55, 4 * u)
            text(s.x - w / 2, s.y - h / 2, s.t, 1, 1, 1, 0.95)
        end
    end
end

-- ---- Set 189z24: the gang war's counter -------------------------------------------------------
-- ("for the gang wars there should be a counter on how many of the enemies you have to kill
-- before its yours", then "the ui should be more native".) lib\drug_turf.luau says every second
-- of a war how many are left ("drug_war": "left|wave|waves|place|gang"; "" when it is over). It
-- is the game's own objective line, shown again when the number or the wave changes and taken
-- off when the war is over, or 4 s after the last word (a reload in the middle of a war). Only
-- where the game refuses the line twice is it drawn instead, top middle.
local war_step, war_draw
do
    local heard, show, till = nil, nil, 0
    local line = { id = 0, text = "", miss = 0 }
    pcall(vise.events.on, "drug_war", function(text)
        heard = tostring(text)
    end)
    local function line_off()
        if line.id ~= 0 then
            pcall(vise.native.call, "VISE::_CLEAR_OBJECTIVE", "u32->b", line.id)
        end
        line.id, line.text = 0, ""
    end
    local function line_show(text)
        if text == line.text or line.miss >= 2 then
            return
        end
        local words = buffer.create(#text + 1)
        buffer.writestring(words, 0, text)
        local ok, id = pcall(vise.native.call, "VISE::_SHOW_OBJECTIVE", "buf,i32->u32", words, 0)
        if ok and type(id) == "number" and id > 0 then
            line.id, line.text, line.miss = id, text, 0
        else
            line.miss += 1
            vise.log(TAG .. "the game showed no objective line for the gang war (" .. tostring(id) .. ")")
        end
    end
    pcall(vise.on_unload, function()
        line_off()
    end)
    war_step = function()
        if heard ~= nil then
            local left, wave, waves, place, gang = string.match(heard, "^(%d+)|(%d+)|(%d+)|([^|]*)|?(.*)$")
            heard = nil
            if left ~= nil then
                -- (set 192: a war is a number of them put down, not waves: "1|1" then)
                show, till = { place .. (waves == "1" and "  " or "  wave " .. wave .. "/" .. waves .. "  "), left .. " left",
                    waves == "1" and string.format("Kill the %s to take %s: %s left", gang ~= "" and gang or "gang", place, left)
                    or string.format("Kill the %s to take %s: %s left (wave %s of %s)", gang ~= "" and gang or "gang", place, left, wave, waves) },
                    tick + 4 * TPS
            else
                show = nil
            end
        end
        if show ~= nil and tick > till then
            show = nil
        end
        if show ~= nil and CONFIG.war_counter and CONFIG.war_native then
            line_show(show[3])
        elseif line.id ~= 0 or line.text ~= "" then
            line_off()
        end
    end
    war_draw = function()
        if show == nil or not CONFIG.war_counter or (CONFIG.war_native and line.miss < 2) then
            return
        end
        local ok, sw, sh = pcall(vise.ui.viewport_size)
        if not ok or type(sw) ~= "number" or type(sh) ~= "number" or sw <= 0 then
            sw, sh = 1920, 1080
        end
        local s, ox, oy = S, OX, OY
        local n = #show[1] + #show[2]
        set_scale(s, (sw - n * ADV) / 2, sh * CONFIG.war_counter_y)
        R(-8, -5, n * CW + 16, 23, 0, 0, 0, 150, 4)
        T(0, 0, show[1], 255, 255, 255, 255)
        T(#show[1] * CW, 0, show[2], 255, 96, 96, 255)
        set_scale(s, ox, oy)
    end
end

local draw_failed = false
pcall(vise.ui.on_hud, function()
    if not CONFIG.enabled then
        return
    end
    pcall(tags_draw)
    pcall(war_draw)
    local ok, why = pcall(draw_all)
    if not ok and not draw_failed then
        draw_failed = true
        vise.log(TAG .. "drawing failed: " .. tostring(why))
    end
end)

rebuild()
vise.log(TAG .. "loaded")

-- The countdown comes every second: only the clock and the bar change.
local function clock()
    local left, all, m, dir = string.match(time_note, "^T|(%d+)|(%d+)|?(%d*)|?(%d*)")
    time_note = nil
    if m ~= nil and m ~= "" and job_on and not offer_on then
        local was = j_far
        j_far = far(m, dir) .. " of you"
        local n = tonumber(m) or 0
        OBJ.far = far(n >= 300 and n < 1000 and n - n % 50 or n, dir)
        if j_far ~= was and job_there == 0 then
            build_card()
        end
    end
    secs = tonumber(left) or 0
    bar = secs / math.max(1, tonumber(all) or 1)
    c_right = offer_on and (secs .. " s") or string.format("%d:%02d", secs // 60, secs % 60)
end

-- ---- The tutorial (set 90) ---------------------------------------------------------------------
-- A new player (no sale yet) is walked through the first deal in the game's help box, a step at
-- a time. A step ends by itself once the mod sees it done (several at once when you are ahead),
-- and its tip comes back every minute until then. "Tutorial on / off" (the app's SPOTS page)
-- stops it, or starts it again from the top. Saved: vise.storage "tutorial", the step, 99 when
-- done or off.
-- Set 138 ("edit the tutorial for this update and everything in it", "make the tutorial replay for
-- people who just updated the mod"): five more steps after the first deal (The Cook, his
-- supplies, a 5-minute meth cook, a plant pot and seed, watering every 5 minutes), and whoever
-- had the tutorial with an older mod ("tut_ver" below CONFIG.tut_version) gets it once more from
-- the top: steps already done go by by themselves.
-- Set 161 ("update the tutorial to include growing"): growing is four steps of its own (12 to 15):
-- put a pot down, plant the seed, water it, harvest it.
-- Set 176q ("update the tutorial to include traphouse gameplay"): step 4 now says trap houses are
-- bought in the app with their drug lab on the cooker, and three steps at the end (16 to 18): the
-- GPS route to a house of yours, its front door's lock, and the story homes' cookers. Whoever had
-- finished the tutorial gets only these three (CONFIG.tut_version 176).
-- Set 189u ("also make the tutorial include everything new"): seven steps at the end (19 to 25):
-- greeting then offering a sample, the backpack and duffel, gang turf and its wars, holding turf
-- and recruiting homies, truces and dealer tips, the other plugs, imports. They only tell: each
-- passes 45 seconds after it is shown. Whoever had finished the tutorial gets only these.
-- Set 195 ("update the tutorial to include everything"): fifteen more telling steps (26 to 40) and
-- the three gang steps (21 to 23) written anew for the gangs of sets 191 to 194: selling from your
-- car and booking, the STASH and LINE pages, cash and BuckMe, heat, stick-ups, what a death costs,
-- your name, the other cooks, workers, corners, then the gangs (their blocks, their warnings, tax,
-- finding the boss and supplying him, taking a block, payback and truces, your own blocks, the
-- dealer tip), the plugs and imports. Whoever had finished the 189 tutorial gets the gang steps
-- and the new ones only. "Weight mover" for supplying is lib\drug_turf.luau's CONFIG.gang.supply.tier.
-- Set 205 ("also update the tutorial with everything new"): five more telling steps (41 to 45) for
-- sets 196 to 205: posting up, selling to a walk-up, the undercover's arrest, who buys what, story
-- missions and the map's filter row. Step 40 (the dealer tip) says how he may give up, step 7 that
-- the phone rings. Whoever had finished the 195 tutorial gets only 40 to 45 (TUT_NEW4); whoever was
-- in the middle of the telling steps keeps their step (its place is looked up anew).
-- Set 239 ("update the tutorial to include all of the new features"): fourteen more telling steps
-- (46 to 59) where a player meets each: what is made dries or sets at the lab, standing and
-- friends' numbers, customers on tick, how risky a sale is, raids with signs, a new number, the
-- arrest's bill and case, customers locked up, border checks, named workers, corners by the hour,
-- someone undercutting you, droughts, and stretching (out of step 33, which was cut off). Words
-- with numbers the game no longer shows are gone (loyalty 0 to 10, loyalty 5), steps 2, 10, 11, 13
-- to 15 say what changed (the phone's select, the Cook from further off, nobody tells you a cook
-- is done, a plant wants water twice, the harvest hangs to dry), and every step fits the game's
-- notice (250 letters with "Tutorial n/59: "). Steps 13 to 15 move on from drug_slow's words too.
-- Whoever had finished the 205 tutorial gets the new steps and the two whose words changed most
-- (27, 30) only (TUT_NEW5); whoever was in the middle of the telling steps keeps their step.
local TUT_N = 59
local TUT_INFO_S = 45
-- Set 176t ("the cooker should be quite early in the tutorial"): the steps are shown in this order
-- (place shown -> step's own number below): the Cooker in your home right after the first ounce,
-- where it is broken down; the trap house, its route and its door after the first deal; then
-- cooking and growing. "tutorial" is saved as the place shown (tut_ver 177; older saves, kept by
-- the step's own number, are moved to its place).
local TUT_ORDER = { 1, 2, 3, 18, 5, 6, 7, 8, 4, 16, 17, 9, 10, 11, 12, 13, 14, 15,
    47, 19, 26, 41, 42, 27, 48, 49, 44, 20, 55, 28, 29, 43, 50, 51, 52, 30, 31, 53, 54, 32, 33, 46, 34, 56, 35, 57,
    21, 22, 23, 36, 37, 38, 39, 58, 40, 24, 59, 25, 45 }
local TUT_TAIL = 19     -- the first place of the steps that only tell
-- Whoever had finished the tutorial gets only the new places: the Cooker and the trap house's
-- three (storage "tut_only"); nil: every step.
local TUT_NEW = { [4] = true, [9] = true, [10] = true, [11] = true }
local TUT_NEW2 = {}     -- set 189u: every telling step
local TUT_NEW3 = {}     -- set 195: the gangs' three and the fifteen new ones
local TUT_NEW4 = {}     -- set 205: the dealer tip's step and the five new ones
local TUT_NEW5 = {}     -- set 239: the fourteen new ones, and LINE's and the stick-ups' words
for place = TUT_TAIL, TUT_N do
    local n = TUT_ORDER[place]
    TUT_NEW[place], TUT_NEW2[place] = true, true
    TUT_NEW3[place] = (n >= 26 or (n >= 21 and n <= 23)) or nil
    TUT_NEW4[place] = n >= 40 or nil
    TUT_NEW5[place] = (n >= 46 or n == 27 or n == 30) or nil
end
local TUT_ONLY = nil
local tut, tut_shown, tut_base, tut_back = -1, 0, nil, 0
local tut_at = 0      -- set 189u: the tick the step on screen came
-- set 173 ("no im not trying to do it it just pops up on my screen"): a step is said when it
-- comes (or a minute after loading), then reminded at most twice, 5 minutes apart; no longer
-- every minute for as long as it is not done. It still moves on by itself when it is done.
local tut_said = 0
local tut_replay = false
do
    local ok, v = pcall(CONFIG.sv_get, "tutorial")
    tut = ok and tonumber(v) or -1
    local ok2, ver = pcall(CONFIG.sv_get, "tut_ver")
    ver = ok2 and tonumber(ver) or 0
    local ok3, only = pcall(CONFIG.sv_get, "tut_only")
    TUT_ONLY = ok3 and (only == "1" and TUT_NEW or only == "2" and TUT_NEW2 or only == "3" and TUT_NEW3 or only == "4" and TUT_NEW4
        or only == "5" and TUT_NEW5) or nil
    if ver >= 205 and ver < CONFIG.tut_version then        -- set 239
        if tut == 99 then
            tut = TUT_TAIL
            TUT_ONLY = TUT_NEW5
            pcall(CONFIG.sv_set, "tut_only", "5")
            pcall(CONFIG.sv_set, "tutorial", tut)
        elseif tut >= TUT_TAIL and tut <= 45 then
            -- the telling steps' places as set 205 had them: the same step at its new place
            local was = { 1, 2, 3, 18, 5, 6, 7, 8, 4, 16, 17, 9, 10, 11, 12, 13, 14, 15,
                19, 26, 41, 42, 27, 44, 20, 28, 29, 43, 30, 31, 32, 33, 34, 35, 21, 22, 23, 36, 37, 38, 39, 40, 24, 25, 45 }
            tut = table.find(TUT_ORDER, was[tut]) or tut
            pcall(CONFIG.sv_set, "tutorial", tut)
        end
    end
    if ver >= 195 and ver < 205 then        -- set 205 (set 239: up to 205, the block above is for 205 on)
        if tut == 99 then
            tut = TUT_TAIL
            TUT_ONLY = TUT_NEW4
            pcall(CONFIG.sv_set, "tut_only", "4")
            pcall(CONFIG.sv_set, "tutorial", tut)
        elseif tut >= TUT_TAIL and tut <= 40 then
            -- the telling steps' places as set 195 had them: the same step at its new place
            local was = { 1, 2, 3, 18, 5, 6, 7, 8, 4, 16, 17, 9, 10, 11, 12, 13, 14, 15,
                19, 26, 27, 20, 28, 29, 30, 31, 32, 33, 34, 35, 21, 22, 23, 36, 37, 38, 39, 40, 24, 25 }
            tut = table.find(TUT_ORDER, was[tut]) or tut
            pcall(CONFIG.sv_set, "tutorial", tut)
        end
    end
    if ver >= 177 and ver < 195 and (tut == 99 or (tut >= TUT_TAIL and tut <= TUT_N)) then
        -- set 195: done with the 189 tutorial: the gang steps and the new ones only. Done with an
        -- older one, or in the middle of the telling steps (their places moved): all of those.
        local all = not (tut == 99 and ver >= 189)
        tut = TUT_TAIL
        TUT_ONLY = all and TUT_NEW2 or TUT_NEW3
        pcall(CONFIG.sv_set, "tut_only", all and "2" or "3")
        pcall(CONFIG.sv_set, "tutorial", tut)
    end
    if ver < CONFIG.tut_version and ver >= 176 and ver < 177 and tut >= 1 and tut <= TUT_N then
        if tut >= 16 then
            TUT_ONLY = TUT_NEW      -- in 176q's trap house steps: a player who had finished it
            pcall(CONFIG.sv_set, "tut_only", "1")
        end
        tut = table.find(TUT_ORDER, tut) or tut      -- set 176t: the 176 numbers to their new places
        pcall(CONFIG.sv_set, "tutorial", tut)
    end
    if ver < CONFIG.tut_version and ver >= 176 then
        pcall(CONFIG.sv_set, "tut_ver", CONFIG.tut_version)
    elseif ver < CONFIG.tut_version then
        if tut == 99 and ver >= 148 then
            tut = 4                 -- set 176t: done with the 148 tutorial: the new steps only
            TUT_ONLY = TUT_NEW
            pcall(CONFIG.sv_set, "tut_only", "1")
            pcall(CONFIG.sv_set, "tutorial", 4)
        else
            tut_replay = tut ~= -1      -- an old player: the tutorial again (a new one gets it anyway)
        end
        pcall(CONFIG.sv_set, "tut_ver", CONFIG.tut_version)
    end
end

-- The button with a controller (as a PlayStation one names it), else the key.
local function B(btn, key)
    return pad and P(btn) or key
end

local function tut_text(shown)
    -- Set 148 ("the alot of text a tutorial overhaul"): one short line a step.
    local n = TUT_ORDER[shown] or shown
    local s
    local Y, LT = B("Y", "Y"), B("hold LT on", "go up to")
    -- set 239: with lib\drug_reach.luau nobody says "Weight mover": the app says how people talk of you
    local WM = TU.RW and "once they say you move weight" or "as a Weight mover"
    if n == 1 then
        s = TU.tile and "take out your phone and open TRAP (the round plug icon). The whole mod runs from it."
            or ("take out your phone and press " .. B("Y", "O") .. " to open TRAP. The whole mod runs from it.")
    elseif n == 2 then
        s = "in TRAP, page SPOTS (" .. B("D-pad left / right", "J / L") .. "): pick \"Waypoint to the Plug\" with "
            .. B("A", "U or the phone's own select") .. "."      -- set 239: the phone's select (lib\drug_select.luau)
    elseif n == 3 then
        s = "at the Plug, " .. LT .. " him and press " .. Y .. ". Buy an ounce with your cash."
    elseif n == 4 then
        s = "trap houses: buy one in TRAP, SPOTS (the house icons on your map). Its drug lab, on the cooker inside, can cook too, and nobody else comes in."
    elseif n == 5 then
        s = Y .. " on the Cooker: \"Break down one\" turns the game's drug items into grams. Grams are what you sell; an ounce from the Plug is grams already."
    elseif n == 6 then
        s = "TRAP, ORDERS: \"Start dealing\". Customers start texting you."
    elseif n == 7 then
        s = "when a customer texts (your phone rings), accept with " .. B("A", "Y") .. "."
    elseif n == 8 then
        s = "follow the $ on your map, " .. LT .. " the customer and press " .. Y .. " to hand it over."
    elseif n == 9 then
        s = "now cooking: at your trap house's drug lab, " .. Y .. ", Cook, \"Where is the Cook?\". Follow the route."
    elseif n == 10 then
        s = "at the Cook, " .. LT .. " him and press " .. Y .. " (it works from 10 m off). Buy a Tub of Chemicals, the Lab glass, a Plant pot "
            .. "and a Weed seed. He sells even while a batch cooks."      -- set 239: drug_cook's lock_reach (set 238), set 235
    elseif n == 11 then
        s = "at your drug lab: Cook, Set up the gear, put the Lab glass down. Then Cook, Crystal. Nobody tells you when it is done: "
            .. "look after 5 minutes and collect it from the glass. It sets at the lab: Cook, \"What I have\"."      -- set 164; set 239: drug_slow
    elseif n == 12 then
        -- set 172 ("the tutorial is stuck"): steps 10 and 11 pass on any purchase and any cook, so
        -- this step can come with no Plant pot to put down (its row greyed): it says where to get one.
        s = "growing weed: no Plant pot yet? Buy one ($500) and a Weed seed ($150) from the Cook, \"Growing and cutting\". "
            .. "Then at your drug lab: Cook, Set up the gear, \"Put a plant pot here\", and put it down."
    elseif n == 13 then
        s = Y .. " on the pot's \"Plant seed\" prompt. The plant grows in about 15 minutes, also while you are away. "
            .. "The prompt says how it looks."      -- set 239
    elseif n == 14 then
        s = "when the pot's prompt says \"Water plant\", press " .. Y .. ". A plant wants water twice: when it is planted and once more "
            .. "later on. Look after it and it gives more."      -- set 239: drug_slow
    elseif n == 15 then
        s = "when the pot's prompt says \"Harvest\", press " .. Y .. ". The Weed hangs at the lab to dry for half a day: "
            .. "take it from Cook, \"What I have\". Taken wet, it is weaker."      -- set 239: drug_slow
    elseif n == 16 then
        s = "trap houses: in TRAP, SPOTS, pick a house of yours. The GPS takes you to its drug lab."
    elseif n == 17 then
        s = "at its front door, hold " .. Y .. " on the prompt to unlock it. Doors start locked, and a locked door stays shut."
    elseif n == 19 then
        s = "new customers: " .. LT .. " someone on the street and press " .. Y
            .. " on \"Offer a sample\". At a delivery the customer hands you the cash, then takes the package from your hand."
    elseif n == 20 then
        s = "carry more than an ounce and you wear a backpack; more than a pound, a duffel bag. They go when the drugs do."
    elseif n == 21 then
        s = "the gangs: the red squares on your map are their blocks, 22 of them, held by 8 gangs. Their men hang out and deal there. "
            .. "TRAP, TURF WARS lists the nearest blocks and your pull on each."
    elseif n == 22 then
        s = "sell on a gang's block without their leave and it goes: a word, then a hold-up (stand still and they take half; "
            .. "run or fight and they shoot), then guns. A punch is a fist fight, until a weapon comes out."
    elseif n == 23 then
        s = "their leave: TRAP, TURF WARS, their tax (15% of what you sell there). Or, " .. (TU.RW and "once their people buy from you" or "as a Weight mover")
            .. ", supply them: " .. LT .. " their men and press " .. Y .. ", \"Find the boss\". After a few one tells you: he goes on your map and GPS."
    elseif n == 26 then
        s = "you can sell from your car: stop beside the customer and they get in. No time for a text? "
            .. B("Hold LB + X", "H") .. " books it for later."
    elseif n == 27 then
        s = "TRAP, STASH: the grams on you; press a drug and customers stop (or start) asking for it. "
            .. "TRAP, LINE: everyone with your number and how they stand with you, from new to family."      -- set 239
    elseif n == 28 then
        s = "cash and BuckMe: the Plug and the Cook take the cash you carry, and your wallet holds $20,000 (the rest comes as you make room). "
            .. "What you buy in TRAP is paid from BuckMe."
    elseif n == 29 then
        s = "heat (in TRAP) rises with every sale, faster on the same corner. Hot dealers meet undercover police, searches and raids. "
            .. "Stop dealing and it cools faster, or TRAP, ORDERS, \"Lawyer clears heat\" ($15,000)."
    elseif n == 30 then
        s = "some customers pull a gun, and some drop-offs are a gang's set-up: they take everything. Kill them and walk up to the body "
            .. "for your drugs. Regulars never rob you."      -- set 239
    elseif n == 31 then
        s = "killed or arrested: the drugs on you are gone. What is in a drug lab stays: " .. Y
            .. " on your drug lab, \"Stash in the drug lab\"."
    elseif n == 32 then
        s = "your name grows with the money you earn: Ounce dealer at $2,500, Weight mover at $25,000, Kingpin at $150,000. "
            .. "Each brings bigger orders and unlocks more. TRAP, ORDERS shows where you stand."
        s = TU.RW and TU.RW.tut or s        -- set 237
    elseif n == 33 then
        s = "more to cook at a drug lab: MDMA and Percocets at the Pill press, Acid at the Lab glass, Crack at the Crack pot, "
            .. "Purple Drank and THC Vapes at the lab. \"More to make\": Shrooms, Steroids. The Cook sells the gear."      -- set 239: stretching is step 46
    elseif n == 34 then
        s = WM .. ": hire cooks and a grower at a drug lab (TRAP, SPOTS). They work while you are out, restocks paid from BuckMe. "
            .. LT .. " one and press " .. Y .. ", \"Collect\". A grow room ($100,000) holds 12 pots."
    elseif n == 35 then
        s = WM .. ": TRAP, TURF WARS, \"Hire a corner here\" ($15,000) where you stand. Give the crew drugs: they sell and keep 30%. "
            .. LT .. " one of them and press " .. Y .. " to collect, or to hire him as a bodyguard."
    elseif n == 36 then
        s = "at the boss: " .. LT .. " him and press " .. Y .. ", \"Talk business\". He orders ounces at 65% of the street price. "
            .. "Carry them to his men on any block of theirs, on foot, within 2 game days: you sell there free for 3 days."
    elseif n == 37 then
        s = "taking a block: your pull grows with each sale you and your corner crews make there without their leave. At 100% it is yours, "
            .. "no shot fired. Or put 5 of their men down: a war, 30 down and it is yours, with heat and payback."
    elseif n == 38 then
        s = "payback: an angry gang robs your corners and trap house stashes, and pushes back onto blocks you took. "
            .. "TRAP, TURF WARS: a truce ($10,000 from BuckMe) buys 2 game days of peace."
    elseif n == 39 then
        s = "your own blocks: what you sell there pays 20% more, your corner crews' sales 25% more. Your men hang out on them: "
            .. LT .. " one and press " .. Y .. ", \"Recruit him, free\", for a homie at your side."
    elseif n == 40 then
        s = "TRAP, ORDERS, \"Buy a tip on a dealer\" ($2,000 from BuckMe) marks a rival dealer on your map. "
            .. "He has up to 2 men, or none. Rob him at gunpoint (most give up), or kill him and loot the body: "
            .. "it grows your pull on his gang's blocks too."
    elseif n == 41 then
        s = "TRAP, ORDERS, \"Post up\": customers walk up to you for an ounce or less, one every few seconds, "
            .. "twice as often near a corner of yours. Walk around as you like. Bigger orders still text for delivery."
    elseif n == 42 then
        s = "a walk-up stops beside you: " .. LT .. " them and press " .. Y .. " to sell. Some pull a gun, "
            .. "and the hotter you are the more of them are undercover police, with no warning."
    elseif n == 43 then
        s = "sell to an undercover and the drugs are gone: the officer tries to arrest you, "
            .. "with one star at first and more if you get away. Run, or put him down and loot him to take your drugs back."
    elseif n == 44 then
        s = "who buys what: vagrants, junkies and tweakers want Crack and Crystal; gang members Cocaine, Purple Drank and Percocets; "
            .. "suits Cocaine; hippies and skaters Weed, Shrooms and Acid; ravers MDMA; bodybuilders Steroids."
    elseif n == 45 then
        s = "during a story mission every order is called off and the gangs' payback waits. "
            .. "On the pause map, the \"Vice Hustling\" filter shows or hides the mod's markers."
    elseif n == 24 then
        s = "more plugs sell cheaper. Deliveries bring rumours (a \"Plug rumour\" marker), or TRAP, SPOTS, "
            .. "\"Buy a plug tip\" ($5,000). Walk up to him and he is yours to buy from."
    elseif n == 25 then
        s = "once you know the Cartel Man: TRAP, ORDERS, import kilos by sea. Pick them up at the port: "
            .. "an ambush or the police may be waiting."
    -- Set 239: the new telling steps (46 to 59), each where TUT_ORDER puts it.
    elseif n == 46 then
        s = "\"Stretch your product\" (at a Cooker or a drug lab) cuts Cocaine, Crack, Crystal, MDMA and lean: more to sell, "
            .. "but customers notice and buy less. \"How pure is what I carry\" tells you."
    elseif n == 47 then
        s = "what you cook or harvest is not ready at once: it dries or sets at that drug lab, also while you are away. "
            .. "Cook, \"What I have\" shows how it looks. Taken early, it is weaker. A worker there tells you when it is ready."
    elseif n == 48 then
        s = "regulars text short, come back and never rob you. Ignore their texts and they cool off, then go. "
            .. "A regular may give a friend your number: a friend vouched for is safer than a stranger."
    elseif n == 49 then
        s = "now and then a regular has no cash at the hand-over and asks to owe you. Press " .. Y .. " again to let him, "
            .. "or cancel and he walks. TRAP, LINE, \"Owes you\": who owes. Most pay, some go quiet."
    elseif n == 50 then
        s = "who, where and when you sell matters. A stranger or a new number asking for weight is a risk, the same spot every time "
            .. "draws eyes, daylight brings police, night brings stick-ups. Regulars warn you."
    elseif n == 51 then
        s = "raids come with no countdown. Your people warn you: a car outside, someone asking questions, then the Plug says cool it. "
            .. "Cool your heat, get the work out, give the workers a break, stay away."
    elseif n == 52 then
        s = "police on to you (HOT)? TRAP, LINE, \"Drop this number\" gets you a new phone and cools you down. "
            .. "Regulars find the new number over a day; people who barely know you never do."
    elseif n == 53 then
        s = "arrested with drugs on you: the lawyer sends his bill (TRAP, ORDERS, \"Lawyer's bill, pay some\") and a case stays open "
            .. "a few days, keeping your heat up. The Plug may offer a re-up on credit."
    elseif n == 54 then
        s = "customers get locked up too, and someone tells you. One you did wrong may talk, and the heat finds you later. "
            .. "When he is out, his text starts \"I'm out.\""
    elseif n == 55 then
        s = "the toll zones on the motorways have police checks. The more you carry and the hotter you are, the likelier they wave you "
            .. "over. Stop and you are searched: carrying, you lose it. Drive on: stars and heat."
    elseif n == 56 then
        s = "your workers have names. Work them too many days and they get tired and sloppy; pay late from BuckMe and they help themselves. "
            .. "Cook, Workers: \"Give the workers a break\". Locked up: a lawyer, or replace him."
    elseif n == 57 then
        s = "corners are dead at dawn and busy into the night. Come by your crews and keep them stocked, or the count comes up short. "
            .. "Cut product moves slower there and drives buyers off."
    elseif n == 58 then
        s = "regulars in one part of town go quiet? Someone sells cheaper there; another regular names him. Push him off (gun away, "
            .. "lock on), rob him, out-sell him or put a crew on that block. TRAP, TURF WARS: how far he is."
    elseif n == 59 then
        s = "now and then a drug runs dry for a few days. A regular warns you a day ahead. One plug has none, the rest hold less, "
            .. "and customers want it more and pay more. Stock up when you hear."
    elseif n == 18 then
        -- set 176s ("updat the tutorial to include all of this"): how a Cooker comes, and moving it
        s = "go home and walk into the kitchen (like Boobie's apartment): a Cooker appears there, to break your drugs down. "
            .. "Off the hob? Stand at the hob, " .. Y .. " on it, \"Move this Cooker to where you stand\"."
    else
        return TU.RW and TU.RW.tut_end or "Tutorial done. Earn $2,500 to reach Ounce dealer: every level unlocks more (TRAP, ORDERS shows your level)."
    end
    return "Tutorial " .. shown .. "/" .. TUT_N .. ": " .. s
end

-- A tutorial tip goes in line with the mod's messages; an older one still waiting is dropped.
local function tut_say(text)
    for i = line_n, 1, -1 do
        if string.sub(line[i], 1, 9) == "Tutorial " then
            table.remove(line, i)
            line_n -= 1
        end
    end
    if line_n == 6 then
        table.remove(line, 1)
        line_n -= 1
    end
    line_n += 1
    line[line_n] = text
end

-- A new step is saved and its tip goes up at once (after the tip on screen has had 3 seconds).
-- FORK CHANGE: only while the app is open (it kept prompting a player who had not opened it). A step that comes
-- while it is closed waits, unsaid, for the next time it is opened.
local function tut_go(n)
    tut, tut_back, tut_shown, tut_said = n, 0, tick, if TU.app == 1 then 1 else 0
    tut_at = tick
    pcall(CONFIG.sv_set, "tutorial", n)
    vise.log(TAG .. "tutorial: step " .. n)
    if n <= TUT_N + 1 and TU.app == 1 then
        tut_say(tut_text(n))
    end
end

local function tut_done(shown)
    local n = TUT_ORDER[shown] or shown
    local any = false
    for i = 1, #grams do
        any = any or grams[i] > 0
    end
    if n == 1 then
        return TU.app == 1
    elseif n == 2 then
        return TU.route or plug_near or any
    elseif n == 3 then
        return any      -- FORK CHANGE: was also done with any drug item in your pockets (TU.oz)
    elseif n == 4 then
        return TN.trap
    elseif n == 5 then
        return any
    elseif n == 6 then
        return dealing or TU.sales > tut_base
    elseif n == 7 then
        return job_on or busy or TU.sales > tut_base
    elseif n == 8 then
        return TU.sales > tut_base
    elseif n == 9 then
        return TN.cook or TN.bought or TN.cooking
    elseif n == 10 then
        return TN.bought or TN.cooking
    elseif n == 11 then
        return TN.cooking
    elseif n == 12 then
        return TN.potdown
    elseif n == 13 then
        return TN.planted
    elseif n == 14 then
        return TN.watered
    elseif n == 15 then
        return TN.harvest
    elseif n == 16 then
        return TN.troute
    elseif n == 17 then
        return TN.door
    elseif n >= 19 then
        return shown == tut and tut_said >= 1 and tick - tut_at >= TUT_INFO_S * TPS      -- set 189u: they only tell
    end
    return TN.cooker or TU.kit > 0
end

local function tutorial()
    if not TU.d or tick < 600 then
        return       -- not before the other scripts have said where you stand
    end
    if TU.cmd or (tut_replay and CONFIG.tutorial) then
        local asked = TU.cmd
        if not asked then
            vise.log(TAG .. "tutorial: the mod was updated, it plays again from the top")
        end
        TU.cmd, tut_replay = false, false
        if asked and tut >= 1 and tut <= TUT_N then
            tut_go(99)
            tut_say("Tutorial off. To see it again: the app's SPOTS page, \"Tutorial on / off\".")
        else
            tut_base = TU.sales
            for k in TN do
                TN[k] = false
            end
            TUT_ONLY = nil      -- set 176t: from the top, every step
            pcall(CONFIG.sv_set, "tut_only", "0")
            tut_go(1)
        end
        return
    end
    if tut_base == nil then
        tut_base = TU.sales
    end
    if tut == -1 then
        tut_go((CONFIG.tutorial and TU.sales == 0 and earned == 0) and 1 or 99)
    end
    if tut < 1 or tut > TUT_N then
        return
    end
    local n = tut
    while n <= TUT_N and (tut_done(n) or (TUT_ONLY ~= nil and not TUT_ONLY[n])) do
        n += 1
    end
    -- An order dropped, or dealing switched off: a step back, after a few seconds of it.
    if n == tut and ((n == 7 and not dealing) or (n == 8 and not (job_on or busy))) then
        tut_back += 1
        if tut_back >= 8 then
            n -= 1
        end
    elseif n == tut then
        tut_back = 0
    end
    if n > TUT_N then
        TUT_ONLY = nil
        pcall(CONFIG.sv_set, "tut_only", "0")
        tut_go(TUT_N + 1)
        tut = 99
        pcall(CONFIG.sv_set, "tutorial", 99)
        return
    elseif n ~= tut then
        tut_go(n)
    end
    -- FORK CHANGE: said once each time the app is opened, no reminders (was: a minute after loading, then twice more)
    if TU.app ~= 1 then
        TU.told = false
        for i = line_n, 1, -1 do -- a tip still waiting when the app closes is dropped
            if string.sub(line[i], 1, 9) == "Tutorial " and string.find(line[i], "^Tutorial %d") then
                table.remove(line, i)
                line_n -= 1
            end
        end
    elseif tut_said == 0 or not TU.told then
        if tut_said == 0 then
            tut_at = tick      -- set 189u: an info step's 45 s count from when it is first said
        end
        if tut_said == 0 or tick - tut_shown >= 20 then
            tut_say(tut_text(tut))
        end
        TU.told, tut_shown, tut_said = true, tick, tut_said + 1
    end
end

vise.on_tick(function()
    CONFIG.sv_step()      -- set 220: one waiting save a tick
    tick += 1
    pcall(tags_step)
    if CONFIG.BOX then
        CONFIG.BOX.step(1 / TPS, pad)
    end
    -- Say this file is here, where the menu goes and how big it is to be ("ask|x|y|scale");
    -- at first, also ask for everything.
    if tick % 60 == 1 then
        local word = tick < 200 and "ask|" or "here|"
        pcall(vise.events.emit, "drug_ui", word .. CONFIG.x .. "|" .. math.floor(CONFIG.y + TOP * S) .. "|" .. S)
        if tick < 200 then
            pcall(vise.events.emit, "drug_stash_ask", "")
        end
    end
    local changed = news
    for i = 1, toast_n do
        toast_left[i] -= 1
    end
    if toast_n > 0 and toast_left[1] <= 0 then
        drop_toast()
    end
    -- A menu that stopped saying it is open has gone.
    if menu_h > 0 and tick - menu_tick > 120 then
        menu_h, changed = 0, true
    end
    if news then
        read_notes()
    end
    if tick % 20 == 0 then
        tutorial()
    end
    -- The game's notices: whether they are there (asked now and then), the text, the messages.
    if G ~= nil and misses < 3 and tick % 300 == 2 then
        local ok, there = pcall(G.available)
        native = ok and there == true
    elseif G ~= nil and misses >= 3 and tick % 900 == 2 then
        local ok, there = pcall(G.available)      -- they were gone: one more try now and then
        if ok and there == true then
            native, misses = true, 2
        end
    end
    ask_step()
    if CONFIG.BOX == nil and offer_on and not o_card and (not OBJ.quiet or ASK.bad >= 3) and native and tick % 60 == 7 then
        said = ""      -- the game gave no card for this text: asked again
        changed = true
    end
    if changed then
        text_in()
        war_in()
    elseif war_text ~= nil and CONFIG.BOX then      -- FORK CHANGE: at once
        war_in()
    end
    war_step()
    if OBJ.ch ~= nil then
        answer()
    end
    if TU.SAY then      -- FORK CHANGE
        TU.SAY.step(1 / TPS, native or CONFIG.BOX ~= nil)
    end
    if line_n > 0 or tip_id ~= nil then
        tips()
    end
    if changed then
        rebuild()
    end
    if time_note ~= nil then
        clock()
    end
    if tick % 10 == 3 or changed then
        objective()
    end
end)
