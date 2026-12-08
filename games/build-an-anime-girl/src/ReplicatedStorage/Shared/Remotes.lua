-- ReplicatedStorage/Shared/Remotes (ModuleScript)
local RS=game:GetService("ReplicatedStorage")
local server=game:GetService("RunService"):IsServer()
local R={}
local f=RS:FindFirstChild("Remotes")
if server and not f then f=Instance.new("Folder") f.Name="Remotes" f.Parent=RS end
f=f or RS:WaitForChild("Remotes") R.Folder=f
for _,n in ipairs({"GetState","Action","State","Match","Reward","Purchase","BigSpend","Chat","Notice","Leaderboard","Offer","Collection","Quest","WorldInteraction"}) do
 local class=(n=="GetState" or n=="Action") and "RemoteFunction" or "RemoteEvent"
 local obj=f:FindFirstChild(n)
 if server and not obj then obj=Instance.new(class) obj.Name=n obj.Parent=f end
 R[n]=obj or f:WaitForChild(n)
 assert(R[n].ClassName==class)
end
R.Actions={PlaceCard="Match.PlaceCard",Powerup="Match.Powerup",Rematch="Match.Rematch",LeaveMatch="Match.Leave",MatchState="Match.State",BuyProduct="Shop.BuyProduct",BuyPass="Shop.BuyPass",BuyChair="Shop.BuyChair",BuyTableSkin="Shop.BuyTableSkin",BuyWinEffect="Shop.BuyWinEffect",BuyPowerup="Shop.BuyPowerup",EquipChair="Inventory.EquipChair",EquipTableSkin="Inventory.EquipTableSkin",EquipWinEffect="Inventory.EquipWinEffect",Spin="Offers.Spin",ClaimDaily="Offers.ClaimDaily",ClaimPlaytime="Offers.ClaimPlaytime",OpenCrate="Offers.OpenCrate",OfferState="Offers.State",SetBoardTab="Leaderboard.SetTab",ClaimCollection="Collection.Claim",ClaimQuest="Quests.Claim",RedeemCode="Codes.Redeem",Settings="Settings.Update",ClaimGroup="Social.Group",ClaimInvite="Social.Invite",EquipTitle="Titles.Equip"}
local function call(remote,...) local ok,result=pcall(remote.InvokeServer,remote,...) if ok and type(result)=="table" then return result end return {ok=false,error="Unable to contact server"} end
function R.Request(a,p) assert(not server) return call(R.Action,a,p or {}) end
function R.FetchState() assert(not server) return call(R.GetState) end
function R.Send(p,n,d) assert(server) if p and p.Parent then R[n]:FireClient(p,d) end end
function R.Broadcast(n,d) assert(server) R[n]:FireAllClients(d) end
return R
