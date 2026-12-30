-- Families of up to three. This script keeps the list of who is playing with whom, and passes messages between
-- the players of one family and nobody else. The story itself runs on the players' own screens.
local Players = game:GetService("Players")
local MAX = 3
local ROLES = { "father", "daughter", "son" }
local root = game:GetService("ReplicatedStorage"):WaitForChild("LastExamination")
local slow, fast = root:WaitForChild("Coop"), root:WaitForChild("CoopFast")

local parties, partyOf, here = {}, {}, {}
local nextId = 1

local function info(p)
	local members = {}
	for _, m in p.members do
		table.insert(members, { id = m.player.UserId, name = m.player.DisplayName, role = m.role })
	end
	return { id = p.id, host = p.host.UserId, started = p.started, members = members }
end
local function tell(p)
	local t = info(p)
	for _, m in p.members do
		slow:FireClient(m.player, "party", t)
	end
end
local function listing()
	local out = {}
	for _, p in parties do
		if #p.members < MAX then
			table.insert(out, { id = p.id, name = p.host.DisplayName, count = #p.members, started = p.started })
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end
local function tellAll() -- the players who are still choosing
	local l = listing()
	for player in here do
		if not partyOf[player] then
			slow:FireClient(player, "list", l)
		end
	end
end
local function freeRole(p, wanted, player)
	local taken = {}
	for _, m in p.members do
		if m.player ~= player then
			taken[m.role] = true
		end
	end
	if table.find(ROLES, wanted) and not taken[wanted] then
		return wanted
	end
	for _, r in ROLES do
		if not taken[r] then
			return r
		end
	end
	return nil
end
local function leave(player)
	local p = partyOf[player]
	partyOf[player] = nil
	if not p then
		return
	end
	for i, m in p.members do
		if m.player == player then
			table.remove(p.members, i)
			break
		end
	end
	if #p.members == 0 then
		parties[p.id] = nil
	else
		if p.host == player then -- the next one keeps the shift going
			p.host = p.members[1].player
		end
		tell(p)
	end
	tellAll()
end

-- nobody may flood the others. Positions are counted apart from the story, so that they can never crowd it out
local spent = {}
local function allowed(player, kind, limit)
	local now = os.clock()
	local s = spent[player]
	if not s or now - s.at > 1 then
		s = { at = now, story = 0, moves = 0 }
		spent[player] = s
	end
	s[kind] += 1
	return s[kind] <= limit
end

slow.OnServerEvent:Connect(function(player, what, a, b, c)
	if type(what) ~= "string" or not allowed(player, "story", 120) then
		return
	end
	local p = partyOf[player]
	if what == "hello" then
		here[player] = true
		slow:FireClient(player, "list", listing())
	elseif what == "open" and not p then
		p = { id = nextId, host = player, started = false, members = {} }
		nextId += 1
		parties[p.id], partyOf[player] = p, p
		table.insert(p.members, { player = player, role = freeRole(p, a, player) })
		tell(p)
		tellAll()
	elseif what == "join" and not p then
		p = if type(a) == "number" then parties[a] else nil
		if p and #p.members < MAX then
			partyOf[player] = p
			table.insert(p.members, { player = player, role = freeRole(p, nil, player) })
			tell(p)
			tellAll()
		else
			slow:FireClient(player, "list", listing())
		end
	elseif what == "role" and p then
		if freeRole(p, a, player) == a then
			for _, m in p.members do
				if m.player == player then
					m.role = a
				end
			end
			tell(p)
		end
	elseif what == "begin" and p and p.host == player and not p.started then
		p.started = true
		tell(p)
		tellAll()
	elseif what == "leave" and p then
		leave(player)
		slow:FireClient(player, "list", listing())
	elseif what == "msg" and p and type(a) == "number" and type(b) == "string" and #b < 24 and type(c) == "string" and #c < 60000 then
		for _, m in p.members do
			if m.player ~= player and (a == 0 or m.player.UserId == a) then
				slow:FireClient(m.player, "msg", player.UserId, b, c)
			end
		end
	end
end)
fast.OnServerEvent:Connect(function(player, data)
	local p = partyOf[player]
	if not p or typeof(data) ~= "buffer" or buffer.len(data) > 64 or not allowed(player, "moves", 40) then
		return
	end
	for _, m in p.members do
		if m.player ~= player then
			fast:FireClient(m.player, player.UserId, data)
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	leave(player)
	here[player], spent[player] = nil, nil
end)
