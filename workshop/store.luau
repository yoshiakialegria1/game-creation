-- the real save script against a pretend storage that fails now and then. lune run store.luau [another save script]
-- One second of the game is a fiftieth of a second here
local process, task, fs, luau, roblox = require("@lune/process"), require("@lune/task"), require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local FAST = 50
local source = if process.args[1] then fs.readFile(process.args[1]) else roblox.deserializePlace(fs.readFile("out/TheLastExamination.rbxl")):GetService("ServerScriptService").Save.Source
local wrong, told = 0, 0
local function check(name, good, more)
	told += 1
	if not good then
		wrong += 1
	end
	print((if good then "ok    " else "WRONG ") .. name .. (if more ~= nil then ": " .. tostring(more) else ""))
end
local function sleep(s)
	task.wait(s / FAST)
end

local deferred = false -- Roblox can tell the script that somebody leaves before they are gone, or just after
local cloud -- what Roblox keeps, for all servers
local function newCloud()
	cloud = { data = {}, tags = {}, reads = 0, writes = 0, badReads = 0, badWrites = 0, slow = 0.1 }
	return cloud
end
local function server(how) -- one server with the script in it
	how = how or {}
	local sv = { here = {}, closing = nil, removing = {} }
	local Players = {}
	Players.PlayerRemoving = { Connect = function(_, f)
		table.insert(sv.removing, f)
	end }
	function Players.GetPlayerByUserId(_, id)
		return sv.here[id]
	end
	local remote = {}
	local store = {}
	function store.GetAsync(_, key)
		local c = cloud
		c.reads += 1
		sleep(c.slow)
		if how.noApi then
			error("403: StudioAccessToApisNotAllowed")
		elseif c.badReads > 0 then
			c.badReads -= 1
			error("502: API Services rejected request")
		end
		return c.data[key]
	end
	function store.SetAsync(_, key, value, ids)
		local c = cloud
		assert(type(value) == "string", "nothing to write")
		c.writes += 1
		sleep(c.slow)
		if c.badWrites > 0 then
			c.badWrites -= 1
			error("502: API Services rejected request")
		elseif sv.stopped then
			c.lost = true -- the server was gone before it arrived
			return
		end
		c.data[key], c.tags[key] = value, ids
	end
	local services = {
		Players = Players, RunService = { IsStudio = function()
			return how.studio == true
		end },
		DataStoreService = { GetDataStore = function()
			if how.unpublished then
				error("You must publish this place to the web to access DataStore.")
			end
			return store
		end },
		ReplicatedStorage = { WaitForChild = function()
			return { WaitForChild = function()
				return remote
			end }
		end },
	}
	local env = {
		game = { GetService = function(_, n)
			return services[n] or error("no service " .. n)
		end, BindToClose = function(_, f)
			sv.closing = f
		end },
		task = { wait = function(s)
			return task.wait((s or 0) / FAST)
		end, spawn = task.spawn }, os = { clock = function()
			return os.clock() * FAST
		end },
		pcall = pcall, type = type, error = error, math = math, tostring = tostring, print = print, table = table, string = string,
	}
	luau.load(luau.compile(source), { debugName = "Save", environment = env, injectGlobals = false })()
	function sv.join(id)
		local p = { UserId = id, Parent = Players }
		sv.here[id] = p
		function p.load()
			return remote.OnServerInvoke(p, "load")
		end
		function p.save(text)
			return remote.OnServerInvoke(p, "save", text)
		end
		function p.leave()
			if deferred then
				sv.here[id], p.Parent = nil, nil
			end
			for _, f in sv.removing do
				task.spawn(f, p)
			end
			sv.here[id], p.Parent = nil, nil
		end
		return p
	end
	function sv.close() -- as Roblox does it: everybody leaves, the script is asked, and then the server is gone
		for _, p in sv.here do
			p.leave()
		end
		local t, done = os.clock(), false
		task.spawn(function()
			sv.closing()
			done = true
		end)
		while not done and (os.clock() - t) * FAST < 30 do
			task.wait()
		end
		sv.stopped = true
		return (os.clock() - t) * FAST
	end
	return sv
end

local c, s, a, got, took
for _, order in { false, true } do
	deferred = order
	print(if order then "--- told just after they are gone" else "--- told just before they are gone")
	-- 1. somebody new
	c = newCloud()
	s = server()
	a = s.join(7)
	check("somebody new has no save", a.load() == "")
	a.save("one")
	check("the first save is written at once", c.data.p7 == "one", c.data.p7)
	check("it is marked with whose it is", c.tags.p7 and c.tags.p7[1] == 7)
	a.save("two")
	a.save("three")
	check("not written more often than every seven seconds", c.writes == 1, c.writes)
	a.leave()
	sleep(1)
	check("leaving writes the newest", c.data.p7 == "three", c.data.p7)
	a = server().join(7)
	check("it is there on another server", a.load() == "three")

	-- 2. Roblox fails for a moment while somebody joins
	c = newCloud()
	c.data.p7, c.badReads = "the old one", 3
	a = server().join(7)
	got = a.load()
	check("a save that arrives late is still found", got == "the old one", got)

	-- 3. Roblox does not answer at all
	c = newCloud()
	c.data.p7, c.badReads = "the old one", 99
	s = server()
	a = s.join(7)
	got = a.load()
	check("the player is told", got == false, got)
	a.save("a new shift")
	sleep(9)
	a.save("more of it")
	a.leave()
	sleep(8)
	check("the old save is not replaced", c.data.p7 == "the old one", c.data.p7)
	c.badReads = 0
	got = s.join(7).load()
	check("and it is back the next time", got == "the old one", got)

	-- 4. a write fails
	c = newCloud()
	s = server()
	a = s.join(7)
	a.load()
	c.badWrites = 1
	a.save("one")
	check("a write has failed", c.data.p7 == nil)
	sleep(8)
	a.save("two")
	check("the next one goes through", c.data.p7 == "two", c.data.p7)
	sleep(8)
	c.badWrites = 2
	a.save("three")
	a.leave()
	sleep(8)
	check("leaving tries again until it is written", c.data.p7 == "three", c.data.p7)

	-- 5. the last player leaves and the server stops
	c = newCloud()
	c.slow = 2
	s = server()
	a = s.join(7)
	a.load()
	a.save("one")
	a.save("two")
	took = s.close()
	check("the server waits for the last save", c.data.p7 == "two" and not c.lost, c.data.p7)
	check("but not for long", took < 30, string.format("%.1f s", took))

	-- 6. the server stops with a whole family inside, and Roblox fails twice
	c = newCloud()
	s = server()
	local family = {}
	for i = 1, 3 do
		family[i] = s.join(i)
		family[i].load()
		family[i].save("first " .. i)
		family[i].save("last " .. i)
	end
	c.badWrites = 2
	s.close()
	check("all three are written", c.data.p1 == "last 1" and c.data.p2 == "last 2" and c.data.p3 == "last 3", tostring(c.data.p1) .. ", " .. tostring(c.data.p2) .. ", " .. tostring(c.data.p3))

	-- 7. gone before the save has arrived, then played on another server, then back on the first one
	c = newCloud()
	c.data.p7, c.slow = "old", 1
	s = server()
	a = s.join(7)
	task.spawn(a.load)
	a.leave()
	sleep(3)
	local b = server().join(7)
	b.load()
	b.save("newer")
	b.leave()
	sleep(6)
	got = s.join(7).load()
	check("the newest is used, not an old copy", got == "newer", got)

	-- 8. left and straight back on the same server, while it is still being written
	c = newCloud()
	s = server()
	a = s.join(7)
	a.load()
	a.save("one")
	c.slow = 2
	a.save("two")
	a.leave()
	a = s.join(7)
	got = a.load()
	check("straight back: the newest is there", got == "two", got)
	sleep(5)
	a.save("three")
	a.leave()
	sleep(6)
	check("and the next save is written too", c.data.p7 == "three", c.data.p7)

	-- 9. a slow write, and a newer save in the meantime
	c = newCloud()
	s = server()
	a = s.join(7)
	a.load()
	c.slow = 12
	task.spawn(a.save, "one")
	sleep(8)
	c.slow = 0.1
	a.save("two")
	a.leave()
	sleep(8)
	check("the slow one does not replace the newer one", c.data.p7 == "two", c.data.p7)
end

-- 10. in Studio
for name, how in { ["not published"] = { studio = true, unpublished = true }, ["without access"] = { studio = true, noApi = true } } do
	c = newCloud()
	s = server(how)
	a = s.join(7)
	local t = os.clock()
	got = a.load()
	check("Studio, " .. name .. ": starts at once, without a message", got == "" and (os.clock() - t) * FAST < 1, got)
	a.save("one")
	check("Studio, " .. name .. ": the save lasts until the test stops", a.load() == "one")
	took = s.close()
	check("Studio, " .. name .. ": stopping does not wait", took < 1 and c.writes == 0, string.format("%.1f s", took))
end
-- 11. what the player sees if Roblox did not answer
if not process.args[1] then
	local G = require("./mockmake")(function(M)
		M.noImages, M.late = true, true
	end)
	G.start()
	check("the message is on the screen", G.UI.panelOpen and G.UI.panelTitle == "No answer from Roblox", G.UI.panelTitle)
	G.UI.closePanel()
	check("closing it leads to the title", G.UI.title.Visible and not G.UI.panelOpen)
	local names = {}
	for _, o in G.UI.buttons do
		table.insert(names, o.text)
	end
	check("where a new shift can be started", table.find(names, "New shift") ~= nil, table.concat(names, ", "))
	check("no errors", #G.errors == 0, G.errors[1])
end
print(told .. " checks, wrong " .. wrong)
process.exit(if wrong > 0 then 1 else 0)
