-- Keeps one saved shift per player. In the published game this works by itself. In Studio the place has to be published,
-- and File > Experience Settings > Security > "Enable Studio Access to API Services" has to be on. Without that the
-- game still plays, and the save lasts until you stop the test.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local studio = game:GetService("RunService"):IsStudio()

local remote = ReplicatedStorage:WaitForChild("LastExamination"):WaitForChild("SaveGame")
local ok, store = pcall(function()
	return DataStoreService:GetDataStore("TheLastExamination1")
end)
if not ok then
	store = nil
end
local TRIES = if studio then 1 else 4 -- Roblox's storage can fail for a moment

local held, waiting, lastWrite = {}, {}, {}
local known = {} -- whose old save could be opened. For the others nothing is written, it would replace a save that is still there
local writing, busy = {}, 0

local function read(id) -- "" for somebody new, nil if Roblox does not answer
	for try = 1, TRIES do
		local good, value = pcall(function()
			return store:GetAsync("p" .. id)
		end)
		if good then
			return if type(value) == "string" then value else ""
		elseif try < TRIES then
			task.wait(2 ^ (try - 1) + math.random())
		end
	end
	return nil
end
local function write(id) -- true if nothing is left to do
	if not waiting[id] or not known[id] then
		return true
	elseif writing[id] then
		return false
	end
	waiting[id], writing[id] = nil, true
	lastWrite[id] = os.clock()
	local good = pcall(function()
		store:SetAsync("p" .. id, held[id], { id })
	end)
	writing[id] = nil
	if not good then
		waiting[id] = true -- it goes with the next one, or when they leave
	end
	return not waiting[id]
end
local function finish(id) -- the last chance to write it
	busy += 1
	for try = 1, TRIES do
		while writing[id] do
			task.wait()
		end
		if write(id) then
			break
		end
		task.wait(try)
	end
	busy -= 1
end

remote.OnServerInvoke = function(player, what, text)
	local id = player.UserId
	if what == "load" then
		if held[id] == nil and store then
			local old = read(id)
			if player.Parent ~= Players then -- they have left in the meantime
				return ""
			elseif old == nil then
				return if studio then "" else false
			end
			held[id], known[id] = old, true
		end
		return held[id] or ""
	elseif what == "save" and type(text) == "string" and #text < 60000 then
		held[id], waiting[id] = text, true
		if os.clock() - (lastWrite[id] or -100) > 7 then
			write(id)
		end
	end
	return true
end
Players.PlayerRemoving:Connect(function(player)
	local id = player.UserId
	finish(id)
	local now = Players:GetPlayerByUserId(id) -- while they leave, they still count as here
	if now == nil or now == player then -- not if they are back already
		held[id], waiting[id], lastWrite[id], known[id] = nil, nil, nil, nil
	end
end)
game:BindToClose(function() -- Roblox waits for this, up to 30 seconds, before it stops the server
	for id in waiting do
		task.spawn(finish, id)
	end
	repeat
		task.wait()
	until busy == 0
end)
