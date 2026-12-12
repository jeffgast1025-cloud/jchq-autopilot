> **Replaced on 12-04 by POSTHUB.md (Post Hub).** If a task still points here, follow POSTHUB.md instead: it posts these same `postq` docs and also handles the Browser engine, drafts, and Jeff's comment replies. Do not run both on the same docs.

# POSTQ: post videos Jeff queued in Jeff Creates HQ (through the Buffer connector)

Jeff queues videos from a studio's **Post a video** box in the town (artifact slug `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`).
Each one is a doc in db collection `postq`:
`{t, studio, assetId, file, size, caption, channels:[account ids], at: ISO|null, status:"queued"}`.
Account ids map to town docs `accounts/<id>`, each with `bufferChannelId` (also listed in `town/buffer.channels`).
Buffer organization: `town/buffer.organizationId` ("My organization", timezone America/Chicago).

Never post anything that is not in `postq`. Never change a doc's caption or channels. No browser, no passwords: everything goes through the Buffer connector tools.

## Each run
1. Load tools with ToolSearch: `select:mcp__claude-artifacts__db_list,mcp__claude-artifacts__db_write,mcp__claude-artifacts__db_get,mcp__claude-artifacts__read_asset,mcp__Buffer__create_post,mcp__Buffer__get_account,mcp__Buffer__list_channels`.
2. `db_list postq`. Work on docs with `status == "queued"` (oldest first, max 5 per run). None -> stop quietly.
3. For each doc:
   a. `db_write` merge `{status:"posting"}` (ifVersion).
   b. Get the video with `read_asset` (assetId) and save it locally. If that fails: merge `{status:"failed", error:"video missing"}`.
   c. Host it publicly: commit it as `<docId>.mp4` on the orphan branch `postq` of this repo (attach the repo with add_repo, push access; delete files of docs already `posted` more than 3 days ago). Wait until
      `https://raw.githubusercontent.com/jeffgast1025-cloud/jchq-autopilot/postq/<docId>.mp4` answers 200.
   d. For each account id in `channels`: read its `bufferChannelId` (missing -> note `error:"<id> not in Buffer"` and skip that channel). Call `mcp__Buffer__create_post`:
      - `channelId` = bufferChannelId, `schedulingType` = "automatic", `text` = the caption, `assets` = `[{video:{url: <raw URL>}}]`
      - `mode` = "shareNow" when `at` is null or in the past; otherwise `mode` = "customScheduled" with `dueAt` = `at` converted to America/Chicago with offset (get_account `currentTime` shows the offset).
      - YouTube channels also need `metadata.youtube` = `{type:"short", title:<first line of the caption, max 90 chars, add " #shorts" if missing>, categoryId:"28", madeForKids:false, privacy:"public"}`.
      - TikTok channels: `metadata.tiktok` = `{title: <first line of the caption>}`.
   e. `db_write` merge `{status: at in future ? "scheduled" : "posted", postedAt: ISO now, buffer: {<accountId>: <Buffer post id>}}` (or `failed` + short `error` from Buffer). Bump `accounts/<id>.videos` by 1 for each channel actually published now.
4. Finish with one short line per doc. Only message Jeff if a post failed.

## Storage cleanup (Jeff 12-12: "auto delete files it doesn't need... videos already uploaded, oldest first")
The HQ asset store caps at 1 GiB. Every run, after posting:
1. `list_assets` on the HQ (slug f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70) and read `usage.bytes`.
2. If over 70% (750 MB), delete media of posts that are `posted` in EVERY channel, oldest `postedAt` first, until under 60%:
   - videos first (`assetId`, editq `video`), then slide images (`images[].assetId`) of posted slideshows.
   - never delete an id still referenced by any doc that is NOT posted (queued, draft, ready, placeholder, failed, slotted) or a `thumbAsset`/`coverUrl`/`playUrl` (sound previews).
   - `delete_asset`, then `db_write update` that doc: `assetId`/`assetUrl`/`video` → `{"__delete__":true}`, images → `[]`, `mediaCleaned: <date>`.
3. Never delete unposted edits, sound previews, game/HQ art, or anything uploaded in the last 24 h.
