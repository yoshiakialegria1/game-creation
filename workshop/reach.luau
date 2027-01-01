-- can every thing be reached and pointed at from somewhere you can walk to? Also every other place a small thing may lie,
-- on its own and with everything else there, which could be in the way
local M = require("./mock") M.start() local E, L, P = M.E, M.L, M.E.P
local hidden, least, where = {}, 1, ""
for _, step in { "c2_exam", "c4_cam" } do
	M.Story.begin({ step = step, p = { 11, -3, 0 }, seed = 5, f = { met = 2, tip = 2 } }) require("@lune/task").wait()
	for kind, name in { tags = "tag", batt = "batt", throw = "throw" } do for i, alts in L.MOVES[kind] do for k, s in alts do
		local id, h = name .. i, nil
		E.moveHot(id, s[1], { s[2] - 0.17, s[3] - 0.03, s[4] - 0.17 }, { s[2] + 0.17, s[3] + 0.24, s[4] + 0.17 })
		for _, q in E.hots do if q.id == id then h = q end end
		local x, y, z, free, good, other = s[2], s[3] + 0.105, s[4], 0, 0, "nothing"
		for a = -12, 12 do for b = -12, 12 do local px, pz = x + a * 0.2, z + b * 0.2
			if h.label() and a * a + b * b < 140 and E.roomAt(px, pz) == s[1] and not E.hitSolid(px, pz, 0.24) then
				P.x, P.z, P.room, P.eye, P.floor = px, pz, s[1], 1.62, E.floorAt(px, pz)
				local dx, dy, dz = x - px, y - 1.62 - P.floor, z - pz P.yaw = math.atan2(-dx, -dz) P.pitch = math.clamp(math.atan2(dy, math.sqrt(dx * dx + dz * dz)), -1.35, 1.35)
				free += 1 local got = E.pick() if got == h then good += 1 elseif got then other = got.id end
			end
		end end
		local part = if free > 0 then good / free else 1
		if part < least then least, where = part, id .. "/" .. k end
		if part < 0.3 then table.insert(hidden, id .. "/" .. k .. " behind " .. other .. " in " .. step) end
	end end end
end
print("small things behind something else: wrong", #hidden, table.concat(hidden, "; "), string.format("hardest to point at: %s, from %d of 100 places", where, least * 100))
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
