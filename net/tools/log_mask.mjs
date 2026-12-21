// Online play's log check (Legal's online terms B3; docs/net/plans/online-webrtc.md, part c). A code is an address: it must never be in any
// output, the WebRTC add-on's and Godot's included. This reads a run's whole output and the needles the run wrote (every code, ICE user name
// and password, fingerprint and candidate address it made, one per line), prints the output with each of them masked, and with any SDP or
// candidate line and any IPv4 address masked too, and fails when there was anything to mask. It never prints what it masked.
// A run that left no needles file still has its output printed masked (the patterns), and fails.
//   node net/tools/log_mask.mjs --log <file> --needles <file>
//   node net/tools/log_mask.mjs --source-check [root]   Legal RL-438: online play's test switches (NetOnlineCode.localTest and testBreak,
//                                                        NetWebRtc.servers) are set only by the checks in net/tools/; nowhere else in the game
//   node net/tools/log_mask.mjs --self-test
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const PATTERNS = [
  ['a description or candidate line', /a=candidate|\bcandidate:\d|ice-ufrag|ice-pwd|fingerprint:sha-256|\btyp (?:host|srflx|prflx|relay)\b|m=application /gi],
  ['an IPv4 address', /\b(?!127\.0\.0\.1\b)(?!0\.0\.0\.0\b)(?:\d{1,3}\.){3}\d{1,3}\b/g],
];
const MIN_NEEDLE = 4;

// A test switch set: assigned (`=`, not `==`), or named as a string (set("localTest", ...), and the like). Declarations are `static var x: T = ...`,
// which these don't match, and reads (`!=`, `==`, in a condition) aren't sets.
const SETS = [/\b(?:localTest|testBreak)\s*=(?!=)/, /\bNetWebRtc\.servers\s*=(?!=)/, /["'](?:localTest|testBreak|servers)["']/];
const ALLOWED_DIR = 'net/tools/';

/** The lines of the given files ({path: text}) that set a test switch outside net/tools/: [path:line: text]. Pure. */
export function switchSets(files) {
  const out = [];
  for (const [path, text] of Object.entries(files)) {
    if (path.startsWith(ALLOWED_DIR) || !path.endsWith('.gd')) continue;
    String(text).split(/\r?\n/).forEach((l, i) => {
      const code = l.replace(/#.*$/, '');
      if (SETS.some((re) => re.test(code))) out.push(`${path}:${i + 1}: ${l.trim().slice(0, 120)}`);
    });
  }
  return out;
}

function sourceCheck(root) {
  const paths = execFileSync('git', ['ls-files', '*.gd'], { cwd: root, encoding: 'utf8' }).split(/\r?\n/).filter(Boolean);
  const files = {};
  for (const p of paths) files[p] = readFileSync(join(root, p), 'utf8');
  const bad = switchSets(files);
  if (bad.length) {
    console.error(`log_mask source check: online play's test switches set outside ${ALLOWED_DIR} (Legal RL-438):\n  ${bad.join('\n  ')}`);
    process.exit(1);
  }
  console.log(`log_mask source check: ${paths.length} scripts read; the test switches are set only in ${ALLOWED_DIR}`);
}

/** The text with every needle and pattern masked, and how many of each kind were found. Pure. */
export function mask(text, needles) {
  const found = {};
  const ns = [...new Set(needles.map((n) => String(n).trim()).filter((n) => n.length >= MIN_NEEDLE))].sort((a, b) => b.length - a.length);
  const lines = String(text).split(/\r?\n/).map((line) => {
    let l = line;
    for (const n of ns) {
      if (l.includes(n)) {
        found['a code, credential or address the run made'] = (found['a code, credential or address the run made'] || 0) + 1;
        l = l.split(n).join('<masked>');
      }
    }
    for (const [kind, re] of PATTERNS) {
      const m = l.match(re);
      if (m) {
        found[kind] = (found[kind] || 0) + m.length;
        l = l.replace(re, '<masked>');
      }
    }
    return l;
  });
  return { out: lines.join('\n'), found };
}

function selfTest() {
  const fails = [];
  const check = (c, s) => { if (!c) fails.push(s); };
  const needles = ['ABCDEFGHJKMNPQRSTVWXYZ0123456789', 'Ab3d', 'abcdefghijklmnopqrstuv', '10.1.0.4', 'ab', ''];
  const log = ['Godot Engine v4.7.2.stable.official - https://godotengine.org', 'a line with ABCDEFGHJKMNPQRSTVWXYZ0123456789 in it',
    'rtc: a=candidate:1 1 UDP 2122317823 10.1.0.4 50000 typ host', 'ice user Ab3d', 'connecting to 198.51.100.9 port 4000',
    'at 127.0.0.1 and 0.0.0.0', 'WebRTCPeerConnectionExtension::_initialize', 'ok  the link is open'].join('\n');
  const r = mask(log, needles);
  check(!r.out.includes('ABCDEFGHJKMNPQRSTVWXYZ0123456789') && !r.out.includes('Ab3d') && !r.out.includes('10.1.0.4') && !r.out.includes('198.51.100.9'), 'every needle and address is masked');
  check(!/a=candidate|typ host/.test(r.out), 'a candidate line is masked');
  check(r.found['a code, credential or address the run made'] >= 3 && r.found['an IPv4 address'] >= 1 && r.found['a description or candidate line'] >= 1, 'each kind is counted');
  check(r.out.includes('Godot Engine v4.7.2.stable') && r.out.includes('127.0.0.1') && r.out.includes('::_initialize') && r.out.includes('ok  the link is open'), 'a version, loopback, a C++ name and a plain line are left alone');
  const clean = mask('Godot Engine v4.7.2.stable.official\nWEBRTC: 0 check(s) failed\nab ab ab', needles);
  check(Object.keys(clean.found).length === 0, 'a clean log finds nothing, and needles shorter than 4 are ignored');
  const files = {
    'net/online_code.gd': 'static var testBreak: String = ""\nstatic var localTest: bool = false\nif chk != x and testBreak != "check":\n\tif localTest or testBreak == "local":',
    'net/webrtc.gd': 'static var servers: Array = [STUN]\nfor s in servers:',
    'net/tools/webrtc_check.gd': 'NetWebRtc.servers = []\nNetOnlineCode.localTest = true\nNetOnlineCode.testBreak = "host"',
    'ui/hud/x.gd': 'NetOnlineCode.localTest = true',
    'render/core/y.gd': 'NetOnlineCode.set("testBreak", "local")\nNetWebRtc.servers = []\nvar a = 1   # testBreak = "x" in a comment',
    'net/lan.gd': 'NetOnlineCode.testBreak="check"',
    'tools/z.mjs': 'NetOnlineCode.localTest = true',
  };
  const sets = switchSets(files);
  check(sets.length === 4 && sets.some((l) => l.startsWith('ui/hud/x.gd:1')) && sets.some((l) => l.startsWith('render/core/y.gd:1')) && sets.some((l) => l.startsWith('render/core/y.gd:2'))
    && sets.some((l) => l.startsWith('net/lan.gd:1')), `the source check finds the four sets outside net/tools/ and nothing else (${sets.length}: ${sets.join(' | ')})`);
  check(switchSets({ 'net/online_code.gd': files['net/online_code.gd'], 'net/webrtc.gd': files['net/webrtc.gd'], 'net/tools/webrtc_check.gd': files['net/tools/webrtc_check.gd'] }).length === 0,
    'declarations, reads and net/tools/ checks are not sets');
  if (fails.length) { console.error(`log_mask self-test FAILED: ${fails.join('; ')}`); process.exit(1); }
  console.log('log_mask self-test: 7 checks, 0 failed');
}

const args = process.argv.slice(2);
if (args.includes('--self-test')) {
  selfTest();
} else if (args.includes('--source-check')) {
  const i = args.indexOf('--source-check');
  sourceCheck(args[i + 1] && !args[i + 1].startsWith('--') ? args[i + 1] : '.');
} else {
  const at = (k) => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : ''; };
  const logFile = at('--log');
  const needleFile = at('--needles');
  if (!logFile || !existsSync(logFile)) { console.error('log_mask: no log to read (--log <file>)'); process.exit(1); }
  const noNeedles = !needleFile || !existsSync(needleFile);
  const needles = noNeedles ? [] : readFileSync(needleFile, 'utf8').split(/\r?\n/);
  const { out, found } = mask(readFileSync(logFile, 'utf8'), needles);
  console.log(out);
  const kinds = Object.entries(found);
  if (noNeedles) {
    console.error('log_mask: the run left no needles file, so only the patterns were masked above (it may have stopped before it began): this fails');
    process.exit(1);
  }
  if (kinds.length) {
    console.error(`log_mask: the output held ${kinds.map(([k, n]) => `${n} x ${k}`).join(', ')} (masked above). A code is an address (Legal B3): find what printed it and silence it.`);
    process.exit(1);
  }
  console.log(`log_mask: clean (${needles.filter((n) => n.trim().length >= MIN_NEEDLE).length} needles looked for)`);
}
