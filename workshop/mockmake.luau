-- pretend Roblox client around the built place: real Instances from the place file, fake services
local fs, roblox, task, serde, process, luau = require("@lune/fs"), require("@lune/roblox"), require("@lune/task"), require("@lune/serde"), require("@lune/process"), require("@lune/luau")
local strict = require("./strict")
local function make(net, file)
local M = { errors = {}, warns = {}, time = 0 }
local place = roblox.deserializePlace(fs.readFile(file or "out/TheLastExamination.rbxl"))
local wrap, unwrap
local cache = setmetatable({}, { __mode = "k" })
local real = setmetatable({}, { __mode = "k" })
local sig = {}
local function signal()
	local s = { list = {} }
	function s:Connect(f)
		table.insert(s.list, f)
		return { Disconnect = function()
			local i = table.find(s.list, f)
			if i then
				table.remove(s.list, i)
			end
		end }
	end
	function s:Fire(...)
		for _, f in table.clone(s.list) do
			(if process.env.DEFER then task.defer else task.spawn)(f, ...) -- DEFER=1: events arrive a little later, as Roblox plans it
		end
	end
	function s:Wait() end
	return s
end
M.signal = signal
local extra = {} -- per instance: signals and values that Lune does not hold
local methods = {}
local ids = {}
function unwrap(v)
	return real[v] or v
end
local function all(list)
	local o = {}
	for i, v in list do
		o[i] = wrap(v)
	end
	return o
end
function methods:WaitForChild(n, seconds)
	local c = unwrap(self):FindFirstChild(n)
	if not c then
		if seconds then
			return nil
		end
		error("WaitForChild would hang: " .. unwrap(self):GetFullName() .. "." .. n, 2)
	end
	return wrap(c)
end
function methods:FindFirstChildWhichIsA(c, deep)
	for _, d in if deep then unwrap(self):GetDescendants() else unwrap(self):GetChildren() do
		if d:IsA(c) then
			return wrap(d)
		end
	end
	return nil
end
function methods:PivotTo(cf)
	assert(cf.Position.X == cf.Position.X, "NaN pivot")
	unwrap(self).WorldPivot = cf
end
function methods:GetPivot()
	return unwrap(self).WorldPivot
end
function methods:Play()
	M.sounds = M.sounds or {}
	M.sounds[self.Name] = (M.sounds[self.Name] or 0) + 1
end
function methods:SetCoreGuiEnabled() end
local keep = {}
M.keep = keep
function methods:Clone()
	local a = unwrap(self)
	local b = a:Clone()
	local x, y = a:GetDescendants(), b:GetDescendants()
	table.insert(x, a) table.insert(y, b)
	for i, d in x do
		assert(d.ClassName == y[i].ClassName)
		local e = extra[wrap(d)]
		if e.mesh or e.TextureContent then
			local w = wrap(y[i])
			extra[w].mesh, extra[w].TextureContent = e.mesh, e.TextureContent
			table.insert(keep, y[i])
		end
	end
	return wrap(b)
end
function methods:Destroy()
	local e = extra[self]
	if e and e.Destroying then
		e.Destroying:Fire()
	end
	pcall(function()
		unwrap(self):Destroy()
	end)
end
local signals = { Activated = 1, InputBegan = 1, InputChanged = 1, InputEnded = 1, Destroying = 1 }
local fake = { AbsolutePosition = roblox.Vector2.new(0, 0), AbsoluteSize = roblox.Vector2.new(100, 20), CanvasPosition = roblox.Vector2.new(0, 0), AbsoluteCanvasSize = roblox.Vector2.new(100, 9999), TextFits = true, IsLoaded = true, TimeLength = 1 }
local loose = { ColorMapContent = true,  TextureContent = true, ImageContent = true, CanvasPosition = true, MaxVisibleGraphemes = true }
function wrap(i)
	if typeof(i) ~= "Instance" then
		return i
	end
	if cache[i] then
		return cache[i]
	end
	local p = newproxy(true)
	local mt = getmetatable(p)
	real[p], cache[i], extra[p] = i, p, {}
	mt.__index = function(_, k)
		if methods[k] then
			return methods[k]
		end
		if signals[k] then
			assert(k ~= "Activated" or i:IsA("GuiButton"), "Activated on a " .. i.ClassName)
			extra[p][k] = extra[p][k] or signal()
			return extra[p][k]
		end
		if extra[p][k] ~= nil then
			return extra[p][k]
		elseif fake[k] then
			local odd = M.odd and M.odd(i, k) -- a test can make one of them come out wrong
			return if odd ~= nil then odd else fake[k]
		end
		local v = i[k]
		if type(v) == "function" then
			return function(_, ...)
				local a = { ... }
				for n, x in a do
					a[n] = unwrap(x)
				end
				local r = v(i, table.unpack(a))
				return if type(r) == "table" then all(r) else wrap(r)
			end
		end
		return wrap(v)
	end
	mt.__newindex = function(_, k, v)
		if loose[k] or k == "Focus" or k == "CameraType" then
			extra[p][k] = v
			return
		end
		i[k] = unwrap(v)
		if k == "Font" then
			extra[p][k] = v
		end
	end
	mt.__eq = function(a, b)
		return real[a] == real[b]
	end
	mt.__tostring = function()
		return i.Name
	end
	return p
end
M.wrap = wrap
M.ex = function(p) return extra[p] end
local ws, sps = place:GetService("Workspace"), place:GetService("StarterPlayer").StarterPlayerScripts
local cam = roblox.Instance.new("Camera")
cam.Parent = ws
M.cam = cam
local player = roblox.Instance.new("Folder")
player.Name = "Player"
local pg = roblox.Instance.new("Folder")
pg.Name = "PlayerGui"
pg.Parent = player
M.gui = pg
local UIS = { TouchEnabled = M.touch or false, MouseEnabled = true, InputBegan = signal(), InputChanged = signal(), InputEnded = signal(), keys = {} }
function UIS:IsKeyDown(k)
	return UIS.keys[k.Name] == true
end
function UIS:GetFocusedTextBox()
	return nil
end
function UIS:GetConnectedGamepads()
	return {}
end
M.UIS = UIS
local Run = { IsStudio = function() return not M.published end }
local steps = {}
function Run:BindToRenderStep(_, _, f)
	table.insert(steps, f)
	function M.step(dt)
		for _, g in steps do
			g(dt)
		end
	end
end
M.loads = {}
local remote = { InvokeServer = function(_, what, text)
	if what == "save" then
		M.saved = text
	end
	return if what == "load" then (if M.late then false else M.saved or "") else true
end }
local RS = place:GetService("ReplicatedStorage")
-- What can still be edited takes up room until it is destroyed. A published game has little of it: 8 shapes, or 16 MB of
-- pictures, which is careful, because Roblox does not say how much a weak phone gets. Studio has no limit
M.room = { mesh = 0, image = 0, mostMesh = 0, mostImage = 0, refused = 0, locked = 0 }
local function open(kind, size)
	local r, most = M.room, if kind == "mesh" then "mostMesh" else "mostImage"
	if M.published and r[kind] + size > (if kind == "mesh" then 8 else 16e6) then r.refused += 1 return nil end
	r[kind] += size
	r[most] = math.max(r[most], r[kind])
	local o = {}
	function o.Destroy() assert(not o.gone, "destroyed twice") o.gone = true r[kind] -= size end
	return o
end
local wsw = wrap(ws)
extra[wsw].CurrentCamera = wrap(cam)
extra[wrap(cam)].ViewportSize = roblox.Vector2.new(1280, 720)
extra[wrap(RS.LastExamination.SaveGame)].InvokeServer = remote.InvokeServer
local services = {
	Players = { LocalPlayer = setmetatable({ UserId = 1, DisplayName = "One" }, { __index = function(_, k) return wrap(player)[k] end }) }, UserInputService = UIS, RunService = Run, _x = 0, GuiService = {}, Debris = { AddItem = function(_, o)
		task.delay(0.05, pcall, function()
			unwrap(o):Destroy()
		end)
	end },
	HttpService = { JSONEncode = function(_, t)
		local bad = strict(t, "JSONEncode", true) if bad then table.insert(M.errors, bad .. "\n" .. debug.traceback()) end
		return serde.encode("json", t)
	end, JSONDecode = function(_, t)
		return serde.decode("json", t)
	end },
	EncodingService = { Base64Decode = function(_, b)
		local abc, look = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", {}
		for i = 1, 64 do look[string.byte(abc, i)] = i - 1 end
		local n = buffer.len(b) local tail = 0
		while buffer.readu8(b, n - 1 - tail) == 61 do tail += 1 end
		local o = buffer.create(n // 4 * 3 - tail) local at, len = 0, buffer.len(o)
		for i = 0, n - 4, 4 do
			local v = 0 for k = 0, 3 do v = v * 64 + (look[buffer.readu8(b, i + k)] or 0) end
			for k = 2, 0, -1 do if at < len then buffer.writeu8(o, at, v // 256 ^ k % 256) end at += 1 end
		end
		return o
	end, DecompressBuffer = function(_, b) local r = serde.decompress("zstd", b) return if type(r) == "string" then buffer.fromstring(r) else r end },
	StarterGui = { SetCoreGuiEnabled = function() end }, AssetService = { CreateEditableImage = function(_, o)
		if M.noImages then
			error("not allowed")
		end
		local img = open("image", o.Size.X * o.Size.Y * 4) if not img then return nil end
		img.WritePixelsBuffer = function(_, _, s, b)
			assert(not img.gone, "this picture was destroyed")
			assert(buffer.len(b) == s.X * s.Y * 4) img.size, img.data = s, b
		end return img
	end, CreateDataModelContentAsync = function(_, c)
		task.wait()
		if M.published == "full" then return "StorageLimitExceeded", {} end
		assert(M.published and not c.gone)
		local o = table.clone(c) o.Destroy, o.WritePixelsBuffer, o.BatchAdd, o.size, o.data, o.locked = nil, nil, nil, c.size, c.data, true
		M.room.locked += 1
		return "Success", o
	end, CreateEditableMesh = function()
		if M.noImages or M.noMesh then error("not allowed") end
		local e = open("mesh", 1) if not e then return nil end
		e.v, e.kinds, e.attr = {}, {}, {}
		function e:BatchAdd(kind, list, alphas)
			assert(#list > 0 and (kind ~= "Color" or #alphas == #list))
			local base = #e.kinds local ids = {}
			for i, x in list do e.kinds[base + i], e.v[base + i], ids[i] = kind, x, base + i end
			assert(kind ~= "Face" or #list <= 20000) assert(kind ~= "Vertex" or #list <= 60000)
			if kind == "Face" then e.faces = list for _, f in list do for k = 1, 3 do assert(e.kinds[f[k]] == "Vertex") end end end
			return ids
		end
		function e:BatchSetFaceAttributes(ids, list)
			assert(#ids == #list) local kind = e.kinds[list[1][1]]
			for _, f in list do for k = 1, 3 do assert(e.kinds[f[k]] == kind) end end e.attr[kind] = list
		end
		function e:RemoveUnused() end
		return e
	end, CreateMeshPartAsync = function(_, mesh) assert(not mesh.gone, "this shape was destroyed") local p = wrap(roblox.Instance.new("MeshPart")) extra[p].mesh = mesh table.insert(keep, p)
		local lo, hi = nil, nil
		for i, v in mesh.v do if mesh.kinds[i] == "Vertex" then lo, hi = if lo then lo:Min(v) else v, if hi then hi:Max(v) else v end end
		p.Size = hi - lo return p end },
}
M.services = services
local G = {}
M.env = setmetatable({}, { __index = G })
M.G = G
local rob = {}
for k, v in roblox do
	rob[k] = v
end
for _, n in { "CFrame", "Vector3", "Vector2", "Color3", "UDim2", "UDim", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "ColorSequence", "Enum" } do
	G[n] = roblox[n]
end
G.Instance = { new = function(c, parent)
	local o = wrap(roblox.Instance.new(c))
	if parent then
		o.Parent = parent
	end
	return o
end }
G.Content = { fromObject = function(o)
	assert(not o.gone, "content of something that was destroyed")
	return o
end }
G.Enum = setmetatable({ MeshAttribute = { Vertex = "Vertex", Normal = "Normal", UV = "UV", Color = "Color", Face = "Face" }, CompressionAlgorithm = { Zstd = "Zstd" }, CreateContentResult = { Success = "Success" } }, { __index = function(_, k) return roblox.Enum[k] end })
G.workspace = wsw
G.game = { GameId = 0, IsLoaded = function()
	return true
end, GetService = function(_, n)
	return services[n] or wrap(place:GetService(n))
end }
G.task = { wait = task.wait, spawn = function(f, ...)
	return task.spawn(function(...)
		local ok, e = xpcall(f, function(m)
			return tostring(m) .. "\n" .. debug.traceback()
		end, ...)
		if not ok then
			table.insert(M.errors, e)
		end
	end, ...)
end, delay = task.delay, defer = task.defer }
G.warn = function(...)
	table.insert(M.warns, table.concat({ ... }, " "))
end
G.typeof = function(v)
	return if real[v] then "Instance" else typeof(v)
end
for _, n in { "math", "string", "table", "buffer", "utf8", "bit32", "os", "print", "pcall", "xpcall", "error", "assert", "type", "tostring", "tonumber", "select", "setmetatable", "getmetatable", "coroutine", "pairs", "ipairs", "next", "unpack", "debug" } do
	G[n] = getfenv()[n] or ({ math = math, string = string, table = table, buffer = buffer, utf8 = utf8, bit32 = bit32, os = os, print = print, pcall = pcall, xpcall = xpcall, error = error, assert = assert, type = type, tostring = tostring, tonumber = tonumber, select = select, setmetatable = setmetatable, getmetatable = getmetatable, pairs = pairs, ipairs = ipairs, next = next, unpack = unpack, debug = debug, coroutine = coroutine })[n]
end
local modules = {}
local function run(inst)
	local env = setmetatable({ script = wrap(inst), require = function(m)
		local r = unwrap(m)
		if modules[r] == nil then
			modules[r] = run(r)
		end
		return modules[r]
	end }, { __index = function(_, k)
		local v = G[k]
		if v == nil then
			error("undefined global " .. k, 2)
		end
		return v
	end })
	env.require = env.require
	return luau.load(luau.compile(inst.Source, { optimizationLevel = 1, debugLevel = 2 }), { debugName = inst.Name, environment = env, injectGlobals = false })()
end
function M.start()
	local f = sps.LastExamination
	run(f.Main)
	M.E = modules[f.Engine]
	M.Story = modules[f.Story]
	M.UI = modules[f.Interface]
	M.T = modules[RS.LastExamination.Text]
	M.L = modules[RS.LastExamination.Layout]
	function M.require(n)
		return modules[f[n]]
	end
	return M
end
function M.boot() -- the modules without starting the game
	local f = sps.LastExamination
	function M.require(n)
		local r = f[n]
		if modules[r] == nil then
			modules[r] = run(r)
		end
		return modules[r]
	end
end
M.place = place
function M.run(n) -- one more script from the same folder
	return run(sps.LastExamination[n])
end
if net then net(M, wrap, extra, RS) end
return M
end
return make
