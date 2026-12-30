-- adds the small things: fittings, clutter, dirt, contact shadows. Everything in metres
return function(X)
	local W, S, new, part, folder, roblox, frame = X.W, X.S, X.new, X.part, X.folder, X.roblox, X.frame
	local CFrame, Vector3, Color3, UDim2, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim2, roblox.Enum
	local M, pi = Enum.Material, math.pi
	math.randomseed(7)
	local function rnd(a, b) return a + (b - a) * math.random() end
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local K = {
		steel = { rgb(150, 156, 158), M.Metal }, dark = { rgb(62, 66, 68), M.Metal }, brass = { rgb(150, 122, 62), M.Metal }, copper = { rgb(134, 84, 58), M.Metal },
		white = { rgb(205, 207, 200), M.SmoothPlastic }, cream = { rgb(186, 180, 158), M.SmoothPlastic }, black = { rgb(24, 25, 27), M.SmoothPlastic }, grey = { rgb(108, 112, 112), M.SmoothPlastic },
		red = { rgb(142, 32, 28), M.SmoothPlastic }, yellow = { rgb(196, 158, 38), M.SmoothPlastic }, blue = { rgb(46, 74, 108), M.SmoothPlastic }, green = { rgb(54, 84, 70), M.SmoothPlastic },
		paper = { rgb(214, 210, 194), M.SmoothPlastic }, old = { rgb(190, 176, 138), M.SmoothPlastic }, card = { rgb(142, 112, 76), M.Cardboard }, wood = { rgb(96, 68, 44), M.Wood }, pale = { rgb(158, 126, 86), M.Wood },
		rubber = { rgb(30, 31, 32), M.Rubber }, cloth = { rgb(170, 178, 176), M.Fabric }, scrub = { rgb(62, 104, 108), M.Fabric }, coat = { rgb(204, 206, 200), M.Fabric }, navy = { rgb(34, 40, 56), M.Fabric }, leather = { rgb(52, 34, 24), M.Leather },
		glass = { rgb(180, 205, 205), M.Glass, 0.65 }, amber = { rgb(120, 66, 20), M.Glass, 0.25 }, blueglass = { rgb(60, 110, 160), M.Glass, 0.4 }, leaf = { rgb(74, 76, 40), M.Fabric }, soil = { rgb(44, 34, 26), M.Ground }, stripe = { rgb(22, 22, 22), M.SmoothPlastic }, seam = { rgb(86, 89, 86), M.SmoothPlastic },
	}
	local n = 0
	local function put(r, k, cf, size, shape)
		local c = K[k] assert(c, k) n += 1
		return part({ Name = "Detail", Color = c[1], Material = c[2], Transparency = c[3] or 0, CastShadow = not c[3] and math.max(size.X, size.Y, size.Z) > 0.3, Size = Vector3.new(math.max(size.X, 0.02), math.max(size.Y, 0.02), math.max(size.Z, 0.02)), CFrame = cf, Shape = shape or Enum.PartType.Block }, folder(r))
	end
	local function at(x, y, z, ry, rx, rz) return CFrame.new(x * S, y * S, z * S) * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	local function B(r, k, w, h, d, x, y, z, ry, rx, rz) return put(r, k, at(x, y, z, ry, rx, rz), Vector3.new(w * S, h * S, d * S)) end
	local function C(r, k, rad, len, x, y, z, ax) -- cylinder along x, y or z
		return put(r, k, at(x, y, z) * (if ax == "x" then CFrame.identity elseif ax == "z" then CFrame.Angles(0, pi / 2, 0) else CFrame.Angles(0, 0, pi / 2)), Vector3.new(len * S, rad * 2 * S, rad * 2 * S), Enum.PartType.Cylinder)
	end
	local function O(r, k, rad, x, y, z) return put(r, k, at(x, y, z), Vector3.one * rad * 2 * S, Enum.PartType.Ball) end
	local function rod(r, k, rad, a, b) -- pipe between two points
		local p, q = Vector3.new(a[1], a[2], a[3]) * S, Vector3.new(b[1], b[2], b[3]) * S
		return put(r, k, CFrame.lookAt((p + q) / 2, q, if math.abs((q - p).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, pi / 2, 0), Vector3.new((q - p).Magnitude, rad * 2 * S, rad * 2 * S), Enum.PartType.Cylinder)
	end
	local function hose(r, k, rad, pts) for i = 1, #pts - 1 do rod(r, k, rad, pts[i], pts[i + 1]) O(r, k, rad, pts[i + 1][1], pts[i + 1][2], pts[i + 1][3]) end end
	local function sign(r, text, w, h, x, y, z, ry, bg, fg, rx, left)
		local p = part({ Name = "Sign", Color = rgb(bg[1], bg[2], bg[3]), Material = M.SmoothPlastic, CastShadow = false, Size = Vector3.new(w * S, h * S, 0.02), CFrame = at(x, y, z, ry, rx) }, folder(r))
		n += 1
		local g = new("SurfaceGui", { Name = "Sign", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 110, LightInfluence = 1 }, p)
		if text then new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.9, 0.84), Position = UDim2.fromScale(0.05, 0.08), Text = text, TextScaled = true, FontFace = roblox.Font.fromEnum(Enum.Font.SourceSansBold), TextColor3 = rgb(fg[1], fg[2], fg[3]), TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center }, g) end
		return p, g
	end
	local PAPER, INK = { 208, 203, 184 }, { 30, 34, 36 }
	-- dirt: a clear sheet with a Decal. The picture is made when the game starts (see Dressing)
	local lift = 0
	local dirtFolder = X.dirt
	local function stick(cf, size, face, mask, c, alpha)
		lift = (lift + 1) % 9
		local p = part({ Name = "Dirt", Transparency = 1, CastShadow = false, Size = size, CFrame = cf }, dirtFolder)
		new("Decal", { Name = mask, Face = face, Color3 = rgb(c[1], c[2], c[3]), Transparency = 1 - alpha }, p)
	end
	local function onFloor(mask, x, z, w, d, c, a, ry, y) stick(at(x, y or 0, z, ry) * CFrame.new(0, 0.012 + lift * 0.0025, 0), Vector3.new(w * S, 0.02, d * S), Enum.NormalId.Top, mask, c, a) end
	local function onCeil(mask, x, z, w, c, a) stick(at(x, 3, z) * CFrame.new(0, -0.02 - lift * 0.002, 0), Vector3.new(w * S, 0.02, w * S), Enum.NormalId.Bottom, mask, c, a) end
	local function onWall(mask, x, y, z, ry, w, h, c, a) stick(at(x, y, z, ry) * CFrame.new(0, 0, 0.012 + lift * 0.002), Vector3.new(w * S, h * S, 0.02), Enum.NormalId.Back, mask, c, a) end
	local GRIME, RUST, DAMP, SOOT, OLD = { 40, 34, 24 }, { 92, 48, 20 }, { 70, 60, 36 }, { 14, 13, 12 }, { 62, 22, 14 }

	-- ---------- every room ----------
	local tiled = { R = 1, A = 1, K = 1, H = 1, L = 1, C = 1 }
	for _, r in W.REC do
		if r.m == "wall" and r.t == "PlaneGeometry" and r.x[14] - r.q.height / 2 < 0.01 and r.q.width > 0.25 then
			local cf, w, mid = frame(r.x), r.q.width, r.x[14]
			local function sheet(mask, u, y, sw, sh, c, a)
				stick(cf * CFrame.new(u * S, (y - mid) * S, 0.012 + lift * 0.002), Vector3.new(sw * S, sh * S, 0.02), Enum.NormalId.Back, mask, c, a)
			end
			local many = math.max(1, math.round(w / 2.6))
			for i = 1, many do
				local u = ((i - 0.5) / many - 0.5) * w
				sheet("edge", u, 0.55, w / many, 0.9, GRIME, rnd(0.35, 0.6))
				if w > 1.4 and math.random() < 0.6 then
					local sw = math.min(rnd(0.5, 1.2), w / many)
					local sh = rnd(0.8, 1.7)
					sheet("streak", u + rnd(-0.3, 0.3) * (w / many - sw), 3 - sh / 2, sw, sh, if r.r == "G" then RUST else DAMP, rnd(0.2, 0.45))
				end
				if w > 1.6 and math.random() < 0.16 then sheet("crack", u, rnd(1.9, 2.4), rnd(0.8, 1.2), rnd(0.8, 1.2), { 46, 44, 40 }, 0.4) end
				if w > 1 and math.random() < 0.5 then sheet("scuff", u, rnd(0.5, 1), rnd(0.5, 0.9), 0.5, SOOT, 0.16) end
			end
			local function rail(k, h, d, y) n += 1 local c = K[k] part({ Name = "Detail", Color = c[1], Material = c[2], CastShadow = false, Size = Vector3.new(w * S, h * S, d * S), CFrame = cf * CFrame.new(0, (y - mid) * S, d / 2 * S) }, folder(r.r)) end
			if tiled[r.r] then rail("grey", 0.025, 0.012, 1.6) end
			if r.r == "O" then rail("wood", 0.05, 0.02, 1.02) rail("wood", 0.13, 0.018, 0.065) end
			rail(if r.r == "G" or r.r == "E" then "dark" else "white", 0.05, 0.03, 2.975)
		elseif r.m == "card" and r.t == "BoxGeometry" and r.q.height > 0.2 then -- archive boxes get a lid, a label and a hand hole
			local cf, q = frame(r.x), r.q
			local x, y, z = q.width * S, q.height * S, q.depth * S
			local f = folder(r.r)
			local tone = rnd(0.85, 1.12)
			local slim = q.depth < 0.1 -- a file on the office shelf: only a label on its back
			n += if slim then 1 else 3
			if not slim then part({ Name = "Detail", Material = M.Cardboard, Color = Color3.new(0.5 * tone, 0.4 * tone, 0.28 * tone), Size = Vector3.new(x + 0.05, 0.18, z + 0.05), CFrame = cf * CFrame.new(0, y / 2 - 0.08, 0) }, f) end
			local wide = r.r == "E" and q.width < 0.35
			local face = if wide then cf * CFrame.new(0, 0, -z / 2) * CFrame.Angles(0, pi, 0) else cf * CFrame.new(-x / 2, 0, 0) * CFrame.Angles(0, -pi / 2, 0)
			part({ Name = "Detail", Material = M.SmoothPlastic, CastShadow = false, Color = K[if math.random() < 0.5 then "paper" else "old"][1], Size = if slim then Vector3.new(0.095, 0.3, 0.02) else Vector3.new(0.42, 0.24, 0.02), CFrame = face * CFrame.new(rnd(-0.04, 0.04) * (if slim then 0.1 else 1), 0.06, 0.01) * CFrame.Angles(0, 0, rnd(-0.06, 0.06) * (if slim then 0.2 else 1)) }, f)
			if not slim then part({ Name = "Detail", Material = M.SmoothPlastic, CastShadow = false, Color = rgb(20, 16, 12), Size = Vector3.new(0.24, 0.08, 0.02), CFrame = face * CFrame.new(0, -0.2, 0.004) }, f) end
		end
	end
	for id, r in W.rooms do
		local x0, x1, z0, z1 = r.x[1] + 0.1, r.x[2] - 0.1, r.z[1] + 0.1, r.z[2] - 0.1
		local w, d, cx, cz = x1 - x0, z1 - z0, (x0 + x1) / 2, (z0 + z1) / 2
		if id ~= "G" and id ~= "E" then -- ceiling tiles
			for i = 1, math.ceil(w / 0.6) - 1 do B(id, "seam", 0.022, 0.008, d, x0 + i * 0.6, 2.997, cz).CastShadow = false end
			for i = 1, math.ceil(d / 0.6) - 1 do B(id, "seam", w, 0.008, 0.022, cx, 2.996, z0 + i * 0.6).CastShadow = false end
		else
			for i = 1, math.floor(d / 1.2) do B(id, "dark", w, 0.12, 0.07, cx, 2.94, z0 + i * 1.2 - 0.3) end
		end
		local area = w * d
		for _ = 1, math.round(area / 9) do onFloor("scuff", rnd(x0 + 0.6, x1 - 0.6), rnd(z0 + 0.5, z1 - 0.5), rnd(0.9, 1.6), rnd(0.9, 1.6), SOOT, rnd(0.1, 0.2), rnd(0, 6)) end
		for _ = 1, math.round(area / 7) do local s = rnd(1.4, 2.2) onFloor("dirt", rnd(x0 + s / 2, x1 - s / 2), rnd(z0 + math.min(s, d) / 2, z1 - math.min(s, d) / 2), s, math.min(s, d), GRIME, rnd(0.4, 0.75), pi / 2 * math.random(0, 3)) end
		for _ = 1, math.max(1, math.round(area / 16)) do local s = rnd(0.7, 1.3) onCeil("stain", rnd(x0 + s / 2, x1 - s / 2), rnd(z0 + s / 2, z1 - s / 2), s, { 96, 72, 36 }, rnd(0.4, 0.7)) end
		if id ~= "C" then
			-- smoke alarm, sprinkler and air vent
			local vx, vz = x0 + w * 0.5, z0 + d * 0.27
			C(id, "white", 0.06, 0.035, vx + 0.9, 2.98, vz + 0.5) C(id, "red", 0.006, 0.01, vx + 0.93, 2.96, vz + 0.5)
			C(id, "brass", 0.012, 0.06, vx - 0.9, 2.965, vz + 0.5) C(id, "brass", 0.03, 0.006, vx - 0.9, 2.934, vz + 0.5)
			B(id, "grey", 0.56, 0.02, 0.36, vx, 2.985, vz) B(id, "black", 0.5, 0.012, 0.3, vx, 2.976, vz)
			for i = 0, 6 do B(id, "white", 0.5, 0.012, 0.022, vx, 2.968, vz - 0.13 + i * 0.043, 0, 0.5) end
			onCeil("dirt", vx, vz, 0.95, SOOT, 0.6)
			-- cobwebs in two corners
			stick(at(x0, 3, z0, 0) * CFrame.new(0.28 * S, -0.28 * S, 0.05), Vector3.new(0.56 * S, 0.56 * S, 0.02), Enum.NormalId.Back, "web", { 200, 200, 192 }, 0.35)
			stick(at(x1, 3, z0, -pi / 2) * CFrame.new(0.28 * S, -0.28 * S, 0.05), Vector3.new(0.56 * S, 0.56 * S, 0.02), Enum.NormalId.Back, "web", { 200, 200, 192 }, 0.35)
		end
	end
	for i, s in W.solids do -- soft shadow where furniture meets the floor
		if i ~= W.gurBox + 1 and i ~= 6 then
			onFloor("shadow", (s[1] + s[3]) / 2, (s[2] + s[4]) / 2, (s[3] - s[1]) * 1.35 + 0.1, (s[4] - s[2]) * 1.35 + 0.1, { 0, 0, 0 }, 0.6)
		end
	end
	local num = 0
	for _, id in { "R", "A", "K", "H", "O", "E", "L", "G" } do -- light switch both sides, room number, kick marks
		local d
		for _, q in W.doors do if q.id == id then d = q end end
		num += 1
		local out = if d.z < 0 then 1 else -1 -- toward the corridor
		for _, s in { out, -out } do
			local room, z, ry = if s == out then "C" else id, d.z + s * 0.1, if s > 0 then 0 else pi
			local x = d.x + 0.78
			B(room, "white", 0.085, 0.085, 0.012, x, 1.2, z + s * 0.006) B(room, "cream", 0.03, 0.045, 0.014, x, 1.2, z + s * 0.013, 0, s * 0.12)
			if room ~= "C" then C(room, "white", 0.009, 1.72, x, 2.1, z + s * 0.009) end
			onWall("dirt", x, 1.2, z, ry, 0.4, 0.4, GRIME, 0.8)
			onFloor("scuff", d.x, d.z + s * 0.55, 1.1, 0.9, SOOT, 0.25)
		end
		sign("C", tostring(num), 0.13, 0.13, d.x - 0.78, 1.6, d.z + out * 0.108, if out > 0 then 0 else pi, { 30, 50, 46 }, { 222, 224, 214 })
		B("C", "dark", 0.34, 0.05, 0.05, d.x - 0.2, 2.12, d.z + out * 0.13) -- door closer
	end
	local function socket(r, x, z, ry) local cf = at(x, 0.32, z, ry) put(r, "white", cf, Vector3.new(0.44, 0.26, 0.04)) for _, u in { -0.1, 0.1 } do put(r, "black", cf * CFrame.new(u, 0.01, 0.015), Vector3.new(0.07, 0.08, 0.02)) end end
	local function clock(r, x, y, z, ax, s) -- stopped at 3:33
		local ry = if ax == "z" then (if s > 0 then 0 else pi) else (if s > 0 then pi / 2 else -pi / 2)
		local cf = at(x, y, z, ry)
		local function disc(k, rad, th, o) put(r, k, cf * CFrame.new(0, 0, o * S) * CFrame.Angles(0, pi / 2, 0), Vector3.new(th * S, rad * 2 * S, rad * 2 * S), Enum.PartType.Cylinder) end
		disc("black", 0.165, 0.04, 0.02) disc("paper", 0.15, 0.006, 0.041)
		for i = 0, 11 do put(r, "black", cf * CFrame.Angles(0, 0, i * pi / 6) * CFrame.new(0, 0.128 * S, 0.046 * S), Vector3.new(if i % 3 == 0 then 0.035 else 0.02, 0.09, 0.02)) end
		for _, h in { { -1.859, 0.075, 0.04 }, { -3.456, 0.115, 0.025 } } do put(r, "black", cf * CFrame.Angles(0, 0, h[1]) * CFrame.new(0, h[2] / 2 * S, 0.049 * S), Vector3.new(h[3], h[2] * S, 0.02)) end
		put(r, "red", cf * CFrame.Angles(0, 0, 0.6) * CFrame.new(0, 0.045 * S, 0.053 * S), Vector3.new(0.015, 0.38, 0.02))
	end
	local function papers(r, x, y, z, ry, w, h, count) -- pinned to a wall
		local cf = at(x, y, z, ry)
		for i = 1, count do
			local u, v = rnd(-0.42, 0.42) * w, rnd(-0.38, 0.38) * h
			put(r, if math.random() < 0.6 then "paper" else "old", cf * CFrame.new(u * S, v * S, 0.01 + i * 0.006) * CFrame.Angles(0, 0, rnd(-0.12, 0.12)), Vector3.new(rnd(0.4, 0.62), rnd(0.5, 0.85), 0.02))
			put(r, if i % 2 == 0 then "red" else "blue", cf * CFrame.new(u * S, v * S + 0.2, 0.05 + i * 0.006), Vector3.one * 0.045, Enum.PartType.Ball)
		end
	end
	local function clip(r, x, y, z, ry) B(r, "wood", 0.23, 0.008, 0.32, x, y, z, ry) B(r, "paper", 0.2, 0.004, 0.28, x, y + 0.006, z, ry) local cf = at(x, y + 0.012, z, ry) put(r, "steel", cf * CFrame.new(0, 0, -0.42), Vector3.new(0.26, 0.05, 0.09)) for i = 1, 5 do put(r, "grey", cf * CFrame.new(-0.03, -0.006, -0.28 + i * 0.1), Vector3.new(0.42, 0.02, 0.012)) end end
	local function bottle(r, k, x, y, z, s) C(r, k, 0.035 * s, 0.14 * s, x, y + 0.07 * s, z) C(r, k, 0.014 * s, 0.05 * s, x, y + 0.16 * s, z) C(r, "white", 0.017 * s, 0.022 * s, x, y + 0.19 * s, z) B(r, "paper", 0.04 * s, 0.05 * s, 0.071 * s, x, y + 0.07 * s, z) end
	local function mug(r, k, x, y, z) C(r, k, 0.04, 0.095, x, y + 0.048, z) C(r, "leather", 0.034, 0.004, x, y + 0.096, z) B(r, k, 0.035, 0.05, 0.01, x + 0.05, y + 0.05, z) end
	local function pens(r, x, y, z) C(r, "black", 0.035, 0.1, x, y + 0.05, z) for i, k in { "blue", "red", "steel", "yellow" } do local a = i * 1.6 rod(r, k, 0.004, { x, y + 0.03, z }, { x + math.cos(a) * 0.035, y + 0.17, z + math.sin(a) * 0.035 }) end end
	local function bin(r, k, lid, x, z, h) C(r, k, 0.17, h, x, h / 2, z) C(r, lid, 0.18, 0.04, x, h + 0.02, z) B(r, "dark", 0.1, 0.03, 0.09, x, 0.04, z - 0.18) onFloor("splat", x + 0.1, z - 0.2, 0.7, 0.7, GRIME, 0.5) end
	local function dispenser(r, k, x, y, z, s) B(r, k, 0.13, 0.24, 0.11, x, y, z + s * 0.055) B(r, "dark", 0.05, 0.03, 0.05, x, y - 0.13, z + s * 0.07) end
	local function hanging(r, k, x, y, z, ry) -- a coat on a hook, front facing +z before turning
		local cf = at(x, y, z, ry)
		put(r, "steel", cf * CFrame.new(0, 0.06 * S, 0.05 * S), Vector3.new(0.06, 0.06, 0.3))
		for i = -2, 2 do put(r, k, cf * CFrame.new(i * 0.075 * S, (-0.55 - math.abs(i) * 0.012) * S, (0.05 + (i % 2) * 0.018) * S) * CFrame.Angles(0, i * 0.12, i * 0.022), Vector3.new(0.085 * S, 1.08 * S, 0.05 * S)) end
		for _, s in { -1, 1 } do put(r, k, cf * CFrame.new(s * 0.215 * S, -0.42 * S, 0.055 * S) * CFrame.Angles(0, 0, s * 0.09), Vector3.new(0.09 * S, 0.68 * S, 0.08 * S)) put(r, "black", cf * CFrame.new(s * 0.0 * S, (-0.4 + s * 0.12) * S, 0.082 * S), Vector3.one * 0.05, Enum.PartType.Ball) end
	end
	local function plant(r, x, z)
		C(r, "copper", 0.15, 0.28, x, 0.14, z) C(r, "soil", 0.135, 0.02, x, 0.285, z)
		for i = 1, 13 do local a = i * 2.4 local l = rnd(0.25, 0.5) local mx, mz = x + math.cos(a) * l * 0.35, z + math.sin(a) * l * 0.35 local top = 0.3 + rnd(0.3, 0.75) rod(r, "leaf", 0.005, { x, 0.29, z }, { mx, top, mz }) put(r, "leaf", CFrame.lookAt(Vector3.new(mx, top, mz) * S, Vector3.new(x + math.cos(a) * l * 0.8, top - rnd(0.05, 0.25), z + math.sin(a) * l * 0.8) * S) * CFrame.new(0, 0, -0.3), Vector3.new(0.17, 0.02, 0.62)) end
		for _ = 1, 5 do put(r, "leaf", at(x + rnd(-0.35, 0.35), 0.008, z + rnd(-0.3, 0.3), rnd(0, 6)), Vector3.new(0.15, 0.02, 0.4)) end
	end
	local function gloves(r, x, y, z, ry) for i, k in { "blue", "white", "scrub" } do local cf = at(x, y + (i - 1) * 0.105, z, ry) put(r, k, cf, Vector3.new(0.72, 0.3, 0.26)) put(r, "black", cf * CFrame.new(0, 0, 0.125), Vector3.new(0.3, 0.12, 0.02)) put(r, "cloth", cf * CFrame.new(0.02, -0.01, 0.15), Vector3.new(0.16, 0.08, 0.05)) end end
	local function books(r, x, y, z, count, along) local o = 0 for i = 1, count do local t, h = rnd(0.02, 0.045), rnd(0.2, 0.27) B(r, ({ "navy", "red", "green", "old", "leather", "blue" })[i % 6 + 1], if along then t else 0.17, h, if along then 0.17 else t, if along then x + o else x, y + h / 2, if along then z else z + o) o += t + 0.004 end end
	local function stripes(r, x0, x1, z, w) for i = 0, math.floor((x1 - x0) / 0.24) do B(r, if i % 2 == 0 then "yellow" else "stripe", 0.24, 0.006, w, x0 + 0.12 + i * 0.24, 0.003, z).CastShadow = false end end

	-- ---------- corridor ----------
	clock("C", 0.9, 2.15, -1.2, "z", 1)
	B("C", "wood", 1.25, 0.85, 0.03, -6.9, 1.65, -1.185) B("C", "pale", 1.17, 0.77, 0.032, -6.9, 1.65, -1.18) papers("C", -6.9, 1.65, -1.162, 0, 1.17, 0.77, 9)
	sign("C", "Fire point", 0.3, 0.12, 7.4, 1.62, -1.19, 0, { 150, 30, 26 }, { 240, 240, 232 }) B("C", "dark", 0.18, 0.03, 0.12, 7.4, 1.0, -1.12) C("C", "black", 0.03, 0.07, 7.4, 1.21, -1.05) hose("C", "black", 0.012, { { 7.43, 1.2, -1.03 }, { 7.52, 1.1, -1.02 }, { 7.5, 0.85, -1.0 } })
	sign("C", "Quiet, please.\nFamilies may be present.", 0.62, 0.3, 3.1, 1.7, -1.19, 0, PAPER, INK)
	sign("C", "Fire exit: keep clear", 0.7, 0.15, 12.7, 1.75, 1.19, pi, { 20, 74, 44 }, { 226, 236, 226 })
	-- mop, bucket and wet floor sign
	B("C", "yellow", 0.34, 0.28, 0.26, 13.2, 0.2, -0.92) B("C", "blueglass", 0.3, 0.01, 0.22, 13.2, 0.31, -0.92) B("C", "yellow", 0.2, 0.16, 0.2, 13.2, 0.42, -0.98) rod("C", "pale", 0.013, { 13.2, 0.3, -0.92 }, { 13.38, 1.5, -1.16 }) for i = 0, 7 do rod("C", "cloth", 0.012, { 13.2, 0.42, -0.92 }, { 13.2 + math.cos(i) * 0.08, 0.28, -0.92 + math.sin(i) * 0.08 }) end
	for _, s in { -1, 1 } do B("C", "yellow", 0.28, 0.6, 0.012, 12.45, 0.29, -0.72 + s * 0.1, 0, -s * 0.33) end sign("C", "Caution\nwet floor", 0.2, 0.2, 12.45, 0.36, -0.59, 0, { 196, 158, 38 }, { 20, 20, 20 }, -0.33)
	onFloor("puddle", 12.6, -0.1, 1.5, 1.2, { 26, 30, 32 }, 0.5)
	for _, x in { -13.2, -8.2, -1, 6.4 } do socket("C", x, -1.195, 0) end for _, x in { -13, -3.2, 4.8, 12.2 } do socket("C", x, 1.195, pi) end
	for i = 0, 6 do C("C", "dark", 0.075, 0.03, -12.2 + i * 4, 2.78, -1.02, "x") end C("C", "red", 0.09, 0.02, 2.2, 2.6, -1.02) C("C", "copper", 0.02, 0.18, 2.2, 2.7, -1.02)
	onFloor("puddle", 2.3, -0.8, 0.8, 0.6, { 26, 28, 30 }, 0.5) onWall("streak", 2.2, 2, -1.2, 0, 0.7, 1.6, RUST, 0.7)
	for _, x in { -12, -7, 0.2, 5.8 } do B("C", "black", 1.6, 0.004, 0.02, x, 0.003, 0.25, rnd(-0.03, 0.03)).Transparency = 0.6 end
	B("C", "white", 0.26, 0.26, 0.012, -7.4, 1.5, 1.065) B("C", "red", 0.12, 0.035, 0.01, -7.4, 1.5, 1.056) B("C", "red", 0.035, 0.12, 0.011, -7.4, 1.5, 1.056) B("C", "steel", 0.02, 0.05, 0.02, 8.45, 1.5, 1.08) sign("C", "Danger\n415 volts", 0.22, 0.16, 8.62, 1.6, 1.085, pi, { 196, 158, 38 }, { 20, 20, 20 })
	onWall("hand", -4.55, 1.25, 1.2, pi, 0.2, 0.2, OLD, 0.75) onWall("hand", -4.32, 1.12, 1.2, pi, 0.2, 0.2, OLD, 0.45)

	-- ---------- reception ----------
	clock("R", -12.5, 2.2, -1.4, "z", -1)
	stripes("R", -12.9, -10.3, -7.05, 0.12)
	C("R", "brass", 0.045, 0.02, -8.25, 1.055, -3.82) O("R", "brass", 0.038, -8.25, 1.072, -3.82) pens("R", -9.05, 1.043, -3.4) mug("R", "blue", -10.3, 1.043, -3.75)
	B("R", "leather", 0.42, 0.015, 0.3, -8.72, 1.056, -3.38) for _, s in { -1, 1 } do B("R", "paper", 0.19, 0.02, 0.27, -8.72 + s * 0.1, 1.068, -3.38, 0, 0, -s * 0.05) end sign("R", "Visitors must sign in", 0.3, 0.08, -8.7, 1.13, -3.28, 0, PAPER, INK, -0.3)
	for i = 0, 2 do B("R", "card", 0.26, 0.018, 0.33, -10.25 + i * 0.01, 1.055 + i * 0.02, -3.42, i * 0.12) end B("R", "black", 0.06, 0.03, 0.1, -9.2, 1.06, -3.86)
	hose("R", "black", 0.008, { { -9.6, 1.0, -3.95 }, { -9.62, 0.4, -4.0 }, { -9.4, 0.02, -4.05 }, { -8.6, 0.02, -4.1 }, { -8.0, 0.02, -3.9 } })
	C("R", "blueglass", 0.13, 0.36, -13.62, 1.27, -1.78) B("R", "white", 0.32, 1.05, 0.32, -13.62, 0.55, -1.78) B("R", "dark", 0.012, 0.18, 0.2, -13.455, 0.86, -1.78) for _, s in { -1, 1 } do C("R", if s > 0 then "red" else "blue", 0.012, 0.04, -13.43, 0.92, -1.78 + s * 0.05, "x") end
	plant("R", -7.68, -1.85)
	B("R", "wood", 0.9, 0.7, 0.03, -7.32, 1.7, -3, pi / 2) B("R", "pale", 0.84, 0.64, 0.032, -7.335, 1.7, -3, pi / 2) papers("R", -7.355, 1.7, -3, -pi / 2, 0.84, 0.64, 6)
	sign("R", "November\n\nM  T  W  T  F  S  S\n1  2  3  4  5  6  7\n8  9  10  11  12  13  14\n15  16  17  18  19  20  21\n22  23  24  25  26  27  28\n29  30", 0.34, 0.44, -13.885, 1.75, -4.9, pi / 2, PAPER, INK) sign("R", "Bereavement support\nPlease ask at the desk", 0.42, 0.58, -13.885, 1.7, -3.3, pi / 2, { 96, 122, 128 }, { 232, 234, 226 })
	for i = 0, 3 do B("R", "paper", 0.2, 0.006, 0.28, -13.52, 0.485 + i * 0.006, -3.22, 1.5 + i * 0.2) end
	B("R", "grey", 0.05, 0.42, 0.34, -7.33, 1.55, -4.35) for i = 0, 9 do C("R", "brass", 0.007, 0.05, -7.365, 1.66 - (i // 5) * 0.17, -4.47 + (i % 5) * 0.06) end
	onFloor("puddle", -11.4, -6.85, 1.3, 0.6, { 24, 26, 28 }, 0.5) for i = 0, 4 do for _, s in { -0.28, 0.28 } do onFloor("scuff", -11.6 + s, -6.6 + i * 0.75, 0.24, 0.9, SOOT, 0.3) end end
	for i = 0, 2 do bottle("R", "white", -7.55, 0.14, -6.2 + i * 0.1, 0.9) end

	-- ---------- autopsy ----------
	B("A", "white", 1.5, 0.9, 0.02, 0.2, 1.65, -1.415) B("A", "steel", 1.54, 0.03, 0.06, 0.2, 1.19, -1.44) for i, k in { "black", "red", "blue" } do C("A", k, 0.009, 0.12, -0.2 + i * 0.16, 1.215, -1.45, "x") end
	sign("A", "Table 1    24-117\nTable 2    out of use\n\nTheatre cleaned  Sunday\nDrains  reported again", 1.3, 0.72, 0.2, 1.67, -1.428, pi, { 205, 207, 200 }, { 36, 48, 92 }, 0, true).Name = "Whiteboard"
	for i = 0, 2 do hanging("A", if i == 1 then "green" else "coat", -6.5 + i * 0.6, 1.85, -1.4, pi) end
	gloves("A", -7.055, 1.3, -4.6, pi / 2) sign("A", "Gloves", 0.24, 0.07, -7.085, 1.64, -4.6, pi / 2, PAPER, INK)
	dispenser("A", "white", -5.95, 1.3, -8.4, 1) dispenser("A", "blue", -5.3, 1.3, -8.4, 1)
	B("A", "yellow", 0.2, 0.26, 0.16, -2.75, 1.055, -8.16) B("A", "red", 0.21, 0.04, 0.17, -2.75, 1.2, -8.16) sign("A", "Sharps", 0.15, 0.06, -2.75, 1.05, -8.075, 0, PAPER, { 140, 30, 26 })
	for i = 0, 4 do C("A", "steel", 0.11 - i * 0.004, 0.02, -4.75, 0.935 + i * 0.022, -8.1) end bottle("A", "white", -4.4, 0.922, -8.0, 1.2) bottle("A", "blueglass", -4.28, 0.922, -8.1, 1.1) C("A", "cloth", 0.06, 0.26, -5.05, 0.985, -7.95, "x")
	C("A", "white", 0.055, 0.24, -6.55, 1.045, -8.15) for i = 0, 3 do B("A", "cloth", 0.26, 0.022, 0.2, -6.78, 0.934 + i * 0.022, -6.735, i * 0.05) end clip("A", -6.78, 0.93, -6.49, pi / 2)
	bin("A", "yellow", "yellow", -6.9, -4.85, 0.58) sign("A", "Clinical waste", 0.24, 0.08, -6.9, 0.4, -4.675, 0, { 196, 158, 38 }, { 20, 20, 20 })
	hose("A", "rubber", 0.014, { { -1.75, 0.96, -4.72 }, { -1.65, 0.8, -4.62 }, { -1.62, 0.3, -4.6 }, { -1.7, 0.03, -4.45 }, { -2.2, 0.02, -4.2 }, { -2.8, 0.02, -4.25 }, { -3.3, 0.02, -4.1 } })
	C("A", "steel", 0.02, 0.3, -1.75, 1.08, -4.75) C("A", "steel", 0.015, 0.18, -1.84, 1.22, -4.75, "x")
	C("A", "grey", 0.14, 0.26, -3.7, 0.13, -5.3) C("A", "dark", 0.128, 0.01, -3.7, 0.262, -5.3)
	for i = -3, 3 do B("A", "steel", 0.012, 0.012, 0.22, -3.9 + i * 0.03, 0.018, -4.2) end onFloor("stain", -3.8, -4.3, 1.5, 1.3, GRIME, 0.75) onFloor("stain", -2.9, -5.9, 1.2, 1, OLD, 0.35) onFloor("splat", -2.3, -4.1, 0.9, 0.8, OLD, 0.6) onFloor("splat", -3.5, -5.8, 0.6, 0.6, OLD, 0.45)
	for _, s in { -1, 1 } do for i = 0, 5 do C("A", "dark", 0.008, 0.004, -3.75 + i * 0.12, 0.928, -5 + s * 0.3) end end
	onWall("streak", -5.6, 1.35, -8.4, 0, 0.9, 0.9, RUST, 0.6) for _, x in { -6.6, -1.6 } do socket("A", x, -1.405, pi) end
	C("A", "white", 0.012, 2.0, 0.9, 2.0, -8.39) sign("A", "X", 0.07, 0.07, -0.9, 2.24, -8.27, 0, { 120, 140, 146 }, INK)
	B("A", "black", 0.42, 0.02, 0.14, 0.92, 0.94, -7.75, pi / 2) B("A", "black", 0.06, 0.025, 0.1, 0.92, 0.94, -6.75)

	-- ---------- cold storage ----------
	B("K", "white", 1.3, 0.42, 0.5, 2.75, 2.68, -1.72) for i = 0, 1 do local x = 2.45 + i * 0.6 C("K", "black", 0.17, 0.01, x, 2.68, -1.975, "z") for j = 0, 3 do B("K", "steel", 0.33, 0.008, 0.012, x, 2.68, -1.985, 0, 0, j * pi / 4) end end C("K", "copper", 0.015, 0.3, 3.45, 2.75, -1.6, "x") onWall("streak", 2.8, 1.9, -1.4, pi, 1.1, 1.2, RUST, 0.6)
	for r = 0, 2 do for c = 0, 3 do onWall("dirt", 2.75 + c * 1.32, 2.0 - r * 0.76, -6.155, 0, 1.2, 0.68, { 206, 218, 222 }, rnd(0.18, 0.34)) end end
	for i, x in { 3.4, 5.6 } do onFloor("puddle", x, -5.65 + i * 0.15, 1.2, 0.7, { 24, 30, 34 }, 0.5) end onFloor("puddle", 2.7, -2, 0.8, 0.7, { 24, 30, 34 }, 0.55)
	for i = 0, 2 do local x = 2.4 + i * 0.36 B("K", "wood", 0.24, 0.33, 0.01, x, 1.45, -1.41) B("K", "paper", 0.2, 0.27, 0.012, x, 1.43, -1.415) B("K", "steel", 0.08, 0.03, 0.02, x, 1.59, -1.42) end sign("K", "Drawer log", 0.4, 0.09, 2.76, 1.72, -1.41, pi, PAPER, INK)
	C("K", "white", 0.02, 0.24, 7.86, 1.35, -3.6) C("K", "red", 0.006, 0.15, 7.838, 1.32, -3.6) hanging("K", "navy", 6.9, 1.85, -1.4, pi) socket("K", 6.1, -1.405, pi) for i = 0, 3 do C("K", "steel", 0.03, 0.02, 5.98 + i * 0.6, 0.35, -2.1) end
	for i = -5, 5 do B("K", "steel", 0.012, 0.01, 0.16, 4.75 + i * 0.03, 0.006, -4) end onFloor("stain", 4.75, -4, 1.1, 1, GRIME, 0.7) onWall("hand", 3.45, 1.45, -6.15, 0, 0.2, 0.2, OLD, 0.5)

	-- ---------- changing ----------
	for i = 0, 5 do sign("H", ({ "E. Ward", "A. Okoro", "", "J. Lund", "", "Agency" })[i + 1], 0.16, 0.05, 13.34, 1.42, -5.5 + i * 0.48, -pi / 2, PAPER, INK) for k = 0, 2 do B("H", "black", 0.008, 0.008, 0.22, 13.344, 0.25 + k * 0.05, -5.5 + i * 0.48) end if i % 2 == 0 then B("H", "brass", 0.03, 0.045, 0.04, 13.32, 0.91, -5.36 + i * 0.48) end end
	for i, z in { -4.85, -3.9 } do for _, s in { -0.07, 0.07 } do B("H", if i == 1 then "white" else "leather", 0.27, 0.05, 0.095, 12.2, 0.025, z + s) B("H", if i == 1 then "white" else "leather", 0.13, 0.07, 0.09, 12.26, 0.08, z + s) end end
	for i = 0, 2 do B("H", "cloth", 0.3, 0.05, 0.4, 12.2, 0.5 + i * 0.05, -4.55, i * 0.08) end
	dispenser("H", "white", 9.2, 1.3, -5.9, 1) dispenser("H", "white", 10.0, 1.3, -5.9, 1) B("H", "grey", 0.28, 0.34, 0.12, 10.75, 1.45, -5.84) B("H", "paper", 0.2, 0.1, 0.01, 10.75, 1.25, -5.8) C("H", "grey", 0.16, 0.42, 10.75, 0.21, -5.68) for i = 1, 6 do O("H", "paper", 0.045, 10.75 + math.cos(i * 1.1) * 0.08, 0.43, -5.68 + math.sin(i * 1.1) * 0.08) end
	sign("H", "Now wash\nyour hands", 0.34, 0.26, 9.6, 2.22, -5.885, 0, { 40, 84, 110 }, { 232, 236, 232 }) for _, x in { 9.2, 10 } do C("H", "steel", 0.02, 0.012, x, 0.962, -5.7) B("H", "steel", 0.02, 0.02, 0.13, x, 1.14, -5.8) for _, s in { -1, 1 } do C("H", if s > 0 then "red" else "blue", 0.014, 0.03, x + s * 0.08, 0.97, -5.86) end onWall("streak", x, 0.7, -5.9, 0, 0.4, 0.5, RUST, 0.5) end
	C("H", "cloth", 0.24, 0.7, 13.5, 0.37, -1.95) for i = 0, 5 do put("H", if i % 2 == 0 then "scrub" else "cloth", at(13.5 + math.cos(i) * 0.09, 0.73 + i * 0.012, -1.95 + math.sin(i) * 0.09, i, 0.3, 0.2), Vector3.new(0.75, 0.16, 0.5)) end C("H", "dark", 0.25, 0.02, 13.5, 0.72, -1.95)
	onFloor("puddle", 9.75, -5.05, 1.1, 0.7, { 24, 28, 30 }, 0.5) onWall("dirt", 9.6, 1.65, -5.875, 0, 1.45, 0.76, { 60, 62, 58 }, 0.5) onWall("hand", 10.02, 1.72, -5.872, 0, 0.19, 0.19, { 190, 200, 200 }, 0.4)
	for i = 0, 2 do B("H", "white", 0.3, 0.16, 0.3, 8.35, 1.765, -4.05 + i * 0.42) sign("H", ({ "Masks", "Caps", "Gloves" })[i + 1], 0.18, 0.06, 8.505, 1.765, -4.05 + i * 0.42, pi / 2, PAPER, INK) end for _, s in { -0.07, 0.07 } do B("H", "rubber", 0.27, 0.34, 0.1, 8.35, 0.32, -3.95 + s) end socket("H", 9.9, -1.405, pi)

	-- ---------- office ----------
	clock("O", -13.9, 2.25, 4.6, "x", 1)
	B("O", "black", 0.44, 0.02, 0.15, -12, 0.797, 5.03) for r = 0, 3 do for c = 0, 11 do B("O", "grey", 0.026, 0.008, 0.024, -12.18 + c * 0.033, 0.81, 4.98 + r * 0.033) end end
	pens("O", -10.75, 0.785, 5.52) for i = 0, 5 do B("O", ({ "card", "old", "green" })[i % 3 + 1], 0.25, 0.02, 0.33, -11.35, 0.797 + i * 0.021, 5.42, rnd(-0.1, 0.1)) end B("O", "wood", 0.17, 0.21, 0.015, -12.35, 0.89, 5.45, 2.8, 0.2) B("O", "paper", 0.13, 0.17, 0.016, -12.352, 0.891, 5.446, 2.8, 0.2) B("O", "black", 0.05, 0.035, 0.13, -11.15, 0.803, 4.9, 0.5)
	hose("O", "black", 0.005, { { -10.95, 0.8, 5.28 }, { -10.8, 0.79, 5.4 }, { -10.63, 0.78, 5.45 }, { -10.6, 0.1, 5.5 }, { -10.6, 0.02, 6.2 } })
	C("O", "dark", 0.14, 0.32, -13.1, 0.16, 5.3) for i = 1, 9 do O("O", "paper", rnd(0.03, 0.045), -13.1 + math.cos(i * 1.3) * 0.08 * (i % 3), 0.33 + (i % 2) * 0.03, 5.3 + math.sin(i * 1.3) * 0.08 * (i % 3)) end O("O", "paper", 0.04, -12.85, 0.04, 5.0) O("O", "paper", 0.036, -13.3, 0.036, 4.85)
	B("O", "leather", 2.3, 0.006, 1.5, -10.9, 0.003, 3.3).Material = M.Carpet B("O", "red", 2.1, 0.012, 1.3, -10.9, 0.006, 3.3).Material = M.Carpet onFloor("dirt", -10.9, 3.3, 2.2, 1.4, SOOT, 0.8, 0, 0.012)
	for i = 0, 1 do B("O", "card", 0.42, 0.28, 0.36, -13.55, 1.5, 2.05 + i * 0.5, i * 0.1) end C("O", "dark", 0.09, 0.02, -13.55, 1.365, 3.35) C("O", "dark", 0.012, 0.2, -13.55, 1.46, 3.35) C("O", "black", 0.14, 0.05, -13.52, 1.66, 3.35, "x") for i = 0, 3 do B("O", "grey", 0.01, 0.1, 0.05, -13.485, 1.66 + math.cos(i * pi / 2) * 0.06, 3.35 + math.sin(i * pi / 2) * 0.06, 0, i * pi / 2) end
	hanging("O", "navy", -9.4, 1.85, 1.4, 0) hanging("O", "coat", -8.85, 1.85, 1.4, 0) for i = 0, 4 do local h = 0.05 * i rod("O", "black", 0.012 + (if i == 4 then 0 else 0.004), { -8.35, 0.75 - h * 3, 1.5 }, { -8.35, 0.6 - h * 3, 1.5 }) end
	sign("O", "County medical register\n1955 to present", 0.5, 0.36, -13.885, 1.85, 5.8, pi / 2, { 78, 60, 40 }, { 214, 200, 160 }) B("O", "wood", 0.62, 0.48, 0.02, -12.4, 1.85, 6.885) sign("O", "Diploma in\nForensic Pathology", 0.52, 0.38, -12.4, 1.85, 6.87, pi, PAPER, INK) B("O", "wood", 0.48, 0.6, 0.02, -11.6, 1.85, 6.885) sign("O", "County General\nstaff, 1974", 0.4, 0.5, -11.6, 1.85, 6.87, pi, { 92, 90, 82 }, { 200, 198, 186 })
	B("O", "white", 0.3, 0.34, 0.26, -10.4, 0.17, 6.7) plant("O", -8.4, 6.5) for i = 0, 2 do B("O", "old", 0.22, 0.06, 0.3, -8.35, 1.93 + i * 0.06, 4.2 + i * 0.03, i * 0.2) end mug("O", "red", -8.35, 1.9, 4.75) socket("O", -12.9, 6.895, pi)

	-- ---------- evidence ----------
	for i = 0, 1 do B("E", "card", 0.46, 0.34, 0.42, -3.42 - i * 0.02, 0.17 + i * 0.35, 6.12, i * 0.15) end B("E", "old", 0.47, 0.006, 0.06, -3.44, 0.695, 6.12, 0.15)
	for _, s in { -0.19, 0.19 } do rod("E", "pale", 0.018, { -3.45, 0, 5.1 + s }, { -3.12, 2.3, 5.1 + s }) end for i = 1, 6 do local t = i / 7 C("E", "pale", 0.014, 0.38, -3.45 + 0.33 * t, 2.3 * t, 5.1, "z") end
	B("E", "leather", 0.3, 0.03, 0.22, -4.4, 0.895, 6.08) B("E", "paper", 0.28, 0.012, 0.2, -4.4, 0.916, 6.08) clip("E", -4.55, 0.886, 5.72, 0.3) pens("E", -5.45, 0.88, 5.72) C("E", "steel", 0.05, 0.012, -4.95, 0.888, 6.14) for i = 0, 2 do B("E", "old", 0.13, 0.004, 0.2, -5.0 + i * 0.06, 0.884 + i * 0.004, 5.72, i * 0.4) end
	sign("E", "Sign out every box", 0.6, 0.16, -4.9, 1.75, 6.385, pi, PAPER, { 140, 30, 26 }) sign("E", "Retain 30 years", 0.4, 0.12, -7.885, 2.4, 3.4, pi / 2, PAPER, INK) for _, x in { -7.6, -7.0, -6.6 } do B("E", "card", 0.36, 0.26, 0.38, x, 2.33, 5.75, rnd(-0.15, 0.15)) end for i = 0, 4 do B("E", if i % 2 == 0 then "card" else "old", 0.36, 0.22, 0.3, -3.4, 2.295, 2 + i * 0.46, rnd(-0.2, 0.2)) end
	for _ = 1, 7 do B("E", "paper", 0.21, 0.004, 0.29, rnd(-6, -4), 0.006 + math.random() * 0.004, rnd(2.2, 5), rnd(0, 6)) end C("E", "black", 0.007, 0.56, -5.5, 2.73, 5.4) for _, z in { 2.6, 4.2, 5.75 } do onWall("dirt", -7.1, 1.1, z - 0.26, pi, 1.3, 1.9, { 110, 104, 90 }, 0.25) end

	-- ---------- laboratory ----------
	for i = 0, 5 do local x = -2.2 + i * 0.13 C("L", "glass", 0.035 + (i % 3) * 0.012, 0.1 + (i % 2) * 0.05, x - 0.05, 0.98 + (i % 2) * 0.025, 7.5) end for i, k in { "blueglass", "amber", "glass", "amber", "blueglass" } do bottle("L", k, 3.95 + i * 0.13, 0.922, 7.7, 1 + (i % 2) * 0.25) end
	B("L", "wood", 0.34, 0.1, 0.08, 0.52, 0.97, 4.3) for i = 0, 6 do local x = 0.385 + i * 0.045 C("L", "glass", 0.012, 0.16, x, 1.03, 4.3) C("L", ({ "red", "yellow", "blueglass" })[i % 3 + 1], 0.01, 0.06, x, 0.99, 4.3) end
	clip("L", 0.75, 0.93, 4.72, 0.2) clip("L", 2.95, 0.93, 4.35, -0.4) mug("L", "white", 3.1, 0.924, 4.72) C("L", "steel", 0.05, 0.03, 0.84, 0.937, 4.2) C("L", "brass", 0.012, 0.14, 0.84, 1.02, 4.2) for i = 0, 3 do C("L", "glass", 0.05, 0.012, 1.45 + (i % 2) * 0.12, 0.93 + (i // 2) * 0.014, 4.2) end
	B("L", "dark", 0.62, 0.02, 0.4, -2.62, 0.925, 6.4, pi / 2) C("L", "steel", 0.014, 0.3, -2.84, 1.07, 6.4) C("L", "steel", 0.012, 0.18, -2.76, 1.21, 6.4, "x") for i = 0, 3 do C("L", "brass", 0.012, 0.09, -2.55, 0.97, 4.5 + i * 0.35) end dispenser("L", "white", -1.0, 1.35, 7.9, -1) for i = 0, 4 do bottle("L", if i % 2 == 0 then "amber" else "white", -2.62, 0.922, 4.4 + i * 0.13, 1) end gloves("L", -2.86, 1.35, 4.5, pi / 2)
	local _, g = sign("L", nil, 1.5, 0.95, 0.2, 1.95, 7.885, pi, { 212, 208, 192 }) -- table of the elements
	local tone = { rgb(150, 74, 62), rgb(168, 130, 60), rgb(92, 122, 104), rgb(72, 96, 126), rgb(120, 92, 122) }
	for r = 0, 6 do for c = 0, 17 do if (r == 0 and (c == 0 or c == 17)) or ((r == 1 or r == 2) and (c < 2 or c > 11)) or r > 2 then new("Frame", { BorderSizePixel = 0, BackgroundColor3 = tone[if c < 2 then 1 elseif c < 12 then 2 elseif c < 16 then 3 elseif c == 16 then 4 else 5], Position = UDim2.fromScale(0.04 + c * 0.0515, 0.2 + r * 0.1), Size = UDim2.fromScale(0.045, 0.085) }, g) end end end new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.1, 0.03), Size = UDim2.fromScale(0.8, 0.13), Text = "The Elements", TextScaled = true, FontFace = roblox.Font.fromEnum(Enum.Font.SourceSansBold), TextColor3 = rgb(30, 34, 36) }, g)
	bin("L", "yellow", "red", 5.6, 6.6, 0.5) for i = 0, 1 do hanging("L", "coat", 5.9, 1.85, 4.5 + i * 0.55, -pi / 2) end B("L", "green", 0.3, 0.05, 0.22, 5.75, 1.05, 5.65) C("L", "steel", 0.09, 0.03, 5.72, 1.09, 5.65) sign("L", "Eye wash", 0.3, 0.12, 5.885, 1.4, 5.65, -pi / 2, { 20, 84, 50 }, { 230, 238, 230 }) for _, s in { -1, 1 } do C("L", "yellow", 0.015, 0.05, 5.72, 1.13, 5.65 + s * 0.04) end
	for _, x in { -1.4, 0.6, 2.8, 4.4 } do socket("L", x, 7.895, pi) end onFloor("splat", 0.9, 5.4, 0.9, 0.8, { 70, 44, 20 }, 0.6) onFloor("stain", 3.4, 6.5, 1.2, 1, { 60, 66, 40 }, 0.55) for r = 0, 2 do for i = 0, 5 do C("L", ({ "amber", "white", "blueglass" })[(i + r) % 3 + 1], 0.035, 0.11, 5.42, 0.55 + r * 0.42, 2.78 + i * 0.085) end B("L", "steel", 0.5, 0.012, 0.6, 5.42, 0.48 + r * 0.42, 3) end

	-- ---------- generator ----------
	stripes("G", 9.0, 12.2, 3.9, 0.1) stripes("G", 9.0, 12.2, 5.5, 0.1)
	onFloor("puddle", 10.6, 3.65, 1.7, 0.9, { 10, 9, 8 }, 0.85) onFloor("puddle", 12.6, 4.3, 0.9, 0.9, { 10, 9, 8 }, 0.8) onFloor("splat", 9.2, 3.3, 1.2, 1, { 12, 10, 8 }, 0.75) onFloor("stain", 13.2, 3.4, 1.4, 1.2, RUST, 0.6)
	C("G", "copper", 0.07, 0.03, 9.7, 2.92, 4.7) C("G", "dark", 0.11, 0.5, 9.7, 1.6, 4.7) B("G", "black", 0.42, 0.26, 0.02, 10.5, 0.75, 4.29) for i = 0, 2 do C("G", "paper", 0.04, 0.012, 10.37 + i * 0.13, 0.8, 4.278, "z") rod("G", "red", 0.003, { 10.37 + i * 0.13, 0.8, 4.27 }, { 10.37 + i * 0.13 - 0.02, 0.825, 4.27 }) C("G", ({ "red", "green", "yellow" })[i + 1], 0.013, 0.02, 10.37 + i * 0.13, 0.69, 4.275, "z") end
	for i = 0, 9 do B("G", "black", 0.03, 0.28, 0.012, 9.45 + i * 0.055, 0.5, 4.292) end for i = 0, 3 do C("G", "steel", 0.018, 0.02, 9.42 + (i % 2) * 1.35, 0.28 + (i // 2) * 0.7, 4.29, "z") end C("G", "dark", 0.32, 0.03, 11.84, 0.62, 4.7, "x") for i = 0, 7 do B("G", "black", 0.012, 0.05, 0.22, 11.86, 0.62 + math.cos(i * pi / 4) * 0.2, 4.7 + math.sin(i * pi / 4) * 0.2, 0, i * pi / 4 + pi / 2) end
	hose("G", "rubber", 0.022, { { 13.2, 0.3, 3.3 }, { 13.0, 0.05, 3.6 }, { 12.4, 0.03, 4.0 }, { 12.0, 0.06, 4.3 }, { 11.7, 0.35, 4.5 } }) hose("G", "black", 0.02, { { 11.4, 0.9, 5.0 }, { 11.7, 0.6, 5.5 }, { 12.2, 0.3, 6.1 }, { 12.45, 0.8, 6.33 } })
	C("G", "steel", 0.05, 0.06, 13.4, 1.33, 3) C("G", "steel", 0.05, 0.02, 13.08, 1.05, 3, "x") sign("G", "Diesel", 0.3, 0.12, 13.4, 0.85, 2.672, pi, { 196, 158, 38 }, { 20, 20, 20 }) for _, y in { 0.35, 0.75, 1.15 } do C("G", "dark", 0.327, 0.02, 13.4, y, 3) end
	for i, k in { "red", "green" } do local z = 5.45 + i * 0.32 B("G", k, 0.32, 0.4, 0.16, 13.6, 0.2, z) B("G", k, 0.18, 0.025, 0.03, 13.58, 0.45, z) C("G", "black", 0.025, 0.05, 13.72, 0.42, z) end
	B("G", "pale", 0.03, 0.8, 1.3, 13.885, 1.65, 4.8) for i, h in { 0.3, 0.36, 0.24, 0.42, 0.28, 0.33 } do local z = 4.2 + i * 0.18 B("G", if i % 3 == 0 then "red" else "steel", 0.015, h, 0.025, 13.86, 1.75 - h / 2 + 0.15, z) B("G", if i % 2 == 0 then "steel" else "dark", 0.02, 0.05, 0.075, 13.857, 1.9, z) end
	for _, x in { 7, 9, 11.5, 13 } do B("G", "dark", 0.04, 0.04, 0.75, x, 2.64, 2.0) end C("G", "red", 0.1, 0.016, 8.2, 2.55, 1.75) C("G", "copper", 0.02, 0.16, 8.2, 2.62, 1.75) for i = 0, 2 do C("G", "copper", 0.06, 0.06, 8.4 + i * 2, 2.7, 1.91, "x") end
	sign("G", "Danger\nHigh voltage", 0.34, 0.24, 8.18, 1.55, 6.385, pi, { 196, 158, 38 }, { 20, 20, 20 }) sign("G", "Wear ear protection", 0.4, 0.2, 11.0, 1.7, 1.415, 0, { 40, 74, 120 }, { 232, 236, 232 }) for i = 0, 3 do C("G", "dark", 0.016, 1.0, 7.1 + i * 0.12, 2.5, 6.35) end for i = 0, 1 do C("G", "dark", 0.02, 1.0, 12.4 + i * 0.3, 2.45, 6.35) end B("G", "red", 0.5, 0.2, 0.22, 10.45, 0.1, 6.25) C("G", "steel", 0.01, 0.3, 10.45, 0.25, 6.25, "x") for _, s in { -0.14, 0.14 } do C("G", "steel", 0.01, 0.06, 10.45 + s, 0.225, 6.25, "y") end B("G", "cloth", 0.3, 0.02, 0.24, 10.95, 0.012, 6.1, 0.6)
	-- the small irons that hold things up: the backs of the chairs, the exit signs, the intake bell
	for _, c in { { "O", -11.6, 6.295 }, { "R", -9.5, -4.795 }, { "L", 2.3, 3.405 } } do for _, s in { -0.13, 0.13 } do B(c[1], "dark", 0.03, 0.2, 0.025, c[2] + s, 0.55, c[3]) end end
	for _, z in { -3.8, -3.22, -2.64 } do for _, s in { -0.15, 0.15 } do B("R", "steel", 0.025, 0.12, 0.025, -13.79, 0.5, z + s) end end
	B("C", "grey", 0.036, 0.2, 0.84, -13.883, 2.45, 0) B("C", "dark", 0.036, 0.22, 0.53, 13.883, 2.48, 0) C("R", "dark", 0.03, 0.05, -9.95, 1.75, -7.38, "z")
	print("details", n)
end
