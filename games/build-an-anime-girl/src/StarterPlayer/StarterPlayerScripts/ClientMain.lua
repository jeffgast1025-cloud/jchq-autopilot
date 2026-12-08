-- StarterPlayer/StarterPlayerScripts/ClientMain (LocalScript)
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Chat=game:GetService("TextChatService")
local S=RS:WaitForChild("Shared")
local C,R=require(S.Config),require(S.Remotes)
local Audio=require(script:WaitForChild("Sound"))
local U=require(script:WaitForChild("HUD"))
local Flow=require(script:WaitForChild("RewardFlow"))
local Snow=require(script:WaitForChild("SnowFX"))
local Match=require(script:WaitForChild("MatchUI"))
Audio.Start()
U.Start(Audio.Play)
Flow.Start(U)
for _,n in ipairs({"OfferStack","Shop","Inventory","Collection","Quests","PurchaseFeed"}) do require(script:WaitForChild(n)).Start(U) end
Match.Start(U,Flow)
Snow.Start(U)
local revision=-1
local serial=0
local settings={}
local pendingReward=false
local function applySettings(new)
 local different=false
 for k,v in pairs(new or {}) do if settings[k]~=v then settings[k]=v different=true end end
 if different then Audio.Apply(settings) Snow.Apply(settings) end
end
U.onSettings=applySettings
local function refresh()
 local current=U.current
 if current and current~="Match" and current~="LuckySpin" and U.panels[current] and U.panels[current].refresh then task.defer(function() if U.current==current then U.panels[current].refresh() end end) end
end
local reasons={matchReward=true,purchase=true,spin=true,crate=true,daily=true,playtime=true,collection=true,quest=true,code=true,group=true,invite=true,buyCosmetic=true,powerupPurchase=true}
local function update(p,rev,reason,extra)
 if not p or (rev and rev<revision) then return end
 if rev then revision=rev end
 local old=U.profile U.profile=p
 if extra then U.extra=extra end
 applySettings(p.settings)
 if reasons[reason] then pendingReward=true end
 serial+=1 local n=serial
 if not old then U.SetCounters(p)
 elseif not Flow.running and not pendingReward then U.SetCounters(p)
 elseif reasons[reason] then task.delay(reason=="spin" and 5 or 1.5,function() if n==serial and not Flow.running and pendingReward then pendingReward=false U.SetCounters(U.profile) end end) end
 if reason~="roll" and reason~="tutorial" then refresh() end
end
R.State.OnClientEvent:Connect(function(d) update(d.profile,d.revision,d.reason) end)
R.Reward.OnClientEvent:Connect(function(e) pendingReward=false Flow.Push(e) end)
R.Match.OnClientEvent:Connect(Match.Update)
R.Notice.OnClientEvent:Connect(function(d) U.Notify(d.message) end)
R.WorldInteraction.OnClientEvent:Connect(function(d) if d.menu then U.Open(d.menu) end end)
R.Chat.OnClientEvent:Connect(function(d)
 local channels=Chat:FindFirstChild("TextChannels") local system=channels and channels:FindFirstChild("RBXSystem")
 if not system then return end
 local txt=tostring(d.message):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")
 local color=typeof(d.color)=="Color3" and d.color or C.UI.Gold
 local hex=string.format("#%02X%02X%02X",math.floor(color.R*255),math.floor(color.G*255),math.floor(color.B*255))
 system:DisplaySystemMessage('<font color="'..hex..'">'..txt..'</font>')
end)
pcall(function() Chat.OnIncomingMessage=function(message)
 local src=message.TextSource if not src then return nil end
 local p=Players:GetPlayerByUserId(src.UserId)
 if p and p:GetAttribute("VIP") then local props=Instance.new("TextChatMessageProperties") props.PrefixText='<font color="#FFD34D">[VIP] '..message.PrefixText..'</font>' return props end
 end end)
task.spawn(function()
 while not U.profile do
 local result=R.FetchState()
 if result.ok then update(result.profile,result.revision,"loaded",result.extra) if result.extra and result.extra.match then Match.Update(result.extra.match) end break end
 task.wait(1)
 end
 while true do task.wait(15) local result=R.FetchState() if result.ok then update(result.profile,result.revision,"poll",result.extra) end end
end)
