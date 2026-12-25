// node render.js <svgDir> <assetCatalog>: turns the bird and icon SVGs into the app's asset catalog.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const [, , src, cat] = process.argv;
const info = { author: 'xcode', version: 1 };
const write = (p, o) => fs.writeFileSync(p, JSON.stringify(o, null, 2) + '\n');
(async () => {
  const ids = JSON.parse(fs.readFileSync(path.join(src, 'ids.json')));
  const birds = path.join(cat, 'Birds'); fs.mkdirSync(birds, { recursive: true });
  write(path.join(cat, 'Contents.json'), { info }); write(path.join(birds, 'Contents.json'), { info });
  const jobs = [];
  for (const id of ids) for (const pose of ['idle', 'sing', 'sleep']) for (const [suffix, px] of [['', 480], ['-small', 208]]) {
    if (pose === 'sleep' && !suffix) continue;
    const name = `${id}-${pose}${suffix}`, dir = path.join(birds, name + '.imageset');
    fs.mkdirSync(dir, { recursive: true });
    write(path.join(dir, 'Contents.json'), { images: [{ filename: name + '.png', idiom: 'universal' }], info });
    jobs.push([path.join(src, `${id}-${pose}.svg`), path.join(dir, name + '.png'), px, true]);
  }
  const icon = path.join(cat, 'AppIcon.appiconset'); fs.mkdirSync(icon, { recursive: true });
  const lum = v => ({ appearances: [{ appearance: 'luminosity', value: v }] });
  write(path.join(icon, 'Contents.json'), { images: ['light', 'dark', 'tinted'].map(m => ({ ...(m === 'light' ? {} : lum(m)), filename: `icon-${m}.png`, idiom: 'universal', platform: 'ios', size: '1024x1024' })), info });
  for (const m of ['light', 'dark', 'tinted']) jobs.push([path.join(src, `icon-${m}.svg`), path.join(icon, `icon-${m}.png`), 1024, false]);
  const browser = await chromium.launch();
  await Promise.all([0, 1, 2, 3].map(async w => {
    const page = await browser.newPage();
    for (let i = w; i < jobs.length; i += 4) {
      const [svg, out, px, clear] = jobs[i];
      await page.setViewportSize({ width: px, height: px });
      await page.setContent(`<style>*{margin:0}svg{display:block;width:${px}px;height:${px}px}</style>` + fs.readFileSync(svg, 'utf8'));
      await page.screenshot({ path: out, omitBackground: clear });
    }
  }));
  await browser.close(); console.log(jobs.length, 'images');
})();
