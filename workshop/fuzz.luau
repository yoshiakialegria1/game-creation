-- nonsense from another player must never break anybody's game
local process, task = require("@lune/process"), require("@lune/task")
local C = require("./coop") task.delay(75, function() print("too slow") C.errs() process.exit(1) end)
math.randomseed(11)
local names = { "Ada", "Ben", "Cy" } local B = {} for i = 1, 3 do B[i] = C.join(100 + i, names[i]) end task.wait(0.2)
B[1].press("Play together, up to 3 players") B[1].press("Open a shift for my family") C.wait(function() return B[1].has("Begin a new shift") end, "lobby")
for i = 2, 3 do B[i].press("Play together, up to 3 players") C.wait(function() for _, b in B[i].UI.buttons do if string.find(b.text, "Ada, ") then B[i].go(b.press) return true end end end, "list") C.wait(function() return B[i].has("You are " .. ({ "", "Nell", "Theo" })[i]) end, "role") end
local bad = B[3].M.require("Net")
-- in the lobby: only the host may begin, and nobody can take a role that is taken
bad.begin() bad.pick("father") bad.pick("king") bad.send("full", { s = { step = "c6_gate" } }) for _ = 1, 40 do task.wait() end
print("lobby holds:", B[1].inside(), B[2].inside(), bad.role())
B[1].E.CFG.story = true B[1].press("Begin a new shift") C.wait(function() for _, b in B do if not b.inside() then return false end end return true end, "inside") C.settle()
local kinds = { "hi", "patch", "line", "grab", "free", "call", "bang", "tag", "find", "fx", "ending", "after", "finale", "full", "point", "night", "throw", "ready", "zzz", "" }
local vals = { 0, -1, 1e9, "", "x", "c9_none", "c1_ppe", true, false, {}, { 1, 2 }, { a = 1 }, { { {} } }, "ev", "blood" }
local keys = { "s", "ev", "docs", "order", "f", "photos", "picked", "rec", "good", "asked", "ent", "doors", "power", "torch", "min", "warm", "w", "l", "n", "x", "z", "i", "k", "v", "id", "story", "diff", "h", "y", "held", "free", "tag", "d", "vx", "vy", "vz", "seed" }
local function any() return vals[math.random(#vals)] end
local n = 0
for r = 1, 420 do
	local d = {} for _ = 1, math.random(0, 6) do d[keys[math.random(#keys)]] = any() end
	local k = kinds[math.random(#kinds)] if k == "ending" or k == "finale" or k == "after" then d.k, d.v = any(), any() if k == "finale" then k = "zzz" end end
	bad.send(k, if math.random(12) == 1 then any() else d) n += 1
	if r % 3 == 0 then task.wait() end
	if r % 5 == 0 then local b = buffer.create(math.random(0, 64)) for i = 0, buffer.len(b) - 1 do buffer.writeu8(b, i, math.random(0, 255)) end bad.quick(b) end
end
for _ = 1, 60 do task.wait() end C.settle()
print("sent", n, "steps", B[1].S().step, B[2].S().step, "ada at", B[1].E.P.room, "good", B[1].S().good, "tags", #B[1].Story.meta.tags, "finds", #B[1].Story.meta.finds)
B[1].use("gown") B[1].idle() C.wait(function() return B[1].S().step ~= "c1_ppe" and B[2].S().step == B[1].S().step end, "playing on") print("they still play:", B[1].S().step)
print("fuzz errors", C.errs()) process.exit(0)
