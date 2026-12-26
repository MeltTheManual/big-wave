// Reads the letter shapes of the title (own design of this game, from the HTML version) and writes them as flat outlines: glyphs.json
// node dump_glyphs.mjs <path to type.js>
import { readFileSync, writeFileSync } from 'fs';
const src = readFileSync(process.argv[2], 'utf8').replace(/export (const|function)/g, '$1') + `
;const out = {}; for (const ch of 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789,') { const g = glyph(ch); out[ch] = { adv: g.adv, lsb: g.lsb, lin: LINEAR.includes(ch), polys: g.cs.map((c) => { const o = []; for (let j = 0; j < c.length; j += 3) { const [a, q, b] = [c[j], c[j + 1], c[j + 2]]; for (let s = 0; s <= 10; s++) { const t = s / 10, m = 1 - t; o.push([m * m * a[0] + 2 * m * t * q[0] + t * t * b[0], m * m * a[1] + 2 * m * t * q[1] + t * t * b[1]]); } } return o; }) }; } return { glyphs: out, kern: KERN, space: SPACE };`;
writeFileSync('glyphs.json', JSON.stringify(new Function(src)()));
