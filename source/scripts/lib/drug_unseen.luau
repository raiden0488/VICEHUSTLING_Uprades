-- FORK ADDITION (not in sylvester's VICEHUSTLING): may a customer appear at this place?
-- ok(x, y, z, call): off the road, and out of your sight as the camera looks now: well outside
-- the picture, or behind a wall. When the game will not say, the place counts as seen.
-- Used by drug_orders.luau for the customers who walk up while you are posted up. The tests
-- are the street deals' own (lib\drug_turf.luau, FORK CHANGE).

local N = vise.native.call
local DL = {}
function DL.off_road(x, y, z)
	for _, o in { { 0, 0 }, { 3.5, 0 }, { -3.5, 0 }, { 0, 3.5 }, { 0, -3.5 } } do
		local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x + o[1], y + o[2], z)
		if ok and road == true then
			return false
		end
	end
	return true
end
-- FORK CHANGE: a wall between the camera and this point? The map only: not cars or people.
DL.hit, DL.v1, DL.v2, DL.ent = buffer.create(8), buffer.create(32), buffer.create(32), buffer.create(32)
function DL.walled(cx, cy, cz, x, y, z)
	local ok, id = pcall(N, "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,u32,h,u32->i32",
		cx, cy, cz, x, y, z, 1, string.rep("\0", 16), 0)
	if not ok or type(id) ~= "number" or id == 0 then
		return false
	end
	buffer.writei32(DL.hit, 0, 0)
	local ok2, st = pcall(N, "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, DL.hit, DL.v1, DL.v2, DL.ent, false)
	return ok2 and st == 2 and buffer.readi32(DL.hit, 0) ~= 0
end
-- FORK CHANGE: out of your sight: well outside the picture, or behind a wall. Not known: taken as seen.
function DL.unseen(x, y, z)
	local ok, cx, cy, cz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
	local ok2, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if not (ok and ok2 and type(cx) == "number" and type(cy) == "number" and type(cz) == "number" and type(rz) == "number") then
		return false
	end
	if math.abs(rz) > 6.4 then
		rz = math.rad(rz)
	end
	local dx, dy = x - cx, y - cy
	local d = math.sqrt(dx * dx + dy * dy)
	if d > 1 and (dx * -math.sin(rz) + dy * math.cos(rz)) / d < 0.26 then      -- more than 75 degrees off to the side
		return true
	end
	return DL.walled(cx, cy, cz, x, y, z + 0.6) and DL.walled(cx, cy, cz, x, y, z + 1.8)
end

return { ok = function(x, y, z, call)
	N = call or N
	return DL.off_road(x, y, z) and DL.unseen(x, y, z)
end, walled = function(ax, ay, az, bx, by, bz, call)
	N = call or N
	return DL.walled(ax, ay, az, bx, by, bz)
end }
