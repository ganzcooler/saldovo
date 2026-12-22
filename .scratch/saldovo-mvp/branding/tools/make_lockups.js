// Build Saldovo horizontal + stacked lockups from the symbol master and Inter SemiBold (SIL OFL).
// Wordmark is outlined for portability; in-app wordmark stays live text per Ticket 27.
const fs = require('fs');
const path = require('path');
const opentype = require('/home/openclaw/.openclaw/workspace/work/flyer/node_modules/opentype.js');

const outDir = path.join(__dirname, '..', 'kit', 'source');
const fontPath = '/home/openclaw/.openclaw/workspace/repos/gossip/app/res/Inter-SemiBold.ttf';
const buf = fs.readFileSync(fontPath);
const font = opentype.parse(buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.byteLength));

const F = 150;
const wordAt0 = font.getPath('Saldovo', 0, 0, F, { kerning: true });
const wb = wordAt0.getBoundingBox(); // x1..x2, y1..y2 relative to origin/baseline
const wordW = wb.x2 - wb.x1;
const d = (p) => p.toPathData(2);

// Symbol master paths (256 coords): base geometry R=68, dx=26, gap=24
const symbolPaths = [
  'M 34 116 A 68 68 0 0 1 170 116 Z',
  'M 86 140 A 68 68 0 0 0 222 140 Z',
];
const writeSymbol = (indent) => symbolPaths.map(p => `${indent}<path fill="#000000" d="${p}"/>`).join('\n');

// ---------------- horizontal lockup ----------------
// symbol ink: x 34..222, y 48..208 (center 128,128)
// word ink at F=150: width 573.78, height 112.28; gap 76; centered vertically on y=128
const hGap = 76;
const hInkLeft = 222 + hGap;             // 298
const hOriginX = hInkLeft - wb.x1;       // text origin x
const hBaseline = 128 - (wb.y1 + wb.y2) / 2;
const hRightInk = hInkLeft + wordW;
const hW = Math.round(hRightInk + 34);   // left padding = 34 (symbol ink starts at 34)
const hWord = font.getPath('Saldovo', hOriginX, hBaseline, F, { kerning: true });
const horizontal = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${hW} 256" width="${hW}" height="256" role="img" aria-labelledby="title">
  <title id="title">Saldovo — horizontal lockup</title>
  <g id="symbol">
${symbolPaths.map(p => `    <path fill="#000000" d="${p}"/>`).join('\n')}
  </g>
  <g id="wordmark">
    <path fill="#000000" d="${d(hWord)}"/>
  </g>
</svg>
`;
fs.writeFileSync(path.join(outDir, 'saldovo-horizontal.svg'), horizontal);
console.log('horizontal', { hW, hOriginX: hOriginX.toFixed(2), hBaseline: hBaseline.toFixed(2), wordW: wordW.toFixed(2), ink: [34, hRightInk.toFixed(2)] });

// ---------------- stacked lockup ----------------
// symbol scale 0.95, centered above word; word centered; canvas 672 x 396
const W = 672, H = 408;
const s = 1.05;
const symCx = 128, symCy = 128;
const tx = W / 2 - symCx * s;            // center symbol horizontally
const ty = 38 - 48 * s;                   // symbol ink top at y=38
const symBottom = ty + 208 * s;           // 196
const gapV = 40;
const wInkTop = symBottom + gapV;         // 242
const sBaseline = wInkTop - wb.y1;
const wOriginX = (W - wordW) / 2 - wb.x1;
const sWord = font.getPath('Saldovo', wOriginX, sBaseline, F, { kerning: true });
const stacked = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" role="img" aria-labelledby="title">
  <title id="title">Saldovo — stacked lockup</title>
  <g id="symbol" transform="translate(${tx.toFixed(2)} ${ty.toFixed(2)}) scale(${s})">
${symbolPaths.map(p => `    <path fill="#000000" d="${p}"/>`).join('\n')}
  </g>
  <g id="wordmark">
    <path fill="#000000" d="${d(sWord)}"/>
  </g>
</svg>
`;
fs.writeFileSync(path.join(outDir, 'saldovo-stacked.svg'), stacked);
console.log('stacked', { W, H, tx: tx.toFixed(2), ty: ty.toFixed(2), sBaseline: sBaseline.toFixed(2), wOriginX: wOriginX.toFixed(2), wordW: wordW.toFixed(2), inkTop: (sBaseline + wb.y1).toFixed(2), inkBottom: (sBaseline + wb.y2).toFixed(2) });
