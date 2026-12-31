// Draws giants_sheet.gd's printed lines as one image: a row a planet: the height map with no giant, with the rule's, and the side profile through the giant (grey: without; dark: with).
//   node sim/world/tools/giants_sheet.mjs <log> <out.png>
import fs from "node:fs";
import zlib from "node:zlib";

const [log, out] = process.argv.slice(2);
if (!log || !out) throw new Error("usage: giants_sheet.mjs <log> <out.png>");
const rows = new Map();
for (const line of fs.readFileSync(log, "utf8").split(/\r?\n/)) {
  const m = line.match(/GS (M|P|C) (\d+) (on|off) ([A-Za-z0-9+/=]+)/);
  const g = line.match(/GS G (\d+) (\{.*\})/);
  if (!m && !g) continue;
  const seed = Number(m ? m[2] : g[1]);
  if (!rows.has(seed)) rows.set(seed, {});
  if (m) rows.get(seed)[m[1] + m[3]] = Buffer.from(m[4], "base64");
  else rows.get(seed).g = JSON.parse(g[2]);
}
const seeds = [...rows.keys()].filter((s) => rows.get(s).g).sort((a, b) => a - b);
if (!seeds.length) throw new Error("no planet in the log");

const LAB = 50, MW = 320, MH = 160, PW = 481, GAP = 8;
const BIG = [3, 7, 4, 5, 9].filter((s) => seeds.includes(s)), SMALL = seeds.filter((s) => !BIG.includes(s));
const ROW = LAB + 2 * (MW + GAP) + PW + GAP;
const W = 2 * ROW, H = GAP + BIG.length * (2 * MH + GAP) + Math.ceil(SMALL.length / 2) * (MH + GAP);
const img = Buffer.alloc(W * H * 3, 24);
let ox = 0, oy = 0, k = 1;   // the row being drawn: its corner and its scale
const px = (x, y, c) => {
  for (let dy = 0; dy < k; dy++)
    for (let dx = 0; dx < k; dx++) {
      const X = ox + x * k + dx, Yy = oy + y * k + dy;
      if (X >= 0 && Yy >= 0 && X < W && Yy < H) img.set(c, (Yy * W + X) * 3);
    }
};

const stops = [[-8000, [12, 30, 80]], [-1, [70, 130, 200]], [0, [90, 150, 80]], [3000, [150, 170, 90]], [6000, [150, 120, 85]], [10000, [120, 100, 90]], [14000, [190, 185, 180]], [18000, [250, 250, 252]], [24000, [255, 120, 100]]];
function tint(h) {
  let i = 1;
  while (i < stops.length - 1 && h > stops[i][0]) i++;
  const [a, ca] = stops[i - 1], [b, cb] = stops[i];
  const t = Math.max(0, Math.min(1, (h - a) / (b - a)));
  return ca.map((v, k) => Math.round(v + (cb[k] - v) * t));
}
function map(x0, y0, bytes, g) {
  if (!bytes) return;
  const at = (i, j) => bytes[j * 160 + ((i + 160) % 160)] * 125 - 8000;
  for (let j = 0; j < 80; j++)
    for (let i = 0; i < 160; i++) {
      const h = at(i, j);
      const slope = h > 0 ? (at(i - 1, j) - at(i + 1, j) + at(i, Math.max(0, j - 1)) - at(i, Math.min(79, j + 1))) : 0;
      const c = tint(h).map((v) => Math.max(0, Math.min(255, v + Math.round(slope / 120))));
      for (let dy = 0; dy < 2; dy++) for (let dx = 0; dx < 2; dx++) px(x0 + 2 * i + dx, y0 + 2 * j + dy, c);
    }
  const gx = x0 + Math.round(((g.lon + 180) / 360) * MW), gy = y0 + Math.round(((90 - g.lat) / 180) * MH);
  for (let a = 0; a < 64; a++) px(gx + Math.round(10 * Math.cos(a / 10.2)), gy + Math.round(10 * Math.sin(a / 10.2)), [255, 40, 40]);
}
const Y = (y0, h) => y0 + MH - 1 - Math.round(((Math.max(-4000, Math.min(24000, h)) + 4000) / 28000) * (MH - 1));
function profile(x0, y0, row) {
  for (let x = 0; x < PW; x++) {
    for (let y = 0; y < MH; y++) px(x0 + x, y0 + y, [214, 228, 240]);
    px(x0 + x, Y(y0, 0), [70, 130, 200]);
    if (x % 8 < 4) px(x0 + x, Y(y0, 24000) + 1, [220, 80, 60]);
  }
  for (const [key, fill, edge] of [["Pon", [90, 78, 70], [30, 22, 18]], ["Poff", [165, 160, 152], [110, 105, 100]]]) {
    const b = row[key];
    if (!b) continue;
    for (let x = 0; x < PW; x++) {
      const h = b.readInt32LE(x * 4);
      for (let y = Y(y0, h); y < y0 + MH; y++) px(x0 + x, y, fill);
      px(x0 + x, Y(y0, h), edge);
      px(x0 + x, Y(y0, h) + 1, edge);
    }
  }
  if (row.Con) for (let x = 0; x < PW; x++) px(x0 + x, Y(y0, row.Con.readInt32LE(x * 4)), [205, 185, 165]); // the cut through the middle, thin, inside the outline
}
const FONT = ["111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001", "111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111"];
function label(x0, y0, n) {
  [...String(n)].forEach((ch, k) => {
    const f = FONT[Number(ch)];
    for (let i = 0; i < 15; i++)
      if (f[i] === "1") for (let dy = 0; dy < 6; dy++) for (let dx = 0; dx < 6; dx++) px(x0 + k * 22 + (i % 3) * 6 + dx, y0 + Math.floor(i / 3) * 6 + dy, [240, 240, 240]);
  });
}
function draw(s) {
  const row = rows.get(s);
  label(4, 60, s);
  map(LAB, 0, row.Moff, row.g);
  map(LAB + MW + GAP, 0, row.Mon, row.g);
  profile(LAB + 2 * (MW + GAP), 0, row);
}
BIG.forEach((s, n) => { ox = 0; oy = GAP + n * (2 * MH + GAP); k = 2; draw(s); });
SMALL.forEach((s, n) => { ox = (n % 2) * ROW; oy = GAP + BIG.length * (2 * MH + GAP) + Math.floor(n / 2) * (MH + GAP); k = 1; draw(s); });

const table = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const v of b) c = table[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => { const len = Buffer.alloc(4), sum = Buffer.alloc(4), body = Buffer.concat([Buffer.from(type), data]); len.writeUInt32BE(data.length); sum.writeUInt32BE(crc(body)); return Buffer.concat([len, body, sum]); };
const head = Buffer.alloc(13);
head.writeUInt32BE(W, 0); head.writeUInt32BE(H, 4); head[8] = 8; head[9] = 2;
const raw = Buffer.alloc((W * 3 + 1) * H);
for (let y = 0; y < H; y++) img.copy(raw, y * (W * 3 + 1) + 1, y * W * 3, (y + 1) * W * 3);
fs.writeFileSync(out, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(raw, { level: 9 })), chunk("IEND", Buffer.alloc(0))]));
console.log(`${out}: ${seeds.length} planets, ${W}x${H}`);
for (const s of seeds) { const g = rows.get(s).g; console.log(s, `crown ${g.crown} over ${g.over} share ${g.share} summit ${g.summitOff}->${g.summit} steep ${g.steepOff}->${g.steep} places ${g.places} (${g.placesRaised} raised) nearest ${g.nearest} sea ${g.seaFilled}% circle>16000 ${g.circleOverOff[2]}->${g.circleOver[2]}%`); }
