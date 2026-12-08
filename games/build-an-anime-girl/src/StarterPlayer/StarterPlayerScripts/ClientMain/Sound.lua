-- StarterPlayer/StarterPlayerScripts/ClientMain/Sound (ModuleScript)
local SS=game:GetService("SoundService")
local Debris=game:GetService("Debris")
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local C=require(RS.Shared.Config)
local A={}
local groups={}
local uiKeys={Click=true,Hover=true,Open=true,Close=true,RollTick=true,RollSlow=true,RollLand=true,PlaceCard=true,TimerTick=true,SpinTick=true,NewCard=true,CountUp=true}
local pitch={Hover=1.35,Close=.85,Common=.8,Rare=1.1,Epic=.95,Legendary=1.15,Mythical=1.35,CORRUPTED=.7,TROLL=.85,Victory=1.2,Defeat=.85,LevelUp=1.4,Purchase=1.2}
local settings=table.clone(C.DefaultSettings)
local music
local function ensure(n)
 local g=SS:FindFirstChild(n)
 if not g then g=Instance.new("SoundGroup") g.Name=n g.Parent=SS end
 return g
end
function A.Apply(s)
 settings=s or settings
 if groups.Music then groups.Music.Volume=settings.music==false and 0 or C.MusicVolume end
 if groups.SFX then groups.SFX.Volume=settings.sfx==false and 0 or C.SoundVolume end
 if groups.UI then groups.UI.Volume=settings.ui==false and 0 or C.UIVolume end
end
function A.Play(key,speed)
 if type(key)~="string" then return end
 local id=C.Sounds[key] if not id or id=="" then return end
 local g=uiKeys[key] and groups.UI or groups.SFX if not g or g.Volume==0 then return end
 local s=Instance.new("Sound") s.Name=key s.SoundId=id s.SoundGroup=g s.Volume=1 s.PlaybackSpeed=math.clamp(speed or pitch[key] or 1,.45,2.5)
 s.Parent=SS s:Play() Debris:AddItem(s,(key=="TROLL" or key=="Defeat") and 6 or 8)
end
function A.Start()
 for _,n in ipairs({"Music","SFX","UI"}) do groups[n]=ensure(n) end
 A.Apply(settings)
 music=Instance.new("Sound") music.Name="ChristmasLobby" music.SoundId=C.Sounds.ChristmasMusic music.Looped=true music.SoundGroup=groups.Music music.Volume=1 music.Parent=SS music:Play()
 local pl=Players.LocalPlayer
 task.spawn(function()
 local last=0
 while true do
 local ch=pl.Character local hum=ch and ch:FindFirstChildOfClass("Humanoid") local root=ch and ch:FindFirstChild("HumanoidRootPart")
 if hum and root then
 local running=root:FindFirstChild("Running")
 if running and running:IsA("Sound") then running.Volume=0 end
 if hum.MoveDirection.Magnitude>.15 and hum.FloorMaterial~=Enum.Material.Air and not hum.Sit then
 local interval=math.clamp(.43*16/math.max(hum.WalkSpeed,1),.15,.7)
 if os.clock()-last>=interval then last=os.clock() A.Play("FootstepSnow",.9+math.random()*.2) end
 end
 end task.wait(.065)
 end end)
 return A
end
return A
