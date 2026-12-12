#!/usr/bin/env python3
"""promo_maker.py - cut a SNIPED TikTok promo from captured clips (ffmpeg only, no voiceover).

usage: promo_maker.py TEMPLATE.json INPUT.json OUT.mp4 [--workdir DIR] [--thumb OUT.jpg]

TEMPLATE (promo_templates/*.json): size, fps, caption style, shots[] (id/role/start/end, one
  {"montage":true,"cut":0.25} block fills its window with cuts), sfx plan, endcard text.
INPUT: {title, template, clips:{shotId: {file, ss?, placeholder?}, montage:[files...]},
        captions:[{t,text,color?}], icon?, music?}
  - file may be a video or a still image (stills get a slow push-in).
  - {"placeholder":"label"} (or a missing file) renders a dark card saying what Jeff must film.
Hard cuts only. Captions: one word at a time, Anton, white + black outline, keywords recoloured.
SFX are synthesised with ffmpeg (hit on frame 0, whoosh per cut with rising pitch, riser into the
reveal, 0.15 s silence, reveal hit, tick on coloured keywords). Writes OUT.mp4 + OUT.json manifest.
"""
import json, os, subprocess, sys, shutil, argparse, math

def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        sys.exit("ffmpeg failed:\n" + " ".join(cmd) + "\n" + r.stderr[-1500:])
    return r

def ff(*a):
    return run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *a])

def esc(s):
    return s.replace("\\", "").replace(":", "\\:").replace("'", "").replace("%", "")

def cover_vf(W, H, fps, still=False, dur=1.0):
    base = f"scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},setsar=1"
    if still:
        n = int(dur * fps)
        return (f"scale={int(W*1.25)}:{int(H*1.25)}:force_original_aspect_ratio=increase,"
                f"crop={int(W*1.25)}:{int(H*1.25)},zoompan=z='1+0.12*on/{n}':d={n}:s={W}x{H}:fps={fps},setsar=1")
    return base + f",fps={fps}"

ENC = ["-c:v", "libx264", "-preset", "veryfast", "-crf", "23", "-pix_fmt", "yuv420p", "-an"]

def placeholder_seg(out, W, H, fps, dur, label, font):
    t = esc(label)
    ff("-f", "lavfi", "-i", f"color=c=0x1b1f2a:s={W}x{H}:r={fps}:d={dur}",
       "-vf", f"drawtext=fontfile={font}:text='PLACEHOLDER':fontsize=120:fontcolor=0xFF3B30:x=(w-tw)/2:y=h*0.30,"
              f"drawtext=fontfile={font}:text='{t}':fontsize=84:fontcolor=white:x=(w-tw)/2:y=h*0.45",
       *ENC, out)

def make_seg(out, spec, W, H, fps, dur, font, base):
    f = spec.get("file") if spec else None
    if spec and spec.get("placeholder") or not f:
        return placeholder_seg(out, W, H, fps, dur, (spec or {}).get("placeholder", "[JEFF] clip needed"), font), True
    p = f if os.path.isabs(f) else os.path.join(base, f)
    if not os.path.exists(p):
        return placeholder_seg(out, W, H, fps, dur, f"missing {os.path.basename(f)}", font), True
    still = p.lower().endswith((".png", ".jpg", ".jpeg", ".webp"))
    pre = ["-loop", "1"] if still else ["-stream_loop", "-1", "-ss", str(spec.get("ss", 0))]
    ff(*pre, "-i", p, "-t", str(dur), "-vf", cover_vf(W, H, fps, still, dur), *ENC, out)
    return None, False

def synth(wd, name, expr_args):
    out = os.path.join(wd, name + ".wav")
    ff(*expr_args, "-ar", "44100", "-ac", "2", out)
    return out

def build_sounds(wd):
    S = {}
    S["hit"] = synth(wd, "hit", ["-f", "lavfi", "-i",
        "aevalsrc='(sin(2*PI*(48+260*exp(-t*28))*t)*exp(-t*7)*0.95)+((random(0)*2-1)*exp(-t*55)*0.5)':d=0.7:s=44100",
        "-af", "acompressor=threshold=-18dB:ratio=6,volume=1.2"])
    S["whoosh"] = synth(wd, "whoosh", ["-f", "lavfi", "-i", "anoisesrc=d=0.36:c=pink:r=44100",
        "-af", "bandpass=f=1800:w=2.5,afade=t=in:d=0.2,afade=t=out:st=0.2:d=0.16,volume=2.2"])
    S["riser"] = synth(wd, "riser", ["-f", "lavfi", "-i",
        "aevalsrc='(sin(2*PI*(180+1500*t/3)*t)*0.35+(random(0)*2-1)*0.25)*(t/3)':d=3:s=44100",
        "-af", "highpass=f=120,afade=t=in:d=3"])
    S["tick"] = synth(wd, "tick", ["-f", "lavfi", "-i", "sine=f=1760:d=0.07", "-af", "afade=t=out:st=0.02:d=0.05,volume=0.8"])
    S["reveal"] = synth(wd, "reveal", ["-f", "lavfi", "-i",
        "aevalsrc='(sin(2*PI*(38+420*exp(-t*20))*t)*exp(-t*4.5)*1.0)+((random(0)*2-1)*exp(-t*35)*0.6)':d=1.1:s=44100",
        "-af", "acompressor=threshold=-16dB:ratio=8,volume=1.3"])
    return S

def pitch(wd, src, k, name):
    out = os.path.join(wd, name + ".wav")
    ff("-i", src, "-af", f"asetrate=44100*{k:.3f},aresample=44100", out)
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("template"); ap.add_argument("inputs"); ap.add_argument("out")
    ap.add_argument("--workdir", default=None); ap.add_argument("--thumb", default=None)
    ap.add_argument("--keep", action="store_true")
    a = ap.parse_args()
    T = json.load(open(a.template)); I = json.load(open(a.inputs))
    base = os.path.dirname(os.path.abspath(a.inputs))
    wd = a.workdir or os.path.splitext(a.out)[0] + "_work"
    os.makedirs(wd, exist_ok=True)
    W, H = T["size"]; fps = T["fps"]; cap = T["caption"]; font = cap["font"]
    clips = I["clips"]; placeholders = []; segs = []; cuts = []; mi = 0
    montage = clips.get("montage", [])

    def add(spec, start, end, key):
        nonlocal segs
        out = os.path.join(wd, f"s{len(segs):02d}.mp4")
        _, ph = make_seg(out, spec, W, H, fps, round(end - start, 3), font, base)
        if ph: placeholders.append(key)
        segs.append(out); cuts.append((start, key))

    for sh in T["shots"]:
        if sh.get("montage"):
            t = sh["start"]; n = round((sh["end"] - sh["start"]) / sh["cut"])
            for i in range(n):
                f = montage[mi % len(montage)] if montage else None
                spec = f if isinstance(f, dict) else {"file": f}
                if isinstance(f, str) and f.upper().startswith("PLACEHOLDER"): spec = {"placeholder": "map clip"}
                add(spec, t, t + sh["cut"], f"montage{i}"); t += sh["cut"]; mi += 1
        elif sh["id"] == "endcard":
            bg = os.path.join(wd, "endbg.mp4")
            dur = round(sh["end"] - sh["start"], 3)
            _, ph = make_seg(bg, clips.get("endcard"), W, H, fps, dur, font, base)
            if ph: placeholders.append("endcard")
            ec = T["endcard"]; out = os.path.join(wd, f"s{len(segs):02d}.mp4")
            t0 = ec["title_at"] - sh["start"]; t1 = ec["sub_at"] - sh["start"]
            icon = I.get("icon"); icon = icon if icon and os.path.isabs(icon) else (os.path.join(base, icon) if icon else None)
            ins = ["-i", bg]; fc = f"[0:v]boxblur={ec['blur']}:3,eq=brightness=-0.25[b];"
            last = "b"
            if icon and os.path.exists(icon):
                ins += ["-loop", "1", "-i", icon]
                fc += f"[1:v]scale=520:520,format=rgba[ic];[{last}][ic]overlay=(W-w)/2:H*0.22:enable='gte(t,{t0})'[o];"; last = "o"
            fc += (f"[{last}]drawtext=fontfile={font}:text='{esc(ec['title'])}':fontsize=230:fontcolor=white:borderw=14:bordercolor=black:"
                   f"x=(w-tw)/2:y=h*0.52:enable='gte(t,{t0})',"
                   f"drawtext=fontfile={font}:text='{esc(ec['sub'])}':fontsize=110:fontcolor=0x34E26B:borderw=10:bordercolor=black:"
                   f"x=(w-tw)/2:y=h*0.64:enable='gte(t,{t1})'[v]")
            ff(*ins, "-t", str(dur), "-filter_complex", fc, "-map", "[v]", "-r", str(fps), *ENC, out)
            segs.append(out); cuts.append((sh["start"], "endcard"))
        else:
            add(clips.get(sh["id"]), sh["start"], sh["end"], sh["id"])

    lst = os.path.join(wd, "list.txt")
    open(lst, "w").write("".join(f"file '{s}'\n" for s in segs))
    vid = os.path.join(wd, "video_nocap.mp4")
    ff("-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", vid)

    # captions: one word at a time
    caps = I.get("captions", []); filt = []
    for i, c in enumerate(caps):
        t0 = c["t"]; t1 = caps[i + 1]["t"] if i + 1 < len(caps) else t0 + 0.6
        if "dur" in c: t1 = min(t1, t0 + c["dur"])
        col = cap["colors"].get(c.get("color", ""), cap["default_color"])
        filt.append(f"drawtext=fontfile={font}:text='{esc(c['text'])}':fontsize={cap['size']}:fontcolor={col}:"
                    f"borderw={cap['border']}:bordercolor=black:x=(w-tw)/2:y=h*{cap['y_frac']}-th/2:"
                    f"enable='between(t,{t0:.3f},{t1:.3f})'")
    # audio plan
    S = build_sounds(wd); mix = []  # (file, at, gain_db)
    sx = T["sfx"]; g = sx["gain_db"]
    for t in sx["hit_at"]: mix.append((S["hit"], t, g["hit"]))
    n = 0
    for st, key in cuts:
        if st >= sx["whoosh_on_cuts_from"] and st < sx["reveal_hit_at"] - 0.05:
            k = 1.0 + 0.04 * n if st >= 11.5 else 1.0
            mix.append((pitch(wd, S["whoosh"], k, f"wh{n}") if k != 1.0 else S["whoosh"], max(0, st - 0.06), g["whoosh"])); n += 1
    mix.append((S["riser"], sx["riser"][0], g["riser"]))
    mix.append((S["reveal"], sx["reveal_hit_at"], g["hit"]))
    if sx.get("tick_on_keywords"):
        for c in caps:
            if c.get("color") in ("red", "green", "yellow"): mix.append((S["tick"], c["t"], g["tick"]))
    ain = []; af = []; dur = T["duration"]
    for i, (f, at, db) in enumerate(mix):
        ain += ["-i", f]
        d = int(at * 1000)
        af.append(f"[{i+1}:a]adelay={d}|{d},volume={db}dB[a{i}]")
    # silence gap before reveal: duck everything except the reveal hit
    s0, s1 = sx["silence_before_reveal"]
    mixer = "".join(f"[a{i}]" for i in range(len(mix)))
    fc = ";".join(af) + f";{mixer}amix=inputs={len(mix)}:normalize=0:dropout_transition=0," \
         f"volume='if(between(t,{s0},{s1}),0,1)':eval=frame,loudnorm=I=-16:TP=-1.5:LRA=7,atrim=0:{dur}[aout]"
    vf = ",".join(filt) if filt else "null"
    ff("-i", vid, *ain, "-filter_complex", f"[0:v]{vf}[vout];" + fc,
       "-map", "[vout]", "-map", "[aout]", "-c:v", "libx264", "-preset", "veryfast", "-crf", "22",
       "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-t", str(dur), "-movflags", "+faststart", a.out)
    if a.thumb:
        ff("-ss", "2.3", "-i", a.out, "-frames:v", "1", "-q:v", "3", a.thumb)
    man = {"title": I.get("title"), "template": T["name"], "video": a.out, "duration": dur,
           "cuts": len(cuts), "placeholders": placeholders, "sfx": "ffmpeg-synth",
           "captions": [c["text"] for c in caps]}
    json.dump(man, open(os.path.splitext(a.out)[0] + ".json", "w"), indent=1)
    if not a.keep: shutil.rmtree(wd, ignore_errors=True)
    print(json.dumps(man))

if __name__ == "__main__":
    main()
