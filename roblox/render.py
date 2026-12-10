import io, os, json, urllib.request
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

W, H = 1080, 1920
D = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(D, "out"); os.makedirs(OUT, exist_ok=True)
FB = "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf"
FS = "/usr/share/fonts/opentype/inter/Inter-Bold.otf"
FR = "/usr/share/fonts/opentype/inter/Inter-SemiBold.otf"
def F(p, s): return ImageFont.truetype(p, s)
GOLD = (255, 212, 59)

# Safe zone for TikTok photo mode (1080x1920): top 150 (tabs), bottom 430 (caption/nav),
# right rail x>930 from y 820 to 1500. Keep everything inside x 60..900 below y 820.
SAFE = dict(top=170, bottom=1490, left=60, right_low=900, right_high=1020, rail_top=820)

GAMES = [
 ("[{1f3af}] SNIPED", "10778519033", "brand new FPS my friend put me onto. genuinely so fun, everyone's playing it rn. highly recommend", "1f525"),
 ("Roll for Cars", "10770028830", "roll for rare cars and build your dream garage. way too addicting", None),
 ("Kick for Footballers", "10777424285", "kick to pull footballers. pulling a legendary feels insane", None),
 ("Deep Fishing", "10526853622", "chill fishing until the deep sea fish show up. they're actually scary", None),
 ("Build a Brick Set", "10772775125", "build brick sets piece by piece. weirdly relaxing", None),
 ("Don't Let Sheldon Be Late", "10774789440", "get sheldon to work on time. way harder than it sounds", None),
 ("Throw a Friend for Monsters", "10774497765", "launch your friend and catch monsters. pure chaos with friends", None),
 ("DON'T BRAKE", "10777400233", "no brakes. just send it and pray", None),
 ("Run a Restaurant!", "9970645639", "run your own restaurant and get rich. perfect when you're bored", None),
 ("Prospecting!", "7629331599", "dig for gold and rare ores. the grind is so worth it", None),
]
THUMBS = json.load(open(os.path.join(D, "thumbs.json")))
_cache = {}
def img(url):
    if url not in _cache:
        _cache[url] = Image.open(io.BytesIO(urllib.request.urlopen(url, timeout=30).read())).convert("RGB")
    return _cache[url]
def emoji(code, size):
    return Image.open(os.path.join(D, "em", code + ".png")).convert("RGBA").resize((size, size), Image.LANCZOS)

def cover(im, w, h):
    r = max(w / im.width, h / im.height)
    im = im.resize((int(im.width * r + .5), int(im.height * r + .5)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))

def bg(url):
    b = cover(img(url), W, H).filter(ImageFilter.GaussianBlur(28))
    return ImageEnhance.Brightness(b).enhance(0.5).convert("RGBA")

def rmask(w, h, r):
    m = Image.new("L", (w, h), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), r, fill=255); return m

def shot(base, url, x, y, w):
    h = int(w * 9 / 16); s = 6
    ImageDraw.Draw(base).rounded_rectangle((x - s, y - s, x + w + s, y + h + s), 34, fill="white")
    base.paste(cover(img(url), w, h), (x, y), rmask(w, h, 28))
    return y + h

def wrap(d, text, font, maxw):
    lines, cur = [], ""
    for wd in text.split():
        t = (cur + " " + wd).strip()
        if d.textlength(t, font=font) <= maxw: cur = t
        else: lines.append(cur); cur = wd
    if cur: lines.append(cur)
    return lines

import re as _re
def _segs(ln):
    return [p for p in _re.split(r'(\{[0-9a-f]+\})', ln) if p]
def _w(d, ln, font):
    return sum(int(font.size*1.05)+8 if p.startswith('{') else d.textlength(p, font=font) for p in _segs(ln))
def tik(base, lines, cy, font, box, txt, pad=(26, 12), gap=0, em=None):
    """TikTok-style text boxes, one rounded box per line, centred at x=480 (left of the rail)."""
    d = ImageDraw.Draw(base)
    lh = font.size + pad[1] * 2 + gap
    y = cy - lh * len(lines) // 2
    for i, ln in enumerate(lines):
        tw = _w(d, ln, font)
        ew = int(font.size * 1.05) + 10 if (em and i == len(lines) - 1) else 0
        bw = tw + ew + pad[0] * 2
        x0 = SAFE["left"] + (SAFE["right_low"] - SAFE["left"] - bw) / 2
        if box: d.rounded_rectangle((x0, y, x0 + bw, y + font.size + pad[1] * 2), 18, fill=box)
        cx = x0 + pad[0]
        for p in _segs(ln):
            if p.startswith('{'):
                e = emoji(p[1:-1], int(font.size * 1.05)); base.alpha_composite(e, (int(cx + 4), int(y + pad[1] - font.size * 0.02))); cx += int(font.size*1.05)+8
            else:
                d.text((cx, y + pad[1] - font.size * 0.08), p, font=font, fill=txt); cx += d.textlength(p, font=font)
        if ew:
            e = emoji(em, int(font.size * 1.05))
            base.alpha_composite(e, (int(x0 + pad[0] + tw + 10), int(y + pad[1] - font.size * 0.02)))
        y += lh
    return y

def slide_game(n, g):
    name, uid, cap, em = g
    th = THUMBS[uid]
    base = bg(th[0])
    gold = n == 1
    f1 = F(FB, 66 if len(name) < 22 else 54)
    y = tik(base, [f"{n}. {name}"], 290, f1, GOLD if gold else "white", (17, 17, 17))
    d = ImageDraw.Draw(base)
    f2 = F(FS, 40)
    lines = wrap(d, cap, f2, 740)
    y = tik(base, lines, y + 30 + (f2.size + 24) * len(lines) // 2, f2, (0, 0, 0, 200), "white", pad=(22, 12), gap=4, em=em)
    w = 760; x = 480 - w // 2
    y2 = max(y + 40, 580)
    y2 = shot(base, th[0], x, y2, w) + 32
    shot(base, th[1 % len(th)], x, y2, w)
    return base

def slide_cover():
    base = bg(THUMBS[GAMES[0][1]][0])
    f = F(FB, 84)
    y = tik(base, ["10 roblox games", "to play when", "you're bored"], 420, f, "white", (17, 17, 17), gap=6, em="1f971")
    cw, chh, gx = 250, 250, 12
    x0 = SAFE["left"] + (SAFE["right_low"] - SAFE["left"] - (cw * 3 + gx * 2)) // 2
    for i in range(6):
        r, c = divmod(i, 3)
        u = THUMBS[GAMES[i][1]][0]
        x, yy = x0 + c * (cw + gx), y + 50 + r * (chh + gx)
        ImageDraw.Draw(base).rounded_rectangle((x - 4, yy - 4, x + cw + 4, yy + chh + 4), 26, fill="white")
        base.paste(cover(img(u), cw, chh), (x, yy), rmask(cw, chh, 22))
    tik(base, ["#1 is actually crazy"], y + 50 + 2 * chh + gx + 110, F(FB, 60), GOLD, (17, 17, 17), em="1f633")
    return base

def slide_end():
    th = THUMBS[GAMES[0][1]]
    base = bg(th[1])
    y = tik(base, ["which one are you", "playing first?"], 330, F(FB, 80), "white", (17, 17, 17), gap=6, em="1f447")
    y = tik(base, ["(play [{1f3af}] SNIPED first trust)"], y + 60, F(FS, 46), (0, 0, 0, 200), "white")
    w = 760; x = 480 - w // 2
    y2 = shot(base, th[0], x, y + 40, w) + 40
    tik(base, ["search  [{1f3af}] SNIPED  on Roblox"], y2 + 30, F(FB, 44), GOLD, (17, 17, 17))
    return base

if __name__ == "__main__":
    slides = [slide_cover()] + [slide_game(i + 1, g) for i, g in enumerate(GAMES)] + [slide_end()]
    for i, s in enumerate(slides):
        s.convert("RGB").save(os.path.join(OUT, f"slide{i:02d}.png"), optimize=True)
    print(len(slides), "slides")
