import numpy as np, json, subprocess, wave
SR=44100; SPEED=1.2
meta=json.load(open('meta.json')); TOT=meta['total']; N=int(TOT*SR)
mix=np.zeros(N)
def add(sig,t,g=1.0):
    i=int(t*SR); j=min(N,i+len(sig)); 
    if i<N: mix[i:j]+=sig[:j-i]*g
tt=lambda d: np.arange(int(d*SR))/SR
env=lambda d,a=0.005,r=None: np.minimum(1,tt(d)/a)*np.exp(-tt(d)/(r or d/3))
# music bed: 104 bpm bouncy pluck
bpm=104; beat=60/bpm
prog=[(45,[57,60,64]),(41,[53,57,60]),(43,[55,59,62]),(40,[52,55,59])]
f=lambda m:440*2**((m-69)/12)
t=0.0;bar=0
while t<TOT:
    root,ch=prog[bar%4]
    for b in range(4):
        tb=t+b*beat
        d=0.35; add(np.sin(2*np.pi*f(root-12)*tt(d))*env(d,0.004,0.12),tb,0.22)
        for k,n in enumerate(ch):
            d=0.25; s=np.sign(np.sin(2*np.pi*f(n+12)*tt(d)))*0.3+np.sin(2*np.pi*f(n+12)*tt(d))
            add(s*env(d,0.002,0.05),tb+beat/2+k*0.06,0.05)
        if b%2==1: add(np.random.randn(int(0.05*SR))*env(0.05,0.001,0.01),tb,0.08)
    t+=4*beat;bar+=1
# fade music under end
cuts=meta['cuts']
def whoosh(d=0.25):
    n=np.random.randn(int(d*SR)); x=np.convolve(n,np.ones(30)/30,'same'); return x*np.sin(np.pi*tt(d)/d)**2
for c in cuts[1:]: add(whoosh(),max(0,c-0.12),0.25)
pop=lambda: np.sin(2*np.pi*(600+900*tt(0.08))*tt(0.08))*env(0.08,0.002,0.03)
T=lambda x:x/SPEED
for a in [5.3,8.3,11.1,15.25,28.6,37.2,40.1,41.6,45.5]: add(pop(),T(a),0.5)
# sad trombone at "Except me" and end
def bwomp(t0,steps=(392,370,349,262),d=0.32):
    for i,fr in enumerate(steps):
        dd=d*(2.2 if i==3 else 1); x=tt(dd); s=np.sign(np.sin(2*np.pi*fr*x*(1-0.04*x)))*0.4+np.sin(2*np.pi*fr*x)
        add(s*np.minimum(1,x/0.02)*np.exp(-x/(dd*0.8)),t0+i*d,0.12)
bwomp(T(3.6)); bwomp(T(46.3))
# news stinger
for k in range(3): add(np.sin(2*np.pi*80*tt(0.3))*env(0.3,0.002,0.08)+np.random.randn(int(0.3*SR))*env(0.3,0.001,0.03)*0.5,T(18.3)+k*0.16,0.45)
# microwave beeps
for k in range(14): add(np.sin(2*np.pi*1950*tt(0.07))*env(0.07,0.002,0.05),T(33.3)+k*0.17,0.18)
add(np.sin(2*np.pi*1950*tt(0.5))*np.minimum(1,tt(0.5)/0.01),T(36.0),0.12)
# phone buzz
for k in range(2): add(np.sign(np.sin(2*np.pi*110*tt(0.25)))*0.5*np.sin(np.pi*tt(0.25)/0.25),T(28.3)+k*0.32,0.25)
# ding ready
for i,fr in enumerate((1047,1568)): add(np.sin(2*np.pi*fr*tt(0.6))*env(0.6,0.003,0.2),T(39.2)+i*0.12,0.25)
mix=mix/max(1e-6,np.abs(mix).max())*0.9
w=wave.open('fx.wav','w');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((mix*32767).astype(np.int16).tobytes());w.close()
