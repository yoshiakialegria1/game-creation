local process, task = require("@lune/process"), require("@lune/task")
local C = require("./coop") local B = {} for i = 1, 2 do B[i] = C.join(100 + i, ({ "Ada", "Ben" })[i]) end task.wait(0.2)
B[1].press("Play together, up to 3 players") B[1].press("Open a shift for my family") C.wait(function() return B[1].has("Begin a new shift") end, "lobby")
B[2].press("Play together, up to 3 players") C.wait(function() for _, b in B[2].UI.buttons do if string.find(b.text, "Ada, ") then B[2].go(b.press) return true end end end, "list") C.wait(function() return B[2].has("You are Nell") end, "role")
B[1].E.CFG.story = true B[1].press("Begin a new shift") C.wait(function() return B[2].inside() end, "in") C.settle()
local n0, q0, c0, r0 = B[1].E.now, B[1].total or 0, C.now, os.clock()
for _ = 1, 300 do task.wait() end
print("game seconds", B[1].E.now - n0, "clock seconds", C.now - c0, "real seconds", os.clock() - r0, "packets", (B[1].total or 0) - q0) print(C.errs()) process.exit(0)
