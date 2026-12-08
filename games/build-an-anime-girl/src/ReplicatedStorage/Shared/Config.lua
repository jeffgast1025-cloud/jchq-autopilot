-- ReplicatedStorage/Shared/Config (ModuleScript)
local C = {}
local rgb=Color3.fromRGB
C.GameName="Build an Anime Girl"
C.Season="CHRISTMAS"
C.Version=4
C.TableCount=6
C.Modes={1,2,3}
C.TablesPerMode=2
C.GuidanceDistance=180
C.BoardPreviewInStudio=true
C.QueueTimeout=8
C.MatchCountdown=3
C.TurnDuration=10
C.StudioQueueTimeout=5
C.TurnsPerPlayer=5
C.RematchTimeout=30
C.RollDuration=2.2
C.RareRollDuration=3.2
C.ShowdownRowDuration=.85
C.ShowdownWinnerDuration=4
C.AutosaveInterval=60
C.LeaderboardRefresh=60
C.LeaderboardSize=10
C.DataStoreName="BuildAnimeGirl_PlayerData_v1"
C.OrderedStorePrefix="BuildAnimeGirl_v1_"
C.SessionLockSeconds=180
C.DataLoadAttempts=5
C.StartingCoins=500
C.StartingXP=0
C.StartingChair="classic"
C.BotPrefix="[BOT] "
C.AFKMissedTurns=2
C.StatOrder={"LOOKS","IQ","AURA","RIZZ","STRENGTH"}
C.StatColors={LOOKS=rgb(255,105,180),AURA=rgb(168,100,255),IQ=rgb(64,185,255),STRENGTH=rgb(255,83,90),RIZZ=rgb(255,196,65)}
C.Rewards={WinCoins=100,WinXP=40,LoseCoins=25,LoseXP=10,DrawCoins=50,DrawXP=20,VIPCoinMultiplier=1.5,MinimumRewardTurns=5,RewardBotMatches=true,CountBotWinsOnLeaderboard=true}
C.WinStreakRewards={[5]={coins=250,chair="champion",title="streak5"},[10]={coins=750,chair="royal",title="streak10"},[25]={coins=2500,chair="celestial",title="streak25"}}
C.LevelBaseXP=100
C.LevelXPIncrement=25
C.MaxLevel=100000
function C.XPForLevel(l) return 100+25*(math.max(1,math.floor(l))-1) end
function C.TotalXPForLevel(l) local n=math.max(0,math.floor(l)-1) return 100*n+25*n*(n-1)/2 end
function C.GetLevel(xp)
 local lo,hi=1,C.MaxLevel
 while lo<hi do local m=math.floor((lo+hi+1)/2) if C.TotalXPForLevel(m)<=xp then lo=m else hi=m-1 end end
 return lo,math.clamp(xp-C.TotalXPForLevel(lo),0,C.XPForLevel(lo)),C.XPForLevel(lo)
end
C.Grades={{name="S+",minimum=95,color=rgb(255,215,65)},{name="S",minimum=90,color=rgb(255,80,140)},{name="A",minimum=80,color=rgb(174,90,255)},{name="B",minimum=70,color=rgb(70,160,255)},{name="C",minimum=60,color=rgb(75,220,140)},{name="D",minimum=0,color=rgb(165,170,185)}}
function C.GetGrade(s) for _,g in ipairs(C.Grades) do if s>=g.minimum then return g.name,g.color end end return "D",C.Grades[6].color end
C.CardRarityOrder={"Common","Rare","Epic","Legendary","Mythic","GOD","TROLL","CORRUPTED"}
C.Rarities={}
local function rarity(n,w,s,a,b,col,rank) C.Rarities[n]={weight=w,stars=s,minStat=a,maxStat=b,color=col,rank=rank} end
rarity("Common",54.5,1,20,55,rgb(164,170,183),1)
rarity("Rare",25,2,40,70,rgb(55,150,255),2)
rarity("Epic",12,3,55,82,rgb(173,80,255),3)
rarity("Legendary",5,4,70,92,rgb(255,194,43),4)
rarity("Mythic",1.5,5,85,100,rgb(255,45,125),5)
rarity("GOD",.5,6,95,110,rgb(255,225,110),6)
rarity("Mythical",0,5,85,100,rgb(255,45,125),5)
rarity("TROLL",1,1,1,15,rgb(103,220,80),0)
rarity("CORRUPTED",.5,6,1,120,rgb(255,38,75),6)
rarity("Secret",0,6,85,100,rgb(65,255,220),6)
C.Rarities.Mythical.rainbow=true
C.Rarities.Mythic.rainbow=true
C.Rarities.GOD.rainbow=true
C.Rarities.Secret.rainbow=true
C.Rarities.CORRUPTED.glitch=true
local rainbow={}
for i=0,6 do table.insert(rainbow,ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,.85,1))) end
C.RainbowColors=ColorSequence.new(rainbow)
C.Luck={PassMultiplier=2,BoostMultiplier=2,BoostDuration=900,MaximumMultiplier=4,BoostedRarities={Legendary=true,Mythic=true,GOD=true,CORRUPTED=true}}
C.PowerupOrder={"REROLL","PEEK","STEAL"}
C.Powerups={}
for i,k in ipairs(C.PowerupOrder) do C.Powerups[k]={name=k,description=({"Replace current roll","Reveal one stat","Swap matching filled rows"})[i],color=({rgb(80,155,255),rgb(160,90,255),rgb(255,75,95)})[i],coinPrice=({150,100,350})[i],defaultCount=1} end
C.NormalPowerupUses=1
C.ExtraPowerupUses=2
C.PassOrder={"VIP","DoubleLuck","ExtraPowerups","AllPasses"}
C.Passes={VIP={id=0,name="VIP",price=299,description="1.5x coins and VIP tag"},DoubleLuck={id=0,name="2x Luck",price=399,description="Double Legendary+ weights",randomizedBenefit=true},ExtraPowerups={id=0,name="Extra Powerups",price=799,description="Two uses per power-up"},AllPasses={id=0,name="ALL PASSES",price=1699,description="All three passes",randomizedBenefit=true}}
C.Products={}
local function product(k,n,p,r,d,random,group) C.Products[k]={id=0,name=n,price=p,reward=r,destination=d,randomizedBenefit=random,oneTimeGroup=group} end
product("Reroll3","3 Rerolls",19,{powerups={REROLL=3}},"Powerups")
product("Steal1","1 Steal",29,{powerups={STEAL=1}},"Powerups")
product("Lock1","1 Peek",9,{powerups={PEEK=1}},"Powerups")
product("Reveal3","3 Peeks",9,{powerups={PEEK=3}},"Powerups")
product("LuckBoost","15 Minute Luck Boost",49,{luckSeconds=900},"Shop",true)
product("Coins1000","1,000 Coins",19,{coins=1000},"Coins")
product("Coins5000","5,000 Coins",79,{coins=5000},"Coins")
product("Coins20000","20,000 Coins",249,{coins=20000},"Coins")
product("ExtraSpin","Lucky Spin",19,{paidSpins=1},"LuckySpin",true)
product("ExtraSpin5","5 Lucky Spins",79,{paidSpins=5},"LuckySpin",true)
product("ChairCrate","Chair Crate",49,{paidCrates=1},"Inventory",true)
product("ChairCrate5","5 Chair Crates",199,{paidCrates=5},"Inventory",true)
product("StarterPack","Starter Pack",9,{coins=1000,chair="candy_cane",powerups={REROLL=3}},"Inventory",false,"StarterPack")
product("StarterFinal","Final Starter Offer",19,{coins=1000,chair="candy_cane",powerups={REROLL=3}},"Inventory",false,"StarterPack")
product("DealRerolls","Tiny Deal: 3 Rerolls",3,{powerups={REROLL=3}},"Powerups")
product("DealChair","Tiny Deal: Snow Chair",3,{chair="snow"},"Inventory")
C.DonationAmounts={10,50,100,500,1000,5000,10000}
for _,n in ipairs(C.DonationAmounts) do local k="Donate"..n product(k,"Donation R$"..n,n,{},"Donations") C.Products[k].donation=true end
local function lookup(t,id) if type(id)=="number" and id>0 then for k,v in pairs(t) do if v.id==id then return v,k end end end end
function C.GetProductById(id) return lookup(C.Products,id) end
function C.GetPassById(id) return lookup(C.Passes,id) end
C.OfferOrder={"LuckySpin","StarterPack","TinyDeal","FreeRewards","AllPasses"}
C.StarterPackDuration=86400
C.StarterFinalDuration=86400
C.DealRotationSeconds=7200
C.DealRotation={"DealRerolls","DealChair"}
function C.GetDeal(now) local n=math.floor(now/C.DealRotationSeconds) return C.DealRotation[n%#C.DealRotation+1],(n+1)*C.DealRotationSeconds,n end
C.FreeSpinCooldown=14400
C.SpinPrizes={}
local function prize(n,w,r,reward) table.insert(C.SpinPrizes,{name=n,weight=w,rarity=r,reward=reward}) end
prize("250 Coins",30,"Common",{coins=250})
prize("500 Coins",22,"Rare",{coins=500})
prize("3 Rerolls",15,"Rare",{powerups={REROLL=3}})
prize("2 Peeks",10,"Rare",{powerups={PEEK=2}})
prize("15m Luck Boost",10,"Epic",{luckSeconds=900})
prize("Snow Chair",7,"Common",{chair="snow"})
prize("Gingerbread Chair",4,"Epic",{chair="gingerbread"})
prize("Aurora Chair",1.8,"Mythical",{chair="aurora"})
prize("Santa's Secret Throne",.2,"Secret",{chair="santa_secret"})
C.DailyRewards={{coins=250},{coins=400},{powerups={REROLL=3}},{coins=750},{luckSeconds=900},{coins=1000,powerups={STEAL=1}},{chair="gift_king",coins=1500}}
C.PlaytimeRewards={{seconds=300,reward={coins=150}},{seconds=900,reward={powerups={REROLL=2}}},{seconds=1800,reward={coins=500}},{seconds=3600,reward={coins=1000,luckSeconds=900}}}
C.ChairCrateCoinPrice=1500
C.ChairRarityOrder={"Common","Rare","Epic","Legendary","Mythical","Secret"}
C.ChairCrateWeights={Common=55,Rare=25,Epic=13,Legendary=5,Mythical=1.7,Secret=.3}
C.DuplicateChairRefund={Common=100,Rare=250,Epic=500,Legendary=1000,Mythical=2000,Secret=5000}
C.FeaturedChairRotation=86400
C.TableSkins={}
for _,v in ipairs({{"default","Classic Wood",0,rgb(111,75,53),Enum.Material.WoodPlanks},{"peppermint","Peppermint",750,rgb(220,40,65)},{"ice","Frozen Ice",1500,rgb(105,210,255),Enum.Material.Ice},{"gold","Royal Gold",3500,rgb(255,195,45),Enum.Material.Metal},{"galaxy","Midnight Galaxy",6000,rgb(85,45,170)}}) do C.TableSkins[v[1]]={name=v[2],price=v[3],color=v[4],material=v[5] or Enum.Material.SmoothPlastic} end
C.WinEffects={}
for _,v in ipairs({{"default","Classic Victory",0,rgb(255,210,65),"Confetti"},{"snowstorm","Snowstorm",800,rgb(220,245,255),"Snow"},{"hearts","Heart Burst",1500,rgb(255,80,155),"Hearts"},{"fireworks","Fireworks",3000,rgb(255,180,45),"Fireworks"},{"aurora","Aurora Explosion",6000,rgb(65,255,180),"Aurora"}}) do C.WinEffects[v[1]]={name=v[2],price=v[3],color=v[4],style=v[5]} end
C.SpendTiers={{minimum=100,tier=1,boardFlash=true,color=rgb(255,220,80)},{minimum=500,tier=2,banner=true,color=rgb(255,160,50)},{minimum=1000,tier=3,cameraShake=true,giantNumber=true,color=rgb(190,90,255)},{minimum=5000,tier=4,aurora=true,fireworks=true,duration=6,color=rgb(55,255,200)}}
function C.GetSpendTier(n) local r for _,t in ipairs(C.SpendTiers) do if n>=t.minimum then r=t end end return r end
C.Leaderboards={Robux={title="TOP ROBUX SPENT",field="robuxSpent",color=rgb(70,240,120),store="RobuxSpent"},Wins={title="MOST WINS",field="wins",color=rgb(255,208,65),store="Wins"},Streak={title="BEST WIN STREAK",field="bestStreak",color=rgb(255,105,45),store="Streak"},Score={title="HIGHEST SCORE",field="highScore",color=rgb(175,90,255),store="Score"}}
C.MedalColors={rgb(255,208,55),rgb(200,213,230),rgb(208,135,80)}
C.UI={Panel=rgb(14,15,20),Secondary=rgb(23,25,34),Raised=rgb(33,36,47),Stroke=rgb(48,51,65),Text=rgb(245,246,255),MutedText=rgb(158,164,184),Accent=rgb(255,78,145),Green=rgb(55,215,115),Red=rgb(245,65,85),Gold=rgb(255,205,65),Blue=rgb(65,155,255),Purple=rgb(165,90,255),CornerRadius=12,Font=Enum.Font.FredokaOne,BigFont=Enum.Font.LuckiestGuy,ReferenceWidth=1440,ReferenceHeight=900,MenuOpenTime=.16,MenuCloseTime=.1,MenuStartScale=.88,OfferTileSize=Vector2.new(108,100)}
C.RewardFX={CoinStagger=.06,CoinFlightTime=.48,MaximumCoinTokens=16,IconPunchScale=1.25,XPFlightTime=.65,XPFillTime=.8,ItemFlightTime=.55}
C.World={FolderName="AnimeGirlWorld",GroundSize=Vector3.new(230,2,230),SpawnPosition=Vector3.new(0,4,82),TreePosition=Vector3.new(0,1,-12),TreeHeight=35,SnowColor=rgb(235,242,255),NightColor=rgb(17,26,65),WarmLight=rgb(255,206,145),ClockTime=0,Brightness=2,TablePositions={Vector3.new(-48,1,18),Vector3.new(-24,1,32),Vector3.new(0,1,43),Vector3.new(24,1,32),Vector3.new(48,1,18),Vector3.new(0,1,12)},BoardPositions={Robux=Vector3.new(0,1,-57),Wins=Vector3.new(-62,1,-27),Streak=Vector3.new(62,1,-27),Score=Vector3.new(48,1,-60)},BoardSize=Vector3.new(24,28,1),BoardCanvas=Vector2.new(900,1050),SnowRate=110,SnowLifetime=NumberRange.new(4,7),PartyPosition=Vector3.new(-48,1,-53),WheelPosition=Vector3.new(-38,1,-18),ShowroomPosition=Vector3.new(37,1,-35),FountainPosition=Vector3.new(-47,1,58),RinkPosition=Vector3.new(67,1,63)}
C.Images={}
for _,k in ipairs({"Logo","MenuBackground","CardBack","Coin","XP","Level","Star","Crown","Trophy","Shop","Inventory","Collection","Quests","Codes","Titles","Settings","Invite","Group","Powerups","Donations","Close","Check","Arrow","Lock","Gift","Timer","Robux","LuckySpin","StarterPack","TinyDeal","FreeRewards","AllPasses","Wheel","ChairCrate","RareSparkle","Snowflake","Confetti","Firework","Heart","TutorialArrow","REROLL","STEAL","LOCK","REVEAL","CUTENESS","AURA","BRAINS","STRENGTH","RIZZ","Common","Rare","Epic","Legendary","Mythical","Secret","TROLL","CORRUPTED"}) do C.Images[k]="" end
for _,k in ipairs({"Girls","Chairs","TableSkins","WinEffects","Products","Passes"}) do C.Images[k]={} end
C.Sounds={
 ChristmasMusic="rbxassetid://1838667168",
 FootstepSnow="rbxassetid://10967889761",
 Click="rbxassetid://113397864512278",
 Hover="rbxassetid://17779566040",
 Open="rbxassetid://70452176150315",
 Close="rbxassetid://137081214744553",
 RollTick="rbxassetid://17779566040",
 RollSlow="rbxassetid://113397864512278",
 RollLand="rbxassetid://9119802009",
 Common="rbxassetid://9119802009",
 Rare="rbxassetid://158050602",
 Epic="rbxassetid://9125644410",
 Legendary="rbxassetid://9125644410",
 Mythical="rbxassetid://9125644410",
 CORRUPTED="rbxassetid://9120729973",
 Corrupted="rbxassetid://9120729973",
 TROLL="rbxassetid://116298781032555",
 Troll="rbxassetid://116298781032555",
 PlaceCard="rbxassetid://70452176150315",
 TimerTick="rbxassetid://113397864512278",
 Countdown="rbxassetid://9119802009",
 MatchFound="rbxassetid://9125644410",
 Steal="rbxassetid://9120729973",
 Lock="rbxassetid://70452176150315",
 Reveal="rbxassetid://9125644410",
 Reroll="rbxassetid://137081214744553",
 CountUp="rbxassetid://17779566040",
 Victory="rbxassetid://9125644410",
 Defeat="rbxassetid://116298781032555",
 Coin="rbxassetid://17403146731",
 XP="rbxassetid://9119802009",
 LevelUp="rbxassetid://9125644410",
 Purchase="rbxassetid://9125644410",
 Donation="rbxassetid://9119802009",
 BigDonation="rbxassetid://9125644410",
 Spend1="rbxassetid://9119802009",
 Spend2="rbxassetid://9125644410",
 Spend3="rbxassetid://9120729973",
 Spend4="rbxassetid://9114447104",
 Spin="rbxassetid://17779566040",
 SpinTick="rbxassetid://17779566040",
 SpinPrize="rbxassetid://9125644410",
 Firework="rbxassetid://9114447104",
 DailyClaim="rbxassetid://9125644410",
 QuestComplete="rbxassetid://9125644410",
 NewCard="rbxassetid://9125644410",
}
C.Sounds.Mythic=C.Sounds.Mythical
C.Sounds.GOD=C.Sounds.Mythical
C.Sounds.Peek=C.Sounds.Reveal
C.Images.LOOKS="" C.Images.IQ="" C.Images.PEEK="" C.Images.Mythic="" C.Images.GOD=""
C.MusicVolume=.2
C.SoundVolume=.65
C.UIVolume=.55
C.Skybox={Bk="",Dn="",Ft="",Lf="",Rt="",Up=""}
C.Network={RequestsPerSecond=10,RequestBurst=20,MaxActionLength=64,MaxPayloadKeys=24,MaxStringLength=256}
C.Policy={RequirePaidRandomItemEligibility=true,DenyRandomPurchasesOnPolicyFailure=true,DisableRealPurchasesInMemoryMode=true}
C.CollectionMilestones={25,50,75,100}
C.CollectionRewards={[25]={coins=250},[50]={coins=500},[75]={coins=1000},[100]={coins=2000,chair="collector",title="collector"}}
C.QuestPools={daily={{id="win",event="win",target=3,reward={coins=300}},{id="rare",event="rare",target=2,reward={coins=200}},{id="power",event="power",target=3,reward={powerups={REROLL=2}}},{id="new",event="new",target=3,reward={coins=250}}},weekly={{id="win",event="win",target=15,reward={coins=1500}},{id="rare",event="rare",target=10,reward={coins=1000}},{id="power",event="power",target=20,reward={powerups={STEAL=3}}},{id="new",event="new",target=10,reward={coins=1500}}}}
C.Codes={CHRISTMAS={coins=500,powerups={REROLL=2}}}
C.GroupId=0
C.GroupReward={coins=500}
C.FriendInviteReward={coins=250}
C.Titles={collector={name="Collector",color=rgb(185,90,255)},streak5={name="On Fire",color=rgb(255,140,65)},streak10={name="Unstoppable",color=rgb(255,190,65)},streak25={name="Legend",color=rgb(255,75,145)},spender100={name="Supporter",color=rgb(70,240,120)},spender1000={name="Patron",color=rgb(255,195,45)},spender5000={name="Christmas Angel",color=rgb(85,255,220)}}
C.SpendingTitles={[100]="spender100",[1000]="spender1000",[5000]="spender5000"}
C.DefaultSettings={music=true,sfx=true,ui=true,lowGraphics=false}
function C.FormatNumber(n) n=tonumber(n) or 0 local s=tostring(math.floor(math.abs(tonumber(n) or 0))):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","") return (n<0 and "-" or "")..s end
return C
