// Jeff Creates HQ - Market scout snapshot (browser-console JS, READ ONLY on Roblox).
//
// HOW TO RUN (agents: see "Market scout" in .claude/agents/sniped-lead.md)
// 1. Built-in browser, signed-in roblox tab (tab-1 on create.roblox.com):
//    mcp__remote-devices__Claude_Browser__javascript_tool  text = this whole file + "\nJCM.start({at:'<date -u +%Y-%m-%dT%H:%M:%SZ>'})"
// 2. Poll every ~30 s:  ({s:JCM.status, n:JCM.note, r:JCM.result, e:JCM.error})   until s is 'done' (~2 min:
//    games.roblox.com allows only ~10 calls/min, the script waits it out). JCM.result is a short report.
// 3. Write to the HQ database (artifact f4bdfed3-23b2-4d67-b9d6-1e2764ad3c70, mcp__claude-artifacts__db_write):
//    JCM.json('snap')     -> rbx/studio/market/snap-<yyyymmddHH>   op "set" (new doc, no ifVersion)        ~30 KB
//    JCM.json('catalog')  -> rbx/studio/market/games        op "merge" + ifVersion (no ifVersion if it does not exist)
//                            = name/genre/icon of games the summary shows, new or changed only (~0-5 KB);
//                            skip the write when its games:{} is empty; after a successful write call JCM.catalogDone()
//    JCM.json('summary')  -> rbx/studio/market/summary      op "set" + ifVersion  ~15 KB
//    All market docs live under rbx/studio/market/ (the HQ page SDK only reads collection/id pairs; the old
//    rbx/market/* docs were moved 12-12 and deleted).
// 4. Icons (the HQ page blocks external images, so card icons are served from the artifact itself):
//    JCM.json('icons') = every icon hash the summary shows (~30). In the cloud shell:
//      mcp__claude-artifacts__list_files (save its output to a file), then
//      python3 -I tools/market_icons.py --have <list_files output file> --out <dir under /home/claude> <hashes...>
//    It fetches only icons not yet in the artifact (150x150 from tr.rbxcdn.com -> 96 px webp, ~3 KB each) and prints
//    a publish_files list; publish them with mcp__claude-artifacts__publish_files mode "patch" as
//    market/icons/<hash>.webp, then delete the dir. The page uses summary.iconLocal + icon + '.webp'.
//
// DOC SHAPES
//   snap:    {at, v:2, chartNames:{sortId:name}, charts:{sortId:[universeId,...]} (rank = index+1; 6 core charts top 100,
//             other charts top 15), fields:['playing','visits','fav','up','down'],
//             games:{universeId:[...values in fields order]} (games on the 6 core charts), catalog:'rbx/studio/market/games', meta}
//            Names/genre/icon are NOT in the snap (relay size); they are in the summary cards and in the lazy catalog.
//   games:   {iconPre, iconSuf, fields:['name','genre','created','updated','icon'],
//             games:{universeId:[name, 'L1/L2', 'yyyy-mm-dd', 'yyyy-mm-dd', iconHash]}}
//            icon URL = iconPre + iconHash + iconSuf
//   summary: see docs/market-page-spec.md
//
// History for "vs yesterday / last week" lives in this tab's localStorage (jcm:hist, compact: playing + core ranks,
// 15 days), so old snapshots never need to be relayed back. If it was wiped, rebuild from the DB: for the ~24 h and
// ~7 d old snap docs, JCM.seed({at, games:{id:{playing}}, charts}) (convert arrays: playing = games[id][0]).
//
// ENDPOINTS (all GET, credentials:'include'; they are public, the cookie only helps rate limits)
//   apis.roblox.com/explore-api/v1/get-sorts?sessionId=<uuid>&device=computer&country=all[&sortsPageToken=<next>]
//       -> {sorts:[{sortId, sortDisplayName, contentType:'Games', games:[{universeId, name, playerCount,
//          totalUpVotes, totalDownVotes, genreL1, rootPlaceId, isSponsored}]}], nextSortsPageToken}
//          5 pages, ~29 sorts, games inline (<=100 per sort). get-sort-content is not needed.
//   games.roblox.com/v1/games?universeIds=<=50 ids  -> playing, visits, favoritedCount, genre_l1, genre_l2, created, updated
//       (100 ids -> 400; ~10 calls/min then 429)
//   thumbnails.roblox.com/v1/games/icons?universeIds=<=100 ids&size=150x150&format=Webp&returnPolicy=PlaceHolder&isCircular=false
//   games.roblox.com/v1/games/votes?universeIds=..  (works, not needed: votes come with the sorts)

(() => {
  const CORE = ['top-trending', 'up-and-coming', 'top-playing-now', 'top-earning', 'top-rated', 'top-revisited'];
  const CORE_NAMES = {
    'top-trending': 'Trending', 'up-and-coming': 'Up and coming', 'top-playing-now': 'Most played',
    'top-earning': 'Top earning', 'top-rated': 'Top rated', 'top-revisited': 'Top revisited',
  };
  const SKIP = new Set(['filters_v5', 'music-top-100', 'more-when-you-subscribe', 'try-voice-chat', 'learning-and-explore']);
  const MINE = [10778519033, 10776179108]; // [🎯] SNIPED, [🧽] Run a Car Wash (override: JCM.start({at, mine:[...]}))
  // Next-game watch folders (Jeff 12-12): each folder = games on the charts matching `re`, plus pinned universeIds
  // fetched every run even when they are off the charts (e.g. the game a project was inspired by).
  const WATCHES = [
    { id: 'runa', name: '"Run a" management games', note: 'Inspiration for Run a Car Wash (Run a Motel) and the next Run a game',
      re: /\b(run|own|manage)\s+(a|an|my|your)\b/i, pins: [10771805737] },
    { id: 'table', name: 'Table games', note: 'Chess, pool, cards, board games', re: null, table: true, pins: [] },
  ];
  const CORE_TOP = 100;   // games kept per core chart
  const EXTRA_TOP = 15;   // games kept per other chart (Trending in <genre>, Most popular, Fun with friends...)
  const HIST_KEY = 'jcm:hist';
  const MIN_PLAYING = 500;  // ignore tiny games for % jumps (noise)
  // table / board / card games (not card-collecting sims): genre L2 'Board & Card Games' or one of these words
  const TABLE_RE = /\b(chess|checkers|uno|poker|blackjack|dominoes|domino|ludo|monopoly|mahjong|bingo|8 ?ball|billiards|backgammon|connect ?4|tic ?tac ?toe|yahtzee|solitaire|spades|rummy|scrabble|go fish|jenga|air hockey|ping ?pong|table tennis|foosball|card game|board game|tabletop|crazy ?8|old maid|war card)\b/i;
  const ICON_PRE = 'https://tr.rbxcdn.com/', ICON_SUF = '/150/150/Image/Webp/noFilter';
  const iconHash = (u) => (u && u.startsWith(ICON_PRE) && u.endsWith(ICON_SUF) ? u.slice(ICON_PRE.length, -ICON_SUF.length) : u || null);
  const CAT_KEY = 'jcm:cat';
  const ICON_LOCAL = 'market/icons/'; // artifact folder with <hash>.webp copies (see HOW TO RUN step 4)

  const H = 3600e3;
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  // games.roblox.com allows only ~10 calls per minute per user: back off hard on 429
  async function getJson(url, tries = 8) {
    for (let i = 0; i < tries; i++) {
      const r = await fetch(url, { credentials: 'include' });
      if (r.ok) return r.json();
      if (r.status === 429 || r.status >= 500) { JCM.note = `429, waiting ${Math.min(10 * (i + 1), 40)}s`; await sleep(Math.min(10e3 * (i + 1), 40e3)); continue; }
      throw new Error(r.status + ' ' + url);
    }
    throw new Error('retries exhausted ' + url);
  }
  const pct = (a, b) => (b ? Math.round(((a - b) / b) * 1000) / 10 : null);
  const day = (iso) => (iso ? iso.slice(0, 10) : null);
  const keyOf = (at) => 'snap-' + at.replace(/[-:T]/g, '').slice(0, 10);
  const isTable = (g) => /board & card/i.test(g.genre || '') || TABLE_RE.test(g.name || '');

  function loadHist() { try { return JSON.parse(localStorage.getItem(HIST_KEY) || '[]'); } catch { return []; } }
  function saveHist(h) {
    const cut = Date.now() - 15 * 24 * H;
    h = h.filter((s) => Date.parse(s.at) > cut).sort((a, b) => Date.parse(a.at) - Date.parse(b.at));
    localStorage.setItem(HIST_KEY, JSON.stringify(h));
    return h;
  }
  // compact copy for history: playing per game + core chart order
  function compact(snap) {
    const p = {};
    for (const [id, g] of Object.entries(snap.games)) p[id] = g.playing;
    for (const [id, g] of Object.entries({ ...(snap.pinned || {}), ...(snap.mine || {}) })) if (p[id] == null) p[id] = g.playing;
    const r = {};
    for (const s of CORE) if (snap.charts[s]) r[s] = snap.charts[s];
    return { at: snap.at, p, r };
  }

  let snapErrors = null;
  async function snapshot(at, mineIds) {
    snapErrors = null;
    const sid = crypto.randomUUID();
    const base = `https://apis.roblox.com/explore-api/v1/get-sorts?sessionId=${sid}&device=computer&country=all`;
    let tok = null, pages = 0; const sorts = [];
    do {
      const j = await getJson(base + (tok ? `&sortsPageToken=${encodeURIComponent(tok)}` : ''));
      sorts.push(...(j.sorts || [])); tok = j.nextSortsPageToken; pages++;
    } while (tok && pages < 12);

    const charts = {}, names = {}, games = {};
    const extraTop = EXTRA_TOP;
    for (const s of sorts) {
      if (SKIP.has(s.sortId) || s.contentType !== 'Games' || !(s.games || []).length) continue;
      names[s.sortId] = s.sortDisplayName;
      charts[s.sortId] = s.games.map((g) => g.universeId);
      for (const g of s.games) if (!games[g.universeId]) games[g.universeId] = {
        name: g.name, playing: g.playerCount, up: g.totalUpVotes, down: g.totalDownVotes, genre: g.genreL1 || '',
      };
    }
    const trim = (n) => {
      for (const k of Object.keys(charts)) charts[k] = charts[k].slice(0, CORE.includes(k) ? CORE_TOP : n);
    };
    trim(extraTop);
    const keep = () => new Set(Object.values(charts).flat());
    let ids = [...keep()];

    for (let i = 0; i < ids.length; i += 50) {
      let j = {};
      try { j = await getJson(`https://games.roblox.com/v1/games?universeIds=${ids.slice(i, i + 50).join(',')}`); }
      catch (e) { (snapErrors ||= []).push(String(e).slice(0, 80)); }
      JCM.note = `details ${Math.min(i + 50, ids.length)}/${ids.length}`;
      for (const d of j.data || []) {
        const g = games[d.id]; if (!g) continue;
        g.name = d.name; g.playing = d.playing ?? g.playing; g.visits = d.visits; g.fav = d.favoritedCount;
        g.genre = [d.genre_l1, d.genre_l2].filter(Boolean).join('/') || g.genre;
        g.created = day(d.created); g.updated = day(d.updated); g.place = d.rootPlaceId ?? null;
      }
      await sleep(4000);
    }
    for (let i = 0; i < ids.length; i += 100) {
      const j = await getJson(`https://thumbnails.roblox.com/v1/games/icons?universeIds=${ids.slice(i, i + 100).join(',')}&returnPolicy=PlaceHolder&size=150x150&format=Webp&isCircular=false`);
      for (const t of j.data || []) if (games[t.targetId]) games[t.targetId].icon = t.imageUrl || null;
    }

    const build = () => {
      const k = keep(); const gs = {};
      for (const id of k) {
        const g = games[id];
        gs[id] = { name: g.name, playing: g.playing, visits: g.visits ?? null, fav: g.fav ?? null, up: g.up, down: g.down,
          genre: g.genre, created: g.created ?? null, updated: g.updated ?? null, icon: g.icon ?? null, place: g.place ?? null };
      }
      return { at, chartNames: names, charts: { ...charts }, games: gs };
    };
    const snap = build();
    // Jeff's own games (12-12: "rank my games amongst the rest"): fetched even when they are not on any chart
    snap.mine = {};
    const myIds = (mineIds || MINE).map(Number).filter(Boolean);
    const pinIds = WATCHES.flatMap((w) => w.pins || []).map(Number).filter((x) => x && !myIds.includes(x));
    const mids = [...myIds, ...pinIds];
    snap.pinned = {};
    if (mids.length) {
      try {
        const d = await getJson(`https://games.roblox.com/v1/games?universeIds=${mids.join(',')}`);
        const v = await getJson(`https://games.roblox.com/v1/games/votes?universeIds=${mids.join(',')}`).catch(() => ({}));
        const t = await getJson(`https://thumbnails.roblox.com/v1/games/icons?universeIds=${mids.join(',')}&returnPolicy=PlaceHolder&size=150x150&format=Webp&isCircular=false`).catch(() => ({}));
        for (const g of d.data || []) {
          const vv = (v.data || []).find((x) => x.id === g.id) || {}, tt = (t.data || []).find((x) => x.targetId === g.id) || {};
          (myIds.includes(g.id) ? snap.mine : snap.pinned)[g.id] = { name: g.name, playing: g.playing || 0, visits: g.visits ?? null, fav: g.favoritedCount ?? null,
            up: vv.upVotes ?? 0, down: vv.downVotes ?? 0, genre: [g.genre_l1, g.genre_l2].filter(Boolean).join('/'),
            created: day(g.created), updated: day(g.updated), icon: tt.imageUrl || null, place: g.rootPlaceId ?? null };
        }
      } catch (e) { (snapErrors ||= []).push('mine: ' + String(e).slice(0, 60)); }
    }
    snap.meta = { pages, sorts: Object.keys(charts).length, games: Object.keys(snap.games).length,
      chartFormat: 'charts[sortId] = universeIds in rank order (rank = index + 1)', coreTop: CORE_TOP, extraTop,
      missingDetails: Object.values(snap.games).filter((g) => g.visits == null).length, errors: snapErrors };
    return snap;
  }

  // closest history entry to (now - targetH), within tolH
  // ---- DB forms (kept small: everything written goes through an agent's tool call)
  // rbx/studio/market/snap-<yyyymmddHH>: time-varying numbers only (names/genre/icon: summary cards + lazy catalog)
  // Only games on the 6 core charts get rows in the DB docs (the other charts keep their id lists); the in-browser
  // summary still uses every game. Keeps snap ~30 KB.
  const SNAP_FIELDS = ['playing', 'visits', 'fav', 'up', 'down'];
  const CAT_FIELDS = ['name', 'genre', 'created', 'updated', 'icon'];
  const coreGames = (snap) => { const c = new Set(CORE.flatMap((k) => snap.charts[k] || []).map(String));
    return Object.entries(snap.games).filter(([id]) => c.has(id)); };
  function dbSnap(snap) {
    const games = {};
    for (const [id, g] of coreGames(snap)) games[id] = SNAP_FIELDS.map((f) => g[f] ?? null);
    return { at: snap.at, v: 2, chartNames: snap.chartNames, charts: snap.charts, fields: SNAP_FIELDS, games,
      catalog: 'rbx/studio/market/games', meta: snap.meta };
  }
  const catRow = (g) => [g.name, g.genre, g.created, g.updated, iconHash(g.icon)];
  // rbx/studio/market/games: {iconPre, iconSuf, iconLocal, fields, games:{id:[name, genre, created, updated, iconHash]}}; op "merge".
  // Lazy on purpose (a full catalog is ~60 KB to relay): it holds every game the summary has ever shown
  // (risingFastest, newOnCharts, topEarningRisers, tableGames), new or changed ones only.
  // full=true: every core-chart game (~60 KB, op "set") - only if a page really needs names for all of them.
  const summaryIds = (sum) => new Set([...sum.risingFastest, ...sum.newOnCharts, ...sum.topEarningRisers,
    ...sum.genres.tableGames.list, ...(sum.mine || []), ...(sum.watches || []).flatMap((w) => w.list)].map((c) => String(c.universeId)).concat(Object.keys(sum.lib || {})));
  function catalogDelta(snap, full, sum) {
    let known = {}; try { known = JSON.parse(localStorage.getItem(CAT_KEY) || '{}'); } catch {}
    const games = {};
    const want = full ? null : summaryIds(sum);
    for (const [id, g] of Object.entries(snap.games)) {
      if (want ? !want.has(id) : !coreGames(snap).some(([c]) => c === id)) continue;
      const row = catRow(g);
      if (full || known[id] !== JSON.stringify(row)) games[id] = row;
    }
    return { iconPre: ICON_PRE, iconSuf: ICON_SUF, iconLocal: ICON_LOCAL, fields: CAT_FIELDS, games };
  }
  function catalogDone(snap, written) {
    let known = {}; try { known = JSON.parse(localStorage.getItem(CAT_KEY) || '{}'); } catch {}
    for (const id of Object.keys(written.games)) known[id] = JSON.stringify(catRow(snap.games[id]));
    localStorage.setItem(CAT_KEY, JSON.stringify(known));
    return Object.keys(known).length;
  }

  // Summary as written to the DB: icons as hashes (summary.iconPre + icon + summary.iconSuf), and keys whose value is
  // null, false, {} or [] are dropped (the page treats a missing key as null / false / empty).
  function slim(summary) {
    const strip = (v, k) => {
      if (k === 'icon' && typeof v === 'string') return iconHash(v);
      if (Array.isArray(v)) return v.map((x) => strip(x));
      if (v && typeof v === 'object') {
        const o = {};
        for (const [kk, vv] of Object.entries(v)) {
          const x = strip(vv, kk);
          if (x === null || x === undefined || x === false) continue;
          if (typeof x === 'object' && !Array.isArray(x) && !Object.keys(x).length) continue;
          if (Array.isArray(x) && !x.length && kk !== 'risingFastest') continue;
          o[kk] = x;
        }
        return o;
      }
      return v;
    };
    const g = summary.genres;
    const out = strip({ ...summary, iconPre: ICON_PRE, iconSuf: ICON_SUF, iconLocal: ICON_LOCAL,
      genres: { ...g, l1: g.l1.map(({ youngTop, ...e }) => e), l2: g.l2.slice(0, 12) } });
    for (const e of [...out.genres.l1, ...out.genres.l2]) if (e.top) e.top = e.top.map(({ name, playing }) => ({ name, playing }));
    for (const r of Object.values(out.lib || {})) r[1] = r[1] ? iconHash(r[1]) : null;
    return out;
  }

  function closest(hist, now, targetH, tolH) {
    let best = null, bd = Infinity;
    for (const s of hist) {
      const d = Math.abs(now - Date.parse(s.at) - targetH * H);
      if (d <= tolH * H && d < bd) { best = s; bd = d; }
    }
    return best;
  }
  const rankIn = (charts, sort, id) => { const i = (charts[sort] || []).indexOf(Number(id)); return i < 0 ? null : i + 1; };
  const onCore = (r, id) => CORE.some((s) => (r[s] || []).includes(Number(id)));
  const fmt = (n) => (n >= 1e6 ? (n / 1e6).toFixed(1).replace(/\.0$/, '') + 'M' : n >= 1e3 ? (n / 1e3).toFixed(1).replace(/\.0$/, '') + 'K' : String(n));

  function summarize(snap, hist) {
    const now = Date.parse(snap.at);
    const older = hist.filter((s) => s.at !== snap.at);
    const d1 = closest(older, now, 24, 6);
    const d7 = closest(older, now, 168, 30);
    const week = older.filter((s) => now - Date.parse(s.at) <= 8.5 * 24 * H);
    const oldest7 = d7 || week[0] || null; // fallback base for "new on charts"
    const G = snap.games;
    const likes = (g) => (g.up + g.down ? Math.round((g.up / (g.up + g.down)) * 100) : null);
    const ageDays = (g) => (g.created ? Math.floor((now - Date.parse(g.created)) / (24 * H)) : null);
    const coreIds = new Set(CORE.flatMap((s) => snap.charts[s] || []));
    const allIds = Object.keys(G);
    const baseline = !d1;

    const card = (id) => {
      const g = G[id];
      const c = {
        universeId: Number(id), name: g.name, icon: g.icon, genre: g.genre, playing: g.playing,
        prevPlaying: d1 ? d1.p[id] ?? null : null, pct: null, pct7d: null,
        likesPct: likes(g), ageDays: ageDays(g),
        earningRank: rankIn(snap.charts, 'top-earning', id),
        ranks: Object.fromEntries(CORE.map((s) => [s, rankIn(snap.charts, s, id)]).filter((x) => x[1])),
        rankMoves: {}, newOnCharts: false, isTable: isTable(g),
        spark: [...week.filter((s) => s.p[id] != null).map((s) => s.p[id]), g.playing].slice(-14),
        why: [],
      };
      if (d1 && c.prevPlaying) c.pct = pct(g.playing, c.prevPlaying);
      if (d7 && d7.p[id]) c.pct7d = pct(g.playing, d7.p[id]);
      if (d1) for (const s of CORE) {
        const a = rankIn(snap.charts, s, id), b = rankIn(d1.r, s, id);
        if (a && b && b - a > 0) c.rankMoves[s] = b - a;
        else if (a && !b) c.rankMoves[s] = 'new';
      }
      if (oldest7 && coreIds.has(Number(id)) && !onCore(oldest7.r, id)) c.newOnCharts = true;
      // why chips, strongest first
      const moves = Object.entries(c.rankMoves).filter(([, v]) => v !== 'new').sort((a, b) => b[1] - a[1]);
      for (const [s, v] of moves.slice(0, 2)) c.why.push({ kind: 'rank', text: `Up ${v} on ${CORE_NAMES[s]}` });
      if (c.pct7d != null && c.pct7d > 10) c.why.push({ kind: 'week', text: `+${Math.round(c.pct7d)}% on last week` });
      if (c.newOnCharts) c.why.push({ kind: 'new', text: 'New on the charts' });
      if (baseline) {
        for (const s of ['top-trending', 'up-and-coming']) if (c.ranks[s]) c.why.push({ kind: 'rank', text: `#${c.ranks[s]} on ${CORE_NAMES[s]}` });
        if (c.ageDays != null && c.ageDays <= 30) c.why.push({ kind: 'new', text: `New game (${c.ageDays}d old)` });
      }
      if (c.likesPct != null && c.likesPct >= 85) c.why.push({ kind: 'likes', text: `${c.likesPct}% likes` });
      if (c.earningRank) c.why.push({ kind: 'earning', text: `#${c.earningRank} top earning` });
      if (c.isTable) c.why.push({ kind: 'table', text: 'Table game' });
      return c;
    };

    // ---- rising fastest
    let rising;
    if (!baseline) {
      rising = allIds.filter((id) => d1.p[id] && G[id].playing >= MIN_PLAYING && G[id].playing > d1.p[id])
        .map(card).sort((a, b) => b.pct - a.pct).slice(0, 12);
    } else {
      // first run: Top Trending order, young games first among equals; % fields stay null
      rising = (snap.charts['top-trending'] || []).slice(0, 12).map(String).map(card);
    }

    // ---- KPIs
    const risingCount = d1 ? allIds.filter((id) => d1.p[id] && G[id].playing > d1.p[id]).length : null;
    const jumps = d1 ? allIds.filter((id) => d1.p[id] >= MIN_PLAYING / 2 && G[id].playing >= MIN_PLAYING)
      .map((id) => ({ id, p: pct(G[id].playing, d1.p[id]) })).sort((a, b) => b.p - a.p) : [];
    const newIds = oldest7 ? [...coreIds].filter((id) => !onCore(oldest7.r, id)) : null;
    const kpis = {
      risingSinceYesterday: risingCount,
      biggestJump: jumps[0] ? { pct: jumps[0].p, universeId: Number(jumps[0].id), name: G[jumps[0].id].name } : null,
      newOnCharts7d: newIds ? newIds.length : null,
      gamesOnCharts: coreIds.size, chartsCount: CORE.length,
      gamesTracked: allIds.length, chartsTracked: Object.keys(snap.charts).length,
      totalPlayingTracked: allIds.reduce((a, id) => a + (G[id].playing || 0), 0),
    };

    // ---- new on charts (7 d), or on day 1: games under 14 days old already on a core chart
    const newOnCharts = (newIds
      ? newIds.map(String)
      : [...coreIds].map(String).filter((id) => (ageDays(G[id]) ?? 999) <= 14))
      .map(card).sort((a, b) => b.playing - a.playing).slice(0, 8)
      .map(({ spark, ...c }) => c);

    // ---- top earning risers: best rank gain on Top earning, day 1: youngest top earners
    const te = (snap.charts['top-earning'] || []).map(String);
    let topEarningRisers;
    if (d1) {
      topEarningRisers = te.map((id) => ({ id, a: rankIn(snap.charts, 'top-earning', id), b: rankIn(d1.r, 'top-earning', id) }))
        .map((x) => ({ ...x, gain: x.b ? x.b - x.a : 100 - x.a + 1 }))
        .filter((x) => x.gain > 0).sort((a, b) => b.gain - a.gain).slice(0, 8)
        .map((x) => ({ ...card(x.id), rankGain: x.gain, wasRank: x.b }));
    } else {
      topEarningRisers = te.filter((id) => (ageDays(G[id]) ?? 999) <= 60).slice(0, 8).map(card);
    }
    topEarningRisers = topEarningRisers.map(({ spark, ...c }) => c);

    // ---- genres
    const total = kpis.totalPlayingTracked || 1;
    const agg = (keyFn) => {
      const m = {};
      for (const id of allIds) {
        const g = G[id]; const k = keyFn(g); if (!k) continue;
        const e = (m[k] ||= { genre: k, games: 0, playing: 0, prev: 0, prevPlaying: 0, onCore: 0, strong: 0, top: [],
          young: 0, youngPlaying: 0, vets: 0, youngTop: null });
        e.games++; e.playing += g.playing || 0;
        const age = ageDays(g) ?? 9999;
        if (age <= 60 && g.playing >= 3000) { e.young++; e.youngPlaying += g.playing; if (!e.youngTop || g.playing > e.youngTop.playing) e.youngTop = { name: g.name, playing: g.playing, ageDays: age }; }
        if (age > 180 && g.playing >= 10000) e.vets++;
        if (coreIds.has(Number(id))) e.onCore++;
        if ((g.playing || 0) >= 10000) e.strong++;
        if (d1 && d1.p[id]) { e.prev++; e.prevPlaying += d1.p[id]; e._now = (e._now || 0) + g.playing; }
        e.top.push([g.playing, g.name, Number(id)]);
      }
      return Object.values(m).map((e) => ({
        genre: e.genre, games: e.games, onCoreCharts: e.onCore, strongGames: e.strong, playing: e.playing,
        sharePct: Math.round((e.playing / total) * 1000) / 10,
        pctVsYesterday: e.prev ? pct(e._now, e.prevPlaying) : null,
        avgPlaying: Math.round(e.playing / e.games),
        young: e.young, youngPlaying: e.youngPlaying, vets: e.vets, youngTop: e.youngTop,
        top: e.top.sort((a, b) => b[0] - a[0]).slice(0, 1).map(([p, n, id]) => ({ name: n, playing: p, universeId: id })),
      })).sort((a, b) => b.playing - a.playing);
    };
    const l1 = agg((g) => (g.genre || '').split('/')[0] || 'Unlabeled');
    const l2 = agg((g) => g.genre || 'Unlabeled');
    const tableIds = allIds.filter((id) => isTable(G[id]));
    const tablePlaying = tableIds.reduce((a, id) => a + G[id].playing, 0);
    const tablePrev = d1 ? tableIds.filter((id) => d1.p[id]).reduce((a, id) => a + d1.p[id], 0) : 0;
    const tableNow = d1 ? tableIds.filter((id) => d1.p[id]).reduce((a, id) => a + G[id].playing, 0) : 0;
    const tableGames = {
      games: tableIds.length, playing: tablePlaying, sharePct: Math.round((tablePlaying / total) * 1000) / 10,
      pctVsYesterday: d1 && tablePrev ? pct(tableNow, tablePrev) : null,
      list: tableIds.map((id) => card(id)).sort((a, b) => b.playing - a.playing).slice(0, 8)
        .map(({ spark, why, ...c }) => c),
      rule: "genre 'Strategy/Board & Card Games' or a table/board/card word in the name",
    };

    // ---- next-game watch folders
    const watches = WATCHES.map((w) => {
      const ids = allIds.filter((id) => (w.table ? isTable(G[id]) : w.re && w.re.test(G[id].name || '')));
      const pins = (w.pins || []).map(String).filter((id) => !ids.includes(id));
      const now = ids.reduce((a, id) => a + (G[id].playing || 0), 0);
      const list = ids.map((id) => card(id))
        .concat(pins.filter((id) => (snap.pinned || {})[id]).map((id) => {
          const g = snap.pinned[id], sp = [...week.filter((s) => s.p[id] != null).map((s) => s.p[id]), g.playing].slice(-7);
          return { universeId: Number(id), name: g.name, icon: g.icon, genre: g.genre, playing: g.playing, likesPct: likes(g),
            ageDays: ageDays(g), pct: d1 && d1.p[id] ? pct(g.playing, d1.p[id]) : null, spark: sp, pinned: true, offCharts: true,
            visits: g.visits ?? null };
        }))
        .sort((a, b) => b.playing - a.playing).slice(0, 12).map(({ why, ...c }) => c);
      const pv = d1 ? ids.filter((id) => d1.p[id]) : [];
      return { id: w.id, name: w.name, note: w.note, games: ids.length, playing: now, sharePct: Math.round((now / total) * 1000) / 10,
        pctVsYesterday: pv.length ? pct(pv.reduce((a, id) => a + G[id].playing, 0), pv.reduce((a, id) => a + d1.p[id], 0)) : null, list };
    });

    // ---- opportunity notes: rising demand, few strong games
    // opportunity = sub-genres where NEW games (<= 60 d) are winning players and few established hits (> 180 d, 10K+) block the way
    const notes = [];
    const l2c = l2.filter((e) => e.genre.includes('/') && e.genre.split('/')[1]);
    const opp = l2c.filter((e) => e.young >= 1 && e.vets <= 2).sort((a, b) => b.youngPlaying - a.youngPlaying).slice(0, 3);
    for (const e of opp) notes.push(`${e.genre}: ${e.young} new game${e.young > 1 ? 's' : ''} (<60d) pulling ${fmt(e.youngPlaying)} playing, ${e.vets ? `only ${e.vets} established hit${e.vets === 1 ? '' : 's'}` : 'no established hits'}` +
      (e.pctVsYesterday != null ? `, ${e.pctVsYesterday >= 0 ? '+' : ''}${e.pctVsYesterday}% vs yesterday` : '') + ` (best new: ${e.youngTop.name} ${fmt(e.youngTop.playing)}, ${e.youngTop.ageDays}d old).`);
    const hot = l2c.filter((e) => e.pctVsYesterday != null && e.games >= 3).sort((a, b) => b.pctVsYesterday - a.pctVsYesterday)[0];
    if (hot) notes.push(`Fastest-growing sub-genre: ${hot.genre} ${hot.pctVsYesterday >= 0 ? '+' : ''}${hot.pctVsYesterday}% vs yesterday across ${hot.games} games.`);
    const tl = tableGames.list;
    notes.push(`Table games: ${tableGames.games} on the charts, ${fmt(tablePlaying)} playing (${tableGames.sharePct}% share)` +
      (tl[0] ? `; biggest: ${tl.slice(0, 3).map((c) => `${c.name} ${fmt(c.playing)}`).join(', ')}` : '') +
      (tableGames.pctVsYesterday != null ? `; ${tableGames.pctVsYesterday >= 0 ? '+' : ''}${tableGames.pctVsYesterday}% vs yesterday.` : '.'));

    // ---- The charts (Jeff 12-12: RoAutomation-style tabs) + a searchable library of every game shown
    // charts[sort] = [[universeId, move]] top CHART_TOP; move = ranks gained since yesterday (+/-), 'n' = new, 0 = same/unknown
    // lib[id] = [name, icon, genre, playing, pctVsYesterday, likesPct, earningRank, ageDays, spark(7), placeId, visits]
    const CHART_TOP = 50, libIds = new Set();
    const chartsOut = {};
    for (const s of CORE) {
      chartsOut[s] = (snap.charts[s] || []).slice(0, CHART_TOP).map((id) => {
        libIds.add(String(id));
        const a = rankIn(snap.charts, s, id), b = d1 ? rankIn(d1.r, s, id) : null;
        return [Number(id), d1 ? (b ? b - a : 'n') : 0];
      });
    }
    // young breakouts: games <= 45 days old already pulling a crowd, not already in Rising fastest
    const risingIds = new Set(rising.map((c) => String(c.universeId)));
    const youngBreakouts = allIds.filter((id) => (ageDays(G[id]) ?? 999) <= 45 && G[id].playing >= 500 && !risingIds.has(id))
      .sort((a, b) => (G[b].playing || 0) - (G[a].playing || 0)).slice(0, 6).map(String);
    for (const id of youngBreakouts) libIds.add(id);
    for (const c of [...rising, ...newOnCharts, ...topEarningRisers, ...tableGames.list]) libIds.add(String(c.universeId));
    const lib = {};
    for (const id of libIds) {
      const g = G[id]; if (!g) continue;
      const sp = [...week.filter((s) => s.p[id] != null).map((s) => s.p[id]), g.playing].slice(-7);
      lib[id] = [g.name, g.icon, g.genre, g.playing, d1 && d1.p[id] ? pct(g.playing, d1.p[id]) : null, likes(g),
        rankIn(snap.charts, 'top-earning', id), ageDays(g), sp, g.place ?? null, g.visits ?? null];
    }

    // ---- Jeff's games vs the market
    const charted = [...coreIds].map(String).filter((id) => G[id]).map((id) => G[id].playing || 0).sort((a, b) => b - a);
    const mp = (snap.charts['top-playing-now'] || []).map((id) => (G[id] || {}).playing || 0);
    const mine = Object.entries(snap.mine || {}).map(([id, g0]) => {
      const g = G[id] ? { ...g0, ...G[id], up: g0.up || G[id].up, down: g0.down || G[id].down } : g0;
      const pl = g.playing || 0, l1 = (g.genre || '').split('/')[0];
      const same = allIds.filter((x) => (G[x].genre || '') === g.genre).map((x) => G[x].playing || 0).sort((a, b) => b - a);
      const sameL1 = allIds.filter((x) => (G[x].genre || '').split('/')[0] === l1).map((x) => G[x].playing || 0);
      const sp = [...week.filter((s) => s.p[id] != null).map((s) => s.p[id]), pl].slice(-7);
      return {
        universeId: Number(id), name: g.name, icon: g.icon, genre: g.genre, playing: pl, visits: g.visits ?? null,
        likesPct: likes(g), ageDays: ageDays(g), placeId: g.place ?? null, spark: sp,
        pct: d1 && d1.p[id] ? pct(pl, d1.p[id]) : null,
        ranks: Object.fromEntries(CORE.map((s) => [s, rankIn(snap.charts, s, id)]).filter((x) => x[1])),
        // where it would sit on Most played if Roblox ranked purely by players right now
        mostPlayedSpot: mp.filter((x) => x > pl).length + 1,
        beatsPct: charted.length ? Math.round((charted.filter((x) => x < pl).length / charted.length) * 100) : null,
        chartedGames: charted.length, mostPlayedLen: mp.length, toTop100: mp.length >= 100 ? Math.max(0, mp[99] - pl + 1) : null,
        genreRank: same.length ? same.filter((x) => x > pl).length + 1 : null, genreGames: same.length,
        genreAvg: sameL1.length ? Math.round(sameL1.reduce((a, b) => a + b, 0) / sameL1.length) : null, genreL1: l1,
      };
    }).sort((a, b) => b.playing - a.playing);

    return {
      mine, watches,
      charts: chartsOut, lib, libFields: ['name', 'icon', 'genre', 'playing', 'pct', 'likesPct', 'earningRank', 'ageDays', 'spark', 'placeId', 'visits'],
      youngBreakouts,
      at: snap.at, snapKey: keyOf(snap.at),
      compare: { yesterday: d1 ? d1.at : null, lastWeek: d7 ? d7.at : null, snapshotsInHistory: hist.length },
      mode: baseline ? 'baseline' : 'trend',
      status: baseline ? 'First snapshot: trend starts tomorrow. Vs-yesterday fields are null; Rising fastest shows Top Trending order for now.' : null,
      kpis, risingFastest: rising, newOnCharts, topEarningRisers,
      genres: { l1, l2: l2.slice(0, 20), tableGames }, opportunityNotes: notes.slice(0, 5),
      chartNames: CORE_NAMES,
    };
  }

  window.JCM = {
    last: null,
    async run(opts = {}) {
      const at = opts.at || new Date().toISOString().slice(0, 19) + 'Z';
      return this.finish(await snapshot(at, opts.mine));
    },
    // post-fetch part of run(): history, summary and the DB bodies (also re-usable on JCM.last.snap)
    finish(snap) {
      const at = snap.at;
      let hist = loadHist().filter((s) => s.at !== at);
      hist.push(compact(snap));
      hist = saveHist(hist);
      const summary = summarize(snap, hist);
      this.last = { snap, summary };
      this.db = { snap: dbSnap(snap), catalog: catalogDelta(snap, false, summary), catalogFull: catalogDelta(snap, true), summary: slim(summary) };
      // icon hashes the summary shows; the agent uploads the missing ones into the artifact (step 4)
      this.db.icons = [...summaryIds(summary)].map((id) => { const g = snap.games[id] || (snap.mine || {})[id] || (snap.pinned || {})[id]; return iconHash(g && g.icon); }).filter(Boolean)
        .filter((h, i, a) => a.indexOf(h) === i).sort();
      const len = (k) => JSON.stringify(this.db[k]).length;
      return { key: keyOf(at), at, snapBytes: len('snap'), catalogDeltaGames: Object.keys(this.db.catalog.games).length,
        catalogBytes: len('catalog'), summaryBytes: len('summary'), games: snap.meta.games, sorts: snap.meta.sorts,
        icons: this.db.icons.length, mode: summary.mode, kpis: summary.kpis, hist: hist.map((h) => h.at) };
    },
    note: '', status: 'idle', result: null, error: null,
    // background run (takes ~2 min because of the games.roblox.com rate limit): JCM.start({at}); then poll JCM.status / JCM.note / JCM.result
    start(opts) { this.status = 'running'; this.error = null; this.result = null;
      this.run(opts).then((r) => { this.result = r; this.status = 'done'; }, (e) => { this.error = String(e); this.status = 'error'; });
      return 'started'; },
    // which: 'snap' | 'catalog' (delta, op merge) | 'catalogFull' (op set) | 'summary' | 'icons' (hash list)
    json(which) { return which === 'icons' ? this.db.icons.join(' ') : JSON.stringify(this.db[which]); },
    // call after the catalog write succeeded, so the next delta only holds new/changed games
    catalogDone() { return catalogDone(this.last.snap, this.db.catalog); },
    seed(snap) { const h = loadHist().filter((s) => s.at !== snap.at); h.push(compact(snap)); return saveHist(h).map((s) => s.at); },
    summarize, snapshot,
  };
  return 'JCM ready: await JCM.run({at})';
})();
