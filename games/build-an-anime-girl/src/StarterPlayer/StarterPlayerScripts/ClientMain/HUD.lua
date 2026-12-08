-- StarterPlayer/StarterPlayerScripts/ClientMain/HUD (ModuleScript)
local Tween=game:GetService("TweenService")
local P=game:GetService("Players").LocalPlayer
local S=game:GetService("ReplicatedStorage").Shared
local C,R=require(S.Config),require(S.Remotes)
local U={}
local rgb=Color3.fromRGB
function U.New(class,parent,props) local o=Instance.new(class) for k,v in pairs(props or {}) do o[k]=v end o.Parent=parent return o end
function U.Round(o,r) U.New("UICorner",o,{CornerRadius=UDim.new(0,r or 12)}) end
function U.Text(parent,txt,size,pos,color) return U.New("TextLabel",parent,{Text=txt,Size=size,Position=pos or UDim2.new(),BackgroundTransparency=1,TextColor3=color or C.UI.Text,Font=C.UI.Font,TextScaled=true,TextWrapped=true}) end
function U.Tween(o,t,props,style) local tw=Tween:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props) tw:Play() return tw end
function U.Button(parent,txt,size,pos,col,fn)
 local b=U.New("TextButton",parent,{Text=txt,Size=size,Position=pos or UDim2.new(),BackgroundColor3=col or C.UI.Raised,TextColor3=C.UI.Text,Font=C.UI.Font,TextScaled=true,TextWrapped=true,AutoButtonColor=false,BorderSizePixel=0})
 U.Round(b,10)
 local scale=U.New("UIScale",b,{Scale=1})
 b.MouseEnter:Connect(function() U.Tween(scale,.1,{Scale=1.035}) U.Play("Hover") end)
 b.MouseLeave:Connect(function() U.Tween(scale,.1,{Scale=1}) end)
 b.Activated:Connect(function() U.Play("Click") if fn then task.spawn(fn) end end)
 return b
end
local glyph={Shop="▣",Inventory="▦",Collection="★",Quests="✓",Codes="#",Titles="♛",Settings="⚙",Coin="●",XP="✦",LuckySpin="◉",StarterPack="▣",TinyDeal="ϟ",FreeRewards="◆",AllPasses="♛",Donations="R$",Powerups="ϟ",Close="×",Invite="+",Group="♟",ChairCrate="▦",Arrow="➤"}
function U.Icon(parent,key,size,pos,color)
 local f=U.New("Frame",parent,{Size=size,Position=pos or UDim2.new(),BackgroundTransparency=1})
 local id=C.Images[key]
 if type(id)=="string" and id~="" then U.New("ImageLabel",f,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Image=id,ScaleType=Enum.ScaleType.Fit})
 else
 local base=U.New("Frame",f,{Size=UDim2.fromScale(.76,.78),Position=UDim2.fromScale(.12,.13),BackgroundColor3=color or C.UI.Accent,BorderSizePixel=0,Rotation=-7}) U.Round(base,12)
 U.Text(base,glyph[key] or key:sub(1,1),UDim2.fromScale(.88,.88),UDim2.fromScale(.06,.06),C.UI.Panel)
 local snow=U.New("Frame",base,{Size=UDim2.fromScale(.65,.14),Position=UDim2.fromScale(.1,-.04),BackgroundColor3=rgb(231,242,255),BorderSizePixel=0}) U.Round(snow,5)
 end return f
end
function U.Scroll(parent,pos,size)
 return U.New("ScrollingFrame",parent,{Position=pos,Size=size,BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
end
function U.List(parent,gap) return U.New("UIListLayout",parent,{Padding=UDim.new(0,gap or 8),SortOrder=Enum.SortOrder.LayoutOrder}) end
function U.Clear(parent) for _,o in ipairs(parent:GetChildren()) do o:Destroy() end end
function U.Panel(name,title,color,size)
 if U.panels[name] then return U.panels[name] end
 local f=U.New("Frame",U.canvas,{Name=name,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=size or UDim2.fromOffset(650,490),BackgroundColor3=C.UI.Panel,BorderSizePixel=0,Visible=false,ZIndex=5})
 U.Round(f,14)
 for _,v in ipairs({{UDim2.new(1,-20,0,5),UDim2.fromOffset(10,-2)},{UDim2.new(1,-20,0,5),UDim2.new(0,10,1,-3)},{UDim2.new(0,5,1,-20),UDim2.fromOffset(-2,10)},{UDim2.new(0,5,1,-20),UDim2.new(1,-3,0,10)}}) do local q=U.New("Frame",f,{Size=v[1],Position=v[2],BackgroundColor3=color,BorderSizePixel=0}) U.Round(q,3) end
 for _,x in ipairs({0,1}) do for _,y in ipairs({0,1}) do local q=U.New("Frame",f,{Size=UDim2.fromOffset(16,16),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),BackgroundColor3=color,BorderSizePixel=0}) U.Round(q,5) end end
 U.Text(f,title,UDim2.new(1,-90,0,46),UDim2.fromOffset(16,8),color)
 U.Button(f,"×",UDim2.fromOffset(42,42),UDim2.new(1,-52,0,8),C.UI.Raised,function() U.Close(name) end)
 local content=U.New("Frame",f,{Name="Content",Position=UDim2.fromOffset(16,62),Size=UDim2.new(1,-32,1,-78),BackgroundTransparency=1})
 local scale=U.New("UIScale",f,{Scale=1})
 U.panels[name]={frame=f,content=content,scale=scale}
 return U.panels[name]
end
function U.Open(name)
 if U.current and U.current~=name then U.Close(U.current) end
 local p=U.panels[name] if not p then return end
 U.current=name p.frame.Visible=true p.scale.Scale=.88 U.Tween(p.scale,.16,{Scale=1},Enum.EasingStyle.Back) U.Play("Open")
 if p.refresh then p.refresh() end
end
function U.Close(name)
 local p=U.panels[name] if not p then return end
 if U.current==name then U.current=nil end
 local tw=U.Tween(p.scale,.1,{Scale=.88}) U.Play("Close")
 tw.Completed:Connect(function() if U.current~=name then p.frame.Visible=false end end)
end
function U.Notify(msg)
 U.notice.Text=tostring(msg) U.notice.Visible=true U.noticeSerial=(U.noticeSerial or 0)+1 local n=U.noticeSerial
 task.delay(3,function() if U.noticeSerial==n then U.notice.Visible=false end end)
end
function U.Play(key,pitch) if U.audio then U.audio(key,pitch) end end
function U.Request(a,p) local r=R.Request(a,p) if not r.ok then U.Notify(r.error or "Unavailable") end return r end
function U.SetCounters(p)
 if not p then return end U.coins.Text=C.FormatNumber(p.coins)
 local l,x,max=C.GetLevel(p.xp)
 U.xp.Text="LVL "..l.."   "..math.floor(x).." / "..max U.Tween(U.fill,.15,{Size=UDim2.fromScale(x/max,1)})
end
function U.Card(parent,card,size,pos,owned)
 local r=C.Rarities[card.rarity] or C.Rarities.Common
 local f=U.New("Frame",parent,{Size=size,Position=pos or UDim2.new(),BackgroundColor3=C.UI.Secondary,BorderSizePixel=0}) U.Round(f,10)
 local stroke=U.New("UIStroke",f,{Thickness=3,Color=owned==false and C.UI.Stroke or r.color})
 if r.rainbow and owned~=false then local g=U.New("UIGradient",stroke,{Color=C.RainbowColors}) Tween:Create(g,TweenInfo.new(2,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1),{Rotation=360}):Play() end
 U.Text(f,string.rep("★",r.stars),UDim2.fromScale(.94,.1),UDim2.fromScale(.03,.02),owned==false and C.UI.MutedText or r.color)
 local art=U.New("Frame",f,{Size=UDim2.fromScale(.9,.48),Position=UDim2.fromScale(.05,.13),BackgroundColor3=owned==false and rgb(31,32,41) or card.color or r.color,BorderSizePixel=0}) U.Round(art,8)
 if owned~=false and card.imageId and card.imageId~="" then U.New("ImageLabel",art,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Image=card.imageId,ScaleType=Enum.ScaleType.Crop})
 else U.Text(art,owned==false and "?" or card.initials or "★",UDim2.fromScale(1,1),nil,owned==false and C.UI.MutedText or C.UI.Panel) end
 U.Text(f,owned==false and "???" or (card.corrupted and "⚠ " or "")..card.name,UDim2.fromScale(.94,.13),UDim2.fromScale(.03,.62))
 if owned~=false then
 U.Text(f,card.anime or "",UDim2.fromScale(.94,.08),UDim2.fromScale(.03,.75),C.UI.MutedText)
 for i,k in ipairs(C.StatOrder) do U.Text(f,tostring(card.stats[k] or 0),UDim2.fromScale(.19,.11),UDim2.fromScale(.02+(i-1)*.192,.87),C.StatColors[k]) end
 end return f
end
function U.Start(audio)
 U.audio=audio U.panels={} U.buttons={} U.profile=nil U.extra={}
 local pg=P:WaitForChild("PlayerGui")
 local gui=U.New("ScreenGui",pg,{Name="AnimeGirlHUD",ResetOnSpawn=false,IgnoreGuiInset=false,DisplayOrder=10,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 U.gui=gui
 local canvas=U.New("Frame",gui,{Name="Canvas",Size=UDim2.fromOffset(1440,900),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1})
 U.canvas=canvas
 local sc=U.New("UIScale",canvas,{Scale=1})
 local function resize() local s=gui.AbsoluteSize sc.Scale=math.max(.2,math.min(s.X/1440,s.Y/900)) end
 gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
 local hud=U.New("Frame",canvas,{Size=UDim2.fromOffset(255,90),Position=UDim2.fromOffset(20,20),BackgroundColor3=C.UI.Panel,BorderSizePixel=0}) U.Round(hud)
 U.coinIcon=U.Icon(hud,"Coin",UDim2.fromOffset(48,48),UDim2.fromOffset(8,5),C.UI.Gold)
 U.coins=U.Text(hud,"0",UDim2.fromOffset(180,40),UDim2.fromOffset(60,8),C.UI.Gold)
 local xp=U.New("Frame",hud,{Size=UDim2.fromOffset(235,24),Position=UDim2.fromOffset(10,57),BackgroundColor3=C.UI.Raised,BorderSizePixel=0}) U.Round(xp,7)
 U.fill=U.New("Frame",xp,{Size=UDim2.fromScale(0,1),BackgroundColor3=C.UI.Blue,BorderSizePixel=0}) U.Round(U.fill,7)
 U.xp=U.Text(xp,"LVL 1",UDim2.fromScale(1,1))
 local rail=U.New("Frame",canvas,{Size=UDim2.fromOffset(84,650),Position=UDim2.fromOffset(18,134),BackgroundTransparency=1}) U.List(rail,10)
 for i,key in ipairs({"Shop","Inventory","Collection","Quests","Codes","Titles","Invite"}) do
 local b=U.Button(rail,"",UDim2.fromOffset(76,72),nil,C.UI.Panel,function() U.Open(key) end)
 b.LayoutOrder=i U.Icon(b,key,UDim2.fromScale(.9,.9),UDim2.fromScale(.05,.05),({C.UI.Gold,C.UI.Blue,C.UI.Purple,C.UI.Green,C.UI.Accent,C.UI.Gold,C.UI.Blue})[i]) U.buttons[key]=b
 end
 local topGui=U.New("ScreenGui",pg,{Name="AnimeGirlTopbar",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=12,ScreenInsets=Enum.ScreenInsets.None})
 local top=U.Button(topGui,"",UDim2.fromOffset(40,40),UDim2.fromOffset(124,4),rgb(29,30,35),function() U.Open("Settings") end) U.Round(top,20)
 U.Icon(top,"Settings",UDim2.fromScale(.9,.9),UDim2.fromScale(.05,.05),C.UI.Blue) U.buttons.Settings=top
 U.notice=U.Text(canvas,"",UDim2.fromOffset(540,45),UDim2.fromOffset(450,85),C.UI.Text) U.notice.BackgroundTransparency=.15 U.notice.BackgroundColor3=C.UI.Panel U.notice.Visible=false U.notice.ZIndex=30 U.Round(U.notice)
 local settings=U.Panel("Settings","SETTINGS",C.UI.Blue,UDim2.fromOffset(440,365))
 settings.refresh=function()
 U.Clear(settings.content) U.List(settings.content,10)
 for _,k in ipairs({"music","sfx","ui","lowGraphics"}) do local enabled=U.profile and U.profile.settings[k] or false
 U.Button(settings.content,k.."  •  "..(enabled and "ON" or "OFF"),UDim2.new(1,0,0,55),nil,enabled and C.UI.Green or C.UI.Raised,function()
 local r=U.Request(R.Actions.Settings,{key=k,value=not enabled}) if r.ok and U.profile then U.profile.settings[k]=not enabled if U.onSettings then U.onSettings(U.profile.settings) end settings.refresh() end end)
 end
 end
 return U
end
return U
