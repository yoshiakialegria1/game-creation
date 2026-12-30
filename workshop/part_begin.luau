-- ---------- starting and the title ----------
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
local function become(role)
	Story.role = if T.ROLES[role] then role else "father"
	local r = me()
	P.tall, P.walk, P.run, P.boost = r.eye, r.walk, r.run, 1
	power.ready, power.on, Story.strong = 0, 0, 0
	Family.wear(Story.role)
	E.double(r.body)
	if UI.touchButtons then
		UI.touchButtons.Ability.Text = r.short
	end
end
-- ---------- before the shift: the family beside the car, in the rain ----------
X.ready = {}
do
	local WAIT = { wcar = true, wboot = true, wdoor = true, wgate = true, wlamp = true }
	function X.missing() -- who has not said yet that they are ready
		local l = {}
		for _, m in if Net.party then Net.party.members else {} do
			if m.id ~= Net.party.host and not X.ready[m.id] then
				table.insert(l, T.ROLES[m.role].name)
			end
		end
		return l
	end
	local function hostName()
		local m = Net.party and Net.member(Net.party.host)
		return if m then T.ROLES[m.role].name else "the others"
	end
	function X.waitParty(p) -- somebody came, went, or has become somebody else
		if not p then
			Story.toTitle()
			return Story.lobby()
		end
		for id in table.clone(X.ready) do
			if not Net.member(id) then
				X.ready[id] = nil
			end
		end
		for id, m in table.clone(Family.mates) do
			if not Net.member(id) then
				toast(m.name .. " has left", 4)
				Family.drop(id)
			end
		end
		if Net.role() ~= Story.role then
			become(Net.role())
			X.dressed()
		end
	end
	function X.wait() -- out of the car
		if Story.waiting then
			return
		end
		S = fresh()
		S.torch = true
		X.reset()
		table.clear(X.ready)
		Story.waiting, Story.started, Story.busy = true, true, false
		become(Net.role() or CFG.role)
		X.dressed()
		X.place()
		Story.onCoop(true)
		Family.clear()
		table.clear(pins)
		P.hide, G.on = nil, false
		UI.hide(nil)
		view.cf, view.tv, view.fill, view.old = nil, 0, 0, false
		E.resetDoors()
		E.only = WAIT
		P.x, P.z = spread(21.2, -2.2)
		P.yaw, P.pitch, P.light, P.quiet = math.pi / 2, 0.04, false, false
		P.room, P.floor = E.roomAt(P.x, P.z), E.floorAt(P.x, P.z)
		sync()
		hud()
		UI.title.Visible = false
		UI.playing(true)
	end
	function X.waitHud()
		local p, missing = Net.party, X.missing()
		local names = table.concat(missing, " and ")
		UI.room.Text, UI.time.Text = "Staff car park", "23:38"
		if p and p.started then
			UI.goal.Text, UI.sub.Text = "The others are already inside", "The fire exit, under the lamp"
		elseif Net.isHost() then
			UI.goal.Text = if p and #p.members < 2 then "Wait for your family, or go in alone" elseif #missing > 0 then "Wait until everybody is ready" else "Everybody is ready. Go inside"
			UI.sub.Text = if #missing > 0 then "Not ready yet: " .. names else "The fire exit, under the lamp"
		else
			UI.goal.Text = if X.ready[Net.me] then "Wait for " .. hostName() .. " to open the door" else "Go to the fire exit when you are ready"
			UI.sub.Text = if X.ready[Net.me] then (if #missing > 0 then "Not ready yet: " .. names else "") else "The boot of the car: jackets and torches"
		end
		UI.batt.Visible = false
	end
	hot("wcar", function()
		return if Story.waiting then "Who is who, and how hard the night is" elseif ch() == 6 then "Look at your car" else nil
	end, function()
		if Story.waiting then
			return Story.lobby()
		end
		think("It starts at the first turn of the key. It never does that.")
	end)
	hot("wboot", function()
		return if Story.waiting then "Choose a jacket and a torch" else nil
	end, function()
		E.frozen = true
		X.wardrobe(function()
			E.frozen = false
		end)
	end)
	hot("wdoor", function()
		if not Story.waiting then
			return nil
		elseif Net.isHost() or (Net.party and Net.party.started) then
			return "Go inside"
		end
		return if X.ready[Net.me] then "Say that you are not ready" else "Say that you are ready"
	end, function()
		if Net.party and Net.party.started then
			Net.send("hi", {}, Net.party.host)
			toast("You knock. Somebody is coming.", 4)
		elseif Net.isHost() then
			Story.lobby()
		else
			X.ready[Net.me] = if X.ready[Net.me] then nil else true
			Net.send("ready", { v = X.ready[Net.me] == true })
			hud()
		end
	end)
	hot("wgate", function()
		return if Story.waiting then "Look at the road" else nil
	end, function()
		think("The river is over the road at the bridge. Nobody is driving home before morning.")
	end)
	hot("wlamp", function()
		return if Story.waiting then "Look up at the lamp" else nil
	end, function()
		think("One lamp for the whole yard. It has not gone out yet tonight.")
	end)
end

-- replay: from the start of a chapter. together: with the others in your party
function Story.begin(saved, replay, together, new)
	X.reset()
	S = fresh()
	for k, v in saved or {} do
		S[k] = v
	end
	if not STEPS[S.step] then
		S.step = "c1_ppe"
	end
	if type(S.seed) ~= "number" or S.seed < 1 then -- where the small things lie tonight, and where she waits
		S.seed = math.random(1, 999999)
	end
	if #Story.meta.tags >= #T.NAMES and not hasDoc("roll") then
		table.insert(S.docs, "roll")
	end
	Net.on = together or false
	if together then
		become(Net.role())
		if Net.isHost() then
			rules = { story = CFG.story, diff = CFG.diff }
		end
		wasHost = Net.isHost()
	else
		S.role = S.role or CFG.role
		become(S.role)
	end
	X.dressed()
	Story.onCoop(Net.on)
	Family.clear()
	P.hide, Story.peek, Story.outside, G.noise, Story.afterEnding, Story.afterNext, Story.refresh = nil, nil, nil, 0, nil, nil, nil
	waitingFor, using, pulling = nil, nil, false
	table.clear(pins)
	table.clear(tally)
	Story.tallySent = nil
	UI.hide(nil)
	P.x, P.z, P.yaw, P.pitch = S.p[1], S.p[2], S.p[3], 0
	if together then
		P.x, P.z = spread(P.x, P.z)
	end
	P.room, P.floor = E.roomAt(P.x, P.z), E.floorAt(P.x, P.z)
	P.light, P.quiet = S.torch and ch() == 4, false
	view.cf, view.tv, view.fill = nil, 0, 0
	E.resetDoors()
	X.place()
	G.on, G.kept, G.tx, G.prey, G.was, answering = false, nil, nil, nil, nil, false
	UI.title.Visible = false
	UI.buttons = {}
	UI.playing(true)
	E.frozen = false
	Story.started = true
	shownChapter = chapterOf(S.step)
	sync()
	remember()
	hud()
	if at("c1_phone") then
		ringing()
	elseif at("c2_cold") then
		alarm()
	elseif at("c5_bell") then
		bell()
	end
	if together and Net.isHost() then
		Net.begin()
		Net.send("full", whole(not saved))
	end
	if not saved or new then
		chapter("c1")
		toast(if UI.touch then "Left thumb walks, right thumb looks" else "W A S D to walk, mouse to look, E to use", 7)
		save()
		if together then
			banter("c1", 1.5)
		elseif T.INTRO[Story.role] then
			local l = {}
			for _, t in T.INTRO[Story.role] do
				table.insert(l, { D, t })
			end
			say(l)
		end
	elseif replay then
		chapter(shownChapter)
		save()
	end
	if at("c4b_past") and not S.f["back" .. Story.role] then
		task.spawn(X.startPast)
	end
end
function Story.load() end -- returns the saved shift, or with "coop" the one played together. Replaced by the main script
function Story.onCoop() end -- told when you start or stop playing together
local function usable(saved)
	return if type(saved) == "table" and STEPS[saved.step] then saved else nil
end
local PURSUIT = { { 0, "Nothing. I am here for the story" }, { 1, "Easy: it is slow, and hard of hearing" }, { 2, "Normal" }, { 3, "Hard: quicker, sharper ears, and a weaker torch" } }
local function setPursuit(n)
	CFG.story = n == 0
	if n > 0 then
		CFG.diff = n
	end
end
-- the one you play when you are alone
local function whoRow(show, long)
	local rows = {}
	if long then
		for _, k in T.ROLE_ORDER do
			local r = T.ROLES[k]
			table.insert(rows, { "field", r.label .. ": " .. r.full .. ", " .. r.age .. ". " .. r.power, { { text = if CFG.role == k then "You are " .. r.name else "Play as " .. r.name, on = CFG.role == k, press = function()
				CFG.role = k
				show()
			end } }, sub = table.concat(r.does, "\n") })
		end
	else
		local b = {}
		for _, k in T.ROLE_ORDER do
			table.insert(b, { text = T.ROLES[k].label .. ", " .. T.ROLES[k].name, on = CFG.role == k, press = function()
				CFG.role = k
				show()
			end })
		end
		table.insert(rows, { "field", "Play as", b })
	end
	return rows
end

-- ---------- a family of up to three ----------
function Story.lobby()
	Story.inLobby = true
	local p = Net.party
	local function back()
		Story.inLobby = false
		Net.leave()
		Story.toTitle()
	end
	local function walk() -- the panel is put away, and you stand in the rain
		Story.inLobby = false
		E.frozen = false
		hud()
	end
	local items = {}
	if not p then
		table.insert(items, { "p", "One family, one night, up to three players: a father, a daughter and a son. Each of them can do something the others cannot." })
		table.insert(items, { "btns", { { text = "Open a shift for my family", main = true, press = function()
			Net.open(CFG.role)
		end } } })
		table.insert(items, { "h", "Families on this server" })
		if #Net.list == 0 then
			table.insert(items, { "dim", "Nobody has opened a shift yet. If your friends open one, it appears here by itself." })
		end
		local b = {}
		for _, o in Net.list do
			table.insert(b, { text = o.name .. ", " .. o.count .. " of " .. Net.MAX .. (if o.started then ", already inside" else ""), press = function()
				Net.join(o.id)
			end })
		end
		table.insert(items, { "btns", b, wide = true })
		return UI.panel({ title = "Play together", x = "Back", close = back, items = items })
	end
	X.wait()
	E.frozen = true
	local host, missing = Net.member(p.host), X.missing()
	table.insert(items, { "dim", #p.members .. " of " .. Net.MAX .. " players. " .. (if p.started then "They are already inside." elseif Net.isHost() then (if #p.members < 2 then "Your friends can find this shift under Play together." elseif #missing > 0 then "Not ready yet: " .. table.concat(missing, " and ") .. "." else "Everybody is ready.") else "Waiting for " .. (host and host.name or "the first player") .. " to begin.") })
	for _, k in T.ROLE_ORDER do
		local r, by = T.ROLES[k], nil
		for _, m in p.members do
			by = if m.role == k then m else by
		end
		local mine = by and by.id == Net.me
		table.insert(items, { "field", r.label .. ": " .. r.full .. ", " .. r.age .. ". " .. r.power, { {
			text = if mine then "You are " .. r.name elseif by then by.name .. " is " .. r.name .. (if X.ready[by.id] then ", ready" else "") else "Play as " .. r.name, on = mine, off = by ~= nil and not mine, press = function()
				if not by then
					Net.pick(k)
				end
			end,
		} }, sub = table.concat(r.does, "\n") })
	end
	if p.started then
		if not Net.isHost() then
			table.insert(items, { "btns", { { text = "Go inside", main = true, press = function()
				Net.send("hi", {}, p.host)
			end } } })
		end
	elseif not Net.isHost() then
		table.insert(items, { "btns", { { text = if X.ready[Net.me] then "You are ready" else "I am ready", main = not X.ready[Net.me], on = X.ready[Net.me] == true, press = function()
			X.ready[Net.me] = if X.ready[Net.me] then nil else true
			Net.send("ready", { v = X.ready[Net.me] == true })
			Story.lobby()
		end } } })
	else
		local b = {}
		for _, d in PURSUIT do
			table.insert(b, { text = string.match(d[2], "^[%w ]+"), on = (d[1] == 0 and CFG.story) or (not CFG.story and CFG.diff == d[1]), press = function()
				setPursuit(d[1])
				Story.lobby()
			end })
		end
		table.insert(items, { "field", "What pursues you all", b })
		local saved = usable(Story.load("coop"))
		local go = { { text = "Begin a new shift", main = not saved, press = function()
			Story.inLobby = false
			UI.hidePanel()
			Story.begin(nil, false, true)
		end } }
		if saved and saved.step ~= "c1_ppe" then
			table.insert(go, 1, { text = "Continue together, " .. CH[chapterOf(saved.step)][2], main = true, press = function()
				Story.inLobby = false
				UI.hidePanel()
				Story.begin(saved, true, true)
			end })
		end
		table.insert(items, { "btns", go })
	end
	table.insert(items, { "btns", { { text = "Jackets and torches", press = function()
		Story.inLobby = false
		X.wardrobe(Story.lobby)
	end }, { text = "Leave the family", press = function()
		UI.hidePanel()
		back()
	end } } })
	UI.panel({ title = "Your family", x = "Walk about in the rain", close = walk, items = items })
end

function Story.toTitle()
	Story.started = false
	X.reset()
	Net.leave()
	rules = nil
	Family.clear()
	Story.onCoop(false)
	UI.family({})
	UI.pins({})
	UI.power(nil)
	UI.playing(false)
	local saved = usable(Story.load())
	S = fresh()
	S.step = "c1_exam"
	X.place()
	P.hide = nil
	UI.hide(nil)
	UI.marker()
	sync()
	E.show("Ward", false)
	Story.tFear = 0
	E.frozen = true
	local function back()
		Story.toTitle()
	end
	local function newShift() -- who goes in, and how hard the night is
		local items = whoRow(newShift, true)
		local b = {}
		for _, d in PURSUIT do
			table.insert(b, { text = d[2], main = d[1] == 2, press = function()
				UI.hidePanel()
				setPursuit(d[1])
				Story.begin()
			end })
		end
		table.insert(items, { "h", "What pursues you?" })
		table.insert(items, { "btns", b, wide = true })
		table.insert(items, { "dim", "You can change this at any time from the pause menu." })
		UI.panel({ title = "Who goes in tonight?", x = "Back", close = back, items = items })
	end
