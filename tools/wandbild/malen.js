// node tools/wandbild/malen.js SCHRIFTORDNER -> texturen/wandbild.jpg
// Schriften (nur zum Malen, nicht im Spiel): Bangers, Sedgwick Ave Display (OFL), Permanent Marker (Apache 2.0) aus @fontsource
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  const b = await chromium.launch(), s = await b.newPage();
  s.on('console', m => console.log(m.text())); s.on('pageerror', e => console.log('Fehler', e.message));
  const t = fs.readFileSync(path.join(__dirname, 'malen.html'), 'utf8').replace(/url\(SCHRIFT\/(.*?)\)/g, (_, n) => 'url(data:font/woff2;base64,' + fs.readFileSync(path.join(process.argv[2], n)).toString('base64') + ')');
  await s.setContent(t);
  const d = await s.evaluate(() => los());
  fs.writeFileSync(path.join(__dirname, '../../texturen/wandbild.jpg'), Buffer.from(d.split(',')[1], 'base64'));
  await b.close();
})();
