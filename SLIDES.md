# SLIDES: "one character a day" slideshows for @kaze.amvv + @yume.amvv

Jeff 12-07: "instead of doing 2 edits a day on the accounts, let's do 1 edit a day and then 1 slideshow a day. And if the slideshows start to get more traction, we'll drift into more slideshows."
Reference: vault `💯 AIOS\🎬 Anime Edits Studio\References\ref22 - one character a day slideshow\` (20 slides + Study md). Town artifact `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`.

## Which slots
`accounts/<id>.slotKinds` maps a slot time to `edit` or `slides` (now `12:00` edit, `18:00` slides for `tiktok` and `tiktok-anime`). This producer fills only `slides` slots, window now+70 min to now+48 h, max 2 slideshows per run (one per account). The edit fillers never touch `slides` slots.

## Series rules
- Each account runs its own series: `anime/slides-<accountId>` = `{nextDay, done:[{day, character, anime, postq, at}]}`. Day numbers count up by 1 per post, never skip, never reuse.
- A character is used once ever across BOTH accounts (check both `done` lists + `anime/slides-queue`). Female characters with real screen time only.
- Never a character who looks or reads as a child (e.g. Kaede Azusagawa, Anya, young Ruby/Aqua flashbacks are out). Skip a frame if it is suggestive in any way: no swimsuit/bath/underwear/fan-service shots, no low angles or body-focused crops. Faces and upper bodies, normal clothes.
- **Rotate anime every day (Jeff 12-07: "make sure we're constantly switching between animes")**: never the same anime two days running on an account, never the same anime on both accounts the same day, and spread a show's girls out (at least 3 days between two girls from one show).
- **Christmas season (Jeff 12-07, until Dec 26):** try Santa hats on the slides via ChatGPT image edit in the built-in browser (never ForgeGUI). Keep her face and art style untouched; if an edit changes her face, looks AI or off-model, use the original frame. Cover first, then as many slides as time allows.
- Pick order: `anime/slides-queue.days` (planned, status `planned`) first, then the most popular unused character from the vault Library (Jeff's taste: shows he finished, see `anime/slides-pool`).

## Make one slideshow
1. Episodes: vault `🎬 Anime Edits Studio\Library\<show>\` (stage with device_stage_files; never use a shell on Jeff's computer). If the show has no episodes in the vault, mark the queue day `needs-show` and take the next character.
2. Frames: ffmpeg scene-change sampling (`select='gt(scene,0.3)'`) over the episodes where she appears, ~300 candidates. Keep frames where she is the clear subject: one face, sharp (Laplacian variance high, no motion blur), not mid-blink, no subtitles burned in, no other big face dominating.
   Variety: cluster by look (outfit/colour histogram + expression) and take the best of each cluster so no two slides look alike: smiling, laughing, smug, pouting, crying/serious, different outfits, different places. Story order roughly follows the show.
3. **Full TikTok ratio, every slide (Jeff 12-07: "make sure these images take up the entire screen. We're not doing 4:3. The slideshow should be the full TikTok ratio")**: slides 2..25 are 1080x1920 (9:16). Trim black letterbox bars first, then cut a 9:16 column from the 16:9 frame centred on her (70% face centre + 30% her hair/colour mass, so her face is never cut). Resize with Lanczos only: no AI upscaling (Jeff 12-04). JPEG q92. Small `@kaze.amvv` / `@yume.amvv` watermark top-left at ~16% height (white, ~50% opacity, ~30 px), outside TikTok's caption and button rail.
4. Slide 1 (cover) is also 1080x1920, her best full or half-body frame, cropped the same way. Text, centred, white or colour with a thick black outline (no glow, no shine), all inside TikTok's safe zone (below the top bar, above the bottom 28%, clear of the right 15%):
   - ~10% down: `1 ANIME GIRL A DAY` in Bangers ~104 px, white.
   - right under it: `<n> / 365` in Bangers ~96 px, hot pink #FF4FA3 (Jeff 12-07: "1 anime girl a day, and beneath that it's like 1 out of 365"). This is the day counter; n = the account's day number.
   - ~47% down: her name in a bold script ~150 px, gold #FFD34D with a dark brown #5A2E0E outline; under it `( <Anime> )` ~54 px white.
   - Soft dark gradient bands behind the two text blocks so they read on any frame.
   - Check the cover in the Post Hub's TikTok preview before slotting.
5. Self-check every image before upload (Image Safety Checklist in the vault): open each slide, drop any that is suggestive, blurry, or shows another character more than her. Need at least 15 slides after checks; otherwise mark the day `needs-show`.
6. Caption (Jeff 12-07: "the description is super long, because a super long description about the desired slideshow does increase views a lot. Make sure it has 5 good hashtags."):
   - Line 1: `Day <n>/365 · <Name> (<Anime>) 🌸`.
   - Then a LONG description about her, 1,500-2,000 characters, in short readable paragraphs (2-3 lines each), our own words: who she is, her personality, her best moments and quotes paraphrased (no spoilers past the first half of the show), why fans love her, fun facts (voice actor, design details, name meaning), what makes her different from other girls in the series, and a line on the anime itself. Naturally repeat the searchable words (her full name, nickname, anime title, "anime girl").
   - End with a comment hook: `Who should be Day <n+1>? 👇` and one easy question about her.
   - Exactly 5 hashtags on the last line, strongest first: her name, the anime, then 3 broad ones that fit (#anime #animegirl #waifu or #animeedit). Never more than 5. Total caption under 2,200 characters.

## Queue it
- `upload_asset` each image (files under /home/claude). Write `postq/<accountId>-<YYYYMMDD>-1800`:
  `{t, studio:"anime", src:"auto", producer:"slides", auto:true, slot:true, format:"slides", images:[{assetId, w, h}], assetId:<cover assetId>, caption, channels:[accountId], engines:{accountId:"buffer"}, at, status:"queued", results:{}, title:"Day <n> · <Name>", character, anime, day:<n>, whatsNew}`.
  Replace a placeholder in that slot with ifVersion. Never touch a doc Jeff edited (`edited:true` / `src:"posthub"`). A real edit already sitting in a slides slot stays (it posts as is).
- Update `anime/slides-<accountId>` (nextDay + done) and the matching `anime/slides-queue.days[]` entry to `status:"slotted"` with `postq` and `at`. Keep 6 planned days ahead in `anime/slides-queue` (add from the pool, alternating accounts).
- Can't make it (computer offline, no episodes): placeholder doc per SLOTS.md step 5 (`format:"slides"`, `placeholder:true`), so the poster skips it.

## Learn
Each run read both accounts' `videoList` in `accounts/<id>` (slideshow posts have titles starting `Day `) and write 1-2 lessons to `anime/slides-lessons` (max 15): which characters/anime/cover styles got the most views, saves and comments per view, and how slideshows compare with the same account's edits. If slideshows beat edits on views/post for 5+ posts in a row on an account, set `council/alert` with `{t, kind:"slides-winning", account}` so the council can shift that account to 2 slideshows a day (Jeff's own words: "we'll drift into more slideshows").

End with one line per account: Day n, character, slides kept, slot time (or why not).
