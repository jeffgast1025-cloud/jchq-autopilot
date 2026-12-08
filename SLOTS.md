# SLOTS: keep every Post Hub slot filled 48 h ahead (producers)

Jeff 12-05: "There should never be open slots. That way I can go in there and look at the video and change it if I need to before the video actually gets posted. And even if I don't check, the video does get posted."

Who follows this: the What If daily task (AUTOPILOT.md, account `youtube`), the What If long-form daily task (long/LONG.md, account `youtube-long`, 1 slot/day 16:00) and the Kaze slot filler (account `tiktok` = @kaze.amvv).
Also the Yume slot filler (account `tiktok-anime` = @yume.amvv, 2 posts/day, auto-posted since Jeff 12-06 20:33: "No approval needed to post for these accounts. Only ask Jeff when he requested a specific edit himself."). Never for `tiktok-jc` (LIVE account, no slots). An edit Jeff asked for himself is never auto-slotted: it waits for his OK.
Town: artifact `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`, collection `postq`.

## Slots
- An account's slots = `accounts/<id>.slots` (["HH:MM"], America/Chicago); missing = `["12:00","18:00"]`.
- Window = every slot time from now + 70 min to now + 48 h. (Slots closer than 70 min belong to the poster.)
  Yume (`tiktok-anime`): now + 70 min to now + 72 h (Jeff 12-07: "it should fill up to like 6 slots in advance"); since slot kinds that window holds 3 edit slots + 3 slideshow slots.
- **Slot kinds (Jeff 12-07):** `accounts/<id>.slotKinds` maps a time to `edit` or `slides`. Kaze + Yume fill only `edit` slots (12:00); the Slideshow filler (SLIDES.md) fills `slides` slots (18:00). A slot without a kind takes any video.
  Yume window = the next 3 edit slots (72 h), max 3 new edits per run.
- A slot is filled when a `postq` doc for that account has `at` within 1 min of it and status not `failed`.
  A doc with `placeholder:true` counts as EMPTY for producers (replace it), but as filled for the page.

## Each producer run
0. **Council + variety first** (COUNCIL.md, Jeff 12-07: "never a video that is the exact same as the last"): `db_get directives/<producer>` and `variety/<producer>` (producer = `kaze|yume|whatif|long|bible`). Apply every `doNow`, avoid every `avoid`. The new video must differ from each of the last 3 on 3+ of: topic/anime, hook, song/music, length, pacing, look, ending. If `council/alert` is newer than the newest `council` doc and you have time, run COUNCIL.md's council run yourself first (it takes a few minutes and is worth it). After queueing: write `whatsNew` on the postq doc and push the fingerprint to `variety/<producer>.last` (keep 10).
1. `db_list postq` (limit 200). List the empty slots in the window for your account.
2. Replace placeholders first, then fill empty slots, soonest first (so the next post is always real). Max 2 new videos per run.
3. Make the video with your own pipeline (What If: AUTOPILOT.md steps 0-2; Kaze + Yume: AUTOEDIT.md + its quality gate, default recipe = anime/rules.defaultRecipe).
   Use finished unposted videos first (What If: `queue/next`, `sims` drafts; Kaze: `editq` docs for kaze with status ready/needs-jeff and a video).
4. Upload the mp4 (<=20 MB; re-encode ~4-5 Mbps if bigger) to the town's asset store (`upload_asset`; file under /home/claude, not /tmp) and write the doc with `op:"set"` (or `update` with ifVersion when replacing a placeholder):
   id `<accountId>-<YYYYMMDD>-<HHMM>` (Central slot date/time), data
   `{t, studio, src:"auto", producer, auto:true, slot:true, format, assetId, assetUrl:"/_blob/<id>", file, size, caption, channels:[accountId], engines:{accountId:"buffer"}, at:<slot ISO UTC>, status:"queued", results:{}, title, ref?}`
   - What If: `studio:"whatif"`, `format:"whatif"` (or `"town"` for In This Town once `yt/plan.approved` is true), `ytTitle` = spec.youtube.title, `caption` = spec.youtube.description, `ref` = sims doc id.
   - Yume: same as Kaze but `format:"yume"`, `producer:"yume"`, channels/engines `tiktok-anime`.
   - Kaze: `studio:"anime"`, `format:"kaze"`, `caption` = exactly 5 hashtags, `ref` = editq doc id. Set that editq doc to `status:"slotted", postq:<doc id>`.
5. If you can't make a real video (pipeline down, computer offline, quality gate failed), still fill the slot: `placeholder:true`, caption `placeholder - will be replaced`, `assetId` = the best existing preview you have. The poster never posts a placeholder.
6. Never move, re-time or rewrite a doc Jeff touched (`edited:true` or `src:"posthub"`). Never post anything yourself: the Post Hub poster (POSTHUB.md) posts each doc at its slot.
7. Finish with one line: slots in window / filled / placeholders, and what you added.
