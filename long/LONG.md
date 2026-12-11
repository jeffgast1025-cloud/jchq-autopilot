# LONG: daily What If Sim long-form video (16:9, ~8-10 min)

Jeff 12-06: a long-form video EVERY DAY in its own queue slot, and every new one must find and fix flaws of the last ones (visuals, pacing, sound effects, music, hook, retention).
Channel: YouTube "What If Sim" (@whatifsimdaily, UC0LfYY0bXyQNZQ2i6uhEGNQ). Town artifact `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`.
Post Hub account: `accounts/youtube-long` (same Buffer channel as `youtube`, slot 16:00 Central). Shorts stay on `accounts/youtube`.

## Setup (each run, fresh container)
- `pip install piper-tts numpy` ; voice: download `en_GB-alan-medium.onnx` + `.onnx.json` from
  `https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_GB/alan/medium/` into `/home/claude/voices/`.
- Caption font: `curl -sSL -o ~/.fonts/Fredoka.ttf "https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/Fredoka%5Bwdth%2Cwght%5D.ttf" && fc-cache -f` (without it captions fall back to Anton).
- Playwright chromium + ffmpeg as for render.py. (edge-tts does NOT work here: WebSocket is blocked by the proxy.)

## Each run (in this order)
0. **Council first:** read `directives/long` + `variety/long` in the town db (COUNCIL.md) and apply them; the new video differs from the last on 3+ of topic, hook, length, music, look, structure. After queueing write `whatsNew` + the fingerprint.
1. **Read lessons first.** `long/LESSONS.md`: the "Fix next" note of the last video + the Rules. Apply all of them.
2. **Stats -> lessons (self-review).** For every posted long video (postq docs `youtube-long-*` with `results.youtube-long.url`):
   open YouTube Studio in the built-in browser (channel check as AUTOPILOT.md step 4), video > Analytics: views, avg view duration, avg % viewed,
   impressions CTR, the retention graph's big drops (time + what was on screen there), likes, comments. Merge them into `accounts/youtube-long`
   (`videoList`, `views`, `likes`, `videos`, `updated`) with ifVersion and write `hist/youtube-long-<YYYYMMDDHH>`.
   If the computer/Studio is offline: skip numbers, still do step 3 from frames.
3. **Find flaws.** Grab frames of the newest long video (0:05, 0:20, each chapter start, end) + listen to a 30 s audio slice. Check:
   hook (first 30 s: is the payoff promised? is something moving?), pacing (any 5+ s with nothing new on screen), visuals (small/cut-off subjects,
   repeated scenes, text over subjects), sound (music too loud/quiet vs voice, missing hits, harsh SFX), captions (wrong words, 3+ lines), chapters.
   Write a NEW entry at the top of LESSONS.md "Log": video, numbers, the 1-3 biggest flaws (evidence: retention drop time / frame), and
   **Fix next** (concrete). Promote anything that always applies into "Rules". Max 30 rules.
4. **Fix the engine.** Implement the 1-2 highest-impact fixes in `long/page.html`, `long/longform.py` (or `sim/sim.js`, without breaking Shorts:
   render one Short spec with render.py after any sim.js change). Render a 40 s `--preview`, look at frames, confirm the fix shows. Commit `improve(long): ...`.
5. **Write today's spec** `long/specs/YYYY-MM-DD-longNNN.json` (NNN = last + 1). Topic: not used before (check `long/specs/` and `specs/`),
   prefer expanding the best-performing Short (`accounts/youtube.videoList` by views/stayed) into a deep version. Rotate templates
   (timeline / body / scale / speed / cut) inside the video for variety. Schema = `long/specs/2026-12-07-long001.json`:
   `title`, `hook` [{text, clip:[chapter, stage]}] (25-35 s, promise the payoff), `chapters` [{label (stamp like "DAY 1"), title, sim{template, counter...},
   lines [{text, stage?{label, value, fx, parts}}]}] (8-10 chapters, ~110-150 words each, one open loop in chapter 3 or 4), `sources`, `youtube` {title, tags}.
   Every chapter's `sim.counter` needs a real `unit` (an empty unit shows "KM"). Total narration 950-1200 words -> 8-10 min (8:00+ so mid-roll ads are allowed once monetized). Numbers only from sources you checked today (web search).
6. **Render** `python3 long/longform.py long/specs/<spec>.json /home/claude/lf/<id>.mp4` (~25 min). It also writes `<id>.json` (chapters) and 3 stills.
   Watch 8 frames + 2 audio slices. Fix and re-render anything broken. Audio-only fixes: `--audio-only <rendered.mp4>` re-mixes and muxes in ~1 min (timeline is deterministic).
   Before the full render, check one engine still per chapter (subject visible, no early breakup) - cheaper than a 35 min re-render.
7. **Thumbnail** `python3 long/thumb.py <before still> <after still> "<LEFT WORD>" "<RIGHT WORD>" <out.jpg> [--full]` (`--full` for scene frames with sky/ground instead of a subject on black): split contrast, DAY-style stamp,
   real frames from the video only (never AI images). Must read clearly at 320x180.
   12-11: default to `--single` (one close-up subject filling 60%+ of the frame + 2-word number text, e.g. `thumb.py head.jpg x "DAY 11" "" out.jpg --single --top "264 HOURS"`) until a split thumb beats its CTR.
8. **Self-review gate** (score /10 each: hook, visuals, pacing, sound, captions). Any < 7 -> fix and re-render once. Log the scores in the slot doc title.
9. **Queue it** (SLOTS.md rules, account `youtube-long`, slots from `accounts/youtube-long.slots`, window now+70 min to now+48 h, soonest empty first, 1 video per run):
   - Host: commit the mp4 as `<docId>.mp4` and the thumbnail as `<docId>.jpg` on the `postq` branch (keep < 95 MB; re-encode crf 26 if bigger).
     The branch tip is ~200 MB: don't check it out. `git fetch --depth 1 --filter=blob:none origin postq`, then a temp GIT_INDEX_FILE: read-tree FETCH_HEAD, update-index --add --cacheinfo (hash-object -w), write-tree, commit-tree -p FETCH_HEAD, push <sha>:refs/heads/postq.
   - Preview for the Post Hub page: `upload_asset` a <= 30 MB copy (`ffmpeg -vf scale=854:-2 -crf 30`) -> `assetId`.
   - `db_write set postq/youtube-long-<YYYYMMDD>-<HHMM>`: `{t, studio:"whatif", src:"auto", producer:"whatif-long", auto:true, slot:true, format:"long",
     assetId, assetUrl, hostUrl:<raw postq mp4 URL>, thumbUrl:<raw postq jpg URL>, file, size, ytType:"regularVideo", ytTitle, caption, channels:["youtube-long"],
     engines:{"youtube-long":"buffer"}, at:<slot ISO UTC>, status:"queued", results:{}, title:"LONG #NNN · <title> (self-review N/50)", ref:<spec path>}`.
   - `caption` (YouTube description): 2-sentence hook summary, the chapter list from `<id>.json`, sources, `#whatif #science #space` (3 hashtags max).
10. Commit spec + engine changes to `main`. Finish with one line: slot, title, length, self-review score, the fix you made.

Never post yourself (the Post Hub poster does, at the slot). Never type passwords. Never touch other channels. Never change a doc Jeff edited.
