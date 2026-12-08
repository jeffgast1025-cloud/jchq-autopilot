-- ServerScriptService/SoundSetup (Script)
local SS=game:GetService("SoundService")
for _,name in ipairs({"Music","SFX","UI"}) do
 local g=SS:FindFirstChild(name)
 if not g then g=Instance.new("SoundGroup") g.Name=name g.Parent=SS end
end
