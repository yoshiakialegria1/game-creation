local M = require("./mock") M.start() local E, G, Story, P = M.E, M.Story.G, M.Story, M.E.P
E.CFG.fast = false math.randomseed(4)
local W = M.UIS.keys
local function go(name, sec, f, setup)
	Story.busy = false Story.begin({ step = "c4_cam", torch = true, power = { "cctv", "door" }, p = { 0, 0, -1.57 } }) Story.strong = 1e9 M.step(0.02) G.x, G.z, G.cool, G.path = -5, 0, 0, {} if setup then setup() end
	local min, hit = 99, 0
	for t = 0, sec, 0.03 do if f then f(t) end M.step(0.03) min = math.min(min, math.sqrt((G.x - P.x) ^ 2 + (G.z - P.z) ^ 2)) if Story.busy then hit = t break end end
	table.clear(W) print(name, "caught at", hit, "closest", string.format("%.2f", min), G.mode)
end
go("still in its path", 12, nil, function() G.path = { { 12, 0 } } end)
go("walking back and forth", 14, function(t) W.W = math.floor(t * 2) % 2 == 0 W.S = not W.W end)
require("@lune/task").wait(8.5) print("wakes at", P.x, P.z, Story.busy, Story.state().ent)
E.CFG.story = true go("story mode", 6, function(t) W.W = math.floor(t * 2) % 2 == 0 W.S = not W.W end)
-- walk and use with real key events
E.CFG.fast, Story.busy = true, false Story.begin({ step = "c1_ppe", p = { 9.6, -2.3, 1.57 } }) Story.strong = 1e9 E.P.pitch = -0.1 local x0 = P.x W.W = true for _ = 1, 40 do M.step(1 / 60) end W.W = nil print("walked", x0, P.x, M.UI.prompt.Text)
for _, h in E.hots do if h.id == "gown" then local dx, dy, dz = (h.min[1] + h.max[1]) / 2 - P.x, (h.min[2] + h.max[2]) / 2 - 1.62, (h.min[3] + h.max[3]) / 2 - P.z P.yaw, P.pitch = math.atan2(-dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)) end end
M.step(0.016) print("prompt", M.UI.prompt.Text) local K = M.env.Enum.KeyCode M.UIS.InputBegan:Fire({ KeyCode = K.E, UserInputType = M.env.Enum.UserInputType.Keyboard }, false) require("@lune/task").wait(0.3) print(Story.state().step, M.UIS.MouseBehavior)
for _, e in M.errors do print("ERR", e) end require("@lune/process").exit(0)
