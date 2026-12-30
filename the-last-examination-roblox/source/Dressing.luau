-- Dirt, stains, soft shadows, dust in the air, cold fog and film grain.
-- The dirt pictures are stored as data in DirtData, so nothing has to be uploaded. The clear sheets that
-- carry them are in Workspace > Morgue > Dirt: move, recolour or delete them like any other part.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local folder = script.Parent:WaitForChild("DirtData")

local Dressing = {}
local E
local emitters = {}
local grain

local function content(data, i, size, white)
	local out = buffer.create(size * size * 4)
	local from = (i - 1) * size * size
	for p = 0, size * size - 1 do -- white, with the mask as its solidity
		buffer.writeu32(out, p * 4, (if white then 16777215 else 0) + buffer.readu8(data, from + p) * 16777216)
	end
	local area = Vector2.new(size, size)
	local img = AssetService:CreateEditableImage({ Size = area })
	assert(img, "no image memory left")
	img:WritePixelsBuffer(Vector2.zero, area, out)
	return Content.fromObject(img)
end

local function dirt(world)
	local People = require(script.Parent:WaitForChild("People"))
	local info = require(folder:WaitForChild("Info"))
	local data = People.unpack(folder, info)
	local ready = {}
	for i, name in info.names do
		ready[name] = content(data, i, info.size, name ~= "grain")
		task.wait()
	end
	for _, sheet in world:WaitForChild("Dirt"):GetChildren() do
		local d = sheet:FindFirstChildWhichIsA("Decal")
		if d and ready[d.Name] then
			if not pcall(function()
				d.ColorMapContent = ready[d.Name]
			end) then
				d.TextureContent = ready[d.Name] -- the older name for it
			end
		end
	end
	return ready
end

local function cloud(at, size, props)
	local p = Instance.new("Part")
	p.Name = "Air"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size, p.Position = size, at
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		e[k] = v
	end
	e.Parent = p
	p.Parent = workspace
	table.insert(emitters, e)
end

local wet = {}
local function rain(S, x0, x1, z0, z1) -- thin streaks falling fast, from a sheet above the yard
	local before = #emitters
	cloud(Vector3.new((x0 + x1) / 2 * S, 6.5 * S, (z0 + z1) / 2 * S), Vector3.new((x1 - x0) * S, 0.2, (z1 - z0) * S), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = (x1 - x0) * (z1 - z0) * 5,
		Lifetime = NumberRange.new(0.34, 0.4),
		Speed = NumberRange.new(54, 62),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(2, 2),
		Acceleration = Vector3.new(2, 0, 1),
		Size = NumberSequence.new(0.07),
		LightInfluence = 1,
		LightEmission = 0.25,
		Color = ColorSequence.new(Color3.fromRGB(190, 200, 212)),
		Transparency = NumberSequence.new(0.45),
	})
	local e = emitters[before + 1]
	pcall(function() -- stretched along the way they fall, where the engine allows it
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = NumberSequence.new(2.6)
	end)
	table.insert(wet, e)
end

local function air(Layout)
	local S = Layout.SCALE
	rain(S, 14.2, 27, -6, 6.5)
	rain(S, -14.5, -6.9, -13, -7.6)
	for _, id in Layout.ROOM_ORDER do
		local r = Layout.ROOMS[id]
		if #r.l == 0 then
			continue
		end
		local w, d = r.x[2] - r.x[1], r.z[2] - r.z[1]
		cloud(Vector3.new((r.x[1] + r.x[2]) / 2 * S, ((r.y or (r.ramp and (r.ramp[3] + r.ramp[4]) / 2) or 0) + 1.5) * S, (r.z[1] + r.z[2]) / 2 * S), Vector3.new((w - 0.4) * S, 2.2 * S, (d - 0.4) * S), {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Rate = w * d * 0.11,
			Lifetime = NumberRange.new(7, 12),
			Speed = NumberRange.new(0.03, 0.12),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new(0.025),
			LightInfluence = 1,
			LightEmission = 0.1,
			Color = ColorSequence.new(Color3.fromRGB(214, 208, 190)),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		})
	end
	-- cold air lies on the floor in front of the drawers
	cloud(Vector3.new(4.7 * S, 0.12 * S, -5.4 * S), Vector3.new(5 * S, 0.2, 1.2 * S), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Rate = 5,
		Lifetime = NumberRange.new(5, 8),
		Speed = NumberRange.new(0.1, 0.35),
		SpreadAngle = Vector2.new(80, 80),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-6, 6),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 4) }),
		LightInfluence = 1,
		Color = ColorSequence.new(Color3.fromRGB(196, 212, 220)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.9), NumberSequenceKeypoint.new(1, 1) }),
	})
end

local raining = true
function Dressing.quality(low)
	for _, e in emitters do
		e.Enabled = not low and (raining or not table.find(wet, e))
	end
end
function Dressing.rain(on)
	raining = on
	Dressing.quality(E.CFG.low)
end

local clock = 0
function Dressing.update(dt)
	if not grain then
		return
	end
	grain.Visible = not E.CFG.calm and not E.CFG.low
	clock += dt
	if clock > 0.05 then
		clock = 0
		grain.Position = UDim2.fromOffset(-math.random(0, 255), -math.random(0, 255))
	end
end

function Dressing.start(engine, world, Layout)
	E = engine
	local ok, ready = pcall(dirt, world)
	if not ok then
		warn("[The Last Examination] The dirt and stains are switched off: " .. tostring(ready))
	else
		local gui = Instance.new("ScreenGui")
		gui.Name = "Grain"
		gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, -5
		local g = Instance.new("ImageLabel")
		g.BackgroundTransparency = 1
		g.Size = UDim2.new(1, 256, 1, 256)
		g.ScaleType = Enum.ScaleType.Tile
		g.TileSize = UDim2.fromOffset(256, 256)
		g.ImageTransparency = 0.88
		g.ImageContent = ready.grain
		g.Parent = gui
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		grain = g
	end
	local fine, why = pcall(air, Layout)
	if not fine then
		warn("[The Last Examination] No dust in the air: " .. tostring(why))
	end
	Dressing.quality(E.CFG.low)
end

return Dressing
