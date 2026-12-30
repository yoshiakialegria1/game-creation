local process, fs, serde, task, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/task"), require("@lune/roblox")
local M = require("./mock") M.start()
local hide = { Ruth = 1, WardK = 1, Daniel = 1, flat = 1, gurFlat = 1, Hand = 1 }
local t0 = os.clock()
for _, a in process.args do local n = string.match(a, "^hide=(%w+)$") if n then hide[n] = 1 end end
while not (M.E.peopleReady and M.E.dressed and M.E.vaneReady) do task.wait() end
for n in M.E.things do M.E.show(n, not hide[n]) end M.E.applyShown()
local args = process.args
for _, a in args do
	if a == "lids" then for _, n in { "Ward", "Bennett" } do for _, l in M.E.things[n].lids or {} do l.Transparency = 0 end end end
	local x, z, ry = string.match(a, "^ruth=([-%d.]+),([-%d.]+),([-%d.]+)$")
	if x then hide.Ruth = nil M.E.place("Ruth", tonumber(x), 0, tonumber(z), tonumber(ry), 0.07, 0.03) M.E.show("Ruth", true) M.E.applyShown() end
	x, z, ry = string.match(a, "^daniel=([-%d.]+),([-%d.]+),([-%d.]+)$")
	if x then hide.Daniel = nil M.E.place("Daniel", tonumber(x), 0, tonumber(z), tonumber(ry)) M.E.show("Daniel", true) M.E.applyShown() end
end
for _, n in { "Ward", "Bennett" } do local t = M.E.things[n] local c = t.inst:GetPivot().Position print(n, c.X / 3, c.Y / 3, c.Z / 3, t.lids and #t.lids, t.lids and t.lids[1].CFrame.Position / 3, t.lids and t.lids[1].Size / 3) end
-- the others: mate=role,x,z,yaw,move,flags(l=light q=crouch h=held)
local Net, Family = M.require("Net"), M.require("Family")
local mem, fl = {}, table.find(args, "from2") and "2" or ""
for _, r in { "father", "daughter", "son" } do M.require("Body").prepare(M.T.ROLES[r].body) end
for i, a in args do
	local role, x, z, yaw, move, flags = string.match(a, "^mate=(%w+),([-%d.]+),([-%d.]+),([-%d.]+),([-%d.]+),?(%w*)$")
	if role then
		table.insert(mem, { id = 100 + i, name = role, role = role }) Net.party, Net.on, Net.me = { id = 1, host = 1, members = mem }, true, 1
		local P = M.E.P local keep = { P.x, P.z, P.yaw, P.move, P.light, P.quiet, P.hide }
		P.x, P.z, P.yaw, P.move, P.light, P.quiet = tonumber(x), tonumber(z), tonumber(yaw), tonumber(move), string.find(flags, "l") ~= nil, string.find(flags, "q") ~= nil P.hide = if string.find(flags, "h") then { id = "held", held = 20 } else nil
		local C = M.E.CFG local cj, cb = C.jacket, C.beam C.jacket, C.beam = tonumber(string.match(flags, "j(%d)")) or 1, tonumber(string.match(flags, "b(%d)")) or 1 Family.read(100 + i, Family.pack({ torch = string.find(flags, "l") ~= nil, chain = string.find(flags, "k") ~= nil, door = string.find(flags, "p") and (function() local best, far for id, d in M.E.doors do local l = (d.x - P.x) ^ 2 + (d.z - P.z) ^ 2 if not far or l < far then best, far = id, l end end return best end)() or nil })) C.jacket, C.beam = cj, cb local m = Family.mates[100 + i]
		P.x, P.z, P.yaw, P.move, P.light, P.quiet, P.hide = table.unpack(keep, 1, 7)
		Family.draw(1 / 30, false) for _, q in m.body.parts do if q.part.Name == "suit" or q.part.Name == "scrub" then m.first = m.first or M.ex(q.part).TextureContent end end for _ = 1, 40 do local v = tonumber(move) m.x -= math.sin(m.ty) * -v * 1.9 / 30 m.z -= math.cos(m.ty) * -v * 1.9 / 30 Family.draw(1 / 30, false) end m.at = os.clock() + 100
	end
end
if #mem > 0 and table.find(args, "wait") then local t1 = os.clock() while os.clock() - t1 < 25 do local busy = 0 for _, m in Family.mates do if (m.jacket or 1) > 1 then for _, q in m.body.parts do if (q.part.Name == "suit" or q.part.Name == "scrub") and M.ex(q.part).TextureContent == m.first then busy = 1 end end end end if busy == 0 then break end task.wait(0.2) end print("dyed after", os.clock() - t1) end
local px, pz, py = 0, 0, 0
for _, a in args do local x, z, y = string.match(a, "^me=([-%d.]+),([-%d.]+),([-%d.]+)$") if x then local P = M.E.P P.x, P.z, P.yaw, P.light = tonumber(x), tonumber(z), tonumber(y), true Family.wear("son") local e = 1.57 M.env.workspace.CurrentCamera.CFrame = M.env.CFrame.new(P.x * 3, e * 3, P.z * 3) * M.env.CFrame.Angles(0, P.yaw, 0) Family.hand(true, 0.5) Family.hand(true, 0.5) end end
for _, a in args do local x, z = string.match(a, "^prints=([-%d.]+),([-%d.]+)$") if x then for i = 0, 7 do M.E.footprint(tonumber(x) + i * 0.33, tonumber(z), 1.57, i % 2 * 2 - 1) end end end
print("ready", os.clock() - t0) for _, w in M.warns do print("WARN", w) end for _, w in M.errors do print("ERR", w) end
local P, D, L, MM, texs, seen, ml = {}, {}, {}, {}, {}, {}, {}
local ws = M.place:GetService("Workspace")
local function r4(v) return math.round(v * 1e4) / 1e4 end
local function cfs(c) local o = { c:GetComponents() } for i, v in o do o[i] = r4(v) end return o end
local function walk(i)
	for _, d in i:GetChildren() do
		if not (i.Name == "Moving" and hide[d.Name]) then
			if d:IsA("BasePart") then
				local dec, w = d:FindFirstChildOfClass("Decal"), M.wrap(d)
				local s, c = d.Size, cfs(if (d.ClassName == "MeshPart" or d.Name == "lid") and d.Parent:IsA("Model") then d.Parent.WorldPivot * d.CFrame else d.CFrame)
				if dec then
					local cc = M.ex(M.wrap(dec)).ColorMapContent or M.ex(M.wrap(dec)).TextureContent
					table.insert(D, { dec.Name, s.X, s.Y, s.Z, c, { dec.Color3.R, dec.Color3.G, dec.Color3.B }, dec.Transparency, dec.Face.Name, cc ~= nil })
				elseif M.ex(w).mesh then
					local e, x = M.ex(w).mesh, M.ex(w)
					if not e then continue end
					local id = seen[e]
					if not id then
						local A, N, U, C = {}, {}, {}, {}
						for k, f in e.faces do for q = 1, 3 do local v, n = e.v[f[q]], e.v[e.attr.Normal[k][q]]
							for _, z in { v.X, v.Y, v.Z } do table.insert(A, r4(z)) end for _, z in { n.X, n.Y, n.Z } do table.insert(N, math.round(z * 100) / 100) end
							if e.attr.UV then local u = e.v[e.attr.UV[k][q]] table.insert(U, r4(u.X)) table.insert(U, r4(u.Y)) end table.insert(C, if e.attr.Color then r4(e.v[e.attr.Color[k][q]].R) else 1) end end
						local t if x.TextureContent then t = table.find(texs, x.TextureContent) if not t then table.insert(texs, x.TextureContent) t = #texs fs.writeFile(((process.env.DUMP or "dump") .. "/t") .. t .. ".raw", buffer.tostring(x.TextureContent.data)) end end
						table.insert(ml, { P = A, N = N, U = U, C = C, tex = t, w = t and x.TextureContent.size.X, h = t and x.TextureContent.size.Y }) id = #ml seen[e] = id
					end
					table.insert(MM, { id, c, { d.Color.R, d.Color.G, d.Color.B }, d.Transparency })
				elseif d.Transparency < 0.95 and d.ClassName ~= "MeshPart" then
					local t = d:FindFirstChildOfClass("SurfaceGui") local tx = t and t:FindFirstChildOfClass("TextLabel")
					table.insert(P, { if d:FindFirstChildOfClass("SpecialMesh") then "b" elseif d.ClassName == "WedgePart" then "w" elseif d.Shape == roblox.Enum.PartType.Cylinder then "c" elseif d.Shape == roblox.Enum.PartType.Ball then "b" else "p", s.X, s.Y, s.Z, c, { d.Color.R, d.Color.G, d.Color.B }, d.Material.Name, d.Transparency, if tx then { tx.Text, tx.TextColor3.R, tx.TextColor3.G, tx.TextColor3.B, tx.TextXAlignment.Name } else false })
				end
				local l = d:FindFirstChildOfClass("PointLight") or d:FindFirstChildOfClass("SpotLight")
				if l then table.insert(L, { l.ClassName, d.CFrame.Position.X, d.CFrame.Position.Y, d.CFrame.Position.Z, d.Parent.Name }) end
			end
			walk(d)
		end
	end
end
local cnt = {} for _, d in ws.Morgue:GetDescendants() do if d.ClassName == "MeshPart" then cnt[d.Parent.Name] = (cnt[d.Parent.Name] or 0) + (if M.ex(M.wrap(d)).mesh then 1 else 1000) end end
print(serde.encode("json", cnt))
if M.E.things.Ruth.legs then M.E.things.Ruth.inst.WorldPivot = M.env.CFrame.identity end
walk(ws.Morgue)
for _, d in ws:GetChildren() do if d:IsA("Model") and d.Name ~= "Morgue" then print("extra", d.Name, #d:GetChildren()) end end
do local f = M.M or nil for _, d in ws:GetChildren() do if d.Name == "Footprint" then local s2, c = d.Size, cfs(d.CFrame) table.insert(P, { if d.Shape == roblox.Enum.PartType.Cylinder then "c" else "p", s2.X, s2.Y, s2.Z, c, { d.Color.R, d.Color.G, d.Color.B }, d.Material.Name, 0 }) end end end
if table.find(args, "hand") then for _, d in ws:GetChildren() do if d:IsA("Model") and d.Name == "Theo" then walk(d) end end local c = ws.CurrentCamera.CFrame print("cam", c.Position.X / 3, c.Position.Y / 3, c.Position.Z / 3, c.LookVector) end
for _, m in Family.mates do local f = m.body.model for _, q in m.body.parts do if q.part.Parent == nil then q.part.Parent = f end end walk(f) end
fs.writeFile((process.env.PARTS or "parts2.json"), serde.encode("json", { p = P, d = D, l = L, m = MM, ml = ml })) print("parts", #P, "decals", #D, "meshes", #MM, #ml)
process.exit(0)
