-- How the game behaves once it is published. There, things that can still be edited have little room, and finished ones
-- must be locked. Builds everybody, with all three of the family and a change of clothes, and counts.
-- locked: as it should be. full: when Roblox refuses to lock anything, the simple figures must take over
local process, task = require("@lune/process"), require("@lune/task")
local how = process.args[1] or "locked"
local M = require("./mock")
M.published = how
M.start()
local E, UI = M.E, M.UI
E.CFG.fast = true
local wrong = 0
local function check(ok, what)
	if not ok then
		wrong += 1
		print("FAIL " .. what)
	end
end
local began = os.clock()
local function until_(f, what)
	while not f() do
		if os.clock() - began > 150 then
			check(false, "never ready: " .. what)
			break
		end
		task.wait()
	end
end
local Body = M.require("Body")
local left = 3
for _, name in { "Daniel", "Nell", "Theo" } do -- all at once, as when a family comes in together
	task.spawn(function()
		Body.prepare(name)
		left -= 1
	end)
end
task.spawn(function()
	while true do
		M.step(1 / 60)
		task.wait()
	end
end)
until_(function() return left == 0 and E.peopleReady and E.vaneReady end, "the people")
local first = os.clock() - began
local real, simple = {}, {}
for _, name in { "Daniel", "Nell", "Theo" } do
	local b = Body.spawn(name)
	table.insert(if b.simple then simple else real, name)
	if not b.simple then
		local before
		for _, q in b.parts do if q.part.Name == "suit" or q.part.Name == "scrub" then before = q.part.TextureContent end end
		Body.dye(b, 2)
		until_(function()
			for _, q in b.parts do if q.part.Name == "suit" or q.part.Name == "scrub" then return q.part.TextureContent ~= before end end
			return true
		end, name .. " in other clothes")
	end
end
for _, name in { "Ward", "Bennett", "WardK", "Ruth", "Hand", "Vane" } do
	local n = 0
	for _, d in E.things[name].inst:GetDescendants() do if d:IsA("MeshPart") then n += 1 end end
	table.insert(if n > 0 then real else simple, name)
end
local r = M.room
print(how .. ": realistic " .. table.concat(real, " ") .. " | simple " .. table.concat(simple, " "))
print(string.format("ready after %.0f s, open at once at most %d shapes and %.1f MB, still open %d shapes and %.1f MB, locked %d, refused %d", first, r.mostMesh, r.mostImage / 1e6, r.mesh, r.image / 1e6, r.locked, r.refused))
if how == "locked" then
	check(#simple == 0, "somebody is still a simple figure")
	check(r.mesh == 0, "shapes that were never locked")
	check(r.mostMesh <= 1, "more than one shape open at a time")
	check(r.refused == 0, "no room left")
	check(#M.warns == 0, "warnings")
else
	check(#simple > 0 and #M.warns > 0, "nobody noticed that nothing can be locked")
end
for _, w in M.warns do print("warning: " .. string.sub(w, 1, 160)) end
for _, e in M.errors do print("ERR " .. e) end
check(#M.errors == 0, "errors")
print("wrong " .. wrong)
process.exit(if wrong == 0 then 0 else 1)
