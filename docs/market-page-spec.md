# Market page spec: "What's rising on Roblox" (Jeff Creates HQ)

For the HQ builder. Data is ready in the HQ database (artifact `f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70`); agents refresh it (rule "Market scout" in `.claude/agents/sniped-lead.md`; script `tools/market_snapshot.js`). The page only **reads**. It never calls Roblox.

Reference: RoAutomation's Market page (Jeff's screenshot 12-11): dark page, 4 KPI cards, then a "Rising fastest" grid of game cards with icon, name, playing count, % vs yesterday, sparkline, "#N top earning" badge and "WHY IT'S RISING" chips. Match that layout, but in the HQ purple/pink style.

Why it matters: Jeff uses this to pick the next game. If SNIPED isn't on Home recommendations by about Dec 15, the next game is probably a **table game**, so table games get their own panel.

---

## 1. Docs

| Path | What | Size |
|---|---|---|
| `rbx/studio/market/summary` | **Everything the page shows.** One doc, rewritten each run. (All market docs moved 12-12 from `rbx/market/*`: the page SDK only reads collection/id pairs.) | ~20 KB |
| `rbx/studio/market/games` | Lazy catalog: `{iconPre, iconSuf, iconLocal, fields:['name','genre','created','updated','icon'], games:{id:[...]}}`. Only games the summary has shown. Optional for the page. | small |
| `rbx/studio/market/snap-<yyyymmddHH>` | Raw snapshot, one per run (UTC hour). `{at, v:2, chartNames, charts:{sortId:[universeId...]}, fields:['playing','visits','fav','up','down'], games:{id:[...]}, meta}`. Rank is index + 1. Use only for the optional history drawer (§4.6). | ~30 KB each |

Subscribe to or read `rbx/studio/market/summary` only. Do not list `rbx/studio/market` on page load, because the snap docs are big.

### Icons
The page blocks external images, so `tr.rbxcdn.com` can't be loaded. Card icons are **hashes**, and each one has a 96 px webp copy published in the HQ artifact itself: URL = `summary.iconLocal + card.icon + '.webp'` (e.g. `market/icons/180DAY-....webp`, relative to the page). Agents upload new icons on every snapshot run (`tools/market_icons.py`). `iconPre`/`iconSuf` (the 150x150 Roblox CDN URL) stay in the doc for reference only. If an icon fails to load, show a rounded tile with the first letter of the name.

### Missing keys
The summary drops keys whose value is `null`, `false`, `{}` or `[]`. A missing key means null, false or empty. Example: no `pct` means "no yesterday data", so show "new today", not 0%.

---

## 2. `rbx/studio/market/summary` fields

```
at            ISO UTC time of the snapshot ("2026-12-12T00:35:41Z")
snapKey       "snap-2026121200"
mode          "baseline" (only 1 snapshot, so no trend yet) | "trend"
status        string or missing. Baseline: "First snapshot: trend starts tomorrow. ..." Show it as a banner.
compare       {yesterday?: ISO, lastWeek?: ISO, snapshotsInHistory: n}  -> subtitle text
iconPre, iconSuf  (Roblox CDN, reference only)
iconLocal     "market/icons/": icon URL = iconLocal + card.icon + ".webp" (artifact-hosted copy)
chartNames    {sortId: short label}: top-trending "Trending", up-and-coming "Up and coming",
              top-playing-now "Most played", top-earning "Top earning", top-rated "Top rated", top-revisited "Top revisited"

kpis {
  risingSinceYesterday?   int    games with more players than ~24 h ago (same hour)
  biggestJump?            {pct, universeId, name}
  newOnCharts7d?          int    games on any of the 6 core charts that were not on them ~7 d ago
  gamesOnCharts           int    unique games across the 6 core charts (top 100 each)
  chartsCount             6
  gamesTracked, chartsTracked, totalPlayingTracked   (small print)
}

risingFastest[]   up to 12 Card (sorted by pct desc in trend mode; Top Trending order in baseline)
newOnCharts[]     up to 8 Card (no spark)
topEarningRisers[] up to 8 Card (+ rankGain?, wasRank? in trend mode)

Card {
  universeId, name, icon (hash), genre ("L1/L2" or "L1"), playing,
  prevPlaying?, pct?  (% vs yesterday, one decimal), pct7d? (% vs last week),
  likesPct?, ageDays?, earningRank?,
  ranks?      {sortId: rank}           current rank on each core chart it is on
  rankMoves?  {sortId: +n | "new"}     places gained since yesterday
  newOnCharts?, isTable?,
  spark?      [playing...]  oldest -> newest, up to 14 points (1 point on day 1)
  why[]       [{kind, text}]  chips, strongest first.
              kind: "rank" | "week" | "new" | "likes" | "earning" | "table"
}

genres {
  l1[]  per top-level genre, sorted by playing desc
  l2[]  top 12 sub-genres ("Simulation/Tycoon"), same shape
        {genre, games, onCoreCharts, strongGames (10K+ playing), playing, sharePct, pctVsYesterday?,
         avgPlaying, young (games <=60 d old with 3K+ playing), youngPlaying,
         vets (games >180 d old with 10K+), youngTop? {name, playing, ageDays} (l2 only), top[{name, playing}]}
  tableGames { games, playing, sharePct, pctVsYesterday?, list[] (up to 8 Card, no why/spark), rule }
}

opportunityNotes[]  3-5 plain sentences (niches with rising demand and few strong games, plus a table-games line)
```

---

## 3. Layout

Route: a new **Market** tab in the HQ Roblox section. Title row: **What's rising on Roblox**, then a pill "Live · from Roblox charts". Subtitle: `Recorded copy of Roblox's public charts · {compare.snapshotsInHistory} snapshots · updated {relative(at)}`. On the right, a muted pill with an info icon: "Changes compare the same time of day".

If `status` is present, show a slim banner under the title (pink-tinted, info icon) with the status text.

If `at` is more than 30 h old, show a small amber "Stale: ask an agent to run the Market scout" pill. Don't add a refresh button, because the page can't fetch Roblox.

### 3.1 KPI row: 4 equal cards (2x2 on mobile)
Each card has a 36 px rounded icon tile, a label, a big number (40-44 px, bold, tabular numbers) and a one-line caption.

| # | Icon | Label | Big number | Caption |
|---|---|---|---|---|
| 1 | flame | Rising since yesterday | `kpis.risingSinceYesterday` or "—" | "games with more players than this time yesterday" (baseline: "trend starts tomorrow") |
| 2 | trend-up | Biggest jump in a day | `+{biggestJump.pct}%` in **green** or "—" | `biggestJump.name` (ellipsis) |
| 3 | sparkle | New on the charts | `kpis.newOnCharts7d` or `newOnCharts.length` in baseline | "reached a chart in the last 7 days" (baseline: "games under 14 days old on the charts") |
| 4 | bar-chart | Games on the charts | `kpis.gamesOnCharts` | `across {kpis.chartsCount} Roblox charts` |

### 3.2 "Rising fastest" panel (main block)
A large rounded panel (radius 20) with a header: a flame icon tile, the title "Rising fastest", the sub "The biggest jumps in players since this time yesterday, and why." (baseline sub: "Today's top trending games. % changes start tomorrow."), and a link on the right: "Show all 12" (shows 6 by default).

Grid: 3 columns on desktop, 2 on tablet, 1 on mobile, gap 16. **Game card** (radius 16, padding 20):
- **Top row:** 64 px icon (radius 14). Beside it, the name (2 lines max, 17 px, semibold). Under the name, if `earningRank`, a gold/amber pill: coin icon + `#{earningRank} top earning`. Top-right: the muted rank `#{index+1}`.
- **Middle row, left:** `fmt(playing)` big (28 px bold) + "playing" muted. Under it: if `pct`, a green ↗ `+{pct}%` + muted "vs yesterday" (red ↘ for negative). If `pct` is missing: muted "new today".
- **Middle row, right:** sparkline 140x48 from `spark`: a 2 px line, a soft area fill under it, and a dot on the last point. With fewer than 2 points, show a flat dashed line and the dot.
- **Divider**, then the label "WHY IT'S RISING" (11 px, letter-spacing .08em, muted). Then the chips (wrap, gap 8): each chip is a pill with a small icon by `kind`:
  `rank` bar-chart · `week` trend-up · `new` sparkle · `likes` thumbs-up · `earning` coin · `table` dice/chess-piece (pink accent).
  Hide the `earning` chip when the gold badge is already shown, to avoid a duplicate. Max 4 chips, plus a "+n" chip.
- **Hover:** lift 2 px, border to accent. **Click:** opens the card drawer (§3.6). There is no game link yet: the summary has no place id, and the game page URL needs one.

### 3.3 Table games panel ("Next-game watch: table games")
This sits right under Rising fastest, full width, and has a pink accent edge on the left.
- Header stats: `{tableGames.games} games · {fmt(tableGames.playing)} playing · {sharePct}% of charted players`, and `pctVsYesterday` as a green/red delta if present.
- A horizontal list of compact rows (icon 40, name, genre, `fmt(playing)`, likes %, age `{ageDays}d`, chart ranks as tiny pills).
- Footnote (muted): `tableGames.rule`.
- Always visible, even when empty ("No table games on the charts right now").

### 3.4 Two side-by-side panels (stack on mobile)
- **New on the charts:** list rows from `newOnCharts` (icon, name, genre, playing, `{ageDays}d old`, its best rank as a pill like "#15 Up and coming").
- **Top earning risers:** rows from `topEarningRisers` (icon, name, gold `#earningRank`, and in trend mode a green "▲{rankGain}" or "new"; playing).

### 3.5 Genres panel
- Top: a stacked horizontal bar, 100% wide, 14 px tall, rounded, with one segment per `genres.l1` (top 8 + "Other"), width = `sharePct`. Legend below it with the name and `sharePct%`. If `pctVsYesterday` is present, add a tiny ▲/▼ after each legend item.
- Below: a table of `genres.l2` with these columns: Sub-genre · Games · Playing · Share · vs yesterday · New hits (`young`) · Established (`vets`) · Best new game (`youngTop.name`, `fmt(youngTop.playing)`). Highlight rows with `young >= 1 && vets <= 2` with a pink "Opening" tag. These are the niches the notes talk about.
- **Opportunity notes:** a bulleted card titled "Where there's room", with the `opportunityNotes` lines. Use a lightbulb icon. Plain text, no AI sparkle.

### 3.6 Card drawer (optional, phase 2)
Clicking a card opens a side drawer with the full card data, every `ranks`/`rankMoves`, and a bigger playing-history chart. The chart comes from `rbx/studio/market/snap-*` docs read on demand: the latest 14 of them, at most one read per click, using `games[id][0]`. Only build this if it's cheap.

---

## 4. Style (HQ purple/pink, not RoAutomation's grey)

Use the HQ's existing CSS variables if it has them. Otherwise:
- Page bg `#0E0B1A`, panel bg `#161126`, card bg `#1C1530`, border `#2C2346` (1 px), hover border `#B44CFF`.
- Text `#F4F0FF`, muted `#9A8FB8`, small caps label `#7F739E`.
- Accent gradient (titles' pill, active tab, "Opening" tag): `linear-gradient(90deg,#B44CFF,#FF4FA3)`.
- Up/green `#3DDC97`, down/red `#FF5C7A`, gold (top earning) bg `#3A2A0C` text `#FFC94D`.
- Sparkline stroke `#B44CFF`, area fill `rgba(180,76,255,.18)`, last dot `#FF4FA3`.
- Chips: bg `#221A38`, border `#2F2650`, text `#D9D0F5`, radius 999, 13 px, padding 6x12. Table chip: border `#FF4FA3`.
- Numbers use `font-variant-numeric: tabular-nums`. `fmt`: 1049223 becomes "1M", 72000 "72K", 3600 "3.6K", 840 "840".
- Jeff's UI rules: **no white shine lines or glow effects**, no white pill buttons, and no dark bottom "lip" strip on cards. Keep it flat-dark with crisp borders, and use subtle shadows only.
- Motion: cards fade up 150 ms, staggered 30 ms. Nothing loops.

## 5. Empty, loading and error states
- No summary doc: a centered card saying "Market scout hasn't run yet. Any agent run takes the first snapshot."
- Loading: skeleton KPI cards and 6 skeleton game cards.
- Baseline mode (`mode:"baseline"`): KPIs 1-2 show "—" with "trend starts tomorrow", cards show "new today" instead of %, and the status banner is visible.

## 6. Done when
- All sections render from the current `rbx/studio/market/summary` (baseline mode today, 12-12 00:35 UTC).
- Icons load from `iconLocal + icon + '.webp'` (served by the artifact itself).
- It works at 4 layouts (desktop, laptop, tablet, phone) per the HQ rule, with no horizontal scroll.
- No other doc is read on load.
