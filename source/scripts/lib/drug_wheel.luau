-- drug_wheel: the mod's "Sample" in the game's own item wheel (script set 233, "Drugs or a sample
-- as real items in the game's wheel"). Required by drug_orders.luau.
--
-- VISE 0.9.1's vise.item.register_wheel_item copies one row of the game's wheel lists (the
-- camera's, weaponspec_tool_camera_default, unless a template is named) under an id and a name of
-- ours. That is all the interface does:
--   * it has no "picked" callback: this module watches what you hold instead
--     (WEAPON::GET_CURRENT_PED_WEAPON, cells as the helper plugin calls it: ped, out, 0, false);
--   * a row cannot be taken out, hidden or renamed: it stays until the game closes. The same id
--     again is the same row, so a reload of the script leaves no second one;
--   * it gives nobody the item: whether the wheel shows a row you were never given is the game's.
-- Without vise.item (VISE before 0.9.1), while the game's lists cannot be read, or when the game
-- refuses the row, step() answers false and nothing else happens: samples by locking on, as before.
--
-- A pick is one change INTO the Sample from something else you were known to hold. After one
-- that made an offer (the caller says so: used), nothing counts until you have held something
-- else again AND `cool` ticks have gone by; one that did nothing starts no wait.
-- The game answering false is "nothing known": never a pick, and what was known before stays.
-- The game putting the Sample away and drawing it again by itself is left out where it can be
-- told: the Sample comes back within `soon` ticks of a look at which you sat in a vehicle or the
-- caller said `busy` (a hand-over under way, a faded screen, no player), and your hand was only
-- ever empty meanwhile (a real other item there means you chose in the wheel). What cannot be
-- told: a re-draw on foot for a reason not seen here (a cutscene, a fall, a swim), after `cool`;
-- and a pick of your own within `soon` of getting out, which is taken for the game's (pick again).
--
--   local W = require("drug_wheel")({ call = N, log = vise.log, item = vise.item, row = CONFIG.wheel,
--       valid = vise.native.handle_valid, cool = <ticks>, soon = <ticks> })
--   W.step(tick, busy)    a few times a second: true at the look the Sample was picked
--   W.used(tick)          that pick made an offer: the wait starts
return function(api)
	local N, log, item = api.call, api.log, api.item
	local row = type(api.row) == "table" and api.row or {}
	local valid = type(api.valid) == "function" and api.valid or function() return true end
	local cool, soon = tonumber(api.cool) or 0, tonumber(api.soon) or 0
	local TAG = "drug_orders: wheel: "
	local ID = vise.joaat("weaponspec_vicehustling_sample")     -- a name of the mod's own: the game need not know it
	local BARE = vise.joaat("weaponspec_unarmed_default")       -- 5595784f: nothing in the hand (the helper plugin's HASH_UNARMED)
	local W = { id = ID }
	-- "wait": the lists cannot be read yet; "on": the row is there; "off": for this session, never
	local state, looks, told, bad, trace = "wait", 0, false, 0, tonumber(row.trace) or 0
	local out = buffer.create(16)      -- where the game writes what you hold
	-- last: what you were last known to hold (nil: nothing known yet). Since the Sample was last
	-- known in your hand: other = a real other item was; t_auto = the last look in a vehicle or busy.
	local last, other, t_auto, t_pick, seen, said = nil, false, nil, nil, nil, {}

	local function off(why)
		state = "off"
		log(TAG .. "no Sample in the wheel (" .. tostring(why) .. "): samples by lock-on only")
	end
	if type(item) ~= "table" or type(item.register_wheel_item) ~= "function" or type(item.is_available) ~= "function" then
		off("this VISE has no wheel items")
	end

	local function make()
		local ok, ready = pcall(item.is_available)
		if not ok then
			return off(ready)
		elseif ready ~= true then
			if not told then
				told = true
				log(TAG .. "the game's wheel lists cannot be read yet: samples by lock-on only until they can")
			end
			return
		end
		local there = false
		if type(item.is_registered) == "function" then
			local okr, r = pcall(item.is_registered, ID)
			there = okr and r == true
		end
		if not there then
			local opts = { item_id = ID, name = type(row.name) == "string" and row.name or "Sample" }
			opts.template_id, opts.icon_hash, opts.model_hash = row.template, row.icon, row.model
			local okm, done, status = pcall(item.register_wheel_item, opts)
			if not (okm and done == true) then
				return off(okm and status or done)
			end
		end
		state = "on"
		log(TAG .. string.format("Sample is in the game's wheel lists (item %08x%s)", ID, there and ", already there" or ""))
	end

	local function once(key, text)
		if not said[key] then
			said[key] = true
			log(TAG .. text)
		end
	end

	function W.step(tick, busy)
		if state == "off" then
			return false
		elseif state == "wait" then
			looks += 1
			if looks % 20 == 1 then     -- (a look in twenty: about every five seconds)
				make()
			end
			return false
		end
		local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if not okm or type(me) ~= "string" or not valid(me) then
			return false
		end
		buffer.writeu32(out, 0, 0)
		local ok, known = pcall(N, "WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", me, out, 0, false)
		if not ok then
			bad += 1
			if bad >= 3 then
				off("what you hold cannot be read: " .. tostring(known))
			end
			return false
		end
		local now = buffer.readu32(out, 0)
		known = known == true
		local mark = known and now or -1 - now
		if trace > 0 and seen ~= nil and seen ~= mark then
			trace -= 1
			log(TAG .. string.format("in your hand now %08x%s", now, known and "" or " (the game answered false)"))
		end
		seen = mark
		if not known and (now == 0 or now == ID) then
			return false        -- nothing known (false, and nothing or the Sample written): what was known stays
		end
		if now ~= ID then       -- something else (a value a false answer wrote itself still says so)
			local okc, in_car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false)
			if busy == true or (okc and in_car == true) then
				t_auto = tick
			end
			other = other or (now ~= BARE and now ~= 0)
			last = now
			return false
		end
		local hit = false
		if last ~= nil and last ~= ID then      -- a change into the Sample
			if t_pick ~= nil and tick < t_pick + cool then
				once("cool", "the Sample is in your hand again soon after a pick: no offer")
			elseif not other and t_auto ~= nil and tick < t_auto + soon then
				once("auto", "the Sample is back in your hand after a ride, a hand-over or a faded screen: the game's doing, no offer")
			else
				hit = true
				once("pick", "Sample picked in the wheel")
			end
		end
		last, other, t_auto = ID, false, nil
		return hit
	end

	function W.used(tick)
		t_pick = tick
	end

	function W.state()
		return state
	end

	return W
end
