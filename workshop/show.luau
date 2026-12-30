local process, fs, serde, task = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/task")
local M = require("./mock") M.start()
local t0 = os.clock()
while not M.E.peopleReady do task.wait() end
print("built in", os.clock() - t0) for _, w in M.warns do print("WARN", w) end for _, w in M.errors do print("ERR", w) end
local out, texs = {}, {}
local function b64(b) return b end
for _, name in { "Ward", "Bennett", "Daniel", "Ruth", "Hand" } do
	local list = {}
	for _, p in M.E.things[name].inst:GetChildren() do if M.ex(p).mesh then
		local e, x = M.ex(p).mesh, M.ex(p) local P, N, U, C = {}, {}, {}, {}
		for i, f in e.faces do for k = 1, 3 do
			local v = e.v[f[k]] table.insert(P, v.X) table.insert(P, v.Y) table.insert(P, v.Z)
			local n = e.v[e.attr.Normal[i][k]] table.insert(N, n.X) table.insert(N, n.Y) table.insert(N, n.Z)
			if e.attr.UV then local u = e.v[e.attr.UV[i][k]] table.insert(U, u.X) table.insert(U, u.Y) end
			table.insert(C, if e.attr.Color then e.v[e.attr.Color[i][k]].R else 1)
		end end
		local tex = nil if x.TextureContent then tex = table.find(texs, x.TextureContent) if not tex then table.insert(texs, x.TextureContent) tex = #texs fs.writeFile("dump/t" .. tex .. ".raw", buffer.tostring(x.TextureContent.data)) end end
		local c = p.CFrame.Position
		table.insert(list, { n = p.Name, P = P, N = N, U = U, C = C, tex = tex, w = tex and x.TextureContent.size.X, h = tex and x.TextureContent.size.Y, at = { c.X, c.Y, c.Z }, col = { p.Color.R, p.Color.G, p.Color.B }, tr = p.Transparency, mat = p.Material.Name })
	end end
	out[name] = list
end
fs.writeFile("dump/m.json", serde.encode("json", out)) process.exit(0)
