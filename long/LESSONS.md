# Long-form lessons (read FIRST every run, then add a Log entry)

## Rules (always apply; max 30)
1. 8:00+ total so mid-roll ads are allowed once monetized; 8-10 chapters, ~110-150 narration words each (piper alan @ 1.08 = ~2.3 words/s).
2. Hook = first 25-35 s: fast clips of the most dramatic later moments + narration that promises the payoff ("here's exactly how it plays out"). Something moves in frame 1.
3. One open loop in chapter 3 or 4 ("stick around, later we'll meet ...") and pay it off.
4. Every chapter starts with a card (number + DAY-style label + title) and gets a timestamp in the description (YouTube chapters).
5. Big visual switches (sun off, Moon gone, cutaway) snap on the line that names them (hold stages), never fade early.
6. A stage change (stamp + sound hit) at least every ~10 s; never 10+ s of narration over an unchanged frame.
7. Numbers only from sources checked that day; name the sources in the description.
8. Music bed ducks under the voice (sidechain); voice always clearly on top; whoosh + boom on chapter cards.
9. Captions bottom-centre, max 3 lines, current words turn yellow as they are spoken.
10. Thumbnail: split contrast from real frames (warm before / cold after), DAY-style stamps, 2-3 words, readable at 320x180 (format from Jeff's 12-06 reference: "Your Life as..." channels, Day 1 split thumbnails).
11. Rotate templates inside a video (timeline, body, cutaway) so it never looks like one long Short.
12. The first 60 s decide AVD: frame 1 shows the subject big and moving, no clip may show a state the narration says is gone, max 2.5 s of text-only cards before chapter 1.
13. A scene's subject must never be hidden by set dressing at 16:9 (check one frame per chapter before the full render).
14. Hook clips open ON the stage they show (stamp + counter visible in frame 1), never on the calm state just before it.
15. Nothing cut off at the frame edge in 16:9 (set dressing that only fits 9:16 is hidden in wide).
16. YPP deadline: 1,000 subs + 4,000 watch hours before Feb 1 2027 (then 8,000 h). Long-form exists to earn watch hours: optimise for average view duration.
17. Every long gets its own `spec.music` bed (roots/chord length/tick) and at least 2 camera modes for its main template (body: full / `view:"top"` / `view:"head"`); frame 1 is never covered by a flash or fade.

## Sources (12-06 research)
- Retention/structure: chapters + timestamps, segmenting long videos, visual variety, iterate on watch-time metrics (Search Engine Land, "How to make engaging long-form YouTube videos").
- Length trends: average length of top videos fell ~35 -> ~28 min (Dec 2024 -> May 2025); ultra-long lost reach after Jan 2025 (Tubefilter / Little Dot, Feb 2026).
- YPP thresholds and the Feb 1 2027 change (Metricool, YouTube Help).
- Jeff's 12-06 reference TikTok (@adavia "YouTube formats that will pay $5K/mo"): "Your Life as X" long-form channels, split contrast thumbnails, "Day 1" top-left stamp, nonfiction subjects are open.

## Topic bank (unused; expand the best Shorts first)
- What if the Moon came 40x closer? (best Short: 1,988 views) - hour by hour
- What if you stayed awake for 11 days? (54.8% stayed) - body template, day by day
- What if Earth stopped spinning? - minute by minute
- What if you fell into a hole through the Earth? - cutaway, second by second
- "Your Life as ..." format test: Your life as a raindrop / a photon from the Sun / an astronaut on the ISS (Day 1 ... Day X)

## Log (newest first)
- 2026-12-11 LONG #004 "What If You Stayed Awake 11 Days? (Day by Day)" queued youtube-long-20261211-1600 (Dec 11 4 PM CT, 8:56). Self-review: hook 8 (frame 1 = HOUR 264, no flash, ch1 at 0:16), visuals 7 (3 body modes + 2 Earth cuts; full-body shots still crop the head), pacing 7, sound 7 (new bed + tick), captions 9 = 38/50. Thumb: --single head close-up + "264 HOURS". (council directive; expands the 11-day Short, 54.8% stayed). 9 chapters: body x6 in 3 camera modes (full / top-down brain / head close-up), 2 timeline (Earth day-night) cuts, rats loop opened in the hook and paid at ~0:35, second loop ("why didn't Randy die?") opened ch3, paid in the last chapter (microsleeps).
  Numbers (Studio 12-11 01:25Z): LONG #001 34 views, 1.1K impr, CTR 1.8%, AVD 1:24 = 17%, 28 of 33 views from Suggested; LONG #002 1 view, 185 impr, CTR 0.0%, AVD 0:24; LONG #003 3.5 h old: 5 impressions, 0 views (posted on time 4 PM CT).
  Flaws seen in #003 frames: (a) frame 0 is washed-out grey: the hook clip's white flash covers frame 1, the exact frame that has to grab; (b) 7 of 9 chapters = the same full-body wireframe from the same angle; (c) the music bed is the identical Am-F-C-G pad in all 3 longs; (d) DAYS alt counter shows "1 DAYS" at hour 17 (rounded).
  Fixed in the engine today: no flash on frame 1; body `view:"top"` (top-down brain slice, scan ring through the head) and `view:"head"` (head fills the frame, used for the thumbnail); `spec.music` {roots, minor, chord, tick} = new beds per video (#004: Dm-Bb-F-C, 6 s chords, clock tick-tock each second in sims); `counter.alt.decimals`; thumb.py `--single` (one close-up subject 60%+ of the frame + big number, no split).
  **Fix next:** 1) at 24 h compare #004 AVD + 0:15 retention vs #001 (17%): 15 s hook vs 24 s; if better, make <=15 s hooks a rule; 2) #004 thumbnail is the first single-subject one: compare CTR vs 1.8%; 3) the body wireframe still has no face: add simple eyes/eyelids (eyelids droop with fx.tired) so the head close-up reads as a person, not a sphere.
- 2026-12-09 LONG #003 "What If You Stopped Drinking Water? (Hour by Hour)" (council d4; expands the water Short, 59.9% stayed). 9 chapters: body x7 (new water level + kidneys + blood vessels, per-chapter tint), scale/sun heat chapter, city close.
  Queued youtube-long-20261210-1600 (Dec 10 4 PM CT, 8:46). Self-review: hook 8 (frame 1 = KIDNEYS FAIL stamp, chapter 1 card at 0:24), visuals 7 (7 of 9 chapters are the body; tints + water level keep them apart), pacing 7, sound 7 (bed unchanged), captions 9 = 38/50. Thumbnail: custom split from real frames, full blue body vs drained red DAY 3, one big subject per side.
  Numbers (Studio 12-10 01:30Z): LONG #001 26 views, 1.0K impressions, CTR 1.6%, AVD 1:15 = 15%, +1 sub; retention: steepest drop 0:00-0:15, still falling to ~0:45, flat after ~1:10 (the people who pass the first minute stay).
  LONG #002 1 view, 149 impressions, CTR 0.0%, AVD 0:24 = 4%. Buffer posted it 10:40 AM CT Dec 9, not at its 4 PM Dec 8 slot (18 h late).
  Flaws seen in #002 frames: (a) hook frame 1 = a small far Moon over a calm city (the payoff only shows at 0:20); (b) the hook clips start 0.4 s BEFORE their stage, so the first frame of each clip is the old, calm state with no stamp; (c) a cut-off red hoop (Ferris wheel + pole) at the right edge of every 16:9 beach shot; (d) thumbnail subject small vs the frame; CTR 0% on 149 impressions.
  Fixed in the engine today: hook clips open ON their stage and draw its stamp + counter (frame 1 names the payoff: "KIDNEYS FAIL / 78 HRS"); body template: `fx.water` (blue level that drains), `kidneys` + `blood` parts, close-up ignores whole-body parts (blood/skin) so it never pulls out to a tiny figure, 16:9 max distance 21, `tint` per chapter; scale template `fx.heat` (sun grows + sky burns without distance values, crowd reacts to heat not time); wheel/pole hidden at 16:9; title card text auto-fits (long titles were cut off).
  **Fix next:** 1) compare #003 AVD at 24 h vs #001 15%: if < 20%, the hook is still the problem, try a 12 s hook (2 clips) and chapter 1 starting mid-crisis; 2) thumbnails: CTR 1.6% / 0% - test a bigger single subject (one close-up, 60%+ of the frame) + 2-word contrast instead of two small scenes; 3) body chapters still share one look (dark wireframe): add a second camera mode (top-down / side slice) or cut to a scale/timeline scene every 2 body chapters.
- 2026-12-07 LONG #002 "What If the Moon Came 40x Closer? (Step by Step)" (best Short expanded; 9 chapters, scale template in 6 of them, beach/city alternating, cutaway + timeline for variety). Queued youtube-long-20261208-1600 (8:53). Self-review: hook 8, visuals 8, pacing 7, sound 6 -> 7 after an audio-only remix (plucked arpeggio in the bed, riser into every chapter card, crack + rumble on post-Roche stages; new `--audio-only <video>` flag re-mixes without re-rendering frames), captions 9 = 39/50.
  LONG #001 numbers at 3.5 h: 10 views, 163 impressions, CTR 4.9%, AVD 1:04 = 13% of 8:07, +1 sub, retention graph "not enough data". 13% means most viewers leave inside the first minute: the hook is the problem.
  Flaws seen in #001 frames: (a) 0:00-0:30 hook = the same small Earth on black in every clip, and at 0:02 "the Sun vanishes" while the Sun is still on screen (clip starts before its stage); (b) 0:30-0:37 title card 3.2 s + chapter card 3 s = 6 s of text-only screen right where people decide to stay; (c) nothing moves except a slow spin.
  Fixed in the engine today: 2D camera per chapter (push-in / pull-out / pan, alternating by chapter) + punch-in on every stage hit; hook clips open on a hard punch-zoom; title card 2.2 s, chapter cards 2.4 s; `emph:true` lines get a 0.4 s beat + slower read (payoff lines); scale template: `ref` (constant Moon size reference across chapters), `brkMin/brkMax` (cracks without rings / rings from the start), 16:9 city keeps an open sky lane so the subject is never behind towers; stills chosen per spec (`stills`).
  **Fix next:** 1) read LONG #002 AVD vs #001 (13%) once it has 24 h; if still < 25%, cut the hook to 15-20 s and start chapter 1 on the most dramatic visual instead of "today"; 2) piper alan still flat: try a second piper voice for quotes/numbers or pitch-up payoff lines; 3) the scale template people/camera use chapter-local time (k = t/seconds), so every chapter restarts with people walking away: give the scale template a `phase` so later chapters keep people looking up.
- 2026-12-06 LONG #001 "What If the Sun Disappeared? (Minute by Minute)" (8:07, 9 chapters, postq youtube-long-20261207-1600 = Dec 7 4 PM CT). Self-review after re-render: hook 7, visuals 6, pacing 7, sound 6, captions 9 = 35/50.
  Flaws seen in frames: (a) the same Earth model in 8 of 9 chapters, only the body chapter breaks it; (b) FIXED in the re-render: captions now Fredoka (setup step in LONG.md), final chapter counter showed '0 KM' (empty unit) -> real unit, hook clips 1.2x; (c) piper voice is clear but flat, no emphasis on payoff lines; (d) the hook clips are frozen-ish (sim time crawls at 0.6x).
  **Fix next:** 1) add at least 2 new scene types per video (scale template with the Sun/Moon over a city, or speed template) and a slow camera orbit per chapter so no two chapters look alike; 2) hook clips: punch-zoom per clip; 3) give the narration emphasis (slower length-scale + 0.3 s pause before payoff lines); 4) end-chapter counters should not count up before their stage (start the counter at the stage value).
