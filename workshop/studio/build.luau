-- makes the test copy: the game exactly as people get it, and the robot that plays it
-- tools/bin/lune run studio/build.luau
local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("out/TheLastExamination.rbxl"))
local function add(class, name, file, parent)
	local s = roblox.Instance.new(class)
	s.Name, s.Source = name, fs.readFile("studio/" .. file)
	s.Parent = parent
end
add("LocalScript", "TestRobot", "Robot.client.luau", place:GetService("StarterPlayer").StarterPlayerScripts.LastExamination)
add("Script", "TestRobotMeeting", "Meeting.server.luau", place:GetService("ServerScriptService"))
local out = "out/TheLastExamination-test.rbxl"
fs.writeFile(out, roblox.serializePlace(place))
print("wrote", out)
