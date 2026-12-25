// Puts captions around raw simulator shots. usage: node frame.js <rawDir with iphone/ and ipad/> <outDir>
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const [raw, out] = process.argv.slice(2);
const font = fs.readFileSync(path.join(__dirname, 'fonts/source-serif-4-latin-wght-normal.woff2')).toString('base64');
const data = f => 'data:image/png;base64,' + fs.readFileSync(f).toString('base64');
// The last item is a note for shots that show paid content (App Review guideline 2.3.2).
const shots = [
  ['win', 'Solve the board. Hear it sing.', ['#1E4A43', '#3B7362'], '#FFF6E0'],
  ['duets', 'One answer. No guessing.', ['#74B4E4', '#D9EBDD'], '#17383A', 'Meadow boards are part of the one-time unlock'],
  ['posts', 'New clues for queens fans', ['#F9CBA0', '#FCE8BE'], '#4A2A1C', 'Marsh boards are part of the one-time unlock'],
  ['hint', 'Hints that explain why', ['#6E7FB5', '#D9BDCB'], '#141C36', 'Marsh boards are part of the one-time unlock'],
  ['today', 'A new puzzle every morning', ['#7FC4C8', '#E9EBC4'], '#17383A', 'Free every day. Endless boards need the unlock.'],
  ['lifelist', '27 real birds to find', ['#D9694F', '#FBD592'], '#3A1710', 'Some birds need the one-time unlock'],
  ['habitats', 'Eight habitats, 360 boards', ['#3A3560', '#B07A8E'], '#FFF1E0', 'Three are free. One purchase unlocks the rest.'],
];
const devices = { iphone: { w: 1320, h: 2868, font: 124, top: 110, img: 1040, note: 48, r: 128, b: 20, tag: 'iPhone' }, ipad: { w: 2064, h: 2752, font: 136, top: 110, img: 1620, note: 54, r: 64, b: 24, tag: 'iPad' } };
(async () => {
  const browser = await chromium.launch();
  for (const [dev, d] of Object.entries(devices)) {
    fs.mkdirSync(out, { recursive: true });
    const page = await browser.newPage({ viewport: { width: d.w, height: d.h }, deviceScaleFactor: 1 });
    for (const [i, [name, title, bg, ink, note = '']] of shots.entries()) {
      const file = path.join(raw, dev, name + '.png');
      if (!fs.existsSync(file)) { console.log('missing', file); continue; }
      await page.setContent(`<style>@font-face{font-family:S;src:url(data:font/woff2;base64,${font});font-weight:200 900}
        *{margin:0;box-sizing:border-box}body{width:${d.w}px;height:${d.h}px;overflow:hidden;background:linear-gradient(${bg[0]},${bg[1]});display:flex;flex-direction:column;align-items:center}
        h1{font:700 ${d.font}px/1.08 S;color:${ink};text-align:center;text-wrap:balance;padding:${d.top}px 90px 0;height:${d.top + d.font * 2.16 + 30}px;display:flex;align-items:center;letter-spacing:-.015em}
        p{font:600 ${d.note}px/1.3 S;color:${ink};height:${d.note * 1.3}px;margin-top:14px}
        img{width:${d.img}px;border-radius:${d.r}px;border:${d.b}px solid #14202A;margin-top:44px;box-shadow:0 40px 90px rgba(10,20,30,.35)}</style>
        <h1><span>${title}</span></h1><p>${note}</p><img src="${data(file)}">`);
      await page.evaluate(() => Promise.all([document.fonts.ready, document.images[0].decode()]));
      await page.screenshot({ path: path.join(out, `${i + 1}_${d.tag}_${name}.png`) });
    }
  }
  await browser.close();
})();
