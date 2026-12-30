local M = require("./mock") M.start() local E, task = M.E, require("@lune/task") while not E.peopleReady do task.wait() end
M.Story.begin({ step = "c1_exam", p = { -3, -3.6, 0 } })
for _, q in { { -1.4, -4.4 }, { -4.6, -4.4 }, { -2.9, -3.6 }, { 9, 0 } } do E.P.x, E.P.z = q[1], q[2] for _ = 1, 200 do E.frozen = true M.step(1 / 30) end
	local t = E.things.Ward local h for _, x in t.head do if x.part.Name == "head" then h = x.part end end
	local f = h.CFrame.LookVector * -1 print("player at", q[1], q[2], "face points", string.format("%.2f %.2f %.2f", f.X, f.Y, f.Z), "yaw", string.format("%.2f", t.yaw)) end
print(#M.errors) require("@lune/process").exit(0)
