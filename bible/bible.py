"""Bible long-form renderer (16:9): painted scenes with slow camera moves, KJV verse cards, animated parchment maps,
chapter cards, captions, generated music bed + narration.
usage: python3 bible/bible.py bible/specs/<id>.json out.mp4 [--stills 12,40] [--assets bible/assets/<id>] [--vo DIR] [--w 1920 --h 1080] [--preview SEC] [--nocaps]
Images: <assets>/<img id>.(png|jpg|jpeg|webp) made in ChatGPT (BIBLE.md style). Missing ones render as labelled DRAFT placeholders.
Narration: --vo DIR with <section>_<beat>.(mp3|wav) per beat (ElevenLabs), else piper (en_US-ryan-high) per beat.
Writes out.mp4 + out.json (chapter timestamps for the YouTube description)."""
import sys, os, json, math, argparse, subprocess, tempfile, wave, hashlib
from pathlib import Path
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ap = argparse.ArgumentParser()
ap.add_argument("spec"); ap.add_argument("out")
ap.add_argument("--assets"); ap.add_argument("--vo")
ap.add_argument("--w", type=int, default=1920); ap.add_argument("--h", type=int, default=1080); ap.add_argument("--fps", type=int, default=30)
ap.add_argument("--preview", type=float, default=0); ap.add_argument("--stills", help="comma list of seconds: write out_<t>.jpg frames only"); ap.add_argument("--nocaps", action="store_true")
ap.add_argument("--voice", default="/home/claude/voices/en_US-ryan-high.onnx"); ap.add_argument("--speed", type=float, default=1.12)
a = ap.parse_args()
HERE = Path(__file__).parent
spec = json.load(open(a.spec)); SID = spec["id"]
ASSETS = Path(a.assets or HERE / "assets" / SID)
W, H, FPS, SR = a.w, a.h, a.fps, 44100
U = W / 1920
tmp = Path(tempfile.mkdtemp())
FONTS = Path.home() / ".fonts"
def font(name, size, wght=None):
    f = ImageFont.truetype(str(FONTS / name), int(size * U))
    if wght:
        try: f.set_variation_by_axes([wght])
        except Exception: pass
    return f
GOLD = (214, 178, 106); CREAM = (243, 234, 214)
ROMAN = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV"]

# ---------------- narration ----------------
def load_audio(p):
    q = tmp / (hashlib.md5(str(p).encode()).hexdigest() + ".wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(p), "-ac", "1", "-ar", str(SR), str(q)], check=True)
    w = wave.open(str(q)); x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
    idx = np.nonzero(np.abs(x) > 0.012)[0]
    return x[max(0, idx[0] - 800): idx[-1] + 2500] if len(idx) else x
def tts(text, key):
    if a.vo:
        for ext in ("mp3", "wav", "m4a"):
            p = Path(a.vo) / f"{key}.{ext}"
            if p.exists(): return load_audio(p)
    cache = Path(os.environ.get("BIBLE_TTS_CACHE", "/home/claude/bible/tts")); cache.mkdir(parents=True, exist_ok=True)
    p = cache / (hashlib.md5(f"{a.voice}|{a.speed}|{text}".encode()).hexdigest() + ".wav")
    if p.exists(): return load_audio(p)
    subprocess.run([sys.executable, "-m", "piper", "-m", a.voice, "--length-scale", str(a.speed), "--sentence-silence", "0.25", "-f", str(p)],
                   input=text.encode(), check=True, capture_output=True)
    return load_audio(p)

# ---------------- timeline ----------------
CARD, TITLE, ENDCARD, GAP, XF = 3.4, 4.2, 14.0, 0.55, 0.8
voice, caps, shots, overlays, hits, chapters = [], [], [], [], [], []
T = 0.6
def add_shot(vis, t0, t1):
    if shots and shots[-1]["vis"] == vis and abs(shots[-1]["t1"] - t0) < 0.01: shots[-1]["t1"] = t1
    else: shots.append({"vis": vis, "t0": t0, "t1": t1})
for si, sec in enumerate(spec["sections"]):
    if sec["num"] > 0:
        chapters.append((T, f'{sec["num"]}. {sec["title"]}'))
        overlays.append({"k": "card", "t0": T, "t1": T + CARD, "num": sec["num"], "title": sec["title"]}); hits.append(("boom", T))
        add_shot(("black",), T, T + CARD); T += CARD
    for bi, b in enumerate(sec["beats"]):
        x = tts(b["say"], f"{si:02d}_{bi:02d}"); d = len(x) / SR
        t0 = T + 0.15; voice.append((t0, x))
        dur = d + GAP + 0.15
        if b.get("verse"):
            need = len(b["verse"]["text"].split()) / 2.6 + 2.2
            dur = max(dur, need)
            overlays.append({"k": "verse", "t0": T + 0.2, "t1": T + dur - 0.1, **b["verse"]})
        if b.get("map"): vis = ("map", json.dumps(b["map"], sort_keys=True))
        else: vis = ("img", b["img"])
        add_shot(vis, T, T + dur)
        if not b.get("verse"): caps.append({"t0": t0, "t1": t0 + d, "text": b["say"]})
        T += dur
    if sec["num"] == 0:  # title card after the hook
        chapters.append((0.0, "Intro"))
        overlays.append({"k": "title", "t0": T, "t1": T + TITLE, "text": spec["title"]}); hits.append(("boom", T))
        add_shot(("black",), T, T + TITLE); T += TITLE
overlays.append({"k": "end", "t0": T, "t1": T + ENDCARD}); add_shot(("img", "end_road"), T, T + ENDCARD); T += ENDCARD
TOTAL = T if not a.preview else min(T, a.preview)
for s in shots: s["t0x"] = max(0, s["t0"] - XF / 2); s["t1x"] = s["t1"] + XF / 2
print(f"timeline {T/60:.1f} min, {len(shots)} shots, {len(caps)} captions", flush=True)

# ---------------- assets ----------------
def cover(im, w, h):
    ih, iw = im.shape[:2]; s = max(w / iw, h / ih)
    im = cv2.resize(im, (int(iw * s + .5), int(ih * s + .5)), interpolation=cv2.INTER_AREA if s < 1 else cv2.INTER_CUBIC)
    y, x = (im.shape[0] - h) // 2, (im.shape[1] - w) // 2
    return im[y:y + h, x:x + w]
PW, PH = int(W * 1.22), int(H * 1.22)
_img = {}
missing = set()
def placeholder(iid):
    rng = np.random.default_rng(int(hashlib.md5(iid.encode()).hexdigest()[:8], 16))
    yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32)
    cx, cy = rng.uniform(.3, .7) * PW, rng.uniform(.25, .55) * PH
    r = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / PW
    base = np.clip(1.1 - r * 1.6, 0, 1)[..., None]
    col = np.array([40, 70, 110], np.float32) * (1 - base) + np.array([120, 190, 235], np.float32) * base  # BGR warm
    im = Image.fromarray(cv2.cvtColor(col.astype(np.uint8), cv2.COLOR_BGR2RGB)).filter(ImageFilter.GaussianBlur(8))
    d = ImageDraw.Draw(im)
    d.text((PW * .14, PH * .14), "DRAFT  ·  IMAGE " + iid, font=font("Cinzel.ttf", 38, 700), fill=(255, 245, 220))
    prompt = spec["images"].get(iid, "")
    d.multiline_text((PW * .14, PH * .14 + 60 * U), "\n".join(wrap_px(prompt, font("EBGaramond.ttf", 30), PW * .6)), font=font("EBGaramond.ttf", 30), fill=(255, 240, 210), spacing=6)
    return cv2.cvtColor(np.array(im), cv2.COLOR_RGB2BGR)
def get_img(iid):
    if iid not in _img:
        im = None
        for ext in ("png", "jpg", "jpeg", "webp"):
            p = ASSETS / f"{iid}.{ext}"
            if p.exists(): im = cv2.imread(str(p), cv2.IMREAD_COLOR); break
        if im is None: missing.add(iid); im = placeholder(iid)
        _img[iid] = cover(im, PW, PH)
        if len(_img) > 6: _img.pop(next(iter(_img)))
    return _img[iid]

def wrap_px(text, f, maxw):
    out, line = [], ""
    for w_ in text.split():
        t = (line + " " + w_).strip()
        if f.getlength(t) > maxw and line: out.append(line); line = w_
        else: line = t
    if line: out.append(line)
    return out

# ---------------- map ----------------
LON0, LON1, LAT0, LAT1 = 31.0, 36.6, 29.9, 33.6
MW = 5200; MH = int(MW * (LAT1 - LAT0) / ((LON1 - LON0) * math.cos(math.radians(31.8))))
def mp(lat, lon): return ((lon - LON0) / (LON1 - LON0) * MW, (LAT1 - lat) / (LAT1 - LAT0) * MH)
PLACES = {"Nazareth": (32.70, 35.30), "Cana": (32.75, 35.34), "Capernaum": (32.88, 35.575), "Bethlehem": (31.705, 35.20),
          "Jerusalem": (31.778, 35.235), "Jericho": (31.86, 35.46), "Bethany": (31.77, 35.26), "Jordan": (31.84, 35.55),
          "Gaza": (31.50, 34.46), "Egypt": (30.75, 32.25)}
VIA = {("Bethlehem", "Egypt"): [(31.5, 34.5), (31.12, 33.8)], ("Egypt", "Nazareth"): [(31.12, 33.8), (31.6, 34.6), (32.3, 35.0)],
       ("Nazareth", "Jordan"): [(32.4, 35.52), (32.0, 35.52)], ("Capernaum", "Jordan"): [(32.6, 35.57), (32.1, 35.53)]}
COAST = [(33.6, 35.27), (33.27, 35.19), (32.93, 35.07), (32.83, 34.95), (32.5, 34.89), (32.05, 34.75), (31.67, 34.55), (31.52, 34.43),
         (31.29, 34.24), (31.13, 33.8), (31.15, 33.1), (31.26, 32.3), (31.52, 31.85), (31.45, 31.0)]
GALILEE = [(32.89, 35.59), (32.87, 35.64), (32.80, 35.65), (32.71, 35.62), (32.72, 35.57), (32.78, 35.52), (32.84, 35.53), (32.88, 35.55)]
DEAD = [(31.78, 35.47), (31.77, 35.53), (31.70, 35.56), (31.55, 35.585), (31.40, 35.58), (31.30, 35.56), (31.25, 35.53), (31.18, 35.50), (31.08, 35.48), (31.02, 35.44), (31.08, 35.39), (31.20, 35.40), (31.35, 35.41), (31.50, 35.42), (31.65, 35.44)]
JORDAN = [(32.71, 35.57), (32.6, 35.56), (32.45, 35.56), (32.3, 35.53), (32.15, 35.53), (32.0, 35.52), (31.9, 35.54), (31.77, 35.52)]
FOCUS = {"judea": (31.55, 31.98, 34.95, 35.6), "galilee": (32.6, 33.0, 35.1, 35.75), "land": (31.2, 33.0, 34.6, 35.9), "wide": (30.4, 33.2, 31.6, 36.1)}
REGIONS = [("GALILEE", 32.92, 35.25), ("SAMARIA", 32.2, 35.02), ("JUDEA", 31.55, 35.0), ("MEDITERRANEAN SEA", 32.4, 33.6), ("EGYPT", 30.35, 32.6)]
_MAP = None
def base_map():
    global _MAP
    if _MAP is not None: return _MAP
    rng = np.random.default_rng(3)
    noise = cv2.GaussianBlur(rng.normal(0, 1, (MH // 8, MW // 8)).astype(np.float32), (0, 0), 2)
    noise = cv2.resize(noise, (MW, MH))[..., None]
    land = np.clip(np.array([150, 196, 222], np.float32) + noise * 9, 0, 255)       # parchment (BGR)
    sea = np.clip(np.array([110, 120, 104], np.float32) + noise * 6, 0, 255)        # muted ink sea
    mask = np.zeros((MH, MW), np.uint8)
    poly = [mp(*p) for p in COAST] + [mp(LAT0, LON0), mp(LAT0, LON1), mp(LAT1, LON1)]
    cv2.fillPoly(mask, [np.int32(poly)], 255)
    m = cv2.GaussianBlur(mask, (0, 0), 3).astype(np.float32)[..., None] / 255
    img = (sea * (1 - m) + land * m).astype(np.uint8)
    for lake in (GALILEE, DEAD):
        cv2.fillPoly(img, [np.int32(smooth([mp(*p) for p in lake + lake[:3]])[40:-40])], (104, 116, 100), cv2.LINE_AA)
    cv2.polylines(img, [np.int32(smooth([mp(*p) for p in JORDAN]))], False, (104, 116, 100), 7, cv2.LINE_AA)
    cv2.polylines(img, [np.int32(poly[:len(COAST)])], False, (70, 90, 105), 4, cv2.LINE_AA)
    pil = Image.fromarray(cv2.cvtColor(img, cv2.COLOR_BGR2RGB)); d = ImageDraw.Draw(pil)
    _MAP = cv2.cvtColor(np.array(pil), cv2.COLOR_RGB2BGR)
    return _MAP
def label_img(text, size, col):
    def fn():
        f = font("Cinzel.ttf", size, 700); w_ = int(f.getlength(text) + 40 * U); h_ = int(size * U * 1.8)
        im = Image.new("RGBA", (w_, h_), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.text((w_ / 2, h_ / 2), text, font=f, fill=col + (255,), anchor="mm", stroke_width=max(1, int(3 * U)), stroke_fill=(236, 220, 186, 200) if sum(col) < 400 else (60, 50, 40, 160))
        return im
    return rgba(("lbl", text, size), fn)
def paste_lbl(fr, im, x, y, anchor, alpha=1.0):
    w_, h_ = im.size
    x0 = int(x - w_ / 2) if anchor == "m" else (int(x - 6 * U) if anchor == "l" else int(x - w_ + 6 * U)); y0 = int(y - h_ / 2)
    if x0 < 0 or y0 < 0 or x0 + w_ > W or y0 + h_ > H: return fr
    return blend_rgba(fr, im, alpha, (x0, y0))
LSIDE = {"Bethlehem": "r", "Nazareth": "r", "Jerusalem": "r", "Jericho": "r", "Jordan": "l", "Cana": "l", "Capernaum": "l", "Egypt": "m", "Gaza": "r"}
def route_pts(names):
    pts = []
    for i, n in enumerate(names):
        if i: pts += VIA.get((names[i - 1], n), [])
        pts.append(PLACES[n])
    return smooth([mp(*p) for p in pts])
def smooth(P):
    P = np.array(P, np.float32); out = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for t in np.linspace(0, 1, 40, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(P[-1]); return np.array(out, np.float32)
def map_frame(m, k):
    bm = base_map(); m = json.loads(m)
    la0, la1, lo0, lo1 = FOCUS.get(m.get("focus", "land"))
    x0, y0 = mp(la1, lo0); x1, y1 = mp(la0, lo1)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    s = min(W / (x1 - x0), H / (y1 - y0)) * (1.0 + 0.07 * ease(k))
    M = np.float32([[s, 0, W / 2 - cx * s], [0, s, H / 2 - cy * s]])
    fr = cv2.warpAffine(bm, M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    names = m.get("route") or []
    if len(names) > 1:
        P = route_pts(names); P = P * s + M[:, 2]
        n = max(2, int(len(P) * min(1, ease(min(1, k / 0.7)))))
        cv2.polylines(fr, [np.int32(P[:n] * 4)], False, (40, 30, 20), int(14 * U), cv2.LINE_AA, shift=2)
        cv2.polylines(fr, [np.int32(P[:n] * 4)], False, (70, 165, 222), int(7 * U), cv2.LINE_AA, shift=2)
        hx, hy = P[n - 1]; cv2.circle(fr, (int(hx), int(hy)), int(13 * U), (230, 245, 255), -1, cv2.LINE_AA)
    for name, la, lo in REGIONS:
        x, y = np.float32(mp(la, lo)) * s + M[:, 2]
        fr = paste_lbl(fr, label_img(name, 30, (205, 210, 192) if name == "MEDITERRANEAN SEA" else (100, 72, 44)), x, y, "m", .9)
    for name, la, lo in (("SEA OF GALILEE", 32.82, 35.66), ("DEAD SEA", 31.42, 35.6)):
        x, y = np.float32(mp(la, lo)) * s + M[:, 2]
        fr = paste_lbl(fr, label_img(name, 22, (70, 86, 92)), x, y, "l", .9)
    hot = set((m.get("show") or []) + names)
    for nm in PLACES:
        if nm in ("Gaza", "Bethany") or (nm == "Egypt" and "Egypt" not in hot): continue
        x, y = np.float32(mp(*PLACES[nm])) * s + M[:, 2]
        if nm != "Egypt": cv2.circle(fr, (int(x), int(y)), int(8 * U), (40, 28, 20), -1, cv2.LINE_AA)
        if nm in hot:
            ph = (k * 2.5) % 1
            cv2.circle(fr, (int(x), int(y)), int((14 + 40 * ph) * U), (70, 165, 222), max(1, int(4 * U * (1 - ph))), cv2.LINE_AA)
        txt = "BAPTISM SITE" if nm == "Jordan" else nm.upper()
        side = LSIDE.get(nm, "l"); off = 16 * U if side == "l" else (-16 * U if side == "r" else 0)
        fr = paste_lbl(fr, label_img(txt, 34 if nm in hot else 24, (40, 26, 16)), x + off, y, side, 1 if nm in hot else .75)
    return fr

# ---------------- text overlays (PIL RGBA, cached) ----------------
_txt = {}
def rgba(key, fn):
    if key not in _txt: _txt[key] = fn()
    return _txt[key]
def shadow_text(size_wh, draw_fn):
    im = Image.new("RGBA", size_wh, (0, 0, 0, 0)); draw_fn(ImageDraw.Draw(im), (0, 0, 0, 200))
    sh = im.filter(ImageFilter.GaussianBlur(6 * U)); im2 = Image.new("RGBA", size_wh, (0, 0, 0, 0)); draw_fn(ImageDraw.Draw(im2), None)
    return Image.alpha_composite(sh, im2)
def card_img(num, title):
    def fn():
        def dr(d, sh):
            c1 = sh or GOLD; c2 = sh or CREAM
            d.text((W / 2, H / 2 - 70 * U), f"CHAPTER {ROMAN[num]}", font=font("Cinzel.ttf", 34, 700), fill=c1, anchor="mm")
            d.line((W / 2 - 220 * U, H / 2 - 30 * U, W / 2 - 40 * U, H / 2 - 30 * U), fill=c1, width=max(1, int(2 * U)))
            d.line((W / 2 + 40 * U, H / 2 - 30 * U, W / 2 + 220 * U, H / 2 - 30 * U), fill=c1, width=max(1, int(2 * U)))
            d.text((W / 2, H / 2 + 50 * U), title.upper(), font=font("Cinzel.ttf", 96, 600), fill=c2, anchor="mm")
        return shadow_text((W, H), dr)
    return rgba(("card", num), fn)
def title_img(text):
    def fn():
        f = font("Cinzel.ttf", 110, 700); lines = wrap_px(text.upper(), f, W * .8)
        def dr(d, sh):
            for i, l in enumerate(lines):
                d.text((W / 2, H / 2 + (i - (len(lines) - 1) / 2) * 130 * U), l, font=f, fill=sh or CREAM, anchor="mm")
            d.text((W / 2, H / 2 + (len(lines) / 2) * 130 * U + 30 * U), "AS TOLD IN THE FOUR GOSPELS", font=font("Cinzel.ttf", 30, 600), fill=sh or GOLD, anchor="mm")
        return shadow_text((W, H), dr)
    return rgba(("title", text), fn)
def verse_img(text, ref):
    def fn():
        f = font("CormorantItalic.ttf", 80, 600); lines = wrap_px("“" + text + "”", f, W * .7)
        lh = 100 * U; top = H / 2 - (len(lines) * lh) / 2 - 20 * U
        def dr(d, sh):
            for i, l in enumerate(lines):
                d.text((W / 2, top + i * lh), l, font=f, fill=sh or CREAM, anchor="mt")
            d.text((W / 2, top + len(lines) * lh + 36 * U), "—  " + ref.upper() + "  (KJV)", font=font("Cinzel.ttf", 32, 700), fill=sh or GOLD, anchor="mt")
        return shadow_text((W, H), dr)
    return rgba(("verse", ref, text), fn)
def end_img():
    def fn():
        def dr(d, sh):
            d.text((W / 2, 200 * U), "NEXT", font=font("Cinzel.ttf", 34, 700), fill=sh or GOLD, anchor="mm")
            d.text((W / 2, 290 * U), spec.get("next", "THE GOSPEL OF MARK").upper(), font=font("Cinzel.ttf", 84, 600), fill=sh or CREAM, anchor="mm")
        return shadow_text((W, H), dr)
    return rgba(("end",), fn)
CAPF = font("EBGaramond.ttf", 46, 600)
def cap_chunks(c):
    words = c["text"].split(); chunks, cur = [], []
    for w_ in words:
        cur.append(w_)
        if CAPF.getlength(" ".join(cur)) > W * .62 or w_[-1] in ".?!" and len(cur) > 3: chunks.append(cur); cur = []
    if cur: chunks.append(cur)
    tot = sum(len(" ".join(x)) for x in chunks); t = c["t0"]; out = []
    for x in chunks:
        d = (c["t1"] - c["t0"]) * len(" ".join(x)) / tot; out.append((t, t + d, " ".join(x))); t += d
    return out
CAPS = [x for c in caps for x in cap_chunks(c)]
def cap_img(text):
    def fn():
        def dr(d, sh): d.text((W / 2, H - 110 * U), text, font=CAPF, fill=sh or (250, 246, 236), anchor="mm", stroke_width=0)
        return shadow_text((W, H), dr)
    return rgba(("cap", text), fn)

_crop = {}
def blend_rgba(fr, im, alpha, pos=(0, 0)):
    if alpha <= 0.003: return fr
    if id(im) not in _crop:
        arr = np.asarray(im); ys, xs = np.nonzero(arr[..., 3] > 0); c = None
        if len(ys):
            y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            sub = arr[y0:y1, x0:x1]; c = (y0, x0, np.ascontiguousarray(sub[..., 2::-1]).astype(np.float32), sub[..., 3:4].astype(np.float32) / 255)
        _crop[id(im)] = c
    c = _crop[id(im)]
    if c is None: return fr
    y0, x0, rgb, al = c; y0 += pos[1]; x0 += pos[0]; h_, w_ = rgb.shape[:2]
    al = al * alpha; reg = fr[y0:y0 + h_, x0:x0 + w_]
    fr[y0:y0 + h_, x0:x0 + w_] = (reg * (1 - al) + rgb * al).astype(np.uint8)
    return fr

# ---------------- look ----------------
LUT = np.clip(np.stack([np.arange(256) * 0.93, np.arange(256) * 0.99 + 2, np.arange(256) * 1.04 + 6], 1), 0, 255).astype(np.uint8)  # warm (BGR)
DUST = np.random.default_rng(9).uniform(0, 1, (36, 4))
def ease(k): k = min(1, max(0, k)); return k * k * (3 - 2 * k)
MOVES = ["in", "left", "out", "right", "in_up", "left", "out", "right"]
def img_frame(iid, k, idx):
    src = get_img(iid); mv = MOVES[idx % len(MOVES)]; e = ease(k) * .85 + k * .15
    s0, s1, dx0, dx1, dy0, dy1 = {"in": (1.0, 1.12, 0, 0, 0, 0), "out": (1.12, 1.0, 0, 0, 0, 0), "left": (1.06, 1.08, .06, -.06, 0, 0),
                                  "right": (1.06, 1.08, -.06, .06, 0, 0), "in_up": (1.0, 1.12, 0, 0, .04, -.04)}[mv]
    s = (s0 + (s1 - s0) * e) * W / PW
    ox = (dx0 + (dx1 - dx0) * e) * W; oy = (dy0 + (dy1 - dy0) * e) * H
    M = np.float32([[s, 0, W / 2 - PW / 2 * s + ox], [0, s, H / 2 - PH / 2 * s + oy]])
    return cv2.warpAffine(src, M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
def shot_frame(sh, t, idx):
    k = (t - sh["t0x"]) / max(.01, sh["t1x"] - sh["t0x"]); v = sh["vis"]
    if v[0] == "black": return np.zeros((H, W, 3), np.uint8)
    if v[0] == "map": return map_frame(v[1], k)
    return img_frame(v[1], k, idx)

def frame(t, fi):
    act = [(i, s) for i, s in enumerate(shots) if s["t0x"] <= t < s["t1x"]]
    if not act: fr = np.zeros((H, W, 3), np.uint8)
    else:
        i, s = act[0]; fr = shot_frame(s, t, i)
        if len(act) > 1:
            j, s2 = act[1]; al = ease((t - s2["t0x"]) / XF)
            fr = cv2.addWeighted(fr, 1 - al, shot_frame(s2, t, j), al, 0)
    for o in overlays:
        if not (o["t0"] <= t < o["t1"]): continue
        k = t - o["t0"]; rem = o["t1"] - t; al = min(1, k / .6, rem / .5)
        if o["k"] == "verse":
            small = cv2.resize(fr, (W // 8, H // 8)); bl = cv2.resize(cv2.GaussianBlur(small, (0, 0), 2), (W, H))
            dim = min(1, k / .5, rem / .4)
            fr = cv2.addWeighted(fr, 1 - .85 * dim, (bl * .45).astype(np.uint8), .85 * dim, 0)
            fr = blend_rgba(fr, verse_img(o["text"], o["ref"]), ease(min(1, (k - .2) / .8)) * min(1, rem / .4))
        elif o["k"] == "card": fr = blend_rgba(fr, card_img(o["num"], o["title"]), al)
        elif o["k"] == "title": fr = blend_rgba(fr, title_img(o["text"]), al)
        elif o["k"] == "end":
            fr = cv2.convertScaleAbs(fr, alpha=1 - .55 * min(1, k / 1.5))
            fr = blend_rgba(fr, end_img(), min(1, k / 1.2))
    if not a.nocaps:
        for c0, c1, txt in CAPS:
            if c0 <= t < c1 and not any(o["k"] in ("verse", "card", "title") and o["t0"] <= t < o["t1"] for o in overlays):
                fr = blend_rgba(fr, cap_img(txt), min(1, (t - c0) / .12, (c1 - t) / .12)); break
    # grade: warm LUT, vignette, dust motes, grain
    fr = cv2.LUT(fr, LUT.reshape(256, 1, 3))
    for dx, dy, sp, r in DUST:
        x = ((dx + t * .01 * (sp - .5)) % 1) * W; y = ((dy - t * .006 * (.5 + sp)) % 1) * H
        cv2.circle(fr, (int(x), int(y)), int((1 + r * 2.2) * U), (200, 225, 240), -1, cv2.LINE_AA)
    return fr

# ---------------- audio ----------------
def music(n):
    t = np.arange(n) / SR; out = np.zeros(n, np.float32)
    prog = [(50, 57, 62, 65), (46, 53, 58, 62), (41, 48, 53, 57), (48, 55, 60, 64)]  # Dm Bb F C (midi)
    L = 9.0
    for ci in range(int(n / SR / L) + 2):
        notes = prog[ci % 4]; a0 = int(ci * L * SR); a1 = min(n, int((ci * L + L + 3) * SR))
        if a0 >= n: break
        tt = t[a0:a1] - ci * L; env = np.clip(tt / 2.5, 0, 1) * np.clip((L + 3 - tt) / 3, 0, 1)
        seg = np.zeros(a1 - a0, np.float32)
        for m in notes:
            fq = 440 * 2 ** ((m - 69) / 12)
            for det in (-.12, 0, .12): seg += np.sin(2 * np.pi * fq * (1 + det / 100) * tt) * (.5 if m < 52 else .25)
        out[a0:a1] += seg * env * .05
    out += np.sin(2 * np.pi * 36.71 * t) * .025  # low D drone
    for dly, g in ((0.11, .35), (0.23, .25), (0.37, .18)):  # cheap reverb
        d = int(dly * SR); out[d:] += out[:-d] * g
    return out
def boom(n):
    t = np.arange(n) / SR; return (np.sin(2 * np.pi * (48 * np.exp(-t * 3)) * t) * np.exp(-t * 2.2) * .5).astype(np.float32)

def main():
    if a.stills:
        for ts in a.stills.split(","):
            t = float(ts); cv2.imwrite(str(Path(a.out).with_suffix("")) + f"_{t:g}.jpg", frame(t, 0))
        print("stills", a.stills); return
    N = int(TOTAL * SR) + SR
    v = np.zeros(N, np.float32)
    for t0, x in voice:
        i = int(t0 * SR)
        if i < N: v[i:i + len(x)] += x[:N - i]
    env = np.convolve(np.abs(v), np.ones(4410) / 4410, "same"); env = np.clip(env * 25, 0, 1)
    duck = 1 - .6 * np.convolve(env, np.ones(8820) / 8820, "same")
    mus = music(N) * duck
    for kind, t0 in hits:
        i = int(t0 * SR); b = boom(SR * 2)[:max(0, N - i)]; mus[i:i + len(b)] += b
    mix = np.clip(v * .9 + mus, -1, 1)
    fade = int(3 * SR); mix[-fade:] *= np.linspace(1, 0, fade)
    wav = tmp / "mix.wav"
    with wave.open(str(wav), "w") as w_: w_.setnchannels(1); w_.setsampwidth(2); w_.setframerate(SR); w_.writeframes((mix * 32767).astype(np.int16).tobytes())
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", str(wav),
                            "-vf", "vignette=angle=0.55,noise=alls=2:allf=t", "-c:v", "libx264", "-preset", "veryfast", "-crf", "21", "-maxrate", "14M", "-bufsize", "28M", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-shortest",
                            "-movflags", "+faststart", a.out], stdin=subprocess.PIPE)
    nf = int(TOTAL * FPS)
    for fi in range(nf):
        t = fi / FPS; fr = frame(t, fi)
        if t < .6: fr = cv2.convertScaleAbs(fr, alpha=t / .6)
        if t > TOTAL - 2: fr = cv2.convertScaleAbs(fr, alpha=max(0, (TOTAL - t) / 2))
        enc.stdin.write(fr.tobytes())
        if fi % (FPS * 30) == 0: print(f"  {t/60:.1f}/{TOTAL/60:.1f} min", flush=True)
    enc.stdin.close(); enc.wait()
    chap = [{"t": round(t, 1), "label": l} for t, l in sorted(chapters)]
    Path(a.out).with_suffix(".json").write_text(json.dumps({"duration": round(TOTAL, 1), "chapters": chap, "missing_images": sorted(missing)}, indent=1))
    print("done", a.out, f"{TOTAL/60:.2f} min", "missing images:", len(missing))

if __name__ == "__main__":
    main()
