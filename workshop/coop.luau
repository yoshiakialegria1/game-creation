-- several pretend players and the real server script. lune run coop.luau <scenario>
local process, task, serde, fs, luau, roblox = require("@lune/process"), require("@lune/task"), require("@lune/serde"), require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local make = require("./mockmake")
local strict = require("./strict")
local C = { bots = {}, errors = {}, sent = {}, bytes = 0, players = {} }
local lag = 2
C.now = 0 C.drops = 0
task.spawn(function() while true do C.now += 1 / 60 task.wait() end end)
local bufcopy = function(b) local o = buffer.create(buffer.len(b)) buffer.copy(o, 0, b) return o end
local function clone(v) if type(v) == "table" then local o = {} for k, x in v do o[k] = clone(x) end return o elseif type(v) == "buffer" then return bufcopy(v) end return v end
local function later(f) task.spawn(function() for _ = 1, lag do task.wait() end local ok, e = xpcall(f, function(m) return tostring(m) .. debug.traceback() end) if not ok then table.insert(C.errors, e) end end) end
-- ---------- the server ----------
local function signal() local s = { list = {} } function s:Connect(f) table.insert(s.list, f) end function s:Fire(...) for _, f in s.list do f(...) end end return s end
local function remote(name) local r = { OnServerEvent = signal(), name = name } function r:FireClient(player, ...) local a = table.pack(...) for i = 1, a.n do table.insert(C.errors, strict(a[i], "FireClient " .. i)) a[i] = clone(a[i]) end if player.bot then later(function() player.bot.remotes[name].OnClientEvent:Fire(table.unpack(a, 1, a.n)) end) end end return r end
local server = { Coop = remote("Coop"), CoopFast = remote("CoopFast") }
local removing = signal()
do
	local root = { WaitForChild = function(_, n) return server[n] end }
	local env = setmetatable({ game = { GetService = function(_, n) return if n == "Players" then { PlayerRemoving = removing } else { WaitForChild = function() return root end } end }, typeof = typeof }, { __index = function(_, k) local v = ({ table = table, type = type, os = { clock = function() C.asked = (C.asked or 0) + 1 return if process.env.REAL then os.clock() else C.now end }, buffer = buffer, pairs = pairs })[k] if v == nil then error("server global " .. k) end return v end })
	local place = roblox.deserializePlace(fs.readFile("out/TheLastExamination.rbxl"))
	luau.load(luau.compile(place:GetService("ServerScriptService").Coop.Source), { debugName = "Coop", environment = env, injectGlobals = false })()
end
-- ---------- a player ----------
function C.join(id, name)
	local player = { UserId = id, DisplayName = name }
	local bot = { player = player, remotes = {} }
	player.bot = bot
	local M = make(function(M, wrap, extra, RS)
		M.noImages = true
		M.services.Players.LocalPlayer = setmetatable({ UserId = id, DisplayName = name }, { __index = function(_, k) if k == "WaitForChild" then return function() return wrap(M.gui) end end end })
		for _, n in { "Coop", "CoopFast" } do
			local ev = M.signal() bot.remotes[n] = { OnClientEvent = ev }
			local x = extra[wrap(RS.LastExamination[n])]
			x.OnClientEvent = ev
			x.FireServer = function(_, ...) local a = table.pack(...) for i = 1, a.n do table.insert(C.errors, strict(a[i], "FireServer " .. i)) a[i] = clone(a[i]) end
				if n == "CoopFast" then local t = math.floor(if process.env.REAL then os.clock() else C.now) bot.rate = bot.rate or {} bot.total = (bot.total or 0) + 1 bot.rate[t] = (bot.rate[t] or 0) + 1 C.peak = math.max(C.peak or 0, bot.rate[t]) end
	if n == "Coop" then C.sent[tostring(a[1]) .. ":" .. tostring(a[3] or "")] = (C.sent[tostring(a[1]) .. ":" .. tostring(a[3] or "")] or 0) + 1 C.bytes += #(if type(a[4]) == "string" then a[4] else "") end
				later(function() if not bot.gone then server[n].OnServerEvent:Fire(player, table.unpack(a, 1, a.n)) end end) end
		end
	end)
	M.start()
	M.E.CFG.fast, M.E.CFG.story = true, true
	bot.M, bot.E, bot.Story, bot.UI, bot.T, bot.L, bot.name = M, M.E, M.Story, M.UI, M.T, M.L, name
	bot.Net, bot.Family = nil, nil
	function bot.S() return M.Story.state() end
	function bot.inside() return M.Story.started and not M.Story.waiting end -- past the car park
	function bot.fail(m) print("FAIL", name, m, bot.S().step) for _, b in C.bots do for _, e in b.M.errors do print("ERR", b.name, e) end end for _, e in C.errors do print("ERR", e) end process.exit(1) end
	task.spawn(function() while not bot.gone do local ok, e = pcall(M.step, 1 / 60) if not ok then bot.fail("frame: " .. tostring(e)) end task.wait() end end)
	function bot.go(f) task.spawn(function() local ok, e = xpcall(f, function(m) return tostring(m) .. debug.traceback() end) if not ok then table.insert(M.errors, e) end end) task.wait() end
	function bot.press(text, n) local c = 0
		for _ = 1, 100 do c = 0 for _, b in bot.UI.buttons do if b.text == text then c += 1 if c == (n or 1) then if b.off then bot.fail("button is off: " .. text) end bot.go(b.press) return end end end task.wait() end
		local l = {} for _, b in bot.UI.buttons do table.insert(l, b.text) end bot.fail("no button " .. text .. " in " .. table.concat(l, " | ")) end
	function bot.has(text) for _, b in bot.UI.buttons do if b.text == text then return b end end return nil end
	function bot.idle() local calm = 0 for _ = 1, 4000 do if #M.errors > 0 then bot.fail("error") end if bot.UI.talking then calm = 0 if #bot.UI.buttons > 0 then bot.UI.choose(2) else bot.UI.next() end elseif bot.Story.busy or bot.UI.card.Visible then calm = 0 else calm += 1 if calm > 12 then return end end task.wait() end bot.fail("stuck") end
	function bot.find(id) for _, h in bot.E.hots do if h.id == id then return h end end end
	function bot.stand(id) local h = bot.find(id) bot.E.P.x, bot.E.P.z, bot.E.P.room = (h.min[1] + h.max[1]) / 2, (h.min[3] + h.max[3]) / 2, h.room return h end
	function bot.use(id) local h = bot.stand(id) local l = h.label() if not l then bot.fail("not active: " .. id) end bot.go(h.act) task.wait(0.02) return l end
	function bot.is(s) for _ = 1, 400 do if bot.S().step == s then return end task.wait() end bot.fail("expected " .. s) end
	table.insert(C.bots, bot) table.insert(C.players, player)
	return bot
end
-- one player lives through November 1958, alone
function C.past(b)
	local X = b.Story.X
	local function stage(k) for _ = 1, 2400 do if X.past and X.past.stage == k and not b.Story.busy then break end if b.UI.talking then if #b.UI.buttons > 0 then b.UI.choose(1) else b.UI.next() end end task.wait() end if not (X.past and X.past.stage == k) then b.fail("in 1958, expected " .. k .. " not " .. tostring(X.past and X.past.stage)) end b.idle() end
	stage("sit") for _, s in { { "vane", "water" }, { "tap", "bring" }, { "vane", "desk" }, { "desk58", "phone" }, { "phone58", "book" }, { "book58", "pad" }, { "pad58", "ledger" }, { "led58", "duct" }, { "duct58", "out" } } do b.use(s[1]) stage(s[2]) end
	b.E.P.x, b.E.P.z, b.E.P.room = 0, 0, "C" stage("cold") b.E.P.x, b.E.P.z, b.E.P.room = 4.7, -4, "K"
	for _ = 1, 2400 do if not X.past then break end if b.UI.talking then b.UI.next() end task.wait() end if X.past then b.fail("still in 1958") end b.idle()
end
function C.pastAll(list) local left = #list for _, b in list do task.spawn(function() local ok, e = xpcall(C.past, function(m) return tostring(m) .. debug.traceback() end, b) if not ok then table.insert(C.errors, e) b.fail("1958") end left -= 1 end) end C.wait(function() return left == 0 end, "everybody back from 1958", 9000) end
function C.open(b) local code = tostring(b.Story.X.code()) for i = 1, 4 do for _ = 1, tonumber(string.sub(code, i, i)) :: number do b.go(b.UI.buttons[i].press) task.wait() end end b.press("Try the handle") end
function C.drop(bot) bot.gone = true table.remove(C.bots, table.find(C.bots, bot)) removing:Fire(bot.player) end
function C.all(s) for _, b in C.bots do b.is(s) end end
function C.settle() for _, b in C.bots do b.idle() end for _ = 1, 30 do task.wait() end for _, b in C.bots do b.idle() end end
function C.wait(f, what, n) for _ = 1, n or 600 do if f() then return end task.wait() end C.bots[1].fail("waited for " .. what) end
function C.errs() local n = #C.errors for _, b in C.bots do n += #b.M.errors end for _, b in C.bots do for _, e in b.M.errors do print("ERR", b.name, e) end end for _, e in C.errors do print("ERR", e) end return n end
-- what everybody should agree on
function C.same()
	local function flat(S) local o = { step = S.step, good = S.good, asked = S.asked, ent = S.ent, power = table.concat(S.power, ","), torch = S.torch }
		for _, k in { "ev", "docs", "order" } do local l = table.clone(S[k]) table.sort(l) o[k] = table.concat(l, ",") end
		for _, k in { "photos", "picked", "f" } do local l = {} for a, v in S[k] do if not (k == "f" and table.find({ "mir", "glass", "camK", "win", "tip", "hid", "hunted", "b1", "b2", "b3", "b4", "leant", "nEv", "nTag", "nFree", "nHeld" }, a)) then table.insert(l, a .. "=" .. (if type(v) == "number" then string.format("%.2f", v) else tostring(v))) end end table.sort(l) o[k] = table.concat(l, ",") end
		return o end
	for _ = 1, 30 do task.wait() end
	local a, bad = flat(C.bots[1].S()), {}
	for i = 2, #C.bots do local b = flat(C.bots[i].S()) for k, v in a do if b[k] ~= v then table.insert(bad, C.bots[i].name .. "." .. k .. ": " .. tostring(v) .. " / " .. tostring(b[k])) end end end
	return bad
end
return C
