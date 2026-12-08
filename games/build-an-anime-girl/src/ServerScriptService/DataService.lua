-- ServerScriptService/DataService (ModuleScript)
local Players=game:GetService("Players")
local DSS=game:GetService("DataStoreService")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local S=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C,H,G,R=require(S.Config),require(S.Chairs),require(S.Girls),require(S.Remotes)
local D={}
local ready,changed,removing=Instance.new("BindableEvent"),Instance.new("BindableEvent"),Instance.new("BindableEvent")
D.Ready,D.Changed,D.Removing=ready.Event,changed.Event,removing.Event
local entries,loading,memory={},{},{}
local store,started,stopping
local function copy(v) if type(v)~="table" then return v end local t={} for k,x in pairs(v) do t[k]=copy(x) end return t end
local function reconcile(p,t) for k,v in pairs(t) do if type(p[k])~=type(v) then p[k]=copy(v) elseif type(v)=="table" then reconcile(p[k],v) end end return p end
local function day() return math.floor(os.time()/86400) end
local function week() return math.floor((day()+3)/7) end
local function number(v,default,lo,hi) if type(v)~="number" or v~=v or math.abs(v)==math.huge then v=default end return math.clamp(v,lo,hi) end
function D:CreateDefaultProfile()
 local p={schemaVersion=C.Version,coins=C.StartingCoins,xp=0,level=1,wins=0,losses=0,draws=0,matchesPlayed=0,streak=0,bestStreak=0,highScore=0,robuxSpent=0,ownedChairs={[C.StartingChair]=true},ownedTableSkins={default=true},ownedWinEffects={default=true},equipped={chair=C.StartingChair,tableSkin="default",winEffect="default",title=""},powerups={},passes={},passSpendRecorded={},luckBoostUntil=0,spinNextAt=0,paidSpins=0,paidCrates=0,starterPack={purchased=false,purchasedAt=0,productKey=""},lastDealRotation=-1,dealClaims={},daily={lastDay=-1,streak=0},playtime={day=day(),seconds=0,claimed={}},streakRewards={},tutorialSeen=false,firstJoin=os.time(),lastJoin=os.time(),lastSave=0,totalPlaytime=0,receipts={},collection={},collectionClaims={},quests={daily={period=-1,progress={},claimed={}},weekly={period=-1,progress={},claimed={}}},redeemedCodes={},settings=copy(C.DefaultSettings),groupClaimed=false,inviteClaims={},ownedTitles={}}
 for k,v in pairs(C.Powerups) do p.powerups[k]=v.defaultCount end
 for k in pairs(C.Passes) do p.passes[k]=false end
 return p
end
function D:QuestDefinitions(kind,period)
 local pool=C.QuestPools[kind] if not pool then return {} end
 local out={} for i=1,3 do table.insert(out,pool[(period+i-1)%#pool+1]) end return out
end
function D:RefreshPeriods(p)
 for _,kind in ipairs({"daily","weekly"}) do local period=kind=="daily" and day() or week() if p.quests[kind].period~=period then p.quests[kind]={period=period,progress={},claimed={}} end end
 if p.playtime.day~=day() then p.playtime={day=day(),seconds=0,claimed={}} end
end
function D:TrackQuest(p,event,n)
 self:RefreshPeriods(p)
 for _,kind in ipairs({"daily","weekly"}) do local q=p.quests[kind] for _,def in ipairs(self:QuestDefinitions(kind,q.period)) do if def.event==event then q.progress[def.id]=math.min(def.target,(q.progress[def.id] or 0)+(n or 1)) end end end
end
function D:RecordRoll(p,card)
 if not G.IndexById[card.id] then return false end
 local fresh=p.collection[card.id]==nil
 if fresh then p.collection[card.id]={firstAt=os.time(),count=1} self:TrackQuest(p,"new",1)
 else p.collection[card.id].count+=1 end
 if G.IsRare(card) then self:TrackQuest(p,"rare",1) end
 return fresh
end
function D:CollectionProgress(p,anime)
 local found,total=0,0
 for _,card in ipairs(G.Index) do if anime=="All" or card.anime==anime then total+=1 if p.collection[card.id] then found+=1 end end end
 return found,total
end
local function normalize(p)
 if (p.schemaVersion or 0)<4 then p.powerups.PEEK=(p.powerups.PEEK or 0)+(p.powerups.REVEAL or 0)+(p.powerups.LOCK or 0) p.powerups.REVEAL=nil p.powerups.LOCK=nil end
 for _,entry in pairs(p.collection) do if type(entry)=="table" then entry.stats=nil end end
 for _,k in ipairs({"coins","xp","wins","losses","draws","matchesPlayed","streak","bestStreak","robuxSpent","luckBoostUntil","spinNextAt","paidSpins","paidCrates","totalPlaytime","firstJoin","lastJoin","lastSave"}) do p[k]=math.floor(number(p[k],0,0,9e12)) end
 p.highScore=number(p.highScore,0,0,120)
 p.bestStreak=math.max(p.bestStreak,p.streak)
 p.level=C.GetLevel(p.xp) p.schemaVersion=C.Version
 for k in pairs(C.Powerups) do p.powerups[k]=math.floor(number(p.powerups[k],0,0,1e9)) end
 p.ownedChairs[C.StartingChair]=true p.ownedTableSkins.default=true p.ownedWinEffects.default=true
 if not H.Get(p.equipped.chair) or not p.ownedChairs[p.equipped.chair] then p.equipped.chair=C.StartingChair end
 if not C.TableSkins[p.equipped.tableSkin] or not p.ownedTableSkins[p.equipped.tableSkin] then p.equipped.tableSkin="default" end
 if not C.WinEffects[p.equipped.winEffect] or not p.ownedWinEffects[p.equipped.winEffect] then p.equipped.winEffect="default" end
 for threshold,title in pairs(C.SpendingTitles) do if p.robuxSpent>=threshold then p.ownedTitles[title]=true end end
 if not p.ownedTitles[p.equipped.title] or not C.Titles[p.equipped.title] then p.equipped.title="" end
 D:RefreshPeriods(p)
 return p
end
local function public(p) local v=copy(p) v.receipts=nil v.passSpendRecorded=nil for _,entry in pairs(v.collection) do if type(entry)=="table" then entry.stats=nil end end return v end
local function publish(pl,e,reason)
 e.revision+=1 local p=public(e.data)
 if pl.Parent==Players and not e.closing then R.State:FireClient(pl,{profile=p,revision=e.revision,reason=reason,memoryMode=e.memoryMode,serverTime=os.time()}) end
 changed:Fire(pl,p,reason,e.revision)
end
local function fault(pl,e)
 e.faulted=true task.defer(function() if pl.Parent==Players then pl:Kick("Data connection interrupted. Please rejoin.") end end)
end
local function acquire(pl,e,closing)
 while e.busy and not e.faulted do task.wait() end
 if entries[pl]~=e or e.faulted or (e.closing and not closing) then return false end
 if not e.memoryMode and os.time()>=e.leaseUntil then fault(pl,e) return false end
 e.busy=true return true
end
local function persist(pl,e,p,close)
 p.lastSave=os.time()
 if e.memoryMode then memory[pl.UserId]=copy(p) return true end
 local ok,result=pcall(function() return store:UpdateAsync("Player_"..pl.UserId,function(old)
 if type(old)~="table" or not old.session or old.session.token~=e.token then return nil end
 local r={profile=copy(p)}
 if not close then r.session={token=e.token,jobId=game.JobId,expiresAt=os.time()+C.SessionLockSeconds} end
 return r end) end)
 if not ok or not result then return false end
 if result.session then e.leaseUntil=result.session.expiresAt end return true
end
local function close(pl)
 local e=entries[pl] if not e or e.closing then return end
 e.closing=true removing:Fire(pl,public(e.data))
 if acquire(pl,e,true) then for i=1,3 do if persist(pl,e,copy(e.data),true) then break end if i<3 then task.wait(i) end end e.busy=false end
 entries[pl]=nil
end
local function load(pl)
 if loading[pl] or entries[pl] or stopping then return end loading[pl]=true
 local token=Http:GenerateGUID(false) local record,blocked
 if store then for i=1,C.DataLoadAttempts do
 if pl.Parent~=Players or stopping then break end
 blocked=false
 local ok,r=pcall(function() return store:UpdateAsync("Player_"..pl.UserId,function(old)
 blocked=false
 if type(old)=="table" and old.session and old.session.token~=token and (old.session.expiresAt or 0)>os.time() then blocked=true return nil end
 local p=type(old)=="table" and (old.profile or (old.coins and old)) or nil
 p=normalize(reconcile(copy(p or {}),D:CreateDefaultProfile())) p.lastJoin=os.time()
 return {profile=p,session={token=token,jobId=game.JobId,expiresAt=os.time()+C.SessionLockSeconds}}
 end) end)
 if ok and r then record=r break end
 if Run:IsStudio() and not blocked then break end
 if i<C.DataLoadAttempts then task.wait(i) end
 end end
 local mem=false
 if not record and Run:IsStudio() and not blocked and pl.Parent==Players and not stopping then mem=true record={profile=normalize(reconcile(copy(memory[pl.UserId] or {}),D:CreateDefaultProfile()))} end
 loading[pl]=nil
 if not record then if pl.Parent==Players then pl:Kick("Unable to safely load your profile. Please rejoin.") end return end
 local e={data=record.profile,token=token,memoryMode=mem,leaseUntil=record.session and record.session.expiresAt or math.huge,revision=0,joinedAt=os.time()}
 entries[pl]=e
 if pl.Parent~=Players or stopping then close(pl) return end
 pl:SetAttribute("DataLoaded",true) pl:SetAttribute("MemoryMode",mem) publish(pl,e,"loaded") ready:Fire(pl,public(e.data))
end
function D:IsLoaded(pl) local e=entries[pl] return e~=nil and not e.closing and not e.faulted end
function D:IsMemoryMode(pl) return entries[pl]~=nil and entries[pl].memoryMode end
function D:CanPurchase(pl) return self:IsLoaded(pl) and not self:IsMemoryMode(pl) end
function D:Get(pl) return self:IsLoaded(pl) and copy(entries[pl].data) or nil end
function D:GetPublic(pl) return self:IsLoaded(pl) and public(entries[pl].data) or nil end
function D:GetRevision(pl) return entries[pl] and entries[pl].revision or 0 end
function D:GetLoadedPlayers() local a={} for pl in pairs(entries) do if self:IsLoaded(pl) then table.insert(a,pl) end end return a end
function D:GetSessionAge(pl) return entries[pl] and os.time()-entries[pl].joinedAt or 0 end
function D:WaitForProfile(pl,timeout) local deadline=os.clock()+(timeout or 15) repeat local p=self:GetPublic(pl) if p then return p end if pl.Parent~=Players then return nil end task.wait(.1) until os.clock()>=deadline end
function D:HasPass(pl,k) local p=self:Get(pl) return p~=nil and C.Passes[k]~=nil and (p.passes[k]==true or (k~="AllPasses" and p.passes.AllPasses==true)) end
function D:GetLuckMultiplier(pl) local p=self:Get(pl) if not p then return 1 end return (self:HasPass(pl,"DoubleLuck") and C.Luck.PassMultiplier or 1)*(p.luckBoostUntil>os.time() and C.Luck.BoostMultiplier or 1) end
local function mutate(pl,reason,fn,durable,receipt)
 local e=entries[pl] if not e or not acquire(pl,e,false) then return false,"Profile unavailable" end
 if receipt and e.memoryMode then e.busy=false return false,"Persistence unavailable" end
 if receipt and e.data.receipts[receipt] then e.busy=false return true,nil,false end
 local p=copy(e.data)
 local ok,result,err=pcall(fn,p)
 if not ok or result==false then e.busy=false return false,ok and (err or "Action rejected") or "Invalid transaction" end
 if receipt then p.receipts[receipt]=true end
 if not pcall(normalize,p) then e.busy=false return false,"Invalid profile" end
 if durable and not persist(pl,e,p,false) then fault(pl,e) e.busy=false return false,"Save failed" end
 e.data=p publish(pl,e,reason) e.busy=false return true,result,true
end
function D:Mutate(pl,reason,fn) return mutate(pl,reason,fn,false) end
function D:Commit(pl,reason,fn) return mutate(pl,reason,fn,true) end
function D:CommitReceipt(pl,id,fn) if id==nil or tostring(id)=="" then return false,false,"Missing receipt" end local ok,r,new=mutate(pl,"purchase",fn,true,tostring(id)) return ok,new==true,r end
function D:GrantReward(p,r,now)
 r=r or {} now=now or os.time()
 local g={coins=r.coins or 0,xp=r.xp or 0,powerups=copy(r.powerups or {}),luckSeconds=r.luckSeconds or 0,paidSpins=r.paidSpins or 0,paidCrates=r.paidCrates or 0,oldLevel=p.level}
 for k,n in pairs(g.powerups) do if C.Powerups[k] then p.powerups[k]+=n end end
 if r.chair and H.Get(r.chair) then if p.ownedChairs[r.chair] then g.duplicateChair=r.chair g.coins+=C.DuplicateChairRefund[H.Get(r.chair).rarity] else p.ownedChairs[r.chair]=true g.chair=r.chair end end
 if r.tableSkin and C.TableSkins[r.tableSkin] then p.ownedTableSkins[r.tableSkin]=true g.tableSkin=r.tableSkin end
 if r.winEffect and C.WinEffects[r.winEffect] then p.ownedWinEffects[r.winEffect]=true g.winEffect=r.winEffect end
 if r.title and C.Titles[r.title] then p.ownedTitles[r.title]=true g.title=r.title end
 p.coins+=g.coins p.xp+=g.xp p.paidSpins+=g.paidSpins p.paidCrates+=g.paidCrates
 if g.luckSeconds>0 then p.luckBoostUntil=math.max(now,p.luckBoostUntil)+g.luckSeconds end
 p.level=C.GetLevel(p.xp) g.newLevel=p.level return g
end
function D:Save(pl) local e=entries[pl] if not e or not acquire(pl,e,false) then return false end local p=copy(e.data) local ok=persist(pl,e,p,false) if ok then e.data.lastSave=p.lastSave end e.busy=false return ok end
function D:Start()
 if started then return end started=true
 local ok,s=pcall(DSS.GetDataStore,DSS,C.DataStoreName) if ok then store=s end
 Players.PlayerAdded:Connect(function(pl) task.spawn(load,pl) end) Players.PlayerRemoving:Connect(close)
 for _,pl in ipairs(Players:GetPlayers()) do task.spawn(load,pl) end
 task.spawn(function() while not stopping do task.wait(C.AutosaveInterval) for _,pl in ipairs(self:GetLoadedPlayers()) do task.spawn(function() self:Save(pl) end) end end end)
 task.spawn(function()
 local previous=os.clock()
 while not stopping do task.wait(1) local n=math.floor(os.clock()-previous) if n>0 then previous+=n for _,pl in ipairs(self:GetLoadedPlayers()) do task.spawn(function() local e=entries[pl] if e and acquire(pl,e,false) then self:RefreshPeriods(e.data) e.data.playtime.seconds+=n e.data.totalPlaytime+=n e.busy=false end end) end end end
 end)
 game:BindToClose(function() stopping=true for pl in pairs(entries) do task.spawn(close,pl) end local t=os.clock()+25 while (next(entries) or next(loading)) and os.clock()<t do task.wait(.1) end end)
end
return D
