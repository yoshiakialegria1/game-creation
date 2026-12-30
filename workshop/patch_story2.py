import re
# ---------- things to use ----------
rep("late twenties. Time is 03:33","mid-forties. Time is 03:33")
rep("""look = nil""","",0)
rep("""		say({ lines() })
	end)
end
for _, id in""","""		say({ lines() }, nil, true)
	end)
end
for _, id in""")
def quiet(a):
    global s
    assert s.count(a)==1,(s.count(a),a);assert a.endswith('})');s=s.replace(a,a[:-1]+', nil, true)')
quiet('say({ { "Wall chart", "Confirm case number. Confirm seal. Photograph, then record. Record what you see, not what you think." } })')
quiet('say({ { D, if ch() < 2 then "Queued. Dr. Ward runs the scans himself." else "The timestamp in the corner of the film reads 1958. The machine was installed in 2016." } })')
quiet('say({ { D, "A dial tone. Under it, very faint, someone turning pages." } })')
quiet('say({ { D, "Too dark to see more than a shape. I do not look twice." } })')
quiet('say({ { D, if c == 6 then "Grey, unshaven, and smiling a little. I did not know I was." elseif S.f.mir then "Only me. I have checked the door twice." else "Tired already, and it is not yet midnight." } })')
quiet('say({ { D, if ch() == 6 then "Daylight on wet concrete. A blackbird is sitting on the bollard." elseif S.f.win then "Rain on the empty bay. No footprints. I looked for them." else "Rain on the intake bay. The lamp over the shutter is the only light for a mile." } })')
quiet('say({ { D, if ch() < 4 then "Alarmed, and it is four degrees outside. I have a shift to finish." elseif ch() == 4 then "Still bolted. The emergency circuits do not reach this door." else "Still bolted. I am not finished here in any case." } })')
rep("""local function blackout()
	Story.busy = true""","""local function blackout(told)
	if not told then
		Net.send("fx", { n = "blackout" })
	end
	Story.busy = true""")
rep("""	elseif ch() == 4 and not CFG.story then HIDES.d6.enter else nil""","""	elseif ch() == 4 and not peaceful() then HIDES.d6.enter else nil""",0)
rep("""elseif ch() == 4 and not CFG.story then HIDES.d6.enter else nil""","""elseif ch() == 4 and not peaceful() then HIDES.d6.enter else nil""")
# the name tags
rep("""		if find(Story.meta.tags, i) then
			return
		end
		table.insert(Story.meta.tags, i)
		E.show("tag" .. i, false)
		Snd.play("Paper")
		local n = #Story.meta.tags
		toast("Name tag " .. n .. " of " .. #T.NAMES .. ": " .. who.name .. ", " .. who.age .. ". Tallow Road, " .. who.date .. " 1958.", 6)
		if n >= #T.NAMES then
			if not hasDoc("roll") then
				table.insert(S.docs, "roll")
			end
			task.delay(if CFG.fast then 0 else 4.5, toast, "All eleven. There is a page in a clerk’s handwriting in your casebook.", 8)
		end
		save(true)
	end)
end""","""		if not find(Story.meta.tags, i) then
			Net.send("tag", { i = i })
			Story.pickTag(i)
		end
	end)
end
function Story.pickTag(i, by) -- found by one, kept by all
	local who = T.NAMES[i]
	table.insert(Story.meta.tags, i)
	E.show("tag" .. i, false)
	Snd.play("Paper")
	local n = #Story.meta.tags
	toast((if by then by .. " found name tag " else "Name tag ") .. n .. " of " .. #T.NAMES .. ": " .. who.name .. ", " .. who.age .. ". Tallow Road, " .. who.date .. " 1958.", 6)
	if n >= #T.NAMES then
		if not hasDoc("roll") then
			table.insert(S.docs, "roll")
		end
		task.delay(if CFG.fast then 0 else 4.5, toast, "All eleven. There is a page in a clerk’s handwriting in your casebook.", 8)
	end
	save(true)
end

-- a page that only one of the family would find: his teacher's trick, a student's trick, and a place only a boy can reach
local function discover(k)
	local new = not find(Story.meta.finds, k)
	if new then
		table.insert(Story.meta.finds, k)
		Net.send("find", { k = k })
	end
	openDoc(T.FINDS[k], function()
		if new and #Story.meta.finds >= #T.ROLE_ORDER then
			toast("Three Mercers, three pages. They will matter at the end.", 6)
		end
	end)
	save(true)
end
hot("icase", function()
	return if Story.role == "father" and not hasDoc("crane") then "Lift the tray out of the instrument case" else "Look at the instrument case"
end, function()
	if Story.role ~= "father" then
		return think(if Story.role == "daughter" then "Old instruments, and L.C. on the lid. Dad has a case just like it. He never lets anybody lift the tray out." else "Old knives in velvet, and L.C. on the lid. Dad would know what to do with it. I do not want to.")
	elseif hasDoc("crane") then
		return openDoc("crane")
	end
	say({ { D, "L.C. My teacher had a case like this one. You press here, and here, and the tray comes out." }, { D, "There is a second bottom. And a note." } })
	discover("father")
end)
hot("npad", function()
	return if Story.role == "daughter" and not hasDoc("pressed") then "Rub a pencil over the notepad" else "Look at the notepad"
end, function()
	if Story.role ~= "daughter" then
		return think(if Story.role == "father" then "Blank. The top sheet is dented. Nell used to read my shopping lists that way, with a pencil." else "Blank, but it is all dents. Nell showed me a trick with a pencil once. I was not listening.")
	elseif hasDoc("pressed") then
		return openDoc("pressed")
	end
	Snd.play("Paper")
	say({ { D, "Whoever wrote on the sheet above this one pressed hard. A soft pencil, flat, and very lightly..." }, { D, "There. It comes up white." } })
	discover("daughter")
end)

-- the air duct along the south side. Only the son fits
local DUCTS = {
	duct1 = { name = "The laboratory", x = -2.4, z = 2.6, yaw = -math.pi / 2 },
	duct2 = { name = "The evidence room", x = -7.0, z = 1.9, yaw = math.pi },
	duct3 = { name = "The staff office", x = -8.75, z = 2.6, yaw = math.pi / 2 },
}
for id, d in DUCTS do
	hot(id, function()
		return if ch() == 4 and Story.role == "son" then "Crawl into the air duct" else "Look at the air duct"
	end, function()
		if Story.role ~= "son" then
			return think(if Story.role == "father" then "An air duct, big enough for a cat. Or for Theo." else "I might get my head in. Theo could get the rest of him in too.")
		elseif ch() ~= 4 then
			return think("The screws are loose. I could fit in there. I am not going to, but I could.")
		end
		local ways, names = {}, {}
		for _, k in { "duct1", "duct2", "duct3" } do
			if k ~= id then
				table.insert(ways, k)
				table.insert(names, DUCTS[k].name)
			end
		end
		table.insert(names, "Stay here")
		local to = DUCTS[ways[say({ { D, "Elbows and knees. It smells of dust and pennies. Where does it come out?" } }, names, true) or 3]]
		if not to or P.hide or Story.busy then
			return
		end
		P.hide = { id = "duct", eye = { d.x, 0.42, d.z }, yaw = d.yaw + math.pi, turn = 0.3, light = P.light }
		P.yaw, P.pitch, P.quiet = P.hide.yaw, 0, false
		UI.hide("under")
		for _ = 1, 4 do
			Snd.play("Metal", { x = P.x, z = P.z }, 0.35, 0.8)
			wait(0.8)
		end
		if not (P.hide and P.hide.id == "duct") then
			return
		end
		P.hide = nil
		UI.hide(nil)
		P.x, P.z, P.yaw = to.x, to.z, to.yaw
		P.room = E.roomAt(P.x, P.z)
		if not hasDoc("ductpage") then
			say({ { D, "There was something in there. Paper, folded up small, pushed into the seam." } })
			discover("son")
		end
	end)
end""")
# her, outside in the rain
rep("""				E.place("Ruth", -8.9, 0, -9.4, math.pi)
				E.show("Ruth", true)
				Story.outside = true
				task.spawn(say,""","""				Net.send("fx", { n = "bay" })
				Story.bay()
				task.spawn(say,""")
# the last examination begins
rep("""	go("c5_last")
	P.x, P.z, P.yaw = -3, -2.6, 0
	say({""","""	waitingFor, P.hide = nil, nil
	UI.hide(nil)
	go("c5_last")
	P.x, P.z = spread(-3, -2.6)
	P.yaw = 0
	Story.busy = false
	say({""")
# the map
rep("goal = STEPS[S.step].room, x = P.x,","goal = STEPS[S.step].room, others = others, x = P.x,")
rep("""			table.insert(items, { "map",""","""			local others = {}
			for _, m in Family.here() do
				local c = T.ROLES[m.role].color
				table.insert(others, { x = m.x, z = m.z, color = rgb(c[1], c[2], c[3]) })
			end
			table.insert(items, { "map",""")
rep("""You are the white arrow. The current objective""","""You are the white arrow. " .. (if Net.on then "The others are the coloured dots. " else "") .. "The current objective""")
rep("""				table.insert(items, { "p", table.concat(names, "\\n") })
			end""","""				table.insert(items, { "p", table.concat(names, "\\n") })
			end
			table.insert(items, { "h", "Pages only a Mercer would find: " .. #Story.meta.finds .. " of " .. #T.ROLE_ORDER })
			for _, k in Story.meta.finds do
				if T.FINDS[k] and not hasDoc(T.FINDS[k]) then
					table.insert(items, { "btns", { { text = DOC[T.FINDS[k]][1] .. ", found by " .. T.ROLES[k].name, press = function()
						panel({ title = DOC[T.FINDS[k]][1], items = { { "paper", DOC[T.FINDS[k]][2] }, back } })
					end } }, wide = true })
				end
			end""")
# settings
rep("""			{ "field", "What pursues you", (function()""","""			if Net.on then { "dim", "What pursues you all was chosen by the one who opened this shift." } else { "field", "What pursues you", (function()""")
rep("""				return b
			end)() },
			{ "h", "Controls" },""","""				return b
			end)() },
			{ "h", me().name .. ", " .. string.lower(me().label) .. ": " .. string.lower(me().power) },
			{ "p", table.concat(me().does, "\\n") },
			{ "h", "Controls" },""")
rep("J or Tab  casebook, M  map\\nP  pause\"","Q  your ability\\nJ or Tab  casebook, M  map\\nP  pause\" .. (if Net.on then \"\\nT, or 1 to 6  say something to the others\" else \"\")")
rep("{ text = \"Save and return to title\", press = function()\n				hidePanel()\n				save(true)","{ text = if Net.on then \"Save, and leave the others\" else \"Save and return to title\", press = function()\n				hidePanel()\n				save(true)")
rep('title = if ingame then "Paused" else','title = if ingame then (if Net.on then "The others keep going" else "Paused") else')
# endings
rep("""function ending(k, v)
	Story.busy, E.frozen = true, true""","""function ending(k, v, told) -- told: somebody else signed
	if Story.afterEnding then
		return
	end
	if not told then
		Net.send("ending", { k = k, v = v })
	end
	while told and Story.busy do
		task.wait()
	end
	if not Story.started then
		return
	end
	if tv then
		Story.closeCams(true)
	end
	if UI.panelOpen then
		hidePanel()
	end
	P.hide = nil
	UI.hide(nil)
	Story.busy, E.frozen = true, true""")
rep("""		return function()
			UI.hideCard()
			view.cf, view.fill = nil, 0""","""		return function(silent)
			if not Story.afterEnding then
				return
			end
			Story.afterEnding = nil
			UI.hideCard()
			view.cf, view.fill = nil, 0""")
rep("""			sync()
			hud()
			after()
		end
	end""","""			sync()
			hud()
			after(silent)
		end
	end""")
a=s.index("	local buttons = {}\n	if k == \"truth\" then -- only an honest");b=s.index("	UI.showCard(if k == \"truth\" and v ~= \"full\"")
s=s[:a]+"""	if k == "truth" and #Story.meta.finds >= #T.ROLE_ORDER then
		last ..= "\\n\\nThree pages are pinned to the back of the report: a note, a pencil rubbing, and a sheet folded very small. Under them, in the same neat hand: Thank you. All three of you."
	end
	-- together, one of you chooses for everybody
	local acts = {
		walk = out(function(silent)
			UI.playing(true)
			if not silent then
				task.spawn(Story.epilogue)
			end
		end),
		report = out(function()
			UI.playing(true)
			P.x, P.z = spread(-3, -3.6)
			P.yaw, P.pitch = 0, -0.3
		end),
		title = out(function()
			Story.toTitle()
		end),
	}
	Story.afterEnding = acts
	local function choose(w)
		return function()
			if Story.afterEnding then
				Net.send("after", { w = w })
				acts[w]()
			end
		end
	end
	local buttons = {}
	if k == "truth" then -- only an honest report lets you leave
		table.insert(buttons, { text = "Walk out into the morning", main = true, press = choose("walk") })
	end
	table.insert(buttons, { text = "Return to the final report", main = k ~= "truth", press = choose("report") })
	table.insert(buttons, { text = "Return to title", press = acts.title })
	if Story.afterNext and acts[Story.afterNext] then -- somebody has already chosen
		local w = Story.afterNext
		Story.afterNext = nil
		return acts[w](true)
	end
"""+s[b:]
rep("	P.x, P.z, P.yaw, P.pitch = -3, -2.5, math.pi, 0\n	go(\"c6_out\")","	P.x, P.z = spread(-3, -2.5)\n	P.yaw, P.pitch = math.pi, 0\n	go(\"c6_out\")")
rep("""function finale()
	Story.busy, E.frozen = true, true""","""function finale(told)
	if not told then
		Net.send("finale", {})
	end
	while told and Story.busy do
		task.wait()
	end
	if UI.panelOpen then
		hidePanel()
	end
	Story.busy, E.frozen = true, true""")
rep("""Daniel Mercer kept it.\\n\\nName tags found""","""Daniel Mercer kept it." .. (if Net.on or Story.role ~= "father" or #Story.meta.finds > 1 then "\\n\\nNell Mercer went back to her lectures in the new year, and changed her course to pathology. Theo Mercer says he does not think about that night. He has not lost a race since." else "") .. "\\n\\nName tags found""")
rep("""			UI.hideCard()
			S.step, S.p = "c5_rep\"""","""			UI.hideCard()
			local coop = Net.on
			Net.on = false -- the others may still be reading
			S.step, S.p = "c5_rep\"""")
rep("			Story.onSave(S, true)\n			Story.busy = false","			Story.onSave(S, true, coop)\n			Story.busy = false")
# starting
a=s.index("-- ---------- starting and the title ----------");b=s.index("	local found, truth = 0, false\n")
s=s[:a]+open('part_coop.luau').read()+open('part_more.luau').read()+open('part_past.luau').read()+open('part_begin.luau').read()+s[b:]
rep("""	table.insert(specs, { text = "New shift", main = not saved, press""","""	table.insert(specs, { text = "Play together, up to 3 players", press = function()
		if Net.start() then
			Story.lobby()
		else
			toast("Playing together needs the Coop script in ServerScriptService.", 5)
		end
	end })
	table.insert(specs, #specs, { text = "New shift", main = not saved, press""")
rep("""		table.insert(specs, { text = "Chapters", press = function()
			local b = {}""","""		local function chapters()
			local b = {}""")
rep("""							Story.begin(copy(Starts[c]), true)
						end
					end })
				end
			end
			UI.panel({ title = "Chapters", small = true, x = "Back", close = back, items = {
				{ "dim", "Begin again from the start of a chapter. Name tags you have found stay found. This replaces your saved shift." }, { "btns", b, wide = true },
			} })
		end })""","""							Story.begin(copy(Starts[c]), true)
						end
					end })
				end
			end
			UI.panel({ title = "Chapters", small = true, x = "Back", close = back, items = {
				{ "dim", "Begin again from the start of a chapter. Name tags you have found stay found. This replaces your saved shift." }, whoRow(chapters)[1], { "btns", b, wide = true },
			} })
		end
		table.insert(specs, { text = "Chapters", press = chapters })""")
rep("""one for each resident of the Tallow Road Home." })""","""one for each resident of the Tallow Road Home." })
			table.insert(items, { "h", "The pages" })
			table.insert(items, { "p", #Story.meta.finds .. " of " .. #T.ROLE_ORDER .. " found. The father, the daughter and the son can each find one that the other two cannot." })""")
# every frame
rep("""	local want = 0
	if Story.started then
		E.movePlayer(""","""	local want = 0
	if Story.started then
		P.boost = if me().power == "Fast runner" and E.now < power.on then 1.35 else 1
		heldOn(dt)
		E.movePlayer(""")
rep("""S.batt - dt * diff().drain)""","""S.batt - dt * diff().drain * me().drain)""")
rep("""			if at("c4_find") and (has("statement") or has("ledger")) and P.room == "A" and P.z < -1.8 then
				task.spawn(toFive)
			end
""","")
rep("""			behindGlass(dt)
			if Story.outside""","""			behindGlass(dt)
			if at("c4_find") and (has("statement") or has("ledger")) then
				if gathered(dt) then
					task.spawn(toFive)
				end
			else
				waitingFor = nil
			end
			if Story.outside""")
rep("""			if P.hide then
				text = "Come out"
			else""","""			if P.hide then
				text = if HIDES[P.hide.id] then "Come out" else nil
			else""")
rep("""		guide()
		UI.prompt.Text""","""		guide()
		drawPins()
		UI.prompt.Text""")
rep("""			hudT = 0.4
			hud()""","""			hudT = 0.4
			hud()
			familyList()""")
rep("""		if E.fear > 0.35 then
			beatT""","""		local r = me()
		UI.power(r.ability, 1 - math.max(0, power.ready - E.now) / r.cool, E.now < power.on)
		if E.fear > 0.35 then
			beatT""")
rep("""	E.drawView(dt, want)
end""","""	E.drawView(dt, want)
	Family.draw(dt, Story.started and S.torch and not Story.busy)
	exchange(dt)
end""")
# declared early, because the pieces above and below both need them
rep("""local S
local tv
""","""local S
local tv
local ending, finale
local mateHots, pulling = {}, false -- the ones who can be pulled free
""")
rep("\nlocal ending\nlocal function report()","\nlocal function report()")
rep("local finale\nhot(\"gate\"","hot(\"gate\"")
rep("""local function toFive()
	Story.busy = true""","""function Story.bay() -- somebody is standing in the rain
	E.place("Ruth", -8.9, 0, -9.4, math.pi)
	E.show("Ruth", true)
	Story.outside = true
end
local function toFive()
	Story.busy = true""")

# ---------- more: what they did tonight, what came in from the car ----------
rep("local mateHots, pulling = {}, false -- the ones who can be pulled free","""local mateHots, pulling = {}, false -- the ones who can be pulled free
local tally = {} -- what each of the others did tonight
local function note(k) -- counts what you did, for the last page
	if S then
		S.f[k] = (S.f[k] or 0) + 1
	end
end""")
rep("""	table.insert(S.ev, id)
	toast("Added to casebook: " .. EV[id][1])""","""	table.insert(S.ev, id)
	note("nEv")
	toast("Added to casebook: " .. EV[id][1])""")
rep("""	local who = T.NAMES[i]
	table.insert(Story.meta.tags, i)""","""	local who = T.NAMES[i]
	if not by then
		note("nTag")
	end
	table.insert(Story.meta.tags, i)""")
rep("""Thank you. All three of you."
	end
""","""Thank you. All three of you."
	end
	last ..= Story.tonight()
""")
rep("""		ghost(dt)
		if not E.frozen and not Story.busy then
			S.min += dt / 40""","""		ghost(dt)
		Story.nearby(dt)
		if not E.frozen and not Story.busy then
			S.min += dt / 40""")
rep("""-- the air duct along the south side. Only the son fits""","""for id, t in T.THINGS do -- what came in from the car
	hot(id, function()
		return t.label
	end, function()
		think(t[Story.role])
	end)
end

-- the air duct along the south side. Only the son fits""")
rep('(if Net.on then "\\nT, or 1 to 6  say something to the others" else "")','(if Net.on then "\\nT, or 1 to 6  say something to the others\\nG  point at what you are looking at" else "")')

exec(open('patch_story3.py').read())
