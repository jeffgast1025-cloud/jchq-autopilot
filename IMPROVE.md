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
6. Timeline template: Earth framing ok, but nothing dramatic happens on screen at the 8:20 moment - add a blackout flash + light sweep.

## Log
- 2026-12-04 (SIM #004, body/sleep): SIM #003 = 1.6K views, 48.5% stayed, 9 likes, 0 subs (best views yet, stayed flat vs #002). Flaws in the body draft: figure was tiny and thin (head ~1/8 of the frame), the stage stamp sat on the torso, camera never moved so the brain stages all looked the same. Fixed: body camera glides in on each stage's hot parts (brain fills the middle third), wide shot when no part is hot, stamp moved down above the caption for body videos. Tomorrow's draft (hole through Earth, timeline) showed only a spinning Earth: no hole, no layers, nothing falling. Added `fx.cut` cutaway: Earth sliced in half with crust/mantle/outer core/inner core at real radii, a pole-to-pole tunnel and a glowing faller with a trail that rides the counter. Also fixed the black spike artifacts on stage stamps (miter joins on the text outline).
- 2026-12-03 (SIM #003, scale/Moon): SIM #002 = 1.1K views, 48.9% stayed (up from 45.2%), 17 likes, +1 sub. Flaws in the Moon draft: Moon was a dot for the first 10 s (hook frame showed only a beach), breakup faded the Moon to a ghost and the ring never showed, end card sat on top of the payoff, ferris wheel cut across the Moon. Fixed: Moon visible + glowing halo from frame 1 (size grows smoothly with distance), glowing orange cracks + 70 debris chunks after the Roche stage, real Saturn-style ring arc across the sky, end card moved to the bottom and stage stamp hidden under it, wheel moved out of frame.
- 2026-12-02 (SIM #002, timeline): fixed Earth off-centre/cut off (camera now centred, fits width at every zoom), Earth was mostly dark side (added front key light that follows `sun`), sun moved off the counter card; stage changes now get whoosh+ping hits (timeline/body specs had no beats, so they were silent).
- 2026-12-02: first upload SIM #001 (speed). 134 views first hour, 45.2% stayed (54.8% swiped away). Hook needs to be stronger in the first second.
