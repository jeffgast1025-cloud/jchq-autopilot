"""Render a What If sim spec to a vertical 1080p-ready mp4 with a generated audio bed.
usage: python render.py specs/2026-12-02.json out.mp4"""
import sys, json, base64, os, subprocess, tempfile, wave, struct, math, random
from pathlib import Path
from playwright.sync_api import sync_playwright

spec_path, out = sys.argv[1], sys.argv[2]
spec = json.load(open(spec_path))
FPS = 30

# 12-21 hook lint (rule from 12-16: something must react by 1.0 s; #022 Death Valley sat still for 2+ s and kept 5 %)
_st = spec.get("stages") or []
_first = min([x.get("at", 0) for x in _st[1:]] + [x.get("at", 99) for x in spec.get("beats") or []] or [99])
_moving0 = any(k in (_st[0].get("fx") or {}) and (_st[0]["fx"][k] or 0) > 0 for k in ("asteroid", "flame", "storm", "meteors", "bolt")) if _st else False
if _first > 1.0 and not _moving0:
    print(f"HOOK WARNING: first stage/beat at {_first:.1f} s and nothing moving on stage 0 - make something react by 1.0 s")
here = Path(__file__).parent.resolve()
tmp = Path(tempfile.mkdtemp())

with sync_playwright() as p:
    b = p.chromium.launch(args=["--use-gl=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"])
    pg = b.new_page(viewport={"width": 720, "height": 1280})
    errs = []
    pg.on("pageerror", lambda e: errs.append(str(e)))
    pg.goto((here / "sim/page.html").as_uri())
    info = pg.evaluate("s=>go(s)", spec)
    dur = float(info["duration"]) + 1.5
    norm = info["spec"]
    n = int(dur * FPS)
    for i in range(n):
        d = pg.evaluate("t=>frame(t)", i / FPS)
        (tmp / f"f{i:05d}.jpg").write_bytes(base64.b64decode(d.split(",")[1]))
    b.close()
    if errs:
        print("page errors:", errs)

# ---- audio: rising engine hum + tick per counter step + whoosh on each beat + end hit
SR = 44100
N = int(dur * SR)
buf = [0.0] * N
beats = [float(x.get("at", 0)) for x in norm.get("beats", [])]
# timeline/body videos have stages instead of beats: every stage change gets a hit too
beats += [float(x.get("at", 0)) for x in norm.get("stages", []) if float(x.get("at", 0)) > 0]
seconds = float(norm.get("seconds", dur))
rnd = random.Random(7)
phase = 0.0
# 12-11: spec.music = {"bed":"pulse","bpm":96,"roots":[Hz x4],"minor":[Hz]} swaps the old rising synth hum (every sim #001-#019 used it)
# for a beat bed: kick on every beat, offbeat hats from 25 %, sub bass + plucked arpeggio over a 4-chord loop, all building with the counter.
MUS = spec.get("music") or {}
HUM = 0.0 if MUS.get("bed") in ("pulse", "pad", "chime") else 1.0
for i in range(N):
    t = i / SR
    prog = min(1.0, t / max(1, seconds))
    f = 70 + 260 * prog ** 1.6
    phase += 2 * math.pi * f / SR
    buf[i] += HUM * (0.10 * math.sin(phase) + 0.05 * math.sin(phase * 2.01))
def add(start, length, fn):
    s = int(start * SR)
    for k in range(int(length * SR)):
        if 0 <= s + k < N:
            buf[s + k] += fn(k / SR)
for bt in beats:
    add(bt, 0.45, lambda x: (rnd.random() * 2 - 1) * 0.35 * math.exp(-x * 8) * min(1, x * 40))
    add(bt, 0.25, lambda x: 0.3 * math.sin(2 * math.pi * (880 + 600 * x) * x) * math.exp(-x * 14))
tick = 0.0
while tick < seconds:
    add(tick, 0.03, lambda x: 0.12 * math.sin(2 * math.pi * 2200 * x) * math.exp(-x * 120))
    tick += max(0.08, 0.5 * (1 - min(1, tick / seconds)) + 0.08)
add(seconds, 1.2, lambda x: 0.6 * math.sin(2 * math.pi * 55 * x) * math.exp(-x * 3) + (rnd.random() * 2 - 1) * 0.3 * math.exp(-x * 6))
# 12-17: fx.impact (scale) rising to >=1 = the hit: deep 2.6 s boom (falling sub sine + rumble noise) + a rising whoosh in the 0.6 s before it
_pi = 0.0
for st in norm.get("stages", []):
    iv = (st.get("fx") or {}).get("impact")
    if iv is None: continue
    iv = float(iv)
    if _pi < 1 <= iv:
        t0 = float(st.get("at", 0))
        add(max(0, t0 - 0.6), 0.6, lambda x: (rnd.random() * 2 - 1) * 0.25 * (x / 0.6) ** 2)
        _rl = [0.0]
        def _boom(x, _rl=_rl):
            _rl[0] += 0.08 * ((rnd.random() * 2 - 1) - _rl[0])
            return (0.85 * math.sin(2 * math.pi * (38 + 60 * math.exp(-x * 6)) * x) + 2.2 * _rl[0]) * math.exp(-x * 1.6) * min(1, x * 200)
        add(t0, 2.6, _boom)
    _pi = iv
# 12-16: fx.gasp rising past 0.5 = the kid's sharp inhale (breathy noise swell, ~0.35 s) on that stage's snap
_pg = 0.0
for st in norm.get("stages", []):
    gv = (st.get("fx") or {}).get("gasp")
    if gv is None: continue
    gv = float(gv)
    if _pg < 0.5 <= gv:
        g0 = float(st.get("at", 0)) - (0.5 if (st.get("snap") or st.get("snapFx")) else 0.0)
        _lp = [0.0]
        def _gasp(x, _lp=_lp):
            _lp[0] += 0.35 * ((rnd.random() * 2 - 1) - _lp[0])
            return 0.55 * _lp[0] * math.sin(math.pi * min(1, x / 0.38)) ** 0.7
        add(max(0, g0), 0.38, _gasp)
    _pg = gv
if MUS.get("bed") == "pulse":
    import numpy as np
    bed = np.zeros(N, np.float32); spb = 60.0 / float(MUS.get("bpm") or 96)
    roots = MUS.get("roots") or [110.0, 87.31, 130.81, 98.0]; minor = set(MUS.get("minor") or [110.0])
    rng = np.random.default_rng(11)
    def put(at, x):
        s0 = int(at * SR); n = min(len(x), N - s0)
        if n > 0 and s0 >= 0: bed[s0:s0 + n] += x[:n]
    k = 0
    while k * spb < seconds + 0.6:
        tb = k * spb; prog = min(1.0, tb / max(1, seconds)); r = roots[(k // 4) % len(roots)]
        third = 1.189 if r in minor else 1.26
        kk = np.arange(int(0.32 * SR)) / SR
        put(tb, np.sin(2 * np.pi * (48 + 70 * np.exp(-kk * 30)) * kk) * np.exp(-kk * 9) * (0.30 + 0.25 * prog))
        bb = np.arange(int(spb * 0.95 * SR)) / SR
        put(tb, (np.sin(2 * np.pi * r / 2 * bb) + 0.25 * np.sin(2 * np.pi * r * bb)) * np.minimum(1, bb * 60) * np.exp(-bb * 3) * (0.10 + 0.08 * prog))
        if prog > 0.25:
            hh = np.arange(int(0.06 * SR)) / SR
            put(tb + spb / 2, rng.standard_normal(len(hh)) * np.exp(-hh * 70) * 0.08 * prog)
        tones = [r * 2, r * 2 * third, r * 3, r * 4]
        for j in range(2):
            pp = np.arange(int(0.5 * SR)) / SR; f = tones[(k * 2 + j) % 4]
            put(tb + j * spb / 2, (np.sin(2 * np.pi * f * pp) + 0.3 * np.sin(4 * np.pi * f * pp)) * np.exp(-pp * 7) * (0.05 + 0.05 * prog))
        k += 1
    buf = [v + float(bed[i]) for i, v in enumerate(buf)]
# 12-12: spec.music = {"bed":"pad","roots":[Hz x4],"minor":[Hz],"bpmFrom":70,"bpmTo":150} = slow cinematic pad (detuned chord swells, 4 s per chord)
# + a heartbeat (lub-dub) that speeds up from bpmFrom to bpmTo with the counter. Second bed so beds rotate (pulse / pad / old hum).
if MUS.get("bed") == "pad":
    import numpy as np
    bed = np.zeros(N, np.float32); tt = np.arange(N) / SR
    roots = MUS.get("roots") or [110.0, 87.31, 130.81, 98.0]; minor = set(MUS.get("minor") or [110.0]); CH = 4.0
    prog = np.minimum(1.0, tt / max(1.0, seconds))
    for c in range(int(dur // CH) + 1):
        r = roots[c % len(roots)]; third = 1.189 if r in minor else 1.26
        s0 = int(c * CH * SR); m = min(int((CH + 1.5) * SR), N - s0)
        if m <= 0: break
        x = np.arange(m) / SR; env = np.minimum(1, x / 1.4) * np.minimum(1, np.maximum(0, (CH + 1.5 - x) / 1.5))
        sig = np.zeros(m)
        for f in (r, r * third, r * 1.498, r * 2):
            for dt in (-0.6, 0.6):
                sig += np.sin(2 * np.pi * (f + dt) * x + dt)
        sig += 0.6 * np.sin(2 * np.pi * r / 2 * x)
        bed[s0:s0 + m] += (sig / 9.0 * env * (0.16 + 0.10 * prog[s0:s0 + m])).astype(np.float32)
    b0, b1 = float(MUS.get("bpmFrom") or 70), float(MUS.get("bpmTo") or 150); t0 = 0.0
    while t0 < seconds:
        p0 = min(1.0, t0 / max(1.0, seconds)); bpm = b0 + (b1 - b0) * p0 ** 1.3
        # 12-14: music.calmAt (s) = relief/rescue ending: heartbeat eases back to bpmFrom over 2 s and softens (it used to keep racing to the end)
        ca = MUS.get("calmAt")
        if ca is not None and t0 >= float(ca):
            pk = min(1.0, float(ca) / max(1.0, seconds)); kk = min(1.0, (t0 - float(ca)) / 2.0)
            bpm = (b0 + (b1 - b0) * pk ** 1.3) * (1 - kk) + b0 * kk; p0 = pk * (1 - kk) + 0.25 * kk
        for off, amp in ((0.0, 0.42), (0.16, 0.28)):
            s0 = int((t0 + off) * SR); x = np.arange(int(0.22 * SR)) / SR; m = min(len(x), N - s0)
            if m > 0: bed[s0:s0 + m] += (np.sin(2 * np.pi * (42 + 30 * np.exp(-x * 25)) * x) * np.exp(-x * 14) * amp * (0.5 + 0.5 * p0))[:m].astype(np.float32)
        t0 += 60.0 / bpm
    buf = [v + float(bed[i]) for i, v in enumerate(buf)]
# 12-13: spec.music = {"bed":"chime","bpm":120,"roots":[Hz x4],"minor":[Hz]} = night-sky chime bed: soft sine drone per chord (4 beats)
# + bell/celesta notes (inharmonic partials 1, 2.76, 5.4) on a pentatonic run whose note density rises with the counter (8ths -> 16ths at 60 %).
if MUS.get("bed") == "chime":
    import numpy as np
    bed = np.zeros(N, np.float32); spb = 60.0 / float(MUS.get("bpm") or 120)
    roots = MUS.get("roots") or [174.61, 138.59, 207.65, 155.56]; minor = set(MUS.get("minor") or [174.61])
    def put(at, x):
        s0 = int(at * SR); n = min(len(x), N - s0)
        if n > 0 and s0 >= 0: bed[s0:s0 + n] += x[:n].astype(np.float32)
    bar = 4 * spb; c = 0
    while c * bar < seconds + 0.6:
        r = roots[c % len(roots)]; x = np.arange(int((bar + 1.0) * SR)) / SR
        env = np.minimum(1, x / 0.8) * np.minimum(1, np.maximum(0, (bar + 1.0 - x) / 1.0))
        pr = min(1.0, c * bar / max(1, seconds))
        put(c * bar, (np.sin(2 * np.pi * r / 2 * x) + 0.5 * np.sin(2 * np.pi * r * 1.498 / 2 * x)) * env * (0.07 + 0.05 * pr))
        c += 1
    third = lambda r: 1.189 if r in minor else 1.26
    k = 0; t0 = 0.0
    while t0 < seconds + 0.3:
        pr = min(1.0, t0 / max(1, seconds)); r = roots[int(t0 // bar) % len(roots)]
        scale = [2, 2 * third(r), 3, 4, 4 * third(r), 6]
        f = r * scale[(k * 3 + (k // 4)) % len(scale)]
        x = np.arange(int(1.2 * SR)) / SR
        bell = (np.sin(2 * np.pi * f * x) * np.exp(-x * 3.5) + 0.35 * np.sin(2 * np.pi * f * 2.76 * x) * np.exp(-x * 7)
                + 0.15 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-x * 12)) * np.minimum(1, x * 300)
        put(t0, bell * (0.06 + 0.06 * pr))
        t0 += spb / (4 if pr > 0.6 else 2); k += 1
    buf = [v + float(bed[i]) for i, v in enumerate(buf)]
peak = max(1e-6, max(abs(v) for v in buf))
wav = tmp / "a.wav"
with wave.open(str(wav), "w") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v / peak * 0.85)) * 32000)) for v in buf))

subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS), "-i", str(tmp / "f%05d.jpg"), "-i", str(wav),
                "-vf", "scale=1080:1920:flags=lanczos", "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-pix_fmt", "yuv420p",
                "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", out], check=True)
print("rendered", out, f"{dur:.1f}s", n, "frames")
