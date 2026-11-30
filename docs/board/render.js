// Renders board.html to the printable PDF (and PNG previews into preview/ with --preview).
// Usage: python3 build.py && node render.js [--preview]
const path = require('node:path');
const fs = require('node:fs');
const { chromium } = require('playwright');

(async () => {
  const dir = __dirname;
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1250, height: 1300 } });
  await page.goto('file://' + path.join(dir, 'board.html'), { waitUntil: 'networkidle' });
  await page.evaluate(() => document.fonts.ready);
  await page.pdf({ path: path.join(dir, 'Nahhal-Kuwait-Board.pdf'), printBackground: true, preferCSSPageSize: true });
  if (process.argv.includes('--preview')) {
    fs.mkdirSync(path.join(dir, 'preview'), { recursive: true });
    const sheets = await page.$$('.sheet');
    for (let i = 0; i < sheets.length; i++) await sheets[i].screenshot({ path: path.join(dir, 'preview', `s${String(i).padStart(2, '0')}.png`) });
  }
  // report any sheet whose content overflows its frame
  const over = await page.evaluate(() => [...document.querySelectorAll('.sheet')].map((s, i) => {
    const b = s.querySelector('.body') || s.querySelector('.t-in') || s.querySelector('.board');
    return b && b.scrollHeight > b.clientHeight + 2 ? i : null;
  }).filter((x) => x !== null));
  console.log('overflowing sheets:', JSON.stringify(over));
  await browser.close();
})();
