// every-start.mjs against made-up strips with known answers (Legal RL-537). Plain full pictures, 160 x 90, 60 a second, 240 of them, written to a temporary folder and removed.
// node tools/flash/every-start-selftest.mjs
import { createRequire } from 'node:module';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const W = createRequire(join(here, 'wcag.js'))('./wcag.js');
const v8 = (L) => Math.round(255 * (L <= 0.0031308 ? 12.92 * L : 1.055 * L ** (1 / 2.4) - 0.055));

// Legal's strip (flash-reading-rulings.md, "A count's zero"): true 3; counts begun late read 3.5.
const legal = (t) => (t < 60 ? 0.30 : t < 150 ? 0.50 : t < 156 ? 0.43 : t < 165 ? 0.55 : t < 205 ? (Math.floor((t - 165) / 8) % 2 ? 0.55 : 0.30) : 0.55);
// A flash, a fall too slow for a one-second memory, then quick flashes: the first of those rises is real, true 3.5 (a cure that drops it would read 3).
const slowFade = (t) => (t < 20 ? 0.30 : t < 150 ? 0.55 - 0.15 * (t - 21) / 130 : (t < 199 && Math.floor((t - 150) / 8) % 2 ? 0.30 : 0.55));

const root = mkdtempSync(join(tmpdir(), 'every-start-'));
let failed = 0, ran = 0;
try {
  for (const [name, lum, truth, strictAtLeast] of [['legal', legal, 3, 3.5], ['slow-fade', slowFade, 3.5, 3.5]]) {
    const dir = join(root, name), cache = new Map();
    mkdirSync(dir);
    for (let t = 0; t < 240; t++) {
      const v = v8(lum(t));
      if (!cache.has(v)) { const d = new Uint8Array(160 * 90 * 4).fill(v); for (let i = 3; i < d.length; i += 4) d[i] = 255; cache.set(v, W.encodePng(160, 90, d)); }
      writeFileSync(join(dir, `frame-${String(t + 1).padStart(6, '0')}.png`), cache.get(v));
    }
    const out = join(root, `${name}.json`);
    const r = spawnSync(process.execPath, [join(here, 'every-start.mjs'), dir, '--workers', '4', '--json', out], { encoding: 'utf8' });
    if (r.status === 2 || r.status === null) { console.log(`FAIL ${name}: no reading: ${r.stderr.trim()}`); failed++; ran++; continue; }
    for (const row of JSON.parse(readFileSync(out, 'utf8')).rows) {
      ran += 2;
      if (row.sound.worst !== truth || row.sound.lower !== truth) { failed++; console.log(`FAIL ${name}, ${row.name}: sound ${row.sound.worst}/${row.sound.lower}, true ${truth}`); }
      if (row.strict.worst < strictAtLeast) { failed++; console.log(`FAIL ${name}, ${row.name}: strict ${row.strict.worst}, expected ${strictAtLeast} or more`); }
    }
  }
} finally {
  rmSync(root, { recursive: true, force: true });
}
console.log(failed ? `every-start self-test: ${failed} of ${ran} FAILED` : `every-start self-test: ${ran} ok`);
process.exitCode = failed ? 1 : 0;
