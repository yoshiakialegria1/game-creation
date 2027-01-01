-- what the real Roblox loses or refuses when a table goes to another player or is made into text:
-- lists with a hole, lists mixed with names, other keys, functions, and numbers that are none (any: allow those).
-- Says what is wrong, or nil
local function strict(v, at, any)
	local t = type(v)
	if t == "number" then
		return if not any and (v ~= v or math.abs(v) == math.huge) then at .. " is no proper number" else nil
	elseif t == "function" or t == "thread" then
		return at .. " is a " .. t
	elseif t ~= "table" then
		return nil
	end
	local n, names = #v, false
	for k, x in v do
		if type(k) == "string" then
			names = true
		elseif type(k) ~= "number" or k % 1 ~= 0 or k < 1 or k > n then
			return at .. " has the key " .. tostring(k) .. " in a list of " .. n
		end
		local bad = strict(x, at .. "." .. tostring(k), any)
		if bad then
			return bad
		end
	end
	for i = 1, n do
		if v[i] == nil then
			return at .. " has a hole at " .. i
		end
	end
	return if names and n > 0 then at .. " mixes a list with names" else nil
end
return strict
