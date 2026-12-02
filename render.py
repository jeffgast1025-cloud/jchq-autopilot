"""Render a What If sim spec to a vertical 1080p-ready mp4 with a generated audio bed.
usage: python render.py specs/2026-12-02.json out.mp4"""
import sys, json, base64, os, subprocess, tempfile, wave, struct, math, random
from pathlib import Path
from playwright.sync_api import sync_playwright

spec_path, out = sys.argv[1], sys.argv[2]
spec = json.load(open(spec_path))
FPS = 30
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
for i in range(N):
    t = i / SR
    prog = min(1.0, t / max(1, seconds))
    f = 70 + 260 * prog ** 1.6
    phase += 2 * math.pi * f / SR
    buf[i] += 0.10 * math.sin(phase) + 0.05 * math.sin(phase * 2.01)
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
peak = max(1e-6, max(abs(v) for v in buf))
wav = tmp / "a.wav"
with wave.open(str(wav), "w") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v / peak * 0.85)) * 32000)) for v in buf))

subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS), "-i", str(tmp / "f%05d.jpg"), "-i", str(wav),
                "-vf", "scale=1080:1920:flags=lanczos", "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-pix_fmt", "yuv420p",
                "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", out], check=True)
print("rendered", out, f"{dur:.1f}s", n, "frames")
