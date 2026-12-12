-- promo_capture.luau: recipe for agent-captured SNIPED promo clips (Studio Play, Roblox_Studio__video_capture). Not a game script.
-- Limits learned 12-11: video_capture stops at ~30 s per recording (1904x864 @ 60 fps, ~1 MB/s, h264 + audio); the
-- file lands in C:\Users\JeffG\AppData\Local\Roblox\tmp-capture-storage\mcp\<guid>\ (device_stage_files can pull it).
-- Client execute_luau calls block, so one block = start capture, server load, client shots, stop capture.
-- Shots are separated by a full-screen black Frame (PromoBlack) so ffmpeg blackdetect can split them (see /tmp/split.py idea:
--   blackdetect=d=0.12:pix_th=0.06, keep non-black runs > 1.5 s).

-- CLIENT, once after Play starts: black frame + helper; hide every ScreenGui; DepthOfField off (lobby DOF blurs the map)
local pg = game.Players.LocalPlayer.PlayerGui
local sg = Instance.new("ScreenGui") sg.Name = "PromoBlack" sg.IgnoreGuiInset = true sg.DisplayOrder = 10000 sg.Parent = pg
local f = Instance.new("Frame") f.Name = "B" f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.new() f.BorderSizePixel = 0 f.Parent = sg
for _, c in ipairs(game.Lighting:GetChildren()) do if c:IsA("DepthOfFieldEffect") then c.Enabled = false end end
for _, g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") and g.Name ~= "PromoBlack" then g.Enabled = false end end

-- MAP HERO SHOTS: SERVER  game.ServerStorage.FFMapTest:Invoke("Chess")  (ids: Chess Rooftops SkiVillage TrainTable SkyRoof; FishTank is WIP only)
-- then CLIENT: camera.CameraType = Scriptable, orbit (200..260 deg around the map centre at R*0.85, height R*0.55) or low dolly; black frame off while moving.
-- Map centre/radius: 4th..96th percentile of workspace.Map.<id> part positions (a few stray far parts skew a plain bounding box).

-- GAMEPLAY (practice range, real HUD + kill feed): the CLIENT must teleport its own character (server PivotTo gets overridden):
--   player.Character:PivotTo(CFrame.lookAt(Vector3.new(0,1504,12), Vector3.new(0,1504,100)))   -- Range spawn, lane runs +Z
--   wait for player:GetAttribute("Armed"); re-enable FFScope / FFHud / FFHudFills ScreenGuis
--   local ft = player.FFTest (BindableEvent, Studio only): :Fire("look", Vector2.new(yaw, pitch)) (yaw pi = down the lane),
--     "ads", true/false  |  "fire"  |  "equip", 2 (knife)  |  "sprint", true  |  "move", Vector3.new(0,0,-1) (camera relative, -Z = forward)  |  "slide"
--   double jump: humanoid.Jump = true twice 0.35 s apart.
--   Far dummy (0,214) is a 200 stud snipe; Dummy2 (-12,39) is the no-scope / knife target (yaw 2.55..2.72).
