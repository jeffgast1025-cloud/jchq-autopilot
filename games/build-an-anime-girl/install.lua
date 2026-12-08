-- Build an Anime Girl installer: pulls ChatGPT's files from GitHub into this place
local H = game:GetService("HttpService")
local BASE = "https://raw.githubusercontent.com/jeffgast1025-cloud/jchq-autopilot/main/games/build-an-anime-girl/"
local bust = "?t=" .. tostring(os.time())
local manifest = H:JSONDecode(H:GetAsync(BASE .. "manifest.json" .. bust, true))
local roots = {
	ReplicatedStorage = game:GetService("ReplicatedStorage"),
	ServerScriptService = game:GetService("ServerScriptService"),
	StarterPlayer = game:GetService("StarterPlayer"),
	StarterGui = game:GetService("StarterGui"),
	Workspace = workspace,
	ServerStorage = game:GetService("ServerStorage"),
	ReplicatedFirst = game:GetService("ReplicatedFirst"),
}
local log, okN = {}, 0
for _, e in ipairs(manifest) do
	local parts = string.split(e.path, "/")
	local parent = roots[parts[1]]
	for i = 2, #parts - 1 do
		local c = parent:FindFirstChild(parts[i])
		if not c then
			c = Instance.new(parts[i] == "StarterPlayerScripts" and "StarterPlayerScripts" or "Folder")
			c.Name = parts[i]; c.Parent = parent
		end
		parent = c
	end
	local name = parts[#parts]
	local ok, src = pcall(H.GetAsync, H, BASE .. "src/" .. e.path .. ".lua" .. bust, true)
	if ok then
		local s = parent:FindFirstChild(name)
		if s and s.ClassName ~= e.class then s:Destroy(); s = nil end
		if not s then s = Instance.new(e.class); s.Name = name; s.Parent = parent end
		s.Source = src
		okN += 1
	else
		table.insert(log, "MISSING " .. e.path)
	end
end
local bp = workspace:FindFirstChild("Baseplate"); if bp then bp:Destroy() end
return ("installed %d/%d"):format(okN, #manifest) .. (#log > 0 and ("\n" .. table.concat(log, "\n")) or "")
