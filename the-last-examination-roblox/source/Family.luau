-- The other players: where they are, what they are doing, and how they look. Also the hand that holds your own torch.
local E = require(script.Parent:WaitForChild("Engine"))
local Body = require(script.Parent:WaitForChild("Body"))
local Net = require(script.Parent:WaitForChild("Net"))
local root = game:GetService("ReplicatedStorage"):WaitForChild("LastExamination")
local T = require(root:WaitForChild("Text"))
local Layout = require(root:WaitForChild("Layout"))
local S = Layout.SCALE
local P, CFG, view, Snd = E.P, E.CFG, E.view, E.Snd
local Family = { mates = {} }
local mates = Family.mates
local pi = math.pi

local HOTS = {} -- every thing that can be used, in an order that is the same for everybody
for id in Layout.HOTS do
	table.insert(HOTS, id)
end
table.sort(HOTS)
local HIDE = { "hideH", "hideG", "hideO", "d6", "duct", "held", "hideU", "hideV" }
local MODE = { "drift", "hunt", "search", "push" }
local DOORS = {} -- the doors, in an order that is the same for everybody
for id in Layout.DOORS do
	table.insert(DOORS, id)
end
table.sort(DOORS)
Family.DOORS = DOORS
local function wrap(a)
	return (a + pi) % (2 * pi) - pi
end

-- ---------- small packets, about twelve a second ----------
local seq = 0
local function bit(v, n)
	return if v then n else 0
end
-- me: what the others need to know about you. her: where she is, sent only by the one who moves her
function Family.pack(me, her)
	local b = buffer.create(if her then 30 else 18)
	seq = (seq + 1) % 256
	buffer.writeu8(b, 0, seq)
	local move = if P.move > 1 then 3 elseif P.move == 1 then 2 elseif P.move > 0 then 1 else 0
	buffer.writeu8(b, 1, move + bit(P.quiet, 4) + bit(P.light, 8) + bit(me.tv, 16) + bit(P.hide and P.hide.seen, 32) + bit(me.torch, 64) + bit(me.talking, 128))
	buffer.writeu8(b, 2, (P.hide and table.find(HIDE, P.hide.id) or 0) + bit(me.fast, 16) + bit(me.noise, 32))
	buffer.writeu8(b, 3, me.using and table.find(HOTS, me.using) or 0)
	buffer.writef32(b, 4, P.x)
	buffer.writef32(b, 8, P.z)
	buffer.writeu8(b, 12, math.floor(P.yaw % (2 * pi) / (2 * pi) * 256) % 256)
	buffer.writei8(b, 13, math.clamp(math.floor(P.pitch * 80), -127, 127))
	buffer.writeu8(b, 14, math.clamp(math.floor(P.still * 10), 0, 255))
	buffer.writeu8(b, 15, if P.hide and P.hide.held then math.clamp(math.ceil(P.hide.held), 1, 255) else 0)
	-- the door you lean on, whether you are somewhere else altogether, the chain, and what you carry. Then how you look
	buffer.writeu8(b, 16, (me.door and table.find(DOORS, me.door) or 0) + bit(me.away, 16) + bit(me.chain, 32) + bit(me.carry, 64))
	buffer.writeu8(b, 17, math.clamp((CFG.jacket or 1) - 1, 0, 3) + math.clamp((CFG.beam or 1) - 1, 0, 3) * 4)
	if her then
		buffer.writef32(b, 18, her.x)
		buffer.writef32(b, 22, her.z)
		buffer.writeu8(b, 26, math.floor(her.ry % (2 * pi) / (2 * pi) * 256) % 256)
		buffer.writeu8(b, 27, if her.on then table.find(MODE, her.mode) or 1 else 0)
		buffer.writeu8(b, 28, her.door and table.find(DOORS, her.door) or 0)
		buffer.writeu8(b, 29, 0)
	end
	return b
end
local function fine(v)
	return v == v and math.abs(v) < 80
end
-- returns where she is, if the packet says so
function Family.read(from, b)
	local role = Net.role(from)
	if not role or typeof(b) ~= "buffer" or buffer.len(b) < 18 then
		return nil
	end
	local n = buffer.readu8(b, 0)
	local m = mates[from]
	if m and (n - m.seq) % 256 > 128 then
		return nil -- an older one that arrived late
	end
	local x, z = buffer.readf32(b, 4), buffer.readf32(b, 8)
	if not (fine(x) and fine(z)) then
		return nil
	end
	if not m or m.role ~= role then
		if m then
			Family.drop(from)
		end
		m = { id = from, role = role, name = T.ROLES[role].name, x = x, z = z, yaw = 0, pitch = 0, face = 0, walked = 0, speed = 0 }
		mates[from] = m
	end
	local bits, more = buffer.readu8(b, 1), buffer.readu8(b, 2)
	local move = bits % 4
	m.seq, m.at, m.tx, m.tz = n, os.clock(), x, z
	m.move = if move == 3 then 2 elseif move == 2 then 1 elseif move == 1 then 0.25 else 0
	m.quiet, m.light, m.tv = bit32.btest(bits, 4), bit32.btest(bits, 8), bit32.btest(bits, 16)
	m.seen, m.torch, m.talking = bit32.btest(bits, 32), bit32.btest(bits, 64), bit32.btest(bits, 128)
	m.hide, m.fast, m.noise = HIDE[more % 16], bit32.btest(more, 16), if bit32.btest(more, 32) then 0.3 else 0
	m.using = HOTS[buffer.readu8(b, 3)]
	m.ty, m.tp = buffer.readu8(b, 12) / 256 * 2 * pi, buffer.readi8(b, 13) / 80
	m.still = buffer.readu8(b, 14) / 10
	local held = buffer.readu8(b, 15)
	m.held = if held > 0 then held else nil
	m.room = E.roomAt(x, z)
	local extra, look = buffer.readu8(b, 16), buffer.readu8(b, 17)
	m.door, m.away, m.chain, m.carry = DOORS[extra % 16], bit32.btest(extra, 16), bit32.btest(extra, 32), bit32.btest(extra, 64)
	m.jacket, m.beamC = look % 4 + 1, look // 4 % 4 + 1
	if buffer.len(b) >= 30 then
		local gx, gz = buffer.readf32(b, 18), buffer.readf32(b, 22)
		if fine(gx) and fine(gz) then
			return { x = gx, z = gz, ry = buffer.readu8(b, 26) / 256 * 2 * pi, mode = MODE[buffer.readu8(b, 27)], door = DOORS[buffer.readu8(b, 28)] }
		end
	end
	return nil
end
function Family.drop(id)
	local m = mates[id]
	mates[id] = nil
	if m and m.body then
		m.body.model:Destroy()
		m.beam:Destroy()
	end
end
function Family.clear()
	for id in table.clone(mates) do
		Family.drop(id)
	end
end
-- the ones who are really here: a player whose connection hangs does not hold up the others
-- all: also those who are in 1958 just now
function Family.here(all)
	local out = {}
	for _, m in mates do
		if os.clock() - m.at < 6 and (all or not m.away) then
			table.insert(out, m)
		end
	end
	return out
end

-- ---------- how they look ----------
local function lit(range, angle)
	local p = Instance.new("Part")
	p.Name = "Beam"
	p.Size, p.Transparency = Vector3.one * 0.2, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local l = Instance.new("SpotLight")
	l.Face, l.Angle, l.Range, l.Brightness = Enum.NormalId.Front, angle, range, 4
	l.Color = Color3.fromRGB(255, 240, 216)
	l.Enabled = false
	l.Parent = p
	p.Parent = workspace
	return p, l
end
local function dress(m)
	local name = T.ROLES[m.role].body
	if m.body then
		m.body.model:Destroy()
	end
	m.body = Body.spawn(name)
	m.torchModel = Body.torch(m.body.model)
	if not m.beam then
		m.beam, m.spot = lit(44, 56)
	end
	task.spawn(Body.prepare, name)
end
local function draw(m, dt)
	if not m.body or Body.better(m.body) then
		dress(m)
	end
	local k = 1 - math.exp(-dt * 11)
	local ox, oz = m.x, m.z
	if math.abs(m.tx - m.x) + math.abs(m.tz - m.z) > 4 then
		m.x, m.z = m.tx, m.tz
		ox, oz = m.x, m.z
	end
	m.x += (m.tx - m.x) * k
	m.z += (m.tz - m.z) * k
	m.yaw += wrap(m.ty - m.yaw) * k
	m.pitch += (m.tp - m.pitch) * k
	local v = math.sqrt((m.x - ox) ^ 2 + (m.z - oz) ^ 2) / math.max(dt, 1e-3)
	m.speed += (v - m.speed) * (1 - math.exp(-dt * 8))
	-- the head turns first and the body follows
	local off = wrap(m.yaw - m.face)
	local d = E.doors[if m.chain then "V" else m.door]
	local far
	if d then -- both hands on a door or on the chain: the body faces that, wherever they look
		local wide = d.box[3] - d.box[1] > d.box[4] - d.box[2]
		local to = if wide then (if m.z > d.z then 0 else pi) else (if m.x > d.x then pi / 2 else -pi / 2)
		far = math.clamp(math.abs(if wide then m.z - d.z else m.x - d.x) - (if m.chain then 0.2 else 0.045), 0.3, 1)
		m.face += wrap(to - m.face) * (1 - math.exp(-dt * 8))
	elseif m.move > 0 then
		m.face += off * (1 - math.exp(-dt * 8))
	elseif math.abs(off) > 0.7 then
		m.face += off - math.sign(off) * 0.7
	end
	off = math.clamp(wrap(m.yaw - m.face), -1.2, 1.2)
	local inside = (m.hide ~= nil and m.hide ~= "held") or m.away or Family.alone
	-- when you look through their eyes, their own head would be in the way
	Body.show(m.body, if inside or Family.eyes == m.id then nil else "all", workspace)
	m.spot.Enabled = m.light and m.torch and not m.hide and not inside
	m.spot.Shadows = not CFG.low
	m.spot.Color = E.BEAMS[m.beamC] or E.BEAMS[1]
	if inside then
		return
	end
	Body.dye(m.body, m.jacket)
	local root = CFrame.new(m.x * S, E.floorAt(m.x, m.z) * S, m.z * S) * CFrame.Angles(0, m.face + pi, 0)
	local seg = Body.pose(m.body, root, { speed = if m.held then 0 else m.speed, crouch = m.quiet, torch = m.torch and m.light, sit = m.held ~= nil, push = m.door ~= nil, pull = m.chain, reach = far, yaw = off, pitch = -m.pitch * 0.8 }, dt, E.now)
	local grip = Body.grip(m.body, seg)
	Body.placeTorch(m.torchModel, if m.torch then grip else CFrame.new(0, -30, 0), m.spot.Enabled)
	local from = (grip * CFrame.new(0, 0, 0.14 * S)).Position
	m.beam.CFrame = CFrame.new(from) * CFrame.fromOrientation(m.pitch, m.yaw, 0)
	-- footsteps, in the room where they are
	m.walked += v * dt
	if m.move > 0 and m.walked > (if m.move > 1 then 1.15 else 0.8) then
		m.walked = 0
		Snd.play("Step", m, if m.quiet then 0.25 elseif m.move > 1 then 1.5 else 0.9)
	end
end

-- ---------- your own hand ----------
local own, ownTorch, glow
local sway = { x = 0, y = 0, low = 1 }
function Family.wear(role)
	local name = T.ROLES[role].body
	if own and own.name == name and not Body.better(own) then
		return
	end
	if own then
		own.model:Destroy()
	end
	own = Body.spawn(name)
	ownTorch = Body.torch(own.model)
	for _, q in own.parts do
		q.part.CastShadow = false
	end
	glow = Instance.new("PointLight")
	glow.Range, glow.Brightness, glow.Shadows, glow.Color = 3.2, 0.5, false, Color3.fromRGB(255, 236, 208)
	own.dyed = nil
	glow.Parent = ownTorch.lens
	Body.show(own, nil)
	task.spawn(Body.prepare, name)
end
function Family.hand(on, dt)
	if not own then
		return
	end
	if on and Body.better(own) then
		for role, r in T.ROLES do
			if r.body == own.name then
				Family.wear(role)
				break
			end
		end
	end
	Body.show(own, if on then "hand" else nil, workspace)
	if not on then
		sway.low = 1
		return
	end
	Body.dye(own, CFG.jacket)
	glow.Color = E.BEAMS[CFG.beam] or E.BEAMS[1]
	sway.low += ((if P.light then 0 else 0.55) - sway.low) * (1 - math.exp(-dt * 7))
	local a = if CFG.calm then 0 else math.min(1, P.move) * 0.011
	local n = E.now
	local cf = workspace.CurrentCamera.CFrame
		* CFrame.new((0.2 + math.cos(P.bob) * a + math.sin(n * 0.9) * 0.0015) * S, (-0.19 - sway.low * 0.24 - math.abs(math.sin(P.bob)) * a + math.sin(n * 1.4) * 0.002) * S, -0.45 * S)
		* CFrame.Angles(-sway.low * 0.7, 0, 0)
	Body.placeTorch(ownTorch, Body.hand(own, cf), P.light)
	glow.Enabled = P.light
end

function Family.draw(dt, hand)
	Family.hand(hand and not view.cf and view.tv == 0 and not P.hide, dt)
	for id, m in mates do
		if os.clock() - m.at > 20 then
			Family.drop(id)
		else
			draw(m, dt)
		end
	end
end
return Family
