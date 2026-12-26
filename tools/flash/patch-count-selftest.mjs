// patch-count.mjs on made-up pictures with known answers, 96 x 72, 60 a second, written to a temporary folder and removed. The first rows are RL-518's: two areas, neither over the area line,
// flashing 5 a second in one window, which the ordinary analyser passes over when they go opposite ways or a few frames apart and the patched count must read.
// node tools/flash/patch-count-selftest.mjs
import { createRequire } from 'node:module';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { patchCount } from './patch-count.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const require = createRequire(import.meta.url);
const W = require(join(here, 'wcag.js'));
const WID = 96, HEI = 72;
const block = (x, y, x0, y0) => x >= x0 && x < x0 + 12 && y >= y0 && y < y0 + 10;
const lit = (p, at, n) => { const q = (p - at + 12) % 12; return q < 6 ? Math.min(1, (q + 1) / n) : 1 - Math.min(1, (q - 5) / n); };
const halves = ({ at = 0, n = 1, opposite = false, long = 6 }, red) => (k, x, y) => {
  const p = (((k - 120) % 12) + 12) % 12, live = k >= 120 && k < 180, on = (from) => live && (p - from + 12) % 12 < long;
  let is = false;
  if (block(x, y, 60, 52)) is = long === 6 ? live && x - 60 < Math.round(lit(p, 0, n) * 12) : on(0);
  else if (block(x, y, 72, 52)) is = opposite ? !(live && x - 72 < Math.round(lit(p, at, n) * 12)) : long === 6 ? live && x - 72 < Math.round(lit(p, at, n) * 12) : on(at);
  return red ? (is ? [200, 0, 0] : [110, 110, 110]) : is ? [190, 190, 190] : [60, 60, 60];
};
const whole = (half) => (k) => (k >= 60 && k < 180 && Math.floor((k - 60) / half) % 2 === 0 ? [190, 190, 190] : [60, 60, 60]);

const root = mkdtempSync(join(tmpdir(), 'patch-count-selftest-'));
let ran = 0, failed = 0;
const check = (ok, what, got) => { ran++; if (!ok) { failed++; console.log(`FAIL ${what}${got === undefined ? '' : ` (got ${JSON.stringify(got)})`}`); } };
const draw = (name, at) => {
  const dir = join(root, name);
  mkdirSync(dir);
  for (let k = 0; k < 250; k++) {
    const d = new Uint8Array(WID * HEI * 4);
    for (let y = 0; y < HEI; y++) for (let x = 0; x < WID; x++) { const i = (y * WID + x) * 4, c = at(k, x, y); d[i] = c[0]; d[i + 1] = c[1]; d[i + 2] = c[2]; d[i + 3] = 255; }
    writeFileSync(join(dir, `frame-${String(k + 1).padStart(6, '0')}.png`), W.encodePng(WID, HEI, d));
  }
  return dir;
};
const ordinary = (dir) => {
  const out = `${dir}.ordinary.json`;
  spawnSync(process.execPath, [join(here, 'analyse-frames.js'), dir, '--scale', '1', '--json', out], { encoding: 'utf8' });
  return require(out)[0].result;
};
try {
  for (const [kind, red] of [['grey', false], ['red', true]]) {
    for (const [name, how] of [['opposite ways at once', { opposite: true }], ['opposite ways over 3 frames', { opposite: true, n: 3 }], ['8 frames apart', { at: 8, long: 3 }]]) {
      const dir = draw(`${kind}-${ran}`, halves(how, red)), r = patchCount(dir);
      check(r.worst === 5, `${kind}: two halves ${name} read 5 by the patched count`, r);
      if (name === 'opposite ways at once') {
        const o = ordinary(dir);
        check((red ? o.red : o.general).flashes < 5, `${kind}: ...and the ordinary analyser reads them lower, which is why this count runs beside it`, (red ? o.red : o.general).flashes);
      }
    }
  }
  for (const [half, truth] of [[15, 2], [7.5, 4]]) {
    const r = patchCount(draw(`whole-${truth}`, whole(half)));
    check(r.worst === truth && r.red === 0, `the whole picture at ${truth} a second reads ${truth}`, r);
  }
  const still = draw('still', () => [120, 120, 120]);
  const s = patchCount(still);
  check(s.worst === 0 && s.lower === 0 && s.red === 0, 'a still picture reads 0', s);
  const cli = (dir) => spawnSync(process.execPath, [join(here, 'patch-count.mjs'), dir], { encoding: 'utf8' });
  const a = cli(still), b = cli(join(root, 'whole-4')), c = cli(join(root, 'nothing-here'));
  check(a.status === 0 && /copy \(full area\): passes/.test(a.stdout) && /RL-318\): passes/.test(a.stdout), 'the command on a still picture: both lines pass, exit 0', [a.status, a.stdout]);
  check(b.status === 1 && /copy \(full area\): OVER 3/.test(b.stdout) && /RL-318\): OVER/.test(b.stdout), 'the command at 4 a second: both lines over, exit 1', [b.status, b.stdout]);
  check(c.status === 2 && /NO READING/.test(c.stderr), 'the command with no pictures: no reading, exit 2', [c.status, c.stderr]);
} finally {
  rmSync(root, { recursive: true, force: true });
}
console.log(failed ? `patch-count self-test: ${failed} of ${ran} FAILED` : `patch-count self-test: ${ran} ok`);
process.exitCode = failed ? 1 : 0;
