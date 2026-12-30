local process, task = require("@lune/process"), require("@lune/task")
local M = require("./mock") M.saved = require("@lune/fs").readFile("meta.json") M.start()
local E, Story, UI = M.E, M.Story, M.UI
E.CFG.fast = true
task.spawn(function() while true do pcall(M.step, 1 / 60) task.wait() end end)
task.wait(0.1)
for _, b in UI.buttons do if b.text == "Chapters" then task.spawn(b.press) end end task.wait(0.1)
for _, b in UI.buttons do if b.text == "Epilogue: Morning" then task.spawn(b.press) end end task.wait(0.3)
for _ = 1, 60 do if UI.talking then UI.next() end task.wait() end
print("step", Story.state().step, "busy", Story.busy)
local out = {}
for _, h in E.hots do if not h.any then local l = h.label() if l then table.insert(out, h.id .. "=" .. l) end end end
print(table.concat(out, " | "))
local sh = {} for _, n in { "body", "flat", "Ward", "WardK", "Bennett", "Ruth", "car", "tag1" } do table.insert(sh, n .. "=" .. tostring(E.shown(n))) end print(table.concat(sh, " "))
for _, e in M.errors do print("ERR", e) end
process.exit(0)
