-- the co-op screens, dumped to be drawn
local serde, fs, task = require("@lune/serde"), require("@lune/fs"), require("@lune/task")
local C = require("./coop")
local keep = { "Text", "TextSize", "TextTransparency", "BackgroundTransparency", "Visible", "ZIndex", "LayoutOrder", "Rotation", "BorderSizePixel" }
local M
local function dump(i) local o = { c = i.ClassName, n = i.Name, k = {} }
	if i:IsA("GuiObject") then for _, k in keep do local ok, v = pcall(function() return M.wrap(i)[k] end) if ok then o[k] = v end end
		o.pos = { i.Position.X.Scale, i.Position.X.Offset, i.Position.Y.Scale, i.Position.Y.Offset } o.size = { i.Size.X.Scale, i.Size.X.Offset, i.Size.Y.Scale, i.Size.Y.Offset } o.anchor = { i.AnchorPoint.X, i.AnchorPoint.Y } o.auto = i.AutomaticSize.Name o.sc = i.SizeConstraint.Name o.bg = { i.BackgroundColor3.R, i.BackgroundColor3.G, i.BackgroundColor3.B }
		if o.Text then o.fg = { i.TextColor3.R, i.TextColor3.G, i.TextColor3.B } local ok, f = pcall(function() return M.wrap(i).Font.Name end) o.font = if ok then f else 'SourceSans' o.xa = i.TextXAlignment.Name end
	elseif i:IsA("UIListLayout") then o.gap = i.Padding.Offset o.dir = i.FillDirection.Name o.wrap = i.Wraps o.va = i.VerticalAlignment.Name o.ha = i.HorizontalAlignment.Name
	elseif i:IsA("UIPadding") then o.pad = { i.PaddingTop.Offset, i.PaddingRight.Offset } elseif i:IsA("UISizeConstraint") then o.max = { i.MaxSize.X, i.MaxSize.Y } end
	for _, c in i:GetChildren() do table.insert(o.k, dump(c)) end return o end
local out = {} local function snap(n, b) M = b.M task.wait(0.05) out[n] = dump(M.gui.LastExamination) end
-- the new screens: lune run ui5.luau  (draws into ui5.json)
local names = { "Ada", "Ben", "Cy" } local B = {} for i = 1, 3 do B[i] = C.join(100 + i, names[i]) end task.wait(0.2)
local a = B[1] local X = a.Story.X
a.Story.setMeta({ ends = { ["truth.full"] = true, ["official"] = true }, tags = { 1, 2, 3, 4, 5, 6, 7 }, finds = { "father" }, medals = { truth = true, throw = true, door = true, past = true }, save = nil }) a.Story.toTitle() task.wait(0.1) snap("01 title", a)
a.press("Medals, 4 of 12") task.wait(0.1) snap("02 medals", a) a.press("Back") a.press("Outfits") task.wait(0.1) snap("03 outfits", a) a.press("Back")
B[1].press("Play together, up to 3 players") B[1].press("Open a shift for my family") C.wait(function() return B[1].has("Begin a new shift") end, "lobby")
for i = 2, 3 do B[i].press("Play together, up to 3 players") C.wait(function() for _, b in B[i].UI.buttons do if string.find(b.text, "Ada, ") then B[i].go(b.press) return true end end end, "list") C.wait(function() return B[i].Story.waiting end, "the car park") task.wait(0.1) end
snap("04 lobby, the one who opened it", B[1]) snap("05 lobby, another", B[2])
B[2].press("Walk about in the rain") B[2].E.P.x, B[2].E.P.z = 20.6, -3.1 B[2].E.P.yaw, B[2].E.P.pitch = 0, -0.45 for _ = 1, 20 do task.wait() end snap("06 waiting", B[2])
B[1].E.CFG.story = false B[1].Story.inLobby = false B[1].UI.hidePanel() B[1].go(function() B[1].Story.begin({ step = "c4b_shutter", f = { met = 2, tip = 2, hunted = true, hid = true, cellar = true, down = true, nEv = 9 }, torch = true, power = { "cctv", "door" }, ev = { "c61", "tag" }, p = { 9, 13.5, 0 } }, true, true) end)
C.wait(function() for _, b in B do if not b.inside() then return false end end return true end, "inside") C.settle() for _, b in B do b.Story.strong = 1e9 end
B[3].E.P.x, B[3].E.P.z, B[3].E.P.room = 8, 14.6, "U" B[3].use("chain") for _ = 1, 30 do task.wait() end snap("07 holding the chain", B[3])
B[1].Story.X.carry = 2 for _ = 1, 10 do task.wait() end snap("08 with something to throw", B[1])
B[1].Story.book("map") task.wait(0.1) snap("09 map", B[1]) B[1].UI.closePanel()
B[2].use("lever") C.all("c4b_safe") C.settle() B[2].E.P.x, B[2].E.P.z, B[2].E.P.room = 3, 16.1, "V" for _ = 1, 20 do task.wait() end B[1].use("cctv") B[1].press(B[1].L.CAMS.V.name) for _ = 1, 30 do task.wait() end snap("10 camera", B[1])
B[2].use("safe") task.wait(0.1) snap("11 safe", B[2]) B[2].press("Step back")
B[1].press("Tell the others the number") for _ = 1, 20 do task.wait() end B[1].press("Step back") C.settle() snap("12 told", B[2])
B[3].use("safe") C.open(B[3]) for _ = 1, 400 do if B[3].UI.panelTitle ~= "The records safe" and B[3].UI.panelOpen then break end if B[3].UI.talking then B[3].UI.next() end task.wait() end B[3].press("Close") for _, b in B do C.wait(function() for _, q in B do if q.UI.talking then if #q.UI.buttons > 0 then q.UI.choose(1) else q.UI.next() end end end return b.Story.X.past and not b.Story.busy end, "1958", 2500) end for _ = 1, 20 do task.wait() end snap("13 in 1958", B[1])
B[1].Story.settings(true) task.wait(0.1) snap("14 pause", B[1])
print("errors", C.errs()) fs.writeFile("ui5.json", serde.encode("json", out)) require("@lune/process").exit(0)
