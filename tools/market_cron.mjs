// Market scout without Claude: runs tools/market_snapshot.js in Node and writes the HQ market docs as JSON files.
// Usage: node tools/market_cron.mjs [outDir=data/market]
// Output (all public Roblox chart data):
//   <out>/summary.json            the HQ Market page doc (same shape as rbx/studio/market/summary)
//   <out>/games.json              catalog (name/genre/created/updated/icon per game), merged over runs
//   <out>/snaps/<yyyymmddHH>.json raw snapshot (kept 30 days)
//   <out>/hist.json               compact history the trend math needs (was the browser tab's localStorage)
// Runs on GitHub Actions every 3 h (.github/workflows/market.yml). No AI, no keys.
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.resolve(process.argv[2] || path.join(here, '..', 'data', 'market'));
fs.mkdirSync(path.join(out, 'snaps'), { recursive: true });

// localStorage shim backed by files in <out> (jcm:hist -> hist.json, jcm:cat -> catkeys.json)
const fileFor = { 'jcm:hist': 'hist.json', 'jcm:cat': 'catkeys.json' };
const localStorage = {
  getItem(k) { const f = path.join(out, fileFor[k] || (k.replace(/\W/g, '_') + '.json')); return fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : null; },
  setItem(k, v) { fs.writeFileSync(path.join(out, fileFor[k] || (k.replace(/\W/g, '_') + '.json')), v); },
  removeItem(k) { const f = path.join(out, fileFor[k] || ''); if (fs.existsSync(f)) fs.unlinkSync(f); },
};

const ctx = { localStorage, fetch: (u, o) => fetch(u, { ...(o || {}), credentials: undefined, headers: { 'user-agent': 'jchq-market/1.0', accept: 'application/json' } }), crypto: globalThis.crypto, console, setTimeout, clearTimeout, URL, Promise, Date, JSON, Math, Set, Map, Object, Array, String, Number, encodeURIComponent, isNaN, parseInt, parseFloat };
ctx.globalThis = ctx; ctx.window = ctx;
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(path.join(here, 'market_snapshot.js'), 'utf8'), ctx, { filename: 'market_snapshot.js' });
const JCM = ctx.window.JCM;

const at = new Date().toISOString().slice(0, 19) + 'Z';
const t0 = Date.now();
const r = await JCM.run({ at });
const key = r.key;
fs.writeFileSync(path.join(out, 'snaps', key + '.json'), JCM.json('snap'));
fs.writeFileSync(path.join(out, 'summary.json'), JCM.json('summary'));
// catalog: merge the delta into games.json
const catFile = path.join(out, 'games.json');
const cat = fs.existsSync(catFile) ? JSON.parse(fs.readFileSync(catFile, 'utf8')) : null;
const delta = JSON.parse(JCM.json('catalogFull'));
if (cat && cat.games) Object.assign(cat.games, delta.games);
fs.writeFileSync(catFile, JSON.stringify(cat && cat.games ? cat : delta));
JCM.catalogDone();
// keep 30 days of raw snaps
const keep = Date.now() - 30 * 864e5;
for (const f of fs.readdirSync(path.join(out, 'snaps'))) {
  const m = f.match(/(\d{4})(\d{2})(\d{2})(\d{2})\.json$/); if (!m) continue;
  if (Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4]) < keep) fs.unlinkSync(path.join(out, 'snaps', f));
}
fs.writeFileSync(path.join(out, 'last-run.json'), JSON.stringify({ at, key, ms: Date.now() - t0, games: r.games, sorts: r.sorts, mode: r.mode, icons: JCM.json('icons').split(' ').filter(Boolean) }, null, 1));
console.log(JSON.stringify({ key, games: r.games, sorts: r.sorts, mode: r.mode, secs: Math.round((Date.now() - t0) / 1000) }));
