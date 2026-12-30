-- Chapters, puzzles, conversations, the pursuit, the casebook and the endings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local root = ReplicatedStorage:WaitForChild("LastExamination")
local T = require(root:WaitForChild("Text"))
local Layout = require(root:WaitForChild("Layout"))
local E = require(script.Parent:WaitForChild("Engine"))
local UI = require(script.Parent:WaitForChild("Interface"))
local Pictures = require(script.Parent:WaitForChild("Pictures"))
local Net = require(script.Parent:WaitForChild("Net"))
local Family = require(script.Parent:WaitForChild("Family"))
local Lines = require(root:WaitForChild("Lines"))

local EV, DOC, STEPS, CH, PWR = T.EV, T.DOC, T.STEPS, T.CH, T.PWR
local P, CFG, ROOMS, doors, Snd, view = E.P, E.CFG, E.ROOMS, E.doors, E.Snd, E.view
local wait, clamp, toast = E.wait, E.clamp, UI.toast
E.toast = toast

local Story = { started = false, busy = false, tFear = 0 }
-- kept from one shift to the next: the endings you have seen, the name tags, the page each Mercer can find, and the medals
Story.meta = { ends = {}, tags = {}, finds = {}, medals = {} }
function Story.setMeta(m)
	if type(m) == "table" then
		local function t(k)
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
	end
end
local Starts = require(root:WaitForChild("Starts"))
local DIFF = {
	{ name = "Easy", hunt = 1.6, drift = 0.8, ear = 0.8, lose = 0.8, drain = 0.18 },
	{ name = "Normal", hunt = 1.95, drift = 0.95, ear = 1, lose = 1.2, drain = 0.28 },
	{ name = "Hard", hunt = 2.35, drift = 1.1, ear = 1.25, lose = 1.7, drain = 0.42 },
}
-- together, the one who opened the shift decides how hard it is
local rules
local function diff()
	return DIFF[math.clamp(math.floor(tonumber(if Net.on and rules then rules.diff else CFG.diff) or 2), 1, 3)]
end
local function peaceful() -- nothing pursues anybody
	if Net.on and rules then
		return rules.story
	end
	return CFG.story
end
Story.role = "father"
local function me()
	return T.ROLES[Story.role]
end
local S
local tv
local ending, finale
local X = {} -- the cellar, 1958, medals, outfits, things to throw, doors to hold: one table, because a script may only have 200 names
Story.X = X
local mateHots, pulling = {}, false -- the ones who can be pulled free
local tally = {} -- what each of the others did tonight
local function note(k) -- counts what you did, for the last page
	if S then
		S.f[k] = (S.f[k] or 0) + 1
	end
end
local function fresh()
	return { step = "c1_ppe", f = {}, ev = {}, docs = {}, photos = {}, order = {}, rec = {}, good = 0, asked = 0, ent = 0, batt = 100, torch = false, warm = 0, power = {}, min = 1422, p = { 11, -3, 0 }, picked = {}, seed = 0 }
end
S = fresh()
function Story.state()
	return S
end

-- ---------- small helpers ----------
local function find(list, v)
	return table.find(list, v) ~= nil
end
local function has(e)
	return find(S.ev, e)
end
local function hasDoc(k)
	return find(S.docs, k)
end
local function powered(k)
	return find(S.power, k)
end
local function stepIndex(s)
	return table.find(T.STEP_ORDER, s)
end
local function past(s)
	return stepIndex(S.step) > stepIndex(s)
end
local function ch() -- the cellar belongs to the fourth: the power is still out
	return tonumber(string.sub(S.step, 2, 2))
end
local function chapterOf(step)
	return string.match(step, "^(c%d%a?)_") or "c1"
end
local function clock(m)
	m = math.floor(m or S.min) % 1440
	return string.format("%02d:%02d", m // 60, m % 60)
end
local function fill(list, n)
	local c = 0
	for i = 1, n do
		if list[i] ~= nil then
			c += 1
		end
	end
	return c == n
end
local function verdict(n, d)
	S.asked += d
	S.good += n
end
local function save(now)
	if Story.waiting then
		return
	end
	S.p = if X.past then { 3, 16.15, math.pi } else { P.x, P.z, P.yaw }
	Story.onSave(S, now)
end
function Story.onSave() end -- replaced by the main script
local function gain(id)
	if has(id) then
		return
	end
	table.insert(S.ev, id)
	note("nEv")
	toast("Added to casebook: " .. EV[id][1])
	Snd.play("Paper")
end
local function sayTick()
	Snd.play("Tick", nil, 0.35)
end
-- D is whoever you are playing. Lines that only fit the father have another wording for Nell and for Theo in Text > VOICE
local D, WD, BN = "Daniel", "Dr. Ward", "Officer Bennett"
local SPEAKERS = { "Daniel", "Nell", "Theo", "Dr. Ward", "Officer Bennett", "Telephone", "Wall chart", "Notice board" }
local function voiced(text)
	local own, all = T.VOICE[Story.role], T.VOICE.group
	return (Net.on and next(Family.mates) and all[text]) or (own and own[text]) or text
end
local function heard(who, text) -- the others see what is said, wherever they are. Only the number of the line is sent
	local w, l = table.find(SPEAKERS, who), table.find(Lines, text)
	if w and l then
		Net.send("line", { w = w, l = l })
	end
end
local function say(lines, opts, quietly)
	E.frozen = true
	local out, o = {}, nil
	for i, l in lines do
		out[i] = { if l[1] == D then me().name else l[1], voiced(l[2]) }
	end
	if opts then
		o = {}
		for i, t in opts do
			o[i] = voiced(t)
		end
	end
	local n = UI.say(out, o, sayTick, CFG.fast, if Net.on and not quietly then heard else nil)
	E.frozen = UI.panelOpen
	return n
end
local function think(text) -- something only you notice
	say({ { D, text } }, nil, true)
end
local function panel(spec)
	E.frozen = true
	UI.form = spec.form or false -- a form is put away when somebody else has already dealt with it
	local close = spec.close
	spec.close = function()
		E.frozen = false
		if close then
			close()
		end
	end
	UI.panel(spec)
end
local function form(spec)
	spec.form = true
	panel(spec)
end
local function hidePanel()
	UI.hidePanel()
	E.frozen = false
	Story.refresh = nil
end

-- ---------- the world follows the state ----------
local moving = workspace:WaitForChild("Morgue"):WaitForChild("Moving")
local function screen(name, color, lit)
	local t = E.things[name]
	local part = t and t.inst
	if part and part:IsA("BasePart") then
		part.Color = color
		part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local g = part:FindFirstChildWhichIsA("SurfaceGui")
		if g then
			g.Enabled = lit
		end
	end
end
local rgb = Color3.fromRGB
local OFF = rgb(8, 10, 11)
local whiteboard -- the writing on it changes
do
	local room = workspace.Morgue:FindFirstChild(ROOMS.A.name)
	local board = room and room:FindFirstChild("Whiteboard")
	whiteboard = board and board:FindFirstChildWhichIsA("TextLabel", true)
end

local function sync()
	local c = ch()
	local dark = c == 4 and not past("c4_gen")
	local wheeled = past("c1_book")
	E.show("gown", S.step == "c1_ppe")
	E.show("gurR", not wheeled)
	E.show("gurBody", not wheeled)
	E.show("gurFlat", false)
	E.solidOff[Layout.GURNEY] = wheeled
	E.show("Bennett", c == 6 or (not wheeled and S.f.met ~= 2))
	E.show("Ward", c < 4)
	E.show("Daniel", S.step == "c3_cctv", true)
	E.show("WardK", (c == 4 and past("c4_pow")) or c == 6, c ~= 6)
	if c == 6 then -- morning: Bennett by his car, Dr. Ward out of the drawer
		E.place("Bennett", 19.95, 0, 0.25, -1.3)
		E.place("WardK", 2.9, 0, -4.7, 0.5)
	else
		E.place("Bennett", -10.32, 0, -5.5, 0.5)
		E.place("WardK", 4.7, 0, -5.35, math.pi)
	end
	if E.things.WardK then
		E.things.WardK.still = c ~= 6
	end
	E.show("car", stepIndex(S.step) > 1)
	for i = 1, #T.NAMES do
		E.show("tag" .. i, not find(Story.meta.tags, i))
	end
	E.dawn(c == 6)
	E.show("body", wheeled and (c < 4 or c >= 5))
	E.show("flat", wheeled and not (c < 4 or c >= 5))
	E.show("Hand", past("c2_micro") and c < 4)
	E.show("Ruth", false)
	for _, b in { "61", "74", "89" } do
		E.show("box" .. b, not has("c" .. b))
	end
	E.show("box58", not has("ledger") and has("c61"))

	for id, r in ROOMS do
		r.power, r.red, r.dead = 1, 0, nil
		r.flick = if c == 2 then 0.12 elseif c == 3 then 0.3 else 0
		if c == 4 then
			r.red = 1
			r.power = if dark then (if id == "C" or id == "G" then 0.32 else 0.12) else 0.55
			if not dark then
				if (id == "C" and powered("hall")) or (id == "L" and powered("lab")) or (id == "R" and powered("cctv")) then
					r.red, r.power, r.flick = 0, 0.5, 0.35
				end
				if id == "G" then
					r.red, r.power = 0, 0.7
				end
			end
		elseif c == 5 then
			r.power, r.flick = 0.32, 0.35
			r.red = if id == "A" or id == "O" then 0 else 1
		elseif c == 6 then
			r.power = 0.85
		end
	end
	if c == 2 then
		ROOMS.C.dead = { [4] = true }
	elseif c == 3 then
		ROOMS.C.dead = { [2] = true, [4] = true }
	end
	if c < 4 then
		ROOMS.O.power = 0.55
	end

	for _, d in doors do
		d.locked = nil
	end
	if c < 3 or S.step == "c3_lab" then
		doors.E.locked = "Card access. Dr. Ward holds the card."
	end
	if S.step == "c1_ppe" then
		doors.A.locked = "Gown and gloves first."
	end
	if c ~= 6 then
		doors.X.locked = "The bar will not move."
		doors.X.want = 0
	end
	if c == 4 and not powered("door") then
		doors.E.locked = "The card reader is dead. Door access has no power."
		doors.O.locked = doors.E.locked
		doors.E.want, doors.O.want = 0, 0
	end
	E.slide("drawer9", if S.f.d9 then 0.85 else 0)
	E.slide("drawer6", if (c == 2 and past("c2_spec") and not S.f.d6) or (c == 3 and not S.f.d6b) then 0.5 else 0)
	if whiteboard then
		whiteboard.Text = "Table 1    24-117\nTable 2    " .. (if c >= 3 then "24-118    D.M." else "out of use") .. "\n\nTheatre cleaned  Sunday\nDrains  reported again"
	end

	E.setLamp(if c == 4 then 0 elseif c == 5 then 0.95 else 1.25)
	screen("genL", if c == 4 and past("c4_gen") then rgb(48, 255, 96) else rgb(85, 17, 17), true)
	local up = c ~= 4
	local lab = up or powered("lab")
	screen("labM", if lab then rgb(70, 110, 120) else OFF, lab)
	screen("offM", if up then rgb(62, 92, 106) else OFF, up)
	screen("scanM", if up then rgb(120, 150, 165) else OFF, up)
	screen("light1", if up then rgb(120, 145, 155) else OFF, up)
	screen("light2", if up then rgb(120, 145, 155) else OFF, up)
	local cams = up or powered("cctv")
	screen("cctv0", if cams then rgb(60, 78, 72) else OFF, cams)
	screen("cctv1", if cams then rgb(60, 78, 72) else OFF, cams)
	screen("deskL", if up then rgb(255, 217, 160) else rgb(40, 38, 34), up)
	Snd.loop("Hum", if c == 4 then 0.2 elseif c == 6 then 0.6 else 1)
	Snd.loop("Generator", if c == 4 and not dark then 1 else 0)
	Snd.loop("Dread", ({ 0, 0.25, 0.6, 1, 0.8, 0 })[c])
	X.below()
	X.things()
	if X.past then
		X.pastSync()
	end
end
Story.sync = sync

local waitingFor = nil -- the ones who still have to come to the autopsy room
local function hud()
	local s = STEPS[S.step]
	local goal, sub = s.text, ""
	if S.step == "c3_files" then
		local n = 0
		for _, k in { "c61", "c74", "c89" } do
			n += if has(k) then 1 else 0
		end
		sub = n .. " of 3 found"
	elseif S.step == "c2_cold" and S.f.d6 then
		goal, sub = "Read the drawer log on the wall by the cold storage door", ""
	elseif S.step == "c1_book" then
		sub = "It is on the reception counter"
	elseif S.step == "c4_find" then
		sub = (if has("statement") then "" else "His desk drawer. ") .. (if has("ledger") then "" else "Whatever is missing from the evidence room.")
		if has("statement") or has("ledger") then
			goal, sub = if has("statement") and has("ledger") then "Unlock the cellar" else "Keep searching, or unlock the cellar", (if sub ~= "" then "Not found yet: " .. sub .. "  " else "") .. "The iron key fits the door behind the generator."
		end
	end
	sub = X.sub() or sub
	if ch() == 4 and past("c4_pow") and not powered("cold") and (S.f.spoiled or not past("c4_find")) then
		sub ..= (if sub ~= "" then "  " else "") .. (if S.f.spoiled then "Specimens spoiled" else "Specimens warming: " .. math.floor(S.warm / 300 * 100 + 0.5) .. "%")
	end
	if waitingFor then
		sub = "Waiting for " .. waitingFor
	end
	if P.hide and P.hide.held then
		goal, sub = "She has hold of you", if P.hide.alone then "" else "One of the others can pull you free: " .. math.max(0, math.ceil(P.hide.held))
	end
	if X.lean then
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
	UI.batt.Visible = S.torch
	UI.battFill.Size = UDim2.fromScale(S.batt / 100, 1)
end

local function chapter(c)
	Story.busy = true
	UI.showCard(CH[c][1], CH[c][2], clock())
	UI.card.BackgroundTransparency = 0
	wait(3)
	sync()
	wait(0.8)
	UI.hideCard()
	Story.busy = false
end
local shownChapter = "c1"
-- what they say to one another as a chapter begins. Everybody works it out alone, so nothing needs to be sent
local function banter(c, delay)
	if not Net.on then
		return
	end
	local there = { [Story.role] = true }
	for _, m in Net.party and Net.party.members or {} do
		there[m.role] = true
	end
	local list = T.BANTER[if c == "c1" and not there.father then "c1x" else c]
	local count = 0
	for _ in there do
		count += 1
	end
	if not list or count < 2 then
		return
	end
	task.spawn(function()
		wait(delay or 9)
		for _, l in list do
			if there[l[1]] then
				local tries = 0
				while Story.started and (UI.talking or Story.busy or os.clock() - (UI.captionAt or 0) < 3.6) and tries < 300 do
					tries += 1
					task.wait(0.2)
				end
				if not Story.started or chapterOf(S.step) ~= c then
					return
				end
				UI.caption(T.ROLES[l[1]].name, l[2])
			end
		end
	end)
end
local function go(step)
	if stepIndex(step) <= stepIndex(S.step) then -- somebody else was quicker
		return
	end
	S.step = step
	S.min = math.max(S.min, STEPS[step].min)
	local c = chapterOf(step)
	if c ~= shownChapter then
		shownChapter = c
		chapter(c)
		banter(c)
	end
	sync()
	save()
	hud()
	Snd.play("Tick")
end
Story.go = go

local function flash()
	if CFG.calm then
		return
	end
	UI.flash.BackgroundTransparency = 0.15
	task.spawn(UI.fade, UI.flash, "BackgroundTransparency", 1, 0.5)
end

-- ---------- papers and forms ----------
local function openDoc(k, after)
	if not hasDoc(k) then
		table.insert(S.docs, k)
	end
	Snd.play("Paper")
	panel({ title = DOC[k][1], items = { { "dim", "Kept in your casebook." }, { "paper", DOC[k][2] } }, close = after })
	save()
end

local function examine(kind, done)
	local X = T.EXAM[kind]
	S.rec[kind] = S.rec[kind] or {}
	local R = S.rec[kind]
	local cur = X.order[1]
	for _, id in X.order do
		if not R[id] then
			cur = id
			break
		end
	end
	local function show()
		local s = X.sites[cur]
		local all = true
		local tabs, opts = {}, {}
		for _, id in X.order do
			local ok = R[id] ~= nil and S.photos[id] ~= nil
			all = all and ok
			table.insert(tabs, { text = X.sites[id].name, on = id == cur, ok = ok, press = function()
				cur = id
				show()
			end })
		end
		for i, o in s.options do
			table.insert(opts, { text = o, on = R[cur] == i, press = function()
				R[cur] = i
				Snd.play("Tick")
				show()
			end })
		end
		local taken = S.photos[cur]
		form({
			title = X.title, x = "Step back",
			items = {
				{ "dim", X.ctx },
				{ "btns", tabs },
				{ "two", {
					{ "img", s.art },
					{ "btns", { { text = if taken then "Photographed " .. clock(taken) elseif kind == "internal" then "Copy film to file" else "Photograph", off = taken ~= nil, press = function()
						if S.photos[cur] then
							return
						end
						S.photos[cur] = S.min
						table.insert(S.order, cur)
						S.min += 2
						Snd.play("Shutter")
						flash()
						show()
					end } } },
				}, {
					{ "p", s.prompt },
					{ "h", "Record as" },
					{ "btns", opts, wide = true },
				} },
				{ "btns", { { text = X.sign, main = true, off = not all, press = function()
					local bad = {}
					for _, id in X.order do
						local q = X.sites[id]
						verdict(if R[id] == q.right then 1 else 0, 1)
						if R[id] ~= q.right then
							table.insert(bad, q)
						end
						if q.ev and not has(q.ev) then
							table.insert(S.ev, q.ev)
						end
					end
					hidePanel()
					done(bad)
				end } } },
				{ "dim", if all then "" elseif Net.on then "Every area needs a photograph and an entry. Two of you can do this at the same time." else "Every area needs a photograph and an entry before you can sign." },
			},
		})
		Story.refresh = show
	end
	show()
end

local function intake()
	local F = {
		{ "Case number", "24-117", "24-117", false }, { "Seal number", "0440912", "0440921", true }, { "Time", "Body recovered 21:40", "Bag sealed 21:10", true },
		{ "Sex and age", "Female, twenties", "Female, twenties", false }, { "Identity", "Unknown", "Unknown", false },
	}
	local a, b, m = "TRANSFER FORM\n", "BAG TAG AND SEAL\n", {}
	for _, f in F do
		a ..= "\n" .. f[1] .. "\n  " .. f[2]
		b ..= "\n" .. f[1] .. "\n  " .. f[3]
	end
	a ..= "\n\nOfficer: T. Bennett"
	b ..= "\n\nCondition: seal intact"
	local function show()
		local items = { { "dim", "Compare the transfer form with the tag and seal on the bag. Mark every line." }, { "papers", { a, b } } }
		for i, f in F do
			local function mark(v)
				return function()
					m[i] = v
					show()
				end
			end
			table.insert(items, { "field", f[1], { { text = "Agrees", on = m[i] == false, press = mark(false) }, { text = "Discrepancy", on = m[i] == true, press = mark(true) } } })
		end
		table.insert(items, { "btns", { { text = "Sign the intake sheet", main = true, off = not fill(m, 5), press = function()
			local n = 0
			for i, f in F do
				n += if m[i] == f[4] then 1 else 0
			end
			verdict(n, 5)
			hidePanel()
			table.insert(S.ev, "seal")
			table.insert(S.ev, "time")
			say({
				if n == 5 then { D, "The seal number is wrong, and she was sealed half an hour before you found her." } else { BN, "You sure about that? Look again. The seal number is off by a digit or two, and the times run backwards." },
				{ BN, "I closed that bag myself. I wrote the number down while I was looking at it." },
				{ BN, "Farmhouse out on Tallow Road. Nobody has lived there since before I was born. The cellar was bolted from the outside." },
				{ BN, "She is still warm, you know. I checked for a pulse twice." },
				{ BN, "Sign me out in the book on the counter, would you? Your Dr. Ward likes his book kept." },
			})
			go("c1_book")
		end } } })
		form({ title = "Intake check", items = items, x = "Not yet" })
	end
	show()
end

local function prelim()
	local m = {}
	local function show()
		local items = { { "dim", "Before the examination: what the tape, the scale and your hands tell you. Choose the wording you would sign." } }
		for i, q in T.PRELIM do
			local b = {}
			for k, o in q.options do
				table.insert(b, { text = o, on = m[i] == k, press = function()
					m[i] = k
					Snd.play("Tick")
					show()
				end })
			end
			table.insert(items, { "field", q.title, b })
		end
		table.insert(items, { "btns", { { text = "Sign the preliminary record", main = true, off = not fill(m, #T.PRELIM), press = function()
			local bad = 0
			for i, q in T.PRELIM do
				bad += if m[i] == q.right then 0 else 1
			end
			verdict(#T.PRELIM - bad, #T.PRELIM)
			hidePanel()
			S.min += 3
			gain("rigor")
			say({
				{ WD, if bad == 0 then "Good. You measured twice. Most people guess." else "I have corrected " .. (if bad == 1 then "one line" else bad .. " lines") .. ". Write what the tape says, not what you expect it to say." },
				{ D, "No rigor in any joint. No lividity. The form says she was recovered at 21:40." },
				{ WD, "Then one of three things on that page is wrong. Write all three down and let them argue." },
				{ WD, "Now the external examination. Photograph every area, then record it." },
			})
			go("c1_exam")
		end } } })
		form({ title = "Preliminary record, 24-117", items = items, x = "Not yet" })
	end
	show()
end

local function specimens()
	local Q = { { "Femoral blood", 2 }, { "Scar margin, tissue", 3 }, { "Hair, with roots", 1 } }
	local C, N = { "Paper envelope", "Fluoride tube", "Formalin jar" }, { "24-117", "24-171" }
	local m, num, msg = {}, nil, ""
	local function show()
		local items = { { "dim", "Choose the right container for each specimen, then the case number for its label. Dry material goes in paper, tissue is fixed, and blood is preserved." } }
		for i, q in Q do
			local b = {}
			for k, c in C do
				table.insert(b, { text = c, on = m[i] == k, press = function()
					m[i] = k
					show()
				end })
			end
			table.insert(items, { "field", q[1], b })
		end
		local b = {}
		for k, c in N do
			table.insert(b, { text = c, on = num == k, press = function()
				num = k
				show()
			end })
		end
		table.insert(items, { "field", "Case number on all labels", b })
		table.insert(items, { "red", msg })
		table.insert(items, { "btns", { { text = "Seal and sign", main = true, off = not (fill(m, 3) and num), press = function()
			local bad = {}
			for i, q in Q do
				if m[i] ~= q[2] then
					table.insert(bad, string.lower(q[1]))
				end
			end
			if num == 2 then
				table.insert(bad, "the case number")
			end
			if not S.f.sp then
				S.f.sp = true
				verdict(4 - #bad, 4)
			end
			if #bad > 0 then
				msg = "Dr. Ward turns a label toward you. Check " .. table.concat(bad, ", ") .. "."
				return show()
			end
			hidePanel()
			Snd.play("Metal")
			go("c2_log")
		end } } })
		form({ title = "Specimen collection", items = items, x = "Not yet" })
	end
	show()
end

local function slide()
	local n, msg = 0, ""
	local show
	local function act(v)
		return function()
			msg = ""
			if v < n then
				return
			elseif v > n then
				msg = ({ "Unfixed tissue tears on the blade. It has to be fixed first.", "The block is too thick for light to pass. Cut a section first.", "Unstained, the cells are glass on glass. There is nothing to see yet." })[n + 1]
				Snd.play("Locked")
				return show()
			end
			Snd.play(if v == 1 then "Metal" elseif v == 2 then "Water" else "Tick")
			n += 1
			if n < 4 then
				return show()
			end
			hidePanel()
			S.min += 4
			say({ { D, "Blue for the nuclei, pink for everything else. Four minutes to dry." } })
			Snd.play("Water", { x = -2.6, z = 6.4 })
			wait(1.4)
			say({ { D, "The tap at the far sink is running. I did not touch it." }, { D, "Somebody has been washing their hands. The water in the basin is grey with ink." } })
			go("c2_micro")
		end
	end
	function show()
		form({ title = "Preparing the slide", small = true, x = "Step back", items = {
			{ "dim", "A sliver from the edge of the scar. Four steps, in the right order." },
			{ "btns", {
				{ text = "Stain: haematoxylin, then eosin", on = n > 2, press = act(2) }, { text = "Fix the tissue in formalin", on = n > 0, press = act(0) },
				{ text = "Mount under a cover slip", press = act(3) }, { text = "Cut a thin section", on = n > 1, press = act(1) },
			}, wide = true },
			{ "red", msg },
		} })
	end
	show()
end

local function microscope()
	local focus, target, seen, last, holder = 0.1, 0.68, false, 0, nil
	local function level()
		return math.clamp(math.floor(math.max(0, math.abs(focus - target) - 0.03) * 44) + 1, 1, 24)
	end
	local function show()
		local right = {
			{ "p", "Turn the fine focus until the cells are sharp." },
			{ "slider", "", get = function()
				return focus
			end, set = function(v)
				focus = v
				local l = level()
				if l ~= last and holder then
					last = l
					Pictures.draw(holder, "slide", l)
				end
				if l == 1 and not seen then
					seen = true
					Snd.play("Tick")
					task.defer(show)
				end
			end, ref = function(set)
				Story.setFocus = set
			end },
		}
		if seen then
			table.insert(right, { "h", "What do the dark clusters show?" })
			local b = {}
			for i, o in { "Decomposition. Bacteria along an old cut", "Vital reaction. Inflammatory cells along a cut made in life", "Contamination of the slide" } do
				table.insert(b, { text = o, press = function()
					verdict(if i == 2 then 1 else 0, 1)
					table.insert(S.ev, "margin")
					hidePanel()
					S.min += 4
					say({
						{ D, if i == 2 then "White cells, packed along the cut. That only happens while the heart is beating." else "No. Look again. Those dark clusters are white cells, packed along the cut. The heart was still beating." },
						{ D, "It is an autopsy scar. She was alive for it." },
					})
					for _, x in { 1.5, 0, -1.4 } do
						Snd.play("BareStep", { x = x, z = 0 })
						wait(0.5)
					end
					go("c2_back")
				end })
			end
			table.insert(right, { "btns", b, wide = true })
		end
		last = level()
		form({ title = "Scar margin, H&E stain", x = "Step back", items = { { "two", { { "img", "slide", block = last, ref = function(f)
			holder = f
		end } }, right } } })
	end
	show()
end

local function results()
	local m = {}
	local function show(final)
		local items = { { "dim", "Mark each result. A limitation is a true result that cannot carry the conclusion." } }
		for i, l in T.LABS do
			local b = {}
			for _, k in { "c", "l", "x" } do
				table.insert(b, { text = T.TAGS[k], on = (if final then l.tag else m[i]) == k, press = function()
					if not final then
						m[i] = k
						show()
					end
				end })
			end
			table.insert(items, { "field", l.name, b, sub = l.value .. (if final then "\n" .. l.note else ""), subRed = final and m[i] ~= l.tag })
		end
		table.insert(items, { "btns", { if final then { text = "File the results", main = true, press = function()
			hidePanel()
			S.f.card = true
			Snd.play("Tick", doors.L)
			say({ { WD, "You have read it, then." }, { D, "Dr. Ward? I did not hear you come in." }, { WD, "Take my card. Evidence room. 61-014, 74-031 and 89-007. Read them before you ask me anything." } })
			go("c3_files")
			toast("You have Dr. Ward’s access card")
		end } else { text = "Submit review", main = true, off = not fill(m, 5), press = function()
			local n = 0
			for i, l in T.LABS do
				n += if m[i] == l.tag then 1 else 0
			end
			verdict(n, 5)
			table.insert(S.ev, "hair")
			Snd.play("Paper")
			show(true)
		end } } })
		form({ title = "Results, 24-117", items = items, x = if final then false else "Step back" })
	end
	show()
end

local function glimpse(told)
	if not told then
		Net.send("fx", { n = "glimpse" })
	end
	wait(2.5)
	if ch() ~= 3 or (P.room ~= "C" and P.room ~= "E") then
		return
	end
	local x = if P.x > 0 then -12.6 else 12.6
	E.place("Ruth", x, 0, 0, if x > 0 then -1.57 else 1.57)
	E.show("Ruth", true)
	ROOMS.C.flick = 1
	Snd.play("Sting", nil, 0.5)
	Story.tFear = 0.6
	wait(2.6)
	E.show("Ruth", false)
	ROOMS.C.flick = 0.3
end

local function pattern()
	local m, msg = {}, ""
	local function show()
		local b = {}
		for i, q in T.PATTERN do
			table.insert(b, { text = q.text, on = m[i], press = function()
				m[i] = not m[i]
				show()
			end })
		end
		form({ title = "Three closed cases", x = "Step back", items = {
			{ "dim", "Mark only what is true of all three files." },
			{ "papers", { DOC.c61[2], DOC.c74[2], DOC.c89[2] } },
			{ "h", "Shared by all three" }, { "btns", b }, { "red", msg },
			{ "btns", { { text = "Write the comparison", main = true, press = function()
				local miss, extra = 0, {}
				for i, q in T.PATTERN do
					if q.shared and not m[i] then
						miss += 1
					elseif not q.shared and m[i] then
						table.insert(extra, q.text)
					end
				end
				if not S.f.pt then
					S.f.pt = true
					verdict(clamp(4 - miss - #extra, 0, 4), 4)
				end
				if #extra > 0 or miss > 0 then
					msg = if #extra > 0 then "“" .. extra[1] .. "” is not true of every file." else "There is more that all three share."
					return show()
				end
				hidePanel()
				say({ { D, "Heart 274. Liver 1412. Brain 1318. I wrote those numbers down two hours ago." }, { D, "It is not a pattern of deaths. It is one body." }, { D, "Voss, Lindqvist, Crane. Three examiners and three different lies. The staff register is in the office filing cabinet." } })
				task.spawn(glimpse)
				go("c3_staff")
			end } } },
		} })
	end
	show()
end

local function bell() -- it rings until somebody comes
	task.spawn(function()
		while Story.started and S.step == "c5_bell" and not S.f.b5 do
			if not UI.panelOpen and not UI.talking then
				Snd.play("Bell", { x = -10, z = -6 })
			end
			task.wait(4.5)
		end
	end)
end
local function board()
	local m = S.picked
	local usable = { "margin", "ledger", "weights", "c61", "c74", "c89", "statement", "temp", "cctv", "hair", "photo", "tag", "rigor", "register", "strap" }
	local function show()
		local items, all = { { "dim", "Choose the one item that best answers each question." } }, true
		for i, q in T.BOARD do
			local key = "q" .. i
			local right = m[key] ~= nil and find(q.right, m[key])
			all = all and right
			local b = {}
			for _, e in S.ev do
				if find(usable, e) then
					table.insert(b, { text = EV[e][1], on = m[key] == e, press = function()
						m[key] = e
						Snd.play("Paper")
						show()
					end })
				end
			end
			table.insert(items, { "h", q.q })
			table.insert(items, { "btns", b })
			if m[key] then
				table.insert(items, { if right then "p" else "red", if right then q.yes else q.no })
			end
		end
		table.insert(items, { "btns", { { text = "Take it to the autopsy room", main = true, off = not all, press = function()
			hidePanel()
			go("c5_bell")
			bell()
			wait(0.8)
			say({ { D, "The intake bell. At this hour." }, { D, "Nobody signs for a body alone. There is nobody else to sign." } })
		end } } })
		form({ title = "Lay out the evidence", items = items, x = "Step back" })
		Story.refresh = show
	end
	show()
end

local function report()
	local r = {}
	local function show()
		local items = { { "dim", "Examiner of record: D. Mercer. " .. (if Story.role == "father" then "" else "You are signing for him. ") .. "You may write “undetermined” wherever the evidence stops. Notes accepted tonight: " .. S.good .. " of " .. S.asked .. "." } }
		local n = 0
		for _, q in T.REPORT do
			local b = {}
			n += if r[q.key] then 1 else 0
			for i, o in q.options do
				if not (q.key == "id" and i == 2 and not has("tag")) then
					table.insert(b, { text = o, on = r[q.key] == i, press = function()
						r[q.key] = i
						show()
					end })
				end
			end
			table.insert(items, { "field", q.title, b })
		end
		table.insert(items, { "btns", { { text = "Sign the report", main = true, off = n < 5, press = function()
			hidePanel()
			if r.attach == 1 then
				return ending("official")
			end
			local full = r.id == 2 and r.cause == 4 and r.mech == 4 and r.manner == 4
			local open = r.cause == 1 and r.mech == 1 and r.manner == 1 and r.id < 3
			if full and has("ledger") then
				return ending("truth", if S.f.spoiled then "spoiled" else "full")
			end
			if open and (has("statement") or has("ledger")) then
				return ending("truth", "open")
			end
			ending("final", if full then "unproven" else "false")
		end }, { text = "Put down the pen and take her hand", press = function()
			hidePanel()
			ending("final", "hand")
		end } } })
		table.insert(items, { "dim", if S.ent > 1 then "There are two faint lines around your own wrist. You have been rubbing them for an hour." else "The room is very quiet. There is room on the table for one." })
		form({ title = "Final report, 24-117", items = items, x = "Not yet" })
	end
	show()
end

-- ---------- security cameras ----------
local sawWard = false
local closeCams
local function setCam(i)
	local q = tv.list[i]
	tv.i, tv.time = i, q.time
	E.aimCam(q.k)
	if q.on then
		q.on()
	end
	if q.k == "K" and ch() == 4 then
		sawWard = true
	end
	UI.camName.Text = "CAM " .. (string.find("CAKLRV", q.k, 1, true) or i) .. "  " .. Layout.CAMS[q.k].name
	UI.camNote.Text = q.note or ""
	Snd.play("Tick")
	local b = {}
	for n, c in tv.list do
		table.insert(b, { text = c.b or Layout.CAMS[c.k].name, on = n == i, press = function()
			setCam(n)
		end })
	end
	if q.k == "V" and X.know and Net.on and S.step == "c4b_safe" then
		table.insert(b, { text = "Tell the others the number", main = true, press = Story.tellNumber })
	end
	table.insert(b, { text = "Step back", press = closeCams })
	UI.cameraRow(b)
end
local function cameras(list, done)
	tv = { list = list, done = done }
	E.frozen = true
	UI.playing(false)
	UI.cam.Visible = true
	view.tv = if ch() == 4 then 2.6 else 1
	setCam(1)
end
function closeCams(quietly)
	local done = not quietly and tv.done
	tv = nil
	view.tv, view.cf = 0, nil
	UI.cam.Visible = false
	UI.buttons = {}
	UI.playing(true)
	E.frozen = false
	sync()
	if done then
		done()
	end
end
Story.closeCams = function()
	closeCams()
end
function Story.watching()
	return tv ~= nil
end

-- ---------- the presence: heard, filmed, almost never seen ----------
local G = { on = false, x = 0, z = 0, path = {}, mode = "drift", step = 0, cool = 0, see = 0, lost = 0, ry = 0, noise = 0, deaf = 0 }
Story.G = G
-- How the rooms hang together. Most open on the corridor. The cellar is reached from the generator room, by the stairs
local WAYS = {
	S = { from = "G", { 8.8, 3.4 }, { 9.0, 5.9 }, { 9.0, 7.1 } },
	U = { from = "S", { 9.0, 11.2 }, { 9.0, 12.3 } },
	V = { from = "U", { 7.3, 14.7 }, { 5.8, 14.7 } },
	N = { from = "T", { -44.9, 33.2 }, { -43.1, 33.2 } }, -- nobody walks here but the marker that shows the way
	F = { from = "T", { -57.2, 33 }, { -58.8, 33 } },
}
local function chain(r) -- the rooms between the corridor and this one
	local list = {}
	while r and r ~= "C" and #list < 6 do
		table.insert(list, 1, r)
		r = if WAYS[r] then WAYS[r].from else "C"
	end
	return list
end
X.rooms = chain
local function wayFrom(x, z, tx, tz)
	local a, b, p = chain(E.roomAt(x, z)), chain(E.roomAt(tx, tz)), {}
	local same = 0
	while a[same + 1] and a[same + 1] == b[same + 1] do
		same += 1
	end
	for i = #a, same + 1, -1 do -- out of where she is
		local w, r = WAYS[a[i]], ROOMS[a[i]]
		if w then
			for j = #w, 1, -1 do
				table.insert(p, w[j])
			end
		elseif r.door then
			table.insert(p, { r.door, if r.south then 1.9 else -1.9 })
			table.insert(p, { r.door, 0 })
		end
	end
	for i = same + 1, #b do -- and in to where she is going
		local w, r = WAYS[b[i]], ROOMS[b[i]]
		if w then
			for j = 1, #w do
				table.insert(p, w[j])
			end
		elseif r.door then
			table.insert(p, { r.door, 0 })
			table.insert(p, { r.door, if r.south then 1.9 else -1.9 })
		end
	end
	table.insert(p, { tx, tz })
	return p
end
X.wayFrom = wayFrom
local function route(tx, tz)
	return wayFrom(G.x, G.z, tx, tz)
end
local function dist(ax, az, bx, bz)
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end
local function between(a, b)
	return a + math.random() * (b - a)
end
-- a clear place to stand near a point, so that three people do not wake up inside one another
local function spread(x, z)
	local n = 0
	for i, m in if (Net.on or Story.waiting) and Net.party then Net.party.members else {} do
		if m.id == Net.me then
			n = i - 1
		end
	end
	local room = E.roomAt(x, z)
	for _, r in { 0.75, 1.1, 0.5 } do
		for i = 0, 7 do
			if n == 0 then
				return x, z
			end
			local a = (n * 2.4 + i) * math.pi / 4
			local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
			if E.roomAt(px, pz) == room and not E.hitSolid(px, pz, 0.3) then
				return px, pz
			end
		end
	end
	return x, z
end
local unhide
local function standing() -- the others who could come and help
	local n = 0
	for _, m in Family.here() do
		if not m.held then
			n += 1
		end
	end
	return n
end
local function wake() -- on the changing room floor, some minutes later
	Story.busy, E.frozen = true, true
	P.hide = nil
	UI.hide(nil)
	UI.card.BackgroundTransparency = 0
	S.min += 7
	S.batt = math.max(12, S.batt - 12)
	P.x, P.z = spread(11, -2.6)
	P.yaw, P.light = math.pi, S.torch
	UI.showCard("", "", "You are on the changing room floor. There are lines around your wrist, and seven minutes are gone.")
	wait(3.8)
	UI.hideCard()
	E.frozen, Story.busy = false, false
	save()
	local n = if S.f.tip == true then 1 else (S.f.tip or 0)
	S.f.tip = n + 1
	if n == 0 then
		toast(if hasDoc("c74") then "“It comes to sound. I stood still and it went past me.”" else "Standing still makes no sound.", 7)
	elseif n == 1 then
		toast("There are places to hide: the empty locker, under a gurney or a desk, an empty drawer.", 8)
	end
end
local function caught(found)
	if Story.busy or (P.hide and P.hide.held) then
		return
	end
	if tv then
		Story.closeCams(true)
	end
	unhide(true)
	X.letGo()
	Snd.play("Sting")
	Snd.play("Bang")
	if me().power == "Strong" and E.now > (Story.strong or 0) then -- the father does not let himself be held
		Story.strong = E.now + 150
		Story.tFear = 1
		G.cool, G.mode, G.path, G.prey = math.max(G.cool, 9), "drift", route(if P.x > 0 then -11 else 11, 0), nil
		S.ent += 1
		return toast("A hand closes around your wrist. You tear yourself free. It will not work again for a while.", 6)
	end
	S.ent += 1
	note("nHeld")
	if standing() > 0 then -- somebody can still come
		if UI.panelOpen then
			hidePanel()
		end
		P.hide = { id = "held", held = 25, eye = { P.x, 0.42 + P.floor, P.z }, yaw = P.yaw, turn = 1.3, light = P.light }
		P.light, P.quiet = false, false
		Story.tFear = 1
		return toast("A hand closes around your wrist. It is not cold.", 5)
	end
	Story.busy, E.frozen = true, true
	UI.card.BackgroundTransparency = 0
	UI.showCard("", "", if found then "She watched you go in. The door opens from the outside, and a hand closes around your wrist." else "A hand closes around your wrist. It is not cold.")
	G.x, G.z, G.cool, G.mode, G.path, G.prey = -12, 0, 12, "drift", {}, nil
	wait(3.4)
	G.x, G.z, G.cool, G.path = -12, 0, 12, {}
	wake()
end
local function release(name) -- somebody pulled you free
	local h = P.hide
	if not (h and h.held) then
		return
	end
	P.hide = nil
	P.light, P.yaw, P.pitch = h.light, h.yaw, 0
	Snd.play("Paper", nil, 1.4)
	toast(name .. " pulled you free.", 5)
end
-- ---------- hiding places ----------
local HIDES = {
	hideH = { enter = "Hide in the empty locker", idle = "Empty locker", eye = { 13.52, 1.56, -3.1 }, yaw = math.pi / 2, turn = 0.5, kind = "slats", front = { 12.6, -3.1 }, sound = "Metal",
		note = "An empty locker, tall enough to stand in. The door shuts from the inside." },
	hideG = { enter = "Hide under the gurney", idle = "Look under the gurney", eye = { 6.9, 0.2, -2.1 }, yaw = 0, turn = 0.9, kind = "under", front = { 6.6, -3.3 }, sound = "Paper",
		note = "A bare steel shelf under the top, and under that, room for one person lying flat." },
	hideO = { enter = "Hide under the desk", idle = "Look under the desk", eye = { -11.6, 0.42, 5.25 }, yaw = 0, turn = 0.8, kind = "under", front = { -11.4, 3.9 }, sound = "Paper",
		note = "A kneehole, deep enough to sit in with your knees up. Somebody has scratched a row of short lines in the wood." },
	d6 = { enter = "Hide in drawer 6", eye = { 4.07, 1.22, -6.02 }, yaw = math.pi, turn = 0.35, kind = "slit", front = { 4.07, -5.0 }, sound = "Metal" },
	hideU = { enter = "Hide in the coal bunker", idle = "Look into the coal bunker", eye = { 12.5, Layout.LOW + 0.62, 17.0 }, yaw = math.pi / 2, turn = 0.7, kind = "under", front = { 10.9, 17.0 }, sound = "Metal",
		note = "Coal to the height of your knee, behind a board wall. There is room to crouch behind it, if you do not mind the dust." },
	hideV = { enter = "Hide under the desk", idle = "Look under the desk", eye = { 5.05, Layout.LOW + 0.42, 12.08 }, yaw = math.pi, turn = 0.8, kind = "under", front = { 5.05, 13.1 }, sound = "Paper",
		note = "A kneehole full of cobweb. Somebody has sat under here before. There is a pencil stub, sharpened at both ends." },
}
local function taken(id) -- there is room for one
	for _, m in Family.here() do
		if m.hide == id then
			return m.name
		end
	end
	return nil
end
local function hide(id)
	local h = HIDES[id]
	if ch() ~= 4 or peaceful() then
		return think(h.note)
	end
	local who = taken(id)
	if who then
		return toast(who .. " is already in there")
	end
	Snd.play(h.sound, { x = h.front[1], z = h.front[2] }, 0.6)
	-- if she is close behind and hunting, she sees where you went
	local seen = G.on and G.mode == "hunt" and dist(G.x, G.z, P.x, P.z) < 3.4 and E.roomAt(G.x, G.z) == P.room
	P.hide = { id = id, eye = h.eye, yaw = h.yaw, turn = h.turn, seen = seen, light = P.light }
	P.yaw, P.pitch, P.light, P.quiet = h.yaw, 0, false, false
	UI.hide(h.kind)
	if not S.f.hid then
		S.f.hid = true
		toast("Keep still. " .. (if UI.touch then "Tap Use" else "Press E") .. " to come out.", 6)
	end
end
function unhide(quiet)
	local h = P.hide
	if not h or not HIDES[h.id] then -- held, or on your way through the duct
		return
	end
	P.hide = nil
	UI.hide(nil)
	P.light, P.yaw, P.pitch = h.light, h.yaw, 0
	if not quiet then
		Snd.play(HIDES[h.id].sound, nil, 0.5)
		G.noise = 0.5 -- coming out is not silent
	end
end
for id, h in HIDES do
	if id ~= "d6" then
		E.hot(id, function()
			return if ch() == 4 and not peaceful() then h.enter else h.idle
		end, function()
			hide(id)
		end)
	end
end

-- a bang on the wall: she leaves whatever she is doing and comes to see
local function lure(x, z)
	G.mode, G.prey, G.lost, G.listening = "search", nil, 0, false
	G.path, G.wait, G.deaf = route(x, z), 4, 7
end
-- ---------- doors: she opens any that nobody alive is holding shut ----------
local function holders(id)
	local n = if X.lean == id then 1 else 0
	for _, m in Family.here() do
		if m.door == id then
			n += 1
		end
	end
	return n
end
X.holders = holders
-- the first shut door between her and the next place she is going, once she has reached it
local function doorAhead(t)
	for id, d in doors do
		if d.open < 0.6 and id ~= "X" then
			local b = d.box
			local g, tg, cross
			if b[3] - b[1] > b[4] - b[2] then -- the wall runs along x
				g, tg = G.z - d.z, t[2] - d.z
				cross = if g ~= tg then G.x + (t[1] - G.x) * g / (g - tg) else G.x
				cross = if cross > b[1] - 0.25 and cross < b[3] + 0.25 then cross else nil
			else
				g, tg = G.x - d.x, t[1] - d.x
				cross = if g ~= tg then G.z + (t[2] - G.z) * g / (g - tg) else G.z
				cross = if cross > b[2] - 0.25 and cross < b[4] + 0.25 then cross else nil
			end
			if cross and (g > 0) ~= (tg > 0) and math.abs(g) < 0.55 then
				return d
			end
		end
	end
	return nil
end
local PATIENCE = { 5, 6.5, 8 } -- how long she stays at a door that is held, by how hard the night is
-- what she knows and where she goes. When several play, only one of their machines works this out
local function hunt(dt)
	local D = diff()
	G.cool -= dt
	G.deaf = math.max(0, G.deaf - dt)
	local list = { { mine = true, x = P.x, z = P.z, room = P.room, move = P.move, quiet = P.quiet, still = P.still, noise = G.noise, hide = P.hide and P.hide.id, seen = P.hide and P.hide.seen, tv = tv ~= nil, door = X.lean, role = Story.role, id = Net.me } }
	for _, m in Family.here() do
		table.insert(list, m)
	end
	local where = E.roomAt(G.x, G.z)
	local loud, prey
	for _, q in list do
		q.d = dist(G.x, G.z, q.x, q.z)
		q.near = q.room == where
		local ear = (if q.quiet then 1.6 elseif q.move > 1 then 11 else 6.5) * (if powered("hall") then 0.6 else 1) * (if q.near then 1 else 0.7) * D.ear * T.ROLES[q.role].ear
		if (q.move > 0 or q.noise > 0) and q.d < ear and G.cool < 0 and not q.tv and not q.hide and (G.deaf <= 0 or q.d < 2) and (not loud or q.d < loud.d) then
			loud = q
		end
		if q.id == G.prey or not Net.on then
			prey = q
		end
	end
	-- a shut door in her way
	local ahead = G.path[1] and doorAhead(G.path[1])
	if ahead then
		if ahead.kind == "lift" or holders(ahead.id) > 0 then -- held: she stays, and tries it
			if G.mode ~= "push" then
				G.mode, G.push, G.door = "push", 0, ahead.id
			end
			G.push += dt
			local to = if ahead.box[3] - ahead.box[1] > ahead.box[4] - ahead.box[2] then math.atan2(0, ahead.z - G.z) else math.atan2(ahead.x - G.x, 0)
			G.ry += ((to - G.ry + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 7)
			if G.push > (if ahead.kind == "lift" then 3.5 else PATIENCE[math.clamp(math.floor(tonumber(if Net.on and rules then rules.diff else CFG.diff) or 2), 1, 3)]) then
				X.gaveUp(ahead.id)
				G.mode, G.cool, G.door, G.prey = "drift", 8, nil, nil
				if E.roomAt(G.x, G.z) == "C" then -- she walks away down the corridor
					G.path = route(if G.x > 0 then -11 else 11, 0)
				else -- shut in on the wrong side: she is simply not there any more
					G.x, G.z, G.lx, G.lz, G.path = if ahead.x > 0 then -12 else 12, 0, nil, nil, {}
				end
			end
			return nil
		end
		if G.mode == "push" then -- it gave way under them: for a moment she knows exactly where they are
			G.mode, G.door, G.sure = "hunt", nil, E.now + 3
		end
		if ahead.want == 0 then
			ahead.want = 1
			Snd.play("Door", ahead)
		end
		return nil -- while it swings open
	elseif G.mode == "push" then
		G.mode, G.door, G.sure = "hunt", nil, E.now + 3
	end
	if loud then
		if G.mode ~= "hunt" then
			G.mode = "hunt"
		end
		G.prey, G.coming = loud.id, nil
		G.path, G.lost = route(loud.x, loud.z), 0
	elseif G.mode == "hunt" and not (prey or not Net.on) then
		G.mode, G.cool = "drift", 4
	elseif G.mode == "hunt" and prey.hide then
		-- the sound stopped: she goes to where it was. If she saw you go in, she does not stop there
		local h = HIDES[prey.hide]
		local f = if h then h.front else { prey.x, prey.z }
		if prey.seen and h then
			if G.coming ~= prey.hide then
				G.coming = prey.hide
				G.path = route(f[1], f[2])
			end
			if #G.path == 0 or dist(G.x, G.z, f[1], f[2]) < 0.4 then
				G.coming = nil
				return prey, true
			end
		else
			G.mode, G.wait = "search", between(2.6, 4.4)
			G.path = route(f[1], f[2])
		end
	elseif G.mode == "hunt" and prey.door and not prey.near then -- she knows which door somebody is leaning on
		if #G.path == 0 then
			G.path = route(prey.x, prey.z)
		end
	elseif G.mode == "hunt" and prey.still > 1.1 then
		G.lost += dt
		if G.lost > D.lose then
			G.mode, G.cool = "drift", 4
			G.path = route(if prey.x > 0 then -11 else 11, 0)
		end
	end
	if G.mode == "search" and #G.path == 0 then -- standing where the sound stopped, listening
		if not G.listening then
			G.listening = true
			Snd.play("Breath", G, 0.7)
		end
		G.wait -= dt
		if G.wait < 0 then
			G.mode, G.cool, G.listening = "drift", 6, false
			G.path = route(if G.x > 0 then -11 else 11, 0)
		end
	end
	if #G.path == 0 and G.mode ~= "search" then
		local r = ({ "C", "C", "C", "A", "K", "L", "H", "U" })[math.random(if S.f.cellar and past("c4_find") then 8 else 7)]
		local q = ROOMS[r]
		if r == "C" then
			G.path = route(between(-12, 12), 0)
		elseif r == "U" then -- down the cellar stairs, as far as the boiler
			G.path = route(between(8.9, 10.3), between(13, 16))
		else
			G.path = route(between(q.x[1] + 1.4, q.x[2] - 1.4), if q.south then between(2.4, 3.2) else between(-3.2, -2.4))
		end
	end
	-- she walks: each step is a short lurch, and her weight rocks from one foot to the other
	local t = G.path[1]
	local v = if G.mode == "hunt" then D.hunt elseif G.mode == "search" then D.drift * (if G.deaf > 0 then 1.9 else 1.25) else D.drift
	if t then
		local dx, dz = t[1] - G.x, t[2] - G.z
		local l = math.sqrt(dx * dx + dz * dz)
		if l < 0.12 then
			table.remove(G.path, 1)
		else
			local m = math.min(l, v * dt * (1 + 0.45 * math.cos(G.step / 0.62 * 2 * math.pi)))
			G.x += dx / l * m
			G.z += dz / l * m
			local turn = (math.atan2(dx, dz) - G.ry + math.pi) % (2 * math.pi) - math.pi
			G.ry += turn * math.min(1, dt * 7)
		end
	end
	for _, q in list do
		if q.d < 0.75 and G.cool < 0 and not q.tv and (q.still < 1 or (G.sure and E.now < G.sure and q.id == G.prey)) and not q.hide then
			return q, false
		end
	end
	return nil
end
local function ghost(dt)
	local leads = not Net.on or Net.isHost()
	if not (ch() == 4 and Story.started and not peaceful()) or (Story.busy and not Net.on) or S.step == "c4b_past" or X.past then
		G.on = false
		return
	end
	if not Net.on and E.frozen and not tv then -- alone, reading a paper stops the clock. Together it cannot
		return
	end
	if leads and not G.on then
		if not G.kept then
			G.x, G.z, G.path, G.cool, G.mode = if P.x > 0 then -12 else 12, 0, {}, 8, "drift"
			local from = ({ false, { 4.7, -4.4 }, { -2.9, -3.4 } })[X.pick("her", 3)] -- some nights she starts in the cold room, or by the table
			if from then
				local far = dist(from[1], from[2], P.x, P.z) > 8
				for _, m in Family.here() do
					far = far and dist(from[1], from[2], m.x, m.z) > 8
				end
				if far then
					G.x, G.z = from[1], from[2]
				end
			end
		end
		G.on, G.kept = true, nil
	end
	G.noise = math.max(0, G.noise - dt)
	if leads then
		local q, found = hunt(dt)
		if q then
			if q.mine then
				task.spawn(caught, found)
			else
				Net.send("grab", { f = found }, q.id)
			end
			if Net.on then
				G.mode, G.cool, G.prey = "drift", 12, nil
				G.path = route(if G.x > 0 then -11 else 11, 0)
			end
		end
	elseif G.on and G.tx then
		G.door = G.tdoor
		if dist(G.x, G.z, G.tx, G.tz) > 5 then
			G.x, G.z = G.tx, G.tz
		end
		local k = 1 - math.exp(-dt * 10)
		G.x += (G.tx - G.x) * k
		G.z += (G.tz - G.z) * k
		G.ry += ((G.tr - G.ry + math.pi) % (2 * math.pi) - math.pi) * k
	end
	if not G.on then
		return
	end
	-- from here on: what you hear and see of her, wherever she is worked out
	local d = dist(G.x, G.z, P.x, P.z)
	local near = P.room == E.roomAt(G.x, G.z)
	local hid = P.hide and P.hide.id ~= "duct"
	if G.mode ~= G.was then
		G.was = G.mode
		if G.mode == "hunt" then
			Snd.play("Breath", G)
			if not S.f.hunted and d < 12 then
				S.f.hunted = true
				toast("Something heard you. Stand still, or hide.", 6)
			end
		end
	end
	if G.mode == "push" then -- her hands on the other side of a door
		G.pound = (G.pound or 0) - dt
		if G.pound < 0 then
			G.pound = 0.8
			local o = doors[G.door]
			Snd.play("Bang", o or G, 0.85, 0.8 + math.random() * 0.2)
			if d < 4 then
				Story.tFear = math.max(Story.tFear, 0.85)
			end
		end
	end
	local moved = math.min(0.4, dist(G.x, G.z, G.lx or G.x, G.lz or G.z))
	G.lx, G.lz = G.x, G.z
	G.step += moved
	if G.step > 0.62 then
		G.step = 0
		G.foot = -(G.foot or 1)
		E.footprint(G.x, G.z, G.ry, G.foot)
		if d < 13 then
			Snd.play("BareStep", G)
		end
	end
	local stride = G.step / 0.62
	G.see -= dt
	if not tv and near and d < 6.5 and G.mode == "hunt" and not CFG.calm and G.see < -1.8 and not hid then
		G.see = 0.13
	end
	-- from a hiding place you watch her go by
	local plain = G.see > 0 or (hid and near and d < 7)
	E.show("Ruth", true, not plain)
	G.draw = (G.draw or 0) - dt
	if (plain or tv) and G.draw < 0 then -- the cameras only manage a few frames a second
		G.draw = if tv then 0.07 else 0
		local swing = math.sin(stride * math.pi)
		if E.things.Ruth then
			E.things.Ruth.stride = if moved > 1e-4 then swing * 0.75 * (G.foot or 1) else 0
		end
		local floor = E.floorAt(G.x, G.z)
		if moved > 1e-4 then
			E.place("Ruth", G.x, floor + swing * 0.02, G.z, G.ry, if G.mode == "hunt" then 0.16 else 0.07, (G.foot or 1) * swing * 0.06)
		else
			E.place("Ruth", G.x, floor, G.z, G.ry, if G.mode == "push" then 0.2 else 0.03, math.sin(E.now * 0.9) * 0.02)
		end
	end
	Story.tFear = math.max(Story.tFear, clamp(1.15 - d / 7) * (if near then 1 else 0.55))
end

-- ---------- things to use ----------
local using, usingThread -- what you are busy with. The others cannot use it at the same time
local TOGETHER = { films = true, table = true, desk = true, notice = true, poster = true } -- except these
local function occupied(id)
	if not Net.on or TOGETHER[id] then
		return nil
	end
	for _, m in Family.here() do
		if m.using == id then
			return m.name
		end
	end
	return nil
end
local function hot(id, label, act)
	E.hot(id, function()
		local l = label()
		local who = l and occupied(id)
		return if who then who .. " is busy with this" else l
	end, function()
		if not occupied(id) then
			using, usingThread = id, coroutine.running()
			act()
		end
	end)
end
local function at(step)
	return S.step == step
end
local function when(cond, text)
	return if cond then text else nil
end

hot("gown", function()
	return when(at("c1_ppe"), "Put on gown and gloves")
end, function()
	Snd.play("Paper")
	go("c1_bell")
	Snd.play("Bell", { x = -10, z = -6 })
	wait(1.2)
	say({ { D, "That is the intake bell. Reception is at the far end of the corridor." } })
end)
hot("notice", function()
	return when(not at("c1_ppe"), "Read shift notice")
end, function()
	openDoc("notice")
end)
hot("fuse", function()
	return if at("c4_fuse") then "Open first-aid cabinet" elseif ch() == 4 and not S.f.b1 then "Take batteries" else nil
end, function()
	Snd.play("Tick")
	S.batt = math.min(100, S.batt + 35)
	S.f.b1 = true
	if at("c4_fuse") then
		go("c4_gen")
		toast("Main fuse taken. Two batteries behind it.")
	else
		toast("Batteries")
	end
end)
hot("sinkH", function()
	return when(ch() < 4 and not at("c1_ppe"), "Wash hands")
end, function()
	Snd.play("Water", { x = 9.6, z = -5.7 })
	if ch() == 3 then
		say({ { D, "The lines on my wrist do not wash off." } })
		if not S.f.wash then
			S.f.wash = true
			S.ent += 1
		end
	end
end)
hot("bennett", function()
	return if at("c1_book") then "Talk to Officer Bennett" else when(at("c1_bell") and S.f.met ~= 2, if S.f.met then "Check the paperwork" else "Talk to Officer Bennett")
end, function()
	if at("c1_book") then
		if S.f.bn then
			return say({ { BN, "Just the book, Doctor, and I am gone." } })
		end
		S.f.bn = true
		return say({
			{ D, "Who found her?" },
			{ BN, "Nobody. Anonymous call. A woman gave the address and hung up. Dispatch said the line was bad, like somebody turning pages." },
			{ BN, "My old sergeant took a call to that same farmhouse in eighty-nine. He would never tell me what was in the cellar." },
			{ BN, "He retired that winter. Grew roses." },
		})
	end
	if not S.f.met then
		say({
			{ BN, "You the new one? Mercer? I have a female, twenties, no name. Sorry about the hour." }, { D, "Any idea how she died?" },
			{ BN, "Not a mark on her. That is what bothers me. Check the form against the tag and I will get out of your way." },
		})
		S.f.met = 1
	end
	intake()
end)
hot("rgur", function()
	return when(at("c1_bell"), "Look at the body bag tag")
end, function()
	say({ { D, "24-117. I should speak to the officer before I touch anything." } })
end)

local function ringing()
	task.spawn(function()
		while Story.started and at("c1_phone") do
			if not UI.panelOpen then
				Snd.play("Phone", { x = -10.95, z = 5.15 })
			end
			task.wait(3.2)
		end
	end)
end

local function blackout(told)
	if not told then
		Net.send("fx", { n = "blackout" })
	end
	Story.busy = true
	for _, r in ROOMS do
		r.flick = 1
	end
	Snd.play("PowerDown")
	wait(1.4)
	for _, r in ROOMS do
		r.power = 0
	end
	E.setLamp(0)
	Snd.loop("Hum", 0)
	wait(1.8)
	E.show("Ward", false)
	E.show("body", false)
	E.show("Hand", false)
	Snd.play("BareStep", { x = -3, z = -6 })
	wait(0.6)
	Snd.play("BareStep", { x = -3, z = -3 })
	wait(1)
	Story.busy = false
end

local function alarm() -- the cold-room alarm, until the drawer is shut
	task.spawn(function()
		while Story.started and S.step == "c2_cold" and not S.f.d6 do
			if not UI.panelOpen then
				Snd.play("Phone", { x = 4.7, z = -3 }, 0.8, 1.7)
			end
			task.wait(2.4)
		end
	end)
end

local function wardTalk()
	local s = S.step
	if s == "c1_ward" then
		say({
			{ WD, "Mercer. Two discrepancies before midnight. You read the form, at least." }, { WD, "Preliminaries first. Length, weight, rigor, lividity. Then the external examination." },
			{ D, "Has she been identified?" }, { WD, "No." }, { WD, "She is a Jane Doe until somebody proves otherwise. Describe, do not explain. Begin when you are ready." },
		})
		return go("c1_prep")
	elseif s == "c2_ward" then
		local c = say({ { WD, "Well? Who was it?" } }, { "“It was my own voice, reading notes I have not written yet.”", "“Nobody. A fault on the line.”" })
		if c == 1 then
			S.f.told = true
			say({ { WD, "...What time did the notes give?" }, { D, "Three thirty-three." }, { WD, "You are tired. Read the films, please." } })
		else
			say({ { WD, "Old building. I have scanned her and taken the weights. The films are on the light box." } })
		end
		return go("c2_exam")
	elseif s == "c2_back" then
		say({
			{ D, "The scar tissue shows a vital reaction. Somebody opened her while she was alive, and she healed." }, { WD, "That is not possible." }, { D, "I know. I am only describing it." },
			{ WD, "Her hand. Did you do that?" }, { D, "No." }, { WD, "Muscle relaxes. It happens." },
		})
		Snd.play("Phone", { x = 4.7, z = -3 }, 1, 1.7)
		wait(0.9)
		say({
			{ WD, "And that is the cold-room alarm. A drawer has been left open. Close it, then see if the laboratory results are up." },
			{ D, "I have not been in cold storage tonight." }, { WD, "No. Nor have I." },
		})
		go("c2_cold")
		return alarm()
	elseif s == "c3_ward" then
		local c = say({
			{ D, "61, 74, 89. It is her every time. And that is your signature on the last one." }, { WD, "I was twenty-six. Lowell Crane was the best pathologist I ever saw, and he wanted to write down the truth." },
			{ WD, "I signed “undetermined, no further inquiry” while he was washing his hands." }, { D, "What happened to him?" },
			{ WD, "Write the same thing, Daniel. Close it and go home. It will take someone, but it will not be you." },
		}, { "“I will not sign something I know is false.”", "“Tell me what I would be signing.”" })
		say({ if c == 1 then { WD, "No. I thought not. That is why I put you on this shift, God forgive me." } else { WD, "A door. You would be holding a door shut with your name." }, { WD, "What time is it?" } })
		blackout()
		S.torch, S.batt, P.light = true, 100, true
		go("c4_exit")
		say({
			{ D, "Dr. Ward?" }, { D, "He was standing right there. So was... the table is empty." },
			{ D, "No. I am not doing this in the dark. The fire exit is at the east end of the corridor." },
		})
		return toast(if UI.touch then "The torch button toggles your torch. Watch the battery." else "F toggles your torch. C to crouch. Watch the battery.", 7)
	end
	say({ { WD, ({
		c1_prep = "Length, weight, rigor, lividity. In that order.", c2_slide = "Fix, cut, stain, mount. You know the order.", c2_cold = "The alarm, Mercer. Cold storage.",
		c3_staff = "Read them before you ask me anything.", c3_pat = "Read them before you ask me anything.",
		c1_exam = "Photograph, then record. She is not going anywhere.", c1_phone = "The telephone, Mercer.", c2_exam = "The light box is behind me. Four films.",
		c2_spec = "Blood, hair, and a margin of that scar. Label them before you leave the room.", c2_log = "Laboratory, across the corridor. Sign the log.",
		c2_micro = "The microscope. Take your time with the focus.", c3_lab = "The results, please.", c3_files = "Evidence room. You have my card.",
	})[s] or "Not now." } })
end
hot("ward", function()
	return when(ch() < 4, ({ c1_ward = "Give Dr. Ward the paperwork", c2_ward = "Tell Dr. Ward about the call", c2_back = "Show Dr. Ward the slide report", c3_ward = "Ask about 1989" })[S.step] or "Talk to Dr. Ward")
end, wardTalk)
hot("table", function()
	return if at("c1_prep") then "Measure and check her" elseif at("c1_exam") then "Begin external examination" elseif at("c5_last") then "Begin the last examination" elseif at("c5_rep") then "Write the final report" elseif E.shown("Hand") then "Her hand has moved" else nil
end, function()
	if at("c1_prep") then
		return prelim()
	elseif at("c5_last") then
		return examine("final", function(bad)
			say({
				{ D, if #bad == 0 then "Four entries, and nothing in them that I did not see." else "I wrote some of that the way I wished it were. I will have to stand behind it anyway." },
				{ D, "Eyes open. Straps. Wet ink. Every examiner who stood here wrote down less than he saw." },
				{ D, "The office desk. I lay it all out, and then I write it down." },
			})
			go("c5_board")
		end)
	elseif at("c1_exam") then
		return examine("external", function(bad)
			local first = bad[1]
			say({
				{ WD, if first then (if #bad == 1 then "One entry" else #bad .. " entries") .. " I have struck through. Start with “" .. first.options[first.right] .. "” Write what you see. Leave what you think for the end." else "Good. Observation, and nothing you cannot stand behind." },
				{ D, "She has an autopsy scar. A healed one." }, { WD, "Surgery. A bad surgeon. Do not get ahead of the evidence." }, { D, "And the temperature? It has not moved in forty minutes." }, { WD, "Then we have a broken thermometer." },
			})
			go("c1_phone")
			ringing()
			ROOMS.O.flick = 0.4
			wait(2)
			say({ { WD, "That is the internal line. There are only two of us in the building." } })
		end)
	elseif at("c5_rep") then
		return report()
	end
	local c = say({ { D, "It was under the sheet when I left. Now the arm hangs over the edge, palm open." } }, { "Place it back under the sheet", "Take a photograph and leave it" })
	if c == 1 then
		S.ent += 1
		say({ { D, "Warm. As if she had been holding something." } })
		E.show("Hand", false)
	else
		Snd.play("Shutter")
		flash()
		say({ { D, "Recorded. I am not touching it." } })
	end
end)
hot("films", function()
	return when(at("c2_exam"), "Read the films")
end, function()
	examine("internal", function(bad)
		local first = bad[1]
		say({
			{ WD, if first then "Not quite. I would write “" .. first.options[first.right] .. "”" else "Yes. That is how I would have written it." }, { D, "Someone cut every rib, the way we do. Then it healed." },
			{ WD, "Take specimens. Femoral blood, hair, and the edge of that scar. Let the laboratory be the one to say it." },
		})
		go("c2_spec")
	end)
end)
hot("tray", function()
	return when(at("c2_spec"), "Collect specimens")
end, specimens)
hot("poster", function()
	return "Read procedure"
end, function()
	say({ { "Wall chart", "Confirm case number. Confirm seal. Photograph, then record. Record what you see, not what you think." } }, nil, true)
end)
hot("scan", function()
	return when(ch() < 4, "Look at the scan")
end, function()
	say({ { D, if ch() < 2 then "Queued. Dr. Ward runs the scans himself." else "The timestamp in the corner of the film reads 1958. The machine was installed in 2016." } }, nil, true)
end)

local answering = false
hot("phone", function()
	return if at("c1_phone") then "Answer the telephone" elseif ch() < 4 then "Lift the receiver" else nil
end, function()
	if not at("c1_phone") then
		return say({ { D, "A dial tone. Under it, very faint, someone turning pages." } }, nil, true)
	end
	if answering then
		return
	end
	answering = true
	Snd.play("Tick")
	local TEL = "Telephone"
	say({ { TEL, "“...external examination of an unidentified male, mid-forties. Time is 03:33.”" }, { D, "That is my voice." }, { TEL, "“Faint parallel marks around both wrists. Core temperature thirty-one degrees, not falling...”" } })
	local c = say({ { TEL, "The voice stops. It is waiting." } }, { "“Who is this?”", "Hang up" })
	if c == 1 then
		S.ent += 1
		say({ { TEL, "“You are the examiner of record,” says your voice. The line goes dead." } })
	end
	Snd.play("Bang", { x = -3, z = -6 }, 0.6)
	ROOMS.C.flick = 1
	wait(1)
	answering = false
	go("c2_ward")
end)
hot("hand", function()
	return "Read guide to certifying a death"
end, function()
	openDoc("handbook")
end)
hot("cork", function()
	return "Read newspaper cutting"
end, function()
	openDoc("clipping")
end)
hot("mug", function()
	return when(not at("c5_board"), "Read note on the desk")
end, function()
	openDoc("mug")
end)
hot("drawerO", function()
	return if S.f.key and not has("statement") then "Unlock Dr. Ward’s drawer" elseif S.f.key or at("c5_board") then nil else "Desk drawer"
end, function()
	if not S.f.key then
		Snd.play("Locked")
		return toast("Locked. It is Dr. Ward’s.")
	end
	S.batt = math.min(100, S.batt + 30)
	gain("statement")
	openDoc("statement", hud)
end)
hot("desk", function()
	return when(at("c5_board"), "Lay out the evidence")
end, board)

hot("fridge", function()
	return when(at("c2_log"), "Log the specimens")
end, function()
	local t = clock()
	local function finish(kept)
		return function()
			if kept then
				S.ent += 1
			end
			hidePanel()
			gain("custody")
			Snd.play("Metal", { x = 4, z = -6 })
			go("c2_slide")
		end
	end
	form({ title = "Specimen log", x = false, items = {
		{ "paper", "24-116   blood        E. Ward     12 Nov  19:12\n24-117   blood        D. Mercer   today   " .. t .. "\n24-117   hair         D. Mercer   today   " .. t .. "\n24-117   scar margin  D. Mercer   today   " .. t .. "\n24-118   blood        D. Mercer   today   03:33" },
		{ "p", "The last line was there before you picked up the pen. There is no case 24-118. It is your handwriting." },
		{ "btns", { { text = "Shelve the specimens", main = true, press = finish(true) }, { text = "Strike the line through, initial it", press = finish(false) } } },
	} })
end)
hot("stain", function()
	return when(at("c2_slide"), "Prepare the slide")
end, slide)
hot("micro", function()
	return when(at("c2_micro") and not has("margin"), "Use the microscope")
end, microscope)
hot("labpc", function()
	return when(at("c3_lab"), "Read results")
end, results)
local function batteries(id, flag, text, n)
	hot(id, function()
		return when(ch() == 4 and not S.f[flag], text)
	end, function()
		S.f[flag] = true
		E.show(id, false)
		S.batt = math.min(100, S.batt + n)
		Snd.play("Tick")
		toast("Batteries. The torch is at " .. math.floor(S.batt + 0.5) .. "%")
	end)
end
batteries("batt1", "b2", "Take the batteries", 40)
batteries("batt2", "b3", "Take the batteries", 30)
batteries("batt3", "b4", "Take the batteries", 30)

for _, k in { "61", "74", "89" } do
	hot("b" .. k, function()
		return when(not has("c" .. k) and at("c3_files"), "Take box " .. string.sub(DOC["c" .. k][1], 6))
	end, function()
		gain("c" .. k)
		sync()
		hud()
		openDoc("c" .. k, function()
			if at("c3_files") and has("c61") and has("c74") and has("c89") then
				go("c3_pat")
			end
		end)
	end)
end
hot("b58", function()
	return when(has("c61") and not has("ledger") and ch() == 4, "Reach behind the 1961 box")
end, function()
	if not has("statement") and not S.f.key then
		return toast("Only dust, and another box behind it. No time for this now.")
	end
	gain("ledger")
	Snd.play("Sting", nil, 0.7)
	sync()
	openDoc("ledger", hud)
end)
hot("book", function()
	return if at("c1_book") then "Sign Officer Bennett out" elseif at("c5_bell") then "Look at the visitors’ book" elseif hasDoc("book") and ch() < 5 then "Visitors’ book" else nil
end, function()
	if at("c1_book") then
		return openDoc("book", function()
			gain("book")
			S.f.met = 2
			say({
				{ D, "Dr. Ward has signed in every night this month. He has never signed out." },
				{ BN, "Dedicated man. I will be in the car until the paperwork clears. Ring the bell if she gets up and walks." },
				{ BN, "That was a joke, Doctor." },
			})
			go("c1_ward")
			toast("The gurney has been taken through to the autopsy room")
		end)
	elseif not at("c5_bell") then
		return openDoc("book")
	end
	S.f.b5 = true
	if not hasDoc("book2") then
		table.insert(S.docs, "book2")
	end
	Snd.play("Paper")
	local function write(n, line)
		return function()
			hidePanel()
			if n < 3 then
				verdict(if n == 1 then 1 else 0, 1)
			end
			if n == 2 then
				S.ent += 1
			end
			S.f.out = n
			gain("out")
			say({ { D, line }, { D, "The bell has stopped. The autopsy room, and the report." } })
			go("c5_rep")
		end
	end
	form({ title = "Visitors’ book", x = false, items = {
		{ "paper", DOC.book2[2] },
		{ "p", "The page is brown at the edges. Officer Bennett’s line is gone, and all of Dr. Ward’s. The ink of the first entry is still wet." },
		{ "btns", {
			{ text = "Write beside her name: did not leave", main = true, press = write(1, "“Did not leave.” It is the first true thing anybody has written beside her name.") },
			{ text = "Sign her out at 15:40, as if she went home", press = write(2, "A small kindness, and a small lie. The pen is heavier than it was.") },
			{ text = "Leave the line empty", press = write(3, "It has been empty for sixty-six years. It can wait for the report.") },
		}, wide = true },
	} })
end)
hot("d6", function()
	return if at("c2_cold") and not S.f.d6 then "Close drawer 6" elseif ch() == 3 and not S.f.d6b then "Drawer 6 is open again" elseif ch() == 4 and not peaceful() then HIDES.d6.enter else nil
end, function()
	if ch() == 4 then
		return hide("d6")
	end
	Snd.play("Metal", { x = 4.07, z = -6 })
	if ch() == 3 then
		S.f.d6b = true
		sync()
		return say({ { D, "I closed this an hour ago. The alarm did not sound this time." } })
	end
	S.f.d6 = true
	sync()
	hud()
	say({
		{ D, "Drawer 6. Empty. The tray is dry and there is no tag." },
		{ D, "It is cold in here, but only one drawer has frost on it. Number 9, in the bottom row." },
		{ D, "The drawer log is on the wall by the door." },
	})
end)
hot("klog", function()
	return if at("c2_cold") and S.f.d6 then "Read the drawer log" elseif hasDoc("drawers") then "Drawer log" else nil
end, function()
	if not at("c2_cold") then
		return openDoc("drawers")
	end
	openDoc("drawers", function()
		gain("drawer")
		say({
			{ D, "Drawer 9. Not in use since November 1958, and every examiner since has put his initials to it." },
			{ D, "Dr. Ward checked it at ten to eight tonight. He told me he had not been in here." },
		})
		go("c3_lab")
	end)
end)
hot("cabinet", function()
	return if at("c3_staff") then "Look for the staff register" elseif hasDoc("register") then "Staff register" else nil
end, function()
	if not at("c3_staff") then
		return openDoc("register")
	end
	Snd.play("Metal", { x = -13.3, z = 2.8 })
	openDoc("register", function()
		gain("register")
		say({
			{ D, "Each of them was gone within two days of her arriving." },
			{ D, "And somebody has typed my name under his. “Requested by name.”" },
			{ D, "Bennett brought her in tonight. That part is on camera, at least." },
		})
		go("c3_cctv")
	end)
end)
hot("exit", function()
	return if at("c4_exit") or at("c6_out") then "Push the fire exit" elseif ch() == 6 then nil else "Fire exit"
end, function()
	if at("c6_out") then
		Snd.play("Door", { x = 13.9, z = 0 })
		doors.X.locked = nil
		doors.X.want = 1
		say({ { D, "The bar gives at a touch." }, { D, "Cold air. Wet grass, and somebody’s cigarette." } })
		return go("c6_yard")
	end
	if not at("c4_exit") then
		return say({ { D, if ch() < 4 then "Alarmed, and it is four degrees outside. I have a shift to finish." elseif ch() == 4 then "Still bolted. The emergency circuits do not reach this door." else "Still bolted. I am not finished here in any case." } }, nil, true)
	end
	Snd.play("Locked", { x = 13.8, z = 0 })
	local c = say({
		{ D, "The bar will not move. The bolts dropped when the power went." },
		{ D, "Through the glass, the yard. Bennett’s car is still there. The driver’s door is open and the radio is talking to nobody." },
	}, { "Bang on the glass and shout", "Stay quiet" })
	if c == 1 then
		Snd.play("Bang", { x = 13.8, z = 0 })
		say({ { D, "Bennett!" } })
		Snd.play("BareStep", { x = 6, z = 0 })
		wait(0.6)
		Snd.play("BareStep", { x = 7, z = 0 })
		Story.tFear = 0.6
		say({ { D, "Nothing in the yard moves. Something in the corridor behind me does." } })
	else
		say({ { D, "If he could hear me, he would have come in by now." } })
	end
	say({ { D, "Light, then. The generator needs a main fuse. The shift notice said the spares are in the first-aid cabinet, in the changing area." } })
	go("c4_fuse")
end)
hot("lockerW", function()
	return if at("c4_locker") then "Unlock Dr. Ward’s locker" elseif past("c4_locker") then nil else "Dr. Ward’s locker"
end, function()
	if not at("c4_locker") then
		Snd.play("Locked", { x = 13.3, z = -5.5 })
		return toast("Locked. The name on it is E. Ward.")
	end
	Snd.play("Metal", { x = 13.3, z = -5.5 })
	say({
		{ D, "A coat. A pair of brown shoes, old, with a name inked inside. “L. Crane.”" },
		{ D, "A ring of keys. And an envelope with my name on it." },
	})
	openDoc("letter", function()
		gain("letter")
		S.f.key = true
		say({ { D, "He knew what he would say to me tonight. He wrote this first." }, { D, "His desk, in the office. And behind the 1961 box." } })
		go("c4_find")
	end)
end)

-- things that are only there to be looked at
local function look(id, label, lines)
	hot(id, function()
		return label
	end, function()
		say({ lines() }, nil, true)
	end)
end
for _, id in { "clockC", "clockR", "clockO" } do
	look(id, "Look at the clock", function()
		return { D, if ch() < 4 then "Stopped at 3:33. Every clock in the building agrees, and every one of them is wrong." elseif ch() == 4 then "3:33. It was never wrong. It was early." elseif ch() == 6 then "It still says 3:33. But the second hand is moving." else "Still 3:33. My watch says a quarter to five. I am no longer sure which of us is slow." }
	end)
end
look("noticeC", "Read the notices", function()
	return { "Notice board", "Fire drill, first Monday of the month.\nBlood drive, Thursday.\nFOUND: one pair of men’s brown shoes, size nine. Autopsy room, 10 October 1989. Unclaimed." }
end)
look("calendar", "Look at the calendar", function()
	return { D, "November. The fourteenth is ringed in red. Somebody pressed hard enough to go through the paper." }
end)
look("elements", "Look at the table of the elements", function()
	return { D, if has("hair") then "Number 33. Arsenic. Somebody ringed it in ink a long time ago." else "The table of the elements. Somebody has ringed number 33 in ink." }
end)
look("wetfloor", "Wet floor sign", function()
	return { D, "The sign has faded on one side. The puddle is fresh. The mop is dry." }
end)
look("cooler", "Water cooler", function()
	return { D, if ch() < 4 then "It gurgles when nobody is standing near it. It has just stopped." else "Silent, without power. The water in the bottle is still moving." }
end)
look("diploma", "Read the diploma", function()
	return { D, "“Elias Ward. Diploma in Forensic Pathology, 1993.” He trained for the post after he already held it." }
end)
look("whiteboard", "Read the whiteboard", function()
	return { D, if ch() < 3 then "Table 1, 24-117. Table 2, out of use. Somebody has reported the drains again." else "Table 2 was out of use this evening. Now it says 24-118, and the initials beside it are mine." }
end)
hot("photo74", function()
	return "Look at the photograph"
end, function()
	openDoc("photo74")
end)

-- eleven name tags, one for each resident of the Tallow Road Home
for i, who in T.NAMES do
	hot("tag" .. i, function()
		return if find(Story.meta.tags, i) then nil else "Pick up the name tag"
	end, function()
		if not find(Story.meta.tags, i) then
			Net.send("tag", { i = i })
			Story.pickTag(i)
		end
	end)
end
function Story.pickTag(i, by) -- found by one, kept by all
	local who = T.NAMES[i]
	if not by then
		note("nTag")
	end
	table.insert(Story.meta.tags, i)
	E.show("tag" .. i, false)
	Snd.play("Paper")
	local n = #Story.meta.tags
	X.kept()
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
		X.kept()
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

for id, t in T.THINGS do -- what came in from the car
	hot(id, function()
		return t.label
	end, function()
		think(t[Story.role])
	end)
end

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
end

hot("mirror", function()
	return when(not at("c1_ppe"), "Look in the mirror")
end, function()
	local c = ch()
	if c == 4 then
		return say({ { D, "Too dark to see more than a shape. I do not look twice." } }, nil, true)
	elseif c == 1 or c == 6 or S.f.mir then
		return say({ { D, if c == 6 then "Grey, unshaven, and smiling a little. I did not know I was." elseif S.f.mir then "Only me. I have checked the door twice." else "Tired already, and it is not yet midnight." } }, nil, true)
	end
	-- once: what the mirror shows is not only you
	S.f.mir = true
	Story.busy, E.frozen = true, true
	UI.playing(false)
	local x = clamp(P.x, 9.05, 10.15)
	E.place("Daniel", x, 0, -4.7, math.pi)
	E.show("Daniel", true)
	E.lookFrom({ x - 0.1, 1.62, -5.84 }, { x, 1.6, -4.7 }, nil, 46)
	wait(1.8)
	E.place("Ruth", x + 0.85, 0, -3.5, math.pi)
	E.show("Ruth", true)
	Story.tFear = 1
	if not CFG.calm then
		Snd.play("Sting")
	end
	wait(if CFG.calm then 1 else 0.55)
	E.show("Ruth", false)
	view.cf = nil
	P.x, P.z, P.yaw, P.pitch = x, -4.7, math.pi, 0
	UI.playing(true)
	Story.busy, E.frozen = false, false
	sync()
	say({ { D, "Nobody. The door is shut." }, { D, "She was standing at my shoulder. Her eyes were open." } })
	save()
end)
hot("window", function()
	return "Look out of the window"
end, function()
	say({ { D, if ch() == 6 then "Daylight on wet concrete. A blackbird is sitting on the bollard." elseif S.f.win then "Rain on the empty bay. No footprints. I looked for them." else "Rain on the intake bay. The lamp over the shutter is the only light for a mile." } }, nil, true)
end)

-- the morning after
hot("wardK", function()
	return when(ch() == 6, "Dr. Ward")
end, function()
	if S.f.wk then
		return say({ { WD, "Go on, Mercer. I am only cold." } })
	end
	S.f.wk = true
	say({
		{ WD, "I counted the knocks to keep myself awake. I stopped at three hundred and thirty-three." }, { D, "Can you walk?" },
		{ WD, "In a minute. Find Bennett. I should like to sit with her file a while." }, { WD, "You wrote it down. I could hear the pen from in there." },
	})
end)
hot("bennettY", function()
	return if at("c6_yard") then "Speak to Officer Bennett" elseif at("c6_gate") then "Officer Bennett" else nil
end, function()
	if at("c6_gate") then
		return say({ { BN, "Go home, Doctor. I will wait for the ambulance." } })
	end
	say({
		{ BN, "Doctor. You look as if you have been up all night." }, { BN, "That was another joke." },
		{ BN, "The radio went to static at half past three. Came back about five, all at once. I must have slept." },
		{ D, "Dr. Ward is in cold storage. He needs an ambulance, not a hearse." }, { BN, "Alive?" }, { D, "Alive. Cold, and thirty-five years late." },
		{ BN, "And the woman I brought you?" }, { D, "Her name is Ruth Alder. She was a records clerk. It is all written down now." },
		{ BN, "My old sergeant said that farmhouse would never settle until somebody wrote it down properly." }, { BN, "I will call it in. Go home." },
	})
	go("c6_gate")
end)
look("car", "Look in the car", function()
	return { D, "The radio is playing a dance band, very quietly. The clock on the dashboard says 6:41, and it is ticking." }
end)
look("lamp", "Look at the lamp", function()
	return { D, "Still lit, in daylight. Nobody has come to switch anything off yet." }
end)
hot("gate", function()
	return if at("c6_gate") then "Leave" else "The gate"
end, function()
	if not at("c6_gate") then
		return say({ { D, "Not yet. Bennett first." } })
	end
	say({ { D, "Eleven names on Tallow Road. Twelve, with hers." }, { D, "The corridor clock was running when I left. I did not stop to check it against my watch." } })
	finale()
end)

hot("etab", function()
	return when(at("c3_pat"), "Compare the three files")
end, pattern)

hot("cctv", function()
	if ch() == 4 and past("c4_gen") then
		return if powered("cctv") then "Watch the cameras" else "Cameras have no power"
	end
	return if at("c3_cctv") then "Play the intake recording" elseif ch() < 4 and not at("c1_ppe") then "Watch the cameras" else nil
end, function()
	if at("c3_cctv") then
		local twin = false
		return cameras({
			{ k = "R", b = "Recording, intake", time = "23:48:02", note = "Officer Bennett arrives with the gurney. The sheet on it is flat.", on = function()
				E.show("gurR", true)
				E.show("gurBody", false)
				E.show("gurFlat", true)
				E.show("Bennett", true)
			end },
			{ k = "A", b = "Live, autopsy room", note = "You are standing at the table. You are also here, watching.", on = function()
				E.show("Daniel", true, true)
				E.show("Ward", false)
				Story.tFear = 0.8
				Snd.play("Sting")
				twin = true
			end },
		}, function()
			if not twin then
				return toast("There is a second feed.")
			end
			gain("cctv")
			say({ { D, "There was nobody on that gurney." }, { D, "My photographs. I need to look at what I actually took." } })
			S.f.changed = true
			Snd.play("Paper")
			panel({ title = "Your photographs", x = "Close the casebook", items = {
				{ "dim", "Taken tonight, with your camera, by you." },
				{ "two", { { "img", "face_b" }, { "p", "Face, " .. clock(S.photos.face) .. ". Her eyes were closed when you took this." } }, { { "img", "wrists_b" }, { "p", "Wrists, " .. clock(S.photos.wrists) .. ". There was no strap." } } },
			}, close = function()
				gain("photo")
				toast("The photographs in your casebook have changed", 6)
				go("c3_ward")
			end })
		end)
	end
	local list, sawHer = {}, false
	for _, k in if ch() == 4 and past("c4_find") then { "V", "C", "A", "K", "L" } else { "C", "A", "K", "L" } do
		table.insert(list, { k = k, note = if at("c4_cam") and k == "K" then "Dr. Ward, facing the drawers. He does not move." elseif ch() == 4 and k == "A" then "The table is empty." else "" })
	end
	if (ch() == 2 or ch() == 3) and not S.f.camK then -- once, somebody is standing at drawer 9
		list[3].on = function() -- cold storage
			if S.f.camK then
				return
			end
			S.f.camK, sawHer = true, true
			E.place("Ruth", 2.75, 0, -5.25, math.pi)
			E.show("Ruth", true, true)
			Story.tFear = 0.7
			task.delay(if CFG.fast then 0.03 else 1.5, function()
				E.show("Ruth", false)
				if Story.watching() then
					UI.camNote.Text = "The picture jumps. The room is empty."
					Snd.play("Tick")
				end
			end)
		end
	end
	if ch() == 4 then
		if not powered("cctv") then
			return toast("No signal. The camera circuit is off.")
		end
		sawWard = false
		return cameras(list, function()
			if at("c4_cam") and sawWard then
				S.f.sawW = true
				go("c4_draw")
			end
		end)
	end
	cameras(list, function()
		if sawHer then
			say({ { D, "Somebody was standing at drawer 9." }, { D, "A reflection in the steel. It has to be." } })
			save()
		end
	end)
end)

hot("d9", function()
	return if S.f.d9 then nil elseif at("c4_draw") then "Open drawer 9" else "Drawer 9"
end, function()
	if not at("c4_draw") then
		Snd.play("Locked", { x = 2.75, z = -6 })
		return toast("Frozen shut. No case number on it.")
	end
	Snd.play("Metal", { x = 2.75, z = -6 })
	S.f.d9 = true
	E.slide("drawer9", 0.85)
	Story.tFear = 0.7
	wait(0.9)
	say({
		{ D, "Empty. No. A tag, a pager and a small key." }, { D, "“R. Alder. 14 November 1958.” The pager is his. It says 03:33." }, { D, "He was standing here on the camera. Exactly here." },
		{ D, "The key has a paper label. “E.W., locker.” The changing area." },
	})
	gain("tag")
	go("c4_locker")
end)

hot("gen", function()
	return when(at("c4_gen"), "Start the generator")
end, function()
	local n, prime, msg = 0, 0, ""
	local show
	local function act(v)
		return function()
			msg = ""
			if v < n then
				return
			elseif v > n then
				msg = ({ "There is no fuse in the holder.", "The pump is dry. The valve is still shut.", "The engine coughs and dies. The gauge is not full." })[n + 1]
				Snd.play("Cough")
				return show()
			end
			Snd.play("Tick")
			if v == 2 then
				prime += 1
				Snd.play("Pump")
				if prime < 4 then
					return show()
				end
			end
			n += 1
			if n < 4 then
				return show()
			end
			hidePanel()
			Snd.play("Bang")
			go("c4_pow")
			say({ { D, "Running. It can carry two circuits, no more." }, { D, "Without refrigeration the specimens will be ruined in about five minutes, and they are the only proof I collected myself." } })
		end
	end
	function show()
		form({ title = "Generator", small = true, x = "Step back", items = {
			{ "dim", "The start procedure is on the yellow sign beside the panel." },
			{ "btns", {
				{ text = "Fit main fuse", on = n > 0, press = act(0) }, { text = "Prime pump, gauge " .. prime .. " of 4", on = n > 2, press = act(2) },
				{ text = "Open fuel valve", on = n > 1, press = act(1) }, { text = "Start", press = act(3) },
			}, wide = true },
			{ "red", msg },
		} })
	end
	show()
end)
hot("pow", function()
	return when(ch() == 4 and past("c4_gen"), "Set emergency circuits")
end, function()
	local msg = ""
	local use = { door = "Unlocks the staff office and the evidence room.", cctv = "Live cameras at the security desk.", cold = "Keeps the specimens usable.", hall = "White light in the corridor. It listens less closely there.", lab = "Lights in the laboratory." }
	local function show()
		local items = { { "dim", "Two at a time. You can come back and change them." } }
		for _, k in T.PWR_ORDER do
			table.insert(items, { "field", PWR[k], { { text = if powered(k) then PWR[k] .. ": on" else PWR[k] .. ": off", main = powered(k), press = function()
				msg = ""
				local i = table.find(S.power, k)
				if i then
					table.remove(S.power, i)
				elseif #S.power > 1 then
					msg = "The breaker trips. Switch something off first."
				else
					table.insert(S.power, k)
				end
				Snd.play("Switch")
				sync()
				hud()
				show()
			end } }, sub = use[k] })
		end
		table.insert(items, { "red", msg })
		form({ title = "Emergency circuits", small = true, items = items, close = function()
			save()
			if at("c4_pow") and #S.power > 0 then
				go("c4_cam")
				if not powered("cctv") then
					toast("The cameras at reception need power to be any use")
				end
			end
		end })
	end
	show()
end)

function Story.bay() -- somebody is standing in the rain
	E.place("Ruth", -8.9, 0, -9.4, math.pi)
	E.show("Ruth", true)
	Story.outside = true
end
local function toFive()
	Story.busy = true
	Snd.play("Sting")
	wait(0.2)
	waitingFor, P.hide = nil, nil
	UI.hide(nil)
	go("c5_last")
	P.x, P.z = spread(-3, -2.6)
	P.yaw = 0
	Story.busy = false
	say({
		{ D, "The power is back. Nobody touched the panel." }, { D, "And she is on the table again, with the sheet drawn up. As if she had never left." },
		{ D, "It is still 04:45. I can finish this. One more examination, and then I write it down." },
	})
end

-- ---------- casebook ----------
local function site(k)
	return T.EXAM.external.sites[k] or T.EXAM.internal.sites[k] or T.EXAM.final.sites[k]
end
local function art(k)
	local a = site(k).art
	return if S.f.changed and (a == "face" or a == "wrists") then a .. "_b" else a
end
function Story.book(tab)
	if not Story.started or Story.busy or E.frozen or Story.waiting or X.past then
		return
	end
	tab = tab or "ev"
	Snd.play("Paper")
	local show
	local back = { "btns", { { text = "Back to casebook", press = function()
		show()
	end } } }
	function show()
		local tabs = {}
		for _, t in { { "ev", "Evidence" }, { "ph", "Photographs" }, { "doc", "Documents" }, { "map", "Map" } } do
			table.insert(tabs, { text = t[2], on = tab == t[1], press = function()
				tab = t[1]
				show()
			end })
		end
		local items = { { "dim", clock() .. ". " .. ROOMS[STEPS[S.step].room].name .. ": " .. STEPS[S.step].text }, { "btns", tabs } }
		if tab == "ev" then
			for _, e in S.ev do
				table.insert(items, { "h", EV[e][1] })
				table.insert(items, { "p", EV[e][2] })
				table.insert(items, { "dim", EV[e][3] })
			end
			if #S.ev == 0 then
				table.insert(items, { "p", "Nothing recorded yet. Findings you sign for are kept here." })
			end
		elseif tab == "ph" then
			for i = 1, #S.order, 3 do
				local row = { "two" }
				for j = i, i + 2 do
					local k = S.order[j]
					table.insert(row, if k then { { "img", art(k) }, { "btns", { { text = site(k).name .. ", " .. clock(S.photos[k]), press = function()
						panel({ title = site(k).name, items = {
							{ "img", art(k) },
							{ "dim", "Taken " .. clock(S.photos[k]) .. ". " .. (if S.f.changed and (k == "face" or k == "wrists") then "This is not the picture you took." else "") }, back,
						} })
					end } } } } else {})
				end
				table.insert(items, row)
			end
			if #S.order == 0 then
				table.insert(items, { "p", "No photographs yet." })
			end
		elseif tab == "doc" then
			local b = {}
			for _, k in S.docs do
				table.insert(b, { text = DOC[k][1], press = function()
					panel({ title = DOC[k][1], items = { { "paper", DOC[k][2] }, back } })
				end })
			end
			table.insert(items, if #b > 0 then { "btns", b, wide = true } else { "p", "No documents yet." })
			if #Story.meta.tags > 0 then
				local names = {}
				for _, i in Story.meta.tags do
					if T.NAMES[i] then
						table.insert(names, T.NAMES[i].name .. ", " .. T.NAMES[i].age)
					end
				end
				table.insert(items, { "h", "Name tags, Tallow Road Home: " .. #names .. " of " .. #T.NAMES })
				table.insert(items, { "p", table.concat(names, "\n") })
			end
			table.insert(items, { "h", "Pages only a Mercer would find: " .. #Story.meta.finds .. " of " .. #T.ROLE_ORDER })
			for _, k in Story.meta.finds do
				if T.FINDS[k] and not hasDoc(T.FINDS[k]) then
					table.insert(items, { "btns", { { text = DOC[T.FINDS[k]][1] .. ", found by " .. T.ROLES[k].name, press = function()
						panel({ title = DOC[T.FINDS[k]][1], items = { { "paper", DOC[T.FINDS[k]][2] }, back } })
					end } }, wide = true })
				end
			end
		else
			local others = {}
			for _, m in Family.here() do
				local c = T.ROLES[m.role].color
				table.insert(others, { x = m.x, z = m.z, color = rgb(c[1], c[2], c[3]) })
			end
			X.maps(items, others)
			table.insert(items, { "dim", "You are the white arrow. " .. (if Net.on then "The others are the coloured dots. " else "") .. "The current objective is in the red room. Locked doors are red." })
		end
		panel({ title = "Casebook", items = items })
	end
	show()
end

-- ---------- settings ----------
function Story.settings(ingame)
	local function show()
		local function range(k, text, a, b)
			return { "slider", text, get = function()
				return (CFG[k] - a) / (b - a)
			end, set = function(v)
				CFG[k] = a + v * (b - a)
			end }
		end
		local function check(k, text)
			return { "btns", { { text = text .. (if CFG[k] then ": on" else ": off"), on = CFG[k], press = function()
				CFG[k] = not CFG[k]
				E.quality()
				show()
			end } }, wide = true }
		end
		local items = {
			range("sens", "Look sensitivity", 0.3, 2.5), range("vol", "Volume", 0, 1), range("bright", "Brightness", 0.4, 2.4),
			check("calm", "Reduce flashing, shaking and sudden sights"), check("low", "Low graphics, for slower devices"), check("guide", "Show the way to the next objective"),
			if Net.on then { "dim", "What pursues you all was chosen by the one who opened this shift." } else { "field", "What pursues you", (function()
				local b = { { text = "Nothing", on = CFG.story, press = function()
					CFG.story = true
					show()
				end } }
				for i, d in DIFF do
					table.insert(b, { text = d.name, on = not CFG.story and diff() == d, press = function()
						CFG.story, CFG.diff = false, i
						show()
					end })
				end
				return b
			end)() },
			{ "h", me().name .. ", " .. string.lower(me().label) .. ": " .. string.lower(me().power) },
			{ "p", table.concat(me().does, "\n") },
			{ "h", "Controls" },
			{ "p", if UI.touch then "Left thumb walks, right thumb looks. Buttons are on the right. Hold keeps a shut door shut, Throw throws what you are carrying." else "W A S D  walk, hold Shift to run, which is loud\nMouse or arrow keys  look\nE or click  use what is under the dot, or come out of hiding\nF  torch, once you have it\nC  crouch, slow and quiet\nQ  your ability\nJ or Tab  casebook, M  map\nR  throw what you are carrying\nV  hold a shut door shut, or let go of it\nP  pause" .. (if Net.on then "\nT, or 1 to 6  say something to the others\nG  point at what you are looking at" else "") },
		}
		if ingame then
			table.insert(items, { "btns", { { text = if Net.on then "Save, and leave the others" else "Save and return to title", press = function()
				hidePanel()
				save(true)
				Story.toTitle()
			end } } })
		end
		panel({ title = if ingame then (if Net.on then "The others keep going" else "Paused") else "Settings and controls", small = true, items = items, x = if ingame then "Resume" else "Close" })
	end
	show()
end

-- ---------- endings ----------
function ending(k, v, told) -- told: somebody else signed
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
	Story.busy, E.frozen = true, true
	UI.playing(false)
	Story.meta.ends[if k == "official" then k else k .. "." .. v] = true
	X.atEnd(k)
	save(true)
	local text = if k == "official" then T.END.official else T.END[k][v]
	E.show("Ward", false)
	E.show("Hand", false)
	if k == "official" then
		E.show("gurR", true)
		E.show("gurBody", true)
		E.show("Bennett", true)
		ROOMS.R.red, ROOMS.R.power = 0, 0.6
		E.lookFrom({ -9.2, 1.62, -4.7 }, { -11.3, 1, -6.1 }, nil, 60)
		Snd.play("Bell")
	elseif k == "truth" then
		for _, r in ROOMS do
			r.red, r.power, r.flick = 0, 1, 0
		end
		E.show("body", false)
		E.show("flat", true)
		E.place("WardK", 4.2, 0, -4.6, 0.2)
		E.show("WardK", true)
		E.setLamp(1.25)
		Snd.loop("Dread", 0)
		E.lookFrom({ -5.2, 1.75, -3.2 }, { -2.5, 0.8, -5.2 }, nil, 60)
	else
		E.show("body", false)
		ROOMS.A.power = 0.2
		E.setLamp(0.6)
		E.lookFrom({ -3.55, 1.06, -5 }, { -3.05, 2.45, -5 }, Vector3.new(-1, 0, 0), 74)
		-- both of them lean over the table
		E.place("Ward", -3.3, 0, -5.8, 0, 0.3)
		E.show("Ward", true)
		E.place("Daniel", -3.3, 0, -4.2, math.pi, 0.3)
		E.show("Daniel", true)
		view.fill = 0.3
		Snd.play("Sting")
		task.spawn(function()
			for i = 6, 1, -1 do
				Snd.play("Heart", nil, i / 6)
				wait(1.1)
			end
		end)
	end
	wait(5.5)
	local found = 0
	for _, e in T.ENDS do
		found += if Story.meta.ends[e.key] then 1 else 0
	end
	local left = (if k == "truth" and v == "full" then "You found the fullest ending. " else "") .. "Endings found: " .. found .. " of " .. #T.ENDS .. "."
	local function out(after)
		return function(silent)
			if not Story.afterEnding then
				return
			end
			Story.afterEnding = nil
			UI.hideCard()
			view.cf, view.fill = nil, 0
			E.place("Ward", -2.9, 0, -5.95, 0)
			E.place("Daniel", -2.9, 0, -4.1, math.pi)
			Story.busy, E.frozen = false, false
			sync()
			hud()
			after(silent)
		end
	end
	local last = if k == "truth" and has("out") and S.f.out ~= 2 then "\n\nAt reception the visitors’ book lies open. Beside R. Alder, in a clerk’s small neat hand, there is a time in the last column." else ""
	if k == "truth" and #Story.meta.finds >= #T.ROLE_ORDER then
		last ..= "\n\nThree pages are pinned to the back of the report: a note, a pencil rubbing, and a sheet folded very small. Under them, in the same neat hand: Thank you. All three of you."
	end
	last ..= Story.tonight()
	if #X.new > 0 then
		last ..= "\n\nMedals earned: " .. table.concat(X.new, ", ") .. "."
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
	UI.showCard(if k == "truth" and v ~= "full" then "A different road to the same page" else "", text[1], text[2] .. last .. "\n\n" .. left .. " Notes accepted: " .. S.good .. " of " .. S.asked .. ".", buttons)
	UI.card.BackgroundTransparency = 1
	UI.fade(UI.card, "BackgroundTransparency", 0.08, if CFG.fast then 0 else 1)
end

-- ---------- the morning after ----------
function Story.epilogue()
	P.x, P.z = spread(-3, -2.5)
	P.yaw, P.pitch = math.pi, 0
	go("c6_out")
	say({
		{ D, "Twenty to seven. The day staff come in at eight." }, { D, "The lights are steady. I can hear a clock." },
		{ D, "The bolts on the fire exit lifted when the power came back. I heard them go." },
	})
end
function finale(told)
	if not told then
		Net.send("finale", {})
	end
	while told and Story.busy do
		task.wait()
	end
	if UI.panelOpen then
		hidePanel()
	end
	Story.busy, E.frozen = true, true
	UI.playing(false)
	local n = #Story.meta.tags
	UI.showCard("", "The Last Examination", "Elias Ward gave his statement that afternoon, and his resignation with it.\n\nThe wells at Tallow Road were opened in the spring. Ruth Alder was buried under her own name, beside the eleven she had counted.\n\nThe night post at the county morgue was advertised twice. Daniel Mercer kept it." .. (if Net.on or Story.role ~= "father" or #Story.meta.finds > 1 then "\n\nNell Mercer went back to her lectures in the new year, and changed her course to pathology. Theo Mercer says he does not think about that night. He has not lost a race since." else "") .. "\n\nName tags found: " .. n .. " of " .. #T.NAMES .. "." .. (if n >= #T.NAMES then " You carried every one of them out with you." else ""), {
		{ text = "Return to title", main = true, press = function()
			UI.hideCard()
			local coop = Net.on
			Net.on = false -- the others may still be reading
			S.step, S.p = "c5_rep", { -3, -3.6, 0 } -- the report is still on the table, if you want to write it another way
			Story.onSave(S, true, coop)
			Story.busy = false
			Story.toTitle()
		end },
	})
	UI.card.BackgroundTransparency = 1
	UI.fade(UI.card, "BackgroundTransparency", 0, if CFG.fast then 0 else 2.5)
end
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
-- ---------- every shift is laid out a little differently ----------
do
	local MV = Layout.MOVES
	function X.pick(key, n) -- the same answer for everybody who shares the shift
		local h = (tonumber(S.seed) or 1) % 2147483647
		for i = 1, #key do
			h = (h * 31 + string.byte(key, i)) % 2147483647
		end
		for _ = 1, 3 do
			h = (h * 48271 + 11) % 2147483647
		end
		return h % n + 1
	end
	local function lay(name, s, lift)
		E.place(name, s[2], s[3] + (lift or 0), s[4], s[5])
		E.moveHot(name, s[1], { s[2] - 0.17, s[3] - 0.03, s[4] - 0.17 }, { s[2] + 0.17, s[3] + 0.24, s[4] + 0.17 })
	end
	function X.place() -- where the small things lie tonight
		for i, alts in MV.tags do
			lay("tag" .. i, alts[X.pick("tag" .. i, #alts)], 0.003)
		end
		for i, alts in MV.batt do
			lay("batt" .. i, alts[X.pick("batt" .. i, #alts)])
		end
		for i, alts in MV.throw do
			if not X.landed[i] then
				lay("throw" .. i, alts[X.pick("throw" .. i, #alts)])
			end
		end
	end
	function X.code() -- the four figures of the safe
		return 1000 + ((tonumber(S.seed) or 1) * 7919 + 4321) % 9000
	end
end

-- ---------- medals ----------
X.MEDALS = {
	{ "truth", "The whole truth", "Write the report she has waited for." },
	{ "clean", "Not once", "Finish a whole shift with something pursuing you, and nobody caught." },
	{ "tags", "Eleven names", "Find every name tag." },
	{ "pages", "Three pages", "Find the page that only the father, only the daughter and only the son can find." },
	{ "hard", "The long night", "Finish a whole shift on Hard." },
	{ "three", "All three of you", "Finish a shift as a family of three." },
	{ "free", "Nobody gets left", "Pull one of the others free." },
	{ "door", "Not through this door", "Hold a door shut until she gives up." },
	{ "throw", "Over there", "Throw something, and send her after the noise." },
	{ "past", "November 1958", "See what happened to Ruth Alder." },
	{ "notes", "Nothing left out", "Reach the truth with every note accepted." },
	{ "ends", "Every way it could end", "See all of the endings." },
}
X.new = {} -- the ones earned since the shift began
function X.medal(k)
	local m = Story.meta.medals
	if m[k] then
		return
	end
	for _, d in X.MEDALS do
		if d[1] == k then
			m[k] = true
			table.insert(X.new, d[2])
			task.delay(if CFG.fast then 0 else 1.5, toast, "Medal: " .. d[2], 6)
			if Story.started then
				save(true)
			end
		end
	end
end
function X.medals()
	local n = 0
	for _, d in X.MEDALS do
		n += if Story.meta.medals[d[1]] then 1 else 0
	end
	return n
end
function X.medalList(back)
	local items = { { "dim", X.medals() .. " of " .. #X.MEDALS .. ". They stay with you from one shift to the next." } }
	for _, d in X.MEDALS do
		local got = Story.meta.medals[d[1]]
		table.insert(items, { "h", if got then d[2] else "Not yet" })
		table.insert(items, { if got then "p" else "dim", d[3] })
	end
	UI.panel({ title = "Medals", small = true, x = "Back", close = back, items = items })
end
function X.kept() -- the ones that depend on what you have collected over many shifts
	if #Story.meta.tags >= #T.NAMES then
		X.medal("tags")
	end
	if #Story.meta.finds >= #T.ROLE_ORDER then
		X.medal("pages")
	end
end
function X.atEnd(k) -- as the last page is turned
	local found = 0
	for _, e in T.ENDS do
		found += if Story.meta.ends[e.key] then 1 else 0
	end
	local whole = not S.f.cut
	if k == "truth" then
		X.medal("truth")
		if S.asked > 0 and S.good >= S.asked and whole then
			X.medal("notes")
		end
	end
	if whole and not peaceful() then
		if S.ent == 0 then
			X.medal("clean")
		end
		if diff() == DIFF[3] then
			X.medal("hard")
		end
	end
	if Net.on and Net.party and #Net.party.members >= 3 then
		X.medal("three")
	end
	if found >= #T.ENDS then
		X.medal("ends")
	end
	X.kept()
end

-- ---------- outfits ----------
X.TAGS = { 0, 3, 6, 11 } -- how many name tags each one needs
X.BEAMS = { { "Warm torch", 0 }, { "Cold white torch", 2 }, { "Amber torch", 5 }, { "Green torch", 8 } }
function X.wardrobe(back)
	local role = if Net.party then Net.role() or CFG.role else CFG.role
	local list = require(script.Parent:WaitForChild("People")).OUTFITS[T.ROLES[role].body] or {}
	local have = #Story.meta.tags
	local function show()
		local a, b = {}, {}
		for i, o in list do
			local open = have >= X.TAGS[i]
			table.insert(a, { text = if open then o.name else o.name .. ": " .. X.TAGS[i] .. " name tags", on = CFG.jacket == i, off = not open, press = function()
				if open then
					CFG.jacket = i
					show()
				end
			end })
		end
		for i, o in X.BEAMS do
			local open = have >= o[2]
			table.insert(b, { text = if open then o[1] else o[1] .. ": " .. o[2] .. " name tags", on = CFG.beam == i, off = not open, press = function()
				if open then
					CFG.beam = i
					show()
				end
			end })
		end
		UI.panel({ title = "Outfits", small = true, x = "Back", close = back, items = {
			{ "dim", "You have found " .. have .. " of " .. #T.NAMES .. " name tags. Each one you find stays found, and opens more of these." },
			{ "field", T.ROLES[role].name .. " wears", a }, { "field", "The torch", b },
			{ "dim", "The others see what you chose. To dress somebody else, play as them." },
		} })
	end
	show()
end
function X.dressed() -- nothing you have not earned
	local have = #Story.meta.tags
	CFG.jacket = math.clamp(math.floor(tonumber(CFG.jacket) or 1), 1, 4)
	CFG.beam = math.clamp(math.floor(tonumber(CFG.beam) or 1), 1, 4)
	if have < X.TAGS[CFG.jacket] then
		CFG.jacket = 1
	end
	if have < X.BEAMS[CFG.beam][2] then
		CFG.beam = 1
	end
end

-- ---------- things to throw ----------
X.landed, X.flying = {}, {}
do
	local KIND = {
		bottle = { "an empty bottle", "the bottle", "Brown glass. “Formalin, 40%.” Empty for years.", true },
		tin = { "an empty tin", "the tin", "A tin with no label. Something has eaten the bottom of it away.", false },
		jar = { "a specimen jar", "the jar", "A specimen jar, empty. The label has only a year on it. 1958.", true },
		mug = { "an enamel mug", "the mug", "An enamel mug. Chipped at the rim. Somebody’s initials are scratched under it: T.P.", false },
	}
	local kinds = Layout.MOVES.kinds
	for i, kind in kinds do
		hot("throw" .. i, function()
			if S.f["tk" .. i] or X.landed[i] then
				return nil
			end
			return if ch() == 4 and not peaceful() then (if X.carry then "Your hands are full" else "Pick up " .. KIND[kind][2]) else "Look at " .. KIND[kind][2]
		end, function()
			if not (ch() == 4 and not peaceful()) then
				return think(KIND[kind][3])
			end
			if S.f["tk" .. i] or X.carry then
				return
			end
			S.f["tk" .. i] = true
			X.carry = i
			sync()
			toast("You have " .. KIND[kind][1] .. ". " .. (if UI.touch then "Throw" else "R") .. " throws it. She goes to the noise.", 6)
		end)
	end
	local function blocked(x, z, low)
		for _, b in Layout.WALLS do
			if x > b[1] - 0.04 and x < b[3] + 0.04 and z > b[2] - 0.04 and z < b[4] + 0.04 then
				return true
			end
		end
		for _, d in doors do
			if d.open < 0.6 and x > d.box[1] - 0.04 and x < d.box[3] + 0.04 and z > d.box[2] - 0.04 and z < d.box[4] + 0.04 then
				return true
			end
		end
		return low and E.hitSolid(x, z, 0.04)
	end
	-- everybody works out the same flight, a sixtieth of a second at a time
	function X.fly(i, x, y, z, vx, vy, vz, mine, name)
		local kind = KIND[kinds[i]]
		local flight = {}
		X.flying[i], X.landed[i] = flight, nil
		E.show("throw" .. i, true)
		task.spawn(function()
			local acc, t, spin = 0, 0, 0
			while t < 4 do
				acc += task.wait()
				local down = false
				while acc >= 1 / 60 and not down do
					acc -= 1 / 60
					t += 1 / 60
					spin += 0.21
					local nx, nz = x + vx / 60, z + vz / 60
					vy -= 9.8 / 60
					local floor = E.floorAt(x, z)
					if blocked(nx, nz, y - floor < 1) then -- it strikes something and drops
						vx, vz = -vx * 0.18, -vz * 0.18
					else
						x, z = nx, nz
					end
					y += vy / 60
					if y > floor + 2.45 and vy > 0 then
						vy = -vy * 0.3
					end
					if y <= E.floorAt(x, z) + 0.05 then
						y, down = E.floorAt(x, z) + 0.04, true
					end
				end
				if X.flying[i] ~= flight then
					return
				end
				E.place("throw" .. i, x, y, z, spin, spin * 0.7, 0.4)
				if down then
					break
				end
			end
			X.flying[i] = nil
			local at = { x = x, z = z }
			Snd.play("Metal", at, 1.3, if kind[4] then 1.9 else 1.15)
			Snd.play("Bang", at, 0.45, 1.7)
			if kind[4] then -- glass does not get thrown twice
				E.show("throw" .. i, false)
			else
				X.landed[i] = true
				E.place("throw" .. i, x, y, z, spin, 1.5708)
			end
			if not Story.started then
				return
			end
			if not mine and name and dist(x, z, P.x, P.z) < 14 then
				pin(x, z, name .. " threw something", rgb(214, 208, 190), 4)
			end
			if G.on and (not Net.on or Net.isHost()) then
				lure(x, z)
			end
			if mine and G.on then
				toast("She heard that. Now be somewhere else.", 4)
				X.medal("throw")
			end
		end)
	end
	function Story.throw()
		local i = X.carry
		if not i or not Story.started or E.frozen or Story.busy or P.hide or X.past then
			return
		end
		X.carry = nil
		local cp = math.cos(P.pitch)
		local dx, dy, dz = -math.sin(P.yaw) * cp, math.sin(P.pitch), -math.cos(P.yaw) * cp
		local d = { i = i, x = P.x + dx * 0.3, y = P.eye + P.floor - 0.12, z = P.z + dz * 0.3, vx = dx * 8.5, vy = dy * 8.5 + 1.8, vz = dz * 8.5 }
		Net.send("throw", d)
		Snd.play("Paper", nil, 0.8, 0.7)
		X.fly(i, d.x, d.y, d.z, d.vx, d.vy, d.vz, true)
	end
	function X.thrown(d, name) -- one of the others threw something
		local ok = type(d.i) == "number" and kinds[d.i] ~= nil
		for _, k in { "x", "y", "z", "vx", "vy", "vz" } do
			ok = ok and type(d[k]) == "number" and d[k] == d[k] and math.abs(d[k]) < 80
		end
		if ok and not X.flying[d.i] then
			S.f["tk" .. d.i] = true
			X.fly(d.i, d.x, d.y, d.z, math.clamp(d.vx, -12, 12), math.clamp(d.vy, -12, 12), math.clamp(d.vz, -12, 12), false, name)
		end
	end
	function X.things() -- for sync: which of them are still lying about
		for i in kinds do
			E.show("throw" .. i, (not S.f["tk" .. i]) or X.flying[i] ~= nil or X.landed[i] == true)
		end
		for i, f in { "b2", "b3", "b4" } do
			E.show("batt" .. i, not S.f[f])
		end
	end
	function X.carrying()
		return if X.carry then KIND[kinds[X.carry]][2] else nil
	end
end

-- ---------- holding a door shut ----------
function X.strength()
	return if me().power == "Strong" then 10 else 7
end
function X.letGo(torn)
	if X.chain then
		X.dropChain()
	end
	if not X.lean then
		return
	end
	X.lean = nil
	P.rooted, P.tried = false, false
	if torn then
		X.leanCool = E.now + 20
		Snd.play("Bang", nil, 1.2)
		Story.tFear = 1
		toast("The door is torn out of your hands.", 5)
	end
end
function Story.lean() -- V: put your weight against the nearest shut door, or let go of it
	if X.lean then
		return X.letGo()
	end
	if not Story.started or E.frozen or Story.busy or P.hide or X.past or X.chain then
		return
	end
	if not (ch() == 4 and not peaceful()) then
		return toast("There is nothing to keep out.", 2.5)
	end
	if E.now < (X.leanCool or 0) then
		return toast("Your arms are shaking. Not yet.", 2.5)
	end
	local best, far
	for id, d in doors do
		local l = dist(d.x, d.z, P.x, P.z)
		if id ~= "X" and d.kind ~= "lift" and d.open < 0.15 and d.want == 0 and l < 1.3 and (not far or l < far) then
			best, far = d, l
		end
	end
	if not best then
		return toast("Stand at a shut door to hold it.", 2.5)
	end
	X.lean = best.id
	X.grip = math.min(X.grip or X.strength(), X.strength())
	P.rooted, P.tried, P.quiet, X.free = true, true, false, false
	Snd.play("Door", best, 0.5)
	if not S.f.leant then
		S.f.leant = true
		toast("You put your weight against the door. A step lets go.", 5)
	end
end
-- whoever holds on to something stands right at it, and the others see the hands touch it
function X.stepUp(dt, x, z)
	local k = 1 - math.exp(-dt * 6)
	local nx, nz = P.x + (x - P.x) * k, P.z + (z - P.z) * k
	if not E.hitSolid(nx, P.z, 0.24) then
		P.x = nx
	end
	if not E.hitSolid(P.x, nz, 0.24) then
		P.z = nz
	end
end
function X.toDoor(dt, d)
	local n, mine = 1, 1 -- side by side, if somebody else holds it too
	for id, m in Family.mates do
		if m.door == d.id and os.clock() - m.at < 6 then
			n += 1
			if id < Net.me then
				mine += 1
			end
		end
	end
	local off = (mine - (n + 1) / 2) * 0.46
	if d.box[3] - d.box[1] > d.box[4] - d.box[2] then
		X.stepUp(dt, d.x + off, d.z + (if P.z > d.z then 0.62 else -0.62))
	else
		X.stepUp(dt, d.x + (if P.x > d.x then 0.62 else -0.62), d.z + off)
	end
end
function X.leaning(dt)
	local full = X.strength()
	if not X.lean then
		X.grip = math.min(full, (X.grip or full) + dt * 0.7)
		return
	end
	local d = doors[X.lean]
	X.free = X.free or not P.tried
	if (P.tried and X.free) or d.want ~= 0 or dist(d.x, d.z, P.x, P.z) > 1.5 or P.hide or ch() ~= 4 or Story.busy then
		return X.letGo()
	end
	X.toDoor(dt, d)
	if G.on and G.mode == "push" and G.door == X.lean then
		X.grip -= dt / math.max(1, X.holders(X.lean)) -- two hold twice as long
		Story.tFear = math.max(Story.tFear, 0.85)
		if X.grip <= 0 then
			X.grip = 0
			X.letGo(true)
		end
	end
end
function X.gaveUp(id, told)
	if not told then
		Net.send("fx", { n = "gaveup", d = id })
	end
	if X.lean == id then
		toast("It stops. Bare feet, going away.", 5)
		X.medal("door")
	end
end
function X.canLean() -- whether there is a door here worth holding
	if X.lean or not (ch() == 4 and not peaceful()) or P.hide or X.past or X.chain then
		return false
	end
	for id, d in doors do
		if id ~= "X" and d.kind ~= "lift" and d.open < 0.15 and d.want == 0 and dist(d.x, d.z, P.x, P.z) < 1.3 then
			return true
		end
	end
	return false
end

-- ---------- looking through somebody else's eyes while she holds you ----------
function X.watch()
	local h, list = P.hide, {}
	if h and h.held and not Story.busy then
		for _, m in Family.here() do
			if not m.held and not (m.hide and m.hide ~= "held") then
				table.insert(list, m)
			end
		end
	end
	if #list == 0 then
		if X.eyes then
			X.eyes, Family.eyes = nil, nil
			if view.cf == X.eyeAt then
				view.cf, view.fov = nil, nil
			end
		end
		return
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	local m = list[1]
	for _, q in list do
		if q.id == X.eyes then
			m = q
		end
	end
	if X.eyes ~= m.id then
		X.eyes, Family.eyes = m.id, m.id
		toast("You see what " .. m.name .. " sees." .. (if #list > 1 then (if UI.touch then " Use: the other one." else " E: the other one.") else ""), 5)
	end
	X.others = #list
	local eye = (T.ROLES[m.role].eye * (if m.quiet then 0.66 else 1) + E.floorAt(m.x, m.z)) * Layout.SCALE
	X.eyeAt = CFrame.new(m.x * Layout.SCALE, eye, m.z * Layout.SCALE) * CFrame.fromOrientation(m.pitch, m.yaw, 0)
	view.cf, view.fov = X.eyeAt, 68
end
function X.nextEyes()
	local list = {}
	for _, m in Family.here() do
		if not m.held and not (m.hide and m.hide ~= "held") then
			table.insert(list, m.id)
		end
	end
	table.sort(list)
	local i = table.find(list, X.eyes) or 0
	if #list > 1 then
		X.eyes = list[i % #list + 1]
		Family.eyes = X.eyes
		Snd.play("Tick")
	end
end

-- ---------- under the floor: the boiler room and the old archive ----------
do
	local LOW = Layout.LOW
	hot("cellar", function()
		return if S.f.cellar then nil elseif at("c4_find") and S.f.key then "Unlock the cellar door" else "Cellar door"
	end, function()
		if not (at("c4_find") and S.f.key) then
			Snd.play("Locked", { x = 9, z = 6.4 })
			return toast(if ch() == 4 then "Locked. An old iron lock, and no key on your ring that fits it yet." else "Locked. “Cellar: boiler room and archive.” The paint over the keyhole has never been broken.")
		end
		if not (has("statement") or has("ledger")) then
			return think("The iron key fits. Not yet: his desk first, or the evidence room. I want to know what I am going down there to find.")
		end
		Snd.play("Metal", { x = 9, z = 6.4 })
		S.f.cellar = true
		doors.S.locked = nil
		doors.S.want = 1
		wait(0.7)
		go("c4b_boiler")
		say({
			{ D, "Stairs. Brick, and a smell of coal and wet paper." },
			{ D, "“Voss kept the Home’s papers in the old archive, past the boiler he lit that evening.”" },
			{ D, "There is a light on down there. The generator is not feeding it." },
		})
	end)
	hot("firebox", function()
		return if S.f.fire then nil elseif ch() == 4 and past("c4_find") then "Open the fire door" else "Look at the fire door"
	end, function()
		if not (ch() == 4 and past("c4_find")) then
			return think("Whittle and Sons, 1931. The fire door is rusted to its frame.")
		end
		Snd.play("Metal", { x = 10.8, z = 14.7 })
		S.f.fire = true
		sync()
		wait(0.8)
		say({
			{ D, "Cold ash, to the depth of my hand. Nobody has cleaned this out since it was last lit." },
			{ D, "The clasp of a handbag. Seven small buttons. And the half of a bus ticket that did not burn." },
			{ D, "Tallow Road to County General. The fourteenth of November. She bought a return." },
		})
		gain("ticket")
		openDoc("bus", function()
			if at("c4b_boiler") then
				go("c4b_shutter")
			end
		end)
	end)
	hot("blog", function()
		return "Read the day book"
	end, function()
		openDoc("boilerlog", function()
			if not S.f.blog then
				S.f.blog = true
				say({ { D, "He lit it himself at a quarter past nine, and sent the stoker home." }, { D, "And somebody else has been down here since. L.C. Lowell Crane. October 1989, the month he went missing." } }, nil, true)
			end
		end)
	end)
	look("gauge", "Look at the gauge", function()
		return { D, if past("c4b_past") then "The needle is climbing. Nobody has lit this boiler since 1958." else "The needle rests on its pin. Somebody has wiped the glass clean with a thumb, not long ago." }
	end)
	look("barrow", "Look in the barrow", function()
		return { D, "Clinker and ash, wheeled this far and never tipped. Whoever was told to empty the boiler stopped halfway." }
	end)
	look("shelves", "Look along the shelves", function()
		return { D, "Case files, 1931 to 1960, a box for every quarter. The last quarter of 1958 is a gap the width of my hand." }
	end)
	look("typew", "Look at the typewriter", function()
		return { D, if past("c4b_past") then "“I, Ruth Alder, clerk to the County.” I know how the rest of it goes now." else "There is a sheet still in the roller. “I, Ruth Alder, clerk to the County,” and nothing after it." }
	end)
	hot("poker", function()
		return when(ch() == 4 and past("c4_find") and not S.f.iron, "Take the long fire iron")
	end, function()
		S.f.iron = true
		Snd.play("Metal", { x = 9.3, z = 17.3 }, 0.8)
		sync()
		toast("A fire iron, as long as your leg")
	end)

	-- the shutter. It stays up while somebody holds the chain, or once it is latched from inside, or wedged
	local function fixed()
		return S.f.latched or S.f.wedged
	end
	function X.dropChain()
		if X.chain then
			X.chain = nil
			P.rooted, P.tried = false, false
		end
	end
	hot("chain", function()
		if fixed() or not (ch() == 4 and past("c4_find")) then
			return nil
		end
		return if X.chain then "Let go of the chain" else "Haul on the chain"
	end, function()
		if X.chain then
			return X.dropChain()
		end
		if fixed() then
			return
		end
		Snd.play("Metal", { x = 6.6, z = 13.7 }, 1, 0.8)
		if S.f.iron then -- alone, or not: the fire iron through the chain wheel holds it
			S.f.wedged = true
			sync()
			wait(0.9)
			say({ { D, "Up. And the fire iron through the spokes of the chain wheel, before it can run back." }, { D, "It holds. It will not hold for ever." } })
			if at("c4b_shutter") then
				go("c4b_safe")
			end
			return
		end
		X.chain = true
		P.rooted, P.tried, P.quiet, X.free = true, true, false, false
		local others = #Family.here() > 0
		if not S.f.hauled then
			S.f.hauled = true
			toast(if others then "It stays up while you hold it. Somebody has to go under and throw the latch inside." else "It runs back the moment you let go. Something long and iron through the wheel would hold it.", 8)
		end
	end)
	look("shutter", "Look at the shutter", function()
		return { D, if doors.V.open > 0.5 then "It hangs over the doorway like a blade. I do not like walking under it." else "Steel slats, down to the floor. “COUNTY RECORDS”, stencilled, and painted over." }
	end)
	hot("lever", function()
		return when(ch() == 4 and past("c4_find") and not fixed(), "Throw the latch")
	end, function()
		Snd.play("Locked", { x = 6.3, z = 15.7 })
		Snd.play("Metal", { x = 6.5, z = 14.7 }, 0.7)
		S.f.latched = true
		sync()
		toast("The shutter is latched open")
		if at("c4b_shutter") then
			go("c4b_safe")
		end
	end)

	-- the safe: four wheels, and a number that is written where only the camera sees it
	local function digits(n)
		local s = string.format("%04d", n)
		return string.sub(s, 1, 1) .. " " .. string.sub(s, 2, 2) .. " " .. string.sub(s, 3, 3) .. " " .. string.sub(s, 4, 4)
	end
	X.digits = digits
	function X.atSafe() -- whether one of the living is standing in front of it
		local function close(x, z)
			return E.roomAt(x, z) == "V" and dist(x, z, 3.0, 16.3) < 2.2
		end
		if close(P.x, P.z) and not tv then
			return true
		end
		for _, m in Family.here() do
			if close(m.x, m.z) then
				return true
			end
		end
		return false
	end
	function X.written() -- she only writes while somebody stands at the door. Alone, she writes for the camera
		if not at("c4b_safe") then
			return false
		end
		return #Family.here() == 0 or X.atSafe() or (X.safeT or 0) > 150
	end
	function X.camV(dt) -- while somebody watches the archive camera
		local q = tv and tv.list[tv.i]
		if not (q and q.k == "V") then
			return
		end
		local on = X.written()
		E.show("safeNum", on, true)
		local text = if S.f.safe then "The safe stands open." elseif not at("c4b_safe") then "Shelving, and the door of a safe." elseif on then "Four figures on the safe door, in something pale. They were not there a moment ago: " .. digits(X.code()) else "The safe. Its door is bare. Nobody is standing at it."
		if UI.camNote.Text ~= text then
			UI.camNote.Text = text
			if on and not S.f.safe then
				Story.tFear = math.max(Story.tFear, 0.5)
				Snd.play("Breath", nil, 0.4)
				if not X.know then
					X.know = true
					toast("You have the number: " .. digits(X.code()), 6)
					if Net.on then
						setCam(tv.i) -- with a button to pass it on
						UI.camNote.Text = text
						return
					end
				end
			end
		end
	end
	function Story.tellNumber() -- "four, seven, one, nine": only that you know it is sent. They all have the same safe
		if X.know and Net.on and at("c4b_safe") then
			Net.send("fx", { n = "number" })
			UI.caption(me().name, "The number on the safe is " .. digits(X.code()) .. ".", 5, hex(Story.role))
		end
	end
	function X.told(name, role)
		if at("c4b_safe") then
			X.know = true
			UI.caption(name, "The number on the safe is " .. digits(X.code()) .. ".", 7, hex(role))
		end
	end
	hot("safe", function()
		return if S.f.safe then nil elseif ch() == 4 and past("c4b_shutter") then "Try the safe" else "Look at the safe"
	end, function()
		if not (ch() == 4 and past("c4b_shutter")) then
			return think("A safe by Marrow and Pike, taller than I am. Four brass wheels and a handle.")
		end
		local d, msg = { 0, 0, 0, 0 }, ""
		local show
		local function try()
			local n = d[1] * 1000 + d[2] * 100 + d[3] * 10 + d[4]
			if n ~= X.code() then
				msg = "The handle does not move. The clank of it goes up the stairs."
				Snd.play("Locked", { x = 3, z = 16.9 })
				Snd.play("Metal", { x = 3, z = 16.9 }, 1.2, 0.8)
				if G.on then
					if not Net.on or Net.isHost() then
						lure(3.4, 15.6)
					else
						Net.send("fx", { n = "clank" })
					end
				end
				return show()
			end
			hidePanel()
			Snd.play("Metal", { x = 3, z = 16.9 }, 1.2, 0.6)
			S.f.safe = true
			sync()
			wait(1)
			say({
				{ D, "A second set of certificates. The same eleven names. Arsenic, eleven times, typed on the same machine and never signed." },
				{ D, "A chemist’s report. And a letter, stamped, addressed to the State Board of Health." },
				{ D, "She never posted it. She was on her way to post it." },
			})
			gain("certs")
			for _, k in { "chemist", "state" } do
				if not hasDoc(k) then
					table.insert(S.docs, k)
				end
			end
			openDoc("state", function()
				go("c4b_past")
				X.startPast()
			end)
		end
		function show()
			local wheels = {}
			for i = 1, 4 do
				table.insert(wheels, { text = tostring(d[i]), press = function()
					d[i] = (d[i] + 1) % 10
					msg = ""
					Snd.play("Tick")
					show()
				end })
			end
			local items = { { "dim", if X.know then "The number from the camera: " .. digits(X.code()) else "Four brass wheels. Press one to turn it." }, { "btns", wheels }, { "btns", { { text = "Try the handle", main = true, press = try } } }, { "red", msg } }
			if not X.know then
				S.f.tried = true
				table.insert(items, { "dim", if S.f.blog then "“He wrote it where nobody standing in that room could read it. The camera can.” The cameras are at reception, and they need power." else "There are ten thousand numbers. Somebody will have written this one down." })
			end
			form({ title = "The records safe", small = true, x = "Step back", items = items })
		end
		show()
	end)

	local flames, blaze
	function X.burn() -- the fire is never still
		if not E.shown("fire") or (P.room ~= "U" and P.room ~= "V") then
			return
		end
		if not flames then
			flames = {}
			for _, p in E.things.fire.inst:GetChildren() do
				if p.Name == "Flame" then
					table.insert(flames, { p, p.Size, p.CFrame })
				elseif p.Name == "Fire" then
					blaze = p:FindFirstChildOfClass("PointLight")
				end
			end
		end
		local a = if CFG.calm then 0.2 else 0.6
		for i, f in flames do
			local n = 1 + math.noise(E.now * 2.6, i * 7.3) * a
			f[1].Size = Vector3.new(f[2].X, f[2].Y * n, f[2].Z)
			f[1].CFrame = f[3] * CFrame.new(0, f[2].Y * (n - 1) / 2, 0)
		end
		if blaze then
			blaze.Brightness = 2.6 + math.noise(E.now * 3.1, 0.5) * a * 2
		end
	end

	function X.below() -- for sync: how the cellar stands
		local down = past("c4_find")
		E.show("fireShut", not S.f.fire)
		E.show("fireOpen", S.f.fire == true)
		E.show("fire", past("c4b_past"))
		E.show("iron", not S.f.iron)
		E.show("ironW", S.f.wedged == true)
		E.show("safeShut", not S.f.safe)
		E.show("safeOpen", S.f.safe == true)
		E.show("safeNum", false, true)
		doors.S.locked = if S.f.cellar then nil else "Locked. “Cellar: boiler room and archive.”"
		if not S.f.cellar then
			doors.S.want = 0
		end
		for _, id in { "S", "U", "V" } do
			local r = ROOMS[id]
			r.red, r.dead = 0, nil
			r.power, r.flick = if down then 0.62 else 0, if down then 0.3 else 0
			if ch() == 6 then
				r.power, r.flick = 0, 0
			end
		end
		for _, id in { "T", "N", "F" } do
			local r = ROOMS[id]
			r.red, r.dead, r.power, r.flick = 0, nil, 0, 0
		end
		if ch() == 6 then
			doors.S.locked, doors.S.want = "Locked again. From the other side.", 0
		end
		E.show("bootOpen", Story.waiting == true)
		E.show("bootShut", not Story.waiting)
		if not X.past then
			E.show("glass58", false)
		end
		local num = E.things.safeNum
		local l = num and num.inst:FindFirstChild("Num", true)
		if l then
			l.Text = digits(X.code())
		end
	end
	function X.goal() -- where the marker points, while the story is down there
		if at("c4b_shutter") then
			return if S.f.iron or #Family.here() > 0 then "chain" else "poker"
		elseif at("c4b_safe") and not X.know then
			local by, watching = false, false
			for _, m in Family.here() do
				by = by or (m.room == "V" and dist(m.x, m.z, 3.0, 16.3) < 2.2)
				watching = watching or m.tv
			end
			return if by then "cctv" elseif watching then "safe" elseif S.f.blog or S.f.tried then "cctv" else "safe"
		end
		return nil
	end
	function X.cellarStep(dt) -- every frame, while the cellar matters
		if at("c4b_safe") then
			X.safeT = (X.safeT or 0) + dt
		else
			X.safeT = 0
		end
		X.burn()
		X.free = X.free or not P.tried
		if X.chain and ((P.tried and X.free) or P.hide or Story.busy or dist(P.x, P.z, 6.9, 13.72) > 1.6 or fixed()) then
			X.dropChain()
		end
		if X.chain then
			X.stepUp(dt, 7.31, 13.52)
		end
		-- everybody can see who holds the chain, so nobody needs to be told where the shutter is
		local v = doors.V
		if not X.past then
			local up = ch() >= 4 and (fixed() or X.chain ~= nil)
			for _, m in Family.here() do
				up = up or m.chain
			end
			if (v.want == 1) ~= up then
				v.want = if up then 1 else 0
				Snd.play("Metal", v, 1.1, if up then 0.85 else 0.7)
			end
		end
		-- it does not come down on anybody
		if v.want == 0 and v.open > 0.02 and v.open < 0.9 and math.abs(P.x - v.x) < 0.34 and P.z > v.box[2] - 0.2 and P.z < v.box[4] + 0.2 and P.room ~= "T" then
			P.x = v.x + (if P.x < v.x then -0.34 else 0.34)
		end
		if at("c4b_boiler") and S.f.fire then -- somebody else opened it
			go("c4b_shutter")
		elseif at("c4b_shutter") and fixed() then
			go("c4b_safe")
		end
		if at("c4b_up") and P.room == "U" and not X.lit then
			X.lit = true
			Story.tFear = 0.7
			UI.caption(me().name, "The boiler is alight. Nobody has put a match to it since 1958.", 6)
		end
		-- the first time down the stairs
		if P.room == "U" and not S.f.down and ch() == 4 then
			S.f.down = true
			if not X.past then
				task.spawn(say, { { D, "A boiler the size of a van. A coal bunker. And a steel shutter where a door should be." }, { D, "It is warm down here. It should not be warm." } })
			end
		end
	end
	function X.sub() -- the small line under the objective
		if at("c4b_boiler") then
			return (if S.f.fire then "" else "The fire door of the boiler. ") .. (if S.f.blog then "" else "A day book on the bench.")
		elseif at("c4b_shutter") then
			return if S.f.iron then "The chain beside the shutter, and the fire iron" elseif #Family.here() > 0 then "One holds the chain, another goes under and throws the latch" else "The chain will not stay up by itself. There are fire irons on the far wall"
		elseif at("c4b_safe") then
			if X.know then
				return "The number: " .. digits(X.code())
			elseif #Family.here() > 0 then
				return "One of you stands at the safe. Another watches the archive camera at reception"
			end
			return if S.f.blog or S.f.tried then "The number is written where only the camera sees it. The cameras are at reception" else "Four wheels. The number must be written somewhere"
		end
		return nil
	end
end

-- ---------- the map of the cellar ----------
function X.maps(items, others)
	local up, down = {}, {}
	for id, r in ROOMS do
		if r.past or id == "Y" then
			continue
		elseif r.low then
			down[id] = r
		else
			up[id] = r
		end
	end
	local function part(set)
		local o, mine = {}, false
		for id in set do
			mine = mine or id == P.room
		end
		for _, m in others do
			if set[E.roomAt(m.x, m.z)] then
				table.insert(o, m)
			end
		end
		return o, mine
	end
	local function ways(set)
		local d = {}
		for id, o in doors do
			if set[o.rA] or set[o.rB] then
				d[id] = o
			end
		end
		return d
	end
	local function floor(set, box, wide)
		local o, mine = part(set)
		table.insert(items, { "map", rooms = set, doors = ways(set), goal = STEPS[S.step].room, others = o, x = P.x, z = P.z, yaw = P.yaw, hide = not mine, box = box, wide = wide })
	end
	if not S.f.cellar then
		return floor(up)
	end
	for _, low in if down[P.room] then { true, false } else { false, true } do -- the floor you stand on comes first
		table.insert(items, { "h", if low then "The cellar" else "The ground floor" })
		if low then
			floor(down, { -0.4, 6.0, 14.8, 12.2 }, 0.62)
		else
			floor(up)
		end
	end
end

-- ---------- a new shift begins with empty hands ----------
function X.reset()
	X.carry, X.lean, X.chain, X.grip, X.leanCool, X.know, X.safeT, X.backT, X.lit = nil, nil, nil, nil, nil, nil, 0, 0, nil
	table.clear(X.landed)
	table.clear(X.flying)
	table.clear(X.new)
	X.eyes, Family.eyes = nil, nil
	P.rooted, P.tried = false, false
	Story.waiting = false
	X.leavePast()
end
X.DOORWAY = { Y = { 13.95, 0 }, S = { 9.0, 6.5 }, U = { 9.0, 11.55 }, V = { 6.5, 14.7 }, N = { -44, 33.2 }, F = { -58, 33 } }
-- ---------- November 1958, as Ruth Alder ----------
-- Everybody lives through it alone. The others wait in the archive until the last one is back
do
	local RUTH, VANE, VOSS = "Ruth Alder", "Mrs. Vane", "Dr. Voss"
	local function tell(lines, opts) -- nobody in the present hears any of this
		return say(lines, opts, true)
	end
	-- each moment: where the marker points, and what stands at the top of the screen
	local STAGE = {
		sit = { "vane", "Sit with Mrs. Vane", "The last bed, by the kitchen" },
		water = { "tap", "Fetch Mrs. Vane a glass of water", "The pump is in the kitchen" },
		bring = { "vane", "Bring Mrs. Vane her water", "" },
		desk = { "desk58", "Finish the filing", "The matron’s office, at the far end of the ward" },
		phone = { "phone58", "Answer the telephone", "" },
		book = { "book58", "Sign the visitors’ book", "On the counter" },
		pad = { "pad58", "Go to the file room first", "Along the corridor, on the right" },
		ledger = { "led58", "Hide the ledger", "Behind the boxes, where he will not look" },
		duct = { "duct58", "Hide", "The air duct, low on the wall" },
		out = { "book58", "Leave, the way you came in", "" },
		cold = { "K", "One door is open", "" },
	}
	local HOME = { vane = true, tap = true, mugs = true, notice58 = true, desk58 = true, phone58 = true }
	for i = 1, #Layout.MOVES.tags - 1 do
		HOME["bed" .. i] = true
	end
	local COUNTY = { book58 = true, pad58 = true, led58 = true, duct58 = true, clock58 = true, exit58 = true, r58 = true }
	X.STAGE = STAGE

	local function stage(k)
		if X.past then
			X.past.stage = k
			X.past.t = 0
			hud()
			Snd.play("Tick")
		end
	end
	local function now(k)
		return X.past ~= nil and X.past.stage == k
	end
	local function card(a, b, c, seconds)
		UI.showCard(a, b, c)
		UI.card.BackgroundTransparency = 0
		wait(seconds)
	end
	local function doorTo(id, open) -- at once, or with the time a door takes
		doors[id].want = if open then 1 else 0
	end
	local function doorNow(id, open)
		doors[id].want = if open then 1 else 0
		doors[id].open = if open then 0.99 else 0.01
	end

	-- ---------- the Tallow Road Home ----------
	hot("vane", function()
		return if now("sit") then "Sit with Mrs. Vane" elseif now("bring") then "Give her the water" elseif X.past then "Mrs. Vane" else nil
	end, function()
		if now("sit") then
			tell({
				{ VANE, "Is that the girl from the County? Sit down, dear. You make the place look untidy, standing." },
				{ RUTH, "It is only me, Mrs. Vane. I came about the filing." },
				{ VANE, "On a Sunday. We were eleven at breakfast in October. Somebody had to fetch another chair. Now I can hear the clock." },
				{ VANE, "Would you bring me some water? The doctor says that I must drink a great deal of it." },
			})
			stage("water")
		elseif now("bring") then
			E.show("glass58", true)
			tell({
				{ VANE, "It always tastes of pennies. I tell them, and they write it down." },
				{ VANE, "The doctor came in September, with his little bottles. He filled one at the pump, and he held it up to the window for a long time." },
				{ VANE, "“The finest water in the county,” he said. He would not stop for a cup of tea, though." },
				{ RUTH, "In September. You are sure that it was September?" },
				{ VANE, "The swallows were still here. Stay a while, dear. It is such a long evening." },
			})
			local n = tell({ { RUTH, "She has hold of my sleeve. There is a pile of certificates on the desk, and the last bus is at seven." } }, { "Stay with her", "There is filing to do" })
			tell({ { RUTH, if n == 1 then "I would like to be able to say that I stayed. I had filing." else "I told her that I would look in before I left. I had filing." } })
			stage("desk")
		else
			tell({ { RUTH, if X.past and X.past.stage == "water" then "She is folding the edge of the sheet, over and over, very neatly." else "She has closed her eyes. She is smiling a little." } })
		end
	end)
	for i, who in T.NAMES do
		if i < #T.NAMES then
			hot("bed" .. i, function()
				return if X.past then who.name else nil
			end, function()
				tell({ { RUTH, who.name .. ", " .. who.age .. ". The bed is made and the blanket is folded. The card on the rail says " .. who.date .. "." } })
			end)
		end
	end
	hot("tap", function()
		return if now("water") then "Pump a glass of water" elseif X.past then "Look at the pump" else nil
	end, function()
		if now("water") then
			Snd.play("Pump", { x = -40.4, z = 32.8 })
			wait(0.7)
			Snd.play("Water", { x = -40.4, z = 32.8 })
			wait(0.6)
			tell({ { RUTH, "It comes up clear, and very cold. I drink a glass of it myself, because I am thirsty." }, { RUTH, "Pennies. She is right." } })
			stage("bring")
		else
			tell({ { RUTH, "The pump draws from the well behind the wash house. It is the only one the Home has." } })
		end
	end)
	hot("mugs", function()
		return if X.past then "Look at the mugs" else nil
	end, function()
		tell({ { RUTH, "Eleven enamel mugs, with a name painted on each of them. Ten have dust in the bottom." } })
	end)
	hot("notice58", function()
		return if X.past then "Read the notice" else nil
	end, function()
		tell({ { "Notice", "The water of this Home was tested in August 1958 and PASSED. H. Voss, Medical Examiner." }, { RUTH, "He has signed it so hard that the nib went through the card." } })
	end)
	hot("desk58", function()
		return if now("desk") then "Do the filing" elseif X.past then "The matron’s desk" else nil
	end, function()
		if not now("desk") then
			return tell({ { RUTH, if now("phone") then "The telephone is ringing." else "Certificates for the County, and a typewriter with a sticking E. It can wait a minute." } })
		end
		Snd.play("Paper", { x = -60.7, z = 30.7 })
		tell({
			{ RUTH, "Influenza. Influenza. Influenza. I typed every one of these myself, and I did not ask." },
			{ RUTH, "There is another on the pile, signed and ready. Hester Vane, 90. Influenza. The ninth of November." },
			{ RUTH, "That is today." },
			{ RUTH, "She is in the next room. She has just asked me to stay." },
		})
		stage("phone")
		local mine = X.past
		task.spawn(function()
			while Story.started and X.past == mine and now("phone") do
				if not UI.talking then
					Snd.play("Phone", { x = -60.25, z = 30.5 })
				end
				task.wait(3.2)
			end
		end)
	end)
	hot("phone58", function()
		return if now("phone") then "Answer the telephone" elseif X.past then "The telephone" else nil
	end, function()
		if not now("phone") then
			return tell({ { RUTH, "The only telephone in the building. One turns the handle, and asks for the exchange." } })
		end
		X.past.stage = "told" -- it stops ringing
		tell({
			{ VOSS, "“Miss Alder. Matron told me that you were there. On a Sunday. How very thorough.”" },
			{ VOSS, "“I hear that you have been writing to chemists.”" },
			{ RUTH, "I sent them a pint of water, Doctor. That is all." },
			{ VOSS, "“Bring me what you have. The ledger too. Friday at three, at the County General. We will go through the files together, in the cold room, where they are kept. We do not want two versions of this, do we?”" },
			{ RUTH, "I put down the telephone. Then I sit down at the machine, and I type all eleven of them again, with the right word on each." },
		})
		task.spawn(X.toFriday)
	end)

	-- ---------- the County General ----------
	function X.toFriday()
		local mine = X.past
		if not mine then
			return
		end
		Story.busy = true
		card("Friday", "14 November 1958", "County General. Ten minutes past three in the afternoon.", 4)
		if X.past ~= mine then
			return
		end
		mine.part, mine.stage, mine.t = 2, "book", 0
		E.only = COUNTY
		for id in doors do
			doorNow(id, id == "R" or id == "E")
		end
		P.x, P.z, P.yaw, P.pitch = -8.75, -2.15, 0, -0.08
		P.room = "R"
		sync()
		hud()
		UI.hideCard()
		Story.busy = false
		tell({ { RUTH, "There was a queue out of the door at the post office. The letter is still in my bag. I will post it on the way home." } })
	end
	hot("book58", function()
		return if now("book") then "Sign the visitors’ book" elseif X.past and X.past.part == 2 then "The visitors’ book" else nil
	end, function()
		if not now("book") then
			return tell({ { RUTH, "“R. Alder, 15:10.” The column beside it is empty. I will fill it in when I go." } })
		end
		Snd.play("Paper")
		tell({
			{ RUTH, "“R. Alder, 15:10.” The last name above mine is from Tuesday." },
			{ RUTH, "There is another column, for the time you leave. I always forget to fill it in." },
			{ RUTH, "A card, propped against the bell. “Cold room, end of the passage. H.V.”" },
			{ RUTH, "I am ten minutes late already. He can wait for another five. I want to see the file room." },
		})
		stage("pad")
	end)
	hot("pad58", function()
		return if now("pad") then "Read what is on his letter pad" elseif X.past then "His letter pad" else nil
	end, function()
		if not now("pad") then
			return tell({ { RUTH, "He presses hard when he lies." } })
		end
		Snd.play("Paper")
		tell({
			{ RUTH, "His letter pad, left lying open. To the trustees of the Home." },
			{ RUTH, "“I can sign for twelve as easily as for eleven. I shall want the straps.”" },
			{ RUTH, "But there were eleven. I counted them. I counted them twice." },
			{ RUTH, "Oh." },
			{ RUTH, "I pick up his own pencil, and under his name I write: He presses hard when he lies." },
		})
		stage("ledger")
	end)
	hot("led58", function()
		return if now("ledger") then "Push the ledger behind the boxes" elseif X.past then "Look at the boxes" else nil
	end, function()
		if not now("ledger") then
			return tell({ { RUTH, "The County’s dead, in boxes, by the year. Mr. Pell dusts them on Saturdays." } })
		end
		Snd.play("Paper", { x = -7, z = 2.6 }, 1.3)
		X.past.hid = true
		sync()
		tell({
			{ RUTH, "Not in my bag. My bag is the first place he will look." },
			{ RUTH, "Behind the boxes. Mr. Pell dusts here on Saturdays. He will see it, if he looks." },
		})
		Snd.play("Door", { x = -10.5, z = -1.3 })
		wait(0.5)
		tell({ { VOSS, "“She has signed the book. Try the file room. And have them bring down the big table.”" } })
		Story.tFear = 1
		stage("duct")
	end)
	hot("duct58", function()
		return if now("duct") then "Get into the air duct" elseif X.past then "The air duct" else nil
	end, function()
		if not now("duct") then
			return tell({ { RUTH, "An air duct, with the grille hanging by one screw. A child might get in there. I am not much larger." } })
		end
		local mine = X.past
		mine.stage, Story.busy = "inside", true
		Snd.play("Metal", { x = -7, z = 1.5 }, 0.5)
		P.hide = { id = "duct", eye = { -7.0, 0.42, 1.42 }, yaw = math.pi, turn = 0.3 }
		P.yaw, P.pitch, P.quiet = math.pi, 0, false
		UI.hide("under")
		for i = 0, 5 do -- somebody walks the length of the room, stops, and walks back
			wait(0.62)
			Snd.play("Step", { x = -5.5 + math.sin(i * 0.6) * 0.8, z = 1.6 + i * 0.7 }, 1.1, 0.86)
			Story.tFear = 0.9
		end
		wait(0.9)
		if X.past ~= mine then
			return
		end
		tell({
			{ VOSS, "“Not here. Then she is in the passage. There is only the one way out of this building.”" },
			{ RUTH, "I have a pencil in my sleeve, and the back of a form. I write very small." },
			{ RUTH, "I fold it up, and I push it into the seam. Somebody will find it. Somebody small." },
		})
		for i = 0, 3 do
			wait(0.55)
			Snd.play("Step", { x = -5.5, z = 1.8 - i * 0.9 }, 0.9 - i * 0.2, 0.86)
		end
		wait(0.6)
		if X.past ~= mine then
			return
		end
		P.hide = nil
		UI.hide(nil)
		P.x, P.z, P.yaw = -7.0, 1.95, -2.2
		P.room = E.roomAt(P.x, P.z)
		Story.busy = false
		stage("out")
		tell({ { RUTH, "I count to a hundred. It is quiet. I should like to go home now." } })
	end)
	hot("clock58", function()
		return if X.past then "Look at the clock" else nil
	end, function()
		tell({ { RUTH, "Twenty-seven minutes to four. I have been in here for longer than I thought." } })
	end)
	hot("exit58", function()
		return if X.past then "Try the door" else nil
	end, function()
		Snd.play("Locked", { x = 13.8, z = 0 })
		tell({ { RUTH, "The bar is chained." } })
	end)
	hot("r58", function()
		return if now("cold") then "Try the door" else nil
	end, function()
		Snd.play("Locked", { x = -10.5, z = -1.3 })
		tell({ { RUTH, "Locked, from the other side. It was open when I came in." } })
	end)
	-- the way out has been shut, and one door has been opened
	local function shutIn(mine)
		mine.stage, Story.busy = "caught", true
		doorTo("R", false)
		Snd.play("Door", { x = -10.5, z = -1.3 })
		wait(0.5)
		Snd.play("Locked", { x = -10.5, z = -1.3 })
		mine.dim = true
		sync()
		Snd.play("Switch")
		wait(0.8)
		doorTo("K", true)
		Snd.play("Door", { x = 4.7, z = -1.3 })
		wait(0.7)
		if X.past ~= mine then
			return
		end
		Story.busy = false
		tell({ { VOSS, "“There you are, Miss Alder. You are late. Do come in, out of the draught.”" } })
		if X.past == mine then
			stage("cold")
		end
	end
	local function coldRoom(mine)
		mine.stage, Story.busy = "end", true
		doorTo("K", false)
		Snd.play("Door", { x = 4.7, z = -1.3 })
		wait(0.7)
		Snd.play("Bang", { x = 4.7, z = -1.3 })
		Snd.play("Locked", { x = 4.7, z = -1.3 })
		Story.tFear = 1
		wait(0.6)
		if X.past ~= mine then
			return
		end
		tell({
			{ VOSS, "“The files are at the back, Miss Alder. Do take your time.”" },
			{ RUTH, "That was the bolt. It is on the outside. I never noticed that it is on the outside." },
			{ RUTH, "There are no files in here." },
			{ RUTH, "Through the glass I can see the clock in the passage. It says 3:33." },
			{ RUTH, "I signed the book. Somebody will look at the book." },
		})
		if X.past ~= mine then
			return
		end
		Story.busy = true
		mine.dark = true
		sync()
		Snd.play("PowerDown")
		wait(1.2)
		card("", "", "The visitors’ book for 14 November 1958 says that R. Alder came in at ten minutes past three.\n\nNobody ever wrote down when she left.", 6)
		if X.past == mine then
			X.endPast()
		end
	end

	-- ---------- there and back ----------
	function X.startPast()
		if X.past or X.going then
			return
		end
		X.going = true
		local tries = 0
		while Story.started and (Story.busy or UI.talking) and tries < 3600 do
			tries += 1
			task.wait()
		end
		X.going = false
		if not Story.started or not at("c4b_past") or X.past or S.f["back" .. Story.role] then
			return
		end
		if tv then
			Story.closeCams(true)
		end
		if UI.panelOpen then
			hidePanel()
		end
		X.letGo()
		P.hide = nil
		UI.hide(nil)
		Story.busy, E.frozen = true, true
		-- everything as it stands now, to come back to
		local mine = { part = 1, stage = "sit", t = 0, doors = {}, light = P.light }
		for id, d in doors do
			mine.doors[id] = d.want
		end
		Snd.play("Sting")
		Snd.play("PowerDown", nil, 0.6)
		card("", "", if Net.on and #Family.here(true) > 0 then "The letter is in your hand. The light goes brown, and then you cannot hear the others." else "The letter is in your hand. The light goes brown, and somebody else is holding it.", 4)
		if not Story.started then
			return
		end
		if Story.meta.medals.past then -- not everybody wants to go twice
			UI.hideCard()
			Story.busy = false
			local n = say({ { D, "I know this. I have been here before, and I know how it ends." } }, { "Live through it again", "Let it pass" }, true)
			if not Story.started then
				return
			end
			if n == 2 then
				X.past = mine
				return X.endPast()
			end
			Story.busy = true
		end
		X.past = mine
		Family.alone = true
		P.light, P.quiet, P.tall = false, false, 1.56
		view.old = true
		E.only = HOME
		P.x, P.z, P.yaw, P.pitch = -56.6, 33.2, -math.pi / 2, 0
		P.room = "T"
		G.on = false
		sync()
		card("The Tallow Road Home for the Aged", "9 November 1958", "A Sunday. You are Ruth Alder, 26, records clerk to the County.", 4.5)
		if X.past ~= mine then
			return
		end
		E.show("glass58", false)
		hud()
		UI.hideCard()
		Story.busy, E.frozen = false, false
		tell({ { RUTH, "Eleven beds. I have come about the filing." } })
	end
	-- cut: somebody else has already moved on
	function X.endPast(cut)
		local mine = X.past
		if not mine then
			return
		end
		X.past = nil
		E.only, view.old, Family.alone = nil, false, false
		P.hide = nil
		UI.hide(nil)
		for id, w in mine.doors do
			doors[id].want, doors[id].open = w, if w == 1 then 0.99 else 0.01
		end
		P.tall = me().eye
		P.x, P.z = spread(3, 16.15)
		P.yaw, P.pitch, P.light = math.pi, -0.1, mine.light
		P.room, P.floor = E.roomAt(P.x, P.z), E.floorAt(P.x, P.z)
		S.f["back" .. Story.role] = true
		X.backT = 0
		sync()
		hud()
		UI.hideCard()
		Story.busy, E.frozen = false, UI.panelOpen
		if cut then
			return toast("The light comes back, and so do you.", 5)
		end
		X.medal("past")
		say({
			{ D, "The floor of the archive. My hands are blue with cold." },
			{ D, "She hid the ledger, and she signed the book, and she went in because it was the only door that was open." },
			{ D, "She did the filing. All of it. It is in this safe." },
		})
	end
	function X.leavePast() -- back to the title from the middle of it
		if X.past then
			X.past = nil
			UI.hideCard()
		end
		X.going = false
		E.only, view.old, Family.alone = nil, false, false
	end
	function X.pastStep(dt) -- every frame, as long as the story stands there
		local mine = X.past
		if mine then
			mine.t += dt
			-- Mrs. Vane blinks, and once she has had her water she sleeps
			local v = E.things.Vane
			if v and v.lids then
				local awake = mine.stage == "sit" or mine.stage == "water" or mine.stage == "bring"
				v.blink = (v.blink or 3) - dt
				if v.blink < -0.14 then
					v.blink = 2 + math.random() * 4
				end
				for _, l in v.lids do
					l.Transparency = if awake and v.blink > 0 then 1 else 0
				end
			end
			if not at("c4b_past") then -- the others are waiting no longer
				if not Story.busy and not UI.talking then
					X.endPast(true)
				end
			elseif Story.busy or UI.talking then
				return
			elseif mine.stage == "out" and P.room == "C" then
				task.spawn(shutIn, mine)
			elseif mine.stage == "cold" and P.room == "K" and P.z < -2.3 then
				task.spawn(coldRoom, mine)
			end
			return
		end
		if not at("c4b_past") or X.going or not S.f["back" .. Story.role] then
			return
		end
		local missing = {}
		for _, m in Family.here(true) do
			if not S.f["back" .. m.role] then
				table.insert(missing, m.name)
			end
		end
		X.backT = (X.backT or 0) + dt
		waitingFor = if #missing > 0 then table.concat(missing, " and ") .. ", who is still in 1958" else nil
		if (#missing == 0 or X.backT > 240) and not UI.talking and (not Net.on or Net.isHost()) then
			waitingFor = nil
			go("c4b_up")
		end
	end
	function X.pastSync() -- how the world looks from there
		local mine = X.past
		for id, r in ROOMS do
			r.red, r.dead, r.haunt = 0, nil, nil
			r.power, r.flick = if r.past then 1 elseif mine.part == 2 and not r.low then 0.95 else 0, 0
		end
		if mine.part == 2 then
			if mine.dim then -- one room is lit
				for id, r in ROOMS do
					if not r.past and id ~= "K" then
						r.power = if id == "C" then 0.3 else 0.1
					end
				end
				ROOMS.C.flick = 0.4
			end
			if mine.dark then
				ROOMS.K.power = 0.06
			end
		end
		for _, n in { "Bennett", "Ward", "WardK", "Daniel", "Ruth", "gurR", "gurBody", "gurFlat", "body", "flat", "Hand" } do
			E.show(n, false)
		end
		for i = 1, #T.NAMES do
			E.show("tag" .. i, false)
		end
		for i in Layout.MOVES.batt do
			E.show("batt" .. i, false)
		end
		for i in Layout.MOVES.throw do
			E.show("throw" .. i, false)
		end
		for _, b in { "61", "74", "89" } do -- not yet
			E.show("box" .. b, false)
		end
		E.show("box58", mine.hid == true)
		E.setLamp(if mine.part == 2 and not mine.dim then 0.9 else 0)
		for _, n in { "labM", "offM", "scanM", "light1", "light2", "cctv0", "cctv1", "genL" } do
			screen(n, OFF, false)
		end
		Snd.loop("Hum", 0)
		Snd.loop("Generator", 0)
		Snd.loop("Dread", if mine.part == 1 then 0.12 elseif mine.dim then 0.9 else 0.35)
	end
	function X.pastHud()
		local q = STAGE[X.past.stage]
		UI.room.Text = if X.past.part == 1 then "Tallow Road Home" else "County General"
		UI.goal.Text, UI.sub.Text = if q then q[2] else "", if q then q[3] else ""
		UI.time.Text = if X.past.part == 1 then "Nov 9" else "15:" .. (if X.past.stage == "cold" or X.past.stage == "end" then "33" else "10")
		UI.batt.Visible = false
	end
end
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
	local found, truth = 0, false
	for _, e in T.ENDS do
		if Story.meta.ends[e.key] then
			found += 1
			truth = truth or string.sub(e.key, 1, 5) == "truth"
		end
	end
	local specs = {}
	if saved then
		table.insert(specs, { text = "Continue, " .. CH[chapterOf(saved.step)][2], main = true, press = function()
			Story.begin(saved)
		end })
	end
	table.insert(specs, { text = "Play together, up to 3 players", press = function()
		if Net.start() then
			Story.lobby()
		else
			toast("Playing together needs the Coop script in ServerScriptService.", 5)
		end
	end })
	table.insert(specs, #specs, { text = "New shift", main = not saved, press = function()
		if saved and saved.step ~= "c1_ppe" then
			return UI.panel({ title = "Start again?", small = true, x = "Keep my save", close = back, items = { { "p", "This replaces your saved shift." }, { "btns", { { text = "Start a new shift", main = true, press = newShift } } } } })
		end
		newShift()
	end })
	if found > 0 then
		local function chapters()
			local b = {}
			for _, c in T.CH_ORDER do
				if c == "c1" or (Starts[c] and (c ~= "c6" or truth)) then
					table.insert(b, { text = CH[c][1] .. ": " .. CH[c][2], press = function()
						UI.hidePanel()
						if c == "c1" then
							Story.begin()
						else
							local s = copy(Starts[c])
							s.seed, s.f.cut = 0, true -- laid out anew, and not a whole shift
							Story.begin(s, true)
						end
					end })
				end
			end
			UI.panel({ title = "Chapters", small = true, x = "Back", close = back, items = {
				{ "dim", "Begin again from the start of a chapter. Name tags you have found stay found. This replaces your saved shift." }, whoRow(chapters)[1], { "btns", b, wide = true },
			} })
		end
		table.insert(specs, { text = "Chapters", half = true, press = chapters })
		table.insert(specs, { text = "Endings, " .. found .. " of " .. #T.ENDS, half = true, press = function()
			local items = {}
			for _, e in T.ENDS do
				local got = Story.meta.ends[e.key]
				table.insert(items, { "h", if got then e.title else "Not found yet" })
				table.insert(items, { if got then "p" else "dim", if got then e.how else e.hint })
			end
			table.insert(items, { "h", "Name tags" })
			table.insert(items, { "p", #Story.meta.tags .. " of " .. #T.NAMES .. " found. They lie about the building, one for each resident of the Tallow Road Home." })
			table.insert(items, { "h", "The pages" })
			table.insert(items, { "p", #Story.meta.finds .. " of " .. #T.ROLE_ORDER .. " found. The father, the daughter and the son can each find one that the other two cannot." })
			UI.panel({ title = "Endings", small = true, x = "Back", close = back, items = items })
		end })
	end
	table.insert(specs, { text = "Medals, " .. X.medals() .. " of " .. #X.MEDALS, half = true, press = function()
		X.medalList(back)
	end })
	table.insert(specs, { text = "Outfits", half = true, press = function()
		X.wardrobe(back)
	end })
	table.insert(specs, { text = "Settings", half = true, press = function()
		Story.settings(false)
	end })
	UI.showTitle(specs)
end

-- ---------- every frame ----------
local aim
local hudT, beatT = 0, 0
function Story.use()
	if UI.talking then
		return UI.next()
	end
	if Story.started and not E.frozen and not Story.busy and P.hide then
		if P.hide.held then
			return X.nextEyes()
		end
		return unhide()
	end
	if Story.started and not E.frozen and not Story.busy and aim then
		Snd.play("Tick")
		task.spawn(aim.act)
	end
end
function Story.torch()
	if Story.started and S.torch and not P.hide and not X.past then
		P.light = not P.light
		Snd.play("Tick")
	end
end
function Story.crouch()
	if P.hide then
		return
	end
	P.quiet = not P.quiet
	toast(if P.quiet then "Crouching" else "Standing", 1)
end

local function strange() -- odd noises somewhere nearby
	local a = math.random() * 6.28
	local p = { x = P.x + math.cos(a) * 7, z = P.z + math.sin(a) * 7 }
	local n = math.random(4)
	if n == 1 then
		Snd.play("Metal", p, 0.6)
	elseif n == 2 then
		Snd.play("Door", p)
	elseif n == 3 then
		for i = 0, 3 do
			task.delay(i * 0.56, Snd.play, "BareStep", { x = p.x + i * 0.6, z = p.z })
		end
	else
		Snd.play("Breath", p, 0.6)
	end
end
local function uneasy() -- something small goes wrong in the room you are in
	local n = math.random(3)
	if n == 1 then -- a door you left shut drifts open
		local best, bd
		for _, d in doors do
			local l = dist(d.x, d.z, P.x, P.z)
			if d.open < 0.1 and not d.locked and l > 2.2 and l < 9 and (not bd or l < bd) then
				best, bd = d, l
			end
		end
		if best then
			best.want = 1
			Snd.play("Door", best, 0.7, 0.7)
		end
	elseif n == 2 and not CFG.calm then -- the lights overhead give out for a moment
		local r = ROOMS[P.room]
		local was = r.flick
		r.flick = 1
		task.delay(1.3, function()
			r.flick = was
		end)
		Snd.play("Switch", nil, 0.4)
	else
		Snd.play("Water", { x = 9.6, z = -5.7 }, 0.8)
	end
end

-- the way to the next objective
local GOAL = {
	c1_ppe = "gown", c1_bell = "bennett", c1_book = "book", c1_ward = "ward", c1_prep = "table", c1_exam = "table", c1_phone = "phone", c2_ward = "ward", c2_exam = "films", c2_spec = "tray", c2_log = "fridge",
	c2_slide = "stain", c2_micro = "micro", c2_back = "ward", c2_cold = "d6", c3_lab = "labpc", c3_files = "E", c3_pat = "etab", c3_staff = "cabinet", c3_cctv = "cctv", c3_ward = "ward", c4_exit = "exit", c4_fuse = "fuse",
	c4_gen = "gen", c4_pow = "pow", c4_cam = "cctv", c4_draw = "d9", c4_locker = "lockerW", c4b_boiler = "firebox", c4b_shutter = "chain", c4b_safe = "safe", c4b_up = "table", c5_last = "table", c5_board = "desk", c5_bell = "book", c5_rep = "table", c6_out = "exit", c6_yard = "bennettY", c6_gate = "gate",
}
local function doorway(r)
	if X.DOORWAY[r] then
		return X.DOORWAY[r][1], X.DOORWAY[r][2]
	end
	return ROOMS[r].door, if ROOMS[r].south then 1.3 else -1.3
end
local function guide()
	if not CFG.guide or E.frozen or Story.busy or P.hide or tv or UI.talking or UI.panelOpen then
		return UI.marker()
	end
	local id = GOAL[S.step]
	if at("c2_cold") and S.f.d6 then
		id = "klog"
	elseif at("c4_find") then
		id = if not has("statement") then "drawerO" elseif not has("ledger") then "E" else "cellar"
	end
	id = X.goal() or id
	if X.past then
		id = X.STAGE[X.past.stage] and X.STAGE[X.past.stage][1]
	elseif Story.waiting then
		id = "wdoor"
	end
	local h, r = id and Layout.HOTS[id], id and ROOMS[id]
	local room, x, y, z
	if h then
		room, x, y, z = h.room, (h.min[1] + h.max[1]) / 2, (h.min[2] + h.max[2]) / 2, (h.min[3] + h.max[3]) / 2
	elseif r then
		room, x, y, z = id, (r.x[1] + r.x[2]) / 2, 1.2, (r.z[1] + r.z[2]) / 2
	else
		return UI.marker()
	end
	if room ~= P.room then -- by way of the doors
		local a, b, same = X.rooms(P.room), X.rooms(room), 0
		while a[same + 1] and a[same + 1] == b[same + 1] do
			same += 1
		end
		x, z = doorway(if a[same + 1] then a[#a] else b[same + 1]) -- out of this room, or on into the next
		y = 1.15 + E.floorAt(x, z)
	end
	local far = dist(x, z, P.x, P.z)
	if far < 1.2 and room == P.room then
		return UI.marker()
	end
	local sx, sy = E.project(x, y, z)
	UI.marker(clamp(sx, 0.04, 0.96), clamp(sy, 0.14, 0.86), math.floor(far + 0.5) .. " m")
end

-- she stands behind the glass of the laboratory door, once, and is gone when you reach it
local function behindGlass(dt)
	local d = doors.L
	if not Story.peek then
		if at("c3_lab") and not S.f.glass and P.room == "C" and d.open < 0.05 and d.want == 0 and dist(P.x, P.z, 1.5, 1.3) < 6.5 then
			Story.peek, Story.peekSeen = 0, 0
			E.place("Ruth", 1.5, 0, 1.95, math.pi)
			E.show("Ruth", true)
		end
		return
	end
	Story.peek += dt
	local sx, sy, depth = E.project(1.5, 1.5, 1.3)
	if depth > 0 and math.abs(sx - 0.5) < 0.15 and math.abs(sy - 0.5) < 0.3 then
		Story.peekSeen += dt
		Story.tFear = math.max(Story.tFear, 0.55)
	end
	if dist(P.x, P.z, 1.5, 1.3) < 1.15 or d.want > 0 or Story.peekSeen > 1.5 or Story.peek > 40 or not at("c3_lab") then
		E.show("Ruth", false)
		if Story.peekSeen > 0.3 then
			Snd.play("Breath", { x = 1.5, z = 1.8 }, 0.5)
			if not CFG.calm then
				ROOMS.L.flick = 1
				task.delay(0.6, sync)
			end
		end
		Story.peek, S.f.glass = nil, true
	end
end

function Story.update(dt)
	E.now += dt
	Story.tFear = math.max(0, Story.tFear - dt * 0.35)
	local want = 0
	if Story.started then
		P.boost = if me().power == "Fast runner" and E.now < power.on then 1.35 else 1
		heldOn(dt)
		X.watch()
		X.leaning(dt)
		X.cellarStep(dt)
		X.pastStep(dt)
		if tv then
			X.camV(dt)
		end
		E.movePlayer(if Story.busy then 0 else dt)
		E.moveDoors(dt)
		ghost(dt)
		Story.nearby(dt)
		if not E.frozen and not Story.busy then
			S.min += dt / 40
			if ch() == 4 and past("c4_pow") and not past("c4_find") and not powered("cold") and not S.f.spoiled then
				S.warm += dt
				if S.warm > 300 then
					S.f.spoiled = true
					toast("The specimens are spoiled", 5)
				end
			end
			if P.light and S.torch then
				S.batt = math.max(0, S.batt - dt * diff().drain * me().drain)
			end
			behindGlass(dt)
			if at("c4b_up") then
				if gathered(dt) then
					task.spawn(toFive)
				end
			elseif not at("c4b_past") then
				waitingFor = nil
			end
			if Story.outside and (dist(P.x, P.z, -8.9, -7.4) < 1.9 or not at("c5_bell")) then -- nobody in the bay after all
				Story.outside, S.f.win = nil, true
				E.show("Ruth", false)
			end
			if ch() >= 2 and ch() < 4 and math.random() < dt / 38 then
				strange()
			end
			if (ch() == 3 or ch() == 5) and math.random() < dt / 70 then
				uneasy()
			end
			if at("c5_bell") and P.room == "R" and not S.f.b5 then
				S.f.b5 = true
				Net.send("fx", { n = "bay" })
				Story.bay()
				task.spawn(say, { { D, "Nobody at the shutter. No car in the bay." }, { D, "There is a woman standing out there in the rain, with her back to the window." }, { D, "And the visitors’ book is open on the counter. I closed it." } })
			end
		end
		local text
		aim = nil
		if not (E.frozen or Story.busy) then
			if P.hide then
				text = if HIDES[P.hide.id] then "Come out" else nil
			else
				aim, text = E.pick()
			end
		end
		guide()
		drawPins()
		local free = not (E.frozen or Story.busy)
		local hold = free and X.canLean()
		if UI.touch then
			UI.prompt.Text = if text then text elseif hold then "Hold keeps this door shut" else ""
		else
			local more = if hold then "[V]  Hold it shut" elseif free and X.carry and not aim and not P.hide and not X.past then "[R]  Throw " .. X.carrying() else nil
			UI.prompt.Text = (if text then "[E]  " .. text else "") .. (if text and more then "     " else "") .. (more or "")
		end
		UI.dot.BackgroundTransparency = if aim then 0 else 0.5
		UI.dot.Size = if aim then UDim2.fromOffset(9, 9) else UDim2.fromOffset(4, 4)
		hudT -= dt
		if hudT < 0 then
			hudT = 0.4
			hud()
			familyList()
		end
		if tv then
			UI.camTime.Text = tv.time or (clock() .. string.format(":%02d", math.floor(E.now % 60)))
		end
		if P.light and S.torch and not tv then
			want = if S.batt > 0 then 1.15 * clamp(0.45 + S.batt / 40) else 0.28
			if Story.tFear > 0.55 and not CFG.calm and math.sin(E.now * 47) * math.sin(E.now * 13) > 0.55 then
				want *= 0.25
			end
		end
		local r = me()
		if X.past then
			UI.power(nil)
		else
			UI.power(r.ability, 1 - math.max(0, power.ready - E.now) / r.cool, E.now < power.on)
		end
		if E.fear > 0.35 then
			beatT -= dt
			if beatT < 0 then
				beatT = 1.25 - E.fear * 0.6
				Snd.play("Heart", nil, E.fear)
			end
		end
	else
		-- the title looks slowly over the autopsy room
		local a = E.now * 0.05
		local v = workspace.CurrentCamera.ViewportSize
		local tall = v.X < v.Y
		E.lookFrom({ -1 + math.sin(a) * 0.25, 1.62, if tall then -2 else -2.75 + math.cos(a) * 0.1 }, if tall then { -2.9, 1.05, -5.4 } else { -4.1, 1.2, -5.4 }, nil, 64)
	end
	E.fear = E.lerp(E.fear, Story.tFear, 1 - math.exp(-dt * 4))
	UI.setFear(E.fear)
	E.drawView(dt, want)
	Family.draw(dt, Story.started and S.torch and not Story.busy and not X.past)
	exchange(dt)
end

-- pictures on the light box and the scan monitor
for name, picture in { light1 = "ribs", light2 = "heart", scanM = "ribs" } do
	local t = E.things[name]
	local g = t and t.inst:FindFirstChildWhichIsA("SurfaceGui")
	if g then
		task.spawn(pcall, Pictures.draw, g, picture)
	end
end

return Story
