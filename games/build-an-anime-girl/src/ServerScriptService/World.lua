-- ServerScriptService/World (Script)
local RS=game:GetService("ReplicatedStorage")
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local Players=game:GetService("Players")
local S=RS:WaitForChild("Shared")
local C,H,R=require(S.Config),require(S.Chairs),require(S.Remotes)
local W=C.World
local V=Vector3.new
local rgb=Color3.fromRGB
local CF=CFrame.new
local M=Enum.Material
local rng=Random.new(251225)
local old=workspace:FindFirstChild(W.FolderName)
if old then old:Destroy() end
local bp=workspace:FindFirstChild("Baseplate")
if bp and bp:IsA("BasePart") then bp:Destroy() end
local defaultSpawn=workspace:FindFirstChild("SpawnLocation")
if defaultSpawn and defaultSpawn:IsA("SpawnLocation") then defaultSpawn:Destroy() end
local world=Instance.new("Folder") world.Name=W.FolderName world.Parent=workspace
world:SetAttribute("Ready",false)
local function folder(name,parent)
 local f=Instance.new("Folder") f.Name=name f.Parent=parent or world return f
end
local scenery=folder("Scenery")
local tables=folder("Tables")
local boards=folder("Boards")
local pads=folder("DonationPads")
local interact=folder("Interactions")
local lights=folder("Lights")
local treeFolder=folder("ChristmasTree")
local showroom=folder("Showroom")
local function part(parent,name,size,cf,color,mat,shape,collide)
 local p=Instance.new("Part") p.Name=name p.Size=size p.CFrame=typeof(cf)=="CFrame" and cf or CF(cf)
 p.Color=color p.Material=mat or M.SmoothPlastic p.Shape=shape or Enum.PartType.Block
 p.Anchored=true p.CanCollide=collide~=false p.CanTouch=collide~=false p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent return p
end
local function cylinder(parent,name,radius,height,position,color,mat,collide)
 return part(parent,name,V(height,radius*2,radius*2),CF(position)*CFrame.Angles(0,0,math.pi/2),color,mat,Enum.PartType.Cylinder,collide)
end
local function ball(parent,name,size,pos,color,mat,collide)
 return part(parent,name,typeof(size)=="number" and V(size,size,size) or size,pos,color,mat,Enum.PartType.Ball,collide)
end
local function beam(parent,name,a,b,width,color,mat)
 local distance=(b-a).Magnitude
 return part(parent,name,V(width,width,distance),CFrame.lookAt((a+b)/2,b),color,mat,nil,false)
end
local function light(parent,color,brightness,range)
 local l=Instance.new("PointLight") l.Color=color l.Brightness=brightness l.Range=range l.Shadows=false l.Parent=parent return l
end
local function round(parent,radius)
 local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,radius or 12) c.Parent=parent
end
local function text(parent,name,value,pos,size,color,font)
 local t=Instance.new("TextLabel") t.Name=name t.Position=pos t.Size=size t.BackgroundTransparency=1 t.Text=value t.TextColor3=color or C.UI.Text t.Font=font or C.UI.Font t.TextScaled=true t.TextWrapped=true t.Parent=parent return t
end
local function surface(parent,name,canvas,face)
 local g=Instance.new("SurfaceGui") g.Name=name g.Face=face or Enum.NormalId.Front g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize g.CanvasSize=canvas g.LightInfluence=0 g.Parent=parent return g
end
local function sign(parent,name,pos,size,label,color,look)
 local cf=CFrame.lookAt(pos,look or (pos+V(0,0,1)))
 local p=part(parent,name,V(size.X,size.Y,.4),cf,C.UI.Panel,M.SmoothPlastic,nil,false)
 local gui=surface(p,"Sign",Vector2.new(800,180))
 text(gui,"Title",label,UDim2.fromScale(.03,.08),UDim2.fromScale(.94,.84),color,C.UI.BigFont)
 return p
end
local function prompt(parent,name,action,object,callback)
 local p=Instance.new("ProximityPrompt") p.Name=name p.ActionText=action p.ObjectText=object p.HoldDuration=0 p.MaxActivationDistance=10 p.RequiresLineOfSight=false p.Parent=parent
 if callback then p.Triggered:Connect(callback) end return p
end
local twinkles={}
local palette={rgb(255,75,90),rgb(90,255,145),rgb(255,214,95),rgb(95,185,255),rgb(255,140,220)}
local function bulb(parent,pos,color,size)
 local p=ball(parent,"Bulb",size or .32,pos,color,M.Neon,false)
 table.insert(twinkles,{part=p,color=color,phase=rng:NextNumber(0,math.pi*2)})
 return p
end
local function stringLights(parent,a,b,count,sag)
 local previous=a
 for i=1,count do
 local t=i/count local p=a:Lerp(b,t)-V(0,math.sin(t*math.pi)*sag,0)
 beam(parent,"Wire",previous,p,.07,rgb(35,45,49),M.Metal)
 bulb(parent,p,palette[(i-1)%#palette+1],.3) previous=p
 end
end
local function gift(parent,pos,size,color,ribbon)
 local m=Instance.new("Model") m.Name="Gift" m.Parent=parent
 part(m,"Box",size,CF(pos),color,M.SmoothPlastic)
 part(m,"Lid",V(size.X+.12,.16,size.Z+.12),pos+V(0,size.Y/2,0),color:Lerp(rgb(255,255,255),.12))
 part(m,"RibbonX",V(size.X+.14,.08,size.Z*.18),pos+V(0,size.Y/2+.11,0),ribbon,M.Metal,nil,false)
 part(m,"RibbonZ",V(size.X*.18,.08,size.Z+.14),pos+V(0,size.Y/2+.11,0),ribbon,M.Metal,nil,false)
 part(m,"FrontRibbon",V(size.X*.18,size.Y,.06),pos+V(0,0,size.Z/2+.04),ribbon,M.Metal,nil,false)
 part(m,"SideRibbon",V(.06,size.Y,size.Z*.18),pos+V(size.X/2+.04,0,0),ribbon,M.Metal,nil,false)
 for _,s in ipairs({-1,1}) do part(m,"Bow",V(size.X*.32,.18,size.Z*.24),CF(pos+V(s*size.X*.15,size.Y/2+.25,0))*CFrame.Angles(0,s*.4,s*.25),ribbon,M.Metal,nil,false) end
 return m
end
-- Lighting and atmospheric backdrop.
Lighting.ClockTime=W.ClockTime Lighting.Brightness=W.Brightness
Lighting.Ambient=rgb(85,96,140) Lighting.OutdoorAmbient=rgb(95,115,165)
Lighting.EnvironmentDiffuseScale=.5 Lighting.EnvironmentSpecularScale=.8
Lighting.GlobalShadows=true Lighting.FogColor=rgb(40,61,105) Lighting.FogStart=115 Lighting.FogEnd=350
for _,n in ipairs({"ChristmasAtmosphere","ChristmasColor","ChristmasBloom"}) do local v=Lighting:FindFirstChild(n) if v then v:Destroy() end end
local atmosphere=Instance.new("Atmosphere") atmosphere.Name="ChristmasAtmosphere" atmosphere.Density=.22 atmosphere.Offset=.15 atmosphere.Color=rgb(162,192,240) atmosphere.Decay=rgb(54,65,115) atmosphere.Glare=0 atmosphere.Haze=1.2 atmosphere.Parent=Lighting
local cc=Instance.new("ColorCorrectionEffect") cc.Name="ChristmasColor" cc.Brightness=.025 cc.Contrast=.08 cc.Saturation=.08 cc.TintColor=rgb(225,236,255) cc.Parent=Lighting
local bloom=Instance.new("BloomEffect") bloom.Name="ChristmasBloom" bloom.Intensity=.12 bloom.Size=18 bloom.Threshold=1.5 bloom.Parent=Lighting
-- Plaza ground and colored pathways.
part(scenery,"SnowGround",W.GroundSize,V(0,0,0),W.SnowColor,M.Snow)
part(scenery,"MainPath",V(12,.14,150),V(0,1.07,10),rgb(184,207,228),M.SmoothPlastic)
part(scenery,"CrossPath",V(145,.14,10),V(0,1.08,12),rgb(184,207,228),M.SmoothPlastic)
for x=-90,90,15 do
 for _,z in ipairs({-91,91}) do part(scenery,"SnowBorder",V(14,.4,2),V(x,1.15,z),rgb(208,226,244),M.Snow) end
end
local spawn=Instance.new("SpawnLocation") spawn.Name="ChristmasSpawn" spawn.Size=V(12,1,8) spawn.CFrame=CFrame.lookAt(V(W.SpawnPosition.X,1.5,W.SpawnPosition.Z),V(0,1.5,-12)) spawn.Anchored=true spawn.Neutral=true spawn.Duration=0 spawn.Transparency=1 spawn.CanCollide=false spawn.Parent=world
local spawnCF=spawn.CFrame
local function faceSpawn(pl)
 pl.CharacterAdded:Connect(function(ch)
 local root=ch:WaitForChild("HumanoidRootPart",10)
 if root then ch:PivotTo(spawnCF+V(0,3,0)) end
 end)
end
Players.PlayerAdded:Connect(faceSpawn)
for _,pl in ipairs(Players:GetPlayers()) do faceSpawn(pl) end
sign(scenery,"Welcome",V(0,9,73),Vector2.new(24,4),"BUILD AN ANIME GIRL",rgb(255,115,175))
sign(scenery,"Season",V(0,6.4,73),Vector2.new(14,2),"CHRISTMAS EDITION",rgb(255,225,125))
-- Lamp posts and benches.
local function lamp(pos)
 local m=folder("Lamp",lights)
 cylinder(m,"Foot",.7,.35,pos+V(0,.175,0),rgb(39,48,65),M.Metal)
 cylinder(m,"Pole",.16,7.5,pos+V(0,3.75,0),rgb(39,48,65),M.Metal)
 part(m,"LanternFrame",V(1.25,1.55,1.25),pos+V(0,8,0),rgb(45,50,65),M.Metal)
 local glow=part(m,"Lantern",V(1.08,1.25,1.08),pos+V(0,8,0),W.WarmLight,M.Neon,nil,false)
 part(m,"Cap",V(1.55,.23,1.55),pos+V(0,8.85,0),rgb(43,49,61),M.Metal)
 light(glow,W.WarmLight,2,19)
end
local function bench(pos,rotation)
 local cf=CF(pos)*CFrame.Angles(0,rotation or 0,0)
 local m=folder("Bench",scenery)
 for _,x in ipairs({-2.2,2.2}) do part(m,"Leg",V(.4,1.45,1.8),cf*CF(x,.72,0),rgb(45,50,65),M.Metal) end
 for i=0,3 do part(m,"Slat",V(5.5,.22,.43),cf*CF(0,1.55,-.72+i*.48),rgb(134,84,52),M.WoodPlanks) end
 for i=0,2 do part(m,"Back",V(5.5,.42,.22),cf*CF(0,2+i*.47,.88),rgb(134,84,52),M.WoodPlanks) end
end
for _,x in ipairs({-72,-43,-18,18,43,72}) do for _,z in ipairs({-75,48,76}) do lamp(V(x,1,z)) end end
for _,x in ipairs({-18,18,-75,75}) do bench(V(x,1,60),x<0 and .3 or -.3) end
-- Pine trees, layered tapered foliage made from overlapping radial wedges.
local function pine(parent,pos,height,decorated)
 local m=folder("Pine",parent)
 local trunkColor=rgb(95,57,35)
 cylinder(m,"Trunk",height*.055,height*.72,pos+V(0,height*.36,0),trunkColor,M.Wood)
 for tier=1,5 do
 local t=(tier-1)/5
 local radius=height*(.25-.17*t)
 local y=height*(.24+.13*(tier-1))
 for i=1,10 do
 local angle=i*math.pi/5
 local off=V(math.cos(angle)*radius*.43,0,math.sin(angle)*radius*.43)
 local leaf=Instance.new("WedgePart") leaf.Name="Branch" leaf.Size=V(radius*.85,height*.29,radius*1.1)
 leaf.CFrame=CFrame.lookAt(pos+V(0,y,0)+off,pos+V(0,y,0))*CFrame.Angles(0,math.pi,0)
 leaf.Color=rgb(25+4*tier,82+8*tier,63+5*tier) leaf.Material=M.SmoothPlastic leaf.Anchored=true leaf.CanCollide=false leaf.Parent=m
 if i%2==0 then
 local snow=leaf:Clone() snow.Name="SnowCap" snow.Size=Vector3.new(leaf.Size.X*.87,leaf.Size.Y*.3,leaf.Size.Z*.86) snow.CFrame=leaf.CFrame+V(0,height*.09,0) snow.Color=W.SnowColor snow.Material=M.Snow snow.Parent=m
 end
 if decorated then bulb(m,pos+V(math.cos(angle)*radius*.96,y-height*.07,math.sin(angle)*radius*.96),palette[(i+tier)%5+1],height*.025) end
 end
 end
 return m
end
for i=-5,5 do
 for _,z in ipairs({-104,104}) do pine(scenery,V(i*19+rng:NextNumber(-3,3),1,z+rng:NextNumber(-3,3)),rng:NextNumber(13,23),i%2==0) end
end
for i=-4,4 do
 for _,x in ipairs({-104,104}) do pine(scenery,V(x+rng:NextNumber(-3,3),1,i*21),rng:NextNumber(12,22),i%2==0) end
end
for _,pos in ipairs({V(-26,1,-4),V(26,1,-4),V(-83,1,-57),V(83,1,-57),V(-81,1,29),V(81,1,29)}) do pine(scenery,pos,12,true) end
-- Central Christmas tree on raised circular snow platform.
local center=W.TreePosition
cylinder(treeFolder,"Platform",15,.55,center+V(0,.275,0),rgb(171,200,222),M.SmoothPlastic)
cylinder(treeFolder,"SnowTop",14.7,.16,center+V(0,.63,0),W.SnowColor,M.Snow)
pine(treeFolder,center+V(0,.7,0),W.TreeHeight,true)
local starPos=center+V(0,W.TreeHeight+1.6,0)
local star=part(treeFolder,"StarCore",V(1.6,1.6,.65),CF(starPos)*CFrame.Angles(0,0,math.pi/4),rgb(255,224,85),M.Neon,nil,false)
for i=1,5 do local a=i*math.pi*2/5+math.pi/2 local d=V(math.cos(a),math.sin(a),0) part(treeFolder,"StarRay",V(.58,2.15,.6),CF(starPos+d*1.05)*CFrame.Angles(0,0,a-math.pi/2),rgb(255,224,85),M.Neon,nil,false) end
light(star,rgb(255,224,85),2.5,28)
local fireworks=Instance.new("Attachment") fireworks.Name="FireworksOrigin" fireworks.Parent=star
for i=1,18 do local a=i*math.pi*2/18 local s=rng:NextNumber(1.6,3.1) gift(treeFolder,center+V(math.cos(a)*11,s/2+.75,math.sin(a)*11),V(s,s,s),palette[i%5+1],rgb(255,222,90)) end
-- Six match tables; functional Seat objects face each other across each top.
local function makeSeat(m,slot,cf)
 local seat=Instance.new("Seat") seat.Name="Seat"..slot seat.Size=V(2.3,.35,2.2) seat.CFrame=cf*CF(0,1.62,0)
 seat.Anchored=true seat.Transparency=1 seat.CanCollide=true seat.Disabled=false
 seat:SetAttribute("Slot",slot) seat:SetAttribute("TableId",m:GetAttribute("TableId")) seat:SetAttribute("ChairId",C.StartingChair)
 seat.Parent=m
 local visual=H.BuildModel(C.StartingChair,m,cf) visual.Name="ChairVisual"..slot
 return seat
end
local function tableModel(index,pos)
 local m=Instance.new("Model") m.Name="Table"..index m:SetAttribute("TableId",index) m:SetAttribute("State","Idle") m.Parent=tables
 part(m,"Platform",V(12,.18,12),pos+V(0,.09,0),rgb(205,221,236),M.SmoothPlastic)
 local top=part(m,"TableTop",V(6.8,.38,4.2),pos+V(0,3.05,0),C.TableSkins.default.color,C.TableSkins.default.material)
 part(m,"TableTrim",V(7,.12,4.4),pos+V(0,2.82,0),rgb(255,185,80),M.Metal)
 for _,x in ipairs({-2.6,2.6}) do for _,z in ipairs({-1.5,1.5}) do part(m,"TableLeg",V(.4,2.8,.4),pos+V(x,1.4,z),rgb(79,49,38),M.Wood) end end
 part(m,"Runner",V(1.1,.05,4.15),pos+V(0,3.28,0),rgb(179,42,60),M.Fabric,nil,false)
 for _,s in ipairs({-1,1}) do
 local p=pos+V(s*5.1,0,0)
 makeSeat(m,s==-1 and 1 or 2,CFrame.lookAt(p,pos))
 end
 for _,x in ipairs({-5.7,5.7}) do part(m,"LightPost",V(.15,9,.15),pos+V(x,4.5,-3),rgb(59,69,79),M.Metal,nil,false) end
 stringLights(m,pos+V(-5.7,9,-3),pos+V(5.7,9,-3),13,1.1)
 local signPart=part(m,"StatusSign",V(6,.95,.2),CFrame.lookAt(pos+V(0,6.4,0),pos+V(0,6.4,1)),C.UI.Panel,M.SmoothPlastic,nil,false)
 local sg=surface(signPart,"StatusGui",Vector2.new(600,95))
 text(sg,"Status","TABLE "..index.."  •  SIT TO PLAY",UDim2.fromScale(.02,.05),UDim2.fromScale(.96,.9),rgb(115,255,170))
 local display=part(m,"SpectatorBoard",V(7.4,3.6,.16),CFrame.lookAt(pos+V(0,8.7,0),pos+V(0,8.7,1)),C.UI.Panel,M.SmoothPlastic,nil,false)
 for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
 local g=surface(display,face==Enum.NormalId.Front and "SpectatorGui" or "SpectatorGuiBack",Vector2.new(740,360),face)
 g.Enabled=false
 local bg=Instance.new("Frame") bg.Name="Panel" bg.Size=UDim2.fromScale(1,1) bg.BackgroundColor3=C.UI.Panel bg.BorderSizePixel=0 bg.Parent=g round(bg,12)
 for slot=1,2 do
 local x=(slot-1)*.5
 text(bg,"Player"..slot,"WAITING",UDim2.fromScale(x+.02,.02),UDim2.fromScale(.46,.15),slot==1 and C.UI.Blue or C.UI.Accent)
 for i,stat in ipairs(C.StatOrder) do
 local row=text(bg,"P"..slot.."_"..stat,stat.."  —",UDim2.fromScale(x+.025,.18+(i-1)*.155),UDim2.fromScale(.45,.145),C.StatColors[stat])
 row.TextXAlignment=Enum.TextXAlignment.Left
 end
 end
 end
 m.PrimaryPart=top
 return m
end
for i,pos in ipairs(W.TablePositions) do tableModel(i,pos) end
-- All four leaderboard board anchors. LeaderboardService owns actual row updates.
for key,info in pairs(C.Leaderboards) do
 local pos=W.BoardPositions[key]
 local m=Instance.new("Model") m.Name=key m:SetAttribute("BoardKey",key) m.Parent=boards
 local base=pos+V(0,15,0)
 local facing=key=="Robux" and V(0,15,30) or V(0,15,15)
 local cf=CFrame.lookAt(base,facing)
 local frame=part(m,"Frame",W.BoardSize+V(1.2,1.2,.3),cf,info.color,M.Metal)
 local panel=part(m,"Board",W.BoardSize,cf*CF(0,0,-.72),C.UI.Panel,M.SmoothPlastic)
 for _,s in ipairs({-1,1}) do part(m,"Support",V(.75,3,1),cf*CF(s*9,-14.5,0),rgb(52,57,72),M.Metal) end
 local g=surface(panel,"BoardGui",W.BoardCanvas)
 local bg=Instance.new("Frame") bg.Name="Panel" bg.BackgroundColor3=C.UI.Panel bg.BorderSizePixel=0 bg.Size=UDim2.fromScale(1,1) bg.Parent=g
 text(bg,"Title",info.title,UDim2.fromScale(.02,.015),UDim2.fromScale(.96,.09),info.color,C.UI.BigFont)
 local rows=Instance.new("Frame") rows.Name="Rows" rows.BackgroundTransparency=1 rows.Position=UDim2.fromScale(.025,.17) rows.Size=UDim2.fromScale(.95,.81) rows.Parent=bg
 for i=1,10 do
 local row=Instance.new("Frame") row.Name="Row"..i row.Position=UDim2.fromScale(0,(i-1)*.1) row.Size=UDim2.fromScale(1,.092) row.BackgroundColor3=i%2==0 and C.UI.Secondary or C.UI.Raised row.BorderSizePixel=0 row.Parent=rows round(row,10)
 text(row,"Rank",tostring(i),UDim2.fromScale(.015,.08),UDim2.fromScale(.1,.84),C.MedalColors[i] or C.UI.MutedText)
 local avatar=Instance.new("ImageLabel") avatar.Name="Avatar" avatar.BackgroundColor3=C.UI.Panel avatar.Image="" avatar.Position=UDim2.fromScale(.13,.08) avatar.Size=UDim2.fromScale(.095,.84) avatar.Parent=row round(avatar,12)
 local name=text(row,"PlayerName","—",UDim2.fromScale(.25,.08),UDim2.fromScale(.47,.84),C.UI.Text) name.TextXAlignment=Enum.TextXAlignment.Left
 text(row,"Value","—",UDim2.fromScale(.73,.08),UDim2.fromScale(.25,.84),info.color)
 end
 if key=="Robux" then
 for i,label in ipairs({"SERVER","ALL TIME"}) do
 local b=Instance.new("TextButton") b.Name=i==1 and "ServerTab" or "AllTimeTab" b.Text=label b.Font=C.UI.Font b.TextScaled=true b.TextColor3=C.UI.Text b.BackgroundColor3=i==1 and rgb(38,145,83) or C.UI.Raised b.Position=UDim2.fromScale(.12+(i-1)*.39,.115) b.Size=UDim2.fromScale(.37,.047) b.Parent=bg round(b,8)
 end
 -- Proximity prompts provide an in-world selection path without SurfaceGui input ownership.
 local tabA=part(m,"ServerSelector",V(3,.2,2),pos+V(-3,.15,4),info.color,M.Neon)
 local tabB=part(m,"AllTimeSelector",V(3,.2,2),pos+V(3,.15,4),rgb(95,120,175),M.Neon)
 prompt(tabA,"ServerPrompt","Server","Leaderboard")
 prompt(tabB,"AllTimePrompt","All Time","Leaderboard")
 end
 m.PrimaryPart=panel
end
-- Donation gifts arranged on the front side of the main board, away from tree platform.
for i,amount in ipairs(C.DonationAmounts) do
 local x=(i-4)*5.1 local pos=V(x,1,-44)
 local m=Instance.new("Model") m.Name="Donate"..amount m:SetAttribute("ProductKey","Donate"..amount) m:SetAttribute("Amount",amount) m.Parent=pads
 local col=palette[(i-1)%5+1]
 cylinder(m,"Pad",2,.3,pos+V(0,.15,0),col,M.Neon)
 local s=1.7+i*.12 gift(m,pos+V(0,s/2+.3,0),V(s,s,s),col,rgb(255,218,80))
 local anchor=part(m,"PromptAnchor",V(1,1,1),pos+V(0,2,0),col,M.SmoothPlastic,nil,false) anchor.Transparency=1
 prompt(anchor,"PurchasePrompt","Donate","R$"..C.FormatNumber(amount))
 local label=Instance.new("BillboardGui") label.Name="Price" label.Size=UDim2.fromOffset(125,45) label.StudsOffset=V(0,2.3,0) label.AlwaysOnTop=true label.MaxDistance=80 label.Parent=anchor
 text(label,"Amount","R$"..C.FormatNumber(amount),UDim2.fromScale(0,0),UDim2.fromScale(1,1),rgb(255,232,135),C.UI.BigFont).TextStrokeTransparency=.2
end
-- Walk-up lucky wheel: nine sectors represented by radial colored wedges and labels.
local wheel=Instance.new("Model") wheel.Name="LuckyWheel" wheel.Parent=interact
local wp=W.WheelPosition
cylinder(wheel,"Base",5,.5,wp+V(0,.25,0),rgb(44,55,85),M.Metal)
part(wheel,"Stand",V(1.6,5.4,1.8),wp+V(0,2.9,0),rgb(60,65,100),M.Metal)
local wheelCenter=wp+V(0,7,0)
local backing=part(wheel,"WheelDisc",V(.75,10,10),CF(wheelCenter)*CFrame.Angles(0,math.pi/2,0),rgb(50,32,75),M.Metal,Enum.PartType.Cylinder)
local face=part(wheel,"WheelFace",V(9.8,9.8,.14),CFrame.lookAt(wheelCenter+V(0,0,.47),wheelCenter+V(0,0,1)),C.UI.Panel,M.SmoothPlastic,nil,false)
face.Transparency=1
local wg=surface(face,"WheelGui",Vector2.new(900,900))
local disc=Instance.new("Frame") disc.Name="Disc" disc.Size=UDim2.fromScale(1,1) disc.BackgroundColor3=rgb(45,34,68) disc.BorderSizePixel=0 disc.Parent=wg local circle=Instance.new("UICorner") circle.CornerRadius=UDim.new(.5,0) circle.Parent=disc
local wheelStroke=Instance.new("UIStroke") wheelStroke.Thickness=15 wheelStroke.Color=rgb(255,215,75) wheelStroke.Parent=disc
for i,prize in ipairs(C.SpinPrizes) do
 local a=(i-1)*math.pi*2/#C.SpinPrizes
 local tile=Instance.new("Frame") tile.Name="Prize"..i tile.AnchorPoint=Vector2.new(.5,.5) tile.Position=UDim2.fromScale(.5+math.cos(a)*.32,.5+math.sin(a)*.32) tile.Size=UDim2.fromScale(.24,.14) tile.BackgroundColor3=C.Rarities[prize.rarity].color tile.Rotation=math.deg(a)+90 tile.Parent=disc round(tile,16)
 text(tile,"Prize",prize.name,UDim2.fromScale(.04,.05),UDim2.fromScale(.92,.9),rgb(255,255,255))
end
local hub=Instance.new("Frame") hub.Size=UDim2.fromScale(.23,.23) hub.Position=UDim2.fromScale(.385,.385) hub.BackgroundColor3=rgb(255,205,65) hub.Parent=disc local hc=Instance.new("UICorner") hc.CornerRadius=UDim.new(.5,0) hc.Parent=hub
text(hub,"Spin","SPIN",UDim2.fromScale(.05,.05),UDim2.fromScale(.9,.9),C.UI.Panel,C.UI.BigFont)
sign(wheel,"Header",wp+V(0,13,0),Vector2.new(12,2.2),"LUCKY SPIN",rgb(255,215,75))
prompt(backing,"SpinPrompt","Open","Lucky Spin",function(pl) R.Send(pl,"WorldInteraction",{menu="LuckySpin"}) end)
-- Chair showroom with featured rare chairs on raised pedestals.
local sp=W.ShowroomPosition
part(showroom,"Floor",V(27,.22,15),sp+V(0,.11,0),rgb(53,65,91),M.SmoothPlastic)
sign(showroom,"Header",sp+V(0,8,-5),Vector2.new(23,2.5),"CHAIR SHOWROOM",rgb(205,145,255))
for i,id in ipairs({"golden","aurora","celestial","santa_secret","void_secret"}) do
 local p=sp+V((i-3)*5.1,0,0)
 local c=H.Get(id)
 cylinder(showroom,"Pedestal"..i,2.2,.7,p+V(0,.35,0),rgb(36,43,65),M.Metal)
 cylinder(showroom,"PedestalTrim"..i,2.25,.12,p+V(0,.75,0),c.trim,M.Neon)
 local visual=H.BuildModel(id,showroom,CFrame.lookAt(p+V(0,.82,0),p+V(0,.82,1))) visual.Name=id
 sign(showroom,"Label"..i,p+V(0,1.15,2.6),Vector2.new(4.6,1.15),c.name,c.trim)
end
local shopAnchor=part(showroom,"ShopAnchor",V(4,.25,3),sp+V(0,.15,6),rgb(160,90,255),M.Neon)
prompt(shopAnchor,"ShopPrompt","Browse","Chair Collection",function(pl) R.Send(pl,"WorldInteraction",{menu="Inventory"}) end)
-- Party seating area (not ranked match seats).
local party=folder("PartyArea")
local pp=W.PartyPosition
cylinder(party,"Deck",13,.3,pp+V(0,.15,0),rgb(112,79,63),M.WoodPlanks)
sign(party,"Header",pp+V(0,8,-8),Vector2.new(18,2.4),"CHRISTMAS PARTY",rgb(255,200,100))
for _,dx in ipairs({-5.5,5.5}) do
 local p=pp+V(dx,0,0)
 cylinder(party,"PartyTable",2.5,.45,p+V(0,2.8,0),rgb(150,92,65),M.WoodPlanks)
 cylinder(party,"TableLeg",.4,2.6,p+V(0,1.3,0),rgb(78,49,36),M.Wood)
 for i=1,4 do local a=i*math.pi/2 local q=p+V(math.cos(a)*3.8,0,math.sin(a)*3.8) local cf=CFrame.lookAt(q,p)
 H.BuildModel("cocoa",party,cf)
 local seat=Instance.new("Seat") seat.Name="PartySeat" seat.Size=V(2.3,.3,2.2) seat.CFrame=cf*CF(0,1.62,0) seat.Transparency=1 seat.Anchored=true seat.Parent=party end
end
for _,x in ipairs({-10,10}) do part(party,"Post",V(.2,9,.2),pp+V(x,4.5,-7),rgb(55,65,75),M.Metal) end
stringLights(party,pp+V(-10,9,-7),pp+V(10,9,-7),24,1.6)
-- Frozen fountain with icy tiered pools and sculptural spray.
local fountain=folder("FrozenFountain")
local fp=W.FountainPosition
cylinder(fountain,"Foundation",8,.45,fp+V(0,.225,0),rgb(175,195,215),M.Concrete)
cylinder(fountain,"IcePool",7.5,.3,fp+V(0,.55,0),rgb(115,190,235),M.Ice)
for i=1,24 do local a=i*math.pi/12 local p=fp+V(math.cos(a)*7.7,.7,math.sin(a)*7.7) part(fountain,"Rim",V(2.1,.8,.9),CF(p)*CFrame.Angles(0,-a+math.pi/2,0),rgb(205,222,237),M.Concrete) end
cylinder(fountain,"Column",.8,4.1,fp+V(0,2.4,0),rgb(172,209,233),M.Ice)
cylinder(fountain,"UpperBowl",3,.45,fp+V(0,3.2,0),rgb(153,206,239),M.Ice)
cylinder(fountain,"TopBowl",1.8,.35,fp+V(0,4.6,0),rgb(180,230,255),M.Ice)
for i=1,10 do local a=i*math.pi/5 local p=fp+V(math.cos(a)*2.5,2.5,math.sin(a)*2.5) beam(fountain,"FrozenJet",fp+V(0,5.5,0),p,.15,rgb(150,230,255),M.Ice) end
ball(fountain,"IceFinial",.7,fp+V(0,5.6,0),rgb(150,225,255),M.Neon,false)
-- Ice rink edge with snowbanks, rail posts, festive lights.
local rink=folder("IceRink")
local ip=W.RinkPosition
local ice=part(rink,"Ice",V(36,.22,30),ip+V(0,.14,0),rgb(145,208,239),M.Ice)
ice.CustomPhysicalProperties=PhysicalProperties.new(.9,.035,.05,100,1)
for _,z in ipairs({-15,15}) do
 for x=-18,18,4 do part(rink,"RailPost",V(.22,2.8,.22),ip+V(x,1.4,z),rgb(55,80,105),M.Metal) bulb(rink,ip+V(x,2.9,z),palette[(x+19)%5+1],.28) end
 beam(rink,"Rail",ip+V(-18,2.1,z),ip+V(18,2.1,z),.18,rgb(70,100,130),M.Metal)
end
for _,x in ipairs({-18,18}) do for z=-12,12,4 do
 if not (x==-18 and math.abs(z)<=4) then part(rink,"RailPost",V(.22,2.8,.22),ip+V(x,1.4,z),rgb(55,80,105),M.Metal) end end end
sign(rink,"Header",ip+V(0,5,-15),Vector2.new(13,2),"ICE RINK",rgb(150,225,255))
-- Snowmen and oversized decorative gifts.
local function snowman(pos)
 local m=folder("Snowman",scenery)
 ball(m,"Body",3,pos+V(0,1.5,0),W.SnowColor,M.Snow)
 ball(m,"Chest",2.25,pos+V(0,3.35,0),W.SnowColor,M.Snow)
 ball(m,"Head",1.65,pos+V(0,4.75,0),W.SnowColor,M.Snow)
 for _,x in ipairs({-.32,.32}) do ball(m,"Eye",.16,pos+V(x,4.9,.75),rgb(35,37,43),M.SmoothPlastic,false) end
 part(m,"Carrot",V(.23,.23,.72),pos+V(0,4.65,1),rgb(255,130,40),M.SmoothPlastic,nil,false)
 cylinder(m,"HatBrim",1,.14,pos+V(0,5.45,0),rgb(30,35,45),M.SmoothPlastic)
 cylinder(m,"Hat",.62,.8,pos+V(0,5.9,0),rgb(30,35,45),M.SmoothPlastic)
 cylinder(m,"Scarf",.84,.25,pos+V(0,4.02,0),rgb(215,45,65),M.Fabric)
 for i=1,3 do ball(m,"Button",.16,pos+V(0,3.9-i*.34,1),rgb(40,45,50),M.SmoothPlastic,false) end
 for _,s in ipairs({-1,1}) do beam(m,"Arm",pos+V(s*.95,3.35,0),pos+V(s*2.1,4.2,0),.14,rgb(105,66,40),M.Wood) end
end
for _,pos in ipairs({V(-13,1,71),V(13,1,71),V(-75,1,15),V(75,1,15),V(-60,1,-78),V(65,1,-78)}) do snowman(pos) end
for i=1,12 do local x=i%2==0 and -1 or 1 local s=rng:NextNumber(1.4,2.8) gift(scenery,V(x*(17+rng:NextNumber(0,5)),1+s/2,80-i*2),V(s,s,s),palette[i%5+1],rgb(255,216,85)) end
-- Soft sky aurora, transparent elevated ribbons, also used by big-spend service.
local aurora=folder("Aurora")
for i=1,15 do
 local p=part(aurora,"Ribbon"..i,V(15,5+i*.18,.12),CF(-105+i*14,60+math.sin(i*.47)*7,-112)*CFrame.Angles(0,0,math.cos(i*.47)*.2),Color3.fromHSV(.40+i*.009,.66,1),M.Neon,nil,false)
 p.Transparency=.87 p.CastShadow=false
end
-- Fixed snow emitter anchors (client SnowFX later handles local player snow).
local snow=folder("Snow")
for _,x in ipairs({-55,0,55}) do for _,z in ipairs({-45,15,75}) do
 local anchor=part(snow,"SnowEmitter",V(50,.1,50),V(x,29,z),W.SnowColor,M.SmoothPlastic,nil,false) anchor.Transparency=1 anchor.CastShadow=false
 local e=Instance.new("ParticleEmitter") e.Name="AmbientSnow" e.Rate=18 e.Lifetime=W.SnowLifetime e.Speed=NumberRange.new(3,6) e.Acceleration=V(1,-3,0) e.EmissionDirection=Enum.NormalId.Bottom e.SpreadAngle=Vector2.new(18,18) e.Size=NumberSequence.new(.13) e.Color=ColorSequence.new(W.SnowColor) e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(.85,.2),NumberSequenceKeypoint.new(1,1)}) if C.Images.Snowflake~="" then e.Texture=C.Images.Snowflake end e.Parent=anchor
end end
-- Twinkle in batches; do not create one permanent loop per light.
task.spawn(function()
 local t=0
 while world.Parent do
 t+=.25
 for _,v in ipairs(twinkles) do if v.part.Parent then local brightness=.65+.35*(math.sin(t*1.5+v.phase)+1)/2 v.part.Color=v.color:Lerp(rgb(35,42,55),1-brightness) end end
 task.wait(.25)
 end
end)
world:SetAttribute("Ready",true)
print("[World] Christmas plaza ready: 6 match tables, 4 boards, wheel, showroom, party area, fountain, rink.")
