-- Draws the case photographs, films and slide. The pictures are stored as data in Images, so nothing
-- has to be uploaded. Uses EditableImage when it is allowed, and small coloured frames when it is not.
local AssetService = game:GetService("AssetService")
local W, H = 256, 176
local images = script.Parent:WaitForChild("Images")

local Pictures = {}
local decoded, ready = {}, {}
local canEdit = true

local lookup = {}
do
	local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		lookup[string.byte(abc, i)] = i - 1
	end
end
local function decode(s)
	local n = #s
	local out = buffer.create(n // 4 * 3)
	local o = 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(s, i, i + 3)
		local v = lookup[a] * 262144 + lookup[b] * 4096 + (lookup[c] or 0) * 64 + (lookup[d] or 0)
		buffer.writeu8(out, o, v // 65536)
		buffer.writeu8(out, o + 1, v // 256 % 256)
		buffer.writeu8(out, o + 2, v % 256)
		o += 3
	end
	return out
end
local function data(name)
	if not decoded[name] then
		decoded[name] = decode(require(images:WaitForChild(name)))
	end
	return decoded[name]
end

-- block > 1 gives a coarse picture, used for the microscope before it is focused
local function pixels(name, block)
	local src, out = data(name), buffer.create(W * H * 4)
	for y = 0, H - 1 do
		local sy = math.min(H - 1, y - y % block + block // 2)
		for x = 0, W - 1 do
			local sx = math.min(W - 1, x - x % block + block // 2)
			local c = buffer.readu8(src, 384 + sy * W + sx) * 3
			local o = (y * W + x) * 4
			buffer.writeu8(out, o, buffer.readu8(src, c))
			buffer.writeu8(out, o + 1, buffer.readu8(src, c + 1))
			buffer.writeu8(out, o + 2, buffer.readu8(src, c + 2))
			buffer.writeu8(out, o + 3, 255)
		end
	end
	return out
end

local function editable(name, block)
	local key = name .. block
	if ready[key] then
		return ready[key]
	end
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(W, H) })
	assert(img, "no image memory")
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), pixels(name, block))
	ready[key] = Content.fromObject(img)
	return ready[key]
end

local function frames(parent, name, block)
	local src = data(name)
	local step = math.max(4, block)
	for y = 0, H - 1, step do
		local x = 0
		while x < W do
			local function at(px)
				local c = buffer.readu8(src, 384 + math.min(H - 1, y + step // 2) * W + math.min(W - 1, px + step // 2)) * 3
				return buffer.readu8(src, c), buffer.readu8(src, c + 1), buffer.readu8(src, c + 2)
			end
			local r, g, b = at(x)
			local e = x + step
			while e < W do
				local r2, g2, b2 = at(e)
				if math.abs(r - r2) + math.abs(g - g2) + math.abs(b - b2) > 22 then
					break
				end
				e += step
			end
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.BackgroundColor3 = Color3.fromRGB(r, g, b)
			f.Position = UDim2.fromScale(x / W, y / H)
			f.Size = UDim2.new((math.min(e, W) - x) / W, 1, step / H, 1)
			f.Parent = parent
			x = e
		end
	end
end

-- fills a gui object with a picture
function Pictures.draw(holder, name, block)
	block = math.max(1, math.floor(block or 1))
	local old = holder:FindFirstChild("Picture")
	if canEdit then
		local ok, content = pcall(editable, name, block)
		if ok then
			local label = if old and old:IsA("ImageLabel") then old else Instance.new("ImageLabel")
			label.Name = "Picture"
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.ImageContent = content
			label.Parent = holder
			return
		end
		canEdit = false
		warn("[The Last Examination] EditableImage is not available here, using simpler pictures: " .. tostring(content))
	end
	if old then
		old:Destroy()
	end
	local f = Instance.new("Frame")
	f.Name = "Picture"
	f.BackgroundTransparency = 1
	f.ClipsDescendants = true
	f.Size = UDim2.fromScale(1, 1)
	frames(f, name, block)
	f.Parent = holder
end
Pictures.ratio = W / H

return Pictures
