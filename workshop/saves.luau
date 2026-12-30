-- old saves and saves made in the middle of the new scenes
local process, task = require("@lune/process"), require("@lune/task")
local M = require("./mock") M.start()
local E, Story, UI = M.E, M.Story, M.UI
E.CFG.fast = true
task.spawn(function() while true do local ok, e = pcall(M.step, 1 / 60) if not ok then print("FRAME", e) process.exit(1) end task.wait() end end)
local function settle() for _ = 1, 40 do if UI.talking then if #UI.buttons > 0 then UI.choose(1) else UI.next() end end task.wait() end end
local function use(id) for _, h in E.hots do if h.id == id then local l = h.label() if not l then return "no label" end E.P.x, E.P.z, E.P.room = (h.min[1] + h.max[1]) / 2, (h.min[3] + h.max[3]) / 2, h.room task.spawn(h.act) task.wait(0.03) return l end end end
local out = {}
local function case(name, save, f) Story.busy = false UI.hidePanel() E.frozen = false Story.begin(save) settle() local r = f() table.insert(out, name .. ": " .. tostring(r) .. " -> " .. Story.state().step) end
local function press(t) for _, b in UI.buttons do if b.text == t then task.spawn(b.press) task.wait(0.03) return true end end return false end
-- a save from the older version, after drawer 9, with the desk key already in hand
case("old save at c4_find", { step = "c4_find", f = { d9 = true, key = true, met = 2 }, ev = { "c61", "tag" }, power = { "door", "cctv" }, torch = true, p = { -11, 4, 0 } }, function() local l = use("drawerO") settle() press("Close") settle() return l end)
case("old save at c5_board", { step = "c5_board", f = { met = 2, key = true }, ev = { "margin", "weights", "statement" }, p = { -11, 4, 0 } }, function() return use("desk") end)
case("old save at c1_ward", { step = "c1_ward", f = { met = 2 }, ev = { "seal", "time" }, p = { -3, -3, 0 } }, function() local l = use("ward") settle() return l end)
case("alarm at c2_cold", { step = "c2_cold", f = { met = 2 }, p = { 4, -3, 0 } }, function() task.wait(0.2) local n = (M.sounds.Phone or 0) local l = use("d6") settle() return l .. ", alarm sounded " .. n .. ", then " .. tostring(use("klog")) end)
case("bell at c5_bell, the lie", { step = "c5_bell", f = { met = 2 }, p = { -10, 0, 0 } }, function() task.wait(0.2) local n = (M.sounds.Bell or 0) local l = use("book") local ok = press("Sign her out at 15:40, as if she went home") settle() return l .. ", bell " .. n .. ", pressed " .. tostring(ok) .. ", ent " .. Story.state().ent .. ", out " .. tostring(Story.state().f.out) end)
case("bell, left empty", { step = "c5_bell", f = { met = 2 }, p = { -10, 0, 0 } }, function() use("book") local ok = press("Leave the line empty") settle() return tostring(ok) .. " asked " .. Story.state().asked end)
case("exit, shouting", { step = "c4_exit", f = { met = 2 }, torch = true, p = { 12, 0, 0 } }, function() local l = use("exit") settle() return l end)
case("locker before its time", { step = "c2_exam", f = { met = 2 }, p = { 12, -4, 0 } }, function() return use("lockerW") end)
case("book before Bennett is done", { step = "c1_bell", p = { -9, -2.5, 0 } }, function() return use("book") end)
for _, o in out do print(o) end
for _, e in M.errors do print("ERR", e) end print("errors", #M.errors, "warnings", #M.warns)
process.exit(0)
