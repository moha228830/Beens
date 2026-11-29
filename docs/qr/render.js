// python3 build.py && node render.js  ->  Scan-Me-Nahalkw.pdf, plus a PNG preview of each page in preview/
const path = require('node:path');
const fs = require('node:fs');
const { chromium } = require('playwright');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1000, height: 1300 } });
  await page.goto('file://' + path.join(__dirname, 'scan-me.html'), { waitUntil: 'networkidle' });
  await page.evaluate(() => document.fonts.ready);
  await page.pdf({ path: path.join(__dirname, 'Scan-Me-Nahalkw.pdf'), printBackground: true, preferCSSPageSize: true });
  fs.mkdirSync(path.join(__dirname, 'preview'), { recursive: true });
  const pages = await page.$$('.page');
  for (let i = 0; i < pages.length; i++) await pages[i].screenshot({ path: path.join(__dirname, 'preview', `p${i + 1}.png`) });
  await browser.close();
})();
