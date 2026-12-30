-- Playing together: the party you are in, and messages between its players. Knows nothing about the story.
-- The server only keeps the list of parties and passes messages on (see ServerScriptService > Coop).
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local root = game:GetService("ReplicatedStorage"):WaitForChild("LastExamination")
local Net = {
	MAX = 3,
	me = Players.LocalPlayer.UserId,
	party = nil, -- { id, host, started, members = { { id, name, role } } }
	list = {}, -- open parties: { { id, name, count, started } }
	on = false, -- in a party whose shift has begun, and playing it
}
local slow, fast
function Net.onParty() end
function Net.onList() end
function Net.onMessage() end
function Net.onFast() end

function Net.start()
	if slow then
		return true
	end
	slow, fast = root:FindFirstChild("Coop"), root:FindFirstChild("CoopFast")
	if not (slow and fast) then
		slow = nil
		return false
	end
	slow.OnClientEvent:Connect(function(what, a, b, c)
		if what == "party" then
			Net.party = a
			Net.onParty(a)
		elseif what == "list" then
			Net.list = a
			Net.onList(a)
		elseif what == "msg" then
			local ok, data = pcall(HttpService.JSONDecode, HttpService, c)
			if ok and type(data) == "table" then
				Net.onMessage(a, b, data)
			end
		end
	end)
	fast.OnClientEvent:Connect(function(from, data)
		Net.onFast(from, data)
	end)
	slow:FireServer("hello")
	return true
end
function Net.isHost()
	return Net.party ~= nil and Net.party.host == Net.me
end
function Net.member(id)
	for _, m in if Net.party then Net.party.members else {} do
		if m.id == id then
			return m
		end
	end
	return nil
end
function Net.role(id)
	local m = Net.member(id or Net.me)
	return m and m.role
end
function Net.open(role)
	slow:FireServer("open", role)
end
function Net.join(id)
	slow:FireServer("join", id)
end
function Net.pick(role)
	slow:FireServer("role", role)
end
function Net.begin()
	slow:FireServer("begin")
end
function Net.leave()
	Net.on = false
	if slow and Net.party then
		Net.party = nil
		slow:FireServer("leave")
	end
end
-- to everybody else in the party, or to one of them
function Net.send(kind, data, to)
	if slow and Net.party then
		slow:FireServer("msg", to or 0, kind, HttpService:JSONEncode(data))
	end
end
function Net.quick(data)
	if fast and Net.party then
		fast:FireServer(data)
	end
end
return Net
