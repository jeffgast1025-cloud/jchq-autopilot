-- ReplicatedStorage/Shared/Chairs (ModuleScript)
local C=require(script.Parent.Config)
local H={List={},ById={},ByRarity={}}
local rng=Random.new()
for _,r in ipairs(C.ChairRarityOrder) do H.ByRarity[r]={} end
local function add(id,n,r,p,s,col,crate)
 local chair={id=id,name=n,rarity=r,price=p,style=s,primary=col,secondary=col:Lerp(Color3.new(0,0,0),.4),trim=C.Rarities[r].color,crate=crate,featured=crate and r~="Secret",stars=C.Rarities[r].stars,imageId="",source=crate and "Crates / Shop" or "Exclusive reward"}
 H.ById[id]=chair table.insert(H.List,chair) table.insert(H.ByRarity[r],chair)
end
add("classic","Classic Chair","Common",0,"Classic",Color3.fromRGB(115,78,53),false)
add("snow","Snow Chair","Common",250,"Rounded",Color3.fromRGB(240,245,255),true)
add("cocoa","Hot Cocoa","Common",300,"Rounded",Color3.fromRGB(125,75,48),true)
add("pine","Pinewood","Common",350,"Classic",Color3.fromRGB(45,115,75),true)
add("midnight","Midnight Chair","Common",400,"Gaming",Color3.fromRGB(35,42,60),true)
add("rose","Rosy Chair","Common",450,"Rounded",Color3.fromRGB(225,120,155),true)
add("mint","Mint Chair","Common",500,"Classic",Color3.fromRGB(100,205,165),true)
add("candy_cane","Candy Cane Chair","Rare",900,"Candy",Color3.fromRGB(225,45,65),false)
add("frost","Frost Chair","Rare",950,"Crystal",Color3.fromRGB(100,185,235),true)
add("sakura","Sakura Seat","Rare",1000,"Rounded",Color3.fromRGB(245,150,195),true)
add("arcade","Arcade Chair","Rare",1100,"Gaming",Color3.fromRGB(65,70,145),true)
add("elf","Elf Workshop Chair","Rare",1200,"Throne",Color3.fromRGB(35,145,85),true)
add("ocean","Ocean Chair","Rare",1250,"Float",Color3.fromRGB(35,105,195),true)
add("gingerbread","Gingerbread Chair","Epic",2200,"Candy",Color3.fromRGB(175,95,45),true)
add("amethyst","Amethyst Throne","Epic",2500,"Crystal",Color3.fromRGB(145,60,220),true)
add("champion","Champion Chair","Epic",0,"Gaming",Color3.fromRGB(185,50,65),false)
add("gift_king","Gift King","Epic",0,"Throne",Color3.fromRGB(190,40,60),false)
add("moonlight","Moonlight Seat","Epic",2900,"Float",Color3.fromRGB(65,65,155),true)
add("inferno","Inferno Chair","Epic",3200,"Wing",Color3.fromRGB(180,40,35),true)
add("royal","Royal Throne","Legendary",0,"Throne",Color3.fromRGB(155,30,65),false)
add("golden","Golden Emperor","Legendary",6500,"Throne",Color3.fromRGB(230,170,40),true)
add("ice_king","Ice King Throne","Legendary",7000,"Crystal",Color3.fromRGB(105,175,235),true)
add("dragon","Dragon Throne","Legendary",8000,"Wing",Color3.fromRGB(130,30,40),true)
add("idol","Idol Superstar","Legendary",8500,"Gaming",Color3.fromRGB(240,75,150),true)
add("aurora","Aurora Chair","Mythical",18000,"Float",Color3.fromRGB(45,145,160),true)
add("celestial","Celestial Throne","Mythical",0,"Wing",Color3.fromRGB(120,125,210),false)
add("galaxy","Galaxy Emperor","Mythical",22000,"Float",Color3.fromRGB(65,30,145),true)
add("phoenix","Phoenix Throne","Mythical",25000,"Wing",Color3.fromRGB(210,50,30),true)
add("santa_secret","Santa's Secret Throne","Secret",0,"Secret",Color3.fromRGB(175,20,40),true)
add("void_secret","The Christmas Void","Secret",0,"Secret",Color3.fromRGB(15,15,30),true)
add("collector","Collector Throne","Legendary",0,"Throne",Color3.fromRGB(125,75,215),false)
function H.Get(id) return H.ById[id] end
function H.GetImage(id) return C.Images.Chairs[id] or "" end
function H.GetRarityPool(r) local p={} for _,v in ipairs(H.ByRarity[r] or {}) do if v.crate then table.insert(p,v) end end return p end
function H.GetCrateOdds()
 local out={}
 for _,r in ipairs(C.ChairRarityOrder) do local p=H.GetRarityPool(r) for _,v in ipairs(p) do table.insert(out,{id=v.id,name=v.name,rarity=r,percent=C.ChairCrateWeights[r]/#p,duplicateCoins=C.DuplicateChairRefund[r]}) end end
 return out
end
function H.RollCrate(random) local x=(random or rng):NextNumber(0,100) local p=H.GetCrateOdds() for _,v in ipairs(p) do x-=v.percent if x<=0 then return H.Get(v.id) end end return H.Get(p[#p].id) end
function H.GetFeatured(now) local p={} for _,v in ipairs(H.List) do if v.featured and v.price>0 then table.insert(p,v) end end local d=math.floor((now or os.time())/C.FeaturedChairRotation) return p[d%#p+1],(d+1)*C.FeaturedChairRotation end
function H.BuildModel(id,parent,pivot)
 local c=H.Get(id) or H.Get("classic")
 pivot=pivot or CFrame.new()
 local m=Instance.new("Model") m.Name="ChairVisual" m:SetAttribute("ChairId",c.id) m:SetAttribute("Rarity",c.rarity)
 local function p(n,size,x,y,z,col,mat,angle,shape)
 local v=Instance.new("Part") v.Name=n v.Size=size v.CFrame=pivot*CFrame.new(x,y,z)*(angle or CFrame.new()) v.Color=col v.Material=mat or Enum.Material.SmoothPlastic v.Shape=shape or Enum.PartType.Block v.Anchored=true v.CanCollide=false v.CanTouch=false v.CanQuery=false v.TopSurface=Enum.SurfaceType.Smooth v.BottomSurface=Enum.SurfaceType.Smooth v.Parent=m return v
 end
 local a,b,t=c.primary,c.secondary,c.trim
 local V=Vector3.new
 local neon=Enum.Material.Neon
 local cushion=p("SeatCushion",V(2.65,.4,2.5),0,1.6,0,a,nil,nil,Enum.PartType.Ball)
 p("SeatBase",V(2.7,.18,2.55),0,1.31,0,b)
 p("FrontTrim",V(2.5,.1,.07),0,1.48,-1.27,t,neon)
 if c.style=="Float" or c.style=="Secret" then
 p("Base",V(.25,2.7,2.7),0,.35,0,b,Enum.Material.Metal,CFrame.Angles(0,0,math.pi/2),Enum.PartType.Cylinder)
 p("Ring",V(.12,2.9,2.9),0,.55,0,t,neon,CFrame.Angles(0,0,math.pi/2),Enum.PartType.Cylinder)
 p("Support",V(.6,1,.6),0,.9,0,b)
 else for _,x in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do p("Leg",V(.3,1.3,.3),x,.65,z,b) p("LegTrim",V(.34,.13,.34),x,.2,z,t,neon) end end end
 local tall=c.style=="Throne" or c.style=="Wing" or c.style=="Secret"
 local h=tall and 3.25 or c.style=="Gaming" and 2.95 or 2.45
 if c.style=="Classic" or c.style=="Rounded" then
 for i=0,12 do local q=math.pi*i/12 local x=math.cos(q)*1.19 local y=2.45+math.sin(q)*1.4 p("BentwoodArc",V(.24,.29,.34),x,y,1.06,b,nil,CFrame.Angles(0,0,q),Enum.PartType.Ball) end
 for _,s in ipairs({-1,1}) do p("BackPost",V(.22,1.65,.25),s*1.19,2.42,1.06,b,nil,CFrame.Angles(.09,0,s*.06)) end
 p("PaddedBack",V(2.25,1.34,.46),0,3.05,.94,a,nil,nil,Enum.PartType.Ball)
 else p("BackFrame",V(2.75,h,.45),0,1.65+h/2,1.12,b) p("BackCushion",V(2.36,h-.32,.35),0,1.65+h/2,.85,a,nil,nil,Enum.PartType.Ball) end
 for _,s in ipairs({-1,1}) do
 if c.style~="Classic" and c.style~="Rounded" then p("BackTrim",V(.08,h-.12,.09),s*1.3,1.65+h/2,.86,t,neon) end
 if c.style~="Classic" and c.style~="Rounded" then p("ArmSupport",V(.25,.8,.3),s*1.15,2.05,.2,b) p("Armrest",V(.4,.22,1.65),s*1.15,2.48,.05,a) end
 end
 if c.style~="Classic" and c.style~="Rounded" then p("TopTrim",V(2.7,.13,.36),0,1.65+h,1.1,t,neon) end
 if c.style=="Rounded" then p("Headrest",V(2.1,.65,.7),0,1.65+h,1,a,nil,nil,Enum.PartType.Ball)
 elseif c.style=="Candy" then for i=1,6 do p("Stripe",V(.3,.23,.1),-1.15+i*.33,3.65,.68,Color3.new(1,1,1),nil,CFrame.Angles(0,0,-.6)) end
 elseif c.style=="Gaming" then for _,s in ipairs({-1,1}) do p("Shoulder",V(.55,1.1,.5),s*1.03,3.75,.65,b,nil,CFrame.Angles(0,0,-s*.26)) end
 elseif c.style=="Throne" then for i=-2,2 do local height=.6+(2-math.abs(i))*.2 p("Crown",V(.35,height,.4),i*.48,4.95+height/2,1.1,t,Enum.Material.Metal) end
 elseif c.style=="Crystal" or c.style=="Wing" then for _,s in ipairs({-1,1}) do for i=1,5 do p("Shard",V(.4,1.4+i*.13,.3),s*(1.2+i*.23),3+i*.28,1.2,i%2==0 and t or a,c.style=="Crystal" and Enum.Material.Glass or nil,CFrame.Angles(0,0,-s*.45)) end end
 elseif c.style=="Float" or c.style=="Secret" then for i=1,12 do local q=i*math.pi/6 p("Orb",V(.25,.25,.25),math.cos(q)*1.8,c.style=="Secret" and 3.7+math.sin(q)*1.8 or .95,c.style=="Secret" and 1.5 or math.sin(q)*1.8,t,neon,nil,Enum.PartType.Ball) end end
 if C.Rarities[c.rarity].rank>=4 then
 local e=Instance.new("ParticleEmitter") e.Color=ColorSequence.new(t,a) e.Rate=7 e.Lifetime=NumberRange.new(.7,1.4) e.Speed=NumberRange.new(.5,1.8) e.Size=NumberSequence.new(.15,0) e.SpreadAngle=Vector2.new(180,180) if C.Images.RareSparkle~="" then e.Texture=C.Images.RareSparkle end e.Parent=cushion
 local l=Instance.new("PointLight") l.Color=t l.Brightness=.45 l.Range=5 l.Parent=cushion
 end
 m.WorldPivot=pivot m.Parent=parent return m
end
return H
