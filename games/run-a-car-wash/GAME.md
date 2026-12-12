# Run a Car Wash 🧽 (game id: carwash)

Jeff 12-11: "bring this game back to life ... a lot of lag fixes ... let's go crazy". Second active game in the HQ next to SNIPED.

- Universe 10776179108, root place 124230545142607, group Jeff Creates 62647520. Last publish before revive: Nov 18.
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
