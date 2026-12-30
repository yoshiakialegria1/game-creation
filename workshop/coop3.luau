-- the ten additions with several players: lune run coop3.luau wait|eyes|door|late|same
local process, task = require("@lune/process"), require("@lune/task")
local C = require("./coop") local what = process.args[1]
task.delay(75, function() print("too slow", what) C.errs() process.exit(1) end)
math.randomseed(5)
local names = { "Ada", "Ben", "Cy" }
local wrong = 0 local function check(ok, t) if not ok then wrong += 1 print("  WRONG:", t) end end
local function lobby(n) local B = {} for i = 1, n do B[i] = C.join(100 + i, names[i]) end task.wait(0.1)
	B[1].press("Play together, up to 3 players") B[1].press("Open a shift for my family") C.wait(function() return B[1].has("Begin a new shift") end, "the lobby")
	for i = 2, n do B[i].press("Play together, up to 3 players") C.wait(function() for _, b in B[i].UI.buttons do if string.find(b.text, "Ada, ") then B[i].go(b.press) return true end end end, "the list") C.wait(function() return B[i].has("You are " .. ({ "Daniel", "Nell", "Theo" })[i]) end, "a role") end
	return B end
local function open(n, save, story) local B = lobby(n) B[1].E.CFG.story = story B[1].Story.inLobby = false B[1].UI.hidePanel() B[1].go(function() B[1].Story.begin(save, true, true) end) C.wait(function() for _, b in B do if not b.inside() then return false end end return true end, "everybody inside") C.settle() return B end
local function put(b, x, z) b.E.P.x, b.E.P.z = x, z b.E.P.room = b.E.roomAt(x, z) end
local function frames(n) for _ = 1, n do task.wait() end end
local function walk(b, on) b.M.UIS.keys.W = on or nil end
local function dark(more) local s = { step = "c4_cam", f = { met = 2, tip = 2, hunted = true }, torch = true, power = { "cctv", "door" }, ev = { "c61" }, p = { 9, 0, 0 } } for k, v in more or {} do s[k] = v end return s end
if what == "wait" then
	local B = lobby(3) check(B[1].Story.waiting and B[2].Story.waiting and B[3].Story.waiting, "not in the car park") for _, b in B do check(b.E.P.room == "Y", b.name .. " stands in " .. b.E.P.room) check(b.UI.panelOpen, "no panel") end
	print("panel:", (function() local l = {} for _, b in B[1].UI.buttons do table.insert(l, b.text) end return table.concat(l, " | ") end)())
	print("Ben's:", (function() local l = {} for _, b in B[2].UI.buttons do table.insert(l, b.text) end return table.concat(l, " | ") end)())
	for _, b in B do b.press("Walk about in the rain") check(not b.UI.panelOpen and not b.E.frozen, "cannot walk") end frames(30)
	print("Ada:", B[1].UI.room.Text, B[1].UI.time.Text, "|", B[1].UI.goal.Text, "|", B[1].UI.sub.Text, "|", B[1].UI.familyRows[1].Text, "/", B[1].UI.familyRows[2].Text)
	-- they see each other walk
	put(B[2], 23, 1) B[2].E.P.light = true frames(60) local n = 0 for _, m in B[1].M.require("Family").here() do n += 1 end check(n == 2, "Ada sees " .. n) local m = B[1].M.require("Family").mates[102] check(m and math.abs(m.x - B[2].E.P.x) < 0.1 and m.light, "Ben is not where he is")
	-- only the things of the car park can be used
	put(B[2], 20.6, -3.1) B[2].E.P.yaw, B[2].E.P.pitch = 0, -0.45 frames(3) print("at the car:", B[2].UI.prompt.Text) put(B[2], 14.6, 0) B[2].E.P.yaw, B[2].E.P.pitch = math.pi / 2, -0.2 frames(3) print("at the door:", B[2].UI.prompt.Text)
	B[2].Story.use() frames(30) print("Ben is ready:", B[2].UI.goal.Text, "|", B[2].UI.sub.Text, "| Ada reads", B[1].UI.lastToast, "|", B[1].UI.familyRows[1].Text) check(B[1].Story.X.ready[102], "Ada does not know")
	B[2].Story.book() B[2].Story.torch() B[2].Story.throw() B[2].Story.lean() B[2].Story.ability() check(not B[2].UI.panelOpen, "the casebook opens outside") B[2].Story.call(1) frames(20) print("call:", B[1].UI.lastCaption)
	put(B[1], 21, 2) B[1].E.P.yaw = 0 B[1].Story.point() frames(20)
	-- the wardrobe in the boot
	B[2].use("wboot") check(B[2].UI.panelTitle == "Outfits" and B[2].E.frozen, "no wardrobe") B[2].press("Back") frames(3) check(not B[2].E.frozen and not B[2].UI.panelOpen, "stuck in the boot")
	-- changing places while out in the rain, somebody leaving
	B[1].Story.lobby() B[1].press("Walk about in the rain") B[3].Story.lobby() B[3].press("Leave the family") frames(30) check(not B[3].Story.waiting and not B[3].Story.started and B[3].E.only == nil, "Cy is still waiting") print("Cy left:", B[1].UI.lastToast, "|", B[1].UI.goal.Text)
	check(#B[1].M.require("Family").here() == 1, "Ada still sees Cy")
	B[2].Story.lobby() B[2].press("Play as Theo") C.wait(function() return B[2].Story.role == "son" end, "the son") print("Ben is now", B[2].Story.role, "tall", B[2].E.P.tall) B[2].press("Walk about in the rain") frames(30) check(B[1].M.require("Family").mates[102].role == "son", "Ada does not see the change")
	-- the door begins the shift
	put(B[1], 14.6, 0) B[1].use("wdoor") check(B[1].has("Begin a new shift") ~= nil, "no beginning at the door") B[1].E.CFG.story = true B[1].press("Begin a new shift") C.wait(function() return B[1].inside() and B[2].inside() end, "inside") C.settle()
	for _, b in B do if b ~= B[3] then check(b.E.only == nil and b.S().step == "c1_ppe" and b.E.P.room == "H" and not b.S().torch, b.name .. " did not come in clean: " .. b.E.P.room) end end check(B[1].S().seed == B[2].S().seed and B[1].S().seed > 0, "seeds " .. B[1].S().seed .. " " .. B[2].S().seed) C.drop(B[3])
	for i = 1, 11 do check(table.concat(B[1].L.HOTS["tag" .. i].min, ",") == table.concat(B[2].L.HOTS["tag" .. i].min, ","), "tag " .. i .. " lies elsewhere for Ben") end
	-- a late one stands in the rain, and knocks
	local d = C.join(104, "Dee") task.wait(0.1) d.press("Play together, up to 3 players") C.wait(function() return d.has("Ada, 2 of 3, already inside") end, "the shift") d.press("Ada, 2 of 3, already inside") C.wait(function() return d.Story.waiting end, "the car park") d.press("Walk about in the rain") frames(20) print("late:", d.UI.goal.Text, "|", d.UI.sub.Text) check(#B[1].M.require("Family").here() == 1, "the ones inside see somebody in the yard") d.E.P.x, d.E.P.z = 14.6, 0 d.use("wdoor") C.wait(function() return d.inside() end, "coming in") C.settle() print("Dee is in:", d.S().step, d.Story.role, d.E.P.room)
	print("different", #C.same(), table.concat(C.same(), "; "))
elseif what == "eyes" then
	local B = open(3, dark(), false) for _, b in B do b.E.CFG.fast = false end frames(20) local G = B[1].Story.G
	put(B[1], 10, 3) put(B[3], 11, -3.6) for _, b in B do b.E.P.still = 5 end G.x, G.z, G.cool, G.path, G.mode, G.prey = -10, 0, -1, {}, "hunt", 102
	C.wait(function() put(B[2], -11.4, 0) B[2].E.P.still = 0 walk(B[2], true) return B[2].E.P.hide and B[2].E.P.hide.held end, "the grab", 3000) walk(B[2], false) frames(6)
	local function at(b) local p = b.M.env.workspace.CurrentCamera.CFrame.Position / b.L.SCALE return string.format("%.1f %.1f %.1f", p.X, p.Y, p.Z) end
	print("Ben is held at", string.format("%.1f %.1f", B[2].E.P.x, B[2].E.P.z), "sees from", at(B[2]), "|", B[2].UI.lastToast) check(B[2].E.view.cf ~= nil, "no eyes") local first = at(B[2]) B[2].Story.use() frames(6) print("the other one:", at(B[2]), "|", B[2].UI.lastToast) check(at(B[2]) ~= first, "does not switch")
	put(B[3], -10.6, 0) frames(20) local m for _, h in B[3].E.hots do if h.id == "mate1" then m = h end end B[3].go(m.act) C.wait(function() return not B[2].E.P.hide end, "the rescue", 2500) frames(6) check(B[2].E.view.cf == nil and B[2].Story.X.eyes == nil, "still looking through somebody") print("free again at", at(B[2])) check(B[3].Story.meta.medals.free, "no medal")
elseif what == "door" then
	-- two on one door hold twice as long; everybody hears it
	local B = open(3, dark(), false) for _, b in B do b.E.CFG.fast = false for _, d in b.E.doors do d.open, d.want = 0, 0 end end frames(20) local G = B[1].Story.G
	put(B[2], 4.7, -1.95) put(B[3], 4.9, -1.95) put(B[1], 11, -4) for _, b in B do b.E.P.still = 5 end B[2].Story.lean() B[3].Story.lean() check(B[2].Story.X.lean == "K" and B[3].Story.X.lean == "K", "not leaning") frames(20) print("Ada sees:", B[1].UI.familyRows[1].Text, "/", B[1].UI.familyRows[2].Text, "holders", B[1].Story.X.holders("K"))
	G.x, G.z, G.cool, G.path, G.mode, G.prey = 2, 0, -1, B[1].Story.X.wayFrom(2, 0, 4.7, -3), "hunt", 102 C.wait(function() return G.mode == "push" end, "her hands on the door", 900) frames(10) check(B[2].Story.G.mode == "push" and B[2].Story.G.door == "K", "Ben does not know") C.wait(function() return G.mode ~= "push" end, "her to give up", 2400) frames(20) print("gave up:", G.mode, B[2].UI.lastToast, "grip", string.format("%.1f %.1f", B[2].Story.X.grip, B[3].Story.X.grip)) check(B[2].Story.meta.medals.door and B[3].Story.meta.medals.door and not B[1].Story.meta.medals.door, "medals") check(B[2].Story.X.grip > 3, "not shared")
	-- a throw is the same for everybody, and the host sends her
	B[2].Story.lean() B[3].Story.lean() B[2].Story.X.carry = 2 put(B[2], 0, 0) B[2].E.P.yaw, B[2].E.P.pitch = math.pi / 2, 0.2 G.mode, G.path, G.cool = "drift", {}, 9 B[2].Story.throw() C.wait(function() for _, b in B do if not b.Story.X.landed[2] then return false end end return true end, "the tin to land", 1200)
	local p = {} for i, b in B do local t = b.E.things.throw2 local q = (t.cf or t.inst:GetPivot()).Position / b.L.SCALE p[i] = string.format("%.2f %.2f", q.X, q.Z) end print("landed at", table.concat(p, " | "), "she", G.mode) check(p[1] == p[2] and p[2] == p[3], "in different places") check(G.mode == "search", "not lured")
elseif what == "late" then
	-- somebody comes in while the others are in 1958, one of them leaves in the middle, and the one who opened the shift goes first
	local B = open(2, dark({ step = "c4b_past", f = { met = 2, cellar = true, safe = true, latched = true, fire = true, iron = true, down = true }, ev = { "statement", "ledger" }, p = { 3, 16.1, math.pi } }), true)
	for _, b in B do C.wait(function() return b.Story.X.past and not b.Story.busy end, "1958 for " .. b.name, 1500) end frames(10) check(#B[1].M.require("Family").here() == 0 and #B[1].M.require("Family").here(true) == 1, "Ada sees Ben in 1958") print("rows:", B[1].UI.familyRows[1].Text)
	C.past(B[1]) frames(20) print("Ada is back, and waits:", B[1].UI.goal.Text, "|", B[1].UI.sub.Text) check(B[1].S().step == "c4b_past", "did not wait") check(string.find(B[1].UI.sub.Text, "1958") ~= nil, "waiting for nobody")
	local c = C.join(103, "Cy") task.wait(0.1) c.press("Play together, up to 3 players") C.wait(function() return c.has("Ada, 2 of 3, already inside") end, "the shift") c.press("Ada, 2 of 3, already inside") c.press("Go inside") C.wait(function() return c.inside() and c.Story.X.past ~= nil and not c.Story.busy end, "Cy in 1958", 1500) print("Cy came in, and is in 1958 too:", c.UI.room.Text)
	C.past(B[2]) frames(20) check(B[1].S().step == "c4b_past", "did not wait for Cy") C.drop(c) C.wait(function() return B[1].S().step == "c4b_up" and B[2].S().step == "c4b_up" end, "going on without Cy", 900) C.settle() print("Cy has gone; they go on:", B[1].S().step, B[2].S().step, "| different", #C.same(), table.concat(C.same(), "; "))
	-- the host leaves while the other is still away
elseif what == "gone" then
	local B = open(2, dark({ step = "c4b_past", f = { met = 2, cellar = true, safe = true, latched = true, fire = true, iron = true, down = true }, ev = { "statement", "ledger" }, p = { 3, 16.1, math.pi } }), true)
	for _, b in B do C.wait(function() return b.Story.X.past and not b.Story.busy end, "1958 for " .. b.name, 1500) end C.past(B[2]) frames(20) local b = B[2] C.drop(B[1]) C.wait(function() return b.S().step == "c4b_up" end, "going on without the host", 900) print("the host left in 1958:", b.S().step, b.E.P.room)
end
print(what, "wrong", wrong, "errors", C.errs()) process.exit(0)
