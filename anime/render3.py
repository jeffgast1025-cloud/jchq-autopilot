"""Render v2: song-driven edit. Beat cuts, punch-ins, shake, flash/whip on chosen cuts,
isolated voice lines layered over the song (ducked), kinetic lyric words, watermark.
usage: render2.py plan.json"""
import json, sys, os, subprocess, random, tempfile, hashlib
import numpy as np, soundfile as sf

P = json.load(open(sys.argv[1])); HERE = os.path.dirname(os.path.abspath(__file__))
FPS, SR = 30, 48000
FMT = P.get('format', 'letterbox')
if FMT == 'horizontal': W, H, FW, FH, FY = 1920, 1080, 1920, 1080, 0
elif FMT == 'vertical': W, H, FW, FH, FY = 1080, 1920, 1080, 1920, 0
else: W, H, FW, FH, FY = 1080, 1920, 1080, 608, P.get('frameY', 656)
L = {'horizontal': dict(word=470, cap=905, hook=200, mark=(1890, 1050, 3), wsize=190, csize=58),
     'vertical':   dict(word=820, cap=1300, hook=470, mark=(40, 1185, 4), wsize=190, csize=66),
     'letterbox':  dict(word=FY+FH//2, cap=FY+FH+70, hook=FY-120, mark=(W-18, FY+FH-12, 3), wsize=170, csize=46)}[FMT]
import cv2
def barfrac(path, t):
    cap = cv2.VideoCapture(path); cap.set(cv2.CAP_PROP_POS_MSEC, t*1000); ok, f = cap.read()
    if not ok: return 0
    g = cv2.cvtColor(f, cv2.COLOR_BGR2GRAY); rows = g.mean(1); n = 0
    while n < len(rows)//3 and rows[n] < 10 and rows[-1-n] < 10: n += 1
    return n/len(rows)
def focus(path, t):
    """horizontal focus 0..1 for a 9:16 crop: saliency + skin/face-ish weighting on one frame"""
    cap = cv2.VideoCapture(path); cap.set(cv2.CAP_PROP_POS_MSEC, t*1000); ok, f = cap.read()
    if not ok: return .5
    sm = cv2.resize(f, (320, 180)); sal = cv2.saliency.StaticSaliencySpectralResidual_create(); ok, m = sal.computeSaliency(sm)
    m = cv2.GaussianBlur((m*255).astype('float32'), (0, 0), 9); col = m.sum(0); col = col/(col.sum()+1e-6)
    x = float((col*np.arange(320)).sum()/320); return min(.79, max(.21, x))
tmp = tempfile.mkdtemp(prefix='edit2-'); src = P['sources']; rnd = random.Random(P.get('seed', 3))
VCACHE = os.path.join(HERE, 'vcache'); os.makedirs(VCACHE, exist_ok=True)

def run(a):
    r = subprocess.run(a, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    if r.returncode: raise SystemExit(r.stderr[-1500:])

def wav(path, s, e, ch=2):
    f = f"{tmp}/{hashlib.md5(f'{path}{s}{e}'.encode()).hexdigest()}.wav"
    run(['ffmpeg', '-y', '-ss', str(s), '-t', str(e - s), '-i', path, '-vn', '-ac', str(ch), '-ar', str(SR), f])
    x, _ = sf.read(f, dtype='float32'); return x if x.ndim > 1 else np.stack([x, x], 1)

def isolate(path, s, e):
    """dialogue only (show music removed) via demucs, cached"""
    key = hashlib.md5(f'{path}{s}{e}'.encode()).hexdigest(); out = f"{VCACHE}/{key}.wav"
    if not os.path.exists(out):
        f = f"{tmp}/v_{key}.wav"
        run(['ffmpeg', '-y', '-ss', str(s - .3), '-t', str(e - s + .6), '-i', path, '-vn', '-ac', '2', '-ar', '44100', f])
        run(['python3', '-m', 'demucs', '--two-stems', 'vocals', '-n', 'htdemucs', '-o', f"{tmp}/dm", f])
        run(['ffmpeg', '-y', '-i', f"{tmp}/dm/htdemucs/v_{key}/vocals.wav", '-ss', '0.3', '-t', str(e - s), '-ar', str(SR), '-ac', '2', out])
    x, _ = sf.read(out, dtype='float32'); return x

# ---------------- audio ----------------
S = P['song']; song = wav(S['path'], S['s'], S['e']) * 10 ** (S.get('db', 0) / 20)
T = len(song) / SR; n = len(song)
fi = int(S.get('fin', .02) * SR); fo = int(S.get('fout', 1.5) * SR)
song[:fi] *= np.linspace(0, 1, fi)[:, None]; song[n - fo:] *= np.linspace(1, 0, fo)[:, None]
duck = np.ones(n, dtype=np.float32); vox = np.zeros_like(song)
def vlevel(x):  # loudness of the spoken part only
    m = np.abs(x).mean(1); fr = m[:len(m)//480*480].reshape(-1, 480); r = np.sqrt((fr**2).mean(1)); r = r[r > r.max()*0.15]
    return 20*np.log10(max(1e-6, np.sqrt((r**2).mean())))
VX = [isolate(src[v['src']], v['s'], v['e']) if v.get('isolate', True) else wav(src[v['src']], v['s'], v['e']) for v in P.get('voices', [])]
TGT = float(np.median([vlevel(x) for x in VX])) if VX else 0
for v, x in zip(P.get('voices', []), VX):
    x = x * 10 ** ((TGT - vlevel(x)) / 20)  # every voice line at the same level
    x = x * 10 ** (v.get('db', 0) / 20); r = int(.03 * SR); x[:r] *= np.linspace(0, 1, r)[:, None]; x[-r:] *= np.linspace(1, 0, r)[:, None]
    i = int(v['at'] * SR); j = min(n, i + len(x)); vox[i:j] += x[:j - i]
    d = 10 ** (P.get('duckDb', -9) / 20); a, b = int(.18 * SR), int(.35 * SR)
    seg = np.full(j - i, d, np.float32); duck[i:j] = np.minimum(duck[i:j], seg)
    ia = max(0, i - a); duck[ia:i] = np.minimum(duck[ia:i], np.linspace(1, d, i - ia)); jb = min(n, j + b); duck[j:jb] = np.minimum(duck[j:jb], np.linspace(d, 1, jb - j))
mix = song * duck[:, None] + vox
AW = f"{tmp}/mix.wav"; sf.write(AW, mix / max(1, np.abs(mix).max() / .97), SR)
# light room on the voice only would need separate bus; keep it dry and clean

# ---------------- video ----------------
G = P.get('grade', {})
grade = (f"eq=contrast={G.get('contrast',1.12)}:saturation={G.get('sat',1.08)}:gamma={G.get('gamma',.96)},"
         f"colorbalance=bs={G.get('cool',.05)}:bm={G.get('cool',.05)/2}:rh={G.get('warm',0)},vignette=PI/{G.get('vig',5)}")
shots = P['shots']; tot = sum(s['dur'] for s in shots); shots[-1]['dur'] += T - tot
parts = []; cuts = []; t = 0
for i, s in enumerate(shots):
    sp = s.get('speed', 1.0); nf = max(1, round(s['dur'] * FPS)); z0, z1 = s.get('zoom', [1.0, 1.05])
    pu = s.get('punch', 0.0); sh = s.get('shake', 0.0)
    bf = barfrac(src[s['src']], s['s'] + s['dur']*sp/2)
    if bf > .02: zmin = 1/(1-2*bf) + .02; z0, z1 = max(z0, zmin), max(z1, zmin + (z1-z0))
    zx = f"{z0:.4f}+({z1:.4f}-{z0:.4f})*on/{nf}+{pu}*exp(-on/3.5)"
    xx = f"iw/2-(iw/zoom/2)+{sh}*iw*exp(-on/7)*sin(on*2.1)"; yy = f"ih/2-(ih/zoom/2)+{sh}*ih*exp(-on/7)*cos(on*2.9)"
    fx = []
    if s.get('flash'): fx.append(f"eq=brightness='{s['flash']}*exp(-t*16)':eval=frame")
    if s.get('whip'): fx.append(f"dblur=angle={s.get('whipAngle',0)}:radius=40:enable='lt(t,0.13)'")
    if s.get('rgb') or s.get('whip'): fx.append("rgbashift=rh=10:bh=-10:enable='lt(t,0.1)'")
    if s.get('fadeout'): fx.append(f"fade=t=out:st={max(0,s['dur']-s['fadeout'])}:d={s['fadeout']}")
    if s.get('fadein'): fx.append(f"fade=t=in:st=0:d={s['fadein']}")
    if FMT == 'vertical':
        cx = s.get('cx') if s.get('cx') is not None else focus(src[s['src']], s['s'] + s['dur']*sp/2)
        pre = [f"crop=608:1080:{round(cx*1920-304)}:0", "scale=1216:2160:flags=lanczos", "unsharp=5:5:0.6"]
    elif FMT == 'horizontal': pre = ["scale=2304:1296:flags=lanczos"]
    else: pre = ["scale=2160:1216:flags=lanczos"]
    chain = [f"setpts=(PTS-STARTPTS)/{sp}", f"fps={FPS}", "delogo=x=1764:y=4:w=152:h=38"] + pre  # source site watermark + [f"zoompan=z='{zx}':x='{xx}':y='{yy}':d=1:s={FW}x{FH}:fps={FPS}", grade] + fx
    if FMT == 'letterbox': chain.append(f"pad={W}:{H}:0:{FY}:black")
    vf = ",".join(chain + [f"trim=end_frame={nf}", "setsar=1"])
    o = f"{tmp}/v{i:03d}.mp4"
    run(['ffmpeg', '-y', '-ss', str(s['s']), '-t', str(s['dur'] * sp + .5), '-i', src[s['src']], '-an', '-vf', vf,
         '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '13', '-pix_fmt', 'yuv420p', o])
    parts.append(o); cuts.append(round(t, 2)); t += nf / FPS
open(f"{tmp}/l.txt", 'w').write(''.join(f"file '{p}'\n" for p in parts))
V = f"{tmp}/video.mp4"; run(['ffmpeg', '-y', '-f', 'concat', '-safe', '0', '-i', f"{tmp}/l.txt", '-c', 'copy', V])

# ---------------- text ----------------
def ts(x): return f"{int(x//3600)}:{int(x%3600//60):02d}:{x%60:05.2f}"
ws, cs = L['wsize'], L['csize']
CAPS = {'A': ('Instrument Serif', 0, 1, 1.45), 'old': ('DM Sans', -1, 0, 1.0)}
CF, CB, CI, CM = CAPS[P.get('capStyle', 'A')]; CS = int(cs * CM); PINK = P.get('accent', 'FF6FAE')  # RRGGBB
def bgr(c): return f"&H{c[4:6]}{c[2:4]}{c[0:2]}&"
ass = f"""[Script Info]
ScriptType: v4.00+
PlayResX: {W}
PlayResY: {H}
WrapStyle: 0

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Big,Anton,{ws},&H00FFFFFF,&H00FFFFFF,&H50000000,&H00000000,0,0,0,0,100,100,6,0,1,4,0,5,40,40,0,1
Style: Serif,Crimson Text,{int(ws*.62)},&H00FFFFFF,&H00FFFFFF,&H50000000,&H00000000,0,1,0,0,100,100,2,0,1,3,0,5,40,40,0,1
Style: Hook,Crimson Text,{int(ws*.5)},&H00FFFFFF,&H00FFFFFF,&H40000000,&H00000000,0,1,0,0,100,100,1,0,1,3,0,5,60,60,0,1
Style: Cap,{CF},{CS},&H00FFFFFF,&H00FFFFFF,&H70000000,&H00000000,{CB},{CI},0,0,100,100,0,0,1,3,0,5,70,70,0,1
Style: Mark,DM Sans,{30 if FMT!='letterbox' else 24},&H70FFFFFF,&H70FFFFFF,&H00000000,&H00000000,-1,0,0,0,100,100,1,0,1,0,0,{L['mark'][2]},18,18,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
cx0 = W // 2
for w in P.get('words', []):
    st = w.get('style', 'Big')
    if st in ('Sub', 'Cap'): continue
    txt = w['text'].upper() if st == 'Big' else w['text'].lower()
    y = w.get('y', L['hook'] if st == 'Hook' else L['word'])
    tag = f"\\an5\\pos({w.get('x', cx0)},{y})\\blur{1.5 if st!='Big' else 1}"
    if st in ('Big', 'Serif'): tag += "\\fscx135\\fscy135\\t(0,110,\\fscx100\\fscy100)"
    if w.get('color'): tag += f"\\c{bgr(w['color'])}"
    ass += f"Dialogue: 1,{ts(w['t'])},{ts(w['t']+w['d'])},{st},,0,0,0,,{{{tag}\\fad({w.get('fi',40)},{w.get('fo',120)})}}{txt}\n"
# captions: whole line shown, the word being said turns pink and pops
for c in P.get('caps', []):
    words = c['words']; t0, t1 = c['t'], c.get('e', words[-1][1] + .25)
    y = c.get('y', L['cap'])
    edges = [t0] + [wd[0] for wd in words[1:]] + [t1]
    import re as _re
    def stretch(w, n):
        m = list(_re.finditer(r"[aeiouy]", w))
        if not m or n <= 0: return w
        i = m[-1].start(); return w[:i+1] + w[i]*n + w[i+1:]
    for k in range(len(words)):
        a_, b_ = (t0 if k == 0 else words[k][0]), edges[k + 1]
        if b_ - a_ < .02: continue
        held = words[k][1] - words[k][0]; steps = [(a_, b_, 0)]
        if held > .75 and len(words[k][2].strip().strip('.,?!')) >= 3:  # a held word grows letters while it's sung/said
            n = min(6, int((held - .3) / .12)); st0 = words[k][0] + .25; dt = (words[k][1] - st0) / max(1, n)
            steps = [(a_, st0, 0)] + [(st0 + i*dt, (st0 + (i+1)*dt) if i < n-1 else b_, i+1) for i in range(n)]
        for (sa, sb, extra) in steps:
            parts = []
            for j, wd in enumerate(words):
                tx = wd[2].strip().lower()
                if j == k: tx = stretch(tx, extra)
                parts.append(f"{{\\c{bgr(PINK)}\\fscx106\\fscy106}}{tx}{{\\c&HFFFFFF&\\fscx100\\fscy100}}" if j == k else tx)
            fad = f"\\fad({120 if (k==0 and sa==a_) else 0},{140 if (k==len(words)-1 and sb==b_) else 0})"
            ass += f"Dialogue: 2,{ts(sa)},{ts(sb)},Cap,,0,0,0,,{{\\an5\\pos({cx0},{y})\\blur5{fad}}}{' '.join(parts)}\n"
mk = P.get('mark', '@yume.amvv'); num = P.get('postNo')
# frosted-glass chips: number top-left, handle top-right
from PIL import Image, ImageDraw, ImageFont
CH = []  # (x, y, w, h) of each chip
fsz = 34 if FMT == 'horizontal' else 32; pad_x, ch_h = 20, fsz + 22
fnt = ImageFont.truetype(subprocess.run(['fc-match', '-f', '%{file}', 'DM Sans:weight=600'], capture_output=True, text=True).stdout, fsz)
top = 6 if FMT == 'horizontal' else (FY + 8 if FMT == 'letterbox' else 10)
fsz = int(fsz * 1.35)
fnt = ImageFont.truetype(subprocess.run(['fc-match', '-f', '%{file}', 'DM Sans:weight=700'], capture_output=True, text=True).stdout, fsz)
for txt, side in ((num, 'L'), (mk, 'R')):
    if not txt: continue
    bb = fnt.getbbox(txt); w_ = (bb[2] + 9)//2*2; h_ = (bb[3] + 9)//2*2; x_ = 8 if side == 'L' else (W - 8 - w_ + 4 + bb[0])//2*2
    CH.append((x_, top, w_, h_, txt))
open(f"{tmp}/t.ass", 'w').write(ass)
out = P['out']; os.makedirs(os.path.dirname(out), exist_ok=True)
fc = []; last = '0:v'; extra = []
for i, (x_, y_, w_, h_, txt) in enumerate(CH):
    m = Image.new('L', (w_, h_), 0); ImageDraw.Draw(m).text((4, 4), txt, font=fnt, fill=255); m.save(f"{tmp}/m{i}.png")
    bd = Image.new('RGBA', (w_, h_), (0, 0, 0, 0)); ImageDraw.Draw(bd).text((4, 4), txt, font=fnt, fill=(255, 255, 255, 38), stroke_width=1, stroke_fill=(255, 255, 255, 120)); bd.save(f"{tmp}/b{i}.png")
    extra += ['-i', f"{tmp}/m{i}.png", '-i', f"{tmp}/b{i}.png"]; mi, bi = 2 + 2*i, 3 + 2*i
    fc.append(f"[{last}]split[s{i}a][s{i}b];[s{i}b]crop={w_}:{h_}:{x_}:{y_},boxblur=lr=8:lp=2:cr=4:cp=2,eq=brightness=0.16:saturation=0.6,format=rgba[g{i}];[{mi}:v]format=gray[mk{i}];[g{i}][mk{i}]alphamerge[gm{i}];[s{i}a][gm{i}]overlay={x_}:{y_}[o{i}];[o{i}][{bi}:v]overlay={x_}:{y_}[c{i}]")
    last = f"c{i}"
fc.append(f"[{last}]ass={tmp}/t.ass[vout]")
run(['ffmpeg', '-y', '-i', V, '-i', AW] + extra + ['-filter_complex', ';'.join(fc), '-map', '[vout]', '-map', '1:a', '-c:v', 'libx264', '-preset', 'slow', '-crf', '15',
     '-pix_fmt', 'yuv420p', '-af', 'loudnorm=I=-14:TP=-1.2:LRA=11', '-ar', str(SR), '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-shortest', out])
print(json.dumps({'out': out, 'dur': round(T, 2), 'cuts': cuts}))
