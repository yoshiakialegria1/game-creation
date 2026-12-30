-- does anything that belongs to one room stand inside another?
local process = require("@lune/process") local M = require("./mock") M.start() local L = M.L
local ws = M.place:GetService("Workspace") local world = ws:FindFirstChild("Morgue") local n, seen = 0, {} require("@lune/task").delay(40, function() print("too slow") process.exit(1) end)
local function room(x, z) for _, id in L.ROOM_ORDER do local r = L.ROOMS[id] if x > r.x[1] + 0.08 and x < r.x[2] - 0.08 and z > r.z[1] + 0.08 and z < r.z[2] - 0.08 then return id, r end end end
local ID = { ["Home kitchen 1958"] = "N", ["Home office 1958"] = "F", ["Tallow Road Home 1958"] = "T", ["Intake bay"] = "B" } for id, r in L.ROOMS do ID[r.name] = ID[r.name] or id end
for _, f in world:GetChildren() do local me = ID[f.Name] if me then for _, d in f:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 0.95 and math.max(d.Size.X, d.Size.Y, d.Size.Z) > 0.45 then n += 1
	for i = 0, 26 do local a, b, c = i % 3 - 1, i // 3 % 3 - 1, i // 9 - 1 local p = (d.CFrame * M.env.CFrame.new(a * d.Size.X * 0.49, b * d.Size.Y * 0.49, c * d.Size.Z * 0.49)).Position / 3 local id, r = room(p.X, p.Z)
		if id and id ~= me and p.Y > (r.y or 0) - (if r.ramp then 3 else 0) + 0.02 and p.Y < (r.y or 0) + 2.6 then local key = me .. ">" .. id .. string.format(" %.1f %.1f %.1f size %.2f %.2f %.2f %s", d.CFrame.Position.X / 3, d.CFrame.Position.Y / 3, d.CFrame.Position.Z / 3, d.Size.X / 3, d.Size.Y / 3, d.Size.Z / 3, d.Name) if not seen[key] then seen[key] = true print(key) end break end end
end end end end print("looked at", n) process.exit(0)
