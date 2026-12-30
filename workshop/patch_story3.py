# the ten additions: everything they need to touch in the story that was already there
rep("""local ending, finale
""","""local ending, finale
local X = {} -- the cellar, 1958, medals, outfits, things to throw, doors to hold: one table, because a script may only have 200 names
Story.X = X
""")
rep("Story.meta = { ends = {}, tags = {}, finds = {} }","Story.meta = { ends = {}, tags = {}, finds = {}, medals = {} }")
rep("""		Story.meta = { ends = if type(m.ends) == "table" then m.ends else {}, tags = if type(m.tags) == "table" then m.tags else {}, finds = if type(m.finds) == "table" then m.finds else {} }
""","""		local function t(k)
			return if type(m[k]) == "table" then m[k] else {}
		end
		Story.meta = { ends = t("ends"), tags = t("tags"), finds = t("finds"), medals = t("medals") }
		-- what was already done before there were medals
		local got, all = Story.meta.medals, 0
		for _, e in T.ENDS do
			if Story.meta.ends[e.key] then
				all += 1
				got.truth = got.truth or string.sub(e.key, 1, 5) == "truth" or nil
			end
		end
		got.ends = got.ends or all >= #T.ENDS or nil
		got.tags = got.tags or #Story.meta.tags >= #T.NAMES or nil
		got.pages = got.pages or #Story.meta.finds >= #T.ROLE_ORDER or nil
""")
rep("-- kept from one shift to the next: the endings you have seen, the name tags, and the page each Mercer can find","-- kept from one shift to the next: the endings you have seen, the name tags, the page each Mercer can find, and the medals")
rep("min = 1422, p = { 11, -3, 0 }, picked = {} }","min = 1422, p = { 11, -3, 0 }, picked = {}, seed = 0 }")
rep("""local function ch()
	return tonumber(string.sub(S.step, 2, 2))
end
""","""local function ch() -- the cellar belongs to the fourth: the power is still out
	return tonumber(string.sub(S.step, 2, 2))
end
local function chapterOf(step)
	return string.match(step, "^(c%d%a?)_") or "c1"
end
""")
rep("""local function save(now)
	S.p = { P.x, P.z, P.yaw }""","""local function save(now)
	if Story.waiting then
		return
	end
	S.p = if X.past then { 3, 16.15, math.pi } else { P.x, P.z, P.yaw }""")
# the world
rep("""	Snd.loop("Dread", ({ 0, 0.25, 0.6, 1, 0.8, 0 })[c])
end
Story.sync = sync""","""	Snd.loop("Dread", ({ 0, 0.25, 0.6, 1, 0.8, 0 })[c])
	X.below()
	X.things()
	if X.past then
		X.pastSync()
	end
end
Story.sync = sync""")
rep("""		if has("statement") or has("ledger") then
			goal = "Keep searching, or go to the autopsy room when you are ready"
		end
	end
	if ch() == 4 and past("c4_pow") and not powered("cold") then""","""		if has("statement") or has("ledger") then
			goal, sub = if has("statement") and has("ledger") then "Unlock the cellar" else "Keep searching, or unlock the cellar", (if sub ~= "" then "Not found yet: " .. sub .. "  " else "") .. "The iron key fits the door behind the generator."
		end
	end
	sub = X.sub() or sub
	if ch() == 4 and past("c4_pow") and not powered("cold") and (S.f.spoiled or not past("c4_find")) then""")
rep("""	UI.room.Text, UI.goal.Text, UI.sub.Text, UI.time.Text = ROOMS[s.room].name, goal, sub, clock()
	UI.batt.Visible = S.torch""","""	if X.lean then
		goal, sub = "You are holding the door", "Strength " .. math.floor(X.grip / X.strength() * 100 + 0.5) .. "%. A step lets go"
	elseif X.chain then
		goal, sub = "You are holding the shutter up", "A step lets go"
	end
	if Story.waiting then
		return X.waitHud()
	elseif X.past then
		return X.pastHud()
	end
	UI.room.Text, UI.goal.Text, UI.sub.Text, UI.time.Text = ROOMS[s.room].name, goal, sub, clock()
	UI.batt.Visible = S.torch""")
rep("""				if not Story.started or string.sub(S.step, 1, 2) ~= c then""","""				if not Story.started or chapterOf(S.step) ~= c then""")
rep("""	local c = string.sub(step, 1, 2)
	if c ~= shownChapter then
		shownChapter = c
		chapter(c)
		banter(c)
	end
	sync()""","""	local c = chapterOf(step)
	if c ~= shownChapter then
		shownChapter = c
		chapter(c)
		banter(c)
	end
	sync()""")
# batteries lie somewhere else every shift
rep('batteries("battL", "b2", "Take batteries from the counter", 40)\nbatteries("kgur", "b3", "Take batteries from the gurney", 30)\n','batteries("batt1", "b2", "Take the batteries", 40)\nbatteries("batt2", "b3", "Take the batteries", 30)\nbatteries("batt3", "b4", "Take the batteries", 30)\n')
rep("""		S.f[flag] = true
		S.batt = math.min(100, S.batt + n)
		Snd.play("Tick")
		toast("Batteries")
	end)""","""		S.f[flag] = true
		E.show(id, false)
		S.batt = math.min(100, S.batt + n)
		Snd.play("Tick")
		toast("Batteries. The torch is at " .. math.floor(S.batt + 0.5) .. "%")
	end)""")
rep('	toast((if by then by .. " found name tag "','	X.kept()\n	toast((if by then by .. " found name tag "')
rep("""		if new and #Story.meta.finds >= #T.ROLE_ORDER then
			toast("Three""","""		X.kept()
		if new and #Story.meta.finds >= #T.ROLE_ORDER then
			toast("Three""")
# the cameras can see the old archive, once somebody has been down there
rep("""	for _, k in { "C", "A", "K", "L" } do
		table.insert(list,""","""	for _, k in if ch() == 4 and past("c4_find") then { "V", "C", "A", "K", "L" } else { "C", "A", "K", "L" } do
		table.insert(list,""")
rep("""		list[3].on = function()
			if S.f.camK then""","""		list[3].on = function() -- cold storage
			if S.f.camK then""")
rep("""	table.insert(b, { text = "Step back", press = closeCams })
	UI.cameraRow(b)""","""	if q.k == "V" and X.know and Net.on and S.step == "c4b_safe" then
		table.insert(b, { text = "Tell the others the number", main = true, press = Story.tellNumber })
	end
	table.insert(b, { text = "Step back", press = closeCams })
	UI.cameraRow(b)""")
# the casebook
rep("""	if not Story.started or Story.busy or E.frozen then
		return
	end
	tab = tab or "ev\"""","""	if not Story.started or Story.busy or E.frozen or Story.waiting or X.past then
		return
	end
	tab = tab or "ev\"""")
a=s.index("			local inside = {}\n");b=s.index("			local others = {}\n",a);s=s[:a]+s[b:]
rep("""			table.insert(items, { "map", rooms = inside, doors = doors, goal = STEPS[S.step].room, others = others, x = P.x, z = P.z, yaw = P.yaw })
""","""			X.maps(items, others)
""")
# settings
rep("P  pause\" .. (if Net.on then","R  throw what you are carrying\\nV  hold a shut door shut, or let go of it\\nP  pause\" .. (if Net.on then")
rep("Buttons are on the right.\" else","Buttons are on the right. Hold keeps a shut door shut, Throw throws what you are carrying.\" else")
# endings
rep("""	Story.meta.ends[if k == "official" then k else k .. "." .. v] = true
	save(true)""","""	Story.meta.ends[if k == "official" then k else k .. "." .. v] = true
	X.atEnd(k)
	save(true)""")
rep("""	last ..= Story.tonight()
""","""	last ..= Story.tonight()
	if #X.new > 0 then
		last ..= "\\n\\nMedals earned: " .. table.concat(X.new, ", ") .. "."
	end
""")
# the title
rep("""CH[string.sub(saved.step, 1, 2)][2]""","""CH[chapterOf(saved.step)][2]""")
rep("""for _, c in { "c1", "c2", "c3", "c4", "c5", "c6" } do""","""for _, c in T.CH_ORDER do""")
rep("""							Story.begin(copy(Starts[c]), true)""","""							local s = copy(Starts[c])
							s.seed, s.f.cut = 0, true -- laid out anew, and not a whole shift
							Story.begin(s, true)""")
rep("""		table.insert(specs, { text = "Chapters", press = chapters })""","""		table.insert(specs, { text = "Chapters", half = true, press = chapters })""")
rep("""		table.insert(specs, { text = "Endings, " .. found .. " of " .. #T.ENDS, press""","""		table.insert(specs, { text = "Endings, " .. found .. " of " .. #T.ENDS, half = true, press""")
rep("""	table.insert(specs, { text = "Settings and controls", press = function()
		Story.settings(false)
	end })""","""	table.insert(specs, { text = "Medals, " .. X.medals() .. " of " .. #X.MEDALS, half = true, press = function()
		X.medalList(back)
	end })
	table.insert(specs, { text = "Outfits", half = true, press = function()
		X.wardrobe(back)
	end })
	table.insert(specs, { text = "Settings", half = true, press = function()
		Story.settings(false)
	end })""")
# every frame
rep("""	if Story.started and not E.frozen and not Story.busy and P.hide then
		return unhide()""","""	if Story.started and not E.frozen and not Story.busy and P.hide then
		if P.hide.held then
			return X.nextEyes()
		end
		return unhide()""")
rep("""function Story.torch()
	if Story.started and S.torch and not P.hide then""","""function Story.torch()
	if Story.started and S.torch and not P.hide and not X.past then""")
a=s.index("local function doorway(r)\n");b=s.index("local function guide()\n",a)
s=s[:a]+"""local function doorway(r)
	if X.DOORWAY[r] then
		return X.DOORWAY[r][1], X.DOORWAY[r][2]
	end
	return ROOMS[r].door, if ROOMS[r].south then 1.3 else -1.3
end
"""+s[b:]
rep("""c4_locker = "lockerW", c5_last""","""c4_locker = "lockerW", c4b_boiler = "firebox", c4b_shutter = "chain", c4b_safe = "safe", c4b_up = "table", c5_last""")
rep("""		id = if not has("statement") then "drawerO" elseif not has("ledger") then "E" else "table"
	end""","""		id = if not has("statement") then "drawerO" elseif not has("ledger") then "E" else "cellar"
	end
	id = X.goal() or id
	if X.past then
		id = X.STAGE[X.past.stage] and X.STAGE[X.past.stage][1]
	elseif Story.waiting then
		id = "wdoor"
	end""")
rep("""	local h, r = Layout.HOTS[id], ROOMS[id]
	local room, x, y, z""","""	local h, r = id and Layout.HOTS[id], id and ROOMS[id]
	local room, x, y, z""")
rep("""		x, z = doorway(if P.room ~= "C" then P.room else room)
		y = 1.15
	end""","""		local a, b, same = X.rooms(P.room), X.rooms(room), 0
		while a[same + 1] and a[same + 1] == b[same + 1] do
			same += 1
		end
		x, z = doorway(if a[same + 1] then a[#a] else b[same + 1]) -- out of this room, or on into the next
		y = 1.15 + E.floorAt(x, z)
	end""")
rep("""		heldOn(dt)
		E.movePlayer(""","""		heldOn(dt)
		X.watch()
		X.leaning(dt)
		X.cellarStep(dt)
		X.pastStep(dt)
		if tv then
			X.camV(dt)
		end
		E.movePlayer(""")
rep("""			if ch() == 4 and past("c4_pow") and not powered("cold") and not S.f.spoiled then
				S.warm += dt""","""			if ch() == 4 and past("c4_pow") and not past("c4_find") and not powered("cold") and not S.f.spoiled then
				S.warm += dt""")
rep("""			if at("c4_find") and (has("statement") or has("ledger")) then
				if gathered(dt) then
					task.spawn(toFive)
				end
			else
				waitingFor = nil
			end""","""			if at("c4b_up") then
				if gathered(dt) then
					task.spawn(toFive)
				end
			elseif not at("c4b_past") then
				waitingFor = nil
			end""")
rep("""		guide()
		drawPins()
		UI.prompt.Text = if text then (if UI.touch then text else "[E]  " .. text) else \"\"""","""		guide()
		drawPins()
		local free = not (E.frozen or Story.busy)
		local hold = free and X.canLean()
		if UI.touch then
			UI.prompt.Text = if text then text elseif hold then "Hold keeps this door shut" else ""
		else
			local more = if hold then "[V]  Hold it shut" elseif free and X.carry and not aim and not P.hide and not X.past then "[R]  Throw " .. X.carrying() else nil
			UI.prompt.Text = (if text then "[E]  " .. text else "") .. (if text and more then "     " else "") .. (more or "")
		end""")
rep("""		UI.power(r.ability, 1 - math.max(0, power.ready - E.now) / r.cool, E.now < power.on)""","""		if X.past then
			UI.power(nil)
		else
			UI.power(r.ability, 1 - math.max(0, power.ready - E.now) / r.cool, E.now < power.on)
		end""")
rep("""	Family.draw(dt, Story.started and S.torch and not Story.busy)""","""	Family.draw(dt, Story.started and S.torch and not Story.busy and not X.past)""")
# every camera keeps its own number, whichever one is shown first
rep("""UI.camName.Text = "CAM " .. i .. "  " .. Layout.CAMS[q.k].name""","""UI.camName.Text = "CAM " .. (string.find("CAKLRV", q.k, 1, true) or i) .. "  " .. Layout.CAMS[q.k].name""")
