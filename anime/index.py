"""Index one episode: scenes (cuts), per-scene look stats + thumb, dub transcript with word times.
usage: python3 index.py <video> <out.json> [thumbdir]"""
import sys, json, subprocess, os, cv2, numpy as np
src, out = sys.argv[1], sys.argv[2]
thumbs = sys.argv[3] if len(sys.argv) > 3 else None
cap = cv2.VideoCapture(src); fps = cap.get(cv2.CAP_PROP_FPS) or 23.976
n = int(cap.get(cv2.CAP_PROP_FRAME_COUNT)); dur = n / fps
# scene detection on downscaled frames, HSV histogram distance
prev=None; cuts=[0.0]; stats=[]; i=0; step=2
while True:
    ok = cap.grab()
    if not ok: break
    if i % step == 0:
        ok, f = cap.retrieve()
        if not ok: break
        s = cv2.resize(f, (160, 90)); h = cv2.cvtColor(s, cv2.COLOR_BGR2HSV)
        hist = cv2.calcHist([h],[0,1],None,[16,8],[0,180,0,256]); cv2.normalize(hist,hist)
        if prev is not None:
            d = cv2.compareHist(prev, hist, cv2.HISTCMP_BHATTACHARYYA)
            if d > 0.42 and i/fps - cuts[-1] > 0.4: cuts.append(i/fps)
        prev = hist; stats.append((i/fps, float(h[...,2].mean()), float(h[...,1].mean())))
    i += 1
cuts.append(dur)
st = np.array(stats)
scenes=[]
for a,b in zip(cuts[:-1],cuts[1:]):
    m = (st[:,0]>=a)&(st[:,0]<b)
    v = st[m,1].mean() if m.any() else 0; s = st[m,2].mean() if m.any() else 0
    scenes.append({"s":round(a,2),"e":round(b,2),"bright":round(v,1),"sat":round(s,1)})
if thumbs:
    os.makedirs(thumbs, exist_ok=True)
    for k,sc in enumerate(scenes):
        cap.set(cv2.CAP_PROP_POS_MSEC, (sc["s"]+sc["e"])/2*1000); ok,f = cap.read()
        if ok: cv2.imwrite(f"{thumbs}/{k:04d}.jpg", cv2.resize(f,(256,144)), [cv2.IMWRITE_JPEG_QUALITY,70])
# transcript (dub)
from faster_whisper import WhisperModel
wav = out + ".wav"
subprocess.run(["ffmpeg","-loglevel","error","-y","-i",src,"-ac","1","-ar","16000",wav],check=True)
m = WhisperModel("small.en", device="cpu", compute_type="int8")
import soundfile as sf
audio,_sr = sf.read(wav, dtype="float32")
segs,_ = m.transcribe(audio, word_timestamps=True, vad_filter=True)
lines=[{"s":round(x.start,2),"e":round(x.end,2),"t":x.text.strip(),"w":[[round(w.start,2),round(w.end,2),w.word] for w in (x.words or [])]} for x in segs]
os.remove(wav)
json.dump({"src":os.path.basename(src),"dur":round(dur,2),"fps":fps,"scenes":scenes,"lines":lines}, open(out,"w"))
print(len(scenes),"scenes",len(lines),"lines",round(dur))
