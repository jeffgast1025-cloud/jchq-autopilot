# POSTHUB: post queued videos + send Jeff's replies (Post Hub worker)

Post Hub is Jeff's own Buffer inside Jeff Creates HQ (artifact slug `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`).
This runbook replaces POSTQ.md: it handles old studio posts too.

## Hard rules
- Only post what is in `postq` with `status:"queued"`. Only send replies in `replyq` with `status:"queued"` and `by:"jeff"`. Never write captions or replies yourself, never edit them.
- Never type a password, never solve a captcha, never accept new terms/permissions on Jeff's behalf. If a page needs any of that, stop that item and mark it failed with a short reason.
- Never post to an account other than the one in the doc. Before every browser upload or reply, check the signed-in account's @handle matches.
- One `db_write` at a time, always with `ifVersion` from your last read.

## Data
- `accounts/<id>`: `{platform, name, handle, url, engine?: "buffer"|"browser"|"api", bufferChannelId?, slots?:["HH:MM"], browserReady?, browserChecked?, locked?, retired?}`.
  Engine when missing: `"buffer"` if `bufferChannelId` is set, else `"browser"`.
- `postq/<docId>`: `{t, studio, src?:"posthub", assetId, assetUrl?, file, size, caption, channels:[accountId...], engines?:{accountId:engine}, at: ISO|null, slot?, ytTitle?, status, results?:{accountId:{status, url?, bufferId?, error?, postedAt?}}, error?}`.
  Post Hub docs always have ONE channel. Old studio docs may have several and no `engines` (treat each as its account's engine).
  Auto slot docs (12-05, Jeff: "There should never be open slots ... so I can look at the video and change it before it gets posted"): producers (What If daily task, What If long-form daily, Kaze slot filler, Yume slot filler) keep every slot of the next 48 h filled with a finished video. Those docs have `auto:true`, `slot:true`, id `<accountId>-<YYYYMMDD>-<HHMM>` (Central slot time), `format`, `producer`, and maybe `placeholder:true` (a stand-in preview, never post it). Jeff can swap the video (`assetId`) or the caption in Post Hub until it posts: always post what the doc holds at post time.
  Status: `draft` (never touch), `queued`, `posting`, `scheduled` (Buffer has it), `posted`, `failed`, `waiting` (API engine, not approved yet: skip).
- `replyq/<id>`: `{t, a: accountId, postUrl, postId, commentKey, commentId, commentText, reply, by:"jeff", status:"queued"|"sent"|"failed", error?, sentAt?}`.
- `town/posthub`: `{apiReady, apiSteps}`. `town/buffer.organizationId` = `6b10657a5a180362be245db9` (timezone America/Chicago).

## Each run
1. ToolSearch, one call: `select:mcp__claude-artifacts__db_list,mcp__claude-artifacts__db_get,mcp__claude-artifacts__db_write,mcp__claude-artifacts__read_asset,mcp__Buffer__create_post,mcp__Buffer__get_post,mcp__Buffer__get_account`. Never call any `mcp__vidIQ__*` tool (Jeff 12-05: no credits).
   Browser tools only if a browser item is due: read the `built-in-browser` skill, then load the `mcp__remote-devices__Claude_Browser__*` tools it names.
2. `db_list postq` (limit 200). Auto slot docs (`auto:true`) are due only when `at` <= now + 60 min (never earlier, so Jeff's edits count); post them with Buffer `customScheduled` at `at` (or `shareNow` if `at` passed). A due doc with `placeholder:true` is never posted: merge `{status:"failed", error:"Placeholder: no real video was made for this slot"}` and tell Jeff in one line. Other docs: due = `status=="queued"` and (`at` is null or `at` <= now + 10 days) for the browser engine (future ones are scheduled with TikTok Studio's own free scheduler, so they go out on time even when Jeff's computer is off); for the Buffer engine any queued doc (Buffer schedules future ones itself). Oldest `at` first. Max 6 per run, max 3 browser uploads per run. Nothing due and no queued replies -> stop quietly.
2b. Long-form docs (`format:"long"`, account `youtube-long`, LONG.md): the full video is already public at `hostUrl` (postq branch, too big for the asset store; `assetId` is only a small preview for the page). Skip steps 3-4 and post `hostUrl`. Buffer: `metadata.youtube = {type:"regularVideo", title: ytTitle, categoryId:"28", madeForKids:false, privacy:"public"}`. If Jeff swapped `assetId` in Post Hub (doc `edited:true` and no new `hostUrl`), post the asset as usual instead. After it is live: open the video in YouTube Studio (built-in browser, channel UC0LfYY0bXyQNZQ2i6uhEGNQ) > Details > Thumbnail > upload the image from `thumbUrl` (fetch -> File -> the thumbnail file input, like step 4.2 of AUTOPILOT.md) and Save; add the end screen "Video: best for viewer" + "Subscribe" from the template if Studio offers "Import from video". Skip silently if Studio is unreachable.
3. Get the video once per doc: merge `{status:"posting"}`, `read_asset` (assetId) and save it to a temp file. Missing -> merge `{status:"failed", error:"video missing"}`.
4. Host it publicly (both engines need it): commit it as `<docId>.mp4` on the orphan branch `postq` of this repo (push access; keep the branch small: delete files of docs `posted` more than 3 days ago). Wait until
   `https://raw.githubusercontent.com/jeffgast1025-cloud/jchq-autopilot/postq/<docId>.mp4` answers 200. Delete the local temp file after.
5. Post it per account (`results.<accountId>` holds each outcome; doc `status` = `posted` if all posted, `scheduled` if any are scheduled and none failed, else `failed` with the first error):

### Slideshows (`format:"slides"`, SLIDES.md)
- The post is the images in `images[]` (cover first), not a video. Step 3/4: `read_asset` each image and commit them as `<docId>/NN.jpg` on the `postq` branch; wait until every raw URL answers 200.
- Buffer: `assets` = one `{image:{url, metadata:{altText:"<character> slide NN"}}}` per image, in order. TikTok photo posts allow up to 35 images; if Buffer refuses the count, retry once with the cover + first 19 and note it in the result. `metadata.tiktok.title` = caption line 1.
- Browser engine: TikTok Studio upload accepts the images the same way (switch the upload to Photos).
- After it is live, set the `anime/slides-queue` day for that doc to `status:"posted"`.

### Engine `buffer`
- `create_post`: `channelId` = the account's `bufferChannelId`, `schedulingType:"automatic"`, `text` = caption, `assets:[{video:{url:<raw URL>}}]`.
  `mode:"shareNow"` when `at` is null or past; else `mode:"customScheduled"`, `dueAt` = `at` in America/Chicago with its offset (get_account `currentTime` shows the offset).
- YouTube: `metadata.youtube = {type:"short", title: ytTitle || first caption line (max 90, add " #shorts" if missing), categoryId:"28", madeForKids:false, privacy:"public"}`. TikTok: `metadata.tiktok = {title: first caption line}`.
- Result: `{status: at in future ? "scheduled" : "posted", bufferId, postedAt}`. Buffer error -> `{status:"failed", error:<short>}`.
- YouTube fallback: if Buffer refuses or fails a YouTube doc, upload it once in the built-in browser exactly as AUTOPILOT.md step 4 (YouTube Studio, channel UC0LfYY0bXyQNZQ2i6uhEGNQ, title = ytTitle, description = caption, file from the `postq` raw URL), then record `{status:"posted", url, postedAt, via:"studio"}`. Never upload the same doc twice: check the channel's newest Shorts first.
- Missing `bufferChannelId` -> `{status:"failed", error:"No Buffer channel: switch the engine to Browser"}`.

### Engine `browser` (built-in browser in the Claude desktop app, Jeff's own sign-ins)
1. Open `https://www.tiktok.com/tiktokstudio/upload` (tiktok.com/upload redirects there).
2. Check the signed-in account: open the profile/avatar menu and read the @handle. If it is not the doc's account, use TikTok's **Switch account** in that menu (it lists every account Jeff signed in). If the account is not listed or a login page shows:
   merge `accounts/<id>` `{browserReady:false, browserChecked:now}` and the result `{status:"failed", error:"Sign in to @handle in the Claude app browser"}`. Stop that item. Never type credentials.
3. Load the video into the upload input. Method A (try first): `javascript_tool` on the upload page: `fetch(<raw URL>)` -> Blob -> `new File([blob], "<docId>.mp4", {type:"video/mp4"})` -> put it in a `DataTransfer` -> set `input[type=file].files` and dispatch `change`. Method B if A is blocked: copy the mp4 to Jeff's computer with `device_commit_files` (a connected folder) and pick it through the upload button's file dialog.
4. Wait until the upload shows done. Put the caption in the description box exactly (select all, then type). Leave everything else default (Who can watch = Everyone). If TikTok shows a "content check" warning, wait for it to finish; if it flags the video, stop and fail with its message.
5. If `at` is more than 20 minutes away: turn on TikTok Studio's **Schedule** toggle (Creator/Business accounts; window 15 min to 10 days ahead), set the date and time to `at` (TikTok uses the computer's time zone; Jeff is America/Chicago), click **Schedule**, confirm it shows under Posts > Scheduled, and record `{status:"scheduled", platformScheduled:true, at}`. Skip step 6 until a later run finds it live. If there is no Schedule toggle (personal account), wait and post it on time instead (leave it queued).
   Otherwise click **Post** and wait for the "uploaded/posted" confirmation.
6. Verify it is live: reload `https://www.tiktok.com/@handle` in the built-in browser and find the newest video whose caption starts like ours. Save its URL.
7. Result `{status:"posted", url, postedAt}`; merge `accounts/<id>` `{browserReady:true, browserChecked:now}`. Captcha or anything unexpected -> fail with a short reason (Jeff taps Retry in Post Hub). Wait at least 2 minutes between two uploads on the same account.

### Engine `api`
Skip (status `waiting`) unless `town/posthub.apiReady` is true AND Jeff has given this repo an `API.md` with the app's posting steps. Never call TikTok's API with an unaudited app for public posts.

6. Reconcile `scheduled` docs (max 10): browser ones (`platformScheduled`) whose `at` has passed: find the video on `https://www.tiktok.com/@handle` in the built-in browser and set `posted` + url (computer offline: leave it for the next run). Buffer ones: `get_post` for each `bufferId`; when Buffer says sent, set that result to `posted` with the post URL if given, and the doc to `posted`.
7. After a post goes live, bump `accounts/<id>.videos` by 1. For an auto `format:"whatif"` doc, also log it like AUTOPILOT.md step 5 (merge the `sims` doc named in `ref` with `{url, status:"posted"}` or add one from the spec in `ref`; `results/DATE.json`; bump `town/progress.posts`). For a kaze or yume doc, set the `editq` doc in `ref` to `status:"posted"`. (12-06: @yume.amvv is auto-posted too; no Jeff approval needed except for edits he asked for himself.)

## Replies (same run, after posts)
- `db_list replyq`: `status=="queued" && by=="jeff"`, oldest first, max 10 per run.
- Only the browser engine sends replies (Buffer has no TikTok comment replies). Open `postUrl` in the built-in browser, check the signed-in account is the post's account (switch account as above), open the comments, find the comment whose text matches `commentText` (exact or near-exact), click **Reply**, type `reply` exactly as written, send, and check it shows under the comment.
- Merge `{status:"sent", sentAt:now}`, or `{status:"failed", error:<short>}` (comment gone, not signed in, captcha).
- YouTube replies: skip with `error:"YouTube replies not wired yet"` unless Jeff asks.

## Finish
One short line per item. Only message Jeff when something failed and needs him (sign-in, captcha).
