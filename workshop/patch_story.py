s=open('part_base.luau').read()
def rep(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:110]);s=s.replace(a,b)
# ---------- top ----------
rep("""local Pictures = require(script.Parent:WaitForChild("Pictures"))
""","""local Pictures = require(script.Parent:WaitForChild("Pictures"))
local Net = require(script.Parent:WaitForChild("Net"))
local Family = require(script.Parent:WaitForChild("Family"))
local Lines = require(root:WaitForChild("Lines"))
""")
rep("""-- kept from one shift to the next: the endings you have seen and the name tags you have found
Story.meta = { ends = {}, tags = {} }""","""-- kept from one shift to the next: the endings you have seen, the name tags, and the page each Mercer can find
Story.meta = { ends = {}, tags = {}, finds = {} }""")
rep("tags = if type(m.tags) == \"table\" then m.tags else {} }","tags = if type(m.tags) == \"table\" then m.tags else {}, finds = if type(m.finds) == \"table\" then m.finds else {} }")
rep("""local function diff()
	return DIFF[math.clamp(math.floor(tonumber(CFG.diff) or 2), 1, 3)]
end
""","""-- together, the one who opened the shift decides how hard it is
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
""")
rep("""local D, WD, BN = "Daniel", "Dr. Ward", "Officer Bennett"
local function say(lines, opts)
	E.frozen = true
	local n = UI.say(lines, opts, sayTick, CFG.fast)
	E.frozen = UI.panelOpen
	return n
end
local function panel(spec)
	E.frozen = true
	local close = spec.close""","""-- D is whoever you are playing. Lines that only fit the father have another wording for Nell and for Theo in Text > VOICE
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
	local close = spec.close""")
rep("""local function hidePanel()
	UI.hidePanel()
	E.frozen = false
end""","""local function form(spec)
	spec.form = true
	panel(spec)
end
local function hidePanel()
	UI.hidePanel()
	E.frozen = false
	Story.refresh = nil
end""")
# the world
rep("""local function hud()
	local s = STEPS[S.step]""","""local waitingFor = nil -- the ones who still have to come to the autopsy room
local function hud()
	local s = STEPS[S.step]""")
rep("""	UI.room.Text, UI.goal.Text, UI.sub.Text, UI.time.Text = ROOMS[s.room].name, goal, sub, clock()""","""	if waitingFor then
		sub = "Waiting for " .. waitingFor
	end
	if P.hide and P.hide.held then
		goal, sub = "She has hold of you", if P.hide.alone then "" else "One of the others can pull you free: " .. math.max(0, math.ceil(P.hide.held))
	end
	UI.room.Text, UI.goal.Text, UI.sub.Text, UI.time.Text = ROOMS[s.room].name, goal, sub, clock()""")
rep("""	Story.busy = false
end
local function go(step)
	local before = string.sub(S.step, 1, 2)
	S.step = step
	S.min = math.max(S.min, STEPS[step].min)
	if string.sub(step, 1, 2) ~= before then
		chapter(string.sub(step, 1, 2))
	end
	sync()""","""	Story.busy = false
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
				if not Story.started or string.sub(S.step, 1, 2) ~= c then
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
	local c = string.sub(step, 1, 2)
	if c ~= shownChapter then
		shownChapter = c
		chapter(c)
		banter(c)
	end
	sync()""")
# forms close when the step is done by somebody else
for a in ["""		panel({
			title = X.title, x = "Step back",""","""		panel({ title = "Intake check",""","""		panel({ title = "Preliminary record, 24-117",""","""		panel({ title = "Specimen collection",""","""		panel({ title = "Preparing the slide",""","""		panel({ title = "Scar margin, H&E stain",""","""		panel({ title = "Results, 24-117",""","""		panel({ title = "Three closed cases",""","""		panel({ title = "Lay out the evidence",""","""		panel({ title = "Final report, 24-117",""","""	panel({ title = "Specimen log",""","""	panel({ title = "Visitors’ book", x = false,""","""		panel({ title = "Generator",""","""		panel({ title = "Emergency circuits","""]:
    rep(a,a.replace('panel(','form('))
# two people can fill in the same examination, or lay out the same evidence
rep("""				{ "dim", if all then "" else "Every area needs a photograph and an entry before you can sign." },
			},
		})
	end
	show()""","""				{ "dim", if all then "" elseif Net.on then "Every area needs a photograph and an entry. Two of you can do this at the same time." else "Every area needs a photograph and an entry before you can sign." },
			},
		})
		Story.refresh = show
	end
	show()""")
rep("""		form({ title = "Lay out the evidence", items = items, x = "Step back" })
	end""","""		form({ title = "Lay out the evidence", items = items, x = "Step back" })
		Story.refresh = show
	end""")
rep("""local function glimpse()
	wait(2.5)""","""local function glimpse(told)
	if not told then
		Net.send("fx", { n = "glimpse" })
	end
	wait(2.5)""")
rep("Examiner of record: D. Mercer. You may write","Examiner of record: D. Mercer. \" .. (if Story.role == \"father\" then \"\" else \"You are signing for him. \") .. \"You may write")
# cameras
rep("""function closeCams()
	local done = tv.done""","""function closeCams(quietly)
	local done = not quietly and tv.done""")
a=s.index("-- ---------- the presence: heard, filmed, almost never seen ----------");b=s.index("local function at(step)\n	return S.step == step")
s=s[:a]+open('part_ghost.luau').read()+s[b:]
exec(open('patch_story2.py').read())
open('../the-last-examination-roblox/source/Story.luau','w').write(s)
