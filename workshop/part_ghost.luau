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
