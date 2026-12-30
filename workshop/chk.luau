local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local g = roblox.deserializePlace(fs.readFile("../the-last-examination-roblox/TheLastExamination.rbxl"))
local rs = g:GetService("ReplicatedStorage").LastExamination
print("Starts", string.find(rs.Starts.Source, "-11.4,3.9,0", 1, true) ~= nil, #rs.Starts.Source)
local n = 0 for _, d in g:GetDescendants() do if d:IsA("LuaSourceContainer") then n += 1 if string.find(d.Source, "Walk out into the morning", 1, true) then print("epilogue in", d.Name) end if string.find(d.Source, "What pursues you", 1, true) then print("difficulty in", d.Name) end end end
print("scripts", n, "tags", #g:GetService("Workspace").Morgue.Moving:GetChildren())
local t = 0 for _, c in g:GetService("Workspace").Morgue.Moving:GetChildren() do if string.sub(c.Name, 1, 3) == "tag" then t += 1 end end print("name tags", t, "car", g:GetService("Workspace").Morgue.Moving:FindFirstChild("car") ~= nil)
