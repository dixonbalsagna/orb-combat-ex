// Self-test of tools/flash/native-read.mjs: Legal's RL-469 (a), (c) and (d) as the tool holds them. Made clips only (no Godot, no window).
//   node tools/flash/native-read-selftest.mjs
import { spawnSync } from 'node:child_process';
import { deflateSync } from 'node:zlib';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { proofVoid, recordOf } from './native-read.mjs';

const here = import.meta.dirname;
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const crcT = (() => { const t = []; for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return t; })();
const crc = (b) => { let c = 0xffffffff; for (const x of b) c = crcT[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const png = (w, h, v) => { const raw = Buffer.alloc((w * 3 + 1) * h, v); for (let y = 0; y < h; y++) raw[y * (w * 3 + 1)] = 0; const ih = Buffer.alloc(13); ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = 2; return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]); };

const tmp = mkdtempSync(join(tmpdir(), 'native-read-'));
const read = (args) => spawnSync(process.execPath, [join(here, 'native-read.mjs'), ...args], { encoding: 'utf8', timeout: 120000 });
const mk = (name) => { const d = join(tmp, name, 'clash-normal'); mkdirSync(d, { recursive: true }); for (let i = 1; i <= 130; i++) writeFileSync(join(d, `frame-${String(i).padStart(6, '0')}.png`), png(64, 36, i % 20 < 3 ? 235 : 40)); writeFileSync(join(d, 'clip.json'), JSON.stringify({ scenario: 'clash', reduced: false, fps: 60 })); return d; };
const pngCount = (d) => readdirSync(d).filter((f) => f.endsWith('.png')).length;
const good = (capDir) => ({ args: ['--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', '--only=clash', `--capture=${capDir}`], record: { tier: 'low', renderer: { method: 'the project default', driver: 'opengl3' }, adapter: 'NVIDIA - Test Card' },
  result: { ok: true, reason: 'exited', exitCode: 0, foregroundOnProgram: 0 }, verdict: { pass: true, findings: [] }, noReading: false, printed: ['window-guard: exited, program exit 0, 50 s; proof HOLDS'] });
const withProof = (name, mut) => { const d = mk(name); const p = good(join(tmp, name)); mut(p); const f = join(tmp, name, 'proof.json'); writeFileSync(f, JSON.stringify(p)); return { d, f }; };
try {
  // the pure rules
  const dir0 = join(tmp, 'x', 'clash-normal');
  check('a proof that holds is not void', proofVoid(good(join(tmp, 'x')), dir0).length === 0);
  check('no proof is void', proofVoid(null, dir0).length === 1 && /without the guard's printed proof is void/.test(proofVoid(null, dir0)[0]));
  const v = (mut) => { const p = good(join(tmp, 'x')); mut(p); return proofVoid(p, dir0).join(' | '); };
  check('a run ended because the machine got busy is void and says so (RL-469 (a))', /machine got busy/.test(v((p) => { p.result.reason = 'gpu-busy'; p.result.ok = false; })));
  check('a program full screen in front is the same', /machine got busy/.test(v((p) => { p.result.reason = 'foreground-fullscreen'; })));
  check('a run the guard could not prove stayed off every screen is void and says so (RL-469 (f))', /could not prove the window stayed off every screen/.test(v((p) => { p.result.reason = 'took-focus'; })) && /could not prove/.test(v((p) => { p.result.reason = 'visible-window'; })) && /could not prove/.test(v((p) => { p.result.reason = 'cannot-prove-focus'; })));
  check('a time-limit end is void (the capture is not whole)', /time-limit/.test(v((p) => { p.result.reason = 'time-limit'; })));
  check('a program that exited non-zero is void', /exited 3/.test(v((p) => { p.result.exitCode = 3; })));
  check('a proof whose verdict is not pass, or marked no reading, is void', /did not hold/.test(v((p) => { p.verdict.pass = false; })) && /no reading/.test(v((p) => { p.noReading = true; })));
  check('no tier, a tier other than low or high, no renderer, no adapter: each is void (RL-469 (d))', /no tier/.test(v((p) => { delete p.record.tier; })) && /no tier/.test(v((p) => { p.record.tier = 'medium'; })) && /no renderer/.test(v((p) => { p.record.renderer = null; })) && /no adapter/.test(v((p) => { p.record.adapter = null; })));
  check('a proof without the guard\'s printed lines is void', /printed lines/.test(v((p) => { delete p.printed; })));
  check('a proof of another capture folder is void', /not to the folder these frames are in/.test(v((p) => { p.args = p.args.map((a) => (a.startsWith('--capture=') ? '--capture=' + join(tmp, 'other') : a)); })));
  check('a proof of a run with no --capture is void', /not a capture run/.test(v((p) => { p.args = p.args.filter((a) => !a.startsWith('--capture=')); })));
  // the tool
  { const d = mk('a'); const r = read([d]); check('no --proof: void, exit 2, the frames left alone', r.status === 2 && /VOID: there is no proof file/.test(r.stderr) && pngCount(d) === 130, r.stderr); }
  { const { d, f } = withProof('b', (p) => { p.result.reason = 'gpu-busy'; }); const r = read([d, '--proof', f]); check('a busy-ended proof: void, exit 2, the frames left alone', r.status === 2 && /VOID/.test(r.stderr) && pngCount(d) === 130); }
  { const { d, f } = withProof('c', () => {}); const out = join(tmp, 'c', 'reading.json'); const r = read([d, '--proof', f, '--out', out, '--clip', 'clash-normal', '--delete-frames']);
    const rec = existsSync(out) ? JSON.parse(readFileSync(out, 'utf8')) : null;
    check('a good proof: read, exit 0', r.status === 0 && /native reading of/.test(r.stdout), r.stdout + r.stderr);
    check('the record names tier, renderer and adapter and carries the proof (RL-469 (a), (d))', rec && rec.tier === 'low' && rec.renderer.driver === 'opengl3' && rec.adapter === 'NVIDIA - Test Card' && rec.proof && rec.proof.printed.length === 1 && rec.countsForG4 === true);
    check('with --delete-frames the frames are deleted after the analyser and the record says so (RL-469 (c)); only numbers and the proof are in the record', pngCount(d) === 0 && rec && rec.framesDeleted === true && !JSON.stringify(rec).includes('frame-0'), String(pngCount(d)));
    check('the reading has its four numbers', rec && rec.worst && typeof rec.worst.primary === 'number' && rec.readings.length >= 1); }
  { const { d, f } = withProof('d', () => {}); const out = join(tmp, 'd', 'reading.json'); const r = read([d, '--proof', f, '--out', out]); const rec = JSON.parse(readFileSync(out, 'utf8'));
    check('without --delete-frames they are kept and the reading counts for nothing', r.status === 0 && pngCount(d) === 130 && rec.countsForG4 === false && rec.framesDeleted === false); }
  { const d = mk('e'); const out = join(tmp, 'e', 'reading.json'); const r = read([d, '--unproven', '--out', out]); const rec = JSON.parse(readFileSync(out, 'utf8'));
    check('--unproven (a runner\'s virtual display) needs no proof and counts for nothing', r.status === 0 && rec.countsForG4 === false && rec.proof === null && /UNPROVEN/.test(r.stdout)); }
  check('recordOf with no proof counts for nothing', recordOf({ clip: 'x', readings: [], worst: {}, recorded: null, proof: null, keptFrames: false }).countsForG4 === false);
} finally { rmSync(tmp, { recursive: true, force: true }); }
console.log(failed ? `native read self-test FAILED: ${failed} of ${ran}` : `native read self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
