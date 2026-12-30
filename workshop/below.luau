-- under the floor: the cellar stairs, the boiler room and the old archive. And far away, the Tallow Road Home as it was in 1958.
-- Also the small things that lie somewhere else every shift: bottles and tins to throw, and packs of batteries
return function(X)
	local S, new, part, folder, roblox, moving, fixtures, out = X.S, X.new, X.part, X.folder, X.roblox, X.moving, X.fixtures, X.out
	local CFrame, Vector3, Color3, UDim2, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim2, roblox.Enum
	local M, pi = Enum.Material, math.pi
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local K = {
		brick = { rgb(92, 62, 52), M.Brick }, soot = { rgb(52, 42, 38), M.Brick }, concrete = { rgb(78, 78, 74), M.Concrete }, slab = { rgb(58, 58, 56), M.Concrete }, plaster = { rgb(118, 116, 102), M.Plaster },
		iron = { rgb(34, 35, 37), M.Metal }, iron2 = { rgb(46, 44, 42), M.CorrodedMetal }, rust = { rgb(92, 54, 36), M.CorrodedMetal }, steel = { rgb(112, 118, 120), M.Metal }, steel2 = { rgb(96, 102, 104), M.Metal },
		wood = { rgb(78, 58, 40), M.Wood }, dark = { rgb(46, 34, 26), M.Wood }, coal = { rgb(14, 14, 16), M.Slate }, ash = { rgb(112, 108, 102), M.Sand }, copper = { rgb(122, 78, 52), M.Metal }, brass = { rgb(150, 122, 62), M.Metal },
		paper = { rgb(206, 198, 172), M.SmoothPlastic }, card = { rgb(142, 122, 88), M.Cardboard }, card2 = { rgb(112, 98, 78), M.Cardboard }, card3 = { rgb(84, 92, 82), M.Cardboard }, green = { rgb(52, 74, 62), M.Metal },
		white = { rgb(204, 204, 196), M.SmoothPlastic }, black = { rgb(14, 14, 15), M.SmoothPlastic }, cloth = { rgb(150, 146, 134), M.Fabric }, bottle = { rgb(44, 78, 54), M.Glass, 0.25 }, clear = { rgb(170, 190, 190), M.Glass, 0.55 },
		tin = { rgb(140, 142, 138), M.Metal }, label = { rgb(170, 60, 44), M.SmoothPlastic }, red = { rgb(120, 30, 24), M.SmoothPlastic }, puddle = { rgb(12, 14, 16), M.SmoothPlastic }, batt = { rgb(196, 148, 40), M.SmoothPlastic },
		-- 1958
		boards = { rgb(96, 72, 50), M.WoodPlanks }, dado = { rgb(78, 96, 82), M.SmoothPlastic }, cream = { rgb(196, 186, 156), M.Plaster }, ticking = { rgb(190, 184, 164), M.Fabric }, blanket = { rgb(118, 112, 100), M.Fabric },
		blue = { rgb(72, 88, 112), M.Fabric }, pane = { rgb(18, 22, 30), M.Glass }, frame = { rgb(208, 204, 190), M.SmoothPlastic }, enamel = { rgb(214, 214, 204), M.SmoothPlastic }, stone = { rgb(150, 148, 138), M.Slate },
		skin = { rgb(206, 176, 156), M.SmoothPlastic }, hair = { rgb(214, 212, 204), M.SmoothPlastic }, tag = { rgb(204, 184, 138), M.SmoothPlastic }, brown = { rgb(70, 44, 26), M.Glass, 0.2 }, lino = { rgb(104, 96, 78), M.SmoothPlastic },
		-- the family's car
		paint = { rgb(74, 26, 28), M.SmoothPlastic }, paint2 = { rgb(88, 34, 34), M.SmoothPlastic }, tint = { rgb(28, 34, 38), M.Glass, 0.55 }, tyre = { rgb(18, 18, 19), M.Rubber }, seat = { rgb(58, 52, 46), M.Fabric }, lens = { rgb(228, 226, 212), M.Glass, 0.1 }, tail = { rgb(110, 18, 14), M.SmoothPlastic },
		mustard = { rgb(176, 132, 52), M.Fabric }, scarlet = { rgb(142, 40, 36), M.Fabric }, teal = { rgb(48, 96, 100), M.Fabric },
	}
	local n = 0
	local where, base = nil, 0
	local function put(k, cf, size, shape)
		local c = K[k] assert(c, k) n += 1
		local p = part({ Name = "Below", Color = c[1], Material = c[2], Transparency = c[3] or 0, CastShadow = not c[3], Size = Vector3.new(math.max(size.X, 0.02), math.max(size.Y, 0.02), math.max(size.Z, 0.02)), CFrame = cf, Shape = shape or Enum.PartType.Block }, where)
		if k == "puddle" then p.Reflectance, p.CastShadow = 0.45, false end
		return p
	end
	local function at(x, y, z, ry, rx, rz) return CFrame.new(x * S, (y + base) * S, z * S) * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	local function B(k, w, h, d, x, y, z, ry, rx, rz) return put(k, at(x, y, z, ry, rx, rz), Vector3.new(w * S, h * S, d * S)) end
	local function C(k, rad, len, x, y, z, ax) return put(k, at(x, y, z) * (if ax == "x" then CFrame.identity elseif ax == "z" then CFrame.Angles(0, pi / 2, 0) else CFrame.Angles(0, 0, pi / 2)), Vector3.new(len * S, rad * 2 * S, rad * 2 * S), Enum.PartType.Cylinder) end
	local function O(k, rad, x, y, z) return put(k, at(x, y, z), Vector3.one * rad * 2 * S, Enum.PartType.Ball) end
	local function sign(text, w, h, x, y, z, ry, bg, fg, font)
		local p = part({ Name = "Sign", Color = rgb(bg[1], bg[2], bg[3]), Material = M.SmoothPlastic, CastShadow = false, Size = Vector3.new(w * S, h * S, 0.02), CFrame = at(x, y, z, ry) }, where)
		local g = new("SurfaceGui", { Name = "Sign", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 110, LightInfluence = 1 }, p)
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.9, 0.84), Position = UDim2.fromScale(0.05, 0.08), Text = text, TextScaled = true, FontFace = roblox.Font.fromEnum(font or Enum.Font.SourceSansBold), TextColor3 = rgb(fg[1], fg[2], fg[3]) }, g)
		return p
	end
	-- a lamp the engine can dim: a folder in Fixtures with something called Tube and something that holds a light
	local function lamp(id, x, y, z, color, range, shade)
		local f = new("Folder", { Name = id }, fixtures)
		local was = where
		where = f
		local up = if id == "S1" then 0.35 elseif base == out.below.past then 3.0 - y else 2.6 - y -- the flex goes all the way up to the ceiling
		C("black", 0.006, up - 0.05, x, y + 0.025 + up / 2, z, "y") if id ~= "S1" then C("enamel", 0.045, 0.022, x, y + up - 0.011, z, "y") end
		if shade then
			local s = C("enamel", 0.2, 0.05, x, y + 0.06, z, "y") s.Name = "Shade"
		end
		local tube = O("white", 0.045, x, y, z)
		tube.Name, tube.Material, tube.CastShadow = "Tube", M.Neon, false
		local p = part({ Name = "Light", Transparency = 1, CastShadow = false, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = at(x, y - 0.1, z) }, f)
		new("PointLight", { Brightness = 1, Range = range or 24, Shadows = true, Color = color or rgb(255, 214, 160) }, p)
		where = was
	end
	local function thing(name) -- something that the story shows, hides or moves
		local m = new("Model", { Name = name }, moving)
		where = m
		return m
	end
	local function hinge(m, x, y, z, ry) new("CFrameValue", { Name = "Hinge", Value = at(x, y, z, ry) }, m) end

	-- ================= the cellar =================
	local low = out.below.low
	base = 0
	-- ---------- the stairs ----------
	where = folder("S")
	B("slab", 1.2, 0.2, 0.5, 9.0, -0.102, 6.65)
	for i = 0, 15 do
		local top = -(i + 1) * 0.1875
		B(if i % 2 == 0 then "slab" else "concrete", 1.2, 3.4 + top, 0.28, 9.0, (top - 3.4) / 2, 7.04 + i * 0.28) -- solid, all the way down
		B("iron2", 1.2, 0.012, 0.03, 9.0, top + 0.006, 6.915 + i * 0.28) -- a worn iron nosing
	end
	for _, x in { 8.3, 9.7 } do B("brick", 0.2, 6.0, 5.1, x, -0.3, 9.05) end
	B("slab", 1.6, 0.2, 0.9, 9.0, 2.7, 6.95) B("slab", 1.6, 0.2, 5.3, 9.0, 1.16, 9.45, 0, 0.6202)
	B("iron", 0.035, 0.035, 5.4, 8.46, -0.62, 9.15, 0, 0.5872) for i = 0, 4 do B("iron", 0.03, 0.03, 0.06, 8.43, 0.86 - i * 0.74, 6.95 + i * 1.1) end
	B("slab", 1.2, 0.3, 0.24, 9.0, low - 0.15, 11.5)
	sign("MIND YOUR HEAD", 0.5, 0.12, 9.0, 0.55, 8.69, pi, { 196, 158, 38 }, { 20, 20, 20 })
	lamp("S1", 9.0, 0.6, 9.75, rgb(255, 206, 150), 18)
	-- the cellar door: iron, with no window
	do
		local m = thing("doorS")
		B("iron", 1.06, 2.06, 0.05, 9.0, 1.03, 6.5) B("iron2", 0.98, 0.1, 0.064, 9.0, 0.45, 6.5) B("iron2", 0.98, 0.1, 0.064, 9.0, 1.65, 6.5)
		for _, y in { 0.25, 1.05, 1.85 } do B("iron2", 0.3, 0.06, 0.07, 8.63, y, 6.5) end
		for i = 0, 5 do for _, x in { 8.56, 9.44 } do O("iron2", 0.014, x, 0.2 + i * 0.34, 6.47) end end
		C("brass", 0.022, 0.12, 9.42, 1.02, 6.5, "z") B("brass", 0.05, 0.16, 0.012, 9.42, 1.02, 6.468)
		hinge(m, 8.47, 0, 6.5)
		where = folder("G")
		for _, x in { 8.43, 9.57 } do B("iron2", 0.07, 2.14, 0.16, x, 1.07, 6.5) end B("iron2", 1.21, 0.07, 0.16, 9.0, 2.14, 6.5)
		sign("CELLAR\nBOILER ROOM AND ARCHIVE", 0.62, 0.2, 9.0, 2.32, 6.385, pi, { 28, 30, 32 }, { 206, 200, 176 })
	end

	-- ---------- the shell of the boiler room and the archive ----------
	base = low
	where = folder("U")
	B("slab", 13.2, 0.3, 6.2, 7.0, -0.15, 14.6).Name = "Floor" B("slab", 13.2, 0.2, 6.2, 7.0, 2.7, 14.6).Name = "Ceiling"
	B("brick", 8.0, 2.6, 0.2, 4.4, 1.3, 11.6) B("brick", 4.0, 2.6, 0.2, 11.6, 1.3, 11.6) B("brick", 0.2, 2.6, 6.2, 13.5, 1.3, 14.6) B("brick", 13.2, 2.6, 0.2, 7.0, 1.3, 17.6) B("brick", 0.2, 2.6, 6.2, 0.5, 1.3, 14.6)
	B("brick", 0.2, 2.6, 2.3, 6.5, 1.3, 12.85) B("brick", 0.2, 2.6, 2.1, 6.5, 1.3, 16.45) B("brick", 0.2, 0.6, 1.4, 6.5, 2.3, 14.7)
	for _, z in { 13.97, 15.43 } do B("iron", 0.09, 2.0, 0.06, 6.5, 1.0, z) end B("iron2", 0.3, 0.3, 1.62, 6.73, 2.15, 14.7)
	-- pipes under the ceiling, and where the damp comes through
	C("copper", 0.05, 6.6, 9.95, 2.42, 12.5, "x") C("iron2", 0.07, 5.6, 12.9, 2.38, 14.6, "z") C("copper", 0.035, 5.2, 7.6, 2.46, 14.6, "z") C("iron2", 0.07, 1.0, 12.9, 1.9, 13.0, "y")
	for _, x in { 8.0, 10.4, 12.2 } do C("iron", 0.065, 0.03, x, 2.42, 12.5, "x") end C("red", 0.09, 0.02, 11.3, 2.3, 12.5, "y") C("iron", 0.012, 0.12, 11.3, 2.36, 12.5, "y")
	for _, d in { { 9.1, 15.6, 0.55 }, { 9.55, 15.85, 0.38 }, { 8.7, 15.35, 0.3 }, { 7.9, 13.2, 0.42 }, { 7.75, 13.6, 0.26 } } do C("puddle", d[3], 0.006, d[1], 0.003, d[2], "y") end C("iron2", 0.14, 0.012, 9.2, 0.006, 14.3, "y")
	lamp("U1", 8.5, 2.2, 14.6, rgb(255, 204, 144), 22) lamp("U2", 11.2, 2.2, 13.3, rgb(255, 204, 144), 20)
	-- ---------- the boiler ----------
	local function round(k, x0, x1, y1, z0, z1) -- the iron front and the brickwork go round the mouth of the fire
		for _, b in { { 0, 0.41, z0, z1 }, { 0.91, y1, z0, z1 }, { 0.41, 0.91, z0, 14.43 }, { 0.41, 0.91, 14.97, z1 } } do B(k, x1 - x0, b[2] - b[1], b[4] - b[3], (x0 + x1) / 2, (b[1] + b[2]) / 2, (b[3] + b[4]) / 2) end
	end
	round("iron", 10.93, 11.03, 1.9, 13.85, 15.55) round("soot", 11.03, 11.5, 1.5, 13.4, 16.0) B("soot", 1.9, 1.5, 2.6, 12.45, 0.75, 14.7) B("coal", 0.02, 0.5, 0.54, 11.49, 0.66, 14.7)
	C("iron", 0.7, 2.3, 12.25, 1.85, 14.7, "x") C("iron2", 0.72, 0.06, 11.06, 1.85, 14.7, "x")
	C("iron", 0.17, 0.5, 13.0, 2.35, 14.7, "y") B("iron2", 0.05, 0.2, 0.5, 10.91, 0.18, 14.7) B("brass", 0.03, 0.04, 0.16, 10.88, 0.18, 14.7)
	C("brass", 0.11, 0.04, 10.92, 1.5, 14.7, "x") C("white", 0.09, 0.045, 10.92, 1.5, 14.7, "x") B("black", 0.05, 0.075, 0.006, 10.895, 1.475, 14.685, 0, 0, 0) C("brass", 0.012, 0.3, 10.92, 1.5, 15.25, "y") C("clear", 0.016, 0.26, 10.91, 1.5, 15.25, "y")
	sign("WHITTLE & SONS\nBOILERMAKERS 1931", 0.36, 0.13, 10.925, 1.82, 14.7, -pi / 2, { 122, 98, 50 }, { 28, 24, 18 })
	for i = 0, 3 do O("iron2", 0.02, 10.925, 0.5 + i * 0.36, 13.95) O("iron2", 0.02, 10.925, 0.5 + i * 0.36, 15.45) end
	do -- the fire door, shut and then open
		local m = thing("fireShut")
		B("iron2", 0.05, 0.56, 0.6, 10.9, 0.66, 14.7) B("iron", 0.03, 0.06, 0.2, 10.87, 0.66, 14.48) for _, y in { 0.48, 0.84 } do B("iron", 0.04, 0.05, 0.1, 10.89, y, 15.02) end
		hinge(m, 10.9, 0.66, 14.7)
		m = thing("fireOpen")
		B("iron2", 0.6, 0.56, 0.05, 10.62, 0.66, 15.02, 0.16) B("iron", 0.2, 0.06, 0.03, 10.4, 0.66, 14.99, 0.16)
		B("ash", 0.5, 0.14, 0.52, 11.21, 0.48, 14.7) O("ash", 0.09, 11.02, 0.5, 14.6) O("ash", 0.13, 11.24, 0.47, 14.8) O("ash", 0.11, 11.3, 0.5, 14.58) B("brass", 0.05, 0.012, 0.03, 11.0, 0.558, 14.78, 0.5) B("brass", 0.03, 0.012, 0.03, 10.99, 0.558, 14.86, 1.1) B("paper", 0.05, 0.004, 0.07, 11.0, 0.556, 14.7, 0.3)
		hinge(m, 10.9, 0.66, 14.7)
		m = thing("fire") -- alight, with nobody to have lit it
		for i, f in { { 11.3, 14.7, 0.4, 0.13, 255, 150, 46 }, { 11.26, 14.55, 0.3, 0.11, 255, 116, 32 }, { 11.24, 14.85, 0.29, 0.1, 255, 122, 34 }, { 11.16, 14.63, 0.19, 0.07, 255, 184, 84 }, { 11.17, 14.77, 0.24, 0.075, 255, 176, 72 }, { 11.38, 14.58, 0.35, 0.12, 236, 82, 22 }, { 11.38, 14.83, 0.33, 0.12, 236, 82, 22 } } do
			local p = part({ Name = "Flame", Color = rgb(f[5], f[6], f[7]), Material = M.Neon, Transparency = 0.12 + i * 0.03, CastShadow = false, Size = Vector3.new(f[4] * S, f[3] * S, f[4] * S), CFrame = at(f[1], 0.52 + f[3] / 2, f[2]) }, m)
			new("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
		end
		for i = 0, 8 do part({ Name = "Ember", Shape = Enum.PartType.Ball, Color = rgb(255, 70 + i * 7, 18), Material = M.Neon, CastShadow = false, Size = Vector3.one * (0.05 + i % 3 * 0.014) * S, CFrame = at(11.06 + i * 5 % 9 * 0.04, 0.55, 14.5 + i * 0.05) }, m) end
		local f = part({ Name = "Fire", Transparency = 1, CastShadow = false, Size = Vector3.one * 0.1, CFrame = at(11.12, 0.74, 14.7) }, m)
		new("PointLight", { Brightness = 2.6, Range = 24, Color = rgb(255, 128, 52), Shadows = true }, f)
		hinge(m, 11.0, 0.66, 14.7)
	end
	where = folder("U")
	-- ---------- coal, bench, lockers, barrow, fire irons ----------
	B("soot", 1.9, 1.0, 0.12, 12.45, 0.5, 16.46) B("soot", 0.12, 1.0, 1.04, 11.56, 0.5, 16.98)
	for _, c in { { 12.2, 0.2, 17.0, 0.42 }, { 12.9, 0.26, 17.1, 0.4 }, { 12.6, 0.2, 16.8, 0.34 }, { 11.95, 0.14, 16.75, 0.24 }, { 13.1, 0.14, 16.72, 0.22 } } do O("coal", c[4], c[1], c[2], c[3]) end
	for i = 0, 6 do B("coal", 0.11, 0.08, 0.1, 11.2 - (i % 3) * 0.16, 0.04, 16.6 + i * 0.12, i * 0.9) end
	B("wood", 2.6, 0.06, 0.65, 11.6, 0.9, 12.03) B("dark", 2.5, 0.04, 0.55, 11.6, 0.3, 12.03) for _, x in { 10.38, 12.82 } do for _, z in { 11.78, 12.28 } do B("dark", 0.07, 0.87, 0.07, x, 0.435, z) end end
	B("iron", 0.16, 0.14, 0.2, 12.5, 1.0, 12.2) B("iron", 0.05, 0.1, 0.3, 12.5, 1.05, 12.3) C("iron2", 0.012, 0.22, 12.5, 1.04, 12.42, "x")
	B("paper", 0.3, 0.022, 0.22, 11.47, 0.942, 12.02, 0.12) B("dark", 0.31, 0.006, 0.23, 11.47, 0.932, 12.02, 0.12) B("black", 0.2, 0.002, 0.012, 11.47, 0.955, 11.98, 0.12)
	C("brass", 0.05, 0.14, 10.7, 1.0, 11.95, "y") C("clear", 0.045, 0.12, 10.7, 1.13, 11.95, "y") C("brass", 0.03, 0.03, 10.7, 1.2, 11.95, "y") C("iron", 0.004, 0.12, 10.7, 1.27, 11.95, "y")
	for i = 0, 2 do B("steel2", 0.02, 0.006, 0.2 + i * 0.03, 11.9 + i * 0.07, 0.935, 11.95, 0.3 + i * 0.2) end C("tin", 0.045, 0.1, 12.15, 0.98, 12.2, "y") C("iron", 0.006, 0.09, 12.15, 1.06, 12.24, "y")
	for i = 0, 2 do B("green", 0.45, 1.8, 0.5, 6.83, 0.9, 12.17 + i * 0.53) B("iron", 0.012, 0.1, 0.02, 7.06, 1.0, 12.3 + i * 0.53) for j = 0, 3 do B("iron", 0.006, 0.01, 0.22, 7.058, 1.55 + j * 0.04, 12.17 + i * 0.53) end end
	B("rust", 0.9, 0.06, 0.56, 8.0, 0.36, 16.85, 0, 0, 0.1) B("rust", 0.9, 0.24, 0.04, 8.0, 0.5, 16.58, 0, 0.25, 0.1) B("rust", 0.9, 0.24, 0.04, 8.0, 0.5, 17.12, 0, -0.25, 0.1) B("ash", 0.7, 0.1, 0.44, 8.0, 0.44, 16.85, 0, 0, 0.1)
	C("iron", 0.17, 0.06, 7.48, 0.17, 16.85, "z") for _, z in { 16.62, 17.08 } do B("dark", 0.9, 0.035, 0.035, 8.35, 0.42, z, 0, 0, 0.18) B("iron", 0.03, 0.34, 0.03, 8.42, 0.17, z) end
	B("iron", 1.0, 0.03, 0.03, 9.7, 1.72, 17.47) for i = 0, 2 do B("iron", 0.02, 0.05, 0.05, 9.3 + i * 0.4, 1.7, 17.44) end
	C("iron", 0.011, 1.25, 9.7, 1.05, 17.43, "y") B("iron", 0.16, 0.2, 0.014, 9.7, 0.36, 17.43) C("iron", 0.011, 1.3, 10.1, 1.03, 17.43, "y") for i = -2, 2 do B("iron", 0.01, 0.1, 0.01, 10.1 + i * 0.035, 0.36, 17.43) end B("iron", 0.17, 0.012, 0.012, 10.1, 0.41, 17.43)
	do -- the long fire iron, on its hook and then under the shutter
		local m = thing("iron")
		C("iron2", 0.012, 1.35, 9.3, 1.02, 17.43, "y") B("iron2", 0.012, 0.012, 0.09, 9.3, 0.35, 17.39) O("iron2", 0.022, 9.3, 1.7, 17.43)
		hinge(m, 9.3, 1.0, 17.43)
		m = thing("ironW")
		B("iron2", 0.024, 0.024, 1.35, 6.5, 0.94, 14.2, 0, 1.25) O("iron2", 0.022, 6.5, 0.3, 14.0)
		hinge(m, 6.5, 0.9, 14.2)
	end
	where = folder("U")
	C("iron", 0.012, 1.45, 6.68, 1.3, 13.75, "y") C("iron", 0.012, 1.45, 6.68, 1.3, 13.69, "y") C("iron2", 0.07, 0.04, 6.68, 2.08, 13.72, "x") C("iron", 0.018, 0.1, 6.64, 2.08, 13.72, "x") B("iron", 0.012, 0.16, 0.1, 6.606, 2.08, 13.72) O("iron2", 0.035, 6.68, 0.56, 13.75)
	sign("HOLD CHAIN TO RAISE", 0.72, 0.11, 6.888, 2.17, 14.7, pi / 2, { 196, 158, 38 }, { 20, 20, 20 })
	do -- the shutter: steel slats, down to the floor
		local m = thing("doorV")
		for i = 0, 9 do B(if i % 2 == 0 then "steel" else "steel2", 0.04, 0.2, 1.4, 6.5, 0.1 + i * 0.2, 14.7) end
		B("iron", 0.06, 0.05, 1.42, 6.5, 0.025, 14.7) B("iron2", 0.03, 0.08, 0.2, 6.53, 0.6, 14.7)
		hinge(m, 6.5, 0, 14.7)
	end

	-- ---------- the old archive ----------
	where = folder("V")
	for _, w in { { 5.9, 2.6, 0.012, 3.55, 1.3, 11.706 }, { 5.9, 2.6, 0.012, 3.55, 1.3, 17.494 }, { 0.012, 2.6, 5.8, 0.606, 1.3, 14.6 }, { 0.012, 2.6, 2.3, 6.394, 1.3, 12.85 }, { 0.012, 2.6, 2.1, 6.394, 1.3, 16.45 }, { 0.012, 0.6, 1.4, 6.394, 2.3, 14.7 } } do B("plaster", table.unpack(w)) end
	B("lino", 5.9, 0.006, 5.9, 3.55, 0.003, 14.6).Name = "Floor"
	lamp("V1", 2.9, 2.2, 14.5, rgb(236, 226, 200), 20, true)
	B("iron", 0.07, 0.5, 0.1, 6.36, 1.25, 15.72) C("red", 0.02, 0.2, 6.3, 1.42, 15.72, "x") O("red", 0.03, 6.2, 1.42, 15.72) sign("LATCH", 0.2, 0.08, 6.385, 1.62, 15.72, -pi / 2, { 196, 198, 190 }, { 24, 26, 30 })
	local function files(x, z0, z1, y, deep, seed) -- box files standing in a row
		math.randomseed(seed)
		local z = z0
		while z < z1 - 0.12 do
			local w = 0.08 + math.random() * 0.26
			if z + w > z1 then w = z1 - z end
			if math.random() < 0.86 then
				local h = 0.26 + math.random() * 0.1
				B(({ "card", "card", "card2", "card3" })[math.random(4)], deep, h, w - 0.012, x, y + h / 2, z + w / 2)
				if w > 0.16 and math.random() < 0.6 then B("paper", 0.004, 0.06, w * 0.5, x + (if x < 1.2 then 1 else -1) * (deep / 2 + 0.002) * (if seed % 2 == 0 then 1 else -1), y + h * 0.6, z + w / 2) end
			end
			z += w
		end
	end
	local function rack(x0, x1, z0, z1, seed)
		local x = (x0 + x1) / 2
		for _, z in { z0 + 0.02, (z0 + z1) / 2, z1 - 0.02 } do for _, px in { x0 + 0.015, x1 - 0.015 } do B("iron2", 0.03, 2.0, 0.03, px, 1.0, z) end end
		for i, y in { 0.1, 0.56, 1.02, 1.48, 1.94 } do
			B("steel2", x1 - x0, 0.025, z1 - z0, x, y, (z0 + z1) / 2)
			if i < 5 then files(x, z0 + 0.06, z1 - 0.06, y + 0.013, x1 - x0 - 0.08, seed + i) end
		end
	end
	rack(1.7, 2.1, 12.6, 16.2, 40) rack(3.7, 4.1, 12.6, 15.4, 60) rack(0.61, 0.95, 11.9, 17.3, 81)
	for i, b in { { 4.6, 15.9, 0.3 }, { 4.95, 16.2, 1.1 }, { 4.4, 16.4, 2.0 }, { 5.0, 16.65, 0.7 } } do B(if i % 2 == 0 then "card" else "card2", 0.3, 0.09, 0.36, b[1], 0.05, b[2], b[3]) end B("paper", 0.21, 0.004, 0.3, 4.72, 0.006, 16.52, 0.4) B("paper", 0.21, 0.004, 0.3, 5.3, 0.006, 16.1, 1.9)
	-- the safe
	B("iron", 0.9, 1.8, 0.5, 3.0, 0.9, 17.25) B("iron2", 0.96, 0.08, 0.54, 3.0, 0.04, 17.25) B("iron2", 0.96, 0.06, 0.54, 3.0, 1.83, 17.25)
	do
		local m = thing("safeShut")
		B("iron2", 0.78, 1.6, 0.04, 3.0, 0.95, 16.985) C("brass", 0.085, 0.03, 3.2, 0.95, 16.95, "z") for a = 0, 2 do B("brass", 0.012, 0.2, 0.012, 3.2, 0.95, 16.935, 0, 0, a * pi / 3) end
		for i = 0, 3 do C("brass", 0.034, 0.05, 2.78 + i * 0.085, 1.25, 16.95, "x") end B("iron", 0.4, 0.1, 0.02, 2.905, 1.25, 16.965)
		for _, y in { 0.4, 1.5 } do C("iron", 0.02, 0.14, 2.63, y, 16.975, "y") end
		sign("MARROW & PIKE\nSAFE MAKERS", 0.24, 0.09, 3.0, 1.62, 16.962, pi, { 122, 98, 50 }, { 28, 24, 18 })
		hinge(m, 3.0, 0.95, 16.985)
		m = thing("safeOpen")
		B("black", 0.76, 1.56, 0.012, 3.0, 0.95, 17.0) B("iron2", 0.78, 1.6, 0.04, 2.5, 0.95, 16.62, 1.2) for _, y in { 0.62, 1.12 } do B("iron", 0.74, 0.02, 0.3, 3.0, y, 17.12) end
		B("card", 0.34, 0.1, 0.26, 2.88, 0.68, 17.1) B("paper", 0.3, 0.02, 0.22, 2.88, 0.74, 17.1, 0.1) B("paper", 0.23, 0.004, 0.11, 3.2, 0.632, 17.08, 0.3) B("label", 0.02, 0.005, 0.024, 3.28, 0.633, 17.05, 0.3)
		hinge(m, 3.0, 0.95, 16.985)
	end
	where = folder("V")
	do -- four figures on the safe door, that only the camera can see
		local p = part({ Name = "safeNum", Transparency = 1, CastShadow = false, Size = Vector3.new(0.66 * S, 0.3 * S, 0.02), CFrame = at(3.0, 0.62, 16.955, pi) }, moving)
		local g = new("SurfaceGui", { Name = "Sign", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 90, LightInfluence = 0, Brightness = 1.4 }, p)
		new("TextLabel", { Name = "Num", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", TextScaled = true, FontFace = roblox.Font.fromEnum(Enum.Font.PermanentMarker), TextColor3 = rgb(214, 226, 222), TextTransparency = 0.08, Rotation = -4 }, g)
	end
	-- the desk, a typewriter with a sheet still in it, and the camera over the door
	B("dark", 1.5, 0.05, 0.7, 5.05, 0.74, 12.05) for _, x in { 4.36, 5.74 } do B("dark", 0.06, 0.72, 0.62, x, 0.36, 12.05) end B("dark", 1.4, 0.4, 0.03, 5.05, 0.5, 11.74)
	B("black", 0.36, 0.1, 0.32, 5.1, 0.815, 12.02) B("black", 0.3, 0.08, 0.14, 5.1, 0.9, 11.93) C("black", 0.03, 0.4, 5.1, 0.93, 11.9, "x") B("paper", 0.22, 0.2, 0.004, 5.1, 1.02, 11.9, 0, 0.2)
	for i = 0, 3 do for j = 0, 9 do C("white", 0.009, 0.006, 4.975 + j * 0.028 + (i % 2) * 0.014, 0.845 + i * 0.011, 12.15 - i * 0.03, "y") end end
	C("brass", 0.05, 0.02, 4.55, 0.775, 12.2, "y") C("brass", 0.008, 0.3, 4.55, 0.93, 12.2, "y") C("green", 0.1, 0.07, 4.55, 1.1, 12.2, "y")
	B("iron", 0.12, 0.09, 0.2, 3.0, 2.34, 11.84, 0, 0.25) C("black", 0.028, 0.06, 3.0, 2.3, 11.96, "z") B("iron", 0.03, 0.1, 0.03, 3.0, 2.44, 11.76) O("red", 0.008, 3.05, 2.37, 11.93)
	B("wood", 0.42, 0.03, 0.34, 5.4, 0.3, 14.3, 0.3) for _, d in { { -0.18, -0.14 }, { 0.18, -0.14 }, { -0.18, 0.14 }, { 0.18, 0.14 } } do B("wood", 0.03, 0.3, 0.03, 5.4 + d[1] * math.cos(0.3) + d[2] * math.sin(0.3), 0.15, 14.3 - d[1] * math.sin(0.3) + d[2] * math.cos(0.3)) end

	-- ================= what lies somewhere else every shift =================
	base = 0
	for i, alts in out.moves.batt do
		local s = alts[1]
		local m = thing("batt" .. i)
		local cf = CFrame.new(s[2] * S, s[3] * S, s[4] * S) * CFrame.Angles(0, s[5], 0)
		local function on(k, w, h, d, x, y, z, shape) return put(k, cf * CFrame.new(x * S, y * S, z * S) * (if shape then CFrame.Angles(0, pi / 2, 0) else CFrame.identity), Vector3.new(w * S, h * S, d * S), shape) end
		on("paper", 0.11, 0.004, 0.07, 0, 0.002, 0) -- a card, and two fat batteries held to it
		for _, z in { -0.017, 0.017 } do on("batt", 0.09, 0.03, 0.03, 0, 0.019, z, Enum.PartType.Cylinder) on("black", 0.012, 0.031, 0.031, -0.04, 0.019, z, Enum.PartType.Cylinder) on("steel", 0.008, 0.012, 0.012, 0.049, 0.019, z, Enum.PartType.Cylinder) end
		new("CFrameValue", { Name = "Hinge", Value = cf }, m)
	end
	for i, alts in out.moves.throw do
		local s, kind = alts[1], out.moves.kinds[i]
		local m = thing("throw" .. i)
		local cf = CFrame.new(s[2] * S, s[3] * S, s[4] * S) * CFrame.Angles(0, s[5], 0)
		local function up(k, rad, h, y) return put(k, cf * CFrame.new(0, y * S, 0) * CFrame.Angles(0, 0, pi / 2), Vector3.new(h * S, rad * 2 * S, rad * 2 * S), Enum.PartType.Cylinder) end
		if kind == "bottle" then
			up("bottle", 0.036, 0.17, 0.085) up("bottle", 0.014, 0.08, 0.205) up("tin", 0.016, 0.012, 0.246) up("paper", 0.0364, 0.06, 0.08)
		elseif kind == "tin" then
			up("tin", 0.045, 0.11, 0.055) up("label", 0.0455, 0.07, 0.055) up("tin", 0.047, 0.008, 0.112)
		elseif kind == "jar" then
			up("clear", 0.042, 0.12, 0.06) up("tin", 0.044, 0.014, 0.127) up("paper", 0.0424, 0.036, 0.06)
		else
			up("enamel", 0.04, 0.085, 0.0425) up("black", 0.041, 0.006, 0.083) put("enamel", cf * CFrame.new(0.052 * S, 0.045 * S, 0), Vector3.new(0.028 * S, 0.05 * S, 0.012 * S))
		end
		new("CFrameValue", { Name = "Hinge", Value = cf }, m)
	end

	-- ================= the Tallow Road Home, November 1958 =================
	base = out.below.past
	where = folder("T")
	B("boards", 22.4, 0.3, 6.8, -51, -0.15, 33.2).Name = "Floor" B("cream", 22.4, 0.2, 6.8, -51, 3.1, 33.2).Name = "Ceiling"
	local function wall(x0, z0, x1, z1) -- green to the dado rail, cream above
		local w, d = math.max(0.2, x1 - x0), math.max(0.2, z1 - z0)
		B("dado", w, 1.15, d, (x0 + x1) / 2, 0.575, (z0 + z1) / 2) B("cream", w, 1.85, d, (x0 + x1) / 2, 2.075, (z0 + z1) / 2) B("dark", w + 0.03, 0.05, d + 0.03, (x0 + x1) / 2, 1.17, (z0 + z1) / 2)
	end
	wall(-62.2, 29.8, -39.8, 30) wall(-58.2, 36.4, -39.8, 36.6) wall(-62.2, 34.5, -58, 34.7) wall(-62.2, 30, -62, 34.5) wall(-58.1, 30, -57.9, 32.4) wall(-58.1, 33.6, -57.9, 36.4) wall(-44.1, 30, -43.9, 32.4) wall(-44.1, 34.0, -43.9, 36.4) wall(-40, 30, -39.8, 36.4)
	B("cream", 0.2, 0.9, 1.2, -58, 2.55, 33.0) B("cream", 0.2, 0.9, 1.6, -44, 2.55, 33.2)
	for _, d in { { -58, 32.4, 33.6 }, { -44, 32.4, 34.0 } } do for _, z in { d[2], d[3] } do B("dark", 0.26, 2.1, 0.07, d[1], 1.05, z) end B("dark", 0.26, 0.07, d[3] - d[2], d[1], 2.1, (d[2] + d[3]) / 2) end
	-- tall windows, dark by this hour, with the curtains half drawn
	for _, w in { { -55.8, 30.005, 0 }, { -51.4, 30.005, 0 }, { -47.0, 30.005, 0 }, { -55.8, 36.395, pi }, { -51.4, 36.395, pi }, { -47.0, 36.395, pi } } do
		local x, z, s = w[1], w[2], if w[3] == 0 then 1 else -1
		B("pane", 0.9, 1.5, 0.012, x, 2.0, z) B("frame", 1.0, 0.06, 0.05, x, 2.77, z + s * 0.02) B("frame", 1.0, 0.06, 0.05, x, 1.23, z + s * 0.02) B("frame", 1.06, 0.05, 0.12, x, 1.2, z + s * 0.05)
		for _, dx in { -0.48, 0, 0.48 } do B("frame", 0.05, 1.56, 0.05, x + dx, 2.0, z + s * 0.02) end B("frame", 0.9, 0.04, 0.04, x, 2.0, z + s * 0.02)
		B("blue", 0.26, 1.7, 0.05, x - 0.56, 2.0, z + s * 0.07) B("blue", 0.26, 1.7, 0.05, x + 0.56, 2.0, z + s * 0.07) C("brass", 0.012, 1.5, x, 2.862, z + s * 0.07, "x") for _, dx in { -0.72, 0.72 } do B("brass", 0.02, 0.03, 0.075, x + dx, 2.862, z + s * 0.035) O("brass", 0.02, x + dx * 1.05, 2.862, z + s * 0.07) end
	end
	for i, l in { { -55.5, 33.2 }, { -51, 33.2 }, { -46.5, 33.2 } } do lamp("T" .. i, l[1], 2.45, l[2], rgb(255, 214, 160), 26, true) end
	-- eleven beds
	for i, b in out.below.beds do
		local x, north = b[1], b[2] == "n"
		local head, s = if north then 30.08 else 36.32, if north then 1 else -1
		local mid = head + s * 0.98
		for _, dx in { -0.43, 0.43 } do B("iron", 0.035, 1.1, 0.035, x + dx, 0.55, head) B("iron", 0.035, 0.8, 0.035, x + dx, 0.4, head + s * 1.96) end
		B("iron", 0.86, 0.03, 0.03, x, 1.08, head) B("iron", 0.86, 0.03, 0.03, x, 0.78, head + s * 1.96) for j = -2, 2 do B("iron", 0.015, 0.5, 0.015, x + j * 0.14, 0.82, head) end
		B("iron", 0.86, 0.04, 1.96, x, 0.38, mid) B("ticking", 0.84, 0.14, 1.9, x, 0.47, mid)
		B("tag", 0.09, 0.05, 0.004, x, 0.742, head + s * 1.977) -- the name, tied to the rail
		if i == out.below.vane then
			-- Mrs. Vane. Simple shapes at first, and then the real blanket, the real pillow and herself
			local home, foot = where, 34.7
			local m = thing("VaneBlanket")
			B("blanket", 0.86, 0.1, 1.0, x, 0.58, 35.05) B("white", 0.86, 0.03, 0.22, x, 0.63, 35.62) B("blanket", 0.44, 0.13, 0.9, x, 0.62, 35.1) -- she is very small under it
			new("StringValue", { Name = "Sheet", Value = "SheetVane" }, m) hinge(m, x, 0.54, foot)
			m = thing("VanePillow")
			B("white", 0.6, 0.12, 0.38, x, 0.6, 36.06)
			new("StringValue", { Name = "Sheet", Value = "SheetPillow" }, m) hinge(m, x, 0.54, 36.06)
			m = thing("Vane")
			O("skin", 0.085, x, 0.74, 36.06) O("hair", 0.088, x, 0.735, 36.085)
			new("CFrameValue", { Name = "Hinge", Value = CFrame.fromMatrix(at(x, 0.54 + 0.0478, foot).Position, Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0)) }, m) -- lying on her back
			where = home
			B("dark", 0.4, 0.7, 0.4, x - 0.72, 0.35, head + s * 0.3) C("brass", 0.045, 0.02, x - 0.72, 0.71, head + s * 0.3, "y") C("brass", 0.008, 0.2, x - 0.72, 0.81, head + s * 0.3, "y") C("cream", 0.09, 0.11, x - 0.72, 0.95, head + s * 0.3, "y")
			local p = part({ Name = "Glow", Transparency = 1, CastShadow = false, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = at(x - 0.72, 0.95, head + s * 0.3) }, where)
			new("PointLight", { Range = 9, Brightness = 0.9, Color = rgb(255, 206, 150), Shadows = false }, p)
		else
			B("blanket", 0.7, 0.12, 0.4, x, 0.6, head + s * 1.6) B("ticking", 0.5, 0.09, 0.32, x, 0.585, head + s * 0.28) -- stripped: a folded blanket and a bare pillow
			for j = -3, 3 do B("blue", 0.012, 0.142, 1.9, x + j * 0.12, 0.47, mid) end
		end
	end
	do -- a glass of water, once she has it
		local m = thing("glass58")
		local x, z = out.below.beds[out.below.vane][1] - 0.72, 36.32 - 0.18
		C("clear", 0.03, 0.09, x + 0.1, 0.745, z, "y") C("clear", 0.027, 0.05, x + 0.1, 0.73, z, "y")
		hinge(m, x + 0.1, 0.745, z)
	end
	where = folder("T")
	for _, x in { -55.8, -51.4, -47.0 } do for j = 0, 5 do B("enamel", 0.05, 0.5, 0.1, x - 0.2 + j * 0.08, 0.35, 30.1) end for _, y in { 0.16, 0.54 } do C("enamel", 0.022, 0.5, x, y, 30.1, "x") end for _, dx in { -0.2, 0.2 } do B("enamel", 0.03, 0.12, 0.07, x + dx, 0.06, 30.1) end C("copper", 0.012, 0.16, x + 0.27, 0.08, 30.1, "y") end
	B("dark", 1.6, 0.05, 0.6, -51, 0.74, 33.2) for _, d in { { -0.7, -0.24 }, { 0.7, -0.24 }, { -0.7, 0.24 }, { 0.7, 0.24 } } do B("dark", 0.05, 0.72, 0.05, -51 + d[1], 0.36, 33.2 + d[2]) end
	C("enamel", 0.07, 0.16, -51, 0.85, 33.2, "y") O("dado", 0.07, -51, 1.02, 33.2) O("cream", 0.04, -50.94, 1.1, 33.22) O("cream", 0.04, -51.07, 1.08, 33.17)
	sign("TALLOW ROAD HOME\nFOR THE AGED\nCounty Board of Guardians", 0.9, 0.4, -57.89, 2.0, 34.6, pi / 2, { 44, 52, 46 }, { 206, 200, 176 })
	-- ---------- the kitchen ----------
	where = folder("N")
	B("lino", 3.9, 0.006, 6.3, -42, 0.003, 33.2).Name = "Floor"
	lamp("N1", -42, 2.45, 33.2, rgb(255, 214, 160), 22, true)
	B("dark", 0.72, 0.86, 5.3, -40.38, 0.43, 32.95) B("wood", 0.76, 0.05, 5.3, -40.38, 0.885, 32.95)
	B("stone", 0.62, 0.22, 0.95, -40.4, 0.86, 32.7) B("black", 0.5, 0.02, 0.8, -40.4, 0.965, 32.7) C("brass", 0.014, 0.3, -40.12, 1.12, 32.7, "y") C("brass", 0.014, 0.18, -40.2, 1.27, 32.7, "x") C("brass", 0.014, 0.07, -40.29, 1.24, 32.7, "y")
	C("iron", 0.03, 0.5, -40.12, 1.2, 33.0, "y") B("iron", 0.03, 0.03, 0.4, -40.12, 1.44, 33.18, 0, -0.4) O("iron", 0.03, -40.12, 1.36, 33.36)
	B("iron", 0.7, 0.9, 1.4, -40.38, 0.45, 34.8) B("iron2", 0.72, 0.03, 1.44, -40.38, 0.915, 34.8) for _, z in { 34.5, 35.1 } do C("iron", 0.11, 0.012, -40.4, 0.935, z, "y") end C("iron", 0.09, 1.9, -40.2, 1.9, 35.3, "y") B("iron2", 0.02, 0.3, 0.4, -40.74, 0.5, 34.8)
	C("iron", 0.11, 0.2, -40.4, 1.04, 34.5, "y") C("iron", 0.005, 0.2, -40.4, 1.19, 34.5, "x") for _, s in { -1, 1 } do C("iron", 0.005, 0.06, -40.4 + s * 0.097, 1.162, 34.5, "y") end -- a kettle
	B("dark", 0.2, 0.03, 1.5, -40.12, 1.34, 31.25) for i = 0, 10 do C("enamel", 0.035, 0.07, -40.19, 1.25, 30.66 + i * 0.118, "y") B("iron", 0.012, 0.03, 0.012, -40.19, 1.31, 30.66 + i * 0.118) end
	B("wood", 1.0, 0.05, 1.4, -42.2, 0.74, 33.2) for _, d in { { -0.42, -0.6 }, { 0.42, -0.6 }, { -0.42, 0.6 }, { 0.42, 0.6 } } do B("wood", 0.06, 0.72, 0.06, -42.2 + d[1], 0.36, 33.2 + d[2]) end
	C("enamel", 0.08, 0.13, -42.2, 0.83, 33.0, "y") C("enamel", 0.012, 0.1, -42.1, 0.85, 33.0, "x") for i = 0, 2 do C("enamel", 0.035, 0.06, -42.35 + i * 0.12, 0.8, 33.5, "y") end B("blue", 0.5, 0.006, 0.3, -42.2, 0.768, 33.4, 0.2)
	sign("COUNTY BOARD OF GUARDIANS\n\nThe water of this Home was tested\nin August 1958 and PASSED.\n\nH. Voss, Medical Examiner", 0.8, 0.6, -43.89, 1.55, 31.1, pi / 2, { 206, 200, 176 }, { 28, 26, 22 }, Enum.Font.SourceSans)
	-- ---------- the matron's office ----------
	where = folder("F")
	B("lino", 3.9, 0.006, 4.4, -60, 0.003, 32.25).Name = "Floor"
	lamp("F1", -60, 2.45, 32.3, rgb(255, 214, 160), 18, true)
	B("dark", 1.5, 0.05, 0.8, -60.75, 0.74, 30.65) for _, x in { -61.42, -60.08 } do B("dark", 0.06, 0.72, 0.7, x, 0.36, 30.65) end
	B("black", 0.36, 0.1, 0.32, -60.95, 0.815, 30.62) B("black", 0.3, 0.08, 0.14, -60.95, 0.9, 30.53) C("black", 0.03, 0.4, -60.95, 0.93, 30.5, "x") B("paper", 0.22, 0.2, 0.004, -60.95, 1.02, 30.5, 0, 0.2)
	for i = 0, 2 do B("paper", 0.21, 0.004, 0.14, -61.32 + i * 0.004, 0.768 + i * 0.004, 30.75, 0.1 * i) end B("paper", 0.2, 0.004, 0.26, -60.52, 0.768, 30.9, -0.2)
	C("brown", 0.035, 0.13, -60.62, 0.83, 30.45, "y") C("brown", 0.014, 0.04, -60.62, 0.915, 30.45, "y") C("black", 0.016, 0.014, -60.62, 0.94, 30.45, "y") B("paper", 0.04, 0.05, 0.004, -60.62, 0.83, 30.487)
	B("black", 0.2, 0.07, 0.16, -60.25, 0.8, 30.52) C("black", 0.022, 0.2, -60.25, 0.87, 30.52, "x") O("black", 0.035, -60.35, 0.87, 30.52) O("black", 0.035, -60.15, 0.87, 30.52) C("white", 0.045, 0.012, -60.25, 0.82, 30.595, "z")
	B("dark", 0.42, 0.06, 0.42, -60.75, 0.45, 31.45) B("dark", 0.42, 0.5, 0.05, -60.75, 0.72, 31.64) for _, d in { { -0.18, -0.18 }, { 0.18, -0.18 }, { -0.18, 0.18 }, { 0.18, 0.18 } } do B("dark", 0.04, 0.44, 0.04, -60.75 + d[1], 0.22, 31.45 + d[2]) end
	B("green", 0.46, 1.35, 1.36, -58.36, 0.675, 30.9) for i = 0, 3 do B("brass", 0.012, 0.03, 0.14, -58.6, 0.25 + i * 0.33, 30.9) end
	sign("NOVEMBER 1958\n\n 2  3  4  5  6  7  8\n 9 10 11 12 13 14 15", 0.5, 0.4, -60.0, 1.7, 30.01, 0, { 206, 200, 176 }, { 28, 26, 22 }, Enum.Font.SourceSans)
	C("dark", 0.16, 0.04, -61.3, 2.1, 30.03, "z") C("cream", 0.14, 0.045, -61.3, 2.1, 30.03, "z") B("black", 0.008, 0.1, 0.004, -61.3, 2.14, 30.06) B("black", 0.07, 0.008, 0.004, -61.27, 2.1, 30.06)
	-- ================= the family's car, by the wall of the staff car park =================
	base = 0
	where = folder("Y")
	do
		local c = out.below.car
		local x0, x1, z0, z1 = c[1], c[3], c[2], c[4]
		local cz, wid = (z0 + z1) / 2, z1 - z0
		local mid, front = x0 + 1.0, x1 -- the back of it is hollow: that is the boot
		B("paint", front - mid, 0.46, wid, (mid + front) / 2, 0.55, cz) B("paint2", front - mid - 0.1, 0.09, wid - 0.06, (mid + front) / 2, 0.82, cz) B("black", x1 - x0 + 0.06, 0.14, wid + 0.03, (x0 + x1) / 2, 0.3, cz)
		B("black", 1.04, 0.05, wid - 0.1, x0 + 0.5, 0.42, cz) for _, s in { -1, 1 } do B("paint", 1.0, 0.46, 0.06, x0 + 0.5, 0.55, cz + s * (wid / 2 - 0.03)) B("paint2", 1.0, 0.09, 0.05, x0 + 0.5, 0.82, cz + s * (wid / 2 - 0.05)) end
		B("paint", 0.05, 0.2, wid - 0.02, x0 + 0.02, 0.42, cz)
		-- glass all round, a roof, and a rack on it
		local gx0, gx1 = x0 + 0.1, x1 - 1.55
		for _, s in { -1, 1 } do
			B("tint", gx1 - gx0, 0.42, 0.02, (gx0 + gx1) / 2, 1.08, cz + s * (wid / 2 - 0.1))
			for _, x in { gx0 + 0.02, gx0 + 0.95, gx0 + 1.9, gx1 - 0.04 } do B("paint", 0.07, 0.44, 0.05, x, 1.08, cz + s * (wid / 2 - 0.1)) end
			B("steel", 2.1, 0.025, 0.03, gx0 + 1.2, 1.4, cz + s * 0.56) for _, x in { gx0 + 0.3, gx0 + 2.1 } do B("steel", 0.03, 0.09, 0.03, x, 1.36, cz + s * 0.56) end
			B("paint", 0.12, 0.1, 0.16, gx1 - 0.1, 0.98, cz + s * (wid / 2 + 0.06)) B("black", 0.04, 0.03, 0.12, gx1 - 0.08, 0.95, cz + s * (wid / 2 - 0.06)) B("steel", 1.0, 0.02, 0.012, x0 + 2.0, 0.66, cz + s * (wid / 2 + 0.004)) for _, x in { x0 + 1.75, x0 + 2.75 } do B("steel", 0.14, 0.025, 0.025, x, 0.72, cz + s * (wid / 2 + 0.012)) B("black", 0.008, 0.44, 0.006, x + 0.3, 0.56, cz + s * (wid / 2 + 0.002)) end
			for _, x in { x0 + 0.78, x1 - 0.82 } do C("tyre", 0.31, 0.2, x, 0.31, cz + s * (wid / 2 - 0.08), "z") C("steel", 0.17, 0.21, x, 0.31, cz + s * (wid / 2 - 0.08), "z") C("black", 0.05, 0.215, x, 0.31, cz + s * (wid / 2 - 0.08), "z") end
			C("lens", 0.085, 0.03, x1 + 0.01, 0.62, cz + s * (wid / 2 - 0.24), "x") B("tail", 0.03, 0.2, 0.1, x0 - 0.005, 0.7, cz + s * (wid / 2 - 0.07))
		end
		B("tint", 0.02, 0.5, wid - 0.24, gx1 + 0.08, 1.06, cz, 0, 0, 0.5) B("paint", gx1 - gx0 + 0.04, 0.05, wid - 0.16, (gx0 + gx1) / 2, 1.31, cz) B("paint", 1.2, 0.05, wid - 0.1, x1 - 0.72, 0.87, cz, 0, 0, -0.045)
		B("steel", 0.04, 0.12, 0.7, x1 + 0.012, 0.62, cz) for i = -2, 2 do B("black", 0.045, 0.012, 0.66, x1 + 0.014, 0.62 + i * 0.022, cz) end B("black", 0.08, 0.12, wid + 0.02, x1 + 0.03, 0.38, cz) B("black", 0.08, 0.12, wid + 0.02, x0 - 0.03, 0.38, cz) B("white", 0.012, 0.1, 0.46, x1 + 0.075, 0.42, cz)
		B("dark", 0.5, 0.14, 1.1, gx0 + 1.1, 1.48, cz) C("cloth", 0.012, 1.2, gx0 + 1.1, 1.5, cz, "z") -- something flat and wrapped, tied to the rack
		-- seats, a wheel, and a light somebody left on
		for _, s in { -1, 1 } do B("seat", 0.5, 0.2, 0.52, gx1 - 0.75, 0.86, cz + s * 0.36) B("seat", 0.12, 0.62, 0.5, gx1 - 1.02, 1.0, cz + s * 0.36, 0, 0, 0.12) end B("seat", 0.12, 0.5, 1.3, mid + 0.03, 0.95, cz, 0, 0, 0.1) O("black", 0.02, gx1 - 0.3, 1.02, cz + 0.36) C("black", 0.17, 0.03, gx1 - 0.36, 1.0, cz + 0.36, "x")
		local p = part({ Name = "Dome", Transparency = 1, CastShadow = false, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = at(gx0 + 1.6, 1.2, cz) }, where)
		new("PointLight", { Range = 9, Brightness = 1.1, Color = rgb(255, 226, 180), Shadows = false }, p)
		p = part({ Name = "Dome", Transparency = 1, CastShadow = false, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = at(x0 + 0.1, 1.16, cz) }, where)
		new("PointLight", { Range = 10, Brightness = 1.5, Color = rgb(255, 226, 180), Shadows = false }, p)
		-- the boot: a box, two jackets, a blanket and a spare torch
		B("card", 0.42, 0.3, 0.5, x0 + 0.62, 0.6, cz - 0.42, 0.1) for _, s in { -1, 1 } do B("card2", 0.2, 0.01, 0.5, x0 + 0.62 + s * 0.27, 0.76, cz - 0.42, 0.1, 0, s * -0.5) end B("mustard", 0.34, 0.07, 0.4, x0 + 0.6, 0.78, cz - 0.42, 0.25, 0.05, 0.08) B("scarlet", 0.3, 0.06, 0.34, x0 + 0.64, 0.84, cz - 0.38, -0.3, -0.06, 0.05)
		B("teal", 0.5, 0.05, 0.42, x0 + 0.42, 0.48, cz + 0.16, 0.15) B("blanket", 0.56, 0.16, 0.36, x0 + 0.5, 0.53, cz + 0.56, 0.05) B("cloth", 0.565, 0.02, 0.1, x0 + 0.5, 0.59, cz + 0.52, 0.05)
		C("black", 0.022, 0.2, x0 + 0.28, 0.53, cz + 0.12, "z") C("steel", 0.034, 0.05, x0 + 0.28, 0.53, cz + 0.0, "z")
		-- the tailgate, open before the shift and shut in the morning
		local m = thing("bootOpen")
		local up = at(gx0 - 0.02, 1.33, cz) * CFrame.Angles(0, 0, -0.42)
		put("paint", up * CFrame.new(-0.46 * S, 0, 0), Vector3.new(0.92 * S, 0.04 * S, (wid - 0.16) * S)) put("tint", up * CFrame.new(-0.32 * S, -0.03 * S, 0), Vector3.new(0.4 * S, 0.02 * S, (wid - 0.4) * S)) put("steel", up * CFrame.new(-0.86 * S, -0.03 * S, 0), Vector3.new(0.03 * S, 0.02 * S, 0.3 * S))
		for _, s in { -1, 1 } do B("steel", 0.5, 0.018, 0.018, x0 - 0.02, 1.36, cz + s * (wid / 2 - 0.14), 0, 0, -0.95) end
		hinge(m, x0, 1.3, cz)
		m = thing("bootShut")
		B("paint", 0.05, 0.42, wid - 0.1, x0 + 0.02, 0.7, cz) B("tint", 0.02, 0.42, wid - 0.3, x0 + 0.06, 1.1, cz, 0, 0, -0.14) B("steel", 0.02, 0.03, 0.34, x0 - 0.012, 0.84, cz) B("white", 0.012, 0.1, 0.46, x0 - 0.012, 0.62, cz)
		hinge(m, x0, 0.8, cz)
	end
	print("below", n)
end
