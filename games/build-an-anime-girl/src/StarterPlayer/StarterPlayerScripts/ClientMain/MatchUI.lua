-- StarterPlayer/StarterPlayerScripts/ClientMain/MatchUI (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local C,G,R=require(RS.Shared.Config),require(RS.Shared.Girls),require(RS.Shared.Remotes)
local M={}
function M.Start(U,flow)
 local panel=U.Panel("Match","MATCH",C.UI.Accent,UDim2.fromOffset(1120,740))
 local body=panel.content
 local state,selected,renderKey,shownKey,cardArea,cardFrame,timer,title
 local generation,rollGeneration=0,0
 local pending=false
 local lastTick,lastCategory
 local player=game:GetService("Players").LocalPlayer
 local function request(a,p)
 if pending then return false end
 pending=true local r=U.Request(a,p) pending=false return r.ok
 end
 local function ready()
 return state and state.phase=="turn" and state.card and state.activeSlot==state.ownSlot and workspace:GetServerTimeNow()>=(state.rollEnd or 0)
 end
 local function showCard(c)
 if not cardArea or not cardArea.Parent then return end
 U.Clear(cardArea) cardFrame=U.Card(cardArea,c,UDim2.fromScale(1,1),nil,true)
 end
 local function animateRoll(key)
 local s=state local card=s.card if not card then return end
 rollGeneration+=1 local token=rollGeneration
 local duration=math.max(.15,(s.rollEnd or workspace:GetServerTimeNow())-workspace:GetServerTimeNow())
 local start=os.clock()
 task.spawn(function()
 local delay=.045
 while token==rollGeneration and shownKey==key and os.clock()-start<duration do
 showCard(G.CopyCard(G.List[math.random(1,#G.List)]))
 U.Play(delay>.16 and "RollSlow" or "RollTick",1+math.random()*.2)
 task.wait(delay) delay=math.min(.32,delay*1.18)
 end
 if token~=rollGeneration or shownKey~=key or not cardArea or not cardArea.Parent then return end
 showCard(card)
 U.Play("RollLand") if G.IsRare(card) or card.rarity=="TROLL" then U.Play(card.rarity) end
 if G.IsRare(card) then
 local stroke=U.New("UIStroke",panel.frame,{Thickness=10,Color=C.Rarities[card.rarity].color}) U.Tween(stroke,.55,{Transparency=1}) task.delay(.6,function() stroke:Destroy() end)
 end
 if card.corrupted and cardFrame then
 local f=cardFrame
 local red=U.Text(f,"⚠",UDim2.fromScale(.8,.48),UDim2.fromScale(.15,.14),Color3.fromRGB(255,60,90)) red.TextTransparency=.35
 local cyan=U.Text(f,"⚠",UDim2.fromScale(.8,.48),UDim2.fromScale(.09,.12),Color3.fromRGB(55,225,255)) cyan.TextTransparency=.35
 for i=1,8 do if not f.Parent then break end f.Rotation=math.random(-5,5) task.wait(.035) end
 if f.Parent then f.Rotation=0 red:Destroy() cyan:Destroy() end
 end
 if s.newCard and cardFrame and cardFrame.Parent then
 local stamp=U.Text(cardFrame,"NEW!",UDim2.fromScale(.8,.22),UDim2.fromScale(.1,.32),C.UI.Gold) stamp.Rotation=-14 stamp.TextStrokeTransparency=.1
 flow.Discovery(card,cardFrame.AbsolutePosition+cardFrame.AbsoluteSize/2)
 end
 end)
 end
 local function side(team,x)
 local col=team==1 and C.UI.Blue or C.UI.Accent
 local list={}
 for i,p in ipairs(state.slots or {}) do if p.team==team then table.insert(list,{slot=i,data=p}) end end
 local zone=U.New("Frame",body,{Size=UDim2.fromOffset(395,480),Position=UDim2.fromOffset(x,96),BackgroundTransparency=1})
 local h=math.floor(480/math.max(1,#list))
 for i,item in ipairs(list) do
 local p,index=item.data,item.slot
 local own=index==state.ownSlot
 local frame=U.New("Frame",zone,{Size=UDim2.new(1,0,0,h-6),Position=UDim2.fromOffset(0,(i-1)*h),BackgroundColor3=C.UI.Secondary,BorderSizePixel=0}) U.Round(frame,10)
 local name=(own and "YOU  •  " or "")..p.name..(p.bot and " [BOT]" or p.afk and " [AWAY]" or "")
 U.Text(frame,name,UDim2.new(1,0,0,26),nil,col)
 local rh=math.floor((h-33)/5)
 for j,k in ipairs(C.StatOrder) do
 local row=p.rows and p.rows[k]
 local text=k.."  •  "..(row and row.card.name or "—")
 if row then text..="  "..(row.value~=nil and tostring(row.value) or "?") end
 if own and state.peek and state.peek.stat==k and not row then text=k.."  •  "..tostring(state.peek.value) end
 local button=U.Button(frame,text,UDim2.new(1,-10,0,rh-2),UDim2.fromOffset(5,26+(j-1)*rh),row and C.UI.Raised or C.UI.Panel,function()
 if not ready() then return end
 if selected=="STEAL" then
 if not own then if request(R.Actions.Powerup,{key="STEAL",stat=k,targetSlot=index,turnId=state.turnId}) then selected=nil U.Play("Steal") end end
 elseif own and not row then
 if selected=="PEEK" then if request(R.Actions.Powerup,{key="PEEK",stat=k,turnId=state.turnId}) then selected=nil U.Play("Peek") end
 else if request(R.Actions.PlaceCard,{stat=k,turnId=state.turnId}) then U.Play("PlaceCard") end end
 end
 end)
 button.TextColor3=C.StatColors[k]
 if row and row.value~=nil and state.phase=="showdown" and j==state.revealedRows then
 local target=row.value local started=os.clock()
 task.spawn(function()
 while button.Parent and os.clock()-started<.55 do local n=math.floor(target*math.clamp((os.clock()-started)/.55,0,1)) button.Text=k.."  •  "..row.card.name.."  "..n task.wait(.04) end
 if button.Parent then button.Text=text end
 end)
 end
 if own and not row and state.card and U.profile and not U.profile.tutorialSeen and j==1 then
 local a=U.Text(button,"➤",UDim2.fromOffset(26,rh-2),UDim2.new(1,-28,0,0),C.UI.Gold)
 task.spawn(function() while a.Parent do U.Tween(a,.35,{Position=UDim2.new(1,-42,0,0)}) task.wait(.35) if a.Parent then U.Tween(a,.35,{Position=UDim2.new(1,-25,0,0)}) end task.wait(.35) end end)
 end
 end
 end
 end
 local function draw(preserveCard)
 generation+=1 local gen=generation
 local oldArea=preserveCard and cardArea and cardArea.Parent and cardArea or nil
 if oldArea then oldArea.Parent=panel.frame end
 U.Clear(body)
 if oldArea then oldArea.Parent=body end
 title=U.Text(body,(state.mode or 1).."V"..(state.mode or 1).."  •  "..(state.phase=="turn" and ("ROUND "..(state.round or 1).." / 5") or state.phase:upper()),UDim2.new(1,0,0,36),nil,C.UI.Gold)
 timer=U.Text(body,"",UDim2.fromOffset(112,42),UDim2.new(.5,-56,0,40),C.UI.Gold)
 if state.phase=="queue" or state.phase=="countdown" then
 U.Text(body,state.phase=="queue" and "WAITING FOR PLAYERS" or "OPPONENT FOUND!",UDim2.new(1,0,0,100),UDim2.fromOffset(0,180),C.UI.Gold)
 U.Button(body,"LEAVE",UDim2.fromOffset(220,55),UDim2.new(.5,-110,1,-65),C.UI.Raised,function() request(R.Actions.LeaveMatch,{}) end)
 else
 side(1,0) side(2,688)
 if state.phase=="turn" then
 if not oldArea then cardArea=U.New("Frame",body,{Size=UDim2.fromOffset(248,350),Position=UDim2.new(.5,-124,0,104),BackgroundTransparency=1}) else cardArea=oldArea end
 if state.card then
 local key=tostring(state.tableId)..":"..tostring(state.turnId)..":"..tostring(state.rollSerial)
 if key~=shownKey then shownKey=key animateRoll(key)
 elseif not oldArea then showCard(state.card) end
 if state.peek then U.Text(body,state.peek.stat.."  =  "..state.peek.value,UDim2.fromOffset(240,34),UDim2.new(.5,-120,0,466),C.UI.Purple) end
 else
 U.Clear(cardArea) U.Text(cardArea,"READY ✓",UDim2.fromScale(1,1),nil,C.UI.Green)
 end
 for i,key in ipairs(C.PowerupOrder) do
 local used=state.uses and state.uses[key] or 0 local count=U.profile and U.profile.powerups[key] or 0
 U.Button(body,key.."  •  "..count,UDim2.fromOffset(270,54),UDim2.fromOffset(125+(i-1)*280,590),selected==key and C.Powerups[key].color or C.UI.Raised,function()
 if not ready() then return end
 if key=="REROLL" then if request(R.Actions.Powerup,{key=key,turnId=state.turnId}) then U.Play("Reroll") end
 else selected=selected==key and nil or key draw(true) end
 end)
 end
 else
 cardArea=nil
 local wins=state.categoryWins or {0,0}
 U.Text(body,wins[1].."   :   "..wins[2],UDim2.fromOffset(260,80),UDim2.new(.5,-130,0,95),C.UI.Gold)
 for i,k in ipairs(C.StatOrder) do
 local category=state.categories and state.categories[k]
 local f=U.New("Frame",body,{Size=UDim2.fromOffset(260,47),Position=UDim2.new(.5,-130,0,183+(i-1)*53),BackgroundColor3=category and (category.winner==1 and C.UI.Blue or category.winner==2 and C.UI.Accent or C.UI.Raised) or C.UI.Secondary,BorderSizePixel=0}) U.Round(f,8)
 local l=U.Text(f,category and string.format("%.1f  %s  %.1f",category.values[1],k,category.values[2]) or k,UDim2.fromScale(1,1))
 if category and state.phase=="showdown" and i==state.revealedRows then
 local start=os.clock()
 task.spawn(function() while l.Parent and os.clock()-start<.55 do local t=math.clamp((os.clock()-start)/.55,0,1) l.Text=string.format("%.1f  %s  %.1f",category.values[1]*t,k,category.values[2]*t) task.wait(.035) end if l.Parent then l.Text=string.format("%.1f  %s  %.1f",category.values[1],k,category.values[2]) end end)
 end
 end
 if state.phase=="result" then
 local grade=C.GetGrade(state.personalScore or 0)
 title.Text=(state.outcome or "DRAW").."  •  "..grade
 local score=state.teamScores or {0,0}
 U.Text(body,string.format("AVG %.1f   /   %.1f",score[1],score[2]),UDim2.fromOffset(360,44),UDim2.new(.5,-180,0,475),C.UI.Gold)
 U.Button(body,state.voted and "VOTED ✓" or "REMATCH",UDim2.fromOffset(270,55),UDim2.new(.5,-280,1,-59),C.UI.Green,function() request(R.Actions.Rematch,{}) end)
 U.Button(body,"LEAVE",UDim2.fromOffset(270,55),UDim2.new(.5,10,1,-59),C.UI.Raised,function() request(R.Actions.LeaveMatch,{}) end)
 end end end
 task.spawn(function()
 while generation==gen and timer and timer.Parent and state do
 if state.deadline then
 local time=workspace:GetServerTimeNow()
 local remaining=math.max(0,math.ceil(state.deadline-time))
 if state.phase=="turn" and state.rollEnd and time<state.rollEnd then timer.Text="ROLLING" else timer.Text=tostring(remaining)
 if remaining<=3 and remaining>0 and lastTick~=remaining and state.card then lastTick=remaining U.Play("TimerTick") end end
 else timer.Text="" end
 task.wait(.1)
 end end)
 end
 function M.Update(s)
 if type(s)~="table" then return end
 local old=state local previous=old and old.phase
 state=s
 if s.phase=="idle" then generation+=1 rollGeneration+=1 U.inMatch=false shownKey=nil selected=nil cardArea=nil if U.current=="Match" then U.Close("Match") end return end
 U.inMatch=true
 if previous~=s.phase then selected=nil if s.phase=="countdown" then U.Play("MatchFound") elseif s.phase=="result" then U.Play(s.outcome=="WIN" and "Victory" or s.outcome=="LOSE" and "Defeat" or "RollLand") end end
 if s.phase=="showdown" and s.revealedRows~=lastCategory then lastCategory=s.revealedRows if lastCategory>0 then U.Play("CountUp") end end
 if old and old.turnId~=s.turnId then selected=nil lastTick=nil end
 local preserve=old and old.phase=="turn" and s.phase=="turn" and old.card and s.card and old.turnId==s.turnId and old.rollSerial==s.rollSerial
 if not preserve then rollGeneration+=1 if not s.card then shownKey=nil end end
 if U.current~="Match" then U.Open("Match") end
 draw(preserve)
 end
end
return M
