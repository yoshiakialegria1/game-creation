-- the ten additions, one player: lune run ten.luau throw|door|place|medals|past|cellar
local process, task = require("@lune/process"), require("@lune/task")
local what = process.args[1] or "place"
local M = require("./mock") M.noImages = true M.start()
local E, Story, UI, L, T, P, X, G = M.E, M.Story, M.UI, M.L, M.T, M.E.P, M.Story.X, M.Story.G
math.randomseed(3) task.delay(70, function() print("too slow") process.exit(1) end)
E.CFG.fast = true
local function S() return Story.state() end
local bad = 0 local function check(ok, t) if not ok then bad += 1 print("  WRONG:", t) end end
local function start(step, p, more) Story.busy = false E.frozen = false UI.hidePanel() UI.hideCard() local s = { step = step, torch = true, power = { "cctv", "door" }, f = { met = 2, tip = 2, hid = true, hunted = true, cellar = true, down = true }, ev = { "statement", "ledger" }, p = p } for k, v in more or {} do s[k] = v end Story.begin(s) M.step(0.02) end
local function put(x, z) P.x, P.z = x, z P.room = E.roomAt(x, z) P.floor = E.floorAt(x, z) end
local function run(sec, f) local t = 0 while t < sec do M.step(1 / 60) t += 1 / 60 task.wait() if f and f(t) then return t end end return nil end
local function hot(id) for _, h in E.hots do if h.id == id then return h end end end
local function press(t) for _, b in UI.buttons do if b.text == t then task.spawn(b.press) task.wait(0.03) return true end end return false end
if what == "place" then
	-- every spot comes up, about as often as the others, and the four figures are always four figures
	local count, codes = {}, {}
	for seed = 1, 600 do S().seed = seed for kind, name in { tags = "tag", batt = "batt", throw = "throw" } do for i, alts in L.MOVES[kind] do local k = X.pick(name .. i, #alts) count[name .. i] = count[name .. i] or {} count[name .. i][k] = (count[name .. i][k] or 0) + 1 end end
		local h = X.pick("her", 3) count.her = count.her or {} count.her[h] = (count.her[h] or 0) + 1 local c = X.code() check(c >= 1000 and c <= 9999 and c % 1 == 0, "code " .. c) codes[c] = true end
	local lo, hi = 1, 0 for k, c in count do local n = 0 for _, v in c do n += v end for _, v in c do lo, hi = math.min(lo, v / n * #c), math.max(hi, v / n * #c) end end
	local n = 0 for _ in codes do n += 1 end print(string.format("evenness from %.2f to %.2f of what is fair, different numbers %d of 600", lo, hi, n)) check(lo > 0.75 and hi < 1.3, "uneven")
	start("c4_cam", { 9, 0, 0 }, { seed = 77 }) local a = {} for i = 1, 11 do a[i] = table.concat(L.HOTS["tag" .. i].min, ",") end start("c4_cam", { 9, 0, 0 }, { seed = 77 }) for i = 1, 11 do check(a[i] == table.concat(L.HOTS["tag" .. i].min, ","), "tag " .. i .. " moved") end
	-- a thing lies where its hot is
	for _, seed in { 1, 5, 9, 300 } do start("c4_cam", { 9, 0, 0 }, { seed = seed }) for i = 1, 3 do local h, m = L.HOTS["batt" .. i], E.things["batt" .. i] local q = m.inst:GetPivot().Position / L.SCALE check(math.abs(q.X - (h.min[1] + h.max[1]) / 2) < 0.2 and math.abs(q.Z - (h.min[3] + h.max[3]) / 2) < 0.2, "batteries " .. i .. " are elsewhere") end end
	start("c4_cam", { 9, 0, 0 }, { seed = 5 }) S().batt = 20 local h = hot("batt3") check(h.label() ~= nil, "no batteries") h.act() M.step(0.02) check(S().batt > 49 and h.label() == nil and not E.shown("batt3"), "batteries")
elseif what == "throw" then
	E.CFG.story = false
	start("c4_cam", { 9, 0, 0 }, { seed = 12 }) M.step(0.02)
	check(hot("throw1").label() ~= nil, "nothing to pick up") hot("throw1").act() check(X.carry == 1 and not E.shown("throw1") and hot("throw1").label() == nil, "not picked up") check(string.find(hot("throw2").label(), "full") ~= nil, "two at once")
	put(0, 0) P.yaw, P.pitch = -math.pi / 2, 0.1 P.still = 9 G.x, G.z, G.cool, G.path, G.mode = -11, 0, 5, {}, "drift" M.step(0.02) print("prompt:", UI.prompt.Text)
	Story.throw() check(X.carry == nil, "still in the hand") do local t = os.clock() while X.flying[1] and os.clock() - t < 5 do task.wait() end end print("she goes to:", G.mode, #G.path > 0 and string.format("%.1f %.1f", G.path[#G.path][1], G.path[#G.path][2]), "medal", Story.meta.medals.throw) check(G.mode == "search" and Story.meta.medals.throw, "she did not hear it")
	-- a hundred throws in every direction: they always come down, and never on the far side of a wall
	local far, inside, spots = 0, 0, { { 0, 0 }, { -3, -2.5 }, { 4.7, -4 }, { 9, 5.6 }, { 9, 13.5 }, { 3, 15 }, { 9, 9 }, { -8.75, 2.6 }, { 12.8, 0 } }
	local from = {}
	for batch = 1, 14 do
		for k = 1, 6 do local s = spots[(batch * 6 + k) % #spots + 1] put(s[1], s[2]) P.yaw, P.pitch = math.random() * 6.28, math.random() * 2.4 - 1.2 X.carry, X.landed[k] = k, nil from[k] = s Story.throw() end
		local t = os.clock() while next(X.flying) and os.clock() - t < 5 do task.wait() end check(next(X.flying) == nil, "still in the air")
		for k = 1, 6 do local t = E.things["throw" .. k] local q, s = (t.cf or t.inst:GetPivot()).Position / L.SCALE, from[k]
			local wall = false for _, b in L.WALLS do if q.X > b[1] and q.X < b[3] and q.Z > b[2] and q.Z < b[4] then wall = true end end check(not wall, string.format("in a wall %.2f %.2f from %.1f %.1f", q.X, q.Z, s[1], s[2])) check(math.abs(q.Y - E.floorAt(q.X, q.Z)) < 0.2, string.format("not on the floor %.2f at %.1f %.1f", q.Y, q.X, q.Z)) local d = math.sqrt((q.X - s[1]) ^ 2 + (q.Z - s[2]) ^ 2) far = math.max(far, d)
			if batch < 2 then print(k, string.format("%.1f %.1f -> %.1f %.1f %.1f", s[1], s[2], q.X, q.Y, q.Z), E.roomAt(q.X, q.Z), X.carry, X.landed[k]) end
			check(E.roomAt(q.X, q.Z) == E.roomAt(s[1], s[2]) or #X.rooms(E.roomAt(q.X, q.Z)) ~= 1 or #X.rooms(E.roomAt(s[1], s[2])) ~= 1 or E.roomAt(s[1], s[2]) == "C", "from " .. E.roomAt(s[1], s[2]) .. " to " .. E.roomAt(q.X, q.Z) .. " with the doors shut") end
	end
	print(string.format("farthest throw %.1f m", far))
	-- nothing to throw in the quiet chapters, and nothing at all when nobody pursues you
	E.CFG.story = true start("c4_cam", { 9, 0, 0 }) check(string.find(hot("throw1").label(), "Look") ~= nil, "throwing in story mode")
elseif what == "door" then
	E.CFG.story = false
	local function hold(role, diff, twice)
		E.CFG.role, E.CFG.diff = role, diff start("c4_cam", { 4.7, -2.0, math.pi }, { role = role, seed = 3 }) Story.meta.medals.door = nil Story.strong = 1e9
		put(4.7, -1.95) P.yaw = math.pi P.still = 9 for _, d in E.doors do d.open, d.want = 0, 0 end M.step(0.02) check(X.canLean(), "no door to hold") local prompt = UI.prompt.Text
		Story.lean() check(X.lean == "K" and P.rooted, "does not lean") M.step(0.02)
		G.x, G.z, G.cool, G.path, G.mode, G.prey, G.on = 2, 0, -1, X.wayFrom(2, 0, 4.7, -3), "hunt", M.services.Players.LocalPlayer.UserId, true
		local said, pushed = "", 0 local t = run(20, function() P.still = 0 if G.mode == "push" then pushed += 1 / 60 said = UI.goal.Text .. " / " .. UI.sub.Text end return (pushed > 0 and G.mode ~= "push") or not X.lean end)
		print(role, diff, "held", string.format("%.1f s", pushed), "lean", X.lean, "medal", Story.meta.medals.door, "she is", G.mode, "|", prompt, "|", said)
		return X.lean ~= nil
	end
	check(hold("father", 2), "the father could not hold it on Normal") check(hold("father", 3), "nor on Hard") check(hold("daughter", 2), "the daughter could not hold it") check(not hold("son", 3), "the son held it on Hard")
	-- torn open: she comes in
	local t = run(8, function() return Story.busy or (P.hide and P.hide.held) end) print("then she is with him after", t and string.format("%.1f s", t) or "never", "door open", E.doors.K.open > 0.5)
	for _ = 1, 400 do if not Story.busy and not P.hide then break end task.wait() end
	-- a step lets go, and the key you were already holding does not
	E.CFG.role = "father" E.CFG.story = false start("c4_cam", { 4.7, -2, math.pi }) put(4.7, -1.95) for _, d in E.doors do d.open, d.want = 0, 0 end G.x, G.z, G.cool = -12, 0, 99 M.UIS.keys.W = true M.step(0.02) put(4.7, -1.95) Story.lean() run(0.3) check(X.lean == "K", "let go too soon") M.UIS.keys.W = nil run(0.1) check(X.lean == "K", "let go by itself") M.UIS.keys.S = true run(0.1) check(not X.lean and not P.rooted, "a step does not let go") M.UIS.keys.S = nil
	-- she opens doors that nobody holds, and does not walk through shut ones
	start("c4_cam", { 11, -3, 0 }) put(11, -4.5) P.still = 9 local through = 0 for _, r in { { -3, -3 }, { 4.7, -4 }, { 1.5, 2.6 }, { 10, 3 }, { 9.5, 14.5 }, { -7, 2.8 }, { -11.5, 3 }, { -11, -3 }, { 0, 0 } } do
		for _, d in E.doors do d.open, d.want, d.locked = 0, 0, nil end G.mode, G.cool, G.path, G.deaf = "drift", 99, X.wayFrom(G.x, G.z, r[1], r[2]), 99 local n = #G.path
		local t = run(60, function() for _, d in E.doors do local b = d.box if d.open < 0.5 and d.kind ~= "lift" and G.x > b[1] and G.x < b[3] and G.z > b[2] and G.z < b[4] then through += 1 end end return #G.path == 0 or math.abs(G.x - r[1]) + math.abs(G.z - r[2]) < 0.3 end) check(t ~= nil and math.abs(G.x - r[1]) + math.abs(G.z - r[2]) < 0.4, string.format("she did not reach %.1f %.1f, stands at %.1f %.1f %s", r[1], r[2], G.x, G.z, G.mode)) end
	print("walked through a shut door", through, "times") check(through == 0, "through a door")
	-- the shutter is down: she cannot follow into the archive, and gives up
	start("c4b_shutter", { 3, 15, 0 }) put(3, 15) for _ = 1, 3 do M.step(0.02) end G.x, G.z, G.cool, G.deaf, G.mode, G.path = 9, 13.5, 99, 99, "drift", X.wayFrom(9, 13.5, 3, 15) local was = false local t = run(12, function() was = was or G.mode == "push" return was and G.mode ~= "push" end) print("at the shutter", was, "gives up after", t and string.format("%.1f", t), "now at", string.format("%.1f %.1f", G.x, G.z)) check(was and t, "the shutter")
elseif what == "medals" then
	local function got() local l = {} for k in Story.meta.medals do table.insert(l, k) end table.sort(l) return table.concat(l, " ") end
	E.CFG.story = true Story.begin() task.wait() Story.busy = false Story.meta.tags = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } Story.pickTag(11) check(got() == "tags", got())
	S().asked, S().good, S().ent = 38, 38, 0 Story.meta.ends["truth.full"] = true X.atEnd("truth") print("story mode, all notes:", got()) check(got() == "notes tags truth", "story mode")
	E.CFG.story, E.CFG.diff = false, 2 X.atEnd("final") check(got() == "clean notes tags truth", "clean: " .. got()) E.CFG.diff = 3 X.atEnd("official") check(string.find(got(), "hard") ~= nil, "hard: " .. got())
	Story.meta.medals = {} S().f.cut = true X.atEnd("truth") check(got() == "tags truth", "from a later chapter: " .. got()) S().f.cut = nil S().ent = 2 X.atEnd("final") check(not Story.meta.medals.clean, "caught, and still clean")
	for _, e in T.ENDS do Story.meta.ends[e.key] = true end X.atEnd("final") check(Story.meta.medals.ends, "all endings")
	-- old saves are given what they had already earned
	Story.setMeta({ ends = { ["truth.open"] = true }, tags = { 1, 2, 3 }, finds = { "father", "son", "daughter" } }) check(got() == "pages truth", "old save: " .. got())
	Story.toTitle() local l = {} for _, b in UI.buttons do table.insert(l, b.text) end print(table.concat(l, " | ")) check(press("Medals, 2 of 12"), "no medals on the title") check(UI.panelTitle == "Medals", "list") press("Back")
	-- outfits: three tags open the second jacket and the white torch
	check(press("Outfits"), "no outfits") l = {} for _, b in UI.buttons do table.insert(l, (if b.off then "(" .. b.text .. ")" else b.text)) end print(table.concat(l, " | "))
	local jackets = 0 for _, b in UI.buttons do if not b.off then jackets += 1 end end check(jackets == 5, "open: " .. jackets) for _, b in UI.buttons do if b.text == "Cold white torch" then b.press() end end check(E.CFG.beam == 2, "torch") press("Back") E.CFG.jacket = 4 X.dressed() check(E.CFG.jacket == 1 and E.CFG.beam == 2, "unearned jacket")
	for _, k in { "father", "daughter", "son" } do E.CFG.role = k Story.toTitle() press("Outfits") l = {} for _, b in UI.buttons do table.insert(l, b.text) end print(" ", k, table.concat(l, " | ")) press("Back") end
elseif what == "past" then
	E.CFG.story = true local last Story.onSave = function(s) last = { step = s.step, x = s.p[1], z = s.p[2] } end
	task.spawn(function() while true do local ok, e = pcall(M.step, 1 / 60) if not ok then print("FRAME", e) process.exit(1) end task.wait() end end)
	local function calm() local n = 0 for _ = 1, 3000 do if UI.talking then n = 0 if #UI.buttons > 0 then UI.choose(2) else UI.next() end elseif Story.busy or UI.card.Visible then n = 0 else n += 1 if n > 10 then return end end task.wait() end check(false, "stuck") end
	local function begin(s) UI.hidePanel() Story.begin(s) task.wait() end
	local base = { step = "c4b_past", torch = true, power = { "cctv", "door" }, f = { cellar = true, safe = true, wedged = true, iron = true, fire = true, tk2 = true }, ev = { "statement", "ledger" }, p = { 3, 16.1, math.pi }, seed = 40 }
	begin(table.clone(base)) for _ = 1, 600 do if X.past and not Story.busy then break end task.wait() end calm() check(X.past and P.room == "T", "a save made in 1958 does not go back there") print("in the Home: save says", UI.room.Text, UI.time.Text, "| goal", UI.goal.Text, "/", UI.sub.Text, "| torch", P.light, "tall", P.tall, "power", UI.powerBox.Visible)
	Story.torch() Story.throw() Story.lean() Story.ability() Story.call(1) Story.calls() Story.point() Story.book() check(not P.light and not X.lean and not UI.panelOpen, "something from the present works in 1958")
	-- out through the pause menu, and back in
	Story.settings(true) check(press("Save and return to title"), "no way out") task.wait(0.1) check(not Story.started and not X.past and not E.only and not E.view.old, "the title is still in 1958") print("saved at", last.step, last.x, last.z) check(last.step == "c4b_past" and last.z > 16, "saved in the wrong place")
	-- in the middle of a scene
	begin(table.clone(base)) for _ = 1, 600 do if X.past and not Story.busy then break end task.wait() end calm() local before = {} for id, d in E.doors do before[id] = d.want end
	for _, s in { { "vane", "water" }, { "tap", "bring" }, { "vane", "desk" }, { "desk58", "phone" }, { "phone58", "book" } } do task.spawn(hot(s[1]).act) for _ = 1, 900 do if X.past.stage == s[2] and not Story.busy then break end if UI.talking then if #UI.buttons > 0 then UI.choose(1) else UI.next() end end task.wait() end check(X.past.stage == s[2], "stage " .. s[2]) calm() end print("Friday:", UI.room.Text, UI.time.Text, "|", UI.goal.Text, "| lights", string.format("%.2f", E.ROOMS.C.power), "cellar", E.ROOMS.U.power) local vis = {} for n in E.things do if E.shown(n) and (string.find(n, "^tag") or string.find(n, "^batt") or string.find(n, "^throw") or table.find({ "Ward", "WardK", "Bennett", "Ruth", "Daniel", "body", "flat", "gurR", "gurBody", "Hand", "box61", "box74", "box89" }, n)) then table.insert(vis, n) end end check(#vis == 0, "to be seen in 1958: " .. table.concat(vis, ","))
	-- the lot of the others moves on without you
	S().step = "c4b_up" for _ = 1, 200 do if not X.past then break end task.wait() end check(not X.past and P.room == "V", "not brought back") calm() for id, w in { S = 0, K = 0 } do check(E.doors[id].want == w, "door " .. id) end print("brought back:", P.room, "doors", E.doors.V.want, "seen again", E.shown("batt1"), "torch", P.light)
elseif what == "cellar" then
	E.CFG.story = false E.CFG.fast = true
	-- hiding in the cellar, and coming out of it
	for _, id in { "hideU", "hideV" } do start("c4b_shutter", { 9, 13.5, 0 }, { f = { cellar = true, latched = true, met = 2, hid = true, down = true } }) G.on = false G.x, G.z, G.cool = -12, 0, 99 local h = hot(id) check(string.find(h.label() or "", "Hide") ~= nil, id) put((h.min[1] + h.max[1]) / 2, (h.min[3] + h.max[3]) / 2) h.act() M.step(0.02) check(P.hide and P.hide.id == id, "not hidden in " .. id) run(0.2) local c = workspace and nil print(" ", id, "eye at", string.format("%.2f", M.env.workspace.CurrentCamera.CFrame.Position.Y / L.SCALE)) check(math.abs(M.env.workspace.CurrentCamera.CFrame.Position.Y / L.SCALE - (L.LOW + (if id == "hideU" then 0.62 else 0.42))) < 0.1, "eye height") Story.use() M.step(0.02) check(not P.hide, "cannot come out") end
	-- walking down the stairs: the floor falls three metres without a jump
	start("c4b_boiler", { 9, 5.6, math.pi }) E.CFG.story = true put(9, 5.7) E.doors.S.want, E.doors.S.open = 1, 1 P.yaw, P.pitch = math.pi, 0 M.UIS.keys.W = true local y, jump = P.floor, 0 local t = run(12, function() jump = math.max(jump, math.abs(P.floor - y)) y = P.floor return P.z > 12.4 end) M.UIS.keys.W = nil print("down the stairs in", t and string.format("%.1f s", t), "floor", P.floor, "largest step", string.format("%.3f", jump), "room", P.room) check(t and P.floor == L.LOW and jump < 0.09, "the stairs")
	-- the safe: a wrong number, four wheels, the handle
	start("c4b_safe", { 3, 16.1, math.pi }, { f = { cellar = true, latched = true, met = 2, blog = true, down = true } }) hot("safe").act() local wheels = 0 for _, b in UI.buttons do if #b.text == 1 then wheels += 1 end end check(wheels == 4, "wheels " .. wheels) press("Try the handle") check(UI.panelOpen and not S().f.safe, "opened by 0000") for i = 1, 4 do for _ = 1, 10 do UI.buttons[i].press() end end press("Step back")
	print("safe:", UI.sub.Text, "| goal", X.goal()) X.know = true check(X.goal() == nil, "goal")
	-- the marker leads the way, room by room
	E.CFG.guide = true E.CFG.story = true local way = {} for _, c in { { "c4b_boiler", -3, -3 }, { "c4b_boiler", 0, 0 }, { "c4b_boiler", 9, 3 }, { "c4b_boiler", 9, 9 }, { "c4b_boiler", 9, 13 }, { "c4b_safe", 9, 13 }, { "c4b_up", 3, 15 }, { "c4b_up", 9, 13 }, { "c4b_up", 9, 9 }, { "c4b_up", 9, 3 }, { "c4b_up", 0, 0 } } do start(c[1], { 0, 0, 0 }, { f = { cellar = true, latched = true, down = true, fire = false } }) X.know = true put(c[2], c[3]) M.step(0.01) table.insert(way, c[1] .. " " .. P.room .. " " .. (UI.markText.Text or "")) end print(table.concat(way, ", "))
end
for _, e in M.errors do print("ERR", e) end
print(what, "wrong", bad, "errors", #M.errors, "warnings", #M.warns, M.warns[1] or "") process.exit(0)
