-- ServerScriptService/LeaderboardService (ModuleScript)
local Players=game:GetService("Players")
local DSS=game:GetService("DataStoreService")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local L={}
local C,R,D,ctx
local stores,allTime,sessionSpent,avatarCache,nameCache,dirty={},{},{},{},{},{}
local currentTab="Server"
local lastPurchase=nil
local crownUser=nil
local refreshPending=false
local function profileValues(pl)
 local p=D:GetPublic(pl)
 return p and {Robux=p.robuxSpent,Wins=p.wins,Streak=p.bestStreak,Score=math.floor(p.highScore*100+.5)} or nil
end
local function userName(id)
 local p=Players:GetPlayerByUserId(id) if p then return p.DisplayName end
 if nameCache[id] then return nameCache[id] end
 local ok,n=pcall(Players.GetNameFromUserIdAsync,Players,id)
 if ok then nameCache[id]=n return n end return "Player "..id
end
local function avatar(id)
 if avatarCache[id] then return avatarCache[id] end
 local ok,img,ready=pcall(Players.GetUserThumbnailAsync,Players,id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)
 if ok and ready then avatarCache[id]=img return img end return ""
end
local function sorted(key,serverOnly)
 local rows={}
 for _,pl in ipairs(D:GetLoadedPlayers()) do
 local p=profileValues(pl)
 if p then table.insert(rows,{id=pl.UserId,name=pl.DisplayName,value=key=="Robux" and serverOnly and (sessionSpent[pl.UserId] or 0) or p[key]}) end
 end
 table.sort(rows,function(a,b) if a.value==b.value then return a.id<b.id end return a.value>b.value end)
 return rows
end
local function getRows(key)
 if key=="Robux" and currentTab=="Server" then return sorted(key,true) end
 local map={}
 for _,e in ipairs(allTime[key] or {}) do map[e.id]=e end
 for _,e in ipairs(sorted(key,false)) do
 local old=map[e.id] if not old or e.value>old.value then map[e.id]=e end
 end
 local rows={} for _,e in pairs(map) do table.insert(rows,e) end
 table.sort(rows,function(a,b) if a.value==b.value then return a.id<b.id end return a.value>b.value end)
 return rows
end
local function getPanel(key)
 local model=ctx.World:FindFirstChild("Boards") and ctx.World.Boards:FindFirstChild(key)
 local board=model and model:FindFirstChild("Board")
 local gui=board and board:FindFirstChild("BoardGui")
 return gui and gui:FindFirstChild("Panel")
end
local function format(key,v)
 if key=="Robux" then return "R$"..C.FormatNumber(v) elseif key=="Score" then return string.format("%.2f",v/100) end return C.FormatNumber(v)
end
local function draw(key)
 local panel=getPanel(key) if not panel or not panel:FindFirstChild("Rows") then return end
 local rows=getRows(key)
 local preview=#rows==0 and Run:IsStudio() and C.BoardPreviewInStudio
 local ticker=panel:FindFirstChild("Ticker")
 if ticker then ticker.Text=key=="Robux" and (lastPurchase and ("LAST DONATION  •  "..lastPurchase.name.."  R$"..C.FormatNumber(lastPurchase.amount)) or (preview and "PREVIEW • LAST DONATION" or "LAST DONATION  •  —")) or (preview and "PREVIEW • RANKINGS" or "LIVE RANKINGS") end
 local previewLabel=panel:FindFirstChild("Preview") if previewLabel then previewLabel.Visible=preview end
 if key=="Robux" and panel:FindFirstChild("ServerTab") and panel:FindFirstChild("AllTimeTab") then panel.ServerTab.BackgroundColor3=currentTab=="Server" and C.UI.Green or C.UI.Raised panel.AllTimeTab.BackgroundColor3=currentTab=="AllTime" and C.UI.Green or C.UI.Raised end
 if preview then return end
 for i=1,C.LeaderboardSize do
 local row=panel.Rows:FindFirstChild("Row"..i)
 if row and row:FindFirstChild("PlayerName") and row:FindFirstChild("Value") and row:FindFirstChild("Avatar") then
 local entry=rows[i]
 row:SetAttribute("UserId",entry and entry.id or 0)
 row.PlayerName.Text=entry and (entry.name or "…") or "—"
 row.Value.Text=entry and format(key,entry.value) or "—"
 row.Avatar.Image=entry and (avatarCache[entry.id] or "") or ""
 local initials=row.Avatar:FindFirstChild("Initial")
 if initials then initials.Text=entry and (entry.name or "?"):sub(1,1) or "" initials.Visible=row.Avatar.Image=="" end
 if entry then task.spawn(function()
 local id=entry.id local n=entry.name or userName(id) local img=avatar(id)
 if row.Parent and row:GetAttribute("UserId")==id then row.PlayerName.Text=n row.Avatar.Image=img if initials then initials.Text=n:sub(1,1) initials.Visible=img=="" end end
 end) end
 end end
end
local function crown()
 local rows=sorted("Robux",true) local top=rows[1]
 local id=top and top.value>0 and top.id or nil
 crownUser=id
 for _,pl in ipairs(Players:GetPlayers()) do
 local head=pl.Character and pl.Character:FindFirstChild("Head")
 if head then
 local old=head:FindFirstChild("SpenderCrown")
 if pl.UserId~=id then if old then old:Destroy() end
 elseif not old then
 local g=Instance.new("BillboardGui") g.Name="SpenderCrown" g.Size=UDim2.fromOffset(65,55) g.StudsOffset=Vector3.new(0,4.6,0) g.AlwaysOnTop=true g.MaxDistance=90 g.Parent=head
 local l=Instance.new("TextLabel") l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1 l.Text="♛" l.TextScaled=true l.Font=C.UI.BigFont l.TextColor3=C.UI.Gold l.TextStrokeTransparency=.25 l.Parent=g
 end end end
end
local function render()
 for key in pairs(C.Leaderboards) do draw(key) end crown()
end
local function schedule()
 if refreshPending then return end refreshPending=true task.defer(function() refreshPending=false render() end)
end
local function mark(pl,p)
 local id=pl.UserId
 dirty[id]={Robux=p.robuxSpent,Wins=p.wins,Streak=p.bestStreak,Score=math.floor(p.highScore*100+.5)}
end
local function sync()
 local pending=dirty dirty={}
 for id,values in pairs(pending) do
 for key,store in pairs(stores) do
 local value=values[key]
 local ok=pcall(function()
 store:UpdateAsync(tostring(id),function(old) return math.max(tonumber(old) or 0,value) end)
 end)
 if not ok then dirty[id]=dirty[id] or values end
 end end
 for key,store in pairs(stores) do
 local ok,pages=pcall(store.GetSortedAsync,store,false,C.LeaderboardSize)
 if ok then
 local rows={}
 for _,e in ipairs(pages:GetCurrentPage()) do local id=tonumber(e.key) if id then table.insert(rows,{id=id,value=e.value,name=nameCache[id]}) end end
 allTime[key]=rows
 end end
 render()
end
function L:RecordPurchase(pl,data)
 sessionSpent[pl.UserId]=(sessionSpent[pl.UserId] or 0)+data.amount
 lastPurchase=data
 draw("Robux") crown()
 local panel=getPanel("Robux")
 if panel and panel:FindFirstChild("Rows") then
 for _,row in ipairs(panel.Rows:GetChildren()) do
 if row:IsA("Frame") and row:GetAttribute("UserId")==pl.UserId then
 local pos=row.Position local col=row.BackgroundColor3
 row.Position=pos+UDim2.fromOffset(45,0)
 row.BackgroundColor3=Color3.fromRGB(90,255,150)
 Tween:Create(row,TweenInfo.new(.35,Enum.EasingStyle.Back),{Position=pos,BackgroundColor3=col}):Play()
 end end
 if data.amount>=100 and panel:FindFirstChild("Header") then
 local old=panel.Header.BackgroundColor3 panel.Header.BackgroundColor3=C.UI.Gold
 Tween:Create(panel.Header,TweenInfo.new(.8),{BackgroundColor3=old}):Play()
 end
 end
end
function L:Start(context)
 ctx=context C,R,D=ctx.Config,ctx.Remotes,ctx.Data
 if not Run:IsStudio() then
 for k,info in pairs(C.Leaderboards) do local ok,s=pcall(DSS.GetOrderedDataStore,DSS,C.OrderedStorePrefix..info.store) if ok then stores[k]=s end end
 else
 -- Studio deliberately uses local data; edit previews remain non-persistent.
 end
 local function loaded(pl,p) mark(pl,p) schedule() pl.CharacterAdded:Connect(function(ch) ch:WaitForChild("Head",5) crown() end) end
 D.Ready:Connect(loaded)
 D.Changed:Connect(function(pl,p,reason) if reason~="roll" and reason~="tutorial" and reason~="settings" then mark(pl,p) schedule() end end)
 D.Removing:Connect(function(pl,p) mark(pl,p) sessionSpent[pl.UserId]=nil task.defer(schedule) end)
 for _,pl in ipairs(D:GetLoadedPlayers()) do local p=D:GetPublic(pl) if p then loaded(pl,p) end end
 local board=ctx.World:FindFirstChild("Boards") and ctx.World.Boards:FindFirstChild("Robux")
 local function switch(tab) currentTab=tab draw("Robux") end
 if board then for _,tab in ipairs({"Server","AllTime"}) do local a=board:FindFirstChild(tab.."Selector") local p=a and a:FindFirstChildOfClass("ProximityPrompt") if p then p.Triggered:Connect(function() switch(tab) end) end end end
 ctx.RegisterAction(R.Actions.SetBoardTab,function(pl,a) if a.tab~="Server" and a.tab~="AllTime" then return false,"Invalid tab" end
 local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") local anchor=board and board:FindFirstChild("DonationAnchor")
 if not root or not anchor or (root.Position-anchor.Position).Magnitude>25 then return false,"Walk to the leaderboard" end
 switch(a.tab) return true,{} end)
 ctx.RegisterState("leaderboard",function() return {tab=currentTab,lastPurchase=lastPurchase} end)
 render()
 task.spawn(function() if next(stores) then sync() end while true do task.wait(C.LeaderboardRefresh) if next(stores) then sync() else render() end end end)
 game:BindToClose(function() if next(stores) then sync() end end)
end
return L
