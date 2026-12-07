"""Split-contrast long-form thumbnail from real video frames (no AI images).
usage: python3 long/thumb.py LEFT.jpg RIGHT.jpg "LEFT STAMP" "RIGHT STAMP" out.jpg [--top "BIG TEXT"]
Left = before (warm), right = after (cold), jagged split, DAY-style stamps top corners (format from Jeff's 12-06 reference)."""
import sys, argparse
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance, ImageOps
ap = argparse.ArgumentParser(); ap.add_argument("left"); ap.add_argument("right"); ap.add_argument("ls"); ap.add_argument("rs"); ap.add_argument("out")
ap.add_argument("--top", default=""); a = ap.parse_args()
W, H = 1280, 720
FONT = "/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf"
def font(s):
    try: return ImageFont.truetype(FONT, s)
    except Exception: return ImageFont.load_default()
def subject(path, tint, boost):
    im = Image.open(path).convert("RGB")
    w, h = im.size; s = int(h * .78); cx, cy = w // 2, int(h * .40)
    im = im.crop((cx - s // 2, cy - s // 2, cx + s // 2, cy + s // 2)).resize((700, 700), Image.LANCZOS)
    im = ImageEnhance.Contrast(im).enhance(1.25); im = ImageEnhance.Color(im).enhance(boost); im = ImageEnhance.Brightness(im).enhance(1.15)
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
li, ri = subject(a.left, None, 1.35), subject(a.right, None, .8)
cm = Image.new("L", (700, 700), 0); ImageDraw.Draw(cm).ellipse((40, 40, 660, 660), fill=255); cm = cm.filter(ImageFilter.GaussianBlur(6))
lp = Image.new("RGB", (W, H)); lp.paste(li, (-40, 60)); lm = Image.new("L", (W, H)); lm.paste(cm, (-40, 60))
rp = Image.new("RGB", (W, H)); rp.paste(ri, (W - 640, 60)); rm = Image.new("L", (W, H)); rm.paste(cm, (W - 640, 60))
bg.paste(lp, (0, 0), Image.composite(lm, Image.new("L", (W, H)), mask))
bg.paste(rp, (0, 0), Image.composite(rm, Image.new("L", (W, H)), ImageOps.invert(mask)))
d = ImageDraw.Draw(bg)
d.line(pts, fill=(255, 255, 255), width=10, joint="curve")
def stamp(text, xy, fill, anchor):
    f = font(110); d.text(xy, text, font=f, fill=fill, anchor=anchor, stroke_width=10, stroke_fill=(0, 0, 0))
stamp(a.ls, (34, 18), (255, 255, 255), "la"); stamp(a.rs, (W - 34, 18), (255, 255, 255), "ra")
if a.top:
    f = font(120); d.text((W // 2, H - 30), a.top, font=f, fill=(255, 214, 58), anchor="md", stroke_width=12, stroke_fill=(0, 0, 0))
bg.save(a.out, quality=92)
print("thumb", a.out)
