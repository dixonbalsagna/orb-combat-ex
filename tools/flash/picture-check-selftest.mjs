// Self-test of tools/flash/picture-check.mjs (Tools, 2026-12-21): the compare on MADE pictures, with no browser, no program and no runner. It holds what the controls will hold on real ones: the same scene passes, and a
// building painted out, a reference without the building, a reference without the beam, a pair that is not of one size, and a recording that cannot be aligned each do not.
//   node tools/flash/picture-check.mjs --self-test      (or: node tools/flash/picture-check-selftest.mjs)
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { crc32, deflateSync } from 'node:zlib';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { COLS, ROWS, comparePair, diffTiles, largestPatch, paint, pickOffset, shrink, verdictOf } from './picture-check.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const W = 256, H = 144;

/** A made scene of a tick: a sky gradient, a ground band, a building, a fighter that moves every tick, and a beam on ticks 300 to 360. Options leave things out or dim the picture. */
function scene(tick, o = {}) {
  const data = new Uint8Array(W * H * 4);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = (y * W + x) * 4;
    let r = 60 + Math.floor(y * 0.5), g = 90 + Math.floor(y * 0.4), b = 160 - Math.floor(y * 0.3);
    if (y > 110) { r = 70; g = 110; b = 60; }
    if (!o.noBuilding && x >= 60 && x < 100 && y >= 50 && y < 110) { r = 190; g = 170; b = 150; }
    const fx = 20 + Math.floor((tick * 1.5) % 200);
    if (x >= fx && x < fx + 10 && y >= 90 && y < 110) { r = 240; g = 60; b = 60; }
    if (!o.noBeam && tick >= 300 && tick <= 360 && x >= 100 && x < 220 && y >= 70 && y < 76) { r = 255; g = 255; b = 120; }
    const k = o.dim ?? 1, sh = o.shift ?? 0;
    data[i] = Math.min(255, Math.round(r * k)); data[i + 1] = Math.min(255, Math.round(g * k)); data[i + 2] = Math.min(255, Math.round(b * k)); data[i + 3] = 255;
    void sh;
  }
  return { w: W, h: H, data };
}

function png(img) {
  const raw = Buffer.alloc(img.h * (img.w * 4 + 1));
  for (let y = 0; y < img.h; y++) { raw[y * (img.w * 4 + 1)] = 0; Buffer.from(img.data.buffer, img.data.byteOffset + y * img.w * 4, img.w * 4).copy(raw, y * (img.w * 4 + 1) + 1); }
  const chunk = (type, body) => { const len = Buffer.alloc(4); len.writeUInt32BE(body.length); const td = Buffer.concat([Buffer.from(type, 'latin1'), body]); const c = Buffer.alloc(4); c.writeUInt32BE(crc32(td) >>> 0); return Buffer.concat([len, td, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(img.w, 0); ihdr.writeUInt32BE(img.h, 4); ihdr[8] = 8; ihdr[9] = 6;
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

export async function run() {
  let ran = 0, failed = 0;
  const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
  const S = (img) => shrink(img);
  const base = scene(100);

  check('a picture is shrunk to 64 by 36 tiles of mean colour, and a flat one is flat', S(base).length === COLS * ROWS * 3 && (() => { const f = S({ w: W, h: H, data: new Uint8Array(W * H * 4).fill(128) }); return f.every((v) => Math.abs(v - 128 / 255) < 1e-6); })());
  check('the same picture has no differing tile and no patch', diffTiles(S(base), S(base)).every((v) => v === 0) && comparePair(S(base), S(base)).patch === 0);
  const lone = new Uint8Array(COLS * ROWS); [0, 5 * COLS + 9, 20 * COLS + 40, 35 * COLS + 63].forEach((t) => { lone[t] = 1; });
  const block = new Uint8Array(COLS * ROWS); for (let y = 10; y < 13; y++) for (let x = 20; x < 23; x++) block[y * COLS + x] = 1; block[30 * COLS + 5] = 1;
  check('connected tiles make a patch and lone tiles do not: four scattered tiles are 1; a 3 by 3 block with a lone tile elsewhere is 9; diagonal tiles do not join', largestPatch(lone) === 1 && largestPatch(block) === 9 && (() => { const d = new Uint8Array(COLS * ROWS); d[0] = 1; d[COLS + 1] = 1; return largestPatch(d) === 1; })());
  check('a dimmed copy (95 per cent) is the same scene', !comparePair(S(base), S(scene(100, { dim: 0.95 }))).differs);
  check('a building painted out is a different scene', comparePair(S(base), S(paint(base, 60, 50, 40, 60))).differs);
  check('a reference without the building is a different scene, and one without the beam (at its tick) is too', comparePair(S(scene(100)), S(scene(100, { noBuilding: true }))).differs && comparePair(S(scene(320)), S(scene(320, { noBeam: true }))).differs && !comparePair(S(scene(320)), S(scene(320))).differs);
  check('paint changes a copy and never the picture it was given', (() => { const keep = base.data[(60 * W + 70) * 4]; const p = paint(base, 60, 50, 40, 60); return base.data[(60 * W + 70) * 4] === keep && p.data[(60 * W + 70) * 4] === 0; })());
  const costOf = (best) => (o) => (o === best ? 0.01 : 0.2 + Math.abs(o - best) * 0.01);
  check('the offset search picks the clear best and refuses when no offset is clearly best (a still scene: every offset costs the same)', (() => { const a = pickOffset([-3, -2, -1, 0, 1, 2, 3], costOf(2)); const b = pickOffset([-3, -2, -1, 0, 1, 2, 3], () => 0.1); return a.best === 2 && a.ok && !b.ok; })());
  const mk = (n, differs) => Array.from({ length: n }, (_, i) => ({ tick: i * 60, patch: differs.includes(i) ? 40 : 1, differs: differs.includes(i) }));
  const v0 = verdictOf(mk(20, []), { calibrated: true }), v1 = verdictOf(mk(20, [4]), { calibrated: true }), vu = verdictOf(mk(20, []));
  check('the verdict: no differing second is "drawn the same"; one is "DIFFERS (reading void)"; and while the numbers are not calibrated neither is claimed', v0.verdict === 'drawn the same' && !v0.failing && v1.verdict === 'DIFFERS (reading void)' && v1.failing && v1.worst[0].tick === 240 && /^not calibrated/.test(vu.verdict) && !vu.calibrated);

  // the command on made PNG files: a reading whose frames are the scene shifted by an offset of 7, and references named for their ticks
  const tmp = mkdtempSync(join(tmpdir(), 'pcheck-'));
  try {
    const ticks = []; for (let t = 60; t <= 720; t += 60) ticks.push(t);
    const OFF = 7, FROM = 1000, SEARCH = 10;
    const frames = join(tmp, 'frames'); mkdirSync(frames);
    const names = [];
    for (let idx = FROM + 60 - SEARCH; idx <= FROM + 720 + SEARCH; idx++) { writeFileSync(join(frames, `frame${String(idx).padStart(8, '0')}.png`), png(scene(idx - FROM - OFF))); names.push(idx); }
    const clip = join(tmp, 'clip.json'); writeFileSync(clip, JSON.stringify({ matchFrom: FROM }));
    const refs = (dir, o = {}, only = null) => { mkdirSync(dir); for (const t of ticks) writeFileSync(join(dir, `ref-${String(t).padStart(6, '0')}.png`), png(scene(t, only && only.includes(t) ? o : (only ? {} : o)))); };
    const same = join(tmp, 'ref-same'), nob = join(tmp, 'ref-nobuilding'), nobeam = join(tmp, 'ref-nobeam'), small = join(tmp, 'ref-small');
    refs(same); refs(nob, { noBuilding: true }); refs(nobeam, { noBeam: true }, [300, 360]);
    mkdirSync(small); for (const t of ticks) writeFileSync(join(small, `ref-${String(t).padStart(6, '0')}.png`), png({ w: 128, h: 72, data: new Uint8Array(128 * 72 * 4).fill(100) }));
    const go = (ref, ...more) => spawnSync(process.execPath, [join(HERE, 'picture-check.mjs'), '--frames', frames, '--ref', ref, '--clip', clip, '--search', String(SEARCH), ...more], { encoding: 'utf8' });
    const a = go(same);
    check('the command: the same scene is aligned at the offset it was made with (7), differs nowhere, and says it is not calibrated (exit 3, no pass claimed)', a.status === 3 && /offset search: best 7/.test(a.stdout) && /seconds compared: 12; differing: 0/.test(a.stdout) && /PICTURE CHECK: not calibrated \(it would read as drawn the same\)/.test(a.stdout), a.stdout.slice(-300));
    const b = go(same, '--offset', '7', '--paint', '60,50,40,60');
    check('the control, a building painted out of the reading, would read as DIFFERS (exit 1)', b.status === 1 && /PICTURE CHECK: not calibrated \(it would read as DIFFERS\)/.test(b.stdout) && /differing: (1[0-2]|[2-9])\b/.test(b.stdout), b.stdout.slice(-300));
    const c = go(nob, '--offset', '7');
    check('the control, a reference with the buildings hidden, would read as DIFFERS (exit 1)', c.status === 1 && /would read as DIFFERS/.test(c.stdout), c.stdout.slice(-300));
    const d = go(nobeam, '--offset', '7');
    check('the control, a reference with the beam\'s effect off, would read as DIFFERS at the two ticks of the beam and no others (exit 1)', d.status === 1 && /differing: 2;/.test(d.stdout) && /three worst ticks: (300|360) /.test(d.stdout), d.stdout.slice(-300));
    const e = go(small);
    check('the command: pictures of two sizes could not be compared (exit 2), never a pass', e.status === 2 && /could not compare: the pictures are not of one size/.test(e.stdout), e.stdout.slice(-200));
    // a reading that is one still picture cannot be aligned
    const still = join(tmp, 'still'); mkdirSync(still);
    for (let idx = FROM + 60 - SEARCH; idx <= FROM + 720 + SEARCH; idx++) writeFileSync(join(still, `frame${String(idx).padStart(8, '0')}.png`), png(scene(500)));
    const f = spawnSync(process.execPath, [join(HERE, 'picture-check.mjs'), '--frames', still, '--ref', same, '--clip', clip, '--search', String(SEARCH)], { encoding: 'utf8' });
    check('the command: a recording that cannot be aligned (one still picture) could not be compared (exit 2), never a pass', f.status === 2 && /could not compare: no offset is clearly the best/.test(f.stdout), f.stdout.slice(-200));
    check('the command prints numbers and names only: no line holds a picture, a path to one or a pixel', ![a, b, c, d, e, f].some((r) => /frame\d{8}|\.png|base64/.test(r.stdout)));
  } finally { rmSync(tmp, { recursive: true, force: true }); }
  console.log(failed ? `picture check self-test FAILED: ${failed} of ${ran}` : `picture check self-test ok: ${ran} checks`);
  return failed ? 1 : 0;
}

if (process.argv[1] && pathToFileURL(resolve(process.argv[1])).href === import.meta.url) process.exit(await run());
