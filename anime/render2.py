"""Render v2: song-driven edit. Beat cuts, punch-ins, shake, flash/whip on chosen cuts,
isolated voice lines layered over the song (ducked), kinetic lyric words, watermark.
usage: render2.py plan.json"""
import json, sys, os, subprocess, random, tempfile, hashlib
import numpy as np, soundfile as sf

P = json.load(open(sys.argv[1])); HERE = os.path.dirname(os.path.abspath(__file__))
W, H, FPS, SR = 1080, 1920, 30, 48000
FW, FH = 1080, 608; FY = P.get('frameY', 656)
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
for v in P.get('voices', []):
    x = isolate(src[v['src']], v['s'], v['e']) if v.get('isolate', True) else wav(src[v['src']], v['s'], v['e'])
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
    zx = f"{z0}+({z1}-{z0})*on/{nf}+{pu}*exp(-on/3.5)"
    xx = f"iw/2-(iw/zoom/2)+{sh}*iw*exp(-on/7)*sin(on*2.1)"; yy = f"ih/2-(ih/zoom/2)+{sh}*ih*exp(-on/7)*cos(on*2.9)"
    fx = []
    if s.get('flash'): fx.append(f"eq=brightness='{s['flash']}*exp(-t*16)':eval=frame")
    if s.get('whip'): fx.append(f"dblur=angle={s.get('whipAngle',0)}:radius=40:enable='lt(t,0.13)'")
    if s.get('rgb') or s.get('whip'): fx.append("rgbashift=rh=10:bh=-10:enable='lt(t,0.1)'")
    if s.get('fadeout'): fx.append(f"fade=t=out:st={max(0,s['dur']-s['fadeout'])}:d={s['fadeout']}")
    if s.get('fadein'): fx.append(f"fade=t=in:st=0:d={s['fadein']}")
    vf = ",".join([f"setpts=(PTS-STARTPTS)/{sp}", f"fps={FPS}", "scale=2160:1216:flags=lanczos",
                   f"zoompan=z='{zx}':x='{xx}':y='{yy}':d=1:s={FW}x{FH}:fps={FPS}", grade] + fx +
                  [f"pad={W}:{H}:0:{FY}:black", f"trim=end_frame={nf}", "setsar=1"])
    o = f"{tmp}/v{i:03d}.mp4"
    run(['ffmpeg', '-y', '-ss', str(s['s']), '-t', str(s['dur'] * sp + .5), '-i', src[s['src']], '-an', '-vf', vf,
         '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '13', '-pix_fmt', 'yuv420p', o])
    parts.append(o); cuts.append(round(t, 2)); t += nf / FPS
open(f"{tmp}/l.txt", 'w').write(''.join(f"file '{p}'\n" for p in parts))
V = f"{tmp}/video.mp4"; run(['ffmpeg', '-y', '-f', 'concat', '-safe', '0', '-i', f"{tmp}/l.txt", '-c', 'copy', V])

# ---------------- text ----------------
def ts(x): return f"{int(x//3600)}:{int(x%3600//60):02d}:{x%60:05.2f}"
cy = FY + FH // 2
ass = f"""[Script Info]
ScriptType: v4.00+
PlayResX: {W}
PlayResY: {H}

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Big,Anton,170,&H00FFFFFF,&H00FFFFFF,&H00000000,&H64000000,0,0,0,0,100,100,6,0,1,0,3,5,40,40,0,1
Style: Serif,Crimson Text,96,&H00FFFFFF,&H00FFFFFF,&H00000000,&H64000000,0,1,0,0,100,100,2,0,1,0,2,5,40,40,0,1
Style: Sub,DM Sans,40,&H00FFFFFF,&H00FFFFFF,&H00000000,&H00000000,0,0,0,0,100,100,1,0,1,0,0,8,60,60,{FY+FH+60},1
Style: Mark,DM Sans,24,&H70FFFFFF,&H70FFFFFF,&H00000000,&H00000000,0,0,0,0,100,100,1,0,1,0,0,3,18,18,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
for w in P.get('words', []):
    st = w.get('style', 'Big'); txt = w['text'].upper() if st == 'Big' else w['text'].lower()
    y = w.get('y', cy); x = w.get('x', W // 2); col = w.get('color')
    tag = f"\\an5\\pos({x},{y})" if st != 'Sub' else ""
    if st in ('Big', 'Serif'):  # pop in: blur + overscale -> settle, fade out
        tag += "\\blur6\\fscx135\\fscy135\\t(0,110,\\blur0\\fscx100\\fscy100)"
        if w.get('alpha'): tag += f"\\alpha&H{w['alpha']}&"
    if col: tag += f"\\c&H{col[4:6]}{col[2:4]}{col[0:2]}&"
    ass += f"Dialogue: 1,{ts(w['t'])},{ts(w['t']+w['d'])},{st},,0,0,0,,{{{tag}\\fad({w.get('fi',40)},{w.get('fo',120)})}}{txt}\n"
mk = P.get('mark', '@yume.amvv')
if mk: ass += f"Dialogue: 2,{ts(0)},{ts(T+1)},Mark,,0,0,0,,{{\\an3\\pos({W-18},{FY+FH-12})}}{mk}\n"
open(f"{tmp}/t.ass", 'w').write(ass)
out = P['out']; os.makedirs(os.path.dirname(out), exist_ok=True)
run(['ffmpeg', '-y', '-i', V, '-i', AW, '-vf', f"ass={tmp}/t.ass", '-map', '0:v', '-map', '1:a', '-c:v', 'libx264', '-preset', 'slow', '-crf', '15',
     '-pix_fmt', 'yuv420p', '-af', 'loudnorm=I=-14:TP=-1.2:LRA=11', '-ar', str(SR), '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-shortest', out])
print(json.dumps({'out': out, 'dur': round(T, 2), 'cuts': cuts}))
