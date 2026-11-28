// Self-test of tools/flash/motion.mjs with pictures made on the spot: a waiting screen, a screen with only a blinking mark, and a moving scene.   node tools/flash/motion-selftest.mjs
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { deflateSync } from 'node:zlib';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { changed, cells, judge } from './motion.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const crcTable = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const x of b) c = crcTable[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => { const t = Buffer.concat([Buffer.from(type), data]); const out = Buffer.alloc(12 + data.length); out.writeUInt32BE(data.length, 0); t.copy(out, 4); out.writeUInt32BE(crc(t), 8 + data.length); return out; };
const W = 128, H = 72;
const png = (paint) => {
  const raw = Buffer.alloc((W * 4 + 1) * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const v = paint(x, y), i = y * (W * 4 + 1) + 1 + x * 4; raw[i] = v; raw[i + 1] = v; raw[i + 2] = v; raw[i + 3] = 255; }
  const head = Buffer.alloc(13); head.writeUInt32BE(W, 0); head.writeUInt32BE(H, 4); head[8] = 8; head[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
};

const tmp = mkdtempSync(join(tmpdir(), 'motion-'));
try {
  const make = (name, n, paint, clip) => { const d = join(tmp, name); mkdirSync(d); for (let f = 0; f < n; f++) writeFileSync(join(d, `frame${String(f).padStart(8, '0')}.png`), png((x, y) => paint(f, x, y))); if (clip) writeFileSync(join(d, 'clip.json'), JSON.stringify(clip)); return d; };
  const run = (d, ...more) => spawnSync(process.execPath, [join(HERE, 'motion.mjs'), d, '--every', '10', '--min-distinct', '40', ...more], { encoding: 'utf8' });
  const still = run(make('warning', 100, (f, x, y) => (y < 20 ? 200 : 30)));
  check('a screen that waits (the flashing warning) is refused as no recording of a match', still.status === 1 && /STILL, so this is NOT A RECORDING OF A MATCH/.test(still.stdout) && /only 1 different/.test(still.stdout), still.stdout);
  const blink = run(make('blink', 100, (f, x, y) => (x === f % W && y === 10 ? 255 : 40)));
  check('a screen where only one small mark moves is refused too: every picture differs and the scene does not', blink.status === 1 && /the scene hardly changes/.test(blink.stdout) && !/under half/.test(blink.stdout), blink.stdout);
  const move = run(make('match', 100, (f, x, y) => (((x + f * 3) % 128 < 40) === (y < 36) ? 180 : 40)));
  check('a scene that changes passes', move.status === 0 && /motion: MOVING/.test(move.stdout), move.stdout);
  const afterWarning = make('both', 150, (f, x, y) => (f < 60 ? 90 : (((x + f * 3) % 128 < 40) === (y < 36) ? 180 : 40)), { matchFrom: 60 });
  check('the pictures before the match (the warning) are left out by clip.json\'s matchFrom', run(afterWarning).status === 0 && /from frame 60: 89 pictures/.test(run(afterWarning).stdout), run(afterWarning).stdout);
  const none = run(join(tmp, 'nothing'));
  check('a folder that is not there is bad input, not a pass', none.status === 2);
  check('two identical pictures have no changed cells, and a judgement with no samples is not moving', changed(cells({ w: 4, h: 4, data: new Uint8Array(64) }), cells({ w: 4, h: 4, data: new Uint8Array(64) })) === 0 && judge({ frames: 500, distinct: 500, shares: [] }).moving === false);
} finally { rmSync(tmp, { recursive: true, force: true }); }
console.log(failed ? `motion self-test FAILED: ${failed} of ${ran}` : `motion self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
