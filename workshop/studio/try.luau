-- tries the robot out in the stand-in for Roblox
-- tools/bin/lune run studio/try.luau alone|two|three [real] [break=where]
--   real         in real time, as many pictures a second as the number after it: real=60
--   break=where  makes a mistake on purpose, to see that the robot finds it: story, frame, warning, button, hide, door, mirror, people, words, sound, reach,
--                save, and with several players: together, free
local process, task, fs, luau, roblox = require("@lune/process"), require("@lune/task"), require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local strict = require("../strict")
local file = "out/TheLastExamination-test.rbxl"
local many = ({ alone = 1, two = 2, three = 3 })[process.args[1] or "alone"]
local rate, broken = nil, nil
for _, a in process.args do
	rate = tonumber(string.match(a, "^real=(%d+)$")) or rate
	broken = string.match(a, "^break=(%w+)$") or broken
end
local MT = roblox.Enum.MessageType
local function signal()
	local s = { list = {} }
	function s:Connect(f)
		table.insert(s.list, f)
	end
	function s:Fire(...)
		for _, f in s.list do
			task.spawn(f, ...)
		end
	end
	return s
end
local function wait(s)
	return task.wait(if rate then math.max(s or 0, 1 / rate) else s)
end
local function clone(v)
	if type(v) == "table" then
		local o = {}
		for k, x in v do
			o[k] = clone(x)
		end
		return o
	elseif type(v) == "buffer" then
		local o = buffer.create(buffer.len(v))
		buffer.copy(o, 0, v)
		return o
	end
	return v
end

-- ---------- the server: the real scripts of the test copy ----------
local players, server = {}, {}
local removing = signal()
local serverLog = signal()
local function remote(name)
	local r = { Name = name, OnServerEvent = signal() }
	function r:FireClient(player, ...)
		local a = table.pack(...)
		for i = 1, a.n do
			assert(not strict(a[i], name), strict(a[i], name))
			a[i] = clone(a[i])
		end
		task.delay(0.02, function()
			player.remotes[name].OnClientEvent:Fire(table.unpack(a, 1, a.n))
		end)
	end
	server[name] = r
	return r
end
remote("Coop")
remote("CoopFast")
local meeting
do
	local place = roblox.deserializePlace(fs.readFile(file))
	local rs = { WaitForChild = function(_, n)
		return if n == "LastExamination" then { WaitForChild = function(_, k)
			return server[k]
		end } else nil
	end }
	local services = { Players = { PlayerRemoving = removing, GetPlayers = function()
		return players
	end }, ReplicatedStorage = rs, LogService = { MessageOut = serverLog }, RunService = { IsStudio = function()
		return true
	end } }
	local env = setmetatable({
		game = { GetService = function(_, n)
			return services[n]
		end }, Enum = roblox.Enum, task = setmetatable({ wait = wait }, { __index = task }), Instance = { new = function()
			meeting = {}
			return meeting
		end }, typeof = typeof, table = table, type = type, os = os, buffer = buffer, pairs = pairs, math = math,
	}, { __index = function(_, k)
		error("undefined global on the server: " .. k)
	end })
	for _, n in { "Coop", "TestRobotMeeting" } do
		luau.load(luau.compile(place:GetService("ServerScriptService")[n].Source), { debugName = n, environment = env, injectGlobals = false })()
	end
end

-- ---------- a player with a robot ----------
local make = require("../mockmake")
local done, wrong = 0, 0
local function join(i)
	local player = { Parent = true, UserId = -i, DisplayName = "Player" .. i, remotes = {} }
	table.insert(players, player)
	local log = signal()
	local M = make(function(M, wrap, extra, RS)
		M.services.LogService = { MessageOut = log, GetLogHistory = function()
			return {}
		end }
		M.services.Players.LocalPlayer = setmetatable({ UserId = if many > 1 then -i else 1, DisplayName = player.DisplayName }, { __index = function(_, k)
			return if k == "WaitForChild" then function()
				return wrap(M.gui)
			end elseif k == "PlayerGui" then wrap(M.gui) else nil
		end })
		if many > 1 then
			M.noImages = broken ~= "people"
			for _, n in { "Coop", "CoopFast" } do
				local ev = M.signal()
				player.remotes[n] = { OnClientEvent = ev }
				local x = extra[wrap(RS.LastExamination[n])]
				x.OnClientEvent = ev
				x.FireServer = function(_, ...)
					local a = table.pack(...)
					for k = 1, a.n do
						assert(not strict(a[k], n), strict(a[k], n))
						a[k] = clone(a[k])
					end
					task.delay(0.02, function()
						server[n].OnServerEvent:Fire(player, table.unpack(a, 1, a.n))
					end)
				end
			end
		end
		local box = roblox.Instance.new("Folder")
		box.Name = "TestRobot"
		box.Parent = RS
		extra[wrap(box)].InvokeServer = function(_, ...)
			local a = table.pack(...)
			for k = 1, a.n do
				assert(not strict(a[k], "meeting"), strict(a[k], "meeting"))
				a[k] = clone(a[k])
			end
			local r = table.pack(meeting.OnServerInvoke(player, table.unpack(a, 1, a.n)))
			for k = 1, r.n do
				assert(not strict(r[k], "meeting"), strict(r[k], "meeting"))
				r[k] = clone(r[k])
			end
			return table.unpack(r, 1, r.n)
		end
	end, file)
	M.G.task.wait = wait
	local f = M.place:GetService("StarterPlayer").StarterPlayerScripts.LastExamination
	local function change(name, a, b)
		local s = f[name]
		local from = string.find(s.Source, a, 1, true)
		assert(from, "nothing to break in " .. name)
		s.Source = string.sub(s.Source, 1, from - 1) .. b .. string.sub(s.Source, from + #a)
	end
	if broken == "story" then -- the script stops in the middle of a chapter
		change("Story", 'go("c4_gen")', "local x = nil; x.y = 1")
	elseif broken == "frame" then -- something goes wrong in every picture, for a while
		change("Story", "function Story.update(dt)", "local nth = 0\nfunction Story.update(dt)\n\tnth += 1\n\tif S.step == 'c2_spec' and nth % 3 == 0 then error('a mistake in every third picture') end")
	elseif broken == "warning" then
		change("Story", 'go("c2_exam")', 'go("c2_exam", warn("a warning made on purpose"))')
	elseif broken == "button" then
		change("Interface", "function UI.panel(spec)", 'function UI.panel(spec)\n\tif spec.title == "Medals" then spec.x = "Bcak" end')
	elseif broken == "hide" then
		change("Story", "if prey.seen and h then", "if h then")
	elseif broken == "door" then
		change("Story", "X.lean = best.id", "X.lean = nil")
	elseif broken == "mirror" then
		change("Story", "S.f.mir = true", "S.f.mirr = true")
	elseif broken == "save" then -- the server forgets
		change("Main", "return if saved then HttpService:JSONDecode(saved)", 'return if saved then HttpService:JSONDecode((string.gsub(saved, "c3_lab", "c2_cold")))')
	elseif broken == "reach" then -- as it once was: one of the name tags behind the hiding place
		change("Engine", "if h.small then t - 0.45 else t", "t")
		change("Story", "S.seed = math.random(1, 999999)", "S.seed = 2") -- a night on which it lies there
	elseif broken == "together" and i == 2 then -- one of them does not hear what the others have done
		change("Story", 'elseif kind == "patch" then', 'elseif kind == "patch" and d.step ~= "c2_log" and d.step ~= "c2_slide" then')
	elseif broken == "free" and i == 2 then
		change("Story", 'elseif kind == "free" then', 'elseif kind == "fre" then')
	elseif broken == "people" then
		M.noImages = true
	elseif broken == "words" then
		function M.odd(i, k)
			if k == "TextFits" and i:IsA("TextLabel") and string.find(i.Text, "wells at Tallow Road") then
				return false
			elseif k == "AbsolutePosition" and i:IsA("TextButton") and i.Text == "Write the comparison" then
				return roblox.Vector2.new(60, 0)
			end
			return nil
		end
	elseif broken == "sound" then
		function M.odd(i, k)
			return if i:IsA("Sound") and i.Name == "Bell" and k == "TimeLength" then 0 else nil
		end
	end
	task.spawn(function()
		M.start()
		local e, w = 0, 0
		task.spawn(function()
			while true do
				local ok, why = pcall(M.step, 1 / (rate or 60))
				if not ok then
					log:Fire("Main: " .. tostring(why), MT.MessageError)
				end
				while e < #M.errors do
					e += 1
					log:Fire(string.match(tostring(M.errors[e]), "^[^\n]*"), MT.MessageError)
				end
				while w < #M.warns do
					w += 1
					log:Fire(M.warns[w], MT.MessageWarning)
				end
				wait()
			end
		end)
		local real = M.G.print
		M.G.print = function(s)
			if many == 1 or i == 1 or not string.find(s, "^ok ") then
				real((if many > 1 then i .. "| " else "") .. s)
			end
			if string.find(s, "^%d+%. %[") and not (many > 1 and string.find(s, "simple")) then -- several players go without the realistic people here
				wrong += 1
			end
			if string.find(s, "END OF THE REPORT") then
				done += 1
			end
		end
		M.run("TestRobot")
	end)
	return M
end
local t = os.clock()
local all = {}
for i = 1, many do
	all[i] = join(i)
end
task.spawn(function()
	local robot = all[1].place:GetService("StarterPlayer").StarterPlayerScripts.LastExamination.TestRobot
	local early = false
	while done < many do
		early = early or (robot:GetAttribute("State") == "playing" and string.find(robot:GetAttribute("Doing") or "", "^Chapter 2") ~= nil)
		task.wait(0.1)
	end
	if many == 1 and not broken then -- what somebody does who watches from outside: first the report, then the pictures, then to play by hand
		local function wish(ok, what)
			if not ok then
				wrong += 1
				print("FAIL after the report: " .. what)
			end
		end
		wish(early, "nobody could see that it was playing chapter two")
		wish(string.find(robot:GetAttribute("Report") or "", "^THE LAST EXAMINATION") ~= nil, "there is no report")
		local function ask(name)
			robot:SetAttribute("Show", name)
			for _ = 1, 400 do
				if robot:GetAttribute("State") == name then
					return robot:GetAttribute("Look")
				end
				task.wait(0.05)
			end
			wish(false, "it does not show " .. name)
			return nil
		end
		local looks, same = 0, {}
		for _, name in { "title", "autopsy", "ward", "bennett", "ruth", "family", "dark", "reception", "cold", "office", "evidence", "laboratory", "boiler", "archive", "yard", "home", "paper", "casebook", "talk" } do
			local look = ask(name) or ""
			wish(#look > 20 and not same[look] and not string.find(look, "no picture"), "it does not say what there is to see on " .. name .. ": " .. look)
			same[look] = true
			looks += 1
		end
		wish(ask("nonsense") == "there is no picture with this name", "it takes a wrong name for a picture")
		ask("report")
		ask("play")
		local M = all[1]
		local UI = M.require("Interface")
		wish(UI.title.Visible, "the title is not there when it goes away")
		for _, words in { "New shift", "Start a new shift" } do
			for _, b in UI.buttons do
				if b.text == words then
					task.spawn(b.press)
					task.wait(0.2)
					break
				end
			end
		end
		wish(#UI.buttons > 2 and UI.panelOpen, "nobody can begin a shift by hand")
		print(looks .. " pictures shown when asked, and then it goes away")
	end
	print(string.format("finished after %.1f real seconds, wrong %d", os.clock() - t, wrong))
	process.exit(if wrong > 0 then 1 else 0)
end)
task.delay(if rate then 1700 else 165, function()
	print("TOO SLOW")
	process.exit(1)
end)
