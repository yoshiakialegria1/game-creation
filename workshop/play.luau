local process, task, serde = require("@lune/process"), require("@lune/task"), require("@lune/serde")
local want = process.args[1]
local M = require("./mock")
if process.args[2] == "noimg" then M.noImages = true end
if process.args[2] == "nomesh" then M.noMesh = true end
if process.args[2] == "touch" then M.UIS.TouchEnabled, M.UIS.MouseEnabled = true, false end
local opt = process.args[2] or ""
local from = string.match(opt, "^from=(c%d%a?)$")
local snap, extras = opt == "snap", opt ~= "snap"
local role = string.match(opt, "^role=(%w+)$") or "father"
local fs = require("@lune/fs")
if from then local old = fs.isFile("meta.json") and fs.readFile("meta.json") if old then M.saved = old end end
M.start()
local E, Story, UI, T, L = M.E, M.Story, M.UI, M.T, M.L
E.CFG.fast, E.CFG.story = true, true
local log = {}
local function S() return Story.state() end
local function fail(m) print(want, "FAIL", m, S().step, "seen", #log) for _, e in M.errors do print("ERR", e) end process.exit(1) end
task.spawn(function() while true do local ok, e = pcall(M.step, 1 / 60) if not ok then fail("frame: " .. tostring(e)) end task.wait() end end)
task.delay(75, function() fail("too slow " .. tostring(UI.talking) .. tostring(Story.busy)) end)
local function go(f) task.spawn(function() local ok, e = xpcall(f, function(m) return tostring(m) .. debug.traceback() end) if not ok then table.insert(M.errors, e) end end) task.wait() end
local function press(text)
	for _, b in UI.buttons do
		if b.text == text then
			if b.off then fail("button is off: " .. text) end
			go(b.press) return
		end
	end
	local n = {} for _, b in UI.buttons do table.insert(n, b.text) end
	fail("no button " .. text .. " in " .. table.concat(n, " | "))
end
local pick = if want == "hand" then 1 else 2
local function idle()
	local calm = 0
	for _ = 1, 4000 do
		if #M.errors > 0 then fail("error") end
		if UI.talking then calm = 0 if #UI.buttons > 0 then UI.choose(pick) else UI.next() end
		elseif Story.busy or UI.card.Visible then calm = 0
		else calm += 1 if calm > 12 then return end end
		task.wait()
	end
	fail("stuck")
end
local function use(id)
	for _, h in E.hots do
		if h.id == id then
			local l = h.label() if not l then fail("not active: " .. id) end
			E.P.x, E.P.z, E.P.room = (h.min[1] + h.max[1]) / 2, (h.min[3] + h.max[3]) / 2, h.room
			task.spawn(function() local ok, e = xpcall(h.act, function(m) return tostring(m) .. debug.traceback() end) if not ok then table.insert(M.errors, e) end end)
			task.wait(0.02) return
		end
	end
	fail("no thing " .. id)
end
local function is(s) for _ = 1, 60 do if S().step == s then break end task.wait() end if S().step ~= s then fail("expected " .. s) end table.insert(log, s) end
local function exam(kind)
	local X = T.EXAM[kind]
	for _, k in X.order do local s = X.sites[k] press(s.name) press(if kind == "internal" then "Copy film to file" else "Photograph") press(s.options[s.right]) end
	press(X.sign) idle()
end
task.wait(0.1)
local function nth(text, n) local c = 0 for _, b in UI.buttons do if b.text == text then c += 1 if c == n then go(b.press) return end end end fail("no " .. text .. n) end
local starts = {}
local function copy(t) if type(t) ~= "table" then return t end local o = {} for k, v in t do o[k] = copy(v) end return o end
local SPAWN = { c2 = { -11.4, 3.9, 0 }, c3 = { 2.8, -0.6, 3.1416 }, c4 = { -3, -2.4, 0 }, c4b = { 8.7, 5.5, 3.1416 }, c5 = { -3, -2.4, 0 }, c6 = { -3, -2.5, 3.1416 } } -- a clear place to stand; the test itself jumps about
local function mark(c) if snap then starts[c] = copy(S()) local p = SPAWN[c] if E.hitSolid(p[1], p[2], 0.32) then fail("bad start for " .. c) end starts[c].p = p starts[c].warm = 0 starts[c].seed = 0 end end
local function tags(list) if extras and not from then for _, i in list do use("tag" .. i) task.wait(0.03) end end end
local chapters = {}
chapters.c1 = function()
	is("c1_ppe") use("gown") idle() is("c1_bell")
	if extras then for _, id in { "hideH", "hideG", "hideO", "mirror", "window" } do use(id) idle() end end tags({ 1, 9 })
	use("bennett") for _ = 1, 400 do if UI.panelOpen then break end if UI.talking then UI.next() end task.wait() end
	for i, v in { "Agrees", "Discrepancy", "Discrepancy", "Agrees", "Agrees" } do nth(v, i) end -- buttons repeat per line, so press by position
	press("Sign the intake sheet") idle() is("c1_book") use("bennett") idle() use("bennett") idle() use("book") press("Close") idle() is("c1_ward") use("ward") idle() is("c1_prep") use("ward") idle() use("table") for _, q in T.PRELIM do press(q.options[q.right]) end press("Sign the preliminary record") idle() is("c1_exam") use("table") exam("external") idle() is("c1_phone") use("phone") idle()
end
chapters.c2 = function()
	is("c2_ward") mark("c2")
	if extras then use("mirror") idle() if not S().f.mir then fail("mirror") end use("mirror") idle() use("cctv") press(L.CAMS.K.name) task.wait(0.2) press("Step back") idle() if not S().f.camK then fail("camera") end end tags({ 2, 7, 11 })
	use("ward") idle() is("c2_exam") use("films") exam("internal") is("c2_spec") use("tray") nth("Fluoride tube", 1) nth("Formalin jar", 2) nth("Paper envelope", 3) press("24-117") press("Seal and sign") idle() is("c2_log")
	use("fridge") press("Shelve the specimens") idle() is("c2_slide") use("stain") press("Mount under a cover slip") for _, t in { "Fix the tissue in formalin", "Cut a thin section", "Stain: haematoxylin, then eosin", "Mount under a cover slip" } do press(t) end idle() is("c2_micro") use("micro") Story.setFocus(0.68) task.wait(0.05) press("Vital reaction. Inflammatory cells along a cut made in life") idle() is("c2_back") use("table") idle() use("ward") idle() is("c2_cold") use("d6") idle() use("klog") press("Close") idle()
end
chapters.c3 = function()
	is("c3_lab") mark("c3")
	if extras then -- she is behind the glass of the laboratory door
		E.P.x, E.P.z, E.P.room, E.P.yaw, E.P.pitch = 1.5, -0.9, "C", math.pi, 0 task.wait(0.1) if not E.shown("Ruth") then fail("nobody behind the glass") end
		for _ = 1, 200 do if S().f.glass then break end task.wait() end if not S().f.glass or E.shown("Ruth") then fail("she stayed behind the glass") end
	end
	tags({ 3, 4, 10 })
	use("labpc") for i, l in T.LABS do nth(T.TAGS[l.tag], i) end press("Submit review") press("File the results") idle() is("c3_files")
	for _, k in { "b61", "b74", "b89" } do use(k) press("Close") idle() end is("c3_pat") use("etab") for _, q in T.PATTERN do if q.shared then press(q.text) end end press("Write the comparison") idle() is("c3_staff") use("d6") idle() use("cabinet") press("Close") idle() is("c3_cctv")
	use("cctv") press("Live, autopsy room") press("Step back") idle() press("Close the casebook") idle() is("c3_ward") Story.book("ph") for _, t in { "Documents", "Map", "Evidence" } do press(t) end press("Close") use("ward") idle()
end
local function find(id) for _, h in E.hots do if h.id == id then return h end end end
local spoken = {}
do local say = UI.say UI.say = function(l, ...) for _, x in l do spoken[x[2]] = x[1] end return say(l, ...) end end
chapters.c4 = function()
	is("c4_exit") mark("c4") tags({ 5, 6 })
	if extras then for _, id in { "fphoto", "fbook", "fbag" } do use(id) idle() end
	for _, id in { "icase", "npad" } do use(id) idle() if UI.panelOpen then press("Close") end end
		if role == "son" then use("duct1") for _ = 1, 100 do if UI.talking and #UI.buttons > 0 then break end task.wait() end UI.choose(1) for _ = 1, 200 do if UI.talking then UI.next() end task.wait() end press("Close") if P == nil and E.P.room ~= "E" then fail("duct " .. E.P.room) end else use("duct1") idle() end
		local n = #Story.meta.finds if n ~= 1 or Story.meta.finds[1] ~= role then fail("find " .. n) end end
	use("exit") idle() is("c4_fuse")
	use("fuse") idle() is("c4_gen") use("gen") press("Start") press("Fit main fuse") press("Open fuel valve") for i = 0, 3 do press("Prime pump, gauge " .. i .. " of 4") end press("Start") idle() is("c4_pow")
	use("pow") press(T.PWR.door .. ": off") press(T.PWR.cctv .. ": off") press(T.PWR.cold .. ": off") press("Close") idle() is("c4_cam") use("cctv") press(L.CAMS.K.name) press("Step back") idle() is("c4_draw") use("d9") idle() is("c4_locker") use("lockerW") idle() press("Close") idle() is("c4_find")
	use("drawerO") press("Close") if want ~= "unproven" then use("b58") press("Close") end
	use("cellar") idle()
end
local X = Story.X
local function stage(k) for _ = 1, 900 do if X.past and X.past.stage == k and not Story.busy then break end if UI.talking then if #UI.buttons > 0 then UI.choose(if string.find(UI.buttons[1].text, "Live through it") then 1 else pick) else UI.next() end end task.wait() end if not (X.past and X.past.stage == k) then fail("in 1958, expected " .. k .. " not " .. tostring(X.past and X.past.stage)) end idle() end
local function stand(x, z, y) E.P.x, E.P.z, E.P.room = x, z, E.roomAt(x, z) end
local function lookAt58(ids) for _, id in ids do use(id) idle() end end
local function past58()
	stage("sit") if E.P.room ~= "T" or not Story.X.past then fail("not in the Home") end
	if extras then lookAt58({ "bed1", "bed2", "bed10", "mugs", "notice58", "tap", "desk58", "phone58" }) end
	if not E.view.old then fail("not old") end
	use("vane") stage("water") if extras then use("vane") idle() end use("tap") stage("bring") use("vane") stage("desk") if not E.shown("glass58") then fail("no glass") end
	use("desk58") stage("phone") use("phone58") stage("book")
	if E.P.room ~= "R" then fail("not at the County") end
	for _, n in { "Bennett", "Ward", "WardK", "Ruth", "body", "flat", "car" } do if n ~= "car" and E.shown(n) then fail("somebody is there in 1958: " .. n) end end
	if extras then lookAt58({ "clock58", "exit58", "led58", "duct58" }) end
	use("book58") stage("pad") use("pad58") stage("ledger") use("led58") stage("duct") use("duct58") stage("out")
	stand(0, 0) stage("cold") use("r58") idle() if E.doors.K.want ~= 1 or E.doors.R.want ~= 0 then fail("doors in 1958") end
	stand(4.7, -4) for _ = 1, 900 do if not X.past then break end if UI.talking then UI.next() end task.wait() end if X.past then fail("still in 1958") end idle()
	if E.view.old or E.only or E.P.room ~= "V" then fail("not back: " .. E.P.room) end
end
chapters.c4b = function()
	is("c4b_boiler") mark("c4b") if E.doors.S.locked then fail("cellar locked") end
	if extras then for _, id in { "gauge", "barrow", "shelves", "typew", "shutter", "hideU", "hideV" } do use(id) idle() end end
	stand(9, 13.5) idle()
	use("firebox") for _ = 1, 300 do if UI.panelOpen then break end if UI.talking then UI.next() end task.wait() end press("Close") idle() is("c4b_shutter")
	if extras then -- the chain runs back when you let go of it
		use("chain") for _ = 1, 40 do task.wait() end if E.doors.V.open < 0.5 or not E.P.rooted then fail("chain does not lift it") end
		stand(9, 13) for _ = 1, 80 do task.wait() end if E.doors.V.open > 0.1 or E.P.rooted then fail("shutter stays up by itself") end
		use("blog") press("Close") idle()
	end
	use("poker") idle() use("chain") idle() is("c4b_safe") for _ = 1, 60 do task.wait() end if E.doors.V.open < 0.9 then fail("shutter down") end
	stand(3, 16.1)
	if extras then use("safe") press("Try the handle") press("Step back") task.wait() end
	stand(-9, -2.6) use("cctv") press(L.CAMS.V.name) task.wait(0.1) if not X.know then fail("no number on the camera") end press("Step back") idle()
	stand(3, 16.1) use("safe")
	local code = tostring(X.code()) if #code ~= 4 then fail("code " .. code) end
	for i = 1, 4 do for _ = 1, tonumber(string.sub(code, i, i)) :: number do go(UI.buttons[i].press) task.wait() end end
	press("Try the handle") for _ = 1, 300 do if UI.panelOpen and UI.panelTitle ~= "The records safe" then break end if UI.talking then UI.next() end task.wait() end press("Close")
	is("c4b_past")
	if Story.meta.medals.past and want == "false" then -- seen before, and passed over this time
		for _ = 1, 900 do if S().step == "c4b_up" then break end if UI.talking then if #UI.buttons > 0 then UI.choose(2) else UI.next() end end task.wait() end idle() if E.view.old or E.only then fail("still old") end
	else
		past58()
	end
	is("c4b_up")
	E.P.x, E.P.z = -3, -2.4 for _ = 1, 200 do if S().step == "c5_last" then break end task.wait() end idle()
end
chapters.c5 = function()
	is("c5_last") mark("c5") tags({ 8 })
	use("table") exam("final") idle() is("c5_board")
	use("desk") nth(T.EV.margin[1], 1) nth(T.EV.weights and T.EV.weights[1] or "", 2) nth(T.EV.statement[1], 3) press("Take it to the autopsy room") idle() is("c5_bell")
	if extras then E.P.x, E.P.z, E.P.room = -10, -3, "R" for _ = 1, 60 do if Story.outside then break end task.wait() end idle() if not (Story.outside and E.shown("Ruth")) then fail("nobody in the bay") end use("window") idle() task.wait(0.05) if Story.outside or E.shown("Ruth") then fail("she is still in the bay") end use("window") idle() end
	use("book") press("Write beside her name: did not leave") idle() is("c5_rep")
	if extras then for _, id in { "clockC", "clockR", "clockO", "noticeC", "calendar", "elements", "wetfloor", "cooler", "diploma", "whiteboard", "exit" } do use(id) idle() end use("photo74") press("Close") Story.book("ph") press("Close") Story.book("doc") press("Close") Story.book("map") press("Close") end
	use("table")
	if want == "hand" then press("Put down the pen and take her hand") else
		local V = ({ official = { 1, 1, 1, 1, 1 }, full = { 2, 4, 4, 4, 2 }, walk = { 2, 4, 4, 4, 2 }, open = { 1, 1, 1, 1, 2 }, unproven = { 2, 4, 4, 4, 2 }, ["false"] = { 1, 2, 2, 2, 2 } })[want]
		for i, q in T.REPORT do local o = q.options[V[i]] local t = 0 for j = 1, i do if table.find(T.REPORT[j].options, o) then t += 1 end end nth(o, t) end
		press("Sign the report")
	end
	for _ = 1, 400 do if UI.card.Visible and #UI.buttons >= 2 then break end task.wait() end
end
chapters.c6 = function()
	is("c6_out") mark("c6")
	if E.doors.X.locked then fail("exit still bolted") end
	use("clockC") idle() use("mirror") idle() use("wardK") idle() use("wardK") idle() use("exit") idle() is("c6_yard")
	if E.doors.X.want ~= 1 then fail("exit did not open") end
	use("gate") idle() use("car") idle() use("lamp") idle() use("bennettY") idle() is("c6_gate") use("bennettY") idle() use("gate")
	for _ = 1, 600 do if UI.card.Visible and #UI.buttons == 1 then break end if UI.talking then UI.next() end task.wait() end
	if UI.cardTitle ~= "The Last Examination" then fail("no last card") end
	press("Return to title") task.wait(0.1)
	if Story.started then fail("still playing") end
end
local order = { "c1", "c2", "c3", "c4", "c4b", "c5" }
if from then
	press("Chapters") press(T.CH[from][1] .. ": " .. T.CH[from][2]) idle()
	if from == "c6" then chapters.c6() print(want, opt, "epilogue replay ok", "errors", #M.errors, "warnings", #M.warns) process.exit(0) end
	for i = table.find(order, from), #order do chapters[order[i]]() end
else
	press("New shift") if role ~= "father" then press("Play as " .. T.ROLES[role].name) end press("Nothing. I am here for the story") idle() if Story.role ~= role then fail("role") end
	for _, c in order do chapters[c]() end
end
local title, missing = UI.cardTitle, {} for e in T.EV do if not table.find(S().ev, e) then table.insert(missing, e) end end
local good, asked = S().good, S().asked
local extra = ""
if want == "walk" then
	press("Walk out into the morning") idle() chapters.c6()
	local names = {} for _, b in UI.buttons do table.insert(names, b.text) end extra = table.concat(names, " | ")
	if not table.find(names, "Chapters") then fail("no chapters on the title: " .. extra) end
	press("Endings, 1 of 7") press("Back") task.wait(0.05)
	press("Continue, " .. T.CH.c5[2]) task.wait(0.1) if S().step ~= "c5_rep" then fail("continue after the epilogue") end
	extra = "tags " .. #Story.meta.tags .. " roll " .. tostring(table.find(S().docs, "roll") ~= nil) .. " | " .. extra
	if not from then fs.writeFile("meta.json", M.saved) end
	if snap then
		local function lua(v)
			if type(v) == "table" then
				local o = {}
				if #v > 0 then for _, x in v do table.insert(o, lua(x)) end else for k, x in v do table.insert(o, "[" .. lua(k) .. "]=" .. lua(x)) end table.sort(o) end
				return "{" .. table.concat(o, ",") .. "}"
			end
			return if type(v) == "string" then string.format("%q", v) else tostring(v)
		end
		local out = { "-- Where each chapter begins when it is replayed. Made by play.luau from a full playthrough: lune run play.luau walk snap", "return {" }
		for _, c in { "c2", "c3", "c4", "c4b", "c5", "c6" } do if not starts[c] then fail("no start for " .. c) end table.insert(out, "\t" .. c .. " = " .. lua(starts[c]) .. ",") end
		table.insert(out, "}\n") fs.writeFile("../the-last-examination-roblox/source/Starts.luau", table.concat(out, "\n"))
	end
else
	press("Return to the final report") task.wait(0.1)
	if S().step ~= "c5_rep" or not Story.started then fail("no return") end
	Story.settings(true) press("Save and return to title") task.wait(0.1) press("Continue, " .. T.CH.c5[2]) task.wait(0.1) if S().step ~= "c5_rep" then fail("continue") end
end
local bad = {} for t in spoken do for _, k in { "daughter", "son" } do if role == k and T.VOICE[k][t] then table.insert(bad, t) end end end if #bad > 0 then print("father's words:", table.concat(bad, " / ")) end
print(want, opt, title, good .. "/" .. asked, "steps", #log, "missing", table.concat(missing, ","), "errors", #M.errors, "warnings", #M.warns, M.warns[1] or "", extra)
process.exit(0)
