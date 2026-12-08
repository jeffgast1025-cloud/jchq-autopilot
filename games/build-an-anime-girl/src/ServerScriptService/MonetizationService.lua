-- ServerScriptService/MonetizationService (ModuleScript)
local Players=game:GetService("Players")
local Marketplace=game:GetService("MarketplaceService")
local Policy=game:GetService("PolicyService")
local Run=game:GetService("RunService")
local M={}
local C,H,R,D,ctx
local rng=Random.new()
local randomAllowed={}
local passPrompts={}
local productPrompts={}
local function day() return math.floor(os.time()/86400) end
function M:CanRandom(pl) return (Run:IsStudio() and D:IsMemoryMode(pl)) or randomAllowed[pl]==true end
local function verifyPolicy(pl)
 local ok,info=pcall(Policy.GetPolicyInfoForPlayerAsync,Policy,pl)
 randomAllowed[pl]=ok and info and info.ArePaidRandomItemsRestricted==false or false
end
local function passPrice(pl,id,fallback)
 local ok,info=pcall(Marketplace.GetProductInfo,Marketplace,id,Enum.InfoType.GamePass)
 return ok and type(info.PriceInRobux)=="number" and info.PriceInRobux or fallback
end
local function receiptPrice(receipt) return math.max(0,math.floor(tonumber(receipt.CurrencySpent) or 0)) end
local function event(pl,name,amount,isPass,key)
 local data={userId=pl.UserId,name=pl.DisplayName,username=pl.Name,item=name,amount=amount,key=key,isPass=isPass}
 R.Broadcast("Purchase",data)
 ctx.SystemChat("[SHOP] "..pl.DisplayName.." bought "..name.."!",C.UI.Gold)
 local tier=C.GetSpendTier(amount)
 if tier then
 data.tier=tier.tier data.color=tier.color
 R.Broadcast("BigSpend",data)
 if amount>=500 then ctx.SystemChat("[DONATION] "..pl.DisplayName.." spent R$"..C.FormatNumber(amount).."!",C.UI.Gold) end
 end
 local board=ctx.GetService("LeaderboardService")
 if board then local ok,err=pcall(board.RecordPurchase,board,pl,data) if not ok then warn("[Monetization] Board purchase update:",err) end end
end
local function rare(pl,id)
 local chair=H.Get(id)
 if chair and C.Rarities[chair.rarity].rank>=4 then ctx.SystemChat("[RARE] "..pl.DisplayName.." pulled "..chair.rarity.." "..chair.name.."!",chair.trim) end
end
local function grantEvent(pl,reason,old,reward)
 R.Send(pl,"Reward",{reason=reason,reward=reward,oldProfile=old,profile=D:GetPublic(pl)})
end
local function transaction(pl,reason,fn)
 local before=D:GetPublic(pl)
 local ok,result=D:Commit(pl,reason,fn)
 if ok then grantEvent(pl,reason,before,result) end
 return ok,result
end
local function getOffer(p)
 local n=os.time()
 local key,expires,rotation=C.GetDeal(n)
 local starterAge=n-p.firstJoin
 return {spinNextAt=p.spinNextAt,paidSpins=p.paidSpins,paidCrates=p.paidCrates,starterKey=starterAge<C.StarterPackDuration and "StarterPack" or starterAge<C.StarterPackDuration+C.StarterFinalDuration and "StarterFinal" or nil,starterPurchased=p.starterPack.purchased,dealKey=key,dealExpires=expires,dealRotation=rotation,playtime=p.playtime,daily=p.daily}
end
local function syncPasses(pl)
 if not D:IsLoaded(pl) then return end
 local owned={}
 for key,pass in pairs(C.Passes) do if pass.id>0 then local ok,value=pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,pl.UserId,pass.id) if ok then owned[key]=value end end end
 D:Mutate(pl,"passes",function(p) for k,v in pairs(owned) do p.passes[k]=v end end)
 pl:SetAttribute("VIP",D:HasPass(pl,"VIP"))
end
local function productAllowed(pl,key)
 local p=D:GetPublic(pl)
 local def=C.Products[key]
 if not p or not def then return false,"Unknown product" end
 if def.id<=0 then return false,"This product is not configured" end
 if not D:CanPurchase(pl) then return false,"Purchases unavailable in this session" end
 if (def.randomizedBenefit or key=="Reroll3" or key=="DealRerolls" or def.reward.powerups and def.reward.powerups.REROLL) and not M:CanRandom(pl) then return false,"Paid random items unavailable for this account" end
 local offer=getOffer(p)
 if def.oneTimeGroup=="StarterPack" and (offer.starterPurchased or offer.starterKey~=key) then return false,"Offer expired or already owned" end
 if key=="DealRerolls" or key=="DealChair" then if offer.dealKey~=key or p.dealClaims[tostring(offer.dealRotation)] then return false,"Deal expired or already claimed" end end
 return true,def
end
local function process(receipt)
 local pl=Players:GetPlayerByUserId(receipt.PlayerId)
 if not pl or not D:IsLoaded(pl) or not D:CanPurchase(pl) then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local def,key=C.GetProductById(receipt.ProductId)
 if not def then warn("[Monetization] Unknown product ID",receipt.ProductId) return Enum.ProductPurchaseDecision.NotProcessedYet end
 local old=D:GetPublic(pl) local amount=receiptPrice(receipt)
 local ok,new,reward=D:CommitReceipt(pl,receipt.PurchaseId,function(p)
 local grant=D:GrantReward(p,def.reward)
 p.robuxSpent+=amount
 if def.oneTimeGroup=="StarterPack" then p.starterPack.purchased=true p.starterPack.purchasedAt=os.time() p.starterPack.productKey=key end
 if key=="DealRerolls" or key=="DealChair" then local pending=productPrompts[pl] local rotation=pending and pending.key==key and pending.rotation or math.floor(os.time()/C.DealRotationSeconds) p.dealClaims[tostring(rotation)]=true p.lastDealRotation=rotation end
 return grant end)
 if not ok then return Enum.ProductPurchaseDecision.NotProcessedYet end
 if new then
 productPrompts[pl]=nil
 grantEvent(pl,"purchase",old,reward)
 if reward.chair then rare(pl,reward.chair) end
 event(pl,def.name,amount,false,key)
 end
 return Enum.ProductPurchaseDecision.PurchaseGranted
end
local function buyCosmetic(pl,id,kind)
 local catalog=kind=="chair" and H.ById or kind=="tableSkin" and C.TableSkins or C.WinEffects
 local def=catalog[id]
 if not def or def.price<=0 or kind=="chair" and not def.crate then return false,"Item unavailable" end
 local owned=kind=="chair" and "ownedChairs" or kind=="tableSkin" and "ownedTableSkins" or "ownedWinEffects"
 return transaction(pl,"buyCosmetic",function(p)
 if p[owned][id] then return false,"Already owned" end
 if p.coins<def.price then return false,"Not enough coins" end
 p.coins-=def.price
 return D:GrantReward(p,{[kind]=id})
 end)
end
local function equip(pl,id,kind)
 local owned=kind=="chair" and "ownedChairs" or kind=="tableSkin" and "ownedTableSkins" or "ownedWinEffects"
 return D:Mutate(pl,kind=="chair" and "equipChair" or "equipCosmetic",function(p)
 if type(id)~="string" or not p[owned][id] then return false,"Not owned" end p.equipped[kind]=id return id end)
end
function M:Start(context)
 ctx=context C,H,R,D=ctx.Config,ctx.Chairs,ctx.Remotes,ctx.Data
 local function loaded(pl)
 task.spawn(verifyPolicy,pl) task.spawn(syncPasses,pl)
 end
 D.Ready:Connect(loaded)
 for _,pl in ipairs(D:GetLoadedPlayers()) do loaded(pl) end
 Players.PlayerRemoving:Connect(function(pl) randomAllowed[pl]=nil passPrompts[pl]=nil productPrompts[pl]=nil end)
 Marketplace.ProcessReceipt=process
 Marketplace.PromptProductPurchaseFinished:Connect(function(userId,id,purchased)
 if not purchased then local pl=Players:GetPlayerByUserId(userId) if pl then productPrompts[pl]=nil end end
 end)
 Marketplace.PromptGamePassPurchaseFinished:Connect(function(pl,id,purchased)
 local pass,key=C.GetPassById(id) local pending=passPrompts[pl]
 passPrompts[pl]=nil
 if not purchased or not pass or not D:IsLoaded(pl) then return end
 local ok,owned=pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,pl.UserId,id)
 if not ok or not owned then task.delay(2,syncPasses,pl) return end
 local amount=pending and pending.id==id and pending.price or passPrice(pl,id,pass.price)
 local success,counted=D:Commit(pl,"passPurchase",function(p)
 p.passes[key]=true
 if p.passSpendRecorded[key] then return false,"Already recorded" end
 p.passSpendRecorded[key]=true p.robuxSpent+=amount return true end)
 if success and counted then event(pl,pass.name,amount,true,key) end
 pl:SetAttribute("VIP",D:HasPass(pl,"VIP"))
 end)
 ctx.RegisterAction(R.Actions.BuyProduct,function(pl,a)
 if type(a.key)~="string" then return false,"Invalid product" end
 local ok,def=productAllowed(pl,a.key) if not ok then return false,def end
 local pending=productPrompts[pl] if pending and os.clock()-pending.at<30 then return false,"Purchase already open" end
 local _,_,rotation=C.GetDeal(os.time())
 productPrompts[pl]={key=a.key,rotation=rotation,at=os.clock()}
 local success=pcall(Marketplace.PromptProductPurchase,Marketplace,pl,def.id)
 if not success then productPrompts[pl]=nil return false,"Unable to open purchase" end return true,{}
 end)
 ctx.RegisterAction(R.Actions.BuyPass,function(pl,a)
 local pass=C.Passes[a.key]
 if not pass or pass.id<=0 then return false,"Pass not configured" end
 if not D:CanPurchase(pl) then return false,"Purchases unavailable" end
 if D:HasPass(pl,a.key) then return false,"Already owned" end
 if pass.randomizedBenefit and not self:CanRandom(pl) then return false,"Paid random items unavailable" end
 if passPrompts[pl] and os.clock()-passPrompts[pl].at<30 then return false,"Purchase already open" end
 local price=passPrice(pl,pass.id,pass.price)
 passPrompts[pl]={id=pass.id,price=price,at=os.clock()}
 local ok=pcall(Marketplace.PromptGamePassPurchase,Marketplace,pl,pass.id)
 if not ok then passPrompts[pl]=nil return false,"Unable to open purchase" end return true,{}
 end)
 for _,v in ipairs({{R.Actions.BuyChair,R.Actions.EquipChair,"chair"},{R.Actions.BuyTableSkin,R.Actions.EquipTableSkin,"tableSkin"},{R.Actions.BuyWinEffect,R.Actions.EquipWinEffect,"winEffect"}}) do
 ctx.RegisterAction(v[1],function(pl,a) if type(a.id)~="string" then return false,"Invalid item" end return buyCosmetic(pl,a.id,v[3]) end)
 ctx.RegisterAction(v[2],function(pl,a) return equip(pl,a.id,v[3]) end)
 end
 ctx.RegisterAction(R.Actions.BuyPowerup,function(pl,a)
 local power=C.Powerups[a.key] if not power then return false,"Invalid power-up" end
 if a.key=="REROLL" and not self:CanRandom(pl) then return false,"Paid random items unavailable" end
 return transaction(pl,"powerupPurchase",function(p) if p.coins<power.coinPrice then return false,"Not enough coins" end p.coins-=power.coinPrice return D:GrantReward(p,{powerups={[a.key]=1}}) end)
 end)
 ctx.RegisterAction(R.Actions.Spin,function(pl)
 local old=D:GetPublic(pl) local index=1 local x=rng:NextNumber(0,100)
 for i,p in ipairs(C.SpinPrizes) do x-=p.weight if x<=0 then index=i break end end
 local prize=C.SpinPrizes[index]
 local ok,result=D:Commit(pl,"spin",function(p)
 if os.time()>=p.spinNextAt then p.spinNextAt=os.time()+C.FreeSpinCooldown
 elseif p.paidSpins>0 and self:CanRandom(pl) then p.paidSpins-=1
 else return false,"No available spins" end
 return D:GrantReward(p,prize.reward) end)
 if not ok then return false,result end
 if result.chair then rare(pl,result.chair) end
 task.delay(3,function() if D:IsLoaded(pl) then grantEvent(pl,"spin",old,result) end end)
 return true,{index=index,name=prize.name,reward=result}
 end)
 ctx.RegisterAction(R.Actions.OpenCrate,function(pl,a)
 if not self:CanRandom(pl) then return false,"Random crates unavailable for this account" end
 local chair=H.RollCrate(rng)
 local ok,result=transaction(pl,"crate",function(p)
 if a.paid==true then if p.paidCrates<=0 then return false,"No crates owned" end p.paidCrates-=1
 else if p.coins<C.ChairCrateCoinPrice then return false,"Not enough coins" end p.coins-=C.ChairCrateCoinPrice end
 return D:GrantReward(p,{chair=chair.id}) end)
 if ok then rare(pl,chair.id) return true,{id=chair.id,name=chair.name,rarity=chair.rarity,reward=result} end return false,result
 end)
 ctx.RegisterAction(R.Actions.ClaimDaily,function(pl)
 return transaction(pl,"daily",function(p)
 local today=day() if p.daily.lastDay==today then return false,"Already claimed today" end
 local streak=p.daily.lastDay==today-1 and p.daily.streak%7+1 or 1
 p.daily.streak=streak p.daily.lastDay=today return D:GrantReward(p,C.DailyRewards[streak]) end)
 end)
 ctx.RegisterAction(R.Actions.ClaimPlaytime,function(pl,a)
 local reward=C.PlaytimeRewards[a.index] if not reward then return false,"Invalid reward" end
 return transaction(pl,"playtime",function(p)
 D:RefreshPeriods(p) local key=tostring(a.index)
 if p.playtime.claimed[key] or p.playtime.seconds<reward.seconds then return false,"Not claimable" end
 p.playtime.claimed[key]=true return D:GrantReward(p,reward.reward) end)
 end)
 ctx.RegisterAction(R.Actions.OfferState,function(pl) local p=D:GetPublic(pl) if not p then return false,"Data loading" end return true,getOffer(p) end)
 ctx.RegisterState("offers",function(pl) local p=D:GetPublic(pl) local v=p and getOffer(p) or {} v.paidRandomAllowed=self:CanRandom(pl) return v end)
end
return M
