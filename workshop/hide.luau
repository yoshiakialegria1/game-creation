-- hiding places, difficulty and the objective marker
local process, task = require("@lune/process"), require("@lune/task")
local M = require("./mock") M.start()
local E, G, Story, P, UI = M.E, M.Story.G, M.Story, M.E.P, M.UI
E.CFG.fast = false math.randomseed(7)
local W = M.UIS.keys
local function hot(id) for _, h in E.hots do if h.id == id then return h end end end
local function start(step, p) Story.busy = false E.frozen = false Story.begin({ step = step or "c4_cam", torch = true, power = { "cctv", "door" }, f = { met = 2, tip = 2, hid = true, hunted = true }, p = p or { 12.6, -3.1, -1.57 } }) Story.strong = 1e9 M.step(0.02) end
local function run(sec, f) local t = 0 while t < sec do M.step(0.03) t += 0.03 if f and f(t) then return t end if Story.busy then return t end end return nil end
local function d() return math.sqrt((G.x - P.x) ^ 2 + (G.z - P.z) ^ 2) end
local function line(...) print(...) end

-- 1. she is hunting from far off: get into the locker, she comes, listens, and leaves
start() G.x, G.z, G.cool, G.mode, G.path = 4, 0, 0, "hunt", {} G.lost = 0 P.light = true
line("label", hot("hideH").label())
task.spawn(hot("hideH").act) M.step(0.02)
line("hidden", P.hide ~= nil, "bars", UI.hideKind, "torch", P.light, "prompt", (function() M.step(0.02) return UI.prompt.Text end)())
W.W = true local x0, z0 = P.x, P.z M.step(0.2) W.W = nil line("moved while hidden", P.x ~= x0 or P.z ~= z0)
local plain, closest, modes = false, 99, {}
local hit = run(40, function() closest = math.min(closest, d()) plain = plain or (E.shown("Ruth") and not E.things.Ruth.tv) modes[G.mode] = true return G.mode == "drift" and modes.search end)
local m = {} for k in modes do table.insert(m, k) end table.sort(m)
line("far hunt: caught", Story.busy, "closest", string.format("%.2f", closest), "seen plainly", plain, "modes", table.concat(m, ","), "after", hit and string.format("%.1f s", hit))
Story.use() M.step(0.02) line("out", P.hide == nil, "bars", tostring(UI.hideKind), "torch back", P.light, "prompt", UI.prompt.Text)

-- 2. she is at your shoulder: the locker does not save you
start() G.x, G.z, G.cool, G.mode, G.path = 11.2, -3.6, 0, "hunt", {} G.lost = 0
task.spawn(hot("hideH").act) M.step(0.02)
local t = run(12)
line("seen going in: caught", Story.busy, "after", t and string.format("%.1f s", t), "card", UI.card.Visible and UI.cardText or "")
task.wait(9) line("wakes", Story.busy, string.format("%.1f %.1f", P.x, P.z), "hidden", P.hide ~= nil, "bars", tostring(UI.hideKind))

-- 3. the other places
for _, id in { "hideG", "hideO", "d6" } do
	start("c4_cam", { 0, 0, 0 }) G.x, G.z, G.cool, G.mode, G.path = -12, 0, 30, "drift", { { -12.5, 0 } }
	local h = hot(id) local l = h.label() P.room = h.room task.spawn(h.act) M.step(0.02)
	local y1 = P.yaw - 2 P.yaw = y1 M.step(0.05)
	line(id, l, "hidden", P.hide ~= nil, "bars", UI.hideKind, "yaw held", P.yaw ~= y1) Story.use() M.step(0.02)
end
-- outside chapter 4 they are only things to look at
E.CFG.fast = true start("c2_exam", { 12.6, -3.1, -1.57 }) line("chapter 2", hot("hideH").label(), hot("d6").label()) task.spawn(hot("hideH").act) task.wait(0.05) line("  hidden", P.hide ~= nil, "talking", UI.talking) for _ = 1, 20 do if UI.talking then UI.next() end task.wait() end
E.CFG.fast = false

-- 4. difficulty: how long she takes to cover the corridor, and how far she hears a walker
for i, name in { "Easy", "Normal", "Hard" } do
	E.CFG.diff = i
	start("c4_cam", { 9, 0, 1.57 }) G.x, G.z, G.cool, G.mode, G.path = -9, 0, 0, "drift", {}
	W.W = true local heard for k = 1, 600 do M.step(0.03) if G.mode == "hunt" then heard = d() break end if P.x < -8 then break end end W.W = nil
	start("c4_cam", { 9, 0, 1.57 }) G.x, G.z, G.cool, G.mode, G.lost, G.path = -9, 0, 0, "hunt", 0, { { 9, 0 } }
	local t0 = 0 for k = 1, 900 do W.W = k % 2 == 0 W.S = not W.W M.step(0.03) t0 += 0.03 if Story.busy then break end end W.W, W.S = nil, nil
	local b0 = Story.state().batt P.light = true Story.busy = false start("c4_cam", { 9, 0, 1.57 }) G.cool = 99 P.light = true M.step(0.02) local b1 = Story.state().batt for _ = 1, 100 do M.step(0.1) end
	line(name, "hears a walker at", heard and string.format("%.1f m", heard), "crosses 18 m in", string.format("%.1f s", t0), "torch per 10 s", string.format("%.1f", b1 - Story.state().batt))
	task.wait(8.6)
end
E.CFG.diff = 2

-- 5. the marker
E.CFG.fast = true
local function mk() M.step(0.02) return UI.mark.Visible, UI.mark.Visible and string.format("%.2f %.2f %s", UI.mark.Position.X.Scale, UI.mark.Position.Y.Scale, UI.markText.Text) or "" end
start("c1_ppe", { 9.6, -2.3, 1.57 }) line("marker c1_ppe facing west", mk())
P.yaw = math.pi M.step(0.02) line("  facing the gown wall", mk())
start("c1_bell", { 9.6, -2.3, 0 }) line("marker c1_bell from changing room", mk())
P.x, P.z, P.room, P.yaw = 5, 0, "C", math.pi / 2 line("  in the corridor facing west", mk())
P.yaw = -math.pi / 2 line("  facing east (behind)", mk())
E.CFG.guide = false line("  switched off", mk()) E.CFG.guide = true
start("c4_find", { 0, 0, 0 }) line("marker c4_find", mk())
start("c6_gate", { 16, 0, -1.57 }) P.room = "Y" line("marker c6_gate in the yard", mk())
for _, e in M.errors do print("ERR", e) end print("errors", #M.errors, "warnings", #M.warns)
process.exit(0)
