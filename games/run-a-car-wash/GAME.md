# [🧽] Run a Car Wash (game id: carwash)

Jeff 12-11: "bring this game back to life ... a lot of lag fixes ... let's go crazy". Second active game in the HQ next to SNIPED.

- Roblox name: "[🧽] Run a Car Wash" (renamed 12-11, matches SNIPED style "[🎯] SNIPED"). Universe 10776179108, root place 124230545142607, group Jeff Creates 62647520. Last publish before revive: Nov 18.
- Studio: its own Team Create window (list_roblox_studios name "Run a Car Wash 🧽"). Never open_place it in another window; never touch the SNIPED window for Car Wash work.
- Studio lock doc: rbx/studio/studiolock/carwash (same rules as SNIPED's lock).
- HQ docs: same collections as SNIPED, with `game: "carwash"` and ids prefixed `carwash-` (tasks, approvals, releases, playtests, activity, fixlist/carwash, security/carwash-*, stats/carwash).
- Test mode: workspace attribute TestNewPlayer + admin "PLAY TUTORIAL (FRESH)". Turn TestNewPlayer back OFF. Never fire purchase/admin/gift on Jeff's real account.
- Key scripts: ServerScriptService.CarWashGame (server, 8.4k lines), StarterPlayerScripts.CarWashUI (client, 10k), ReplicatedStorage.CarWashConfig, ReplicatedFirst.CarWashLoading, ServerScriptService.PreloadList, StarterPlayerScripts.PlotCull / PerfCam / Traffic. Funnels: OnboardingV8, TutorialV3.
- Style: Car Wash is the clay/3D-pop style game (NOT SNIPED's competitive look). Jeff's every-game rules still apply (no white shine/glow, no white pills, no bottom lip, Blender models only, show-don't-tell).
- Audit: project doc "claude/Run a Car Wash - revive audit (12-11).md" and rbx/studio/fixlist/carwash.

## Stats at revive (7-day avg, 12-11)
Playtime 6.5 min (16th pct) · D1 5.1% · D7 1.0% (63rd) · DAU 88 (+78%) · new 64/day · crash rate 33% · ARPPU 313 R$.

## Revive plan (ranked)
1. Lag/crash: StreamingEnabled ON (plots Atomic/Persistent where needed, audit client WaitForChild), move RoadmapDiorama + CarTemplates out of ReplicatedStorage (clone on demand), stop all-tier preload (preload next tier only), server dirt parts + 30fps server tweens -> client, delete ServerStorage OldImports + CarBackups (back up to a file first).
2. 60-second first wash on phones (one tap/auto-spray car 1, +$ under 30 s, tunnel ~90 s).
3. Fill the $450 -> $3,000 gap (new unlock every 2-3 min to ~15 min).
4. Early wow: guaranteed Rare/Epic 3rd customer + remodel progress bar from minute 1.
5. Calm sales cards: none before 10 min/Brushes, >= 3 min apart, VIP nag 3 min.

## Returning-player COPY test (Studio only, admin only; core.gameplay 12-11)
Tests a real save (e.g. Jeff's tier 4) with zero risk to it. Guarded by RunService:IsStudio() and admin UserId (1564293395) in ServerScriptService.CarWashGame (loadState / save).
1. Edit mode: set workspace attribute `TestCopySave` = `true` (your own save) or a UserId number. Leave `TestNewPlayer` OFF for a real returning run (passes load); ON also works but strips passes.
2. Press Play. The server READS `CarWashSave_v1` / `u<id>` once and loads it. Console: `[CopyTest] copied u<id> (tier .., washed ..) into copy_u<id>`; toast "COPY TEST".
3. Every save that session goes to the throwaway store `CarWashSave_StudioCopy_v1`, key `copy_u<id>`. The real key is never written (canSave stays false, so leaderboards and the gift-inbox clean-up are off too).
4. To keep test progress between Plays (rejoin test), also set `TestCopyKeep` = `true`: it loads `copy_u<id>` instead of re-copying. Without it every Play starts from a fresh copy of the real save.
5. When done: clear `TestCopySave` and `TestCopyKeep` (and TestNewPlayer) before saving the place.
Verified 12-11 (v402): tier 4 / 1,946 washed loaded; copy key written (cash changed); real key `last` and cash unchanged after two Plays.

## Tutorial flow notes (v402)
- First car after the free tunnel spawns parked at the order spot during the cutscene (P.postTunNext).
- First 5 tunnel washes: if the order isn't taken in 15 s, the washer takes it ("ORDER TAKEN!"); idle hand-wash help after 20 s (pend.early).
- DAILY prompt after the first tunnel car is a 10 s non-blocking nudge (HOOK.nudge in CarWashUI), not a spotlight.
