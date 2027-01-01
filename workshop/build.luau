-- builds the place file from the exported data
local fs, serde, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, UDim2, UDim, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim2, roblox.UDim, roblox.Enum
local W = serde.decode("json", fs.readFile("world_set.json"))
local S = 3
local game = Instance.new("DataModel")
local ws, light, rs, sp, sss, players, gui = game:GetService("Workspace"), game:GetService("Lighting"), game:GetService("ReplicatedStorage"), game:GetService("StarterPlayer"), game:GetService("ServerScriptService"), game:GetService("Players"), game:GetService("StarterGui")
local count = 0
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local M = Enum.Material
local MAT = { steel = M.Metal, dsteel = M.Metal, enamel = M.SmoothPlastic, green = M.SmoothPlastic, black = M.SmoothPlastic, rubber = M.Rubber, white = M.SmoothPlastic, wood = M.Wood, card = M.Cardboard, gown = M.Fabric, cloth = M.Fabric, paper = M.SmoothPlastic, red = M.SmoothPlastic, yellow = M.SmoothPlastic, pipe = M.Metal, scrub = M.Fabric, navy = M.Fabric, glass = M.Glass, amber = M.Glass, ceil = M.Plaster, floor = M.CeramicTiles, wall = M.Plaster, tile = M.CeramicTiles }
local function col(c)
	return Color3.new(c[1], c[2], c[3])
end
local morgue = new("Folder", { Name = "Morgue" }, ws)
local folders = {}
local function folder(room)
	if not folders[room] then
		folders[room] = new("Folder", { Name = if W.rooms[room] then W.rooms[room].name else ({ Y = "Staff car park", B = "Intake bay", S = "Cellar stairs", U = "Boiler room", V = "Old archive", T = "Tallow Road Home 1958", N = "Home kitchen 1958", F = "Home office 1958" })[room] or room }, morgue)
	end
	return folders[room]
end
local moving = new("Folder", { Name = "Moving" }, morgue)
local fixtures = new("Folder", { Name = "Fixtures" }, morgue)
local function part(props, parent, class)
	count += 1
	local p = { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }
	for k, v in props do
		p[k] = v
	end
	return new(class or "Part", p, parent)
end
-- three.js matrices are column-major. Positions become studs
local function frame(m)
	return CFrame.new(m[13] * S, m[14] * S, m[15] * S, m[1], m[5], m[9], m[2], m[6], m[10], m[3], m[7], m[11])
end
local function size(x, y, z)
	return Vector3.new(math.max(0.02, x * S), math.max(0.02, y * S), math.max(0.02, z * S))
end
local function shape(r, parent, name)
	local q, cf = r.q, frame(r.x)
	local m = r.m
	local c = if r.c then col(r.c) elseif m == "wall" or m == "floor" or m == "ceil" then Color3.new(1, 1, 1) else col(W.mats[m])
	local props = { Name = name or m or "Part", Color = c, Material = MAT[m] or M.SmoothPlastic, CFrame = cf }
	if m == "glass" then
		props.Transparency, props.CastShadow = 0.72, false
	elseif m == "amber" then
		props.Transparency, props.CastShadow = 0.3, false
	end
	if m == "steel" or m == "dsteel" then
		props.Reflectance = 0.04
	end
	if r.basic then
		props.Material, props.CastShadow = M.Neon, false
	end
	if r.t == "BoxGeometry" then
		props.Size = size(q.width, q.height, q.depth)
		return part(props, parent)
	elseif r.t == "CylinderGeometry" or r.t == "ConeGeometry" then
		local rad = if r.t == "ConeGeometry" then q.radius * 0.62 else (q.radiusTop + q.radiusBottom) / 2
		props.Size = size(q.height, rad * 2, rad * 2)
		props.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
		props.Shape = Enum.PartType.Cylinder
		return part(props, parent)
	elseif r.t == "SphereGeometry" then
		props.Size = size(q.radius * 2, q.radius * 2, q.radius * 2)
		props.Shape = Enum.PartType.Ball
		return part(props, parent)
	elseif r.t == "TorusGeometry" then
		props.Size = size(q.radius * 2, q.radius * 2, 0.008)
		return part(props, parent)
	elseif r.t == "PlaneGeometry" then
		local room = r.r
		if m == "wall" then
			-- wall sheets become solid slabs, tiled below and painted above. They sit behind the surface
			local y0, y1 = r.x[14] - q.height / 2, r.x[14] + q.height / 2
			local split = if room == "O" or room == "E" or room == "G" then nil else 1.6
			local function slab(a, b, color, mat)
				if b - a > 0.01 then
					part({ Name = "Wall", Color = col(color), Material = mat, Size = Vector3.new(q.width * S, (b - a) * S, 0.1 * S), CFrame = cf * CFrame.new(0, ((a + b) / 2 - r.x[14]) * S, -0.05 * S) }, parent)
				end
			end
			local tile, paint = W.wall[room][1], W.wall[room][2]
			if split then
				slab(y0, math.min(y1, split), tile, M.CeramicTiles)
				slab(math.max(y0, split), y1, paint, M.Plaster)
			else
				slab(y0, y1, paint, M.Concrete)
			end
			return
		elseif m == "floor" or m == "ceil" then
			props.Name = if m == "floor" then "Floor" else "Ceiling"
			props.Color = col(if m == "floor" then W.floor[room] else W.ceil)
			props.Material = if m == "ceil" then M.Plaster elseif room == "E" or room == "G" then M.Concrete else M.CeramicTiles
			props.Reflectance = if m == "floor" and room ~= "E" and room ~= "G" then 0.05 else 0
			props.Size = Vector3.new(q.width * S, q.height * S, 0.6)
			props.CFrame = cf * CFrame.new(0, 0, -0.3)
			return part(props, parent)
		end
		props.Size = size(q.width, q.height, 0.008)
		props.CastShadow = false
		local p = part(props, parent)
		if r.sign then
			local s = r.sign
			local function hex(h, d)
				h = h or d
				h = string.gsub(h, "#", "")
				if #h == 3 then
					h = string.gsub(h, ".", "%0%0")
				end
				return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16))
			end
			p.Color, p.Material = hex(s.o.bg, "#cfd2cb"), if s.o.glow then M.Neon else M.SmoothPlastic
			local g = new("SurfaceGui", { Name = "Sign", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 90, LightInfluence = if s.o.glow then 0 else 1, Brightness = 1 }, p)
			if string.gsub(s.t, "%s", "") ~= "" then
				local t = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = s.t, TextScaled = true, FontFace = roblox.Font.fromEnum(if s.o.bold == 0 then Enum.Font.SourceSans else Enum.Font.SourceSansBold), TextColor3 = hex(s.o.fg, "#1c2422"), TextXAlignment = if s.o.left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center }, g)
				local k = new("UIPadding", {}, t)
				k.PaddingLeft, k.PaddingRight, k.PaddingTop, k.PaddingBottom = UDim.new(0.05, 0), UDim.new(0.05, 0), UDim.new(0.1, 0), UDim.new(0.1, 0)
			end
		end
		return p
	end
end
-- a triangle is two wedges
local function triangle(parent, a, b, c, color, mat, thick)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local cross = ac:Cross(ab)
	if cross.Magnitude < 1e-7 then
		return
	end
	local right = cross.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local h = math.abs(ab:Dot(up))
	for i, e in { { b, right, back, ab }, { c, -right, -back, ac } } do
		local w = math.abs(e[4]:Dot(back))
		if w > 0.0005 and h > 0.0005 then
			part({ Name = "W", Size = Vector3.new(thick, h, w), CFrame = CFrame.fromMatrix((a + e[1]) / 2, e[2], up, e[3]), Color = color, Material = mat }, parent, "WedgePart")
		end
	end
end
local function figure(file, name, cf, mat, thick)
	local model = new("Model", { Name = name }, moving)
	for _, t in serde.decode("json", fs.readFile("low_" .. file .. ".json")) do
		local p = {}
		for i = 0, 2 do
			p[i + 1] = cf:PointToWorldSpace(Vector3.new(t[i * 3 + 1] * S, t[i * 3 + 2] * S, t[i * 3 + 3] * S))
		end
		triangle(model, p[1], p[2], p[3], Color3.new(t[10], t[11], t[12]), mat, thick)
	end
	new("CFrameValue", { Name = "Hinge", Value = cf }, model)
	return model
end

-- ---------- the fire exit becomes a real door, and reception gets a window ----------
local out = serde.decode("json", fs.readFile("outside.json"))
table.insert(W.doors, { id = "X", x = 13.95, z = 0, rot = math.pi / 2 })
do
	local rec = {}
	local function near(r, x, y, z)
		return math.abs(r.x[13] - x) < 0.03 and math.abs(r.x[14] - y) < 0.03 and math.abs(r.x[15] - z) < 0.03
	end
	local function piece(r, u, w, y0, y1) -- a stretch of a wall sheet or skirting: u is metres along it from its middle
		local c = table.clone(r)
		c.q, c.x = table.clone(r.q), table.clone(r.x)
		c.q.width = w
		c.x[13] += r.x[1] * u
		c.x[15] += r.x[3] * u
		if y0 then
			c.q.height, c.x[14] = y1 - y0, (y0 + y1) / 2
		end
		table.insert(rec, c)
	end
	for _, r in W.REC do
		if r.r == "C" and near(r, 13.9, 1.5, 0) then
			piece(r, -0.875, 0.65, 0, 3) piece(r, 0.875, 0.65, 0, 3) piece(r, 0, 1.1, 2.1, 3)
		elseif r.r == "C" and near(r, 13.9, 0.05, 0) then
			piece(r, -0.875, 0.65) piece(r, 0.875, 0.65)
		elseif r.r == "C" and r.x[13] > 13.7 and r.t == "BoxGeometry" then
			-- the old painted-on door
		elseif r.r == "G" and near(r, 10, 1.5, 6.4) then -- a doorway to the cellar in the generator room's far wall
			local s = r.x[1]
			piece(r, (7.275 - 10) * s, 2.35, 0, 3) piece(r, (11.725 - 10) * s, 4.35, 0, 3) piece(r, (9.0 - 10) * s, 1.1, 2.1, 3)
		elseif r.r == "G" and near(r, 10, 0.05, 6.4) then
			local s = r.x[1]
			piece(r, (7.275 - 10) * s, 2.35) piece(r, (11.725 - 10) * s, 4.35)
		elseif r.r == "R" and near(r, -10.6, 1.5, -7.4) then
			local s = r.x[1] -- which way the sheet runs
			piece(r, (-11.7 + 10.6) * s, 4.4, 0, 3) piece(r, (-7.8 + 10.6) * s, 1, 0, 3) piece(r, (-8.9 + 10.6) * s, 1.2, 0, 1.15) piece(r, (-8.9 + 10.6) * s, 1.2, 2.05, 3)
		else
			table.insert(rec, r)
		end
	end
	W.REC = rec
	local add = {}
	for _, r in W.dyn do
		local frame = not r.tag and r.t == "BoxGeometry" and r.m == "dsteel" and (r.r == "A" or r.r == "K") and math.abs(r.x[13] - 1.5) < 0.1 and r.x[15] < -3.9 and r.x[15] > -5.1
		if r.tag == "doorAK" or frame then
			local c = table.clone(r)
			c.x = table.clone(r.x)
			c.x[13] += 12.45
			c.x[15] += 4.5
			c.r = if r.x[13] < 1.5 then "C" else "Y"
			if r.tag then
				c.tag = "doorX"
			end
			table.insert(add, c)
		end
	end
	assert(#add == 19, "exit door parts " .. #add)
	for _, c in add do
		table.insert(W.dyn, c)
	end
end
for _, r in W.REC do
	shape(r, folder(r.r))
end
local groups = {}
local pivot = {}
for _, d in W.doors do
	pivot["door" .. d.id] = CFrame.new(d.x * S, 0, d.z * S) * CFrame.Angles(0, d.rot, 0) * CFrame.new((-1.1 / 2 + 0.02) * S, 0, 0)
end
local sheets = 0
for _, r in W.dyn do
	if r.t == "body" or r.t == "flat" then
		sheets += 1
		local m = figure(if r.t == "body" then "Body" else "Flat", r.tag or ("Sheet" .. sheets), frame(r.x), M.Fabric, 0.006)
		new("StringValue", { Name = "Sheet", Value = if r.t == "body" then "SheetBody" else "SheetFlat" }, m)
		if not r.tag or r.tag == "flatK" then
			m.Parent = morgue
		end
	elseif r.tag and string.sub(r.tag, 1, 4) == "tube" then
		local key = string.gsub(string.sub(r.tag, 5), "%d+$", function(n) -- counted from 1 here
			return tostring(tonumber(n) + 1)
		end)
		local g = fixtures:FindFirstChild(key) or new("Folder", { Name = key }, fixtures)
		shape(r, g, "Tube")
	elseif r.tag then
		groups[r.tag] = groups[r.tag] or {}
		table.insert(groups[r.tag], r)
	elseif r.t == "CylinderGeometry" and r.basic then
		local g = fixtures:FindFirstChild("Lamp") or new("Folder", { Name = "Lamp" }, fixtures)
		shape(r, g, "Bulb")
	elseif r.t ~= "PlaneGeometry" or r.sign or r.m then
		shape(r, folder(r.r or "Other"))
	end
end
for tag, list in groups do
	local many = string.find(tag, "^door") or string.find(tag, "^drawer") or string.find(tag, "^box") or tag == "gurR"
	if tag ~= "cone" then
		if many then
			local m = new("Model", { Name = tag }, moving)
			for _, r in list do
				shape(r, m)
			end
			local first = frame(list[1].x)
			new("CFrameValue", { Name = "Hinge", Value = pivot[tag] or CFrame.new(first.Position) }, m)
		else
			for _, r in list do
				shape(r, moving, tag)
			end
		end
	end
end
local dirt = new("Folder", { Name = "Dirt" }, morgue)
require("./details")({ W = W, S = S, new = new, part = part, folder = folder, roblox = roblox, frame = frame, dirt = dirt })
require("./outside")({ S = S, new = new, part = part, folder = folder, roblox = roblox, moving = moving, out = out })
require("./below")({ S = S, new = new, part = part, folder = folder, roblox = roblox, moving = moving, fixtures = fixtures, out = out })
-- people
local function person(file, name, x, z, ry, y)
	figure(file, name, CFrame.new(x * S, (y or 0) * S, z * S) * CFrame.Angles(0, ry, 0), M.SmoothPlastic, 0.006)
end
person("Ward", "Ward", -2.9, -5.95, 0)
person("WardStanding", "WardK", 4.7, -5.35, math.pi)
person("Bennett", "Bennett", -10.32, -5.5, 0.5)
person("Daniel", "Daniel", -2.9, -4.1, math.pi)
person("Ruth", "Ruth", 5, 0, 0)
person("Hand", "Hand", W.handPos[1], W.handPos[3], 0, W.handPos[2])
-- screens that show a picture
for _, n in { "light1", "light2", "scanM" } do
	local p = moving:FindFirstChild(n)
	local g = p:FindFirstChildOfClass("SurfaceGui") or new("SurfaceGui", { Name = "Sign", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 90 }, p)
	g.LightInfluence = 0
end
-- lights
for id, r in W.rooms do
	for i, l in r.l do
		local g = fixtures:FindFirstChild(id .. i)
		local p = part({ Name = "Light", Transparency = 1, CastShadow = false, Size = Vector3.new(1, 0.2, 1), CFrame = CFrame.new(l[1] * S, 2.8 * S, l[2] * S) }, g)
		new("PointLight", { Brightness = 1, Range = 26, Shadows = true }, p)
	end
end
local lp = part({ Name = "Light", Transparency = 1, CastShadow = false, Size = Vector3.new(0.4, 0.2, 0.4), CFrame = CFrame.new(-2.9 * S, 2.34 * S, -5 * S) }, fixtures.Lamp)
new("SpotLight", { Face = Enum.NormalId.Bottom, Angle = 74, Range = 22, Brightness = 6, Shadows = true, Color = Color3.fromRGB(234, 244, 255) }, lp)

-- shared data
local root = new("Folder", { Name = "LastExamination" }, rs)
local function script(class, name, file, parent)
	return new(class, { Name = name, Source = fs.readFile(file) }, parent)
end
script("ModuleScript", "Text", "../the-last-examination-roblox/source/Text.luau", root)
script("ModuleScript", "Starts", "../the-last-examination-roblox/source/Starts.luau", root)
script("ModuleScript", "Layout", "../the-last-examination-roblox/source/Layout.luau", root)
-- every line that can be spoken, numbered: players send each other the number, never the words
do
	local seen, lines = {}, {}
	for _, f in { "../the-last-examination-roblox/source/Story.luau", "../the-last-examination-roblox/source/Text.luau" } do
		for t in string.gmatch(fs.readFile(f), '"([^"\n]*)"') do
			if #t > 5 and string.find(t, "[%.%?!…]") and not seen[t] and not string.find(t, "\\") then
				seen[t] = true
				table.insert(lines, '\t"' .. t .. '",')
			end
		end
	end
	new("ModuleScript", { Name = "Lines", Source = "-- Every line that can be spoken. Made by build.luau from Story and Text: when two people play, only the number of a line is sent.\nreturn {\n" .. table.concat(lines, "\n") .. "\n}\n" }, root)
	print("lines", #lines)
end
new("RemoteFunction", { Name = "SaveGame" }, root)
new("RemoteEvent", { Name = "Coop" }, root)
new("UnreliableRemoteEvent", { Name = "CoopFast" }, root)
new("Folder", { Name = "DetailedPeople" }, rs)
local sounds = new("Folder", { Name = "Sounds" }, root)
for name, s in serde.decode("json", fs.readFile("sounds.json")) do
	local o = new("Sound", { Name = name, SoundId = s[1], PlaybackSpeed = s[2], Volume = s[3] }, sounds)
	if s[4] then -- only the first part of a longer recording
		o.PlaybackRegionsEnabled, o.PlaybackRegion = true, roblox.NumberRange.new(0, s[4])
	end
end
local sps = sp:FindFirstChildOfClass("StarterPlayerScripts") or new("StarterPlayerScripts", { Name = "StarterPlayerScripts" }, sp)
local gameFolder = new("Folder", { Name = "LastExamination" }, sps)
script("LocalScript", "Main", "../the-last-examination-roblox/source/Main.client.luau", gameFolder)
for _, n in { "Body", "Dressing", "Engine", "Family", "Interface", "Net", "Past", "People", "Pictures", "Story" } do
	script("ModuleScript", n, "../the-last-examination-roblox/source/" .. n .. ".luau", gameFolder)
end
local images = new("Folder", { Name = "Images" }, gameFolder)
for _, f in fs.readDir("../the-last-examination-roblox/source") do
	local n = string.match(f, "^img_(.+)%.luau$")
	if n then
		script("ModuleScript", n, "../the-last-examination-roblox/source/" .. f, images)
	end
end
local data = new("Folder", { Name = "PeopleData" }, gameFolder)
for _, f in fs.readDir("mesh") do
	local who, n = string.match(f, "^(%a+)_(%w+)%.luau$")
	if who then
		script("ModuleScript", n, "mesh/" .. f, data:FindFirstChild(who) or new("Folder", { Name = who }, data))
	end
end
local grime = new("Folder", { Name = "DirtData" }, gameFolder)
for _, f in fs.readDir("grimedata") do
	script("ModuleScript", string.gsub(f, "%.luau$", ""), "grimedata/" .. f, grime)
end
-- these two names stop Roblox from adding its default walking and camera scripts, which this game replaces
new("LocalScript", { Name = "PlayerScriptsLoader", Source = "-- The Last Examination has its own first-person controls, so the default ones are switched off.\n" }, sps)
new("ModuleScript", { Name = "PlayerModule", Source = "-- See PlayerScriptsLoader.\nreturn {}\n" }, sps)
script("Script", "Save", "../the-last-examination-roblox/source/Save.server.luau", sss)
script("Script", "Coop", "../the-last-examination-roblox/source/Coop.server.luau", sss)

-- place settings
do -- the chat sits at the bottom left, out of the way of the objective
	local chat = game:GetService("TextChatService")
	chat.ChatVersion = Enum.ChatVersion.TextChatService
	new("ChatWindowConfiguration", { Name = "ChatWindowConfiguration", Enabled = true, HeightScale = 0.6, WidthScale = 0.8, HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Bottom }, chat)
	new("ChatInputBarConfiguration", { Name = "ChatInputBarConfiguration", Enabled = true }, chat)
end
players.CharacterAutoLoads = false
ws.StreamingEnabled = false
ws.FallenPartsDestroyHeight = -500
light.Ambient = Color3.fromRGB(13, 14, 16)
light.OutdoorAmbient = Color3.fromRGB(0, 0, 0)
light.Brightness = 0
light.ClockTime = 0
light.GlobalShadows = true
light.EnvironmentDiffuseScale = 0
light.EnvironmentSpecularScale = 0.15
light.ExposureCompensation = 0.35
light.FogEnd = 100000
light.Technology = Enum.Technology.Future
new("ColorCorrectionEffect", { Name = "Grade", Contrast = 0.08, Saturation = -0.12 }, light)
new("BloomEffect", { Name = "Bloom", Intensity = 0.35, Size = 18, Threshold = 1.4 }, light)
for k, v in { LightingStyle = "Realistic", PrioritizeLightingQuality = true } do
	local ok = pcall(function()
		light[k] = if k == "LightingStyle" then Enum.LightingStyle[v] else v
	end)
	print(k, ok)
end
new("Atmosphere", { Density = 0 }, light)
new("Sky", { Name = "Sky", StarCount = 0, CelestialBodiesShown = false }, light)

fs.writeFile("out/TheLastExamination.rbxl", roblox.serializePlace(game))
print("parts", count)
