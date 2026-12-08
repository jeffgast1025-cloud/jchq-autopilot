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

local interact=folder("Interactions")
local lights=folder("Lights")
local treeFolder=folder("ChristmasTree")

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
 local l=Instance.new("PointLight") l.Color=color l.Brightness=brightness l.Range=range l.Shadows=brightness>=1.5 l.Parent=parent return l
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
pcall(function() Lighting.Technology=Enum.Technology.Future end)
pcall(function() Lighting.LightingStyle=Enum.LightingStyle.Realistic end)
pcall(function() Lighting.PrioritizeLightingQuality=true end)
Lighting.ClockTime=17.1 Lighting.GeographicLatitude=35 Lighting.Brightness=2.25
Lighting.ExposureCompensation=.05
Lighting.Ambient=rgb(105,110,137) Lighting.OutdoorAmbient=rgb(125,137,165)
Lighting.EnvironmentDiffuseScale=.75 Lighting.EnvironmentSpecularScale=.8
Lighting.GlobalShadows=true Lighting.ShadowSoftness=.35 Lighting.FogColor=rgb(40,61,105) Lighting.FogStart=115 Lighting.FogEnd=350
for _,n in ipairs({"ChristmasAtmosphere","ChristmasColor","ChristmasBloom","ChristmasSky","ChristmasSunRays"}) do local v=Lighting:FindFirstChild(n) if v then v:Destroy() end end
local atmosphere=Instance.new("Atmosphere") atmosphere.Name="ChristmasAtmosphere" atmosphere.Density=.30 atmosphere.Offset=.12 atmosphere.Color=rgb(212,228,250) atmosphere.Decay=rgb(135,159,202) atmosphere.Glare=.08 atmosphere.Haze=1.35 atmosphere.Parent=Lighting
local cc=Instance.new("ColorCorrectionEffect") cc.Name="ChristmasColor" cc.Brightness=.025 cc.Contrast=.12 cc.Saturation=.12 cc.TintColor=rgb(235,242,255) cc.Parent=Lighting
local bloom=Instance.new("BloomEffect") bloom.Name="ChristmasBloom" bloom.Intensity=.09 bloom.Size=16 bloom.Threshold=2 bloom.Parent=Lighting
local sky=Instance.new("Sky") sky.Name="ChristmasSky" sky.StarCount=1000 sky.SunAngularSize=12 sky.Parent=Lighting
local rays=Instance.new("SunRaysEffect") rays.Name="ChristmasSunRays" rays.Intensity=.035 rays.Spread=.7 rays.Parent=Lighting
local clouds=workspace.Terrain:FindFirstChild("WinterClouds") if not clouds then clouds=Instance.new("Clouds") clouds.Name="WinterClouds" clouds.Parent=workspace.Terrain end clouds.Cover=.35 clouds.Density=.5 clouds.Color=rgb(220,229,245)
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
-- Three separated modes, two café tables per mode.
local function drift(parent,pos,r)
 ball(parent,"SnowDrift",V(r*2,.38,r*1.2),pos+V(0,.13,0),W.SnowColor,M.Snow,false)
end
local function makeSeat(m,slot,team,cf)
 local seat=Instance.new("Seat") seat.Name="Seat"..slot seat.Size=V(2.3,.35,2.2) seat.CFrame=cf*CF(0,1.62,0)
 seat.Anchored=true seat.Transparency=1 seat.CanCollide=true seat.Disabled=false
 seat:SetAttribute("Slot",slot) seat:SetAttribute("Team",team) seat:SetAttribute("TableId",m:GetAttribute("TableId")) seat:SetAttribute("ChairId",C.StartingChair)
 seat.Parent=m
 local visual=H.BuildModel(C.StartingChair,m,cf) visual.Name="ChairVisual"..slot
 return seat
end
local glyph={["1"]={"010","110","010","010","111"},["2"]={"111","001","111","100","111"},["3"]={"111","001","111","001","111"},V={"101","101","101","101","010"}}
local function floorMarker(parent,pos,mode,col)
 local label=tostring(mode).."V"..tostring(mode)
 for n=1,#label do for y,line in ipairs(glyph[label:sub(n,n)]) do for x=1,3 do if line:sub(x,x)=="1" then
 part(parent,"InlaidTile",V(.73,.07,.73),pos+V((n-2)*3.2+(x-2)*.8,.12,(y-3)*.8),col,M.SmoothPlastic,nil,false)
 end end end end
end
local function tableModel(index,mode,pos,accent)
 local m=Instance.new("Model") m.Name="Table"..index m:SetAttribute("TableId",index) m:SetAttribute("Mode",mode) m:SetAttribute("State","Idle") m.Parent=tables
 local length=mode*3.6+1.7
 local top=part(m,"TableTop",V(length,.45,4.3),pos+V(0,3.02,0),C.TableSkins.default.color,M.Wood)
 for _,side in ipairs({-1,1}) do
 part(m,"RoundedEdge",V(length,.46,.24),pos+V(0,3.02,side*2.12),rgb(147,99,61),M.Wood)
 for _,x in ipairs({-length*.37,length*.37}) do
 local a=pos+V(x,2.8,side*1.55) local b=pos+V(x+math.sign(x)*.22,.1,side*1.75)
 beam(m,"TurnedLeg",a,b,.28,rgb(102,64,38),M.Wood)
 ball(m,"Foot",V(.42,.25,.42),b,rgb(91,56,37),M.Wood,true)
 end end
 part(m,"Tablecloth",V(length*.7,.06,4.45),pos+V(0,3.28,0),accent,M.Fabric,nil,false)
 for _,side in ipairs({-1,1}) do part(m,"ClothDrop",V(length*.7,.65,.065),pos+V(0,2.97,side*2.22),accent,M.Fabric,nil,false) end
 cylinder(m,"CandlePlate",.45,.1,pos+V(0,3.38,0),rgb(210,173,105),M.Metal)
 local candle=cylinder(m,"Candle",.16,.55,pos+V(0,3.7,0),rgb(255,238,201),M.SmoothPlastic,false)
 local flame=ball(m,"Flame",V(.16,.3,.16),pos+V(0,4.05,0),rgb(255,180,63),M.Neon,false) light(flame,W.WarmLight,.5,7)
 for team=1,2 do for i=1,mode do
 local p=pos+V((i-(mode+1)/2)*3.6,0,team==1 and 4.4 or -4.4)
 makeSeat(m,(team-1)*mode+i,team,CFrame.lookAt(p,p+V(0,0,team==1 and -1 or 1)))
 end end
 for _,x in ipairs({-length/2-1,length/2+1}) do
 local base=pos+V(x,0,-5.8)
 cylinder(m,"LightPost",.14,8,base+V(0,4,0),rgb(65,48,42),M.Wood) drift(m,base,1)
 end
 stringLights(m,pos+V(-length/2-1,8,-5.8),pos+V(length/2+1,8,-5.8),15,1)
 local display=part(m,"SpectatorBoard",V(8,3.6,.16),CFrame.lookAt(pos+V(0,6.9,-5.8),pos+V(0,6.9,1)),C.UI.Panel,M.SmoothPlastic,nil,false)
 display.Transparency=1
 for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
 local g=surface(display,face==Enum.NormalId.Front and "SpectatorGui" or "SpectatorGuiBack",Vector2.new(800,360),face)
 g.Enabled=false
 local bg=Instance.new("Frame") bg.Name="Panel" bg.Size=UDim2.fromScale(1,1) bg.BackgroundColor3=C.UI.Panel bg.BorderSizePixel=0 bg.Parent=g round(bg,12)
 for team=1,2 do
 local x=(team-1)*.5
 text(bg,"Player"..team,"",UDim2.fromScale(x+.02,.02),UDim2.fromScale(.46,.15),team==1 and C.UI.Blue or C.UI.Accent)
 for i,stat in ipairs(C.StatOrder) do text(bg,"P"..team.."_"..stat,"",UDim2.fromScale(x+.025,.18+(i-1)*.155),UDim2.fromScale(.45,.145),C.StatColors[stat]) end
 end
 end
 m.PrimaryPart=top
end
local zones=folder("Zones")
for mode=1,3 do
 local x=(mode-2)*58
 local col=({rgb(75,165,225),rgb(215,100,160),rgb(255,185,75)})[mode]
 local zone=folder("Mode"..mode,zones)
 part(zone,"PackedSnow",V(49,.12,57),V(x,1.06,30),rgb(195,213,227),M.SmoothPlastic)
 for _,side in ipairs({-1,1}) do part(zone,"TileBorder",V(.65,.14,57),V(x+side*24,1.13,30),col,M.SmoothPlastic,nil,false) end
 floorMarker(zone,V(x,1.08,54),mode,col)
 for i=1,2 do tableModel((mode-1)*2+i,mode,V(x,1.18,13+(i-1)*25),col) end
end
-- Rounded, freestanding donation-style boards, with labeled editor previews.
local previewNames={"SnowFox","Minty","WinterStar","Cocoa","Frosty","Aurora","Pine","Bell","Holly","Mittens"}
for key,info in pairs(C.Leaderboards) do
 local positions={Robux=V(-17,1,-58),Wins=V(-52,1,-55),Streak=V(18,1,-58),Score=V(52,1,-55)}
 local pos=positions[key]
 local m=Instance.new("Model") m.Name=key m:SetAttribute("BoardKey",key) m.Parent=boards
 local cf=CFrame.lookAt(pos+V(0,13,0),pos+V(0,13,20))
 local frameColor=info.color:Lerp(rgb(255,255,255),.3)
 local frame=part(m,"Frame",V(20,23,1.1),cf,frameColor,M.SmoothPlastic)
 for _,side in ipairs({-1,1}) do
 cylinder(m,"RoundSide",.7,23,cf.Position+cf.RightVector*side*10,frameColor,M.SmoothPlastic)
 part(m,"Support",V(1.2,3,1.4),cf*CF(side*7,-11.5,0),rgb(102,69,49),M.Wood)
 drift(m,pos+V(side*7,0,0),2)
 end
 part(m,"TopCap",V(22,1.1,2),cf*CF(0,11.5,0),frameColor,M.SmoothPlastic)
 part(m,"SnowCap",V(22.2,.35,2.1),cf*CF(0,12.15,0),W.SnowColor,M.Snow)
 part(m,"BottomCap",V(22,1,1.8),cf*CF(0,-11.5,0),frameColor,M.SmoothPlastic)
 local panel=part(m,"Board",V(19,22,.16),cf*CF(0,0,-.65),C.UI.Panel,M.SmoothPlastic)
 local g=surface(panel,"BoardGui",Vector2.new(900,1040)) g.AlwaysOnTop=false
 local bg=Instance.new("Frame") bg.Name="Panel" bg.BackgroundColor3=rgb(24,27,40) bg.BorderSizePixel=0 bg.Size=UDim2.fromScale(1,1) bg.Parent=g round(bg,30)
 local head=Instance.new("Frame") head.Name="Header" head.Size=UDim2.fromScale(.96,.12) head.Position=UDim2.fromScale(.02,.015) head.BackgroundColor3=info.color head.Parent=bg round(head,24)
 text(head,"Title",info.title,UDim2.fromScale(.02,.04),UDim2.fromScale(.96,.92),rgb(19,24,33),C.UI.BigFont)
 local tick=text(bg,"Ticker",key=="Robux" and "PREVIEW  •  LAST DONATION" or "PREVIEW  •  RANKINGS",UDim2.fromScale(.025,.14),UDim2.fromScale(.95,.045),info.color)
 local rows=Instance.new("Frame") rows.Name="Rows" rows.BackgroundTransparency=1 rows.Position=UDim2.fromScale(.025,.255) rows.Size=UDim2.fromScale(.95,.725) rows.Parent=bg
 local y=0
 for i=1,10 do
 local h=i==1 and .15 or (.85/9)
 local row=Instance.new("Frame") row.Name="Row"..i row.Position=UDim2.fromScale(0,y) row.Size=UDim2.fromScale(1,h-.006) y+=h
 row.BackgroundColor3=C.MedalColors[i] or (i%2==0 and rgb(48,52,72) or rgb(39,43,61)) row.BorderSizePixel=0 row.Parent=rows round(row,14)
 local fg=i<=3 and rgb(33,29,35) or C.UI.Text
 text(row,"Rank",tostring(i),UDim2.fromScale(.015,.08),UDim2.fromScale(.1,.84),fg)
 local avatar=Instance.new("ImageLabel") avatar.Name="Avatar" avatar.BackgroundColor3=rgb(88,96,125) avatar.Image="" avatar.Position=UDim2.fromScale(.13,.08) avatar.Size=UDim2.fromScale(.095,.84) avatar.ScaleType=Enum.ScaleType.Fit avatar.Parent=row round(avatar,20)
 text(avatar,"Initial",previewNames[i]:sub(1,1),UDim2.fromScale(0,0),UDim2.fromScale(1,1),rgb(255,255,255))
 local name=text(row,"PlayerName",previewNames[i],UDim2.fromScale(.25,.08),UDim2.fromScale(.45,.84),fg) name.TextXAlignment=Enum.TextXAlignment.Left
 text(row,"Value",key=="Robux" and "R$"..C.FormatNumber((11-i)*1250) or tostring((11-i)*9),UDim2.fromScale(.71,.08),UDim2.fromScale(.27,.84),i<=3 and rgb(23,93,54) or info.color)
 end
 if key=="Robux" then
 for i,label in ipairs({"SERVER","ALL TIME"}) do local b=Instance.new("TextLabel") b.Name=i==1 and "ServerTab" or "AllTimeTab" b.Text=label b.Font=C.UI.Font b.TextScaled=true b.TextColor3=C.UI.Text b.BackgroundColor3=i==1 and rgb(38,145,83) or C.UI.Raised b.Position=UDim2.fromScale(.12+(i-1)*.39,.19) b.Size=UDim2.fromScale(.37,.053) b.Parent=bg round(b,10) end
 local anchor=part(m,"DonationAnchor",V(2,2,2),pos+V(0,2,5),info.color,M.SmoothPlastic,nil,false) anchor.Transparency=1
 prompt(anchor,"DonationPrompt","Donate","",function(pl) R.Send(pl,"WorldInteraction",{menu="Donations"}) end)
 for i,tab in ipairs({"Server","AllTime"}) do local p=part(m,tab.."Selector",V(1,1,1),pos+V((i==1 and -1 or 1)*6,2,5),info.color,M.SmoothPlastic,nil,false) p.Transparency=1 local pr=prompt(p,tab.."Prompt",tab=="Server" and "Server" or "All Time","") pr.KeyboardKeyCode=i==1 and Enum.KeyCode.Q or Enum.KeyCode.F end
 else text(bg,"Preview","PREVIEW",UDim2.fromScale(.03,.19),UDim2.fromScale(.94,.05),C.UI.MutedText) end
 m.PrimaryPart=panel
end
-- Frozen fountain with icy tiered pools and sculptural spray.
local fountain=folder("FrozenFountain")
local fp=V(-75,1,75)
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
local ip=V(72,1,78)
local ice=part(rink,"Ice",V(30,.22,24),ip+V(0,.14,0),rgb(145,208,239),M.Ice)
ice.CustomPhysicalProperties=PhysicalProperties.new(.9,.035,.05,100,1)
for _,z in ipairs({-15,15}) do
 for x=-18,18,4 do part(rink,"RailPost",V(.22,2.8,.22),ip+V(x,1.4,z),rgb(55,80,105),M.Metal) bulb(rink,ip+V(x,2.9,z),palette[(x+19)%5+1],.28) end
 beam(rink,"Rail",ip+V(-18,2.1,z),ip+V(18,2.1,z),.18,rgb(70,100,130),M.Metal)
end
for _,x in ipairs({-18,18}) do for z=-12,12,4 do
 if not (x==-18 and math.abs(z)<=4) then part(rink,"RailPost",V(.22,2.8,.22),ip+V(x,1.4,z),rgb(55,80,105),M.Metal) end end end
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
-- Cozy Christmas market: pitched roofs, log siding, window mullions, counters, garlands.
local market=folder("Market")
local function cabin(pos,look,col)
 local m=folder("Cabin",market) local cf=CFrame.lookAt(pos,look)
 local wood=rgb(119,75,48)
 part(m,"Foundation",V(15,.5,10),cf*CF(0,.25,0),rgb(126,130,137),M.Cobblestone)
 for i=0,8 do
 for _,side in ipairs({-1,1}) do part(m,"Log",V(.65,.78,10),cf*CF(side*7.2,.9+i*.78,0),wood,M.Wood) end
 part(m,"BackLog",V(14.5,.78,.65),cf*CF(0,.9+i*.78,4.7),wood,M.Wood)
 end
 for _,x in ipairs({-6.7,6.7}) do part(m,"FrontPost",V(.7,7,.7),cf*CF(x,3.8,-4.7),wood,M.Wood) end
 part(m,"FrontWall",V(14,.9,.6),cf*CF(0,1,-4.6),wood,M.Wood)
 part(m,"Counter",V(13,.42,2.2),cf*CF(0,2.6,-4.2),rgb(156,103,63),M.WoodPlanks)
 part(m,"WarmInterior",V(13,5.6,.18),cf*CF(0,4,1),rgb(255,200,114),M.Neon,nil,false)
 for _,x in ipairs({-4.5,0,4.5}) do part(m,"Mullion",V(.22,5.5,.25),cf*CF(x,4,.8),wood,M.Wood) end
 part(m,"Crossbar",V(13,.22,.25),cf*CF(0,4,.8),wood,M.Wood)
 for _,side in ipairs({-1,1}) do
 local roof=cf*CF(side*3.9,8.7,0)*CFrame.Angles(0,0,-side*.5)
 part(m,"Roof",V(8.9,.65,12),roof,col,M.WoodPlanks)
 part(m,"RoofSnow",V(9,.45,12.1),roof*CF(0,.53,0),W.SnowColor,M.Snow)
 end
 part(m,"Ridge",V(.55,.5,12.1),cf*CF(0,10.8,0),W.SnowColor,M.Snow)
 for i=0,10 do local x=-6.5+i*1.3 local p=cf:PointToWorldSpace(V(x,7.05,-5.15)) ball(m,"Garland",V(1.5,.6,.55),p,rgb(34,112,68),M.SmoothPlastic,false) bulb(m,p-V(0,.15,.3),palette[i%5+1],.25) end
 local glow=ball(m,"WarmLantern",.6,cf:PointToWorldSpace(V(0,6,-4.8)),W.WarmLight,M.Neon,false) light(glow,W.WarmLight,2.4,18)
 local spot=Instance.new("SpotLight") spot.Face=Enum.NormalId.Bottom spot.Angle=100 spot.Range=18 spot.Brightness=2 spot.Color=W.WarmLight spot.Shadows=true spot.Parent=glow
 local chimney=part(m,"Chimney",V(1.5,2.7,1.5),cf*CF(3.2,10.5,2.5),rgb(139,79,65),M.Brick)
 local smoke=Instance.new("Smoke") smoke.Color=rgb(205,217,230) smoke.Opacity=.19 smoke.RiseVelocity=2.5 smoke.Size=1.65 smoke.Parent=chimney
 for i=1,4 do local z=cf:PointToWorldSpace(V(-5+i*2.1,3.3,-4.15)) gift(m,z,V(1.15,1.2,1),palette[i],rgb(245,201,75)) end
 for _,x in ipairs({-7,7}) do drift(m,cf:PointToWorldSpace(V(x,0,-4.7)),2.2) end
end
for _,side in ipairs({-1,1}) do
 for i=1,4 do local pos=V(side*96,1,-65+(i-1)*39) cabin(pos,V(0,1,pos.Z),palette[(i+side+5)%5+1]) end
end
for i=1,3 do local p=V((i-2)*30,1,-91) cabin(p,V(p.X,1,0),palette[i]) end
-- Setts around tree and compacted snow routes.
for x=-5,5 do for z=-5,5 do
 if x*x+z*z<=28 then part(scenery,"StoneSett",V(3.1,.13,3.1),center+V(x*3.25,.1,z*3.25),rgb(152+(x+z)%3*10,175+(x-z)%3*8,194),M.Cobblestone,nil,false) end
end end
for _,x in ipairs({-87,-29,29,87}) do
 part(scenery,"PackedPath",V(6,.1,118),V(x,1.06,9),rgb(190,211,227),M.SmoothPlastic,nil,false)
 for i=1,10 do local z=-40+i*10 local p=V(x+((i%2==0) and .45 or -.45),1.125,z) ball(scenery,"Footprint",V(.55,.025,.9),p,rgb(153,179,201),M.SmoothPlastic,false) end
end
for i=1,80 do local x=rng:NextNumber(-108,108) local z=rng:NextNumber(-108,108) if math.abs(x)>87 or math.abs(z)>85 then drift(scenery,V(x,1,z),rng:NextNumber(1.2,4.2)) end end
-- No opaque sky ribbon: atmospheric aurora effects are client-side on demand.
local aurora=folder("Aurora")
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
