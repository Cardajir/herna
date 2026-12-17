// @ts-nocheck
import { haptic, settings } from '../feel'
/* Classic 2D/canvas game engine: glossy ad-style visuals. Ported from the single-file version. */
const DEFS=`<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs>
<linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".6"/><stop offset=".42" stop-color="#fff" stop-opacity=".08"/><stop offset="1" stop-color="#000" stop-opacity=".22"/></linearGradient>
<linearGradient id="glh" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fff" stop-opacity=".45"/><stop offset=".35" stop-color="#fff" stop-opacity=".05"/><stop offset="1" stop-color="#000" stop-opacity=".2"/></linearGradient>
<linearGradient id="bK" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4a6cff"/><stop offset="1" stop-color="#1b237a"/></linearGradient>
<linearGradient id="bV" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#22c1c3"/><stop offset="1" stop-color="#0a3d4e"/></linearGradient>
<linearGradient id="bA" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#626d86"/><stop offset="1" stop-color="#2b303e"/></linearGradient>
<linearGradient id="bB" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6ec6ff"/><stop offset="1" stop-color="#c9edff"/></linearGradient>
<linearGradient id="b2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffb347"/><stop offset="1" stop-color="#ff5e3a"/></linearGradient>
<linearGradient id="bH" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7fd858"/><stop offset="1" stop-color="#2f8a3c"/></linearGradient>
<linearGradient id="bX" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff6fb1"/><stop offset="1" stop-color="#8e1f6b"/></linearGradient>
<linearGradient id="bM" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e2483d"/><stop offset="1" stop-color="#7a1424"/></linearGradient>
<linearGradient id="ivory" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fffdf4"/><stop offset="1" stop-color="#efe4c4"/></linearGradient>
<path id="star" d="M20 2l5.6 11.4 12.6 1.8-9.1 8.9 2.1 12.5L20 30.7 8.8 36.6l2.1-12.5L1.8 15.2l12.6-1.8z"/>
</defs></svg>`;
const CSS=`/* Blocks */
.kb{width:min(100%,calc(100dvh - 330px),440px);aspect-ratio:1;display:grid;grid-template:repeat(8,1fr)/repeat(8,1fr);gap:3px;padding:7px;background:rgba(8,12,60,.55);border:3px solid rgba(255,255,255,.22);border-radius:18px;box-shadow:0 12px 30px rgba(0,0,0,.35),inset 0 0 20px rgba(0,0,0,.3);animation:pop .4s cubic-bezier(.3,1.4,.5,1)}
.kb>div{border-radius:6px;background:rgba(255,255,255,.07);box-shadow:inset 0 2px 4px rgba(0,0,0,.35)}
.kb>.pv{opacity:.45}
.kb>.hl{filter:brightness(1.35);box-shadow:0 0 0 2px #fff inset,0 0 14px rgba(255,255,255,.8);animation:glow .6s ease-in-out infinite alternate}
@keyframes glow{to{filter:brightness(1.7)}}
.kb>.drop{animation:land .38s cubic-bezier(.3,1.6,.5,1) both}
@keyframes land{0%{transform:scale(1.35);filter:brightness(1.8)}55%{transform:scale(.86)}100%{transform:scale(1)}}
.kb>.pop{animation:clr .38s cubic-bezier(.5,0,.8,.4) forwards}
@keyframes clr{0%{transform:scale(1)}35%{transform:scale(1.25) rotate(8deg);filter:brightness(2.2)}100%{transform:scale(0) rotate(-30deg);opacity:0}}
.tray{width:min(100%,440px);display:grid;grid-template-columns:repeat(3,1fr);gap:10px;height:120px}
.slot{display:grid;place-items:center;touch-action:none}
.slot.in .pc{animation:deal .5s cubic-bezier(.3,1.5,.5,1) both}
.slot:nth-child(2).in .pc{animation-delay:.08s}.slot:nth-child(3).in .pc{animation-delay:.16s}
@keyframes deal{from{transform:translateY(90px) scale(.3) rotate(25deg);opacity:0}}
.slot.lift .pc{opacity:.12;transform:scale(.8);transition:.15s}
.pc{display:grid;gap:2px;transition:transform .15s}
.pc i{border-radius:4px}
.ghost{position:fixed;left:0;top:0;pointer-events:none;z-index:20;filter:drop-shadow(0 14px 12px rgba(0,0,0,.45))}
.ghost .pc{gap:3px;animation:lift .18s cubic-bezier(.3,1.6,.5,1)}.ghost .pc i{border-radius:6px}
@keyframes lift{from{transform:scale(.5)}}
/* 2048 */
.g48{position:relative;width:min(100%,calc(100dvh - 210px),480px);aspect-ratio:1;background:rgba(110,40,10,.35);border:3px solid rgba(255,255,255,.35);border-radius:22px;box-shadow:0 12px 30px rgba(120,30,0,.35);animation:pop .4s cubic-bezier(.3,1.4,.5,1)}
.g48 .c,.g48 .tl{position:absolute;width:21.25%;height:21.25%;border-radius:16%}
.g48 .c{background:rgba(255,255,255,.2);box-shadow:inset 0 3px 6px rgba(120,40,0,.25)}
.g48 .tl{display:grid;place-items:center;font:400 var(--fs,40px)/1 "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:5px rgba(80,20,0,.55);paint-order:stroke fill;transition:left .13s cubic-bezier(.3,.8,.4,1),top .13s cubic-bezier(.3,.8,.4,1);z-index:1}
.g48 .tl.lo{color:#8a4b1c;-webkit-text-stroke:0}
.g48 .tl.n{animation:pop .22s cubic-bezier(.3,1.6,.5,1)}
.g48 .tl.m{animation:bump .26s cubic-bezier(.3,1.6,.5,1);z-index:2}
.g48 .tl.dead{z-index:0}
@keyframes bump{40%{transform:scale(1.28)}}
/* Water */
.wt{width:min(100%,520px);display:grid;justify-content:center;gap:30px 12px}
.tu{position:relative;width:min(14vw,54px);height:min(44vw,180px,calc((100dvh - 360px)/2));display:flex;flex-direction:column-reverse;padding:4px 4px 6px;border:3px solid rgba(255,255,255,.75);border-top:0;border-radius:6px 6px 28px 28px;background:linear-gradient(90deg,rgba(255,255,255,.25),rgba(255,255,255,.05) 35%,rgba(255,255,255,.03) 65%,rgba(255,255,255,.18));transition:transform .22s cubic-bezier(.3,1.6,.5,1);box-shadow:0 10px 20px rgba(0,0,0,.25)}
.wt.in .tu{animation:tubeIn .55s cubic-bezier(.3,1.5,.5,1) both;animation-delay:calc(var(--k)*60ms)}
@keyframes tubeIn{from{transform:translateY(-120vh) rotate(-20deg)}}
.tu::after{content:'';position:absolute;left:14%;top:10px;bottom:18px;width:10%;border-radius:9px;background:rgba(255,255,255,.45);pointer-events:none}
.tu::before{content:'';position:absolute;left:-7px;right:-7px;top:-6px;height:9px;border-radius:6px;background:rgba(255,255,255,.85)}
.tu i{position:relative;height:25%;flex:none;display:block;background:linear-gradient(90deg,color-mix(in srgb,var(--c),#fff 30%),var(--c) 40%,color-mix(in srgb,var(--c),#000 18%));transform-origin:bottom}
.tu i.rise{animation:rise .32s ease-out both}
@keyframes rise{from{transform:scaleY(0)}}
.tu i:first-child{border-radius:0 0 22px 22px}
.tu i:last-child::before{content:'';position:absolute;left:0;right:0;top:-5px;height:10px;border-radius:50%;background:color-mix(in srgb,var(--c),#fff 40%);animation:wave 1.4s ease-in-out infinite alternate}
@keyframes wave{to{transform:scaleX(.85) translateY(1px)}}
.tu .ck{position:absolute;top:-18px;left:10%;right:10%;height:20px;border-radius:6px;background:linear-gradient(#e0a86a,#a8683a);border:2px solid #5a3218;animation:cork .5s cubic-bezier(.3,1.8,.5,1);z-index:2}
@keyframes cork{from{transform:translateY(-60px) scale(1.4);opacity:0}}
.tu.d{animation:done .5s cubic-bezier(.3,1.6,.5,1)}
@keyframes done{40%{transform:translateY(-14px) scale(1.06)}}
.tu.s{transform:translateY(-22px);animation:hover 1s .2s ease-in-out infinite alternate}
@keyframes hover{to{transform:translateY(-28px)}}
.tu.no{animation:shake .25s}
.stream{position:absolute;width:8px;border-radius:4px;z-index:2;transform-origin:top;pointer-events:none}
.tools{display:flex;gap:12px;justify-content:center}
.tb{min-height:50px;padding:0 18px;border-radius:16px;font:400 19px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px rgba(0,0,0,.3);paint-order:stroke fill;background:linear-gradient(#ffcf4d,#ff9f1c);box-shadow:0 5px 0 #b86a00;transition:transform .08s}
.tb.b{background:linear-gradient(#6aa8ff,#2f6bff);box-shadow:0 5px 0 #1d45a8}
.tb:active{transform:translateY(4px) scale(.96);box-shadow:none}
.tb:disabled{filter:grayscale(1);opacity:.5}
/* Car Out */
.pk{position:relative;width:min(100%,calc(100dvh - 250px),470px);aspect-ratio:1;border-radius:14px;background:#3a3f50;background-image:linear-gradient(rgba(255,255,255,.16) 2px,transparent 2px),linear-gradient(90deg,rgba(255,255,255,.16) 2px,transparent 2px),radial-gradient(rgba(255,255,255,.04) 1px,transparent 1px);background-size:var(--g) var(--g),var(--g) var(--g),6px 6px;box-shadow:0 0 0 5px #ffcc33,0 0 0 10px #1d1f29,0 18px 30px rgba(0,0,0,.45)}
.car{position:absolute;padding:3px}
.pk.in .car{animation:carIn .5s cubic-bezier(.3,1.6,.5,1) both;animation-delay:calc(var(--k)*45ms)}
@keyframes carIn{from{transform:scale(0) rotate(-30deg)}}
.car svg{width:100%;height:100%;display:block;overflow:visible;filter:drop-shadow(0 4px 3px rgba(0,0,0,.45))}
.lv{margin:0;font:400 20px "Lilita One",sans-serif;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
/* Mahjong */
.mj{position:relative;flex:none;isolation:isolate}
.mt{position:absolute;border-radius:16%;background:linear-gradient(#fffdf4,#efe4c4);border:1px solid #cdbf95;box-shadow:var(--d) var(--d) 0 #1f9a78,var(--d) var(--d) 0 1px #0d4a3a,0 calc(var(--d)*2) 8px rgba(0,0,0,.35);transition:filter .2s,transform .15s}
.mt svg{position:absolute;inset:6%;width:88%;height:88%}
.mt.b{filter:brightness(.68) saturate(.7)}
.mt.sel{background:linear-gradient(#fff7b8,#ffd23f);transform:translateY(-5px)}
.mt.no{animation:shake .25s}
.mj.in .mt{animation:tileIn .45s cubic-bezier(.3,1.5,.5,1) both;animation-delay:calc(var(--k)*9ms)}
@keyframes tileIn{from{transform:translateY(-60px) scale(.3);opacity:0}}
.mtray{display:flex;gap:8px;padding:10px 12px;border-radius:20px;background:linear-gradient(#a0602e,#5a2e12);border:3px solid #2a1405;box-shadow:inset 0 3px 0 rgba(255,255,255,.25),0 6px 0 #2a1405,0 12px 22px rgba(0,0,0,.35);transition:box-shadow .3s;animation:pop .4s cubic-bezier(.3,1.4,.5,1)}
.mtray.warn{box-shadow:inset 0 3px 0 rgba(255,255,255,.25),0 6px 0 #2a1405,0 0 0 4px #ff3b5c,0 0 22px #ff3b5c;animation:alarm .7s ease-in-out infinite alternate}
@keyframes alarm{to{box-shadow:inset 0 3px 0 rgba(255,255,255,.25),0 6px 0 #2a1405,0 0 0 4px #ff8a9a,0 0 34px #ff3b5c}}
.ts{position:relative;border-radius:12px;background:rgba(0,0,0,.35);box-shadow:inset 0 3px 7px rgba(0,0,0,.55)}
.ts .mt{left:4%;top:4%;width:86%;height:86%}
.ts .mt.pop{animation:mpop .32s ease-in forwards}
@keyframes mpop{40%{transform:scale(1.3) rotate(6deg);filter:brightness(1.4)}to{transform:scale(0);opacity:0}}
/* Canvas games */
.cvf{position:absolute;inset:0;width:100%;height:100%;display:block}
.sq{flex:1;width:100%;display:grid;place-items:center;min-height:0}
.sq canvas{border-radius:18px;display:block;box-shadow:0 0 0 4px rgba(255,255,255,.5),0 14px 30px rgba(0,0,0,.35);animation:pop .4s cubic-bezier(.3,1.4,.5,1)}
.pad{display:grid;grid-template:repeat(2,58px)/repeat(3,66px);gap:8px}
.pad button{border-radius:18px;background:linear-gradient(#fff,#dfe5ff);color:#1a1440;box-shadow:0 5px 0 #8f98c8;display:grid;place-items:center;transition:transform .06s}
.pad button:active{transform:translateY(4px) scale(.95);box-shadow:none}
.pad svg{width:28px;height:28px}
.hint{position:absolute;left:50%;top:42%;transform:translate(-50%,-50%);font:400 24px "Lilita One",sans-serif;-webkit-text-stroke:5px #1a1440;paint-order:stroke fill;pointer-events:none;white-space:nowrap;animation:bob 1.2s ease-in-out infinite}
@keyframes bob{50%{transform:translate(-50%,-62%) scale(1.06)}}
/* Memory */
.px{width:min(100%,calc(100dvh - 210px),460px);aspect-ratio:1;display:grid;grid-template:repeat(4,1fr)/repeat(4,1fr);gap:10px}
.cd{perspective:700px;animation:dealC .5s cubic-bezier(.3,1.4,.5,1) both;animation-delay:calc(var(--k)*45ms)}
@keyframes dealC{from{transform:translate(var(--dx),var(--dy)) scale(.4) rotate(-40deg);opacity:0}}
.cd .in{position:relative;width:100%;height:100%;transition:transform .4s cubic-bezier(.3,1.4,.5,1);transform-style:preserve-3d}
.cd.o .in{transform:rotateY(180deg)}
.cd .fa{position:absolute;inset:0;border-radius:16px;backface-visibility:hidden;-webkit-backface-visibility:hidden;display:grid;place-items:center;border:3px solid #fff;box-shadow:0 5px 0 rgba(0,0,0,.3)}
.cd .bk{background:radial-gradient(circle at 50% 50%,rgba(255,255,255,.25) 0 22%,transparent 23%),repeating-linear-gradient(45deg,rgba(255,255,255,.12) 0 6px,transparent 6px 12px),linear-gradient(#7d5cff,#4527c9)}
.cd .bk svg{width:34%;height:34%}
.cd .fr{background:linear-gradient(#fff,#ece9ff);transform:rotateY(180deg)}
.cd .fr svg{width:66%;height:66%;filter:drop-shadow(0 3px 0 rgba(0,0,0,.2))}
.cd.ok .fr{box-shadow:0 0 0 4px #ffd23f,0 0 18px #ffd23f}
.cd.ok{animation:jump .5s cubic-bezier(.3,1.6,.5,1)}
@keyframes jump{40%{transform:translateY(-16px) scale(1.08)}}
.cd.bad{animation:shake .3s}
.gl{--c:#ff4b3e;position:relative;background:linear-gradient(160deg,color-mix(in srgb,var(--c),#fff 38%) 0%,var(--c) 48%,color-mix(in srgb,var(--c),#000 16%) 100%);box-shadow:inset 0 -4px 0 color-mix(in srgb,var(--c),#000 32%),inset 0 3px 0 rgba(255,255,255,.55)}
.gl::after{content:'';position:absolute;left:14%;top:13%;width:28%;height:20%;border-radius:50%;background:rgba(255,255,255,.65);pointer-events:none}
.ft{position:fixed;z-index:31;pointer-events:none;font:400 28px/1 "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill;white-space:nowrap}
@keyframes pop{from{transform:scale(.5);opacity:0}}
@keyframes shake{25%{transform:translateX(-6px)}75%{transform:translateX(6px)}}
.mt{background:linear-gradient(160deg,#fffef9 0%,#fbf3dc 55%,#eadcb4 100%);border:0;border-radius:18%;box-shadow:inset 0 2px 0 #fff,inset 0 -2px 0 rgba(160,130,70,.35),1px 1px 0 #e6d6a8,2px 2px 0 #d7c48e,var(--d) var(--d) 0 #22b388,calc(var(--d) + 1px) calc(var(--d) + 2px) 0 #128a66,calc(var(--d) + 2px) calc(var(--d) + 4px) 0 #0b5c44,calc(var(--d) + 3px) calc(var(--d) * 2 + 6px) 10px rgba(0,0,0,.4)}
.mt::before{content:'';position:absolute;left:8%;top:5%;width:52%;height:22%;border-radius:50%;background:linear-gradient(rgba(255,255,255,.95),rgba(255,255,255,0));pointer-events:none;z-index:1}
.mt svg{filter:drop-shadow(0 1px 0 rgba(255,255,255,.9))}
.mj .mt.b{filter:brightness(.6) saturate(.55)}
.mj .mt:not(.b):active{transform:translateY(-3px) scale(1.04)}
.mt.sel{background:linear-gradient(160deg,#fffbe0,#ffe36b 60%,#ffc21a)}
.mtray{background:linear-gradient(#e0483d,#8e1b22);border:3px solid #ffd23f;box-shadow:inset 0 3px 0 rgba(255,255,255,.35),inset 0 -4px 0 rgba(0,0,0,.25),0 6px 0 #5a0f14,0 14px 24px rgba(0,0,0,.4)}
.mtray .ts{background:rgba(70,0,12,.5);box-shadow:inset 0 4px 8px rgba(0,0,0,.6),0 1px 0 rgba(255,255,255,.25)}
.ts .mt{animation:tslot .35s cubic-bezier(.3,1.7,.5,1)}
@keyframes tslot{0%{transform:scale(1.25) translateY(-6px)}60%{transform:scale(.92)}100%{transform:none}}

.cl{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;padding:10px 14px max(16px,env(safe-area-inset-bottom));touch-action:none;overflow:hidden}
`;
let ready=false;
export function ensureClassic(){if(ready)return;ready=true;const s=document.createElement('style');s.textContent=CSS;document.head.append(s);const d=document.createElement('div');d.innerHTML=DEFS;document.body.prepend(d.firstElementChild)}
const $=s=>document.querySelector(s);
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const store={get(k,d){try{const v=localStorage.getItem('herna:'+k);return v==null?d:JSON.parse(v)}catch(e){return d}},set(k,v){try{localStorage.setItem('herna:'+k,JSON.stringify(v))}catch(e){}}};
[['kostky','blocks'],['voda','water'],['auta','parking'],['brany','crowd'],['had','snake'],['ptacek','birdie'],['pexeso','memory']].forEach(([o,n])=>['best:','lvl:'].forEach(p=>{const v=store.get(p+o,null);if(v!=null&&store.get(p+n,null)==null)store.set(p+n,v)}));
const shuffle=a=>{for(let i=a.length-1;i>0;i--){const j=Math.random()*(i+1)|0;[a[i],a[j]]=[a[j],a[i]]}return a};
function swipe(el,cb){let sx=null,sy=0;el.addEventListener('pointerdown',e=>{sx=e.clientX;sy=e.clientY});el.addEventListener('pointerup',e=>{if(sx==null)return;const dx=e.clientX-sx,dy=e.clientY-sy;sx=null;if(Math.max(Math.abs(dx),Math.abs(dy))<22)return;cb(Math.abs(dx)>Math.abs(dy)?(dx>0?'R':'L'):(dy>0?'D':'U'))})}
const KEY={ArrowUp:'U',ArrowDown:'D',ArrowLeft:'L',ArrowRight:'R',w:'U',s:'D',a:'L',d:'R'};
const PAL=['#ff3b5c','#2f7bff','#ffc21a','#1fd08f','#ff7a1a','#a259ff','#ff5fc8','#19c6e6'];
const RM=matchMedia('(prefers-reduced-motion:reduce)').matches;
const rr=(cx,x,y,w,h,r)=>{cx.beginPath();cx.roundRect?cx.roundRect(x,y,w,h,r):cx.rect(x,y,w,h)};
function label(cx,x,y,txt,size,fill='#fff',stroke='#1a1440'){cx.font=`${size}px "Lilita One",sans-serif`;cx.textAlign='center';cx.textBaseline='middle';cx.lineJoin='round';cx.lineWidth=Math.max(4,size*.2);cx.strokeStyle=stroke;cx.strokeText(txt,x,y);cx.fillStyle=fill;cx.fillText(txt,x,y)}
const shake=(el,a=9,ms=320)=>{haptic(a>=9?18:10);if(settings.motion&&el)el.animate([{transform:'none'},{transform:`translate(${-a}px,${a*.5}px) rotate(-.6deg)`},{transform:`translate(${a}px,${-a*.4}px) rotate(.6deg)`},{transform:`translate(${-a*.5}px,${a*.3}px)`},{transform:`translate(${a*.3}px,0)`},{transform:'none'}],{duration:ms})};

/* ---------- effects ---------- */
const fxc=document.createElement('canvas');fxc.style.cssText='position:fixed;inset:0;width:100%;height:100%;pointer-events:none;z-index:30';document.body.append(fxc);
const fx=fxc.getContext('2d');let parts=[],fxOn=false;
function fxLoop(){const W=innerWidth,H=innerHeight,dpr=devicePixelRatio||1;if(fxc.width!==W*dpr||fxc.height!==H*dpr){fxc.width=W*dpr;fxc.height=H*dpr}fx.setTransform(dpr,0,0,dpr,0,0);fx.clearRect(0,0,W,H);
  parts=parts.filter(q=>q.l>0&&q.y<H+40);for(const q of parts){q.vy+=q.g;q.vx*=q.fr||.985;q.vy*=q.fr||1;q.x+=q.vx;q.y+=q.vy;q.r+=q.vr;q.s*=q.gr||1;q.l--;fx.save();fx.globalAlpha=Math.min(1,q.l/20)*(q.al||1);fx.translate(q.x,q.y);fx.rotate(q.r);fx.fillStyle=q.c;
    if(q.star){fx.beginPath();for(let k=0;k<10;k++){const a=k*Math.PI/5,rad=k%2?q.s*.4:q.s;fx.lineTo(Math.cos(a)*rad,Math.sin(a)*rad)}fx.fill()}else if(q.round){fx.beginPath();fx.arc(0,0,q.s,0,7);fx.fill()}else fx.fillRect(-q.s/2,-q.s/3,q.s,q.s*(q.conf?.55:1));fx.restore()}
  if(parts.length)requestAnimationFrame(fxLoop);else{fxOn=false;fx.clearRect(0,0,W,H)}}
const fxGo=()=>{if(!fxOn&&!RM){fxOn=true;requestAnimationFrame(fxLoop)}};
function burst(x,y,c,n=8,star){haptic(n>=12?14:7);for(let i=0;i<n;i++){const a=Math.random()*6.28,v=2+Math.random()*5;parts.push({x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-2,g:.25,r:0,vr:(Math.random()-.5)*.4,s:star?7+Math.random()*5:5+Math.random()*6,c,l:45,star})}fxGo()}
function puff(x,y,n=5,c='rgba(235,240,255,.85)'){for(let i=0;i<n;i++)parts.push({x:x+(Math.random()-.5)*10,y:y+(Math.random()-.5)*10,vx:(Math.random()-.5)*2,vy:-Math.random()*1.5,g:-.02,fr:.95,r:0,vr:0,s:5+Math.random()*5,gr:1.04,c,l:32,round:1,al:.8});fxGo()}
function ring(x,y,c){for(let i=0;i<18;i++){const a=i/18*6.28;parts.push({x,y,vx:Math.cos(a)*7,vy:Math.sin(a)*7,g:0,fr:.9,r:a,vr:0,s:6,c,l:24,star:1})}fxGo()}
function confetti(){haptic([30,40,50]);const W=innerWidth;for(let i=0;i<170;i++)parts.push({x:W/2+(Math.random()-.5)*W*.3,y:innerHeight*.5,vx:(Math.random()-.5)*18,vy:-9-Math.random()*11,g:.32,r:Math.random()*6,vr:(Math.random()-.5)*.5,s:8+Math.random()*7,c:PAL[i%PAL.length],l:160,conf:1,star:i%7===0});fxGo()}
function floatText(x,y,t,c='#fff',size=28){const e=document.createElement('div');e.className='ft';e.textContent=t;e.style.cssText+=`;left:${x}px;top:${y}px;color:${c};font-size:${size}px`;document.body.append(e);
  const an=e.animate([{opacity:0,transform:'translate(-50%,-30%) scale(.4) rotate(-8deg)'},{opacity:1,transform:'translate(-50%,-60%) scale(1.25) rotate(3deg)',offset:.16},{opacity:1,transform:'translate(-50%,-80%) scale(1) rotate(0)',offset:.3},{opacity:1,transform:'translate(-50%,-100%) scale(1)',offset:.6},{opacity:0,transform:'translate(-50%,-170%) scale(.9)'}],{duration:1100,easing:'ease-out'});an.onfinish=()=>e.remove()}
let scTok=0;function countTo(el,to,ms=380){const from=+el.textContent||0,tok=++scTok;if(RM||to<=from||to-from<2){el.textContent=to;return}const t0=performance.now();const f=t=>{if(tok!==scTok)return;const k=Math.min(1,(t-t0)/ms);el.textContent=Math.round(from+(to-from)*(1-(1-k)**3));if(k<1)requestAnimationFrame(f)};requestAnimationFrame(f)}

/* ---------- Block Puzzle ---------- */
const SH=[[[0,0]],[[0,0],[0,1]],[[0,0],[1,0]],[[0,0],[0,1],[0,2]],[[0,0],[1,0],[2,0]],[[0,0],[0,1],[0,2],[0,3]],[[0,0],[1,0],[2,0],[3,0]],[[0,0],[0,1],[0,2],[0,3],[0,4]],[[0,0],[1,0],[2,0],[3,0],[4,0]],[[0,0],[0,1],[1,0],[1,1]],[[0,0],[0,1],[0,2],[1,0],[1,1],[1,2],[2,0],[2,1],[2,2]],[[0,0],[1,0],[1,1]],[[0,1],[1,0],[1,1]],[[0,0],[0,1],[1,0]],[[0,0],[0,1],[1,1]],[[0,0],[1,0],[2,0],[2,1]],[[0,1],[1,1],[2,1],[2,0]],[[0,0],[0,1],[0,2],[1,0]],[[0,0],[0,1],[0,2],[1,2]],[[0,0],[0,1],[0,2],[1,1]],[[0,1],[1,0],[1,1],[1,2]],[[0,1],[0,2],[1,0],[1,1]],[[0,0],[0,1],[1,1],[1,2]],[[0,0],[1,0],[2,0],[2,1],[2,2]],[[0,2],[1,2],[2,2],[2,1],[2,0]]];
const pieceHTML=(p,cs)=>{const w=Math.max(...p.s.map(c=>c[1]))+1,h=Math.max(...p.s.map(c=>c[0]))+1;return `<div class="pc" style="grid-template-columns:repeat(${w},${cs}px);grid-template-rows:repeat(${h},${cs}px)">${p.s.map(([r,c])=>`<i class="gl" style="grid-area:${r+1}/${c+1};--c:${p.c}"></i>`).join('')}</div>`};
function gBlocks(st,api){
  st.innerHTML='<div class="kb"></div><div class="tray"><div class="slot" data-i="0"></div><div class="slot" data-i="1"></div><div class="slot" data-i="2"></div></div>';
  const kb=st.querySelector('.kb'),trayEl=st.querySelector('.tray'),slots=[...trayEl.children];
  kb.innerHTML='<div></div>'.repeat(64);const cells=[...kb.children];
  let g=Array(64).fill(null),hand=[],score=0,busy=false,drag=null,over=false,streak=0,fresh=true;
  const fits=(p,r,c)=>p.s.every(([dr,dc])=>{const rr=r+dr,cc=c+dc;return rr>=0&&rr<8&&cc>=0&&cc<8&&!g[rr*8+cc]});
  const anyFit=p=>{for(let r=0;r<8;r++)for(let c=0;c<8;c++)if(fits(p,r,c))return true;return false};
  const lines=gg=>{const s=new Set();let n=0;for(let k=0;k<8;k++){if([0,1,2,3,4,5,6,7].every(j=>gg[k*8+j])){n++;for(let j=0;j<8;j++)s.add(k*8+j)}if([0,1,2,3,4,5,6,7].every(j=>gg[j*8+k])){n++;for(let j=0;j<8;j++)s.add(j*8+k)}}return[n,s]};
  const draw=()=>cells.forEach((el,i)=>{el.className=g[i]?'gl':'';el.style.setProperty('--c',g[i]||'');el.style.animationDelay=''});
  const drawHand=()=>slots.forEach((s,i)=>{const p=hand[i];s.classList.remove('lift');if(!p){s.innerHTML='';return}const cs=Math.min(22,(s.clientWidth-10)/5);s.innerHTML=pieceHTML(p,cs);s.style.opacity=anyFit(p)?1:.3;if(fresh){s.classList.remove('in');void s.offsetWidth;s.classList.add('in')}});
  const deal=()=>{hand=[0,1,2].map(()=>({s:SH[Math.random()*SH.length|0],c:PAL[Math.random()*PAL.length|0]}));fresh=true};
  const check=()=>{const left=hand.filter(Boolean);if(left.length&&!left.some(anyFit)){over=true;setTimeout(()=>{cells.forEach((c,i)=>{if(g[i])c.animate([{filter:'none'},{filter:'grayscale(1) brightness(.6)'}],{duration:400,delay:(i%8+(i>>3))*30,fill:'forwards'})});setTimeout(()=>api.over(score,'No more room for any piece.'),900)},300)}};
  function place(i,r,c){const p=hand[i];const placed=p.s.map(([dr,dc])=>(r+dr)*8+c+dc);placed.forEach(k=>g[k]=p.c);hand[i]=null;
    const[n,clr]=lines(g);streak=n?streak+1:0;const pts=p.s.length+n*n*10*Math.max(1,streak);score+=pts;
    draw();placed.forEach((k,j)=>{cells[k].classList.add('drop');cells[k].style.animationDelay=j*22+'ms'});
    fresh=false;if(!hand.some(Boolean))deal();
    {const q=cells[r*8+c].getBoundingClientRect();floatText(q.left+q.width,q.top,'+'+pts,'#fff',n?32:24)}
    if(n){const kr=kb.getBoundingClientRect(),cr=r+.5,cc=c+.5;let mx=0;busy=true;
      setTimeout(()=>{clr.forEach(k=>{const dd=Math.hypot((k>>3)-cr,(k%8)-cc),dl=dd*28;mx=Math.max(mx,dl);cells[k].classList.remove('drop');cells[k].classList.add('pop');cells[k].style.animationDelay=dl+'ms';setTimeout(()=>{const q=cells[k].getBoundingClientRect();burst(q.left+q.width/2,q.top+q.height/2,g[k]||'#fff',4)},dl+120)});
        if(n>=2)shake(kb,6+n*3);
        if(n>=2||streak>=2)floatText(kr.left+kr.width/2,kr.top+kr.height*.45,n>=4?'UNSTOPPABLE!':n===3?'AMAZING!':n===2?'GREAT!':'COMBO ×'+streak,PAL[(n+streak)%PAL.length],46);
        setTimeout(()=>{clr.forEach(k=>g[k]=null);draw();busy=false;drawHand();check()},mx+400)},180)}
    else{drawHand();check()}
    api.score(score)}
  function preview(d){draw();if(!fits(d.p,d.r,d.c))return;const t=g.slice();d.p.s.forEach(([dr,dc])=>{const k=(d.r+dr)*8+d.c+dc;t[k]=d.p.c;cells[k].className='gl pv';cells[k].style.setProperty('--c',d.p.c)});
    const[n,s]=lines(t);if(n)s.forEach(k=>{cells[k].classList.add('hl');cells[k].classList.remove('pv');if(!g[k]){cells[k].classList.add('gl');cells[k].style.setProperty('--c',d.p.c)}})}
  function mv(e){if(!drag)return;const d=drag,gx=e.clientX-d.pw/2,gy=e.clientY-d.ph-d.cs*1.4;d.gx=gx;d.gy=gy;d.el.style.transform=`translate(${gx}px,${gy}px)`;
    const r=Math.round((gy-d.rect.top-7)/d.cs),c=Math.round((gx-d.rect.left-7)/d.cs);if(r!==d.r||c!==d.c){d.r=r;d.c=c;preview(d)}}
  trayEl.addEventListener('pointerdown',e=>{const s=e.target.closest('.slot');if(!s||busy||over)return;const i=+s.dataset.i,p=hand[i];if(!p)return;
    const rect=kb.getBoundingClientRect(),cs=(rect.width-14+3)/8,w=Math.max(...p.s.map(c=>c[1]))+1,h=Math.max(...p.s.map(c=>c[0]))+1;
    const el=document.createElement('div');el.className='ghost';el.innerHTML=pieceHTML(p,cs-3);document.body.append(el);
    drag={i,p,el,rect,cs,pw:w*cs,ph:h*cs,r:-9,c:-9,slot:s};s.classList.add('lift');try{s.setPointerCapture(e.pointerId)}catch(_){}mv(e)});
  trayEl.addEventListener('pointermove',mv);
  const end=()=>{if(!drag)return;const d=drag;drag=null;draw();
    if(fits(d.p,d.r,d.c)){d.el.remove();slots[d.i].classList.remove('lift');place(d.i,d.r,d.c)}
    else{const sr=d.slot.getBoundingClientRect(),tx=sr.left+sr.width/2-d.pw*.35,ty=sr.top+sr.height/2-d.ph*.35;const a=d.el.animate([{transform:`translate(${d.gx}px,${d.gy}px)`},{transform:`translate(${tx}px,${ty}px) scale(.7)`}],{duration:220,easing:'cubic-bezier(.3,1.3,.5,1)'});a.onfinish=()=>{d.el.remove();slots[d.i].classList.remove('lift')}}};
  trayEl.addEventListener('pointerup',end);trayEl.addEventListener('pointercancel',end);
  deal();draw();requestAnimationFrame(drawHand);api.score(0);
  return{stop(){if(drag)drag.el.remove()}};
}

/* ---------- Water Sort ---------- */
const WC=['#ff3b5c','#2f7bff','#ffc21a','#1fd08f','#ff5fc8','#a259ff','#ff7a1a','#8a5a3a','#19c6e6','#b5e61d'];
function gWater(st,api){
  let lvl=store.get('lvl:water',1);
  st.innerHTML='<div class="wt"></div><div class="tools"><button class="tb b" data-a="u">↶ Undo</button><button class="tb" data-a="t">+ Tube</button></div>';
  const el=st.querySelector('.wt'),addB=st.querySelector('[data-a=t]');let tubes,sel=null,hist=[],busy=false;
  const full=t=>t.length===4&&t.every(c=>c===t[0]);
  const won=()=>tubes.every(t=>!t.length||full(t));
  function gen(){const k=Math.min(3+Math.ceil(lvl/2),10),u=shuffle([...Array(k)].flatMap((_,i)=>[i,i,i,i]));tubes=[];for(let i=0;i<k;i++)tubes.push(u.slice(i*4,i*4+4));tubes.push([],[]);if(won())return gen();hist=[];sel=null;busy=false;addB.disabled=false;api.score(lvl);draw();el.classList.add('in');setTimeout(()=>el.classList.remove('in'),1200)}
  const draw=rise=>{el.style.gridTemplateColumns=`repeat(${tubes.length<=6?tubes.length:Math.ceil(tubes.length/2)},auto)`;el.innerHTML=tubes.map((t,i)=>{const R=rise&&rise.t===i;return `<button class="tu${sel===i?' s':''}${R&&full(t)?' d':''}" style="--k:${i}" data-i="${i}" aria-label="Tube ${i+1}">${t.map((c,k)=>{const nw=R&&k>=t.length-rise.n;return `<i class="${nw?'rise':''}" style="--c:${WC[c]};${nw?`animation-delay:${(k-(t.length-rise.n))*110}ms`:''}"></i>`}).join('')}${full(t)?'<b class="ck"></b>':''}</button>`}).join('')};
  function pour(a,b){const A=tubes[a],B=tubes[b];if(!A.length||B.length>=4)return 0;const c=A[A.length-1];if(B.length&&B[B.length-1]!==c)return 0;
    hist.push(JSON.stringify(tubes));let n=0;while(A.length&&A[A.length-1]===c&&B.length<4){B.push(A.pop());n++}return n}
  el.addEventListener('click',e=>{const b=e.target.closest('.tu');if(!b||busy)return;const i=+b.dataset.i;
    if(sel==null){if(tubes[i].length&&!full(tubes[i]))sel=i}else if(sel===i)sel=null;
    else{const a=sel,col=WC[tubes[a][tubes[a].length-1]],n=pour(a,i);if(n){sel=null;busy=true;const S=el.children[a],D=el.children[i],sr=S.getBoundingClientRect(),dr=D.getBoundingClientRect(),str=st.getBoundingClientRect(),dx=dr.left-sr.left,dir=dx>=0?1:-1,dy=dr.top-sr.top;S.style.zIndex=3;
        const to=`translate(${dx-dir*sr.width*.95}px,${dy-sr.height*.55}px)`;
        S.animate([{transform:'translateY(-22px)'},{transform:`${to} rotate(${dir*62}deg)`,offset:.35},{transform:`${to} rotate(${dir*80}deg)`,offset:.75},{transform:'translateY(0)'}],{duration:900,easing:'ease-in-out'});
        const sm=document.createElement('div');sm.className='stream';sm.style.background=`linear-gradient(90deg,${col},#fff 40%,${col})`;const top=dr.top-str.top-sr.height*.55+sr.height*.12;sm.style.left=(dr.left-str.left+dr.width/2-4)+'px';sm.style.top=top+'px';sm.style.height=(dr.top-str.top-top+dr.height*.6)+'px';st.append(sm);
        sm.animate([{transform:'scaleY(0)',opacity:1},{transform:'scaleY(1)',opacity:1,offset:.25},{transform:'scaleY(1)',opacity:1,offset:.8},{transform:'scaleY(1) translateY(30%)',opacity:0}],{duration:520,delay:300,fill:'both'}).onfinish=()=>sm.remove();
        setTimeout(()=>{draw({t:i,n});const T=tubes[i];if(full(T)){setTimeout(()=>{const q=el.children[i].getBoundingClientRect();burst(q.left+q.width/2,q.top,WC[T[0]],16,1);ring(q.left+q.width/2,q.top+q.height/2,WC[T[0]])},n*110+200)}},380);
        setTimeout(()=>{busy=false;if(won()){busy=true;setTimeout(()=>{lvl++;store.set('lvl:water',lvl);api.level(lvl-1,'Every colour sorted.',gen)},300)}},920);return}
      else{const x=el.children[i];x.classList.add('no');setTimeout(()=>x.classList.remove('no'),260);sel=tubes[i].length&&!full(tubes[i])?i:null}}
    draw()});
  st.querySelector('.tools').addEventListener('click',e=>{const a=e.target.closest('button')?.dataset.a;if(busy)return;
    if(a==='u'&&hist.length){tubes=JSON.parse(hist.pop());sel=null;draw()}
    if(a==='t'&&!addB.disabled){tubes.push([]);addB.disabled=true;draw();el.lastChild.animate([{transform:'translateY(-100vh)'},{transform:'none'}],{duration:500,easing:'cubic-bezier(.3,1.5,.5,1)'})}});
  gen();return{};
}

/* ---------- Car Out ---------- */
const DV={U:[-1,0],D:[1,0],L:[0,-1],R:[0,1]};
const carSVG=k=>`<g fill="#1a1440"><rect x="-1" y="12" width="7" height="15" rx="3"/><rect x="34" y="12" width="7" height="15" rx="3"/><rect x="-1" y="53" width="7" height="15" rx="3"/><rect x="34" y="53" width="7" height="15" rx="3"/></g><rect x="3" y="2" width="34" height="76" rx="12" fill="${k}" stroke="#1a1440" stroke-width="3"/><rect x="3" y="2" width="34" height="76" rx="12" fill="url(#glh)"/><path d="M9 22q11-7 22 0l-2 10H11z" fill="#bfe9ff" stroke="#1a1440" stroke-width="2.5" stroke-linejoin="round"/><path d="M12 24l5-2" stroke="#fff" stroke-width="2" stroke-linecap="round"/><rect x="10" y="33" width="20" height="22" rx="5" fill="${k}" stroke="rgba(0,0,0,.25)" stroke-width="2"/><rect x="10" y="33" width="20" height="22" rx="5" fill="url(#gl)"/><path d="M11 57h18l2 8q-11 5-22 0z" fill="#bfe9ff" stroke="#1a1440" stroke-width="2.5" stroke-linejoin="round"/><circle cx="10" cy="7" r="3" fill="#fff8b8" stroke="#1a1440" stroke-width="1.6"/><circle cx="30" cy="7" r="3" fill="#fff8b8" stroke="#1a1440" stroke-width="1.6"/><rect x="7" y="74" width="6" height="3" rx="1" fill="#ff3b3b"/><rect x="27" y="74" width="6" height="3" rx="1" fill="#ff3b3b"/><path d="M20 51V38m-6 5 6-6 6 6" fill="none" stroke="#1a1440" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/><path d="M20 51V38m-6 5 6-6 6 6" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>`;
function gCars(st,api){
  let lvl=store.get('lvl:parking',1);
  st.innerHTML='<div class="pk"></div><p class="lv"></p>';const pk=st.firstChild,lv=st.querySelector('.lv');
  let N,cars,occ,left,bumps,busy=false;
  const cellsOf=c=>{const h=c.d==='L'||c.d==='R';return[[c.r,c.c],h?[c.r,c.c+1]:[c.r+1,c.c]]};
  const head=c=>c.d==='R'?[c.r,c.c+1]:c.d==='D'?[c.r+1,c.c]:[c.r,c.c];
  const free=(c,o)=>{let[r,cc]=head(c);const[dr,dc]=DV[c.d];let k=0;r+=dr;cc+=dc;while(r>=0&&r<N&&cc>=0&&cc<N){if(o[r*N+cc]!=null)return{ok:false,k,hit:o[r*N+cc]};r+=dr;cc+=dc;k++}return{ok:true,k}};
  function build(){N=lvl<4?6:lvl<10?7:8;const want=Math.min(Math.floor(N*N*.36),5+lvl);
    for(let t=0;t<400;t++){const cs=[],o=Array(N*N).fill(null);
      for(let a=0;a<600&&cs.length<want;a++){const d='UDLR'[Math.random()*4|0],h=d==='L'||d==='R',c={d,r:Math.random()*(h?N:N-1)|0,c:Math.random()*(h?N-1:N)|0,id:cs.length,k:PAL[Math.random()*PAL.length|0]};
        const cl=cellsOf(c);if(cl.some(([r,cc])=>o[r*N+cc]!=null))continue;cl.forEach(([r,cc])=>o[r*N+cc]=c.id);cs.push(c)}
      const o2=o.slice(),rest=cs.slice();let prog=true;while(prog&&rest.length){prog=false;for(let i=0;i<rest.length;i++)if(free(rest[i],o2).ok){cellsOf(rest[i]).forEach(([r,cc])=>o2[r*N+cc]=null);rest.splice(i,1);prog=true;break}}
      if(!rest.length&&cs.length>=want-2){cars=cs;occ=o;return}}}
  function gen(){build();left=cars.length;bumps=0;busy=false;pk.style.setProperty('--g',100/N+'%');api.score(lvl);
    pk.innerHTML=cars.map((c,k)=>{const h=c.d==='L'||c.d==='R',tf={U:'',R:'translate(80 0) rotate(90)',D:'translate(40 80) rotate(180)',L:'translate(0 40) rotate(-90)'}[c.d];return `<button class="car" data-id="${c.id}" aria-label="Car" style="--k:${k};left:${c.c/N*100}%;top:${c.r/N*100}%;width:${(h?2:1)/N*100}%;height:${(h?1:2)/N*100}%"><svg viewBox="0 0 ${h?'80 40':'40 80'}"><g transform="${tf}">${carSVG(c.k)}</g></svg></button>`}).join('');
    pk.classList.add('in');setTimeout(()=>pk.classList.remove('in'),1400);info()}
  const info=()=>{lv.textContent=`Cars left: ${left}`+(bumps?` · crashes: ${bumps}`:'')};
  pk.addEventListener('click',e=>{const b=e.target.closest('.car');if(!b||busy)return;const c=cars[+b.dataset.id];if(c.gone||c.moving)return;
    const f=free(c,occ),[dr,dc]=DV[c.d],cell=pk.clientWidth/N;
    if(!f.ok){bumps++;info();c.moving=true;const dist=(f.k+.18)*cell,dur=Math.max(380,f.k*90+300);b.style.zIndex=3;
      b.animate([{transform:'none'},{transform:`translate(${dc*dist}px,${dr*dist}px)`,offset:.45,easing:'ease-in'},{transform:`translate(${dc*(dist-10)}px,${dr*(dist-10)}px)`,offset:.6},{transform:'none'}],{duration:dur,easing:'cubic-bezier(.5,0,.5,1)'}).onfinish=()=>{c.moving=false;b.style.zIndex=''};
      setTimeout(()=>{const hb=pk.querySelector(`.car[data-id="${f.hit}"]`);if(hb){hb.animate([{transform:'none'},{transform:`translate(${dc*6}px,${dr*6}px) rotate(${dc?3:-3}deg)`},{transform:'none'}],{duration:240});const q=hb.getBoundingClientRect();floatText(q.left+q.width/2,q.top,'BAM!','#ff3b5c',26)}shake(pk,4,200)},dur*.45);return}
    c.gone=true;cellsOf(c).forEach(([r,cc])=>occ[r*N+cc]=null);const W=pk.clientWidth*1.5,q=b.getBoundingClientRect();b.style.pointerEvents='none';b.style.zIndex=2;
    puff(q.left+q.width/2-dc*q.width*.45,q.top+q.height/2-dr*q.height*.45,7);
    b.animate([{transform:'none'},{transform:`translate(${-dc*7}px,${-dr*7}px) scale(1.04)`,offset:.12,easing:'ease-out'},{transform:`translate(${dc*W}px,${dr*W}px)`}],{duration:700,easing:'cubic-bezier(.55,0,.85,.35)',fill:'forwards'}).onfinish=()=>b.remove();
    setTimeout(()=>puff(q.left+q.width/2,q.top+q.height/2,4),120);
    left--;info();if(!left){busy=true;setTimeout(()=>{lvl++;store.set('lvl:parking',lvl);api.level(lvl-1,bumps?`Lot cleared with ${bumps} crash${bumps>1?'es':''}.`:'Lot cleared without a single crash!',gen,bumps?bumps<3?2:1:3)},700)}});
  gen();return{};
}

/* ---------- Mahjong Solitaire ---------- */
const MJ_TALL=(()=>{const P=[];for(let r=0;r<8;r++)for(let c=0;c<7;c++)if(!((r===0||r===7)&&(c===0||c===6)))P.push([0,r,c]);for(let r=0;r<5;r++)for(let c=1;c<=5;c++)P.push([1,r+1.5,c]);for(let r=3;r<=4;r++)for(let c=2;c<=4;c++)P.push([2,r,c]);P.push([3,3.5,3]);return P})();
const MJ_WIDE=MJ_TALL.map(([z,r,c])=>[z,c,r]);
const DOTP={1:[[15,20]],2:[[15,11],[15,29]],3:[[8,9],[15,20],[22,31]],4:[[9,11],[21,11],[9,29],[21,29]],5:[[9,10],[21,10],[15,20],[9,30],[21,30]],6:[[9,9],[21,9],[9,20],[21,20],[9,31],[21,31]],7:[[7,7],[15,10],[23,13],[9,24],[21,24],[9,33],[21,33]],8:[[9,6],[21,6],[9,15],[21,15],[9,25],[21,25],[9,34],[21,34]],9:[[7,8],[15,8],[23,8],[7,20],[15,20],[23,20],[7,32],[15,32],[23,32]]};
const CJK='一二三四五六七八九';
function mjFace(f){const s=Math.floor(f/9),n=f%9+1;
  if(s===0){const r=n<=2?6.5:n<=6?4.6:3.6;return DOTP[n].map(([x,y],i)=>{const c=n===1?'#e2483d':['#2f7bff','#e2483d','#1a9a5a'][i%3];return `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="#1a1440" stroke-width="1"/><circle cx="${x}" cy="${y}" r="${r*.45}" fill="#fff" opacity=".85"/>`}).join('')}
  if(s===1){if(n===1)return '<g fill="#1a9a5a" stroke="#0d4a3a" stroke-width="1"><rect x="12" y="6" width="6" height="28" rx="3"/><circle cx="15" cy="12" r="5" fill="#e2483d"/></g>';const h=n<=4?14:n<=6?11:8.5;return DOTP[n].map(([x,y],i)=>`<rect x="${x-2.3}" y="${y-h/2}" width="4.6" height="${h}" rx="2.3" fill="${i%3===2&&n>4?'#e2483d':'#1a9a5a'}" stroke="#0d4a3a" stroke-width=".9"/><rect x="${x-2.3}" y="${y-.6}" width="4.6" height="1.2" fill="#0d4a3a"/>`).join('')}
  if(s===2)return `<text x="15" y="17" font-size="15" text-anchor="middle" fill="#1a1440" font-weight="900" font-family="system-ui">${CJK[n-1]}</text><text x="15" y="35" font-size="14" text-anchor="middle" fill="#e2483d" font-weight="900" font-family="system-ui">萬</text>`;
  const k=f-27;if(k<4)return `<text x="15" y="27" font-size="20" text-anchor="middle" fill="#1a1440" font-weight="900" font-family="system-ui">${'東南西北'[k]}</text>`;
  if(k===4)return '<text x="15" y="28" font-size="22" text-anchor="middle" fill="#e2483d" font-weight="900" font-family="system-ui">中</text>';
  if(k===5)return '<text x="15" y="28" font-size="22" text-anchor="middle" fill="#1a9a5a" font-weight="900" font-family="system-ui">發</text>';
  return '<rect x="6" y="8" width="18" height="24" rx="3" fill="none" stroke="#2f7bff" stroke-width="3"/><rect x="10" y="12" width="10" height="16" rx="2" fill="none" stroke="#2f7bff" stroke-width="1.5"/>'}
function gMahjong(st,api){
  let lvl=store.get('lvl:mahjong',1);const SLOTS=4;
  st.style.gap='12px';st.style.justifyContent='flex-start';st.style.padding='6px 6px max(12px,env(safe-area-inset-bottom))';
  st.innerHTML=`<div class="mtray">${'<div class="ts"></div>'.repeat(SLOTS)}</div><div class="mj"></div><div class="tools"><button class="tb b" data-a="u">↶ Undo</button><button class="tb" data-a="s">⟳ Shuffle</button></div>`;
  const tray=st.querySelector('.mtray'),slots=[...tray.children],mj=st.querySelector('.mj');
  let combo=0,lastPair=0,face=[],alive=[],els=[],held=[],busy=false,over=false,tw=30,th=40,dep=4,MJ_POS=MJ_TALL;
  const ov1=(a,b)=>Math.abs(a-b)<.99;
  const isFree=(i,set)=>{const[z,r,c]=MJ_POS[i];for(const j of set){if(j===i)continue;const[zj,rj,cj]=MJ_POS[j];if(zj>z&&ov1(r,rj)&&ov1(c,cj))return false}return true};
  function deal(){MJ_POS=st.clientWidth>st.clientHeight*1.05?MJ_WIDE:MJ_TALL;for(let t=0;t<80;t++){let set=MJ_POS.map((_,i)=>i);const order=[];while(set.length){const fr=shuffle(set.filter(i=>isFree(i,set)));if(fr.length<2)break;order.push([fr[0],fr[1]]);set=set.filter(i=>i!==fr[0]&&i!==fr[1])}
      if(!set.length){const kinds=shuffle([...Array(34).keys()]).slice(0,Math.min(34,12+lvl*3)),faces=[];while(faces.length<order.length)faces.push(...shuffle(kinds.slice()));face=[];order.forEach(([a,b],k)=>{face[a]=face[b]=faces[k]});return}}}
  const tileHTML=f=>`<svg viewBox="0 0 30 40">${mjFace(f)}</svg>`;
  function layout(){const cols=Math.max(...MJ_POS.map(p=>p[2]))+1,rows=Math.max(...MJ_POS.map(p=>p[1]))+1,W=st.clientWidth-12,H=st.clientHeight-112;
    tw=Math.floor(Math.min(W/(cols+.35),H/((rows+1.35)*1.32),90));th=Math.round(Math.max(tw*1.32,Math.min(tw*1.5,(H-tw*1.6)/(rows+.4))));dep=Math.max(3,Math.round(tw*.11));
    mj.style.width=(cols*tw+dep*4)+'px';mj.style.height=(rows*th+dep*4)+'px';mj.style.setProperty('--d',dep+'px');tray.style.setProperty('--d',dep+'px');
    slots.forEach(s=>{s.style.width=Math.round(tw*1.12)+'px';s.style.height=Math.round(th*1.12)+'px'});
    els.forEach((e,i)=>{const[z,r,c]=MJ_POS[i];e.style.width=tw+'px';e.style.height=th+'px';e.style.left=(c*tw-z*dep+dep*3)+'px';e.style.top=(r*th-z*dep+dep*3)+'px';e.style.zIndex=z*1000+Math.round(r*2)*30+Math.round(c*2)})}
  const refresh=()=>{alive.forEach(i=>els[i].classList.toggle('b',!isFree(i,alive)));tray.classList.toggle('warn',held.length===SLOTS-1&&!held.some((x,k)=>held.findIndex(y=>face[y]===face[x])!==k))};
  function drawTray(hide=-1,shiftFrom=-1){slots.forEach((s,k)=>{s.innerHTML='';const i=held[k];if(i==null)return;const e=document.createElement('div');e.className='mt';e.innerHTML=tileHTML(face[i]);if(i===hide)e.style.visibility='hidden';s.append(e);if(shiftFrom>=0&&k>=shiftFrom&&i!==hide&&!RM)e.animate([{transform:`translateX(${-(slots[1].offsetLeft-slots[0].offsetLeft)}px)`},{transform:'none'}],{duration:200,easing:'ease-out'})})}
  function gen(){deal();alive=MJ_POS.map((_,i)=>i);held=[];busy=false;over=false;api.score(lvl);
    mj.innerHTML=MJ_POS.map((_,i)=>`<button class="mt" data-i="${i}" style="--k:${i}" aria-label="Tile">${tileHTML(face[i])}</button>`).join('');els=[...mj.children];layout();drawTray();refresh();mj.classList.add('in');setTimeout(()=>mj.classList.remove('in'),1400)}
  mj.addEventListener('click',e=>{const t=e.target.closest('.mt');if(!t||busy||over)return;const i=+t.dataset.i;if(!alive.includes(i))return;
    if(!isFree(i,alive)){t.classList.remove('no');void t.offsetWidth;t.classList.add('no');return}
    if(held.length>=SLOTS)return;busy=true;
    const same=held.map(x=>face[x]).lastIndexOf(face[i]),k=same>=0?same+1:held.length;held.splice(k,0,i);alive=alive.filter(x=>x!==i);
    const from=t.getBoundingClientRect();t.style.visibility='hidden';drawTray(i,k+1);refresh();
    const to=slots[k].getBoundingClientRect(),fl=document.createElement('div');fl.className='mt';fl.innerHTML=tileHTML(face[i]);fl.style.cssText=`position:fixed;left:${from.left}px;top:${from.top}px;width:${from.width}px;height:${from.height}px;z-index:50;--d:${dep}px`;document.body.append(fl);
    const sx=to.width/from.width,sy=to.height/from.height,dx=to.left-from.left,dy=to.top-from.top;
    fl.animate([{transform:'none'},{transform:`translate(${dx*.5}px,${dy*.5-40}px) scale(${(1+sx)/2*1.15}) rotate(-8deg)`,offset:.5},{transform:`translate(${dx}px,${dy}px) scale(${sx},${sy})`}],{duration:RM?1:320,easing:'cubic-bezier(.4,0,.3,1)'}).onfinish=()=>{fl.remove();drawTray();land(i)}});
  function land(i){const pair=held.filter(x=>face[x]===face[i]);
    if(pair.length>=2){const now=performance.now();combo=now-lastPair<3000?combo+1:1;lastPair=now;const ks=pair.slice(0,2).map(x=>held.indexOf(x));ks.forEach(k=>{const e=slots[k].firstChild;if(e)e.classList.add('pop')});
      const q=slots[ks[0]].getBoundingClientRect(),q2=slots[ks[1]].getBoundingClientRect(),cx_=(q.left+q2.right)/2,cy_=q.top+q.height/2;burst(cx_,cy_,'#ffd23f',14,1);ring(cx_,cy_,'#fff');floatText(cx_,cy_-10,combo>1?'COMBO ×'+combo:'MATCH!',combo>1?PAL[combo%PAL.length]:'#fff',combo>1?34:26);if(combo>=3)shake(tray,5,220);
      setTimeout(()=>{const first=Math.min(...ks);held=held.filter(x=>!pair.slice(0,2).includes(x));drawTray(-1,first);refresh();busy=false;
        if(!alive.length&&!held.length){over=true;lvl++;store.set('lvl:mahjong',lvl);setTimeout(()=>api.level(lvl-1,'Board cleared!',gen,3),350)}},300);return}
    if(held.length>=SLOTS){over=true;busy=false;tray.classList.remove('warn');shake(tray,10,400);slots.forEach(s=>s.firstChild&&s.firstChild.animate([{filter:'none'},{filter:'grayscale(1) brightness(.7)'}],{duration:400,fill:'forwards'}));setTimeout(()=>api.over(lvl,'The tray is full – no pair to clear.'),900);return}
    busy=false}
  st.querySelector('.tools').addEventListener('click',e=>{const a=e.target.closest('button')?.dataset.a;if(busy||over||!a)return;
    if(a==='u'){if(!held.length)return shake(tray,5);const i=held.pop();alive.push(i);els[i].style.visibility='';drawTray();refresh();if(!RM)els[i].animate([{transform:'translateY(-30px) scale(1.2)',opacity:0},{transform:'none',opacity:1}],{duration:300,easing:'cubic-bezier(.3,1.6,.5,1)'})}
    if(a==='s'){const fs=shuffle(alive.map(i=>face[i]));alive.forEach((i,k)=>{face[i]=fs[k];els[i].innerHTML=tileHTML(face[i]);if(!RM)els[i].animate([{transform:'rotateY(0)'},{transform:'rotateY(90deg)'},{transform:'rotateY(0)'}],{duration:400,delay:k*6})});setTimeout(refresh,450)}});
  const ro=new ResizeObserver(layout);ro.observe(st);gen();
  return{stop(){ro.disconnect()}};
}

/* ---------- Crowd Run (3D) ---------- */
function gGates(st,api){
  const lvl=store.get('lvl:crowd',1);
  st.innerHTML='<canvas class="cvf"></canvas>';const cv=st.firstChild,cx=cv.getContext('2d');
  let W=0,H=0,state='ready',rows=[],boss=0,n=10,shown=10,lx=0,tlx=0,d=0,raf,last=0,flash=null,endZ=0,tt=0,drag=null,quake=0,pulse=0,crumble=0;
  const GAP=16,PZ=6,HALF=3,SPD=()=>9+Math.min(lvl,12)*.35;
  const F=()=>Math.min(W*.84,H*.62),HY=()=>H*.3,CAM=()=>(H*.8-HY())*PZ/F();
  const P=(x,z)=>{const s=F()/z;return[W/2+x*s,HY()+CAM()*s,s]};
  const ap=(o,v)=>o[0]==='+'?v+o[1]:o[0]==='×'?v*o[1]:o[0]==='−'?Math.max(0,v-o[1]):Math.floor(v/o[1]);
  const good=()=>Math.random()<.45?['×',Math.random()<.75?2:3]:['+',5+(Math.random()*(8+lvl*3)|0)];
  const bad=()=>Math.random()<.5?['÷',2]:['−',5+(Math.random()*(10+lvl*4)|0)];
  function build(){rows=[];let best=10;const cnt=5+Math.min(lvl,12);
    for(let i=0;i<cnt;i++){const z=20+i*GAP;if(i>1&&i%3===2){const e=Math.max(3,Math.floor(best*(.25+Math.random()*.2)));rows.push({z,t:'e',n:e});best-=e;continue}
      const pair=[good(),Math.random()<.6?bad():good()];if(Math.random()<.5)pair.reverse();best=Math.min(99999,Math.max(ap(pair[0],best),ap(pair[1],best)));rows.push({z,t:'g',L:pair[0],R:pair[1]})}
    boss=Math.max(5,Math.floor(best*(.5+Math.min(lvl,10)*.02)));endZ=20+cnt*GAP+6}
  function size(){const dpr=devicePixelRatio||1;W=st.clientWidth;H=st.clientHeight;cv.width=W*dpr;cv.height=H*dpr;cx.setTransform(dpr,0,0,dpr,0,0)}
  const fmt=v=>v>99999?'99k+':String(v);
  const scr=(x,z)=>{const p=P(x,z),r=cv.getBoundingClientRect();return[p[0]+r.left,p[1]+r.top]};
  function step(dt){tt+=dt;lx+=(tlx-lx)*Math.min(1,dt*10);if(flash)flash.a-=dt*1.1;quake=Math.max(0,quake-dt);pulse=Math.max(0,pulse-dt*3);if(crumble)crumble+=dt;
    shown+=(n-shown)*Math.min(1,dt*8);if(Math.abs(n-shown)<.5)shown=n;
    if(state!=='run')return;d+=SPD()*dt;
    for(const r of rows){if(r.done||r.z-d>PZ)continue;r.done=true;r.hitT=tt;
      if(r.t==='g'){const side=lx<0?'L':'R',o=r[side],nv=Math.min(99999,ap(o,n)),up=nv>=n;r.side=side;n=nv;pulse=1;flash={t:o[0]+o[1],c:up?'#5dff8a':'#ff5a6e',a:1};const[sx,sy]=scr(lx,PZ);if(up){burst(sx,sy-40,'#5dff8a',14,1);ring(sx,sy-30,'#ffffff')}else burst(sx,sy-30,'#ff5a6e',10)}
      else{const lost=Math.min(n,r.n);n-=r.n;quake=.35;pulse=1;flash={t:'−'+r.n,c:'#ff5a6e',a:1};const[sx,sy]=scr(lx,PZ);burst(sx,sy-30,'#2f7bff',Math.min(30,lost));burst(sx,sy-30,'#ff3b5c',Math.min(30,r.n));if(n<=0){n=0;end(false)}}}
    if(state==='run'&&endZ-d<=PZ+1.5){const win=n>boss;if(win){crumble=.001;quake=.6;const[sx,sy]=scr(0,endZ-d+1.5);for(let k=0;k<6;k++)setTimeout(()=>burst(sx+(Math.random()-.5)*120,sy-80-Math.random()*100,['#b9b4cc','#8d87a8','#6d6789'][k%3],14),k*70)}else quake=.4;end(win)}}
  function end(win){if(state!=='run')return;state='end';setTimeout(()=>{if(win){store.set('lvl:crowd',lvl+1);api.level(lvl,`Your crowd of ${n} smashed a tower of ${boss}.`,()=>api.restart(),n>boss*1.6?3:n>boss*1.2?2:1)}else api.over(lvl,n<=0?'Your crowd was wiped out.':`${n} wasn't enough to beat ${boss}.`)},900)}
  function quad(x1,x2,z1,z2,col){const a=P(x1,z1),b=P(x2,z1),c=P(x2,z2),e=P(x1,z2);cx.fillStyle=col;cx.beginPath();cx.moveTo(a[0],a[1]);cx.lineTo(b[0],b[1]);cx.lineTo(c[0],c[1]);cx.lineTo(e[0],e[1]);cx.fill()}
  function crowd(xc,zc,count,col,run){const m=Math.min(count,80),pts=[];
    for(let i=0;i<m;i++){const a=i*2.39996,r=.3*Math.sqrt(i),wob=run?Math.sin(tt*3+i)*.04:0;pts.push([xc+Math.cos(a)*r+wob,zc+Math.sin(a)*r*.8,i])}pts.sort((a,b)=>b[1]-a[1]);let top=1e9;
    cx.lineCap='round';
    for(const[x,z,i]of pts){if(z<1)continue;const[sx,sy,s]=P(x,z),ph=tt*(run?16:4)+i*1.7,b=Math.abs(Math.sin(ph))*s*(run?.07:.02),lg=Math.sin(ph)*s*.07;
      cx.fillStyle='rgba(0,0,0,.2)';cx.beginPath();cx.ellipse(sx,sy,s*.17,s*.06,0,0,7);cx.fill();
      cx.strokeStyle=col;cx.lineWidth=Math.max(1.5,s*.07);cx.beginPath();cx.moveTo(sx-s*.05,sy-s*.13-b);cx.lineTo(sx-s*.05+lg,sy-s*.01);cx.moveTo(sx+s*.05,sy-s*.13-b);cx.lineTo(sx+s*.05-lg,sy-s*.01);cx.stroke();
      cx.lineWidth=1.5;cx.strokeStyle='#1a1440';cx.fillStyle=col;rr(cx,sx-s*.13,sy-s*.4-b,s*.26,s*.3,s*.1);cx.fill();cx.stroke();
      cx.fillStyle='rgba(255,255,255,.35)';rr(cx,sx-s*.09,sy-s*.37-b,s*.07,s*.15,s*.04);cx.fill();
      cx.fillStyle='#ffd9b8';cx.beginPath();cx.arc(sx,sy-s*.5-b,s*.11,0,7);cx.fill();cx.stroke();top=Math.min(top,sy-s*.62)}
    return top}
  function bubble(x,y,txt,bg,size){cx.font=`${size}px "Lilita One",sans-serif`;const w=cx.measureText(txt).width+size*.9,h=size*1.35;cx.fillStyle=bg;cx.strokeStyle='#fff';cx.lineWidth=3;rr(cx,x-w/2,y-h/2,w,h,h/2);cx.fill();cx.stroke();label(cx,x,y+1,txt,size)}
  function gate(r,z){const s=P(0,z)[2],fade=Math.min(1,Math.max(0,(110-z)/40));cx.globalAlpha=fade;
    [r.L,r.R].forEach((o,k)=>{const g=o[0]==='+'||o[0]==='×',x0=k?.12:-HALF+.05,x1=k?HALF-.05:-.12,[a,by]=P(x0,z),[b]=P(x1,z),top=by-2.1*s,w=b-a,glow=r.done&&r.side===(k?'R':'L')?Math.max(0,1-(tt-r.hitT)*3):0;
      const gr=cx.createLinearGradient(0,top,0,by);gr.addColorStop(0,g?'rgba(120,200,255,.85)':'rgba(255,140,150,.85)');gr.addColorStop(1,g?'rgba(47,123,255,.55)':'rgba(255,59,92,.55)');
      cx.fillStyle=r.done?'rgba(255,255,255,.15)':gr;cx.fillRect(a,top,w,by-top);
      if(!r.done){const sh=((tt*.6+k*.3)%1.6)-.3;if(sh>0&&sh<1){cx.save();cx.beginPath();cx.rect(a,top,w,by-top);cx.clip();cx.fillStyle='rgba(255,255,255,.35)';cx.beginPath();const sx0=a+w*sh;cx.moveTo(sx0,top);cx.lineTo(sx0+w*.18,top);cx.lineTo(sx0-w*.1,by);cx.lineTo(sx0-w*.28,by);cx.fill();cx.restore()}}
      if(glow){cx.fillStyle=`rgba(255,255,255,${glow*.8})`;cx.fillRect(a,top,w,by-top)}
      cx.fillStyle='rgba(255,255,255,.35)';cx.fillRect(a+w*.06,top+s*.15,w*.05,by-top-s*.3);
      cx.fillStyle=g?'#1d4fd0':'#c8203f';const pw=Math.max(3,s*.12);cx.fillRect(a-pw/2,top-pw,pw,by-top+pw);cx.fillRect(b-pw/2,top-pw,pw,by-top+pw);cx.fillRect(a-pw/2,top-pw,w+pw,pw*1.2);
      if(!r.done){const bob=1+Math.sin(tt*5+k)*.05;label(cx,a+w/2,top+(by-top)*.5,o[0]+o[1],Math.max(10,s*.95*bob))}});cx.globalAlpha=1}
  function tower(z){const[sx,by,s]=P(0,z),w=3.6*s,full=4.6*s,h=full*(crumble?Math.max(0,1-crumble*1.6):1),x=sx-w/2,top=by-h;if(h<=1)return;
    const gr=cx.createLinearGradient(x,0,x+w,0);gr.addColorStop(0,'#b9b4cc');gr.addColorStop(.5,'#8d87a8');gr.addColorStop(1,'#6d6789');cx.fillStyle=gr;cx.strokeStyle='#1a1440';cx.lineWidth=2.5;
    cx.fillRect(x,top,w,h);cx.strokeRect(x,top,w,h);for(let i=0;i<5;i++){const bx=x+i*w/4.5;cx.fillRect(bx,top-s*.45,w/9,s*.45);cx.strokeRect(bx,top-s*.45,w/9,s*.45)}
    cx.strokeStyle='rgba(0,0,0,.2)';cx.lineWidth=1.5;for(let yy=1;yy<6;yy++){cx.beginPath();cx.moveTo(x,top+yy*h/6);cx.lineTo(x+w,top+yy*h/6);cx.stroke()}
    const dh=Math.min(h,full*.3);cx.fillStyle='#2a1f3d';cx.beginPath();cx.moveTo(sx-w*.16,by);cx.lineTo(sx-w*.16,by-dh);cx.arc(sx,by-dh,w*.16,Math.PI,0);cx.lineTo(sx+w*.16,by);cx.fill();
    const wave=Math.sin(tt*6)*s*.12;cx.fillStyle='#1a1440';cx.fillRect(sx-1.5,top-s*1.6,3,s*1.15);cx.fillStyle='#ff3b5c';cx.beginPath();cx.moveTo(sx,top-s*1.6);cx.quadraticCurveTo(sx+s*.4,top-s*1.5+wave,sx+s*.85,top-s*1.35);cx.quadraticCurveTo(sx+s*.4,top-s*1.2-wave,sx,top-s*1.05);cx.fill();
    bubble(sx,top+h*.35,fmt(boss),'#1a1440',Math.max(12,s*.9))}
  function draw(){const hy=HY();cx.save();if(quake&&!RM){const q=quake*14;cx.translate((Math.random()-.5)*q,(Math.random()-.5)*q)}
    const sky=cx.createLinearGradient(0,0,0,hy);sky.addColorStop(0,'#4fb2ff');sky.addColorStop(1,'#c4ecff');cx.fillStyle=sky;cx.fillRect(-20,-20,W+40,hy+22);
    cx.fillStyle='#fff';[[.15,.35,1],[.62,.2,.8],[.88,.5,1.1]].forEach(([x,y,k])=>{const X=((x*W-tt*6*k)%(W+160)+W+160)%(W+160)-80,Y=y*hy,r=18*k;cx.globalAlpha=.9;cx.beginPath();cx.arc(X,Y,r,0,7);cx.arc(X+r,Y-r*.5,r*1.2,0,7);cx.arc(X+r*2.2,Y,r,0,7);cx.fill();cx.globalAlpha=1});
    cx.fillStyle='#8fd16f';cx.beginPath();cx.moveTo(-20,hy);for(let x=-20;x<=W+20;x+=W/8)cx.lineTo(x,hy-12-Math.sin(x*.02+1)*10-Math.sin(x*.05)*5);cx.lineTo(W+20,hy);cx.fill();
    const gg=cx.createLinearGradient(0,hy,0,H);gg.addColorStop(0,'#7fcf5f');gg.addColorStop(1,'#3e9b3f');cx.fillStyle=gg;cx.fillRect(-20,hy,W+40,H-hy+20);
    quad(-HALF,HALF,.8,400,'#c9cfe0');
    const seg=3,off=d%(seg*2);for(let z=.8-off;z<140;z+=seg){const z1=Math.max(.8,z),z2=z+seg;if(z2<=.8)continue;const k=Math.floor((z+d+.01)/seg)%2;
      quad(-HALF-.45,-HALF,z1,z2,k?'#ff3b5c':'#fff');quad(HALF,HALF+.45,z1,z2,k?'#ff3b5c':'#fff');if(k)quad(-.08,.08,z1,z2,'rgba(255,255,255,.8)')}
    for(let k=0;k<14;k++){const zz=((k*11-d)%154+154)%154+2,side=k%2?1:-1,[tx,ty,s]=P(side*(HALF+2.2+(k%3)*.8),zz);if(zz<2)continue;const sw=Math.sin(tt*2+k)*s*.06;
      cx.fillStyle='rgba(0,0,0,.18)';cx.beginPath();cx.ellipse(tx,ty,s*.7,s*.22,0,0,7);cx.fill();cx.fillStyle='#7a4a2a';cx.fillRect(tx-s*.12,ty-s*.8,s*.24,s*.8);
      cx.fillStyle='#2f8a3c';cx.beginPath();cx.arc(tx+sw,ty-s*1.3,s*.75,0,7);cx.fill();cx.fillStyle='#4fb04f';cx.beginPath();cx.arc(tx-s*.2+sw,ty-s*1.45,s*.45,0,7);cx.fill()}
    const fog=cx.createLinearGradient(0,hy-4,0,hy+H*.08);fog.addColorStop(0,'rgba(196,236,255,1)');fog.addColorStop(1,'rgba(196,236,255,0)');cx.fillStyle=fog;cx.fillRect(-20,hy-4,W+40,H*.08+4);
    if(state==='run'&&!RM){cx.strokeStyle='rgba(255,255,255,.35)';cx.lineWidth=2;for(let k=0;k<6;k++){const x=(k*97+tt*900)%W,y=H*.55+(k*53%(H*.4)),ex=x<W/2?x*.3:W-(W-x)*.3;cx.beginPath();cx.moveTo(ex,y);cx.lineTo(x<W/2?ex-12:ex+12,y+26);cx.stroke()}}
    const items=[];for(const r of rows){const z=r.z-d;if(z>PZ-.3&&z<130)items.push([z,()=>{if(r.t==='g')gate(r,z);else if(!r.done){const top=crowd(0,z,r.n,'#ff3b5c',false);bubble(W/2,top-P(0,z)[2]*.3,String(r.n),'#ff3b5c',Math.max(12,P(0,z)[2]*.55))}}])}
    const ez=endZ-d;if(ez>1&&ez<150)items.push([ez+1.5,()=>tower(ez+1.5)]);
    items.push([PZ,()=>{const top=crowd(lx,PZ,Math.round(shown),'#2f7bff',state==='run');const[px]=P(lx,PZ);bubble(px,top-18,fmt(Math.round(shown)),'#2f7bff',26*(1+pulse*.35));
      if(flash&&flash.a>0){cx.globalAlpha=Math.min(1,flash.a*1.5);label(cx,px,top-70-(1-flash.a)*50,flash.t,46*(1+Math.max(0,flash.a-.8)*1.5),flash.c);cx.globalAlpha=1}}]);
    items.sort((a,b)=>b[0]-a[0]).forEach(i=>i[1]());cx.restore();
    if(state==='ready'){const b=1+Math.sin(tt*4)*.05;label(cx,W/2,H*.16,'LEVEL '+lvl,40*b,'#ffd23f');label(cx,W/2,H*.16+44,'Drag left and right',20,'#fff');
      const hx=W/2+Math.sin(tt*2.5)*W*.18,hy2=H*.62;cx.globalAlpha=.9;cx.fillStyle='#fff';cx.strokeStyle='#1a1440';cx.lineWidth=3;rr(cx,hx-14,hy2-6,28,40,12);cx.fill();cx.stroke();rr(cx,hx-5,hy2-30,10,30,5);cx.fill();cx.stroke();cx.globalAlpha=1}}
  function loop(ts){const dt=Math.min(.033,(ts-last)/1000||0);last=ts;step(dt);draw();raf=requestAnimationFrame(loop)}
  cv.addEventListener('pointerdown',e=>{drag={x:e.clientX,l:tlx};if(state==='ready')state='run';try{cv.setPointerCapture(e.pointerId)}catch(_){}});
  cv.addEventListener('pointermove',e=>{if(!drag)return;tlx=Math.max(-2.4,Math.min(2.4,drag.l+(e.clientX-drag.x)/(W*.42)*HALF))});
  const up=()=>drag=null;cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
  const ro=new ResizeObserver(size);ro.observe(st);size();build();api.score(lvl);raf=requestAnimationFrame(loop);
  return{key:k=>{if(k==='ArrowLeft'||k==='a')tlx=-1.5;if(k==='ArrowRight'||k==='d')tlx=1.5;if(state==='ready')state='run'},stop(){cancelAnimationFrame(raf);ro.disconnect()}};
}

/* ---------- 2048 ---------- */
const TC={2:'#fff3dc',4:'#ffe2a8',8:'#ffa24c',16:'#ff7b3a',32:'#ff5a5f',64:'#e8364f',128:'#ffd23f',256:'#ffb300',512:'#4fd66e',1024:'#3aa0ff',2048:'#a463ff',4096:'#2b2b55'};
function g2048(st,api){
  st.innerHTML='<div class="g48"></div>';const el=st.firstChild;
  const pos=i=>[3+(i%4)*24.25,3+(i>>2)*24.25];
  el.innerHTML=[...Array(16)].map((_,i)=>`<div class="c" style="left:${pos(i)[0]}%;top:${pos(i)[1]}%"></div>`).join('');
  const ro=new ResizeObserver(()=>el.style.setProperty('--fs',el.clientWidth*.1+'px'));ro.observe(el);
  let t=Array(16).fill(null),score=0,over=false,busy=false,queued=null;
  const place=(tile,i)=>{tile.i=i;const[l,tp]=pos(i);tile.e.style.left=l+'%';tile.e.style.top=tp+'%'};
  const setv=tile=>{const v=tile.v,e=tile.e;e.textContent=v;e.style.setProperty('--c',TC[Math.min(v,4096)]||'#2b2b55');e.classList.toggle('lo',v<=4);e.style.fontSize=v>=1000?'calc(var(--fs) * .62)':v>=100?'calc(var(--fs) * .8)':'var(--fs)'};
  function mk(i,v){const e=document.createElement('div');e.className='tl gl n';const tile={v,e,i};place(tile,i);setv(tile);el.append(e);t[i]=tile;return tile}
  const add=()=>{const e=[];t.forEach((v,i)=>{if(!v)e.push(i)});if(!e.length)return;mk(e[Math.random()*e.length|0],Math.random()<.9?2:4)};
  const lines=d=>{const L=[];for(let k=0;k<4;k++){let l=[0,1,2,3].map(j=>d==='L'||d==='R'?k*4+j:j*4+k);if(d==='R'||d==='D')l.reverse();L.push(l)}return L};
  const can=()=>t.some((x,i)=>!x||(i%4<3&&t[i+1]?.v===x.v)||(i<12&&t[i+4]?.v===x.v));
  function move(d){if(over)return;if(busy){queued=d;return}let moved=false;const s0=score,dead=[],grown=[];
    for(const l of lines(d)){const items=l.map(i=>t[i]).filter(Boolean),out=[];
      for(let k=0;k<items.length;k++){const a=items[k],b=items[k+1];if(b&&a.v===b.v){a.v*=2;score+=a.v;out.push(a);dead.push([b,out.length-1,l]);grown.push(a);k++}else out.push(a)}
      l.forEach(i=>t[i]=null);out.forEach((tile,k)=>{if(tile.i!==l[k])moved=true;place(tile,l[k]);t[l[k]]=tile})}
    dead.forEach(([b,k,l])=>{moved=true;b.e.classList.add('dead');b.e.classList.remove('n');place(b,l[k])});
    if(!moved)return;busy=true;api.score(score);
    setTimeout(()=>{dead.forEach(([b])=>b.e.remove());grown.forEach(a=>{setv(a);a.e.classList.remove('m','n');void a.e.offsetWidth;a.e.classList.add('m');const q=a.e.getBoundingClientRect();if(a.v>=64)burst(q.left+q.width/2,q.top+q.height/2,TC[Math.min(a.v,4096)],12,a.v>=512);if(a.v>=512)ring(q.left+q.width/2,q.top+q.height/2,'#fff')});
      if(grown.some(a=>a.v>=256))shake(el,5,220);
      add();busy=false;if(score>s0){const r=document.getElementById('left').getBoundingClientRect();floatText(r.left+r.width/2,r.bottom+16,'+'+(score-s0),'#ffd23f',22)}
      if(!can()){over=true;setTimeout(()=>api.over(score,t.some(x=>x&&x.v>=2048)?'You made 2048!':'No moves left.'),500);return}
      if(queued){const q=queued;queued=null;move(q)}},135)}
  add();add();api.score(0);swipe(st,move);
  return{key:k=>KEY[k]&&move(KEY[k]),stop(){ro.disconnect()}};
}

/* ---------- Snake ---------- */
const ARW={U:'M5 15l7-7 7 7',D:'M5 9l7 7 7-7',L:'M15 5l-7 7 7 7',R:'M9 5l7 7-7 7'};
function gSnake(st,api){
  st.innerHTML=`<div class="sq"><canvas></canvas></div><div class="pad">${['U','L','D','R'].map(d=>`<button data-d="${d}" aria-label="${{U:'Up',L:'Left',D:'Down',R:'Right'}[d]}" style="grid-area:${d==='U'?'1/2':d==='L'?'2/1':d==='D'?'2/2':'2/3'}"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"><path d="${ARW[d]}"/></svg></button>`).join('')}</div><div class="hint">Swipe or use the arrows</div>`;
  const wrap=st.querySelector('.sq'),cv=st.querySelector('canvas'),cx=cv.getContext('2d'),hint=st.querySelector('.hint'),N=15;
  let S=300,snake=[{x:5,y:7},{x:4,y:7},{x:3,y:7}],prev=null,dir={x:1,y:0},q=[],food,score=0,started=false,dead=false,acc=0,last=0,raf,spd=150,tt=0,gulp=-1,foodT=0,deadT=0;
  const newFood=()=>{do{food={x:Math.random()*N|0,y:Math.random()*N|0}}while(snake.some(s=>s.x===food.x&&s.y===food.y));foodT=tt};
  function size(){const dpr=devicePixelRatio||1;S=Math.floor(Math.min(wrap.clientWidth,wrap.clientHeight,520));cv.style.width=cv.style.height=S+'px';cv.width=cv.height=S*dpr;cx.setTransform(dpr,0,0,dpr,0,0)}
  function draw(f){const c=S/N;for(let y=0;y<N;y++)for(let x=0;x<N;x++){cx.fillStyle=(x+y)%2?'#a9e06b':'#9cd65f';cx.fillRect(x*c,y*c,c,c)}
    const ap=Math.min(1,(tt-foodT)*4),apS=ap<1?ap+Math.sin(ap*Math.PI)*.3:1+Math.sin(tt*6)*.06;
    const fx_=(food.x+.5)*c,fy=(food.y+.55)*c;cx.fillStyle='rgba(0,0,0,.15)';cx.beginPath();cx.ellipse(fx_,fy+c*.36,c*.32*apS,c*.1,0,0,7);cx.fill();
    cx.save();cx.translate(fx_,fy);cx.scale(apS,apS);const ag=cx.createRadialGradient(-c*.12,-c*.12,c*.05,0,0,c*.42);ag.addColorStop(0,'#ff8a8a');ag.addColorStop(1,'#e0182d');cx.fillStyle=ag;cx.beginPath();cx.arc(0,0,c*.4,0,7);cx.fill();
    cx.fillStyle='#6b3a1a';cx.fillRect(-c*.03,-c*.52,c*.06,c*.16);cx.fillStyle='#2fae3f';cx.beginPath();cx.ellipse(c*.13,-c*.42,c*.15,c*.07,-.5+Math.sin(tt*3)*.2,0,7);cx.fill();cx.restore();
    const pts=snake.map((s,i)=>{const p=prev&&prev[i]?prev[i]:s;return[(p.x+(s.x-p.x)*f+.5)*c,(p.y+(s.y-p.y)*f+.5)*c]});
    const flick=dead&&Math.floor((tt-deadT)*10)%2;
    cx.lineCap='round';cx.lineJoin='round';cx.strokeStyle='rgba(0,0,0,.18)';cx.lineWidth=c*.8;cx.beginPath();pts.forEach(([x,y],i)=>i?cx.lineTo(x,y+c*.12):cx.moveTo(x,y+c*.12));cx.stroke();
    cx.strokeStyle='#1a1440';cx.lineWidth=c*.84;cx.beginPath();pts.forEach(([x,y],i)=>i?cx.lineTo(x,y):cx.moveTo(x,y));cx.stroke();
    cx.strokeStyle=flick?'#ffffff':'#ff8a1a';cx.lineWidth=c*.7;cx.stroke();
    if(gulp>=0&&gulp<pts.length){const[gx,gy]=pts[gulp];cx.fillStyle='#ff8a1a';cx.strokeStyle='#1a1440';cx.lineWidth=2;cx.beginPath();cx.arc(gx,gy,c*.5,0,7);cx.fill();cx.stroke()}
    cx.strokeStyle='#ffb04d';cx.lineWidth=c*.28;cx.beginPath();pts.forEach(([x,y],i)=>i?cx.lineTo(x-c*.08,y-c*.1):cx.moveTo(x-c*.08,y-c*.1));cx.stroke();
    const[hx,hy]=pts[0],mouth=Math.max(0,1-Math.hypot(food.x-snake[0].x,food.y-snake[0].y)/3);cx.fillStyle=flick?'#fff':'#ff8a1a';cx.strokeStyle='#1a1440';cx.lineWidth=2.5;cx.beginPath();cx.arc(hx,hy,c*.48,0,7);cx.fill();cx.stroke();
    if(mouth>0&&!dead){cx.fillStyle='#7a1030';cx.beginPath();cx.ellipse(hx+dir.x*c*.3,hy+dir.y*c*.3,c*(dir.y?.18:.06+.14*mouth),c*(dir.x?.18:.06+.14*mouth),0,0,7);cx.fill()}
    const blink=Math.sin(tt*1.3)>.97;for(const sgn of[-1,1]){const ex=hx+dir.x*c*.12-dir.y*sgn*c*.22,ey=hy+dir.y*c*.12+dir.x*sgn*c*.22;cx.fillStyle='#fff';cx.strokeStyle='#1a1440';cx.lineWidth=2.5;cx.beginPath();cx.arc(ex,ey,c*.17,0,7);cx.fill();cx.stroke();
      if(dead){cx.lineWidth=2;cx.beginPath();cx.moveTo(ex-c*.08,ey-c*.08);cx.lineTo(ex+c*.08,ey+c*.08);cx.moveTo(ex+c*.08,ey-c*.08);cx.lineTo(ex-c*.08,ey+c*.08);cx.stroke()}
      else if(blink){cx.fillStyle='#1a1440';cx.fillRect(ex-c*.12,ey-1,c*.24,2)}else{cx.fillStyle='#1a1440';cx.beginPath();cx.arc(ex+dir.x*c*.06,ey+dir.y*c*.06,c*.08,0,7);cx.fill()}}}
  function tick(){if(q.length)dir=q.shift();const h={x:snake[0].x+dir.x,y:snake[0].y+dir.y};
    if(h.x<0||h.y<0||h.x>=N||h.y>=N||snake.slice(0,-1).some(s=>s.x===h.x&&s.y===h.y)){dead=true;deadT=tt;shake(wrap,10,400);setTimeout(()=>api.over(score,'Ouch! The snake crashed.'),900);return}
    prev=snake.map(s=>({...s}));snake.unshift(h);if(gulp>=0)gulp++;if(gulp>=snake.length)gulp=-1;
    if(h.x===food.x&&h.y===food.y){score++;api.score(score);gulp=0;const r=cv.getBoundingClientRect(),c=S/N;burst(r.left+(food.x+.5)*c,r.top+(food.y+.5)*c,'#ff3b5c',12);floatText(r.left+(food.x+.5)*c,r.top+food.y*c,'+1','#fff',22);prev.push(prev[prev.length-1]);newFood();spd=Math.max(75,150-score*3)}else snake.pop()}
  function loop(ts){const dt=Math.min(50,ts-last||0);last=ts;tt+=dt/1000;if(started&&!dead){acc+=dt;while(acc>=spd&&!dead){acc-=spd;tick()}}draw(started&&!dead?Math.min(1,acc/spd):1);raf=requestAnimationFrame(loop)}
  const V={U:{x:0,y:-1},D:{x:0,y:1},L:{x:-1,y:0},R:{x:1,y:0}};
  function turn(d){if(dead)return;const v=V[d],l=q.length?q[q.length-1]:dir;if((v.x===-l.x&&v.y===-l.y)||(v.x===l.x&&v.y===l.y)||q.length>2)return;q.push(v);if(!started){started=true;hint.remove()}}
  st.querySelector('.pad').addEventListener('pointerdown',e=>{const b=e.target.closest('button');if(b)turn(b.dataset.d)});
  swipe(wrap,turn);newFood();const ro=new ResizeObserver(size);ro.observe(wrap);size();raf=requestAnimationFrame(loop);api.score(0);
  return{key:k=>KEY[k]&&turn(KEY[k]),stop(){cancelAnimationFrame(raf);ro.disconnect()}};
}

/* ---------- Birdie ---------- */
function gFlappy(st,api){
  st.innerHTML='<canvas class="cvf"></canvas>';const cv=st.firstChild,cx=cv.getContext('2d');
  let W=0,H=0,state='ready',bird,pipes,score,t=0,spawn=0,last=0,raf,gx=0,squash=0,white=0,quake=0,trail=[],lastHit=-9;
  function reset(){bird={y:H*.45,v:0};pipes=[];score=0;spawn=0;api.score(0)}
  function size(){const dpr=devicePixelRatio||1;W=st.clientWidth;H=st.clientHeight;cv.width=W*dpr;cv.height=H*dpr;cx.setTransform(dpr,0,0,dpr,0,0);if(state==='ready')reset()}
  const R=()=>Math.max(13,H*.03),PW=()=>Math.min(W*.18,76),GAP=()=>Math.max(R()*7,H*.27),GROUND=()=>H*.11,SP=()=>Math.min(H*.33,W*.55);
  function flap(){if(state==='dead')return;if(state==='ready')state='play';bird.v=-H*.72;squash=1;const r=cv.getBoundingClientRect();puff(r.left+W*.3-R(),r.top+bird.y+R()*.5,3,'rgba(255,255,255,.9)')}
  function step(dt){t+=dt;squash=Math.max(0,squash-dt*5);white=Math.max(0,white-dt*3);quake=Math.max(0,quake-dt);if(state!=='dead')gx=(gx+SP()*dt)%48;
    if(state!=='play'){if(state==='ready')bird.y=H*.45+Math.sin(t*3)*8;else{bird.v+=H*2.3*dt;bird.y=Math.min(H-GROUND()-R(),bird.y+bird.v*dt)}return}
    bird.v+=H*2.3*dt;bird.y+=bird.v*dt;spawn-=dt;trail.push([W*.3,bird.y]);if(trail.length>8)trail.shift();
    if(spawn<=0){spawn=1.5;const m=H*.12,top=m+Math.random()*(H-GROUND()-GAP()-2*m);pipes.push({x:W+10,top,ok:false,born:t})}
    const bx=W*.3,r=R()*.85,g=GAP(),pw=PW();
    for(const p of pipes){p.x-=SP()*dt;if(!p.ok&&p.x+pw<bx-r){p.ok=true;lastHit=t;score++;api.score(score);const rc=cv.getBoundingClientRect();burst(rc.left+bx,rc.top+bird.y,'#ffd23f',10,1);floatText(rc.left+bx,rc.top+bird.y-30,'+1','#ffd23f',26)}
      if(bx+r>p.x&&bx-r<p.x+pw&&(bird.y-r<p.top||bird.y+r>p.top+g))die()}
    pipes=pipes.filter(p=>p.x>-pw-10);if(bird.y+r>H-GROUND()||bird.y<-50)die()}
  function die(){if(state==='dead')return;state='dead';white=1;quake=.4;bird.v=-H*.3;const rc=cv.getBoundingClientRect();burst(rc.left+W*.3,rc.top+bird.y,'#ffc21a',16);setTimeout(()=>api.over(score,'Bonk! The bird hit a pipe.'),900)}
  function pipe(x,y,h,w,cap){const g=cx.createLinearGradient(x,0,x+w,0);g.addColorStop(0,'#3fd16a');g.addColorStop(.3,'#8cf2a0');g.addColorStop(1,'#1a8a3a');cx.fillStyle=g;cx.strokeStyle='#1a1440';cx.lineWidth=3;cx.fillRect(x,y,w,h);cx.strokeRect(x,y,w,h);
    const cg=cx.createLinearGradient(x-6,0,x+w+6,0);cg.addColorStop(0,'#3fd16a');cg.addColorStop(.3,'#a3f7b2');cg.addColorStop(1,'#1a8a3a');cx.fillStyle=cg;rr(cx,x-6,cap,w+12,22,6);cx.fill();cx.stroke()}
  function draw(){cx.save();if(quake&&!RM)cx.translate((Math.random()-.5)*quake*20,(Math.random()-.5)*quake*20);
    const sky=cx.createLinearGradient(0,0,0,H);sky.addColorStop(0,'#3fa9ff');sky.addColorStop(1,'#bfe9ff');cx.fillStyle=sky;cx.fillRect(-20,-20,W+40,H+40);
    cx.fillStyle='rgba(255,255,255,.9)';[[.15,.18,1],[.6,.12,.8],[.85,.3,1.1],[.35,.32,.7]].forEach(([x,y,s])=>{const X=((x*W-t*12*s)%(W+120)+W+120)%(W+120)-60,Y=y*H,r=22*s;cx.beginPath();cx.arc(X,Y,r,0,7);cx.arc(X+r,Y-r*.4,r*1.1,0,7);cx.arc(X+r*2,Y,r*.9,0,7);cx.fill()});
    const gy=H-GROUND();cx.fillStyle='#8fd8a0';cx.beginPath();cx.moveTo(-20,gy);for(let x=-20;x<=W+60;x+=40){const X=x-(t*15)%40;cx.lineTo(X,gy-40-Math.sin(X*.03)*18)}cx.lineTo(W+20,gy);cx.fill();
    const g=GAP(),pw=PW();for(const p of pipes){const grow=Math.min(1,(t-p.born)*3),off=(1-grow)*60;pipe(p.x,-4-off,p.top+4,pw,p.top-22-off);pipe(p.x,p.top+g+off,gy-p.top-g,pw,p.top+g+off)}
    cx.fillStyle='#ffd36b';cx.fillRect(-20,gy,W+40,GROUND()+20);cx.fillStyle='#7ed957';cx.fillRect(-20,gy,W+40,12);cx.fillStyle='#5cb83a';for(let x=-gx;x<W;x+=24){cx.beginPath();cx.moveTo(x,gy+12);cx.lineTo(x+12,gy+12);cx.lineTo(x+6,gy+20);cx.fill()}cx.fillStyle='#1a1440';cx.fillRect(-20,gy,W+40,3);
    const r=R(),bx=W*.3;trail.forEach(([x,y],i)=>{cx.fillStyle=`rgba(255,255,255,${i/trail.length*.35})`;cx.beginPath();cx.arc(x-(trail.length-i)*6,y,r*.4*i/trail.length,0,7);cx.fill()});
    cx.save();cx.translate(bx,bird.y);cx.rotate(state==='dead'?Math.min(1.6,bird.v/(H*.6)):Math.max(-.5,Math.min(1.3,bird.v/(H*1.1))));cx.scale(1-squash*.18,1+squash*.2);cx.strokeStyle='#1a1440';cx.lineWidth=3;
    const bg=cx.createRadialGradient(-r*.3,-r*.4,r*.1,0,0,r);bg.addColorStop(0,'#fff27a');bg.addColorStop(1,'#ffb300');cx.fillStyle=bg;cx.beginPath();cx.arc(0,0,r,0,7);cx.fill();cx.stroke();
    const wing=state==='play'?Math.sin(t*28)*r*.35:Math.sin(t*8)*r*.2;cx.fillStyle='#fff';cx.beginPath();cx.ellipse(-r*.25,r*.1+wing,r*.5,r*.3,-.2,0,7);cx.fill();cx.stroke();
    cx.beginPath();cx.arc(r*.42,-r*.3,r*.36,0,7);cx.fill();cx.stroke();
    if(state==='dead'){cx.lineWidth=2.5;cx.beginPath();cx.moveTo(r*.3,-r*.42);cx.lineTo(r*.54,-r*.18);cx.moveTo(r*.54,-r*.42);cx.lineTo(r*.3,-r*.18);cx.stroke()}else{cx.fillStyle='#1a1440';cx.beginPath();cx.arc(r*.52,-r*.3,r*.15,0,7);cx.fill()}
    cx.fillStyle='#ff5a3c';cx.lineWidth=3;cx.beginPath();cx.moveTo(r*.65,r*.02);cx.lineTo(r*1.45,r*.2);cx.lineTo(r*.65,r*.45);cx.closePath();cx.fill();cx.stroke();cx.restore();
    if(state==='ready'){const b=1+Math.sin(t*4)*.06;label(cx,W/2,H*.26,'Tap to fly!',36*b,'#ffd23f');const hy=H*.62-Math.abs(Math.sin(t*3))*14;cx.fillStyle='#fff';cx.strokeStyle='#1a1440';cx.lineWidth=3;rr(cx,W/2-14,hy,28,40,12);cx.fill();cx.stroke();rr(cx,W/2-5,hy-24,10,28,5);cx.fill();cx.stroke()}
    else label(cx,W/2,H*.14,String(score),64*(1+Math.max(0,1-(t-lastHit)*4)*.25));
    cx.restore();if(white){cx.fillStyle=`rgba(255,255,255,${white*.8})`;cx.fillRect(0,0,W,H)}}
  function loop(ts){const dt=Math.min(.033,(ts-last)/1000||0);last=ts;step(dt);draw();raf=requestAnimationFrame(loop)}
  cv.addEventListener('pointerdown',e=>{e.preventDefault();flap()});
  const ro=new ResizeObserver(size);ro.observe(st);size();raf=requestAnimationFrame(loop);
  return{key:k=>(k===' '||k==='ArrowUp'||k==='w')&&flap(),stop(){cancelAnimationFrame(raf);ro.disconnect()}};
}

/* ---------- Memory ---------- */
const SYM=[['#ff3b5c','<circle cx="20" cy="20" r="14"/>'],['#2f7bff','<rect x="7" y="7" width="26" height="26" rx="6"/>'],['#1fd08f','<path d="M20 5l16 28H4z"/>'],['#ffc21a','<path d="M20 3l5 11 12 1-9 8 3 12-11-7-11 7 3-12-9-8 12-1z"/>'],['#ff5fc8','<path d="M20 35S4 25 4 14a8 8 0 0 1 16-3 8 8 0 0 1 16 3c0 11-16 21-16 21z"/>'],['#a259ff','<path d="M20 3l15 17-15 17L5 20z"/>'],['#ff7a1a','<path d="M26 4a16 16 0 1 0 10 25A13 13 0 0 1 26 4z"/>'],['#19c6e6','<path d="M23 3L8 22h10l-3 15 17-21H21z"/>']];
function gMemo(st,api){
  st.innerHTML='<div class="px"></div>';const el=st.firstChild;
  const deck=shuffle([0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7]);let first=null,lock=false,moves=0,done=0;
  el.innerHTML=deck.map((s,i)=>{const col=i%4,row=i>>2;return `<button class="cd" data-i="${i}" aria-label="Card" style="--k:${i};--dx:${(1.5-col)*110}%;--dy:${(1.5-row)*110}%"><div class="in"><div class="fa bk"><svg viewBox="0 0 40 40" fill="#ffd23f" stroke="#1a1440" stroke-width="2.5" stroke-linejoin="round"><use href="#star"/></svg></div><div class="fa fr"><svg viewBox="0 0 40 40"><g fill="${SYM[s][0]}" stroke="#1a1440" stroke-width="2.5" stroke-linejoin="round">${SYM[s][1]}</g><g fill="url(#gl)">${SYM[s][1]}</g></svg></div></div></button>`}).join('');
  const re=(x,c)=>{x.style.animation='none';void x.offsetWidth;x.style.animation='';x.classList.add(c)};
  el.addEventListener('click',e=>{const c=e.target.closest('.cd');if(!c||lock||c.classList.contains('o'))return;c.classList.add('o');
    if(first==null){first=c;return}moves++;api.score(moves);const a=first;first=null;
    if(deck[a.dataset.i]===deck[c.dataset.i]){setTimeout(()=>[a,c].forEach(x=>{re(x,'ok');const q=x.getBoundingClientRect();burst(q.left+q.width/2,q.top+q.height/2,SYM[deck[x.dataset.i]][0],10,1)}),350);done+=2;if(done===16)setTimeout(()=>{[...el.children].forEach((x,k)=>x.animate([{transform:'none'},{transform:'translateY(-18px) rotate(8deg)'},{transform:'none'}],{duration:450,delay:k*40}));setTimeout(()=>api.over(moves,'You found every pair.'),900)},500)}
    else{lock=true;setTimeout(()=>[a,c].forEach(x=>re(x,'bad')),420);setTimeout(()=>{a.classList.remove('o','bad');c.classList.remove('o','bad');lock=false},900)}});
  api.score(0);return{};
}

/* ---------- posters ---------- */
const blk=(x,y,s,c)=>`<rect x="${x}" y="${y}" width="${s}" height="${s}" rx="${s*.22}" fill="${c}" stroke="#1a1440" stroke-width="1.6"/><rect x="${x+1}" y="${y+1}" width="${s-2}" height="${s-2}" rx="${s*.2}" fill="url(#gl)"/><ellipse cx="${x+s*.3}" cy="${y+s*.25}" rx="${s*.14}" ry="${s*.09}" fill="#fff" opacity=".7"/>`;
const tube=(x,cs)=>cs.map((c,k)=>`<rect x="${x+2}" y="${112-k*16}" width="16" height="16" fill="${c}"/><rect x="${x+2}" y="${112-k*16}" width="16" height="16" fill="url(#glh)"/>`).join('')+`<path d="M${x} 50V120a10 10 0 0 0 20 0V50" fill="rgba(255,255,255,.12)" stroke="#fff" stroke-width="2.5"/><rect x="${x-3}" y="47" width="26" height="4" rx="2" fill="#fff"/><rect x="${x+4}" y="56" width="3" height="56" rx="1.5" fill="#fff" opacity=".5"/>`;
const mjT=(x,y,f,s=1)=>`<g transform="translate(${x} ${y}) scale(${s})"><rect x="4" y="4" width="30" height="40" rx="5" fill="#1f9a78" stroke="#0d4a3a" stroke-width="1.5"/><rect width="30" height="40" rx="5" fill="url(#ivory)" stroke="#cdbf95" stroke-width="1.2"/><g transform="translate(1.8 2.4) scale(.88)">${mjFace(f)}</g></g>`;
const ART={
 blocks:'<rect width="120" height="160" fill="url(#bK)"/><rect x="10" y="20" width="100" height="100" rx="10" fill="rgba(8,12,60,.5)" stroke="rgba(255,255,255,.25)" stroke-width="2"/>'+[...Array(36)].map((_,i)=>{const x=i%6,y=i/6|0,f=[0,1,2,3,4,5,6,7,10,11,12,13,18,19,24,25,26,30,31].includes(i);return f?blk(14+x*15.5,24+y*15.5,14.5,PAL[(x+y*2)%8]):`<rect x="${14+x*15.5}" y="${24+y*15.5}" width="14.5" height="14.5" rx="3" fill="rgba(255,255,255,.07)"/>`}).join('')+blk(64,124,15,'#ffc21a')+blk(80,124,15,'#ffc21a')+blk(48,124,15,'#ffc21a')+blk(64,140,15,'#ffc21a'),
 water:'<rect width="120" height="160" fill="url(#bV)"/><circle cx="90" cy="30" r="40" fill="#fff" opacity=".07"/>'+tube(12,['#ff3b5c','#2f7bff','#ffc21a','#2f7bff'])+tube(38,['#1fd08f','#1fd08f','#ff3b5c'])+tube(64,['#ffc21a','#ffc21a','#ff3b5c','#2f7bff'])+tube(90,['#1fd08f']),
 parking:'<rect width="120" height="160" fill="url(#bA)"/><rect x="6" y="14" width="108" height="120" rx="8" fill="#3a3f50" stroke="#ffcc33" stroke-width="4"/><g stroke="rgba(255,255,255,.18)" stroke-width="1.5"><path d="M6 54h108M6 94h108M42 14v120M78 14v120"/></g>'+`<g transform="translate(12 22) scale(.55)"><g transform="translate(80 0) rotate(90)">${carSVG('#ff3b5c')}</g></g><g transform="translate(84 18) scale(.55)">${carSVG('#ffc21a')}</g><g transform="translate(60 64) scale(.55)"><g transform="translate(40 80) rotate(180)">${carSVG('#1fd08f')}</g></g><g transform="translate(14 100) scale(.55)"><g transform="translate(0 40) rotate(-90)">${carSVG('#2f7bff')}</g></g>`,
 mahjong:'<rect width="120" height="160" fill="url(#bM)"/><rect x="8" y="10" width="104" height="36" rx="8" fill="#6a3818" stroke="#2a1405" stroke-width="2.5"/>'+[0,1,2,3].map(k=>`<rect x="${13+k*25}" y="14" width="22" height="28" rx="4" fill="rgba(0,0,0,.35)"/>`).join('')+mjT(14,15,31,.7)+mjT(39,15,31,.7)+mjT(64,15,13,.7)+mjT(14,56,13,.95)+mjT(48,52,4,.95)+mjT(82,56,32,.95)+mjT(30,92,4,.95)+mjT(64,92,27,.95),
 crowd:'<rect width="120" height="160" fill="url(#bB)"/><path d="M0 50q30-14 60-4t60-2v116H0z" fill="#8fd16f"/><rect y="52" width="120" height="108" fill="#5cb84a"/><path d="M52 52h16l40 108H12z" fill="#c9cfe0"/><path d="M52 52l-40 108h-6l44-108zM68 52l40 108h6L70 52z" fill="#ff3b5c"/><g stroke-width="3"><rect x="22" y="70" width="36" height="26" fill="rgba(110,190,255,.85)" stroke="#1d4fd0"/><rect x="62" y="70" width="36" height="26" fill="rgba(255,130,140,.85)" stroke="#c8203f"/></g><text x="40" y="89" font-family="Lilita One,sans-serif" font-size="15" fill="#fff" stroke="#1a1440" stroke-width="3" paint-order="stroke" text-anchor="middle">×2</text><text x="80" y="89" font-family="Lilita One,sans-serif" font-size="15" fill="#fff" stroke="#1a1440" stroke-width="3" paint-order="stroke" text-anchor="middle">−8</text><g stroke="#1a1440" stroke-width="1">'+[...Array(18)].map((_,i)=>{const a=i*2.4,r=3.4*Math.sqrt(i),x=(46+Math.cos(a)*r*1.5).toFixed(1),y=(122+Math.sin(a)*r*.8).toFixed(1);return `<rect x="${x-2.6}" y="${y-3}" width="5.2" height="6" rx="2" fill="#2f7bff"/><circle cx="${x}" cy="${y-5}" r="2.2" fill="#ffd9b8"/>`}).join('')+'</g>',
 '2048':'<rect width="120" height="160" fill="url(#b2)"/>'+blk(14,26,44,'#fff3dc')+blk(62,26,44,'#ff5a5f')+blk(14,74,44,'#ffb300')+blk(62,74,44,'#a463ff')+'<g font-family="Lilita One,sans-serif" text-anchor="middle" fill="#fff" stroke="#5a1f00" stroke-width="3" paint-order="stroke"><text x="36" y="58" font-size="26" fill="#8a4b1c" stroke="none">2</text><text x="84" y="58" font-size="24">32</text><text x="36" y="105" font-size="20">256</text><text x="84" y="105" font-size="17">2048</text></g>',
 snake:'<rect width="120" height="160" fill="url(#bH)"/>'+[...Array(48)].map((_,i)=>(i+(i/6|0))%2?`<rect x="${6+(i%6)*18}" y="${16+(i/6|0)*16}" width="18" height="16" fill="#fff" opacity=".08"/>`:'').join('')+'<path d="M20 120H60V70H96V40" fill="none" stroke="#1a1440" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/><path d="M20 120H60V70H96V40" fill="none" stroke="#ff8a1a" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/><path d="M19 117H58V67H93V40" fill="none" stroke="#ffb04d" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/><circle cx="96" cy="38" r="10" fill="#ff8a1a" stroke="#1a1440" stroke-width="2.5"/><circle cx="92" cy="35" r="3.5" fill="#fff" stroke="#1a1440" stroke-width="1.5"/><circle cx="100" cy="35" r="3.5" fill="#fff" stroke="#1a1440" stroke-width="1.5"/><circle cx="92" cy="34" r="1.6" fill="#1a1440"/><circle cx="100" cy="34" r="1.6" fill="#1a1440"/><circle cx="34" cy="50" r="10" fill="#e0182d" stroke="#1a1440" stroke-width="2.5"/><circle cx="31" cy="47" r="3" fill="#fff" opacity=".6"/><ellipse cx="38" cy="39" rx="5" ry="2.5" fill="#2fae3f"/>',
 birdie:'<rect width="120" height="160" fill="url(#bB)"/><path d="M0 120q20-20 40-6t40-10 40 6v50H0z" fill="#8fd8a0"/><g stroke="#1a1440" stroke-width="2.5"><rect x="80" y="-4" width="24" height="56" fill="#3fd16a"/><rect x="76" y="44" width="32" height="12" rx="3" fill="#6fe58a"/><rect x="80" y="100" width="24" height="40" fill="#3fd16a"/><rect x="76" y="96" width="32" height="12" rx="3" fill="#6fe58a"/></g><rect y="132" width="120" height="28" fill="#ffd36b"/><rect y="132" width="120" height="6" fill="#7ed957"/><g stroke="#1a1440" stroke-width="2.5"><circle cx="42" cy="76" r="16" fill="#ffc21a"/><ellipse cx="36" cy="80" rx="8" ry="5" fill="#fff"/><circle cx="49" cy="70" r="6" fill="#fff"/><path d="M54 76l13 3-13 5z" fill="#ff5a3c"/></g><circle cx="51" cy="70" r="2.5" fill="#1a1440"/>',
 memory:'<rect width="120" height="160" fill="url(#bX)"/><g transform="rotate(-10 40 80)"><rect x="16" y="40" width="44" height="62" rx="8" fill="#5a3be0" stroke="#fff" stroke-width="3"/><path d="M38 58l4 9 10 1-7 6 2 10-9-5-9 5 2-10-7-6 10-1z" fill="#ffd23f" stroke="#1a1440" stroke-width="1.5"/></g><g transform="rotate(8 80 84)"><rect x="58" y="52" width="44" height="62" rx="8" fill="#fff" stroke="#fff" stroke-width="3"/><path d="M80 100s-14-9-14-18a7 7 0 0 1 14-3 7 7 0 0 1 14 3c0 9-14 18-14 18z" fill="#ff5fc8" stroke="#1a1440" stroke-width="2"/></g>'
};



export const BG={'blocks': 'radial-gradient(120% 80% at 50% 0%,#4a6cff,#1b237a 60%,#0d1350)', 'water': 'radial-gradient(120% 80% at 50% 10%,#22c1c3,#0b4b5c 60%,#06262f)', 'parking': 'linear-gradient(#6a7590,#2b303e)', 'mahjong': 'radial-gradient(120% 80% at 50% 0%,#2fbf8f,#0e5a48 60%,#06352a)', 'crowd': '#4fb2ff', '2048': 'radial-gradient(120% 80% at 50% 0%,#ffc56b,#ff7a3d 60%,#e2492a)', 'snake': 'radial-gradient(120% 80% at 50% 0%,#7fd858,#2f8a3c 70%)', 'birdie': '#3fa9ff', 'memory': 'radial-gradient(120% 80% at 50% 0%,#ff6fb1,#8e1f6b 70%)'};
export const RUN={blocks:gBlocks,water:gWater,parking:gCars,mahjong:gMahjong,crowd:gGates,'2048':g2048,snake:gSnake,birdie:gFlappy,memory:gMemo};
export function posterURL(id){const defs=DEFS.replace('<svg width="0" height="0" style="position:absolute" aria-hidden="true">','').replace('</svg>','');return 'data:image/svg+xml;charset=utf-8,'+encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 160" preserveAspectRatio="xMidYMid slice">${defs}${ART[id]}</svg>`).replace(/'/g,'%27')}
export function mountClassic(id,stage,api){ensureClassic();const w=document.createElement('div');w.className='cl';w.style.background=BG[id];stage.append(w);
  let alive=true;const a={score(n){if(!alive)return;api.score(n);const e=document.getElementById('left');if(e&&!RM)e.animate([{transform:'scale(1.4)',color:'#ffd23f'},{transform:'scale(1)'}],{duration:260,easing:'cubic-bezier(.3,1.6,.5,1)'})},
    over:(n,m)=>{if(alive)api.over(n,m)},level:(n,m,next,s)=>{if(!alive)return;confetti();api.level(n,m,next,s)},restart:()=>{if(alive)api.restart()}};
  const inst=RUN[id](w,a)||{};return{stop(){alive=false;inst.stop?.();w.remove();document.querySelectorAll('.ghost,.ft').forEach(e=>e.remove())},key:inst.key?k=>inst.key(k):undefined}}
export { floatText, confetti, burst, shake as shakeEl }
