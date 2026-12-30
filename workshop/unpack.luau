-- the detailed people take minutes to make and are already inside the finished game: take them from there
local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("../the-last-examination-roblox/TheLastExamination.rbxl"))
local data = place:GetService("StarterPlayer").StarterPlayerScripts.LastExamination.PeopleData
local n = 0
for _, who in data:GetChildren() do
	for _, piece in who:GetChildren() do
		fs.writeFile("mesh/" .. who.Name .. "_" .. piece.Name .. ".luau", piece.Source)
		n += 1
	end
end
print("people", #data:GetChildren(), "pieces", n)
