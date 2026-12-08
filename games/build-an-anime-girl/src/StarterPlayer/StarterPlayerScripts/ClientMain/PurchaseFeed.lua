-- StarterPlayer/StarterPlayerScripts/ClientMain/PurchaseFeed (ModuleScript)
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local RS=game:GetService("ReplicatedStorage")
local C,R=require(RS.Shared.Config),require(RS.Shared.Remotes)
local P={}
function P.Start(U)
 local feed=U.New("Frame",U.canvas,{Size=UDim2.fromOffset(360,200),Position=UDim2.fromOffset(115,680),BackgroundTransparency=1}) U.List(feed,5)
 R.Purchase.OnClientEvent:Connect(function(d)
 local l=U.Text(feed,d.name.." spent R$"..C.FormatNumber(d.amount).." on "..d.item,UDim2.new(1,0,0,42),nil,C.UI.Gold)
 l.BackgroundTransparency=.12 l.BackgroundColor3=C.UI.Panel U.Round(l)
 U.Play("Purchase")
 task.delay(5,function() if l.Parent then U.Tween(l,.3,{TextTransparency=1,BackgroundTransparency=1}) task.delay(.4,function() l:Destroy() end) end end)
 end)
 R.BigSpend.OnClientEvent:Connect(function(d)
 U.Play("Spend"..tostring(d.tier))
 if d.tier<2 then return end
 local banner=U.New("Frame",U.canvas,{Size=UDim2.fromOffset(720,108),Position=UDim2.new(.5,-360,0,-125),BackgroundColor3=C.UI.Panel,BorderSizePixel=0,ZIndex=25}) U.Round(banner,14)
 U.New("UIStroke",banner,{Color=d.color or C.UI.Gold,Thickness=4})
 local av=U.New("ImageLabel",banner,{Size=UDim2.fromOffset(88,88),Position=UDim2.fromOffset(12,10),Image="",BackgroundColor3=C.UI.Raised}) U.Round(av,12)
 task.spawn(function() local ok,img=pcall(Players.GetUserThumbnailAsync,Players,d.userId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100) if ok and av.Parent then av.Image=img end end)
 U.Text(banner,d.name.."  •  R$"..C.FormatNumber(d.amount),UDim2.new(1,-120,0,62),UDim2.fromOffset(110,5),d.color or C.UI.Gold)
 U.Text(banner,d.item,UDim2.new(1,-120,0,34),UDim2.fromOffset(110,67),C.UI.Text)
 U.Tween(banner,.25,{Position=UDim2.new(.5,-360,0,8)},Enum.EasingStyle.Back)
 for i=1,28 do local f=U.New("Frame",U.canvas,{Size=UDim2.fromOffset(10,16),Position=UDim2.fromScale(math.random(),-.04),BackgroundColor3=Color3.fromHSV(math.random(),.8,1),Rotation=math.random(360),BorderSizePixel=0,ZIndex=22})
 U.Tween(f,1.8+math.random(),{Position=UDim2.fromScale(math.random(),1.08),Rotation=f.Rotation+300}) task.delay(3,function() f:Destroy() end) end
 if d.tier>=3 then
 local number=U.Text(U.canvas,"R$"..C.FormatNumber(d.amount),UDim2.fromOffset(620,140),UDim2.new(.5,-310,.43,-70),d.color or C.UI.Gold) number.ZIndex=30 number.TextStrokeTransparency=.2
 local scale=U.New("UIScale",number,{Scale=.4}) U.Tween(scale,.25,{Scale=1},Enum.EasingStyle.Back)
 task.delay(1.5,function() U.Tween(number,.3,{TextTransparency=1,TextStrokeTransparency=1}) task.delay(.4,function() number:Destroy() end) end)
 if not (U.profile and U.profile.settings.lowGraphics) then
 local t=os.clock() local id="AnimeSpendShake"..tostring(t)
 Run:BindToRenderStep(id,Enum.RenderPriority.Camera.Value+1,function()
 local x=os.clock()-t if x>.45 then Run:UnbindFromRenderStep(id) return end
 local cam=workspace.CurrentCamera if cam then cam.CFrame=cam.CFrame*CFrame.new(math.sin(x*100)*.12*(1-x/.45),math.cos(x*90)*.08*(1-x/.45),0) end
 end)
 end end
 if d.tier>=4 then
 local c=Instance.new("ColorCorrectionEffect") c.Name="LocalDonationAurora" c.TintColor=Color3.fromRGB(170,255,225) c.Saturation=.35 c.Parent=Lighting
 local world=workspace:FindFirstChild(C.World.FolderName) local tree=world and world:FindFirstChild("ChristmasTree") local star=tree and tree:FindFirstChild("StarCore",true)
 if star then
 local e=Instance.new("ParticleEmitter") e.Rate=0 e.Lifetime=NumberRange.new(1.5,2.4) e.Speed=NumberRange.new(18,30) e.SpreadAngle=Vector2.new(180,180) e.Color=C.RainbowColors e.Size=NumberSequence.new(.35,0) e.Acceleration=Vector3.new(0,-8,0) e.LightEmission=.6 e.Parent=star
 task.spawn(function() for i=1,6 do e:Emit(45) task.wait(.8) end task.wait(2) e:Destroy() end)
 end task.delay(6,function() c:Destroy() end)
 end
 task.delay(2.5,function() U.Tween(banner,.2,{Position=UDim2.new(.5,-360,0,-125)}) task.delay(.3,function() banner:Destroy() end) end)
 end)
end
return P
