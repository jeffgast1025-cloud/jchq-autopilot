# EDITQ — Anime edit runner (@yume.amvv)

Runs when Jeff hits START SHIFT (Kai + Beat write an `editq` job in the HQ db, status `queued`) or says "make an edit".
Needs: Claude session linked to Jeff's PC (device bridge), HQ artifact f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70.

## Where things are (Jeff's PC)
- Vault: `C:\Users\JeffG\Downloads\Notes\💯 AIOS\🎬 Anime Edits Studio\`
- Episodes/movies: anywhere in the vault (Obsidian drops them at the vault root `Downloads\Notes\`). Find by name.
- Songs: screen recordings (mp4) at the vault root, listed in `Library\🎵 Songs\🎵 Songs.md` as `![[file.mp4]]name`.
- Output: `Edits\Drafts\<Anime> x <Song> (draft N).mp4`
- Index cache: `Library\_index\<file>.json` (scenes + dub transcript). Index once per episode.

## Steps
1. Read queued jobs: db_list `editq` (status queued). Read `anime/rules` (ALWAYS follow), `anime/library`, style refs.
2. Stage the song + the 2-4 episodes the story needs (device_stage_files, <=500 MB per call).
3. `pip install --break-system-packages faster-whisper librosa demucs` if missing.
4. Index episodes not cached: `python3 anime/index.py <ep.mp4> <out.json> <thumbdir>` (~6 min/ep). Commit the json to `_index`.
5. Song: extract wav, trim dead air, whisper word times, librosa beats + RMS. Pick a 20-35s SECTION (Jeff 12-03), find the build gap for voice lines and the drop.
6. Look at numbered contact sheets (`anime/sheet.py`) before picking shots. NEVER use nude/lake scenes (DITF E01 ~376-470s and similar).
7. Write plan.json (see example_plan_tumblr_girls_v2.py): hook text + karaoke captions in the first seconds,: cuts on beats, voice lines from OTHER scenes (isolated with Demucs, song ducked), kinetic hook words, final held shot. No SFX unless Jeff turns them back on.
8. `python3 anime/render3.py plan.json` (set "format": vertical | horizontal | letterbox; render both vertical + horizontal) -> check a frame grid + loudness (~-14 LUFS) yourself before delivering.
9. Deliver: commit mp4 to `Edits\Drafts`, upload_asset to the HQ, db_write the job: status `draft`, `video` url, `notes`. Tell Jeff.
10. Never post on your own: Jeff approves, then it goes through the post queue (POSTQ.md). For song promos/trending sounds the TikTok sound is attached in-app.
