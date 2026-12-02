# Stats refresh (every run that touches the channel)

Read only on YouTube. Never type passwords. Town artifact slug f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70.

1. YouTube Studio (built-in browser, channel UC0LfYY0bXyQNZQ2i6uhEGNQ): Current subscribers; every public Short's id, title, views, likes, stayed %; newest Short's watch time (hours), subscribers gained, comments, Shorts feed views.
2. Earnings: Studio > Analytics > Revenue (or Earn tab). If the channel is not monetized, revenue = 0 and monetized = false. If it is: lifetime estimated revenue, this month's estimated revenue (revMonth), and keep bestMonth = max(old bestMonth, revMonth).
3. db_get `accounts/youtube`, then merge (ifVersion): subs, views (sum of public Short views), likes (sum), videos (public count), watchHours (channel total, 1 decimal), revenue, revMonth, bestMonth, monetized, latest {...}, videoList [...], updated (ISO now).
4. Snapshot for the 24h/48h/72h stats: db_write `set` a NEW doc `hist/youtube-<YYYYMMDDHH UTC>` (skip if it exists): {a:"youtube", t: ISO now, views, likes, subs, revenue, videos, watchHours}. Same shape for every other account (doc id prefix = the account's doc id in `accounts`, e.g. `hist/tiktok-gaming-2026120318`).
5. db_get `town/progress` and merge views = total views across accounts, followers = total subs/followers, revenue = total lifetime revenue (ifVersion).
6. If `hist` has more than 2,000 docs, delete the oldest down to 2,000.

TikTok (live since 12-02, doc `accounts/tiktok`): if `handle` is empty, open https://publish.buffer.com/all-channels in the built-in browser and read the TikTok channel's @handle (skip if Buffer is signed out), then merge `handle` and `url:"https://www.tiktok.com/@<handle>"`. Read followers, total likes and video count from the PUBLIC profile page https://www.tiktok.com/@<handle> (no sign-in needed; the counts are in the header). Views per video come from the view counts on the video grid; sum them into `views`. Write a `hist/tiktok-<YYYYMMDDHH>` snapshot like YouTube's. If the page asks to log in or shows a captcha, skip TikTok this hour (never solve captchas).
More TikTok accounts later: one `accounts/<id>` doc each with platform:"TikTok", name, handle, subs (followers), views, likes, videos, revenue (Shop commission), revMonth, bestMonth, sales, updated. Same hist snapshots.
