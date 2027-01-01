-- Chapters, puzzles, conversations, the pursuit, the casebook and the endings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local root = ReplicatedStorage:WaitForChild("LastExamination")
local T = require(root:WaitForChild("Text"))
local Layout = require(root:WaitForChild("Layout"))
local E = require(script.Parent:WaitForChild("Engine"))
local UI = require(script.Parent:WaitForChild("Interface"))
local Pictures = require(script.Parent:WaitForChild("Pictures"))

local EV, DOC, STEPS, CH, PWR = T.EV, T.DOC, T.STEPS, T.CH, T.PWR
local P, CFG, ROOMS, doors, Snd, view = E.P, E.CFG, E.ROOMS, E.doors, E.Snd, E.view
local wait, clamp, toast = E.wait, E.clamp, UI.toast
E.toast = toast

local Story = { started = false, busy = false, tFear = 0 }
-- kept from one shift to the next: the endings you have seen and the name tags you have found
Story.meta = { ends = {}, tags = {} }
function Story.setMeta(m)
	if type(m) == "table" then
		Story.meta = { ends = if type(m.ends) == "table" then m.ends else {}, tags = if type(m.tags) == "table" then m.tags else {} }
	end
end
local Starts = require(root:WaitForChild("Starts"))
local DIFF = {
	{ name = "Easy", hunt = 1.6, drift = 0.8, ear = 0.8, lose = 0.8, drain = 0.18 },
	{ name = "Normal", hunt = 1.95, drift = 0.95, ear = 1, lose = 1.2, drain = 0.28 },
	{ name = "Hard", hunt = 2.35, drift = 1.1, ear = 1.25, lose = 1.7, drain = 0.42 },
}
local function diff()
	return DIFF[math.clamp(math.floor(tonumber(CFG.diff) or 2), 1, 3)]
end
local S
local tv
local function fresh()
	return { step = "c1_ppe", f = {}, ev = {}, docs = {}, photos = {}, order = {}, rec = {}, good = 0, asked = 0, ent = 0, batt = 100, torch = false, warm = 0, power = {}, min = 1422, p = { 11, -3, 0 }, picked = {} }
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
local function ch()
	return tonumber(string.sub(S.step, 2, 2))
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
	S.p = { P.x, P.z, P.yaw }
	Story.onSave(S, now)
end
function Story.onSave() end -- replaced by the main script
local function gain(id)
	if has(id) then
		return
	end
	table.insert(S.ev, id)
	toast("Added to casebook: " .. EV[id][1])
	Snd.play("Paper")
end
local function sayTick()
	Snd.play("Tick", nil, 0.35)
end
local D, WD, BN = "Daniel", "Dr. Ward", "Officer Bennett"
local function say(lines, opts)
	E.frozen = true
	local n = UI.say(lines, opts, sayTick, CFG.fast)
	E.frozen = UI.panelOpen
	return n
end
local function panel(spec)
	E.frozen = true
	local close = spec.close
	spec.close = function()
		E.frozen = false
		if close then
			close()
		end
	end
	UI.panel(spec)
end
local function hidePanel()
	UI.hidePanel()
	E.frozen = false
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
end
Story.sync = sync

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
			goal = "Keep searching, or go to the autopsy room when you are ready"
		end
	end
	if ch() == 4 and past("c4_pow") and not powered("cold") then
		sub ..= (if sub ~= "" then "  " else "") .. (if S.f.spoiled then "Specimens spoiled" else "Specimens warming: " .. math.floor(S.warm / 300 * 100 + 0.5) .. "%")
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
local function go(step)
	local before = string.sub(S.step, 1, 2)
	S.step = step
	S.min = math.max(S.min, STEPS[step].min)
	if string.sub(step, 1, 2) ~= before then
		chapter(string.sub(step, 1, 2))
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
		panel({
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
				{ "dim", if all then "" else "Every area needs a photograph and an entry before you can sign." },
			},
		})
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
		panel({ title = "Intake check", items = items, x = "Not yet" })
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
		panel({ title = "Preliminary record, 24-117", items = items, x = "Not yet" })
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
		panel({ title = "Specimen collection", items = items, x = "Not yet" })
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
		panel({ title = "Preparing the slide", small = true, x = "Step back", items = {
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
		panel({ title = "Scar margin, H&E stain", x = "Step back", items = { { "two", { { "img", "slide", block = last, ref = function(f)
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
		panel({ title = "Results, 24-117", items = items, x = if final then false else "Step back" })
	end
	show()
end

local function glimpse()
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
		panel({ title = "Three closed cases", x = "Step back", items = {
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
		panel({ title = "Lay out the evidence", items = items, x = "Step back" })
	end
	show()
end

local ending
local function report()
	local r = {}
	local function show()
		local items = { { "dim", "Examiner of record: D. Mercer. You may write “undetermined” wherever the evidence stops. Notes accepted tonight: " .. S.good .. " of " .. S.asked .. "." } }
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
		panel({ title = "Final report, 24-117", items = items, x = "Not yet" })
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
	UI.camName.Text = "CAM " .. i .. "  " .. Layout.CAMS[q.k].name
	UI.camNote.Text = q.note or ""
	Snd.play("Tick")
	local b = {}
	for n, c in tv.list do
		table.insert(b, { text = c.b or Layout.CAMS[c.k].name, on = n == i, press = function()
			setCam(n)
		end })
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
function closeCams()
	local done = tv.done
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
local G = { on = false, x = 0, z = 0, path = {}, mode = "drift", step = 0, cool = 0, see = 0, lost = 0, ry = 0 }
Story.G = G
local function route(tx, tz)
	local a, b, p = E.roomAt(G.x, G.z), E.roomAt(tx, tz), {}
	if a ~= b then
		if a ~= "C" then
			table.insert(p, { ROOMS[a].door, if ROOMS[a].south then 1.9 else -1.9 })
			table.insert(p, { ROOMS[a].door, 0 })
		end
		if b ~= "C" then
			table.insert(p, { ROOMS[b].door, 0 })
			table.insert(p, { ROOMS[b].door, if ROOMS[b].south then 1.9 else -1.9 })
		end
	end
	table.insert(p, { tx, tz })
	return p
end
local function dist(ax, az, bx, bz)
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end
local function between(a, b)
	return a + math.random() * (b - a)
end
local unhide
local function caught(found)
	if Story.busy then
		return
	end
	Story.busy, E.frozen = true, true
	unhide(true)
	Snd.play("Sting")
	Snd.play("Bang")
	UI.card.BackgroundTransparency = 0
	UI.showCard("", "", if found then "She watched you go in. The door opens from the outside, and a hand closes around your wrist." else "A hand closes around your wrist. It is not cold.")
	S.ent += 1
	S.min += 7
	S.batt = math.max(12, S.batt - 12)
	wait(3.4)
	P.x, P.z, P.yaw = 11, -2.6, math.pi
	G.x, G.z, G.cool, G.mode, G.path = -12, 0, 12, "drift", {}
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
-- ---------- hiding places ----------
local HIDES = {
	hideH = { enter = "Hide in the empty locker", idle = "Empty locker", eye = { 13.52, 1.56, -3.1 }, yaw = math.pi / 2, turn = 0.5, kind = "slats", front = { 12.6, -3.1 }, sound = "Metal",
		note = "An empty locker, tall enough to stand in. The door shuts from the inside." },
	hideG = { enter = "Hide under the gurney", idle = "Look under the gurney", eye = { 6.9, 0.2, -2.1 }, yaw = 0, turn = 0.9, kind = "under", front = { 6.6, -3.3 }, sound = "Paper",
		note = "A bare steel shelf under the top, and under that, room for one person lying flat." },
	hideO = { enter = "Hide under the desk", idle = "Look under the desk", eye = { -11.6, 0.42, 5.25 }, yaw = 0, turn = 0.8, kind = "under", front = { -11.4, 3.9 }, sound = "Paper",
		note = "A kneehole, deep enough to sit in with your knees up. Somebody has scratched a row of short lines in the wood." },
	d6 = { enter = "Hide in drawer 6", eye = { 4.07, 1.22, -6.02 }, yaw = math.pi, turn = 0.35, kind = "slit", front = { 4.07, -5.0 }, sound = "Metal" },
}
local function hide(id)
	local h = HIDES[id]
	if ch() ~= 4 or CFG.story then
		return say({ { D, h.note } })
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
	if not h then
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
			return if ch() == 4 and not CFG.story then h.enter else h.idle
		end, function()
			hide(id)
		end)
	end
end

local function ghost(dt)
	if not (ch() == 4 and Story.started and not CFG.story and not Story.busy) then
		G.on = false
		return
	end
	if not G.on then
		G.on, G.x, G.z, G.path, G.cool, G.mode = true, if P.x > 0 then -12 else 12, 0, {}, 8, "drift"
	end
	if E.frozen and not tv then
		return
	end
	local D = diff()
	local d = dist(G.x, G.z, P.x, P.z)
	local near = P.room == E.roomAt(G.x, G.z)
	local hid = P.hide
	G.cool -= dt
	G.noise = math.max(0, (G.noise or 0) - dt)
	local ear = (if P.quiet then 1.6 elseif P.move > 1 then 11 else 6.5) * (if powered("hall") then 0.6 else 1) * (if near then 1 else 0.7) * D.ear
	if (P.move > 0 or G.noise > 0) and d < ear and G.cool < 0 and not tv and not hid then
		if G.mode ~= "hunt" then
			G.mode = "hunt"
			Snd.play("Breath", G)
			if not S.f.hunted then
				S.f.hunted = true
				toast("Something heard you. Stand still, or hide.", 6)
			end
		end
		G.path, G.lost = route(P.x, P.z), 0
	elseif hid and G.mode == "hunt" then
		-- the sound stopped: she goes to where it was. If she saw you go in, she does not stop there
		local f = HIDES[hid.id].front
		if hid.seen then
			if not hid.coming then
				hid.coming = true
				G.path = route(f[1], f[2])
			end
			if #G.path == 0 or dist(G.x, G.z, f[1], f[2]) < 0.4 then
				return task.spawn(caught, true)
			end
		else
			G.mode, G.wait = "search", between(2.6, 4.4)
			G.path = route(f[1], f[2])
		end
	elseif G.mode == "hunt" and P.still > 1.1 then
		G.lost += dt
		if G.lost > D.lose then
			G.mode, G.cool = "drift", 4
			G.path = route(if P.x > 0 then -11 else 11, 0)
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
		local r = ({ "C", "C", "C", "A", "K", "L", "H" })[math.random(7)]
		local q = ROOMS[r]
		if r == "C" then
			G.path = route(between(-12, 12), 0)
		else
			G.path = route(between(q.x[1] + 1.4, q.x[2] - 1.4), if q.south then between(2.4, 3.2) else between(-3.2, -2.4))
		end
	end
	-- she walks: each step is a short lurch, and her weight rocks from one foot to the other
	local t = G.path[1]
	local v = if G.mode == "hunt" then D.hunt elseif G.mode == "search" then D.drift * 1.25 else D.drift
	local stride = G.step / 0.62
	if t then
		local dx, dz = t[1] - G.x, t[2] - G.z
		local l = math.sqrt(dx * dx + dz * dz)
		if l < 0.12 then
			table.remove(G.path, 1)
		else
			local m = math.min(l, v * dt * (1 + 0.45 * math.cos(stride * 2 * math.pi)))
			G.x += dx / l * m
			G.z += dz / l * m
			local turn = (math.atan2(dx, dz) - G.ry + math.pi) % (2 * math.pi) - math.pi
			G.ry += turn * math.min(1, dt * 7)
		end
		G.step += v * dt
		if G.step > 0.62 then
			G.step = 0
			G.foot = -(G.foot or 1)
			if d < 13 then
				Snd.play("BareStep", G)
			end
		end
	end
	G.see -= dt
	if not tv and near and d < 6.5 and G.mode == "hunt" and not CFG.calm and G.see < -1.8 and not hid then
		G.see = 0.13
	end
	-- from a hiding place you watch her go by
	local plain = G.see > 0 or (hid ~= nil and near and d < 7)
	E.show("Ruth", true, not plain)
	G.draw = (G.draw or 0) - dt
	if (plain or tv) and G.draw < 0 then -- the cameras only manage a few frames a second
		G.draw = if tv then 0.07 else 0
		local swing = math.sin(stride * math.pi)
		if t then
			E.place("Ruth", G.x, swing * 0.02, G.z, G.ry, if G.mode == "hunt" then 0.16 else 0.07, (G.foot or 1) * swing * 0.06)
		else
			E.place("Ruth", G.x, 0, G.z, G.ry, 0.03, math.sin(E.now * 0.9) * 0.02)
		end
	end
	Story.tFear = math.max(Story.tFear, clamp(1.15 - d / 7) * (if near then 1 else 0.55))
	if d < 0.75 and G.cool < 0 and not tv and P.still < 1 and not hid then
		task.spawn(caught)
	end
end

-- ---------- things to use ----------
local hot = E.hot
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

local function blackout()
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
	say({ { "Wall chart", "Confirm case number. Confirm seal. Photograph, then record. Record what you see, not what you think." } })
end)
hot("scan", function()
	return when(ch() < 4, "Look at the scan")
end, function()
	say({ { D, if ch() < 2 then "Queued. Dr. Ward runs the scans himself." else "The timestamp in the corner of the film reads 1958. The machine was installed in 2016." } })
end)

local answering = false
hot("phone", function()
	return if at("c1_phone") then "Answer the telephone" elseif ch() < 4 then "Lift the receiver" else nil
end, function()
	if not at("c1_phone") then
		return say({ { D, "A dial tone. Under it, very faint, someone turning pages." } })
	end
	if answering then
		return
	end
	answering = true
	Snd.play("Tick")
	local TEL = "Telephone"
	say({ { TEL, "“...external examination of an unidentified male, late twenties. Time is 03:33.”" }, { D, "That is my voice." }, { TEL, "“Faint parallel marks around both wrists. Core temperature thirty-one degrees, not falling...”" } })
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
	panel({ title = "Specimen log", x = false, items = {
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
		S.batt = math.min(100, S.batt + n)
		Snd.play("Tick")
		toast("Batteries")
	end)
end
batteries("battL", "b2", "Take batteries from the counter", 40)
batteries("kgur", "b3", "Take batteries from the gurney", 30)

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
	panel({ title = "Visitors’ book", x = false, items = {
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
	return if at("c2_cold") and not S.f.d6 then "Close drawer 6" elseif ch() == 3 and not S.f.d6b then "Drawer 6 is open again" elseif ch() == 4 and not CFG.story then HIDES.d6.enter else nil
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
		say({ { D, "The bar gives at a touch." }, { D, "Cold air. Wet grass, and coffee from somebody’s flask." } })
		return go("c6_yard")
	end
	if not at("c4_exit") then
		return say({ { D, if ch() < 4 then "Alarmed, and it is four degrees outside. I have a shift to finish." elseif ch() == 4 then "Still bolted. The emergency circuits do not reach this door." else "Still bolted. I am not finished here in any case." } })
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
		say({ lines() })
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
		if find(Story.meta.tags, i) then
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
end

hot("mirror", function()
	return when(not at("c1_ppe"), "Look in the mirror")
end, function()
	local c = ch()
	if c == 4 then
		return say({ { D, "Too dark to see more than a shape. I do not look twice." } })
	elseif c == 1 or c == 6 or S.f.mir then
		return say({ { D, if c == 6 then "Grey, unshaven, and smiling a little. I did not know I was." elseif S.f.mir then "Only me. I have checked the door twice." else "Tired already, and it is not yet midnight." } })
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
	say({ { D, if ch() == 6 then "Daylight on wet concrete. A blackbird is sitting on the bollard." elseif S.f.win then "Rain on the empty bay. No footprints. I looked for them." else "Rain on the intake bay. The lamp over the shutter is the only light for a mile." } })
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
local finale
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
	for _, k in { "C", "A", "K", "L" } do
		table.insert(list, { k = k, note = if at("c4_cam") and k == "K" then "Dr. Ward, facing the drawers. He does not move." elseif ch() == 4 and k == "A" then "The table is empty." else "" })
	end
	if (ch() == 2 or ch() == 3) and not S.f.camK then -- once, somebody is standing at drawer 9
		list[3].on = function()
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
		panel({ title = "Generator", small = true, x = "Step back", items = {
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
		panel({ title = "Emergency circuits", small = true, items = items, close = function()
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

local function toFive()
	Story.busy = true
	Snd.play("Sting")
	wait(0.2)
	go("c5_last")
	P.x, P.z, P.yaw = -3, -2.6, 0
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
	if not Story.started or Story.busy or E.frozen then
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
		else
			local inside = {}
			for id, r in ROOMS do
				if id ~= "Y" then
					inside[id] = r
				end
			end
			table.insert(items, { "map", rooms = inside, doors = doors, goal = STEPS[S.step].room, x = P.x, z = P.z, yaw = P.yaw })
			table.insert(items, { "dim", "You are the white arrow. The current objective is in the red room. Locked doors are red." })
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
			{ "field", "What pursues you", (function()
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
			{ "h", "Controls" },
			{ "p", if UI.touch then "Left thumb walks, right thumb looks. Buttons are on the right." else "W A S D  walk, hold Shift to run, which is loud\nMouse or arrow keys  look\nE or click  use what is under the dot, or come out of hiding\nF  torch, once you have it\nC  crouch, slow and quiet\nJ or Tab  casebook, M  map\nP  pause" },
		}
		if ingame then
			table.insert(items, { "btns", { { text = "Save and return to title", press = function()
				hidePanel()
				save(true)
				Story.toTitle()
			end } } })
		end
		panel({ title = if ingame then "Paused" else "Settings and controls", small = true, items = items, x = if ingame then "Resume" else "Close" })
	end
	show()
end

-- ---------- endings ----------
function ending(k, v)
	Story.busy, E.frozen = true, true
	UI.playing(false)
	Story.meta.ends[if k == "official" then k else k .. "." .. v] = true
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
		return function()
			UI.hideCard()
			view.cf, view.fill = nil, 0
			E.place("Ward", -2.9, 0, -5.95, 0)
			E.place("Daniel", -2.9, 0, -4.1, math.pi)
			Story.busy, E.frozen = false, false
			sync()
			hud()
			after()
		end
	end
	local last = if k == "truth" and has("out") and S.f.out ~= 2 then "\n\nAt reception the visitors’ book lies open. Beside R. Alder, in a clerk’s small neat hand, there is a time in the last column." else ""
	local buttons = {}
	if k == "truth" then -- only an honest report lets you leave
		table.insert(buttons, { text = "Walk out into the morning", main = true, press = out(function()
			UI.playing(true)
			task.spawn(Story.epilogue)
		end) })
	end
	for _, b in {
		{ text = "Return to the final report", main = k ~= "truth", press = out(function()
			UI.playing(true)
			P.x, P.z, P.yaw, P.pitch = -3, -3.6, 0, -0.3
		end) },
		{ text = "Return to title", press = out(function()
			Story.toTitle()
		end) },
	} do
		table.insert(buttons, b)
	end
	UI.showCard(if k == "truth" and v ~= "full" then "A different road to the same page" else "", text[1], text[2] .. last .. "\n\n" .. left .. " Notes accepted: " .. S.good .. " of " .. S.asked .. ".", buttons)
	UI.card.BackgroundTransparency = 1
	UI.fade(UI.card, "BackgroundTransparency", 0.08, if CFG.fast then 0 else 1)
end

-- ---------- the morning after ----------
function Story.epilogue()
	P.x, P.z, P.yaw, P.pitch = -3, -2.5, math.pi, 0
	go("c6_out")
	say({
		{ D, "Twenty to seven. The day staff come in at eight." }, { D, "The lights are steady. I can hear a clock." },
		{ D, "The bolts on the fire exit lifted when the power came back. I heard them go." },
	})
end
function finale()
	Story.busy, E.frozen = true, true
	UI.playing(false)
	local n = #Story.meta.tags
	UI.showCard("", "The Last Examination", "Elias Ward gave his statement that afternoon, and his resignation with it.\n\nThe wells at Tallow Road were opened in the spring. Ruth Alder was buried under her own name, beside the eleven she had counted.\n\nThe night post at the county morgue was advertised twice. Daniel Mercer kept it.\n\nName tags found: " .. n .. " of " .. #T.NAMES .. "." .. (if n >= #T.NAMES then " You carried every one of them out with you." else ""), {
		{ text = "Return to title", main = true, press = function()
			UI.hideCard()
			S.step, S.p = "c5_rep", { -3, -3.6, 0 } -- the report is still on the table, if you want to write it another way
			Story.onSave(S, true)
			Story.busy = false
			Story.toTitle()
		end },
	})
	UI.card.BackgroundTransparency = 1
	UI.fade(UI.card, "BackgroundTransparency", 0, if CFG.fast then 0 else 2.5)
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
function Story.begin(saved, replay)
	S = fresh()
	for k, v in saved or {} do
		S[k] = v
	end
	if not STEPS[S.step] then
		S.step = "c1_ppe"
	end
	if #Story.meta.tags >= #T.NAMES and not hasDoc("roll") then
		table.insert(S.docs, "roll")
	end
	P.hide, Story.peek, Story.outside, G.noise = nil, nil, nil, 0
	UI.hide(nil)
	P.x, P.z, P.yaw, P.pitch = S.p[1], S.p[2], S.p[3], 0
	P.light, P.quiet = S.torch and ch() == 4, false
	view.cf, view.tv, view.fill = nil, 0, 0
	E.resetDoors()
	G.on, answering = false, false
	UI.title.Visible = false
	UI.buttons = {}
	UI.playing(true)
	E.frozen = false
	Story.started = true
	sync()
	hud()
	if at("c1_phone") then
		ringing()
	elseif at("c2_cold") then
		alarm()
	elseif at("c5_bell") then
		bell()
	end
	if not saved then
		chapter("c1")
		toast(if UI.touch then "Left thumb walks, right thumb looks" else "W A S D to walk, mouse to look, E to use", 7)
		save()
	elseif replay then
		chapter(string.sub(S.step, 1, 2))
		save()
	end
end
function Story.load() end -- returns the saved game, if there is one. Replaced by the main script
function Story.toTitle()
	Story.started = false
	UI.playing(false)
	local saved = Story.load()
	if saved and not (type(saved) == "table" and STEPS[saved.step]) then
		saved = nil
	end
	S = fresh()
	S.step = "c1_exam"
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
	local function newShift() -- how hard the night is
		local function pick(n)
			return function()
				UI.hidePanel()
				CFG.story = n == 0
				if n > 0 then
					CFG.diff = n
				end
				Story.begin()
			end
		end
		UI.panel({ title = "What pursues you?", small = true, x = "Back", close = back, items = {
			{ "btns", {
				{ text = "Nothing. I am here for the story", press = pick(0) }, { text = "Easy: it is slow, and hard of hearing", press = pick(1) },
				{ text = "Normal", main = true, press = pick(2) }, { text = "Hard: quicker, sharper ears, and a weaker torch", press = pick(3) },
			}, wide = true },
			{ "dim", "You can change this at any time from the pause menu." },
		} })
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
		table.insert(specs, { text = "Continue, " .. CH[string.sub(saved.step, 1, 2)][2], main = true, press = function()
			Story.begin(saved)
		end })
	end
	table.insert(specs, { text = "New shift", main = not saved, press = function()
		if saved and saved.step ~= "c1_ppe" then
			return UI.panel({ title = "Start again?", small = true, x = "Keep my save", close = back, items = { { "p", "This replaces your saved shift." }, { "btns", { { text = "Start a new shift", main = true, press = newShift } } } } })
		end
		newShift()
	end })
	if found > 0 then
		table.insert(specs, { text = "Chapters", press = function()
			local b = {}
			for _, c in { "c1", "c2", "c3", "c4", "c5", "c6" } do
				if c == "c1" or (Starts[c] and (c ~= "c6" or truth)) then
					table.insert(b, { text = CH[c][1] .. ": " .. CH[c][2], press = function()
						UI.hidePanel()
						if c == "c1" then
							Story.begin()
						else
							Story.begin(copy(Starts[c]), true)
						end
					end })
				end
			end
			UI.panel({ title = "Chapters", small = true, x = "Back", close = back, items = {
				{ "dim", "Begin again from the start of a chapter. Name tags you have found stay found. This replaces your saved shift." }, { "btns", b, wide = true },
			} })
		end })
		table.insert(specs, { text = "Endings, " .. found .. " of " .. #T.ENDS, press = function()
			local items = {}
			for _, e in T.ENDS do
				local got = Story.meta.ends[e.key]
				table.insert(items, { "h", if got then e.title else "Not found yet" })
				table.insert(items, { if got then "p" else "dim", if got then e.how else e.hint })
			end
			table.insert(items, { "h", "Name tags" })
			table.insert(items, { "p", #Story.meta.tags .. " of " .. #T.NAMES .. " found. They lie about the building, one for each resident of the Tallow Road Home." })
			UI.panel({ title = "Endings", small = true, x = "Back", close = back, items = items })
		end })
	end
	table.insert(specs, { text = "Settings and controls", press = function()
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
		return unhide()
	end
	if Story.started and not E.frozen and not Story.busy and aim then
		Snd.play("Tick")
		task.spawn(aim.act)
	end
end
function Story.torch()
	if Story.started and S.torch and not P.hide then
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
	c4_gen = "gen", c4_pow = "pow", c4_cam = "cctv", c4_draw = "d9", c4_locker = "lockerW", c5_last = "table", c5_board = "desk", c5_bell = "book", c5_rep = "table", c6_out = "exit", c6_yard = "bennettY", c6_gate = "gate",
}
local function doorway(r)
	if r == "Y" then
		return 13.95, 0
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
		id = if not has("statement") then "drawerO" elseif not has("ledger") then "E" else "table"
	end
	local h, r = Layout.HOTS[id], ROOMS[id]
	local room, x, y, z
	if h then
		room, x, y, z = h.room, (h.min[1] + h.max[1]) / 2, (h.min[2] + h.max[2]) / 2, (h.min[3] + h.max[3]) / 2
	elseif r then
		room, x, y, z = id, (r.x[1] + r.x[2]) / 2, 1.2, (r.z[1] + r.z[2]) / 2
	else
		return UI.marker()
	end
	if room ~= P.room then -- by way of the doors
		x, z = doorway(if P.room ~= "C" then P.room else room)
		y = 1.15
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
		E.movePlayer(if Story.busy then 0 else dt)
		E.moveDoors(dt)
		ghost(dt)
		if not E.frozen and not Story.busy then
			S.min += dt / 40
			if ch() == 4 and past("c4_pow") and not powered("cold") and not S.f.spoiled then
				S.warm += dt
				if S.warm > 300 then
					S.f.spoiled = true
					toast("The specimens are spoiled", 5)
				end
			end
			if P.light and S.torch then
				S.batt = math.max(0, S.batt - dt * diff().drain)
			end
			behindGlass(dt)
			if Story.outside and (dist(P.x, P.z, -8.9, -7.4) < 1.9 or not at("c5_bell")) then -- nobody in the bay after all
				Story.outside, S.f.win = nil, true
				E.show("Ruth", false)
			end
			if at("c4_find") and (has("statement") or has("ledger")) and P.room == "A" and P.z < -1.8 then
				task.spawn(toFive)
			end
			if ch() >= 2 and ch() < 4 and math.random() < dt / 38 then
				strange()
			end
			if (ch() == 3 or ch() == 5) and math.random() < dt / 70 then
				uneasy()
			end
			if at("c5_bell") and P.room == "R" and not S.f.b5 then
				S.f.b5 = true
				E.place("Ruth", -8.9, 0, -9.4, math.pi)
				E.show("Ruth", true)
				Story.outside = true
				task.spawn(say, { { D, "Nobody at the shutter. No car in the bay." }, { D, "There is a woman standing out there in the rain, with her back to the window." }, { D, "And the visitors’ book is open on the counter. I closed it." } })
			end
		end
		local text
		aim = nil
		if not (E.frozen or Story.busy) then
			if P.hide then
				text = "Come out"
			else
				aim, text = E.pick()
			end
		end
		guide()
		UI.prompt.Text = if text then (if UI.touch then text else "[E]  " .. text) else ""
		UI.dot.BackgroundTransparency = if aim then 0 else 0.5
		UI.dot.Size = if aim then UDim2.fromOffset(9, 9) else UDim2.fromOffset(4, 4)
		hudT -= dt
		if hudT < 0 then
			hudT = 0.4
			hud()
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
