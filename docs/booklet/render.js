// Renders booklet.html to the PDF booklet (and a PNG preview of each page into preview/ when given --preview).
// Usage: python3 build.py && node render.js [--preview]
const path = require('node:path');
const fs = require('node:fs');
const { chromium } = require('playwright');

(async () => {
  const dir = __dirname;
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1123, height: 794 } });
  await page.goto('file://' + path.join(dir, 'booklet.html'), { waitUntil: 'networkidle' });
  await page.evaluate(() => document.fonts.ready);
  await page.pdf({ path: path.join(dir, 'Nahhal-Kuwait-Booklet.pdf'), format: 'A4', landscape: true, printBackground: true, preferCSSPageSize: true });
  if (process.argv.includes('--preview')) {
    fs.mkdirSync(path.join(dir, 'preview'), { recursive: true });
    const pages = await page.$$('.page');
    for (let i = 0; i < pages.length; i++) await pages[i].screenshot({ path: path.join(dir, 'preview', `p${String(i + 1).padStart(2, '0')}.png`) });
  }
  const fonts = await page.evaluate(() => [...document.fonts].filter((f) => f.status === 'loaded').map((f) => f.family));
  console.log('fonts loaded:', [...new Set(fonts)].join(', '));
  await browser.close();
})();
