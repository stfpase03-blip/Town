const {chromium}=require('playwright');const fs=require('fs');(async()=>{const [,,ein,aus]=process.argv;const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage();p.on('pageerror',e=>console.log(e.message));p.on('console',m=>console.log(m.text().slice(0,400)));
await p.setContent('<body></body>');await p.addScriptTag({path:__dirname+'/schminke.b.js'});const G=fs.readFileSync(ein);
const R=await p.evaluate(d=>schminke(d),G.toString('base64'));await b.close();console.log('geaenderte Texel',R.zahl);
const png=Buffer.from(R.png,'base64');fs.writeFileSync('neu_textur.png',png);fs.writeFileSync('neu_vorn.jpg',Buffer.from(R.vorn,'base64'));
// nur das Bild im GLB tauschen, Geometrie bleibt Byte fuer Byte gleich
const L=G.readUInt32LE(12),j=JSON.parse(G.slice(20,20+L)),B=G.slice(28+L);const iv=j.images[0].bufferView;let teile=[],o=0;
j.bufferViews.forEach((v,i)=>{let d=i==iv?png:B.slice(v.byteOffset||0,(v.byteOffset||0)+v.byteLength);v.byteOffset=o;v.byteLength=d.length;const pad=(4-d.length%4)%4;teile.push(d,Buffer.alloc(pad));o+=d.length+pad});j.buffers[0].byteLength=o;
let J=Buffer.from(JSON.stringify(j));J=Buffer.concat([J,Buffer.alloc((4-J.length%4)%4,32)]);const h=(n,t)=>{const x=Buffer.alloc(8);x.writeUInt32LE(n,0);x.write(t,4,'latin1');return x};
const K=Buffer.alloc(12);K.write('glTF');K.writeUInt32LE(2,4);K.writeUInt32LE(28+J.length+o,8);fs.writeFileSync(aus,Buffer.concat([K,h(J.length,'JSON'),J,h(o,'BIN\0'),...teile]))})()
