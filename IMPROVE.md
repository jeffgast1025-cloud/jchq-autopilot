# Video improvement log (read + update EVERY run)

Every video must be better than the last. Before making a new video, review the previous one(s) and fix at least 1-2 real flaws in the engine (sim/sim.js, render.py) or the spec style. Log what you found and what you changed below, newest first. Lessons that always apply go in "Rules".

## How to review (each run, before the new spec)
1. Pull stats for the last 3 uploads from YouTube Studio analytics (views, Stayed to watch %, likes). Low "stayed" = the hook/first 2 seconds failed. Views dying after the first hour = weak overall.
2. Re-render or grab 6 frames of the last video (ffmpeg -ss at 0.5, 2, 6, 12, 20, end) and look hard at:
   - Hook: is the first frame instantly readable and curious? Is something moving in frame 1?
   - Animations: stiff, popping, clipping, objects too small or off-frame, camera framing, nothing happening for 3+ s.
   - Models: low detail, wrong scale, floating, z-fighting, things hidden behind UI cards.
   - Text: captions too long, cut off, overlapping, hard to read, numbers wrong or unrealistic.
   - Sound: sound effects matching events, rising tension, a clear payoff hit, music bed, volume balance.
   - Ending: payoff lands, loops back cleanly, "follow" prompt not covering the payoff.
3. Compare against a top competitor Short in the same format (search "what if" sim Shorts) and note one thing they do that we don't.
4. Pick the 1-2 highest-impact fixes, implement them, render a test, confirm the fix is visible, commit with message "improve: ...".

## Rules (always apply)
- The title's subject must be on screen in the first frame (e.g. a Moon video shows the Moon before it disappears).
- Captions max ~60 characters, 2 lines. The counter must keep moving; never 3+ seconds of nothing.
- Every stage change gets a sound hit; the payoff gets the biggest one.
- The main subject must be clearly visible and centered below the title/counter cards.
- Numbers must be real and checked on the web.

## Backlog
(known flaws to fix, highest impact first)
1. No voiceover (every top channel narrates) - add ElevenLabs narration synced to stages.
2. No music bed, only synth hum/ticks - add a royalty-free or generated beat that builds with the counter.
3. Speed template: runner animation is basic, no other runners/cars to pass; comparisons are text only - add the actual jogger/horse/cheetah models passing by.
5. Body template: close-up camera done 12-04; organs are still thin wireframe lines - add solid glowing fills.
7. Speed template ignores `setting:city|beach` (always the track) - build a city street + beach run.
6. Timeline cutaway: layers have no labels (CRUST / MANTLE / OUTER CORE / INNER CORE) - viewers can't tell what they're falling through; label + light up the current layer.

## Log
- 2026-12-07 17:15 UTC (slot fill run, all 3 slots in the 48 h window already real): #007 Sun 1,182 views 51.1% stayed, #006 Santa 1,168 / 51.9%, #005 hole 1,274 / 43% (timeline cutaway hook weakest). Flaw in queued #011 (speed of light): on >8x jumps the counter left the stamp after 30% of the stage, so PARKER showed 1,294,266 km/h and BULLET 7,293 km/h while captions said 692,000 / 3,000. Fixed: log-scale stage jumps now hold on the stamped value for 55% of the stage (linear jumps keep 30%). Re-rendered #010 + #011 and swapped their slot assets. Noted: speed template ignores `setting` (city/beach render as the track) - backlog.
- 2026-12-07 03:50 UTC (slot fill run, filled Dec 8 12:00 + 18:00): stats unchanged since last run (#006 Santa 1,135 views 51.8% stayed; #007 just posted). Flaws: (1) scale/Sun draft (#010) - Sun grew but the world never reacted (blue sky, calm sea, people strolling at 384,400 km) and the GAME OVER payoff sat under the end card; (2) staged counters raced ahead of the stamp on big jumps (stamp BULLET while counter read 516,235 km/h) because stage easing was linear across magnitudes; (3) speed template looked identical at 45 km/h and light speed. Fixed: scale `subject:sun` heat pass (sky burns orange->white, sea boils off, sand scorches, palms brown, pulsing whiteout glow), staged counters now ease logarithmically when a jump is >8x, speed template warp (past 10,000 km/h the sky drains to deep space, streaks stretch into cyan light trails). #010 payoff retimed to 22.3 s. Rendered SIM #010 (Sun closer) and SIM #011 (speed of light, new spec).
- 2026-12-06 16:20 UTC (slot fill run, all 4 slots in the 48 h window already real): no new stats since the last run (SIM #005 767 views, 38.7% stayed). Checked SIM #007 (Sun, posts tonight 6 PM): Sun shrank slowly over 4 s while Earth dimmed with it, so the 8 MIN 20 S payoff had no moment (backlog #7), and the 1 WEEK counter read "-0 °F". Added timeline `fx.blackout` (step): Earth stays lit until that stage, then a white flash + dark sweep cuts the light; with it the Sun pops with a flash ring (~2 s) instead of fading. Counters never show -0. Re-rendered #007 and swapped its slot doc's asset.
- 2026-12-06 03:45 UTC (slot fill run, all 4 slots in the 48 h window already real): SIM #005 = 767 views, 38.7% stayed (down from 54.7%) -> hooks matter most. Checked frames of queued #007-#009. Flaw: SIM #009 "What if Earth lost its Moon?" never showed a Moon, so the hook frame didn't match the title. Added timeline `fx.moon` (0-1): cratered Moon beside Earth with a soft glow; when it drops to 0 it pops with a quick flash ring (sharpened, ~0.8 s). #009 spec: moon 1 -> 0 between stage 0 and 1 (pop at ~2 s, under "The Moon is gone. Poof."). Re-rendered and swapped the slot doc's asset.
- 2026-12-05 (SIM #005, timeline/hole through Earth): SIM #004 = 1.47K views, 54.6% stayed (best yet, up from 48.5%), 23 likes, +1 sub; channel 76 subs, 17.7 watch hours. Flaws in the queued render: counter/faller never matched the stamp (stamp "CENTER" while the faller was already 10,700 km down, caption about the center lagging), the FOREVER payoff stage was hidden under the end card and the faller just sat at the bottom. Fixed: stage counters now hold ~30% of each stage on the stamped value before easing to the next (stamp, counter and faller agree), new `fx.bounce` (step) swings the faller pole to pole forever, last stages retimed so the payoff shows ~3 s before the end card. Tomorrow's Santa draft showed the counter as "4.71e+6 KM/H": numbers now use commas up to 1e12 and the counter font shrinks to fit the card; TOO FAST stage retimed out from under the end card.
- 2026-12-04 (SIM #004, body/sleep): SIM #003 = 1.6K views, 48.5% stayed, 9 likes, 0 subs (best views yet, stayed flat vs #002). Flaws in the body draft: figure was tiny and thin (head ~1/8 of the frame), the stage stamp sat on the torso, camera never moved so the brain stages all looked the same. Fixed: body camera glides in on each stage's hot parts (brain fills the middle third), wide shot when no part is hot, stamp moved down above the caption for body videos. Tomorrow's draft (hole through Earth, timeline) showed only a spinning Earth: no hole, no layers, nothing falling. Added `fx.cut` cutaway: Earth sliced in half with crust/mantle/outer core/inner core at real radii, a pole-to-pole tunnel and a glowing faller with a trail that rides the counter. Also fixed the black spike artifacts on stage stamps (miter joins on the text outline).
- 2026-12-03 (SIM #003, scale/Moon): SIM #002 = 1.1K views, 48.9% stayed (up from 45.2%), 17 likes, +1 sub. Flaws in the Moon draft: Moon was a dot for the first 10 s (hook frame showed only a beach), breakup faded the Moon to a ghost and the ring never showed, end card sat on top of the payoff, ferris wheel cut across the Moon. Fixed: Moon visible + glowing halo from frame 1 (size grows smoothly with distance), glowing orange cracks + 70 debris chunks after the Roche stage, real Saturn-style ring arc across the sky, end card moved to the bottom and stage stamp hidden under it, wheel moved out of frame.
- 2026-12-02 (SIM #002, timeline): fixed Earth off-centre/cut off (camera now centred, fits width at every zoom), Earth was mostly dark side (added front key light that follows `sun`), sun moved off the counter card; stage changes now get whoosh+ping hits (timeline/body specs had no beats, so they were silent).
- 2026-12-02: first upload SIM #001 (speed). 134 views first hour, 45.2% stayed (54.8% swiped away). Hook needs to be stronger in the first second.
