-- ReplicatedStorage/Shared/Girls (ModuleScript)
local C=require(script.Parent.Config)
local G={List={},ById={},ByRarity={},NormalPool={},Index={},IndexById={},AnimeOrder={}}
local rng=Random.new()
for _,r in ipairs(C.CardRarityOrder) do G.ByRarity[r]={} end
local seen={}
local function add(id,name,anime,rarity)
 local r=C.Rarities[rarity]
 local initials=""
 for word in name:gmatch("%w+") do if #initials<2 then initials..=word:sub(1,1):upper() end end
 local card={id=id,name=name,anime=anime,rarity=rarity,stars=r.stars,imageId="",initials=initials,color=Color3.fromHSV((#G.List*.137)%1,.55,.75),portrayal="Adult / older-teen alternate portrayal"}
 G.ById[id]=card
 table.insert(G.List,card)
 table.insert(G.ByRarity[rarity],card)
 if rarity~="TROLL" then table.insert(G.NormalPool,card) end
 if not seen[anime] then seen[anime]=true table.insert(G.AnimeOrder,anime) end
end
add("zero_two","Zero Two","Darling in the Franxx","Mythic")
add("ichigo","Ichigo","Darling in the Franxx","Rare")
add("kokoro","Kokoro","Darling in the Franxx","Common")
add("ai_hoshino","Ai Hoshino","Oshi no Ko","Mythic")
add("akane_kurokawa","Akane Kurokawa","Oshi no Ko","Legendary")
add("kana_arima","Kana Arima","Oshi no Ko","Epic")
add("ruby_hoshino","Ruby Hoshino","Oshi no Ko","Legendary")
add("mem_cho","MEM-cho","Oshi no Ko","Rare")
add("miyako_saitou","Miyako Saitou","Oshi no Ko","Epic")
add("mai_sakurajima","Mai Sakurajima","Rascal Does Not Dream","Legendary")
add("rio_futaba","Rio Futaba","Rascal Does Not Dream","Epic")
add("nodoka_toyohama","Nodoka Toyohama","Rascal Does Not Dream","Common")
add("lucy","Lucy","Cyberpunk Edgerunners","Legendary")
add("rebecca","Rebecca","Cyberpunk Edgerunners","Epic")
add("kiwi","Kiwi","Cyberpunk Edgerunners","Rare")
add("dorio","Dorio","Cyberpunk Edgerunners","Common")
add("minene_uryuu","Minene Uryuu","Future Diary","Epic")
add("mitsuha_miyamizu","Mitsuha Miyamizu","Your Name","Rare")
add("miki_okudera","Miki Okudera","Your Name","Common")
add("koko_kaga","Koko Kaga","Golden Time","Epic")
add("linda","Linda","Golden Time","Rare")
add("chinami_oka","Chinami Oka","Golden Time","Common")
add("marin_kitagawa","Marin Kitagawa","My Dress-Up Darling","Legendary")
add("makima","Makima","Chainsaw Man","GOD")
add("himeno","Himeno","Chainsaw Man","Epic")
add("kobeni","Kobeni Higashiyama","Chainsaw Man","Common")
add("reze","Reze","Chainsaw Man","Legendary")
add("alya","Alya","Alya Sometimes Hides Her Feelings in Russian","Epic")
add("masha","Maria Kujou","Alya Sometimes Hides Her Feelings in Russian","Rare")
add("suzune_horikita","Suzune Horikita","Classroom of the Elite","Epic")
add("kei_karuizawa","Kei Karuizawa","Classroom of the Elite","Rare")
add("sae_chabashira","Sae Chabashira","Classroom of the Elite","Common")
add("yumeko_jabami","Yumeko Jabami","Kakegurui","Legendary")
add("kirari_momobami","Kirari Momobami","Kakegurui","Mythic")
add("yor_forger","Yor Forger","Spy x Family","Mythic")
add("emilia","Emilia","Re:Zero","Legendary")
add("rem","Rem","Re:Zero","Epic")
add("crusch_karsten","Crusch Karsten","Re:Zero","Rare")
add("frieren","Frieren","Frieren: Beyond Journey's End","GOD")
add("fern","Fern","Frieren: Beyond Journey's End","Rare")
add("potato_girl","Potato Girl","TROLL","TROLL")
add("blurry_screenshot","Blurry Screenshot","TROLL","TROLL")
add("cardboard_cutout","Cardboard Cutout","TROLL","TROLL")
add("wifi_disconnected","Wi-Fi Disconnected","TROLL","TROLL")
add("microwave_chan","Microwave-chan","TROLL","TROLL")
add("suspicious_snowman","Suspicious Snowman","TROLL","TROLL")
assert(#G.NormalPool==40 and #G.ByRarity.TROLL==6)
function G.Get(id) return G.ById[id] end
function G.CopyCard(c)
 local v=table.clone(c)
 v.stats=nil
 v.imageId=C.Images.Girls[c.originalId or c.id] or c.imageId or ""
 return v
end
function G.IsRare(c) return C.Rarities[c.rarity].rank>=4 end
function G.GetBestStat(c,rows)
 local best,value=nil,-math.huge
 for _,k in ipairs(C.StatOrder) do if not (rows or {})[k] and c.stats and c.stats[k]>value then best,value=k,c.stats[k] end end
 return best,value
end
local function corrupt(original,random)
 local c=G.CopyCard(original)
 c.originalId=c.id
 c.id="corrupted_"..c.id
 c.rarity="CORRUPTED"
 c.stars=6
 c.corrupted=true
 return c
end
function G.CreateCorrupted(random) random=random or rng return corrupt(G.NormalPool[random:NextInteger(1,#G.NormalPool)],random) end
for _,c in ipairs(G.List) do
 table.insert(G.Index,c) G.IndexById[c.id]=c
 if c.rarity~="TROLL" then local v=corrupt(c,nil) table.insert(G.Index,v) G.IndexById[v.id]=v end
end
function G.GetIndexCard(id) local c=G.IndexById[id] return c and G.CopyCard(c) end
function G.GetWeights(luck)
 luck=math.clamp(tonumber(luck) or 1,1,C.Luck.MaximumMultiplier)
 local w,total={},0
 for _,r in ipairs(C.CardRarityOrder) do w[r]=C.Rarities[r].weight*(C.Luck.BoostedRarities[r] and luck or 1) total+=w[r] end
 return w,total
end
function G.GetOdds(luck) local w,t=G.GetWeights(luck) for k,v in pairs(w) do w[k]=v/t*100 end return w end
function G.GetIndividualOdds(luck)
 local w=G.GetOdds(luck) local result={}
 for _,c in ipairs(G.Index) do
 local n=c.corrupted and #G.NormalPool or #G.ByRarity[c.rarity]
 local entry={id=c.id,name=c.name,rarity=c.rarity,percent=w[c.rarity]/n}
 if c.corrupted then entry.statCombinations=32 entry.percentPerCombination=entry.percent/32 end
 table.insert(result,entry)
 end
 return result
end
function G.Roll(luck,random)
 random=random or rng
 local w,total=G.GetWeights(luck)
 local target=random:NextNumber(0,total)
 for _,r in ipairs(C.CardRarityOrder) do
 target-=w[r]
 if target<=0 then
 if r=="CORRUPTED" then return G.CreateCorrupted(random) end
 local p=G.ByRarity[r] return G.CopyCard(p[random:NextInteger(1,#p)])
 end end
 return G.CreateCorrupted(random)
end
return G
