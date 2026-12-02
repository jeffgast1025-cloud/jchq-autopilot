# Daily What If Sim run (read this every run)

Channel: YouTube "What If Sim" (@whatifsimdaily), channel id UC0LfYY0bXyQNZQ2i6uhEGNQ, signed in inside the Claude desktop app's built-in browser on Jeff's PC.
Town (Jeff Creates HQ) artifact slug: f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70 (db: collection `sims`, doc `town/progress`).

## 0. Review and improve (every run, first)
Read IMPROVE.md and follow "How to review": check the last uploads' stats and frames, find flaws (animations, models, sound effects, music, captions, pacing, hook), fix 1-2 of them in the engine before rendering, test, commit, and log it in IMPROVE.md. Every video must be better than the last.

## 1. New spec
- Look at `specs/` and `results/` so the idea never repeats. Write `specs/YYYY-MM-DD.json` (Central date).
- Hook must be instantly clear, numbers real and checked. 4-6 beats tied to real comparisons.
- Schema (sim/sim.js `norm`):
  - `sim` (int, next number), `title` (<=90 chars, starts "What if"), `template`: `speed` | `scale` | `timeline` | `body`
  - `timeline` (space/Earth scenes) and `body` (anatomy hologram): drive everything with `stages`:
    [{`at` s, `label` big stamp e.g. "1 WEEK", `value` counter value, `text` caption, `fx` {sun 0-1, freeze 0-1, citylights 0-1, zoom 0-1}, `parts` (body: brain, skull, heart, lungs, stomach, ribs, spine, bones, skin)}]
  - `stages` with `value` also work on `scale` (counter follows the stage values, Moon size follows distance, rings appear under 18,000 km).
  - `counter.alt.offset` for unit conversions like °C to °F (factor 1.8, offset 32).
  - Rotate templates so the channel doesn't repeat itself.
  - `setting` (speed): `track` | `city` | `beach`; `subject` (scale): `moon` | `sun` | `ball` | `planet`
  - `seconds` 8-60 (aim 22-30), `speedUp` (how fast the counter runs)
  - `counter`: `label`, `unit`, `start`, `perSecond`, `decimals`, optional `alt` {`unit`,`factor`}
  - `beats`: [{`value`: counter value when it shows (or `at` seconds), `text` <=70 chars}]
  - `end`: <=40 chars, e.g. "Follow for SIM #003"
  - `youtube`: {`title` (with #shorts), `description`, `tags`}

## 2. Render
`python3 render.py specs/DATE.json /tmp/out.mp4` (needs playwright chromium + ffmpeg; ~80 s).
Watch 3 frames before publishing (ffmpeg -ss 2/12/24 -frames:v 1) and fix anything broken.

## 3. Host the video
Force-push the mp4 as `latest.mp4` to the orphan branch `drop` (only ever one file). Commit the spec to `main`.
Raw URL: https://raw.githubusercontent.com/jeffgast1025-cloud/jchq-autopilot/drop/latest.mp4

## 4. Upload (built-in browser, tools mcp__remote-devices__Claude_Browser__*)
1. Navigate a tab to `https://studio.youtube.com/channel/UC0LfYY0bXyQNZQ2i6uhEGNQ/videos/upload?d=ud`, wait ~4 s. Confirm the signed-in channel id is UC0LfYY0bXyQNZQ2i6uhEGNQ. If it is a different channel, stop.
2. In page JS (Studio uses shadow DOM, use a deep query helper): fetch the raw URL as a blob, make `new File([blob],'whatif-sim-NNN.mp4',{type:'video/mp4'})`, put it in `ytcp-uploads-file-picker input[type=file]` with a DataTransfer, dispatch `change`. Kick it off without awaiting (pane may be hidden), then poll.
3. Title/description: the two `#textbox[contenteditable]` boxes; select contents + `document.execCommand('insertText')`.
4. Click `tp-yt-paper-radio-button[name=VIDEO_MADE_FOR_KIDS_NOT_MFK]`, then `ytcp-button#next-button` x3, `tp-yt-paper-radio-button[name=PUBLIC]`, then `ytcp-button#done-button`.
5. Read the share dialog for the `youtube.com/shorts/ID` link.

## 5. Log
- `results/DATE.json` {spec, id, url, title} on `main`.
- Town db: add doc to `sims` ({spec, t, url}) and bump `town/progress.posts` by 1 (keep other fields).
- Refresh the YouTube mini profile: open `https://studio.youtube.com/channel/UC0LfYY0bXyQNZQ2i6uhEGNQ`, read Current subscribers, the views total, the latest Short (title, views) and count of public videos, then `merge` into town db doc `accounts/youtube` {subs, views, videos, likes, latest:{title,url,views,age}, updated: ISO time}.
- Send Jeff one line with the link.
