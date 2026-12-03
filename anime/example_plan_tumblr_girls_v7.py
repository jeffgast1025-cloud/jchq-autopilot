import json
D={k:json.load(open(f'ditf{k}.json')) for k in ['01','13','15','24']}
SRC={k:f"/mnt/user-data/uploads/Notes/DARLING in the FRANXX - E{k} (Dub).mp4" for k in D}; SRC['s']="/home/claude/ae/songs/tumblr-girls.wav"
T0=24.9; END=53.55
cuts=[(24.9,'01',16,None,{'punch':.05}),(25.91,'13',None,83.3,{}),(26.91,'01',186,835.0,{}),(27.96,'13',62,183.3,{}),(28.39,'13',59,172.4,{}),(28.89,'13',31,63.6,{}),
 (29.86,'13',44,109.3,{}),(30.35,'13',179,861.6,{}),(30.84,'13',186,895.4,{}),(31.83,'13',189,920.3,{}),(32.81,'13',199,1006.3,{}),(33.3,'13',202,1015.3,{}),
 (33.79,'13',204,1022.6,{}),(34.27,'13',209,1088.4,{}),(34.76,'13',223,1172.6,{'zoom':[1.0,1.1]}),
 (35.22,'15',402,1197.6,{'flash':.55,'punch':.08,'whip':1}),(35.71,'13',228,1212.4,{'punch':.04}),(36.2,'15',403,1203.6,{}),(36.76,'15',406,1211.2,{'punch':.06,'shake':.008}),
 (37.25,'15',415,1229.2,{'punch':.05}),(37.73,'15',418,1234.3,{'punch':.05}),(38.2,'15',420,1238.3,{'punch':.06}),(38.68,'01',371,1348.2,{'punch':.05,'shake':.008}),
 (39.2,'15',433,1260.4,{'punch':.04}),(39.71,'15',434,1266.4,{}),(40.2,'15',391,1134.3,{'zoom':[1.0,1.05]}),(41.17,'15',392,1137.6,{}),(42.15,'24',244,849.6,{}),
 (42.63,'15',450,1300.1,{'punch':.06,'shake':.01}),(43.13,'15',459,1309.3,{'punch':.05}),(43.63,'01',380,1356.4,{'punch':.05}),(44.12,'15',471,1335.3,{'punch':.05}),
 (44.61,'24',275,918.4,{'flash':.4,'punch':.06}),(45.6,'01',322,1227.3,{'punch':.04}),(46.1,'15',401,1179.6,{}),(46.6,'24',243,846.2,{}),(47.6,'24',251,864.3,{'zoom':[1.0,1.1]}),
 (48.1,'24',376,None,{'zoom':[1.0,1.03]}),(49.6,'24',377,1430.2,{'zoom':[1.0,1.07],'fadeout':.35,'cx':.63})]
shots=[]
for k,(st,ep,sid,off,ex) in enumerate(cuts):
    nx=cuts[k+1][0] if k+1<len(cuts) else END; dur=nx-st; sc=D[ep]['scenes']
    s=off if off is not None else sc[sid]['s']+.1
    cur=next(x for x in sc if x['s']<=s+.01<x['e']); s=max(cur['s']+.04,min(s,cur['e']-.06-dur)); avail=cur['e']-.06-s
    sp=1.0 if avail>=dur else round(max(.5,avail/dur),3)
    if sp<1: print('slow',ep,round(s,1),sp,'scene',round(cur['s'],1),round(cur['e'],1))
    shots.append({'src':ep,'s':round(s,2),'dur':round(dur,3),'speed':sp,**ex})
def L(ep,ls): return next(x for x in D[ep]['lines'] if x['s']==ls)
def voice(ep,ls,at,skip=0,fix=None,cut=None):
    l=L(ep,ls); w=l['w'][skip:cut]; s0=w[0][0]-.1; e0=w[-1][1]+.15
    words=[[round(a-s0+at-T0,2),round(b-s0+at-T0,2),(fix or {}).get(i,t)] for i,(a,b,t) in enumerate(w)]
    return {'src':ep,'s':round(s0,2),'e':round(e0,2),'at':round(at-T0,2),'db':2},{'t':round(at-T0,2),'words':words,'e':round(e0-s0+at-T0+.2,2)}
V=[voice('01',610.07,25.05),voice('13',946.06,28.8),voice('13',957.28,30.6),voice('15',1103.6,39.9),voice('01',1437.17,48.35)]
# narration: two lines back to back
a,b=voice('13',994.2,31.3); c,d=voice('13',997.06,33.85)
V.insert(3,(a,b));V.insert(4,(c,d))
caps=sorted([c for _,c in V],key=lambda c:c['t'])
for i in range(len(caps)-1): caps[i]['e']=min(caps[i]['e'],caps[i+1]['t']-.06)
plan={'sources':SRC,'song':{'path':SRC['s'],'s':T0,'e':END,'fin':.01,'fout':1.2},'voices':[v for v,_ in V],'duckDb':-6,'shots':shots,
 'words':[],'caps':caps,'postNo':'001','capStyle':'A','grade':{'contrast':1.12,'sat':1.1,'cool':.05}}
for fmt in ('horizontal','vertical'):
    p=json.loads(json.dumps(plan));p['format']=fmt;p['out']=f'/home/claude/ae/out/ditf-tumblr-girls-d7-{fmt}.mp4'
    if fmt=='vertical': p['caps'][-1]['y']=1020
    json.dump(p,open(f'plan6_{fmt}.json','w'),indent=1)
print(len(shots),'shots');[print(c['t'],' '.join(w[2] for w in c['words'])) for _,c in V]
