-- StarterPlayer/StarterPlayerScripts/ClientMain/Shop (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local C,H,R=require(RS.Shared.Config),require(RS.Shared.Chairs),require(RS.Shared.Remotes)
local S={}
local function sorted(t) local a={} for k in pairs(t) do table.insert(a,k) end table.sort(a) return a end
function S.Start(U)
 local shop=U.Panel("Shop","SHOP",C.UI.Gold,UDim2.fromOffset(760,570))
 local tab="Chairs"
 local function row(parent,label,color,button,fn)
 local f=U.New("Frame",parent,{Size=UDim2.new(1,-8,0,68),BackgroundColor3=C.UI.Secondary,BorderSizePixel=0}) U.Round(f,9)
 U.Text(f,label,UDim2.new(.65,-10,1,0),UDim2.fromOffset(10,0),color or C.UI.Text)
 U.Button(f,button,UDim2.new(.33,-8,.76,0),UDim2.fromScale(.66,.12),C.UI.Raised,fn)
 end
 shop.refresh=function()
 U.Clear(shop.content)
 for i,key in ipairs({"Chairs","Table Skins","Win Effects","Robux"}) do U.Button(shop.content,key,UDim2.new(.25,-6,0,44),UDim2.new((i-1)*.25,0,0,0),tab==key and C.UI.Gold or C.UI.Raised,function() tab=key shop.refresh() end) end
 local scroll=U.Scroll(shop.content,UDim2.fromOffset(0,55),UDim2.new(1,0,1,-55)) U.List(scroll,7)
 if tab=="Chairs" then
 local featured=H.GetFeatured(os.time())
 row(scroll,"FEATURED  •  "..featured.name,C.Rarities[featured.rarity].color,C.FormatNumber(featured.price).." ●",function() U.Request(R.Actions.BuyChair,{id=featured.id}) end)
 row(scroll,"CHAIR CRATE  •  55/25/13/5/1.7/0.3%",C.UI.Purple,C.FormatNumber(C.ChairCrateCoinPrice).." ●",function() U.Open("ChairCrate") end)
 for _,chair in ipairs(H.List) do if chair.price>0 and chair.crate then row(scroll,chair.name,C.Rarities[chair.rarity].color,C.FormatNumber(chair.price).." ●",function() U.Request(R.Actions.BuyChair,{id=chair.id}) end) end end
 elseif tab=="Robux" then
 for _,key in ipairs(C.PassOrder) do local p=C.Passes[key] row(scroll,p.name,C.UI.Gold,"R$"..p.price,function() U.Request(R.Actions.BuyPass,{key=key}) end) end
 for _,key in ipairs(sorted(C.Products)) do local p=C.Products[key] if not p.donation and not p.oneTimeGroup and not key:match("^Deal") then row(scroll,p.name,C.UI.Text,"R$"..p.price,function() if key:match("^ChairCrate") then U.Open("ChairCrate") else U.Request(R.Actions.BuyProduct,{key=key}) end end) end end
 for _,key in ipairs(C.PowerupOrder) do local p=C.Powerups[key] row(scroll,p.name,p.color,p.coinPrice.." ●",function() U.Request(R.Actions.BuyPowerup,{key=key}) end) end
 else
 local t=tab=="Table Skins" and C.TableSkins or C.WinEffects local action=tab=="Table Skins" and R.Actions.BuyTableSkin or R.Actions.BuyWinEffect
 for _,id in ipairs(sorted(t)) do local p=t[id] if p.price>0 then row(scroll,p.name,p.color,p.price.." ●",function() U.Request(action,{id=id}) end) end end end
 end
 local crate=U.Panel("ChairCrate","CHAIR CRATE",C.UI.Purple,UDim2.fromOffset(560,600))
 crate.refresh=function()
 U.Clear(crate.content)
 U.Button(crate.content,"OPEN  •  "..C.ChairCrateCoinPrice.." ●",UDim2.new(.5,-4,0,48),nil,C.UI.Purple,function() local r=U.Request(R.Actions.OpenCrate,{paid=false}) if r.ok then U.Notify(r.data and r.data.name or "Unlocked!") U.Play("SpinPrize") end end)
 U.Button(crate.content,"ROBux  •  R$"..C.Products.ChairCrate.price,UDim2.new(.5,-4,0,48),UDim2.fromScale(.5,0),C.UI.Gold,function() U.Request(R.Actions.BuyProduct,{key="ChairCrate"}) end)
 U.Button(crate.content,"OPEN OWNED CRATE ("..(U.profile and U.profile.paidCrates or 0)..")",UDim2.new(1,0,0,44),UDim2.fromOffset(0,55),C.UI.Raised,function() U.Request(R.Actions.OpenCrate,{paid=true}) end)
 local scroll=U.Scroll(crate.content,UDim2.fromOffset(0,108),UDim2.new(1,0,1,-108)) U.List(scroll,4)
 for _,v in ipairs(H.GetCrateOdds()) do U.Text(scroll,string.format("%s  •  %.3f%%  •  duplicate +%d ●",v.name,v.percent,v.duplicateCoins),UDim2.new(1,0,0,35),nil,C.Rarities[v.rarity].color) end
 end
 local donate=U.Panel("Donations","DONATE",C.UI.Green,UDim2.fromOffset(480,530))
 donate.refresh=function() U.Clear(donate.content) U.List(donate.content,8) for _,amount in ipairs(C.DonationAmounts) do U.Button(donate.content,"R$"..C.FormatNumber(amount),UDim2.new(1,0,0,52),nil,C.UI.Green,function() U.Request(R.Actions.BuyProduct,{key="Donate"..amount}) end) end end
end
return S
