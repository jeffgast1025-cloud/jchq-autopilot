# POSTQ: post videos Jeff queued in Jeff Creates HQ

Jeff queues videos from a studio's **Post a video** box in the town (artifact slug `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`).
Each one is a doc in db collection `postq`:
`{t, studio, assetId, file, size, caption, channels:[account ids], at: ISO|null, status:"queued"}`.
Account ids map to `accounts/<id>` (e.g. `tiktok` = What If TikTok, `tiktok-anime` = Anime Edits TikTok, `youtube` = What If Sim YouTube).

Never type passwords. Never post anything that is not in `postq`. Never change a doc's caption or channels.

## Each run
1. Load tools with ToolSearch: `select:mcp__claude-artifacts__db_list,mcp__claude-artifacts__db_write,mcp__claude-artifacts__db_get,mcp__claude-artifacts__read_asset`.
2. `db_list postq`. Due = `status == "queued"` and (`at` is null or `at` <= now + 10 min). None due -> stop quietly.
3. For each due doc (oldest first, max 4 per run):
   a. `db_write` merge `{status:"posting"}` (ifVersion).
   b. Get the video: `read_asset` with the doc's `assetId` (save it to a local file). If that fails, mark `failed` with `error:"video missing"`.
   c. Host it: force-push it as `<docId>.mp4` to the orphan branch `postq` of this repo (keep only files for docs that are not yet `posted`).
      Raw URL: `https://raw.githubusercontent.com/jeffgast1025-cloud/jchq-autopilot/postq/<docId>.mp4`.
   d. Post with Buffer in the Claude desktop app's built-in browser (`mcp__remote-devices__Claude_Browser__` tools), same method as AUTOPILOT.md step 4b:
      open `https://publish.buffer.com/all-channels` (signed out -> mark `failed` `error:"buffer signed out"`), open the composer,
      select ONLY the Buffer channels matching the doc's `channels` (match by the account's handle/name; the Anime account is the TikTok channel that is not whatifsimdaily),
      attach the video by fetching the raw URL as a blob and setting it on the composer's `input[type=file]` with a DataTransfer + `change`,
      paste the caption exactly, TikTok post type video, privacy Public / Everyone, YouTube: not made for kids, title = first line of the caption (add #shorts),
      timing "Now", publish. If Buffer only offers notification publishing, use it and set `notify:true`.
   e. `db_write` merge `{status:"posted", postedAt: ISO now}` (or `failed` + short `error`). Bump `accounts/<id>.videos` by 1 for each channel posted.
4. Finish with one short line per post (posted / failed + reason). Only message Jeff if a post failed.
