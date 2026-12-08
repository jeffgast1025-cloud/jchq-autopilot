-- ReplicatedStorage/Shared/Girls (ModuleScript)
local C=require(script.Parent.Config)
local G={List={},ById={},ByRarity={},NormalPool={},Index={},IndexById={},AnimeOrder={}}
local rng=Random.new()
for _,r in ipairs(C.CardRarityOrder) do G.ByRarity[r]={} end
local seen={}
local function add(id,name,anime,rarity,values)
 local r=C.Rarities[rarity]
 local stats={}
 for i,k in ipairs(C.StatOrder) do stats[k]=math.clamp(values[i],r.minStat,r.maxStat) end
 local initials=""
 for word in name:gmatch("%w+") do if #initials<2 then initials..=word:sub(1,1):upper() end end
 local card={id=id,name=name,anime=anime,rarity=rarity,stars=r.stars,stats=stats,imageId="",initials=initials,color=Color3.fromHSV((#G.List*.137)%1,.55,.75),portrayal="Adult / older-teen alternate portrayal"}
 G.ById[id]=card
 table.insert(G.List,card)
 table.insert(G.ByRarity[rarity],card)
 if rarity~="TROLL" then table.insert(G.NormalPool,card) end
 if not seen[anime] then seen[anime]=true table.insert(G.AnimeOrder,anime) end
end
add("zero_two","Zero Two","Darling in the Franxx","Mythical",{99,100,85,98,96})
add("ichigo","Ichigo","Darling in the Franxx","Rare",{69,62,70,65,59})
add("kokoro","Kokoro","Darling in the Franxx","Common",{55,40,47,25,52})
add("ai_hoshino","Ai Hoshino","Oshi no Ko","Mythical",{100,100,91,85,100})
add("akane_kurokawa","Akane Kurokawa","Oshi no Ko","Legendary",{88,87,92,71,83})
add("kana_arima","Kana Arima","Oshi no Ko","Epic",{82,77,75,55,80})
add("ruby_hoshino","Ruby Hoshino","Oshi no Ko","Legendary",{92,90,75,70,91})
add("mem_cho","MEM-cho","Oshi no Ko","Rare",{70,65,69,40,70})
add("miyako_saitou","Miyako Saitou","Oshi no Ko","Epic",{69,80,82,58,78})
add("mai_sakurajima","Mai Sakurajima","Rascal Does Not Dream","Legendary",{91,92,88,73,92})
add("rio_futaba","Rio Futaba","Rascal Does Not Dream","Epic",{70,73,82,56,64})
add("nodoka_toyohama","Nodoka Toyohama","Rascal Does Not Dream","Common",{55,48,43,28,52})
add("lucy","Lucy","Cyberpunk Edgerunners","Legendary",{88,92,92,84,90})
add("rebecca","Rebecca","Cyberpunk Edgerunners","Epic",{77,80,59,82,72})
add("kiwi","Kiwi","Cyberpunk Edgerunners","Rare",{43,69,70,51,50})
add("dorio","Dorio","Cyberpunk Edgerunners","Common",{38,52,43,55,40})
add("minene_uryuu","Minene Uryuu","Future Diary","Epic",{64,80,77,82,65})
add("mitsuha_miyamizu","Mitsuha Miyamizu","Your Name","Rare",{70,65,63,42,66})
add("miki_okudera","Miki Okudera","Your Name","Common",{53,55,49,30,55})
add("koko_kaga","Koko Kaga","Golden Time","Epic",{82,80,66,56,82})
add("linda","Linda","Golden Time","Rare",{69,70,69,52,66})
add("chinami_oka","Chinami Oka","Golden Time","Common",{55,45,47,24,50})
add("marin_kitagawa","Marin Kitagawa","My Dress-Up Darling","Legendary",{92,89,76,70,92})
add("makima","Makima","Chainsaw Man","Mythical",{93,100,99,100,98})
add("himeno","Himeno","Chainsaw Man","Epic",{74,80,69,76,82})
add("kobeni","Kobeni Higashiyama","Chainsaw Man","Common",{53,22,35,55,25})
add("reze","Reze","Chainsaw Man","Legendary",{92,89,83,92,91})
add("alya","Alya","Alya Sometimes Hides Her Feelings in Russian","Epic",{82,80,82,55,79})
add("masha","Maria Kujou","Alya Sometimes Hides Her Feelings in Russian","Rare",{70,66,65,40,70})
add("suzune_horikita","Suzune Horikita","Classroom of the Elite","Epic",{76,80,82,79,58})
add("kei_karuizawa","Kei Karuizawa","Classroom of the Elite","Rare",{70,59,55,40,68})
add("sae_chabashira","Sae Chabashira","Classroom of the Elite","Common",{40,55,55,44,43})
add("yumeko_jabami","Yumeko Jabami","Kakegurui","Legendary",{90,92,92,70,90})
add("kirari_momobami","Kirari Momobami","Kakegurui","Mythical",{92,100,100,85,94})
add("yor_forger","Yor Forger","Spy x Family","Mythical",{99,95,85,100,96})
add("emilia","Emilia","Re:Zero","Legendary",{92,90,81,92,89})
add("rem","Rem","Re:Zero","Epic",{82,77,70,82,80})
add("crusch_karsten","Crusch Karsten","Re:Zero","Rare",{56,70,70,70,62})
add("frieren","Frieren","Frieren: Beyond Journey's End","Mythical",{91,100,100,100,85})
add("fern","Fern","Frieren: Beyond Journey's End","Rare",{70,65,70,70,45})
add("potato_girl","Potato Girl","TROLL","TROLL",{5,2,3,7,1})
add("blurry_screenshot","Blurry Screenshot","TROLL","TROLL",{2,3,1,4,2})
add("cardboard_cutout","Cardboard Cutout","TROLL","TROLL",{12,5,1,1,7})
add("wifi_disconnected","Wi-Fi Disconnected","TROLL","TROLL",{1,1,1,1,1})
add("microwave_chan","Microwave-chan","TROLL","TROLL",{4,8,3,15,2})
add("suspicious_snowman","Suspicious Snowman","TROLL","TROLL",{15,4,2,9,3})
assert(#G.NormalPool==40 and #G.ByRarity.TROLL==6)
function G.Get(id) return G.ById[id] end
function G.CopyCard(c)
 local v=table.clone(c)
 v.stats=table.clone(c.stats)
 v.imageId=C.Images.Girls[c.originalId or c.id] or c.imageId or ""
 return v
end
function G.IsRare(c) return C.Rarities[c.rarity].rank>=4 end
function G.GetBestStat(c,rows)
 local best,value=nil,-math.huge
 for _,k in ipairs(C.StatOrder) do if not (rows or {})[k] and c.stats[k]>value then best,value=k,c.stats[k] end end
 return best,value
end
local function corrupt(original,random)
 local c=G.CopyCard(original)
 c.originalId=c.id
 c.id="corrupted_"..c.id
 c.rarity="CORRUPTED"
 c.stars=6
 c.corrupted=true
 for _,k in ipairs(C.StatOrder) do c.stats[k]=random and (random:NextNumber()<.5 and 1 or 120) or 1 end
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
