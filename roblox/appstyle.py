"""Jeff's ORIGINAL slideshow look (his 185K / 58K posts, Dec 2026):
cover = real vibe photo (square) + TikTok text boxes; each game = a Roblox mobile app game page
(dark UI: icon, name, creator, maturity, thumbnail carousel, stats, Description, play bar) with a
TikTok text box caption + emoji; Jeff's own game is slide 2 with a "Fan Fav" tag; end slide = the same photo.
Christmas posts: green boxes + yellow pill. Normal posts: white boxes + red pill.
"""
import os, io, json, urllib.request, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

D = os.path.dirname(os.path.abspath(__file__))
FD = os.path.join(D, "fonts")
def F(n, s): return ImageFont.truetype(os.path.join(FD, n), s)
W, H = 1080, 1300
BG = (26, 27, 31); BAR = (18, 17, 23); BLUE = (53, 95, 255); PILL = (44, 46, 54)
THEMES = {
    "xmas": dict(box=(121, 193, 93), txt=(255, 255, 255), pill=(231, 193, 70), ptxt=(255, 255, 255)),
    "plain": dict(box=(255, 255, 255), txt=(10, 10, 10), pill=(233, 64, 72), ptxt=(255, 255, 255)),
}

_c = {}
def get(url):
    if url not in _c: _c[url] = urllib.request.urlopen(url, timeout=30).read()
    return _c[url]
def jget(url, data=None):
    req = urllib.request.Request(url, data=json.dumps(data).encode() if data else None, headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req, timeout=30).read())
def pic(url): return Image.open(io.BytesIO(get(url))).convert("RGB")

# ---------- Apple emoji ----------
def _is_em(ch):
    o = ord(ch)
    return o >= 0x1F000 or 0x2600 <= o <= 0x27BF or 0x2B00 <= o <= 0x2BFF or o in (0x2122, 0x2139, 0x231A, 0x231B, 0x23F0, 0x23F3, 0x2194, 0x2195, 0x21A9, 0x2934, 0x2935, 0x3030, 0x00A9, 0x00AE, 0x203C, 0x2049, 0x24C2, 0x25B6, 0x25C0, 0x23E9, 0x23EA, 0x23ED, 0x23EF)
def segs(text):
    out, i = [], 0
    while i < len(text):
        ch = text[i]
        if _is_em(ch):
            j = i + 1
            while j < len(text) and (text[j] in "️‍" or 0x1F3FB <= ord(text[j]) <= 0x1F3FF or (text[j - 1] == "‍" and _is_em(text[j]))):
                j += 1
            out.append(("e", text[i:j])); i = j
        else:
            j = i
            while j < len(text) and not _is_em(text[j]): j += 1
            out.append(("t", text[i:j])); i = j
    return out
def emoji(seq, size):
    codes = [f"{ord(c):x}" for c in seq]
    p = os.path.join(D, "em", "apple", "-".join(codes) + ".png")
    if not os.path.exists(p):
        os.makedirs(os.path.dirname(p), exist_ok=True)
        tries = ["-".join(codes), "-".join(c for c in codes if c != "fe0f"), "-".join(codes) + "-fe0f"]
        for t in tries:
            try:
                b = get(f"https://cdn.jsdelivr.net/npm/emoji-datasource-apple@15.1.2/img/apple/64/{t}.png")
                open(p, "wb").write(b); break
            except Exception: pass
    if not os.path.exists(p): return None
    return Image.open(p).convert("RGBA").resize((size, size), Image.LANCZOS)
def tw(d, text, font):
    return sum(font.size * 1.12 if k == "e" else d.textlength(v, font=font) for k, v in segs(text))
def draw_text(base, xy, text, font, fill):
    d = ImageDraw.Draw(base); x, y = xy
    for k, v in segs(text):
        if k == "e":
            e = emoji(v, int(font.size * 1.0))
            if e: base.alpha_composite(e, (int(x + font.size * 0.06), int(y + font.size * 0.08)))
            x += font.size * 1.12
        else:
            d.text((x, y), v, font=font, fill=fill); x += d.textlength(v, font=font)
    return x

def wrap(d, text, font, maxw):
    lines, cur = [], ""
    for wd in text.split():
        t = (cur + " " + wd).strip()
        if tw(d, t, font) <= maxw or not cur: cur = t
        else: lines.append(cur); cur = wd
    if cur: lines.append(cur)
    return lines

def tikbox(base, text, cx, cy, size, bg, fg, maxw=900, r=16, padx=22, pady=10):
    """TikTok 'background' text: one rounded box per line, centred, lines touching."""
    d = ImageDraw.Draw(base); f = F("tts_cond500.ttf", size)
    lines = wrap(d, text, f, maxw); lh = int(size * 1.18) + pady * 2 - 6
    y = cy - lh * len(lines) / 2
    for ln in lines:
        w = tw(d, ln, f); x0 = cx - w / 2 - padx
        d.rounded_rectangle((x0, y, x0 + w + padx * 2, y + lh), r, fill=bg)
        y += lh
    y = cy - lh * len(lines) / 2
    for ln in lines:
        w = tw(d, ln, f); draw_text(base, (cx - w / 2, y + pady - size * 0.02), ln, f, fg); y += lh
    return cy + lh * len(lines) / 2

def tag(base, text, cx, cy, size, bg, fg, angle=0):
    d0 = ImageDraw.Draw(base); f = F("tts_cond500.ttf", size)
    w = int(tw(d0, text, f)) + 36; h = int(size * 1.35)
    t = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(t)
    d.rounded_rectangle((0, 0, w - 1, h - 1), 12, fill=bg); draw_text(t, (18, size * 0.1), text, f, fg)
    if angle: t = t.rotate(angle, expand=True, resample=Image.BICUBIC)
    base.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))

def rmask(w, h, r):
    m = Image.new("L", (w, h), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), r, fill=255); return m
def fit(im, w, h):
    s = max(w / im.width, h / im.height); im = im.resize((int(im.width * s + .5), int(im.height * s + .5)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2; return im.crop((x, y, x + w, y + h))

# ---------- Roblox data ----------
def game_info(uid):
    g = jget(f"https://games.roblox.com/v1/games?universeIds={uid}")["data"][0]
    try:
        a = jget("https://apis.roblox.com/experience-guidelines-api/experience-guidelines/get-age-recommendation", {"universeId": str(uid)})
        mat = a["ageRecommendationDetails"]["summary"]["ageRecommendation"]["displayNameWithHeaderShort"]
    except Exception: mat = "Maturity: Minimal"
    try:
        v = jget(f"https://games.roblox.com/v1/games/votes?universeIds={uid}")["data"][0]
        like = round(100 * v["upVotes"] / max(1, v["upVotes"] + v["downVotes"]))
    except Exception: like = 90
    ic = jget(f"https://thumbnails.roblox.com/v1/games/icons?universeIds={uid}&size=256x256&format=Png&isCircular=false")["data"][0]["imageUrl"]
    th = jget(f"https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds={uid}&countPerUniverse=5&defaults=true&size=768x432&format=Png&isCircular=false")["data"][0]
    ths = [t["imageUrl"] for t in th["thumbnails"] if t.get("imageUrl")]
    return dict(name=g["name"], creator=g["creator"]["name"], verified=g["creator"].get("hasVerifiedBadge"), mat=mat,
                like=like, playing=g.get("playing", 0), icon=ic, thumbs=ths, events=False)

def kfmt(n):
    return f"{n/1000:.1f}K".replace(".0K", "K") if n >= 1000 else str(n)

def badge(d, x, y, s):
    d.ellipse((x, y, x + s, y + s), fill=(61, 126, 255))
    d.line((x + s * .28, y + s * .52, x + s * .45, y + s * .68, x + s * .74, y + s * .34), fill="white", width=max(2, s // 7))

# ---------- slides ----------
def slide_game(g, caption, theme, fanfav=False, label="Description", seed=0):
    rnd = random.Random(seed)
    T = THEMES[theme]
    im = Image.new("RGBA", (W, H), BG + (255,)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((W / 2 - 36, 12, W / 2 + 36, 20), 4, fill=(70, 72, 80))           # sheet handle
    # header: icon + name + creator + maturity
    ic = fit(pic(g["icon"]), 150, 150); im.paste(ic, (52, 72), rmask(150, 150, 26))
    nf, cf, mf = F("bs_semibold.otf", 48), F("bs_regular.otf", 38), F("bs_regular.otf", 34)
    name = g["name"]
    nl = wrap(d, name, nf, 800)[:2]
    y = 82
    for ln in nl: draw_text(im, (236, y), ln, nf, (245, 245, 247)); y += 58
    y += 6
    d.text((236, y), g["creator"], font=cf, fill=(205, 207, 212))
    if g["verified"]: badge(d, 236 + d.textlength(g["creator"], font=cf) + 10, y + 8, 32)
    y += 52
    d.text((236, y), g["mat"], font=mf, fill=(205, 207, 212))
    # thumbnail carousel
    ty = max(300, y + 70); tw_, th_ = 976, 549
    shot = fit(pic(g["thumbs"][0] if g["thumbs"] else g["icon"]), tw_, th_)
    im.paste(shot, (52, ty), rmask(tw_, th_, 26))
    n = max(2, min(5, len(g["thumbs"])))
    dx = W / 2 - (n * 22 + 26) / 2; dy = ty + th_ - 46
    for i in range(n):
        if i == 0: d.rounded_rectangle((dx, dy, dx + 48, dy + 12), 6, fill=(255, 255, 255)); dx += 62
        else: d.ellipse((dx, dy, dx + 12, dy + 12), fill=(255, 255, 255, 200)); dx += 22
    # stats pills (mostly covered by the caption, like the real screenshots)
    sy = ty + th_ + 44; pf = F("bs_medium.otf", 30); px = 30
    for t in [f"\U0001F44D  {g['like']}%", f"{kfmt(max(g['playing'], 12))} active", "\U0001F514  Notify", "☆  Fav"]:
        w = d.textlength(t, font=pf) + 56
        d.rounded_rectangle((px, sy, px + w, sy + 70), 35, fill=PILL); draw_text(im, (px + 28, sy + 17), t, pf, (225, 226, 230)); px += w + 18
    import math
    sx, scy, R = px - 18 - d.textlength("      Fav", font=pf) - 28 + 22, sy + 35, 15
    pts = [(sx + (R if k % 2 == 0 else R * .45) * math.sin(k * math.pi / 5), scy - (R if k % 2 == 0 else R * .45) * math.cos(k * math.pi / 5)) for k in range(10)]
    d.polygon(pts, outline=(225, 226, 230), width=3)
    ly = sy + 150
    d.text((52, ly), label, font=F("bs_bold.otf", 44), fill=(245, 245, 247))
    # bottom bar
    by = H - 150
    d.rectangle((0, by, W, H), fill=BAR)
    d.ellipse((60, by + 52, 120, by + 112), outline=(225, 226, 230), width=5)
    for k in range(3): d.ellipse((76 + k * 12, by + 79, 82 + k * 12, by + 85), fill=(225, 226, 230))
    ax = 190; d.rounded_rectangle((ax + 8, by + 50, ax + 34, by + 76), 7, outline=(225, 226, 230), width=5)
    d.line((ax, by + 112, ax + 8, by + 82, ax + 34, by + 82), fill=(225, 226, 230), width=5)
    d.polygon([(ax + 38, by + 92), (ax + 58, by + 102), (ax + 38, by + 112)], fill=(225, 226, 230))
    d.rounded_rectangle((312, by + 22, W - 32, by + 138), 16, fill=BLUE)
    cx, cy = (312 + W - 32) / 2, by + 80
    d.polygon([(cx - 22, cy - 30), (cx + 30, cy), (cx - 22, cy + 30)], fill="white")
    # TikTok caption box over the stats row
    cs = 54
    while cs > 42 and tw(d, caption, F("tts_cond500.ttf", cs)) > 900: cs -= 2
    end = tikbox(im, caption, W / 2 + rnd.randint(-20, 20), sy + 36, cs, T["box"], T["txt"], maxw=990)
    if fanfav:
        if theme == "xmas": tag(im, "Fan Fav \U0001F3F7️", W / 2 - 40, end + 28, 40, T["pill"], T["ptxt"])
        else: tag(im, "Fan Fav \U0001F3F7️", W / 2 + 10, end + 34, 40, T["pill"], T["ptxt"], angle=14)
    return im.convert("RGB")

def slide_photo(photo, main, sub, theme, size=1080):
    T = THEMES[theme]
    im = fit(Image.open(photo).convert("RGB"), size, size).convert("RGBA")
    end = tikbox(im, main, size / 2, size * 0.43, 54, T["box"], T["txt"], maxw=720, padx=18, pady=8)
    tikbox(im, sub, size / 2, end + 34, 38, T["pill"], T["ptxt"], maxw=720, padx=14, pady=4)
    return im.convert("RGB")

def build(spec, outdir):
    """spec: {theme, photo, cover, games:[{uid, cap}], end?}. First game = Jeff's (Fan Fav)."""
    os.makedirs(outdir, exist_ok=True)
    th = spec["theme"]; files = []
    s = slide_photo(spec["photo"], spec["cover"], "Save + Follow for more \U0001F3F7️", th); p = f"{outdir}/s00.jpg"; s.save(p, quality=90); files.append(p)
    for i, gm in enumerate(spec["games"]):
        g = game_info(gm["uid"])
        s = slide_game(g, gm["cap"], th, fanfav=(i == 0) or gm.get("fav", False), label=gm.get("label", "Description"), seed=i)
        p = f"{outdir}/s{i+1:02d}.jpg"; s.save(p, quality=90); files.append(p)
    s = slide_photo(spec["photo"], spec.get("end", "Drop game suggestions in the comments \U0001F4E9"), "Save + Follow for more \U0001F3F7️", th)
    p = f"{outdir}/s{len(spec['games'])+1:02d}.jpg"; s.save(p, quality=90); files.append(p)
    return files
