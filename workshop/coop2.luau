-- the harder cases: the dark chapter with somebody hunting, rescue, abilities, late join, the host leaving
local process, task = require("@lune/process"), require("@lune/task")
local C = require("./coop") local what = process.args[1]
task.delay(75, function() print("too slow", what) C.errs() process.exit(1) end)
math.randomseed(5)
local names = { "Ada", "Ben", "Cy" }
local function open(n, save, story)
	local B = {} for i = 1, n do B[i] = C.join(100 + i, names[i]) end task.wait(0.1)
	B[1].press("Play together, up to 3 players") B[1].press("Open a shift for my family") C.wait(function() return B[1].has("Begin a new shift") end, "the lobby")
	for i = 2, n do B[i].press("Play together, up to 3 players") C.wait(function() for _, b in B[i].UI.buttons do if string.find(b.text, "Ada, ") then return true end end end, "the list") for _, b in B[i].UI.buttons do if string.find(b.text, "Ada, ") then B[i].go(b.press) break end end C.wait(function() return B[i].has("You are " .. ({ "Daniel", "Nell", "Theo" })[i]) end, "a role") end
	B[1].E.CFG.story = story
	if save then B[1].Story.inLobby = false B[1].UI.hidePanel() B[1].go(function() B[1].Story.begin(save, true, true) end) else B[1].press("Begin a new shift") end
	C.wait(function() for _, b in B do if not b.inside() then return false end end return true end, "everybody inside") C.settle()
	return B
end
local function dark(p) return { step = "c4_cam", f = {}, torch = true, power = { "cctv", "door" }, ev = { "c61" }, p = p or { 9, 0, 0 } } end
local function put(b, x, z) b.E.P.x, b.E.P.z = x, z b.E.P.room = b.E.roomAt(x, z) end
local K = {} for i = 1, 3 do K[i] = {} end
local function walk(b, on) b.M.UIS.keys.W = on or nil end
local d = function(b) local G = b.Story.G return math.sqrt((G.x - b.E.P.x) ^ 2 + (G.z - b.E.P.z) ^ 2) end
if what == "hunt" then
	local B = open(3, dark(), false)
	for _, b in B do b.E.CFG.fast = false end
	for _ = 1, 40 do task.wait() end
	local G = B[1].Story.G print("she is in the building for all:", B[1].Story.G.on, B[2].Story.G.on, B[3].Story.G.on)
	put(B[1], 12.5, 4) put(B[2], -12, -4) put(B[3], 11, -3.6) for _, b in B do b.E.P.still = 5 end
	-- Nell takes one step, close by; she comes
	G.x, G.z, G.cool, G.path, G.mode = -9, 0, -1, {}, "drift" for _ = 1, 20 do task.wait() end
	put(B[2], -12, 0) B[2].E.P.yaw = 1.57 walk(B[2], true) C.wait(function() return G.mode == "hunt" end, "a hunt") walk(B[2], false)
	print("hunts", G.prey == 102 and "Nell" or G.prey, "Nell knows", B[2].Story.G.mode, "distance agrees", string.format("%.2f %.2f", d(B[2]), math.sqrt((G.x - B[2].E.P.x) ^ 2 + (G.z - B[2].E.P.z) ^ 2)))
	-- she keeps walking and is caught
	C.wait(function() put(B[2], -12, 0) B[2].E.P.still = 0 walk(B[2], true) return B[2].E.P.hide and B[2].E.P.hide.held end, "the grab", 3000) walk(B[2], false)
	for _ = 1, 40 do task.wait() end
	local m for _, h in B[3].E.hots do if h.id == "mate1" then m = h end end
	print("shout:", B[1].UI.lastCaption, "/", B[2].UI.lastCaption) print("held", B[2].UI.sub.Text, "| Theo sees:", B[3].UI.familyRows[1].Text, "/", B[3].UI.familyRows[2].Text, "| offer:", m.label())
	put(B[3], B[2].E.P.x + 0.9, 0) for _ = 1, 20 do task.wait() end B[3].go(m.act) C.wait(function() return not B[2].E.P.hide end, "the rescue", 2500) print("free:", B[2].UI.lastToast, "| Daniel reads:", B[1].UI.lastToast, "| said:", B[1].UI.lastCaption)
	-- nobody comes: the changing room
	B[2].E.P.still = 9 B[2].go(function() end) G.cool, G.path = 99, {} for _ = 1, 30 do task.wait() end
	B[1].Net = nil
	local ent = B[3].S().ent B[3].Story.G.cool = -1 G.x, G.z, G.cool, G.path, G.mode = 11, 0, -1, {}, "hunt" G.prey = 103 put(B[3], 11.6, 0)
	C.wait(function() put(B[3], 11.6, 0) B[3].E.P.still = 0 walk(B[3], true) return B[3].E.P.hide and B[3].E.P.hide.held end, "a second grab", 3000) walk(B[3], false) B[3].E.P.hide.held = 1.2
	C.wait(function() return B[3].UI.card.Visible end, "waking up", 1500) print("nobody came:", B[3].UI.cardText) C.wait(function() return not B[3].UI.card.Visible end, "standing up", 4000) print("  now in", B[3].E.P.room, "entries", B[3].S().ent - ent)
	-- the father tears himself free
	G.x, G.z, G.cool, G.path, G.mode, G.prey = 0.5, 0, -1, {}, "hunt", 101 for _ = 1, 10 do task.wait() end put(B[1], 0, 0) B[1].E.P.still = 0 walk(B[1], true) C.wait(function() return string.find(B[1].UI.lastToast or "", "tear") end, "tearing free", 1500) walk(B[1], false) print("father:", B[1].UI.lastToast, "held", B[1].E.P.hide ~= nil)
	for _ = 1, 240 do task.wait() end for _, b in B do print("tonight", b.name, (string.gsub(b.Story.tonight(), "\n", " / "))) end
	local r = B[1].E.ROOMS local n = 0 for id, q in r do if q.haunt then n += 1 end end print("rooms she is in:", n, "whisper:", B[2].T.WHISPER[1] ~= nil)
	print("differences", #C.same(), table.concat(C.same(), "; "))
elseif what == "able" then
	local B = open(3, dark(), false) for _, b in B do b.E.CFG.fast = false end
	local G = B[1].Story.G for _ = 1, 30 do task.wait() end
	-- bang on the wall
	put(B[1], -10, -4) G.x, G.z, G.path, G.mode, G.cool = 6, 0, {}, "drift", 5 B[1].Story.ability() print("bang:", G.mode, #G.path, "end of path", G.path[#G.path] and G.path[#G.path][1], "| Nell sees", B[1].UI.lastToast)
	for _ = 1, 20 do task.wait() end local saw = false for _, r in B[2].UI.pinRows do if r.Visible and string.find(r.Text, "bang") then saw = true end end
	B[1].Story.ability() print("again:", B[1].UI.lastToast)
	-- listen
	put(B[2], 6, -3) B[2].E.P.yaw = -1.57 for _ = 1, 5 do task.wait() end B[2].Story.ability() for _ = 1, 10 do task.wait() end local l = {} for a = 0, 6.2, 0.7 do B[2].E.P.yaw = a for _ = 1, 4 do task.wait() end for _, r in B[2].UI.pinRows do if r.Visible and not table.find(l, r.Text) then table.insert(l, r.Text) end end end print("listen:", table.concat(l, " | "))
	-- sprint: metres in one second
	local function run(b, sprint) put(b, -12, 0) b.E.P.yaw = -1.5708 b.E.P.quiet = false if sprint then b.Story.ability() end b.M.UIS.keys.W, b.M.UIS.keys.LeftShift = true, true for _ = 1, 3 do task.wait() end local x, t = b.E.P.x, b.E.now while b.E.now - t < 1 do task.wait() end b.M.UIS.keys.W, b.M.UIS.keys.LeftShift = nil, nil return (b.E.P.x - x) / (b.E.now - t) end
	B[3].E.CFG.story = true print(string.format("run in a second: father %.2f, son %.2f, sprinting %.2f", run(B[1]), run(B[3]), run(B[3], true)))
	-- the duct
	for _, id in { "duct1", "duct2", "duct3" } do local p = B[3].find(id) print(id, B[3].T.ROLES.son.name, p.label(), "| Nell:", B[2].find(id).label()) end
	B[3].E.CFG.fast = true for _, go in { { "duct1", 2 }, { "duct3", 1 }, { "duct1", 1 } } do B[3].stand(go[1]) B[3].go(B[3].find(go[1]).act) for _ = 1, 100 do if B[3].UI.talking and #B[3].UI.buttons > 0 then break end task.wait() end local t = B[3].UI.buttons[go[2]].text B[3].UI.choose(go[2]) for _ = 1, 200 do if B[3].UI.talking then B[3].UI.next() end if B[3].UI.panelOpen then B[3].press("Close") end task.wait() end print("  through", go[1], "to", t, "->", B[3].E.P.room, B[3].E.hitSolid(B[3].E.P.x, B[3].E.P.z, 0.25) and "STUCK" or "clear") end
	B[2].use("npad") B[2].idle() B[2].press("Close") B[1].use("icase") B[1].idle() B[1].press("Close") for _ = 1, 40 do task.wait() end for _, b in B do print(b.name, "pages", #b.Story.meta.finds) end
	B[3].Story.call(2) for _ = 1, 20 do task.wait() end print("call:", B[1].UI.lastCaption)
	put(B[1], 2, 0, 0) put(B[2], 6, 0, 1.57) B[2].E.P.pitch = -0.25 for _ = 1, 5 do task.wait() end B[2].Story.point() B[2].M.require("Net").send("point", { h = "fbag" }) B[2].M.require("Net").send("point", { h = "nothing" }) B[2].M.require("Net").send("point", { x = 0/0, y = 1, z = 2 })
	for _ = 1, 20 do task.wait() end local l = {} for a = 0, 6.2, 0.4 do B[1].E.P.yaw = a for _ = 1, 3 do task.wait() end for _, r in B[1].UI.pinRows do if r.Visible and string.find(r.Text, "look here") then l[a] = r.Text end end end local c = 0 for _ in l do c += 1 end print("point: seen from", c, "directions,", B[1].UI.lastToast)
	for _, id in { "fphoto", "fbook", "fbag" } do B[3].use(id) for _ = 1, 30 do task.wait() end print(" ", id, B[3].find(id).label(), "->", B[3].UI.line.Text ~= "" and B[3].UI.line.Text or B[3].UI.lastToast or B[3].UI.lastCaption) B[3].idle() end
	for _ = 1, 240 do task.wait() end print("tonight (Ada):", (string.gsub(B[1].Story.tonight(), "\n", " / ")))
elseif what == "late" then
	local B = open(1, { step = "c2_log", f = { met = 2 }, ev = { "seal", "time" }, p = { 3, 3.4, 0 } }, true)
	B[2] = C.join(102, "Ben") task.wait(0.1) B[2].press("Play together, up to 3 players") C.wait(function() return B[2].has("Ada, 1 of 3, already inside") end, "the open shift") B[2].press("Ada, 1 of 3, already inside") B[2].press("Go inside") C.wait(function() return B[2].inside() end, "coming in") C.settle()
	print("late:", B[2].S().step, B[2].Story.role, #B[2].S().ev, string.format("%.1f %.1f", B[2].E.P.x, B[2].E.P.z), "host told", B[1].UI.lastToast)
	-- the first player leaves; the second carries on, and a third can still come in
	C.drop(B[1]) for _ = 1, 60 do task.wait() end print("after the host left:", B[2].UI.lastToast)
	local c = C.join(103, "Cy") task.wait(0.1) c.press("Play together, up to 3 players") C.wait(function() return c.has("Ben, 1 of 3, already inside") end, "the shift under a new name") c.press("Ben, 1 of 3, already inside") c.press("Go inside") C.wait(function() return c.inside() end, "coming in") C.settle()
	c.use("fridge") c.press("Shelve the specimens") c.idle() B[2].is("c2_slide") print("they go on:", c.S().step, B[2].S().step, "roles", B[2].Story.role, c.Story.role)
	c.Story.settings(true) c.press("Save, and leave the others") for _ = 1, 30 do task.wait() end print("left:", c.Story.started, "| Ben reads", B[2].UI.lastToast) print("differences (Cy has gone back to the title):", table.concat(C.same(), "; "))
elseif what == "host" then -- the one who leads her around leaves in the dark
	local B = open(3, dark(), false) for _ = 1, 40 do task.wait() end local G = B[2].Story.G B[1].Story.G.x, B[1].Story.G.z = -4, 0 for _ = 1, 60 do task.wait() end local x = G.x C.drop(B[1]) for _ = 1, 60 do task.wait() end
	print("she carries on:", G.on, B[3].Story.G.on, string.format("%.1f -> %.1f", x, G.x), "same place", math.abs(G.x - B[3].Story.G.x) < 0.8) local x1 = G.x for _ = 1, 200 do task.wait() end print("moving", math.abs(G.x - x1) > 0.1 or G.mode)
end
for _, b in C.bots do print("rate", b.name, "game", math.floor(b.E.now), "clock", math.floor(C.now), "packets", b.total, "per game second", math.floor((b.total or 0) / b.E.now * 10) / 10) end print(what, "errors", C.errs()) process.exit(0)
