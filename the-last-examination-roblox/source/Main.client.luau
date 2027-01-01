-- Starts the game on the player's screen: input, saving, and the frame loop.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end
task.spawn(function()
	for _ = 1, 20 do -- these can fail for the first moments after joining
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end) then
			break
		end
		task.wait(0.25)
	end
end)

local root = ReplicatedStorage:WaitForChild("LastExamination")
local UI = require(script.Parent:WaitForChild("Interface"))
UI.start()
local E = require(script.Parent:WaitForChild("Engine"))
local Story = require(script.Parent:WaitForChild("Story"))

-- ---------- saving ----------
local remote = root:WaitForChild("SaveGame")
local saved
local late = false -- Roblox could not look for the old save
local slots = {} -- the shift you play alone, and the one you play together
do
	local ok, text = pcall(function()
		return remote:InvokeServer("load")
	end)
	late = ok and text == false
	if ok and type(text) == "string" and text ~= "" then
		local good, t = pcall(HttpService.JSONDecode, HttpService, text)
		if good and type(t) == "table" then
			saved = text
			slots.game, slots.coop = t.game, t.coop
			for k, v in t.cfg or {} do
				if E.CFG[k] ~= nil and type(v) == type(E.CFG[k]) then
					E.CFG[k] = v
				end
			end
			E.CFG.fast = false
			Story.setMeta(t.meta)
		end
	end
end
local dirty = false
local together = false
function Story.onSave(s, now, coop)
	slots[if coop or together then "coop" else "game"] = HttpService:JSONDecode(HttpService:JSONEncode(s)) -- a copy, as it is now
	saved = HttpService:JSONEncode({ game = slots.game, coop = slots.coop, cfg = E.CFG, meta = Story.meta })
	dirty = not now
	if now then -- an ending or a find: sent at once, so that leaving straight afterwards does not lose it
		local text = saved
		task.spawn(pcall, function()
			remote:InvokeServer("save", text)
		end)
	end
end
function Story.load(slot)
	return if saved then HttpService:JSONDecode(saved)[slot or "game"] else nil
end
function Story.onCoop(on) -- the ordinary Roblox chat, only while you play together
	together = on
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, on)
	end)
end
task.spawn(function() -- the server may only write every few seconds, so changes are gathered
	while true do
		task.wait(8)
		if dirty then
			dirty = false
			pcall(function()
				remote:InvokeServer("save", saved)
			end)
		end
	end
end)

-- ---------- input ----------
local input = E.input
local K, T = Enum.KeyCode, Enum.UserInputType
local function playing()
	return Story.started and not E.frozen and not Story.busy
end
local CALL = { [K.One] = 1, [K.Two] = 2, [K.Three] = 3, [K.Four] = 4, [K.Five] = 5, [K.Six] = 6 }
local function pause()
	if UI.panelOpen then
		if UI.canClose then
			UI.closePanel()
		end
	elseif Story.watching() then
		Story.closeCams()
	elseif playing() then
		if Story.waiting then
			Story.lobby()
		else
			Story.settings(true)
		end
	end
end
local function book(tab)
	if UI.panelOpen and UI.panelTitle == "Casebook" then
		UI.closePanel()
	elseif playing() then
		Story.book(tab)
	end
end
UserInputService.InputBegan:Connect(function(io, taken)
	if UserInputService:GetFocusedTextBox() then -- writing in the chat
		return
	end
	local key = io.KeyCode
	if UI.talking then
		local n = ({ [K.One] = 1, [K.Two] = 2, [K.Three] = 3, [K.Four] = 4 })[key]
		if n then
			UI.choose(n)
		elseif key == K.E or key == K.Space or (key == K.ButtonX) or (io.UserInputType == T.MouseButton1 and not taken) then
			UI.next()
		end
		return
	end
	if key == K.P or key == K.ButtonStart or (key == K.ButtonB and (UI.panelOpen or Story.watching())) then
		return pause()
	elseif key == K.J or key == K.Tab or key == K.ButtonY then
		return book()
	elseif key == K.M then
		return book("map")
	end
	if not playing() then
		return
	end
	if key == K.E or key == K.ButtonX or key == K.ButtonR2 or (io.UserInputType == T.MouseButton1 and not taken) then
		Story.use()
	elseif key == K.F or key == K.DPadUp then
		Story.torch()
	elseif key == K.C or key == K.ButtonB then
		Story.crouch()
	elseif key == K.Q or key == K.ButtonL1 then
		Story.ability()
	elseif key == K.T or key == K.DPadDown then
		Story.calls()
	elseif key == K.G or key == K.ButtonR3 then
		Story.point()
	elseif key == K.R or key == K.ButtonR1 then
		Story.throw()
	elseif key == K.V or key == K.DPadLeft then
		Story.lean()
	elseif CALL[key] then
		Story.call(CALL[key])
	elseif key == K.ButtonL3 then
		input.run = not input.run
	end
end)
UI.talk.Activated:Connect(function()
	UI.next()
end)
UserInputService.InputChanged:Connect(function(io, taken)
	if io.UserInputType == T.MouseMovement then
		if playing() then
			input.dx += io.Delta.X
			input.dy += io.Delta.Y
		end
	elseif io.UserInputType == T.Touch then
		if playing() and io ~= UI.stickTouch and not taken then
			input.dx += io.Delta.X * 1.6
			input.dy += io.Delta.Y * 1.6
		end
	end
end)
local pad = Vector2.zero
UserInputService.InputChanged:Connect(function(io)
	if io.KeyCode == K.Thumbstick1 then
		local x, y = io.Position.X, io.Position.Y
		if math.sqrt(x * x + y * y) < 0.18 then
			x, y = 0, 0
		end
		input.mx, input.my = x, -y
	elseif io.KeyCode == K.Thumbstick2 then
		pad = if io.Position.Magnitude < 0.15 then Vector2.zero else Vector2.new(io.Position.X, -io.Position.Y)
	end
end)
UI.touchControls(input, {
	{ "Use", Story.use }, { "Torch", Story.torch }, { "Crouch", Story.crouch }, { "Casebook", function()
		book()
	end }, { "Ability", Story.ability }, { "Call", Story.calls }, { "Hold", Story.lean }, { "Throw", Story.throw }, { "Pause", pause },
})

-- ---------- loop ----------
RunService:BindToRenderStep("LastExamination", Enum.RenderPriority.Last.Value, function(dt)
	dt = math.min(0.05, dt)
	if playing() then
		input.dx += pad.X * dt * 620
		input.dy += pad.Y * dt * 480
	end
	Story.update(dt)
	local look = playing() and not UI.touch
	UserInputService.MouseBehavior = if look then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = not look
end)
E.quality()
Story.toTitle()
if late then
	UI.panel({ title = "No answer from Roblox", small = true, x = "Close", close = Story.toTitle, items = {
		{ "p", "Roblox could not look for your saved shift just now. If you have one, it is still there." },
		{ "p", "Leave the game and join again in a few minutes. If you play now, this shift will not be saved." },
	} })
end
E.ready = true
