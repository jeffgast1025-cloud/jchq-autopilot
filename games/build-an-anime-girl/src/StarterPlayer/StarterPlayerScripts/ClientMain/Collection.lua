-- StarterPlayer/StarterPlayerScripts/ClientMain/Collection (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local C,G,R=require(RS.Shared.Config),require(RS.Shared.Girls),require(RS.Shared.Remotes)
local K={}
function K.Start(U)
 local p=U.Panel("Collection","COLLECTION",C.UI.Purple,UDim2.fromOffset(920,660))
 local anime="All"
 p.refresh=function()
 U.Clear(p.content)
 local profile=U.profile if not profile then return end
 local tabs=U.New("ScrollingFrame",p.content,{Size=UDim2.new(1,0,0,46),BackgroundTransparency=1,ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.X,AutomaticCanvasSize=Enum.AutomaticSize.X,CanvasSize=UDim2.new()})
 U.New("UIListLayout",tabs,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6)})
 local names={"All"} for _,n in ipairs(G.AnimeOrder) do table.insert(names,n) end
 for _,n in ipairs(names) do U.Button(tabs,n,UDim2.fromOffset(158,40),nil,anime==n and C.UI.Purple or C.UI.Raised,function() anime=n p.refresh() end) end
 local collected,total=0,0 local filtered={}
 for _,card in ipairs(G.Index) do if anime=="All" or card.anime==anime then table.insert(filtered,card) total+=1 if profile.collection[card.id] then collected+=1 end end end
 U.Text(p.content,collected.." / "..total,UDim2.new(1,0,0,30),UDim2.fromOffset(0,52),C.UI.Purple)
 local bar=U.New("Frame",p.content,{Size=UDim2.new(1,0,0,10),Position=UDim2.fromOffset(0,86),BackgroundColor3=C.UI.Raised,BorderSizePixel=0}) U.Round(bar,5)
 U.Round(U.New("Frame",bar,{Size=UDim2.fromScale(total>0 and collected/total or 0,1),BackgroundColor3=C.UI.Purple,BorderSizePixel=0}),5)
 for i,m in ipairs(C.CollectionMilestones) do local done=profile.collectionClaims[anime..":"..m] local can=collected*100>=total*m
 local b=U.Button(p.content,m.."%  "..(done and "✓" or can and "🎁" or "🔒"),UDim2.new(.25,-6,0,42),UDim2.new((i-1)*.25,0,0,104),done and C.UI.Green or can and C.UI.Purple or C.UI.Raised,function() U.Request(R.Actions.ClaimCollection,{anime=anime,milestone=m}) end) end
 local scroll=U.Scroll(p.content,UDim2.fromOffset(0,160),UDim2.new(1,0,1,-160))
 U.New("UIGridLayout",scroll,{CellSize=UDim2.fromOffset(162,218),CellPadding=UDim2.fromOffset(12,12)})
 for _,card in ipairs(filtered) do local c=G.GetIndexCard(card.id) local entry=profile.collection[c.id] if entry then c.stats=entry.stats or c.stats end U.Card(scroll,c,UDim2.fromOffset(162,218),nil,entry~=nil) end
 end
end
return K
