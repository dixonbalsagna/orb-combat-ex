// Self-test of tools/flash/counted-reading.mjs: what match_events printed is read, the judgement says why a reading does not count, and the command itself runs on a small made-up drive.
//   node tools/flash/counted-reading-selftest.mjs
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { deflateSync } from 'node:zlib';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { judgeReading, parseEvents, stillFrames } from './counted-reading.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const out = ['match 1: seed 11, 18000 ticks, both computer-driven from tick 5, to a result yes; shows signature, beam', 'match 2: seed 12, 17000 ticks, both computer-driven from tick 5, to a result yes; shows building down, knockout', 'match 3: seed 13, 16000 ticks, both computer-driven from tick 5, to a result yes; shows clash or struggle', 'seen across the matches: beam, clash or struggle, signature, building down, knockout', 'MATCH EVENTS: all five seen'].join('\n');
const ev = parseEvents(out);
check('match_events\' lines are read: seeds, who drove, results, what is missing', ev.matches.length === 3 && ev.matches[0].seed === 11 && ev.matches[0].computer && ev.matches[0].over && ev.missing.length === 0 && !ev.unread);
const good = [1, 2, 3].map((n) => ({ name: `match-${n}`, motion: { moving: true, problems: [] }, flash: 'PASS', file: true, stills: true }));
check('the stills wanted are the first, one a second, the two screens and the match\'s first, nothing after (RL-321)', stillFrames({ menuFrame: 40, warningFrame: 65, matchFrom: 190 }).join() === '0,40,60,65,120,180,190' && stillFrames({}).length === 0);
check('a match whose stills are not all there does not count', /match-2: the stills from launch to the match are not all there/.test(judgeReading([good[0], { ...good[1], stills: false }, good[2]], ev).reasons.join(' | ')));
check('three moving matches within the limits, each with its file, all five shown: nothing against them', judgeReading(good, ev).counts);
const why = (m, e) => judgeReading(m, e).reasons.join(' | ');
check('two matches are not enough', /at least three/.test(why(good.slice(0, 2), ev)));
check('a still recording, a reading over the gate and a missing match file are each said by match', /match-2: the picture did not move/.test(why([good[0], { ...good[1], motion: { moving: false, problems: ['only 1 different pictures'] } }, good[2]], ev)) && /match-3: the analyser says OVER GATE/.test(why([good[0], good[1], { ...good[2], flash: 'OVER GATE' }], ev)) && /match-1: no saved match file/.test(why([{ ...good[0], file: false }, good[1], good[2]], ev)));
check('a missing moment is named', /not shown in any match: knockout, building down/.test(why(good, parseEvents(out.replace('MATCH EVENTS: all five seen', 'MATCH EVENTS: MISSING knockout, building down')))));
check('a player not computer-driven, no result, an unreadable file and a repeated seed are each said', /not both computer-driven/.test(why(good, parseEvents(out.replace('both computer-driven from tick 5', 'NOT both computer-driven at the end')))) && /did not reach a result/.test(why(good, parseEvents(out.replace('to a result yes', 'to a result NO')))) && /match file 2: it does not replay/.test(why(good, parseEvents(out.replace(/^match 2:.*$/m, 'match 2: CANNOT BE READ: it does not replay here').replace('all five seen', 'a file could not be read')))) && /same seed/.test(why(good, parseEvents(out.replace('seed 12', 'seed 11')))));
check('with nothing read from the files it does not count', /could not be read/.test(why(good, parseEvents(''))));
// RL-303 (1) with RL-308: player one driven by recorded inputs counts only when those inputs both attacked and fired a beam
const scripted = (a, b) => parseEvents(out.split('both computer-driven from tick 5').join(`player one by recorded inputs (${a} attacks, ${b} beams), player two computer-driven`));
check('player one by recorded inputs that attack and fire beams counts; with no beam, or no attack, it does not', judgeReading(good, scripted(40, 3)).counts && scripted(40, 3).matches[0].scripted.beams === 3 && /did not both attack and fire a beam \(40 attacks, 0 beams\)/.test(why(good, scripted(40, 0))) && /did not both attack and fire a beam \(0 attacks, 2 beams\)/.test(why(good, scripted(0, 2))));

// the command itself, on a made-up drive of three small moving matches (the motion check's limits ask for 300 different pictures)
const crcTable = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const x of b) c = crcTable[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => { const t = Buffer.concat([Buffer.from(type), data]); const o = Buffer.alloc(12 + data.length); o.writeUInt32BE(data.length, 0); t.copy(o, 4); o.writeUInt32BE(crc(t), 8 + data.length); return o; };
const png = (f) => {
  const W = 64, H = 36, raw = Buffer.alloc((W * 4 + 1) * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const v = ((x + y * 64 + f) % 400) < 12 ? 200 : 90 + ((x + f) % 7), i = y * (W * 4 + 1) + 1 + x * 4; raw[i] = v; raw[i + 1] = v; raw[i + 2] = v; raw[i + 3] = 255; }
  const head = Buffer.alloc(13); head.writeUInt32BE(W, 0); head.writeUInt32BE(H, 4); head[8] = 8; head[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
};
const tmp = mkdtempSync(join(tmpdir(), 'counted-'));
try {
  const drive = join(tmp, 'reading');
  for (const n of [1, 2, 3]) {
    const frames = join(drive, `match-${n}`, 'frames');
    mkdirSync(frames, { recursive: true });
    for (let f = 0; f < 340; f++) writeFileSync(join(frames, `frame${String(f).padStart(8, '0')}.png`), png(f * n));
    writeFileSync(join(frames, 'clip.json'), JSON.stringify({ matchFrom: 0, fps: 60, reduced: true }));
    writeFileSync(join(drive, `match-${n}`, 'match.json'), '{}');
    writeFileSync(join(frames, 'clip.json'), JSON.stringify({ matchFrom: 0, menuFrame: 0, warningFrame: 0, fps: 60, reduced: true }));
    mkdirSync(join(drive, `match-${n}`, 'stills'), { recursive: true });
    if (n < 3) writeFileSync(join(drive, `match-${n}`, 'stills', 'frame00000000.png'), png(0));
  }
  writeFileSync(join(drive, 'record.txt'), 'archive sha256 abc\n');
  writeFileSync(join(tmp, 'events.txt'), out);
  const rec = join(tmp, 'record.md');
  const r = spawnSync(process.execPath, [join(HERE, 'counted-reading.mjs'), drive, '--godot-events', join(tmp, 'events.txt'), '--out', rec], { encoding: 'utf8', timeout: 600000 });
  const text = (() => { try { return readFileSync(rec, 'utf8'); } catch { return ''; } })();
  check('the command makes a sheet of the stills where they are, and says which match has none', existsSync(join(drive, 'match-1', 'stills-sheet.png')) && !existsSync(join(drive, 'match-3', 'stills-sheet.png')) && /match-3: the stills from launch to the match are not all there/.test(r.stdout), r.stdout);
  check('the command reads each match and writes a record of numbers, and says at best "everything but the picture check", never cleared', /match-1: (moving|STILL); analyser/.test(r.stdout) && /archive sha256 abc/.test(text) && /This is not a clearance\./.test(text) && !/safe/i.test(text) && (r.status === 0 ? /EVERYTHING BUT THE PICTURE CHECK/.test(text) : /DOES NOT COUNT/.test(text)), `${r.status} ${r.stdout}${r.stderr}`);
} finally { rmSync(tmp, { recursive: true, force: true }); }
console.log(failed ? `counted reading self-test FAILED: ${failed} of ${ran}` : `counted reading self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
