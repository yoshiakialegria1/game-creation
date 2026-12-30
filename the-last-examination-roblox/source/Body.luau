-- How a body moves: walking, running, crouching, sitting, and the hand you see in front of you.
-- A body is a set of rigid pieces (see People), turned around the joints it was made with. Everything here is in studs.
local Layout = require(game:GetService("ReplicatedStorage"):WaitForChild("LastExamination"):WaitForChild("Layout"))
local S = Layout.SCALE
local People = require(script.Parent:WaitForChild("People"))
local Body = {}
local sin, cos, max, min, pi = math.sin, math.cos, math.max, math.min, math.pi
local turn = CFrame.Angles

local function about(p, r)
	return CFrame.new(p) * r * CFrame.new(-p)
end

-- A new body from what People.build returned
function Body.new(model, neck, J)
	local b = { model = model, neck = neck, J = J, parts = {}, lids = {}, phase = 0, amp = 0, crouch = 0, arm = 0, sit = 0, yaw = 0, pitch = 0, seed = math.random() * 20, blink = 3, whole = true }
	for _, c in model:GetChildren() do
		if c:IsA("BasePart") then
			table.insert(b.parts, { part = c, offset = c.CFrame, seg = c:GetAttribute("Seg") or "torso" })
			if c.Name == "lid" then
				table.insert(b.lids, c)
			end
		end
	end
	if J.hipL then
		b.hips = (J.hipL + J.hipR) / 2
		b.upper, b.lower = (J.hipL - J.kneeL).Magnitude, (J.kneeL - J.ankL).Magnitude
	end
	return b
end

-- The torch, so that the others can see who is carrying the light
local function piece(shape, size, color, material, parent)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = shape, size, color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Name = "torchpiece"
	p.Parent = parent
	return p
end
local ALONG = turn(0, pi / 2, 0) -- a cylinder lies along its x axis; this lays it along z
function Body.torch(parent)
	local C = Enum.PartType.Cylinder
	local dark, steel = Color3.fromRGB(26, 27, 29), Color3.fromRGB(96, 98, 100)
	local t = { list = {} }
	local function add(len, wide, z, color, material)
		local p = piece(C, Vector3.new(len, wide, wide) * S, color, material, parent)
		table.insert(t.list, { part = p, offset = CFrame.new(0, 0, z * S) * ALONG })
		return p
	end
	add(0.135, 0.030, 0.0, dark, Enum.Material.Metal) -- the barrel
	add(0.012, 0.033, -0.066, steel, Enum.Material.Metal) -- the cap
	add(0.010, 0.033, 0.058, steel, Enum.Material.Metal)
	add(0.022, 0.039, 0.078, dark, Enum.Material.Metal)
	add(0.030, 0.050, 0.102, dark, Enum.Material.Metal) -- the head
	add(0.006, 0.053, 0.118, steel, Enum.Material.Metal)
	t.lens = add(0.004, 0.044, 0.120, Color3.fromRGB(60, 58, 52), Enum.Material.SmoothPlastic)
	return t
end
function Body.placeTorch(t, cf, on)
	for _, q in t.list do
		q.part.CFrame = cf * q.offset
	end
	if on ~= t.on then
		t.on = on
		t.lens.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		t.lens.Color = if on then Color3.fromRGB(255, 244, 222) else Color3.fromRGB(60, 58, 52)
	end
end

-- ---------- one of each, copied for whoever needs one ----------
local WEAR = { -- plain colours for the simple figures: top, trousers, hair, shoes, skin
	Daniel = { { 62, 92, 110 }, { 56, 84, 100 }, { 60, 104, 98 }, { 60, 52, 46 }, { 178, 142, 120 } },
	Nell = { { 168, 122, 50 }, { 44, 48, 58 }, { 92, 58, 34 }, { 110, 100, 88 }, { 204, 164, 142 } },
	Theo = { { 58, 62, 68 }, { 40, 44, 52 }, { 58, 40, 28 }, { 188, 188, 184 }, { 200, 160, 134 } },
}
-- used for the first seconds, and on devices that cannot build the realistic people
local function simple(name)
	local info, wear = People.info(name), WEAR[name]
	local J = {}
	for k, v in info.joints do
		J[k] = Vector3.new(v[1], v[2], v[3])
	end
	local neck = Vector3.new(info.neck[1], info.neck[2], info.neck[3])
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = CFrame.identity
	local P = Enum.PartType
	local function add(shape, size, cf, c, seg)
		local p = piece(shape, size * S, Color3.fromRGB(c[1], c[2], c[3]), if seg == "head" then Enum.Material.SmoothPlastic else Enum.Material.Fabric, model)
		p.Name, p.CastShadow, p.CFrame = "simple", true, cf
		p:SetAttribute("Seg", seg)
	end
	local function limb(a, b, wide, c, seg)
		add(P.Cylinder, Vector3.new((b - a).Magnitude / S + wide * 0.6, wide, wide), CFrame.lookAt((a + b) / 2, b) * turn(0, pi / 2, 0), c, seg)
	end
	local hips, chest = (J.hipL + J.hipR) / 2, (J.shoL + J.shoR) / 2
	add(P.Block, Vector3.new(0.36, (chest.Y - hips.Y) / S + 0.1, 0.21), CFrame.new((hips + chest) / 2), wear[1], "torso")
	add(P.Ball, Vector3.one * 0.215, CFrame.new(neck + Vector3.new(0, 0.11 * S, 0.03 * S)), wear[5], "head")
	add(P.Ball, Vector3.one * 0.228, CFrame.new(neck + Vector3.new(0, 0.135 * S, 0.012 * S)), wear[3], "head")
	add(P.Cylinder, Vector3.new(0.12, 0.1, 0.1), CFrame.new(neck) * turn(0, 0, pi / 2), wear[5], "torso")
	for _, s in { "L", "R" } do
		limb(J["hip" .. s], J["knee" .. s], 0.15, wear[2], "th" .. s)
		limb(J["knee" .. s], J["ank" .. s], 0.12, wear[2], "sh" .. s)
		add(P.Block, Vector3.new(0.09, 0.08, 0.26), CFrame.new(J["ank" .. s].X, 0.04 * S, J["ank" .. s].Z + 0.06 * S), wear[4], "ft" .. s)
		limb(J["sho" .. s], J["elb" .. s], 0.1, wear[1], "ua" .. s)
	end
	local hand = J.elbL + Vector3.new(0.02, -0.23, 0.05) * S
	limb(J.elbL, hand, 0.085, wear[1], "faL")
	limb(J.elbR, J.wriR, 0.085, wear[1], "faR")
	for seg, at in { faL = hand + Vector3.new(0, -0.06 * S, 0), faR = J.grip } do
		add(P.Ball, Vector3.one * 0.1, CFrame.new(at), { 43, 58, 92 }, seg)
	end
	return { model = model, neck = neck, joints = J, simple = true }
end
-- The small things they wear: a badge and a watch, a satchel, headphones. Plain parts that follow the piece of the body they sit on
local PADS = { -- in the shoulder and in the chest: where, and how large. Then the colour of the cloth
	Daniel = { { 0.028, 0.012, 0.004, 0.162, 0.15, 0.144 }, { 0, 0.165, -0.036, 0.3, 0.32, 0.205 }, Color3.fromRGB(38, 56, 67) },
	Nell = { { 0.027, 0.004, 0.002, 0.148, 0.132, 0.112 }, { 0, 0.158, -0.053, 0.245, 0.3, 0.16 }, Color3.fromRGB(150, 105, 38) },
	Theo = { { 0.026, 0.011, 0.008, 0.14, 0.162, 0.152 }, { 0, 0.154, -0.021, 0.255, 0.3, 0.228 }, Color3.fromRGB(34, 35, 40) },
}
local function wear(model, name, J)
	local cloth, hand -- measured from how they were made, not from the parts
	for _, p in People.info(name).parts do
		if p.seg == "torso" and (p.name == "scrub" or p.name == "suit") then
			cloth = p
		elseif p.seg == "faL" and p.name == "glove" then
			hand = p
		end
	end
	if hand then -- the ends of the fingers of the left hand
		J.tip = Vector3.new(hand.mid[1], hand.mid[2] - hand.sp[2] / 2, hand.mid[3])
	end
	if not cloth then
		return
	end
	local rgb = Color3.fromRGB
	local mid, size = Vector3.new(cloth.mid[1], cloth.mid[2], cloth.mid[3]), Vector3.new(cloth.sp[1], cloth.sp[2], cloth.sp[3])
	local front, back = mid.Z + size.Z / 2, mid.Z - size.Z / 2
	local function add(seg, shape, w, h, d, color, material, cf)
		local p = piece(shape, Vector3.new(w, h, d) * S, color, material, model)
		p.Name, p.CFrame = "worn", cf
		p:SetAttribute("Seg", seg)
		return p
	end
	local Block, Round = Enum.PartType.Block, Enum.PartType.Cylinder
	local function wrist(color, wide, face) -- round the left wrist, above the glove
		if hand then
			local at = Vector3.new(hand.mid[1], hand.mid[2] + hand.sp[2] / 2 + 0.004 * S, hand.mid[3])
			add("faL", Round, wide, 0.07, 0.07, color, Enum.Material.SmoothPlastic, CFrame.new(at) * turn(0, 0, pi / 2))
			if face then
				add("faL", Block, 0.008, 0.034, 0.036, face, Enum.Material.Metal, CFrame.new(at + Vector3.new(0.034 * S, 0, 0)))
			end
		end
	end
	-- the inside of the clothes, in the colour of the cloth: without it a raised arm shows a gap
	local f = PADS[name]
	for seg, side in if f then { spL = 1, spR = -1, torso = 0 } else {} do
		local q = if side == 0 then f[2] else f[1]
		local at = if side == 0 then Vector3.new(0, J.shoL.Y, 0) else (if side > 0 then J.shoL else J.shoR)
		local p = add(seg, Block, q[4], q[5], q[6], f[3], Enum.Material.Fabric, CFrame.new(at - Vector3.new(q[1] * side, q[2], q[3]) * S))
		p.Name, p.CastShadow = "pad", false
		p:SetAttribute("Cloth", f[3])
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = p
	end
	if name == "Daniel" then -- his staff badge, and the watch he times everything by
		local at = CFrame.new(mid.X + size.X * 0.2, mid.Y + size.Y * 0.2, front + 0.002 * S) * turn(-0.06, 0, 0.04)
		add("torso", Block, 0.056, 0.084, 0.004, rgb(214, 216, 210), Enum.Material.SmoothPlastic, at)
		add("torso", Block, 0.056, 0.02, 0.005, rgb(34, 64, 110), Enum.Material.SmoothPlastic, at * CFrame.new(0, 0.032 * S, 0))
		add("torso", Block, 0.022, 0.028, 0.005, rgb(120, 96, 82), Enum.Material.SmoothPlastic, at * CFrame.new(-0.012 * S, -0.004 * S, 0))
		add("torso", Block, 0.016, 0.022, 0.008, rgb(120, 126, 128), Enum.Material.Metal, at * CFrame.new(0, 0.05 * S, -0.002 * S))
		wrist(rgb(26, 26, 28), 0.02, rgb(150, 154, 156))
	elseif name == "Nell" then -- her satchel, strap across the body
		local canvas, flap = rgb(98, 84, 56), rgb(70, 58, 40)
		-- it follows the jacket: from the hip across the chest, over the right shoulder and down the back
		local way = {
			{ 0.166, 0.976, 0.078 }, { 0.1, 1.072, 0.132 }, { 0.056, 1.136, 0.159 }, { 0.012, 1.2, 0.169 }, { -0.032, 1.264, 0.157 }, { -0.076, 1.328, 0.123 }, { -0.098, 1.363, 0.097 },
			{ -0.1, 1.396, 0.055 }, { -0.1, 1.409, 0.01 }, { -0.1, 1.396, -0.03 }, { -0.098, 1.362, -0.068 }, { -0.062, 1.292, -0.084 }, { -0.027, 1.225, -0.08 }, { 0.116, 0.956, -0.092 },
		}
		for i = 1, #way - 1 do
			local a, b = Vector3.new(table.unpack(way[i])) * S, Vector3.new(table.unpack(way[i + 1])) * S
			local x = (b - a).Unit
			local across = if i > 6 and i < 11 then -Vector3.xAxis else Vector3.zAxis:Cross(x).Unit
			across = (across - x * across:Dot(x)).Unit
			add("torso", Block, (b - a).Magnitude / S + 0.008, 0.034, 0.006, flap, Enum.Material.Fabric, CFrame.fromMatrix((a + b) / 2, x, across))
		end
		local bag = CFrame.new(J.hipL.X * 0.75, J.hipL.Y - 0.01 * S, back - 0.03 * S) * turn(0.06, 0.12, 0)
		add("torso", Block, 0.27, 0.2, 0.08, canvas, Enum.Material.Fabric, bag)
		add("torso", Block, 0.276, 0.11, 0.086, flap, Enum.Material.Fabric, bag * CFrame.new(0, 0.048 * S, 0))
		add("torso", Block, 0.03, 0.026, 0.006, rgb(150, 126, 60), Enum.Material.Metal, bag * CFrame.new(0, -0.012 * S, -0.045 * S))
		wrist(rgb(196, 148, 60), 0.012)
	elseif name == "Theo" then -- headphones round his neck, and the band from the county finals
		local dark, green = rgb(34, 36, 40), rgb(96, 158, 88)
		local at = CFrame.new(0, J.shoL.Y + 0.075 * S, 0.04 * S)
		for _, side in { -1, 1 } do
			add("torso", Round, 0.034, 0.078, 0.078, dark, Enum.Material.SmoothPlastic, at * CFrame.new(side * 0.112 * S, -0.008 * S, 0.04 * S) * turn(0, side * -0.3, 0))
			add("torso", Round, 0.008, 0.05, 0.05, green, Enum.Material.SmoothPlastic, at * CFrame.new(side * 0.131 * S, -0.008 * S, 0.046 * S) * turn(0, side * -0.3, 0))
			add("torso", Block, 0.016, 0.022, 0.1, dark, Enum.Material.SmoothPlastic, at * CFrame.new(side * 0.112 * S, 0.004 * S, -0.04 * S))
		end
		add("torso", Block, 0.24, 0.024, 0.018, dark, Enum.Material.SmoothPlastic, at * CFrame.new(0, 0.006 * S, -0.098 * S))
		wrist(green, 0.026)
	end
end
local ready = {}
local TROUSERS = { Daniel = Color3.fromRGB(28, 58, 64), Nell = Color3.fromRGB(24, 28, 42), Theo = Color3.fromRGB(15, 15, 19) }
-- Builds somebody once. It takes a second or two, so ask early. Returns false if only the simple figure is possible
function Body.prepare(name)
	while ready[name] == "working" do
		task.wait()
	end
	if ready[name] == nil then
		ready[name] = "working"
		local ok, model, _, neck, rig = pcall(People.build, name)
		if ok then
			for part, seg in rig.seg do
				part:SetAttribute("Seg", seg)
			end
			local fine, why = pcall(wear, model, name, rig.joints)
			if not fine then
				warn("[The Last Examination] " .. name .. " goes without the small things: " .. tostring(why))
			end
			ready[name] = { model = model, neck = neck, joints = rig.joints }
		else
			warn("[The Last Examination] Using the simple figure for " .. name .. ": " .. tostring(model))
			ready[name] = simple(name)
		end
	end
	return not ready[name].simple
end
-- A copy that can move. Before Body.prepare has finished it is the simple figure
function Body.spawn(name)
	local t = ready[name]
	if type(t) ~= "table" then
		t = simple(name)
	end
	local b = Body.new(t.model:Clone(), t.neck, t.joints)
	b.name, b.simple = name, t.simple or false
	if not b.simple and b.hips then -- rounds off the lap of somebody who sits on the floor. Not there otherwise
		local seat = piece(Enum.PartType.Block, Vector3.new(0.43, 0.25, 0.36) * S, TROUSERS[name] or TROUSERS.Theo, Enum.Material.Fabric, nil)
		seat.Name = "Seat"
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = seat
		b.seat = seat
	end
	return b
end
-- the same clothes in another colour. The first one is how they came
function Body.dye(b, k)
	k = k or 1
	if b.simple or (b.dyed or 1) == k then
		return
	end
	b.dyed = k
	task.spawn(function()
		local ok, content = pcall(People.outfit, b.name, k)
		if ok and content and b.dyed == k then
			for _, q in b.parts do
				if q.part.Name == "suit" or q.part.Name == "scrub" then
					q.part.TextureContent = content
				elseif q.part.Name == "pad" then
					q.part.Color = People.tint(q.part:GetAttribute("Cloth"), People.OUTFITS[b.name][k])
				end
			end
		elseif not ok then
			warn("[The Last Examination] No other colour for " .. b.name .. ": " .. tostring(content))
		end
	end)
end
function Body.better(b) -- whether a realistic one is ready by now
	local t = ready[b.name]
	return b.simple and type(t) == "table" and not t.simple
end

local function toward(a, b, k)
	return a + (b - a) * k
end

-- One frame of a whole body standing at root (feet on the floor, facing +z).
-- s: speed in metres a second, crouch, torch (holding it up), sit, yaw and pitch of the head
function Body.pose(b, root, s, dt, now)
	local k = 1 - math.exp(-dt * 9)
	local v = s.speed or 0
	local run = max(0, min(1, (v - 2.4) / 1.6))
	b.amp = toward(b.amp, min(1, v / 1.6), k)
	b.run = toward(b.run or 0, run, k)
	b.crouch = toward(b.crouch, if s.crouch then 1 else 0, k)
	b.arm = toward(b.arm, if s.torch then 1 else 0, k)
	b.sit = toward(b.sit, if s.sit then 1 else 0, 1 - math.exp(-dt * 5))
	b.push = toward(b.push or 0, if s.push or s.pull then 1 else 0, k) -- braced against a door, or hauling on a chain
	b.pull = toward(b.pull or 0, if s.pull then 1 else 0, k)
	b.yaw, b.pitch = toward(b.yaw, s.yaw or 0, k), toward(b.pitch, s.pitch or 0, k)
	local tall = (b.upper + b.lower) / S / 0.95
	b.phase = (b.phase + dt * v / ((1.32 + b.run * 0.95) * tall) * 2 * pi) % (2 * pi)
	local J, f, n = b.J, b.phase, now + b.seed
	local swing, bend = b.amp * (0.40 + b.run * 0.30) * (1 - b.crouch * 0.4), b.amp * (0.85 + b.run * 0.75)
	local up = 1 - b.sit
	local function leg(at)
		local fore = -swing * sin(at) - b.crouch * 0.95 - b.amp * 0.05
		local knee = bend * max(0, cos(at - 0.35)) ^ 1.3 + b.crouch * 1.55 + b.amp * 0.10
		return fore * up - 2.43 * b.sit, knee * up + 1.67 * b.sit
	end
	local tL, kL = leg(f)
	local tR, kR = leg(f + pi)
	tL, kL = toward(tL, -0.42, b.push), toward(kL, 0.55, b.push) -- one foot forward and the other one planted
	tR, kR = toward(tR, 0.28, b.push), toward(kR, 0.10, b.push)
	local reach = max(b.upper * cos(tL) + b.lower * cos(tL + kL), b.upper * cos(tR) + b.lower * cos(tR + kR))
	local drop = toward((b.upper + b.lower) - reach, b.hips.Y - 0.045 * S, b.sit)
	local sway = sin(n * 0.31) * 0.7 + sin(n * 0.83) * 0.3
	local lean = b.amp * (0.03 + b.run * 0.16) + b.crouch * 0.5 + b.sit * -0.12 + b.push * 0.26 - b.pull * 0.3
	local base = root * CFrame.new((sway * 0.006 + sin(f) * 0.012 * b.amp) * S * up, -drop, 0)
	local breath = 0.5 - 0.5 * cos((n % 4.2) / 4.2 * 2 * pi)
	local torso = base * about(b.hips, turn(lean + breath * 0.006, sin(f) * 0.07 * b.amp, -sway * 0.006 * up))
	local seg = {
		torso = torso,
		head = torso * about(b.neck, turn(0, b.yaw, 0) * turn(b.pitch - lean * 0.85 + b.sit * 0.35 + sin(n * 1.1) * 0.012, 0, 0)),
	}
	local arm = b.amp * (0.32 + b.run * 0.45)
	local function hinge(from, joint, a, half, far) -- the piece in between turns half as far
		seg[half] = from * about(joint, turn(a / 2, 0, 0))
		seg[far] = from * about(joint, turn(a, 0, 0))
		return seg[far]
	end
	hinge(torso, J.shoL, arm * sin(f) - b.crouch * 0.35 - b.sit * 0.5 - b.push * 1.0 - b.pull * 0.75, "spL", "uaL")
	hinge(seg.uaL, J.elbL, -b.amp * (0.18 + b.run * 1.0) - 0.1 * sin(f) * b.amp - b.crouch * 0.5 - b.sit * 0.9 - b.push * 0.85 + b.pull * 0.2, "elL", "faL")
	local loose = 1 - b.arm
	hinge(torso, J.shoR, -arm * sin(f) * (loose * 0.9 + 0.1) - b.crouch * 0.2 - b.arm * 0.12 - b.sit * 0.4 * loose - b.push * (loose + b.arm * 0.5), "spR", "uaR")
	hinge(seg.uaR, J.elbR, loose * (0.42 - b.run * 0.9) * (1 - b.push) + b.arm * (-0.18 + (b.pitch - lean) * 0.7), "elR", "faR")
	local function chain(side, t, kn)
		local th = hinge(base, J["hip" .. side], t, "hp" .. side, "th" .. side)
		local sh = hinge(th, J["knee" .. side], kn, "kn" .. side, "sh" .. side)
		hinge(sh, J["ank" .. side], -(t + kn) * toward(0.55 + 0.45 * b.crouch, 1, max(b.sit, b.push)), "an" .. side, "ft" .. side)
	end
	chain("L", tL, kL)
	chain("R", tR, kR)
	if s.reach and J.tip and b.push > 0.01 then -- the fingers end where the door begins
		local gap = root:PointToObjectSpace((seg.faL * CFrame.new(J.tip)).Position).Z
		local d = root:VectorToWorldSpace(Vector3.zAxis * (s.reach * S - gap) * b.push)
		for q, cf in seg do
			seg[q] = cf + d
		end
		torso = seg.torso
	end
	for _, q in b.parts do
		q.part.CFrame = (seg[q.seg] or torso) * q.offset
	end
	if b.seat then
		local low = b.sit > 0.5 and b.shows == "all"
		if low then
			b.seat.CFrame = base * CFrame.new(b.hips + Vector3.new(0, -0.02, 0.03) * S)
		end
		if low ~= b.low then
			b.low = low
			b.seat.Parent = if low then b.model else nil
		end
	end
	b.blink -= dt
	if b.blink < 0 then
		b.blink = 2.4 + math.random() * 3.6
	end
	local shut = b.blink < 0.11
	if shut ~= b.shut then
		b.shut = shut
		for _, l in b.lids do
			l.Transparency = if shut then 0 else 1
		end
	end
	return seg
end

function Body.grip(b, seg)
	return seg.faR * CFrame.new(b.J.grip) * Body.HOLD
end
Body.HOLD = CFrame.new(0.012 * S, -0.012 * S, 0.012 * S) * turn(-0.15, 0, 0)

-- Only the hand and forearm, held in front of the camera
function Body.hand(b, cf)
	local f = cf * turn(0, pi, 0) * turn(-0.62, 0, 0) * CFrame.new(-b.J.grip)
	for _, q in b.parts do
		if q.seg == "faR" then
			q.part.CFrame = f * q.offset
		end
	end
	return f * CFrame.new(b.J.grip) * Body.HOLD
end

-- show all of the body, only the hand, or nothing
function Body.show(b, what, parent)
	if b.shows == what then
		return
	end
	b.shows = what
	for _, q in b.parts do
		q.part.Parent = if what == "all" or (what == "hand" and q.seg == "faR") then b.model else nil
	end
	b.model.Parent = if what then parent else nil
end

return Body
