-- Everything drawn on the screen: title, objective, captions, papers, casebook, chapter cards.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Pictures = require(script.Parent:WaitForChild("Pictures"))

local UI = {}
UI.touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
UI.panelOpen, UI.talking, UI.canClose = false, false, false

local INK, DIM, LINE = Color3.fromRGB(223, 227, 224), Color3.fromRGB(152, 162, 159), Color3.fromRGB(70, 80, 76)
local BG, REDC = Color3.fromRGB(12, 15, 17), Color3.fromRGB(176, 46, 37)
local PAPER, PAPERINK = Color3.fromRGB(217, 214, 201), Color3.fromRGB(28, 31, 30)
local TITLE, BODY, BOLD, MONO = Enum.Font.Garamond, Enum.Font.SourceSans, Enum.Font.SourceSansBold, Enum.Font.Code

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local function list(parent, gap, horizontal, wraps)
	return make("UIListLayout", {
		Padding = UDim.new(0, gap),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Wraps = wraps or false,
	}, parent)
end
local function pad(parent, x, y)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y or x), PaddingBottom = UDim.new(0, y or x),
	}, parent)
end
local function label(parent, text, size, props)
	local l = make("TextLabel", {
		BackgroundTransparency = 1, Font = BODY, Text = text, TextSize = size, TextColor3 = INK, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0),
	})
	for k, v in props or {} do
		l[k] = v
	end
	l.Parent = parent
	return l
end

local gui, stage, panelBack, sheet, nav
UI.buttons = {} -- buttons on the open panel or talk box: { text, press, off }

function UI.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = make("ScreenGui", { Name = "LastExamination", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)

	-- soft black edges that close in with fear
	UI.edges = {}
	for i, e in { { UDim2.fromScale(0.34, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.34, 1), UDim2.fromScale(0.66, 0), 180 }, { UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0.66), 270 } } do
		local f = make("Frame", { Name = "Edge" .. i, Size = e[1], Position = e[2], BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 1 }, gui)
		make("UIGradient", { Rotation = e[3], Transparency = NumberSequence.new(0.35, 1) }, f)
		table.insert(UI.edges, f)
	end

	-- playing view
	stage = make("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 2 }, gui)
	UI.room = label(stage, "", 15, { Position = UDim2.fromOffset(24, 52), Size = UDim2.new(0.5, 0, 0, 18), TextColor3 = DIM })
	UI.goal = label(stage, "", 20, { Position = UDim2.fromOffset(24, 70), Size = UDim2.new(0.5, 0, 0, 24) })
	UI.sub = label(stage, "", 15, { Position = UDim2.fromOffset(24, 96), Size = UDim2.new(0.5, 0, 0, 18), TextColor3 = Color3.fromRGB(226, 122, 108) })
	UI.time = label(stage, "", 20, { Position = UDim2.new(1, -124, 0, 52), Size = UDim2.fromOffset(100, 24), Font = MONO, TextXAlignment = Enum.TextXAlignment.Right })
	UI.dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = INK, BackgroundTransparency = 0.5, BorderSizePixel = 0 }, stage)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, UI.dot)
	UI.prompt = label(stage, "", 20, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 22), Size = UDim2.fromOffset(460, 26), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6 })
	UI.batt = make("Frame", { Position = UDim2.new(1, -124, 1, -44), Size = UDim2.fromOffset(100, 6), BackgroundColor3 = LINE, BorderSizePixel = 0, Visible = false }, stage)
	UI.battFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0 }, UI.batt)
	label(UI.batt, "Torch", 14, { Position = UDim2.fromOffset(0, -20), TextColor3 = DIM })

	-- the way to the next objective: a small diamond, and how far it is
	UI.mark = make("Frame", { Name = "Marker", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Visible = false }, stage)
	local gem = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(11, 11), Rotation = 45, BackgroundColor3 = Color3.fromRGB(226, 122, 108), BorderSizePixel = 0 }, UI.mark)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.4 }, gem)
	UI.markText = label(UI.mark, "", 14, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromScale(0, 0.62), Size = UDim2.fromScale(1, 0.38), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.5 })

	-- what you can see from a hiding place: black, with gaps
	UI.hiding = make("Frame", { Name = "Hiding", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1 }, gui)
	UI.bars = {}
	for i = 1, 6 do
		UI.bars[i] = make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Visible = false }, UI.hiding)
	end

	UI.note = label(gui, "", 19, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(500, 0), BackgroundTransparency = 0.15, BackgroundColor3 = BG,
		TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 9,
	})
	pad(UI.note, 16, 9)
	make("UIStroke", { Color = LINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, UI.note)

	-- what somebody else is saying, somewhere in the building
	UI.captionBox = label(gui, "", 19, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.8, 0), Size = UDim2.new(0.62, 0, 0, 0), RichText = true, TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.45, Visible = false, ZIndex = 9,
	})
	-- your ability: its key, its name, and how long until you can use it again
	UI.powerBox = make("Frame", { Name = "Ability", Position = UDim2.new(1, -274, 1, -44), Size = UDim2.fromOffset(126, 6), BackgroundColor3 = LINE, BorderSizePixel = 0 }, stage)
	UI.powerFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0 }, UI.powerBox)
	UI.powerText = label(UI.powerBox, "", 14, { Position = UDim2.fromOffset(0, -20), TextColor3 = DIM })
	-- the family: who is here, and how they are
	UI.familyBox = make("Frame", { Name = "Family", BackgroundTransparency = 1, Position = UDim2.new(1, -324, 0, 84), Size = UDim2.fromOffset(300, 60) }, stage)
	list(UI.familyBox, 2)
	UI.familyRows = {}
	for i = 1, 3 do
		UI.familyRows[i] = label(UI.familyBox, "", 16, { TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = i, Visible = false, TextStrokeTransparency = 0.7 })
	end
	-- names over heads, calls, and what sharp ears can tell
	UI.pinBox = make("Frame", { Name = "Pins", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, stage)
	UI.pinRows = {}
	for i = 1, 12 do
		UI.pinRows[i] = label(UI.pinBox, "", 15, { AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(180, 20), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Bottom, TextStrokeTransparency = 0.5, Visible = false })
	end

	-- camera view
	UI.cam = make("Frame", { Name = "Cameras", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3 }, gui)
	UI.camName = label(UI.cam, "", 20, { Position = UDim2.fromOffset(28, 56), Size = UDim2.new(0.6, 0, 0, 24), Font = MONO })
	UI.camTime = label(UI.cam, "", 20, { Position = UDim2.new(1, -188, 0, 56), Size = UDim2.fromOffset(160, 24), Font = MONO, TextXAlignment = Enum.TextXAlignment.Right })
	UI.camNote = label(UI.cam, "", 19, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -92), Size = UDim2.new(1, -56, 0, 24), Font = MONO, TextStrokeTransparency = 0.5 })
	UI.camRow = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 28, 1, -78), Size = UDim2.new(1, -56, 0, 46) }, UI.cam)
	list(UI.camRow, 8, true)

	-- papers, forms and menus
	panelBack = make("TextButton", { Name = "Panel", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5 }, gui)
	sheet = make("ScrollingFrame", {
		Name = "Sheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -40, 1, -70), BackgroundColor3 = BG, BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 8, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, panelBack)
	UI.limit = make("UISizeConstraint", { MaxSize = Vector2.new(940, 760) }, sheet)
	make("UIStroke", { Color = LINE }, sheet)

	-- speech
	UI.talk = make("TextButton", { Name = "Talk", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = BG, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false, ZIndex = 6 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(760, 1000) }, UI.talk)
	pad(UI.talk, 22, 16)
	list(UI.talk, 8)
	UI.who = label(UI.talk, "", 17, { Font = BOLD, TextColor3 = Color3.fromRGB(226, 122, 108), LayoutOrder = 1 })
	UI.line = label(UI.talk, "", 21, { LayoutOrder = 2 })
	UI.opts = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, UI.talk)
	list(UI.opts, 6)
	UI.more = label(UI.talk, if UI.touch then "Tap to continue" else "Click or press E", 14, { TextColor3 = DIM, LayoutOrder = 4 })

	-- cards
	UI.card = make("Frame", { Name = "Card", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 8 }, gui)
	UI.cardIn = make("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -48, 1, -80), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 4 }, UI.card)
	make("UISizeConstraint", { MaxSize = Vector2.new(640, 900) }, UI.cardIn)
	local cl = list(UI.cardIn, 14)
	cl.VerticalAlignment = Enum.VerticalAlignment.Center
	cl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UI.flash = make("Frame", { BackgroundColor3 = Color3.fromRGB(238, 245, 255), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 7 }, gui)

	-- title
	UI.title = make("Frame", { Name = "Title", BackgroundColor3 = Color3.fromRGB(5, 7, 9), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, gui)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.4, 0.4), NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 1) }) }, UI.title)
	nav = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.05, 0, 0.94, 0), Size = UDim2.fromOffset(330, 0), AutomaticSize = Enum.AutomaticSize.Y }, UI.title)
	list(nav, 9)
end

-- ---------- buttons ----------
local function press(b)
	if not b.off then
		task.spawn(b.press)
	end
end
local function button(parent, spec, order, wide)
	local text = (if spec.ok then "✓ " else "") .. spec.text
	local b = make("TextButton", {
		Text = text, Font = BODY, TextSize = 18, TextColor3 = if spec.off then DIM else INK, TextWrapped = true, LayoutOrder = order or 0,
		BackgroundColor3 = if spec.main or spec.on then REDC else Color3.fromRGB(26, 32, 34), BackgroundTransparency = if spec.off then 0.6 else 0,
		BorderSizePixel = 0, AutoButtonColor = not spec.off, TextXAlignment = if wide then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		AutomaticSize = if wide then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY, Size = if wide then UDim2.new(1, 0, 0, 42) else UDim2.fromOffset(0, 42),
	})
	pad(b, 14, 9)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
	local entry = { text = spec.text, press = spec.press, off = spec.off, inst = b }
	table.insert(UI.buttons, entry)
	b.Activated:Connect(function()
		press(entry)
	end)
	b.Parent = parent
	return b
end
local function clear(parent)
	for _, c in parent:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
local function focus()
	if #UserInputService:GetConnectedGamepads() > 0 then
		for _, b in UI.buttons do
			if not b.off then
				GuiService.SelectedObject = b.inst
				return
			end
		end
	end
end

-- ---------- panels ----------
-- items: {kind, ...}. kinds: h, p, dim, red, paper, papers, img, btns, field, two, slider, map
local build
local function group(parent, order)
	local f = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
	return f
end
local function buttons(parent, specs, order, wide)
	local row = group(parent, order)
	list(row, 7, not wide, not wide)
	for i, s in specs do
		button(row, s, i, wide)
	end
	return row
end
local function paper(parent, text, order)
	local l = label(parent, text, 16, { Font = MONO, TextColor3 = PAPERINK, BackgroundColor3 = PAPER, BackgroundTransparency = 0, BorderSizePixel = 0, LayoutOrder = order })
	pad(l, 18, 16)
	return l
end
local kinds = {
	h = function(p, it, i)
		label(p, it[2], 22, { Font = BOLD, LayoutOrder = i })
	end,
	p = function(p, it, i)
		label(p, it[2], 19, { LayoutOrder = i })
	end,
	dim = function(p, it, i)
		label(p, it[2], 17, { TextColor3 = DIM, LayoutOrder = i })
	end,
	red = function(p, it, i)
		if it[2] ~= "" then
			label(p, it[2], 18, { TextColor3 = Color3.fromRGB(226, 122, 108), LayoutOrder = i })
		end
	end,
	paper = function(p, it, i)
		paper(p, it[2], i)
	end,
	btns = function(p, it, i)
		buttons(p, it[2], i, it.wide)
	end,
	field = function(p, it, i)
		local g = group(p, i)
		list(g, 5)
		label(g, it[2], 18, { Font = BOLD, LayoutOrder = 1 })
		if it.sub then
			label(g, it.sub, 17, { TextColor3 = it.subRed and Color3.fromRGB(226, 122, 108) or DIM, LayoutOrder = 2 })
		end
		buttons(g, it[3], 3)
	end,
	img = function(p, it, i)
		local f = make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, SizeConstraint = Enum.SizeConstraint.RelativeXX, Size = UDim2.fromScale(1, 1 / Pictures.ratio), LayoutOrder = i })
		f.Parent = p
		Pictures.draw(f, it[2], it.block)
		if it.ref then
			it.ref(f)
		end
	end,
	two = function(p, it, i)
		local g = group(p, i)
		local narrow = workspace.CurrentCamera.ViewportSize.X < 760
		list(g, 18, not narrow)
		for n = 2, #it do
			local c = make("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = n, Size = if narrow then UDim2.new(1, 0, 0, 0) else UDim2.new(1 / (#it - 1), -18, 0, 0) }, g)
			list(c, 10)
			build(c, it[n])
		end
	end,
	slider = function(p, it, i)
		local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = i }, p)
		label(g, it[2], 18, { Size = UDim2.new(0.5, 0, 0, 22), Position = UDim2.fromOffset(0, 10) })
		local track = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = LINE, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(if it[2] == "" then 1 else 0.45, -16, 0, 14) }, g)
		local fill = make("Frame", { BackgroundColor3 = REDC, BorderSizePixel = 0, Size = UDim2.fromScale(it.get(), 1) }, track)
		local held = false
		local function set(x)
			local v = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
			fill.Size = UDim2.fromScale(v, 1)
			it.set(v)
		end
		track.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
				held = true
				set(io.Position.X)
			end
		end)
		local moved = UserInputService.InputChanged:Connect(function(io)
			if held and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch) then
				set(io.Position.X)
			end
		end)
		local ended = UserInputService.InputEnded:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
				held = false
			end
		end)
		track.Destroying:Connect(function()
			moved:Disconnect()
			ended:Disconnect()
		end)
		if it.ref then
			it.ref(function(v)
				fill.Size = UDim2.fromScale(v, 1)
				it.set(v)
			end)
		end
	end,
	map = function(p, it, i)
		local bx = it.box or { -14.4, -9, 28.8, 17.6 } -- the corner of the plan, and how far it runs
		local wide = it.wide or 1
		local m = make("Frame", { BackgroundTransparency = 1, SizeConstraint = Enum.SizeConstraint.RelativeXX, Size = UDim2.fromScale(wide, wide * bx[4] / bx[3]), LayoutOrder = i })
		local function spot(x, z)
			return UDim2.fromScale((x - bx[1]) / bx[3], (z - bx[2]) / bx[4])
		end
		local function rect(x0, z0, x1, z1, color, z)
			return make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Position = spot(x0, z0), Size = UDim2.fromScale((x1 - x0) / bx[3], (z1 - z0) / bx[4]) }, m)
		end
		for id, r in it.rooms do
			local f = rect(r.x[1], r.z[1], r.x[2], r.z[2], if id == it.goal then Color3.fromRGB(90, 31, 27) else Color3.fromRGB(22, 29, 31), 1)
			make("UIStroke", { Color = Color3.fromRGB(125, 136, 132) }, f)
			label(f, r.name, 15, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 2 })
		end
		for _, d in it.doors do
			local b = d.box
			local w, h = math.max(0.25, b[3] - b[1]) / 2, math.max(0.25, b[4] - b[2]) / 2
			rect(d.x - w, d.z - h, d.x + w, d.z + h, if d.locked then Color3.fromRGB(200, 55, 45) else INK, 3)
		end
		for _, o in it.others or {} do
			make("TextLabel", { Name = "Mate", BackgroundTransparency = 1, Text = "●", TextColor3 = o.color, TextSize = 18, Font = BOLD, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), ZIndex = 4, Position = spot(o.x, o.z) }, m)
		end
		local me = make("TextLabel", { BackgroundTransparency = 1, Text = "▲", TextColor3 = Color3.new(1, 1, 1), TextSize = 22, Font = BOLD, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 24), ZIndex = 4, Rotation = -math.deg(it.yaw), Position = spot(it.x, it.z), Visible = not it.hide }, m)
		me.Name = "You"
		m.Parent = p
	end,
}
kinds.papers = function(p, it, i)
	local cols = { "two" }
	for _, t in it[2] do
		table.insert(cols, { { "paper", t } })
	end
	kinds.two(p, cols, i)
end
function build(parent, items)
	for i, it in items do
		kinds[it[1]](parent, it, i)
	end
end

local onClose
-- spec: title, items, small, x (text of the closing button, or false), close (called when it is closed)
-- messages keep to the edges of the screen while there is something to read
local function aside(open)
	UI.note.Position = UDim2.new(0.5, 0, 0, if open then 6 else 120)
	UI.captionBox.Position = UDim2.new(0.5, 0, if open then 0.994 else 0.8, 0)
end
function UI.panel(spec)
	local y = if UI.panelOpen then sheet.CanvasPosition.Y else 0
	UI.buttons = {}
	sheet:ClearAllChildren()
	UI.limit = make("UISizeConstraint", { MaxSize = if spec.small then Vector2.new(620, 640) else Vector2.new(940, 760) }, sheet)
	make("UIStroke", { Color = LINE }, sheet)
	pad(sheet, 28, 24)
	list(sheet, 12)
	label(sheet, spec.title, 34, { Font = TITLE, LayoutOrder = -1 })
	build(sheet, spec.items)
	onClose = spec.close
	UI.canClose = spec.x ~= false
	UI.panelTitle = spec.title
	if UI.canClose then
		buttons(sheet, { { text = spec.x or "Close", press = UI.closePanel } }, 999)
	end
	UI.panelOpen = true
	aside(true)
	panelBack.Visible = true
	sheet.CanvasPosition = Vector2.new(0, y)
	if y > 0 then -- again once the new page has been measured
		task.delay(0, function()
			sheet.CanvasPosition = Vector2.new(0, y)
		end)
	end
	focus()
end
function UI.hidePanel() -- no callback
	UI.panelOpen, UI.buttons, onClose = false, {}, nil
	aside(false)
	panelBack.Visible = false
	GuiService.SelectedObject = nil
end
function UI.closePanel()
	if not UI.panelOpen then
		return
	end
	local f = onClose
	UI.hidePanel()
	if f then
		f()
	end
end

-- ---------- speech ----------
local advance
function UI.next()
	if advance then
		advance()
	end
end
function UI.choose(n)
	local b = UI.buttons[n]
	if UI.talking and b then
		press(b)
	end
end
-- lines: { {who, text}, ... }. Waits for the player. Returns the number of the chosen option
function UI.say(lines, opts, tickSound, fast, heard) -- heard is told every line as it begins
	while UI.talking do
		task.wait()
	end
	UI.talking = true
	UI.talk.Visible = true
	local answer
	for i, l in lines do
		local last = i == #lines and opts ~= nil
		local text, shown, done = l[2], 0, false
		local n = utf8.len(text) or #text
		UI.who.Text, UI.line.Text = l[1], text
		if heard then
			heard(l[1], text)
		end
		UI.line.MaxVisibleGraphemes = 0
		UI.buttons = {}
		clear(UI.opts)
		UI.more.Visible = not last
		if last then
			for k, o in opts do
				button(UI.opts, { text = k .. "   " .. o, press = function()
					if not done then
						answer, done = k, true
					end
				end }, k, true)
			end
			focus()
		end
		advance = function()
			if shown < n then
				shown = n
			elseif not last then
				done = true
			end
		end
		while not done do
			if shown < n then
				shown = math.min(n, shown + (if fast then 999 else 2))
				if shown % 6 == 0 then
					tickSound()
				end
			end
			UI.line.MaxVisibleGraphemes = if shown >= n then -1 else shown
			task.wait(if shown < n then 0.022 else 0)
		end
	end
	advance = nil
	UI.buttons = {}
	clear(UI.opts)
	UI.talk.Visible = false
	UI.talking = false
	GuiService.SelectedObject = nil
	return answer
end

-- ---------- small things ----------
local toastId = 0
function UI.toast(text, seconds)
	toastId += 1
	local id = toastId
	UI.note.Text, UI.note.Visible = text, true
	UI.lastToast = text
	task.delay(seconds or 3.5, function()
		if id == toastId then
			UI.note.Visible = false
		end
	end)
end
local captionId = 0
function UI.caption(who, text, seconds, color)
	captionId += 1
	local id = captionId
	UI.captionBox.Text = '<font color="' .. (color or "#e27a6c") .. '"><b>' .. who .. "</b></font>  " .. text
	UI.captionBox.Visible = true
	UI.lastCaption, UI.captionAt = who .. ": " .. text, os.clock()
	task.delay(seconds or 1.6 + #text * 0.055, function()
		if id == captionId then
			UI.captionBox.Visible = false
		end
	end)
end
-- part: from 0 (just used) to 1 (ready). on: it is working now
function UI.power(name, part, on)
	UI.powerBox.Visible = name ~= nil
	if name then
		UI.powerText.Text = if UI.touch then name else "[Q]  " .. name
		UI.powerFill.Size = UDim2.fromScale(math.clamp(part, 0, 1), 1)
		UI.powerFill.BackgroundColor3 = if on then REDC elseif part >= 1 then INK else DIM
	end
end
function UI.family(rows) -- { text, color }
	for i, l in UI.familyRows do
		local r = rows[i]
		l.Visible = r ~= nil
		if r then
			l.Text, l.TextColor3 = r[1], r[2] or INK
		end
	end
end
function UI.pins(rows) -- { x, y, text, color }: x and y from 0 to 1
	for i, l in UI.pinRows do
		local r = rows[i]
		l.Visible = r ~= nil
		if r then
			l.Position, l.Text, l.TextColor3 = UDim2.fromScale(r[1], r[2]), r[3], r[4] or INK
		end
	end
end
function UI.fade(obj, prop, to, seconds)
	local from, t = obj[prop], 0
	while t < seconds do
		t += task.wait()
		obj[prop] = from + (to - from) * math.min(1, t / seconds)
	end
	obj[prop] = to
end
function UI.showCard(a, b, c, btns)
	clear(UI.cardIn)
	UI.cardTitle, UI.cardText = b, c
	local mid = Enum.TextXAlignment.Center
	if a ~= "" then
		label(UI.cardIn, a, 20, { TextColor3 = DIM, TextXAlignment = mid, LayoutOrder = 1 })
	end
	local long = #c > 620 -- a long last page is set smaller, so that the buttons under it still fit
	if b ~= "" then
		label(UI.cardIn, b, if long then 38 else 52, { Font = TITLE, TextXAlignment = mid, LayoutOrder = 2 })
	end
	label(UI.cardIn, c, if long then 17 else 20, { TextXAlignment = mid, LayoutOrder = 3 })
	if btns then
		UI.buttons = {}
		for i, s in btns do
			button(UI.cardIn, s, 3 + i, false)
		end
		focus()
	end
	UI.card.Visible = true
end
function UI.hideCard()
	UI.card.Visible = false
	UI.buttons = {}
end
function UI.setFear(f)
	for _, e in UI.edges do
		e.BackgroundTransparency = math.clamp(0.55 - f * 0.55, 0, 1)
	end
end
function UI.playing(on)
	stage.Visible = on
end
-- x and y from 0 to 1 across the screen. Without them the marker is put away
function UI.marker(x, y, text)
	UI.mark.Visible = x ~= nil
	if x then
		UI.mark.Position = UDim2.fromScale(x, y)
		UI.markText.Text = text
	end
end
local HIDING = { -- bars as left, top, width, height of the screen
	slats = { { 0, 0, 1, 0.37 }, { 0, 0.63, 1, 0.37 }, { 0, 0.445, 1, 0.03 }, { 0, 0.535, 1, 0.03 }, { 0, 0.37, 0.16, 0.26 }, { 0.84, 0.37, 0.16, 0.26 } },
	under = { { 0, 0, 1, 0.3 }, { 0, 0.93, 1, 0.07 }, { 0, 0.3, 0.05, 0.63 }, { 0.95, 0.3, 0.05, 0.63 } },
	slit = { { 0, 0, 1, 0.455 }, { 0, 0.545, 1, 0.455 }, { 0, 0.455, 0.14, 0.09 }, { 0.86, 0.455, 0.14, 0.09 } },
}
function UI.hide(kind)
	UI.hiding.Visible = kind ~= nil
	UI.hideKind = kind
	UI.prompt.Position = if kind then UDim2.new(0.5, 0, 0.8, 0) else UDim2.new(0.5, 0, 0.5, 22) -- out of the gap you look through
	for i, b in UI.bars do
		local r = kind and HIDING[kind][i]
		b.Visible = r ~= nil and r ~= false
		if r then
			b.Position, b.Size = UDim2.fromScale(r[1], r[2]), UDim2.fromScale(r[3], r[4])
		end
	end
end
function UI.showTitle(specs)
	clear(nav)
	UI.buttons = {}
	label(nav, "The Last\nExamination", 68, { Font = TITLE, LayoutOrder = 0 })
	label(nav, "A night shift at the county morgue. One body that will not cool down.", 19, { LayoutOrder = 1 })
	local pair, n = nil, 0
	for i, s in specs do
		if s.half then
			if not pair then
				pair = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 + i }, nav)
				make("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 42), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }, pair)
			end
			n += 1
			button(pair, s, n, true)
		else
			button(nav, s, 1 + i, true)
		end
	end
	local camera = workspace.CurrentCamera
	UI.navScale = UI.navScale or make("UIScale", {}, nav)
	UI.navScale.Scale = math.clamp((if camera then camera.ViewportSize.Y else 720) / 580, 0.45, 1)
	label(nav, "Horror. Contains death, medical detail and sudden sounds. Headphones suggested.", 14, { TextColor3 = DIM, LayoutOrder = 20 })
	UI.title.Visible = true
	focus()
end
function UI.cameraRow(specs)
	clear(UI.camRow)
	UI.buttons = {}
	for i, s in specs do
		button(UI.camRow, s, i)
	end
	focus()
end

-- ---------- touch controls ----------
function UI.touchControls(input, acts)
	if not UI.touch then
		return
	end
	local stick = make("Frame", { Name = "Stick", Position = UDim2.new(0, 28, 1, -168), Size = UDim2.fromOffset(130, 130), BackgroundColor3 = BG, BackgroundTransparency = 0.5, Active = true }, stage)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, stick)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = INK, BackgroundTransparency = 0.4 }, stick)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local finger
	local function move(io)
		local c = stick.AbsolutePosition + stick.AbsoluteSize / 2
		local d = Vector2.new(io.Position.X - c.X, io.Position.Y - c.Y) / 50
		if d.Magnitude > 1 then
			d = d.Unit
		end
		input.mx, input.my, input.run = d.X, d.Y, d.Magnitude > 0.97
		knob.Position = UDim2.new(0.5, d.X * 40, 0.5, d.Y * 40)
	end
	stick.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch then
			finger = io
			UI.stickTouch = io
			move(io)
		end
	end)
	UserInputService.InputChanged:Connect(function(io)
		if io == finger then
			move(io)
		end
	end)
	UserInputService.InputEnded:Connect(function(io)
		if io == finger then
			finger, UI.stickTouch = nil, nil
			input.mx, input.my, input.run = 0, 0, false
			knob.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)
	local bar = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -64), Size = UDim2.fromOffset(110, 270) }, stage)
	bar.Size = UDim2.fromOffset(212, math.ceil(#acts / 2) * 54)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(102, 46), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	UI.touchButtons = {}
	for i, a in acts do
		local b = make("TextButton", { Text = a[1], Font = BODY, TextSize = 18, TextColor3 = INK, BackgroundColor3 = BG, BackgroundTransparency = 0.3, BorderSizePixel = 0, LayoutOrder = i }, bar)
		b.Activated:Connect(a[2])
		UI.touchButtons[a[1]] = b
	end
	UI.powerBox.Position = UDim2.new(1, -236, 1, -34)
	UI.batt.Position = UDim2.new(1, -102, 1, -34)
end

return UI
