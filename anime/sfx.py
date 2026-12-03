"""Synth SFX kit -> sfx/*.wav (48k mono). Shutter, click, whoosh, impact, riser."""
import numpy as np, soundfile as sf, os
SR=48000; os.makedirs('sfx',exist_ok=True); rng=np.random.default_rng(7)
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(1,t/a)*np.exp(-t/d)
def bp(x,lo,hi):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); X[(f<lo)|(f>hi)]=0; return np.fft.irfft(X,len(x))
def norm(x,p=.9): return x/np.max(np.abs(x))*p
def click(n=int(.035*SR),lo=1800,hi=9000,d=.006): return bp(rng.standard_normal(n),lo,hi)*env(n,.0005,d)
# camera shutter: two mechanical clicks + tiny spring noise
for k,(gap,tone) in enumerate([(.055,1),(.075,.9),(.045,1.1)]):
    n=int(.22*SR); x=np.zeros(n); a=click(); b=click(lo=1200,hi=7000,d=.01)*.8
    x[:len(a)]+=a; i=int(gap*SR); x[i:i+len(b)]+=b
    s=bp(rng.standard_normal(n),3000,12000)*env(n,.002,.03)*.15; x+=s
    sf.write(f'sfx/shutter{k+1}.wav',norm(x),SR)
sf.write('sfx/click.wav',norm(click(d=.004)),SR)
# whoosh: noise through sweeping band
for k,(L,up) in enumerate([(.45,1),(.6,0),(.35,1)]):
    n=int(L*SR); t=np.arange(n)/n; x=rng.standard_normal(n); out=np.zeros(n); w=2048
    for i in range(0,n-w,w//2):
        c=300+ (t[i] if up else 1-t[i])*3500; seg=bp(x[i:i+w]*np.hanning(w),c*.5,c*1.6); out[i:i+w]+=seg
    out*=np.sin(np.pi*t)**1.5; sf.write(f'sfx/whoosh{k+1}.wav',norm(out,.8),SR)
# impact: low sine drop + noise burst + tail
n=int(1.4*SR); t=np.arange(n)/SR; f=55+60*np.exp(-t*18)
x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*3.2); x+=bp(rng.standard_normal(n),80,2500)*np.exp(-t*14)*.5
sf.write('sfx/impact.wav',norm(x),SR)
# riser (reverse swell)
n=int(1.2*SR); t=np.arange(n)/n; x=bp(rng.standard_normal(n),400,8000)*t**3; sf.write('sfx/riser.wav',norm(x,.7),SR)
print(sorted(os.listdir('sfx')))
