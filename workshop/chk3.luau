local fs, roblox = require("@lune/fs"), require("@lune/roblox") local g = roblox.deserializePlace(fs.readFile("../the-last-examination-roblox/TheLastExamination.rbxl"))
for _, d in g:GetDescendants() do if d.Name == "Info" and d.ClassName == "ModuleScript" then print(d:GetFullName(), #d.Parent:GetChildren(), "pieces") end end
