"""Bible channel thumbnail: painting from the video + dark left gradient + 2 lines of Cinzel (gold small line, cream big line).
usage: python3 bible/thumb.py <painting.png> "<LINE 1>" "<LINE 2>" out.jpg"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
src, l1, l2, out = sys.argv[1:5]
W, H = 1280, 720
im = Image.open(src).convert("RGB")
s = max(W / im.width, H / im.height); im = im.resize((int(im.width * s + .5), int(im.height * s + .5)), Image.LANCZOS)
x0 = int((im.width - W) * .65); y0 = (im.height - H) // 2
im = im.crop((x0, y0, x0 + W, y0 + H))
im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.15)).enhance(1.12)
grad = Image.linear_gradient("L").rotate(90).resize((W, H))            # dark on the left
shade = Image.new("RGB", (W, H), (8, 6, 4)); im = Image.composite(shade, im, grad.point(lambda v: int(v * .82)))
F = Path.home() / ".fonts"
def font(n, sz, wg):
    f = ImageFont.truetype(str(F / n), sz)
    try: f.set_variation_by_axes([wg])
    except Exception: pass
    return f
d = ImageDraw.Draw(im)
f1, f2 = font("Cinzel.ttf", 64, 700), font("Cinzel.ttf", 128, 800)
words = l2.split(); lines2, cur = [], ""
for w in words:
    t = (cur + " " + w).strip()
    if f2.getlength(t) > W * .58 and cur: lines2.append(cur); cur = w
    else: cur = t
lines2.append(cur)
y = H / 2 - (70 + len(lines2) * 132) / 2
sh = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ds = ImageDraw.Draw(sh)
for dd, col1, col2 in ((ds, (0, 0, 0, 230), (0, 0, 0, 230)), (None, None, None)):
    if dd is None:
        im.paste(sh.filter(ImageFilter.GaussianBlur(8)), (0, 0), sh.filter(ImageFilter.GaussianBlur(8))); dd = d; col1, col2 = (226, 186, 104), (246, 238, 220)
    dd.text((70, y), l1.upper(), font=f1, fill=col1)
    for i, l in enumerate(lines2): dd.text((64, y + 76 + i * 132), l.upper(), font=f2, fill=col2)
im.save(out, quality=92); print(out)
