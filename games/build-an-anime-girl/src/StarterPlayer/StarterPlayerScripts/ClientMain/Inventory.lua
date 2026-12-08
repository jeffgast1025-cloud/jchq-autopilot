-- StarterPlayer/StarterPlayerScripts/ClientMain/Inventory (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local C,H,R=require(RS.Shared.Config),require(RS.Shared.Chairs),require(RS.Shared.Remotes)
local I={}
function I.Start(U)
 local p=U.Panel("Inventory","INVENTORY",C.UI.Blue,UDim2.fromOffset(770,585))
 local tab="chair"
 p.refresh=function()
 U.Clear(p.content)
 for i,v in ipairs({{"chair","CHAIRS"},{"tableSkin","TABLES"},{"winEffect","EFFECTS"}}) do U.Button(p.content,v[2],UDim2.new(1/3,-5,0,44),UDim2.new((i-1)/3,0,0,0),tab==v[1] and C.UI.Blue or C.UI.Raised,function() tab=v[1] p.refresh() end) end
 local prof=U.profile if not prof then return end
 local scroll=U.Scroll(p.content,UDim2.fromOffset(0,54),UDim2.new(1,0,1,-54))
 U.New("UIGridLayout",scroll,{CellSize=UDim2.fromOffset(171,190),CellPadding=UDim2.fromOffset(10,10),SortOrder=Enum.SortOrder.LayoutOrder})
 local owned=tab=="chair" and prof.ownedChairs or tab=="tableSkin" and prof.ownedTableSkins or prof.ownedWinEffects
 for id in pairs(owned) do
 local def=tab=="chair" and H.Get(id) or tab=="tableSkin" and C.TableSkins[id] or C.WinEffects[id]
 if def then
 local f=U.New("Frame",scroll,{BackgroundColor3=C.UI.Secondary,BorderSizePixel=0}) U.Round(f)
 if tab=="chair" then
 local view=U.New("ViewportFrame",f,{Size=UDim2.new(1,0,0,118),BackgroundTransparency=1,Ambient=Color3.fromRGB(180,180,200),LightColor=Color3.new(1,1,1)})
 local cam=U.New("Camera",view,{CFrame=CFrame.lookAt(Vector3.new(7,5,8),Vector3.new(0,2.5,0))}) view.CurrentCamera=cam H.BuildModel(id,view,CFrame.new())
 else U.Icon(f,tab=="tableSkin" and "Shop" or "Trophy",UDim2.new(1,0,0,118),nil,def.color) end
 U.Text(f,def.name,UDim2.new(1,0,0,29),UDim2.fromOffset(0,118),def.rarity and C.Rarities[def.rarity].color or C.UI.Text)
 U.Button(f,prof.equipped[tab]==id and "EQUIPPED" or "EQUIP",UDim2.new(1,-12,0,33),UDim2.fromOffset(6,150),prof.equipped[tab]==id and C.UI.Green or C.UI.Raised,function()
 local action=tab=="chair" and R.Actions.EquipChair or tab=="tableSkin" and R.Actions.EquipTableSkin or R.Actions.EquipWinEffect U.Request(action,{id=id}) end)
 end end
 end
end
return I
