-- StarterPlayer/StarterPlayerScripts/ClientMain (LocalScript): starts every client module
local f = script
local audio = setmetatable({}, {__index = function() return function() end end}) -- sound stub until Sound module exists
local ok, U = pcall(require, f:WaitForChild("HUD"))
if not ok then warn("[ClientMain] HUD failed: " .. tostring(U)) return end
U.Start(audio)
local flow = require(f:WaitForChild("RewardFlow"))
flow.Start(U)
for _, name in ipairs({"OfferStack", "MatchUI", "Shop", "Inventory", "Collection", "Quests"}) do
	local m = f:FindFirstChild(name) or f:WaitForChild(name, 5)
	if m then
		local okS, err = pcall(function() require(m).Start(U, flow) end)
		if not okS then warn("[ClientMain] " .. name .. " failed: " .. tostring(err)) end
	end
end
print("[ClientMain] UI started")
