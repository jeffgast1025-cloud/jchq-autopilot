# COUNCIL: the agents bounce ideas off each other and push what works

Jeff 12-07: "the agents should constantly be bouncing info off each other and improving ... if one of our things goes nuclear, we should
be bouncing ideas on how to keep going, how to keep pushing ... There should never be a video that is the exact same as the last,
but they should constantly be improving." (His example: a town whose agents saw one thing take off and spun it into a shirt store.)

Town artifact slug `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70` (db tools: db_list, db_get, db_query, db_write).
The HQ shows all of this live in the **COUNCIL** room (Boss HQ building + the COUNCIL button in the top strip).

## Docs
- `council/<YYYY-MM-DDTHH-MMZ>` set:
  `{t, kind:"daily"|"breakout", title, breakouts:[{acct, handle, id, title, url, views, ratio, why}],
    thread:[{agent, to, text}], decisions:[{id, owner, producer, action, why, target, due, status:"todo"}], ideas:[{name, note, upside}]}`
  - `thread` = the actual back-and-forth: 8-16 short messages (max 220 chars each). Agents answer EACH OTHER by name
    ("Nami -> Sora: ..."), disagree when the numbers say so, and build on the last message. No message without a number or a fact
    from the db/research behind it.
  - `decisions` = 3-6 concrete actions, each with ONE owner agent, the producer it changes (`kaze|yume|whatif|long|bible|shop|live|roblox|hq`),
    a measurable `target` ("next 4 Kaze posts avg >= 1,500 views") and `due` (date).
  - `ideas` = bigger plays to grow or make money off a winner (spin-off series, part 2s, a new account in the same niche, merch / a
    store page, TikTok Shop tie-in, a LIVE theme, cross-posting it to another platform). Each with why it could work (`upside`).
- `directives/<producer>` set (one per producer that a decision touches):
  `{updated, council:<council id>, doNow:[...], avoid:[...], keep:[...]}`. Producers read this FIRST every run and apply every
  `doNow` line (SLOTS.md step 0). Keep max 6 lines per list; drop lines whose decision is `done` or `dropped`.
- `variety/<producer>` (written by producers, read by the council): `{updated, last:[{t, id, title, topic, hook, format, music, length, look}]}`
  = the last 10 videos' fingerprints.
- `council/alert` set: `{t, items:[{acct, id, title, url, views, ratio}]}`: a breakout spotted between councils (STATS.md / TRACK.md write it).

## Breakout rule (used everywhere)
For each account in `accounts`, take its `videoList` (newest 12). A video is a **breakout** when its views are
>= 3x the median of the account's other videos, or above the account's previous best by 50%+, and it has >= 1,000 views.
A **flop** = under 0.4x the median after 24 h. Both are council material; breakouts first.

## Council run (daily shift step 1b, and any run that finds a new `council/alert`)
1. Read: `accounts` (all), newest 48 `hist` docs, `council` (newest 3, to see open decisions), `directives/*`, `variety/*`, `research` (newest 4),
   `anime/kaze-lessons`, `anime/yume-lessons`, `long/LESSONS.md` (repo), `postq` (last 20 posted + next 48 h).
2. Score last council's decisions: for each `todo` decision past its `due`, compare the target to the numbers now and set
   `status:"done"` (hit) or `"dropped"` (missed: say why in the thread). Merge back into that council doc with ifVersion.
3. Find breakouts and flops (rule above). For each breakout, the thread MUST cover: why it worked (hook, topic, song, length, first
   2 seconds, comments), how to repeat it without copying it (same pull, new angle), and one money/growth play beyond more videos.
4. Write the thread. Cast: Atlas (Boss, opens + closes with the calls), Pulse (numbers), Tally (goals), Ledger (money), Spark (ideas),
   the producers whose accounts are involved (Sora = Kaze, Kai/Beat/Rio = Yume edits, Sim/Reel/Lens = What If, Scribe = Bible, Scout = Shop,
   Hype = LIVE), plus Nami / Radar for trends. At least 3 agents must push back on or improve another agent's idea.
5. Decisions + ideas + directives as above. Every producer that posted in the last 48 h gets at least one `doNow` line that makes its
   next video different from its last 3 (see Variety rule).
6. One `db_write` for the council doc, then the directives (one op each, ifVersion when they exist). Delete `council/alert` after handling it.
7. Keep at most 30 council docs (delete the oldest).

## Variety rule (every producer, every video)
Before making a video: read `variety/<producer>` and `directives/<producer>`. The new video must differ from EACH of the last 3 on at
least 3 of: topic/anime, hook line/type, song/music, length, pacing/cut style, look (colour grade, captions, thumbnail), ending.
It must apply every `doNow` line. After queueing it: write `whatsNew` (one line: what changed vs the last video and which lesson or
directive it applies) on the postq doc, and push its fingerprint to `variety/<producer>.last` (keep 10).
A video that would repeat the last one is not allowed even if it "performed well": make the next step of it instead (part 2, new angle).
