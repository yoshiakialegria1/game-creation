-- November 1958, as Ruth Alder. Everybody lives through it alone: the others wait in the archive until the last one is back.
-- It is a part of Story, in a script of its own so that neither of them gets too long
local root = game:GetService("ReplicatedStorage"):WaitForChild("LastExamination")
local T = require(root:WaitForChild("Text"))
local Layout = require(root:WaitForChild("Layout"))
local E = require(script.Parent:WaitForChild("Engine"))
local UI = require(script.Parent:WaitForChild("Interface"))
local Net = require(script.Parent:WaitForChild("Net"))
local Family = require(script.Parent:WaitForChild("Family"))
local P, ROOMS, doors, Snd, view = E.P, E.ROOMS, E.doors, E.Snd, E.view
local wait, toast = E.wait, UI.toast

return function(Story, s) -- s: what Story keeps to itself otherwise
	local X, G = Story.X, Story.G
	local D, OFF, say, at, go, hot, sync, hud, hidePanel, me, spread, screen = s.D, s.OFF, s.say, s.at, s.go, s.hot, s.sync, s.hud, s.hidePanel, s.me, s.spread, s.screen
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
		if not Story.started or not at("c4b_past") or X.past or Story.state().f["back" .. Story.role] then
			return
		end
		if Story.watching() then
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
		Story.state().f["back" .. Story.role] = true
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
		if not at("c4b_past") or X.going or not Story.state().f["back" .. Story.role] then
			return
		end
		local missing = {}
		for _, m in Family.here(true) do
			if not Story.state().f["back" .. m.role] then
				table.insert(missing, m.name)
			end
		end
		X.backT = (X.backT or 0) + dt
		s.waitFor(if #missing > 0 then table.concat(missing, " and ") .. ", who is still in 1958" else nil)
		if (#missing == 0 or X.backT > 240) and not UI.talking and (not Net.on or Net.isHost()) then
			s.waitFor(nil)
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
