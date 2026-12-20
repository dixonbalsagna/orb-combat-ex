// Self-test of tools/clips/desktop-record.mjs and of the workflow that uses it: the numbers of a made-up recording, nothing but the record written, and the workflow uploading nothing else.
//   node tools/clips/desktop-record-selftest.mjs
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { buildLine, settingsFile, makeRecord, measure, pngSize, recordText, warningNote } from './desktop-record.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = join(HERE, '..', '..');
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const png = (w, h, tail) => { const b = Buffer.alloc(24); b.writeUInt32BE(0x89504e47, 0); b.writeUInt32BE(0x0d0a1a0a, 4); b.writeUInt32BE(13, 8); b.write('IHDR', 12, 'latin1'); b.writeUInt32BE(w, 16); b.writeUInt32BE(h, 20); return Buffer.concat([b, Buffer.from(tail)]); };
const tmp = mkdtempSync(join(tmpdir(), 'dcap-'));
try {
  const fr = join(tmp, 'frames'), out = join(tmp, 'out'), prog = join(tmp, 'game');
  mkdirSync(fr);
  writeFileSync(prog, 'program bytes');
  writeFileSync(join(fr, 'frame00000000.png'), png(1152, 648, 'a'));
  writeFileSync(join(fr, 'frame00000001.png'), png(1152, 648, 'b'));
  writeFileSync(join(fr, 'frame.wav'), 'sound');
  check('a PNG\'s size is read from its head, and another file gives none', JSON.stringify(pngSize(png(640, 360, 'x'))) === '{"w":640,"h":360}' && pngSize(Buffer.from('not a picture at all, really')) === null);
  const m = measure(fr);
  check('the frames are counted (not the sound), with their size and bytes', m.frames === 2 && m.sizes.join() === '1152x648' && m.bytes === 50 && /^[0-9a-f]{64}$/.test(m.sha256));
  writeFileSync(join(fr, 'frame00000001.png'), png(1152, 648, 'c'));
  check('the checksum over the frames changes when one frame changes', measure(fr).sha256 !== m.sha256);
  const r = makeRecord({ frames: fr, program: prog, commit: 'abc1234', asked: 2, bench: 'gameplay hash at tick 9: aa', motion: 'moves', note: 'warning in frame 3, pressed by script' });
  check('the record says how the match was started', recordText(r).includes('How it was started: warning in frame 3, pressed by script'));
  const t = recordText(r);
  check('the record holds the commit, the count, the size, both checksums, and says nothing was kept', r.recorded && t.includes('2 frames (asked 2) at 1152x648') && t.includes('Commit abc1234') && t.includes(r.program.sha256) && t.includes(r.recording.sha256) && /No frame, clip or program was kept/.test(t) && !/frame\d/.test(JSON.stringify(r)));
  check("the record can name another screen than the Linux kit's own (a hosted Windows runner's desktop, RL-449), and says the Linux one by default", /on a hosted runner's own desktop;/.test(warningNote({ warningFrame: 90, matchFrom: 300 }, "a hosted runner's own desktop").line) && /hidden screen the job started itself/.test(warningNote({ warningFrame: 90, matchFrom: 300 }).line));
  check("a warning before the fight is said, with who pressed it; one after it, none, or no clip file is a finding (RL-348)", warningNote({ warningFrame: 90, matchFrom: 300 }).ok && /came before any fight \(frame 90/.test(warningNote({ warningFrame: 90, matchFrom: 300 }).line) && /pressed by script, on the hidden screen the job started itself/.test(warningNote({ warningFrame: 90, matchFrom: 300 }).line) && [{ warningFrame: 400, matchFrom: 300 }, { warningFrame: -1, matchFrom: 300 }, { matchFrom: 300 }, null].every((c) => !warningNote(c).ok && warningNote(c).line.startsWith('FINDING (G6)')));
  check("the build line names both edits and says it is not the full program or a package; either one missing or off is a finding", (() => { const g = buildLine(true, true); return g.ok && /NOT the full program, and NOT a package/.test(g.line) && /Reduce flashing lock \(lock_reduce_flashing true/.test(g.line) && /testers' menu.*\(testers_package true\)/.test(g.line) && [[false, true], [true, false], [null, true], [true, null]].every(([a, b]) => { const x = buildLine(a, b); return !x.ok && x.line.startsWith('FINDING'); }); })());
  const NL = String.fromCharCode(10);
  const kitRec = ['mode: trial', 'a settings file beside this script\'s own copy set the recording to 1280 by 800 (RL-326). The file, whole (override.cfg):', '    | [display]', '    | window/size/viewport_width=1280', '    | window/size/viewport_height=800', 'the script chose Against the computer'].join(NL);
  check('the override.cfg is read whole from the kit\'s record, and only the two display-size lines are allowed', (() => { const g = settingsFile(kitRec), more = settingsFile(kitRec.replace('    | window/size/viewport_height=800', '    | window/size/viewport_height=800' + NL + '    | [autoload]')), none = settingsFile('mode: trial'); return g.ok && g.lines.join('|') === '[display]|window/size/viewport_width=1280|window/size/viewport_height=800' && /RL-326/.test(g.line) && !more.ok && more.line.startsWith('FINDING') && more.lines.includes('[autoload]') && !none.ok && none.line.startsWith('FINDING'); })());
  const kitSh = readFileSync(join(ROOT, 'tools', 'first-run', 'linux-usb-reading.sh'), 'utf8');
  check('the kit still writes that file with those lines and prints it whole into its record', kitSh.includes('[display]\\n\\nwindow/size/viewport_width=%s\\nwindow/size/viewport_height=%s\\n') && kitSh.includes('The file, whole (override.cfg):'));
  writeFileSync(join(tmp, 'kit.txt'), kitRec);
  const C = (...a) => spawnSync(process.execPath, [join(HERE, 'desktop-record.mjs'), ...a], { encoding: 'utf8', timeout: 60000 });
  const ok = C('--frames', fr, '--program', prog, '--commit', 'abc1234', '--asked', '2', '--out', out);
  check('the command writes record.json and record.md and nothing else', ok.status === 0 && readdirSync(out).sort().join() === 'record.json,record.md', ok.stderr);
  const none = join(tmp, 'none');
  mkdirSync(none);
  const no = C('--frames', none, '--program', prog, '--commit', 'abc1234', '--asked', '2', '--out', join(tmp, 'out2'));
  check('no frame recorded is the finding: exit 1, and the record says so', no.status === 1 && readFileSync(join(tmp, 'out2', 'record.md'), 'utf8').includes('recorded NO frame'));
  writeFileSync(join(tmp, 'clip.json'), '{"warningFrame":1,"matchFrom":2}');
  writeFileSync(join(tmp, 'bad.json'), '{"matchFrom":2}');
  const built = join(tmp, 'built-game'), plain = join(tmp, 'plain-game');
  writeFileSync(built, 'x {"lock_reduce_flashing": true, "testers_package": true} x');
  writeFileSync(plain, 'x {"lock_reduce_flashing": true, "testers_package": false} x');
  const full = C('--frames', fr, '--program', plain, '--commit', 'a', '--asked', '2', '--out', join(tmp, 'p'), '--clip', join(tmp, 'clip.json'), '--kit-record', join(tmp, 'kit.txt'));
  check('the command: a program that does not hold both edits exits 1 and the record says FINDING', full.status === 1 && readFileSync(join(tmp, 'p', 'record.md'), 'utf8').includes('FINDING: this build should have been made'), full.stderr);
  const good = C('--frames', fr, '--program', built, '--commit', 'a', '--asked', '2', '--out', join(tmp, 'g'), '--clip', join(tmp, 'clip.json'), '--kit-record', join(tmp, 'kit.txt'));
  const noKit = C('--frames', fr, '--program', built, '--commit', 'a', '--asked', '2', '--out', join(tmp, 'nk'), '--clip', join(tmp, 'clip.json'));
  check('the command: the record prints the settings file; without the kit\'s record it is a finding', readFileSync(join(tmp, 'g', 'record.md'), 'utf8').includes('    window/size/viewport_width=1280') && noKit.status === 1 && readFileSync(join(tmp, 'nk', 'record.md'), 'utf8').includes('does not print the settings file'), good.stderr + noKit.stderr);
  const bad = C('--frames', fr, '--program', built, '--commit', 'a', '--asked', '2', '--out', join(tmp, 'b'), '--clip', join(tmp, 'bad.json'), '--kit-record', join(tmp, 'kit.txt'));
  check('the command: the warning line goes into the record; a recording without the warning first exits 1 and says FINDING', good.status === 0 && readFileSync(join(tmp, 'g', 'record.md'), 'utf8').includes('came before any fight') && readFileSync(join(tmp, 'g', 'record.md'), 'utf8').includes("testers' menu") && bad.status === 1 && readFileSync(join(tmp, 'b', 'record.md'), 'utf8').includes('FINDING (G6)'), good.stderr + bad.stderr);
  check('an output folder that is the frames folder is refused', C('--frames', fr, '--program', prog, '--commit', 'a', '--asked', '1', '--out', fr).status === 2);

  const yml = readFileSync(join(ROOT, '.github', 'workflows', 'desktop-capture.yml'), 'utf8').split(String.fromCharCode(13)).join('');
  const up = yml.slice(yml.indexOf('actions/upload-artifact'));
  const paths = (/path: \|\n((?:\s{12}.*\n)+)/.exec(up) || [])[1] || '';
  check('the workflow is started by hand only', /\non:\n {2}workflow_dispatch:/.test(yml) && !/\n {2}(push|pull_request|schedule):/.test(yml));
  check('the one upload takes record.json and record.md and nothing else', (yml.match(/upload-artifact/g) || []).length === 1 && paths.trim().split('\n').map((l) => l.trim()).join() === '${{ runner.temp }}/record/record.json,${{ runner.temp }}/record/record.md', paths);
  check('the match is started and recorded by the reading kit, in trial mode; the workflow itself presses no key (RL-302: the press lives only in the reading tool)', /sh "\$\{RUNNER_TEMP\}\/drive\/RUN-READING\.sh"/.test(yml) && /ORB_READING_MODE=trial/.test(yml) && /linux-usb-kit\.mjs/.test(yml) && !/xdotool (key|keydown|keyup|click|type)/.test(yml) && !/--write-movie "\$\{/.test(yml));
  const kit = readFileSync(join(ROOT, 'tools', 'first-run', 'linux-usb-reading.sh'), 'utf8');
  check("the kit still presses only on the hidden screen it made, and refuses otherwise", /press\(\) \{[\s\S]*?kill -0 "\$xvfb"[\s\S]*?nothing is pressed[\s\S]*?\[ "\$\{DISPLAY:-\}" != ":\$screen" \][\s\S]*?xdotool/.test(kit) && /Xvfb ":\$screen"/.test(kit));
  check('the record is given the kit\'s clip.json, and no step still says that nothing is pressed (RL-348)', /--clip "\$\{frames\}\/clip\.json"/.test(yml) && !/nothing is pressed/i.test(yml));
  check('the workflow makes exactly the two edits the record names: the lock and the testers\' menu, then the route check for testers', /desktop-package\.mjs lock /.test(yml) && /desktop-package\.mjs testers /.test(yml) && /desktop-package\.mjs routes [^\n]*--testers/.test(yml));
  check('the record is given the kit\'s own record.txt', /--kit-record "\$\{RUNNER_TEMP\}\/drive\/reading\/record\.txt"/.test(yml));
  check('the package is locked and its routes checked before it is exported', yml.indexOf('desktop-package.mjs lock') > 0 && yml.indexOf('desktop-package.mjs routes') < yml.indexOf('--export-release'));
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
console.log(failed ? `desktop record self-test FAILED: ${failed} of ${ran}` : `desktop record self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
