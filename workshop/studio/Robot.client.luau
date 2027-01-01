-- THE TEST ROBOT
-- It plays the whole game by itself inside Roblox Studio, writes down every mistake, and shows a report at the end.
-- Only the test copy has it. The game that people play does not, and outside Studio it does nothing.
--
-- For whoever watches from outside, this script has attributes (look in the player's PlayerScripts while it plays):
--   State     "playing", then "report", "play", or the name of the picture on the screen
--   Doing     which part it is playing at the moment, and for how long it has been at work
--   Problems  how many different problems it has found so far
--   Report    the whole report, once it is finished
-- and it listens to this one:
--   Show      a name from PICTURES below, "report", or "play" (the robot goes away and you play by hand)
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local ContentProvider = game:GetService("ContentProvider")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer
local folder = script.Parent
local began = os.clock()
local function since()
	return os.clock() - began
end

-- ---------- what it writes down ----------
local doing = "Starting"
local problems, known = {}, {}
local remarks = {}
local function problem(text, more)
	local p = known[text]
	if p then
		p.count += 1
		return p
	end
	p = { text = text, count = 1, at = doing, more = more }
	known[text] = p
	if #problems < 80 then
		table.insert(problems, p)
	end
	script:SetAttribute("Problems", #problems)
	return p
end
local function remark(text)
	table.insert(remarks, text)
end
do -- everything red or orange that the game or Roblox itself prints
	local last, lastAt = nil, 0
	local function heard(text, kind)
		if kind == Enum.MessageType.MessageError then
			last, lastAt = problem("ERROR  " .. text), os.clock()
		elseif kind == Enum.MessageType.MessageWarning then
			problem("WARNING  " .. text)
		elseif last and last.count == 1 and kind == Enum.MessageType.MessageInfo and os.clock() - lastAt < 0.3 and string.find(text, "Line") then
			last.more = (if last.more then last.more .. "\n" else "") .. text -- where it happened
		end
	end
	local ok, old = pcall(function()
		return LogService:GetLogHistory()
	end)
	for _, m in if ok and type(old) == "table" then old else {} do
		heard(tostring(m.message), m.messageType)
	end
	LogService.MessageOut:Connect(heard)
end

-- ---------- its own small screen ----------
local screen = Instance.new("ScreenGui")
screen.Name = "TestRobot"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 50
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = player:WaitForChild("PlayerGui")
local function box(class, props, parent)
	local o = Instance.new(class)
	o.BorderSizePixel = 0
	o.BackgroundColor3 = Color3.fromRGB(16, 44, 38)
	if class ~= "Frame" and class ~= "ScrollingFrame" then
		o.Font = Enum.Font.SourceSans
		o.TextSize = 17
		o.TextColor3 = Color3.fromRGB(226, 240, 234)
		o.TextXAlignment = Enum.TextXAlignment.Left
		o.TextYAlignment = Enum.TextYAlignment.Top
		o.TextWrapped = true
	end
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local strip = box("TextLabel", { Name = "Strip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.fromOffset(232, 66), BackgroundTransparency = 0.15, TextSize = 16, Text = "  TEST ROBOT" }, screen)
local function clockText(s)
	return string.format("%d:%02d", s // 60, s % 60)
end
local running = true
script:SetAttribute("State", "playing")
task.spawn(function()
	while screen.Parent do
		script:SetAttribute("Doing", doing .. ", " .. clockText(since()))
		if running then
			strip.Text = "  TEST ROBOT, please do not touch\n  " .. doing .. "\n  Problems: " .. #problems .. "   Time: " .. clockText(since())
		end
		task.wait(0.25)
	end
end)

-- ---------- how smoothly it runs ----------
local speed = {}
RunService:BindToRenderStep("TestRobot", Enum.RenderPriority.Last.Value + 1, function(dt)
	local f = speed[doing]
	if not f then
		f = { n = 0, sum = 0, worst = 0, stops = 0 }
		speed[doing] = f
	end
	f.n += 1
	f.sum += dt
	f.worst = math.max(f.worst, dt)
	f.stops += if dt > 0.25 then 1 else 0
end)
local away, awayAt = 0, nil -- Roblox slows down when its window is not in front
pcall(function()
	UserInputService.WindowFocusReleased:Connect(function()
		awayAt = awayAt or os.clock()
	end)
	UserInputService.WindowFocused:Connect(function()
		away += if awayAt then os.clock() - awayAt else 0
		awayAt = nil
	end)
end)

-- ---------- hands and eyes ----------
local UI, E, Story, T, L, P, X, G, People, Starts, gui, root
local function S()
	return Story.state()
end
local function fail(text)
	error({ robot = text }, 0)
end
local function why(e)
	return if type(e) == "table" and e.robot then e else { robot = tostring(e), trace = debug.traceback() }
end
local function waitFor(f, seconds)
	local t = os.clock()
	while true do
		local v = f()
		if v then
			return v
		elseif os.clock() - t > seconds then
			return nil
		end
		task.wait()
	end
end
local function frames(n)
	for _ = 1, n do
		task.wait()
	end
end
local function onScreen() -- what there is to see, for the report
	if not Story then
		return ""
	end
	local t = { "the story is at " .. tostring(S().step) }
	if UI.talking then
		table.insert(t, "somebody says: " .. UI.line.Text)
	end
	if UI.panelOpen then
		table.insert(t, "open on the screen: " .. tostring(UI.panelTitle))
	end
	if UI.card.Visible then
		table.insert(t, "a black page: " .. tostring(UI.cardTitle))
	end
	if Story.busy then
		table.insert(t, "a scene is running")
	end
	local b = {}
	for _, x in UI.buttons do
		table.insert(b, x.text)
	end
	if #b > 0 then
		table.insert(t, "buttons: " .. table.concat(b, " / "))
	end
	return table.concat(t, "; ")
end

-- looks over the words on the screen. Only the real Roblox knows how large they come out
local seen, screens = {}, 0
local function inspect(name)
	if seen[name] then
		return
	end
	seen[name] = true
	frames(3) -- they are measured in the next frame
	screens += 1
	local at, size = gui.AbsolutePosition, gui.AbsoluteSize
	local corner = Vector2.zero -- where Roblox puts its own buttons, at the top on the left
	pcall(function()
		local bar = GuiService.TopbarInset
		corner = Vector2.new(bar.Min.X, bar.Max.Y)
	end)
	local function look(o, left, right, scroll)
		for _, c in o:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				local a, s = c.AbsolutePosition, c.AbsoluteSize
				if (c:IsA("TextLabel") or c:IsA("TextButton")) and c.Text ~= "" and c.TextTransparency < 1 then
					local short = '"' .. string.sub(string.gsub(c.Text, "\n", " "), 1, 46) .. '" on the page ' .. name
					if not c.TextFits then
						problem("WORDS  cut off: " .. short)
					end
					if a.X < left - 2 or a.X + s.X > right + 2 then
						problem("WORDS  run over the side: " .. short)
					elseif not scroll and (a.Y < at.Y - 2 or a.Y + s.Y > at.Y + size.Y + 2) then
						problem("WORDS  run over the top or the bottom: " .. short)
					elseif scroll and a.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y + s.Y > math.max(scroll.AbsoluteCanvasSize.Y, scroll.AbsoluteSize.Y) + 2 then
						problem("WORDS  cannot be reached by scrolling: " .. short)
					end
					if a.X + 4 < corner.X and a.Y + 4 < corner.Y and not scroll then
						problem("WORDS  behind Roblox's own buttons: " .. short)
					end
				end
				if c:IsA("ScrollingFrame") then
					look(c, math.max(left, a.X), math.min(right, a.X + s.X), c)
				else
					look(c, left, right, scroll)
				end
			end
		end
	end
	look(gui, at.X, at.X + size.X, nil)
end

-- listens and answers until something has happened
local function through(f, seconds, answer)
	return waitFor(function()
		if f() then
			return true
		end
		if UI.talking then
			if UI.talk.AbsolutePosition.Y < gui.AbsolutePosition.Y - 2 then
				problem('WORDS  higher than the screen: "' .. string.sub(UI.line.Text, 1, 46) .. '"')
			end
			if #UI.buttons > 0 then
				UI.choose(if string.find(UI.buttons[1].text, "Live through it") then 1 else answer or 2)
			else
				UI.next()
			end
		end
		return false
	end, seconds)
end
-- until nobody speaks and nothing moves
local function calm(seconds)
	local quiet = 0
	if not through(function()
		quiet = if UI.talking or Story.busy or UI.card.Visible then 0 else quiet + 1
		return quiet > 12
	end, seconds or 45) then
		fail("it does not go on")
	end
end
local function is(step)
	if not through(function()
		return S().step == step
	end, 20) then
		fail("the story should be at " .. step .. " now")
	end
end
local function button(text, n) -- n: which of them, if there are several with the same words
	local c = 0
	for _, b in UI.buttons do
		if b.text == text then
			c += 1
			if c == (n or 1) then
				return b
			end
		end
	end
	return nil
end
local function press(text, n)
	if UI.panelOpen then
		inspect(UI.panelTitle .. ", " .. #UI.buttons .. " buttons")
	end
	local b = waitFor(function()
		return button(text, n)
	end, 8)
	if not b then
		fail('there is no button "' .. text .. '"')
	elseif b.off then
		fail('the button "' .. text .. '" cannot be pressed')
	end
	task.spawn(b.press)
	task.wait()
end
local function like(text) -- a button whose words begin like this
	for _, b in UI.buttons do
		if string.sub(b.text, 1, #text) == text then
			return b.text
		end
	end
	return nil
end
local function thing(id)
	for _, h in E.hots do
		if h.id == id then
			return h
		end
	end
	return fail("there is nothing called " .. id)
end
local function put(x, z, yaw)
	P.x, P.z, P.room, P.floor = x, z, E.roomAt(x, z), E.floorAt(x, z)
	if yaw then
		P.yaw, P.pitch = yaw, 0
	end
end
local function face(x, y, z)
	local dx, dy, dz = x - P.x, y - P.eye - P.floor, z - P.z
	P.yaw, P.pitch = math.atan2(-dx, -dz), math.clamp(math.atan2(dy, math.sqrt(dx * dx + dz * dz)), -1.35, 1.35)
end
local function middle(h)
	return (h.min[1] + h.max[1]) / 2, (h.min[2] + h.max[2]) / 2, (h.min[3] + h.max[3]) / 2
end
-- a free place from which a thing can be pointed at, as a player would stand
local function stand(h)
	local x, y, z = middle(h)
	local px, pz, yaw, pitch = P.x, P.z, P.yaw, P.pitch
	local function try(qx, qz)
		if E.roomAt(qx, qz) ~= h.room or E.hitSolid(qx, qz, 0.26) then
			return false
		end
		put(qx, qz)
		face(x, y, z)
		return E.pick() == h
	end
	for _, r in { 1.15, 0.9, 1.4, 1.7, 0.7, 2, 2.3 } do
		for i = 0, 15 do
			local a = i / 8 * math.pi
			if try(x + math.cos(a) * r, z + math.sin(a) * r) then
				return true
			end
		end
	end
	for i = -14, 14 do -- it lies in a corner: every spot round it
		for k = -14, 14 do
			if try(x + i * 0.16, z + k * 0.16) then
				return true
			end
		end
	end
	put(px, pz)
	P.yaw, P.pitch = yaw, pitch
	return false
end
local pointed, disturbed = 0, 0
local function use(id)
	calm()
	local h = thing(id)
	local words = waitFor(h.label, 6)
	if not words then
		fail('"' .. id .. '" cannot be used now')
	end
	local found = true
	for _ = 1, 6 do
		found = stand(h)
		if not found then
			break
		end
		frames(3)
		if UI.talking or Story.busy or UI.panelOpen or E.frozen then -- coming in here set something off
			calm()
			if UI.panelOpen and UI.canClose then
				UI.closePanel()
			end
		elseif string.find(UI.prompt.Text, words, 1, true) then
			pointed += 1
			Story.use()
			frames(2)
			return h
		else -- somebody moved the mouse
			disturbed += 1
			task.wait(0.3)
		end
	end
	if not found then
		problem('REACH  "' .. id .. '" (' .. words .. ") cannot be pointed at from anywhere") -- so it is used without looking
	end
	local x, _, z = middle(h)
	P.x, P.z, P.room = x, z, h.room
	task.spawn(h.act)
	frames(2)
	return h
end
local function lookAt(...)
	for _, id in { ... } do
		use(id)
		calm()
	end
end
local function tags(...)
	for _, i in { ... } do
		if thing("tag" .. i).label() then
			use("tag" .. i)
			calm()
		end
	end
end
local function copy(t)
	if type(t) ~= "table" then
		return t
	end
	local o = {}
	for k, v in t do
		o[k] = copy(v)
	end
	return o
end
local function reset() -- an empty screen, whatever was going on
	through(function()
		return not UI.talking
	end, 4)
	if Story.watching() then
		Story.closeCams()
	end
	UI.hidePanel()
	UI.hideCard()
	UI.title.Visible = false
	E.input.mx, E.input.my = 0, 0
	Story.busy, E.frozen = false, false
end

-- ---------- the jobs, used alone and together ----------
local function exam(kind)
	local q = T.EXAM[kind]
	for _, k in q.order do
		local s = q.sites[k]
		press(s.name)
		press(if kind == "internal" then "Copy film to file" else "Photograph")
		press(s.options[s.right])
	end
	press(q.sign)
end
local function panelOpens(answer)
	if not through(function()
		return UI.panelOpen
	end, 30, answer) then
		fail("no paper came up")
	end
end
local job = {}
function job.intake()
	panelOpens()
	for i, v in { "Agrees", "Discrepancy", "Discrepancy", "Agrees", "Agrees" } do -- the words repeat on every line
		press(v, i)
	end
	press("Sign the intake sheet")
end
function job.prelim()
	for _, q in T.PRELIM do
		press(q.options[q.right])
	end
	press("Sign the preliminary record")
end
function job.close()
	press("Close")
end
function job.external()
	exam("external")
end
function job.internal()
	exam("internal")
end
function job.final()
	exam("final")
end
function job.specimens()
	press("Fluoride tube", 1)
	press("Formalin jar", 2)
	press("Paper envelope", 3)
	press("24-117")
	press("Seal and sign")
end
function job.shelve()
	press("Shelve the specimens")
end
function job.stain()
	for _, t in { "Fix the tissue in formalin", "Cut a thin section", "Stain: haematoxylin, then eosin", "Mount under a cover slip" } do
		press(t)
	end
end
function job.focus()
	Story.setFocus(0.68)
	frames(4)
	press("Vital reaction. Inflammatory cells along a cut made in life")
end
function job.labs()
	for i, l in T.LABS do
		press(T.TAGS[l.tag], i)
	end
	press("Submit review")
	press("File the results")
end
function job.pattern()
	for _, q in T.PATTERN do
		if q.shared then
			press(q.text)
		end
	end
	press("Write the comparison")
end
function job.watchRoom()
	press("Live, autopsy room")
	press("Step back")
	calm()
	press("Close the casebook")
end
function job.generator()
	press("Fit main fuse")
	press("Open fuel valve")
	for i = 0, 3 do
		press("Prime pump, gauge " .. i .. " of 4")
	end
	press("Start")
end
function job.power()
	for _, k in { "door", "cctv", "cold" } do
		press(T.PWR[k] .. ": off")
	end
	press("Close")
end
function job.coldCamera()
	press(L.CAMS.K.name)
	task.wait(0.3)
	inspect("the cameras")
	press("Step back")
end
function job.locker()
	calm()
	press("Close")
end
function job.letter()
	panelOpens()
	press("Close")
end
function job.safe()
	local code = tostring(X.code())
	for i = 1, 4 do
		for _ = 1, tonumber(string.sub(code, i, i)) or 0 do
			task.spawn(UI.buttons[i].press)
			frames(1)
		end
	end
	press("Try the handle")
	if not through(function()
		return UI.panelOpen and UI.panelTitle ~= "The records safe"
	end, 30) then
		fail("the safe does not open with its own number")
	end
	press("Close")
end
function job.board()
	press(T.EV.margin[1], 1)
	press(T.EV.weights[1], 2)
	press(T.EV.statement[1], 3)
	press("Take it to the autopsy room")
end
function job.visitors()
	press("Write beside her name: did not leave")
end
function job.report()
	local choice = { 2, 4, 4, 4, 2 } -- the fullest ending
	for i, q in T.REPORT do
		local words, n = q.options[choice[i]], 0
		for j = 1, i do
			n += if table.find(T.REPORT[j].options, words) then 1 else 0
		end
		press(words, n)
	end
	press("Sign the report")
end

-- November 1958. Everybody lives through it alone
local function past()
	local function stage(k)
		if not through(function()
			return X.past and X.past.stage == k and not Story.busy
		end, 60) then
			fail("in 1958, it should be at " .. k .. " now, not at " .. tostring(X.past and X.past.stage))
		end
		calm()
	end
	stage("sit")
	if P.room ~= "T" or not E.view.old then
		fail("this is not the Tallow Road Home")
	end
	for _, s in { { "vane", "water" }, { "tap", "bring" }, { "vane", "desk" }, { "desk58", "phone" }, { "phone58", "book" }, { "book58", "pad" }, { "pad58", "ledger" }, { "led58", "duct" }, { "duct58", "out" } } do
		use(s[1])
		stage(s[2])
	end
	put(0, 0)
	stage("cold")
	put(4.7, -4)
	if not through(function()
		return not X.past
	end, 60) then
		fail("nobody comes back from 1958")
	end
	calm()
	if E.view.old or E.only or P.room ~= "V" then
		fail("1958 does not end properly")
	end
end

-- ---------- the whole story, alone ----------
local chapters = {}
function chapters.c1()
	is("c1_ppe")
	inspect("walking about")
	local x, z = P.x, P.z -- one step, with the stick
	E.input.my = -1
	task.wait(0.4)
	E.input.my = 0
	if math.abs(P.x - x) + math.abs(P.z - z) < 0.05 then
		problem("WALKING  the stick does not move the player")
	end
	use("gown")
	is("c1_bell")
	lookAt("hideH", "hideG", "hideO", "mirror", "window")
	tags(1, 9)
	use("bennett")
	job.intake()
	is("c1_book")
	lookAt("bennett", "bennett")
	use("book")
	job.close()
	is("c1_ward")
	use("ward")
	is("c1_prep")
	lookAt("ward")
	use("table")
	job.prelim()
	is("c1_exam")
	use("table")
	job.external()
	is("c1_phone")
	use("phone")
	is("c2_ward")
end
function chapters.c2()
	is("c2_ward")
	lookAt("mirror")
	if not S().f.mir then
		fail("the mirror shows nothing")
	end
	lookAt("mirror")
	use("cctv")
	job.coldCamera()
	calm()
	tags(2, 7, 11)
	use("ward")
	is("c2_exam")
	use("films")
	job.internal()
	is("c2_spec")
	use("tray")
	job.specimens()
	is("c2_log")
	use("fridge")
	job.shelve()
	is("c2_slide")
	use("stain")
	job.stain()
	is("c2_micro")
	use("micro")
	job.focus()
	is("c2_back")
	lookAt("table")
	use("ward")
	is("c2_cold")
	lookAt("d6")
	use("klog")
	job.close()
	is("c3_lab")
end
function chapters.c3()
	is("c3_lab")
	calm()
	put(1.5, -0.9, math.pi) -- she is behind the glass of the laboratory door
	if not waitFor(function()
		return E.shown("Ruth")
	end, 5) then
		problem("SCENE  nobody stands behind the glass of the laboratory door")
	elseif not waitFor(function()
		return S().f.glass
	end, 15) or E.shown("Ruth") then
		problem("SCENE  she does not go away from behind the glass")
	end
	tags(3, 4, 10)
	use("labpc")
	job.labs()
	is("c3_files")
	for _, k in { "b61", "b74", "b89" } do
		use(k)
		press("Close")
		calm()
	end
	is("c3_pat")
	use("etab")
	job.pattern()
	is("c3_staff")
	lookAt("d6")
	use("cabinet")
	job.close()
	is("c3_cctv")
	use("cctv")
	job.watchRoom()
	is("c3_ward")
	calm()
	Story.book("ph")
	for _, t in { "Documents", "Map", "Evidence" } do
		press(t)
	end
	press("Close")
	use("ward")
	is("c4_exit")
end
function chapters.c4()
	is("c4_exit")
	calm()
	if not P.light then
		Story.torch()
	end
	tags(5, 6)
	lookAt("fphoto", "fbook", "fbag")
	for _, id in { "icase", "npad" } do
		use(id)
		calm()
		if UI.panelOpen then
			press("Close")
		end
	end
	lookAt("duct1")
	use("exit")
	is("c4_fuse")
	use("fuse")
	is("c4_gen")
	use("gen")
	press("Start") -- without a fuse nothing happens
	job.generator()
	is("c4_pow")
	use("pow")
	job.power()
	is("c4_cam")
	use("cctv")
	job.coldCamera()
	is("c4_draw")
	use("d9")
	is("c4_locker")
	use("lockerW")
	job.locker()
	is("c4_find")
	for _, id in { "drawerO", "b58" } do
		use(id)
		press("Close")
	end
	use("cellar")
	is("c4b_boiler")
end
function chapters.c4b()
	is("c4b_boiler")
	lookAt("gauge", "barrow", "shelves", "typew", "shutter", "hideU", "hideV")
	use("firebox")
	job.letter()
	is("c4b_shutter")
	use("chain") -- it runs back when you let go of it
	if not waitFor(function()
		return E.doors.V.open > 0.5 and P.rooted
	end, 6) then
		fail("the chain does not lift the shutter")
	end
	put(9, 13)
	if not waitFor(function()
		return E.doors.V.open < 0.1 and not P.rooted
	end, 8) then
		fail("the shutter stays up by itself")
	end
	use("blog")
	press("Close")
	lookAt("poker")
	use("chain")
	is("c4b_safe")
	if not waitFor(function()
		return E.doors.V.open > 0.9
	end, 6) then
		fail("the shutter does not stay open")
	end
	use("safe")
	press("Try the handle")
	press("Step back")
	use("cctv")
	press(L.CAMS.V.name)
	if not waitFor(function()
		return X.know
	end, 5) then
		fail("the camera does not show the number of the safe")
	end
	press("Step back")
	use("safe")
	job.safe()
	is("c4b_past")
	past()
	is("c4b_up")
	put(-3, -2.4)
	is("c5_last")
end
function chapters.c5()
	is("c5_last")
	tags(8)
	use("table")
	job.final()
	is("c5_board")
	use("desk")
	job.board()
	is("c5_bell")
	calm()
	put(-10, -3)
	if not through(function()
		return Story.outside and E.shown("Ruth")
	end, 10) then
		problem("SCENE  nobody stands outside in the rain")
	end
	lookAt("window", "window")
	use("book")
	job.visitors()
	is("c5_rep")
	lookAt("clockC", "clockR", "clockO", "noticeC", "calendar", "elements", "wetfloor", "cooler", "diploma", "whiteboard", "exit")
	use("photo74")
	press("Close")
	for _, t in { "ph", "doc", "map" } do
		Story.book(t)
		press("Close")
	end
	use("table")
	job.report()
	if not through(function()
		return UI.card.Visible and #UI.buttons >= 2
	end, 60) then
		fail("no ending came")
	end
	inspect("the ending")
	remark("The ending: " .. tostring(UI.cardTitle) .. ", with " .. S().good .. " of " .. S().asked .. " notes right")
	press("Walk out into the morning")
	is("c6_out")
end
function chapters.c6()
	is("c6_out")
	lookAt("clockC", "mirror", "wardK", "wardK")
	use("exit")
	is("c6_yard")
	if E.doors.X.want ~= 1 then
		fail("the way out does not open")
	end
	lookAt("gate", "car", "lamp")
	use("bennettY")
	is("c6_gate")
	lookAt("bennettY")
	use("gate")
	if not through(function()
		return UI.card.Visible and #UI.buttons == 1
	end, 60) then
		fail("the last page does not come")
	end
	inspect("the last page")
	press("Return to title")
	if not waitFor(function()
		return not Story.started and UI.title.Visible
	end, 8) then
		fail("it does not go back to the title")
	end
end

-- ---------- a dangerous night ----------
local function night(step, x, z, yaw, more)
	reset()
	local s = {
		step = step, torch = true, batt = 100, role = "father", seed = 12, power = { "cctv", "door" }, p = { x, z, yaw }, ev = { "statement", "ledger" },
		f = { met = 2, tip = 2, hid = true, hunted = true, cellar = true, down = true },
	}
	for k, v in more or {} do
		s[k] = v
	end
	Story.begin(s)
	Story.strong = 1e9 -- nobody tears himself free this time
	frames(3)
end
local function her(x, z, mode, path, cool)
	G.on, G.x, G.z, G.mode, G.path, G.cool, G.lost, G.deaf, G.prey = true, x, z, mode, path or {}, cool or 0, 0, 0, nil
end
local danger = {}
danger["Hiding from her"] = function()
	night("c4_cam", 12.6, -3.1, -1.57)
	use("hideH")
	if not P.hide then
		fail("the locker is no hiding place")
	end
	inspect("hiding")
	her(6, 0, "hunt")
	local looked = false
	if not waitFor(function()
		looked = looked or G.mode == "search"
		if Story.busy then
			fail("she caught somebody who was hidden well")
		end
		return looked and G.mode == "drift"
	end, 40) then
		fail("she does not look for you, or does not go away again")
	end
	Story.use()
	task.wait(0.2)
	if P.hide then
		fail("there is no way out of the locker")
	end
end
danger["Throwing something"] = function()
	night("c4_cam", 9, 0, 0)
	local h = waitFor(function()
		return thing("throw1").label() and thing("throw1")
	end, 4)
	if not h then
		fail("there is nothing to throw")
	end
	h.act()
	put(0, 0, -math.pi / 2)
	P.still = 9
	her(-11, 0, "drift", {}, 5)
	frames(3)
	Story.throw()
	if X.carry then
		fail("it does not leave the hand")
	elseif not waitFor(function()
		return next(X.flying) == nil
	end, 8) then
		fail("it never comes down")
	elseif not waitFor(function()
		return G.mode == "search"
	end, 4) then
		fail("she does not hear it")
	end
end
danger["Holding a door shut"] = function()
	night("c4_cam", 4.7, -1.95, math.pi, { seed = 3 })
	E.resetDoors()
	put(4.7, -1.95, math.pi)
	P.still = 9
	frames(3)
	if not X.canLean() then
		fail("there is no door to hold")
	end
	Story.lean()
	if X.lean ~= "K" then
		fail("nobody leans against the door")
	end
	her(2, 0, "hunt", X.wayFrom(2, 0, 4.7, -3), -1)
	G.prey = player.UserId
	local pushed = false
	waitFor(function()
		P.still = 0
		pushed = pushed or G.mode == "push"
		return not X.lean or (pushed and G.mode ~= "push")
	end, 25)
	if not pushed then
		fail("she does not come to the door")
	elseif not X.lean then
		fail("the father cannot hold the door on Normal")
	end
	X.letGo()
end
danger["Being caught"] = function()
	night("c4_cam", 0, 0, -1.57)
	her(-4, 0, "drift")
	local came = waitFor(function()
		E.input.my = if os.clock() * 2 % 2 < 1 then -1 else 1 -- up and down, which makes a noise
		return Story.busy
	end, 25)
	E.input.my = 0
	if not came then
		fail("she does not come, although somebody walks about")
	elseif not UI.card.Visible then
		fail("caught, and the screen does not go black")
	elseif not waitFor(function()
		return not Story.busy
	end, 30) then
		fail("nobody wakes up again")
	end
	calm()
end
danger["What each of them can do"] = function()
	E.CFG.story = true
	for _, role in T.ROLE_ORDER do
		night("c4_cam", 0, 0, 0, { role = role })
		if Story.role ~= role then
			fail("it is not possible to play as " .. T.ROLES[role].name)
		end
		Story.ability()
		if not waitFor(function()
			return UI.powerBox.Visible and UI.powerFill.Size.X.Scale < 0.99
		end, 3) then
			fail("the special ability of " .. T.ROLES[role].name .. " does nothing")
		end
		Story.crouch()
		task.wait(0.4)
		if P.eye > P.tall - 0.1 then
			fail(T.ROLES[role].name .. " cannot crouch")
		end
		Story.crouch()
	end
	night("c4_exit", -11, 4, 0, { role = "son" })
	use("duct1")
	panelOpens(1)
	press("Close")
	if P.room ~= "E" then
		fail("Theo does not come out of the duct in the evidence room")
	end
end

-- ---------- things that only the real Roblox can tell ----------
local only = {}
only["The people"] = function()
	if not waitFor(function()
		return E.peopleReady and E.vaneReady
	end, 240) then
		fail("they are still being built after " .. clockText(since()))
	end
	local function meshes(name)
		local list = {}
		for _, c in E.things[name].inst:GetChildren() do
			if c:IsA("MeshPart") then
				table.insert(list, c)
			end
		end
		return list
	end
	E.double("Daniel") -- in the mirror stands whoever was played last, so now it is the father again
	waitFor(function()
		return #meshes("Daniel") == #People.info("Daniel").parts
	end, 30)
	local fine, all = 0, 0
	for name, file in { Ward = "Ward", Bennett = "Bennett", WardK = "WardStanding", Ruth = "Ruth", Hand = "Hand", Vane = "Vane", Daniel = "Daniel" } do
		all += 1
		local parts, have, wrong = People.info(file).parts, meshes(name), nil
		local count = #have
		for _, p in parts do -- every piece has to come out as large as it was made
			local sp = Vector3.new(p.sp[1], p.sp[2], p.sp[3])
			local best, off = nil, math.huge
			for i, c in have do
				if c.Name == p.name and (c.Size - sp).Magnitude < off then
					best, off = i, (c.Size - sp).Magnitude
				end
			end
			if best then
				local c = table.remove(have, best)
				if off > sp.Magnitude * 0.04 + 0.01 then
					wrong = wrong or string.format("%s is %.2f x %.2f x %.2f and should be %.2f x %.2f x %.2f", c.Name, c.Size.X, c.Size.Y, c.Size.Z, sp.X, sp.Y, sp.Z)
				end
			end
		end
		if count == 0 then
			problem("PEOPLE  " .. name .. " is still the simple figure")
		elseif count < #parts then
			problem("PEOPLE  " .. name .. " has only " .. count .. " of " .. #parts .. " pieces")
		elseif wrong then
			problem("PEOPLE  " .. name .. ": " .. wrong)
		else
			fine += 1
		end
	end
	remark("People: " .. fine .. " of " .. all .. " are the realistic ones")
end
only["The sounds"] = function()
	local list, quiet = {}, {}
	for _, s in root:WaitForChild("Sounds"):GetChildren() do
		if s.SoundId == "" then
			table.insert(quiet, s.Name)
		else
			local c = s:Clone()
			c.Volume = 0
			c.Parent = workspace
			table.insert(list, c)
		end
	end
	local function good(c)
		return c.IsLoaded and c.TimeLength > 0
	end
	task.spawn(pcall, function()
		ContentProvider:PreloadAsync(list)
	end)
	waitFor(function()
		for _, c in list do
			if not good(c) then
				return false
			end
		end
		return true
	end, 15)
	local n = 0
	for _, c in list do
		if good(c) then
			n += 1
		else
			problem("SOUND  " .. c.Name .. " does not load: " .. c.SoundId)
		end
		c:Destroy()
	end
	remark("Sounds: " .. n .. " of " .. #list .. " load" .. (if #quiet > 0 then ". No sound has been chosen for " .. table.concat(quiet, ", ") else ""))
end
only["Saving"] = function()
	if game.GameId ~= 0 then
		return remark("Saving: not tried. This is a published game, and a robot must not touch a real saved shift")
	end
	local remote = root:WaitForChild("SaveGame")
	local text = remote:InvokeServer("load")
	local ok, t = pcall(HttpService.JSONDecode, HttpService, text)
	if not ok or type(t) ~= "table" or type(t.game) ~= "table" then
		fail("the shift is not kept on the server")
	end
	remark("Saving: works until you stop the test (" .. #text .. " letters). Keeping it for longer needs a published game")
end

-- ---------- pictures: still scenes to look at ----------
local actors = {}
local function still(step, more) -- an ordinary night, in which nothing moves
	for _, b in actors do
		b.model:Destroy()
	end
	table.clear(actors)
	E.CFG.story, E.CFG.fast = true, true
	night(step, 11, -3.6, 0, more)
	calm()
	Story.busy, E.frozen = true, true
	UI.playing(false)
	E.show("Ruth", false)
	P.light = false
end
local function from(a, b, fov)
	E.lookFrom(a, b, nil, fov)
end
local function portrait(name) -- somebody of the house, from the front
	local cf = E.things[name].inst:GetPivot()
	local a, b = (cf * CFrame.new(0.35 * L.SCALE, 1.55 * L.SCALE, 1.6 * L.SCALE)).Position / L.SCALE, (cf * CFrame.new(0, 1.42 * L.SCALE, 0)).Position / L.SCALE
	from({ a.X, a.Y, a.Z }, { b.X, b.Y, b.Z }, 46)
end
local function actor(body, x, z, yaw)
	local Body = require(folder:WaitForChild("Body"))
	Body.prepare(body)
	local b = Body.spawn(body)
	Body.pose(b, CFrame.new(x * L.SCALE, E.floorAt(x, z) * L.SCALE, z * L.SCALE) * CFrame.Angles(0, yaw, 0), { speed = 0 }, 10, 0)
	Body.show(b, "all", workspace)
	table.insert(actors, b)
end
-- name, what there should be to see, and how to set it up
local PICTURES = {
	{ "title", "The title and its menu on the left, with the autopsy room behind it", function()
		reset()
		Story.toTitle()
	end },
	{ "autopsy", "The autopsy room: a body under a sheet on the steel table, Dr. Ward beside it, tiles and counters", function()
		still("c2_exam")
		from({ -0.4, 1.62, -2.2 }, { -4, 1, -6 }, 60)
	end },
	{ "ward", "Dr. Ward from the front: a man with a cap, a mask, glasses, scrubs and gloves", function()
		still("c2_exam")
		portrait("Ward")
	end },
	{ "bennett", "Officer Bennett at the reception: a dark blue uniform, a peaked cap, hands folded in front", function()
		still("c1_bell")
		portrait("Bennett")
	end },
	{ "ruth", "Ruth in the cold storage: a pale woman in a long grey gown, with long dark hair", function()
		still("c3_lab")
		E.place("Ruth", 5, 0, -3.2, 0, 0.07)
		E.show("Ruth", true)
		from({ 5, 1.35, -1.6 }, { 5, 1.05, -3.2 }, 52)
	end },
	{ "family", "The family in the corridor, from the front: Nell in a yellow jacket, Daniel in scrubs and a mask, Theo in a dark jacket", function()
		still("c2_exam")
		actor("Daniel", -5.5, 0.05, -1.57)
		actor("Nell", -6, -0.62, -1.45)
		actor("Theo", -6, 0.68, -1.7)
		from({ -7.9, 1.45, 0.05 }, { -5.6, 1.15, 0 }, 46)
	end },
	{ "dark", "The corridor in chapter four: nearly black, and Ruth in the light of the torch", function()
		still("c4_cam")
		P.light = true
		E.place("Ruth", 3.4, 0, 0, -1.57, 0.07)
		E.show("Ruth", true)
		from({ 0.6, 1.6, 0.15 }, { 3.4, 1.05, 0 }, 60)
	end },
	{ "reception", "The reception: a brown counter, Officer Bennett behind it, a shutter and a window", function()
		still("c2_exam")
		from({ -7.9, 1.7, -2 }, { -12, 0.9, -6 }, 66)
	end },
	{ "cold", "The cold storage: a wall of steel drawers", function()
		still("c2_exam")
		from({ 7.2, 1.7, -2 }, { 3.4, 1, -6.4 }, 66)
	end },
	{ "office", "The staff office: a desk with a computer and a small lamp, steel filing cabinets, a red carpet", function()
		still("c2_exam")
		from({ -8.6, 1.7, 2 }, { -12.4, 0.9, 6 }, 66)
	end },
	{ "evidence", "The evidence room: shelves full of boxes, and a table under a sign", function()
		still("c2_exam")
		from({ -5.5, 1.65, 1.6 }, { -6.9, 0.95, 4.2 }, 74)
	end },
	{ "laboratory", "The laboratory: a bench in the middle with a computer and a microscope, cupboards along the walls", function()
		still("c2_exam")
		from({ 4.6, 1.65, 1.8 }, { -0.8, 0.9, 6.8 }, 68)
	end },
	{ "boiler", "The boiler room in the cellar: an old boiler, pipes, brick", function()
		still("c4b_boiler")
		P.light = true
		from({ 7, -1.35, 17 }, { 12.2, -2, 12.6 }, 70)
	end },
	{ "archive", "The old archive: shelves, a desk and a safe", function()
		still("c4b_safe", { f = { met = 2, tip = 2, cellar = true, down = true, wedged = true, latched = true } })
		P.light = true
		from({ 6, -1.4, 12.2 }, { 1.6, -2.2, 16.8 }, 66)
	end },
	{ "yard", "The staff car park at dawn: a car, a gate, wet asphalt", function()
		still("c6_yard")
		from({ 15.5, 1.5, -3.9 }, { 19.2, 1, -3.9 }, 60)
	end },
	{ "home", "The Tallow Road Home in 1958, in brown colours: a row of beds", function()
		still("c2_exam")
		E.view.old = true
		for _, id in { "T", "N", "F" } do
			E.ROOMS[id].power = 1
		end
		from({ -57.4, -10.3, 33.4 }, { -47, -11.4, 32.6 }, 66)
	end },
	{ "paper", "A form on the screen: the intake sheet with its lines and buttons", function()
		still("c1_bell", { f = { met = 1 } })
		Story.busy, E.frozen = false, false
		UI.playing(true)
		task.spawn(thing("bennett").act)
		waitFor(function()
			return UI.panelOpen
		end, 5)
	end },
	{ "casebook", "The casebook, open at the photographs of the case: six or more pictures with names under them", function()
		still("c3_ward", copy(Starts.c3))
		Story.busy, E.frozen = false, false
		UI.playing(true)
		Story.book("ph")
	end },
	{ "talk", "Somebody speaks: a name, a line of words, and two answers", function()
		still("c2_ward")
		Story.busy, E.frozen = false, false
		UI.playing(true)
		put(-2.6, -3.9)
		face(-2.9, 1.5, -5.95)
		task.spawn(thing("ward").act)
		waitFor(function()
			return UI.talking and #UI.buttons > 0
		end, 5)
	end },
}
local function show(name)
	for _, p in PICTURES do
		if p[1] == name then
			E.view.old = false
			p[3]()
			frames(10)
			return p[2]
		end
	end
	return nil
end

-- ---------- one part after the other ----------
local parts = {}
local function part(name, f)
	doing = name
	local t, before = os.clock(), #problems
	local ok, e = xpcall(f, why)
	if not ok then
		local at = onScreen()
		problem("STUCK  " .. name .. ": " .. e.robot, if e.trace then e.trace else at)
	end
	table.insert(parts, { name = name, ok = ok, clean = #problems == before, took = os.clock() - t })
	return ok
end
local stamps = {}
local function start()
	return part("Starting", function()
		gui = waitFor(function()
			return player.PlayerGui:FindFirstChild("LastExamination")
		end, 90)
		if not gui then
			fail("the game does not start: its screen never comes")
		end
		root = ReplicatedStorage:WaitForChild("LastExamination")
		UI, E = require(folder:WaitForChild("Interface")), require(folder:WaitForChild("Engine"))
		Story, People = require(folder:WaitForChild("Story")), require(folder:WaitForChild("People"))
		T, L, Starts = require(root:WaitForChild("Text")), require(root:WaitForChild("Layout")), require(root:WaitForChild("Starts"))
		P, X, G = E.P, Story.X, Story.G
		if not waitFor(function()
			return E.ready
		end, 90) then
			fail("the game does not finish loading")
		end
		remark("The title was there after " .. math.ceil(since()) .. " seconds")
		-- the mouse belongs to whoever sits there: it neither gets caught nor turns the robot's head
		RunService:BindToRenderStep("TestRobotBefore", Enum.RenderPriority.Last.Value - 1, function()
			if running then
				E.input.dx, E.input.dy = 0, 0
			end
		end)
		RunService:BindToRenderStep("TestRobotAfter", Enum.RenderPriority.Last.Value + 2, function()
			if running then
				UserInputService.MouseBehavior, UserInputService.MouseIconEnabled = Enum.MouseBehavior.Default, true
			end
		end)
		for _, s in { "peopleReady", "vaneReady", "dressed" } do
			task.spawn(function()
				if waitFor(function()
					return E[s]
				end, 400) then
					stamps[s] = since()
				end
			end)
		end
		if game.GameId ~= 0 then -- a published game keeps a real save, which a robot must not touch
			Story.onSave = function() end
		end
	end)
end
-- leaves in the middle of the shift, and comes back to it from the title
local function comeBack()
	calm()
	local function now()
		local s = S()
		return s.step .. ", " .. s.good .. " of " .. s.asked .. ", " .. #s.ev .. " pieces of evidence, " .. #s.docs .. " papers"
	end
	local before = now()
	Story.settings(true)
	press("Save and return to title")
	if not waitFor(function()
		return UI.title.Visible and not Story.started
	end, 8) then
		fail("it does not go back to the title")
	end
	inspect("the title, with a saved shift")
	press(like("Continue") or "Continue")
	if not waitFor(function()
		return Story.started
	end, 8) then
		fail("the saved shift does not open")
	end
	calm()
	if now() ~= before then
		fail("the saved shift is another one: " .. now() .. ", and it was " .. before)
	end
end
local function alone()
	part("Title and menus", function()
		if not UI.title.Visible then
			fail("the title is not there")
		end
		inspect("the title")
		for _, m in { { "Medals", "Back" }, { "Outfits", "Back" }, { "Settings", "Close" } } do
			press(like(m[1]) or m[1])
			if m[1] == "Settings" then -- every one of them, there and back
				for _, s in { "Reduce flashing", "Low graphics", "Show the way" } do
					for _ = 1, 2 do
						press(like(s) or s)
						frames(3)
					end
				end
				for _, s in { "Easy", "Normal", "Hard", "Nothing" } do
					press(s)
				end
			end
			press(m[2])
			Story.toTitle()
		end
		press("New shift")
		if like("Start a new shift") then
			press("Start a new shift")
		end
		for _, role in { "daughter", "son", "father" } do
			if like("Play as " .. T.ROLES[role].name) then
				press("Play as " .. T.ROLES[role].name)
			end
		end
		press("Nothing. I am here for the story")
		E.CFG.fast = true -- it does not wait for what a player would read
		calm()
	end)
	local went = parts[#parts].ok
	for _, c in { "c1", "c2", "c3", "c4", "c4b", "c5", "c6" } do
		if not went then -- after a mistake it goes on with the next chapter
			pcall(function()
				reset()
				local s = copy(Starts[c]) or {}
				s.seed = 7
				Story.begin(s, true)
				E.CFG.fast, E.CFG.story = true, true
				calm()
			end)
		end
		went = part(T.CH[c][1] .. ": " .. T.CH[c][2], chapters[c])
		if went and c == "c2" and game.GameId == 0 then
			went = part("Saving, leaving and coming back", comeBack)
		end
	end
	part("Title afterwards", function()
		reset()
		Story.toTitle()
		for _, m in { "Chapters", "Endings" } do
			press(like(m) or m)
			press("Back")
		end
	end)
	E.CFG.story, E.CFG.diff, E.CFG.fast = false, 2, false -- from here on at its real speed
	for _, name in { "Hiding from her", "Throwing something", "Holding a door shut", "Being caught", "What each of them can do" } do
		part(name, danger[name])
	end
	E.CFG.fast = true
	for _, name in { "The people", "The sounds", "Saving" } do
		part(name, only[name])
	end
	part("Pictures", function()
		for _, p in PICTURES do
			local ok, e = xpcall(show, why, p[1])
			if not ok then
				problem("PICTURE  " .. p[1] .. " cannot be shown: " .. e.robot, e.trace)
			end
		end
	end)
end

-- ---------- several players: the robots of two or three players go through the night together ----------
local meet -- (name of the place where they wait for each other, what to tell the others) -> what each of them said
local quit -- tells the others that this one cannot go on
local function together(names, me)
	local n = #names
	local Net = require(folder:WaitForChild("Net"))
	local function all(key, data)
		return meet(key, data)
	end
	local fine = true
	local function go(name, f) -- one after the other, and if one of them is stuck, none of them goes on
		if fine and not part("Together: " .. name, f) then
			fine = false
			quit()
		end
	end
	local function flat() -- what everybody should agree on
		local s, o = S(), {}
		for _, k in { "step", "good", "asked", "ent", "torch" } do
			o[k] = tostring(s[k])
		end
		for _, k in { "ev", "docs", "order", "power" } do
			local l = table.clone(s[k])
			table.sort(l)
			o[k] = table.concat(l, " ")
		end
		return o
	end
	local function same(key)
		task.wait(0.6)
		calm()
		local mine, said = flat(), all("same " .. key, flat())
		for i, o in said do
			for k, v in o do
				if mine[k] and mine[k] ~= v then
					problem("TOGETHER  " .. names[i] .. " has another " .. k .. " than " .. names[me] .. " at " .. key .. ": " .. v .. " / " .. mine[k])
				end
			end
		end
	end
	local turn = 0
	local function step(id, nextStep, f) -- they take turns
		turn += 1
		doing = "Together: " .. id
		if (turn - 1) % n + 1 == me then
			use(id)
			if f then
				f()
			end
		end
		if nextStep and not through(function()
			return S().step == nextStep
		end, 90) then
			fail(id .. " did not lead to " .. nextStep .. " for " .. names[me])
		end
		calm(90)
		all("after " .. turn .. " " .. id)
	end
	go("meeting", function()
		if me == 1 then
			press("Play together, up to 3 players")
			press("Open a shift for my family")
			if not waitFor(function()
				return button("Begin a new shift")
			end, 20) then
				fail("the family does not open")
			end
		end
		all("open")
		if me > 1 then
			press("Play together, up to 3 players")
			local words = waitFor(function()
				return like(names[1] .. ", ")
			end, 20)
			if not words then
				fail("the family of " .. names[1] .. " is not in the list")
			end
			inspect("the list of families")
			press(words)
			if not waitFor(function()
				return like("You are ") and Net.party
			end, 20) then
				fail("it is not possible to join the family")
			end
		end
		all("joined")
		inspect("the family")
		E.CFG.story, E.CFG.fast = true, true
		if me == 1 then
			press("Begin a new shift")
		end
		if not through(function()
			return Story.started and not Story.waiting
		end, 60) then
			fail("not everybody came inside")
		end
		calm(90)
		if #Net.party.members ~= n then
			problem("TOGETHER  the family has " .. #Net.party.members .. " members and not " .. n)
		end
		same("the beginning")
	end)
	go("a look at each other", function()
		put(-6.4 + me * 1.3, (me - 2) * 0.35, 0)
		E.CFG.fast = false
		task.wait(1)
		local Family = require(folder:WaitForChild("Family"))
		local others = #Family.here()
		if others ~= n - 1 then
			problem("TOGETHER  " .. names[me] .. " sees " .. others .. " of the others, not " .. n - 1)
		end
		for _, m in Family.here() do
			face(m.x, 1.3, m.z)
			task.wait(4)
		end
		for i = 1, n do -- everybody calls out once, and the others hear it
			UI.lastCaption = nil
			all("call " .. i)
			if i == me then
				Story.call(i)
			elseif not waitFor(function()
				return string.find(UI.lastCaption or "", T.CALLS[i], 1, true)
			end, 10) then
				problem("TOGETHER  " .. names[me] .. " does not hear " .. names[i] .. " call")
			end
			all("heard " .. i)
		end
		E.CFG.fast = true
		all("looked")
	end)
	go("chapters one and two", function()
		step("gown", "c1_bell")
		step("bennett", "c1_book", job.intake)
		step("book", "c1_ward", job.close)
		step("ward", "c1_prep")
		step("table", "c1_exam", job.prelim)
		step("table", "c1_phone", job.external)
		step("phone", "c2_ward")
		same("chapter two")
		step("ward", "c2_exam")
		step("films", "c2_spec", job.internal)
		step("tray", "c2_log", job.specimens)
		step("fridge", "c2_slide", job.shelve)
		step("stain", "c2_micro", job.stain)
		step("micro", "c2_back", job.focus)
		step("ward", "c2_cold")
		step("d6")
		step("klog", "c3_lab", job.close)
		same("chapter three")
	end)
	go("chapters three and four", function()
		step("labpc", "c3_files", job.labs)
		step("b61", nil, job.close)
		step("b74", nil, job.close)
		step("b89", "c3_pat", job.close)
		step("etab", "c3_staff", job.pattern)
		step("cabinet", "c3_cctv", job.close)
		step("cctv", "c3_ward", job.watchRoom)
		step("ward", "c4_exit")
		same("chapter four")
		step("exit", "c4_fuse")
		step("fuse", "c4_gen")
		step("gen", "c4_pow", job.generator)
		step("pow", "c4_cam", job.power)
		step("cctv", "c4_draw", job.coldCamera)
		step("d9", "c4_locker")
		step("lockerW", "c4_find", job.locker)
		step("drawerO", nil, job.close)
		step("b58", nil, job.close)
		step("cellar", "c4b_boiler")
	end)
	go("pulling somebody free", function()
		local ids = all("numbers", { id = player.UserId })
		local held, helper = ids[2].id, if n == 3 then 3 else 1
		local Family = require(folder:WaitForChild("Family"))
		put(-6 + me * 0.9, 0, 0)
		task.wait(0.8)
		all("in the corridor")
		if me == 1 then -- the one who opened the shift says whom she gets hold of
			Net.send("grab", { f = false }, held)
		end
		if me == 2 then
			if not waitFor(function()
				return P.hide and P.hide.held
			end, 15) then
				fail("she does not get hold of " .. names[2])
			end
			Story.use() -- meanwhile you look through the eyes of the others
			if not waitFor(function()
				return E.view.cf
			end, 5) then
				problem("TOGETHER  " .. names[2] .. " cannot look through the eyes of the others")
			end
		elseif not waitFor(function()
			return Family.mates[held] and Family.mates[held].held
		end, 15) then
			fail(names[me] .. " does not see that " .. names[2] .. " is held")
		end
		all("held")
		if me == helper then
			local id = waitFor(function()
				for _, h in E.hots do
					if h.mate and h.mate.id == held and h.label() then
						return h.id
					end
				end
				return nil
			end, 10)
			if not id then
				fail("nobody can pull " .. names[2] .. " free")
			end
			use(id)
		elseif me == 2 then
			if not waitFor(function()
				return not P.hide
			end, 20) then
				fail(names[2] .. " is not pulled free")
			elseif not string.find(UI.lastToast or "", "pulled you free", 1, true) then
				fail(names[2] .. " is free, but not because somebody came to help: " .. tostring(UI.lastToast))
			end
		end
		all("free")
		same("the corridor")
	end)
	go("the cellar", function()
		step("firebox", "c4b_shutter", job.letter)
		-- one holds the chain, the other goes under the shutter
		if me == 1 then
			use("chain")
		elseif me == 2 then
			if not waitFor(function()
				return E.doors.V.open > 0.9
			end, 30) then
				fail("the shutter does not rise for the others")
			end
			use("lever")
		end
		is("c4b_safe")
		all("shutter")
		-- one stands at the safe, the other reads its number off the camera
		if me == 1 then
			put(3, 16.1)
		elseif me == 2 then
			use("cctv")
			press(L.CAMS.V.name)
			if not waitFor(function()
				return X.know
			end, 30) then
				fail("the camera does not show the number while somebody stands at the safe")
			end
			press("Tell the others the number")
		end
		if not waitFor(function()
			return X.know
		end, 60) then
			fail(names[me] .. " was not told the number")
		end
		if me == 2 then
			press("Step back")
		end
		calm()
		all("number")
		if me == 1 then
			use("safe")
			job.safe()
		end
		is("c4b_past")
		past()
		is("c4b_up")
		all("back from 1958")
		put(-3 + me * 0.6, -2.4)
		is("c5_last")
		same("chapter five")
	end)
	go("the end", function()
		step("table", "c5_board", job.final)
		step("desk", "c5_bell", job.board)
		step("book", "c5_rep", job.visitors)
		same("the report")
		if me == 1 then
			use("table")
			job.report()
		end
		if not through(function()
			return UI.card.Visible and #UI.buttons >= 3
		end, 90) then
			fail("no ending came for " .. names[me])
		end
		inspect("the ending, together")
		remark("The ending for " .. names[me] .. ": " .. tostring(UI.cardTitle))
		all("ending")
		if me == n then
			press("Walk out into the morning")
		end
		is("c6_out")
		calm(90)
		turn = 0
		step("exit", "c6_yard")
		step("bennettY", "c6_gate")
		if me == 1 then
			use("gate")
		end
		if not through(function()
			return UI.card.Visible and UI.cardTitle == "The Last Examination"
		end, 90) then
			fail("the last page does not come for " .. names[me])
		end
		all("last page")
		press("Return to title")
		if not waitFor(function()
			return not Story.started
		end, 10) then
			fail("it does not go back to the title")
		end
	end)
	E.CFG.fast = true
	part("The people", only["The people"])
end

-- ---------- the report ----------
local function seconds(s)
	return if s < 90 then math.ceil(s) .. " seconds" else math.ceil(s / 60) .. " minutes"
end
local function write(title)
	local t = { "THE LAST EXAMINATION, " .. title }
	local function line(s)
		table.insert(t, s)
	end
	line(if #problems == 0 then "Result: no problems found." else "Result: " .. #problems .. (if #problems == 1 then " problem" else " problems") .. " found, see below.")
	line("It took " .. seconds(since()) .. ".")
	line("")
	for _, p in parts do
		line((if not p.ok then "STUCK  " elseif p.clean then "ok     " else "LOOK   ") .. p.name .. " (" .. seconds(p.took) .. ")")
	end
	line("")
	for _, r in remarks do
		line(r)
	end
	if stamps.peopleReady then
		line("The realistic people were ready after " .. seconds(stamps.peopleReady) .. (if stamps.vaneReady then ", the last one after " .. seconds(stamps.vaneReady) else ""))
	end
	line("Things used by looking at them and pressing E: " .. pointed .. (if disturbed > 0 then ". Something turned the view away " .. disturbed .. " times, perhaps the mouse" else ""))
	line("Pages of words looked over: " .. screens .. ", on a screen of " .. gui.AbsoluteSize.X .. " x " .. gui.AbsoluteSize.Y)
	local n, sum, worst, stops, at = 0, 0, 0, 0, ""
	for name, f in speed do
		if name ~= "Starting" then
			n += f.n
			sum += f.sum
			stops += f.stops
			if f.worst > worst then
				worst, at = f.worst, name
			end
		end
	end
	if n > 0 then
		line(string.format("Speed: %d pictures a second on average. The longest stop was %.2f seconds (%s), and %d were longer than a quarter of a second", n / sum, worst, at, stops))
	end
	if away + (if awayAt then os.clock() - awayAt else 0) > 5 then
		line("The Studio window was not in front for a while, which can slow it down")
	end
	pcall(function()
		line(string.format("Memory: %d MB", Stats:GetTotalMemoryUsageMb()))
	end)
	if #problems > 0 then
		line("")
		line("PROBLEMS")
		for i, p in problems do
			line(i .. ". [" .. p.at .. (if p.count > 1 then ", " .. p.count .. " times" else "") .. "] " .. p.text)
			if p.more and p.more ~= "" then
				line("   " .. string.gsub(string.sub(p.more, 1, 700), "\n", "\n   "))
			end
		end
	end
	return table.concat(t, "\n")
end
local page
local function report(text)
	if page then
		page:Destroy()
	end
	page = box("Frame", { Name = "Report", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.86, 0, 0.84, 0), ZIndex = 5 }, screen)
	local sheet = box("ScrollingFrame", { Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 1, -68), BackgroundColor3 = Color3.fromRGB(8, 22, 19), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 8 }, page)
	box("TextBox", { Name = "Words", Text = text, TextEditable = false, ClearTextOnFocus = false, MultiLine = true, BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 15, AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -26, 0, 0) }, sheet)
	box("TextLabel", { Text = "The test robot has finished. To copy this: click the words, then Ctrl+A and Ctrl+C.", BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 16), Size = UDim2.new(1, -240, 0, 30), TextSize = 18 }, page)
	local away2 = box("TextButton", { Text = "Play it myself", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(150, 34), BackgroundColor3 = Color3.fromRGB(44, 98, 84), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }, page)
	away2.Activated:Connect(function()
		script:SetAttribute("Show", "play")
	end)
end

-- ---------- here it begins ----------
task.wait(1)
local ready = start()
if ready then
	-- in a test with a server and several players, they are called Player1, Player2 and so on, with numbers below zero
	local meeting = ReplicatedStorage:WaitForChild("TestRobot", 10)
	local names, me
	if meeting and (player.UserId < 0 or script:GetAttribute("Together")) then
		doing = "Waiting for the other players"
		names, me = meeting:InvokeServer("ready")
	end
	if names and #names > 1 then
		meet = function(key, data)
			local said, missing = meeting:InvokeServer("meet", key, data or {})
			if missing then
				fail("waited in vain for " .. missing .. " at: " .. key)
			end
			return said
		end
		quit = function()
			meeting:InvokeServer("out")
		end
		together(names, me)
	else
		alone()
	end
	if meeting then -- what the server complained about
		doing = "The server"
		for _, text in meeting:InvokeServer("heard") do
			problem("ON THE SERVER  " .. text)
		end
	end
	pcall(function()
		reset()
		Story.toTitle()
	end)
	E.CFG.fast, E.CFG.story, E.CFG.diff, E.CFG.role = false, false, 2, "father"
	local text = write(if names and #names > 1 then "ROBOT TEST WITH " .. #names .. " PLAYERS, " .. string.upper(names[me]) else "ROBOT TEST")
	running = false
	doing = "Finished"
	strip.Text = "  TEST ROBOT: finished\n  Problems: " .. #problems
	report(text)
	script:SetAttribute("Report", text)
	script:SetAttribute("State", "report")
	print("=== ROBOT REPORT ===")
	for _, l in string.split(text, "\n") do
		print(l)
	end
	print("=== END OF THE REPORT ===")
else
	running = false
	local text = "THE LAST EXAMINATION, ROBOT TEST\nThe game does not start.\n"
	for i, p in problems do
		text ..= "\n" .. i .. ". " .. p.text .. (if p.more then "\n   " .. p.more else "")
	end
	report(text)
	script:SetAttribute("Report", text)
	script:SetAttribute("State", "report")
	print("=== ROBOT REPORT ===\n" .. text .. "\n=== END OF THE REPORT ===")
end

-- from here on it shows what it is asked to show
local now = nil
while ready do
	local want = script:GetAttribute("Show")
	if want ~= now and type(want) == "string" and want ~= "" then
		now = want
		if want == "report" then
			reset()
			Story.toTitle()
			if page then
				page.Visible = true
			end
			script:SetAttribute("State", "report")
		elseif want == "play" then
			E.view.old = false
			reset()
			Story.toTitle()
			if page then
				page.Visible = false
			end
			E.CFG.fast = false
			strip.Visible = false
			script:SetAttribute("State", "play")
		else
			if page then
				page.Visible = false
			end
			local ok, what = xpcall(show, why, want)
			strip.Visible = true
			strip.Text = "  PICTURE: " .. want .. (if ok and what then "" else "\n  this one cannot be shown")
			script:SetAttribute("Look", if ok then what or "there is no picture with this name" else what.robot)
			script:SetAttribute("State", want)
		end
	end
	task.wait(0.2)
end
