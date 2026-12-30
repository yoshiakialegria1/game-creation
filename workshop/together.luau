local process, task = require("@lune/process"), require("@lune/task")
local C = require("./coop")
local n = tonumber(process.args[1]) or 3
task.delay(165, function() print("too slow", C.bots[1] and C.bots[1].S().step) for _, b in C.bots do print(b.name, b.S().step, b.Story.busy, b.UI.talking, b.UI.panelOpen, b.UI.card.Visible) end C.errs() process.exit(1) end)
local names = { "Ada", "Ben", "Cy", "Dee" }
local B = {} for i = 1, n do B[i] = C.join(100 + i, names[i]) end
task.wait(0.2)
-- the lobby
B[1].press("Play together, up to 3 players") B[1].press("Open a shift for my family") C.wait(function() return B[1].has("Begin a new shift") end, "the lobby")
for i = 2, n do B[i].press("Play together, up to 3 players") C.wait(function() for _, b in B[i].UI.buttons do if string.find(b.text, "Ada, ") then return true end end end, "the list") for _, b in B[i].UI.buttons do if string.find(b.text, "Ada, ") then B[i].go(b.press) break end end C.wait(function() return B[i].has("You are " .. ({ "Daniel", "Nell", "Theo" })[i]) end, "a role") end
if n == 3 then B[4] = C.join(104, "Dee") B[4].press("Play together, up to 3 players") task.wait(0.3) local seen = 0 for _, b in B[4].UI.buttons do if string.find(b.text, "Ada") then seen += 1 end end print("a fourth player sees the full family:", seen, "and can open another:", B[4].has("Open a shift for my family") ~= nil) table.remove(C.bots, 4) B[4].gone = true B[4] = nil end
if n >= 2 then -- swap roles and back
	if n == 2 then B[2].press("Play as Theo") C.wait(function() return B[2].has("You are Theo") end, "the son") B[2].press("Play as Nell") C.wait(function() return B[2].has("You are Nell") end, "the daughter") end
end
B[1].press("Begin a new shift") C.wait(function() for _, b in B do if not b.inside() then return false end end return true end, "everybody inside")
C.settle() C.all("c1_ppe")
for _, b in B do io = b.Story.role print(b.name, b.Story.role, b.S().p[1], string.format("%.2f %.2f", b.E.P.x, b.E.P.z)) end
local at = 0
local function who() at = at % #B + 1 return B[at] end -- everybody takes a turn
local T = B[1].T
local function step(id, s, f) local b = who() local l = b.use(id) if f then f(b) end b.idle() for _ = 1, 100 do if b.S().step == s then break end task.wait() end if b.S().step ~= s then print(id, 'used by', b.name, 'label', l, 'talking', b.UI.talking, 'panel', b.UI.panelOpen and b.UI.panelTitle, 'busy', b.Story.busy, 'line', b.UI.line.Text) end C.all(s) C.settle() local bad = C.same() if #bad > 0 then print("different at", s, table.concat(bad, "; ")) end return b end
local function exam(kind, id, s) -- two of them fill in the same form
	local a, b = who(), who() a.use(id) if #B > 1 then b.use(id) end
	local X = T.EXAM[kind] local half = 0
	for i, k in X.order do local q = X.sites[k] local w = if i % 2 == 0 and #B > 1 then b else a w.press(q.name) w.press(if kind == "internal" then "Copy film to file" else "Photograph") w.press(q.options[q.right]) for _ = 1, 12 do task.wait() end end
	C.wait(function() for _, x in a.UI.buttons do if x.text == X.sign then return not x.off end end end, "a full form") a.press(X.sign) a.idle() C.all(s) C.settle() local bad = C.same() if #bad > 0 then print("different at", s, table.concat(bad, "; ")) end
	for _, x in B do if x.UI.panelOpen then x.fail("a stale form is open") end end
end
step("gown", "c1_bell")
step("bennett", "c1_book", function(b) for _ = 1, 600 do if b.UI.panelOpen then break end if b.UI.talking then b.UI.next() end task.wait() end
	if #B > 1 then local o = B[if b == B[1] then 2 else 1] C.wait(function() return string.find(o.stand("bennett").label() or "", "busy") end, "busy label") end
	for i, v in { "Agrees", "Discrepancy", "Discrepancy", "Agrees", "Agrees" } do b.press(v, i) end b.press("Sign the intake sheet") end)
step("book", "c1_ward", function(b) b.press("Close") end) step("ward", "c1_prep") step("table", "c1_exam", function(b) for _, q in T.PRELIM do b.press(q.options[q.right]) end b.press("Sign the preliminary record") end)
exam("external", "table", "c1_phone") step("phone", "c2_ward") print("chapter 2, notes", B[1].S().good .. "/" .. B[1].S().asked, "last caption", B[#B].UI.lastCaption)
step("ward", "c2_exam") exam("internal", "films", "c2_spec")
step("tray", "c2_log", function(b) b.press("Fluoride tube", 1) b.press("Formalin jar", 2) b.press("Paper envelope", 3) b.press("24-117") b.press("Seal and sign") end)
step("fridge", "c2_slide", function(b) b.press("Shelve the specimens") end)
step("stain", "c2_micro", function(b) for _, t in { "Fix the tissue in formalin", "Cut a thin section", "Stain: haematoxylin, then eosin", "Mount under a cover slip" } do b.press(t) end end)
step("micro", "c2_back", function(b) b.Story.setFocus(0.68) task.wait(0.05) b.press("Vital reaction. Inflammatory cells along a cut made in life") end)
step("ward", "c2_cold") who().use("d6") C.settle() step("klog", "c3_lab", function(b) b.press("Close") end)
step("labpc", "c3_files", function(b) for i, l in T.LABS do b.press(T.TAGS[l.tag], i) end b.press("Submit review") b.press("File the results") end)
for i, k in { "b61", "b74", "b89" } do local b = who() b.use(k) b.press("Close") for _ = 1, 20 do task.wait() end end C.all("c3_pat") C.settle()
step("etab", "c3_staff", function(b) for _, q in T.PATTERN do if q.shared then b.press(q.text) end end b.press("Write the comparison") end)
step("cabinet", "c3_cctv", function(b) b.press("Close") end)
step("cctv", "c3_ward", function(b) b.press("Live, autopsy room") b.press("Step back") b.idle() b.press("Close the casebook") end)
step("ward", "c4_exit") for _, b in B do if not (b.E.P.light and b.S().batt > 90) then b.fail("no torch") end end
step("exit", "c4_fuse") step("fuse", "c4_gen")
step("gen", "c4_pow", function(b) b.press("Fit main fuse") b.press("Open fuel valve") for i = 0, 3 do b.press("Prime pump, gauge " .. i .. " of 4") end b.press("Start") end)
step("pow", "c4_cam", function(b) b.press(T.PWR.door .. ": off") b.press(T.PWR.cctv .. ": off") b.press("Close") end)
step("cctv", "c4_draw", function(b) b.press(b.L.CAMS.K.name) b.press("Step back") end) step("d9", "c4_locker") step("lockerW", "c4_find", function(b) b.idle() b.press("Close") end)
do local a, b = who(), who() a.use("drawerO") a.press("Close") b.use("b58") b.press("Close") end C.settle()
-- the cellar
step("cellar", "c4b_boiler") for _, b in B do if b.E.doors.S.locked then b.fail("cellar locked") end end
step("firebox", "c4b_shutter", function(b) for _ = 1, 400 do if b.UI.panelOpen then break end if b.UI.talking then b.UI.next() end task.wait() end b.press("Close") end)
if #B == 1 then who().use("poker") step("chain", "c4b_safe") else -- one holds the chain, the other goes under
	local a, b = who(), who() a.E.P.move = 0 a.use("chain") C.wait(function() return b.E.doors.V.open > 0.9 end, "the shutter to rise for " .. b.name) print("chain:", a.UI.goal.Text, "/", b.UI.familyRows[1].Text, "/", b.UI.sub.Text)
	b.use("lever") C.all("c4b_safe") C.settle() if a.Story.X.chain or a.E.P.rooted then a.fail("still holding the chain") end
	for _, x in B do if x.E.doors.V.want ~= 1 then x.fail("shutter shut") end end
end
if #B == 1 then local b = B[1] b.use("cctv") b.press(b.L.CAMS.V.name) task.wait(0.1) if not b.Story.X.know then b.fail("no number") end b.press("Step back") b.idle() b.use("safe") C.open(b)
else -- one stands at the safe, the other reads the number off the camera
	local a, b = who(), who() b.use("cctv") b.press(b.L.CAMS.V.name) for _ = 1, 20 do task.wait() end if b.Story.X.know then b.fail("the number is there with nobody at the safe") end print("camera, nobody there:", b.UI.camNote.Text)
	a.E.P.x, a.E.P.z, a.E.P.room = 3, 16.1, "V" C.wait(function() return b.Story.X.know end, "the number") print("camera:", b.UI.camNote.Text) b.press("Tell the others the number") for _ = 1, 20 do task.wait() end print("told:", a.UI.lastCaption) if not a.Story.X.know then a.fail("was not told") end
	b.press("Step back") a.use("safe") C.open(a) for _ = 1, 400 do if a.UI.panelTitle ~= "The records safe" and a.UI.panelOpen then break end if a.UI.talking then a.UI.next() end task.wait() end a.press("Close")
end
if #B == 1 then for _ = 1, 400 do if B[1].UI.panelTitle ~= "The records safe" and B[1].UI.panelOpen then break end if B[1].UI.talking then B[1].UI.next() end task.wait() end B[1].press("Close") end
C.all("c4b_past") C.pastAll(B) C.all("c4b_up") C.settle() local bad = C.same() print("back from 1958: different", #bad, table.concat(bad, "; "))
-- the gathering
B[1].E.P.x, B[1].E.P.z = -3, -2.4 if #B > 1 then for _ = 1, 60 do task.wait() end if B[1].S().step ~= "c4b_up" then B[1].fail("did not wait") end task.wait(0.5) print("waiting:", B[1].UI.sub.Text) end
for i, b in B do b.E.P.x, b.E.P.z = -3 + i * 0.6, -2.4 end C.all("c5_last") C.settle()
for _, b in B do io = string.format("%.2f %.2f", b.E.P.x, b.E.P.z) print("last examination", b.name, io) end
exam("final", "table", "c5_board")
do local a, b = who(), who() a.use("desk") if #B > 1 then b.use("desk") end a.press(T.EV.margin[1], 1) for _ = 1, 15 do task.wait() end (if #B > 1 then b else a).press(T.EV.weights[1], 2) for _ = 1, 15 do task.wait() end a.press(T.EV.statement[1], 3) for _ = 1, 15 do task.wait() end a.press("Take it to the autopsy room") a.idle() end C.all("c5_bell") C.settle()
step("book", "c5_rep", function(b) b.press("Write beside her name: did not leave") end)
local bad = C.same() print("before the report: different", #bad, table.concat(bad, "; "), "notes", B[1].S().good .. "/" .. B[1].S().asked)
do local b = who() b.use("table") local V = { 2, 4, 4, 4, 2 } for i, q in T.REPORT do local o = q.options[V[i]] local t = 0 for j = 1, i do if table.find(T.REPORT[j].options, o) then t += 1 end end b.press(o, t) end b.press("Sign the report") end
C.wait(function() for _, b in B do if not (b.UI.card.Visible and #b.UI.buttons >= 3) then return false end end return true end, "the ending for all") print("ending", B[#B].UI.cardTitle)
B[#B].press("Walk out into the morning") B[#B].idle() C.all("c6_out") C.settle()
step("exit", "c6_yard") for _, b in B do if b.E.doors.X.want ~= 1 then b.fail("exit shut") end end step("bennettY", "c6_gate")
do local b = who() b.use("gate") for _ = 1, 900 do local all = true for _, x in B do all = all and x.UI.card.Visible and x.UI.cardTitle == "The Last Examination" if x.UI.talking then x.UI.next() end end if all then break end task.wait() end end
for _, b in B do b.press("Return to title") end task.wait(0.4)
for _, b in B do if b.Story.started then b.fail("still playing") end if not b.has("Play together, up to 3 players") then b.fail("no title") end end
local total = 0 for k, v in C.sent do total += v end print("messages", total, "bytes", C.bytes) for k, v in C.sent do print("  " .. k, v) end
-- and the shift can be taken up again
B[1].press("Play together, up to 3 players") B[1].press("Open a shift for my family") C.wait(function() return B[1].has("Continue together, " .. T.CH.c5[2]) end, "the saved shift")
print("done", n, "players, errors", C.errs()) process.exit(0)
