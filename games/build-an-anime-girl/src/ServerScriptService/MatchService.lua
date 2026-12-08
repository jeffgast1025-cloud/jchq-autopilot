-- ServerScriptService/MatchService (ModuleScript)
local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Stats=require(script.Parent.GirlStats)
local M={}
local C,G,H,R,D,ctx
local tables,assigned={},{}
local rng=Random.new()
local botNames={"SnowyRBLX","CocoaCloud","MintyPlays","FrostByte","StarryBlox","HollyJade","PixelPenguin","WinterNova","LunaPlays","IceFox"}
local function now() return workspace:GetServerTimeNow() end
local function playerFor(seat) local hum=seat.Occupant return hum and Players:GetPlayerFromCharacter(hum.Parent) end
local function bot(team) return {team=team,name=botNames[rng:NextInteger(1,#botNames)],bot=true,rows={},uses={},missed=0,turns=0} end
local function newHuman(pl,team) return {player=pl,userId=pl.UserId,name=pl.DisplayName,team=team,bot=false,rows={},uses={},missed=0,turns=0} end
local function personal(s) local n=0 for _,row in pairs(s.rows) do n+=row.value end return n/5 end
local function teams(t,revealed)
 local scores={0,0}
 for _,s in ipairs(t.slots) do
 local n=0 for i,k in ipairs(C.StatOrder) do if not revealed or i<=revealed then local row=s.rows[k] if row then n+=row.value end end end
 scores[s.team]+=n/5/t.mode
 end return scores
end
local function isLive(t) return t.phase~="idle" and t.phase~="queue" end
local function slotIndex(t,pl) for i,s in ipairs(t.slots) do if s.player==pl then return i,s end end end
local function publicRows(t,rows)
 local a={}
 for k,row in pairs(rows) do
 local index=table.find(C.StatOrder,k)
 local reveal=t.phase=="result" or (t.phase=="showdown" and index and index<=(t.revealedRows or 0))
 a[k]={card=G.CopyCard(row.card),value=reveal and row.value or nil}
 end
 return a
end
local function categories(t,reveal)
 local result={} local wins={0,0}
 for i,k in ipairs(C.StatOrder) do
 if i<=reveal then
 local totals={0,0}
 for _,s in ipairs(t.slots) do local row=s.rows[k] if row then totals[s.team]+=row.value end end
 local a,b=totals[1]/t.mode,totals[2]/t.mode
 local winner=a==b and 0 or a>b and 1 or 2
 if winner~=0 then wins[winner]+=1 end
 result[k]={values={a,b},winner=winner}
 end
 end
 return result,wins
end
local function snapshot(t,pl)
 local i,s=slotIndex(t,pl)
 local v={phase=t.phase,tableId=t.id,mode=t.mode,round=t.round or 0,activeSlot=t.phase=="turn" and s and not s.placed and i or nil,ownSlot=i,deadline=t.phase=="turn" and s and s.deadline or t.deadline,turnId=t.turnId,slots={},revealedRows=t.revealedRows}
 for j,p in ipairs(t.slots) do v.slots[j]={name=p.player and p.name or (t.phase~="queue" and p.bot and p.name or "Empty"),team=p.team,userId=p.userId,bot=p.bot and t.phase~="queue",afk=p.afk,rows=publicRows(t,p.rows),placed=p.placed} end
 if s and t.phase=="turn" and not s.placed and not s.afk then
 v.card=s.card and G.CopyCard(s.card) v.rollSerial=s.rollSerial v.rollDuration=s.rollDuration v.rollEnd=s.rollEnd
 v.uses=s.uses v.newCard=s.newCard v.peek=s.peek
 end
 if t.phase=="showdown" or t.phase=="result" then
 local n=t.phase=="result" and 5 or (t.revealedRows or 0)
 v.categories,v.categoryWins=categories(t,n)
 v.teamScores=teams(t,n)
 if t.phase=="result" then v.personalScore=s and personal(s) or 0 end
 end
 if t.phase=="result" and s then v.outcome=t.winner==0 and "DRAW" or t.winner==s.team and "WIN" or "LOSE" v.voted=t.votes[pl]==true end
 return v
end
local function spectators(t)
 local board=t.model:FindFirstChild("SpectatorBoard")
 if not board then return end
 local legacy={LOOKS="CUTENESS",IQ="BRAINS"}
 for _,gui in ipairs(board:GetChildren()) do if gui:IsA("SurfaceGui") then
 gui.Enabled=t.phase=="turn" or t.phase=="showdown" or t.phase=="result"
 local p=gui:FindFirstChild("Panel")
 if p then for team=1,2 do
 local names={} for _,s in ipairs(t.slots) do if s.team==team then table.insert(names,s.name..(s.bot and " • BOT" or "")) end end
 local label=p:FindFirstChild("Player"..team) if label then label.Text=table.concat(names," / ") end
 for i,stat in ipairs(C.StatOrder) do
 local vals={} local reveal=t.phase=="result" or t.phase=="showdown" and i<=(t.revealedRows or 0)
 for _,s in ipairs(t.slots) do if s.team==team then local row=s.rows[stat] table.insert(vals,row and (reveal and tostring(row.value) or "✓") or "—") end end
 local row=p:FindFirstChild("P"..team.."_"..stat) or p:FindFirstChild("P"..team.."_"..(legacy[stat] or stat))
 if row then row.Text=stat.."   "..table.concat(vals," / ") end
 end
 end end end end
end
local function publish(t)
 t.model:SetAttribute("State",t.phase=="idle" and "Idle" or t.phase=="queue" and "Queue" or "Active")
 spectators(t)
 for _,s in ipairs(t.slots) do if s.player and s.player.Parent==Players then R.Send(s.player,"Match",snapshot(t,s.player)) end end
end
local function visual(t,i,id)
 local seat=t.seats[i] local old=t.model:FindFirstChild("ChairVisual"..i)
 if old then old:Destroy() end
 local pivot=seat.CFrame*CFrame.new(0,-1.62,0)
 local m=H.BuildModel(id,t.model,pivot) m.Name="ChairVisual"..i seat:SetAttribute("ChairId",id)
end
local function detach(t,i,stand)
 local s=t.slots[i] if not s then return end
 local pl=s.player
 if pl then assigned[pl]=nil pl:SetAttribute("InMatch",false) R.Send(pl,"Match",{phase="idle"}) end
 s.player=nil
 if stand then local hum=t.seats[i].Occupant if hum then hum.Sit=false end end
end
local function reset(t)
 t.generation+=1 t.phase="idle" t.deadline=nil t.card=nil t.nextCard=nil t.active=nil t.turnId=nil t.votes={} t.slots={}
 for i,seat in ipairs(t.seats) do
 local pl=playerFor(seat) if pl then assigned[pl]=nil pl:SetAttribute("InMatch",false) R.Send(pl,"Match",{phase="idle"}) end
 seat.Disabled=false seat:SetAttribute("Reserved",false) t.slots[i]=bot(seat:GetAttribute("Team") or (i<=t.mode and 1 or 2)) visual(t,i,C.StartingChair)
 end
 publish(t)
end
local function announceRare(s,card)
 if s.player and G.IsRare(card) then ctx.SystemChat("[RARE] "..s.name.." pulled "..card.rarity..": "..card.name.."!",C.Rarities[card.rarity].color) end
end
local function luck(s)
 if not s.player then return 1 end
 local monet=ctx.GetService("MonetizationService")
 if not Run:IsStudio() and monet and monet.CanRandom and not monet:CanRandom(s.player) then return 1 end
 return D:GetLuckMultiplier(s.player)
end
local function revealRoll(t,s,card)
 s.card=card s.rollSerial=(s.rollSerial or 0)+1 s.peek=nil s.newCard=false
 s.rollDuration=G.IsRare(card) and C.RareRollDuration or C.RollDuration
 if s.bot or s.afk or not s.player then s.rollDuration=.25 end
 s.rollEnd=now()+s.rollDuration s.deadline=s.rollEnd+C.TurnDuration
 if s.player and not s.afk then
 local ok,fresh=D:Mutate(s.player,"roll",function(p) return D:RecordRoll(p,card) end)
 if ok then s.newCard=fresh==true end announceRare(s,card)
 end
end
local function place(t,s,stat,automatic)
 if not s.card or s.rows[stat] or s.placed then return false end
 s.placed=true
 s.rows[stat]={card=s.card,value=s.card.stats[stat]}
 s.turns+=1
 if not automatic then s.missed=0
 elseif s.player and not s.afk then s.missed+=1 if s.missed>=C.AFKMissedTurns then s.afk=true end end
 if s.player and not automatic and not s.afk then D:Mutate(s.player,"tutorial",function(p) p.tutorialSeen=true end) end
 return true
end
local function mergeRewards(a,b)
 a.coins=(a.coins or 0)+(b.coins or 0) a.xp=(a.xp or 0)+(b.xp or 0)
 for k,v in pairs(b) do if k~="coins" and k~="xp" and k~="oldLevel" and k~="powerups" then a[k]=v end end
 for k,v in pairs(b.powerups or {}) do a.powerups[k]=(a.powerups[k] or 0)+v end
end
local function reward(t,s)
 local pl=s.player if not pl or not D:IsLoaded(pl) or s.afk then return end
 local hasBot=false for _,p in ipairs(t.slots) do if p.bot then hasBot=true break end end
 if hasBot and not C.Rewards.RewardBotMatches then return end
 local before=D:GetPublic(pl) local score=personal(s)
 local ok,grant=D:Mutate(pl,"matchReward",function(p)
 local won=t.winner==s.team local draw=t.winner==0
 local coins=won and C.Rewards.WinCoins or draw and C.Rewards.DrawCoins or C.Rewards.LoseCoins
 local xp=won and C.Rewards.WinXP or draw and C.Rewards.DrawXP or C.Rewards.LoseXP
 if p.passes.VIP or p.passes.AllPasses then coins=math.floor(coins*C.Rewards.VIPCoinMultiplier) end
 local result=D:GrantReward(p,{coins=coins,xp=xp})
 p.matchesPlayed+=1 p.highScore=math.max(p.highScore,score)
 if won then
 if not hasBot or C.Rewards.CountBotWinsOnLeaderboard then p.wins+=1 p.streak+=1 p.bestStreak=math.max(p.bestStreak,p.streak) D:TrackQuest(p,"win",1)
 local milestone=C.WinStreakRewards[p.streak] if milestone and not p.streakRewards[tostring(p.streak)] then p.streakRewards[tostring(p.streak)]=true mergeRewards(result,D:GrantReward(p,milestone)) result.streakMilestone=p.streak end
 end
 elseif draw then p.draws+=1 else p.losses+=1 p.streak=0 end
 return result end)
 if ok then
 R.Send(pl,"Reward",{reason="match",reward=grant,oldProfile=before,profile=D:GetPublic(pl)})
 if grant.streakMilestone then ctx.SystemChat("[STREAK] "..s.name.." reached "..grant.streakMilestone.." wins!",C.UI.Gold) end
 end
end
local runMatch
local function begin(t)
 if t.phase~="queue" then return end
 t.generation+=1 local gen=t.generation
 for i=1,#t.seats do
 if not t.slots[i] or not t.slots[i].player then t.slots[i]=bot(t.seats[i]:GetAttribute("Team") or (i<=t.mode and 1 or 2)) end
 t.seats[i]:SetAttribute("Reserved",true)
 if not t.slots[i].player then t.seats[i].Disabled=true end
 end
 t.round=0 t.revealedRows=0 t.phase="countdown" t.deadline=now()+C.MatchCountdown publish(t)
 task.spawn(function() task.wait(C.MatchCountdown) if t.generation==gen then runMatch(t,gen) end end)
end
runMatch=function(t,gen)
 for round=1,C.TurnsPerPlayer do
 if t.generation~=gen then return end
 t.phase="turn" t.round=round t.turnId=Http:GenerateGUID(false)
 for _,s in ipairs(t.slots) do s.placed=false s.actionBusy=false revealRoll(t,s,Stats.Roll(luck(s),rng)) end
 publish(t)
 while t.generation==gen do
 local all=true local changed=false
 for _,s in ipairs(t.slots) do
 if not s.placed then
 all=false
 local time=now()
 if not s.actionBusy and (((s.bot or s.afk or not s.player) and time>=s.rollEnd+.15) or time>=s.deadline) then
 local stat=G.GetBestStat(s.card,s.rows)
 if stat then place(t,s,stat,true) else s.placed=true end changed=true
 end
 end end
 if changed then publish(t) end
 if all then break end task.wait(.08)
 end
 if t.generation~=gen then return end task.wait(.25)
 end
 t.phase="showdown" t.active=nil t.card=nil t.deadline=nil
 for i=0,5 do if t.generation~=gen then return end t.revealedRows=i publish(t) task.wait(C.ShowdownRowDuration) end
 local _,wins=categories(t,5) t.winner=wins[1]==wins[2] and 0 or wins[1]>wins[2] and 1 or 2
 t.phase="result" t.votes={} t.deadline=now()+C.RematchTimeout publish(t)
 for _,s in ipairs(t.slots) do reward(t,s) end
 while t.generation==gen and now()<t.deadline do
 local total,yes=0,0 for _,s in ipairs(t.slots) do if s.player and s.player.Parent==Players and not s.afk then total+=1 if t.votes[s.player] then yes+=1 end end end
 if total==0 then break end
 if yes==total then
 local old=t.slots t.slots={} t.phase="queue"
 for i,s in ipairs(old) do if s.player and playerFor(t.seats[i])==s.player then t.slots[i]=newHuman(s.player,s.team) else t.slots[i]=bot(s.team) end end
 begin(t) return
 end task.wait(.15)
 end
 if t.generation==gen then
 for i,s in ipairs(t.slots) do if s.player then detach(t,i,true) end t.seats[i]:SetAttribute("Reserved",false) end reset(t)
 end
end
local function queue(t)
 local humans=0
 for _,s in ipairs(t.slots) do if s.player then humans+=1 end end
 if humans==0 then reset(t) return end
 if t.phase~="queue" then
 t.phase="queue" t.generation+=1 local gen=t.generation
 t.deadline=Run:IsStudio() and now()+C.StudioQueueTimeout or nil
 if Run:IsStudio() then task.delay(C.StudioQueueTimeout,function() if t.generation==gen and t.phase=="queue" then begin(t) end end) end
 end
 publish(t)
 if humans==#t.seats then begin(t) end
end
local function occupancy(t,i)
 local seat=t.seats[i] local pl=playerFor(seat) local old=t.slots[i]
 if isLive(t) then
 if old and old.player and old.player~=pl then detach(t,i,false) old.bot=true old.afk=true seat.Disabled=true end
 if pl and (not old or old.player~=pl) then local hum=seat.Occupant if hum then hum.Sit=false end end
 return
 end
 if old and old.player and old.player~=pl then detach(t,i,false) end
 local team=seat:GetAttribute("Team") or (i<=t.mode and 1 or 2)
 if pl and D:IsLoaded(pl) and (not assigned[pl] or assigned[pl]==t) then
 local previous=slotIndex(t,pl)
 if previous and previous~=i then detach(t,previous,false) t.slots[previous]=bot(t.seats[previous]:GetAttribute("Team") or (previous<=t.mode and 1 or 2)) end
 t.slots[i]=newHuman(pl,team) assigned[pl]=t pl:SetAttribute("InMatch",true)
 local profile=D:GetPublic(pl) visual(t,i,profile.equipped.chair)
 else
 t.slots[i]=bot(team) visual(t,i,C.StartingChair)
 if pl and seat.Occupant then seat.Occupant.Sit=false end
 end
 queue(t)
end
local function validTurn(pl,a)
 local t=assigned[pl]
 if not t or t.phase~="turn" or a.turnId~=t.turnId then return nil,nil,"Not your turn" end
 local i,s=slotIndex(t,pl)
 if not i or not s or s.placed or s.actionBusy or s.afk or now()<s.rollEnd or now()>=s.deadline then return nil,nil,"Wait for the roll or next round" end
 return t,s
end
function M:Start(context)
 ctx=context C,G,H,R,D=ctx.Config,ctx.Girls,ctx.Chairs,ctx.Remotes,ctx.Data
 for _,model in ipairs(ctx.World.Tables:GetChildren()) do
 local mode=model:GetAttribute("Mode") or 1
 local count=0 for _,seat in ipairs(model:GetChildren()) do if seat:IsA("Seat") and seat.Name:match("^Seat%d+$") then count+=1 end end
 if count<2 then continue end
 if count~=mode*2 then mode=math.clamp(math.floor(count/2),1,3) end
 local valid=true for i=1,mode*2 do local seat=model:FindFirstChild("Seat"..i) if not seat or not seat:IsA("Seat") then valid=false break end end
 if not valid then warn("[MatchService] Invalid seat names at "..model.Name) continue end
 local t={id=model:GetAttribute("TableId") or model.Name,mode=mode,model=model,seats={},slots={},phase="idle",generation=0,votes={},rollSerial=0}
 for i=1,mode*2 do t.seats[i]=model:FindFirstChild("Seat"..i) t.slots[i]=bot(t.seats[i]:GetAttribute("Team") or (i<=mode and 1 or 2)) end
 tables[t.id or model.Name]=t
 model:SetAttribute("State","Idle")
 for i,seat in ipairs(t.seats) do seat:GetPropertyChangedSignal("Occupant"):Connect(function() occupancy(t,i) end) end
 for i,seat in ipairs(t.seats) do if seat.Occupant then task.defer(occupancy,t,i) end end
 end
 local registered=0 for _ in pairs(tables) do registered+=1 end print("[MatchService] Registered "..registered.." tables")
 ctx.RegisterState("match",function(pl) local t=assigned[pl] return t and snapshot(t,pl) or {phase="idle"} end)
 ctx.RegisterAction(R.Actions.MatchState,function(pl) local t=assigned[pl] return true,t and snapshot(t,pl) or {phase="idle"} end)
 ctx.RegisterAction(R.Actions.PlaceCard,function(pl,a)
 local t,s,e=validTurn(pl,a) if not t then return false,e end
 if type(a.stat)~="string" or not C.StatColors[a.stat] or s.rows[a.stat] then return false,"Choose an empty row" end
 local ok=place(t,s,a.stat,false) if ok then publish(t) end return ok,{}
 end)
 ctx.RegisterAction(R.Actions.Powerup,function(pl,a)
 local t,s,e=validTurn(pl,a) if not t then return false,e end
 local k=a.key if not C.Powerups[k] then return false,"Unknown power-up" end
 local limit=D:HasPass(pl,"ExtraPowerups") and C.ExtraPowerupUses or C.NormalPowerupUses
 if (s.uses[k] or 0)>=limit then return false,"Already used" end
 local own,other,target
 if k=="PEEK" then
 if not C.StatColors[a.stat] or s.rows[a.stat] or s.peek then return false,"Choose one unfilled stat" end
 elseif k=="STEAL" then
 if not C.StatColors[a.stat] or type(a.targetSlot)~="number" or a.targetSlot%1~=0 then return false,"Choose an opponent row" end
 target=t.slots[a.targetSlot]
 if not target or target.team==s.team then return false,"Choose opponent" end
 own=s.rows[a.stat] other=target.rows[a.stat]
 if not own or not other then return false,"Both matching rows must be filled" end
 elseif k=="REROLL" then
 local mon=ctx.GetService("MonetizationService")
 if not Run:IsStudio() and mon and not mon:CanRandom(pl) then return false,"Reroll unavailable for this account" end
 end
 s.actionBusy=true
 local ok,result=D:Mutate(pl,"powerup",function(p) if (p.powerups[k] or 0)<=0 then return false,"No power-ups left" end p.powerups[k]-=1 D:TrackQuest(p,"power",1) return true end)
 if not ok then s.actionBusy=false return false,result end
 s.uses[k]=(s.uses[k] or 0)+1
 if k=="PEEK" then s.peek={stat=a.stat,value=s.card.stats[a.stat]}
 elseif k=="STEAL" then s.rows[a.stat],target.rows[a.stat]=other,own
 elseif k=="REROLL" then revealRoll(t,s,Stats.Roll(luck(s),rng)) end
 s.actionBusy=false publish(t) return true,{}
 end)
 ctx.RegisterAction(R.Actions.Rematch,function(pl)
 local t=assigned[pl] if not t or t.phase~="result" then return false,"No rematch" end t.votes[pl]=true publish(t) return true,{}
 end)
 ctx.RegisterAction(R.Actions.LeaveMatch,function(pl)
 local t=assigned[pl] if not t then return false,"Not seated" end
 local i,s=slotIndex(t,pl) if not i then return false,"Not seated" end
 detach(t,i,true) s.bot=true s.afk=true if t.phase=="queue" then queue(t) else publish(t) end return true,{}
 end)
 Players.PlayerRemoving:Connect(function(pl)
 local t=assigned[pl] if not t then return end
 local i,s=slotIndex(t,pl) if i then detach(t,i,false) s.bot=true s.afk=true if t.phase=="queue" then queue(t) else publish(t) end end
 end)
 D.Changed:Connect(function(pl,p,reason)
 local t=assigned[pl] if t and reason=="equipChair" then local i=slotIndex(t,pl) if i then visual(t,i,p.equipped.chair) end end
 end)
end
return M
