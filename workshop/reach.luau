-- can every thing be reached and pointed at from somewhere you can walk to? Also every other place a small thing may lie
local M = require("./mock") M.start() local E, L, P = M.E, M.L, M.E.P
M.Story.begin({ step = "c2_exam", p = { 11, -3, 0 } })
for _, d in E.doors do d.open, d.want = 1, 1 end
E.solidOff[L.GURNEY] = true
local g = 0.2
local seen, q, pts = {}, { { 55, -15 }, { -283, 166 } }, {}
for _, c in q do seen[c[1] .. "," .. c[2]] = true end
while #q > 0 do local c = table.remove(q) table.insert(pts, c) for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do local x, z = c[1] + d[1], c[2] + d[2] local k = x .. "," .. z if not seen[k] and not E.hitSolid(x * g, z * g, 0.24) then seen[k] = true table.insert(q, { x, z }) end end end
local by, rooms = {}, {} for _, p in pts do local r = E.roomAt(p[1] * g, p[2] * g) rooms[r] = (rooms[r] or 0) + 1 by[r] = by[r] or {} table.insert(by[r], p) end
local rs = "" for k, n in rooms do rs ..= k .. n .. " " end print(rs)
local all, bad = table.clone(E.hots), {}
local function reached(h)
	h.label = function() return "x" end table.clear(E.hots) table.insert(E.hots, h)
	local c = { (h.min[1] + h.max[1]) / 2, (h.min[2] + h.max[2]) / 2, (h.min[3] + h.max[3]) / 2 }
	for _, p in by[h.room] or {} do local x, z = p[1] * g, p[2] * g if math.sqrt((x - c[1]) ^ 2 + (z - c[3]) ^ 2) < 2.6 then
		P.x, P.z, P.room, P.eye, P.floor = x, z, h.room, 1.62, E.floorAt(x, z) local dx, dy, dz = c[1] - x, c[2] - 1.62 - P.floor, c[3] - z P.yaw = math.atan2(-dx, -dz) P.pitch = math.atan2(dy, math.sqrt(dx * dx + dz * dz))
		if math.abs(P.pitch) < 1.35 and E.pick() then return true end end end
	return false
end
for _, h in all do if not h.any and not reached(h) then table.insert(bad, h.id) end end
print("things", #all, "unreachable", #bad, table.concat(bad, ","))
-- the other places
local n, lost = 0, {}
for kind, name in { tags = "tag", batt = "batt", throw = "throw" } do for i, alts in L.MOVES[kind] do for k, s in alts do
	n += 1 if E.roomAt(s[2], s[4]) ~= s[1] then table.insert(lost, name .. i .. "/" .. k .. " is not in " .. s[1]) end
	if not reached({ id = "x", room = s[1], min = { s[2] - 0.17, s[3] - 0.03, s[4] - 0.17 }, max = { s[2] + 0.17, s[3] + 0.24, s[4] + 0.17 } }) then table.insert(lost, name .. i .. "/" .. k .. " in " .. s[1] .. string.format(" %.2f %.2f %.2f", s[2], s[3], s[4])) end
end end end
print("places for small things", n, "unreachable", #lost, table.concat(lost, "; ")) require("@lune/process").exit(0)
