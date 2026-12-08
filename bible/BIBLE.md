# BIBLE: long-form Bible stories channel (16:9, 10-12 min)

Jeff 12-07: a new long-form YouTube channel telling the stories of Bible characters and books. Start with Jesus, then Matthew, Mark, Luke and John.
Post Hub account: `accounts/youtube-bible` (town artifact `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`). `setup:"pending"` until Jeff creates the channel.
Image rule (all channels): images are made with **ChatGPT in the built-in browser**. Never ForgeGUI, never vidIQ.

## Format
- Cinematic painted scenes (one painting per beat, slow camera move on each), KJV verse cards, animated parchment maps, chapter cards, a calm narrator, a low music bed.
- 10-12 min, 8-11 chapters. Over 8:00, so mid-roll ads are allowed once the channel is monetized.
- Structure:
  1. Hook of about 35 s: 4-5 lines over the strongest paintings, promising the whole story.
  2. Title card.
  3. Chapters: CHAPTER I card, then 5-8 beats.
  4. End card with the next video (14 s, room for YouTube end-screen links).
- Every chapter goes in the description as a YouTube chapter timestamp (`out.json` from the renderer).

## Accuracy rules (non-negotiable)
1. Every event comes from the text. Tie each beat to a book and chapter, and say "Luke tells us…" or "Matthew adds…" when the Gospels differ.
2. On-screen scripture is the **KJV** (public domain), quoted exactly, with the reference. Narration retells in plain modern English.
3. No invented dialogue presented as scripture. Tradition and history (e.g. the dating of Herod's death) are labelled as such.
4. Stay away from denominational fights. Tell the story the way the text tells it.
5. Respectful imagery: Jesus is never shown mocked for effect, and God the Father is never shown with a face (use light).
6. Check every quote against a KJV source before rendering (web search, e.g. kingjamesbibleonline.org or biblegateway.com KJV).

## Visual style (ChatGPT prompt suffix: add this to every image prompt)
`Cinematic Baroque oil painting, Caravaggio and Rembrandt chiaroscuro, warm golden key light, deep soft shadows, visible brushwork, historically accurate 1st-century Judea clothing and architecture, 16:9 wide composition, subject in the centre third, no text, no watermark, no frame.`
- **Jesus (keep identical):** a Middle-Eastern Jewish man about 30, olive skin, dark brown shoulder-length hair, short dark beard, plain undyed linen tunic, brown wool mantle, sandals. No halo.
- **Mary:** a young Jewish woman, dark hair under a blue-grey head covering. **Peter:** broad, weathered fisherman, grey-flecked beard.
- Generate at 1536x1024 (landscape). The renderer crops to 16:9 and pans, so keep faces in the middle 70%.
- Save as `bible/assets/<video id>/<image id>.png`, named exactly after the ids in the spec's `images`. Missing ones render as DRAFT placeholders, so it's obvious what's left.
- For Blender phase 2, ask ChatGPT for the same scene "with the background only, no people" as `<id>_bg.png`. It's used for 2.5D parallax.

## Voice
- Final: an ElevenLabs deep, warm, unhurried male narrator. The free tier is 10k characters a month and one video is about 9k, so it needs at least the Starter plan for weekly videos.
  Export one file per beat as `vo/<section>_<beat>.mp3` (e.g. `02_03.mp3`) and render with `--vo vo/`.
- Draft / fallback: piper `en_US-ryan-high` at length scale 1.12 (automatic, cached in `/home/claude/bible/tts`).

## Make a video
0. **Council first:** read `directives/bible` + `variety/bible` in the town db (COUNCIL.md) and apply them; never repeat the last video's structure or hook. After queueing write `whatsNew` + the fingerprint.
1. **Script:** `bible/specs/NNN-<slug>.py` builds the `.json` (copy 001). 1,450-1,650 words. Beats are `{say, img | map | verse}`. Map places: Nazareth, Cana, Capernaum, Bethlehem, Jerusalem, Jericho, Bethany, Jordan, Egypt (add to `PLACES` in bible.py when needed).
2. **Images:** run every prompt in `images` (plus the suffix) through ChatGPT in the browser, then save them to `bible/assets/<id>/`.
3. **Voice:** ElevenLabs per beat, saved to `vo/`. Without it, piper runs automatically.
4. **Render:**
   - Preview first: `python3 bible/bible.py bible/specs/<id>.json out.mp4 --preview 120 --w 1280 --h 720`.
   - Then the full 1080p render (about 1-1.5x real time after narration is cached).
5. **Check:** frames at the hook, every chapter card, every map and every verse, plus 2 audio slices. Fix anything cut off, misspelled, or quiet or loud against the voice.
6. **Thumbnail:**
   - `python3 bible/thumb.py <painting> "<LINE 1>" "<LINE 2>" thumb.jpg`.
   - A painting from the video, 2 lines of gold and cream Cinzel, a dark left gradient.
   - It must read at 320x180.
7. **Upload:** YouTube Studio in the built-in browser. Jeff signs in himself; never type passwords.
   - Title: from `youtube.title`.
   - Description: `description_head` + chapters from `out.json` + "Scripture quotations: King James Version (public domain)."
   - Tags, thumbnail, "Not made for kids".
   - Altered/synthetic content: **Yes** (AI images).
8. **Post Hub:** add the `postq` doc for `youtube-bible`, like LONG.md step 9 (engine `browser`).

## Series plan (in order)
1. The Entire Life of Jesus Explained (001, script done).
2. The Gospel of Mark Explained: the fastest Gospel.
3. The Gospel of Matthew Explained: the King and the Kingdom.
4. The Gospel of Luke Explained: the outsiders' Gospel.
5. The Gospel of John Explained: the seven signs.
6. Peter: the fisherman who denied Jesus and led the Church.
7. Judas Iscariot: the full story.
8. Mary Magdalene: what the Bible actually says.
9. John the Baptist: the voice in the wilderness.
10. Paul: from persecutor to apostle.
Then Moses, David, Abraham, Joseph, Elijah, Daniel (the big Old Testament names).

## Engine notes
- `bible/bible.py`:
  - shots merge when consecutive beats share a painting;
  - 0.8 s crossfades;
  - moves cycle through in / left / out / right / in-up;
  - warm LUT, dust motes, ffmpeg vignette and grain;
  - music = a generated Dm-Bb-F-C pad, ducked under the voice;
  - a low boom on every card.
- Phase 2 (Blender, needs Jeff's PC): 2.5D parallax (painting + `_bg` plate on depth-separated planes, slow dolly) and a 3D Jerusalem/Galilee map flyover for map beats.
