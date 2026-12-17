"""Render a What If Sim LONG-FORM spec (16:9) to mp4: piper narration + chapter sims + HUD + music bed + SFX.
usage: python3 long/longform.py long/specs/DATE-longNNN.json out.mp4 [--fps 30] [--w 1280 --h 720] [--preview SECONDS]
Needs: playwright chromium, ffmpeg, numpy, piper-tts + voice (LONG.md, setup)."""
import sys, json, os, subprocess, tempfile, wave, base64, argparse, math
from pathlib import Path
import numpy as np
from playwright.sync_api import sync_playwright

ap = argparse.ArgumentParser()
ap.add_argument("spec"); ap.add_argument("out")
ap.add_argument("--fps", type=int, default=30); ap.add_argument("--w", type=int, default=1280); ap.add_argument("--h", type=int, default=720)
ap.add_argument("--preview", type=float, default=0, help="only render the first N seconds")
ap.add_argument("--voice", default=os.environ.get("PIPER_VOICE", "/home/claude/voices/en_GB-alan-medium.onnx"))
ap.add_argument("--speed", type=float, default=1.08, help="piper length scale (higher = slower)")
ap.add_argument("--audio-only", default="", help="re-mix the audio and mux it onto this already rendered video (same spec), no frames")
a = ap.parse_args()
here = Path(__file__).parent.resolve()
spec = json.load(open(a.spec))
tmp = Path(tempfile.mkdtemp())
SR = 44100
GAP, CARD, TITLE, END, TAIL = 0.5, 2.4, 2.2, 7.0, 1.2   # 12-07: shorter title/chapter cards (AVD 13% on LONG #001: dead air early)
EMPH_PAUSE, EMPH_SLOW = 0.4, 1.12  # line.emph: beat of silence before a payoff line + slower read

# ---------- narration (one wav per line, so captions + stages sync to the voice)
def tts(text, i, slow=1.0):
    p = tmp / f"v{i:03d}.wav"
    subprocess.run([sys.executable, "-m", "piper", "-m", a.voice, "--length-scale", str(round(a.speed * slow, 3)), "--sentence-silence", "0.1", "-f", str(p)],
                   input=text.encode(), check=True, capture_output=True)
    w = wave.open(str(p)); x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768; sr = w.getframerate()
    # resample to 44.1k (linear) and trim silence edges
    idx = np.nonzero(np.abs(x) > 0.01)[0]
    if len(idx): x = x[max(0, idx[0] - int(.02 * sr)): idx[-1] + int(.05 * sr)]
    n = int(len(x) * SR / sr); x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)
    return x.astype(np.float32)

voice = []          # (t0, samples)
caps = []           # {t0,t1,text,speak}
segs, marks, chapters = [], [], []
T, li = 0.0, 0

def say(text, emph=False):
    global T, li
    if emph: T += EMPH_PAUSE
    x = tts(text, li, EMPH_SLOW if emph else 1.0); li += 1; d = len(x) / SR
    voice.append((T, x)); caps.append({"t0": T, "t1": T + d + GAP * .8, "text": text, "speak": d})
    T += d + GAP
    return d

def s_tpl(ch): return ch.get("sim", {}).get("template", "timeline")

# chapter sim specs first (hook clips point into them)
plan_ch = []
for ci, ch in enumerate(spec["chapters"]):
    s = dict(ch.get("sim", {})); s.setdefault("template", "timeline"); s["title"] = ch["title"]; s["sim"] = 1; s["end"] = " "
    plan_ch.append({"label": ch["label"], "title": ch["title"], "spec": s})

# 1) hook: fast clips of later chapters under the hook narration
hook_lines = spec.get("hook", [])
for h in hook_lines:
    t0 = T; d = say(h["text"], h.get("emph", False)); cidx, st = h.get("clip", [0, 0])
    segs.append({"kind": "clip", "t0": t0, "t1": T, "ch": min(cidx, len(plan_ch) - 1), "stage": int(st)})
# 2) title card
segs.append({"kind": "title", "t0": T, "t1": T + TITLE, "ch": 0, "simT": 0.5, "text": (spec["title"].split("?")[0] + "?") if "?" in spec["title"] else spec["title"].split(":")[0], "sub": spec["title"].split("?")[1].strip(" ()") if "?" in spec["title"] else (spec["title"].split(":", 1)[1].strip() if ":" in spec["title"] else "")})  # 12-13: non-question titles ("A Year in Space: ...") split on ":"
T += TITLE
# 3) chapters: card, then the sim with narration; stages fire on their line
for ci, ch in enumerate(spec["chapters"]):
    marks.append(T)
    segs.append({"kind": "card", "t0": T, "t1": T + CARD, "ch": ci}); T += CARD
    start = T; starts = []
    for ln in ch["lines"]:
        starts.append(T + (EMPH_PAUSE if ln.get("emph") else 0)); say(ln["text"], ln.get("emph", False))
    dur = T - start + TAIL; T += TAIL
    simsec = min(59.0, max(8.0, dur)); rate = simsec / dur
    stages = []
    for k, ln in enumerate(ch["lines"]):
        if "stage" in ln:
            st = dict(ln["stage"]); st["at"] = round((starts[k] - start) * rate, 3)
            st.setdefault("text", ""); stages.append(st)
    if stages: stages[0]["at"] = 0
    # snap the big switches (sun/moon/cut/freeze/citylights) right on the line that names them:
    # a hidden hold stage keeps the previous look until 0.35 s before the next stage
    held = []
    for k, st in enumerate(stages):
        st["_i"] = k; held.append(st)  # 12-14: remember the spec stage index (hook clips point at it, not at hidden hold stages)
        if k + 1 < len(stages):
            nxt = stages[k + 1]; hold_at = round(nxt["at"] - 0.35 * rate, 3)
            fx = {kk: vv for kk, vv in st.get("fx", {}).items() if kk in ("sun", "moon", "cut", "freeze", "citylights")}
            if fx and hold_at > st["at"] + 0.2:
                held.append({"at": hold_at, "label": "", "text": "", "fx": fx, "parts": st.get("parts", [])})
    stages = held
    if s_tpl(ch) == "timeline": plan_ch[ci]["fov"] = 38
    plan_ch[ci]["spec"].update({"seconds": simsec, "stages": stages, "beats": []})
    segs.append({"kind": "sim", "t0": start, "t1": T, "ch": ci, "simT0": 0.0, "rate": rate, "stageTimes": [start + s["at"] / rate for s in stages]})
# 4) end screen (YouTube end-screen elements go on the two boxes)
segs.append({"kind": "end", "t0": T, "t1": T + END, "ch": len(plan_ch) - 1, "simT": 0.5, "text": "New simulation every day"})
T += END
for sg in segs:  # hook clips start just before the chapter stage they show
    if sg["kind"] == "clip":
        sts = plan_ch[sg["ch"]]["spec"]["stages"]; want = sg.pop("stage"); k = next((j for j, x in enumerate(sts) if x.get("_i") == want), len(sts) - 1)
        sg["simT"] = max(0.0, (sts[k]["at"] + 0.05) if k > 0 else 0.3)  # 12-09: open ON the stage (its stamp + look in frame 1), never just before it
total = T if not a.preview else min(T, a.preview)
print(f"timeline {T/60:.1f} min, {li} lines, {len(segs)} segments", flush=True)

# ---------- audio: voice + music bed (ducked) + whooshes/hits
N = int(T * SR) + SR
vox = np.zeros(N, np.float32)
for t0, x in voice:
    s = int(t0 * SR); vox[s:s + len(x)] += x[:max(0, N - s)]
t = np.arange(N) / SR
rng = np.random.default_rng(7)
# chord pad: Am - F - C - G, 8 s per chord, soft detuned saws through a crude low-pass, slow swell
# 12-11: spec.music picks the bed so long videos stop sharing one sound (#001-#003 all Am-F-C-G @ 8 s).
#   {"roots":[Hz x4], "minor":[Hz of minor-chord roots], "chord":seconds, "tick":true (clock tick-tock each second, for countdown topics)}
MUS = spec.get("music") or {}
roots = MUS.get("roots") or [220.0, 174.61, 130.81, 196.0]
MINOR = set(MUS.get("minor") or [220.0])
music = np.zeros(N, np.float32)
chord_len = float(MUS.get("chord") or 8.0)
DRIVE = MUS.get("style") == "drive"
CALM = MUS.get("style") == "calm"  # 12-13 (LONG #006): no 55 Hz pulse, bell arpeggio on 8ths (set chord = 4 beats, e.g. 3.333 s = 72 bpm)
for ci2 in range(0 if DRIVE else int(T / chord_len) + 1):
    r = roots[ci2 % 4]; s = int(ci2 * chord_len * SR); e = min(N, int((ci2 + 1) * chord_len * SR) + SR)
    tt = (np.arange(e - s) / SR).astype(np.float32)
    env = np.minimum(1, tt / 1.5) * np.minimum(1, np.maximum(0, (chord_len + 1 - tt)) / 1.5)
    minor = r in MINOR
    for f in (r / 2, r, r * (1.189 if minor else 1.26), r * 1.498):
        for det in (-0.6, 0.6):
            ph = 2 * np.pi * (f + det) * tt
            music[s:e] += (0.6 * np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)) * env * 0.05
# soft pulse that builds inside each chapter
pulse = np.zeros(N, np.float32)
for sg in segs:
    if sg["kind"] != "sim": continue
    b = sg["t0"]
    while b < sg["t1"] - .3:
        prog = (b - sg["t0"]) / max(1, sg["t1"] - sg["t0"])
        s = int(b * SR); L = int(.35 * SR); k = np.arange(min(L, N - s)) / SR
        pulse[s:s + len(k)] += np.sin(2 * np.pi * 55 * k) * np.exp(-k * 9) * (0.10 + 0.18 * prog)
        b += 1.0
music += pulse if not (DRIVE or CALM) else 0
# 12-07: plucked arpeggio (chord tones, 8th-ish notes) so the bed moves instead of droning; quiet, sits above the voice band
pl = np.zeros(N, np.float32)
for ci2 in range(int(T / chord_len) + 1):
    r = roots[ci2 % 4]; tones = [r * 2, r * 2 * (1.189 if r in MINOR else 1.26), r * 2 * 1.498, r * 4]
    for k in range(8):
        s = int((ci2 * chord_len + k * chord_len / 8) * SR); L = int(.9 * SR)
        if s >= N: break
        kk = np.arange(min(L, N - s)) / SR; f = tones[(k * 3) % 4]
        if CALM: pl[s:s + len(kk)] += (np.sin(2 * np.pi * f * kk) * np.exp(-kk * 3) + .35 * np.sin(2 * np.pi * 2.76 * f * kk) * np.exp(-kk * 9)) * (.05 if k % 4 == 0 else .036)
        else: pl[s:s + len(kk)] += (np.sin(2 * np.pi * f * kk) + .3 * np.sin(4 * np.pi * f * kk)) * np.exp(-kk * 5) * .045
if not DRIVE: music += pl
# 12-12 (LONG #005): style "drive" = no pad/pluck (the #001-#004 sound). Staccato 8th-note bass on the chord roots, kick on every beat,
# off-beat hat + sleigh-bell jingle; everything gets louder through each sim chapter (prog), so a ranked speed ladder feels like it accelerates.
if DRIVE:
    bpm = float(MUS.get("bpm") or 112); beat = 60 / bpm
    def prog_at(tm):
        for sg in segs:
            if sg["kind"] == "sim" and sg["t0"] <= tm < sg["t1"]: return 0.35 + 0.65 * (tm - sg["t0"]) / max(1, sg["t1"] - sg["t0"])
            if sg["t0"] <= tm < sg["t1"]: return 0.5 if sg["kind"] == "clip" else 0.15
        return 0.2
    nb = int(T / (beat / 2)) + 1
    for k in range(nb):
        tm = k * beat / 2; s0 = int(tm * SR)
        if s0 >= N: break
        pr = prog_at(tm); r = roots[int(tm / chord_len) % 4] / 2
        L = min(int(.17 * SR), N - s0); kk = np.arange(L) / SR
        ph = 2 * np.pi * r * kk
        music[s0:s0 + L] += (np.sin(ph) + .5 * np.sin(2 * ph) + .25 * np.sin(3 * ph) + .12 * np.sin(4 * ph)) * np.exp(-kk * 14) * .07 * (.6 + .6 * pr)
        if k % 2 == 0:  # kick
            L2 = min(int(.25 * SR), N - s0); k2 = np.arange(L2) / SR
            music[s0:s0 + L2] += np.sin(2 * np.pi * (48 + 90 * np.exp(-k2 * 30)) * k2) * np.exp(-k2 * 11) * .16 * pr
        else:  # hat + jingle
            L3 = min(int(.09 * SR), N - s0); k3 = np.arange(L3) / SR
            nz = rng.standard_normal(L3).astype(np.float32); nz = nz - np.convolve(nz, np.ones(4) / 4, mode="same")
            music[s0:s0 + L3] += nz * np.exp(-k3 * 60) * .05 * pr
            if k % 4 == 3:
                for f in (5200, 6600, 7900):
                    music[s0:s0 + L3] += np.sin(2 * np.pi * f * k3) * np.exp(-k3 * 35) * .018 * pr
if MUS.get("tick"):  # clock: tick-tock every second through the sim segments (not on cards), sits in the gaps of the voice
    tk = np.zeros(N, np.float32)
    for sg in segs:
        if sg["kind"] not in ("sim", "clip"): continue
        b = math.ceil(sg["t0"]); j = 0
        while b < sg["t1"] - .1:
            s0 = int(b * SR); kk = np.arange(min(int(.05 * SR), N - s0)) / SR
            f = 2400 if j % 2 == 0 else 1800
            tk[s0:s0 + len(kk)] += (np.sin(2 * np.pi * f * kk) * np.exp(-kk * 160) + rng.standard_normal(len(kk)) * .4 * np.exp(-kk * 300)) * .16
            b += 1.0; j += 1
    music += tk
# smooth sidechain: duck music under the voice
venv = np.convolve(np.abs(vox), np.ones(2205) / 2205, mode="same")
duck = 1 - 0.65 * np.clip(venv / 0.05, 0, 1)
duck = np.convolve(duck, np.ones(4410) / 4410, mode="same")
music *= duck
sfx = np.zeros(N, np.float32)
def put(at, x, gain):
    s = int(at * SR); n = min(len(x), N - s)
    if n > 0: sfx[s:s + n] += x[:n] * gain
def whoosh(L=0.9):
    k = np.arange(int(L * SR)) / SR; n = rng.standard_normal(len(k)).astype(np.float32)
    n = np.convolve(n, np.ones(12) / 12, mode="same"); env = np.sin(np.pi * np.clip(k / L, 0, 1)) ** 2
    return n * env
def boom(L=1.4, f=48):
    k = np.arange(int(L * SR)) / SR; return (np.sin(2 * np.pi * f * k * (1 - .25 * k / L)) * np.exp(-k * 3.2) + rng.standard_normal(len(k)) * .2 * np.exp(-k * 14)).astype(np.float32)
def hit(L=.6):
    k = np.arange(int(L * SR)) / SR; return (np.sin(2 * np.pi * 90 * k) * np.exp(-k * 9) + np.sin(2 * np.pi * 660 * k) * .25 * np.exp(-k * 18)).astype(np.float32)
for sg in segs:
    if sg["kind"] == "card": put(sg["t0"] - .35, whoosh(), .35); put(sg["t0"] + .05, boom(), .45)
    if sg["kind"] == "title": put(sg["t0"] - .3, whoosh(), .35); put(sg["t0"], boom(1.8, 40), .6)
    if sg["kind"] == "clip": put(sg["t0"], hit(), .35)
    if sg["kind"] == "sim":
        for i, st in enumerate(sg["stageTimes"][1:]): put(st, hit(), .4)
blk = []
for ci, ch in enumerate(plan_ch):
    for st in ch["spec"]["stages"]:
        if st.get("fx", {}).get("blackout"):
            sg = [s for s in segs if s["kind"] == "sim" and s["ch"] == ci][0]; put(sg["t0"] + st["at"] / sg["rate"], boom(2.2, 36), .8)
def riser(L=1.3):
    k = np.arange(int(L * SR)) / SR; n = rng.standard_normal(len(k)).astype(np.float32)
    out = np.zeros_like(n); a_ = 0.0
    for w0 in range(0, len(n), 512):  # one-pole low-pass whose cutoff opens up = rising sweep
        c = 0.02 + 0.5 * (w0 / len(n)) ** 2; seg = n[w0:w0 + 512]; o = np.empty_like(seg)
        for j, v in enumerate(seg): a_ += c * (v - a_); o[j] = a_
        out[w0:w0 + 512] = o
    return out * (k / L) ** 2 * 3
def crack(L=1.6):
    k = np.arange(int(L * SR)) / SR; n = rng.standard_normal(len(k)).astype(np.float32)
    return (n * np.exp(-k * 18) * .9 + np.sin(2 * np.pi * 38 * k * (1 - .3 * k / L)) * np.exp(-k * 2.2)).astype(np.float32)
for sg in segs:  # riser into every chapter card (anticipation), crack + rumble on stages past the Roche limit
    if sg["kind"] == "card": put(sg["t0"] - 1.3, riser(), .22)
for ci, ch in enumerate(plan_ch):
    sg = [x for x in segs if x["kind"] == "sim" and x["ch"] == ci][0]
    for st in ch["spec"]["stages"]:
        if ch["spec"].get("template") == "scale" and not ch["spec"].get("kid") and st.get("value") is not None and st["value"] <= 18400 and st.get("label"):
            put(sg["t0"] + st["at"] / sg["rate"], crack(), .55)
mix = vox * 1.0 + music * 0.55 + sfx * 0.5
mix = np.tanh(mix * 1.1) / np.tanh(1.1)
mix = mix[: int(total * SR)]
mix = mix / max(1e-6, np.abs(mix).max()) * 0.89
wav = tmp / "mix.wav"
with wave.open(str(wav), "w") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix * 32000).astype(np.int16).tobytes())

# ---------- video frames -> ffmpeg pipe
plan = {"W": a.w, "H": a.h, "chapters": plan_ch, "segs": segs, "caps": caps, "marks": marks, "duration": T}
json.dump(plan, open(tmp / "plan.json", "w"))
nfr = int(total * a.fps)
if a.audio_only:
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", a.audio_only, "-i", str(wav), "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k",
                    "-shortest", "-movflags", "+faststart", a.out], check=True)
    print("remixed", a.out); sys.exit(0)
ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", str(a.fps), "-c:v", "mjpeg", "-i", "-", "-i", str(wav),
                       "-c:v", "libx264", "-preset", "veryfast", "-crf", "24", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-shortest",
                       "-movflags", "+faststart", a.out], stdin=subprocess.PIPE)
with sync_playwright() as p:
    b = p.chromium.launch(args=["--use-gl=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"])
    pg = b.new_page(viewport={"width": a.w, "height": a.h}); errs = []
    pg.on("pageerror", lambda e: errs.append(str(e)))
    pg.goto((here / "page.html").as_uri()); pg.evaluate("p=>setup(p)", plan)
    for i in range(nfr):
        d = pg.evaluate("t=>frame(t)", i / a.fps)
        ff.stdin.write(base64.b64decode(d.split(",")[1]))
        if i % 1800 == 0: print(f"frame {i}/{nfr}", flush=True)
    # thumbnail stills: chapter 1 sunny Earth and the frozen final chapter (for the split thumbnail)
    for nm, ci, st in spec.get("stills") or (("sunny", 0, 0.5), ("frozen", 4, 50.0), ("final", len(plan_ch) - 2, 30.0)):
        d = pg.evaluate("a=>still(a[0],a[1],0)", [min(ci, len(plan_ch) - 1), st])  # 12-17: a short test spec no longer crashes on stills; Path(a.out).with_name(Path(a.out).stem + f"_still_{nm}.jpg").write_bytes(base64.b64decode(d.split(",")[1]))
    b.close()
    if errs: print("page errors:", errs[:5])
ff.stdin.close(); ff.wait()
# chapters list for the description
def ts(x): x = int(x); return f"{x//60}:{x%60:02d}"
chap = ["0:00 " + "Intro"] + [f"{ts(m)} {spec['chapters'][i]['title']}" for i, m in enumerate(marks)]
json.dump({"duration": T, "chapters": chap, "lines": li}, open(Path(a.out).with_suffix(".json"), "w"), indent=1)
print("rendered", a.out, f"{total:.1f}s", nfr, "frames")
