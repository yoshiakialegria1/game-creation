-- Keeps one saved shift per player. In Studio this needs the place to be published and
-- Game Settings > Security > "Enable Studio Access to API Services" to be on. Without that the
-- game still plays, and the save lasts until you stop the test.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:WaitForChild("LastExamination"):WaitForChild("SaveGame")
local ok, store = pcall(function()
	return DataStoreService:GetDataStore("TheLastExamination1")
end)
if not ok then
	store = nil
end

local held, waiting, lastWrite = {}, {}, {}
local function write(id)
	if not waiting[id] then
		return
	end
	waiting[id] = nil
	lastWrite[id] = os.clock()
	if store then
		pcall(function()
			store:SetAsync("p" .. id, held[id])
		end)
	end
end

remote.OnServerInvoke = function(player, what, text)
	local id = player.UserId
	if what == "load" then
		if held[id] == nil and store then
			local good, value = pcall(function()
				return store:GetAsync("p" .. id)
			end)
			held[id] = if good and type(value) == "string" then value else ""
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
	write(player.UserId)
	held[player.UserId], lastWrite[player.UserId] = nil, nil
end)
game:BindToClose(function()
	for id in waiting do
		write(id)
	end
end)
