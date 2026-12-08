-- StarterPlayer/StarterPlayerScripts/ClientMain/SnowFX (ModuleScript)
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Lighting=game:GetService("Lighting")
local C=require(RS.Shared.Config)
local N={}
local pl=Players.LocalPlayer
local snow,emitter,guide,arrow,source,target,highlight
local low=false
function N.Apply(settings)
 low=settings and settings.lowGraphics==true
 if emitter then emitter.Enabled=not low end
 local world=workspace:FindFirstChild(C.World.FolderName)
 if world then for _,o in ipairs(world:GetDescendants()) do
 if o:IsA("ParticleEmitter") or o:IsA("Smoke") then o.Enabled=not low
 elseif o:IsA("PointLight") or o:IsA("SpotLight") then if o:GetAttribute("OriginalShadows")==nil then o:SetAttribute("OriginalShadows",o.Shadows) end o.Shadows=not low and o:GetAttribute("OriginalShadows") or false end
 end end
 for _,o in ipairs(Lighting:GetChildren()) do if o:IsA("BloomEffect") or o:IsA("SunRaysEffect") then o.Enabled=not low end end
end
local function destroyGuide()
 if guide then guide:Destroy() guide=nil end
 if arrow then arrow:Destroy() arrow=nil end
 if highlight then highlight:Destroy() highlight=nil end
 if source then source:Destroy() source=nil end
 if target then target:Destroy() target=nil end
end
local function makeGuide(root,seat)
 destroyGuide()
 source=Instance.new("Attachment") source.Name="LocalGuideStart" source.Position=Vector3.new(0,-1.5,0) source.Parent=root
 target=Instance.new("Attachment") target.Name="LocalGuideEnd" target.Position=Vector3.new(0,.6,0) target.Parent=seat
 guide=Instance.new("Beam") guide.Attachment0=source guide.Attachment1=target guide.Color=ColorSequence.new(Color3.new(1,1,1)) guide.Transparency=NumberSequence.new(.25) guide.Width0=.14 guide.Width1=.22 guide.FaceCamera=true guide.LightEmission=0
 if C.Images.Arrow~="" then guide.Texture=C.Images.Arrow guide.TextureMode=Enum.TextureMode.Wrap guide.TextureLength=2.5 guide.TextureSpeed=2 end
 guide.Parent=root
 highlight=Instance.new("Highlight") highlight.Name="LocalFreeChairOutline" highlight.FillTransparency=1 highlight.OutlineColor=Color3.new(1,1,1) highlight.OutlineTransparency=0 highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
 highlight.Adornee=seat.Parent:FindFirstChild("ChairVisual"..seat:GetAttribute("Slot")) or seat highlight.Parent=workspace
 arrow=Instance.new("WedgePart") arrow.Name="LocalGuideArrow" arrow.Size=Vector3.new(.9,.35,1.3) arrow.Color=Color3.new(1,1,1) arrow.Material=Enum.Material.SmoothPlastic arrow.Anchored=true arrow.CanCollide=false arrow.CanTouch=false arrow.CanQuery=false arrow.CastShadow=false arrow.Parent=workspace
end
local function nearest(root)
 local world=workspace:FindFirstChild(C.World.FolderName) local tables=world and world:FindFirstChild("Tables") if not tables then return end
 local best,dist=nil,C.GuidanceDistance
 for _,m in ipairs(tables:GetChildren()) do
 local state=m:GetAttribute("State")
 if state=="Idle" or state=="Queue" then for _,o in ipairs(m:GetChildren()) do
 if o:IsA("Seat") and not o.Occupant and not o.Disabled and not o:GetAttribute("Reserved") then local d=(root.Position-o.Position).Magnitude if d<dist then best,dist=o,d end end
 end end end return best
end
function N.Start(U)
 snow=Instance.new("Part") snow.Name="LocalCameraSnow" snow.Size=Vector3.new(45,.1,45) snow.Transparency=1 snow.Anchored=true snow.CanCollide=false snow.CanTouch=false snow.CanQuery=false snow.CastShadow=false snow.Parent=workspace
 emitter=Instance.new("ParticleEmitter") emitter.Name="Snow" emitter.Rate=C.World.SnowRate emitter.Lifetime=NumberRange.new(3,5) emitter.Speed=NumberRange.new(3,6) emitter.EmissionDirection=Enum.NormalId.Bottom emitter.SpreadAngle=Vector2.new(10,10) emitter.Acceleration=Vector3.new(1,-2,0) emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.11),NumberSequenceKeypoint.new(.5,.16),NumberSequenceKeypoint.new(1,.09)}) emitter.Color=ColorSequence.new(Color3.fromRGB(245,249,255)) emitter.Transparency=NumberSequence.new(.25) emitter.LightInfluence=.2
 if C.Images.Snowflake~="" then emitter.Texture=C.Images.Snowflake end emitter.Parent=snow
 local selected,lastRoot,nextCheck=nil,nil,0
 Run.RenderStepped:Connect(function()
 local cam=workspace.CurrentCamera if cam then snow.CFrame=CFrame.new(cam.CFrame.Position+Vector3.new(0,15,0)) end
 local ch=pl.Character local root=ch and ch:FindFirstChild("HumanoidRootPart") local hum=ch and ch:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Sit or U.inMatch or pl:GetAttribute("InMatch") then if guide then destroyGuide() end selected=nil return end
 if os.clock()>=nextCheck or root~=lastRoot then
 nextCheck=os.clock()+.3 local seat=nearest(root)
 if seat~=selected or root~=lastRoot or (seat and not guide) then selected=seat lastRoot=root if seat then makeGuide(root,seat) else destroyGuide() end end
 end
 if arrow and selected and selected.Parent then
 local a=root.Position-Vector3.new(0,1.5,0) local b=selected.Position+Vector3.new(0,.65,0)
 local t=(os.clock()*.6)%1 local pos=a:Lerp(b,t) if (b-pos).Magnitude>.1 then arrow.CFrame=CFrame.lookAt(pos,b)*CFrame.Angles(0,math.pi,0) end
 end
 end)
 N.Apply(U.profile and U.profile.settings)
end
return N
