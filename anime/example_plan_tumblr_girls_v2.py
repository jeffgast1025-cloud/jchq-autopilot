import json
D={'a':json.load(open('ditf01.json')),'z':json.load(open('ditf24.json'))}
SRC={'a':"/mnt/user-data/uploads/Notes/DARLING in the FRANXX - E01 (Dub).mp4",'z':"/mnt/user-data/uploads/Notes/DARLING in the FRANXX - E24 (Dub).mp4",'s':"/home/claude/ae/songs/tumblr-girls.wav"}
T0=24.9
# (song_start, episode, scene_id, offset_into_scene or abs, extra)
cuts=[(24.9,'a',16,None,{'punch':.05}),(25.91,'a',31,None,{}),(26.91,'a',300,None,{'punch':.04}),(27.96,'a',78,None,{}),(28.89,'a',326,None,{'punch':.05,'shake':.006}),(29.86,'a',329,None,{'cx':.56}),
 (30.3,'a',124,None,{'zoom':[1.0,1.08]}),(31.83,'a',156,None,{'zoom':[1.02,1.07]}),(32.81,'a',157,None,{'zoom':[1.0,1.06]}),(33.79,'a',109,None,{'zoom':[1.0,1.1]}),
 (35.22,'a',335,None,{'flash':.55,'punch':.08,'whip':1}),(35.81,'a',324,None,{'punch':.05}),(36.76,'z',251,None,{'punch':.04}),
 (37.73,'a',186,835.0,{'punch':.04}),(38.68,'a',157,None,{}),(39.71,'z',193,None,{}),
 (40.68,'a',343,None,{'punch':.06,'shake':.008}),(41.17,'a',347,None,{'punch':.05}),(41.66,'a',361,None,{'punch':.06,'shake':.008}),(42.15,'a',366,None,{'flash':.35}),
 (42.63,'a',371,None,{'punch':.05}),(43.63,'a',380,None,{'punch':.06,'shake':.01}),(44.61,'z',275,918.4,{'flash':.4,'punch':.06}),
 (45.6,'a',322,None,{'punch':.04}),(46.6,'z',243,None,{}),(47.6,'z',244,849.6,{'zoom':[1.0,1.12]}),
 (48.1,'z',376,None,{'zoom':[1.0,1.03]}),(49.6,'z',377,1430.2,{'zoom':[1.0,1.07],'fadeout':.35,'cx':.63})]
END=53.55
shots=[]
for k,(st,ep,sid,off,ex) in enumerate(cuts):
    nx=cuts[k+1][0] if k+1<len(cuts) else END; dur=nx-st; sc=D[ep]['scenes'][sid]
    s=off if off else sc['s']+.1; avail=sc['e']-.08-s; sp=1.0 if avail>=dur else round(max(.5,avail/dur),3)
    if sp<1: print('slow',ep,sid,sp,'avail',round(avail,2),'need',round(dur,2))
    shots.append({'src':ep,'s':round(s,2),'dur':round(dur,3),'speed':sp,**ex})
words=[(35.3,.6,'NEVER'),(36.0,.4,'KNEW'),(36.4,.9,'HER NAME'),(38.2,.5,'ALL'),(38.5,.25,'THE'),(38.68,1.0,'SAME'),(43.5,.5,'CHASE'),(44.3,.9,'FAME'),(46.1,.5,'LEFT'),(46.6,.6,'BLAME')]
W=[{'t':round(t-T0,2),'d':d,'text':x} for t,d,x in words]+[{'t':47.1-T0,'d':1.0,'text':'but me','style':'Serif'}]
voices=[{'src':'a','s':607.98,'e':608.9,'at':30.4-T0,'db':2},{'src':'a','s':609.98,'e':613.6,'at':31.45-T0,'db':2},{'src':'a','s':1437.05,'e':1439.55,'at':48.35-T0,'db':2}]
import sys
d01=D['a']
def vw(line_s,src_s,at):
    l=next(x for x in d01['lines'] if x['s']==line_s); return [[round(w0-src_s+at,2),round(w1-src_s+at,2),w] for w0,w1,w in l['w']]
tg=json.load(open('songs/tg_words.json'))
def lyr(a,b): return [[max(a,w0)-T0,w1-T0,w] for w0,w1,w in tg if a-.01<=w0<b]
L1=lyr(24.0,27.3); L1[0][0]=24.95-T0; L1[0][1]=25.55-T0
caps=[{'t':0.05,'words':L1},{'t':27.32-T0,'words':lyr(27.3,30.2),'e':30.3-T0},
 {'t':30.4-T0,'words':[w for w in vw(606.71,607.98,30.4-T0) if w[0]>=30.4-T0-.05]},
 {'t':31.45-T0,'words':vw(610.07,609.98,31.45-T0),'e':35.1-T0},
 {'t':48.35-T0,'words':vw(1437.17,1437.05,48.35-T0),'e':END-T0-.4}]
subs=[{'t':0.0,'d':2.9,'text':'she never had a name.','style':'Hook','fi':0,'fo':300}]
plan={'out':'OUT','sources':SRC,'song':{'path':SRC['s'],'s':T0,'e':END,'fin':.01,'fout':1.2},
 'voices':voices,'duckDb':-10,'shots':shots,'words':W+subs,'caps':caps,'grade':{'contrast':1.12,'sat':1.1,'cool':.05}}
for fmt in ('vertical','horizontal'):
    p=json.loads(json.dumps(plan));p['format']=fmt;
    if fmt=='vertical': p['caps'][-1]['y']=1020
    p['out']=f'/home/claude/ae/out/ditf-tumblr-girls-d2-{fmt}.mp4';json.dump(p,open(f'plan3_{fmt}.json','w'),indent=1);print(len(shots),'shots', round(END-T0,2),'s')
