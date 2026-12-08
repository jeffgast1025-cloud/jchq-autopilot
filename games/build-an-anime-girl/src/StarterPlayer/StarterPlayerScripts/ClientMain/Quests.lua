-- StarterPlayer/StarterPlayerScripts/ClientMain/Quests (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local P=game:GetService("Players").LocalPlayer
local Social=game:GetService("SocialService")
local C,R=require(RS.Shared.Config),require(RS.Shared.Remotes)
local Q={}
function Q.Start(U)
 local q=U.Panel("Quests","QUESTS",C.UI.Green,UDim2.fromOffset(700,580))
 q.refresh=function()
 U.Clear(q.content) local scroll=U.Scroll(q.content,UDim2.new(),UDim2.fromScale(1,1)) U.List(scroll,8)
 local p=U.profile if not p then return end
 for _,kind in ipairs({"daily","weekly"}) do
 U.Text(scroll,kind:upper(),UDim2.new(1,0,0,30),nil,C.UI.Green)
 local quest=p.quests[kind] local defs=C.QuestPools[kind]
 for i=1,3 do local d=defs[(quest.period+i-1)%#defs+1] local n=quest.progress[d.id] or 0
 local f=U.New("Frame",scroll,{Size=UDim2.new(1,-8,0,75),BackgroundColor3=C.UI.Secondary,BorderSizePixel=0}) U.Round(f)
 U.Text(f,({win="Win matches",rare="Roll Legendary+",power="Use power-ups",new="Discover cards"})[d.event].."  "..n.."/"..d.target,UDim2.new(.67,-10,0,34),UDim2.fromOffset(8,3))
 local bar=U.New("Frame",f,{Size=UDim2.new(.65,0,0,10),Position=UDim2.fromOffset(8,47),BackgroundColor3=C.UI.Raised,BorderSizePixel=0}) U.Round(bar,5) U.Round(U.New("Frame",bar,{Size=UDim2.fromScale(math.min(1,n/d.target),1),BackgroundColor3=C.UI.Green,BorderSizePixel=0}),5)
 U.Button(f,quest.claimed[d.id] and "✓" or "CLAIM",UDim2.new(.28,0,.75,0),UDim2.fromScale(.7,.12),n>=d.target and C.UI.Green or C.UI.Raised,function() local r=U.Request(R.Actions.ClaimQuest,{kind=kind,id=d.id}) if r.ok then U.Play("QuestComplete") end end)
 end end
 end
 local codes=U.Panel("Codes","CODES",C.UI.Accent,UDim2.fromOffset(430,250))
 local input=U.New("TextBox",codes.content,{Size=UDim2.new(1,0,0,55),PlaceholderText="Enter code",Text="",ClearTextOnFocus=false,BackgroundColor3=C.UI.Secondary,TextColor3=C.UI.Text,Font=C.UI.Font,TextScaled=true}) U.Round(input)
 U.Button(codes.content,"REDEEM",UDim2.new(1,0,0,55),UDim2.fromOffset(0,70),C.UI.Accent,function() U.Request(R.Actions.RedeemCode,{code=input.Text}) end)
 local titles=U.Panel("Titles","TITLES",C.UI.Gold,UDim2.fromOffset(510,450))
 titles.refresh=function() U.Clear(titles.content) local s=U.Scroll(titles.content,UDim2.new(),UDim2.fromScale(1,1)) U.List(s,8)
 U.Button(s,"NONE",UDim2.new(1,0,0,45),nil,C.UI.Raised,function() U.Request(R.Actions.EquipTitle,{id=""}) end)
 for id,t in pairs(C.Titles) do local owned=U.profile and U.profile.ownedTitles[id] U.Button(s,t.name..(owned and "  ✓" or "  🔒"),UDim2.new(1,0,0,45),nil,owned and t.color or C.UI.Raised,function() if owned then U.Request(R.Actions.EquipTitle,{id=id}) end end) end
 end
 local invite=U.Panel("Invite","FRIENDS & GROUP",C.UI.Blue,UDim2.fromOffset(510,440))
 invite.refresh=function()
 U.Clear(invite.content) U.List(invite.content,8)
 U.Button(invite.content,"INVITE FRIEND",UDim2.new(1,0,0,58),nil,C.UI.Blue,function()
 local ok,can=pcall(Social.CanSendGameInviteAsync,Social,P)
 if ok and can then local options=Instance.new("ExperienceInviteOptions") options.LaunchData="invite:"..P.UserId pcall(Social.PromptGameInvite,Social,P,options) else U.Notify("Invites unavailable") end end)
 U.Button(invite.content,"GROUP GIFT  •  500 ●",UDim2.new(1,0,0,58),nil,C.UI.Green,function() U.Request(R.Actions.ClaimGroup,{}) end)
 local state=R.FetchState() local progression=state.extra and state.extra.progression
 for _,id in ipairs(progression and progression.inviteClaims or {}) do U.Button(invite.content,"FRIEND GIFT  •  250 ●",UDim2.new(1,0,0,48),nil,C.UI.Gold,function() U.Request(R.Actions.ClaimInvite,{userId=id}) end) end
 end
end
return Q
