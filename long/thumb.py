"""Split-contrast long-form thumbnail from real video frames (no AI images).
usage: python3 long/thumb.py LEFT.jpg RIGHT.jpg "LEFT STAMP" "RIGHT STAMP" out.jpg [--top "BIG TEXT"]
Left = before (warm), right = after (cold), jagged split, DAY-style stamps top corners (format from Jeff's 12-06 reference)."""
import sys, argparse
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance, ImageOps
ap = argparse.ArgumentParser(); ap.add_argument("left"); ap.add_argument("right"); ap.add_argument("ls"); ap.add_argument("rs"); ap.add_argument("out")
ap.add_argument("--top", default=""); ap.add_argument("--full", action="store_true", help="scene frames (sky, ground): fill each side with the frame instead of keying a subject out of black space")
a = ap.parse_args()
W, H = 1280, 720
FONT = "/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf"
def font(s):
    try: return ImageFont.truetype(FONT, s)
    except Exception: return ImageFont.load_default()
def subject(path, icy):
    im = Image.open(path).convert("RGB")
    w, h = im.size; s = int(h * .66); cx, cy = w // 2, int(h * .40)
    im = im.crop((cx - s // 2, cy - s // 2, cx + s // 2, cy + s // 2)).resize((640, 640), Image.LANCZOS)
    lum = im.convert("L")
    alpha = lum.point(lambda v: 0 if v < 14 else min(255, (v - 14) * 12))  # key out the black of space
    alpha = alpha.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(2))
    if icy:
        im = ImageEnhance.Brightness(im).enhance(2.6)
        im = Image.blend(im, Image.new("RGB", im.size, (200, 235, 255)), .45)
    else:
        im = ImageEnhance.Color(ImageEnhance.Contrast(im).enhance(1.2)).enhance(1.35)
    im.putalpha(alpha)
    return im
bg = Image.new("RGB", (W, H))
L = Image.linear_gradient("L").rotate(90).resize((W, H))
warm = Image.composite(Image.new("RGB", (W, H), (255, 120, 20)), Image.new("RGB", (W, H), (255, 210, 60)), L)
cold = Image.composite(Image.new("RGB", (W, H), (10, 20, 70)), Image.new("RGB", (W, H), (40, 120, 220)), L)
mask = Image.new("L", (W, H), 0); d = ImageDraw.Draw(mask)
# jagged lightning split slightly right of centre
pts = [(W * .52, 0), (W * .47, H * .33), (W * .55, H * .38), (W * .46, H * .70), (W * .53, H * .74), (W * .48, H)]
d.polygon([(0, 0)] + pts + [(0, H)], fill=255)
bg = Image.composite(warm, cold, mask)
def fill(path, side_x, zoom=1.6, fx=.5, fy=.3):
    """frame scaled by zoom, its focus point (fx, fy) (the subject) placed at the centre of its half"""
    im = Image.open(path).convert("RGB"); w, h = im.size; s = max(W / w, H / h) * zoom
    im = im.resize((int(w * s), int(h * s)), Image.LANCZOS)
    out = Image.new("RGB", (W, H)); out.paste(im, (int(side_x - im.width * fx), int(H * .5 - im.height * fy)))
    return ImageEnhance.Color(ImageEnhance.Contrast(out).enhance(1.15)).enhance(1.3)
if a.full:
    bg = Image.composite(fill(a.left, W * .25, 1.15, .5, .45), fill(a.right, W * .75, 1.4, .5, .38), mask).convert("RGBA")
    li = ri = None
else:
    li, ri = subject(a.left, False), subject(a.right, True)
if li is not None:
    L_ = Image.new("RGBA", (W, H)); L_.paste(li, (-10, 70), li)
    R_ = Image.new("RGBA", (W, H)); R_.paste(ri, (W - 640, 70), ri)
    bg = bg.convert("RGBA")
    bg.alpha_composite(Image.composite(L_, Image.new("RGBA", (W, H)), mask))
    bg.alpha_composite(Image.composite(R_, Image.new("RGBA", (W, H)), ImageOps.invert(mask)))
bg = bg.convert("RGB")
d = ImageDraw.Draw(bg)
d.line(pts, fill=(255, 255, 255), width=10, joint="curve")
def stamp(text, xy, fill, anchor):
    f = font(110); d.text(xy, text, font=f, fill=fill, anchor=anchor, stroke_width=10, stroke_fill=(0, 0, 0))
stamp(a.ls, (34, 18), (255, 255, 255), "la"); stamp(a.rs, (W - 34, 18), (255, 255, 255), "ra")
if a.top:
    f = font(120); d.text((W // 2, H - 30), a.top, font=f, fill=(255, 214, 58), anchor="md", stroke_width=12, stroke_fill=(0, 0, 0))
bg.save(a.out, quality=92)
print("thumb", a.out)
