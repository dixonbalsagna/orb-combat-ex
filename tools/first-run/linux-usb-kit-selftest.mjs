// Self-test of the USB-stick reading kit (tools/first-run/linux-usb-kit.mjs, linux-usb-reading.sh): the drive's folder is made, and the script is RUN with a stand-in program that waits at a "warning" until
// keys are pressed, and stand-ins for the hidden screen, its window keeper and the key presser.   node tools/first-run/linux-usb-kit-selftest.mjs
import { createHash } from 'node:crypto';
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { delimiter, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { makeDrive, READING_NAME, READING_TEMPLATE } from './linux-usb-kit.mjs';
import { targz } from '../lib/targz.mjs';

let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const H = '0123456789abcdef', ARCHIVE = 'orb-combat-ex-linux-x86_64.tar.gz';
const fwd = (p) => p.split('\\').join('/');

const text = readFileSync(READING_TEMPLATE, 'utf8').split('\r').join('');
const code = text.split('\n').filter((l) => !l.trim().startsWith('#')).join('\n');
check('the script deletes nothing and sends nothing (the one network use is apt, for the hidden screen\'s programs)', !/(^|[;&|\s])(rm|curl|wget|nc|ssh|scp|sftp)\s/.test(code) && !/https?:\/\//.test(code));
const presses = code.split('\n').filter((l) => /xdotool key/.test(l));
check('keys are pressed in one place only, on the script\'s own hidden screen, after it checks that screen is still its own (RL-302)', presses.length === 1 && /^\s*DISPLAY=":\$screen" WAYLAND_DISPLAY= xdotool key /.test(presses[0]) && /press\(\) \{\s*\n\s*\{ \[ -n "\$xvfb" \] && kill -0 "\$xvfb"/.test(code) && /that screen is a person's/.test(code));
const launch = code.split('\n').filter((l) => /--write-movie/.test(l) || /"\$bin" --display-driver/.test(l)).join(' ');
check('the program is started unchanged and with no skip word: engine words only (RL-302 condition 2)', /--write-movie/.test(launch) && !/--(bench|frames|shot|nonotice|flashcap|study|seed|nointro)\b/.test(code.split('\n').filter((l) => /--write-movie|"\$bin" --display-driver/.test(l)).join('\n')) && !/ -- /.test(launch));
check('the first-start script holds no key press and no recording (RL-302 condition 3)', !/xdotool|--write-movie/.test(readFileSync(join(dirname(READING_TEMPLATE), 'linux-first-start.sh'), 'utf8')));

const win = process.platform === 'win32';
const sh = process.env.ORB_SELFTEST_SH || (win ? ['C:/Program Files/Git/usr/bin/sh.exe', 'C:/Program Files/Git/bin/sh.exe'].find((p) => existsSync(p)) : '/bin/sh');
const dir = mkdtempSync(join(tmpdir(), 'usb-kit-'));
try {
  // a stand-in program: the headless test prints the result; asked for a movie it writes "frames" all the time: the same picture at its warning, another at the card after Up and Return, a new one each
  // frame after Escape (STAND_STILL: even then the same one). STAND_END_AFTER: that many frames after the hand-over it shows a still end card, whose "save" answers Down, Return. The keys reach it
  // through a file the stand-in presser writes. NOTHING HERE MAY DEPEND ON HOW FAST THE STAND-IN WRITES: a Linux runner writes frames several times as fast as Git's shell on Windows.
  const program = Buffer.from(`#!/bin/sh
movie=""; prev=""
for a in "$@"; do case "$prev" in --write-movie) movie=$a ;; esac; prev=$a; done
case "$*" in
  *--write-movie*)
    echo "OpenGL API 4.5 stand-in - Compatibility"; echo "args: $*"; echo "display=$DISPLAY"; d=$(dirname "$movie"); i=0; after=0; deaf=""; lit=""; began=0; [ -f "$KEYS" ] && began=$(wc -l < "$KEYS" | tr -d ' ') 
    state=loading; read=$began
    while [ "$i" -lt 6000 ]; do
      total=0; [ -f "$KEYS" ] && total=$(wc -l < "$KEYS" | tr -d ' ')
      while [ "$read" -lt "$total" ]; do
        read=$((read+1)); k=$(sed -n "\${read}p" "$KEYS")
        case "$state:$k" in
          loading:*) ;;
          warning:Up) if [ -n "\${STAND_DEAF:-}" ] && [ -z "$deaf" ]; then deaf=1; else state=lit; fi ;;
          lit:Return) state=card ;;
          card:Escape) state=match ;;
          match:y) state=computer ;;
          end:Down) lit=save ;;
          end:Return) if [ "$lit" = "save" ]; then r="$XDG_DATA_HOME/godot/app_userdata/Orb Combat EX/reports"; mkdir -p "$r"; printf '{"kind":"orb-solo-match","replay":{"seed": %s,"ticks":1}}' "\${STAND_SEED:-$$}" > "$r/solo-x-main-1-save.json"; fi ;;
        esac
      done
      case "$state" in
        loading) pic="loading $i"; [ "$i" -ge 25 ] && state=warning ;;
        warning) pic=warning ;;
        lit) pic=lit ;;
        card) pic=card ;;
        match) pic="match $i" ;;
        computer) if [ -n "\${STAND_STILL:-}" ]; then pic=stuck; else pic="match $i"; fi; after=$((after+1)); if [ -n "\${STAND_END_AFTER:-}" ] && [ "$after" -ge "$STAND_END_AFTER" ]; then state=end; fi ;;
        end) pic="end card" ;;
      esac
      printf '%s\\n' "$pic" > "$d/frame$(printf '%08d' "$i").png"; i=$((i+1)); sleep 0.02
    done ;;
  *--bench*) echo "gameplay hash at tick 2400: ${H}" ;;
  *) exec sleep 30 ;;
esac
`);
  const archive = join(dir, ARCHIVE);
  writeFileSync(archive, targz([{ name: 'game', dir: true, mode: 0o755 }, { name: 'game/orb-combat-ex.x86_64', data: program, mode: 0o755 }]));
  const sum = createHash('sha256').update(readFileSync(archive)).digest('hex');
  const record = join(dir, 'build-record.txt');
  writeFileSync(record, ['file ' + ARCHIVE, 'size 1 bytes', 'sha256 ' + sum, 'version 0', 'bench gameplay hash at tick 2400: ' + H, ''].join('\n'));
  const drive = join(dir, 'drive');
  const names = makeDrive({ record, archive, out: drive });
  check('the drive gets the package, the first start and the reading script', names.length === 3 && names.every((n) => existsSync(join(drive, n))) && readFileSync(join(drive, READING_NAME), 'utf8').includes(`WANT_SUM="${sum}"`));
  const refuses = (o) => { try { makeDrive(o); return ''; } catch (e) { return e.message; } };
  const other = join(dir, 'other'); mkdirSync(other); writeFileSync(join(other, ARCHIVE), 'not the file');
  check('a package that is not the record\'s is not put on a drive', /not the file the record names/.test(refuses({ record, archive: join(other, ARCHIVE), out: join(dir, 'd2') })) && !existsSync(join(dir, 'd2')));
  check('a folder that holds a kit or a reading already is not written over', /nothing is overwritten/.test(refuses({ record, archive, out: drive })));
  if (!sh) console.log('note: no sh found: the script itself was not run');
  else {
    const bin = join(dir, 'bin'); mkdirSync(bin);
    const stand = { Xvfb: '#!/bin/sh\n[ -n "${STAND_XVFB_DIES:-}" ] && exit 1\nexec sleep 120\n', openbox: '#!/bin/sh\nexec sleep 120\n', xdotool: '#!/bin/sh\n# stand-in presser: writes each key and the screen it was aimed at\nfor k in "$@"; do case "$k" in key|--clearmodifiers) continue ;; esac; echo "$k" >> "$KEYS"; echo "$k $DISPLAY" >> "$KEYS.where"; done\n' };
    for (const [n, body] of Object.entries(stand)) { writeFileSync(join(bin, n), body); try { chmodSync(join(bin, n), 0o755); } catch { /* windows */ } }
    const run = (name, env = {}) => {
      const at = join(dir, name);
      makeDrive({ record, archive, out: at });
      const keys = fwd(join(dir, `${name}.keys`));
      const r = spawnSync(sh, [fwd(join(at, READING_NAME))], { encoding: 'utf8', input: '\ny\n', timeout: 300000,
        env: { ...process.env, PATH: `${bin}${delimiter}${process.env.PATH}`, KEYS: keys, ORB_FIRST_START_ANY_SYSTEM: '1', ORB_FIRST_START_WAIT: '2', ORB_READING_SCREEN_WAIT: '1', ORB_READING_ANY_SPACE: '1', ORB_READING_MODE: 'trial', ORB_READING_FRAMES: '40', ORB_READING_SETTLE: '3', ORB_READING_KEY_WAIT: '8', ORB_READING_MIN_DISTINCT: '10', ORB_READING_POLL: '0.5', ORB_READING_LIMIT: '90', DISPLAY: ':0', ...env } });
      const read = (f) => (existsSync(f) ? readFileSync(f, 'utf8') : '');
      return { r, at, out: `${r.stdout}${r.stderr}`, rec: read(join(at, 'reading', 'record.txt')), keys: read(keys).split('\n').filter(Boolean), where: read(`${keys}.where`).split('\n').filter(Boolean), log: read(join(at, 'reading', 'match-1', 'game.log')) };
    };
    const a = run('good');
    check('a whole run: first start, the warning waited for and pressed, the match recorded, the record says so', a.r.status === 0 && /match 1: frames \d+; the warning is in frame \d+; the match from frame \d+, \d+ frames, \d+ different pictures; OpenGL API 4\.5/.test(a.rec) && /pressed by this script, on the hidden screen only/.test(a.rec) && a.rec.includes(sum) && a.rec.includes(H), `${a.r.status} ${a.out}\n${a.rec}`);
    check('the keys are Up, Return, Escape, y, in that order, every one aimed at the hidden screen and none at the person\'s', a.keys.join() === 'Up,Return,Escape,y' && a.where.length === 4 && a.where.every((l) => / :9\d$/.test(l)), `${a.keys.join()} | ${a.where.join(';')}`);
    const frames = existsSync(join(a.at, 'reading', 'match-1', 'frames')) ? readdirSync(join(a.at, 'reading', 'match-1', 'frames')) : [];
    const clip = frames.includes('clip.json') ? JSON.parse(readFileSync(join(a.at, 'reading', 'match-1', 'frames', 'clip.json'), 'utf8')) : {};
    check('the frames are on the drive with their clip file; the game was on the hidden screen with engine words only', frames.length > 60 && clip.matchFrom > clip.warningFrame && /display=:9\d/.test(a.log) && /args: --display-driver x11 --rendering-driver opengl3 --audio-driver Dummy --write-movie \S+ --fixed-fps 60\s*$/m.test(a.log), `${frames.length} ${JSON.stringify(clip)} ${a.log}`);
    check('the record names no folder or computer', a.rec !== '' && !a.rec.includes(a.at) && !a.rec.includes(fwd(a.at)), a.rec);
    const t = run('still', { STAND_STILL: '1', ORB_READING_LIMIT: '15' });
    check('a game that stays on one picture after the presses is refused, and no reading comes of it', t.r.status === 1 && /never saw the match moving|recorded a STILL PICTURE/.test(t.out) && !/Done\. Shut the computer down/.test(t.out), t.out);
    // the card after the save is 100 frames against a match of 40, so the card outnumbers the match at any speed (as it did on the Linux runner)
    const counted = { ORB_READING_MODE: 'counted', ORB_READING_SAVE_EVERY: '1', ORB_READING_END_FRAMES: '100', STAND_END_AFTER: '40' };
    const c = run('counted', counted);
    const kept = [1, 2, 3].map((n) => (existsSync(join(c.at, 'reading', `match-${n}`, 'match.json')) ? JSON.parse(readFileSync(join(c.at, 'reading', `match-${n}`, 'match.json'), 'utf8')) : null));
    check('counted: three matches, each to its end card, its saved match file on the drive and its seed in the record', c.r.status === 0 && kept.every((k) => k && k.replay) && (c.rec.match(/to its end card \(saved at frame \d+\), seed \d+/g) || []).length === 3 && /mode: counted/.test(c.rec) && /cannot be asked for/.test(c.rec), `${c.r.status} ${c.out.slice(-900)}\n${c.rec}`);
    check('counted: Down and Return are pressed only after the hand-over, and only on the hidden screen', c.keys.slice(0, 4).join() === 'Up,Return,Escape,y' && c.keys.slice(4, 6).join() === 'Down,Return' && c.where.every((l) => / :9\d$/.test(l)), c.keys.slice(0, 12).join());
    const left = [...c.rec.matchAll(/(\d+) frames, \d+ different pictures; to its end card [^\n]*; movement judged on (\d+) frames \(the still card at the end, (\d+) frames, left out\)/g)];
    check('counted: the still card at the end is left out of the movement check, and the record says how many frames', left.length === 3 && left.every((l) => Number(l[1]) === Number(l[2]) + Number(l[3]) && Number(l[3]) >= 90 && Number(l[3]) > Number(l[2])), c.rec);
    const same = run('sameseed', { ...counted, STAND_SEED: '777' });
    check('counted: a seed that comes twice is said', /THE SAME SEED AS AN EARLIER MATCH/.test(same.rec), same.rec);
    const frozen = run('countedstill', { ...counted, STAND_STILL: '1' });
    check('counted: a match that never moved is refused even though it reached its card and was saved', frozen.r.status === 1 && /recorded a STILL PICTURE/.test(frozen.out) && /VOID/.test(frozen.rec) && !/Done\. Shut the computer down/.test(frozen.out), `${frozen.out.slice(-600)}\n${frozen.rec}`);
    const long = run('longstill', { ...counted, STAND_END_AFTER: '20', ORB_READING_CARD_SLACK: '0' });
    check('counted: a still run too long to be the card stays in the movement check', long.r.status === 1 && /recorded a STILL PICTURE/.test(long.out) && !/left out/.test(long.rec), `${long.out.slice(-600)}\n${long.rec}`);
    const noend = run('noend', { ORB_READING_MODE: 'counted', ORB_READING_SAVE_EVERY: '1', ORB_READING_MAX_FRAMES: '150' });
    check('counted: a match that never reaches its end card is given up and said, with no reading made of it', noend.r.status === 1 && /did not reach its end card/.test(noend.out) && !/Done\. Shut the computer down/.test(noend.out), noend.out.slice(-600));
    const two = run('two', { ORB_READING_MODE: 'counted', ORB_READING_MATCHES: '2' });
    check('counted: fewer than three matches is refused before anything is recorded', two.r.status === 1 && /at least three matches/.test(two.out) && two.keys.length === 0, two.out.slice(-300));
    const deaf = run('deaf', { STAND_DEAF: '1' });
    check('a key the game missed is sent again, only because the picture did not change, and the log says so', deaf.r.status === 0 && /Up changed the picture \(sent 2 time\(s\)\)/.test(deaf.out) && deaf.keys.filter((k) => k === 'Up').length === 2 && deaf.keys.filter((k) => k === 'Return').length === 1, `${deaf.keys.join()} ${deaf.out.slice(-500)}`);
    check('every step is logged with its frame and second, on the drive too', /step: the first screen held still \(the flashing warning\) \(frame \d+, second \d+\)/.test(a.out) && /step: the match is moving/.test(a.out) && existsSync(join(a.at, 'reading', 'steps.txt')), a.out.slice(-700));
    const gone = run('gone', { STAND_XVFB_DIES: '1' });
    check('with no hidden screen of its own it presses nothing', gone.r.status === 1 && gone.keys.length === 0, `${gone.keys.join()} ${gone.out}`);
  }
} finally { rmSync(dir, { recursive: true, force: true }); }
console.log(failed ? `linux usb kit self-test FAILED: ${failed} of ${ran}` : `linux usb kit self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
