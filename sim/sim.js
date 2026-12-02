/* What If Studio sim engine: builds a 3D "what if" scene with code and draws a 9:16 video frame for any time t.
   SimEngine.create(spec,{width,height}) -> {canvas, duration, render(t)}  (deterministic: same t, same frame) */
(function(){
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
const num=(v,d)=>Number.isFinite(+v)?+v:d;
function norm(s){s=s&&typeof s==='object'?s:{};const c=s.counter||{};
 const tpl=['speed','scale'].includes(s.template)?s.template:'speed';
 return {sim:clamp(Math.round(num(s.sim,1)),1,9999),title:String(s.title||'What if you ran 1 km/h faster every second?').slice(0,90),
  template:tpl,setting:['track','city','beach'].includes(s.setting)?s.setting:(tpl==='speed'?'track':'beach'),
  subject:['moon','sun','ball','planet'].includes(s.subject)?s.subject:'moon',
  seconds:clamp(num(s.seconds,24),8,60),speedUp:clamp(num(s.speedUp,4),.1,10000),
  counter:{label:String(c.label||(tpl==='speed'?'SPEED':'DISTANCE')).slice(0,18).toUpperCase(),unit:String(c.unit||(tpl==='speed'?'KM/H':'KM')).slice(0,10).toUpperCase(),
   start:num(c.start,0),perSecond:num(c.perSecond,1),decimals:clamp(Math.round(num(c.decimals,1)),0,3),
   alt:c.alt&&c.alt.unit?{unit:String(c.alt.unit).slice(0,10).toUpperCase(),factor:num(c.alt.factor,1)}:null,min:Number.isFinite(+c.min)?+c.min:null},
  beats:(Array.isArray(s.beats)?s.beats:[]).slice(0,12).map(b=>{let at=num(b.at,0);const rate=num(c.perSecond,1)*clamp(num(s.speedUp,4),.1,10000);
   if(Number.isFinite(+b.value)&&rate)at=(+b.value-num(c.start,0))/rate;return {at:clamp(at,0,59),text:String(b.text||'').slice(0,70)}}).filter(b=>b.text).sort((a,b)=>a.at-b.at),
  end:String(s.end||'Follow for the next sim').slice(0,40)}}

function create(spec,opt){
 const S0=norm(spec),W=(opt&&opt.width)||720,H=(opt&&opt.height)||1280;
 const out=document.createElement('canvas');out.width=W;out.height=H;const g=out.getContext('2d');
 const gl=document.createElement('canvas');gl.width=W;gl.height=H;
 const R=new THREE.WebGLRenderer({canvas:gl,antialias:true,preserveDrawingBuffer:true});R.setPixelRatio(1);R.setSize(W,H,false);
 R.shadowMap.enabled=true;
 const scene=new THREE.Scene(),cam=new THREE.PerspectiveCamera(60,W/H,.1,900);
 const hemi=new THREE.HemisphereLight(0xffffff,0x6a8f4a,.7);scene.add(hemi);
 const sun=new THREE.DirectionalLight(0xfff1d8,.9);sun.position.set(-30,60,20);sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);
 Object.assign(sun.shadow.camera,{left:-40,right:40,top:40,bottom:-40,far:200});scene.add(sun);scene.add(sun.target);
 const L=c=>new THREE.MeshLambertMaterial({color:c});
 const B=(w,h,d,c,x,y,z,p)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),L(c));m.position.set(x,y,z);m.castShadow=m.receiveShadow=true;(p||scene).add(m);return m};
 let rs=7;const rnd=()=>(rs=(rs*16807)%2147483647)/2147483647;
 const value=t=>{let v=S0.counter.start+S0.counter.perSecond*t*S0.speedUp;if(S0.counter.min!=null)v=Math.max(S0.counter.min,v);return v};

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
  const hero=avatar(0xffffff);scene.add(hero);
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
   // camera: low, behind & to the side, widening FOV with speed
   const cz=9+Math.min(5,v/150),cy=3.6+Math.min(2,v/400);
   cam.fov=clamp(58+v/25,58,95);cam.updateProjectionMatrix();
   cam.position.set(2.2+Math.sin(t*37)*shake,cy+Math.cos(t*41)*shake,cz);cam.lookAt(0,2.4,-10)};
 }else{
  const beach=S0.setting!=='city';
  scene.background=new THREE.Color(0x8fd3ff);scene.fog=new THREE.Fog(0x8fd3ff,120,600);
  B(400,.4,400,beach?0xf0d9a0:0x9aa3b5,0,-.2,0);
  if(beach){const sea=B(400,.5,200,0x2fa6e6,0,-.1,-180);sea.receiveShadow=false;
   B(40,.42,6,0xd8c490,0,0,-30);for(let i=0;i<10;i++){const p=new THREE.Group();p.position.set(-40+i*9+rnd()*3,0,-10-rnd()*18);scene.add(p);B(.5,7,.5,0x9a6b3a,0,3.5,0,p);for(let k=0;k<5;k++){const lf=B(4,.2,1,0x2f9a3a,Math.cos(k*1.25)*1.6,7,Math.sin(k*1.25)*1.6,p);lf.rotation.y=-k*1.25;lf.rotation.z=.3}}
   B(.4,10,.4,0x666666,14,5,-4);B(3,.3,.6,0x666666,14,10,-4);
   const fw=new THREE.Group();fw.position.set(30,0,-60);scene.add(fw);const wheel=new THREE.Mesh(new THREE.TorusGeometry(12,.5,8,40),L(0xff5c8a));wheel.position.y=14;fw.add(wheel);
  }else{for(let i=0;i<40;i++){const h=8+rnd()*40,x=(i%10-5)*14+rnd()*4,z=-30-Math.floor(i/10)*22;B(10,h,10,[0x2f5bd8,0x8e5cf7,0x16b8a6,0xff8a1f][i%4],x,h/2,z)}}
  const people=[];for(let i=0;i<60;i++){const a=avatar([0xff3d6e,0x2f7bff,0xffd23f,0x2fd16a,0xffffff][i%5]);a.scale.setScalar(.45);a.position.set((rnd()-.5)*50,0,-2-rnd()*26);a.rotation.y=rnd()*6.28;scene.add(a);people.push({a,ph:rnd()*6,dir:a.rotation.y})}
  const col={moon:0xd9d9e0,sun:0xffc23a,ball:0xff6a3d,planet:0x6fa8ff}[S0.subject];
  const orb=new THREE.Group();scene.add(orb);
  const body=new THREE.Mesh(new THREE.SphereGeometry(10,40,28),new THREE.MeshLambertMaterial({color:col,emissive:S0.subject==='sun'?0xff8a00:0x222222}));orb.add(body);
  if(S0.subject==='moon')for(let i=0;i<14;i++){const c=new THREE.Mesh(new THREE.SphereGeometry(1+rnd()*1.6,12,8),L(0xa9a9b5));const a=rnd()*6.28,b=rnd()*1.2-.2;c.position.set(Math.cos(a)*Math.cos(b)*9.6,Math.sin(b)*9.6,Math.sin(a)*Math.cos(b)*9.6+2);orb.add(c)}
  update=t=>{const k=t/S0.seconds,e=Math.pow(k,2.2);
   const size=.06*Math.pow(60,e);orb.scale.setScalar(size*1.0);orb.position.set(-8+e*6,40+e*20,-260+e*120);orb.rotation.y=t*.1;
   scene.background.setHSL(.56-e*.08,.75,.78-e*.25);scene.fog.color.copy(scene.background);
   hemi.intensity=.7-e*.25;
   people.forEach((p,i)=>{const look=k>.35;const tgt=Math.atan2(orb.position.x-p.a.position.x,orb.position.z-p.a.position.z);p.a.rotation.y=look?tgt:p.dir;
    const u=p.a.userData;const s=look?(k>.75?Math.sin(t*16+p.ph)*1.1:0):Math.sin(t*5+p.ph)*.5;u.ll.rotation.x=s;u.rl.rotation.x=-s;u.la.rotation.x=look&&k>.55?-2.6:-s;u.ra.rotation.x=look&&k>.55?-2.6:s;
    if(!look){p.a.position.x+=Math.sin(p.dir)*.01;p.a.position.z+=Math.cos(p.dir)*.01}else if(k>.75){p.a.position.z+=.05}});
   const shake=k>.7?(k-.7)*.6:0;
   cam.fov=60;cam.updateProjectionMatrix();cam.position.set(Math.sin(t*31)*shake,4+k*2,14-k*4);cam.lookAt(0,6+k*16,-40)};
 }

 // ---------- 2D overlays ----------
 const F=(w,s,f)=>`${w} ${s}px ${f}`;
 const TITLE='"Fredoka", "Lilita One", system-ui, sans-serif',MONO='"Space Mono", ui-monospace, Menlo, monospace';
 function rr(x,y,w,h,r){g.beginPath();g.moveTo(x+r,y);g.arcTo(x+w,y,x+w,y+h,r);g.arcTo(x+w,y+h,x,y+h,r);g.arcTo(x,y+h,x,y,r);g.arcTo(x,y,x+w,y,r);g.closePath()}
 function wrap(text,max){const w=text.split(/\s+/),lines=[];let l='';w.forEach(x=>{const t=l?l+' '+x:x;if(g.measureText(t).width>max&&l){lines.push(l);l=x}else l=t});if(l)lines.push(l);return lines}
 const fmt=(v,d)=>{const a=Math.abs(v);return (v<0?'-':'')+(a>=1e6?a.toExponential(2):a.toLocaleString('en-US',{minimumFractionDigits:d,maximumFractionDigits:d}))};
 function overlay(t){const u=W/720;
  // hook card
  g.font=F(700,38*u,TITLE);const lines=wrap(S0.title,560*u).slice(0,3);
  const ch=(64+lines.length*46)*u;g.fillStyle='rgba(18,20,32,.82)';rr(60*u,70*u,600*u,ch,22*u);g.fill();
  g.fillStyle='#ffcf3a';g.font=F(700,20*u,MONO);g.fillText('\u25A0 SIM #'+String(S0.sim).padStart(3,'0'),88*u,108*u);
  g.fillStyle='#fff';g.font=F(700,38*u,TITLE);lines.forEach((l,i)=>g.fillText(l,88*u,(154+i*46)*u));
  // counter
  const v=value(t),c=S0.counter,y0=70*u+ch+18*u;
  g.fillStyle='rgba(18,20,32,.82)';rr(60*u,y0,360*u,c.alt?122*u:100*u,18*u);g.fill();
  g.fillStyle='#cfd6ff';g.font=F(700,16*u,MONO);g.fillText(c.label,84*u,y0+30*u);
  g.fillStyle='#ffcf3a';g.font=F(700,46*u,MONO);g.fillText(fmt(v,c.decimals)+' '+c.unit,84*u,y0+80*u);
  if(c.alt){g.fillStyle='#cfd6ff';g.font=F(700,18*u,MONO);g.fillText(fmt(v*c.alt.factor,c.decimals)+' '+c.alt.unit,84*u,y0+108*u)}
  // beat caption
  let cur=null;S0.beats.forEach(b=>{if(t>=b.at)cur=b});
  if(cur&&t<S0.seconds-1.6){const age=t-cur.at,a=clamp(age*4,0,1);g.globalAlpha=a;g.font=F(700,40*u,TITLE);g.textAlign='center';
   const bl=wrap(cur.text,600*u);bl.forEach((l,i)=>{const y=H-300*u+i*50*u;g.lineWidth=9*u;g.strokeStyle='rgba(10,12,24,.9)';g.strokeText(l,W/2,y);g.fillStyle='#fff';g.fillText(l,W/2,y)});
   g.textAlign='left';g.globalAlpha=1}
  // end card
  const e=t-(S0.seconds-1.6);if(e>0){g.globalAlpha=clamp(e*3,0,1);g.fillStyle='rgba(18,20,32,.85)';rr(110*u,H/2-70*u,500*u,140*u,26*u);g.fill();
   g.fillStyle='#ffcf3a';g.font=F(700,44*u,TITLE);g.textAlign='center';g.fillText(S0.end,W/2,H/2+14*u);g.textAlign='left';g.globalAlpha=1}}

 function render(t){t=clamp(t,0,S0.seconds);update(t);R.render(scene,cam);g.drawImage(gl,0,0);overlay(t)}
 return {canvas:out,duration:S0.seconds,spec:S0,render,dispose(){R.dispose()}}}
window.SimEngine={create,norm};
})();
