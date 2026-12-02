import json, math, random, subprocess, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance

W, H, FPS = 1080, 1920, 30
SPEED = 1.2           # voice speed-up; all script times are divided by this
D = 'wrapped/'.replace('wrapped/', '')
FB = '/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf'
FA = [f for f in __import__('glob').glob('/usr/share/fonts/truetype/google-fonts/ofl/anton/*.ttf')][0]
font = lambda p, s: ImageFont.truetype(p, s)

words = json.load(open('words.json'))
words = [w for w in words if not w['text'].startswith('[') and not w['text'].endswith(']')]
for w in words:
    w['s'] = w['start'] / SPEED; w['e'] = w['end'] / SPEED
    w['t'] = w['text'].strip('"').upper()
TOTAL = 46.96 / SPEED + 1.0
NF = int(TOTAL * FPS)
T = lambda x: x / SPEED

IM = {k: Image.open(f's_{k}.jpg').convert('RGB') for k in
      ['wide', 'kidclose', 'mom', 'teacher', 'grandpa', 'kidphone', 'kidshock', 'brayden', 'roof', 'micro', 'excited', 'smug', 'final']}

# shots: (start, end, image, zoom0, zoom1, cx_offset_px, cy_offset_px, fx)
SH = [
    (0.0, 3.55, 'wide', 1.0, 1.18, 0, 0, ''),
    (3.55, 4.9, 'kidclose', 1.35, 1.5, 0, -60, 'punch'),
    (4.9, 8.0, 'mom', 1.15, 1.3, 0, -40, 'punch'),
    (8.0, 10.75, 'teacher', 1.15, 1.3, 0, -40, 'punch'),
    (10.75, 14.0, 'grandpa', 1.15, 1.3, 0, -50, 'punch'),
    (14.0, 16.4, 'kidphone', 1.2, 1.45, 0, -60, 'punch'),
    (16.4, 21.6, 'brayden', 1.05, 1.3, 0, -40, 'punch shake'),
    (21.6, 23.9, 'kidshock', 1.15, 1.3, 0, -60, 'punch shake'),
    (23.9, 24.85, 'roof', 1.2, 1.35, 0, -60, 'punch'),
    (24.85, 26.6, 'kidshock', 1.35, 1.6, 0, -70, 'punch freeze'),
    (26.6, 31.75, 'kidclose', 1.2, 1.4, 0, -40, 'punch'),
    (31.75, 38.6, 'micro', 1.05, 1.35, 30, -20, 'punch'),
    (38.6, 41.6, 'excited', 1.15, 1.4, 0, -60, 'punch shake'),
    (41.6, 43.15, 'final', 1.3, 1.45, 0, -60, 'punch'),
    (43.15, 44.2, 'smug', 1.25, 1.45, 0, -60, 'punch shake'),
    (44.2, 48.2, 'final', 1.35, 1.6, 0, -40, 'punch'),
]
SH = [(T(a), T(b) if b < 47.5 else TOTAL + 1, *r) for a, b, *r in SH]

def frame_bg(t):
    for (a, b, k, z0, z1, ox, oy, fx) in SH:
        if a <= t < b: break
    p = (t - a) / max(1e-3, (b - a))
    e = 1 - (1 - p) ** 2
    z = z0 + (z1 - z0) * e
    if 'punch' in fx and t - a < 0.16:
        z *= 1 + 0.12 * (1 - (t - a) / 0.16)
    im = IM[k]; iw, ih = im.size
    cw, ch = ih * 9 / 16 / z, ih / z
    cx, cy = iw / 2 + ox, ih / 2 + oy
    if 'shake' in fx:
        r = random.Random(int(t * FPS)); cx += r.uniform(-9, 9) / z; cy += r.uniform(-9, 9) / z
    cy = min(max(cy, ch / 2), ih - ch / 2); cx = min(max(cx, cw / 2), iw - cw / 2)
    out = im.resize((W, H), Image.LANCZOS, box=(cx - cw / 2, cy - ch / 2, cx + cw / 2, cy + ch / 2))
    out = ImageEnhance.Color(out).enhance(1.18)
    out = ImageEnhance.Contrast(out).enhance(1.06)
    if 'freeze' in fx:
        out = Image.blend(out, Image.new('RGB', (W, H), (150, 210, 255)), 0.38)
    return out, k, a

# ---------- drawing helpers ----------
def stroke_text(d, xy, txt, f, fill, sw=10, anchor='mm', sf=(0, 0, 0)):
    d.text(xy, txt, font=f, fill=fill, anchor=anchor, stroke_width=sw, stroke_fill=sf)

def pop_scale(t, t0, dur=0.28):
    if t < t0: return 0
    x = min(1, (t - t0) / dur)
    c1 = 1.70158; c3 = c1 + 1
    return 1 + c3 * (x - 1) ** 3 + c1 * (x - 1) ** 2

def paste_scaled(base, layer, cx, cy, s):
    if s <= 0.01: return
    w, h = layer.size
    L = layer.resize((max(1, int(w * s)), max(1, int(h * s))), Image.LANCZOS)
    base.alpha_composite(L, (int(cx - L.width / 2), int(cy - L.height / 2)))

def card(title, big, c1, c2, sub=None, icon=None, w=820, h=470):
    L = Image.new('RGBA', (w + 40, h + 40), (0, 0, 0, 0))
    sh = Image.new('RGBA', L.size, (0, 0, 0, 0)); ImageDraw.Draw(sh).rounded_rectangle((26, 30, w + 26, h + 30), 46, fill=(0, 0, 0, 150))
    L.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
    g = Image.new('RGBA', (w, h)); gd = ImageDraw.Draw(g)
    for y in range(h):
        k = y / h; gd.line([(0, y), (w, y)], fill=tuple(int(c1[i] * (1 - k) + c2[i] * k) for i in range(3)) + (255,))
    m = Image.new('L', (w, h), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), 46, fill=255)
    L.paste(g, (20, 20), m)
    d = ImageDraw.Draw(L)
    d.rounded_rectangle((20, 20, w + 19, h + 19), 46, outline=(0, 0, 0), width=8)
    d.text((70, 62), title, font=font(FB, 40), fill=(255, 255, 255, 235))
    fs = 104
    while font(FA, fs).getlength(big) > w - 110 and fs > 40: fs -= 4
    lines = [big]
    if fs < 70 and ' ' in big:
        ws = big.split(); mid = len(ws) // 2; lines = [' '.join(ws[:mid]), ' '.join(ws[mid:])]; fs = 96
        while max(font(FA, fs).getlength(l) for l in lines) > w - 110: fs -= 4
    y0 = 140 if len(lines) == 1 else 120
    for i, l in enumerate(lines):
        stroke_text(d, (70, y0 + i * (fs + 4)), l, font(FA, fs), (255, 255, 255), 8, anchor='la')
    if sub: d.text((70, h - 40), sub, font=font(FB, 34), fill=(255, 255, 255, 220))
    if icon: icon(d, w - 90, 92)
    return L

def note_icon(d, x, y):
    d.ellipse((x - 34, y + 6, x - 4, y + 30), fill=(255, 255, 255)); d.rectangle((x - 8, y - 40, x - 2, y + 18), fill=(255, 255, 255)); d.polygon([(x - 2, y - 40), (x + 26, y - 30), (x + 26, y - 16), (x - 2, y - 26)], fill=(255, 255, 255))

def paw_icon(d, x, y):
    d.ellipse((x - 26, y - 4, x + 26, y + 38), fill=(255, 255, 255))
    for dx, dy in [(-34, -22), (-12, -40), (12, -40), (34, -22)]: d.ellipse((x + dx - 11, y + dy - 13, x + dx + 11, y + dy + 13), fill=(255, 255, 255))

CARDS = {
    'mom': card("MOM'S WRAPPED", 'TOP 1% LULLABY LISTENER', (255, 95, 162), (142, 92, 247), 'Most played: Rock-a-bye Baby', note_icon),
    'teacher': card("TEACHER'S WRAPPED", 'TOP ARTIST: RAIN SOUNDS', (47, 123, 255), (22, 184, 166), '1,204 hours of drizzle', note_icon),
    'grandpa': card("GRANDPA'S WRAPPED", '#1 SONG: MICROWAVE BEEP', (255, 184, 30), (255, 61, 110), 'Played 9,000 times', note_icon),
    'cat': card("THE CAT'S WRAPPED", 'TOP ARTIST: THE CAN OPENER', (40, 40, 60), (110, 70, 200), 'Listened every single dinner', paw_icon),
    'ready': card('NEW', 'YOUR WRAPPED IS READY!', (47, 191, 95), (22, 140, 90), 'Tap to open', note_icon),
}
# reveal card with Brayden's face
def reveal_card():
    L = card('YOUR TOP ARTIST', ' ', (20, 20, 30), (235, 50, 70), '600 hours listened', None, 820, 640)
    sm = IM['smug']; iw, ih = sm.size
    face = sm.crop((iw / 2 - 210, 210, iw / 2 + 210, 560)).resize((420, 350), Image.LANCZOS)
    m = Image.new('L', face.size, 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, 419, 349), 30, fill=255)
    L.paste(face, (220, 120), m)
    d = ImageDraw.Draw(L); d.rounded_rectangle((220, 120, 640, 470), 30, outline=(0, 0, 0), width=8)
    stroke_text(d, (430, 540), 'BRAYDEN', font(FA, 110), (255, 61, 80), 10)
    return L
CARDS['reveal'] = reveal_card()

def phone_screen(txt, spinner_t):
    L = Image.new('RGBA', (520, 900), (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    d.rounded_rectangle((10, 10, 510, 890), 70, fill=(18, 18, 24), outline=(0, 0, 0), width=10)
    d.rounded_rectangle((40, 40, 480, 860), 50, fill=(30, 30, 40))
    d.text((260, 330), txt, font=font(FB, 52), fill=(235, 235, 245), anchor='mm')
    a = (spinner_t * 360) % 360
    d.arc((200, 440, 320, 560), a, a + 270, fill=(150, 150, 170), width=12)
    return L

def install_bar(n, p):
    L = Image.new('RGBA', (860, 300), (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    d.rounded_rectangle((10, 10, 850, 290), 40, fill=(255, 255, 255), outline=(0, 0, 0), width=8)
    d.text((60, 50), 'Reinstalling...', font=font(FB, 52), fill=(20, 20, 30))
    d.rounded_rectangle((60, 150, 800, 200), 25, fill=(220, 224, 235))
    d.rounded_rectangle((60, 150, 60 + max(50, 740 * p), 200), 25, fill=(47, 191, 95))
    stroke_text(d, (770, 80), f'x{n}', font(FA, 90), (255, 61, 80), 8, anchor='mm')
    return L

def micro_counter(n):
    L = Image.new('RGBA', (560, 260), (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    d.rounded_rectangle((10, 10, 550, 250), 34, fill=(30, 30, 36), outline=(0, 0, 0), width=8)
    d.rounded_rectangle((40, 40, 330, 220), 20, fill=(15, 60, 40))
    d.text((185, 130), f'{n:02d}', font=font(FA, 130), fill=(80, 255, 140), anchor='mm')
    for i in range(3):
        for j in range(3): d.rounded_rectangle((370 + j * 55, 50 + i * 60, 410 + j * 55, 90 + i * 60), 8, fill=(200, 200, 210))
    return L

def soup():
    L = Image.new('RGBA', (520, 420), (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    d.chord((40, 120, 480, 400), 0, 180, fill=(255, 255, 255), outline=(0, 0, 0), width=10)
    d.ellipse((50, 200, 470, 270), fill=(255, 140, 40), outline=(0, 0, 0), width=8)
    for x in (170, 260, 350):
        d.arc((x - 30, 40, x + 30, 120), 90, 270, fill=(255, 255, 255), width=12); d.arc((x - 30, 0, x + 30, 80), 270, 90, fill=(255, 255, 255), width=12)
    return L
SOUP = soup()

def overlays(base, t):
    d = ImageDraw.Draw(base)
    def show(name, a, b, cy=400):
        if T(a) <= t < T(b): paste_scaled(base, CARDS[name], W / 2, cy, pop_scale(t, T(a)))
    show('mom', 5.3, 8.0); show('teacher', 8.3, 10.75); show('grandpa', 11.1, 14.0)
    if T(15.25) <= t < T(16.4): paste_scaled(base, phone_screen('Come back later.', t), W / 2, 760, pop_scale(t, T(15.25)) * 0.95)
    if T(18.4) <= t < T(21.6):  # breaking news lower third
        s = pop_scale(t, T(18.4))
        L = Image.new('RGBA', (1080, 230), (0, 0, 0, 0)); ld = ImageDraw.Draw(L)
        ld.rectangle((0, 20, 1080, 150), fill=(220, 20, 40)); ld.rectangle((0, 150, 1080, 215), fill=(255, 255, 255))
        stroke_text(ld, (540, 85), 'BREAKING NEWS', font(FA, 110), (255, 255, 255), 0)
        ld.text((540, 183), 'THIS KID HAS NO MUSIC', font=font(FB, 46), fill=(20, 20, 30), anchor='mm')
        paste_scaled(base, L, W / 2, 330, s)
    if T(21.9) <= t < T(23.9):
        p = (t - T(21.9)) / (T(23.9) - T(21.9)); n = min(11, 1 + int(p * 11)); q = (p * 11) % 1
        paste_scaled(base, install_bar(n, q), W / 2, 430, pop_scale(t, T(21.9)))
    if T(24.85) <= t < T(26.6):
        stroke_text(d, (W / 2, 380), 'INSIDE THE FREEZER', font(FA, 96), (190, 235, 255), 10)
    show('cat', 28.6, 31.75)
    if T(33.3) <= t < T(36.3):
        p = (t - T(33.3)) / (T(36.0) - T(33.3)); n = min(40, 1 + int(p * 40))
        paste_scaled(base, micro_counter(n), W / 2, 420, pop_scale(t, T(33.3)))
        if int(t * 12) % 2 == 0: stroke_text(d, (W / 2 + 230, 270), 'BEEP!', font(FA, 80), (255, 207, 58), 8)
    if T(37.2) <= t < T(38.6): paste_scaled(base, SOUP, W / 2, 520, pop_scale(t, T(37.2)))
    show('ready', 40.1, 41.6)
    if T(41.6) <= t < T(44.2): paste_scaled(base, CARDS['reveal'], W / 2, 640, pop_scale(t, T(41.6)))
    if T(45.5) <= t:
        stroke_text(d, (W / 2, 470), '600 HOURS', font(FA, 150), (255, 207, 58), 12)

# ---------- captions ----------
RED = {'EXCEPT', 'ME.', 'NOTHING.', 'BRAYDEN.', 'MUSIC!', 'NO', 'BREAKING', 'NEWS!', 'LATER.'}
YEL = {'MICROWAVE', 'CAT', '11', '600', 'HOURS.', '40', 'SOUP.', 'READY.', '1%', 'LULLABY', 'RAIN', 'BEEP.', 'OPENER.'}
groups = []; cur = []
for w in words:
    cur.append(w)
    if len(cur) >= 3 or w['t'][-1] in '.!?,:' or w['t'] in RED:
        groups.append(cur); cur = []
if cur: groups.append(cur)

def captions(base, t):
    g = None
    for gr in groups:
        if gr[0]['s'] - 0.05 <= t < (gr[-1]['e'] + 0.25): g = gr
    if not g: return
    d = ImageDraw.Draw(base); f = font(FB, 92)
    txts = [w['t'] for w in g]; widths = [f.getlength(x) for x in txts]; sp = 26
    tot = sum(widths) + sp * (len(txts) - 1); x = W / 2 - tot / 2; y = 1380
    for w, wd in zip(g, widths):
        col = (255, 61, 80) if w['t'] in RED else (255, 207, 58) if w['t'] in YEL else (255, 255, 255)
        active = w['s'] <= t
        s = 1.0
        if active and t - w['s'] < 0.12: s = 1.15
        fs = int(92 * s)
        stroke_text(d, (x + wd / 2, y), w['t'], font(FB, fs), col if active else (255, 255, 255, 140), 12)
        x += wd + sp

# ---------- render video ----------
cmd = ['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '19', '-pix_fmt', 'yuv420p', 'video.mp4']
pr = subprocess.Popen(cmd, stdin=subprocess.PIPE)
for i in range(NF):
    t = i / FPS
    bg, k, a = frame_bg(t)
    base = bg.convert('RGBA')
    overlays(base, t); captions(base, t)
    pr.stdin.write(base.convert('RGB').tobytes())
pr.stdin.close(); pr.wait()
json.dump({'total': TOTAL, 'cuts': [s[0] for s in SH]}, open('meta.json', 'w'))
print('frames', NF, 'dur', TOTAL)
