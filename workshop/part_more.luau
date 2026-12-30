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
