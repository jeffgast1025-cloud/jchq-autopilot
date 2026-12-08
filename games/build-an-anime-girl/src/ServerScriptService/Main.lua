-- ServerScriptService/Main (Script)
local P=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local SS=game:GetService("ServerScriptService")
local S=RS:WaitForChild("Shared")
local C,G,H,R=require(S.Config),require(S.Girls),require(S.Chairs),require(S.Remotes)
local D=require(SS.DataService)
local ctx={Config=C,Girls=G,Chairs=H,Remotes=R,Data=D,Services={},Ready=false}
local actions,providers,buckets,busy={},{},{},{}
RS:SetAttribute("AnimeGirlReady",false)
RS:SetAttribute("GameName",C.GameName)
RS:SetAttribute("GameVersion",C.Version)
function ctx.RegisterAction(n,f) assert(not actions[n],n) actions[n]=f end
function ctx.RegisterState(n,f) assert(not providers[n],n) providers[n]=f end
function ctx.GetService(n) return ctx.Services[n] end
function ctx.Notify(p,m,c) R.Send(p,"Notice",{message=tostring(m),color=c or C.UI.Text}) end
function ctx.BroadcastNotice(m,c) R.Broadcast("Notice",{message=tostring(m),color=c or C.UI.Text}) end
function ctx.EscapeRichText(v) return (tostring(v):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"):gsub('"',"&quot;"):gsub("'","&apos;")) end
function ctx.SystemChat(m,c) R.Broadcast("Chat",{message=tostring(m),color=c or C.UI.Text}) end
local function rate(p,cost)
 local now=os.clock() local b=buckets[p] or {tokens=C.Network.RequestBurst,time=now} buckets[p]=b
 b.tokens=math.min(C.Network.RequestBurst,b.tokens+(now-b.time)*C.Network.RequestsPerSecond) b.time=now
 if b.tokens<cost then return false end b.tokens-=cost return true
end
local function err(s) return {ok=false,error=tostring(s),serverTime=os.time()} end
R.GetState.OnServerInvoke=function(p)
 if not rate(p,2) then return err("Too many requests") end
 local profile=D:GetPublic(p) if not profile then return err("Data loading") end
 local extra={} for k,f in pairs(providers) do local ok,v=pcall(f,p) if ok then extra[k]=v end end
 return {ok=true,profile=profile,revision=D:GetRevision(p),memoryMode=D:IsMemoryMode(p),gameReady=ctx.Ready,extra=extra,serverTime=os.time()}
end
R.Action.OnServerInvoke=function(p,n,payload)
 if not rate(p,1) or busy[p] then return err("Please try again") end
 if type(n)~="string" or #n>C.Network.MaxActionLength or not actions[n] then return err("Unknown action") end
 if not D:IsLoaded(p) then return err("Data loading") end
 if not ctx.Ready and n:sub(1,6)=="Match." then return err("Match service loading") end
 payload=payload or {} if type(payload)~="table" then return err("Invalid payload") end
 local count=0 for k,v in pairs(payload) do count+=1 local t=type(v) if count>C.Network.MaxPayloadKeys or type(k)~="string" or #k>64 or (t~="string" and t~="number" and t~="boolean") or (t=="string" and #v>256) or (t=="number" and (v~=v or math.abs(v)>1e15)) then return err("Invalid payload") end end
 busy[p]=true local ok,accepted,result=pcall(actions[n],p,payload) busy[p]=nil
 if not ok then warn("[Main]",n,accepted) return err("Action failed") end
 if accepted~=true then return err(result or "Action rejected") end
 return {ok=true,data=result,serverTime=os.time()}
end
P.PlayerRemoving:Connect(function(p) buckets[p]=nil busy[p]=nil end)
local function rewardAction(pl,reason,fn)
 local before=D:GetPublic(pl)
 local ok,result=D:Commit(pl,reason,fn)
 if ok then R.Send(pl,"Reward",{reason=reason,reward=result,oldProfile=before,profile=D:GetPublic(pl)}) end
 return ok,result
end
ctx.RegisterAction(R.Actions.ClaimCollection,function(pl,a)
 if type(a.anime)~="string" or not C.CollectionRewards[a.milestone] then return false,"Invalid milestone" end
 return rewardAction(pl,"collection",function(p)
 local found,total=D:CollectionProgress(p,a.anime)
 if total==0 or found*100<total*a.milestone then return false,"Not completed" end
 local key=a.anime..":"..a.milestone if p.collectionClaims[key] then return false,"Already claimed" end
 p.collectionClaims[key]=true
 local reward=table.clone(C.CollectionRewards[a.milestone])
 if a.anime~="All" then reward.chair=nil end
 return D:GrantReward(p,reward)
 end)
end)
ctx.RegisterAction(R.Actions.ClaimQuest,function(pl,a)
 if not C.QuestPools[a.kind] or type(a.id)~="string" then return false,"Invalid quest" end
 return rewardAction(pl,"quest",function(p)
 D:RefreshPeriods(p) local q=p.quests[a.kind]
 for _,def in ipairs(D:QuestDefinitions(a.kind,q.period)) do if def.id==a.id then
 if q.claimed[a.id] or (q.progress[a.id] or 0)<def.target then return false,"Not claimable" end
 q.claimed[a.id]=true return D:GrantReward(p,def.reward)
 end end return false,"Quest expired"
 end)
end)
ctx.RegisterAction(R.Actions.RedeemCode,function(pl,a)
 if type(a.code)~="string" then return false,"Invalid code" end
 local code=a.code:upper():match("^%s*(.-)%s*$") local reward=C.Codes[code] if not reward then return false,"Unknown code" end
 return rewardAction(pl,"code",function(p) if p.redeemedCodes[code] then return false,"Already redeemed" end p.redeemedCodes[code]=true return D:GrantReward(p,reward) end)
end)
ctx.RegisterAction(R.Actions.Settings,function(pl,a)
 if C.DefaultSettings[a.key]==nil or type(a.value)~="boolean" then return false,"Invalid setting" end
 return D:Mutate(pl,"settings",function(p) p.settings[a.key]=a.value return p.settings end)
end)
ctx.RegisterAction(R.Actions.ClaimGroup,function(pl)
 if C.GroupId<=0 then return false,"Group reward is not configured" end
 local ok,member=pcall(pl.IsInGroup,pl,C.GroupId) if not ok or not member then return false,"Join the group first" end
 return rewardAction(pl,"group",function(p) if p.groupClaimed then return false,"Already claimed" end p.groupClaimed=true return D:GrantReward(p,C.GroupReward) end)
end)
-- Only an actual joining friend with a platform LaunchData referral can qualify.
local referrals={}
local function referral(pl)
 local ok,j=pcall(pl.GetJoinData,pl) if not ok or type(j.LaunchData)~="string" then return end
 local inviterId=tonumber(j.LaunchData:match("^invite:(%d+)$")) if not inviterId or inviterId==pl.UserId then return end
 local inviter=P:GetPlayerByUserId(inviterId) if not inviter then return end
 local good,friends=pcall(pl.IsFriendsWith,pl,inviterId)
 if good and friends and D:WaitForProfile(pl,15) then referrals[inviterId]=referrals[inviterId] or {} referrals[inviterId][tostring(pl.UserId)]=true end
end
P.PlayerAdded:Connect(function(pl) task.spawn(referral,pl) end)
ctx.RegisterAction(R.Actions.ClaimInvite,function(pl,a)
 local id=type(a.userId)=="number" and tostring(a.userId) or ""
 if not referrals[pl.UserId] or not referrals[pl.UserId][id] then return false,"No qualifying friend join" end
 return rewardAction(pl,"invite",function(p) if p.inviteClaims[id] then return false,"Already claimed" end p.inviteClaims[id]=true return D:GrantReward(p,C.FriendInviteReward) end)
end)
ctx.RegisterAction(R.Actions.EquipTitle,function(pl,a)
 if type(a.id)~="string" then return false,"Invalid title" end
 return D:Mutate(pl,"title",function(p) if a.id~="" and (not C.Titles[a.id] or not p.ownedTitles[a.id]) then return false,"Not owned" end p.equipped.title=a.id return a.id end)
end)
ctx.RegisterState("progression",function(pl)
 local p=D:GetPublic(pl) if not p then return {} end
 D:RefreshPeriods(p)
 local q={} for _,k in ipairs({"daily","weekly"}) do q[k]={period=p.quests[k].period,definitions=D:QuestDefinitions(k,p.quests[k].period),progress=p.quests[k].progress,claimed=p.quests[k].claimed} end
 local pending={} for id in pairs(referrals[pl.UserId] or {}) do if not p.inviteClaims[id] then table.insert(pending,tonumber(id)) end end
 return {quests=q,inviteClaims=pending}
end)
local function title(pl,p)
 local head=pl.Character and pl.Character:FindFirstChild("Head") if not head then return end
 local old=head:FindFirstChild("EquippedTitle") if old then old:Destroy() end
 local t=C.Titles[p.equipped.title] if not t then return end
 local b=Instance.new("BillboardGui") b.Name="EquippedTitle" b.Size=UDim2.fromOffset(180,30) b.StudsOffset=Vector3.new(0,3.4,0) b.AlwaysOnTop=true b.MaxDistance=60 b.Parent=head
 local l=Instance.new("TextLabel") l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1 l.Text=t.name l.TextColor3=t.color l.TextStrokeTransparency=.4 l.Font=C.UI.Font l.TextScaled=true l.Parent=b
end
D.Ready:Connect(function(pl,p) title(pl,p) pl.CharacterAdded:Connect(function(ch) ch:WaitForChild("Head",5) local current=D:GetPublic(pl) if current then title(pl,current) end end) end)
D.Changed:Connect(function(pl,p,reason) if reason=="title" then title(pl,p) end end)
assert(#G.NormalPool==40 and #G.Index==86 and #H.List==31)
D:Start()
task.spawn(function()
 local world=workspace:WaitForChild(C.World.FolderName,30)
 if not world then warn("[Main] Match map missing: "..C.World.FolderName) return end
 local deadline=os.clock()+20
 while not world:FindFirstChild("Tables") and os.clock()<deadline do task.wait(.1) end
 if not world:FindFirstChild("Tables") then warn("[Main] Tables folder missing; gameplay not registered") return end
 if not world:GetAttribute("Ready") and game:GetService("RunService"):IsRunning() then
 local endTime=os.clock()+3
 while not world:GetAttribute("Ready") and os.clock()<endTime do task.wait(.1) end
 end
 ctx.World=world
 local names={"MatchService","MonetizationService","LeaderboardService"}
 for _,n in ipairs(names) do
 local module=SS:FindFirstChild(n)
 if module then local ok,service=pcall(require,module) if ok then ctx.Services[n]=service else warn("[Main] Require "..n..": "..tostring(service)) end end
 end
 -- Match is independent of board rendering or marketplace availability.
 for _,n in ipairs(names) do
 local service=ctx.Services[n]
 if service then
 local ok,err=pcall(function() service:Start(ctx) end)
 if ok then
 print("[Main] "..n.." started")
 if n=="MatchService" then ctx.Ready=true RS:SetAttribute("AnimeGirlReady",true) end
 else ctx.Services[n]=nil warn("[Main] "..n.." failed: "..tostring(err)) end
 end
 end
end)
