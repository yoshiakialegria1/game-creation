-- ---------- playing together ----------
-- Everybody runs the whole story. What changes is compared with what the others already know, and only the difference is sent.
local ALONE = { mir = true, glass = true, camK = true, win = true, tip = true, hid = true, hunted = true, b1 = true, b2 = true, b3 = true, b4 = true, leant = true, nEv = true, nTag = true, nFree = true, nHeld = true } -- these stay your own
local LISTS, TABLES, SUMS = { ev = EV, docs = DOC, order = T.PLACES }, { "f", "photos", "picked" }, { "good", "asked", "ent" }
local base
local function remember()
	base = { step = S.step, min = S.min, warm = S.warm, torch = S.torch, power = table.concat(S.power, ","), rec = {}, doors = {} }
	for k in LISTS do
		base[k] = {}
		for _, v in S[k] do
			base[k][v] = true
		end
	end
	for _, k in TABLES do
		base[k] = table.clone(S[k])
	end
	for _, k in SUMS do
		base[k] = S[k]
	end
	for kind, r in S.rec do
		base.rec[kind] = table.clone(r)
	end
	for id, d in doors do
		base.doors[id] = d.want
	end
end
local function changes()
	local d, any = {}, false
	local function put(group, key, v)
		any = true
		d[group] = d[group] or {}
		d[group][key] = v
	end
	for k in LISTS do
		for _, v in S[k] do
			if not base[k][v] then
				base[k][v] = true
				put(k, if d[k] then #d[k] + 1 else 1, v)
			end
		end
	end
	for _, k in TABLES do
		for key, v in S[k] do
			if base[k][key] ~= v and not (k == "f" and ALONE[key]) then
				base[k][key] = v
				put(k, key, v)
			end
		end
	end
	for kind, r in S.rec do
		base.rec[kind] = base.rec[kind] or {}
		for key, v in r do
			if base.rec[kind][key] ~= v then
				base.rec[kind][key] = v
				put("rec", kind .. ":" .. key, v)
			end
		end
	end
	for _, k in SUMS do
		if S[k] ~= base[k] then
			d[k], any = S[k] - base[k], true
			base[k] = S[k]
		end
	end
	for id, o in if X.past then {} else doors do
		if o.want ~= base.doors[id] and o.kind ~= "lift" then -- the shutter follows whoever holds the chain
			base.doors[id] = o.want
			put("doors", id, o.want)
		end
	end
	local power = table.concat(S.power, ",")
	if power ~= base.power then
		d.power, base.power, any = power, power, true
	end
	if S.torch ~= base.torch then
		d.torch, base.torch, any = S.torch, S.torch, true
	end
	if S.min - base.min > 1.5 then
		d.min, base.min, any = S.min, S.min, true
	end
	if S.warm - base.warm > 10 then
		d.warm, base.warm, any = S.warm, S.warm, true
	end
	if S.step ~= base.step then
		d.step, base.step, any = S.step, S.step, true
	end
	return if any then d else nil
end

-- somebody else moved the story on
local function arrive(step)
	if UI.panelOpen and UI.form then
		hidePanel()
	end
	task.spawn(function()
		while Story.started and Story.busy do
			task.wait()
		end
		if not Story.started or S.step ~= step then
			return
		end
		local c = chapterOf(step)
		if step == "c5_last" or step == "c6_out" then
			P.hide = nil
			UI.hide(nil)
			if tv then
				Story.closeCams(true)
			end
		end
		if c ~= shownChapter then
			shownChapter = c
			chapter(c)
			banter(c)
		end
		sync()
		hud()
		if step == "c1_phone" then
			ringing()
		elseif step == "c2_cold" then
			alarm()
		elseif step == "c3_files" then
			toast("The family has Dr. Ward’s access card")
		elseif step == "c4_exit" then
			S.batt, P.light = 100, true
			toast(if UI.touch then "The torch button toggles your torch. Watch the battery." else "F toggles your torch. C to crouch. Watch the battery.", 7)
		elseif step == "c4b_safe" and X.chain then
			X.dropChain()
		elseif step == "c4b_past" then
			X.startPast()
		elseif step == "c5_last" then
			P.x, P.z = spread(-3, -2.6)
			P.yaw, P.pitch = 0, 0
		elseif step == "c5_bell" then
			bell()
		elseif step == "c6_out" then
			P.x, P.z = spread(-3, -2.5)
			P.yaw, P.pitch = math.pi, 0
		end
		save()
	end)
end
local function absorb(d, from)
	local seen = false
	for k, known in LISTS do
		for _, v in if type(d[k]) == "table" then d[k] else {} do
			if type(v) == "string" and known[v] and not base[k][v] then
				base[k][v], seen = true, true
				if not find(S[k], v) then
					table.insert(S[k], v)
					if k == "ev" then
						toast(from .. " added to the casebook: " .. EV[v][1])
					end
				end
			end
		end
	end
	for _, k in TABLES do
		for key, v in if type(d[k]) == "table" then d[k] else {} do
			if type(key) == "string" and type(v) == (if k == "photos" then "number" elseif k == "picked" then "string" elseif type(v) == "boolean" then "boolean" else "number") then
				S[k][key], base[k][key], seen = v, v, true
			end
		end
	end
	for key, v in if type(d.rec) == "table" then d.rec else {} do
		local kind, id = string.match(key, "^(%w+):(%w+)$")
		if kind and T.EXAM[kind] and T.EXAM[kind].sites[id] and type(v) == "number" then
			S.rec[kind], base.rec[kind] = S.rec[kind] or {}, base.rec[kind] or {}
			S.rec[kind][id], base.rec[kind][id], seen = v, v, true
		end
	end
	for _, k in SUMS do
		if type(d[k]) == "number" and d[k] >= 1 and d[k] <= 20 then -- these only ever go up, a little at a time
			S[k] += math.floor(d[k])
			base[k] += math.floor(d[k])
		end
	end
	for id, v in if type(d.doors) == "table" then d.doors else {} do
		local o = doors[id]
		if o and type(v) == "number" and o.kind ~= "lift" then
			if X.past then -- kept for when you come back
				X.past.doors[id] = v
			elseif o.want ~= v then
				o.want = v
				Snd.play(if o.kind == "lift" then "Metal" else "Door", o)
			end
			base.doors[id] = v
		end
	end
	if type(d.power) == "string" then
		S.power = {}
		for k in string.gmatch(d.power, "%w+") do
			if PWR[k] and #S.power < 2 then
				table.insert(S.power, k)
			end
		end
		base.power, seen = table.concat(S.power, ","), true
		Snd.play("Switch")
	end
	if d.torch == true then
		S.torch, base.torch = true, true
	end
	for _, k in { "min", "warm" } do
		if type(d[k]) == "number" and d[k] > S[k] and d[k] < (if k == "min" then 1980 else 900) then
			S[k], base[k] = d[k], d[k]
		end
	end
	local step = d.step
	if type(step) == "string" and STEPS[step] and stepIndex(step) > stepIndex(S.step) then
		S.step, base.step = step, step
		S.min = math.max(S.min, STEPS[step].min)
		arrive(step)
	elseif seen and not Story.busy then
		sync()
		hud()
	end
	if seen and Story.refresh and UI.panelOpen and UI.form then
		Story.refresh()
	end
end

-- names over heads, calls for help, and what sharp ears pick up
local pins = {}
local function pin(x, z, text, color, seconds, y)
	table.insert(pins, { x = x, z = z, y = y, text = text, color = color, to = E.now + seconds })
end
local function shade(role)
	local c = T.ROLES[role].color
	return rgb(c[1], c[2], c[3])
end
local function hex(role)
	local c = T.ROLES[role].color
	return string.format("#%02x%02x%02x", c[1], c[2], c[3])
end
local power = { ready = 0, on = 0 }
local function drawPins()
	local rows = {}
	if view.cf or tv or UI.panelOpen or UI.card.Visible or X.past then
		return UI.pins(rows)
	end
	local function add(x, y, z, text, color)
		local sx, sy, depth = E.project(x, y, z)
		if depth > 0.2 and sx > 0.01 and sx < 0.99 and sy > 0.02 and sy < 0.98 then
			table.insert(rows, { sx, sy, text, color })
		end
	end
	for _, m in Family.here() do
		if m.held then
			add(m.x, 0.95 + E.floorAt(m.x, m.z), m.z, m.name .. " needs help", rgb(226, 122, 108))
		elseif dist(m.x, m.z, P.x, P.z) < 13 and not (m.hide and m.hide ~= "held") then
			add(m.x, (T.ROLES[m.role].eye + 0.32) * (if m.quiet then 0.72 else 1) + E.floorAt(m.x, m.z), m.z, m.name, shade(m.role))
		end
	end
	for i = #pins, 1, -1 do
		if E.now > pins[i].to then
			table.remove(pins, i)
		else
			add(pins[i].x, pins[i].y or 1.2 + E.floorAt(pins[i].x, pins[i].z), pins[i].z, pins[i].text, pins[i].color)
		end
	end
	if me().power == "Sharp ears" and E.now < power.on then
		if G.on then
			add(G.x, 1.2 + E.floorAt(G.x, G.z), G.z, "her, " .. math.floor(dist(G.x, G.z, P.x, P.z) + 0.5) .. " m", rgb(226, 72, 60))
		end
		for i in T.NAMES do
			local h = Layout.HOTS["tag" .. i]
			local x, z = (h.min[1] + h.max[1]) / 2, (h.min[3] + h.max[3]) / 2
			if not find(Story.meta.tags, i) and dist(x, z, P.x, P.z) < 14 then
				add(x, h.max[2], z, "a name tag", rgb(222, 206, 160))
			end
		end
	end
	UI.pins(rows)
end
local function familyList()
	local rows = {}
	if Net.on or Story.waiting then
		for _, m in Net.party and Net.party.members or {} do
			if m.id ~= Net.me and #rows < 2 then
				local q = Family.mates[m.id]
				local how = if not q then "on the way" elseif os.clock() - q.at > 6 then "no signal" elseif q.held then "held! " .. q.held elseif q.hide == "duct" then "in the duct" elseif q.hide then "hiding" elseif Story.waiting then (if m.id == Net.party.host then "opens the shift" elseif X.ready[m.id] then "ready" else "not ready yet") elseif q.away then "in 1958" elseif q.door then "holding a door shut" elseif q.chain then "holding the chain" else string.lower(ROOMS[q.room].name)
				table.insert(rows, { T.ROLES[m.role].name .. " (" .. m.name .. "), " .. how, if q and q.held then rgb(226, 122, 108) else shade(m.role) })
			end
		end
	end
	UI.family(rows)
end

-- ---------- showing the others what you are looking at ----------
local function showPoint(name, role, d, own)
	local x, y, z
	local h = type(d.h) == "string" and Layout.HOTS[d.h]
	if h then
		x, y, z = (h.min[1] + h.max[1]) / 2, h.max[2] + 0.1, (h.min[3] + h.max[3]) / 2
	elseif type(d.x) == "number" and type(d.y) == "number" and type(d.z) == "number" and d.x == d.x and d.z == d.z and d.y == d.y and math.abs(d.x) < 60 and math.abs(d.z) < 60 then
		x, y, z = d.x, math.clamp(d.y, -4, 3), d.z
	else
		return
	end
	pin(x, z, if own then "you are pointing here" else name .. ": look here", shade(role), if own then 2.5 else 7, y)
	if not own then
		Snd.play("Tick", { x = x, z = z })
	end
end
local pointed = 0
function Story.point()
	if not (Net.on or Story.waiting) or not Story.started or E.frozen or Story.busy or P.hide or X.past or E.now < pointed then
		return
	end
	pointed = E.now + 1.2
	local d = { x = P.x, y = 1 + P.floor, z = P.z }
	local hot = E.pick()
	if hot and not hot.any and Layout.HOTS[hot.id] then
		d = { h = hot.id }
	else -- as far as you can see, up to the first wall
		local cp = math.cos(P.pitch)
		local dx, dy, dz = -math.sin(P.yaw) * cp, math.sin(P.pitch), -math.cos(P.yaw) * cp
		for t = 0.4, 9, 0.2 do
			local x, y, z = P.x + dx * t, P.eye + P.floor + dy * t, P.z + dz * t
			local floor = E.floorAt(x, z)
			if y < floor + 0.05 or y > floor + 2.5 or E.hitSolid(x, z, 0.05) then
				break
			end
			d.x, d.y, d.z = x, y, z
		end
	end
	Net.send("point", d)
	showPoint(me().name, Story.role, d, true)
end

-- ---------- what everybody did tonight, for the last page ----------
function Story.tonight()
	local rows = {}
	local function row(name, n)
		local t = {}
		if n.ev > 0 then
			table.insert(t, if n.ev == 1 then "1 piece of evidence" else n.ev .. " pieces of evidence")
		end
		if n.tag > 0 then
			table.insert(t, if n.tag == 1 then "1 name tag" else n.tag .. " name tags")
		end
		if n.free > 0 then
			table.insert(t, if n.free == 1 then "pulled somebody free" else "pulled somebody free " .. n.free .. " times")
		end
		if n.held > 0 then
			table.insert(t, if n.held == 1 then "caught once" else "caught " .. n.held .. " times")
		end
		if #t > 0 then
			table.insert(rows, name .. ": " .. table.concat(t, ", ") .. ".")
		end
	end
	row(me().name, { ev = S.f.nEv or 0, tag = S.f.nTag or 0, free = S.f.nFree or 0, held = S.f.nHeld or 0 })
	if Net.on and Net.party then
		for _, m in Net.party.members do
			if m.id ~= Net.me and tally[m.id] then
				row(T.ROLES[m.role].name, tally[m.id])
			end
		end
	end
	return if #rows > 0 then "\n\nTonight\n" .. table.concat(rows, "\n") else ""
end

-- ---------- the lights know where she is, and she knows your name ----------
local haunted, whisperT = nil, 45
local function nearby(dt)
	local room = if G.on then E.roomAt(G.x, G.z) else nil
	if room ~= haunted then
		if haunted and ROOMS[haunted] then
			ROOMS[haunted].haunt = nil
		end
		haunted = room
		if room and ROOMS[room] then
			ROOMS[room].haunt = true
		end
	end
	if not G.on or peaceful() or P.hide or Story.busy or E.frozen then
		return
	end
	whisperT -= dt
	if whisperT < 0 then
		whisperT = 55 + math.random() * 50
		local alone = dist(G.x, G.z, P.x, P.z) > 8
		for _, m in Family.here() do
			alone = alone and dist(m.x, m.z, P.x, P.z) > 8
		end
		if alone then -- right behind you
			Snd.play("Breath", { x = P.x + math.sin(P.yaw) * 1.2, z = P.z + math.cos(P.yaw) * 1.2 }, 0.8)
			UI.caption("", T.WHISPER[math.random(#T.WHISPER)], 5)
			Story.tFear = math.max(Story.tFear, 0.6)
		end
	end
end
Story.nearby = nearby

-- ---------- what each of them can do ----------
function Story.ability()
	if not Story.started or E.frozen or Story.busy or P.hide or X.past then
		return
	end
	local r = me()
	if Story.waiting and r.power == "Strong" then
		return toast("There is nothing out here to bang on.", 2.5)
	end
	if E.now < power.ready then
		return toast("Not yet. " .. math.ceil(power.ready - E.now) .. " s", 1.4)
	end
	power.ready = E.now + r.cool
	if r.power == "Strong" then
		Snd.play("Bang", P, 1.3)
		Net.send("bang", { x = P.x, z = P.z })
		if G.on and (not Net.on or Net.isHost()) then
			lure(P.x, P.z)
		end
		toast(if G.on then "She heard that. Now be somewhere else." else "It rings all the way down the corridor. Nothing answers.", 4)
	elseif r.power == "Sharp ears" then
		power.on = E.now + 7
		Snd.play("Breath", nil, 0.35)
		toast(if G.on then "You hold your breath, and hear her." else "You hold your breath and listen.", 3)
	else
		power.on = E.now + 4
		Snd.play("Heart")
	end
end
function Story.call(n)
	if (Net.on or Story.waiting) and T.CALLS[n] and Story.started and not Story.busy and not X.past then
		Net.send("call", { n = n, x = P.x, z = P.z })
		UI.caption(me().name, T.CALLS[n], 3, hex(Story.role))
	end
end
function Story.calls()
	if not (Net.on or Story.waiting) or not Story.started or E.frozen or Story.busy or X.past then
		return
	end
	local b = {}
	for i, t in T.CALLS do
		table.insert(b, { text = i .. "   " .. t, press = function()
			hidePanel()
			Story.call(i)
		end })
	end
	table.insert(b, { text = (if UI.touch then "" else "G   ") .. "Point at what you are looking at", press = function()
		hidePanel()
		Story.point()
	end })
	panel({ title = "Say to the others", small = true, items = { { "btns", b, wide = true }, { "dim", if UI.touch then "" else "The number keys say these at once." } } })
end

-- pulling somebody free
for i = 1, 2 do
	local h = { id = "mate" .. i, any = true, room = "C", min = { 0, -9, 0 }, max = { 0, -9, 0 } }
	h.label = function()
		return if h.mate and h.mate.held then "Pull " .. h.mate.name .. " free" else nil
	end
	h.act = function()
		local m = h.mate
		if not m or pulling then
			return
		end
		pulling = true
		E.frozen = true
		toast("Pulling " .. m.name .. " free", me().pull)
		wait(me().pull)
		E.frozen, pulling = false, false
		if m.held and dist(m.x, m.z, P.x, P.z) < 3 and not (P.hide and P.hide.held) then
			m.held = nil
			note("nFree")
			X.medal("free")
			Net.send("free", { id = m.id })
			UI.caption(me().name, T.REACT.freed[Story.role], 3.5, hex(Story.role))
			G.cool = math.max(G.cool, 6)
		end
	end
	table.insert(E.hots, h)
	mateHots[i] = h
end

-- ---------- messages from the others ----------
local function join(d)
	local s = d.s
	if type(s) ~= "table" or type(s.step) ~= "string" or not STEPS[s.step] then
		return
	end
	local clean = fresh()
	for k, v in clean do
		if type(s[k]) == type(v) then
			clean[k] = s[k]
		end
	end
	for k in ALONE do
		clean.f[k] = nil
	end
	clean.batt = 100
	rules = { story = d.story == true, diff = tonumber(d.diff) or 2 }
	UI.hidePanel()
	Story.inLobby = false
	Story.begin(clean, true, true, d.new == true)
end
local function whole(new)
	return { s = S, new = new or false, story = rules.story, diff = rules.diff }
end
function Net.onMessage(from, kind, d)
	local m = Net.member(from)
	if not m then
		return
	end
	local name = T.ROLES[m.role].name
	if kind == "full" then
		if from == Net.party.host and not Net.on then
			join(d)
		end
		return
	elseif not Story.started or not (Net.on or Story.waiting) then
		return
	elseif Story.waiting then -- beside the car there is only talk
		if kind == "ready" then
			X.ready[from] = d.v == true or nil
			Snd.play("Tick")
			toast(name .. (if d.v == true then " is ready" else " is not ready yet"), 3)
			if Story.inLobby then
				Story.lobby()
			end
			return
		elseif kind ~= "call" and kind ~= "point" then
			return
		end
	elseif X.past and (kind == "line" or kind == "call" or kind == "point" or kind == "bang") then -- too far away to hear
		return
	end
	if kind == "hi" then
		if Net.isHost() then
			save()
			Net.send("full", whole(), from)
			toast(name .. " is coming in", 4)
		end
	elseif kind == "patch" then
		absorb(d, name)
	elseif kind == "line" then
		if SPEAKERS[d.w] and Lines[d.l] then
			UI.caption(SPEAKERS[d.w], Lines[d.l], nil, if d.w > 3 then nil else hex(m.role))
		end
	elseif kind == "grab" then
		if from == Net.party.host then
			task.spawn(caught, d.f == true)
		end
	elseif kind == "free" then
		G.cool = math.max(G.cool, 6)
		UI.caption(name, T.REACT.freed[m.role], 3.5, hex(m.role))
		if d.id == Net.me then
			release(name)
		else
			local q = Family.mates[d.id]
			if q then
				toast(name .. " pulled " .. q.name .. " free", 4)
			end
		end
	elseif kind == "call" then
		if T.CALLS[d.n] and type(d.x) == "number" and type(d.z) == "number" then
			UI.caption(name, T.CALLS[d.n], 4, hex(m.role))
			pin(d.x, d.z, name .. ": " .. T.CALLS[d.n], shade(m.role), 7)
			Snd.play("Tick")
		end
	elseif kind == "point" then
		showPoint(name, m.role, d)
	elseif kind == "night" then
		local n = {}
		for _, k in { "ev", "tag", "free", "held" } do
			n[k] = if type(d[k]) == "number" and d[k] == d[k] then math.clamp(math.floor(d[k]), 0, 999) else 0
		end
		tally[from] = n
	elseif kind == "bang" then
		if type(d.x) == "number" and type(d.z) == "number" then
			Snd.play("Bang", d)
			pin(d.x, d.z, name .. " banged on the wall", shade(m.role), 6)
			if Net.isHost() and G.on then
				lure(d.x, d.z)
			end
		end
	elseif kind == "tag" then
		if T.NAMES[d.i] and not find(Story.meta.tags, d.i) then
			Story.pickTag(d.i, name)
		end
	elseif kind == "find" then
		if T.FINDS[d.k] and not find(Story.meta.finds, d.k) then
			table.insert(Story.meta.finds, d.k)
			toast(name .. " has found something. It is in the casebook.", 5)
			save(true)
		end
	elseif kind == "fx" then
		if d.n == "blackout" then
			if UI.panelOpen then
				hidePanel()
			end
			if tv then
				Story.closeCams(true)
			end
			if not Story.busy then
				task.spawn(blackout, true)
			end
		elseif d.n == "glimpse" then
			task.spawn(glimpse, true)
		elseif d.n == "bay" and at("c5_bell") then
			Story.bay()
		elseif d.n == "gaveup" then
			X.gaveUp(d.d, true)
		elseif d.n == "clank" then
			if Net.isHost() and G.on then
				lure(3.4, 15.6)
			end
		elseif d.n == "number" then
			X.told(name, m.role)
		end
	elseif kind == "throw" then
		X.thrown(d, name)
	elseif kind == "ending" then
		if d.k == "official" or (T.END[d.k] and T.END[d.k][d.v]) then
			task.spawn(ending, d.k, d.v, true)
		end
	elseif kind == "after" then
		if Story.afterEnding and Story.afterEnding[d.w] then
			Story.afterEnding[d.w](true)
		else
			Story.afterNext = d.w
		end
	elseif kind == "finale" then
		task.spawn(finale, true)
	end
end
function Net.onFast(from, b)
	if not (Net.on or (Story.waiting and Net.party and not Net.party.started)) then
		return
	end
	local her = Family.read(from, b)
	if her ~= nil and Net.party and from == Net.party.host then
		if her and her.mode and ch() == 4 then
			if not G.on then
				G.x, G.z, G.lx, G.lz = her.x, her.z, nil, nil
			end
			G.on, G.tx, G.tz, G.tr, G.mode, G.tdoor = true, her.x, her.z, her.ry, her.mode, her.door
		elseif G.on then
			G.on = false
			E.show("Ruth", false)
		end
	end
end
local wasHost = false
function Net.onParty(p)
	if Story.waiting then
		X.waitParty(p)
	end
	if Story.inLobby then
		return Story.lobby()
	end
	if not Net.on or not p then
		return
	end
	Story.tallySent = nil -- somebody new may not know yet
	for id, m in table.clone(Family.mates) do
		if not Net.member(id) then
			toast(m.name .. " has left", 4)
			Family.drop(id)
		end
	end
	if Net.isHost() and not wasHost then -- the one who was leading has gone: carry on from where she is
		G.kept, G.path, G.tx, G.prey = G.on, {}, nil, nil
		G.on = false
	end
	wasHost = Net.isHost()
end
function Net.onList()
	if Story.inLobby and not Net.party then
		Story.lobby()
	end
end

local sendT, moveT, gatherT, tallyT, wasHeld = 0, 0, 0, 0, false
local function exchange(dt)
	if using and usingThread and coroutine.status(usingThread) == "dead" and not UI.panelOpen and not UI.talking and not Story.busy and not tv then
		using = nil
	end
	if not Story.started or not (Net.on or (Story.waiting and Net.party and not Net.party.started)) then
		return
	end
	moveT -= dt
	if moveT < 0 then
		moveT = 1 / 12
		Net.quick(Family.pack({ tv = tv ~= nil, torch = S.torch, talking = UI.talking, using = using, fast = P.boost > 1, noise = G.noise > 0, door = X.lean, away = X.past ~= nil, chain = X.chain, carry = X.carry ~= nil }, if Net.isHost() and G.on then G else nil))
	end
	if Story.waiting then
		return
	end
	sendT -= dt
	if sendT < 0 then
		sendT = 0.15
		local d = changes()
		if d then
			Net.send("patch", d)
		end
	end
	tallyT -= dt
	if tallyT < 0 then
		tallyT = 3
		local mine = (S.f.nEv or 0) .. "," .. (S.f.nTag or 0) .. "," .. (S.f.nFree or 0) .. "," .. (S.f.nHeld or 0)
		if mine ~= Story.tallySent then
			Story.tallySent = mine
			Net.send("night", { ev = S.f.nEv or 0, tag = S.f.nTag or 0, free = S.f.nFree or 0, held = S.f.nHeld or 0 })
		end
	end
	local held = P.hide ~= nil and P.hide.held ~= nil
	if held and not wasHeld then
		UI.caption(me().name, T.REACT.held[Story.role], 3.5, hex(Story.role))
	end
	wasHeld = held
	for _, m in Family.here() do
		if m.held and not m.shouted then
			UI.caption(m.name, T.REACT.held[m.role], 3.5, hex(m.role))
		end
		m.shouted = m.held ~= nil
	end
	for i, h in mateHots do
		h.mate = nil
	end
	local n = 0
	for _, m in Family.here() do
		if m.held and mateHots[n + 1] then
			n += 1
			mateHots[n].mate, mateHots[n].min, mateHots[n].max = m, { m.x - 0.45, E.floorAt(m.x, m.z), m.z - 0.45 }, { m.x + 0.45, E.floorAt(m.x, m.z) + 1.1, m.z + 0.45 }
		end
	end
end
-- the family goes into the last examination together
local function gathered(dt)
	if not Net.on then
		return P.room == "A" and P.z < -1.8
	end
	local inside, missing = 0, {}
	if P.room == "A" and not (P.hide and P.hide.held) then
		inside += 1
	else
		table.insert(missing, "you")
	end
	for _, m in Family.here() do
		if m.room == "A" and not m.held then
			inside += 1
		else
			table.insert(missing, m.name)
		end
	end
	if inside == 0 then
		waitingFor, gatherT = nil, 0
		return false
	end
	waitingFor = if #missing > 0 then table.concat(missing, " and ") else nil
	gatherT += dt
	return Net.isHost() and (#missing == 0 or gatherT > 45)
end
local function heldOn(dt) -- while she has hold of you
	local h = P.hide
	if not (h and h.held) then
		return
	end
	Story.tFear = math.max(Story.tFear, 0.7)
	h.held -= dt
	if standing() == 0 then
		h.alone = true
		h.held = math.min(h.held, 2.5)
	end
	if h.held <= 0 and not Story.busy then
		h.held = nil
		task.spawn(wake)
	end
end
