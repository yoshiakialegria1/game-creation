-- Player movement, doors, lights, cameras, sound and set pieces. Knows nothing about the story.
-- All positions here are in metres on the floor plan. Layout.SCALE turns them into studs.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local root = ReplicatedStorage:WaitForChild("LastExamination")
local Layout = require(root:WaitForChild("Layout"))
local S = Layout.SCALE
local ROOMS = Layout.ROOMS

local E = {}
E.CFG = { sens = 1, vol = 0.8, bright = 1, calm = false, story = false, low = false, fast = false, diff = 2, guide = true, role = "father", jacket = 1, beam = 1 }
-- the colours a torch can have: warm, cold, amber, green
E.BEAMS = { Color3.fromRGB(255, 240, 216), Color3.fromRGB(206, 228, 255), Color3.fromRGB(255, 184, 104), Color3.fromRGB(176, 255, 196) }
E.P = { x = 11, z = -3.6, yaw = 0, pitch = 0, room = "H", move = 0, bob = 0, light = false, quiet = false, still = 0, eye = 1.62, tall = 1.62, walk = 1, run = 1, boost = 1, floor = 0 }
E.frozen = true
E.now = 0
E.view = { cf = nil, fov = nil, tv = 0, fill = 0, old = false }
E.input = { dx = 0, dy = 0, mx = 0, my = 0, run = false }
E.fear = 0
local CFG, P, input, view = E.CFG, E.P, E.input, E.view

local function clamp(v, a, b)
	return math.max(a or 0, math.min(b or 1, v))
end
local function lerp(a, b, t)
	return a + (b - a) * t
end
E.clamp, E.lerp = clamp, lerp

function E.wait(s)
	task.wait(if CFG.fast then 0.01 else s)
end

function E.roomAt(x, z)
	for _, id in Layout.ROOM_ORDER do
		local r = ROOMS[id]
		if x >= r.x[1] and x <= r.x[2] and z >= r.z[1] and z <= r.z[2] then
			return id
		end
	end
	return "C"
end

-- how high the floor is: the cellar lies three metres down, with a flight of stairs to it
function E.floorAt(x, z)
	local r = ROOMS[E.roomAt(x, z)]
	if r.ramp then
		local q = r.ramp
		return q[3] + (q[4] - q[3]) * math.clamp((z - q[1]) / (q[2] - q[1]), 0, 1)
	end
	return r.y or 0
end

local function v3(p)
	return Vector3.new(p[1] * S, p[2] * S, p[3] * S)
end

-- ---------- set pieces ----------
local world = workspace:WaitForChild("Morgue")
local moving = world:WaitForChild("Moving")
local hidden = root:FindFirstChild("Hidden") or Instance.new("Folder")
hidden.Name = "Hidden"
hidden.Parent = root

local things = {}
E.things = things
for _, m in moving:GetChildren() do
	local hinge = m:FindFirstChild("Hinge") -- the point it turns or slides around
	if hinge then
		m.WorldPivot = hinge.Value
	end
	things[m.Name] = { inst = m, on = true, tv = false, shown = true, base = m:IsA("Model") and m:GetPivot() or nil }
	things[m.Name].rest = things[m.Name].base
end

-- show a set piece. tvOnly means only the security cameras can see it
function E.show(name, on, tvOnly)
	local t = things[name]
	if t then
		t.on = on and true or false
		t.tv = tvOnly and true or false
	end
end
function E.shown(name)
	local t = things[name]
	return t ~= nil and t.on
end
local function applyShown()
	for _, t in things do
		local want = t.on and (not t.tv or view.tv > 0)
		if want ~= t.shown then
			t.shown = want
			t.inst.Parent = if want then moving else hidden
		end
		if want and t.cf then
			t.inst:PivotTo(t.cf)
			if t.legs then
				local J, a = t.legs.joints, t.stride or 0
				local bend = { shL = math.max(0, a), shR = math.max(0, -a) }
				for _, q in t.legs.list do
					local k = bend[q.seg]
					local j = if q.seg == "shL" then J.kneeL else J.kneeR
					q.part.CFrame = if k and k > 0.01 then t.cf * CFrame.new(j) * CFrame.Angles(k, 0, 0) * CFrame.new(-j) * q.offset else t.cf * q.offset
				end
			end
			t.rest, t.cf = t.cf, nil
		end
	end
end
E.applyShown = applyShown

function E.place(name, x, y, z, ry, rx, rz)
	local t = things[name]
	if t then
		t.cf = CFrame.new(x * S, y * S, z * S) * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0)
	end
end
function E.slide(name, dz) -- drawers: metres out from the closed position
	local t = things[name]
	if t and t.base then
		t.cf = t.base * CFrame.new(0, 0, dz * S)
	end
end

-- ---------- people ----------
-- Simple figures stand in for the first seconds while the People module builds the realistic ones.
-- If you import the .glb models and put them in ReplicatedStorage > DetailedPeople, those are used instead. Three tiny marker cubes in each file
-- give the scale and direction, so it does not matter how the importer turned or sized them.
local function detailed(name)
	local folder = ReplicatedStorage:FindFirstChild("DetailedPeople")
	local src = folder and folder:FindFirstChild(name)
	if not src then
		return nil
	end
	local m = src:Clone()
	if not m:IsA("Model") then
		local w = Instance.new("Model")
		m.Parent = w
		m = w
	end
	local o, f, t = m:FindFirstChild("MarkOrigin", true), m:FindFirstChild("MarkFront", true), m:FindFirstChild("MarkTop", true)
	if not (o and f and t and o:IsA("BasePart") and f:IsA("BasePart") and t:IsA("BasePart")) then
		warn("[The Last Examination] " .. name .. " has no marker cubes, so the built-in figure is used. Import the .glb file without merging its meshes.")
		m:Destroy()
		return nil
	end
	local dist = (f.Position - o.Position).Magnitude
	if dist < 1e-4 then
		m:Destroy()
		return nil
	end
	m:ScaleTo(m:GetScale() * (0.5 * S) / dist)
	local up, back = (t.Position - o.Position).Unit, (f.Position - o.Position).Unit
	m.PrimaryPart = nil
	m.WorldPivot = CFrame.fromMatrix(o.Position, up:Cross(back), up, back)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
		end
	end
	o:Destroy()
	f:Destroy()
	t:Destroy()
	return m
end

for _, name in { "Ward", "WardK", "Bennett", "Daniel", "Ruth", "Hand" } do
	local file = if name == "WardK" then "WardStanding" else name
	local ok, m = pcall(detailed, file)
	if ok and m and things[name] then
		local t = things[name]
		m.Name = name
		m:PivotTo(t.base)
		m.Parent = moving
		t.inst:Destroy()
		t.inst, t.done = m, true
	elseif not ok then
		warn("[The Last Examination] Could not use the detailed model for " .. file .. ": " .. tostring(m))
	end
end

local function adopt(name, m, head, neck, rig)
	local t = things[name]
	local old = t.inst
	t.lids, t.chest = nil, nil
	m.Name = name
	-- every piece and where it sits, so the living can breathe, sway and blink
	local parts, turning = {}, {}
	for _, h in head do
		turning[h.part] = true
	end
	for _, c in m:GetChildren() do
		if c:IsA("BasePart") then
			local q = { part = c, offset = c.CFrame, head = turning[c] or false, size = c.Size }
			table.insert(parts, q)
			local seg = c:GetAttribute("Seg") or (rig and rig.seg[c]) or "torso"
			if seg == "torso" and (c.Name == "scrub" or c.Name == "suit") then
				t.chest = q
			elseif c.Name == "lid" then
				t.lids = t.lids or {}
				table.insert(t.lids, c)
			end
		end
	end
	t.rest = t.rest or old:GetPivot()
	m:PivotTo(t.rest)
	m.Parent = old.Parent
	t.inst, t.head, t.neck, t.yaw, t.pitch = m, head, neck, 0, 0
	if rig and rig.joints.kneeL then -- she walks
		t.legs = { joints = rig.joints, list = {} }
		for _, q in parts do
			table.insert(t.legs.list, { part = q.part, offset = q.offset, seg = rig.seg[q.part] })
		end
	end
	if neck then
		t.parts, t.seed, t.blink = parts, math.random() * 20, 2 + math.random() * 3
	end
	old:Destroy()
end

-- "Daniel" is you, seen from outside: in the mirror, on a camera. double says who that is
local double
function E.double(body)
	if things.Daniel.done or double == body then
		return
	end
	double = body
	task.spawn(function()
		local Body = require(script.Parent:WaitForChild("Body"))
		Body.prepare(body)
		if double ~= body then
			return
		end
		local b = Body.spawn(body)
		Body.pose(b, CFrame.identity, { speed = 0 }, 1, 0) -- standing, arms down
		local head = {}
		for _, q in b.parts do
			if q.seg == "head" then
				table.insert(head, { part = q.part, offset = q.part.CFrame })
			end
		end
		local t = things.Daniel
		local at = t.cf or t.inst:GetPivot()
		b.model.WorldPivot = CFrame.identity
		t.rest = at
		adopt("Daniel", b.model, head, b.neck)
	end)
end
task.spawn(function()
	local People = require(script.Parent:WaitForChild("People"))
	for _, name in { "Ward", "Bennett", "WardK", "Ruth", "Hand" } do
		local t = things[name]
		if t and not t.done then
			local ok, m, head, neck, rig = pcall(People.build, if name == "WardK" then "WardStanding" else name)
			if not ok then
				warn("[The Last Examination] Using the simple figures, because the realistic people could not be built: " .. tostring(m))
				break
			end
			adopt(name, m, head, neck, rig)
		end
	end
	-- the sheets: folded cloth in place of the simple shapes
	local function cloth(vane)
		local list = {}
		for n, t in things do
			if (string.sub(n, 1, 4) == "Vane") == vane then
				table.insert(list, { t = t, inst = t.inst })
			end
		end
		for _, m in world:GetChildren() do
			table.insert(list, { inst = m })
		end
		for _, l in list do
			local kind = l.inst:FindFirstChild("Sheet")
			if kind then
				local old, m = l.inst, People.build(kind.Value)
				m.Name = old.Name
				m:PivotTo(if l.t then old:GetPivot() else old.Hinge.Value)
				m.Parent = old.Parent
				if l.t then
					l.t.inst = m
				end
				old:Destroy()
			end
		end
	end
	local ok, why = pcall(cloth, false)
	if not ok then
		warn("[The Last Examination] Using the simple sheets: " .. tostring(why))
	end
	E.double(double or "Daniel")
	E.peopleReady = true
	-- and last of all somebody who is not met before the end of chapter four
	ok, why = pcall(function()
		if things.Vane then
			adopt("Vane", People.build("Vane"))
			cloth(true)
		end
	end)
	if not ok then
		warn("[The Last Examination] Using a simple figure for Mrs. Vane: " .. tostring(why))
	end
	E.vaneReady = true
end)

-- the living turn their heads toward you, breathe, shift their weight and blink
local function alive(dt)
	for _, name in { "Ward", "Bennett", "Daniel", "WardK" } do
		local t = things[name]
		if t and t.parts and t.shown and t.rest and not t.still then
			local n, s = E.now, t.seed
			local lean = math.sin(n * 0.31 + s) * 0.7 + math.sin(n * 0.83 + s * 2) * 0.3
			local body = t.rest * CFrame.new(lean * 0.011 * S, 0, 0) * CFrame.Angles(math.sin(n * 0.47 + s) * 0.004, math.sin(n * 0.23 + s) * 0.012, -lean * 0.007)
			local breath = 0.5 - 0.5 * math.cos(((n + s) % 4.4) / 4.4 * 2 * math.pi)
			local yaw, pitch = 0, 0
			if not view.cf and name ~= "Daniel" then
				local eye = if P.hide then P.hide.eye else { P.x, P.eye + P.floor, P.z }
				local d = (t.rest * CFrame.new(t.neck)):PointToObjectSpace(Vector3.new(eye[1] * S, (eye[2] - 0.12) * S, eye[3] * S))
				local far = math.sqrt(d.X * d.X + d.Z * d.Z)
				local a = math.atan2(d.X, d.Z)
				if far < 4.5 * S and math.abs(a) < 2 then
					yaw = clamp(a, -0.75, 0.75)
					pitch = clamp(-math.atan2(d.Y, far) * 0.6, -0.2, 0.25)
				end
			end
			yaw += math.sin(n * 0.7 + s) * 0.02
			pitch += math.sin(n * 1.1 + s) * 0.012
			local k = 1 - math.exp(-dt * 3.2)
			t.yaw, t.pitch = lerp(t.yaw, yaw, k), lerp(t.pitch, pitch, k)
			local turn = body * CFrame.new(0, breath * 0.004 * S, 0) * CFrame.new(t.neck) * CFrame.Angles(0, t.yaw, 0) * CFrame.Angles(t.pitch, 0, 0) * CFrame.new(-t.neck)
			for _, q in t.parts do
				q.part.CFrame = (if q.head then turn else body) * q.offset
			end
			if t.chest then
				local z = t.chest.size
				t.chest.part.Size = Vector3.new(z.X, z.Y * (1 + breath * 0.004), z.Z * (1 + breath * 0.02))
			end
			t.blink -= dt
			if t.blink < 0 then
				t.blink = if math.random() < 0.2 then 0.3 else 2.4 + math.random() * 3.6
			end
			local shut = t.blink < 0.11
			if shut ~= t.shut and t.lids then
				t.shut = shut
				for _, l in t.lids do
					l.Transparency = if shut then 0 else 1
				end
			end
		end
	end
end

-- ---------- lights ----------
local camera = workspace.CurrentCamera
local fixtures = world:WaitForChild("Fixtures")
local lights = {}
for _, id in Layout.ROOM_ORDER do
	local r = ROOMS[id]
	r.id, r.power, r.red, r.flick, r.dead = id, 1, 0, 0, nil
	lights[id] = {}
	for i = 1, #r.l do
		local f = fixtures:WaitForChild(id .. i)
		local tubes = {}
		for _, c in f:GetChildren() do
			if c.Name == "Tube" then
				table.insert(tubes, c)
			end
		end
		lights[id][i] = { light = f:FindFirstChildWhichIsA("Light", true), tubes = tubes, last = -1 }
	end
end
E.ROOMS = ROOMS

local lamp = fixtures:WaitForChild("Lamp"):FindFirstChildWhichIsA("Light", true)
local bulbs = fixtures.Lamp
function E.setLamp(b)
	lamp.Brightness = b * 5
	lamp.Enabled = b > 0
	for _, c in bulbs:GetChildren() do
		if c.Name == "Bulb" then
			c.Material = if b > 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			c.Color = if b > 0 then Color3.fromRGB(240, 248, 255) else Color3.fromRGB(38, 40, 42)
		end
	end
end

local torchPart = Instance.new("Part")
torchPart.Name = "Torch"
torchPart.Size = Vector3.new(0.2, 0.2, 0.2)
torchPart.Transparency = 1
torchPart.Anchored, torchPart.CanCollide, torchPart.CanQuery, torchPart.CanTouch = true, false, false, false
torchPart.CastShadow = false
torchPart.Parent = workspace
local torch = Instance.new("SpotLight")
torch.Face = Enum.NormalId.Front
torch.Angle, torch.Range, torch.Brightness = 58, 50, 0
torch.Color = Color3.fromRGB(255, 240, 216)
torch.Shadows = true
torch.Parent = torchPart

local grade = Lighting:FindFirstChild("Grade") or Instance.new("ColorCorrectionEffect")
grade.Name = "Grade"
grade.Parent = Lighting

local WHITE, WARM, RED = Color3.new(0.8, 0.95, 1), Color3.new(1, 0.9, 0.74), Color3.new(1, 0.1, 0.06)
local function lightRooms(t)
	for _, id in Layout.ROOM_ORDER do
		local r = ROOMS[id]
		local tint = if r.red == 1 then RED elseif r.warm == 1 then WARM else WHITE
		for i, l in lights[id] do
			local f = r.power * r.k * 0.72
			if r.red == 1 and #r.l > 1 and i % 2 == 0 then
				f = 0
			end
			if f > 0 and r.flick > 0 and r.red == 0 then
				local n = math.sin(t * 31 + i * 9) * math.sin(t * 17.3 + i * 4) * math.sin(t * 5.1 + i)
				if CFG.calm then
					f *= 1 - r.flick * 0.35
				elseif n > 1 - r.flick * 0.95 then
					f *= 0.08
				end
			end
			if r.haunt and f > 0 and not CFG.calm then -- she is in this room
				f *= 0.25 + 0.75 * math.abs(math.sin(t * 13 + i * 2.1) * math.sin(t * 4.7 + i))
			end
			if r.dead and r.dead[i] then
				f = 0
			end
			local key = f + (if r.red == 1 then 10 else 0)
			if math.abs(key - l.last) > 0.004 then
				l.last = key
				l.light.Brightness = f * (if r.red == 1 then 3.4 else 2.6)
				l.light.Color = tint
				l.light.Enabled = f > 0.01
				local g = clamp(0.06 + f * 1.6)
				for _, tube in l.tubes do
					tube.Color = Color3.new(tint.R * g, tint.G * g, tint.B * g)
				end
			end
		end
	end
	local tv = view.tv > 0
	grade.Saturation = if tv then -0.85 elseif view.old then -0.62 else -0.12 - E.fear * 0.2
	grade.Contrast = if tv then 0.1 elseif view.old then 0.14 else 0.08 + E.fear * 0.12
	grade.Brightness = (CFG.bright - 1) * 0.12 + (if tv then 0.03 * view.tv else 0)
	grade.TintColor = if tv then Color3.fromRGB(214, 235, 222) elseif view.old then Color3.fromRGB(255, 226, 184) else Color3.new(1, 1 - E.fear * 0.12, 1 - E.fear * 0.12)
	Lighting.Ambient = if view.tv > 1 then Color3.fromRGB(58, 60, 58) else Color3.fromRGB(13, 14, 16)
end

-- ---------- sound ----------
-- Every sound is an ordinary Sound in ReplicatedStorage > LastExamination > Sounds. Swap any SoundId there.
local sounds = root:WaitForChild("Sounds")
local Snd = {}
E.Snd = Snd
local loops = {}
function Snd.play(name, at, gain, speed)
	local src = sounds:FindFirstChild(name)
	if not src or src.SoundId == "" then
		return
	end
	local s = src:Clone()
	s.Volume = src.Volume * (gain or 1) * CFG.vol
	s.PlaybackSpeed = src.PlaybackSpeed * (speed or 1) * (0.96 + math.random() * 0.08)
	if at then
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency = true, false, false, false, 1
		part.Size = Vector3.one * 0.2
		part.Position = Vector3.new(at.x * S, (1.2 + E.floorAt(at.x, at.z)) * S, at.z * S)
		part.Parent = workspace
		s.RollOffMinDistance, s.RollOffMaxDistance = 8, 110
		s.Parent = part
		Debris:AddItem(part, 8)
	else
		s.Parent = workspace
		Debris:AddItem(s, 8)
	end
	s:Play()
end
function Snd.loop(name, gain)
	local src = sounds:FindFirstChild(name)
	if not src or src.SoundId == "" then
		return
	end
	local s = loops[name]
	if not s then
		s = src:Clone()
		s.Looped = true
		s.Volume = 0
		s.Parent = workspace
		s:Play()
		loops[name] = s
	end
	s.Volume = src.Volume * gain * CFG.vol
end

-- ---------- doors ----------
local doors = {}
E.doors = doors
for id, d in Layout.DOORS do
	local m = moving:WaitForChild("door" .. id)
	doors[id] = { id = id, x = d.x, z = d.z, box = d.box, dir = d.dir, rA = d.rA, rB = d.rB, kind = d.kind, open = 0, want = 0, locked = nil, model = m, base = m:GetPivot() }
end
function E.moveDoors(dt)
	for _, d in doors do
		if math.abs(d.open - d.want) > 0.001 then
			d.open += clamp(d.want - d.open, -dt * 1.9, dt * 1.9)
			local e = d.open * d.open * (3 - 2 * d.open)
			d.model:PivotTo(if d.kind == "lift" then d.base * CFrame.new(0, e * 1.86 * S, 0) else d.base * CFrame.Angles(0, d.dir * e * 1.65, 0))
		end
	end
end
function E.resetDoors()
	for _, d in doors do
		d.want, d.open = 0, 0
		d.model:PivotTo(d.base)
	end
end

-- ---------- things to use ----------
E.only = nil -- a set of names: nothing else can be used while it is there
local hots = {}
E.hots = hots
function E.hot(id, label, act)
	local h = Layout.HOTS[id]
	assert(h, "no place for " .. id)
	table.insert(hots, { id = id, room = h.room, min = h.min, max = h.max, label = label, act = act })
end
-- some things lie somewhere else every shift
function E.moveHot(id, room, min, max) -- for the small things that lie about
	local h = Layout.HOTS[id]
	h.room, h.min, h.max = room, min, max
	for _, o in hots do
		if o.id == id then
			o.room, o.min, o.max, o.small = room, min, max, true
		end
	end
end
local locked = {}
E.solidOff = locked
for id, d in doors do
	if d.kind == "lift" then -- a shutter: the story says who can raise it
		continue
	end
	local low = E.floorAt(d.x, d.z)
	table.insert(hots, {
		id = "door:" .. id, any = true, room = d.rA,
		min = { d.box[1] - 0.02, low, d.box[2] - 0.02 }, max = { d.box[3] + 0.02, low + 2.1, d.box[4] + 0.02 },
		label = function()
			return if d.open > 0.5 then nil elseif d.locked then "Locked" else "Open door"
		end,
		act = function()
			if d.locked then
				Snd.play("Locked", d)
				E.toast(d.locked)
				return
			end
			d.want = 1
			Snd.play("Door", d)
		end,
	})
	if d.box[3] - d.box[1] > 0.5 then
		table.insert(hots, {
			id = "shut:" .. id, any = true, room = d.rA,
			min = { d.x - 0.6, 0.6, d.z - 0.9 }, max = { d.x - 0.4, 1.6, d.z + 0.9 },
			label = function()
				return if d.open > 0.8 and math.sqrt((P.x - d.x) ^ 2 + (P.z - d.z) ^ 2) > 0.55 then "Close door" else nil
			end,
			act = function()
				d.want = 0
				Snd.play("Door", d)
			end,
		})
	end
end
function E.toast() end -- replaced by the interface

local function rayBox(o, d, mn, mx)
	local a, b = 0, 1e9
	for k = 1, 3 do
		if math.abs(d[k]) < 1e-9 then
			if o[k] < mn[k] or o[k] > mx[k] then
				return -1
			end
		else
			local p, q = (mn[k] - o[k]) / d[k], (mx[k] - o[k]) / d[k]
			if p > q then
				p, q = q, p
			end
			a, b = math.max(a, p), math.min(b, q)
			if a > b then
				return -1
			end
		end
	end
	return a
end

function E.pick()
	local cp = math.cos(P.pitch)
	local d = { -math.sin(P.yaw) * cp, math.sin(P.pitch), -math.cos(P.yaw) * cp }
	local o = { P.x, P.eye + P.floor, P.z }
	local best, bd, text, rank = nil, 2.5, nil, 2.5
	for _, h in hots do
		if E.only and not E.only[h.id] then -- beside the car, and in 1958, most things cannot be touched
			continue
		elseif h.any or h.room == P.room then
			local l = h.label()
			if l then
				local t = rayBox(o, d, h.min, h.max)
				local r = if h.small then t - 0.45 else t -- it counts before the big thing it lies on or under
				if t >= 0 and t < 2.5 and r < rank then
					best, bd, text, rank = h, t, l, r
				end
			end
		end
	end
	if best and not best.any then
		for _, b in Layout.WALLS do
			local t = rayBox(o, d, { b[1], -50, b[2] }, { b[3], 50, b[4] })
			if t >= 0 and t < bd - 0.15 then
				return nil
			end
		end
	end
	return best, text
end

-- ---------- movement ----------
local function touching(b, x, z, r)
	return x > b[1] - r and x < b[3] + r and z > b[2] - r and z < b[4] + r
end
function E.hitSolid(x, z, r)
	for _, b in Layout.WALLS do
		if touching(b, x, z, r) then
			return true
		end
	end
	for i, b in Layout.SOLIDS do
		if not locked[i] and touching(b, x, z, r) then
			return true
		end
	end
	for _, d in doors do
		if d.open < 0.6 and touching(d.box, x, z, r) then
			return true
		end
	end
	return false
end

local function down(...)
	if UserInputService:GetFocusedTextBox() then -- writing to the others
		return false
	end
	for _, k in { ... } do
		if UserInputService:IsKeyDown(k) then
			return true
		end
	end
	return false
end
local K = Enum.KeyCode
function E.movePlayer(dt)
	local s = 0.0042 * CFG.sens
	P.yaw -= input.dx * s
	P.pitch = clamp(P.pitch - input.dy * s, -1.35, 1.35)
	input.dx, input.dy = 0, 0
	P.move = 0
	if P.hide then -- shut in somewhere: you can look a little, and nothing else
		local h = P.hide
		P.yaw = h.yaw + clamp((P.yaw - h.yaw + math.pi) % (2 * math.pi) - math.pi, -h.turn, h.turn)
		P.pitch = clamp(P.pitch, -0.4, 0.4)
		P.still += dt
		P.floor = E.floorAt(P.x, P.z)
		return
	end
	if not E.frozen then
		if down(K.Left) then
			P.yaw += dt * 1.9
		end
		if down(K.Right) then
			P.yaw -= dt * 1.9
		end
		local f = (if down(K.W, K.Up) then 1 else 0) - (if down(K.S, K.Down) then 1 else 0) - input.my
		local r = (if down(K.D) then 1 else 0) - (if down(K.A) then 1 else 0) + input.mx
		local m = math.sqrt(f * f + r * r)
		if P.rooted then -- holding on to something: you can look about, and a step lets go
			P.tried = m > 0.5
			m = 0
		end
		if m > 0.12 then
			if m > 1 then
				f /= m
				r /= m
			end
			local run = (down(K.LeftShift, K.RightShift) or input.run) and not P.quiet
			local v = if P.quiet then 1.05 * P.walk elseif run then 3.7 * P.run * P.boost else 2.2 * P.walk * P.boost
			P.move = if P.quiet then 0.25 elseif run then 2 else 1
			local sy, cy = math.sin(P.yaw), math.cos(P.yaw)
			local dx, dz = (-sy * f + cy * r) * v * dt, (-cy * f - sy * r) * v * dt
			if not E.hitSolid(P.x + dx, P.z, 0.24) then
				P.x += dx
			end
			if not E.hitSolid(P.x, P.z + dz, 0.24) then
				P.z += dz
			end
			local b = P.bob
			P.bob += dt * v * 2.05
			if math.floor(b / math.pi) ~= math.floor(P.bob / math.pi) then
				Snd.play("Step", nil, if P.quiet then 0.2 elseif run then 1.4 else 0.8)
			end
		end
	end
	P.still = if P.move > 0 then 0 else P.still + dt
	P.eye = lerp(P.eye, if P.quiet then 1.05 else P.tall, 1 - math.exp(-dt * 9))
	P.room = E.roomAt(P.x, P.z)
	P.floor = E.floorAt(P.x, P.z)
end

-- wet footprints: she cannot always be seen, but she leaves these
local prints = {}
local nextPrint = 0
-- a bare foot: across (the big toe is on the minus side), along, how wide, and how long if it is not round
local FOOT = { { 0.004, -0.09, 0.052 }, { 0.013, -0.03, 0.03, 0.1 }, { 0.002, 0.038, 0.062 }, { -0.012, 0.05, 0.054 }, { -0.027, 0.103, 0.026 }, { -0.004, 0.106, 0.017 }, { 0.013, 0.1, 0.015 }, { 0.027, 0.09, 0.013 } }
function E.footprint(x, z, ry, side)
	nextPrint = nextPrint % 26 + 1
	local p = prints[nextPrint]
	if not p then
		p = { parts = {} }
		for i, f in FOOT do
			local o = Instance.new("Part")
			o.Name = "Footprint"
			o.Shape = if f[4] then Enum.PartType.Block else Enum.PartType.Cylinder
			o.Size = Vector3.new(0.02, f[3] * S, (f[4] or f[3]) * S)
			o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow = true, false, false, false, false
			o.Material, o.Color, o.Reflectance = Enum.Material.SmoothPlastic, Color3.fromRGB(16, 19, 21), 0.12
			p.parts[i] = { o, f[1], f[2] }
		end
		prints[nextPrint] = p
	end
	p.age = 0
	local cf = CFrame.new(x * S, E.floorAt(x, z) * S + 0.022, z * S) * CFrame.Angles(0, ry, 0) * CFrame.new(side * 0.075 * S, 0, 0)
	for _, o in p.parts do
		o[1].CFrame = cf * CFrame.new(o[2] * side * S, 0, o[3] * S) * CFrame.Angles(0, 0, math.pi / 2)
		o[1].Parent = workspace
	end
end
local function dry(dt)
	for _, p in prints do
		if p.age then
			p.age += dt
			for _, o in p.parts do
				o[1].Transparency = math.clamp(0.42 + p.age / 26 * 0.58, 0, 1)
			end
			if p.age > 26 then
				p.age = nil
				for _, o in p.parts do
					o[1].Parent = nil
				end
			end
		end
	end
end

-- where a point in the building falls on the screen: 0 to 1 across and down, and how far in front it is
function E.project(x, y, z)
	local e = if P.hide then P.hide.eye else { P.x, P.eye + P.floor, P.z }
	local vx, vy, vz = x - e[1], y - e[2], z - e[3]
	local cy, sy, cp, sp = math.cos(P.yaw), math.sin(P.yaw), math.cos(P.pitch), math.sin(P.pitch)
	local ax, az = cy * vx - sy * vz, sy * vx + cy * vz
	local ay, depth = vy * cp + az * sp, vy * sp - az * cp
	local size = camera.ViewportSize
	local t = math.tan(math.rad(34))
	if depth < 0.05 then
		return if ax < 0 then -1 else 2, 0.5, depth
	end
	return 0.5 + ax / depth / (2 * t * size.X / math.max(1, size.Y)), 0.5 - ay / depth / (2 * t), depth
end

-- morning: the sun comes up outside and the night lights go off
local outside = {}
for _, d in world:GetDescendants() do
	if d.Name == "NightLight" or d.Name == "BayLight" or d.Name == "Dome" then
		table.insert(outside, { light = d:FindFirstChildWhichIsA("Light") })
	elseif d.Name == "YardLens" or d.Name == "DoorLamp" or d.Name == "BayLens" then
		table.insert(outside, { lens = d, color = d.Color })
	end
end
local morning
function E.dawn(on)
	if on == morning then
		return
	end
	morning = on
	Lighting.ClockTime = if on then 6.45 else 0
	Lighting.Brightness = if on then 1.1 else 0
	Lighting.OutdoorAmbient = if on then Color3.fromRGB(104, 110, 124) else Color3.new(0, 0, 0)
	Lighting.ExposureCompensation = if on then 0.22 else 0.35
	local sky, air = Lighting:FindFirstChildOfClass("Sky"), Lighting:FindFirstChildOfClass("Atmosphere")
	if sky then
		sky.CelestialBodiesShown = on
	end
	if air then
		air.Density, air.Haze, air.Color = if on then 0.34 else 0, if on then 1.6 else 0, Color3.fromRGB(204, 190, 176)
	end
	for _, o in outside do
		if o.light then
			o.light.Enabled = not on
		elseif o.lens then
			o.lens.Material = if on then Enum.Material.SmoothPlastic else Enum.Material.Neon
			o.lens.Color = if on then Color3.fromRGB(120, 116, 104) else o.color
		end
	end
	if E.dressing then
		E.dressing.rain(not on)
	end
end

function E.aimCam(key)
	local c = Layout.CAMS[key]
	view.cf = CFrame.lookAt(v3(c.pos), v3(c.at))
	view.fov = 62
end
function E.lookFrom(a, b, up, fov)
	view.cf = CFrame.lookAt(v3(a), v3(b), up or Vector3.yAxis)
	view.fov = fov or 50
end

local torchNow = 0
function E.drawView(dt, want)
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	if view.cf then
		camera.CFrame = view.cf
		camera.FieldOfView = view.fov or 60
	elseif P.hide then
		local e = P.hide.eye
		camera.CFrame = CFrame.new(e[1] * S, e[2] * S, e[3] * S) * CFrame.fromOrientation(P.pitch, P.yaw, 0)
		camera.FieldOfView = 64
	else
		local bob = if CFG.calm then 0 else math.sin(P.bob * 2) * 0.018
		local roll = if CFG.calm then 0 else math.sin(P.bob) * 0.003
		camera.CFrame = CFrame.new(P.x * S, (P.eye + P.floor + bob) * S, P.z * S) * CFrame.fromOrientation(P.pitch, P.yaw, roll)
		camera.FieldOfView = 68
	end
	camera.Focus = camera.CFrame * CFrame.new(0, 0, -6)
	if view.fill > 0 then
		want = view.fill
	end
	torchNow = lerp(torchNow, want, 0.5)
	torch.Enabled = torchNow > 0.02
	torch.Brightness = torchNow * 4.5
	torch.Angle = if view.fill > 0 then 130 else 58
	torch.Shadows = not CFG.low
	torch.Color = E.BEAMS[CFG.beam] or E.BEAMS[1]
	torchPart.CFrame = camera.CFrame * CFrame.new(0.5, -0.45, 0)
	applyShown()
	alive(dt)
	lightRooms(E.now)
	dry(dt)
	if E.dressing then
		E.dressing.update(dt)
	end
end

function E.quality()
	for _, id in Layout.ROOM_ORDER do
		for _, l in lights[id] do
			l.light.Shadows = not CFG.low
		end
	end
	lamp.Shadows = not CFG.low
	if E.dressing then
		E.dressing.quality(CFG.low)
	end
	for _, o in outside do
		if o.light then
			o.light.Shadows = not CFG.low
		end
	end
end

E.player = Players.LocalPlayer
task.spawn(function()
	E.dressing = require(script.Parent:WaitForChild("Dressing"))
	E.dressing.start(E, world, Layout)
	E.dressed = true
end)
return E
