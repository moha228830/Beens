# Builds scan-me.html: page 1 = 12 small "SCAN ME" QR cards to cut out, page 2 = one full-page QR. Then: node render.js
import io
import qrcode, qrcode.image.svg
from qrcode.constants import ERROR_CORRECT_H

URL = 'https://linktr.ee/Nahalkw'


def qr_svg():
    # High error correction, so the small bee in the middle never stops the code from scanning.
    q = qrcode.QRCode(error_correction=ERROR_CORRECT_H, border=1, image_factory=qrcode.image.svg.SvgPathImage)
    q.add_data(URL)
    q.make(fit=True)
    buf = io.BytesIO()
    q.make_image().save(buf)
    s = buf.getvalue().decode()
    return s[s.index('<svg'):]


QR = qr_svg()
CARD = f'<div class="card"><p class="scan">SCAN ME</p><div class="qr">{QR}<span class="bee">🐝</span></div><p class="url">linktr.ee/Nahalkw</p></div>'
PAGE1 = '<section class="page grid">' + CARD * 12 + '</section>'
PAGE2 = f'''<section class="page full"><p class="scan">SCAN ME</p><p class="ar">امسح الرمز</p>
<div class="qr">{QR}<span class="bee">🐝</span></div><p class="url">linktr.ee/Nahalkw</p><p class="brand">نحّال الكويت · كل نحلة لها مكان</p></section>'''

CSS = '''
@page { size: A4; margin: 0; }
* { box-sizing: border-box; }
body { margin: 0; font-family: Inter, Cairo, sans-serif; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
.page { width: 210mm; height: 297mm; break-after: page; overflow: hidden; }
.qr { position: relative; background: #fff; }
.qr svg { display: block; width: 100%; height: 100%; }
.bee { position: absolute; left: 50%; top: 50%; transform: translate(-50%, -50%); background: #fff; border-radius: 22%; display: grid; place-items: center; line-height: 1; }
.scan { margin: 0; font-weight: 900; letter-spacing: .08em; color: #1c2a44; }
.url { margin: 0; font-weight: 700; color: #b8760a; }
.grid { display: grid; grid-template-columns: repeat(3, 1fr); grid-template-rows: repeat(4, 1fr); padding: 8mm; }
.card { border: 0.4mm dashed #bbb; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 2mm; padding: 3mm; }
.card .scan { font-size: 15pt; background: #1c2a44; color: #fff; border-radius: 99px; padding: 1mm 5mm; }
.card .qr { width: 44mm; height: 44mm; border: 1.2mm solid #e39b17; border-radius: 3mm; padding: 1.5mm; }
.card .bee { width: 9mm; height: 9mm; font-size: 14pt; }
.card .url { font-size: 8.5pt; }
.full { display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 5mm; background: #fffdf8; }
.full .scan { font-size: 64pt; line-height: 1; }
.full .ar { margin: -2mm 0 2mm; font-family: Cairo; font-size: 22pt; font-weight: 900; color: #b8760a; }
.full .qr { width: 170mm; height: 170mm; border: 4mm solid #e39b17; border-radius: 8mm; padding: 5mm; box-shadow: 0 3mm 10mm rgb(28 42 68 / .15); }
.full .bee { width: 30mm; height: 30mm; font-size: 46pt; }
.full .url { font-size: 20pt; }
.full .brand { margin: 0; font-family: Cairo; font-size: 15pt; font-weight: 700; color: #5f6879; }
'''

with open('scan-me.html', 'w') as f:
    f.write('<!doctype html><html><head><meta charset="utf-8"><title>Scan me</title>'
            '<link href="https://fonts.googleapis.com/css2?family=Cairo:wght@700;900&family=Inter:wght@700;900&display=swap" rel="stylesheet">'
            f'<style>{CSS}</style></head><body>{PAGE1}{PAGE2}</body></html>')
print('ok')
