-- Lets the test robots of several players wait for each other, and tells them what went wrong on the server.
-- Only the test copy has it, and outside Studio it does nothing.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")

local heard = {}
LogService.MessageOut:Connect(function(text, kind)
	if (kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning) and #heard < 40 and not table.find(heard, text) then
		table.insert(heard, text)
	end
end)

local waiting, group, names = {}, nil, {}
local first, last = nil, 0
local function ready(player) -- who plays together: everybody whose game has finished loading, three at most
	table.insert(waiting, player)
	first, last = first or os.clock(), os.clock()
	while not group do
		local here = #Players:GetPlayers()
		local full = #waiting >= math.min(3, here)
		if (#waiting > 1 and full and os.clock() - last > 8) or os.clock() - first > (if here > 1 then 300 else 45) then
			group = {}
			table.sort(waiting, function(a, b) -- Player1 has the number -1, Player2 has -2
				return a.UserId > b.UserId
			end)
			for i = 1, math.min(3, #waiting) do
				group[i], names[i] = waiting[i], waiting[i].DisplayName
			end
		else
			task.wait(0.25)
		end
	end
	return names, table.find(group, player)
end

local meetings, out = {}, {}
local function meet(player, key, data) -- goes on when everybody is there, and gives each of them what all of them said
	local m = meetings[key]
	if not m then
		m = { said = {}, n = 0 }
		meetings[key] = m
	end
	m.said[table.find(group, player)] = data
	m.n += 1
	local t = os.clock()
	while m.n < #group do
		for i, name in names do
			if m.said[i] == nil and (out[i] or not group[i].Parent or os.clock() - t > 150) then
				return nil, name
			end
		end
		task.wait()
	end
	return m.said
end

local remote = Instance.new("RemoteFunction")
remote.Name = "TestRobot"
remote.OnServerInvoke = function(player, what, ...)
	if what == "ready" then
		return ready(player)
	elseif what == "meet" and group then
		return meet(player, ...)
	elseif what == "out" and group then
		out[table.find(group, player)] = true
		return nil
	end
	return heard
end
remote.Parent = game:GetService("ReplicatedStorage")
