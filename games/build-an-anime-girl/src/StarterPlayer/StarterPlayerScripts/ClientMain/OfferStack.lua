-- StarterPlayer/StarterPlayerScripts/ClientMain/OfferStack (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local C,R=require(RS.Shared.Config),require(RS.Shared.Remotes)
local O={}
local function clock(n) n=math.max(0,math.floor(n)) return string.format("%02d:%02d:%02d",math.floor(n/3600),math.floor(n/60)%60,n%60) end
function O.Start(U)
 local rail=U.New("Frame",U.canvas,{Size=UDim2.fromOffset(124,625),Position=UDim2.new(1,-140,0,132),BackgroundTransparency=1}) U.List(rail,10)
 local tiles={}
 for i,key in ipairs(C.OfferOrder) do
 local b=U.Button(rail,"",UDim2.fromOffset(124,110),nil,C.UI.Panel,function() U.Open(key) end) b.LayoutOrder=i U.buttons[key]=b
 U.Icon(b,key,UDim2.fromOffset(63,63),UDim2.fromOffset(30,2),({C.UI.Purple,C.UI.Gold,C.UI.Accent,C.UI.Green,C.UI.Gold})[i])
 U.Text(b,({LuckySpin="LUCKY SPIN",StarterPack="STARTER",TinyDeal="R$3 DEAL",FreeRewards="FREE GIFTS",AllPasses="ALL PASSES"})[key],UDim2.fromOffset(120,20),UDim2.fromOffset(2,65))
 local timer=U.Text(b,"",UDim2.fromOffset(120,20),UDim2.fromOffset(2,85),C.UI.Gold)
 local badge=U.New("Frame",b,{Size=UDim2.fromOffset(14,14),Position=UDim2.new(1,-17,0,4),BackgroundColor3=C.UI.Red,Visible=false}) U.Round(badge,8)
 tiles[key]={button=b,timer=timer,badge=badge}
 end
 local wheel=U.Panel("LuckySpin","LUCKY SPIN",C.UI.Purple,UDim2.fromOffset(650,650))
 local disk=U.New("Frame",wheel.content,{Size=UDim2.fromOffset(400,400),AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,0),BackgroundColor3=C.UI.Secondary,BorderSizePixel=0}) U.Round(disk,200)
 U.New("UIStroke",disk,{Thickness=6,Color=C.UI.Gold})
 -- Equal visual wedges; the displayed weights give actual prize probabilities.
 for i=0,107 do local angle=i*2*math.pi/108 local index=math.floor((i+6)%108/12)+1 local prize=C.SpinPrizes[index] local ray=U.New("Frame",disk,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5+math.sin(angle)*.235,.5-math.cos(angle)*.235),Size=UDim2.fromOffset(13,188),Rotation=math.deg(angle),BackgroundColor3=C.Rarities[prize.rarity].color:Lerp(C.UI.Panel,.28),BorderSizePixel=0}) end
 for i,p in ipairs(C.SpinPrizes) do local a=(i-1)*math.pi*2/#C.SpinPrizes local tile=U.New("Frame",disk,{Size=UDim2.fromOffset(115,60),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5+math.sin(a)*.34,.5-math.cos(a)*.34),Rotation=math.deg(a),BackgroundColor3=C.Rarities[p.rarity].color,BorderSizePixel=0}) U.Round(tile,9) U.Text(tile,p.name.."\n"..p.weight.."%",UDim2.fromScale(.96,.9),UDim2.fromScale(.02,.05),C.UI.Panel) end
 U.Text(wheel.content,"▼",UDim2.fromOffset(45,45),UDim2.new(.5,-22,0,-16),C.UI.Gold).ZIndex=3
 local prize=U.Text(wheel.content,"",UDim2.new(1,0,0,40),UDim2.fromOffset(0,407),C.UI.Gold)
 local busy=false
 local spin=U.Button(wheel.content,"SPIN",UDim2.fromOffset(280,54),UDim2.new(.5,-140,0,454),C.UI.Purple,function()
 if busy then return end busy=true
 local r=U.Request(R.Actions.Spin,{})
 if r.ok and r.data and r.data.index then
 local idx=r.data.index local current=disk.Rotation%360 local target=(360-(idx-1)*360/#C.SpinPrizes)%360
 local tw=U.Tween(disk,3,{Rotation=disk.Rotation+1440+(target-current)%360},Enum.EasingStyle.Quint)
 local last=-1 local started=os.clock()
 while os.clock()-started<3 and disk.Parent do local n=math.floor(disk.Rotation/(360/#C.SpinPrizes)) if n~=last then U.Play("SpinTick") last=n end task.wait(.025) end
 prize.Text=C.SpinPrizes[idx].name U.Play("SpinPrize")
 end busy=false
 end)
 U.Button(wheel.content,"+1 SPIN  R$"..C.Products.ExtraSpin.price,UDim2.fromOffset(230,38),UDim2.new(.5,-115,0,512),C.UI.Raised,function() U.Request(R.Actions.BuyProduct,{key="ExtraSpin"}) end)
 local function offer(name,title,col,build)
 local p=U.Panel(name,title,col,UDim2.fromOffset(520,420))
 p.refresh=function() U.Clear(p.content) U.List(p.content,10) build(p.content) end return p
 end
 local function line(parent,txt) U.Text(parent,txt,UDim2.new(1,0,0,56)) end
 offer("StarterPack","STARTER PACK",C.UI.Gold,function(f)
 local p=U.profile if not p then return end
 if p.starterPack.purchased then line(f,"OWNED") return end
 local age=os.time()-p.firstJoin
 if age>=C.StarterPackDuration+C.StarterFinalDuration then line(f,"OFFER EXPIRED") return end
 local key=age<C.StarterPackDuration and "StarterPack" or "StarterFinal"
 local rewards=U.New("Frame",f,{Size=UDim2.new(1,0,0,150),BackgroundTransparency=1})
 for i,k in ipairs({"Inventory","Coin","REROLL"}) do U.Icon(rewards,k,UDim2.new(1/3,-12,0,100),UDim2.new((i-1)/3,6,0,0),C.UI.Gold) U.Text(rewards,({"RARE","1,000","×3"})[i],UDim2.new(1/3,-12,0,35),UDim2.new((i-1)/3,6,0,105),C.UI.Gold) end
 U.Button(f,"R$"..C.Products[key].price,UDim2.new(1,0,0,55),nil,C.UI.Gold,function() U.Request(R.Actions.BuyProduct,{key=key}) end)
 end)
 offer("TinyDeal","R$3 DEAL",C.UI.Accent,function(f) local key=C.GetDeal(os.time()) U.Icon(f,"TinyDeal",UDim2.new(1,0,0,110),nil,C.UI.Accent) line(f,C.Products[key].name) U.Button(f,"R$3",UDim2.new(1,0,0,55),nil,C.UI.Accent,function() U.Request(R.Actions.BuyProduct,{key=key}) end) end)
 offer("AllPasses","ALL PASSES",C.UI.Gold,function(f) U.Icon(f,"AllPasses",UDim2.new(1,0,0,100),nil,C.UI.Gold) line(f,"VIP  •  2x Luck  •  Extra Powerups") U.Button(f,"R$"..C.Passes.AllPasses.price,UDim2.new(1,0,0,55),nil,C.UI.Gold,function() U.Request(R.Actions.BuyPass,{key="AllPasses"}) end) end)
 local free=U.Panel("FreeRewards","FREE GIFTS",C.UI.Green,UDim2.fromOffset(580,510))
 free.refresh=function()
 U.Clear(free.content) U.List(free.content,8) local p=U.profile if not p then return end
 local d=math.floor(os.time()/86400)
 U.Button(free.content,"DAILY  •  DAY "..(p.daily.lastDay==d and p.daily.streak or (p.daily.streak%7+1)),UDim2.new(1,0,0,60),nil,C.UI.Green,function() local r=U.Request(R.Actions.ClaimDaily,{}) if r.ok then U.Play("DailyClaim") free.refresh() end end)
 for i,g in ipairs(C.PlaytimeRewards) do U.Button(free.content,math.floor(g.seconds/60).." MIN  •  "..(p.playtime.claimed[tostring(i)] and "CLAIMED" or "CLAIM"),UDim2.new(1,0,0,52),nil,C.UI.Raised,function() local r=U.Request(R.Actions.ClaimPlaytime,{index=i}) if r.ok then U.Play("DailyClaim") free.refresh() end end) end
 end
 task.spawn(function() while rail.Parent do
 local p=U.profile local now=os.time()
 if p then
 local nextSpin=math.max(0,p.spinNextAt-now)
 tiles.LuckySpin.timer.Text=nextSpin==0 and "FREE!" or clock(nextSpin) tiles.LuckySpin.badge.Visible=nextSpin==0 or p.paidSpins>0
 spin.Text=nextSpin==0 and "FREE SPIN" or ("SPIN ("..p.paidSpins..")")
 local elapsed=now-p.firstJoin local remain=C.StarterPackDuration+(elapsed>=C.StarterPackDuration and C.StarterFinalDuration or 0)-elapsed
 tiles.StarterPack.timer.Text=p.starterPack.purchased and "OWNED" or clock(remain) tiles.StarterPack.badge.Visible=not p.starterPack.purchased and remain>0 and remain<600
 local _,expires=C.GetDeal(now) tiles.TinyDeal.timer.Text=clock(expires-now)
 local ready=p.daily.lastDay~=math.floor(now/86400)
 for i,g in ipairs(C.PlaytimeRewards) do if p.playtime.seconds>=g.seconds and not p.playtime.claimed[tostring(i)] then ready=true end end
 tiles.FreeRewards.badge.Visible=ready tiles.FreeRewards.timer.Text=ready and "CLAIM!" or "DAILY"
 tiles.AllPasses.timer.Text="R$"..C.Passes.AllPasses.price
 for _,v in pairs(tiles) do v.button.Rotation=v.badge.Visible and math.sin(os.clock()*6)*2 or 0 end
 end task.wait(.5) end end)
end
return O
