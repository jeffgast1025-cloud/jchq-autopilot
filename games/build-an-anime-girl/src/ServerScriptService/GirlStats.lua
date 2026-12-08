-- ServerScriptService/GirlStats (ModuleScript)
-- Never replicate this module or its values to clients.
local G=require(game:GetService("ReplicatedStorage").Shared.Girls)
local C=require(game:GetService("ReplicatedStorage").Shared.Config)
local values={
 ["zero_two"]={LOOKS=99,IQ=85,AURA=100,RIZZ=96,STRENGTH=98},
 ["ichigo"]={LOOKS=69,IQ=70,AURA=62,RIZZ=59,STRENGTH=65},
 ["kokoro"]={LOOKS=55,IQ=47,AURA=40,RIZZ=52,STRENGTH=25},
 ["ai_hoshino"]={LOOKS=100,IQ=91,AURA=100,RIZZ=100,STRENGTH=85},
 ["akane_kurokawa"]={LOOKS=88,IQ=92,AURA=87,RIZZ=83,STRENGTH=71},
 ["kana_arima"]={LOOKS=82,IQ=75,AURA=77,RIZZ=80,STRENGTH=55},
 ["ruby_hoshino"]={LOOKS=92,IQ=75,AURA=90,RIZZ=91,STRENGTH=70},
 ["mem_cho"]={LOOKS=70,IQ=69,AURA=65,RIZZ=70,STRENGTH=40},
 ["miyako_saitou"]={LOOKS=69,IQ=82,AURA=80,RIZZ=78,STRENGTH=58},
 ["mai_sakurajima"]={LOOKS=91,IQ=88,AURA=92,RIZZ=92,STRENGTH=73},
 ["rio_futaba"]={LOOKS=70,IQ=82,AURA=73,RIZZ=64,STRENGTH=56},
 ["nodoka_toyohama"]={LOOKS=55,IQ=43,AURA=48,RIZZ=52,STRENGTH=28},
 ["lucy"]={LOOKS=88,IQ=92,AURA=92,RIZZ=90,STRENGTH=84},
 ["rebecca"]={LOOKS=77,IQ=59,AURA=80,RIZZ=72,STRENGTH=82},
 ["kiwi"]={LOOKS=43,IQ=70,AURA=69,RIZZ=50,STRENGTH=51},
 ["dorio"]={LOOKS=38,IQ=43,AURA=52,RIZZ=40,STRENGTH=55},
 ["minene_uryuu"]={LOOKS=64,IQ=77,AURA=80,RIZZ=65,STRENGTH=82},
 ["mitsuha_miyamizu"]={LOOKS=70,IQ=63,AURA=65,RIZZ=66,STRENGTH=42},
 ["miki_okudera"]={LOOKS=53,IQ=49,AURA=55,RIZZ=55,STRENGTH=30},
 ["koko_kaga"]={LOOKS=82,IQ=66,AURA=80,RIZZ=82,STRENGTH=56},
 ["linda"]={LOOKS=69,IQ=69,AURA=70,RIZZ=66,STRENGTH=52},
 ["chinami_oka"]={LOOKS=55,IQ=47,AURA=45,RIZZ=50,STRENGTH=24},
 ["marin_kitagawa"]={LOOKS=92,IQ=76,AURA=89,RIZZ=92,STRENGTH=70},
 ["makima"]={LOOKS=96,IQ=108,AURA=110,RIZZ=105,STRENGTH=107},
 ["himeno"]={LOOKS=74,IQ=69,AURA=80,RIZZ=82,STRENGTH=76},
 ["kobeni"]={LOOKS=53,IQ=35,AURA=22,RIZZ=25,STRENGTH=55},
 ["reze"]={LOOKS=92,IQ=83,AURA=89,RIZZ=91,STRENGTH=92},
 ["alya"]={LOOKS=82,IQ=82,AURA=80,RIZZ=79,STRENGTH=55},
 ["masha"]={LOOKS=70,IQ=65,AURA=66,RIZZ=70,STRENGTH=40},
 ["suzune_horikita"]={LOOKS=76,IQ=82,AURA=80,RIZZ=58,STRENGTH=79},
 ["kei_karuizawa"]={LOOKS=70,IQ=55,AURA=59,RIZZ=68,STRENGTH=40},
 ["sae_chabashira"]={LOOKS=40,IQ=55,AURA=55,RIZZ=43,STRENGTH=44},
 ["yumeko_jabami"]={LOOKS=90,IQ=92,AURA=92,RIZZ=90,STRENGTH=70},
 ["kirari_momobami"]={LOOKS=92,IQ=100,AURA=100,RIZZ=94,STRENGTH=85},
 ["yor_forger"]={LOOKS=99,IQ=85,AURA=95,RIZZ=96,STRENGTH=100},
 ["emilia"]={LOOKS=92,IQ=81,AURA=90,RIZZ=89,STRENGTH=92},
 ["rem"]={LOOKS=82,IQ=70,AURA=77,RIZZ=80,STRENGTH=82},
 ["crusch_karsten"]={LOOKS=56,IQ=70,AURA=70,RIZZ=62,STRENGTH=70},
 ["frieren"]={LOOKS=95,IQ=109,AURA=106,RIZZ=95,STRENGTH=110},
 ["fern"]={LOOKS=70,IQ=70,AURA=65,RIZZ=45,STRENGTH=70},
 ["potato_girl"]={LOOKS=5,IQ=3,AURA=2,RIZZ=1,STRENGTH=7},
 ["blurry_screenshot"]={LOOKS=2,IQ=1,AURA=3,RIZZ=2,STRENGTH=4},
 ["cardboard_cutout"]={LOOKS=12,IQ=1,AURA=5,RIZZ=7,STRENGTH=1},
 ["wifi_disconnected"]={LOOKS=1,IQ=1,AURA=1,RIZZ=1,STRENGTH=1},
 ["microwave_chan"]={LOOKS=4,IQ=3,AURA=8,RIZZ=2,STRENGTH=15},
 ["suspicious_snowman"]={LOOKS=15,IQ=2,AURA=4,RIZZ=3,STRENGTH=9},
}
local A={}
function A.Roll(luck,rng)
 local card=G.Roll(luck,rng)
 local base=values[card.originalId or card.id]
 assert(base,"Missing server stats for "..card.id)
 card.stats={}
 for _,k in ipairs(C.StatOrder) do
 card.stats[k]=card.corrupted and (rng:NextNumber()<.5 and 1 or 120) or base[k]
 end
 return card
end
return A
