-- StarterPlayer/StarterPlayerScripts/ClientMain/RewardFlow (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local C=require(RS.Shared.Config)
local F={queue={},running=false}
local U
local function point(o) local a=o.AbsolutePosition+o.AbsoluteSize/2 return a end
local function localPoint(p) local s=U.canvas.AbsoluteSize return (p-U.canvas.AbsolutePosition)/Vector2.new(math.max(s.X,1),math.max(s.Y,1)) end
local function fly(key,source,target,color,done,card)
 local f=card and U.Card(U.canvas,card,UDim2.fromOffset(90,120),nil,true) or U.Icon(U.canvas,key,UDim2.fromOffset(52,52),nil,color) f.AnchorPoint=Vector2.new(.5,.5) f.ZIndex=40
 local a=localPoint(source) local b=localPoint(point(target))
 local mid=(a+b)/2+Vector2.new(0,-.14)
 local start=os.clock()
 while f.Parent and os.clock()-start<C.RewardFX.CoinFlightTime do
 local t=math.clamp((os.clock()-start)/C.RewardFX.CoinFlightTime,0,1)
 local p=a*(1-t)^2+mid*2*(1-t)*t+b*t*t
 f.Position=UDim2.fromScale(p.X,p.Y) f.Size=card and UDim2.fromOffset(90-65*t,120-95*t) or UDim2.fromOffset(52-28*t,52-28*t)
 task.wait()
 end
 f:Destroy() if done then done() end
end
local function punch(o) local s=o:FindFirstChildOfClass("UIScale") or U.New("UIScale",o,{Name="RewardPunch"}) s.Scale=1.25 U.Tween(s,.18,{Scale=1},Enum.EasingStyle.Back) end
function F.Start(ui) U=ui end
function F.Discovery(card,source)
 local target=U.buttons.Collection if not target then return end
 U.Play("NewCard") task.spawn(function() fly("Collection",source or point(U.canvas),target,C.UI.Purple,function() punch(target) U.Play("Coin") end,card) end)
end
function F.Push(event)
 table.insert(F.queue,event) if F.running then return end F.running=true
 task.spawn(function()
 while #F.queue>0 do
 local e=table.remove(F.queue,1) local r=e.reward or {} local old=e.oldProfile or U.profile local new=e.profile or U.profile
 if old and new then
 U.SetCounters(old)
 local origin=e.source and typeof(e.source)=="Vector2" and e.source or point(U.canvas)
 local n=math.max(0,(new.coins or 0)-(old.coins or 0))
 if n>0 then
 local count=math.min(C.RewardFX.MaximumCoinTokens,n) local landed=0
 local label=U.Text(U.canvas,"+"..C.FormatNumber(n),UDim2.fromOffset(130,45),UDim2.fromScale(.45,.43),C.UI.Gold) label.ZIndex=40
 for i=1,count do task.spawn(function() fly("Coin",origin+Vector2.new(math.random(-30,30),math.random(-20,20)),U.coinIcon,C.UI.Gold,function()
 landed+=1 U.coins.Text=C.FormatNumber(old.coins+math.floor(n*landed/count)) U.Play("Coin",1+landed/count*.55) punch(U.coinIcon)
 end) end) task.wait(C.RewardFX.CoinStagger) end
 task.wait(C.RewardFX.CoinFlightTime+.06) label:Destroy()
 end
 if new.xp>old.xp then fly("XP",origin,U.xp,C.UI.Blue,function() U.Play("XP") punch(U.xp) end)
 local t=os.clock() while os.clock()-t<.65 do local progress=math.clamp((os.clock()-t)/.65,0,1) U.SetCounters({coins=new.coins,xp=old.xp+(new.xp-old.xp)*progress}) task.wait(.04) end
 if new.level>old.level then U.Play("LevelUp") punch(U.xp) end end
 U.SetCounters(new)
 end
 local target=nil
 if r.chair or r.tableSkin or r.winEffect then target="Inventory" elseif next(r.powerups or {}) or (r.luckSeconds or 0)>0 then target="Shop" elseif (r.paidSpins or 0)>0 then target="LuckySpin" elseif (r.paidCrates or 0)>0 then target="Inventory" elseif r.title then target="Titles" end
 if target and U.buttons[target] then task.spawn(function() fly(target,point(U.canvas),U.buttons[target],C.UI.Purple,function() punch(U.buttons[target]) U.Play("Purchase") end) end) end
 end
 F.running=false U.SetCounters(U.profile)
 end)
end
return F
