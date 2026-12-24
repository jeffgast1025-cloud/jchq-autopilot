/* What If Studio sim engine: builds a 3D "what if" scene with code and draws a 9:16 video frame for any time t.
   SimEngine.create(spec,{width,height}) -> {canvas, duration, render(t)}  (deterministic: same t, same frame) */
(function(){
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
const num=(v,d)=>Number.isFinite(+v)?+v:d;
function norm(s){s=s&&typeof s==='object'?s:{};const c=s.counter||{};
 const tpl=['speed','scale','timeline','body','cabin'].includes(s.template)?s.template:'speed';
 return {sim:clamp(Math.round(num(s.sim,1)),1,9999),title:String(s.title||'What if you ran 1 km/h faster every second?').slice(0,90),
  template:tpl,setting:['track','city','beach'].includes(s.setting)?s.setting:(tpl==='speed'?'track':'beach'),
  subject:['moon','sun','ball','planet','asteroid'].includes(s.subject)?s.subject:'moon',tint:/^#[0-9a-f]{6}$/i.test(s.tint||'')?s.tint:null,backdrop:['space','desert','ice','mars','ocean'].includes(s.backdrop)?s.backdrop:'lab',view:['top','head','side','front','drone','window'].includes(s.view)?s.view:null,hero:s.hero==='santa'?'santa':null,kid:!!s.kid,ref:Number.isFinite(+s.ref)&&+s.ref>0?+s.ref:null,brkMin:clamp(num(s.brkMin,0),0,1),brkMax:clamp(num(s.brkMax,1),0,1),
  seconds:clamp(num(s.seconds,24),8,60),speedUp:clamp(num(s.speedUp,4),.1,10000),
  counter:{label:String(c.label||(tpl==='speed'?'SPEED':'DISTANCE')).slice(0,26).toUpperCase(),unit:String(c.unit||(tpl==='speed'?'KM/H':'KM')).slice(0,10).toUpperCase(),
   start:num(c.start,0),perSecond:num(c.perSecond,1),decimals:clamp(Math.round(num(c.decimals,1)),0,3),
   alt:c.alt&&c.alt.unit?{unit:String(c.alt.unit).slice(0,10).toUpperCase(),factor:num(c.alt.factor,1),offset:num(c.alt.offset,0),decimals:Number.isFinite(+c.alt.decimals)?clamp(Math.round(+c.alt.decimals),0,3):null}:null,min:Number.isFinite(+c.min)?+c.min:null},
  beats:(Array.isArray(s.beats)?s.beats:[]).slice(0,12).map(b=>{let at=num(b.at,0);const rate=num(c.perSecond,1)*clamp(num(s.speedUp,4),.1,10000);
   if(Number.isFinite(+b.value)&&rate)at=(+b.value-num(c.start,0))/rate;return {at:clamp(at,0,59),text:String(b.text||'').slice(0,70)}}).filter(b=>b.text).sort((a,b)=>a.at-b.at),
  end:String(s.end||'Follow for the next sim').slice(0,40),
  stages:(Array.isArray(s.stages)?s.stages:[]).slice(0,24).map(x=>({at:clamp(num(x.at,0),0,59),label:String(x.label||'').slice(0,22).toUpperCase(),text:String(x.text||'').slice(0,80),v:Number.isFinite(+x.value)?+x.value:null,fx:x.fx&&typeof x.fx==='object'?x.fx:{},snap:!!x.snap,snapFx:!!x.snapFx,parts:Array.isArray(x.parts)?x.parts.map(String):[]})).sort((a,b)=>a.at-b.at)}}

function create(spec,opt){
 const S0=norm(spec),W=(opt&&opt.width)||720,H=(opt&&opt.height)||1280;
 const out=document.createElement('canvas');out.width=W;out.height=H;const g=out.getContext('2d');
 const gl=document.createElement('canvas');gl.width=W;gl.height=H;
 const R=new THREE.WebGLRenderer({canvas:gl,antialias:true,preserveDrawingBuffer:true});R.setPixelRatio(1);R.setSize(W,H,false);
 R.shadowMap.enabled=true;
 const scene=new THREE.Scene(),cam=new THREE.PerspectiveCamera(60,W/H,.1,900);
 /* 12-24 (LONG): FOCUS = heads/faces the HUD must not cover; render() projects them to screen (x,y in 0-1, r = head radius as a share of H) for long/page.html stampPos. */
 const FOCUS=[];let FOC=[];const vis=o=>{for(let q=o;q;q=q.parent)if(!q.visible)return false;return true};
 const hemi=new THREE.HemisphereLight(0xffffff,0x6a8f4a,.7);scene.add(hemi);
 const sun=new THREE.DirectionalLight(0xfff1d8,.9);sun.position.set(-30,60,20);sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);
 Object.assign(sun.shadow.camera,{left:-40,right:40,top:40,bottom:-40,far:200});scene.add(sun);scene.add(sun.target);
 const L=c=>new THREE.MeshLambertMaterial({color:c});
 const B=(w,h,d,c,x,y,z,p)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),L(c));m.position.set(x,y,z);m.castShadow=m.receiveShadow=true;(p||scene).add(m);return m};
 let rs=7;const rnd=()=>(rs=(rs*16807)%2147483647)/2147483647;

 const stageAt=t=>{let i=-1;S0.stages.forEach((x,k)=>{if(t>=x.at)i=k});return i};
 const stageVal=t=>{const st=S0.stages.filter(x=>x.v!=null);if(!st.length)return 0;if(t<=st[0].at)return st[0].v;for(let i=0;i<st.length-1;i++){const a=st[i],b=st[i+1];if(t<b.at){const lg=a.v>0&&b.v>0&&Math.max(a.v,b.v)/Math.min(a.v,b.v)>8,hd=lg?.55:.3,k=b.snap?clamp((t-(b.at-.5))/.5,0,1):clamp(((t-a.at)/(b.at-a.at)-hd)/(1-hd),0,1),e=k<.5?2*k*k:1-Math.pow(-2*k+2,2)/2;return(a.v>0&&b.v>0&&Math.max(a.v,b.v)/Math.min(a.v,b.v)>8)?a.v*Math.pow(b.v/a.v,e):a.v+(b.v-a.v)*e}}return st[st.length-1].v};
 const fxAt=(t,key,def,win)=>{let v=def,pv=def,pt=0,nt=null,nv=null;for(const x of S0.stages){if(x.fx[key]==null)continue;if(x.at<=t){pv=+x.fx[key];pt=x.at}else{nt=x.at;nv=+x.fx[key];if((x.snap||x.snapFx)&&!win)win=.5;break}}if(nt==null)return pv;const k=win?clamp((t-(nt-win))/win,0,1):clamp((t-pt)/Math.max(.001,nt-pt),0,1);return pv+(nv-pv)*k*k*(3-2*k)};
 let heat=0;
 const value=t=>{if(S0.template==='timeline'||S0.template==='body'||S0.template==='cabin'||S0.stages.some(x=>x.v!=null))return stageVal(t);let v=S0.counter.start+S0.counter.perSecond*t*S0.speedUp;if(S0.counter.min!=null)v=Math.max(S0.counter.min,v);return v};

 // blocky avatar (bacon-hair style)
 function avatar(shirt){const a=new THREE.Group();const skin=0xf2c79b;
  const head=B(1,1,1,skin,0,3.35,0,a);B(1.06,.32,1.06,0x3b2416,0,3.95,0,a);B(.3,.3,.3,0x3b2416,.3,4.15,.2,a);
  const torso=B(1.4,1.5,.7,shirt,0,2.1,0,a);
  const arm=x=>{const p=new THREE.Group();p.position.set(x,2.8,0);a.add(p);B(.45,1.4,.45,skin,0,-.65,0,p);return p};
  const leg=x=>{const p=new THREE.Group();p.position.set(x,1.35,0);a.add(p);B(.6,1.3,.6,0x2d3a6b,0,-.65,0,p);B(.62,.3,.8,0x2fd1b0,0,-1.25,.1,p);return p};
  a.userData={la:arm(-.95),ra:arm(.95),ll:leg(-.35),rl:leg(.35),head};return a}

 let update;
 if(S0.template==='speed'){
  scene.background=new THREE.Color(0x9fd8ff);scene.fog=new THREE.Fog(0x9fd8ff,60,260);
  const world=new THREE.Group();scene.add(world);
  const SEG=40,NSEG=9,segs=[];
  for(let i=0;i<NSEG;i++){const s=new THREE.Group();world.add(s);segs.push(s);
   B(14,.2,SEG,0xb5533c,0,0,0,s);
   for(let k=-3;k<=3;k++)B(.12,.22,SEG,0xffffff,k*2,0.01,0,s);
   B(80,.15,SEG,0x5fbf4a,-47,-.05,0,s);B(80,.15,SEG,0x5fbf4a,47,-.05,0,s);
   // grandstand
   const st=new THREE.Group();st.position.set(-16,0,0);s.add(st);
   for(let r=0;r<6;r++)B(3,1.2,SEG,[0xe8322b,0xffffff,0x2f5bd8][r%3],-r*3,1.2*r+.6,0,st);
   for(let k=0;k<26;k++)B(.7,1,.7,[0xffd23f,0x2fd16a,0xff6b8b,0x7fd0ff,0xffffff][k%5],-1.5-Math.floor(rnd()*5)*3,1.2*Math.floor(rnd()*5)+1.8,-SEG/2+rnd()*SEG,st);
   if(i%2===0){B(.4,8,.4,0x888888,9,4,0,s);B(2.5,1.2,.4,0xffffff,9,8,0,s)}}
  const hero=avatar(S0.hero==='santa'?0xd42a2a:0xffffff);scene.add(hero);
  // 12-12 (LONG #005): fx.santa hero = red suit, white beard + belt, red hat with a white pom
  if(S0.hero==='santa'){const h=hero.userData.head;B(1.08,.55,.3,0xffffff,0,3.05,-.42,hero);B(1.12,.18,.12,0xffffff,0,3.55,-.52,hero);B(.16,.16,.06,0x1a1a1a,-.22,3.45,-.51,hero);B(.16,.16,.06,0x1a1a1a,.22,3.45,-.51,hero);B(1.1,.45,1.1,0xd42a2a,0,4.1,0,hero);B(.7,.4,.7,0xd42a2a,0,4.45,-.1,hero);B(.35,.35,.35,0xffffff,0,4.7,-.25,hero);B(1.45,.22,.75,0x1a1a1a,0,1.75,0,hero);B(.3,.22,.78,0xffcf3a,0,1.75,0,hero)}
  // 12-12 (LONG #005): rival racer beside the runner, picked per stage with fx.rival (cheetah/falcon/car/jet/rocket/sleigh/probe), fx.lead = metres ahead (+) or behind (-)
  const rivals={};const RV=(name,build)=>{const g=new THREE.Group();build(g);g.visible=false;scene.add(g);rivals[name]=g};
  RV('cheetah',g=>{B(2.8,1.1,1,0xe0a84a,0,1.6,0,g);B(.9,.8,.8,0xe0a84a,0,2,-1.7,g);B(.25,.25,.25,0x1a1a1a,.2,2.25,-2.1,g);B(.25,.25,.25,0x1a1a1a,-.2,2.25,-2.1,g);B(.2,.2,1.6,0xe0a84a,0,1.9,1.9,g);[[-.35,-1],[.35,-1],[-.35,1],[.35,1]].forEach(([x,z])=>B(.28,1.1,.28,0xd09040,x,.55,z,g));for(let k=0;k<10;k++)B(.18,.05,.18,0x3a2a10,(rnd()-.5)*.9,2.16,(rnd()-.5)*2.4,g);g.rotation.y=Math.PI/2*0;g.userData.legs=true});
  RV('falcon',g=>{g.scale.setScalar(1.8);B(.6,.6,1.6,0x5a6270,0,0,0,g);B(.5,.5,.5,0x2b3038,0,.2,-.9,g);B(.18,.18,.3,0xffcf3a,0,.15,-1.25,g);B(2.6,.08,.7,0x6b7482,0,.1,.2,g);B(.6,.06,.6,0x5a6270,0,.05,1,g)});
  RV('car',g=>{B(2.2,.8,4.4,0xe8322b,0,.75,0,g);B(1.7,.6,2,0x22252e,0,1.4,.3,g);B(2.4,.12,.8,0x22252e,0,1.3,2.1,g);[[-1.1,-1.4],[1.1,-1.4],[-1.1,1.4],[1.1,1.4]].forEach(([x,z])=>B(.4,.8,.8,0x111111,x,.4,z,g))});
  RV('jet',g=>{B(1,1,7,0x1d1f26,0,0,0,g);B(.6,.6,1.4,0x1d1f26,0,0,-4.1,g);B(7,.12,2.6,0x262932,0,0,.8,g);B(.12,1.8,1.4,0x262932,-1.1,.9,2.6,g);B(.12,1.8,1.4,0x262932,1.1,.9,2.6,g);B(.6,.35,1.1,0x7fd0ff,0,.55,-2.2,g);const f=B(.8,.8,.6,0xff8a2a,0,0,3.8,g);f.material=new THREE.MeshBasicMaterial({color:0xff8a2a});g.userData.flame=f});
  RV('rocket',g=>{B(1.2,1.2,6,0xf2f2f2,0,0,0,g);B(.8,.8,1.2,0xe8322b,0,0,-3.6,g);[[-.8,0],[.8,0],[0,-.8],[0,.8]].forEach(([x,y])=>B(x?.1:.9,y?.1:.9,1.4,0xe8322b,x,y,2.4,g));const f=B(.55,.55,1.2,0xffcf3a,0,0,3.6,g);f.material=new THREE.MeshBasicMaterial({color:0xffcf3a});g.userData.flame=f});
  RV('probe',g=>{g.scale.setScalar(1.4);B(2.4,2.4,.3,0xf2f2f2,0,0,-1.3,g);B(1.2,1.2,2.2,0xb5a26a,0,0,0,g);B(3.6,.06,1,0x2f5bd8,0,0,.3,g)});
  RV('sleigh',g=>{B(2,1,3,0xd42a2a,0,1.3,0,g);B(2.1,.2,3.1,0xffcf3a,0,1.85,0,g);B(2,1.4,.5,0xd42a2a,0,1.9,1.3,g);B(.12,.12,4,0xffcf3a,-.8,.6,-.2,g);B(.12,.12,4,0xffcf3a,.8,.6,-.2,g);B(1.6,.9,1.2,0x7a3db8,0,2.1,.3,g);
   const deer=(x,z,nose)=>{B(.6,.7,1.5,0x8a5a2b,x,1.6,z,g);B(.45,.5,.6,0x8a5a2b,x,2.2,z-.9,g);B(.06,.5,.06,0xe8d8b0,x-.15,2.65,z-.8,g);B(.06,.5,.06,0xe8d8b0,x+.15,2.65,z-.8,g);if(nose){const n=B(.2,.2,.2,0xff2020,x,2.15,z-1.25,g);n.material=new THREE.MeshBasicMaterial({color:0xff2020})}[[-.2,-.5],[.2,-.5],[-.2,.5],[.2,.5]].forEach(([a,b])=>B(.14,.8,.14,0x6a4420,x+a,.9,z+b,g))};
   deer(-.5,-3,false);deer(.5,-3,false);deer(0,-5,true);B(.04,.04,3.5,0x3a2a10,-.4,1.7,-2.2,g);B(.04,.04,3.5,0x3a2a10,.4,1.7,-2.2,g)});
  const rivalAt=t=>{let r=null,i=-1;S0.stages.forEach((x,k)=>{if(t>=x.at&&x.fx.rival!==undefined){if(x.fx.rival!==r)i=k;r=x.fx.rival}});return {r:typeof r==='string'&&r?r:null,since:i>0?t-S0.stages[i].at:9}};/* slides in only when the rival changes; a rival on the first stage is already there in frame 1 */
  const comps={cheetah:B(2.6,1.3,1,0xe0a84a,-4,1,0)};comps.cheetah.visible=false;
  const streaks=[];for(let i=0;i<70;i++){const m=new THREE.Mesh(new THREE.BoxGeometry(.06,.06,6),new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:.7}));m.visible=false;scene.add(m);streaks.push({m,x:(rnd()-.5)*30,y:rnd()*9,z:rnd()*120})}
  const dust=[];for(let i=0;i<40;i++){const m=new THREE.Mesh(new THREE.BoxGeometry(.3,.3,.3),L(0xd9a27a));m.visible=false;scene.add(m);dust.push({m,ph:rnd()})}
  update=t=>{const v=Math.abs(value(t));
   // distance: integral of visual speed (log-compressed so 1000 km/h still reads)
   const vis=x=>3+9*Math.log2(1+x/8);let d=0;const n=60;for(let i=0;i<n;i++){d+=vis(Math.abs(value(t*i/n)))*(t/n)}
   const off=d%SEG;segs.forEach((s,i)=>{s.position.z=(i-2)*SEG+off-SEG*2});
   const f=Math.min(26,1.5+Math.sqrt(v)*1.6),ph=t*f;const sw=Math.min(1.25,.35+v/60);
   const u=hero.userData;u.ll.rotation.x=Math.sin(ph)*sw;u.rl.rotation.x=-Math.sin(ph)*sw;u.la.rotation.x=-Math.sin(ph)*sw*.9;u.ra.rotation.x=Math.sin(ph)*sw*.9;
   hero.position.y=Math.abs(Math.sin(ph))*.25*Math.min(1,v/20);hero.rotation.x=-Math.min(.5,v/400);
   const shake=Math.min(.35,v/2500);
   const amt=clamp((v-25)/400,0,1);streaks.forEach((s,i)=>{s.m.visible=i<amt*70;if(s.m.visible){const z=((s.z+d*3)%120)-110;s.m.position.set(s.x,s.y,z+10);s.m.material.opacity=.35+amt*.5}});
   dust.forEach((p,i)=>{p.m.visible=v>8;const k=(p.ph+t*2.5)%1;p.m.position.set((p.ph-.5)*1.5,.3+k*1.2,-1-k*(3+v/50));p.m.scale.setScalar(1-k)});
   comps.cheetah.visible=false;
   // warp: past ~10,000 km/h the sky drains to deep space and streaks stretch into light trails
   const w=clamp(Math.log10(Math.max(1,v)/1e4)/5,0,1);
   scene.background.set(0x9fd8ff).lerp(new THREE.Color(0x0b1033),w);scene.fog.color.copy(scene.background);scene.fog.near=60-w*40;scene.fog.far=260-w*170;
   streaks.forEach(s=>{s.m.scale.z=1+w*7;s.m.material.color.set(0xffffff).lerp(new THREE.Color(0x7fe8ff),w)});
   // rival racer: slides in from behind over 0.8 s, then holds its lead; fliers bob, fliers/space craft fly higher
   {const R=rivalAt(t);Object.entries(rivals).forEach(([k,g])=>{g.visible=R.r===k});if(R.r&&rivals[R.r]){const g=rivals[R.r],k=clamp(R.since/.8,0,1),e=k*k*(3-2*k),lead=num(fxAt(t,'lead',0),0);
     const air={falcon:3.2,jet:3,rocket:4.6,probe:3.4,sleigh:1.2}[R.r]||0;g.position.set((S0.view==='side'?-3.8:-2.9)-(R.r==='jet'||R.r==='rocket'?1.2:0),air+(air?Math.sin(t*2.2)*.25:0),-lead-(1-e)*14);g.rotation.z=air?Math.sin(t*1.7)*.06:0;
     if(g.userData.flame){g.userData.flame.scale.set(1+.2*Math.sin(t*40),1+.2*Math.cos(t*37),1+.35*Math.sin(t*29))}
     if(R.r==='cheetah'){g.position.y=Math.abs(Math.sin(t*9))*.3}}}
   // camera: low, behind & to the side, widening FOV with speed. 12-12: view side/front/drone (2+ camera modes per long, LESSONS rule 17);
   // 16:9 aims a little lower so the runner sits in the upper 2/3 and the captions never cover it (LONG #004 flaw)
   const wide=W>H,ly=wide?.2:2.4;
   if(S0.view==='side'){cam.fov=48;cam.updateProjectionMatrix();cam.position.set(13+Math.sin(t*31)*shake*.6,2.6+Math.cos(t*29)*shake*.6,-1.2);cam.lookAt(-1.4,ly+.6,-1.2)}
   else if(S0.view==='front'){const z=fxAt(t,'zoom',0);cam.fov=44;cam.updateProjectionMatrix();cam.position.set(1.4+Math.sin(t*33)*shake*.5,3.4+Math.cos(t*35)*shake*.5,-11+z*3);cam.lookAt(-1.2,ly+1.6,0)}
   else if(S0.view==='drone'){cam.fov=55;cam.updateProjectionMatrix();cam.position.set(6+Math.sin(t*.3)*2,17,9);cam.lookAt(-1.5,0,-6)}
   else{const cz=wide?8+Math.min(1.5,v/300):9+Math.min(5,v/150),cy=wide?3.3+Math.min(.8,v/600):3.6+Math.min(2,v/400);/* 12-12: 16:9 keeps the runner big at warp (LONG #005 stills: tiny runner at 95 deg) */
   cam.fov=wide?clamp(55+v/40,55,70):clamp(58+v/25,58,95);cam.updateProjectionMatrix();
   cam.position.set(2.2+Math.sin(t*37)*shake,cy+Math.cos(t*41)*shake,cz);cam.lookAt(-.8,ly,-10)}};
}else if(S0.template==='timeline'){
  scene.background=new THREE.Color(0x02030a);scene.fog=null;hemi.intensity=.15;sun.intensity=0;
  const starG=new THREE.BufferGeometry(),sp=[];for(let i=0;i<1500;i++){const a=rnd()*6.28,b=Math.acos(2*rnd()-1),r=400;sp.push(Math.sin(b)*Math.cos(a)*r,Math.cos(b)*r,Math.sin(b)*Math.sin(a)*r)}starG.setAttribute('position',new THREE.Float32BufferAttribute(sp,3));
  const stars=new THREE.Points(starG,new THREE.PointsMaterial({color:0xffffff,size:1.6,transparent:true,opacity:.5}));scene.add(stars);
  const sunM=new THREE.Mesh(new THREE.SphereGeometry(9,40,28),new THREE.MeshBasicMaterial({color:0xffd34d}));sunM.position.set(21,33,-80);scene.add(sunM);
  const halo=new THREE.Mesh(new THREE.SphereGeometry(13,32,20),new THREE.MeshBasicMaterial({color:0xffa31a,transparent:true,opacity:.25}));sunM.add(halo);
  // mottled surface (convection cells + dark spots) used once a stage sets fx.giant/dwarf
  const sunTex=(()=>{const c=document.createElement('canvas');c.width=256;c.height=128;const q=c.getContext('2d');q.fillStyle='#fff';q.fillRect(0,0,256,128);for(let k=0;k<420;k++){const v=150+Math.floor(rnd()*105);q.fillStyle=`rgba(${v},${v},${v},.55)`;q.beginPath();q.ellipse(rnd()*256,rnd()*128,3+rnd()*14,2+rnd()*8,rnd()*3,0,6.3);q.fill()}q.fillStyle='rgba(90,40,30,.6)';for(let k=0;k<7;k++){q.beginPath();q.ellipse(rnd()*256,30+rnd()*68,4+rnd()*9,3+rnd()*5,0,0,6.3);q.fill()}return new THREE.CanvasTexture(c)})();
  const light=new THREE.PointLight(0xfff2d0,2.2,0,0);sunM.add(light);
  // earth from canvas texture
  const tc=document.createElement('canvas');tc.width=512;tc.height=256;const x=tc.getContext('2d');x.fillStyle='#1f5fbf';x.fillRect(0,0,512,256);
  const land=[[60,70,70,45],[110,140,40,60],[250,60,60,40],[270,130,35,55],[350,70,90,50],[420,170,40,25],[160,20,60,20]];x.fillStyle='#3faa4a';land.forEach(([a,b,w,h])=>{x.beginPath();x.ellipse(a,b,w,h,.3,0,7);x.fill()});
  x.fillStyle='#e9f4ff';x.fillRect(0,0,512,14);x.fillRect(0,242,512,14);
  const etex=new THREE.CanvasTexture(tc);const emat=new THREE.MeshLambertMaterial({map:etex});const earth=new THREE.Mesh(new THREE.SphereGeometry(10,48,32),emat);scene.add(earth);
  const ice=new THREE.Mesh(new THREE.SphereGeometry(10.08,48,32),new THREE.MeshLambertMaterial({color:0xeaf6ff,transparent:true,opacity:0}));scene.add(ice);
  const atm=new THREE.Mesh(new THREE.SphereGeometry(10.6,40,24),new THREE.MeshBasicMaterial({color:0x6fb7ff,transparent:true,opacity:.18,side:THREE.BackSide}));scene.add(atm);
  const lights=new THREE.Points(new THREE.BufferGeometry().setFromPoints(Array.from({length:260},()=>{const a=rnd()*6.28,b=(rnd()-.5)*2.2;return new THREE.Vector3(Math.cos(b)*Math.cos(a)*10.12,Math.sin(b)*10.12*.8,Math.cos(b)*Math.sin(a)*10.12)})),new THREE.PointsMaterial({color:0xffd27a,size:.35,transparent:true,opacity:0}));earth.add(lights);
  const amb=new THREE.AmbientLight(0x334466,.25);scene.add(amb);
  const key=new THREE.DirectionalLight(0xfff2d8,1.5);key.position.set(28,16,40);scene.add(key);
  // fx.moon (0-1): cratered Moon beside Earth; dropping to 0 makes it pop with a flash ring ("poof"), sharpened so the pop is quick
  const mc=document.createElement('canvas');mc.width=256;mc.height=128;const mx=mc.getContext('2d');mx.fillStyle='#b9b9c2';mx.fillRect(0,0,256,128);for(let i=0;i<60;i++){mx.fillStyle=i%3?'#8e8e99':'#d4d4dc';mx.beginPath();mx.arc(rnd()*256,rnd()*128,2+rnd()*9,0,7);mx.fill()}
  const moonM=new THREE.Mesh(new THREE.SphereGeometry(2.7,32,20),new THREE.MeshLambertMaterial({map:new THREE.CanvasTexture(mc),emissive:0x2a2a33}));moonM.position.set(-7.5,-3.5,10);scene.add(moonM);
  const mglow=new THREE.Mesh(new THREE.CircleGeometry(4.2,40),new THREE.MeshBasicMaterial({color:0xdfe6ff,transparent:true,opacity:.18,blending:THREE.AdditiveBlending,depthWrite:false}));mglow.position.copy(moonM.position);mglow.position.z-=.5;scene.add(mglow);
  const poof=new THREE.Mesh(new THREE.RingGeometry(2.4,3.4,48),new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:0,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide}));poof.position.copy(moonM.position);scene.add(poof);
  const useMoon=S0.stages.some(x=>x.fx.moon!=null);
  /* 12-14 (LONG #007): fx.tilt = axial tilt in degrees: Earth leans (spin stays about its own axis) + a white axis rod through the poles and a faint upright reference rod */
  const useTilt=S0.stages.some(x=>x.fx.tilt!=null),axG=new THREE.Group();scene.add(axG);axG.visible=useTilt;
  const rod=new THREE.Mesh(new THREE.CylinderGeometry(.16,.16,27,10),new THREE.MeshBasicMaterial({color:0xffffff}));axG.add(rod);[13.5,-13.5].forEach(y=>{const c=new THREE.Mesh(new THREE.SphereGeometry(.45,12,8),new THREE.MeshBasicMaterial({color:y>0?0xffcf3a:0x7fd0ff}));c.position.y=y;axG.add(c)});
  const ref0=new THREE.Mesh(new THREE.CylinderGeometry(.07,.07,25,8),new THREE.MeshBasicMaterial({color:0x9fb3d9,transparent:true,opacity:.45}));ref0.visible=useTilt;scene.add(ref0);
  if(useTilt){[earth,ice].forEach(m=>m.rotation.order='ZYX')}
  // cutaway (fx.cut): front half of Earth sliced off, layers + a tunnel pole to pole, a glowing faller rides the counter
  R.localClippingEnabled=true;const clip=new THREE.Plane(new THREE.Vector3(0,0,-1),0);const cutG=new THREE.Group();scene.add(cutG);
  const KM=6371;[[10,0x6b4a2e],[9.75,0xd9541a],[3480/KM*10,0xffa41f],[1220/KM*10,0xfff1a8]].forEach(([r,c],k)=>{const m=new THREE.Mesh(new THREE.CircleGeometry(r,72),new THREE.MeshBasicMaterial({color:c,transparent:true}));m.position.z=.01+k*.01;cutG.add(m)});
  const glow=new THREE.Mesh(new THREE.CircleGeometry(3480/KM*10*1.15,72),new THREE.MeshBasicMaterial({color:0xff7a1a,transparent:true,opacity:.35,blending:THREE.AdditiveBlending,depthWrite:false}));glow.position.z=.015;cutG.add(glow);
  const tun=new THREE.Mesh(new THREE.PlaneGeometry(.55,20),new THREE.MeshBasicMaterial({color:0x0b0f1c}));tun.position.z=.06;cutG.add(tun);
  const fall=new THREE.Mesh(new THREE.SphereGeometry(.55,20,14),new THREE.MeshBasicMaterial({color:0xffffff}));fall.position.z=.5;cutG.add(fall);
  const fhalo=new THREE.Mesh(new THREE.CircleGeometry(1.3,32),new THREE.MeshBasicMaterial({color:0x7fe8ff,transparent:true,opacity:.45,blending:THREE.AdditiveBlending,depthWrite:false}));fhalo.position.z=.4;cutG.add(fhalo);
  const trail=[...Array(8)].map((_,k)=>{const m=new THREE.Mesh(new THREE.CircleGeometry(.4-k*.04,16),new THREE.MeshBasicMaterial({color:0x7fe8ff,transparent:true,opacity:.5-k*.06,depthWrite:false}));m.position.z=.3;cutG.add(m);return m});
  const vmax=Math.max(1,...S0.stages.map(x=>x.v||0)),yOf=tt=>10-20*clamp(value(tt)/vmax,0,1);
  // fx.bounce (step, per stage): faller swings pole to pole forever (no air drag), starting from where it is
  const fyAt=tt=>{const i=stageAt(tt),st=i>=0?S0.stages[i]:null;if(!st||!(+st.fx.bounce>0))return yOf(tt);const y0=yOf(st.at),ph=Math.acos(clamp(y0/10,-1,1));return 10*Math.cos(ph+Math.PI*(tt-st.at)/1.7)};
  // fx.blackout (step): sunlight on Earth holds until this stage, then cuts with a white flash + dark sweep (light delay moments, e.g. 8 min 20 s)
  const boSt=S0.stages.find(x=>+x.fx.blackout>0);
  // fx.asteroid (0-1): rocky asteroid with a fire trail flies in from the top right; 1 = impact on Earth's face (flash + glowing crater). fx.fire (0-1): Earth glows orange (burning sky)
  const useRock=S0.stages.some(x=>x.fx.asteroid!=null),impSt=S0.stages.find(x=>+x.fx.asteroid>=1);
  const rockG=new THREE.IcosahedronGeometry(1,2),rp=rockG.attributes.position;for(let i=0;i<rp.count;i++){const f=.78+rnd()*.38;rp.setXYZ(i,rp.getX(i)*f,rp.getY(i)*f*.85,rp.getZ(i)*f)}rockG.computeVertexNormals();
  const rock=new THREE.Mesh(rockG,new THREE.MeshLambertMaterial({color:0x6b5a4a,emissive:0x3a1a08,flatShading:true}));scene.add(rock);
  const RP0=new THREE.Vector3(-9,11,-2),RP1=new THREE.Vector3(3.2,5.2,8.2);
  const fire=[...Array(9)].map((_,k)=>{const m=new THREE.Mesh(new THREE.CircleGeometry(1,24),new THREE.MeshBasicMaterial({color:k<3?0xfff1b0:k<6?0xff9a2a:0xff4a1a,transparent:true,opacity:0,blending:THREE.AdditiveBlending,depthWrite:false}));scene.add(m);return m});
  const crater=new THREE.Mesh(new THREE.CircleGeometry(1,32),new THREE.MeshBasicMaterial({color:0xff6a1a,transparent:true,opacity:0,blending:THREE.AdditiveBlending,depthWrite:false}));crater.position.copy(RP1).multiplyScalar(1.01);crater.lookAt(RP1.clone().multiplyScalar(2));scene.add(crater);
  const blast=new THREE.Mesh(new THREE.RingGeometry(.8,1.4,48),new THREE.MeshBasicMaterial({color:0xffe0a0,transparent:true,opacity:0,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide}));blast.position.copy(crater.position);blast.quaternion.copy(crater.quaternion);scene.add(blast);
  const spoof=new THREE.Mesh(new THREE.RingGeometry(9,12.5,56),new THREE.MeshBasicMaterial({color:0xfff2c0,transparent:true,opacity:0,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide}));spoof.position.copy(sunM.position);scene.add(spoof);
  // 12-10: cutaway layer labels (viewers couldn't tell what they were looking at), fx.faller 0 hides tunnel + faller,
  // fx.coreCold (0-1) cools the core from orange to dead grey-blue, fx.field (0-1) cyan magnetic field lines that flicker as they die, fx.atmo (0-1, default 1) thins the air glow
  const layerM=cutG.children.slice(0,4),layerC=layerM.map(m=>m.material.color.clone()),coldC=[0x4a4038,0x5a4a52,0x5d6f86,0x9fb2c8].map(c=>new THREE.Color(c));
  const tag=(txt,x,y,w)=>{const c=document.createElement('canvas');c.width=512;c.height=128;const q=c.getContext('2d');q.font='900 64px Arial Black, Arial, sans-serif';q.textAlign='center';q.textBaseline='middle';q.lineJoin='round';q.lineWidth=14;q.strokeStyle='rgba(6,10,20,.95)';q.strokeText(txt,256,64);q.fillStyle='#ffffff';q.fillText(txt,256,64);
   const sp=new THREE.Sprite(new THREE.SpriteMaterial({map:new THREE.CanvasTexture(c),transparent:true,depthTest:false}));sp.position.set(x,y,.9);sp.scale.set(w,w/4,1);cutG.add(sp);return sp};
  const noFall=S0.stages.some(x=>x.fx.faller!=null&&+x.fx.faller===0),ang=-.62;
  const lab=(noFall?[['CRUST',-9.4,6.6,6],['MANTLE',0,7.6,6.4],['OUTER CORE',0,3.7,7],['INNER CORE',0,0,6.4]]:[['CRUST',Math.cos(ang)*11.6+1.2,Math.sin(ang)*11.6,6],['MANTLE',Math.cos(ang)*7.7+1,Math.sin(ang)*7.7,6.4],['OUTER CORE',Math.cos(ang)*3.75+2.4,Math.sin(ang)*3.75,6.6],['INNER CORE',3,-.3,6.2]]).map(([n,x,y,w])=>tag(n,x,y,w));
  /* 12-24 (SIM #029): fx.rings 0-1 = Saturn-style ring around Earth's equator (inside the Roche limit, 1.25-2.2 Earth radii). Bands of icy rock drawn on a
     radial canvas, lit by the Sun, front half over the globe and back half hidden behind it. Rising from 0 the ring forms as a debris arc that sweeps all the way
     round (a broken-up asteroid smearing out); falling, it thins and fades. The camera pulls back while a ring shows so the ring's ends stay in frame. */
  const useRings=S0.stages.some(x=>x.fx.rings!=null),ringG=new THREE.Group();scene.add(ringG);ringG.visible=false;let ringM=null,ringK=-1;
  if(useRings){const rc=document.createElement('canvas');rc.width=rc.height=512;const rq=rc.getContext('2d'),RI=12.2,RO=19.5;
   for(let r=RI/RO*256;r<256;r+=1){const u=(r/256*RO-RI)/(RO-RI),gap=Math.abs(u-.62)<.035?.12:1,b=.55+.45*Math.sin(u*41)*Math.sin(u*13+1),a=(u<.06?u/.06:u>.92?(1-u)/.08:1)*gap*(.45+.4*b);
    const v=Math.round(190+50*b),w=Math.round(170+40*b);rq.strokeStyle=`rgba(${v},${w},${Math.round(150+60*b)},${a.toFixed(3)})`;rq.lineWidth=1.6;rq.beginPath();rq.arc(256,256,r,0,6.2832);rq.stroke()}
   ringM=new THREE.MeshLambertMaterial({map:new THREE.CanvasTexture(rc),transparent:true,side:THREE.DoubleSide,depthWrite:false,emissive:0x2a2418});
   const rm=new THREE.Mesh(new THREE.RingGeometry(RI,RO,160,1),ringM);rm.rotation.x=-Math.PI/2+.42;ringG.add(rm);ringG.rotation.z=.22;ringG.userData.m=rm;ringG.userData.R=[RI,RO]}
  const useField=S0.stages.some(x=>x.fx.field!=null),fieldG=new THREE.Group();scene.add(fieldG);fieldG.visible=false;
  if(useField){[12.4,14.2,16.6].forEach((Lr,li)=>[0,1.05,2.1].forEach(rot=>[-1,1].forEach(sd=>{const th0=Math.asin(Math.sqrt(10/Lr)),pts=[];for(let k=0;k<=48;k++){const th=th0+(Math.PI-2*th0)*k/48,r=Lr*Math.sin(th)**2;pts.push(new THREE.Vector3(sd*r*Math.sin(th),r*Math.cos(th),0))}
   const ln=new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts),new THREE.LineBasicMaterial({color:0x7ff0ff,transparent:true,opacity:.6,blending:THREE.AdditiveBlending,depthWrite:false}));ln.rotation.y=rot;ln.userData.k=li*6+rot*3+sd;fieldG.add(ln)})))}
  update=t=>{const sunOn=fxAt(t,'sun',1),frz=fxAt(t,'freeze',0),city=fxAt(t,'citylights',0),zoom=fxAt(t,'zoom',0);
   // with a blackout stage the Sun pops (sharpened, flash ring) instead of shrinking slowly, and Earth stays lit until the blackout
   const sk=boSt?clamp((sunOn-.35)/.3,0,1):sunOn,sq=boSt?sk*sk*(3-2*sk):sunOn,sb=boSt?4*sq*(1-sq):0,lit=boSt?(t<boSt.at?1:0):sunOn;
   sunM.visible=sq>.02;sunM.scale.setScalar(Math.max(.001,sq*(1+.2*sb)));spoof.visible=sb>.02;spoof.material.opacity=sb*.9;spoof.scale.setScalar(1+1.2*(1-sq));
   light.intensity=1.2*lit;key.intensity=1.5*lit;stars.material.opacity=.35+.5*(1-sunOn);
   /* 12-13 (SIM #021): fx.night 0-1 = Earth seen at night: key/fill/ambient drop to ~15 % so the globe goes dark blue and city lights + meteors pop (sun:0.15 alone left it day-bright) */
   {const nk=clamp(fxAt(t,'night',0),0,1);if(nk>0){light.intensity*=1-.85*nk;key.intensity*=1-.85*nk;hemi.intensity=.15*(1-.8*nk);amb.intensity=.25*(1-.6*nk)}}
   /* 12-11 (SIM #019): fx.giant 0-1 = Sun swells into a mottled red giant (x6, deep red-orange, Earth lit red); fx.dwarf 0-1 = it collapses to a tiny white-blue dwarf */
   {const gi=clamp(fxAt(t,'giant',0),0,1),dw=clamp(fxAt(t,'dwarf',0),0,1);if(gi>0||dw>0){const C=THREE.Color;if(!sunM.material.map){sunM.material.map=sunTex;sunM.material.needsUpdate=true}
    sunM.scale.multiplyScalar((1+5.2*gi)*(1-.8*dw));sunM.rotation.y=t*.15;
    sunM.material.color.set(0xffd34d).lerp(new C(0xff4a1a),gi).lerp(new C(0xe6efff),dw);halo.material.color.set(0xffa31a).lerp(new C(0xff2a0a),gi).lerp(new C(0x8fb8ff),dw);halo.material.opacity=.25+.25*gi+.35*dw+.05*gi*Math.sin(t*3);halo.scale.setScalar(1+.25*gi+2.6*dw);
    light.color.set(0xfff2d0).lerp(new C(0xff5a2a),gi).lerp(new C(0xcfe0ff),dw);key.color.copy(light.color);key.intensity*=(1+.5*gi)*(1-.7*dw);light.intensity*=(1+.4*gi)*(1-.7*dw);stars.material.opacity=Math.max(stars.material.opacity,.35+.5*dw)}}
   ice.material.opacity=frz*.92;atm.material.opacity=.18*(1-frz*.7);lights.material.opacity=city;
   earth.rotation.y=t*.12;ice.rotation.y=earth.rotation.y;if(useTilt){const tl=-num(fxAt(t,'tilt',23.4),23.4)*Math.PI/180;earth.rotation.z=ice.rotation.z=axG.rotation.z=tl;earth.rotation.y=t*.6;ice.rotation.y=earth.rotation.y}amb.intensity=.12+.15*(1-sunOn);
   const cut=fxAt(t,'cut',0,.5);cutG.visible=cut>.02;cutG.children.forEach(m=>{if(m.material.userData.o==null)m.material.userData.o=m.material.opacity;m.material.opacity=m.material.userData.o*cut;m.material.transparent=cut<.98||m.material.blending===THREE.AdditiveBlending||m.material.userData.o<1});
   [emat,ice.material,atm.material].forEach(m=>{m.clippingPlanes=cut>.02?[clip]:null});if(cut>.02){sunM.visible=false;earth.rotation.y=0;lights.material.opacity=0}
   {const cc=fxAt(t,'coreCold',0);layerM.forEach((m,k)=>m.material.color.copy(layerC[k]).lerp(coldC[k],k>=2?cc:cc*.5));glow.material.opacity*=(1-cc);
    lab.forEach(sp=>{sp.material.transparent=true;sp.material.opacity=clamp((cut-.6)/.3,0,1)});if(noFall){[tun,fall,fhalo,...trail].forEach(m=>m.visible=false)}
    const fld=useField?fxAt(t,'field',1):0;fieldG.visible=fld>.02;fieldG.rotation.y=t*.15;fieldG.children.forEach(l=>{const fl=fld<.7?(.55+.45*Math.sin(t*17+l.userData.k*2.3)):1;l.material.opacity=.95*fld*fl});
    atm.material.opacity*=clamp(fxAt(t,'atmo',1),0,1)}
   {const m=useMoon?fxAt(t,'moon',0):0,k=clamp((m-.35)/.3,0,1),q=k*k*(3-2*k),b=useMoon?4*q*(1-q):0;moonM.visible=q>.01&&cut<=.02;moonM.scale.setScalar(Math.max(.001,q*(1+.25*b)));moonM.rotation.y=t*.2;mglow.visible=moonM.visible;mglow.material.opacity=.18*q+.5*b;poof.visible=b>.02&&cut<=.02;poof.material.opacity=b*.9;poof.scale.setScalar(1+1.4*(1-q))}
   const fy=fyAt(t);fall.position.y=fy;fhalo.position.y=fy;fhalo.scale.setScalar(1+.15*Math.sin(t*10));trail.forEach((m,k)=>m.position.y=fyAt(Math.max(0,t-(k+1)*.06)));
   {const a=useRock?fxAt(t,'asteroid',0):0,on=useRock&&a>.001&&a<.995&&cut<=.02;rock.visible=on;
    const q=a*a*(3-2*a),pos=RP0.clone().lerp(RP1,q),dir=RP0.clone().sub(RP1).normalize();rock.position.copy(pos);rock.scale.setScalar(1.1+1.2*q);rock.rotation.set(t*.9,t*1.3,t*.4);
    fire.forEach((m,k)=>{m.visible=on;const d=(k+1)*(1.6+1.2*q);m.position.copy(pos).addScaledVector(dir,d*.55);m.scale.setScalar((1.1+1.2*q)*(1.25-k*.09)*(1+.12*Math.sin(t*20+k)));m.lookAt(cam.position);m.material.opacity=(.6-k*.05)*clamp(a*8,0,1)});
    const ia=impSt?t-impSt.at:-1,fr=fxAt(t,'fire',0);crater.visible=ia>=0&&a>=.995;crater.scale.setScalar(1.6+.25*Math.sin(t*6));crater.material.opacity=ia>=0?.9*Math.max(.45,1-ia/6):0;
    blast.visible=ia>=0&&ia<2.2;blast.material.opacity=.9*(1-ia/2.2);blast.scale.setScalar(1+ia*5);
    if(fr>.01){atm.material.color.setRGB(.44+.56*fr,.72-.3*fr,1-.85*fr);atm.material.opacity=Math.max(atm.material.opacity,.18+.4*fr*(.85+.15*Math.sin(t*8)));emat.color.setRGB(1,1-.65*fr,1-.85*fr);emat.emissive.setRGB(.45*fr,.07*fr,0)}else{atm.material.color.set(0x6fb7ff);emat.color.setRGB(1,1,1);emat.emissive.setRGB(0,0,0)}}
   // Earth centred between the counter card and captions, never cut off (radius 10 fits width up to zoom 1)
   let rpull=0;if(useRings){const rg=clamp(fxAt(t,'rings',0),0,1),k=Math.round(rg*60);ringG.visible=rg>.01&&cut<=.02;rpull=clamp(rg*3,0,1);
    if(k!==ringK){ringK=k;const m=ringG.userData.m,[RI,RO]=ringG.userData.R;m.geometry.dispose();m.geometry=new THREE.RingGeometry(RI,RI+(RO-RI)*(.35+.65*clamp(rg*1.6,0,1)),160,1,-.6,6.2832*clamp(rg*1.5,.02,1))}
    ringM.opacity=clamp(rg*2.2,0,1);ringG.userData.m.rotation.z=t*.05}
   const d=60-zoom*13+18*rpull;cam.fov=50;cam.updateProjectionMatrix();cam.position.set(Math.sin(t*.05)*3,2,d);cam.lookAt(0,2,0)};
 }else if(S0.template==='cabin'){
  /* 12-13 (LONG #006): bright ISS cabin. White module with racks, yellow handrails, cables and stowage bags, a round window with Earth
     turning below (16 sunrises a day), a floating blocky astronaut WITH a face (eyes blink, brows, mouth). Built for colour + a recognisable
     character in frame 1 (LESSONS rule 18: 4 dark wireframe longs had 0-1.8% CTR). fx (all 0-1 unless noted):
     grow = spine stretch (torso/neck longer + gold height line vs a red "launch height" line on a ruler), puffy = round red face,
     thin = bird legs, xray = body turns see-through and shows the skeleton, bone = skeleton fades/holes (bone loss), eyes = glowing swollen eyes,
     exercise = runs on a treadmill under bungee straps, sleep = sleeping bag + eyes shut, night = night side in the window + blue cabin light,
     twin = ghost twin standing on the right (feet on a green "EARTH" pad), dna = spinning double helix beside him, gravity = everything drops,
     he slumps on the floor, sick = green face. view: null (3/4 wide) | 'head' (face fills the frame) | 'window' (over the shoulder at Earth) | 'side' (full body + ruler). */
  scene.background=new THREE.Color(0xdde4ec);scene.fog=null;hemi.intensity=.95;hemi.color.set(0xffffff);hemi.groundColor.set(0xb8c4d6);sun.intensity=.55;sun.position.set(8,30,26);
  const mod=new THREE.Group();scene.add(mod);const lamps=[];
  // shell: floor, ceiling, back wall (window wall), side panels; front left open for the camera
  B(44,.4,14,0xc9d1dc,0,-5.2,0,mod);B(44,.4,14,0xe9eef4,0,5.2,0,mod);B(44,10.8,.4,0xe3e8ef,0,0,-6.2,mod);
  const rackC=[0xf3f5f8,0xe6ebf1,0xd7dee8,0xeef2f6];
  for(let i=-5;i<=5;i++){if(Math.abs(i)<=1)continue;const x=i*3.9;
   B(3.6,4.6,.5,rackC[(i+9)%4],x,2.4,-5.85,mod);B(3.6,4.6,.5,rackC[(i+7)%4],x,-2.7,-5.85,mod);
   B(.25,.25,1.1,0xf2c230,x-1.6,0,-5.4,mod);// handrail stubs
   if(i%2)B(1.1,.7,.2,0x1b2738,x+.6,2.9,-5.5,mod);// laptop body
   if(i%2){const s=B(.95,.55,.05,0x47b8ff,x+.6,2.95,-5.38,mod);s.material=new THREE.MeshBasicMaterial({color:0x5ec8ff})}
   B(1.4,1.0,.9,[0xffffff,0xe9e1cf,0xf7f7f2][(i+6)%3],x-.7,-3.6,-5.2,mod);// stowage bag
   const lp=B(3.2,.12,1.2,0xffffff,x,5.0,-2.5,mod);lp.material=new THREE.MeshBasicMaterial({color:0xfff8e8});lamps.push(lp)}
  B(16,.22,.22,0xf2c230,-13,.9,-5.3,mod);B(16,.22,.22,0xf2c230,13,.9,-5.3,mod);B(44,.22,.22,0xf2c230,0,-4.4,-4.0,mod);B(7.4,10.4,.3,0xb9c3d1,0,0,-5.9,mod);// long handrails
  [[-14,1.6,0xd63a3a],[13,-1.2,0x2f6fe0],[-8,-3.9,0x2aa84a],[18,3.6,0xff8a1f]].forEach(([x,y,c])=>B(.6,1.4,.6,c,x,y,-5.3,mod));// extinguisher, bags, kit
  for(let k=0;k<5;k++){const c=new THREE.Mesh(new THREE.CylinderGeometry(.07,.07,8,6),L([0x2b2b2b,0x3b6bd8,0xd8d8d8][k%3]));c.rotation.z=Math.PI/2;c.position.set(-18+k*9,4.4-(k%2)*.3,-5.5);mod.add(c)}
  // plant (Veggie): green leaves for colour
  const veg=new THREE.Group();veg.position.set(-11,-1.2,-5.2);mod.add(veg);B(2,1.2,1,0xf5f5f5,0,0,0,veg);for(let k=0;k<7;k++)B(.35,.6,.35,0x3cc25a,-.75+k*.25,.85+(k%2)*.2,0,veg);
  // round window in the back wall: Earth below, black space above, terminator sweeps for sunrises
  const wc=document.createElement('canvas');wc.width=wc.height=512;const wq=wc.getContext('2d');const wTex=new THREE.CanvasTexture(wc);
  const WIN=new THREE.Group();WIN.position.set(0,.9,-5.6);mod.add(WIN);
  const glass=new THREE.Mesh(new THREE.CircleGeometry(3.2,48),new THREE.MeshBasicMaterial({map:wTex}));glass.position.z=.02;WIN.add(glass);
  const frame=new THREE.Mesh(new THREE.TorusGeometry(3.35,.38,10,48),L(0x9aa6b8));frame.position.z=.15;WIN.add(frame);
  for(let k=0;k<8;k++){const b=B(.25,.25,.3,0x5d6878,Math.cos(k*Math.PI/4)*3.35,Math.sin(k*Math.PI/4)*3.35,.45,WIN)}
  const land=[];for(let k=0;k<10;k++)land.push([rnd(),rnd(),.08+rnd()*.14,.03+rnd()*.06,rnd()*3]);const cloud=[];for(let k=0;k<22;k++)cloud.push([rnd(),rnd(),.02+rnd()*.05,.005+rnd()*.012]);
  const stars=[];for(let k=0;k<60;k++)stars.push([rnd()*512,rnd()*230,rnd()]);
  const drawWin=(t,night)=>{const q=wq;q.fillStyle='#02040c';q.fillRect(0,0,512,512);stars.forEach(([x,y,b])=>{q.fillStyle=`rgba(255,255,255,${.3+.6*b})`;q.fillRect(x,y,2,2)});
   const R0=900,cx=256,cy=250+R0;q.save();q.beginPath();q.arc(cx,cy,R0,0,6.3);q.clip();
   const dayC=`rgb(${Math.round(40-25*night)},${Math.round(120-80*night)},${Math.round(215-140*night)})`;q.fillStyle=dayC;q.fillRect(0,0,512,512);
   const sh=(t*.06)%1;land.forEach(([x,y,w,h,r])=>{q.fillStyle=night>.5?'#0c1a12':'#4f9a45';q.beginPath();q.ellipse(((x-sh+1)%1)*700-90,250+y*270,w*512,h*512,r,0,6.3);q.fill()});
   if(night>.4){q.fillStyle=`rgba(255,200,90,${(night-.4)*1.4})`;land.forEach(([x,y,w])=>{for(let j=0;j<6;j++)q.fillRect(((x-sh+1)%1)*700-90+(j-3)*w*60,250+y*270+(j%3)*6,3,3)})}
   cloud.forEach(([x,y,w,h])=>{q.fillStyle=`rgba(255,255,255,${.7-.5*night})`;q.beginPath();q.ellipse(((x-sh*1.2+2)%1)*640-60,250+y*270,w*512,h*512,0,0,6.3);q.fill()});q.restore();
   const halo=q.createRadialGradient(cx,cy,R0-40,cx,cy,R0+30);halo.addColorStop(0,'rgba(120,200,255,0)');halo.addColorStop(.55,`rgba(150,215,255,${.85-.5*night})`);halo.addColorStop(1,'rgba(120,200,255,0)');q.fillStyle=halo;q.beginPath();q.arc(cx,cy,R0+30,0,6.3);q.fill();
   wTex.needsUpdate=true};
  // the astronaut (blocky, with a face)
  const SK=0xf2c79b,ast=new THREE.Group();scene.add(ast);const body=new THREE.Group();ast.add(body);
  const neck=B(.45,.3,.45,SK,0,2.95,0,body);const head=new THREE.Group();head.position.y=3.45;body.add(head);FOCUS.push(head);
  const skull=B(1.1,1.1,1.1,SK,0,0,0,head);const hairT=B(1.16,.3,1.16,0x5a3a22,0,.62,0,head);B(1.16,.5,.25,0x5a3a22,0,.35,-.5,head);
  const spikes=[];for(let k=0;k<6;k++)spikes.push(B(.22,.5,.22,0x5a3a22,-.4+k*.16,.9,(k%2?.15:-.2),head));// hair floats up in zero g
  const eyeW=[-1,1].map(s=>B(.26,.22,.05,0xffffff,s*.25,.08,.56,head)),pup=[-1,1].map(s=>B(.12,.14,.06,0x1d2433,s*.25,.07,.59,head));
  const brow=[-1,1].map(s=>B(.3,.07,.05,0x4a2e1a,s*.25,.3,.57,head));const mouth=B(.36,.08,.05,0x9c3b32,0,-.28,.57,head);
  const cheek=[-1,1].map(s=>{const m=B(.22,.14,.04,0xff7a7a,s*.36,-.12,.565,head);m.material.transparent=true;m.material.opacity=0;return m});
  const torso=B(1.45,1.6,.75,0x22408a,0,2.0,0,body);B(.35,.3,.05,0xf2c230,-.4,2.45,.4,body);B(1.5,.2,.8,0x18306a,0,1.25,0,body);// polo + patch + belt
  const arm=x=>{const p=new THREE.Group();p.position.set(x,2.65,0);body.add(p);B(.46,.6,.46,0x22408a,0,-.2,0,p);B(.42,1.0,.42,SK,0,-.85,0,p);return p};
  const leg=x=>{const p=new THREE.Group();p.position.set(x,1.15,0);body.add(p);const th=B(.62,1.35,.62,0x8a7d5c,0,-.68,0,p);B(.6,.32,.8,0xcfd4da,0,-1.4,.1,p);return {p,th}};
  const la=arm(-1.0),ra=arm(1.0),ll=leg(-.36),rl=leg(.36);
  // x-ray skeleton (inside the body)
  const xr=new THREE.Group();body.add(xr);const xm=new THREE.MeshBasicMaterial({color:0x7ff3ff,transparent:true,opacity:0,depthTest:false});const X=(w,h,d,x,y,z)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),xm);m.position.set(x,y,z);m.renderOrder=5;xr.add(m);return m};
  const spine=[];for(let k=0;k<9;k++)spine.push(X(.22,.13,.2,0,1.3+k*.19,0));X(.8,.7,.6,0,3.45,0);[-1,1].forEach(s=>{X(.16,1.2,.16,s*.36,.45,0);X(.15,1.0,.15,s*.36,-.6,0);X(.12,.9,.12,s*1.0,2.1,0)});X(.9,.25,.3,0,1.22,0);
  const holes=[];for(let k=0;k<10;k++){const h=new THREE.Mesh(new THREE.BoxGeometry(.09,.09,.24),new THREE.MeshBasicMaterial({color:0x10202a,transparent:true,opacity:0,depthTest:false}));h.renderOrder=6;h.position.set((k%2?-1:1)*.36+(k%3-1)*.03,-1+k*.17,0);xr.add(h);holes.push(h)}
  // treadmill + bungee straps, sleeping bag, twin, DNA, floating items
  const tread=new THREE.Group();tread.position.set(-6,-4.9,0);scene.add(tread);B(3.2,.35,1.8,0x30343c,0,0,0,tread);const belt=B(2.8,.08,1.5,0x15171b,0,.2,0,tread);
  const straps=[-1,1].map(s=>{const m=new THREE.Mesh(new THREE.CylinderGeometry(.05,.05,3.4,6),L(0x2f6fe0));m.position.set(s*.7,1.8,.1);tread.add(m);return m});
  const bag=B(1.9,4.6,1.3,0x2c8f4e,0,1.6,0,body);bag.visible=false;
  const twin=new THREE.Group();twin.position.set(6.6,-4.8,1);scene.add(twin);const tm=new THREE.MeshLambertMaterial({color:0x6fe08a,transparent:true,opacity:0});
  [[1.1,1.1,1.1,0,4.95],[1.45,1.6,.75,0,3.55],[.62,1.35,.62,-.36,2.1],[.62,1.35,.62,.36,2.1],[.42,1.5,.42,-1,3.4],[.42,1.5,.42,1,3.4]].forEach(([w,h,d,x,y])=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),tm);m.position.set(x,y-.6,0);twin.add(m)});
  const pad=new THREE.Mesh(new THREE.CylinderGeometry(1.5,1.5,.15,24),new THREE.MeshBasicMaterial({color:0x2fd16a,transparent:true,opacity:0}));pad.position.y=.05;twin.add(pad);
  const dna=new THREE.Group();dna.position.set(-5.2,1.2,.5);scene.add(dna);const dmA=new THREE.MeshBasicMaterial({color:0xff4fa3,transparent:true,opacity:0}),dmB=new THREE.MeshBasicMaterial({color:0x37c8ff,transparent:true,opacity:0}),dmR=new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:0});
  for(let k=0;k<22;k++){const a=k*.55,y=-3.2+k*.3;const s1=new THREE.Mesh(new THREE.SphereGeometry(.17,8,6),dmA);s1.position.set(Math.cos(a)*.9,y,Math.sin(a)*.9);dna.add(s1);const s2=new THREE.Mesh(new THREE.SphereGeometry(.17,8,6),dmB);s2.position.set(-Math.cos(a)*.9,y,-Math.sin(a)*.9);dna.add(s2);
   if(k%2===0){const r=new THREE.Mesh(new THREE.BoxGeometry(1.8,.05,.05),dmR);r.position.set(0,y,0);r.rotation.y=-a;dna.add(r)}}
  const items=[];[[0xff5a5a,.5,.18,.3],[0xf2c230,.18,.7,.18],[0x47b8ff,.35,.35,.35],[0xffffff,.6,.08,.4],[0x8b5cf6,.3,.3,.12],[0x2fd16a,.22,.5,.22]].forEach(([c,w,h,d],k)=>{const m=B(w,h,d,c,0,0,0);items.push({m,ph:k*1.7,x:-9+k*3.8,y:-1+((k*37)%5)-1.5,z:-1.5+(k%3)})});
  const water=new THREE.Mesh(new THREE.SphereGeometry(.32,16,12),new THREE.MeshLambertMaterial({color:0x5fc8ff,transparent:true,opacity:.75}));scene.add(water);
  // height ruler (right of the astronaut) with the launch-height line (red) and the current height line (gold)
  const rul=new THREE.Group();rul.position.set(2.4,0,.6);scene.add(rul);B(.25,6.4,.12,0xffffff,0,2.2,0,rul);for(let k=0;k<14;k++)B(k%2?.25:.5,.05,.14,0x1d2433,-.12,-.9+k*.48,.03,rul);
  const lineR=B(1.6,.08,.16,0xff3b4f,-.6,0,.06,rul),lineG=B(1.6,.1,.18,0xffcf3a,-.6,0,.1,rul);rul.visible=S0.stages.some(x=>x.fx.grow!=null);
  const BASEH=3.45+.62+.55;// launch height: top of the hair at grow 0 (body space)
  /* 12-16 (LONG #008 no-suit): vacuum kit. fx (0-1): vac = decompression alarm (red pulsing cabin light), hatch = the round window opens to
     black space (red frame), air = air streams rush out through the hatch, exhale = breath cloud out of the mouth, boil = bubbles fizz off
     tongue + eyes, frost = skin goes pale blue with ice flecks on the face, swell = body puffs up (up to ~1.35x), out = unconscious (eyes shut,
     limp slow tumble, arms float up), heart = glowing heart on the chest (fx.slow 0-1 slows the beat), space = outside the station (module
     hidden, black sky, stars, big Earth below), grab = a suited crewmate floats in from the right and takes his arm. */
  const VX={};{const pm=new THREE.MeshBasicMaterial({color:0xeaf6ff,transparent:true,opacity:0,depthWrite:false});VX.air=[];for(let k=0;k<46;k++){const m=new THREE.Mesh(new THREE.BoxGeometry(.5+rnd()*.9,.07,.07),pm);scene.add(m);VX.air.push({m,ph:rnd(),y:-3+rnd()*7,z:-4+rnd()*8,x:-14+rnd()*28})}VX.pm=pm;
   const cm=new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:0,depthWrite:false});VX.puff=[];for(let k=0;k<9;k++){const m=new THREE.Mesh(new THREE.SphereGeometry(.22,10,8),cm.clone());head.add(m);VX.puff.push({m,ph:k/9})}VX.cm=cm;
   const bm=new THREE.MeshBasicMaterial({color:0xdff6ff,transparent:true,opacity:0,depthTest:false});VX.bub=[];for(let k=0;k<16;k++){const m=new THREE.Mesh(new THREE.SphereGeometry(.05+.04*(k%3),8,6),bm);m.renderOrder=7;head.add(m);VX.bub.push({m,ph:rnd(),o:k<8?[(k%4-1.5)*.08,-.28,.6]:[(k%2?-1:1)*.25,.08,.6]})}VX.bm=bm;
   /* 12-17: frost = blue ice crystals (crossed bars) round the edge of the face + a cyan rim glow; the skin only tints a little,
      so the face stays a face (12-16: 14 white boxes over the whole face read as a white mask, not ice) */
   const fm=new THREE.MeshBasicMaterial({color:0x8fe3ff,transparent:true,opacity:0});VX.ice=[];const rimPts=[];for(let k=0;k<22;k++){const a=k/22*Math.PI*2,r=.47+.04*rnd();rimPts.push([Math.cos(a)*r,Math.sin(a)*r*.98])}
   rimPts.forEach(([x,y],k)=>{const g=new THREE.Group(),sz=.09+.07*rnd();[0,1,2].forEach(j=>{const b=new THREE.Mesh(new THREE.BoxGeometry(sz,.022,.02),fm);b.rotation.z=j*Math.PI/3;g.add(b)});g.position.set(Math.max(-.5,Math.min(.5,x)),Math.max(-.5,Math.min(.5,y)),.57);g.rotation.z=rnd();head.add(g);VX.ice.push(g)});VX.fm=fm;
   VX.rim=new THREE.Mesh(new THREE.BoxGeometry(1.26,1.26,1.26),new THREE.MeshBasicMaterial({color:0x5fd0ff,transparent:true,opacity:0,side:THREE.BackSide,blending:THREE.AdditiveBlending,depthWrite:false}));head.add(VX.rim);
   const hm=new THREE.MeshBasicMaterial({color:0xff2a4a,transparent:true,opacity:0,depthTest:false});VX.heart=new THREE.Group();VX.heart.position.set(-.25,2.25,.42);body.add(VX.heart);
   [[-.13,.08],[.13,.08]].forEach(([x,y])=>{const m=new THREE.Mesh(new THREE.SphereGeometry(.17,12,10),hm);m.position.set(x,y,0);m.renderOrder=8;VX.heart.add(m)});const hb=new THREE.Mesh(new THREE.BoxGeometry(.3,.3,.2),hm);hb.rotation.z=Math.PI/4;hb.position.y=-.1;hb.renderOrder=8;VX.heart.add(hb);VX.hm=hm;
   const sg=[];for(let k=0;k<500;k++)sg.push(new THREE.Vector3((rnd()-.5)*400,(rnd()-.2)*260,-120-rnd()*60));VX.stars=new THREE.Points(new THREE.BufferGeometry().setFromPoints(sg),new THREE.PointsMaterial({color:0xffffff,size:1.6,sizeAttenuation:false}));scene.add(VX.stars);
   const ec=document.createElement('canvas');ec.width=1024;ec.height=512;const eq=ec.getContext('2d');eq.fillStyle='#1d64c4';eq.fillRect(0,0,1024,512);eq.fillStyle='#3f9a4c';for(let k=0;k<14;k++){eq.beginPath();eq.ellipse(rnd()*1024,60+rnd()*392,30+rnd()*110,14+rnd()*50,rnd()*3,0,6.3);eq.fill()}
   eq.fillStyle='rgba(255,255,255,.8)';for(let k=0;k<110;k++){eq.beginPath();eq.ellipse(rnd()*1024,rnd()*512,8+rnd()*50,3+rnd()*10,rnd()*.6,0,6.3);eq.fill()}
   VX.earth=new THREE.Mesh(new THREE.SphereGeometry(60,64,40),new THREE.MeshLambertMaterial({map:new THREE.CanvasTexture(ec)}));/* 12-17: Earth rides with the camera (limb low-left, a gap under his feet); at (-35,-80,-80) in world space he looked like he stood ON the ball */VX.earth.position.set(-78,-98,-160);if(!cam.parent)scene.add(cam);cam.add(VX.earth);
   VX.halo=new THREE.Mesh(new THREE.SphereGeometry(62.5,64,40),new THREE.MeshBasicMaterial({color:0x6fc0ff,transparent:true,opacity:.35,blending:THREE.AdditiveBlending,side:THREE.BackSide,depthWrite:false}));VX.earth.add(VX.halo);
   // the rescuer: white suit, backpack, gold visor, one arm reaching out
   const cr=new THREE.Group();scene.add(cr);VX.crew=cr;const W_=0xf4f6f8;B(1.7,1.9,1.0,W_,0,2.0,0,cr);B(1.5,1.6,.7,0xd9dde3,0,2.1,-.8,cr);const hel=new THREE.Mesh(new THREE.SphereGeometry(.85,20,16),L(W_));hel.position.y=3.6;cr.add(hel);FOCUS.push(hel);
   const vis=new THREE.Mesh(new THREE.SphereGeometry(.62,20,16,0,Math.PI*2,0,Math.PI*.55),new THREE.MeshLambertMaterial({color:0xffb52e,emissive:0x5a3200}));vis.rotation.x=Math.PI/2;vis.position.set(0,3.55,.38);cr.add(vis);
   B(.5,.3,.3,0xd63a3a,-.5,2.6,.52,cr);B(.3,.3,.3,0x2f6fe0,.4,2.6,.52,cr);[-1,1].forEach(s=>{B(.7,1.5,.7,W_,s*.45,.55,0,cr);B(.8,.4,1.0,0xcfd4da,s*.45,-.3,.15,cr)});
   VX.reach=new THREE.Group();VX.reach.position.set(-.95,2.7,0);cr.add(VX.reach);B(.55,1.6,.55,W_,0,-.7,0,VX.reach);B(.6,.5,.6,0xcfd4da,0,-1.6,0,VX.reach);B(.55,1.5,.55,W_,1.0,2.0,0,cr);cr.visible=false}
  const vacFx=(t,f)=>{const vc=f('vac'),ht=f('hatch'),ai=f('air'),eh=f('exhale'),bo=f('boil'),fr=f('frost'),sw=f('swell'),ou=f('out'),he=f('heart'),sl=f('slow'),sp=f('space'),gb=f('grab');
   const red=vc*(.55+.45*Math.max(0,Math.sin(t*6)));if(red>0){lamps.forEach(l=>l.material.color.setRGB(1,.95-.8*red,.9-.8*red));hemi.color.setRGB(1,1-.5*red,1-.55*red);scene.background.setRGB(.87-.2*red,.9-.62*red,.93-.65*red)}
   if(ht>0){const q=wq;q.fillStyle=`rgba(1,3,10,${ht})`;q.fillRect(0,0,512,512);q.fillStyle=`rgba(255,255,255,${ht})`;stars.forEach(([x,y,b])=>q.fillRect(x,y*2.2,2,2));wTex.needsUpdate=true;frame.material.color.setRGB(.6+.4*ht,.65-.45*ht,.72-.5*ht)}else frame.material.color.set(0x9aa6b8);
   VX.pm.opacity=ai*.85;VX.air.forEach(o=>{const k=(t*.9+o.ph)%1;o.m.visible=ai>0;o.m.position.set(o.x*(1-k),.9+(o.y-.9)*(1-k),-5.4+(o.z+5.4)*(1-k));o.m.lookAt(0,.9,-5.6);o.m.rotateY(Math.PI/2)});
   [VX.bm,VX.fm,VX.hm,VX.pm].forEach(m=>{m.transparent=true;m.depthWrite=false});VX.puff.forEach(o=>{o.m.material.transparent=true;o.m.material.depthWrite=false;const k=(t*.8+o.ph)%1;o.m.visible=eh>0;o.m.position.set(Math.sin(o.ph*20)*.3*k,-.3+.25*k,.7+1.6*k);o.m.scale.setScalar(.5+2.2*k);o.m.material.opacity=eh*.55*(1-k)});
   VX.bm.opacity=bo;VX.bub.forEach(o=>{const k=(t*1.6+o.ph)%1;o.m.visible=bo>0;o.m.position.set(o.o[0]+Math.sin(o.ph*30)*.25*k,o.o[1]+.35*k,o.o[2]+.25*k);o.m.scale.setScalar(.6+k)});
   if(fr>0){skull.material.color.lerp(new THREE.Color(0xb8dcff),fr*.28);neck.material.color.copy(skull.material.color)}else neck.material.color.setHex(SK);VX.fm.opacity=fr*.95;VX.ice.forEach((g,k)=>{g.visible=fr*22>k;g.scale.setScalar(.8+.25*Math.sin(t*2+k))});VX.rim.material.opacity=fr*(.45+.15*Math.sin(t*3));VX.rim.visible=fr>0;
   body.scale.set(1+.45*sw,1+.08*sw,1+.5*sw);if(sw>0){head.scale.x*=1+.18*sw;head.scale.z*=1+.18*sw;mouth.scale.x*=1+.5*sw}
   if(ou>0){eyeW.forEach(e=>e.scale.y=Math.min(e.scale.y,1-.85*ou));pup.forEach(p=>p.visible=p.visible&&ou<.5);la.rotation.z-=1.6*ou;ra.rotation.z+=1.6*ou;ast.rotation.z+=ou*(.22*Math.sin(t*.35));ast.rotation.x+=ou*.12*Math.sin(t*.27);brow.forEach(b=>b.rotation.z=0)}
   const bpm=1.4*(1-.75*sl),beat=Math.pow(Math.max(0,Math.sin(t*bpm*Math.PI*2)),8);VX.hm.opacity=he*.95;VX.heart.visible=he>0;VX.heart.scale.setScalar(.9+.35*beat);
   mod.visible=sp<.5;VX.stars.visible=sp>=.5;VX.earth.visible=sp>=.5;tread.visible=tread.visible&&sp<.5;rul.visible=rul.visible&&sp<.5;if(sp>=.5){scene.background.setRGB(.004,.01,.03);hemi.intensity=.75;hemi.color.setRGB(1,1,1);sun.intensity=.9;VX.earth.rotation.y=t*.03}
   VX.crew.visible=gb>0;if(gb>0){const k=ease3(gb);VX.crew.position.set(ast.position.x+2.6+10*(1-k),ast.position.y-.3+1.2*(1-k),ast.position.z-.6);VX.crew.rotation.set(0,-.5,.08*Math.sin(t*.6));VX.reach.rotation.z=-1.25*k;if(gb>.9){la.rotation.z=Math.min(la.rotation.z,0);ra.rotation.z=1.2}}};
  const ease3=k=>k*k*(3-2*k);
  const CW=0xffffff,CN=new THREE.Color(0x8fb4ff);
  update=t=>{const f=k=>clamp(fxAt(t,k,0),0,1),gr=f('grow'),pf=f('puffy'),th=f('thin'),xa=f('xray'),bn=f('bone'),ey=f('eyes'),ex=f('exercise'),sl=f('sleep'),nt=f('night'),tw=f('twin'),dn=f('dna'),gv=f('gravity'),sk=f('sick');
   const orbit=(t*(.35+1.6*fxAt(t,'orbit',0)))%1,nightW=Math.max(nt,clamp(Math.sin(orbit*Math.PI*2)*2-1.2,0,1)*fxAt(t,'orbit',0));drawWin(t,nightW);
   lamps.forEach(l=>l.material.color.setRGB(1,.97-.2*nt,.9+.1*nt));hemi.intensity=.95-.35*nt;hemi.color.setRGB(1-.3*nt,1-.2*nt,1);scene.background.setRGB(.87-.45*nt,.9-.4*nt,.93-.25*nt);
   // body shape
   torso.scale.y=1+.22*gr;torso.position.y=2.0+.17*gr;neck.position.y=2.95+.35*gr;head.position.y=3.45+.4*gr;la.position.y=ra.position.y=2.65+.33*gr;
   head.scale.set(1+.16*pf,1+.04*pf,1+.12*pf);cheek.forEach(c=>c.material.opacity=pf*.9);skull.material.color.setHex(SK);if(sk>0)skull.material.color.lerp(new THREE.Color(0x9ad48a),sk*.8);
   [ll,rl].forEach(l=>{l.th.scale.set(1-.42*th,1,1-.42*th)});
   const blink=sl>.5||((t*.37)%1)<.035;eyeW.forEach((e,k)=>{e.scale.y=blink?.15:1+.25*ey;e.material.color.setHex(0xffffff);if(ey>0)e.material.color.lerp(new THREE.Color(0xff9a7a),ey*.5)});pup.forEach((p,k)=>{p.visible=!blink;p.scale.setScalar(1+.4*ey);p.position.x=(k?.25:-.25)+.04*Math.sin(t*.7)});
   mouth.scale.x=sl>.5?.6:1+.3*Math.max(sk,gv);brow.forEach((b,k)=>{b.rotation.z=(k?-1:1)*(.25*Math.max(sk,gv,ey))});
   spikes.forEach((s,k)=>{s.scale.y=(1-gv)*(1+.25*Math.sin(t*2+k));s.visible=gv<.95});
   body.traverse(o=>{if(o.isMesh&&o.material!==xm&&!holes.some(h=>h===o)&&o!==bag&&!cheek.includes(o)){o.material.transparent=xa>0;o.material.opacity=1-.78*xa;o.material.depthWrite=xa<.5}});
   xm.opacity=xa*.95;xm.color.setRGB(.5+.5*bn,.95-.55*bn,1-.6*bn);spine.forEach((s,k)=>s.scale.x=1-.35*bn*((k%2)));holes.forEach((h,k)=>h.material.opacity=xa*clamp(bn*10-k,0,1)*.9);
   bag.visible=sl>.5;bag.material.transparent=true;bag.material.opacity=1;
   // pose + float
   const fl=1-gv,sw=ex>.5?Math.sin(t*9):Math.sin(t*1.1)*.25;
   ll.p.rotation.x=sw*(ex>.5?.8:1);rl.p.rotation.x=-sw*(ex>.5?.8:1);la.rotation.x=-sw*.6+(ex>.5?0:-.3);ra.rotation.x=sw*.6+(ex>.5?0:-.5);la.rotation.z=-.25*fl;ra.rotation.z=.25*fl;
   if(gv>0){ll.p.rotation.x=-1.4*gv;rl.p.rotation.x=-1.4*gv;la.rotation.z=-.6*gv;ra.rotation.z=.6*gv}
   const V0=ex>.5?{x:-6,y:-4.15,z:0}:{x:S0.view==='window'?2.5:0,y:-.4,z:S0.view==='window'?2.4:.5};
   ast.position.set(V0.x,V0.y+fl*(ex>.5?0:.35*Math.sin(t*.9))-gv*3.2,V0.z);ast.rotation.set(fl*(ex>.5?0:.05*Math.sin(t*.6)),ex>.5?.5:.35+fl*.12*Math.sin(t*.4),fl*(ex>.5?0:.08*Math.sin(t*.5))-.0*gv);
   tread.visible=ex>.5;belt.position.x=((t*3)%1)*.05;
   // twin, dna, items, water
   tm.opacity=tw*.6;pad.material.opacity=tw*.7;twin.position.y=-4.8;twin.rotation.y=-.4;
   dmA.opacity=dmB.opacity=dn*.95;dmR.opacity=dn*.7;dna.rotation.y=t*1.2;dna.visible=dn>0;
   items.forEach(o=>{const a=t*.35+o.ph;o.m.position.set(o.x+Math.sin(a)*1.2,fl*(o.y+Math.sin(a*1.3)*.8)+gv*(-4.8)+(1-fl)*0,o.z+Math.cos(a)*.6);o.m.rotation.set(fl*a,fl*a*.7,0)});
   water.position.set(3.4+Math.sin(t*.5)*.6,2.6*fl-4.8*gv+.3*Math.sin(t*.8),1.4);water.scale.set(1+.12*Math.sin(t*5)*fl,1-.12*Math.sin(t*5)*fl,1);water.visible=gv<.98;
   // ruler lines
   if(rul.visible){rul.position.y=ast.position.y;lineR.position.y=BASEH;lineG.position.y=head.position.y+.62+.55}
   vacFx(t,f);
   // cameras
   const z=fxAt(t,'zoom',0),hp=new THREE.Vector3();head.getWorldPosition(hp);
   if(S0.view==='head'){cam.fov=34;cam.updateProjectionMatrix();cam.position.set(hp.x+.7+Math.sin(t*.3)*.3,hp.y+.1,hp.z+4.2-z+2.0*fxAt(t,'swell',0));cam.lookAt(hp.x+.1,hp.y-.35,hp.z)}
   else if(S0.view==='window'){cam.fov=46;cam.updateProjectionMatrix();cam.position.set(-1.2+Math.sin(t*.2)*.4,2.4,11.2-z);cam.lookAt(1.0,1.1,-5.5)}
   else if(S0.view==='side'){cam.fov=44;cam.updateProjectionMatrix();cam.position.set(-1.6+Math.sin(t*.25)*.6,1.8,10.5-z*2);cam.lookAt(-1.6,1.4,0)}
   else{const tx=ex>.5?-5.2:(tw>.05?3.2:dn>.05?-2.4:.8);cam.fov=46;cam.updateProjectionMatrix();cam.position.set(tx+2.6+Math.sin(t*.22)*1.0,(ex>.5?.2:2.6-2.6*gv),(tw>.05?14:10)-z*2);cam.lookAt(tx,(ex>.5?-1.9:tw>.05?.2:1.5-3.6*gv),0)}};
 }else if(S0.template==='body'){
  scene.background=new THREE.Color(S0.tint||0x041019);scene.fog=null;hemi.intensity=0;sun.intensity=0;
  const root=new THREE.Group();scene.add(root);
  // 12-10 backdrop:'space': black sky, stars + Earth's limb on the left, fixed to the camera (body specs set in orbit no longer sit in a lab)
  if(S0.backdrop==='space'){scene.background=new THREE.Color(0x01030a);scene.add(cam);
   const sp=[];for(let k=0;k<420;k++)sp.push(new THREE.Vector3((rnd()-.5)*300,(rnd()-.5)*520,-260));cam.add(new THREE.Points(new THREE.BufferGeometry().setFromPoints(sp),new THREE.PointsMaterial({color:0xffffff,size:1.4,sizeAttenuation:false,transparent:true,opacity:.75})));
   const c=document.createElement('canvas');c.width=512;c.height=256;const q=c.getContext('2d');q.fillStyle='#1c5fb8';q.fillRect(0,0,512,256);q.fillStyle='#3d8a4a';for(let k=0;k<9;k++){q.beginPath();q.ellipse(rnd()*512,40+rnd()*176,20+rnd()*60,10+rnd()*30,rnd()*3,0,6.3);q.fill()}
   q.fillStyle='rgba(255,255,255,.75)';for(let k=0;k<60;k++){q.beginPath();q.ellipse(rnd()*512,rnd()*256,6+rnd()*34,2+rnd()*8,rnd()*.6,0,6.3);q.fill()}
   const eG=new THREE.Group();eG.position.set(-66,-24,-120);cam.add(eG);const ball=new THREE.Mesh(new THREE.SphereGeometry(48,48,32),new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(c)}));eG.add(ball);
   const halo=new THREE.Mesh(new THREE.SphereGeometry(50.5,48,32),new THREE.MeshBasicMaterial({color:0x5fb8ff,transparent:true,opacity:.35,blending:THREE.AdditiveBlending,side:THREE.BackSide,depthWrite:false}));eG.add(halo);
   root.userData.spin=t=>{ball.rotation.y=t*.05}}
  /* 12-12 (SIM #021): backdrop:'desert' = dusk desert fixed to the camera: ember sky, low sun with a glow, layered dune silhouettes that shimmer.
     fx.heat 0-1 brightens the sky, grows the sun glow and the shimmer; fx.sweat 0-1 drips blue drops off the body. Kept dark behind the figure so the additive hologram still reads. */
  /* 12-24 (SIM #028): backdrop:'mars' reuses the desert rig: butterscotch dusty sky, a small pale Sun (2/3 the size seen from Earth) with the blue halo Mars sunsets really have, rust dunes, drifting dust. */
  const MARS=S0.backdrop==='mars';
  if(S0.backdrop==='desert'||MARS){scene.add(cam);const dc=document.createElement('canvas');dc.width=270;dc.height=480;const dq=dc.getContext('2d');const dTex=new THREE.CanvasTexture(dc);
   const pl=new THREE.Mesh(new THREE.PlaneGeometry(130,231),new THREE.MeshBasicMaterial({map:dTex,depthWrite:false}));pl.position.set(0,0,-250);pl.renderOrder=-1;cam.add(pl);
   const dn=MARS?[[.62,.045,7,0x7a3a1c],[.70,.035,5,0x5a2812],[.80,.030,4,0x3a180a],[.90,.020,3,0x1e0c05]]:[[.62,.040,9,0x5a2410],[.70,.035,6,0x3a170b],[.80,.030,4,0x220d06],[.90,.020,3,0x130704]];
   const dust=Array.from({length:40},()=>[rnd(),rnd(),.3+rnd(),1+rnd()*2]);
   const hx=n=>'#'+n.toString(16).padStart(6,'0');
   root.userData.bg=t=>{const h=clamp(fxAt(t,'heat',0),0,1),w=dc.width,hh=dc.height;
    const gr=dq.createLinearGradient(0,0,0,hh*.66);gr.addColorStop(0,`rgb(${12+22*h},${4+6*h},${8+3*h})`);gr.addColorStop(.6,`rgb(${62+50*h},${20+18*h},${12+6*h})`);gr.addColorStop(1,`rgb(${150+60*h},${62+45*h},${24+22*h})`);
    dq.fillStyle=gr;if(MARS){const mg=dq.createLinearGradient(0,0,0,hh*.66);mg.addColorStop(0,'rgb(58,32,24)');mg.addColorStop(.55,'rgb(146,90,58)');mg.addColorStop(1,'rgb(206,152,106)');dq.fillStyle=mg}dq.fillRect(0,0,w,hh);
    if(MARS){const sx=w*.82,sy=hh*.35,bl=dq.createRadialGradient(sx,sy,3,sx,sy,46);bl.addColorStop(0,'rgba(200,235,255,.9)');bl.addColorStop(.35,'rgba(120,170,230,.45)');bl.addColorStop(1,'rgba(120,170,230,0)');dq.fillStyle=bl;dq.fillRect(0,0,w,hh);dq.fillStyle='#f4fbff';dq.beginPath();dq.arc(sx,sy,8,0,6.3);dq.fill()}else{
    const sx=w*.74,sy=hh*.5,sr=16+6*h,gl=dq.createRadialGradient(sx,sy,sr*.6,sx,sy,sr*(4+4*h));gl.addColorStop(0,`rgba(255,${200+40*h},${120+80*h},${.35+.3*h})`);gl.addColorStop(1,'rgba(255,140,40,0)');
    dq.fillStyle=gl;dq.fillRect(0,0,w,hh);dq.fillStyle=`rgb(255,${225+25*h},${170+70*h})`;dq.beginPath();dq.arc(sx,sy,sr,0,6.3);dq.fill();}
    {const vg=dq.createRadialGradient(w*.5,hh*.42,8,w*.5,hh*.42,w*.62);vg.addColorStop(0,'rgba(8,3,4,.55)');vg.addColorStop(1,'rgba(8,3,4,0)');dq.fillStyle=vg;dq.fillRect(0,0,w,hh)}
    dn.forEach(([y0,amp,f,c],k)=>{dq.fillStyle=hx(c);dq.beginPath();dq.moveTo(0,hh);for(let x=0;x<=w;x+=3){const sh=(1+3*h)*Math.sin(x*.21+t*(6+k*2))*(k<2?1:.3);dq.lineTo(x,hh*y0-hh*amp*Math.sin(x/w*f+k*1.7)+sh)}dq.lineTo(w,hh);dq.fill()});
    if(MARS){dq.fillStyle='rgba(230,170,120,.35)';dust.forEach(([x,y,sp,r])=>{dq.beginPath();dq.arc(((x+t*sp*.04)%1)*w,hh*(.3+.6*y)+3*Math.sin(t+x*9),r,0,6.3);dq.fill()})}
    if(!MARS&&h>.05){dq.globalAlpha=.10*h;dq.fillStyle='#fff3d0';for(let k=0;k<6;k++){const y=hh*(.56+k*.012)+2*Math.sin(t*9+k);dq.fillRect(0,y,w,1)}dq.globalAlpha=1}
    dTex.needsUpdate=true}}
  /* 12-24 (SIM #027): backdrop:'ice' = under the ice of a frozen lake, fixed to the camera: teal water fading to black, a cracked ice sheet on top with the
     hole you fell through pouring swaying light shafts, bubbles rising. fx.cold 0-1 drains the water to navy and grows white frost in from the frame edges;
     fx.bubbles 0-1 = how many bubbles rise (gasping = a burst). Dark behind the figure so the additive hologram still reads. */
  if(S0.backdrop==='ice'){scene.add(cam);const ic=document.createElement('canvas');ic.width=270;ic.height=480;const iq=ic.getContext('2d');const iTex=new THREE.CanvasTexture(ic);
   const pl=new THREE.Mesh(new THREE.PlaneGeometry(130,231),new THREE.MeshBasicMaterial({map:iTex,depthWrite:false}));pl.position.set(0,0,-250);pl.renderOrder=-1;cam.add(pl);
   const bub=Array.from({length:60},()=>[rnd(),rnd(),.5+rnd()*1.2,1+rnd()*3.5,rnd()]);
   const cracks=Array.from({length:9},()=>{const pts=[[rnd()*270,rnd()*40]];for(let k=0;k<5;k++){const l=pts[pts.length-1];pts.push([l[0]+(rnd()-.5)*60,clamp(l[1]+(rnd()-.3)*36,0,136)])}return pts});
   const frost=Array.from({length:70},()=>{const e=Math.floor(rnd()*4),u=rnd();return[e,u,6+rnd()*26,rnd()*6.28,rnd()]});
   root.userData.bg=t=>{const c=clamp(fxAt(t,'cold',0),0,1),bb=clamp(fxAt(t,'bubbles',.35),0,1),w=ic.width,hh=ic.height,L=(a,b)=>Math.round(a+(b-a)*c);
    const gr=iq.createLinearGradient(0,0,0,hh);gr.addColorStop(0,`rgb(${L(70,40)},${L(170,90)},${L(190,140)})`);gr.addColorStop(.18,`rgb(${L(22,12)},${L(92,40)},${L(118,78)})`);gr.addColorStop(.6,`rgb(${L(4,3)},${L(28,12)},${L(44,34)})`);gr.addColorStop(1,'rgb(1,4,10)');
    iq.fillStyle=gr;iq.fillRect(0,0,w,hh);
    const hx=w*.8+3*Math.sin(t*.5),IY=146;iq.save();iq.globalCompositeOperation='lighter';
    for(let k=0;k<5;k++){const a=-.18+k*.09+.05*Math.sin(t*.8+k*1.3),x0=hx-22+k*11,g2=iq.createLinearGradient(0,IY,0,hh*.8);g2.addColorStop(0,`rgba(190,245,255,${.20*(1-.5*c)})`);g2.addColorStop(1,'rgba(190,245,255,0)');iq.fillStyle=g2;iq.beginPath();iq.moveTo(x0-7,IY);iq.lineTo(x0+7,IY);iq.lineTo(x0+7+Math.tan(a-.45)*hh*.7+20,hh*.8);iq.lineTo(x0-7+Math.tan(a-.45)*hh*.7-20,hh*.8);iq.fill()}
    iq.restore();
    {const vg=iq.createRadialGradient(w*.5,hh*.48,10,w*.5,hh*.48,w*.6);vg.addColorStop(0,'rgba(0,4,10,.55)');vg.addColorStop(1,'rgba(0,4,10,0)');iq.fillStyle=vg;iq.fillRect(0,0,w,hh)}
    const ig=iq.createLinearGradient(0,0,0,IY+14);ig.addColorStop(0,'#eaf8ff');ig.addColorStop(.75,'#9fd4ea');ig.addColorStop(1,'rgba(120,190,215,.0)');iq.fillStyle=ig;iq.beginPath();iq.moveTo(0,0);iq.lineTo(w,0);for(let x=w;x>=0;x-=6)iq.lineTo(x,IY+5*Math.sin(x*.07)+3*Math.sin(x*.19));iq.fill();
    iq.strokeStyle='rgba(60,120,150,.55)';iq.lineWidth=1;cracks.forEach(pt=>{iq.beginPath();iq.moveTo(...pt[0]);pt.slice(1).forEach(q=>iq.lineTo(...q));iq.stroke()});
    {const hg=iq.createRadialGradient(hx,IY-14,4,hx,IY-14,46);hg.addColorStop(0,'rgba(255,255,255,1)');hg.addColorStop(.5,'rgba(210,250,255,.8)');hg.addColorStop(1,'rgba(210,250,255,0)');iq.fillStyle=hg;iq.beginPath();iq.ellipse(hx,IY-12,38,26,0,0,6.3);iq.fill();
     iq.strokeStyle='rgba(40,90,120,.8)';iq.lineWidth=1.5;iq.beginPath();for(let k=0;k<=24;k++){const a=k/24*6.283,r=1+.18*Math.sin(a*5+1.7);iq.lineTo(hx+26*r*Math.cos(a),IY-12+16*r*Math.sin(a))}iq.stroke()}
    iq.fillStyle='rgba(200,245,255,.6)';iq.strokeStyle='rgba(220,250,255,.75)';bub.forEach(([x,y0,sp,r,on])=>{if(on>bb)return;const y=hh-(((y0+t*sp*.18)%1)*(hh-IY)),x2=w*(.25+.5*x)+5*Math.sin(t*3+x*20);iq.beginPath();iq.arc(x2,y,r,0,6.3);iq.globalAlpha=.55;iq.stroke();iq.globalAlpha=.25;iq.fill();iq.globalAlpha=1});
    if(c>.02){iq.save();const fe=iq.createRadialGradient(w*.5,hh*.5,w*.35,w*.5,hh*.5,w*.95);fe.addColorStop(0,'rgba(230,248,255,0)');fe.addColorStop(1,`rgba(230,248,255,${.75*c})`);iq.fillStyle=fe;iq.fillRect(0,0,w,hh);
     iq.strokeStyle=`rgba(245,252,255,${.8*c})`;iq.lineWidth=1;frost.forEach(([e,u,len,a,th])=>{if(th>c)return;const x=e===0?0:e===1?w:u*w,y=e===2?0:e===3?hh:u*hh,ang=e===0?0:e===1?Math.PI:e===2?Math.PI/2:-Math.PI/2,l=len*(.4+c);
      for(let b=-1;b<=1;b++){const aa=ang+b*.5+.2*Math.sin(a);iq.beginPath();iq.moveTo(x,y);iq.lineTo(x+Math.cos(aa)*l,y+Math.sin(aa)*l);iq.stroke()}});iq.restore()}
    iTex.needsUpdate=true}}
  /* 12-24 (SIM #030): backdrop:'ocean' = open water around a diver, fixed to the camera. fx.depth 0-1 = how deep: at 0 bright blue with the surface glittering
     at the top and sun shafts swaying down; as it rises the shafts and surface fade, blue drains to navy then black (twilight -> midnight zone),
     marine snow keeps drifting past (sinks slower than you, so it streams upward = you're descending) and blue-green bioluminescent sparks blink in the dark.
     A dark pool behind the figure keeps the additive hologram readable. */
  if(S0.backdrop==='ocean'){scene.add(cam);const oc=document.createElement('canvas');oc.width=270;oc.height=480;const oq=oc.getContext('2d');const oTex=new THREE.CanvasTexture(oc);
   const pl=new THREE.Mesh(new THREE.PlaneGeometry(130,231),new THREE.MeshBasicMaterial({map:oTex,depthWrite:false}));pl.position.set(0,0,-250);pl.renderOrder=-1;cam.add(pl);
   const snow=Array.from({length:90},()=>[rnd(),rnd(),.4+rnd()*.9,.5+rnd()*1.3]),glow=Array.from({length:26},()=>[rnd(),rnd(),rnd()*6.28,.6+rnd()*1.6,rnd()]);
   root.userData.bg=t=>{const dp=clamp(fxAt(t,'depth',0),0,1),w=oc.width,hh=oc.height,M=(a,b,c)=>Math.round(dp<.5?a+(b-a)*dp*2:b+(c-b)*(dp-.5)*2);
    const gr=oq.createLinearGradient(0,0,0,hh);gr.addColorStop(0,`rgb(${M(90,10,1)},${M(200,50,3)},${M(240,110,10)})`);gr.addColorStop(.35,`rgb(${M(20,4,1)},${M(110,28,2)},${M(180,70,8)})`);gr.addColorStop(1,`rgb(${M(4,1,0)},${M(30,8,1)},${M(70,30,5)})`);
    oq.fillStyle=gr;oq.fillRect(0,0,w,hh);const sh=clamp(1-dp*2.2,0,1);
    if(sh>0){oq.save();oq.globalCompositeOperation='lighter';for(let k=0;k<7;k++){const x0=w*(.1+k*.13)+8*Math.sin(t*.7+k*1.9),a=.12*Math.sin(t*.5+k),g2=oq.createLinearGradient(0,0,0,hh*.85);g2.addColorStop(0,`rgba(200,245,255,${.22*sh})`);g2.addColorStop(1,'rgba(200,245,255,0)');oq.fillStyle=g2;oq.beginPath();oq.moveTo(x0-6,0);oq.lineTo(x0+6,0);oq.lineTo(x0+22+a*hh,hh*.85);oq.lineTo(x0-22+a*hh,hh*.85);oq.fill()}
     oq.globalAlpha=sh;oq.fillStyle='rgba(235,252,255,.9)';for(let x=0;x<w;x+=3){const y=6+4*Math.sin(x*.09+t*2)+3*Math.sin(x*.23-t*1.3);oq.fillRect(x,y,3,1.4)}oq.globalAlpha=1;oq.restore()}
    {const vg=oq.createRadialGradient(w*.5,hh*.5,10,w*.5,hh*.5,w*.62);vg.addColorStop(0,'rgba(0,3,10,.5)');vg.addColorStop(1,'rgba(0,3,10,0)');oq.fillStyle=vg;oq.fillRect(0,0,w,hh)}
    oq.fillStyle=`rgba(${M(220,170,140)},${M(240,200,170)},255,${(.35+.25*dp).toFixed(2)})`;snow.forEach(([x,y0,sp,r])=>{const y=hh-((y0+t*sp*.09)%1)*hh;oq.beginPath();oq.arc(w*x+3*Math.sin(t+y0*9),y,r,0,6.3);oq.fill()});
    const bl=clamp((dp-.45)/.4,0,1);if(bl>0){oq.save();oq.globalCompositeOperation='lighter';glow.forEach(([x,y,ph,r,on])=>{if(on>bl)return;const b=Math.max(0,Math.sin(t*1.7+ph));if(b<.05)return;const gx=w*x,gy=hh*(.15+.8*y),g3=oq.createRadialGradient(gx,gy,0,gx,gy,r*6);g3.addColorStop(0,`rgba(120,255,230,${.9*b})`);g3.addColorStop(1,'rgba(40,160,255,0)');oq.fillStyle=g3;oq.beginPath();oq.arc(gx,gy,r*6,0,6.3);oq.fill()});oq.restore()}
    /* the wreck: Titanic's bow on the seabed, lit by a sub's lamp, fades in over the last 10 % of depth (the payoff stage shows what you came for) */
    const wk=clamp((dp-.9)/.1,0,1);if(wk>0){oq.save();oq.globalAlpha=wk;const sy=hh*.86;
     {const sg=oq.createRadialGradient(w*.55,sy,4,w*.55,sy,w*.55);sg.addColorStop(0,'rgba(120,200,220,.35)');sg.addColorStop(1,'rgba(120,200,220,0)');oq.fillStyle=sg;oq.fillRect(0,sy-w*.5,w,w)}
     oq.fillStyle='#2a3a40';oq.fillRect(0,sy+6,w,hh-sy);oq.fillStyle='#4a3428';oq.beginPath();oq.moveTo(w*.08,sy+8);oq.lineTo(w*.84,sy+8);oq.lineTo(w*.97,sy-30);oq.lineTo(w*.78,sy-26);oq.lineTo(w*.12,sy-22);oq.closePath();oq.fill();
     oq.fillStyle='#2b1d16';oq.fillRect(w*.12,sy-34,w*.5,12);oq.strokeStyle='rgba(180,220,230,.5)';oq.lineWidth=1;oq.beginPath();oq.moveTo(w*.12,sy-22);oq.lineTo(w*.97,sy-30);oq.stroke();
     oq.fillStyle='rgba(200,230,240,.55)';for(let k=0;k<9;k++){oq.beginPath();oq.arc(w*(.2+k*.07),sy-12,1.6,0,6.3);oq.fill()}
     oq.fillStyle='#3a2a22';oq.fillRect(w*.3,sy-52,10,20);oq.restore()}
    oTex.needsUpdate=true}}
  const useSweat=S0.stages.some(x=>x.fx.sweat!=null);let sweat=null;if(useSweat){const n=70,pts=[];for(let k=0;k<n;k++)pts.push(new THREE.Vector3());sweat=new THREE.Points(new THREE.BufferGeometry().setFromPoints(pts),new THREE.PointsMaterial({color:0x8fe0ff,size:.22,map:(()=>{const c=document.createElement('canvas');c.width=c.height=32;const q=c.getContext('2d');const g2=q.createRadialGradient(16,16,1,16,16,15);g2.addColorStop(0,'#fff');g2.addColorStop(.5,'rgba(255,255,255,.8)');g2.addColorStop(1,'rgba(255,255,255,0)');q.fillStyle=g2;q.fillRect(0,0,32,32);return new THREE.CanvasTexture(c)})(),transparent:true,opacity:.9,depthWrite:false}));sweat.userData.seed=Array.from({length:n},()=>[rnd()*6.28,rnd(),.6+rnd()*.8,rnd()]);}
  const ADD=THREE.AdditiveBlending;
  const mat=(c,o)=>new THREE.LineBasicMaterial({color:c,transparent:true,opacity:o,blending:ADD,depthWrite:false});
  const cy=mat(0x3ff0ff,.8),dim=mat(0x1fb8d0,.35);
  const parts={};const reg=(k,o)=>{(parts[k]=parts[k]||[]).push(o);return o};
  const Wf=(geo,m,pos,scl,k)=>{const o=new THREE.LineSegments(new THREE.WireframeGeometry(geo),m.clone());o.position.set(...pos);if(scl)o.scale.set(...scl);root.add(o);if(k)reg(k,o);
   // organs get a solid glowing fill under the wireframe so they read as real shapes, not empty cages
   if(['brain','heart','lungs','stomach'].includes(k)){const f=new THREE.Mesh(geo,new THREE.MeshBasicMaterial({color:m.color.getHex(),transparent:true,opacity:.14,blending:ADD,depthWrite:false}));f.position.copy(o.position);f.scale.copy(o.scale);f.userData.fill=1;root.add(f);reg(k,f)}
   return o};
  const Ed=(geo,m,pos,k)=>{const o=new THREE.LineSegments(new THREE.EdgesGeometry(geo),m.clone());o.position.set(...pos);root.add(o);if(k)reg(k,o);return o};
  const crv=(pts,m,k)=>{const o=new THREE.Line(new THREE.BufferGeometry().setFromPoints(new THREE.CatmullRomCurve3(pts).getPoints(36)),m.clone());root.add(o);if(k)reg(k,o);return o};
  const V=(a,b,c)=>new THREE.Vector3(a,b,c);
  // full body outline
  Wf(new THREE.IcosahedronGeometry(1,2),dim,[0,7.3,0],[.85,1.05,.95],'skull');
  Wf(new THREE.IcosahedronGeometry(.62,2),cy,[0,7.45,0],[1,.8,1],'brain');
  for(let k=0;k<6;k++)Ed(new THREE.BoxGeometry(.3,.16,.26),cy,[0,6.05-k*.2,-.1],'spine');
  for(let k=0;k<10;k++)Ed(new THREE.BoxGeometry(.32,.18,.28),cy,[0,4.6-k*.24,-.25],'spine');
  [-1,1].forEach(s=>{for(let r=0;r<8;r++){const y=4.9-r*.27,w=1.25-Math.abs(r-3)*.08;crv([V(0,y,-.3),V(s*w,y-.06,-.2),V(s*w*1.02,y-.15,.35),V(s*.2,y-.25,.65)],r%2?dim:cy,'ribs')}
   crv([V(0,5.55,.3),V(s*.8,5.6,.25),V(s*1.6,5.45,0)],cy,'bones');Wf(new THREE.SphereGeometry(.35,8,6),dim,[s*1.8,5.25,0],null,'bones');
   crv([V(s*1.85,5.0,0),V(s*2.05,3.6,.1),V(s*2.15,2.3,.25)],cy,'bones');crv([V(s*2.15,2.2,.25),V(s*2.25,1,.4),V(s*2.3,.1,.5)],dim,'bones');
   crv([V(s*.55,1.6,0),V(s*.7,-.6,.1),V(s*.75,-2.6,0)],cy,'bones');crv([V(s*.75,-2.7,0),V(s*.78,-4.6,-.05),V(s*.8,-6.2,0)],dim,'bones');
   Wf(new THREE.SphereGeometry(.55,10,8),cy,[s*.42,4.3,.15],[1,1.5,.8],'lungs')});
  Ed(new THREE.TorusGeometry(.9,.25,6,14),cy,[0,1.65,0],'bones');
  // 12-09 (LONG #003 water): kidneys + blood vessels as their own parts, so a stage can light them up
  [-1,1].forEach(s=>Wf(new THREE.SphereGeometry(.32,10,8),mat(0xffa040,.85),[s*.62,2.45,-.35],[.8,1.25,.7],'kidneys'));
  const vm=mat(0xff4466,.7);[-1,1].forEach(s=>{crv([V(.12,4.0,.35),V(s*.9,5.2,.3),V(s*1.9,4.6,.15),V(s*2.2,1.2,.45)],vm,'blood');crv([V(.05,3.7,.3),V(s*.35,1.8,.2),V(s*.7,-1.5,.15),V(s*.78,-5.8,.1)],vm,'blood')});
  crv([V(.18,4.0,.4),V(.1,5.4,.3),V(0,6.6,.2),V(0,7.2,.1)],vm,'blood');
  // water level: a blue volume inside the torso + legs that drains as fx.water goes 1 -> 0 (only when a stage sets fx.water)
  const useWater=S0.stages.some(x=>x.fx.water!=null);const wGrp=new THREE.Group();root.add(wGrp);const wTop=5.9,wBot=.45;
  const wMat=new THREE.MeshBasicMaterial({color:0x2f8cff,transparent:true,opacity:.28,blending:ADD,depthWrite:false});
  const wCyl=new THREE.Mesh(new THREE.CylinderGeometry(1.28,1.05,1,20,1),wMat);wGrp.add(wCyl);
  const wSurf=new THREE.Mesh(new THREE.CircleGeometry(1.3,28),new THREE.MeshBasicMaterial({color:0x7fd0ff,transparent:true,opacity:.55,blending:ADD,depthWrite:false,side:THREE.DoubleSide}));wSurf.rotation.x=-Math.PI/2;wGrp.add(wSurf);
  wGrp.visible=useWater;
  Wf(new THREE.SphereGeometry(.38,10,8),mat(0xff5577,.85),[.18,4.0,.4],null,'heart');
  Wf(new THREE.SphereGeometry(.55,10,8),cy,[-.2,2.9,.35],[1.2,.8,.8],'stomach');
  Wf(new THREE.CylinderGeometry(1.35,1.1,5.6,14,6,true),dim,[0,3.2,0],null,'skin');Wf(new THREE.CylinderGeometry(.55,.62,1,12,2,true),dim,[0,6.2,0],null,'skin');
  // scan ring + base
  const ring=r=>{const o=new THREE.Line(new THREE.BufferGeometry().setFromPoints(new THREE.EllipseCurve(0,0,r,r).getPoints(64).map(p=>V(p.x,0,p.y))),mat(0x29d6e8,.5));scene.add(o);return o};
  const scan=ring(2.4),bases=[ring(2.6),ring(3.1)];bases.forEach(b=>b.position.y=-6.6);
  /* 12-11 (SIM #020): fx.grow = height multiplier vs a grey 1.75 m "YOU" reference figure on the left, with a metre ruler on the right and a gold
     line at the hologram's head height. Feet stay on the floor; the camera pulls back so the whole body + ruler always fit. Only when a stage sets fx.grow. */
  const useGrow=S0.stages.some(x=>x.fx.grow!=null),UPM=14.95/1.75,FLOOR=-6.6,GX=1.6;const gG=new THREE.Group();gG.visible=useGrow;scene.add(gG);let hLine=null;
  const gTag=(txt,col,x,y,w)=>{const c=document.createElement('canvas');c.width=512;c.height=128;const q=c.getContext('2d');q.font='900 70px Arial Black, Arial, sans-serif';q.textAlign='center';q.textBaseline='middle';q.lineJoin='round';q.lineWidth=14;q.strokeStyle='rgba(4,8,16,.95)';q.strokeText(txt,256,64);q.fillStyle=col;q.fillText(txt,256,64);
   const sp=new THREE.Sprite(new THREE.SpriteMaterial({map:new THREE.CanvasTexture(c),transparent:true,depthTest:false}));sp.position.set(x,y,0);sp.scale.set(w,w/4,1);gG.add(sp);return sp};
  if(useGrow){const gm=new THREE.LineBasicMaterial({color:0xc9d2e4,transparent:true,opacity:.7});const rf=new THREE.Group();rf.position.x=-5.0;gG.add(rf);
   const rw=(geo,pos)=>{const o=new THREE.LineSegments(new THREE.EdgesGeometry(geo,20),gm);o.position.set(...pos);rf.add(o);const f=new THREE.Mesh(geo,new THREE.MeshBasicMaterial({color:0x8090a8,transparent:true,opacity:.16,depthWrite:false}));f.position.set(...pos);rf.add(f)};
   rw(new THREE.SphereGeometry(.92,14,10),[0,7.35,0]);rw(new THREE.CylinderGeometry(.45,.5,.9,10,1),[0,6.2,0]);rw(new THREE.CylinderGeometry(1.3,1.0,5.4,12,1),[0,3.1,0]);
   [-1,1].forEach(s=>{rw(new THREE.CylinderGeometry(.48,.32,7.0,10,1),[s*.6,-3.1,0]);rw(new THREE.CylinderGeometry(.32,.24,5.2,10,1),[s*1.68,3.0,0])});
   gTag('YOU 1.75 M','#dfe6f5',-5.0,9.9,6.2);
   const rl=[];const RX=6.0;rl.push(new THREE.Vector3(RX,FLOOR,0),new THREE.Vector3(RX,FLOOR+3*UPM,0));for(let k=0;k<=12;k++){const y=FLOOR+k*.25*UPM,w=k%4?.45:.95;rl.push(new THREE.Vector3(RX-w,y,0),new THREE.Vector3(RX,y,0))}
   gG.add(new THREE.LineSegments(new THREE.BufferGeometry().setFromPoints(rl),new THREE.LineBasicMaterial({color:0xffcf3a,transparent:true,opacity:.85})));
   [1,2,3].forEach(m=>gTag(m+' M','#ffcf3a',RX+1.9,FLOOR+m*UPM,3.6));
   gG.add(new THREE.LineSegments(new THREE.BufferGeometry().setFromPoints([new THREE.Vector3(-8,FLOOR,0),new THREE.Vector3(8,FLOOR,0)]),new THREE.LineBasicMaterial({color:0x29d6e8,transparent:true,opacity:.5})));
   hLine=new THREE.Line(new THREE.BufferGeometry().setFromPoints([new THREE.Vector3(-1,0,0),new THREE.Vector3(RX,0,0)]),new THREE.LineDashedMaterial({color:0xffcf3a,dashSize:.5,gapSize:.3,transparent:true,opacity:.9}));hLine.computeLineDistances();gG.add(hLine)}
  const base={};Object.keys(parts).forEach(k=>base[k]=parts[k].map(o=>o.material.color.getHex()));
  const red=new THREE.Color(0xff3b4f);
  const vio=new THREE.Color(0x9a3cff),white=new THREE.Color(0xffffff),BONE=['skull','spine','ribs','bones'];
  update=t=>{root.rotation.y=t*.35;if(root.userData.spin)root.userData.spin(t);if(root.userData.bg)root.userData.bg(t);
   if(sweat){if(!sweat.parent)root.add(sweat);const sw=clamp(fxAt(t,'sweat',0),0,1),P=sweat.geometry.attributes.position;sweat.userData.seed.forEach(([a,y0,sp,on],k)=>{const life=((t*sp*.5+y0)%1),r=1.35+.1*Math.sin(a*3);P.setXYZ(k,Math.cos(a)*r,5.6-life*9.5,Math.sin(a)*r);});P.needsUpdate=true;sweat.material.opacity=.9*sw;sweat.visible=sw>.02}{const fl=fxAt(t,'float',0),tl=fxAt(t,'tall',0);/* 12-11 (SIM #018): fx.slump 0-1 = no skeleton, the body collapses into a jelly heap on the floor (feet stay planted) */const sl=clamp(fxAt(t,'slump',0),0,1),sy=(1+.05*tl)*(1-.74*sl)*(1+.035*sl*Math.sin(t*5.5)),sx=1+.42*sl;root.userData.sy=sy;
    root.position.y=.35*fl*Math.sin(t*1.3)-6.2*(1-sy);root.rotation.z=.1*fl*Math.sin(t*.8);root.rotation.x=.06*fl*Math.sin(t*.6);root.scale.set(sx,sy,sx);if(useGrow){const g=Math.max(.2,fxAt(t,'grow',1));root.scale.multiplyScalar(g);root.position.x=GX;root.position.y+=FLOOR*(1-g);root.userData.g=g;hLine.position.y=FLOOR+UPM*1.75*g*sy;hLine.geometry.attributes.position.setX(0,GX-1.2*g);hLine.geometry.attributes.position.needsUpdate=true;hLine.computeLineDistances()}}const i=stageAt(t),st=i>=0?S0.stages[i]:null,hot=st?st.parts:[],dg=fxAt(t,'danger',0),bn=clamp(fxAt(t,'bones',1),0,1);
   Object.keys(parts).forEach(k=>parts[k].forEach((o,j)=>{const on=hot.includes(k);const pulse=on?.6+.4*Math.sin(t*9):0;o.material.color.setHex(base[k][j]);if(on)o.material.color.lerp(red,.85);else if(dg>0)o.material.color.lerp(vio,dg*.7);o.material.opacity=o.userData.fill?(on?.3+.25*pulse:(hot.length?.05:.13)):(on?.6+.4*pulse:(hot.length?.25:.6));
    /* 12-11 (SIM #018): fx.bones 0-1 = skeleton (skull, spine, ribs, bones) dissolves: flashes white mid-fade, then gone */if(BONE.includes(k)&&bn<1){o.material.color.lerp(white,Math.sin(bn*Math.PI)*.9);o.material.opacity*=bn*bn*(3-2*bn)+Math.sin(bn*Math.PI)*.5}}));
   if(useWater){const wl=clamp(fxAt(t,'water',1),0,1),top=wBot+(wTop-wBot)*(.08+.92*wl),h=Math.max(.05,top-wBot);wCyl.scale.y=h;wCyl.position.y=wBot+h/2;
    wSurf.position.y=top+.04*Math.sin(t*3);const low=1-wl;wMat.color.setRGB(.18+.6*low*low,.55-.25*low,1-.55*low);wMat.opacity=.22+.12*Math.sin(t*2)*.5;wSurf.material.color.copy(wMat.color)}
   const sy=-6.5+((t*.45)%1)*14.5;scan.position.y=sy;bases.forEach((b,k)=>b.rotation.y=t*(k?-.4:.3));
   // close-up camera: glides onto the stage's hot parts (deterministic per t)
   const [fy,fd]=(()=>{const a=focusOf(i-1),b=focusOf(i),st2=i>=0?S0.stages[i]:null,k=st2?clamp((t-st2.at)/.9,0,1):1,e=k*k*(3-2*k);return [a[0]+(b[0]-a[0])*e,a[1]+(b[1]-a[1])*e]})();
   const sy2=root.userData.sy||1,fy2=-6.2*(1-sy2)+fy*sy2,d=fd-fxAt(t,'zoom',0)*4;cam.fov=42;cam.updateProjectionMatrix();cam.position.set(Math.sin(t*.4)*1.2,fy2+.6,d);cam.lookAt(0,fy2+d*.02,0)
   /* 12-11 (LONG #004): second camera modes so body chapters stop sharing one look. view:'top' = top-down brain slice
      (camera above the head, scan plane cutting through the brain); view:'head' = front close-up, head fills the frame (thumbnail face). */
   if(useGrow&&!S0.view){const g=root.userData.g||1,d=34*Math.max(g,1.4)-fxAt(t,'zoom',0)*4,cy2=FLOOR+7.5*g+2.5*d/31-.025*d;cam.fov=42;cam.updateProjectionMatrix();cam.position.set(1+Math.sin(t*.4)*.8,cy2+.6,d);cam.lookAt(1,cy2,0);
    scan.position.set(GX,FLOOR+((t*.45)%1)*14.9*g,0);scan.scale.setScalar(g);bases.forEach(b=>{b.position.x=GX;b.scale.setScalar(g)})}
   if(S0.view){const z=fxAt(t,'zoom',0);if(S0.view==='top'){const r=4.2-z*1.2;cam.fov=46;cam.updateProjectionMatrix();cam.position.set(Math.sin(t*.25)*.6,7.45+r,1.1+Math.cos(t*.25)*.4);cam.lookAt(0,7.35,0);
     scan.position.y=7.45+.25*Math.sin(t*1.4);scan.scale.setScalar(.42)}
    else{const r=4.6-z*1.0;cam.fov=40;cam.updateProjectionMatrix();cam.position.set(Math.sin(t*.4)*.5,7.35,r);cam.lookAt(0,7.25,0);scan.scale.setScalar(.5)}}
   else if(!useGrow)scan.scale.setScalar(1)};
  const fc={};const focusOf=i=>{if(fc[i])return fc[i];const st=i>=0?S0.stages[i]:null,hot0=st?st.parts:[],core=hot0.filter(k=>!['blood','skin','bones','spine'].includes(k)),hot=core.length?core:hot0;let r=[3.4,31];/* 12-09: whole-body parts (blood/skin) never pull the close-up out to a tiny full body */
   if(hot.length){let lo=1e9,hi=-1e9;hot.forEach(k=>(parts[k]||[]).forEach(o=>{o.geometry.computeBoundingSphere();const bs=o.geometry.boundingSphere,y=bs.center.y*o.scale.y+o.position.y,rr=bs.radius*o.scale.y;lo=Math.min(lo,y-rr);hi=Math.max(hi,y+rr)}));
    if(hi>lo){const span=hi-lo;r=[(lo+hi)/2,clamp(9+span*1.9,11,W>H?21:32)]}}
   if(W>H)r[1]=Math.min(r[1],21);/* 16:9: a full-body shot at d=31 left a tiny figure in the middle (LONG #003 check) */
   return fc[i]=r};
 }else{
  const beach=S0.setting!=='city';
  scene.background=new THREE.Color(0x8fd3ff);scene.fog=new THREE.Fog(0x8fd3ff,120,600);
  const sand=B(400,.4,400,beach?0xf0d9a0:0x9aa3b5,0,-.2,0);let sea=null;const leaves=[];
  if(beach){sea=B(400,.5,200,0x2fa6e6,0,-.1,-180);sea.receiveShadow=false;
   B(40,.42,6,0xd8c490,0,0,-30);for(let i=0;i<10;i++){const p=new THREE.Group();p.position.set(-40+i*9+rnd()*3,0,-10-rnd()*18);scene.add(p);B(.5,7,.5,0x9a6b3a,0,3.5,0,p);for(let k=0;k<5;k++){const lf=B(4,.2,1,0x2f9a3a,Math.cos(k*1.25)*1.6,7,Math.sin(k*1.25)*1.6,p);leaves.push(lf);lf.rotation.y=-k*1.25;lf.rotation.z=.3}}
      if(W<=H){/* 16:9: the pole + wheel only showed as a cut-off red hoop at the right edge (LONG #002/#003) */B(.4,10,.4,0x666666,14,5,-4);B(3,.3,.6,0x666666,14,10,-4);}const fw=new THREE.Group();fw.visible=W<=H;fw.position.set(40,0,-45);scene.add(fw);const wheel=new THREE.Mesh(new THREE.TorusGeometry(12,.5,8,40),L(0xff5c8a));wheel.position.y=14;fw.add(wheel);
  }else{const wide=W>H;for(let i=0;i<40;i++){const h=8+rnd()*40,x=(i%10-5)*14+rnd()*4,z=-30-Math.floor(i/10)*22;if(Math.abs(x+4)<(wide?34:20))continue;/* open sky lane (both formats) so the sky subject is never behind towers */const hh=wide?h*.7:h*.55;B(10,hh,10,[0x2f5bd8,0x8e5cf7,0x16b8a6,0xff8a1f][i%4],x*1.35,hh/2,z)}}
  const people=[];for(let i=0;i<60;i++){const a=avatar([0xff3d6e,0x2f7bff,0xffd23f,0x2fd16a,0xffffff][i%5]);a.scale.setScalar(.45);a.position.set((rnd()-.5)*50,0,(S0.kid&&S0.stages.some(x=>x.fx.tide!=null))?-1-rnd()*6:-2-rnd()*26);a.rotation.y=rnd()*6.28;scene.add(a);people.push({a,ph:rnd()*6,dir:a.rotation.y})}
  const col={moon:0xd9d9e0,sun:0xffc23a,ball:0xff6a3d,planet:0x6fa8ff,asteroid:0x8c7b69}[S0.subject];
  const orb=new THREE.Group();scene.add(orb);
  const body=new THREE.Mesh(new THREE.SphereGeometry(10,40,28),new THREE.MeshLambertMaterial({color:col,emissive:S0.subject==='sun'?0xff8a00:0x222222}));orb.add(body);
  // subject planet = Jupiter: cream/tan/brown cloud bands + Great Red Spot, tilted so the bands read as a gas giant
  if(S0.subject==='planet'){const jc=document.createElement('canvas');jc.width=512;jc.height=256;const jx=jc.getContext('2d');
   const bands=['#e9dcc4','#c79a6b','#f2e6cf','#a8714a','#e6d2b0','#b98457','#f4ead6','#9c6a45','#e2cfae','#c8a27a','#efe2c8','#a77650','#e4d5b8'];let y=0;bands.forEach((c,i)=>{const h=256/bands.length*(.7+((i*37)%10)/16);jx.fillStyle=c;jx.fillRect(0,y,512,h+1);y+=h});
   for(let i=0;i<140;i++){jx.fillStyle=`rgba(${rnd()<.5?'255,245,225':'120,70,40'},${.08+rnd()*.12})`;jx.beginPath();jx.ellipse(rnd()*512,rnd()*256,8+rnd()*40,1+rnd()*3,0,0,7);jx.fill()}
   jx.fillStyle='#c4502e';jx.beginPath();jx.ellipse(330,165,26,13,0,0,7);jx.fill();jx.fillStyle='#e07a4a';jx.beginPath();jx.ellipse(330,165,15,7,0,0,7);jx.fill();
   body.material=new THREE.MeshLambertMaterial({map:new THREE.CanvasTexture(jc),emissive:0x2a1a10});body.rotation.set(.12,-.7,.05)}
  /* 12-17 (SIM #026 Apophis): subject 'asteroid' = lumpy flat-shaded peanut rock (340 m Apophis is elongated), dark craters, no Roche breakup/ring.
     fx.impact (step, >=1 = it hit): the rock streaks down to the horizon in the 0.6 s before the stage, then a white flash, a fireball + mushroom cloud
     on the skyline, a dust shockwave racing across the ground at the camera, smoky orange sky, camera shake, crowd runs. Back to 0 = everything resets. */
  if(S0.subject==='asteroid'){const gq=new THREE.IcosahedronGeometry(10,3),pa=gq.attributes.position,vv=new THREE.Vector3();
   for(let i=0;i<pa.count;i++){vv.fromBufferAttribute(pa,i);const n=vv.clone().normalize();const r=10*(1+.13*Math.sin(n.x*5.1+1.3)*Math.cos(n.y*4.3)+.08*Math.sin(n.z*7.7+n.x*3)+.05*Math.sin(n.y*11+2));vv.copy(n).multiplyScalar(r);pa.setXYZ(i,vv.x,vv.y,vv.z)}
   gq.computeVertexNormals();body.geometry=gq;body.material=new THREE.MeshLambertMaterial({color:col,emissive:0x1a1008,flatShading:true});body.scale.set(1.35,.85,.95);body.rotation.z=.4;
   for(let i=0;i<12;i++){const c=new THREE.Mesh(new THREE.SphereGeometry(.9+rnd()*1.5,10,6),L(0x5e5146));const a=rnd()*6.28,b=rnd()*1.2-.3;c.position.set(Math.cos(a)*Math.cos(b)*11.6,Math.sin(b)*7.6,Math.sin(a)*Math.cos(b)*8.6+1.5);c.scale.z=.35;c.lookAt(0,0,0);orb.add(c)}}
  const impSt=S0.stages.find(x=>+x.fx.impact>=1),useImp=!!impSt;
  const impOn=t=>{let on=false,since=0;for(const x of S0.stages){if(x.at>t)break;if(x.fx.impact!=null){const n=+x.fx.impact>=1;if(n&&!on)since=x.at;on=n}}return on?t-since:-1};
  const impG=new THREE.Group();impG.visible=false;impG.position.set(-4,0,-190);scene.add(impG);
  const fball=new THREE.Mesh(new THREE.SphereGeometry(10,32,20),new THREE.MeshBasicMaterial({color:0xffd36a,fog:false,transparent:true}));impG.add(fball);
  const stem=new THREE.Mesh(new THREE.CylinderGeometry(5,9,40,20),new THREE.MeshLambertMaterial({color:0x6b4a3a,emissive:0x3a1a08}));impG.add(stem);
  const cap=new THREE.Mesh(new THREE.SphereGeometry(16,24,14),new THREE.MeshLambertMaterial({color:0x7a5544,emissive:0x5a2208}));cap.scale.y=.55;impG.add(cap);
  const shock=new THREE.Mesh(new THREE.RingGeometry(.86,1,96,1),new THREE.MeshBasicMaterial({color:0xffe2b0,transparent:true,opacity:0,side:THREE.DoubleSide,depthWrite:false}));shock.rotation.x=-Math.PI/2;shock.position.set(-4,.3,-190);scene.add(shock);
  const dust=new THREE.Mesh(new THREE.RingGeometry(.6,1,96,1),new THREE.MeshBasicMaterial({color:0xb08a6a,transparent:true,opacity:0,side:THREE.DoubleSide,depthWrite:false}));dust.rotation.x=-Math.PI/2;dust.position.set(-4,.2,-190);scene.add(dust);
  if(S0.subject==='moon')for(let i=0;i<14;i++){const c=new THREE.Mesh(new THREE.SphereGeometry(1+rnd()*1.6,12,8),L(0xa9a9b5));const a=rnd()*6.28,b=rnd()*1.2-.2;c.position.set(Math.cos(a)*Math.cos(b)*9.6,Math.sin(b)*9.6,Math.sin(a)*Math.cos(b)*9.6+2);orb.add(c)}
  // Saturn-style ring arc across the sky (forms from moon debris after the Roche limit)
  const ringM=new THREE.Group();ringM.position.set(0,-70,-360);ringM.rotation.set(-.18,0,.12);scene.add(ringM);
  [[186,212,0xe8dcc4,1],[216,224,0xa89f8e,.75],[228,256,0xf6efe0,1],[260,270,0xcfc5b0,.7]].forEach(([a,b,c,o])=>{const m=new THREE.Mesh(new THREE.RingGeometry(a,b,160,1),new THREE.MeshBasicMaterial({color:c,transparent:true,opacity:0,side:THREE.DoubleSide,fog:false,depthWrite:false}));m.userData.o=o;ringM.add(m)});
  // glow halo so the Moon reads even when it is far away (hook frame)
  const hc=document.createElement('canvas');hc.width=hc.height=128;const hx=hc.getContext('2d');const gr=hx.createRadialGradient(64,64,10,64,64,64);gr.addColorStop(0,'rgba(255,255,255,.9)');gr.addColorStop(.35,'rgba(255,255,255,.35)');gr.addColorStop(1,'rgba(255,255,255,0)');hx.fillStyle=gr;hx.fillRect(0,0,128,128);
  const halo=new THREE.Sprite(new THREE.SpriteMaterial({map:new THREE.CanvasTexture(hc),transparent:true,opacity:.55,depthWrite:false,fog:false}));halo.scale.set(34,34,1);orb.add(halo);
  /* 12-14 (LONG #007 Earth without the Moon): night-beach kit for the scale template, all opt-in (Shorts unchanged).
     spec.kid:true = big faced kid in the left foreground looking up (a face in frame 1, LESSONS rule 18), fixed sky Moon; fx.moon 0-1 = the Moon (0 = gone, pops with a flash ring);
     fx.night 0-1 = night (navy sky, stars, dim light, the Moon glows, the kid keeps a soft fill); fx.tide 0-1.5 = tide size (near-shore water rises/falls on a striped
     tide post with a gold "today's high tide" mark); fx.snow 0-1 = frozen beach + falling snow; fx.awe 0-1 = kid's mouth opens, eyes widen, he points. */
  const useMoonFx=S0.stages.some(x=>x.fx.moon!=null),useTide=S0.stages.some(x=>x.fx.tide!=null);
  const mpoof=new THREE.Mesh(new THREE.RingGeometry(9,13,48),new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:0,blending:THREE.AdditiveBlending,depthWrite:false,fog:false,side:THREE.DoubleSide}));scene.add(mpoof);
  const sp2=[];for(let i=0;i<900;i++){const a=(rnd()-.5)*2.4,b=.04+rnd()*1.2,r=480;sp2.push(Math.cos(b)*Math.sin(a)*r,Math.sin(b)*r,-Math.cos(b)*Math.cos(a)*r)}const starG2=new THREE.BufferGeometry();starG2.setAttribute('position',new THREE.Float32BufferAttribute(sp2,3));
  const stars2=new THREE.Points(starG2,new THREE.PointsMaterial({color:0xffffff,size:2.4,sizeAttenuation:false,transparent:true,opacity:0,fog:false,depthWrite:false}));scene.add(stars2);
  let shore=null,mark=null;if(beach&&useTide){shore=B(400,.6,101,0x2fa6e6,0,-.3,-59.5);shore.receiveShadow=false;const post=new THREE.Group();post.position.set(4.5,0,-12);scene.add(post);for(let k=0;k<9;k++)B(.8,1,.8,k%2?0xffffff:0xe8322b,0,k+.5,0,post);mark=B(3,.5,3,0xffcf3a,0,1.25,0,post);mark.material=new THREE.MeshBasicMaterial({color:0xffcf3a})}
  const snowP=[];for(let i=0;i<140;i++){const m=new THREE.Mesh(new THREE.BoxGeometry(.16,.16,.16),new THREE.MeshBasicMaterial({color:0xffffff,fog:false}));m.visible=false;scene.add(m);snowP.push({m,x:(rnd()-.5)*44,y:rnd()*24,z:8-rnd()*34,s:.6+rnd()})}
  let kid=null;const KF={};const kidLight=new THREE.PointLight(0xffd9a8,0,30,1.2);scene.add(kidLight);
  if(S0.kid){kid=new THREE.Group();scene.add(kid);const SK=0xf2c79b,HR=0x2a1a10,HD=0xff7a1a;
   const head=new THREE.Group();head.position.y=3.45;kid.add(head);B(1.1,1.1,1.1,SK,0,0,0,head);B(1.16,.3,1.16,HR,0,.62,0,head);B(1.16,.55,.25,HR,0,.33,-.5,head);B(.3,.3,.3,HR,.3,.84,.2,head);B(.3,.3,.3,HR,-.15,.84,-.1,head);
   KF.eye=[-1,1].map(s=>B(.27,.26,.05,0xffffff,s*.25,.08,.56,head));KF.pup=[-1,1].map(s=>B(.13,.16,.06,0x1d2433,s*.25,.12,.59,head));
   KF.brow=[-1,1].map(s=>B(.3,.07,.05,HR,s*.25,.32,.57,head));KF.mouth=B(.42,.08,.05,0x7a2a24,0,-.3,.57,head);
   B(1.45,1.6,.75,HD,0,2.0,0,kid);B(.55,.5,.05,0xffffff,0,2.15,.39,kid);B(.8,.3,.5,HD,0,2.95,-.35,kid);
   const arm=x=>{const p=new THREE.Group();p.position.set(x,2.65,0);kid.add(p);B(.46,1.3,.46,HD,0,-.55,0,p);B(.42,.32,.42,SK,0,-1.35,0,p);return p};
   KF.la=arm(-1);KF.ra=arm(1);[-.36,.36].forEach(x=>{B(.62,1.3,.62,0x2d3a6b,x,.6,0,kid);B(.64,.3,.84,0xffffff,x,-.1,.1,kid)});
   kid.scale.setScalar(1.15);kid.position.set(W>H?-3.6:-2.4,.3,5.5);KF.head=head;FOCUS.push(head)}

  // glowing cracks + debris chunks for the breakup
  const cracks=[];for(let i=0;i<9;i++){const m=new THREE.Mesh(new THREE.BoxGeometry(.5,8+rnd()*7,.5),new THREE.MeshBasicMaterial({color:0xff7a2a,transparent:true,opacity:0}));const a=rnd()*6.28,b=rnd()*1.4-.7;m.position.set(Math.cos(a)*Math.cos(b)*9.9,Math.sin(b)*9.9,Math.sin(a)*Math.cos(b)*9.9);m.lookAt(0,0,0);m.rotateZ(rnd()*3);orb.add(m);cracks.push(m)}
  const debris=[];for(let i=0;i<70;i++){const m=new THREE.Mesh(new THREE.IcosahedronGeometry(.6+rnd()*1.8,0),L(i%3?0xc8c8d0:0x9a9aa6));m.visible=false;scene.add(m);const ang=rnd()*6.28;debris.push({m,dir:new THREE.Vector3(Math.cos(ang)*(1.4+rnd()),Math.sin(ang)*(.5+rnd()*.6)-.25,rnd()*.6-.3),sp:.6+rnd()*.9,rx:rnd()*3,ry:rnd()*3})}
  const roche=(S0.kid||S0.subject==='asteroid'||S0.stages.some(x=>x.fx.heat!=null))?null:S0.stages.find(x=>x.v!=null&&x.v<=18400*1.01),tR=roche?roche.at:1e9,tEnd=S0.seconds-1.6;
  body.material.transparent=true;
  update=t=>{const k=t/S0.seconds;let e=Math.pow(k,2.2);const staged=S0.stages.some(x=>x.v!=null);
   if(staged){const v=Math.max(1,value(t)),v0=S0.ref||S0.stages[0].v||v;e=clamp(Math.log(v0/v)/Math.log(v0/1500),0,1)}
   const brk=clamp(staged?clamp((t-tR)/Math.max(.5,tEnd-tR),0,1):0,S0.brkMin,S0.brkMax);
   ringM.children.forEach(m=>m.material.opacity=m.userData.o*clamp((brk-.25)/.6,0,1));
   cracks.forEach((c,i)=>c.material.opacity=clamp(brk*3-i*.15,0,1)*(.75+.25*Math.sin(t*14+i)));
   body.material.opacity=1;halo.material.opacity=.55*(1-brk);
   const hm=S0.stages.some(x=>x.fx.heat!=null);if(hm){e=.35*fxAt(t,'heat',0)}
   let size=.06*Math.pow(60,e);if(hm){size=1.4*(1+1.6*fxAt(t,'heat',0))}else if(staged){const v0=S0.ref||S0.stages[0].v||1;size=1.6*Math.pow(v0/Math.max(1,value(t)),.29)*(1-.45*brk)}if(S0.kid){e=.1;size=3.1}if(S0.subject==='asteroid')size=Math.min(size,2.6);orb.scale.setScalar(size);orb.position.set(-8+e*6,40+e*20,-260+e*120);orb.rotation.y=t*.1;
   let ia=-1;if(useImp){ia=impOn(t);const pre=ia<0&&t<impSt.at?clamp((t-(impSt.at-.6))/.6,0,1):0;
    if(pre>0){orb.position.y-=pre*pre*(orb.position.y-4);orb.position.x+=pre*pre*4;orb.position.z=-190-(1-pre)*(70);body.material.emissive.setHex(0xff5a10).multiplyScalar(.2+pre*.8);halo.material.color.setHex(0xffa040)}else{body.material.emissive.setHex(0x1a1008);halo.material.color.setHex(0xffffff)}
    orb.visible=ia<0;impG.visible=ia>=0;
    if(ia>=0){const g1=clamp(ia/1.2,0,1),g2=clamp((ia-.6)/2.4,0,1);fball.scale.setScalar((.4+3.2*Math.sqrt(g1))*(1-.55*g2));fball.position.y=10+34*g2;fball.material.opacity=clamp(1-1.4*g2,0,1);fball.visible=g2<.72;fball.material.color.setHSL(.12-.08*g1,1,.75-.25*g1);
     stem.visible=g2>0;stem.scale.set(1,Math.max(.01,g2),1);stem.position.y=20*g2;cap.visible=g2>0;cap.scale.set(.4+1.6*g2,(.4+1.6*g2)*.55,.4+1.6*g2);cap.position.y=10+48*g2;
     const r=8+ia*120;shock.scale.setScalar(r);shock.material.opacity=clamp(1-ia/2.2,0,1)*.9;dust.scale.setScalar(Math.max(1,r*.82));dust.material.opacity=clamp(.85-ia/4,0,.85)}else{shock.material.opacity=0;dust.material.opacity=0}}
   debris.forEach((d,i)=>{const on=brk>i/140;d.m.visible=on;if(!on)return;const q=clamp(brk-i/140,0,1);const r=size*10*(.9+q*5*d.sp);d.m.position.set(orb.position.x+d.dir.x*r,orb.position.y+d.dir.y*r,orb.position.z+d.dir.z*r);d.m.rotation.set(t*d.rx,t*d.ry,0);d.m.scale.setScalar(size*1.3)});
   scene.background.setHSL(.56-e*.08,.75,.78-e*.25);scene.fog.color.copy(scene.background);
   hemi.intensity=.7-e*.25;
   if(S0.subject==='sun'){// heat: sky burns orange then white, sea boils off, sand scorches, palms brown, whiteout at the end
    const v0=(S0.stages[0]&&S0.stages[0].v)||1,h=hm?fxAt(t,'heat',0):staged?clamp(Math.log(v0/Math.max(1,value(t)))/Math.log(v0/384400),0,1):clamp((e-.3)/.6,0,1),C=THREE.Color;heat=h;
    const sky=new C(0x8fd3ff).lerp(new C(0xff8a2a),clamp(h*1.6,0,1)).lerp(new C(0xfff1d0),clamp(h*2-1,0,1));scene.background.copy(sky);scene.fog.color.copy(sky);
    sand.material.color.set(0xf0d9a0).lerp(new C(0xc8502a),h);leaves.forEach(l=>l.material.color.set(0x2f9a3a).lerp(new C(0x7a5a22),h));
    if(sea){sea.material.color.set(0x2fa6e6).lerp(new C(0x9a9a9a),h);sea.scale.y=Math.max(.02,1-h);sea.position.y=-.1-h*.6}
    hemi.intensity=.7+h*.5}
   const kp=hm?(fxAt(t,'heat',0)>.6?.8:fxAt(t,'heat',0)>.3?.6:.2):(useImp?(ia>=0?.9:Math.min(k,.5)):k);people.forEach((p,i)=>{const k=kp,look=k>.35;const tgt=Math.atan2(orb.position.x-p.a.position.x,orb.position.z-p.a.position.z);p.a.rotation.y=look?tgt:p.dir;
    const u=p.a.userData;const s=look?(k>.75?Math.sin(t*16+p.ph)*1.1:0):Math.sin(t*5+p.ph)*.5;u.ll.rotation.x=s;u.rl.rotation.x=-s;u.la.rotation.x=look&&k>.55?-2.6:-s;u.ra.rotation.x=look&&k>.55?-2.6:s;
    if(!look){p.a.position.x+=Math.sin(p.dir)*.01;p.a.position.z+=Math.cos(p.dir)*.01}else if(k>.75){p.a.position.z+=.05}});
   const shake=kp>.7?(kp-.7)*.6:0;
   if(ia>=0){const C=THREE.Color,q=clamp(ia/1.5,0,1);scene.background.lerp(new C(0x8a3a1c),q*.85);scene.fog.color.copy(scene.background);hemi.intensity=.7+.6*clamp(1-ia,0,1)}
   cam.fov=60;cam.updateProjectionMatrix();{const sh=shake+(ia>=0?1.2*Math.exp(-ia*1.1):0),kq=ia>=0?.3:kp;cam.position.set(Math.sin(t*31)*sh,4+kq*2+Math.cos(t*27)*sh*.5,14-kq*4);cam.lookAt(0,6+kq*16,-40)}
   {const nt=clamp(fxAt(t,'night',0),0,1),sn=clamp(fxAt(t,'snow',0),0,1),aw=clamp(fxAt(t,'awe',0),0,1),C=THREE.Color;
    let q=1;if(useMoonFx){const m=fxAt(t,'moon',1),k2=clamp((m-.35)/.3,0,1);q=k2*k2*(3-2*k2);const b=4*q*(1-q);orb.scale.multiplyScalar(Math.max(.001,q*(1+.25*b)));orb.visible=q>.01;
     mpoof.position.copy(orb.position);mpoof.lookAt(cam.position);mpoof.visible=b>.02;mpoof.material.opacity=b*.9;mpoof.scale.setScalar(size*(1+1.4*(1-q)))}
    if(nt>0){scene.background.lerp(new C(0x070c24),nt);scene.fog.color.copy(scene.background);hemi.intensity=hemi.intensity*(1-.75*nt)+.3*nt*q;sun.intensity=.9*(1-.8*nt)+.25*nt*q;
     body.material.emissive.set(0x222222).lerp(new C(0x8a8a9a),nt);halo.material.opacity=Math.max(halo.material.opacity,.75*nt);
     if(sea&&S0.subject!=='sun')sea.material.color.set(0x2fa6e6).lerp(new C(0x10285a),nt*.85);if(S0.subject!=='sun')sand.material.color.set(beach?0xf0d9a0:0x9aa3b5).lerp(new C(0x4a4a6a),nt*.6)}
    else if(S0.subject!=='sun'){body.material.emissive.set(0x222222)}
    stars2.material.opacity=nt*(1-.55*q)*.95;kidLight.intensity=kid?1.8*nt+.25:0;if(kid)kidLight.position.set(kid.position.x+2.5,5.5,kid.position.z+4.5);
    if(shore){const amp=num(fxAt(t,'tide',1),1),lvl=amp*1.25*Math.sin(t*.85);shore.position.y=-.32+lvl;shore.material.color.copy(sea?sea.material.color:new C(0x2fa6e6))}
    if(sn>0){if(nt<=0){sand.material.color.set(beach?0xf0d9a0:0x9aa3b5);if(sea)sea.material.color.set(0x2fa6e6)}sand.material.color.lerp(new C(0xf4f8ff),sn);leaves.forEach(l=>l.material.color.set(0x2f9a3a).lerp(new C(0xeef4ff),sn));if(sea)sea.material.color.lerp(new C(0xcfe6ff),sn);if(shore)shore.material.color.lerp(new C(0xdfeeff),sn)}
    snowP.forEach(p=>{p.m.visible=sn>.05;if(!p.m.visible)return;const y=((p.y-t*2.2*p.s)%24+24)%24;p.m.position.set(p.x+Math.sin(t*.9+p.y)*.6,y,p.z)});
    if(kid){const h=KF.head,bl=((t*.37)%1)<.035;h.rotation.set(-.18-.1*aw,.35*Math.sin(t*.25)*.3,.05*Math.sin(t*.6));kid.rotation.y=.42;kid.position.y=.3+.04*Math.sin(t*2.1);
     KF.eye.forEach(e=>e.scale.y=bl?.12:1+.5*aw);KF.pup.forEach(e=>{e.scale.y=bl?.1:1;e.position.y=.12+.03*aw});KF.brow.forEach(b=>b.position.y=.32+.08*aw);KF.mouth.scale.set(1-.25*aw,1+3.2*aw,1);
     KF.ra.rotation.x=-2.5*clamp((aw-.4)/.4,0,1);KF.ra.rotation.z=.25*clamp((aw-.4)/.4,0,1);KF.la.rotation.x=.12*Math.sin(t*1.3)}
    if(S0.kid&&W>H){cam.position.set(1.6+Math.sin(t*.21)*1.2,3.3,15);cam.lookAt(-1,10.5,-40)}}};
 }

 // ---------- 2D overlays ----------
 const F=(w,s,f)=>`${w} ${s}px ${f}`;
 const TITLE='"Fredoka", "Lilita One", system-ui, sans-serif',MONO='"Space Mono", ui-monospace, Menlo, monospace';
 function rr(x,y,w,h,r){g.beginPath();g.moveTo(x+r,y);g.arcTo(x+w,y,x+w,y+h,r);g.arcTo(x+w,y+h,x,y+h,r);g.arcTo(x,y+h,x,y,r);g.arcTo(x,y,x+w,y,r);g.closePath()}
 function wrap(text,max){const w=text.split(/\s+/),lines=[];let l='';w.forEach(x=>{const t=l?l+' '+x:x;if(g.measureText(t).width>max&&l){lines.push(l);l=x}else l=t});if(l)lines.push(l);return lines}
 const fmt=(v,d)=>{const a=Math.abs(v);return (v<0&&+a.toFixed(d)>0?'-':'')+(a>=1e12?a.toExponential(2):a.toLocaleString('en-US',{minimumFractionDigits:d,maximumFractionDigits:d}))};
 function overlay(t){const u=W/720;
  // hook card
  g.font=F(700,38*u,TITLE);const lines=wrap(S0.title,560*u).slice(0,3);
  const ch=(64+lines.length*46)*u;g.fillStyle='rgba(18,20,32,.82)';rr(60*u,70*u,600*u,ch,22*u);g.fill();
  g.fillStyle='#ffcf3a';g.font=F(700,20*u,MONO);g.fillText('\u25A0 SIM #'+String(S0.sim).padStart(3,'0'),88*u,108*u);
  g.fillStyle='#fff';g.font=F(700,38*u,TITLE);lines.forEach((l,i)=>g.fillText(l,88*u,(154+i*46)*u));
  // counter
  const v=value(t),c=S0.counter,y0=70*u+ch+18*u;
  g.fillStyle='rgba(18,20,32,.82)';rr(60*u,y0,420*u,c.alt?122*u:100*u,18*u);g.fill();
  g.fillStyle='#cfd6ff';g.font=F(700,16*u,MONO);g.fillText(c.label,84*u,y0+30*u);
  g.fillStyle='#ffcf3a';const cs=fmt(v,c.decimals)+(c.unit.startsWith('°')?'':' ')+c.unit;g.font=F(700,46*u,MONO);const cw=g.measureText(cs).width;if(cw>372*u)g.font=F(700,46*u*372*u/cw,MONO);g.fillText(cs,84*u,y0+80*u);
  if(c.alt){g.fillStyle='#cfd6ff';g.font=F(700,18*u,MONO);g.fillText(fmt(v*c.alt.factor+c.alt.offset,c.alt.decimals??c.decimals)+' '+c.alt.unit,84*u,y0+108*u)}
  // stage stamp (timeline/body)
  const si=stageAt(t);if(si>=0&&S0.stages[si].label&&t<S0.seconds-1.6){const st=S0.stages[si],age=t-st.at,pop=age<.25?1+(.25-age)*1.6:1;g.save();g.translate(W/2,(S0.template==='body'||S0.stages.some(x=>+x.fx.cut>0))?H-385*u:H*.62);g.scale(pop,pop);g.textAlign='center';g.font=F(700,64*u,TITLE);g.lineWidth=12*u;g.lineJoin='round';g.strokeStyle='rgba(6,10,20,.95)';g.strokeText(st.label,0,0);g.fillStyle='#ffcf3a';g.fillText(st.label,0,0);g.restore();g.textAlign='left'}
  // beat caption
  let cur=null;S0.beats.forEach(b=>{if(t>=b.at)cur=b});if(S0.stages.length){cur=si>=0&&S0.stages[si].text?{at:S0.stages[si].at,text:S0.stages[si].text}:null}
  if(cur&&t<S0.seconds-1.6){const age=t-cur.at,a=clamp(age*4,0,1);g.globalAlpha=a;g.font=F(700,40*u,TITLE);g.textAlign='center';
   const bl=wrap(cur.text,600*u);bl.forEach((l,i)=>{const y=H-300*u+i*50*u;g.lineWidth=9*u;g.strokeStyle='rgba(10,12,24,.9)';g.strokeText(l,W/2,y);g.fillStyle='#fff';g.fillText(l,W/2,y)});
   g.textAlign='left';g.globalAlpha=1}
  // end card
  const e=t-(S0.seconds-1.6);if(e>0){g.globalAlpha=clamp(e*3,0,1);g.fillStyle='rgba(18,20,32,.85)';g.font=F(700,36*u,TITLE);const ew=Math.min(660*u,g.measureText(S0.end).width+70*u);rr(W/2-ew/2,H-250*u,ew,96*u,22*u);g.fill();
   g.fillStyle='#ffcf3a';g.textAlign='center';g.fillText(S0.end,W/2,H-190*u);g.textAlign='left';g.globalAlpha=1}}

 function sunGlow(t){if(heat<.55)return;const a=clamp((heat-.55)/.45,0,1)*(.55+.08*Math.sin(t*9));const gr=g.createRadialGradient(W/2,H*.3,0,W/2,H*.3,H*.9);gr.addColorStop(0,`rgba(255,250,235,${a})`);gr.addColorStop(.6,`rgba(255,190,90,${a*.7})`);gr.addColorStop(1,`rgba(255,120,40,${a*.5})`);g.fillStyle=gr;g.fillRect(0,0,W,H)}
 // fx.danger (0-1, any template): pulsing red edge vignette, faster as it rises (oxygen running out, vacuum, heat)
 function danger(t){const d=fxAt(t,'danger',0);if(d<=.01)return;const a=d*(.55+.45*Math.sin(t*(4+d*8)));const gr=g.createRadialGradient(W/2,H/2,Math.min(W,H)*.35,W/2,H/2,Math.max(W,H)*.75);gr.addColorStop(0,'rgba(255,30,50,0)');gr.addColorStop(1,'rgba(255,30,50,'+(.7*a).toFixed(3)+')');g.fillStyle=gr;g.fillRect(0,0,W,H)}
 function blackout(t){const st=S0.template==='timeline'&&S0.stages.find(x=>+x.fx.blackout>0);if(!st)return;const a=t-st.at;if(a<0||a>1.1)return;
  if(a<.25){g.fillStyle=`rgba(255,248,225,${.85*(1-a/.25)})`;g.fillRect(0,0,W,H)}
  const k=clamp(a/.7,0,1),x=W*(1-k*1.4);const gr=g.createLinearGradient(x,0,x+W*.4,0);gr.addColorStop(0,'rgba(0,0,0,0)');gr.addColorStop(1,`rgba(0,0,0,${.75*(1-clamp((a-.7)/.4,0,1))})`);g.fillStyle=gr;g.fillRect(x,0,W*1.4,H)}
 // timeline impact flash (first stage with fx.asteroid>=1) + fx.meteors (0-1): Geminid-style streaks across the sky
 function impactFlash(t){const st=S0.template==='timeline'?S0.stages.find(x=>+x.fx.asteroid>=1):S0.template==='scale'?S0.stages.find(x=>+x.fx.impact>=1):null;if(!st)return;const a=t-st.at;if(a<0||a>1.4)return;
  const gr=g.createRadialGradient(W*.56,H*.43,0,W*.56,H*.43,H*.8);const o=a<.15?.95:.95*(1-(a-.15)/1.25);gr.addColorStop(0,`rgba(255,250,230,${o})`);gr.addColorStop(.5,`rgba(255,160,60,${o*.7})`);gr.addColorStop(1,`rgba(255,80,20,${o*.35})`);g.fillStyle=gr;g.fillRect(0,0,W,H)}
 /* 12-13 (SIM #021 Geminids): fx.storm 0-1 = meteor STORM: up to ~130 extra streaks that fan out from a glowing radiant point
    (upper right, like real shower meteors all tracing back to Gemini) + random bright fireballs, so 40/second reads as a storm, not 14 lines. */
 function storm(t){const s=fxAt(t,"storm",0);if(s<=.02)return;const rx=W*.8,ry=H*.23,u=W/720,n=Math.round(130*s);g.save();g.lineCap='round';
  const rg=g.createRadialGradient(rx,ry,0,rx,ry,90*u);rg.addColorStop(0,`rgba(200,230,255,${.35*s})`);rg.addColorStop(1,'rgba(200,230,255,0)');g.fillStyle=rg;g.fillRect(rx-90*u,ry-90*u,180*u,180*u);
  for(let i=0;i<n;i++){const per=.55+((i*.29)%.7),ph=((t+i*.137)%per)/per,a=(i*2.399)%(Math.PI*2),r0=(40+((i*67)%260))*u,
   big=i%23===0,len=(big?260:70+((i*41)%110))*u,d=r0+ph*(big?520:300)*u,dx=Math.cos(a),dy=Math.sin(a),x=rx+dx*d,y=ry+dy*d,al=s*Math.sin(Math.PI*ph)*(big?1:.85);
   const gr=g.createLinearGradient(x,y,x-dx*len,y-dy*len);gr.addColorStop(0,`rgba(255,255,255,${al})`);gr.addColorStop(.25,big?`rgba(255,220,150,${al*.8})`:`rgba(170,225,255,${al*.6})`);gr.addColorStop(1,'rgba(160,220,255,0)');
   g.strokeStyle=gr;g.lineWidth=(big?5:2.2)*u;g.beginPath();g.moveTo(x,y);g.lineTo(x-dx*len,y-dy*len);g.stroke();
   if(big&&al>.5){g.fillStyle=`rgba(255,250,230,${al})`;g.beginPath();g.arc(x,y,4*u,0,7);g.fill()}}g.restore()}
 /* 12-13 (SIM #023 lightning): fx.bolt 0-1 = lightning strike overlay (any template): jagged white-violet bolt with forks from the top
    of the frame down to the figure's head (x .5, y .3), re-shaped every 70 ms so it crackles, + a white screen flash that decays. */
 function bolt(t){const b=fxAt(t,'bolt',0);if(b<=.02)return;const u=W/720,seed=Math.floor(t*14);let q=seed*9301+49297;const R=()=>{q=(q*9301+49297)%233280;return q/233280};
  const fl=b*(.55+.45*Math.abs(Math.sin(t*37)));g.fillStyle=`rgba(235,235,255,${(.38*fl).toFixed(3)})`;g.fillRect(0,0,W,H);
  const path=(x,y,x2,y2,w,al)=>{g.strokeStyle=`rgba(255,255,255,${al})`;g.shadowColor='rgba(170,150,255,1)';g.shadowBlur=24*u;g.lineWidth=w;g.beginPath();g.moveTo(x,y);const n=12;let px=x,py=y;
   for(let i=1;i<=n;i++){const k=i/n,nx=x+(x2-x)*k+(i<n?(R()-.5)*90*u:0),ny=y+(y2-y)*k;g.lineTo(nx,ny);if(i<n-2&&R()<.25&&w>3*u){const fx=nx+(R()-.5)*200*u,fy=ny+(60+R()*120)*u;g.stroke();path(nx,ny,fx,fy,w*.45,al*.8);g.strokeStyle=`rgba(255,255,255,${al})`;g.lineWidth=w;g.beginPath();g.moveTo(nx,ny)}px=nx;py=ny}g.stroke()};
  g.save();g.lineCap='round';g.lineJoin='round';path(W*(.42+R()*.16),-10,W*.5,H*.3,9*u,Math.min(1,fl*1.3));g.restore()}
 function meteors(t){storm(t);bolt(t);const m=fxAt(t,'meteors',0);if(m<=.02)return;const n=Math.round(14*m);g.save();g.lineCap='round';
  for(let i=0;i<n;i++){const per=1.1+(i*.37)%0.9,ph=((t+i*.61)%per)/per,sx=((i*173)%100)/100*W*1.1,sy=((i*97)%100)/100*H*.45,len=(90+((i*53)%80))*W/720,dx=-.62,dy=.78;
   const x=sx+dx*ph*W*.5,y=sy+dy*ph*W*.5,al=m*Math.sin(Math.PI*ph);const gr=g.createLinearGradient(x,y,x-dx*len,y-dy*len);gr.addColorStop(0,`rgba(255,255,255,${al})`);gr.addColorStop(.3,`rgba(160,220,255,${al*.6})`);gr.addColorStop(1,'rgba(160,220,255,0)');
   g.strokeStyle=gr;g.lineWidth=3*W/720;g.beginPath();g.moveTo(x,y);g.lineTo(x-dx*len,y-dy*len);g.stroke()}g.restore()}
 /* 12-14 (SIM #024 oxygen): fx.o2 0-1 = floating blue O2 molecules around the figure; each has its own threshold, so as o2 drops they POP one by one
    (white ring) instead of the air looking unchanged. fx.flame 0-1 = a lit candle on the left (flicker + glow); when it goes out a smoke wisp rises for ~3 s. */
 const o2Tex=S0.stages.some(x=>x.fx.o2!=null),flameOn=S0.stages.some(x=>x.fx.flame!=null);
 let flameOut=null;if(flameOn){let prev=null;for(const x of S0.stages){if(x.fx.flame==null)continue;const f=+x.fx.flame;if(prev!=null&&prev>.05&&f<=.05&&flameOut==null)flameOut=x.at;prev=f}}
 function airFx(t){const u=W/720;
  if(o2Tex){const o=clamp(fxAt(t,'o2',0),0,1),n=34;g.save();g.textAlign='center';g.textBaseline='middle';
   for(let i=0;i<n;i++){const k=((i*7)%n+.5)/n,hx=Math.abs(Math.sin(i*12.9898)*43758.5453)%1,hy=Math.abs(Math.sin(i*78.233+1.3)*24634.6345)%1,bx=W*(.12+hx*.76),by=H*(.33+hy*.36),x=bx+Math.sin(t*.7+i)*22*u,y=by+Math.cos(t*.55+i*1.7)*18*u,r=15*u;
    const a=clamp((o-k)/.04,0,1);
    if(a>0){g.globalAlpha=.85*a;g.fillStyle='rgba(110,190,255,.9)';g.strokeStyle='rgba(235,248,255,.95)';g.lineWidth=2*u;
     [-.55,.55].forEach(d=>{g.beginPath();g.arc(x+d*r,y,r,0,7);g.fill();g.stroke()});
     g.fillStyle='#fff';g.font=F(700,14*u,MONO);g.fillText('O₂',x,y+1*u)}
    const d=k-o,pw=Math.min(.12,k);if(d>0&&d<pw){const q=d/pw;g.globalAlpha=(1-q)*.9;g.strokeStyle='#fff';g.lineWidth=3*u*(1-q)+.5;g.beginPath();g.arc(x,y,r+34*u*q,0,7);g.stroke()}}
   g.restore();g.globalAlpha=1}
  if(flameOn){const f=clamp(fxAt(t,'flame',0),0,1),cx=96*u,by=H*.64,cw=26*u,chh=96*u;g.save();
   g.fillStyle='rgba(18,20,32,.55)';rr(cx-38*u,by-chh-120*u,76*u,chh+140*u,18*u);g.fill();
   g.fillStyle='#f3ead6';rr(cx-cw/2,by-chh,cw,chh,5*u);g.fill();g.fillStyle='rgba(0,0,0,.18)';g.fillRect(cx+cw/2-7*u,by-chh+4*u,5*u,chh-8*u);
   g.strokeStyle='#222';g.lineWidth=3*u;g.beginPath();g.moveTo(cx,by-chh);g.lineTo(cx,by-chh-10*u);g.stroke();
   const fy=by-chh-10*u;
   if(f>.02){const fl=1+.12*Math.sin(t*23)+.08*Math.sin(t*37),h=58*u*f*fl,w=15*u*Math.sqrt(f);
    const gl2=g.createRadialGradient(cx,fy-h*.4,0,cx,fy-h*.4,90*u*f);gl2.addColorStop(0,'rgba(255,200,90,.55)');gl2.addColorStop(1,'rgba(255,160,40,0)');g.fillStyle=gl2;g.fillRect(cx-100*u,fy-h-100*u,200*u,200*u);
    const fg=g.createLinearGradient(cx,fy,cx,fy-h);fg.addColorStop(0,'#3a7bff');fg.addColorStop(.25,'#ffd34a');fg.addColorStop(1,'rgba(255,120,30,.9)');g.fillStyle=fg;
    g.beginPath();g.moveTo(cx,fy-h);g.quadraticCurveTo(cx+w*1.3,fy-h*.35,cx,fy+2*u);g.quadraticCurveTo(cx-w*1.3,fy-h*.35,cx,fy-h);g.fill()}
   else if(flameOut!=null&&t>=flameOut-.5){const a=clamp(1-(t-flameOut+.5)/3.5,0,1);if(a>0){g.strokeStyle=`rgba(200,205,215,${(.75*a).toFixed(3)})`;g.lineWidth=4*u;g.lineCap='round';
    for(let j=0;j<3;j++){g.beginPath();for(let s2=0;s2<=20;s2++){const yy=fy-s2*6*u-(t%1)*6*u,xx=cx+Math.sin(s2*.45+t*3+j*2)*(4+s2*.9)*u+(j-1)*5*u;s2?g.lineTo(xx,yy):g.moveTo(xx,yy)}g.stroke()}}}
   g.restore()}}
 /* 12-16 (SIM #024 re-render, council Lens): fx.gasp 0-1 = a faced kid card on the right (any template, only when a stage sets gasp).
    0 = calm smile + blinks; 1 = GASP: eyes wide, tiny pupils, brows up, mouth a big O, cheeks go blue, hands fly to his throat, "!" pops.
    Puts a human face in frame 1 next to the candle, so the hook is a person reacting, not a number alone. */
 const gaspOn=S0.stages.some(x=>x.fx.gasp!=null);
 function kidFace(t){if(!gaspOn)return;const u=W/720,a=clamp(fxAt(t,'gasp',0),0,1),cx=W-104*u,cy=H*.535+3*u*Math.sin(t*2.2)*(1-a),r=56*u;g.save();
  g.fillStyle='rgba(18,20,32,.55)';rr(cx-84*u,cy-r-40*u,168*u,r*2+170*u,18*u);g.fill();
  g.fillStyle='#ff7a1a';rr(cx-70*u,cy+r+6*u,140*u,96*u,30*u);g.fill();g.fillStyle='#f2c79b';g.fillRect(cx-16*u,cy+r-8*u,32*u,18*u);
  g.fillStyle='#f2c79b';g.beginPath();g.arc(cx,cy,r,0,7);g.fill();
  if(a>.02){g.fillStyle=`rgba(110,150,255,${(.38*a).toFixed(3)})`;g.beginPath();g.arc(cx,cy+8*u,r*.92,0,7);g.fill()}
  g.fillStyle='#2a1a10';g.beginPath();g.arc(cx,cy-6*u,r*1.04,Math.PI*1.05,Math.PI*1.95);g.quadraticCurveTo(cx+10*u,cy-r*.55,cx-r*.95,cy-r*.28);g.fill();
  const blink=a<.3&&((t*.37)%1)<.045,ew=12*u,eh=(blink?1.5:10+8*a)*u;[-1,1].forEach(sd=>{const ex=cx+sd*20*u,ey=cy+2*u;g.fillStyle='#fff';g.beginPath();g.ellipse(ex,ey,ew,eh,0,0,7);g.fill();
   if(!blink){g.fillStyle='#1d2433';g.beginPath();g.arc(ex+sd*u,ey+u,(6-3*a)*u,0,7);g.fill()}
   g.strokeStyle='#2a1a10';g.lineWidth=4*u;g.lineCap='round';g.beginPath();const by=ey-16*u-10*u*a;g.moveTo(ex-10*u,by+(sd<0?2*u*a:0));g.lineTo(ex+10*u,by+(sd>0?2*u*a:0));g.stroke()});
  const my=cy+28*u;if(a<.15){g.strokeStyle='#7a2a24';g.lineWidth=4*u;g.lineCap='round';g.beginPath();g.arc(cx,my-10*u,14*u,.2*Math.PI,.8*Math.PI);g.stroke()}
  else{g.fillStyle='#5a1a18';g.beginPath();g.ellipse(cx,my,(6+8*a)*u,(4+14*a)*u,0,0,7);g.fill();g.fillStyle='#e0606a';g.beginPath();g.ellipse(cx,my+(2+8*a)*u,(4+5*a)*u,(2+4*a)*u,0,0,7);g.fill()}
  const hy=cy+r+80*u-70*u*a;[-1,1].forEach(sd=>{g.fillStyle='#f2c79b';g.beginPath();g.arc(cx+sd*(40-22*a)*u,hy,13*u,0,7);g.fill()});
  if(a>.3){const k=clamp((a-.3)/.4,0,1);g.fillStyle=`rgba(140,200,255,${(.9*k).toFixed(3)})`;g.beginPath();const sx=cx+r*.8,sy=cy-r*.35+6*u*Math.sin(t*5);g.moveTo(sx,sy-12*u);g.quadraticCurveTo(sx+9*u,sy+4*u,sx,sy+8*u);g.quadraticCurveTo(sx-9*u,sy+4*u,sx,sy-12*u);g.fill();
   const sc=1+.25*Math.max(0,Math.sin(t*9));g.fillStyle='#ffd34a';g.strokeStyle='#1a1a1a';g.lineWidth=5*u;g.font=F(900,46*u*sc,'Arial Black, Arial');g.textAlign='center';g.globalAlpha=k;g.strokeText('!',cx-r*.75,cy-r-4*u);g.fillText('!',cx-r*.75,cy-r-4*u);g.globalAlpha=1}
  g.restore()}
 function render(t){t=clamp(t,0,S0.seconds);update(t);if(opt&&opt.fov){cam.fov=opt.fov;cam.updateProjectionMatrix()}R.render(scene,cam);FOC=FOCUS.filter(vis).map(o=>{const c=new THREE.Vector3(),u=new THREE.Vector3();o.getWorldPosition(c);u.copy(c).add(new THREE.Vector3(0,.95*o.getWorldScale(new THREE.Vector3()).y,0));const pc=c.clone().project(cam),pu=u.project(cam);return pc.z<1?[(pc.x+1)/2,(1-pc.y)/2,Math.abs(pu.y-pc.y)/2]:null}).filter(Boolean);g.drawImage(gl,0,0);blackout(t);impactFlash(t);meteors(t);airFx(t);kidFace(t);danger(t);sunGlow(t);if(!(opt&&opt.hud===false))overlay(t)}
 return {canvas:out,duration:S0.seconds,spec:S0,render,value,stageAt,focus:()=>FOC,dispose(){R.dispose()}}}
window.SimEngine={create,norm};
})();
