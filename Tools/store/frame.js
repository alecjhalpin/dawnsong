// Puts captions around raw simulator shots. usage: node frame.js <rawDir with iphone/ and ipad/> <outDir>
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const [raw, out] = process.argv.slice(2);
const font = fs.readFileSync(path.join(__dirname, 'fonts/source-serif-4-latin-wght-normal.woff2')).toString('base64');
const data = f => 'data:image/png;base64,' + fs.readFileSync(f).toString('base64');
const shots = [
  ['win', 'Solve the board. Hear it sing.', ['#1E4A43', '#3B7362'], '#FFF6E0'],
  ['duets', 'One answer. No guessing.', ['#74B4E4', '#D9EBDD'], '#17383A'],
  ['posts', 'New clues for queens fans', ['#F9CBA0', '#FCE8BE'], '#4A2A1C'],
  ['hint', 'Hints that explain why', ['#6E7FB5', '#D9BDCB'], '#141C36'],
  ['today', 'A new puzzle every morning', ['#7FC4C8', '#E9EBC4'], '#17383A'],
  ['lifelist', '27 real birds to find', ['#D9694F', '#FBD592'], '#3A1710'],
  ['habitats', 'Eight habitats, 360 boards', ['#3A3560', '#B07A8E'], '#FFF1E0'],
];
const devices = { iphone: { w: 1320, h: 2868, font: 124, top: 130, img: 1080, r: 128, b: 20, tag: 'iPhone' }, ipad: { w: 2064, h: 2752, font: 136, top: 120, img: 1660, r: 64, b: 24, tag: 'iPad' } };
(async () => {
  const browser = await chromium.launch();
  for (const [dev, d] of Object.entries(devices)) {
    fs.mkdirSync(out, { recursive: true });
    const page = await browser.newPage({ viewport: { width: d.w, height: d.h }, deviceScaleFactor: 1 });
    for (const [i, [name, title, bg, ink]] of shots.entries()) {
      const file = path.join(raw, dev, name + '.png');
      if (!fs.existsSync(file)) { console.log('missing', file); continue; }
      await page.setContent(`<style>@font-face{font-family:S;src:url(data:font/woff2;base64,${font});font-weight:200 900}
        *{margin:0;box-sizing:border-box}body{width:${d.w}px;height:${d.h}px;overflow:hidden;background:linear-gradient(${bg[0]},${bg[1]});display:flex;flex-direction:column;align-items:center}
        h1{font:700 ${d.font}px/1.08 S;color:${ink};text-align:center;text-wrap:balance;padding:${d.top}px 90px 0;height:${d.top + d.font * 2.16 + 70}px;display:flex;align-items:center;letter-spacing:-.015em}
        img{width:${d.img}px;border-radius:${d.r}px;border:${d.b}px solid #14202A;margin-top:40px;box-shadow:0 40px 90px rgba(10,20,30,.35)}</style>
        <h1><span>${title}</span></h1><img src="${data(file)}">`);
      await page.evaluate(() => Promise.all([document.fonts.ready, document.images[0].decode()]));
      await page.screenshot({ path: path.join(out, `${i + 1}_${d.tag}_${name}.png`) });
    }
  }
  await browser.close();
})();
