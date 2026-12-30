// Schminke ueberarbeiten: Gesicht gerade von vorne in ein Canvas holen, dort malen,
// per Fragment-Shader ueber die Ortskoordinaten zurueck in die UV-Textur backen.
import * as T from 'three'; import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
const BOX=[-0.12,0.12,-0.13,0.23], K=2, W=1000*K, H=1500*K;            // Masse unten in 1000x1500
const cv=(w=W,h=H)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c};
const ctx=c=>c.getContext('2d',{willReadFrequently:true});
function rand(s){return()=>(s=Math.imul(s^s>>>15,1|s)+0x6D2B79F5|0,((s^s>>>14)>>>0)/4294967296)}

window.schminke=async b64=>{
  const buf=Uint8Array.from(atob(b64),c=>c.charCodeAt(0)).buffer;
  const g=await new GLTFLoader().parseAsync(buf,''); let m; g.scene.updateMatrixWorld(true); g.scene.traverse(o=>{if(o.isMesh)m=o});
  m.geometry.applyMatrix4(m.matrixWorld);
  const map=m.material.map, N=map.image.width; map.colorSpace=T.NoColorSpace; map.needsUpdate=true;
  const r=new T.WebGLRenderer(); const s=new T.Scene();
  const cam=new T.OrthographicCamera(BOX[0],BOX[1],BOX[3],BOX[2],.01,5); cam.position.z=2;
  const mesh=new T.Mesh(m.geometry); mesh.frustumCulled=false; s.add(mesh);
  const pass=(vs,fs,u,w,h,typ)=>{const rt=new T.WebGLRenderTarget(w,h,{type:typ,minFilter:T.NearestFilter,magFilter:T.NearestFilter});
    mesh.material=new T.ShaderMaterial({vertexShader:vs,fragmentShader:fs,uniforms:u,side:T.DoubleSide});
    r.setRenderTarget(rt); r.setClearColor(0,0); r.clear(); r.render(s,cam); return rt};
  const lies=(rt,w,h)=>{const a=new Uint8Array(w*h*4);r.readRenderTargetPixels(rt,0,0,w,h,a);return a};
  const VF='varying vec2 u;varying vec3 p;void main(){u=uv;p=position;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}';
  const a=lies(pass(VF,'uniform sampler2D t;varying vec2 u;void main(){gl_FragColor=vec4(texture2D(t,u).rgb,1.);}',{t:{value:map}},W,H,T.UnsignedByteType),W,H);
  const tiefe=pass(VF,'varying vec3 p;void main(){gl_FragColor=vec4(p,1.);}',{},W,H,T.FloatType);
  // --- Vorderansicht als Canvas
  const vorn=cv(), vx=ctx(vorn), id=vx.createImageData(W,H);
  for(let y=0;y<H;y++) id.data.set(a.subarray((H-1-y)*W*4,(H-y)*W*4),y*W*4);
  vx.putImageData(id,0,0); const O=id.data;
  // Haare/Haut-Maske: dort bleibt alles, wie es ist
  const haar=cv(), hx=ctx(haar), hd=hx.createImageData(W,H);
  for(let i=0;i<O.length;i+=4){const warm=O[i]-O[i+2]; hd.data[i+3]=(warm>24&&O[i+1]-O[i+2]>9&&O[i]<150)||O[i+3]==0||(O[i]<70&&warm>14&&O[i+1]>O[i+2]+5)?255:0}
  hx.putImageData(hd,0,0);
  // --- 1. alten Mund entfernen: Loch mit umgebendem Weiss glatt fuellen (Laplace), klein gerechnet
  const w=250,h=375,kl=cv(w,h),kx=ctx(kl); kx.imageSmoothingQuality='high'; kx.drawImage(vorn,0,0,w,h); const kd=kx.getImageData(0,0,w,h);
  let loch=new Uint8Array(w*h);
  for(let y=252;y<334;y++)for(let x=40;x<224;x++){const i=(y*w+x)*4,L=(kd.data[i]+kd.data[i+1]+kd.data[i+2])/3,rot=kd.data[i]-kd.data[i+1];
    if(y<262&&!(x>104&&x<178&&y>253))continue; if(y>297&&(x<74||x>188))continue; if(L<186||rot>16)loch[y*w+x]=1}
  for(let k=0;k<7;k++){const n=loch.slice();for(let y=253;y<341;y++)for(let x=38;x<228;x++){if(y>300&&(x<72||x>190)||y>326&&(x<76||x>184)||(kd.data[(y*w+x)*4]-kd.data[(y*w+x)*4+2]>22&&y>300))continue;const i=y*w+x;if(loch[i-1]||loch[i+1]||loch[i-w]||loch[i+w])n[i]=1}loch=n}
  const F=new Float32Array(w*h*3); for(let i=0;i<w*h;i++)for(let c=0;c<3;c++)F[i*3+c]=loch[i]?205:kd.data[i*4+c];
  for(let k=0;k<1500;k++)for(let i=w;i<w*h-w;i++)if(loch[i])for(let c=0;c<3;c++){const j=i*3+c,z=(F[j-3]+F[j+3]+F[j-w*3]+F[j+w*3])/4;F[j]+=1.7*(z-F[j])}
  const fk=cv(w,h),fx=ctx(fk),fd=fx.createImageData(w,h); for(let i=0;i<w*h;i++){for(let c=0;c<3;c++)fd.data[i*4+c]=F[i*3+c];fd.data[i*4+3]=255} fx.putImageData(fd,0,0);
  const mk=cv(w,h),mx=ctx(mk),md=mx.createImageData(w,h); for(let i=0;i<w*h;i++)md.data[i*4+3]=loch[i]*255; mx.putImageData(md,0,0);
  const flick=cv(),lx=ctx(flick); lx.filter='blur(5px)'; lx.drawImage(mk,0,0,W,H); lx.filter='none'; lx.globalCompositeOperation='source-in'; lx.drawImage(fk,0,0,W,H);
  const neu=cv(), n=ctx(neu); n.drawImage(vorn,0,0); n.drawImage(flick,0,0);
  const malen=(f,blur,op='source-over',al=1)=>{const c=cv(),q=ctx(c);q.scale(K,K);f(q);n.save();n.globalCompositeOperation=op;n.globalAlpha=al;n.filter=blur?`blur(${blur*K}px)`:'none';n.drawImage(c,0,0);n.restore()};
  // --- 2. weicher Rauch: Radialverlaeufe, dazu die Schminke selbst verwischt (vor dem neuen Mund)
  const rauch=(q,x,y,rx,ry,al)=>{q.save();q.translate(x,y);q.scale(rx,ry);const v=q.createRadialGradient(0,0,.30,0,0,1);v.addColorStop(0,`rgba(34,27,36,${al})`);v.addColorStop(.55,`rgba(44,35,46,${al*.42})`);v.addColorStop(1,'rgba(60,48,62,0)');q.fillStyle=v;q.fillRect(-1,-1,2,2);q.restore()};
  // dunkle Schminke der Augen als Maske
  const dk=cv(),dx=ctx(dk),dd=dx.createImageData(W,H);
  for(let y=200*K;y<1062*K;y++)for(let x=95*K;x<930*K;x++){const i=(y*W+x)*4,L=(O[i]+O[i+1]+O[i+2])/3; if(hd.data[i+3]&&(x>870*K||x<112*K||y<330*K))continue; if(x>780*K&&y<490*K||x>420*K&&x<715*K&&y>980*K)continue; dd.data[i]=36;dd.data[i+1]=29;dd.data[i+2]=38;dd.data[i+3]=Math.max(0,Math.min(255,(92-L)*5))}
  // Augaepfel nicht mitverwischen
  dx.putImageData(dd,0,0);
  const wisch=(b,al,dy=0)=>{n.save();n.filter=`blur(${b*K}px)`;n.globalAlpha=al;n.drawImage(dk,0,dy*K);n.restore()};
  wisch(24,.42,8); wisch(10,.42,3); wisch(4,.35);
  malen(q=>{q.fillStyle='#221b24';q.beginPath();q.moveTo(288,930);q.quadraticCurveTo(290,1000,281,1052);q.quadraticCurveTo(304,1000,314,930);q.fill()},4,'source-over',.85);
  malen(q=>{rauch(q,305,705,185,165,.34);rauch(q,752,695,180,160,.32);
    rauch(q,328,275,42,95,.42);rauch(q,292,1015,48,85,.42);rauch(q,752,945,42,105,.42)},6);
  // Spitzen weich auslaufen lassen: dort das Bild selbst weichzeichnen, runde weiche Maske
  const weich=(x,y,rx,ry,b)=>{const c=cv(),q=ctx(c);q.filter=`blur(${b*K}px)`;q.drawImage(neu,0,0);q.filter='none';q.globalCompositeOperation='destination-in';q.scale(K,K);q.translate(x,y);q.scale(rx,ry);const v=q.createRadialGradient(0,0,.35,0,0,1);v.addColorStop(0,'#000');v.addColorStop(1,'transparent');q.fillStyle=v;q.fillRect(-1e3,-1e3,2e3,2e3);n.drawImage(c,0,0)};
  weich(328,270,55,85,8);weich(288,1000,60,75,9);weich(752,950,50,85,8);
  // Augaepfel klar zuruecklegen
  {const c=cv(),q=ctx(c);q.drawImage(vorn,0,0);q.globalCompositeOperation='destination-in';q.filter=`blur(${6*K}px)`;q.fillStyle='#000';q.beginPath();q.ellipse(310*K,688*K,52*K,40*K,0,0,7);q.ellipse(738*K,682*K,70*K,40*K,0,0,7);q.fill();n.drawImage(c,0,0)}
  // --- 3. neuer Mund: gerade, gespiegelt um die Gesichtsmitte
  const MX=520,MY=1108,B=146, sp=f=>q=>{for(const z of[1,-1]){q.save();q.translate(MX,MY);q.scale(z,1);f(q);q.restore()}};
  const lippe=(q,d=0)=>{q.beginPath();q.moveTo(-1,-50-d);q.bezierCurveTo(20,-55-d,40,-58-d,58,-55-d);q.bezierCurveTo(92,-49-d,120,-22-d*.6,B+d,2);q.bezierCurveTo(122,34+d*.8,76,55+d,-1,57+d);q.closePath()};
  const linie=q=>{q.beginPath();q.moveTo(B-34,-5);q.bezierCurveTo(170,5,230,3,280,-7);q.quadraticCurveTo(318,-15,342,-32);q.quadraticCurveTo(318,-4,282,5);q.bezierCurveTo(230,17,170,17,B-34,13);q.closePath()};
  const tropf=(q,x,y,b,l)=>{q.beginPath();q.moveTo(x-b,y);q.quadraticCurveTo(x-b*.35,y+l*.4,x,y+l);q.quadraticCurveTo(x+b*.35,y+l*.4,x+b,y);q.closePath();q.fill()};
  const tropfen=q=>{tropf(q,0,50,17,150);tropf(q,96,36,10,66);tropf(q,196,8,6,165);tropf(q,326,-14,4.5,80)};
  // Rauch um Mund und Linien
  malen(sp(q=>{q.fillStyle=q.strokeStyle='#2a1c22';lippe(q,6);q.fill();linie(q);q.lineWidth=10;q.fill();q.stroke();tropfen(q)}),17,'source-over',.50);
  malen(sp(q=>{q.fillStyle='#3a141c';lippe(q,4);q.fill();linie(q);q.fill();tropfen(q)}),7,'source-over',.50);
  // Linien, Tropfen, Lippen
  malen(sp(q=>{q.fillStyle='rgba(40,24,30,.80)';tropfen(q)}),2.6);
  malen(sp(q=>{q.fillStyle='#2b1216';linie(q);q.fill()}),2.4,'source-over',.92);
  malen(sp(q=>{q.fillStyle='#17070a';lippe(q);q.fill()}),3.2);
  malen(sp(q=>{const v=q.createLinearGradient(0,-36,0,44);v.addColorStop(0,'#3d060c');v.addColorStop(.34,'#6b0914');v.addColorStop(.47,'#4a060d');v.addColorStop(.54,'#7a0a17');v.addColorStop(.8,'#6a0812');v.addColorStop(1,'#33050a');q.fillStyle=v;q.beginPath();q.moveTo(-1,-30);q.bezierCurveTo(20,-35,40,-37,56,-35);q.bezierCurveTo(88,-29,110,-13,128,2);q.bezierCurveTo(106,24,66,40,-1,42);q.closePath();q.fill()}),4.5);
  malen(sp(q=>{q.strokeStyle='#1c0508';q.lineWidth=4;q.beginPath();q.moveTo(-1,2);q.quadraticCurveTo(60,-1,132,3);q.stroke()}),2.2,'source-over',.75);
  malen(sp(q=>{q.fillStyle='#a8283a';q.beginPath();q.ellipse(36,22,46,6,0,0,7);q.fill()}),6,'source-over',.40);
  // feines Farbkorn, damit es gemalt wirkt, plus Aenderungsmaske
  const E=n.getImageData(0,0,W,H), e=E.data, rnd=rand(7), M=cv(), mq=ctx(M), mm=mq.createImageData(W,H);
  const hb=cv(),hq=ctx(hb);hq.filter=`blur(${5*K}px)`;hq.drawImage(haar,0,0);hq.filter='none';const hbd=hq.getImageData(0,0,W,H).data;
  for(let i=0;i<e.length;i+=4){const d=Math.max(Math.abs(e[i]-O[i]),Math.abs(e[i+1]-O[i+1]),Math.abs(e[i+2]-O[i+2]));
    const y=(i/4/W|0)/K,x=(i/4%W)/K; let mund=y>1005&&y<1400&&x>150&&x<900;
    const auge=y>520&&y<800&&x>190&&x<880; const frei=mund||auge?1:Math.max(0,1-hbd[i+3]/255*2.2); const k=(rnd()-.5)*5; for(let c=0;c<3;c++){e[i+c]+=k} mm.data[i]=mm.data[i+1]=mm.data[i+2]=Math.min(255,d*14)*frei;mm.data[i+3]=255}
  n.putImageData(E,0,0);mq.putImageData(mm,0,0);
  // --- 4. zurueck in die UV-Textur backen
  const tx=c=>{const t=new T.CanvasTexture(c);t.colorSpace=T.NoColorSpace;t.generateMipmaps=true;t.minFilter=T.LinearMipmapLinearFilter;return t};
  const U={t:{value:map},n:{value:tx(neu)},m:{value:tx(M)},z:{value:tiefe.texture},b:{value:new T.Vector4(BOX[0],BOX[2],BOX[1]-BOX[0],BOX[3]-BOX[2])}};
  const bk=lies(pass('varying vec2 u;varying vec3 p;void main(){u=uv;p=position;gl_Position=vec4(uv*2.-1.,0.,1.);}',
   `uniform sampler2D t,n,m,z;uniform vec4 b;varying vec2 u;varying vec3 p;void main(){vec3 o=texture2D(t,u).rgb;vec2 q=(p.xy-b.xy)/b.zw;float k=0.;
    if(all(greaterThan(q,vec2(0.)))&&all(lessThan(q,vec2(1.)))){k=texture2D(m,q).r*smoothstep(.012,.006,texture2D(z,q).z-p.z);
      vec3 no=normalize(cross(dFdx(p),dFdy(p)));k*=smoothstep(.03,.15,abs(no.z));}
    gl_FragColor=vec4(mix(o,texture2D(n,q).rgb,k),k>.004?1.:.5);}`,U,N,N,T.UnsignedByteType),N,N);
  const aus=cv(N,N),ax=ctx(aus); ax.drawImage(map.image,0,0); const ad=ax.getImageData(0,0,N,N),q=ad.data; let st=new Uint8Array(N*N),zahl=0;
  for(let i=0;i<N*N;i++){const A=bk[i*4+3]; if(A>200){for(let c=0;c<3;c++)q[i*4+c]=bk[i*4+c];st[i]=2;zahl++}else if(A>50)st[i]=1}
  // Rand der UV-Inseln 4 Pixel nach aussen ziehen, sonst blitzen Naehte
  for(let k=0;k<4;k++){const v=st.slice();for(let y=1;y<N-1;y++)for(let x=1;x<N-1;x++){const i=y*N+x;if(st[i])continue;let c0=0,S=[0,0,0];for(const j of[i-1,i+1,i-N,i+N,i-N-1,i-N+1,i+N-1,i+N+1])if(st[j]==2){c0++;for(let c=0;c<3;c++)S[c]+=q[j*4+c]}
    if(c0){for(let c=0;c<3;c++)q[i*4+c]=S[c]/c0;v[i]=2}}st=v}
  ax.putImageData(ad,0,0); return {png:aus.toDataURL('image/png').split(',')[1],zahl,vorn:neu.toDataURL('image/jpeg',.9).split(',')[1]};
};
