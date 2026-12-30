-- the world outside: the staff car park beyond the fire exit, the intake bay behind reception, and the eleven name tags
return function(X)
	local S, new, part, folder, roblox, moving, out = X.S, X.new, X.part, X.folder, X.roblox, X.moving, X.out
	local CFrame, Vector3, Color3, UDim2, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim2, roblox.Enum
	local M, pi = Enum.Material, math.pi
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local K = {
		brick = { rgb(86, 58, 48), M.Brick }, coping = { rgb(112, 110, 104), M.Concrete }, asphalt = { rgb(34, 36, 38), M.Asphalt }, concrete = { rgb(96, 96, 92), M.Concrete }, grass = { rgb(40, 52, 34), M.Grass },
		steel = { rgb(120, 126, 128), M.Metal }, dark = { rgb(40, 43, 45), M.Metal }, post = { rgb(58, 62, 60), M.Metal }, mesh = { rgb(120, 126, 124), M.DiamondPlate, 0.72 }, white = { rgb(206, 208, 202), M.SmoothPlastic },
		line = { rgb(176, 176, 166), M.SmoothPlastic }, yellow = { rgb(186, 150, 36), M.SmoothPlastic }, black = { rgb(16, 17, 19), M.SmoothPlastic }, navy = { rgb(22, 28, 44), M.SmoothPlastic }, tyre = { rgb(18, 18, 19), M.Rubber },
		glass = { rgb(150, 176, 180), M.Glass, 0.7 }, tint = { rgb(20, 26, 30), M.Glass, 0.3 }, red = { rgb(96, 20, 18), M.SmoothPlastic }, blue = { rgb(22, 40, 92), M.SmoothPlastic }, puddle = { rgb(12, 14, 16), M.SmoothPlastic },
		bin = { rgb(40, 68, 52), M.Metal }, wood = { rgb(74, 56, 40), M.Wood }, bark = { rgb(30, 26, 22), M.Wood }, leaf = { rgb(22, 34, 24), M.Grass }, tag = { rgb(204, 184, 138), M.SmoothPlastic }, cord = { rgb(120, 104, 78), M.Fabric }, seat = { rgb(42, 34, 30), M.Leather },
		picture = { rgb(70, 92, 84), M.SmoothPlastic }, skin = { rgb(196, 150, 122), M.SmoothPlastic }, teal = { rgb(40, 84, 92), M.SmoothPlastic }, cream = { rgb(214, 206, 180), M.SmoothPlastic }, cover = { rgb(110, 34, 30), M.SmoothPlastic },
		flask = { rgb(54, 84, 104), M.Metal }, canvas = { rgb(24, 30, 48), M.Fabric }, trim = { rgb(86, 148, 80), M.Fabric }, spike = { rgb(206, 214, 90), M.SmoothPlastic },
	}
	local n = 0
	local function put(parent, k, cf, size, shape)
		local c = K[k] assert(c, k) n += 1
		local p = part({ Name = "Outside", Color = c[1], Material = c[2], Transparency = c[3] or 0, CastShadow = not c[3], Size = Vector3.new(math.max(size.X, 0.02), math.max(size.Y, 0.02), math.max(size.Z, 0.02)), CFrame = cf, Shape = shape or Enum.PartType.Block }, parent)
		if k == "puddle" then p.Reflectance, p.CastShadow = 0.45, false elseif k == "asphalt" then p.Reflectance = 0.06 end
		return p
	end
	local function at(x, y, z, ry, rx, rz) return CFrame.new(x * S, y * S, z * S) * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	local where
	local function B(k, w, h, d, x, y, z, ry, rx, rz) return put(where, k, at(x, y, z, ry, rx, rz), Vector3.new(w * S, h * S, d * S)) end
	local function C(k, rad, len, x, y, z, ax) return put(where, k, at(x, y, z) * (if ax == "x" then CFrame.identity elseif ax == "z" then CFrame.Angles(0, pi / 2, 0) else CFrame.Angles(0, 0, pi / 2)), Vector3.new(len * S, rad * 2 * S, rad * 2 * S), Enum.PartType.Cylinder) end
	local function O(k, rad, x, y, z) return put(where, k, at(x, y, z), Vector3.one * rad * 2 * S, Enum.PartType.Ball) end
	local function sign(text, w, h, x, y, z, ry, bg, fg)
		local p = part({ Name = "Sign", Color = rgb(bg[1], bg[2], bg[3]), Material = M.SmoothPlastic, CastShadow = false, Size = Vector3.new(w * S, h * S, 0.02), CFrame = at(x, y, z, ry) }, where)
		local g = new("SurfaceGui", { Name = "Sign", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 110, LightInfluence = 1 }, p)
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.9, 0.84), Position = UDim2.fromScale(0.05, 0.08), Text = text, TextScaled = true, FontFace = roblox.Font.fromEnum(Enum.Font.SourceSansBold), TextColor3 = rgb(fg[1], fg[2], fg[3]) }, g)
		return p
	end
	local function glow(x, y, z, color, range, bright, spot)
		local p = part({ Name = "Glow", Transparency = 1, CastShadow = false, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = at(x, y, z) }, where)
		if spot then
			new("SpotLight", { Face = Enum.NormalId.Bottom, Angle = spot, Range = range, Brightness = bright, Color = color, Shadows = true }, p)
		else
			new("PointLight", { Range = range, Brightness = bright, Color = color, Shadows = true }, p)
		end
		return p
	end

	-- ---------- the staff car park, east ----------
	where = folder("Y")
	B("asphalt", 13.4, 0.2, 13.1, 20.6, -0.1, 0.25)
	for _, z in { -6.1, 6.6 } do B("brick", 13.2, 2.4, 0.2, 20.6, 1.2, z) B("coping", 13.3, 0.06, 0.28, 20.6, 2.43, z) end
	-- the back of the building
	B("brick", 0.14, 3.5, 5.6, 14.07, 1.75, -3.4) B("brick", 0.14, 3.5, 6.1, 14.07, 1.75, 3.65) B("brick", 0.14, 1.34, 1.2, 14.07, 2.83, 0) B("coping", 0.3, 0.1, 13.1, 14.07, 3.55, 0.25)
	B("concrete", 0.9, 0.04, 1.7, 14.6, 0.02, 0) C("dark", 0.05, 3.4, 14.2, 1.7, -1.7, "y") B("dark", 0.16, 0.1, 13, 14.22, 3.42, 0.25)
	B("dark", 0.1, 0.12, 0.3, 14.2, 2.42, 0) part({ Name = "DoorLamp", Color = rgb(255, 214, 150), Material = M.Neon, CastShadow = false, Size = Vector3.new(0.12, 0.2, 0.7), CFrame = at(14.25, 2.36, 0) }, where)
	glow(14.5, 2.3, 0, rgb(255, 206, 140), 16, 0.7).Name = "NightLight"
	sign("FIRE EXIT\nKEEP CLEAR", 0.6, 0.3, 14.15, 1.6, 1.25, pi / 2, { 20, 74, 44 }, { 226, 236, 226 }) sign("STAFF PARKING ONLY", 1.1, 0.22, 14.15, 2.0, 4.2, pi / 2, { 196, 198, 190 }, { 24, 26, 30 })
	B("dark", 0.04, 0.5, 0.7, 14.15, 2.6, -3.6) for i = 0, 5 do B("steel", 0.05, 0.02, 0.66, 14.17, 2.4 + i * 0.08, -3.6) end
	-- fence and gate, east
	for _, z in { -6.0, -4.5, -3.0, -1.7, 1.7, 3.0, 4.5, 6.5 } do C("post", 0.04, 2.1, 27.1, 1.05, z, "y") end
	B("mesh", 0.03, 2, 4.3, 27.1, 1.02, -3.85) B("mesh", 0.03, 2, 4.8, 27.1, 1.02, 4.1) B("post", 0.05, 0.05, 4.3, 27.1, 2.05, -3.85) B("post", 0.05, 0.05, 4.8, 27.1, 2.05, 4.1)
	for _, s in { -1, 1 } do -- both leaves stand open, outward
		local cf = at(27.1, 0, s * 1.7) * CFrame.Angles(0, s * 1.25, 0)
		put(where, "mesh", cf * CFrame.new(0, 1.02 * S, -s * 0.8 * S), Vector3.new(0.03 * S, 1.9 * S, 1.6 * S))
		for _, y in { 0.1, 1.95 } do put(where, "post", cf * CFrame.new(0, y * S, -s * 0.8 * S), Vector3.new(0.05 * S, 0.05 * S, 1.6 * S)) end
		put(where, "post", cf * CFrame.new(0, 1.02 * S, -s * 1.6 * S), Vector3.new(0.05 * S, 1.9 * S, 0.05 * S))
	end
	-- the road and the far side
	B("asphalt", 6, 0.2, 60, 30.2, -0.12, 0) B("line", 0.12, 0.01, 60, 30.2, -0.015, 0).CastShadow = false B("grass", 60, 0.2, 90, 63, -0.14, 0) B("grass", 13.4, 0.2, 30, 20.6, -0.14, -21.3) B("grass", 13.4, 0.2, 30, 20.6, -0.14, 21.8)
	math.randomseed(11)
	for i = 0, 15 do
		local x, z, h = 36 + math.random() * 9, -26 + i * 3.5 + math.random() * 2, 3.5 + math.random() * 2.5
		C("bark", 0.14 + math.random() * 0.08, h, x, h / 2, z, "y") O("leaf", 1.5 + math.random() * 0.9, x, h + 0.6, z) O("leaf", 1.1 + math.random() * 0.6, x + 0.6, h - 0.3, z - 0.7)
	end
	-- parking bays, puddles, a skip and a bench
	for i = 0, 3 do B("line", 0.1, 0.01, 2.6, 16.6 + i * 2.6, 0.005, 4.9).CastShadow = false end B("line", 7.9, 0.01, 0.1, 20.5, 0.005, 3.62).CastShadow = false
	for _, p in { { 16.2, -0.9, 1.5, 0.9 }, { 18.6, -3.6, 1.1, 1.6 }, { 23.4, 0.4, 1.8, 1.1 }, { 25.2, -2.4, 0.9, 0.7 }, { 15.4, 2.4, 0.8, 1.2 }, { 22.2, 5.4, 1.6, 0.8 } } do B("puddle", p[3], 0.008, p[4], p[1], 0.004, p[2], p[1]) end
	B("bin", 1.3, 1.1, 1.8, 14.85, 0.62, 4.5) B("dark", 1.36, 0.06, 1.86, 14.85, 1.2, 4.5, 0, 0, 0.05) for _, z in { 3.85, 5.15 } do C("tyre", 0.07, 0.06, 15.4, 0.07, z, "z") end sign("NO CLINICAL WASTE", 0.8, 0.16, 15.51, 0.8, 4.5, pi / 2, { 196, 198, 190 }, { 24, 26, 30 })
	B("wood", 1.2, 0.05, 0.36, 24.9, 0.45, -5.6) B("wood", 1.2, 0.4, 0.04, 24.9, 0.75, -5.8) for _, x in { 24.4, 25.4 } do B("dark", 0.05, 0.62, 0.03, x, 0.63, -5.766) B("dark", 0.05, 0.45, 0.36, x, 0.22, -5.6) end C("dark", 0.14, 0.6, 24.0, 0.3, -5.6, "y") C("steel", 0.15, 0.03, 24.0, 0.61, -5.6, "y")
	-- the lamp
	C("post", 0.06, 4.3, 17.2, 2.15, -2.6, "y") C("post", 0.09, 0.5, 17.2, 0.25, -2.6, "y") B("post", 0.07, 0.07, 1.1, 17.2, 4.28, -2.1) B("dark", 0.26, 0.1, 0.5, 17.2, 4.24, -1.6)
	part({ Name = "YardLens", Color = rgb(255, 178, 96), Material = M.Neon, CastShadow = false, Size = Vector3.new(0.2 * S, 0.02 * S, 0.4 * S), CFrame = at(17.2, 4.18, -1.6) }, where)
	glow(17.2, 4.1, -1.6, rgb(255, 170, 88), 52, 3.2, 120).Name = "NightLight"

	-- ---------- Bennett's car ----------
	local car = new("Model", { Name = "car" }, moving)
	where = car
	local c = out.car
	local x0, x1, z0, z1 = c[1], c[3], c[2], c[4]
	local cx, cz, len, wid = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0
	B("navy", len, 0.5, wid, cx, 0.53, cz) B("navy", len - 0.3, 0.1, wid - 0.06, cx, 0.82, cz) B("black", len + 0.08, 0.14, wid + 0.04, cx, 0.3, cz)
	B("tint", 2.3, 0.42, wid - 0.16, cx - 0.2, 1.07, cz) B("navy", 2.1, 0.05, wid - 0.2, cx - 0.2, 1.3, cz)
	for _, s in { -1, 1 } do for _, x in { cx - 1.35, cx - 0.2, cx + 0.95 } do B("navy", 0.07, 0.44, 0.05, x, 1.07, cz + s * (wid / 2 - 0.09)) end end
	for _, s in { -1, 1 } do
		for _, x in { x0 + 0.85, x1 - 0.95 } do C("tyre", 0.33, 0.22, x, 0.33, cz + s * (wid / 2 - 0.08), "z") C("steel", 0.17, 0.23, x, 0.33, cz + s * (wid / 2 - 0.08), "z") end
		B("white", 0.14, 0.1, 0.28, x1 + 0.01, 0.62, cz + s * (wid / 2 - 0.3)) part({ Name = "Tail", Color = rgb(150, 20, 16), Material = M.Neon, CastShadow = false, Size = Vector3.new(0.04 * S, 0.1 * S, 0.3 * S), CFrame = at(x0 - 0.01, 0.66, cz + s * (wid / 2 - 0.28)) }, car)
	end
	B("white", 1.05, 0.5, 0.02, cx - 0.72, 0.56, z1 + 0.005) B("white", 1.05, 0.5, 0.02, cx + 0.42, 0.56, z1 + 0.005) B("white", 1.05, 0.5, 0.02, cx - 0.72, 0.56, z0 - 0.005)
	sign("COUNTY POLICE", 0.9, 0.16, cx - 0.72, 0.6, z0 - 0.02, pi, { 206, 208, 202 }, { 22, 28, 44 }) sign("COUNTY POLICE", 0.9, 0.16, cx - 0.72, 0.6, z1 + 0.02, 0, { 206, 208, 202 }, { 22, 28, 44 })
	B("dark", 0.22, 0.05, 1.2, cx - 0.2, 1.35, cz) B("red", 0.2, 0.11, 0.5, cx - 0.2, 1.42, cz - 0.3) B("blue", 0.2, 0.11, 0.5, cx - 0.2, 1.42, cz + 0.3) C("dark", 0.006, 0.9, x0 + 0.5, 1.3, cz + 0.6, "y")
	B("black", 0.5, 0.12, 0.02, x0 - 0.045, 0.5, cz) B("black", 0.5, 0.12, 0.02, x1 + 0.045, 0.5, cz)
	-- the driver's door stands open, and the light inside is on
	B("black", 1.0, 0.46, 0.02, cx + 0.42, 0.56, z0 + 0.03) B("seat", 0.5, 0.5, 0.5, cx + 0.3, 0.72, z0 + 0.5) B("seat", 0.12, 0.6, 0.5, cx + 0.06, 1.0, z0 + 0.5) C("black", 0.17, 0.04, cx + 0.75, 0.98, z0 + 0.5, "x")
	local hinge = at(cx + 0.97, 0, z0) * CFrame.Angles(0, 1.15, 0)
	put(car, "white", hinge * CFrame.new(-0.53 * S, 0.56 * S, 0), Vector3.new(1.05 * S, 0.5 * S, 0.05 * S)) put(car, "tint", hinge * CFrame.new(-0.5 * S, 1.05 * S, 0), Vector3.new(0.9 * S, 0.4 * S, 0.02 * S)) put(car, "navy", hinge * CFrame.new(-0.5 * S, 1.27 * S, 0), Vector3.new(0.96 * S, 0.04 * S, 0.05 * S))
	glow(cx + 0.2, 1.18, cz - 0.2, rgb(255, 232, 190), 9, 0.9).Name = "Dome"
	new("CFrameValue", { Name = "Hinge", Value = CFrame.new(cx * S, 0, cz * S) }, car)

	-- ---------- the intake bay behind reception, seen through the window ----------
	where = folder("B")
	B("concrete", 8, 0.2, 4.65, -10.7, -0.1, -10.975) B("concrete", 7.4, 0.2, 1.15, -11.05, -0.1, -8.075) B("brick", 8, 2.8, 0.2, -10.7, 1.4, -13.2) B("brick", 0.2, 2.8, 5.8, -14.7, 1.4, -10.4)
	B("brick", 0.2, 2.8, 4.65, -6.7, 1.4, -10.975) B("brick", 0.05, 2.8, 1.15, -7.33, 1.4, -8.075) B("brick", 0.65, 2.8, 0.05, -7.0, 1.4, -8.63) -- around the corner of the autopsy room
	for i = -3, 3 do B("yellow", 0.1, 0.01, 2.4, -11.6 + i * 0.45, 0.005, -9.3, 0.6).CastShadow = false end
	for _, x in { -13.2, -10.0 } do C("yellow", 0.07, 0.9, x, 0.45, -9.6, "y") C("black", 0.072, 0.12, x, 0.6, -9.6, "y") end
	B("bin", 0.55, 1.0, 0.6, -7.5, 0.55, -8.3) B("dark", 0.58, 0.05, 0.64, -7.5, 1.07, -8.3) B("puddle", 1.6, 0.008, 1.1, -9.0, 0.004, -10.2, 0.4) B("puddle", 1.0, 0.008, 1.8, -12.2, 0.004, -11.3, 1.1)
	B("dark", 0.5, 0.12, 0.16, -11.6, 2.78, -7.6) part({ Name = "BayLens", Color = rgb(255, 214, 150), Material = M.Neon, CastShadow = false, Size = Vector3.new(0.4 * S, 0.06 * S, 0.12 * S), CFrame = at(-11.6, 2.7, -7.6) }, where)
	glow(-11.2, 2.5, -8.2, rgb(255, 200, 132), 30, 1.5).Name = "BayLight"
	-- the window itself
	where = folder("R")
	for _, y in { 1.15, 2.05 } do B("dark", 1.28, 0.05, 0.16, -8.9, y, -7.45) end for _, x in { -9.5, -8.3 } do B("dark", 0.05, 0.95, 0.16, x, 1.6, -7.45) end
	B("dark", 0.03, 0.9, 0.04, -8.9, 1.6, -7.45) B("dark", 1.2, 0.03, 0.04, -8.9, 1.6, -7.45) B("glass", 1.2, 0.9, 0.012, -8.9, 1.6, -7.46) B("white", 1.3, 0.03, 0.12, -8.9, 1.12, -7.37)

	-- ---------- eleven name tags ----------
	for i, t in out.tags do
		local m = new("Model", { Name = "tag" .. i }, moving)
		local cf = at(t[2], t[3] + 0.003, t[4], t[5])
		put(m, "tag", cf, Vector3.new(0.115 * S, 0.004 * S, 0.056 * S)) put(m, "cord", cf * CFrame.new(-0.046 * S, 0.003 * S, 0), Vector3.new(0.012 * S, 0.004 * S, 0.012 * S))
		put(m, "cord", cf * CFrame.new(-0.09 * S, 0.001 * S, 0.012 * S) * CFrame.Angles(0, 0.4, 0), Vector3.new(0.09 * S, 0.004 * S, 0.004 * S))
		new("CFrameValue", { Name = "Hinge", Value = cf }, m)
	end
	-- ---------- the air duct, an instrument case, and a notepad ----------
	for _, d in out.ducts do
		where = folder(d[2])
		local cf = at(d[3], 0.4, d[4], d[5])
		local function on(k, w, h, t, x, y, z, rx) return put(where, k, cf * CFrame.new(x * S, y * S, z * S) * CFrame.Angles(rx or 0, 0, 0), Vector3.new(w * S, h * S, t * S)) end
		on("black", 0.6, 0.5, 0.012, 0, 0, 0.004) on("steel", 0.68, 0.045, 0.03, 0, 0.27, 0.016) on("steel", 0.68, 0.045, 0.03, 0, -0.27, 0.016) on("steel", 0.045, 0.58, 0.03, -0.318, 0, 0.016) on("steel", 0.045, 0.58, 0.03, 0.318, 0, 0.016)
		for i = -4, 4 do on("steel", 0.6, 0.042, 0.008, 0, i * 0.054, 0.02, 0.62) end
		for _, x in { -0.318, 0.318 } do for _, y in { -0.27, 0.27 } do put(where, "dark", cf * CFrame.new(x * S, y * S, 0.032 * S) * CFrame.Angles(0, pi / 2, 0), Vector3.new(0.006 * S, 0.016 * S, 0.016 * S), Enum.PartType.Cylinder) end end
	end
	where = folder("A")
	do
		local c = out.case
		local cf = at(c[1], c[2], c[3], 0.12)
		local function on(k, w, h, t, x, y, z, rx) return put(where, k, cf * CFrame.new(x * S, y * S, z * S) * CFrame.Angles(rx or 0, 0, 0), Vector3.new(w * S, h * S, t * S)) end
		on("seat", 0.4, 0.05, 0.24, 0, 0.025, 0) on("red", 0.375, 0.006, 0.215, 0, 0.051, 0) on("seat", 0.4, 0.025, 0.24, 0, 0.165, -0.128, -1.35) on("red", 0.375, 0.004, 0.21, 0, 0.163, -0.113, -1.35)
		for i = -4, 4 do on("steel", 0.007 + (i % 3) * 0.003, 0.006, 0.17 - (i % 2) * 0.03, i * 0.038, 0.057, 0) on("dark", 0.012, 0.009, 0.05, i * 0.038, 0.058, 0.055) end
		on("yellow", 0.03, 0.018, 0.006, -0.1, 0.03, 0.123) on("yellow", 0.03, 0.018, 0.006, 0.1, 0.03, 0.123)
	end
	where = folder("E")
	do
		local c = out.pad
		local cf = at(c[1], c[2], c[3], 1.75)
		put(where, "white", cf * CFrame.new(0, 0.008 * S, 0), Vector3.new(0.15 * S, 0.014 * S, 0.21 * S)) put(where, "navy", cf * CFrame.new(0, 0.0095 * S, -0.1 * S), Vector3.new(0.152 * S, 0.017 * S, 0.018 * S))
		put(where, "yellow", cf * CFrame.new(0.1 * S, 0.006 * S, 0.01 * S) * CFrame.Angles(0, 1.35, 0), Vector3.new(0.17 * S, 0.008 * S, 0.008 * S), Enum.PartType.Cylinder)
	end
	-- ---------- what came in from the car: a photograph, a textbook, a school bag ----------
	where = folder("H")
	do
		local f, cf = out.family, nil
		local function on(k, w, h, t, x, y, z, ry, rx) return put(where, k, cf * CFrame.new(x * S, y * S, z * S) * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, 0), Vector3.new(w * S, h * S, t * S)) end
		local function round(k, len, wide, x, y, z, up) return put(where, k, cf * CFrame.new(x * S, y * S, z * S) * (if up then CFrame.Angles(0, 0, pi / 2) else CFrame.identity), Vector3.new(len * S, wide * S, wide * S), Enum.PartType.Cylinder) end
		cf = at(f.photo[1], f.photo[2], f.photo[3], 1.92) -- the three of them, and the car keys
		on("white", 0.156, 0.003, 0.106, 0, 0.002, 0) on("picture", 0.14, 0.003, 0.09, 0, 0.0034, 0) on("cream", 0.14, 0.003, 0.026, 0, 0.0038, 0.032)
		for i, k in { "yellow", "teal", "black" } do
			local x = (i - 2) * 0.034
			on(k, 0.024, 0.003, 0.034, x, 0.0046, 0.012) on("skin", 0.013, 0.003, 0.013, x, 0.0046, -0.016 + (if i == 2 then -0.006 else 0))
		end
		on("spike", 0.008, 0.003, 0.008, 0.034, 0.0052, 0.004)
		round("steel", 0.003, 0.026, 0.118, 0.003, 0.06, true) on("steel", 0.045, 0.003, 0.008, 0.142, 0.002, 0.066, 0.3) on("steel", 0.04, 0.003, 0.008, 0.138, 0.003, 0.05, -0.5) on("black", 0.034, 0.012, 0.022, 0.1, 0.006, 0.086, 0.7)
		cf = at(f.book[1], f.book[2], f.book[3], 0.16) -- a thick book and a flask
		on("cover", 0.2, 0.006, 0.27, 0, 0.003, 0) on("cream", 0.19, 0.05, 0.262, 0.003, 0.031, 0) on("cover", 0.2, 0.006, 0.27, 0, 0.059, 0) on("cover", 0.008, 0.062, 0.27, -0.098, 0.031, 0)
		on("cream", 0.11, 0.002, 0.05, 0.01, 0.0625, -0.05) on("yellow", 0.012, 0.002, 0.07, 0.05, 0.03, 0.16) on("trim", 0.016, 0.002, 0.03, 0.02, 0.045, 0.142) on("spike", 0.016, 0.002, 0.03, -0.03, 0.022, 0.142)
		round("flask", 0.19, 0.068, 0.02, 0.095, 0.2, true) round("steel", 0.03, 0.07, 0.02, 0.2, 0.2, true) round("dark", 0.022, 0.05, 0.02, 0.224, 0.2, true)
		cf = at(f.bag[1], f.bag[2], f.bag[3], 1.42) * CFrame.Angles(-0.16, 0, 0) -- a school bag, leaning, with running spikes tied to the strap
		on("canvas", 0.3, 0.4, 0.15, 0, 0.215, 0) on("canvas", 0.24, 0.2, 0.05, 0, 0.14, 0.095) on("trim", 0.3, 0.012, 0.152, 0, 0.33, 0) on("steel", 0.2, 0.006, 0.006, 0, 0.245, 0.122) on("trim", 0.05, 0.03, 0.006, 0.06, 0.16, 0.122)
		on("black", 0.04, 0.34, 0.012, -0.09, 0.22, -0.082) on("black", 0.04, 0.34, 0.012, 0.09, 0.22, -0.082) on("black", 0.09, 0.03, 0.03, 0, 0.425, 0)
		for i, x in { 0.2, 0.27 } do
			on("spike", 0.075, 0.05, 0.24, x, 0.045 + i * 0.012, 0.03 + i * 0.03, 0.2 * i, 0.1) on("white", 0.079, 0.014, 0.25, x, 0.014 + i * 0.012, 0.03 + i * 0.03, 0.2 * i, 0.1) on("black", 0.05, 0.02, 0.09, x, 0.072 + i * 0.012, 0.0 + i * 0.03, 0.2 * i, 0.1)
		end
		on("cord", 0.006, 0.006, 0.2, 0.19, 0.2, 0.04, 0.2, 0.9)
	end
	print("outside", n)
end
