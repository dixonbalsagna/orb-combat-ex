// Origin: layout sketches for the campaign toy's two fallback map views (band, flat) and a small-window rule. Deterministic, no images or fonts. Written by the Art Director session (Claude, claude-sonnet-5-5), 2026-12-13. Not a design of any fighter; not for a public page.
// Run from the repo root:  node art/concepts/campaign/maps-sketch.mjs  ->  art/concepts/campaign/maps-sketch.svg
// Each panel is the toy's 1280 x 720 screen at half size. Boxes show what goes where; they are not finished art.
import { writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const OUT = dirname(fileURLToPath(import.meta.url));
const C = { bg: '#070a11', panel: '#0b0d14', ink: '#f4f1ea', dim: '#b9b6ad', quiet: '#868d9c', edge: '#2b3243', sea: '#0d1626', lit: '#1b2030' };
const SKY = ['#234a6e', '#4f7fa6', '#86abc6'];
const G = { plains: '#70a246', forest: '#487a38', desert: '#d8b868', mountains: '#7e786c', ocean: '#2c78a8' };
const esc = t => String(t).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const F = n => (Math.round(n * 10) / 10).toString();
let p = [];
const rect = (x, y, w, h, fill, stroke, rx = 0) => p.push(`<rect x="${F(x)}" y="${F(y)}" width="${F(w)}" height="${F(h)}" rx="${rx}" fill="${fill}"${stroke ? ` stroke="${stroke}"` : ''}/>`);
const poly = (pts, fill, stroke, sw = 1) => p.push(`<polygon points="${pts.map(q => F(q[0]) + ',' + F(q[1])).join(' ')}" fill="${fill}"${stroke ? ` stroke="${stroke}" stroke-width="${sw}"` : ''}/>`);
const line = (x1, y1, x2, y2, col, w = 1, dash = '') => p.push(`<line x1="${F(x1)}" y1="${F(y1)}" x2="${F(x2)}" y2="${F(y2)}" stroke="${col}" stroke-width="${w}"${dash ? ` stroke-dasharray="${dash}"` : ''}/>`);
const dot = (x, y, r, fill, stroke) => p.push(`<circle cx="${F(x)}" cy="${F(y)}" r="${r}" fill="${fill}"${stroke ? ` stroke="${stroke}" stroke-width="1.5"` : ''}/>`);
const text = (x, y, t, size = 9, fill = C.ink, weight = 400, anchor = 'start') => p.push(`<text x="${F(x)}" y="${F(y)}" font-family="'Segoe UI', system-ui, sans-serif" font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}">${esc(t)}</text>`);

// a compact episode card: picture (three sky bands and one ground step), title, five dots
function card(x, y, w, h, title, word, lit, ground, done) {
  rect(x, y, w, h, C.panel, lit ? C.ink : C.edge, 7);
  const ph = h - 34;
  rect(x + 1, y + 1, w - 2, ph * 0.45, SKY[0]); rect(x + 1, y + 1 + ph * 0.45, w - 2, ph * 0.25, SKY[1]); rect(x + 1, y + 1 + ph * 0.7, w - 2, ph * 0.3, SKY[2]);
  poly([[x + 1, y + ph * 0.8], [x + w * 0.3, y + ph * 0.72], [x + w * 0.6, y + ph * 0.82], [x + w - 1, y + ph * 0.74], [x + w - 1, y + ph], [x + 1, y + ph]], ground);
  text(x + 6, y + ph + 13, word, 8, lit ? C.ink : C.dim, 600); text(x + 6, y + ph + 24, title, 8, C.ink, 400);
  for (let k = 0; k < 5; k++) dot(x + w - 44 + k * 8, y + ph + 23, 2, k < done ? C.ink : C.quiet);
}
function rail(y0) { rect(0, y0, 190, 360, C.panel); line(190, y0, 190, y0 + 360, C.edge); text(17, y0 + 45, 'Everhold', 16, C.ink, 700); ['Episode 1', 'Episode 2', 'Episode 3'].forEach((s, i) => { rect(10, y0 + 66 + i * 26, 170, 22, i === 1 ? C.ink : C.panel, C.edge, 5); text(20, y0 + 81 + i * 26, s, 10, i === 1 ? '#10121a' : C.ink, 600); }); }

// 1: the band map, brought into the family
{
  const y0 = 0; rect(0, y0, 640, 360, C.bg); rail(y0);
  text(210, y0 + 28, 'EPISODE 2 · THE RING YOU ARE FLYING', 9, C.dim, 600);
  // the same three sky bands the cards use, behind the land
  rect(204, y0 + 40, 420, 60, SKY[0]); rect(204, y0 + 100, 420, 45, SKY[1]); rect(204, y0 + 145, 420, 40, SKY[2]);
  // one filled silhouette per biome run, no gaps between columns
  const base = y0 + 206;
  [['plains', [[204, 188], [240, 184], [262, 186], [285, 180]]], ['forest', [[285, 180], [305, 168], [330, 174], [360, 170]]], ['mountains', [[360, 170], [390, 130], [405, 150], [430, 108], [455, 148], [470, 165]]], ['desert', [[470, 165], [500, 182], [535, 176], [560, 186]]], ['ocean', [[560, 200], [624, 200]]]].forEach(([g, top]) => poly([...top.map(q => [q[0], y0 + q[1]]), [top[top.length - 1][0], base], [top[0][0], base]], G[g]));
  rect(204, base, 420, 2, C.edge);
  // marks: a city, a town, you, the next fight
  rect(316, y0 + 156, 4, 14, C.ink); rect(322, y0 + 150, 4, 20, C.ink); rect(328, y0 + 160, 4, 10, C.ink);
  poly([[510, y0 + 182], [510, y0 + 175], [515, y0 + 170], [520, y0 + 175], [520, y0 + 182]], C.ink);
  dot(250, y0 + 110, 6, C.ink, C.bg); text(250, y0 + 100, 'You', 9, C.ink, 700, 'middle');
  line(420, y0 + 70, 420, y0 + 100, C.ink, 1.5, '4 3'); text(420, y0 + 64, 'Next fight', 9, C.ink, 700, 'middle');
  // the episode cards take the place of the five role boxes (they carry the same five dots)
  ['Sign', 'Meeting', 'Home'].forEach((t, i) => card(204 + i * 142, y0 + 224, 134, 108, t, i === 1 ? 'NOW' : i === 0 ? 'AIRED · WON' : 'NEXT TIME', i === 1, i === 2 ? G.mountains : G.forest, i === 0 ? 5 : i === 1 ? 2 : 0));
}
// 2: the flat map, brought into the family
{
  const y0 = 380; rect(0, y0, 640, 360, C.bg); rail(y0);
  ['Sign', 'Meeting', 'Home'].forEach((t, i) => card(204 + i * 142, y0 + 16, 134, 92, t, i === 1 ? 'NOW' : i === 0 ? 'AIRED · WON' : 'NEXT TIME', i === 1, G.forest, i === 0 ? 5 : i === 1 ? 2 : 0));
  // a taller map: the cards are shorter, so the map gets the room
  rect(208, y0 + 122, 420, 200, C.sea, C.edge, 6);
  for (let r = 0; r < 14; r++) for (let c = 0; c < 36; c++) { const h = Math.sin(c * 0.55 + r * 0.8) + Math.sin(c * 0.21 - r * 0.33); if (h > 0.45) dot(216 + c * 11.5, y0 + 134 + r * 13.5, 4, r < 2 || r > 11 ? '#e6e6e3' : c % 9 < 4 ? '#3e7b4e' : '#82b362'); }
  // a route that leaves one edge arrives at the other, with an arrow at each
  line(540, y0 + 200, 622, y0 + 190, C.ink, 2); line(214, y0 + 190, 290, y0 + 210, C.ink, 2);
  text(622, y0 + 180, '›', 16, C.ink, 700, 'middle'); text(214, y0 + 180, '‹', 16, C.ink, 700, 'middle');
  // places beyond the drawn latitudes are pinned on the edge
  poly([[420, y0 + 126], [426, y0 + 135], [414, y0 + 135]], C.ink); text(432, y0 + 135, 'a place further north', 8, C.dim);
  dot(330, y0 + 240, 7, C.ink, C.bg); text(342, y0 + 243, 'You', 9, C.ink, 700);
  text(208, y0 + 338, 'The map wraps: a line that leaves one side comes back on the other.', 9, C.quiet);
}
// 3: a small window (the screen scaled under 0.75): one card, plain lines, a band strip, no map labels
{
  const y0 = 760; rect(0, y0, 640, 360, C.bg);
  text(20, y0 + 26, 'Everhold · Episode 2 of 3', 16, C.ink, 700);
  card(20, y0 + 40, 300, 190, 'Meeting', 'NOW', true, G.forest, 2);
  text(340, y0 + 60, 'Episode 1: won. 4 places changed.', 14, C.dim); text(340, y0 + 86, 'Episode 3: next time.', 14, C.dim);
  text(340, y0 + 130, 'You are over', 14, C.dim); text(340, y0 + 150, 'the shore. Next fight:', 14, C.ink, 700); text(340, y0 + 172, 'two places to choose.', 14, C.ink, 700);
  rect(20, y0 + 256, 600, 4, C.edge);
  rect(20, y0 + 260, 200, 30, G.plains); rect(220, y0 + 260, 120, 30, G.mountains); rect(340, y0 + 260, 160, 30, G.forest); rect(500, y0 + 260, 120, 30, G.ocean);
  dot(120, y0 + 248, 8, C.ink, C.bg); text(120, y0 + 318, 'You', 14, C.ink, 700, 'middle'); dot(380, y0 + 275, 8, 'none', C.ink); text(380, y0 + 318, 'Next', 14, C.ink, 700, 'middle');
}
[['1. Band map, proposed', 0], ['2. Flat map, proposed', 380], ['3. Small window, proposed', 760]].forEach(([t, y]) => text(632, y + 14, t, 10, C.quiet, 600, 'end'));
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="640" height="1120" viewBox="0 0 640 1120"><rect width="640" height="1120" fill="#000"/>${p.join('')}</svg>\n`;
writeFileSync(join(OUT, 'maps-sketch.svg'), svg);
console.log('wrote maps-sketch.svg', svg.length);
