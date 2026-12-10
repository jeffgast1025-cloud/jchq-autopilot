# Daily What If Sim run (read this every run)

This file is the source of truth. Where the scheduled task's prompt differs (e.g. "make one new idea"), follow this file: the video comes from Jeff's queue in the town.

Channel: YouTube "What If Sim" (@whatifsimdaily), channel id UC0LfYY0bXyQNZQ2i6uhEGNQ, signed in inside the Claude desktop app's built-in browser on Jeff's PC.
Town (Jeff Creates HQ) artifact slug: f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70 (db: collection `sims`, doc `town/progress`).

## 12-05 change: work AHEAD, the Post Hub posts (read first)
Jeff wants every What If Sim slot in the Post Hub (12 PM and 6 PM Central, `accounts/youtube.slots`) filled 48 h ahead with a finished video he can watch and swap.
So this task no longer uploads to YouTube itself. Each run: step 0, then SLOTS.md for account `youtube` (pick per step 1, render per step 2, up to 2 videos), then step 5's repo log (spec in `specs/`, no `results/` until posted). Skip steps 3, 4, 4b and 6.
The Post Hub poster (POSTHUB.md) posts each slot doc at its time (Buffer, with the YouTube Studio upload in step 4 as its fallback), and logs the Shorts link.
Numbering: `sim` = highest number already in a postq/sims doc + 1; `end` = "Follow for SIM #<sim+1>".
`queue/next` stays the What If Studio's review card: when you slot it, merge `{status:"slotted", postq:<doc id>}`; when Jeff marks it `changes`, re-render and update that slot doc's `assetId`.

## 0. Review and improve (every run, first)
First read `directives/whatif` + `variety/whatif` (COUNCIL.md) and obey them: the new Short must differ from the last 3 on 3+ of topic, hook, template, length, music, look, ending, and apply every `doNow`.
Read IMPROVE.md and follow "How to review": check the last uploads' stats and frames, find flaws (animations, models, sound effects, music, captions, pacing, hook), fix 1-2 of them in the engine before rendering, test, commit, and log it in IMPROVE.md. Every video must be better than the last.

## 1. Pick today's video (Jeff's queue first)
Read town db doc `queue/next` (and `sims`). Jeff reviews it in the What If Studio and sets `status`:
- `approved` or `pending` → post `queue/next.spec` as is. If `queue/next.video` is set and the spec is unchanged, you may reuse the already rendered `next.mp4` from the `drop` branch instead of rendering again.
- `changes` → apply `queue/next.note` (Jeff's words) to the spec, re-render, then post.
- `skip` or no doc → take the newest `sims` doc with no `url` and `status` not `skipped`; if none, write a new spec (below).
Always fix the spec before posting: `sim` = next number (posted count + 1), `end` = "Follow for SIM #<sim+1, 3 digits>", numbers checked with a web search, `youtube` {title with #shorts, description, tags}.

Writing a new spec (only when the queue and drafts are empty):
- Look at `specs/` and `results/` so the idea never repeats. Write `specs/YYYY-MM-DD.json` (Central date).
- Hook must be instantly clear, numbers real and checked. 4-6 beats tied to real comparisons.
- Schema (sim/sim.js `norm`):
  - `sim` (int, next number), `title` (<=90 chars, starts "What if"), `template`: `speed` | `scale` | `timeline` | `body`
  - `timeline` (space/Earth scenes) and `body` (anatomy hologram): drive everything with `stages`:
    [{`at` s, `label` big stamp e.g. "1 WEEK", `value` counter value, `text` caption, `fx` {sun 0-1, freeze 0-1, citylights 0-1, zoom 0-1, cut 0-1 (Earth cutaway: layers + tunnel + faller that follows counter/max stage value)}, `parts` (body: brain, skull, heart, lungs, stomach, ribs, spine, bones, skin)}]
  - `stages` with `value` also work on `scale` (counter follows the stage values, Moon size follows distance, rings appear under 18,000 km).
  - stage `snap:true`: counter + fx hold the previous stage and jump in the last 0.5 s before it (use on reset/cutaway stages like "RELAX", "2 DAYS LATER").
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

## 4b. Cross-post to TikTok through Buffer
NOTE 12-03: town doc `accounts/tiktok` is now the anime account @kaze.amvv ("replaces the What If TikTok"), and the built-in browser is refused on publish.buffer.com by the permission check. Skip this step until Jeff names a What If TikTok again.
 (same video, right after YouTube)
Jeff connected his new TikTok page (and the YouTube channel) to Buffer. YouTube still uploads directly (step 4); Buffer is only for TikTok.
1. In the built-in browser open `https://publish.buffer.com/all-channels`, wait ~5 s. If it shows the Buffer login page, skip TikTok today (never type a password) and add `tiktokSkipped:"buffer signed out"` to the shift log; still finish every other step.
2. Open the composer: the green + button top-right of Publish (the pane is narrow, the "New Post" text button is hidden; use the + by screenshot). The composer shows channel avatars at the top: TikTok = whatifsimdaily (first), YouTube = What If Sim (second). Select ONLY whatifsimdaily / TikTok (deselect YouTube if selected).
3. Attach the video the same way as step 4.2: fetch the raw `drop` URL as a blob, `new File([blob],'whatif-sim-NNN.mp4',{type:'video/mp4'})`, set it on the composer's only `input[type=file]` (multiple, no accept filter) with a DataTransfer and dispatch `change`. Wait until the upload finishes (thumbnail shows, no spinner).
4. Caption: the YouTube title without `#shorts` + one short hook line + `#whatif #science #fyp` (under 150 chars). If Buffer asks for a TikTok post type, pick video, privacy Public / Everyone.
5. Timing dropdown at the bottom-left (defaults to "Next Available"): choose "Now" (Publish your post right away), then click the green button. If Buffer only offers notification publishing (send to phone), choose it and tell Jeff in the final message that TikTok needs one tap on his phone.
6. Log `tiktok: {status:"posted"|"queued"|"notify"|"skipped", at: ISO}` on today's `sims` doc and bump `accounts/tiktok.videos` by 1 in the town db (create `accounts/tiktok` from the template in STATS.md if missing).

## 5. Log
- `results/DATE.json` {spec, id, url, title} on `main`.
- Town db: set the posted `sims` doc (by `queue/next.simId`) to include `url` and `status: "posted"` (merge with ifVersion); if it had no doc, add one ({spec, t, url, status:"posted"}). Bump `town/progress.posts` by 1 (keep other fields).
- Refresh the YouTube mini profile and write a stats snapshot exactly as in STATS.md.
- Send Jeff one line with the link.

## 6. Prepare tomorrow's video (so Jeff can review it in the town)
1. Pick the best unposted draft from `sims` (no `url`, status not `skipped`/`posted`), favouring a template different from today's. If none, write a new spec.
2. Fix its `sim`/`end` numbers (tomorrow = today's sim + 1), render it to `next.mp4`, check 3 frames.
3. Force-push `next.mp4` to the `drop` branch next to `latest.mp4`.
4. Put the video inside the town so Jeff can watch it: upload it to the town's asset store (Artifact tool: publish with url https://claude.ai/artifact/<slug>, file_path=<local next.mp4>, asset:true) and use the returned `/_blob/<id>` path as `queue/next.video` (no `publish_files` tool exists any more; republishing the page needs reading all 230 KB of it). The page cannot load videos from other sites, only its own files/assets.
5. `set` town db doc `queue/next` (ifVersion if it exists): {simId, title, spec, video:"/_blob/<asset id>", videoDrop:"next.mp4?v=<short commit sha>", status:"pending", note:"", made: ISO now, by:"claude"}.
