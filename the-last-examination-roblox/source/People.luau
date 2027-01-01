-- Builds the realistic people while the game starts. Their shapes and textures are stored as data in
-- PeopleData, so nothing has to be uploaded. If Roblox does not allow it, the simple figures stay.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local RunService = game:GetService("RunService")
local store = script.Parent:WaitForChild("PeopleData")

local People = {}
local started = 0
local made = {}
local function rest() -- share the frame with the rest of the game
	if os.clock() - started > 0.008 then
		task.wait()
		started = os.clock()
	end
end

function People.unpack(folder, info)
	local text = {}
	for i = 1, info.chunks do
		text[i] = require(folder:WaitForChild(tostring(i)))
	end
	local packed = EncodingService:Base64Decode(buffer.fromstring(table.concat(text)))
	return EncodingService:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
end

-- A published game has little room for things that can still be edited, and Studio has no limit. So in a published
-- game only one is open at a time, and it is locked as soon as it is finished. make(...) returns an editable thing
local open = false
local function finished(make, ...)
	if RunService:IsStudio() then
		return Content.fromObject(make(...))
	end
	while open do
		task.wait()
	end
	open = true
	local ok, content = pcall(function(...)
		local object = make(...)
		local good, result, locked = pcall(function()
			return AssetService:CreateDataModelContentAsync(Content.fromObject(object))
		end)
		if good and result == Enum.CreateContentResult.Success then
			object:Destroy()
			return locked
		end
		return Content.fromObject(object)
	end, ...)
	open = false
	if not ok then
		error(content, 0)
	end
	return content
end

-- ---------- pictures ----------
-- Stored in 8 x 8 blocks of waves, the same idea as a jpeg
local places -- where each stored number belongs in its block
local function order()
	places = {}
	for i = 0, 63 do
		table.insert(places, i)
	end
	table.sort(places, function(a, b)
		local da, db = a // 8 + a % 8, b // 8 + b % 8
		if da ~= db then
			return da < db
		elseif da % 2 == 1 then
			return a // 8 < b // 8
		end
		return a % 8 < b % 8
	end)
end
local C1, C2, C3, C4, C5, C6, C7 = 0.490393, 0.46194, 0.415735, 0.353553, 0.277785, 0.191342, 0.097545
local function waves(a, b, c, d, e, f, g, h)
	if b == 0 and c == 0 and d == 0 and e == 0 and f == 0 and g == 0 and h == 0 then
		a *= C4
		return a, a, a, a, a, a, a, a
	end
	local t0, t1 = (a + e) * C4, (a - e) * C4
	local t2, t3 = c * C2 + g * C6, c * C6 - g * C2
	local e0, e1, e2, e3 = t0 + t2, t1 + t3, t1 - t3, t0 - t2
	local o0 = b * C1 + d * C3 + f * C5 + h * C7
	local o1 = b * C3 - d * C7 - f * C1 - h * C5
	local o2 = b * C5 - d * C1 + f * C7 + h * C3
	local o3 = b * C7 - d * C5 + f * C3 - h * C1
	return e0 + o0, e1 + o1, e2 + o2, e3 + o3, e3 - o3, e2 - o2, e1 - o1, e0 - o0
end
local readi8 = buffer.readi8
local function plane(data, at, w, h, steps)
	local across, blocks = w // 8, w * h // 64
	local out, c, last = table.create(w * h, 0), table.create(64, 0), 1
	for k = 64, 1, -1 do -- fine detail is often missing altogether, so find where the numbers end
		local used = false
		for b = 0, blocks - 1 do
			if readi8(data, at + (k - 1) * blocks + b) ~= 0 then
				used = true
				break
			end
		end
		if used then
			last = k
			break
		end
	end
	for b = 0, blocks - 1 do
		local o = (b // across) * 8 * w + (b % across) * 8
		local busy = false
		for k = 1, last do
			local v = readi8(data, at + (k - 1) * blocks + b)
			if v ~= 0 then
				c[places[k] + 1] = v * steps[k]
				busy = busy or k > 1
			end
		end
		if busy then
			for i = 1, 8 do
				c[i], c[i + 8], c[i + 16], c[i + 24], c[i + 32], c[i + 40], c[i + 48], c[i + 56] = waves(c[i], c[i + 8], c[i + 16], c[i + 24], c[i + 32], c[i + 40], c[i + 48], c[i + 56])
			end
			for y = 0, 7 do
				local i, p = y * 8, o + y * w
				out[p + 1], out[p + 2], out[p + 3], out[p + 4], out[p + 5], out[p + 6], out[p + 7], out[p + 8] = waves(c[i + 1], c[i + 2], c[i + 3], c[i + 4], c[i + 5], c[i + 6], c[i + 7], c[i + 8])
			end
			table.clear(c)
			for i = 1, 64 do
				c[i] = 0
			end
		else
			local v = c[1] / 8
			c[1] = 0
			for y = 0, 7 do
				local p = o + y * w
				for x = p + 1, p + 8 do
					out[x] = v
				end
			end
		end
		if b % 16 == 0 then
			rest()
		end
	end
	return out
end
local writeu32, clamp = buffer.writeu32, math.clamp
-- tint: the colours turned by an angle, with how strong and how light they come out
local function picture(data, t, tint)
	local tc, ts, sat, gain, lift = 1, 0, 1, 1, 0
	if tint then
		tc, ts, sat, gain, lift = math.cos(math.rad(tint[1])), math.sin(math.rad(tint[1])), tint[2] or 1, tint[3] or 1, tint[4] or 0
	end
	local w, h = t.w, t.h
	local half = w * h // 4
	local Y = plane(data, t.at, w, h, t.yq)
	local B = plane(data, t.at + w * h, w // 2, h // 2, t.cq)
	local R = plane(data, t.at + w * h + half, w // 2, h // 2, t.cq)
	local out = buffer.create(w * h * 4)
	local o, cw = 0, w // 2
	for y = 0, h - 1 do
		local line, cline = y * w, (y // 2) * cw
		for x = 1, cw do
			local b, r = B[cline + x], R[cline + x]
			b, r = (b * tc - r * ts) * sat, (b * ts + r * tc) * sat
			local dr, dg, db = 128 + 1.402 * r, 128 - 0.344 * b - 0.714 * r, 128 + 1.772 * b
			for i = line + x * 2 - 1, line + x * 2 do
				local l = Y[i] * gain + lift
				-- red, green, blue and solid in one number
				writeu32(out, o, clamp(l + dr, 0, 255) // 1 + clamp(l + dg, 0, 255) // 1 * 256 + clamp(l + db, 0, 255) // 1 * 65536 + 4278190080)
				o += 4
			end
		end
		rest()
	end
	local size = Vector2.new(w, h)
	return finished(function()
		local img = AssetService:CreateEditableImage({ Size = size })
		assert(img, "no image memory left")
		img:WritePixelsBuffer(Vector2.zero, size, out)
		return img
	end)
end

-- ---------- shapes ----------
local function shape(data, p)
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "no mesh memory left")
	local n, at = p.nv, p.at
	local pos, nor, uvs, tints, solid = table.create(n), table.create(n), table.create(n), table.create(n), table.create(n, 1)
	local lo, sp = p.lo, p.sp
	for i = 0, n - 1 do
		pos[i + 1] = Vector3.new(
			lo[1] + buffer.readu16(data, at + i * 2) / 65535 * sp[1],
			lo[2] + buffer.readu16(data, at + (n + i) * 2) / 65535 * sp[2],
			lo[3] + buffer.readu16(data, at + (2 * n + i) * 2) / 65535 * sp[3]
		)
		local q = at + n * 6 + i
		nor[i + 1] = Vector3.new(buffer.readi8(data, q) / 127, buffer.readi8(data, q + n) / 127, buffer.readi8(data, q + 2 * n) / 127)
	end
	at += n * 9
	if p.tex > 0 then
		for i = 0, n - 1 do
			uvs[i + 1] = Vector2.new(buffer.readu16(data, at + i * 2) / 65535, buffer.readu16(data, at + (n + i) * 2) / 65535)
		end
		at += n * 4
	end
	if p.shade then
		for i = 0, n - 1 do
			local s = buffer.readu8(data, at + i) / 255
			tints[i + 1] = Color3.new(s, s, s)
		end
		at += n
	end
	rest()
	if p.name == "eye" then -- where the two eyes are, for the lids that blink
		local eyes = {}
		for side = -1, 1, 2 do
			local x0, x1, y0, y1, z1 = math.huge, -math.huge, math.huge, -math.huge, -math.huge
			for _, v in pos do
				if v.X * side > 0 then
					x0, x1, y0, y1, z1 = math.min(x0, v.X), math.max(x1, v.X), math.min(y0, v.Y), math.max(y1, v.Y), math.max(z1, v.Z)
				end
			end
			if x1 > x0 then
				local r = math.max(x1 - x0, y1 - y0) / 2
				table.insert(eyes, { at = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, z1 - r), r = r })
			end
		end
		People.eyes = eyes
	end
	local V = mesh:BatchAdd(Enum.MeshAttribute.Vertex, pos)
	local N = mesh:BatchAdd(Enum.MeshAttribute.Normal, nor)
	local U = if p.tex > 0 then mesh:BatchAdd(Enum.MeshAttribute.UV, uvs) else nil
	local C = if p.shade then mesh:BatchAdd(Enum.MeshAttribute.Color, tints, solid) else nil
	local m = p.nt
	local faces, fn, fu, fc = table.create(m), table.create(m), table.create(m), table.create(m)
	for i = 0, m - 1 do
		local a, b, c = buffer.readu16(data, at + i * 2) + 1, buffer.readu16(data, at + (m + i) * 2) + 1, buffer.readu16(data, at + (2 * m + i) * 2) + 1
		faces[i + 1] = { V[a], V[b], V[c] }
		fn[i + 1] = { N[a], N[b], N[c] }
		if U then
			fu[i + 1] = { U[a], U[b], U[c] }
		end
		if C then
			fc[i + 1] = { C[a], C[b], C[c] }
		end
	end
	rest()
	local F = mesh:BatchAdd(Enum.MeshAttribute.Face, faces)
	mesh:BatchSetFaceAttributes(F, fn)
	if U then
		mesh:BatchSetFaceAttributes(F, fu)
	end
	if C then
		mesh:BatchSetFaceAttributes(F, fc)
	end
	mesh:RemoveUnused()
	return mesh
end

-- the colour of a closed eyelid
local SKIN = { Ward = Color3.fromRGB(122, 95, 79), Bennett = Color3.fromRGB(105, 80, 66), Daniel = Color3.fromRGB(116, 90, 75), Nell = Color3.fromRGB(150, 118, 101), Theo = Color3.fromRGB(146, 112, 93), Vane = Color3.fromRGB(158, 126, 110) }

-- Their clothes in other colours: the first sheet again, with its colours turned. Made when somebody first wears one
People.OUTFITS = {
	Daniel = { { name = "Teal scrubs" }, { name = "Wine scrubs", 120 }, { name = "Green scrubs", 300 }, { name = "Night scrubs", 0, 0.25, 0.55 } },
	Nell = { { name = "Mustard jacket" }, { name = "Blue jacket", 180 }, { name = "Green jacket", 120 }, { name = "Rose jacket", 300 } },
	Theo = { { name = "Red shirt" }, { name = "Blue shirt", 240 }, { name = "Green shirt", 120 }, { name = "Teal shirt", 180 } },
}
function People.tint(c, t) -- the same change of colour for something without a picture
	local a = math.rad(t[1] or 0)
	local r, g, b = c.R * 255, c.G * 255, c.B * 255
	local y = 0.299 * r + 0.587 * g + 0.114 * b
	local cb, cr = (b - y) * 0.564, (r - y) * 0.713
	cb, cr = (cb * math.cos(a) - cr * math.sin(a)) * (t[2] or 1), (cb * math.sin(a) + cr * math.cos(a)) * (t[2] or 1)
	y = y * (t[3] or 1) + (t[4] or 0)
	return Color3.fromRGB(clamp(y + 1.402 * cr, 0, 255), clamp(y - 0.344 * cb - 0.714 * cr, 0, 255), clamp(y + 1.772 * cb, 0, 255))
end
local dyed = {}
function People.outfit(name, k)
	local list = People.OUTFITS[name]
	local key = name .. k
	while dyed[key] == "working" do
		task.wait()
	end
	if dyed[key] then
		return dyed[key]
	end
	if k == 1 or not (list and list[k]) then
		return made[name] and made[name][1]
	end
	dyed[key] = "working"
	local ok, content = pcall(function()
		local folder = store:WaitForChild(name)
		local info = require(folder:WaitForChild("Info"))
		started = os.clock()
		if not places then
			order()
		end
		return picture(People.unpack(folder, info), info.tex[1], list[k])
	end)
	dyed[key] = if ok then content else nil
	if not ok then
		error(content, 0)
	end
	return content
end

-- the measurements alone, which are ready at once
function People.info(name)
	return require(store:WaitForChild(name):WaitForChild("Info"))
end

-- Returns a Model standing at the origin, the parts that turn with the head, and the neck they turn around.
-- People who walk also return a rig: their joints, and which joint each part follows. Takes a second or two
function People.build(name)
	local folder = store:WaitForChild(name)
	local info = require(folder:WaitForChild("Info"))
	started = os.clock()
	if not places then
		order()
	end
	local data = People.unpack(folder, info)
	local textures = made[info.share or name] or {} -- some people exist twice, and so do the sheets
	if not made[info.share or name] then
		for i, t in info.tex do
			textures[i] = picture(data, t)
		end
	end
	made[name] = textures
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = CFrame.identity
	local head = {}
	local rig = if info.joints then { joints = {}, seg = {} } else nil
	for k, v in info.joints or {} do
		rig.joints[k] = Vector3.new(v[1], v[2], v[3])
	end
	for _, p in info.parts do
		local part = AssetService:CreateMeshPartAsync(finished(shape, data, p), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		part.Name = p.name
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.DoubleSided = true
		part.Material = Enum.Material[p.mat]
		part.Color = if p.color then Color3.new(p.color[1], p.color[2], p.color[3]) else Color3.new(1, 1, 1)
		if p.clear then
			part.Transparency, part.CastShadow = p.clear, false
		elseif p.name == "lash" or p.name == "eye" then
			part.CastShadow = false
		end
		if p.tex > 0 then
			part.TextureContent = textures[p.tex]
		end
		part.CFrame = CFrame.new(p.mid[1], p.mid[2], p.mid[3])
		part.Parent = model
		if p.head then
			table.insert(head, { part = part, offset = part.CFrame })
		end
		if rig then
			rig.seg[part] = p.seg
		end
		if p.name == "eye" and p.head and SKIN[info.share or name] then
			for _, e in People.eyes or {} do
				local lid = Instance.new("Part")
				lid.Name = "lid"
				lid.Shape = Enum.PartType.Ball
				lid.Size = Vector3.one * e.r * 2.1
				lid.Material, lid.Color = Enum.Material.SmoothPlastic, SKIN[info.share or name]
				lid.Anchored, lid.CanCollide, lid.CanQuery, lid.CanTouch, lid.CastShadow = true, false, false, false, false
				lid.Transparency = 1
				lid.CFrame = part.CFrame * CFrame.new(e.at)
				lid.Parent = model
				table.insert(head, { part = lid, offset = lid.CFrame })
				if rig then
					rig.seg[lid] = "head"
				end
			end
		end
		rest()
	end
	return model, if info.neck then head else {}, if info.neck then Vector3.new(info.neck[1], info.neck[2], info.neck[3]) else nil, rig
end

return People
