-- StarterPlayer/StarterPlayerScripts/ClientMain/MatchUI (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local P=game:GetService("Players").LocalPlayer
local C,G,R=require(RS.Shared.Config),require(RS.Shared.Girls),require(RS.Shared.Remotes)
local M={}
function M.Start(U,flow)
 local panel=U.Panel("Match","MATCH",C.UI.Accent,UDim2.fromOffset(1100,735))
 local state=nil
 local serial=nil
 local generation=0
 local selectedPower=nil
 local cardFrame
 local lastTick
 local body=panel.content
 local function request(action,args) local r=U.Request(action,args) if r.ok then return true end return false end
 local function render()
 if not state or state.phase=="idle" then if U.current=="Match" then U.Close("Match") end return end
 generation+=1 local gen=generation
 U.Clear(body)
 local mode=state.mode or 1
 local title=U.Text(body,mode.."V"..mode.."   •   "..string.upper(state.phase),UDim2.new(1,0,0,33),nil,C.UI.Gold)
 local timer=U.Text(body,"",UDim2.fromOffset(100,42),UDim2.new(.5,-50,0,35),C.UI.Gold)
 if state.phase=="queue" or state.phase=="countdown" then
 U.Text(body,state.phase=="queue" and "WAITING FOR PLAYERS" or "OPPONENT FOUND!",UDim2.new(1,0,0,115),UDim2.fromOffset(0,180),C.UI.Gold)
 U.Button(body,"LEAVE",UDim2.fromOffset(200,55),UDim2.new(.5,-100,1,-70),C.UI.Raised,function() request(R.Actions.LeaveMatch,{}) end)
 else
 local slots=state.slots or {}
 local own=slots[state.ownSlot or 0]
 local ownTurn=state.phase=="turn" and state.activeSlot==state.ownSlot and not (own and own.afk)
 local rolling=state.card and state.rollSerial~=serial
 local cardArea=U.New("Frame",body,{Size=UDim2.fromOffset(230,340),Position=UDim2.new(.5,-115,0,96),BackgroundTransparency=1})
 if state.card and ownTurn then
 local card=state.card
 local function show(c) if cardFrame then cardFrame:Destroy() end cardFrame=U.Card(cardArea,c,UDim2.fromScale(1,1),nil,true) end
 if rolling then
 serial=state.rollSerial
 task.spawn(function()
 local duration=state.rollDuration or C.RollDuration
 local t=os.clock() local delay=.045
 while generation==gen and os.clock()-t<duration do
 show(G.CopyCard(G.NormalPool[math.random(1,#G.NormalPool)]))
 U.Play("RollTick",1+math.random()*.2)
 task.wait(delay) delay=math.min(.32,delay*1.15)
 end
 if generation~=gen then return end
 show(card) U.Play(card.rarity=="Common" or card.rarity=="Rare" or card.rarity=="Epic" and "RollLand" or card.rarity)
 U.Play("RollLand")
 if G.IsRare(card) then
 local stroke=U.New("UIStroke",panel.frame,{Thickness=12,Color=C.Rarities[card.rarity].color}) U.Tween(stroke,.55,{Transparency=1}) task.delay(.6,function() stroke:Destroy() end)
 end
 if card.corrupted then
 local red=U.Text(cardFrame,"⚠",UDim2.fromScale(.8,.45),UDim2.fromScale(.15,.16),Color3.fromRGB(255,55,80)) red.TextTransparency=.3
 local blue=U.Text(cardFrame,"⚠",UDim2.fromScale(.8,.45),UDim2.fromScale(.09,.14),Color3.fromRGB(50,220,255)) blue.TextTransparency=.3
 for _=1,8 do if generation~=gen then break end cardFrame.Rotation=math.random(-5,5) task.wait(.035) end
 if generation==gen then cardFrame.Rotation=0 red:Destroy() blue:Destroy() end
 end
 if state.newCard then
 local stamp=U.Text(cardFrame,"NEW!",UDim2.fromScale(.8,.22),UDim2.fromScale(.1,.33),C.UI.Gold) stamp.Rotation=-14 stamp.TextStrokeTransparency=0
 flow.Discovery(card,cardFrame.AbsolutePosition+cardFrame.AbsoluteSize/2)
 end
 end)
 else show(card) end
 else U.Text(cardArea,state.phase=="result" and "SHOWDOWN" or "WAITING FOR TURN",UDim2.fromScale(1,1),nil,C.UI.MutedText) end
 if state.preview and ownTurn then U.Text(body,"NEXT: "..state.preview.name,UDim2.fromOffset(230,28),UDim2.new(.5,-115,0,443),C.UI.Purple) end
 local function makeSide(team,x)
 local side=U.New("Frame",body,{Size=UDim2.fromOffset(395,480),Position=UDim2.fromOffset(x,84),BackgroundTransparency=1})
 local col=team==1 and C.UI.Blue or C.UI.Accent
 local list={}
 for index,p in ipairs(slots) do if p.team==team then table.insert(list,{index=index,p=p}) end end
 for i,item in ipairs(list) do
 local p,index=item.p,item.index
 local h=math.floor(470/math.max(#list,1))
 local f=U.New("Frame",side,{Size=UDim2.new(1,0,0,h-6),Position=UDim2.fromOffset(0,(i-1)*h),BackgroundColor3=C.UI.Secondary,BorderSizePixel=0}) U.Round(f,10)
 U.Text(f,(index==state.activeSlot and "▶ " or "")..p.name..(p.bot and " [BOT]" or p.afk and " [AWAY]" or ""),UDim2.new(1,0,0,28),nil,col)
 local rh=math.floor((h-37)/5)
 for j,k in ipairs(C.StatOrder) do
 local row=p.rows and p.rows[k]
 local val=row and (row.value or 0)
 if state.phase=="showdown" and (state.revealedRows or 0)<j then val=row and 0 or nil end
 local t=k.."   "..(row and (row.card.name.."   "..tostring(val)..(row.locked and "  🔒" or "")) or "—")
 local b=U.Button(f,t,UDim2.new(1,-12,0,rh-2),UDim2.fromOffset(6,28+(j-1)*rh),row and C.UI.Raised or C.UI.Panel,function()
 if not ownTurn then return end
 if selectedPower=="STEAL" and index~=state.ownSlot then if request(R.Actions.Powerup,{key="STEAL",stat=k,targetSlot=index,turnId=state.turnId}) then selectedPower=nil U.Play("Steal") end
 elseif index==state.ownSlot then
 if selectedPower=="LOCK" then if request(R.Actions.Powerup,{key="LOCK",stat=k,turnId=state.turnId}) then selectedPower=nil U.Play("Lock") end
 elseif not row and state.card then if request(R.Actions.PlaceCard,{stat=k,turnId=state.turnId}) then U.Play("PlaceCard") end end
 end end)
 b.TextColor3=C.StatColors[k]
 if ownTurn and index==state.ownSlot and not row and not (U.profile and U.profile.tutorialSeen) then local a=U.Text(b,"➤",UDim2.fromOffset(26,rh-2),UDim2.new(1,-28,0,0),C.UI.Gold) U.Tween(a,.55,{Position=UDim2.new(1,-45,0,0)}) end
 end end
 end
 makeSide(1,0) makeSide(2,body.AbsoluteSize.X>0 and 672 or 672)
 if state.phase=="turn" then
 for i,key in ipairs(C.PowerupOrder) do
 local used=state.uses and state.uses[key] or 0
 local count=U.profile and U.profile.powerups[key] or 0
 U.Button(body,key.."  "..count.."  ("..used..")",UDim2.fromOffset(240,44),UDim2.fromOffset(15+(i-1)*255,578),selectedPower==key and C.Powerups[key].color or C.UI.Raised,function()
 if not ownTurn then return end
 if key=="LOCK" or key=="STEAL" then selectedPower=selectedPower==key and nil or key render() else
 if request(R.Actions.Powerup,{key=key,turnId=state.turnId}) then U.Play(key=="REROLL" and "Reroll" or "Reveal") end end end)
 end
 elseif state.phase=="showdown" or state.phase=="result" then
 local scores=state.teamScores or {0,0}
 U.Text(body,string.format("%.1f    VS    %.1f",scores[1] or 0,scores[2] or 0),UDim2.fromOffset(440,70),UDim2.new(.5,-220,0,465),C.UI.Gold)
 if state.phase=="result" then
 local grade=C.GetGrade(state.personalScore or 0)
 title.Text=(state.outcome or "DRAW").."   •   "..grade
 U.Button(body,"REMATCH",UDim2.fromOffset(260,55),UDim2.new(.5,-270,1,-58),C.UI.Green,function() request(R.Actions.Rematch,{}) end)
 U.Button(body,"LEAVE",UDim2.fromOffset(260,55),UDim2.new(.5,10,1,-58),C.UI.Raised,function() request(R.Actions.LeaveMatch,{}) end)
 end end
 end
 task.spawn(function()
 while generation==gen and state and state.deadline do
 local n=math.max(0,math.ceil(state.deadline-workspace:GetServerTimeNow()))
 timer.Text=tostring(n)
 if n<=3 and n>0 and lastTick~=n then lastTick=n U.Play("TimerTick") end task.wait(.1)
 end end)
 end
 function M.Update(s)
 if type(s)~="table" then return end
 local prev=state and state.phase state=s
 if s.phase=="idle" then generation+=1 U.inMatch=false if U.current=="Match" then U.Close("Match") end return end
 U.inMatch=true
 if prev~=s.phase then if s.phase=="countdown" then U.Play("MatchFound") elseif s.phase=="showdown" then U.Play("CountUp") elseif s.phase=="result" then U.Play(s.outcome=="WIN" and "Victory" or "Defeat") end end
 if U.current~="Match" and (prev~=s.phase or s.phase=="turn") then U.Open("Match") end
 render()
 end
end
return M
