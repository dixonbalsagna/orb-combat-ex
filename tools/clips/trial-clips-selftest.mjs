// The trial clips' self-test (docs/tools/clips.md, "Trial clips"): the clip files are well formed and their switches are known or named by a park; the scene lines still fit the real capture hook (a drift check:
// Rendering's file) and refuse a changed one; the probe reader reads. No Godot, no browser.   node tools/clips/trial-clips-selftest.mjs
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve, dirname, basename } from 'node:path';
import { fileURLToPath } from 'node:url';
import { landsAfter, linger, loadClips, problemsOf, seenIn } from './trial-clips.mjs';
import { patchClipHook, parkPatches, HOOK_FILE } from './trial-web.mjs';
import { linkTemplates } from '../lib/userdata.mjs';
import { judgePictures, pictureTimes, recordWebm } from './webm.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(HERE, '..', '..');
let fails = 0;
const ok = (c, m) => { console.log(`${c ? 'ok  ' : 'FAIL'} ${m}`); if (!c) fails++; };

const clips = loadClips();
ok(clips.length >= 1 && clips.every((c) => problemsOf(c).length === 0), `the ${clips.length} clip files are well formed (${clips.flatMap(problemsOf).slice(0, 3).join('; ') || 'no problems'})`);
ok(clips.every((c) => c.segments.every((s) => s.caption.length <= 90)), 'every caption fits one line of the strip (90 characters at most)');
const good = clips[0], broken = (edit) => { const c = JSON.parse(JSON.stringify(good)); edit(c); return problemsOf(c).length > 0; };
ok(broken((c) => { c.segments[0].expect = []; }) && broken((c) => { delete c.segments[0].caption; }) && broken((c) => { c.segments[0].scene.events.push({ pad: 0, b: 'east', down: true }); })
  && broken((c) => { c.segments[0].scene.events.push({ at: 5, pad: 0 }); }) && broken((c) => { c.segments[0].scene.ticks = c.segments[0].to - 1; }), 'a segment with no expectation, no caption, an untimed or empty event, or too few ticks is refused');
let threw = ''; try { loadClips(undefined, ['no-such-clip']); } catch (e) { threw = e.message; }
ok(/no clip/.test(threw), 'an unknown clip name is refused');

const hook = readFileSync(join(ROOT, ...HOOK_FILE.split('/')), 'utf8');
let patched = ''; try { patched = patchClipHook(hook); } catch (e) { console.log(`     ${e.message}`); }
ok(patched.includes('"script": [false, false]') && patched.includes('_clip.drive(main, t)') && patched.includes('window.__clipScript') && patched.includes('_clip.seen(events'), `the scene lines fit the capture hook as it is (${HOOK_FILE})`);
const lines = patched.replace(/\r\n/g, '\n').split('\n');
let at = 0, lost = 0;
for (const l of hook.replace(/\r\n/g, '\n').split('\n')) { const i = lines.indexOf(l, at); if (i < 0) lost++; else at = i + 1; }
ok(patched !== '' && lost === 1, `they only add lines: every line of the hook is still there in order, but the one list they extend (${lost} changed)`);
let refused = false; try { patchClipHook(hook.replace('func drive(', 'func drive2(')); } catch { refused = true; }
ok(refused, 'a changed hook is refused, never patched by guess');

const seen = seenIn('Godot Engine\nev  108 blow \'release\' a0 att-1 vic-1 109.0\nev  199 beam_outcome \'PART\' a1 att-1 vic-1 0.0\nhp 1 p0 1\nPROBE done ticks=5\n');
ok(seen.has('blow') && seen.has('blow:release@0') && seen.has('beam_outcome:PART@1') && !seen.has('blow@1'), 'the probe\'s lines are read as name, name:text and name@actor');

const said = ['ev   50 damage \'x\' a-1 att0 vic1 3.0', 'ev  111 damage \'x\' a-1 att0 vic1 9.0', 'PROBE done'].join('\n');
ok(landsAfter(said, { event: 'damage', after: 60 }) === 51 && landsAfter(said, { event: 'damage', after: 0 }) === 50 && landsAfter(said, { event: 'ko', after: 0 }) === null, 'how long after a press the blow lands is read from the probe\'s lines (the first such event from that tick)');
ok(broken((c) => { c.segments[0].lands = { event: 'damage', after: 60, min: 9, max: 3 }; }) && broken((c) => { c.segments[0].lands = { after: 60, min: 1, max: 2 }; }) && !broken((c) => { c.segments[0].lands = { event: 'damage', after: 60, min: 48, max: 56 }; }), 'a landing window needs an event, a start and an ordered range');

const press = [{ B: 'tap', X: null, RS: { g: null } }, { B: null, X: null, RS: { g: 'tap' } }, { B: null, X: 'hold', RS: { g: null } }, { B: null, X: null, RS: { g: null } }, { B: null, X: null, RS: { g: null } }];
const kept = linger(press, 3);
ok(kept[1].B === 'tap' && kept[2].B === 'tap' && kept[3].B === null && kept[2].RS.g === 'tap' && kept[3].X === null, 'a tap stays lit for a few pictures after the button is up, a hold does not');

const t = mkdtempSync(join(tmpdir(), 'meridian-trial-selftest-'));
try {
  for (const n of ['b.patch', 'z.diff', 'a.patch', 'README.md']) writeFileSync(join(t, n), '');
  ok(parkPatches(t).map((f) => basename(f)).join() === 'z.diff,a.patch,b.patch', 'a park applies its diff first, then its patches by name, and nothing else');
  ok(linkTemplates(join(t, 'data'), { APPDATA: join(t, 'nothing-here') }) === null && !existsSync(join(t, 'nothing-here')) && !existsSync(join(t, 'data')), 'with no templates installed the helper says so (null) and makes nothing');
} finally { rmSync(t, { recursive: true, force: true }); }

{
  // held pictures (webm.mjs): files made here as the browser's recorder lays them out, a Segment and a Cluster of unknown size and one SimpleBlock a picture
  const unknown = [0x01, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff];
  const cluster = (at, rel) => Buffer.from([0x1f, 0x43, 0xb6, 0x75, ...unknown, 0xe7, 0x82, at >> 8, at & 255, ...rel.flatMap((t) => [0xa3, 0x85, 0x81, t >> 8, t & 255, 0x80, 0x00])]);
  const webm = (times) => Buffer.concat([Buffer.from([0x1a, 0x45, 0xdf, 0xa3, 0x80, 0x18, 0x53, 0x80, 0x67, ...unknown]),
    ...[0, 1, 2, 3, 4, 5, 6, 7, 8, 9].map((k) => { const of = times.filter((t) => Math.floor(t / 1000) === k); return of.length ? cluster(k * 1000, of.map((t) => t - k * 1000)) : Buffer.alloc(0); })]);
  const at = (n, edit = (t) => t) => Array.from({ length: n }, (_, i) => edit(i * 50, i)).filter((t) => t !== null);
  const read = (times) => judgePictures(pictureTimes(webm(times)), { fps: 20, count: 160 });
  ok(pictureTimes(webm(at(160))).join() === at(160).join(), 'the times of a recording\'s pictures are read back, cluster by cluster');
  ok(read(at(160)).ok && read(at(160, (t, i) => t + (i % 3) * 20)).ok, 'an even recording and an unsteady one with no stop are accepted');
  const start = read(at(160, (t, i) => (i > 10 && i < 33 ? null : t))), late = read(at(160, (t) => (t > 4000 && t < 4400 ? null : t)));
  ok(!start.ok && start.holds.length === 1 && start.holds[0].at === 500 && start.holds[0].ms === 1150 && !late.ok && late.holds[0].at === 4000, `a picture held near the start or later is refused and said where (${start.why})`);
  ok(!read(at(160, (t, i) => (i % 2 ? null : t))).ok, 'a recording with half its pictures is refused, though none is held long');
  ok(!read(at(120)).ok && !read(at(160, (t) => t + 400)).ok && !read([]).ok, 'one that ends early, starts late or has no picture is refused');
  // the recording itself, on a stand-in page: a held take is tried again, and three held takes leave no file
  const d = mkdtempSync(join(tmpdir(), 'meridian-webm-selftest-'));
  try {
    for (let i = 0; i < 160; i++) writeFileSync(join(d, `f-${String(i + 1).padStart(5, '0')}.jpg`), 'x');
    const page = (takes) => ({ send: async () => null, eval: async (e) => (e === 'window.__webm' ? webm(takes.shift()).toString('base64') : e.startsWith('Boolean') ? true : null) });
    const held = () => at(160, (t, i) => (i > 10 && i < 33 ? null : t)), out = join(d, 'clip.webm');
    const second = await recordWebm(page([held(), at(160)]), d, { fps: 20, out });
    ok(second.tries === 2 && second.pictures === 160 && existsSync(out), 'a held take is thrown away and the next one written');
    let why = ''; try { await recordWebm(page([held(), held(), held()]), d, { fps: 20, out }); } catch (e) { why = e.message; }
    ok(/held a picture on all 3 tries/.test(why) && !existsSync(out), 'three held takes write no file, take the older one away and say so');
  } finally { rmSync(d, { recursive: true, force: true }); }
}

console.log(fails ? `TRIAL CLIPS: ${fails} check(s) FAILED` : 'TRIAL CLIPS: all checks ok');
process.exit(fails ? 1 : 0);
