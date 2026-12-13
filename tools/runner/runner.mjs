// Jeff Creates HQ - agent runner (runs on Jeff's PC). Pick any model per agent.
//
// What it does, every POLL_SEC:
//   1. Reads queued tasks from the HQ database (Supabase table docs, collection rbx/studio/tasks, state "queued").
//   2. Picks the model for the task's agent from models.json ("claude-code" by default).
//   3. Builds the prompt: the brain index + the agent's role file + the task.
//   4. Runs it:
//        claude-code  -> the Claude Code CLI on this PC (full hands: Roblox Studio MCP, Blender, files), like RoAutomation.
//        openai / gemini / xai / openrouter / anthropic -> that provider's API with your key. These get the same brain
//                        and role but no hands yet: they answer with a plan, code or copy for you to approve.
//   5. Writes the result back to the task (state "review") so it shows in the HQ for approval.
//
// Start:  node tools/runner/runner.mjs           (env in tools/runner/.env, see .env.example)
// One task by hand: node tools/runner/runner.mjs --once
import fs from 'node:fs';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const repo = path.resolve(here, '..', '..');
// tiny .env loader
for (const f of [path.join(here, '.env')]) if (fs.existsSync(f)) for (const l of fs.readFileSync(f, 'utf8').split(/\r?\n/)) {
  const m = l.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/); if (m && !process.env[m[1]]) process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
}
const E = process.env;
const POLL_SEC = +(E.POLL_SEC || 30);
const BRAIN = path.resolve(repo, E.BRAIN_DIR || '../jchq-brain');
const MODELS = JSON.parse(fs.readFileSync(path.join(here, fs.existsSync(path.join(here, 'models.json')) ? 'models.json' : 'models.example.json'), 'utf8'));

/* ---------- database (Supabase REST, service key: runs only on Jeff's PC) ---------- */
const DB = E.SUPABASE_URL && E.SUPABASE_SERVICE_KEY ? {
  async q(query) {
    const r = await fetch(`${E.SUPABASE_URL}/rest/v1/docs?${query}`, { headers: { apikey: E.SUPABASE_SERVICE_KEY, authorization: `Bearer ${E.SUPABASE_SERVICE_KEY}` } });
    if (!r.ok) throw new Error('db ' + r.status + ' ' + await r.text()); return r.json();
  },
  async put(p, data) {
    const i = p.lastIndexOf('/');
    const r = await fetch(`${E.SUPABASE_URL}/rest/v1/docs`, {
      method: 'POST', headers: { apikey: E.SUPABASE_SERVICE_KEY, authorization: `Bearer ${E.SUPABASE_SERVICE_KEY}`, 'content-type': 'application/json', prefer: 'resolution=merge-duplicates' },
      body: JSON.stringify({ path: p, coll: p.slice(0, i), id: p.slice(i + 1), data, updated_at: new Date().toISOString() }),
    });
    if (!r.ok) throw new Error('db put ' + r.status + ' ' + await r.text());
  },
} : null;

/* ---------- prompt ---------- */
const read = (f) => (fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : '');
function roleFile(agent) {
  for (const f of [path.join(BRAIN, 'agents', agent + '.md'), path.join(repo, '.claude', 'agents', agent + '.md')]) if (fs.existsSync(f)) return read(f);
  return '';
}
function brainIndex() { return read(path.join(BRAIN, 'INDEX.md')) || '(brain not found: set BRAIN_DIR)'; }
function buildPrompt(task) {
  return [
    '# Brain index (read the files it points to when they matter)', brainIndex(),
    '# Your role', roleFile(task.agent || 'sniped-lead') || '(no role file)',
    '# Task', `${task.title || ''}\n\n${task.body || task.text || ''}`.trim(),
    '# Output', 'Do the task. End with a short summary for Jeff: what you did, what needs his approval, what is next.',
  ].join('\n\n');
}

/* ---------- models ---------- */
function modelFor(agent) { return MODELS.agents?.[agent] || MODELS.default || 'claude-code'; }
async function chat(provider, model, prompt) {
  const sys = 'You are an agent in Jeff Creates HQ (Roblox games studio). Follow the brain rules exactly.';
  if (provider === 'anthropic') {
    const r = await fetch('https://api.anthropic.com/v1/messages', { method: 'POST', headers: { 'x-api-key': E.ANTHROPIC_API_KEY, 'anthropic-version': '2023-06-01', 'content-type': 'application/json' },
      body: JSON.stringify({ model, max_tokens: 8000, system: sys, messages: [{ role: 'user', content: prompt }] }) });
    const j = await r.json(); if (!r.ok) throw new Error(JSON.stringify(j)); return j.content.map((c) => c.text || '').join('');
  }
  if (provider === 'gemini') {
    const r = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${E.GEMINI_API_KEY}`, { method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ systemInstruction: { parts: [{ text: sys }] }, contents: [{ role: 'user', parts: [{ text: prompt }] }] }) });
    const j = await r.json(); if (!r.ok) throw new Error(JSON.stringify(j)); return (j.candidates?.[0]?.content?.parts || []).map((p) => p.text || '').join('');
  }
  // OpenAI-compatible: openai, xai (Grok), openrouter (any model)
  const base = { openai: 'https://api.openai.com/v1', xai: 'https://api.x.ai/v1', openrouter: 'https://openrouter.ai/api/v1' }[provider];
  const key = { openai: E.OPENAI_API_KEY, xai: E.XAI_API_KEY, openrouter: E.OPENROUTER_API_KEY }[provider];
  if (!base) throw new Error('unknown provider ' + provider);
  const r = await fetch(base + '/chat/completions', { method: 'POST', headers: { authorization: 'Bearer ' + key, 'content-type': 'application/json' },
    body: JSON.stringify({ model, messages: [{ role: 'system', content: sys }, { role: 'user', content: prompt }] }) });
  const j = await r.json(); if (!r.ok) throw new Error(JSON.stringify(j)); return j.choices?.[0]?.message?.content || '';
}
function claudeCode(prompt, agent) {
  return new Promise((res, rej) => {
    const args = ['-p', '--output-format', 'text']; // prompt goes in on stdin (safe for long text on Windows)
    if (E.CLAUDE_MODEL) args.push('--model', E.CLAUDE_MODEL);
    const p = spawn(E.CLAUDE_BIN || 'claude', args, { cwd: E.WORK_DIR || repo, shell: process.platform === 'win32', stdio: ['pipe', 'pipe', 'pipe'] });
    p.stdin.end(prompt);
    let out = '', err = '';
    p.stdout.on('data', (d) => (out += d)); p.stderr.on('data', (d) => (err += d));
    p.on('close', (c) => (c === 0 ? res(out) : rej(new Error(err || 'claude exited ' + c))));
  });
}
async function runTask(task) {
  const m = modelFor(task.agent);
  const prompt = buildPrompt(task);
  if (m === 'claude-code') return { model: m, text: await claudeCode(prompt, task.agent) };
  const [provider, ...rest] = m.split(':');
  return { model: m, text: await chat(provider, rest.join(':'), prompt) };
}

/* ---------- loop ---------- */
async function tick() {
  if (!DB) { console.log('No database yet (SUPABASE_URL / SUPABASE_SERVICE_KEY). Nothing to do.'); return; }
  const rows = await DB.q('coll=eq.rbx/studio/tasks&data->>state=eq.queued&order=updated_at.asc&limit=1&select=path,data');
  if (!rows.length) return;
  const { path: p, data: t } = rows[0];
  await DB.put(p, { ...t, state: 'running', runner: { model: modelFor(t.agent), startedAt: new Date().toISOString() } });
  try {
    const r = await runTask(t);
    await DB.put(p, { ...t, state: 'review', result: r.text.slice(0, 60000), runner: { model: r.model, doneAt: new Date().toISOString() }, updatedAt: new Date().toISOString() });
    console.log('done', p, r.model);
  } catch (e) {
    await DB.put(p, { ...t, state: 'queued', error: String(e).slice(0, 2000), updatedAt: new Date().toISOString() });
    console.error('failed', p, e.message);
  }
}
if (process.argv.includes('--test')) {
  const t = { agent: process.argv[process.argv.indexOf('--test') + 1] || 'sniped-lead', title: 'Self-test', body: 'Reply with one line: which model you are and the first rule in your role.' };
  runTask(t).then((r) => console.log(r.model, '\n', r.text), (e) => console.error(e.message));
} else if (process.argv.includes('--once')) tick().catch((e) => console.error(e));
else { console.log('HQ runner up. Models:', JSON.stringify(MODELS)); tick().catch(console.error); setInterval(() => tick().catch(console.error), POLL_SEC * 1000); }
