-- VICEHUSTLING, script set 119: a gang's people on the street in that gang's turf (VISE 0.5.0).
--
-- While you stand in a gang's turf (drug_turf says which: "drug_zone"), some of the ordinary
-- people the game puts on the street there come out as that gang's members. Only the game's
-- own street people are touched (STREET below): never animals, police, shop staff, story
-- people, or anyone a mod makes. Nothing is changed during a mission.
--
-- This changes what the game spawns, so it guards itself: if the game closes CONFIG.strikes
-- times while this was at work, it stays off and says so in vise.log (delete
-- scripts\.data\drug_streets.json, or set strikes higher, to have it try again).

local CONFIG = {
	enabled = true,
	-- how many of the street's people are the gang's. Set 189z22 ("make gang turf fully populated
	-- with gang members"): eight in ten (it was three)
	chance = 0.8,
	strikes = 2,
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

local TAG = "drug_streets: "
-- The game's street people (Leonida civilians, tourists, athletic and eccentric locals,
-- rednecks, criminals, bodybuilders), 16 hex digits a model.
local STREET_HEX =
	"041159a5e65ed72e042b52bf761bde7f04c5945fedaf50e7063e0e008cdc82ee07c05fb89745cb040a920df5068ce13e"
	.. "0abf9989288b26df0b2a5cf2b5c3d28e0c336006df2628f40c612b03bf8bde400ee8568717e7e3a50f9f20c953db4444"
	.. "121f5c184679ade113c00a129419acf313ccf5fa3ef5168c13e8dcbc2a53d69014025792e77e3cf017c4637645176c69"
	.. "1855814ddc316d7318d8649a7495b19718d8bbd5cd2ebeb319ab005266e2842c1a3f9b3a2c2f3a521b71c0464b576133"
	.. "1c257bbfd92399601daa0fb76a94fc2c1e9cbbaccb64351f1ec70c8625d4561b1f17fbdc7d53dfc82150be95d2792715"
	.. "2297eebb05b27d9826c09d3dbe732a9c26fc822c3a02684628dc466579c3a44e28e6911aa3ebbd5f2a46c0f1601b77e7"
	.. "2aa8005a9fd806242ae01ab3bd5917742b0598ee711cd2802bca866ce8670f3e2c5973b6e4bb3bc72c78f1c4056ee13e"
	.. "2edce3b2640c2e2d2f494440329fbce430847711cf65fec731020195d1e1224431872da4cdcd6c0c3276f5c8fe1c1571"
	.. "32edcfd0174003e833306c8f7a86f8f43433b26537a1cd3034f5b06dcd0200dc37d9ca1e29b9ea0a3813024236a7df99"
	.. "3a9c1902f8268b093aadd74d44fc12c03aef4a8a549007713b629271b16a085e3bb7cae8b80323bc3c706cfc47f8c451"
	.. "3cbfce2ad8d44d7a3d4b2fc9141785f83d8116729b9ec11d3e2b31c15c7bd04d3e8ca6d9ad8195cb3faefa8bbdf70ff1"
	.. "404b3317da36db874059bdcfe769db6941273a67d585748741888b07bd8b303141d248d4ac22ccba41e316b4ba5c867b"
	.. "42b4931cbe72b2e34359801fb541fca3444a3c58ad0f621e44d092d60fe987b54693ec1a4f1dea29483635ccc1296f3e"
	.. "4acfecfa3cf153a24ad5bcb51f5cb2324bbf1503f06488fc4c079bc4a2674baf4c3bd10dfff60fa74e46d678eeee7c6b"
	.. "4e5718c6c3fd5f0a4e947d8f37c72613508fb07af4a65df1510733e72a256429512a51f5fd0d837c52abbc864b89fd88"
	.. "542f18b85d3d83ee54f0eec696d2072b567a4c8dc191462d571cb5ec54825ba357703b892e19bfb757e4f75d5a2b348a"
	.. "592affd763c04be05937dfeb3631fab45a0497ec33ab85345aca211f33d16bfc5bc5334be8395bd45bc796e8b41141bf"
	.. "5d4c75e3a4f643665e5e9b0d7f28eac65e71aa00c46d87705fa4da0613ec4b945fd43364630b2b4062323a6816d4dbc0"
	.. "638a89a1f420648d63919a1b79ac509463a2cef9521d27ba645a3b4d3e92a13a652ba72a355cf8ff65a0119e29fdfd3d"
	.. "661a40406d56ad27667ac671eed6c152685a7bc525c8b5a66a70d138131cb9536a80c4af983807866b4658beb7b0c58e"
	.. "6b84f96f9ea20eab6de15b100c56bf746de7657e99fe7b116df1310d743ef2aa702d0b73c40fb1337059b405e39238c3"
	.. "70831d2253db2ca9710955afaa454943727e1c14c82878a372e5748e3c59fcc672edce019bf2582f73f438fd2abf94b5"
	.. "7745fe6aa9b161a9781360111f14c4147834b50d7ff3a5d5787f728a096f42237993ed5ca89785297aadca0701e01e3c"
	.. "7c0f1fa24bc1b66a7ff7023d7d4526d2811ce08f26a79f3383ff5a8681ae02e488cab7c4d35409ae88d6fa86fc219bdf"
	.. "8b01c97d337a33a08bc9cd70406e92b48bd726dc6b5e37dc90df87a8d94de4bf91334e6cfc9140cf914af8e9b6fecce3"
	.. "917ded854616c69e9225e8c47d8b20ff92e60c8d7153dae39422fb1d88e2a39a94af382998d663c997b7f23250c42101"
	.. "9849708444bd737399639db7e96597f099ea21c3b0be28449a4a633a0c2327f89db220e22d48bf059e2ceff779e0a57c"
	.. "9e64b8bef9416991a0bcaba2ec5aa9cda2257c8107f48400a254064956bba3aba3548fcf514af533a47de0e40ee068b9"
	.. "a5efaa07bc89f857a70452c925baa5d9a734059cd72503f9a7b3c88937c4ff93a7b8976c35d998b8a8822ae97cdf6e88"
	.. "a93c2854e630f77baa79f347a9714369aaa28bdb00fffd18aad43d8df26b46e4ab10e1b5a2c138c2ac9a0a25b567aab7"
	.. "ad10aae9da5f8ebeb12caa4501208af0b25c46f675327090b2c35d9b5484d598b90bbe4b62d85b92b91ae03110098c9e"
	.. "ba0d6adb776db4e3bbf66301592a7e7bbda922ea28c10a17be87b459db325423bf7ae364541b5534c0234446bb032630"
	.. "c1f0717847f9bd35c23397a555c7f2c3c4fd3a3fe2340528c5774f460c397141c6ed32e34fa2199ec92f3bf3e3366b87"
	.. "ccfe2fb51d21cd7fcfeb96b30b150631d18310e50a2f4d74d226cb5808926da9d29fc74c66d40506d39c1d240797acb9"
	.. "d610b36a27c02818d80e285d1861b2dad9db513ddd8d9fabda1d25c1a272fafadc10e5be052cbba1dc7b96063b7de949"
	.. "dcf993d2b91ee19ddd40ef96d60beda7de1d6597d063f900dfde93eee8cd92bfdff13643c9357a31e1cdd04de0213000"
	.. "e3430bda152789c3e3a0f6a3a5986648e431f192b66be61be51238ad71b86cace5c46bab542bb8bde71f9664820d1c17"
	.. "e913ef7dc1e531baea66f824b4344f3cea9d25b328b704a2eb88a59c0549b401ed75b3ee5342637feff0471ecd97c00e"
	.. "f17a9b5a610b5cb7f19245e02fb5d354f383e91505db5484f39d3b1f29bbfc0df3fe56b5cbc3e30ff469f100a0c99134"
	.. "f5c24662824e1265f6e82abd22d81ef5f77b6cc7a5031c40f826778f2fb1f553f99e6b8a815b692ffb806f134509460b"
	.. "fc717f8d60eff427"
local STREET = {}
for h in string.gmatch(STREET_HEX, "%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x") do
	STREET[h] = true
end

local zone = nil          -- { name, models } while you stand in a gang's turf
local token = nil         -- the filter's number while it is in
local off, mission = false, false
local seen, swapped, shown = 0, 0, 0
local tick, said = 0, ""

local function say(text)
	if text ~= said then
		said = text
		vise.log(TAG .. text)
	end
end

local function store(key, value)
	pcall(CONFIG.sv_set, key, value)
end
local function stored(key)
	local ok, v = pcall(CONFIG.sv_get, key)
	return ok and v or nil
end

-- "0x00AB..", "00ab.." : 16 lower-case hex digits.
local function norm(model)
	local s = string.lower(tostring(model))
	if string.sub(s, 1, 2) == "0x" then
		s = string.sub(s, 3)
	end
	if #s < 16 then
		s = string.rep("0", 16 - #s) .. s
	end
	return s
end

-- The game asks before it makes a ped: nil leaves it as it is.
local function filter(req)
	if zone == nil or mission or type(req) ~= "table" or req.kind ~= "ped" or req.source ~= "game_hook" then
		return nil
	end
	seen += 1
	local h = norm(req.original_model or req.model)
	if shown < 3 then      -- the first few, as the game names them (for checking the list above)
		shown += 1
		vise.log(TAG .. "the game makes " .. tostring(req.original_model) .. (STREET[h] and " (a street model)" or ""))
	end
	if not STREET[h] or math.random() >= CONFIG.chance then
		return nil
	end
	swapped += 1
	return { action = "replace", model = "0x" .. zone.models[math.random(#zone.models)] }
end

local function leave(why)
	if token ~= nil then
		pcall(vise.spawn.remove, token)
		token = nil
		store("armed", "0")
		store("strikes", "0")      -- it worked and was taken out cleanly
		vise.log(TAG .. why .. ": the street is the game's again (" .. swapped .. " of " .. seen .. " people were the gang's)")
	end
end

pcall(vise.events.on, "drug_zone", function(text)
	local name, list = string.match(tostring(text), "^([^|]+)|(.+)$")
	local models = {}
	for m in string.gmatch(list or "", "%x+") do
		table.insert(models, m)
	end
	if name ~= nil and #models > 0 then
		if zone == nil or zone.name ~= name then
			zone = { name = name, models = models }
		end
	else
		zone = nil
	end
end)

-- A game that closed while this was at work counts against it.
if stored("armed") == "1" then
	local n = (tonumber(stored("strikes")) or 0) + 1
	store("strikes", tostring(n))
	store("armed", "0")
	vise.log(TAG .. "the game closed while this was at work (" .. n .. " of " .. CONFIG.strikes .. ")")
end
if (tonumber(stored("strikes")) or 0) >= CONFIG.strikes then
	off = true
	vise.log(TAG .. "switched off: the game closed " .. CONFIG.strikes .. " times while it changed who is on the street")
end

vise.on_tick(function()
	CONFIG.sv_step()      -- set 220: one waiting save a tick
	if not CONFIG.enabled or off then
		return
	end
	tick += 1
	if tick % 30 ~= 0 then
		return
	end
	local sp = vise.spawn
	if type(sp) ~= "table" or type(sp.on_ped) ~= "function" or type(sp.remove) ~= "function" then
		off = true
		say("this VISE cannot change who is on the street (0.5.0 can)")
		return
	end
	local ok, here = pcall(sp.available)
	if not (ok and here) then
		say("the game's spawning cannot be reached: gang turf has the game's own people")
		return
	end
	-- no swaps in a mission (where VISE can tell)
	local g = vise.gameui
	if type(g) == "table" and type(g.mission_flag) == "function" then
		local done, flag = pcall(g.mission_flag)
		mission = done and flag == true
	end
	if zone ~= nil and not mission and token == nil then
		local done, t, why = pcall(sp.on_ped, filter)
		if done and type(t) == "number" then
			token, seen, swapped = t, 0, 0
			store("armed", "1")
			say("you are in " .. zone.name .. " turf: some of the street's people are theirs")
			said = ""
		else
			say("the game refused the street rule: " .. tostring(done and why or t))
		end
	elseif token ~= nil and (zone == nil or mission) then
		leave(mission and "a mission" or "out of gang turf")
	end
end)

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function()
		if token ~= nil then
			pcall(vise.spawn.remove, token)
			token = nil
		end
		store("armed", "0")
	end)
end

vise.log(TAG .. "loaded: " .. (off and "off" or "on"))
