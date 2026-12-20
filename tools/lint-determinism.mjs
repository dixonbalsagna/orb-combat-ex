// Determinism lint: the simulation must use our own math, RNG and clock, never the engine's (the engine's sin, cos, atan2, PI, randf or clock differ between platforms, builds and runs,
// and one of them in a hashed path breaks parity, replays and rollback). Twice in one week sim code used the engine's trig (epoch.gd sin/PI, calm.gd sin(deg_to_rad)); this makes it a failure.
//
//   node tools/lint-determinism.mjs [--root <repo root>] [--allow <file>] [--all] [--list] [--json]
//
// Scans every .gd file under sim/core, sim/director, sim/world and sim/input (not their tools/ and test/ folders, which are checks and run headless outside a match: --all includes them) and fails
// (exit 1) on a bare use of:
//   trig       sin cos tan asin acos atan atan2 sinh cosh tanh deg_to_rad rad_to_deg
//   constants  PI TAU
//   power/log  pow exp log (the engine's powers and logs differ in the last bit between platforms: SimDetMath.pow / exp / log are ours; sqrt is exact and passes)
//   float32    Vector3 (three float32s: planet points are three plain floats; Vector3i is integers and passes)
//   random     randf randi randf_range randi_range randfn rand_range randomize shuffle (a bare call or Array.shuffle / pick_random)  -- the sim has SimRng
//   clock      Time.<anything>, OS.get_ticks_msec, OS.get_ticks_usec, OS.get_unix_time, OS.get_system_time_*, OS.delay_*, Engine.get_frames_drawn, Engine.get_physics_frames
//   fused      engine-fma: the engine's blends and curves (lerp lerpf smoothstep remap wrapf ease cubic_interpolate cubic_interpolate_in_time
//              bezier_interpolate bezier_derivative, bare or as a method): a multiply-add compiled in C++, which a compiler for a machine with
//              fused multiply-add (Apple silicon) may round once where x64 rounds twice, so a Mac and a PC part by a bit (Simulation's Mac read,
//              2026-12-20). SimMathx.jlerp is ours; inverse_lerp and move_toward round alike everywhere and pass
//   text       sim-text-float: a printf float in a string ("%.1f", "%+.2f", "%5.2f", "%.0f"): the Windows printf rounds an exact half away from zero and the Linux and web ones to even ("%.1f" % -22.25 reads
//              -22.3 on Windows, -22.2 elsewhere), so the same match prints different text; use SimMathx.fixed(v, n) (Simulation, 2026-11-22). This rule reads the string, so it looks at the raw line (comments cut off).
// "Bare" means not after a dot or a name: SimDetMath.sin(x), SimMathx.PI and rng.randf() are our own and pass. A function definition ("func sin(") is not a use.
// Comments and the inside of strings are ignored. Allowed:
//   - a whole file: tools/determinism-allow.json { "files": [ { "path": "sim/core/detmath.gd", "why": "..." } ] } (the wrappers themselves, where the engine's function may be the thing wrapped)
//     an entry may carry "rule": "sim-text-float" (any rule id): then only that rule is allowed in that file, for a list an owner is to clear; its why says who and what
//   - a single line: a "# det-ok: <reason>" comment on the line or on the line directly above (a reason is required)
// Used by tools/validate.js (--lint) and CI.
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const DIRS = ['sim/core', 'sim/director', 'sim/world', 'sim/input'];
const SKIP_DIRS = new Set(['tools', 'test']);

const TRIG = ['sin', 'cos', 'tan', 'asin', 'acos', 'atan', 'atan2', 'sinh', 'cosh', 'tanh', 'deg_to_rad', 'rad_to_deg'];
const RANDOM = ['randf', 'randi', 'randf_range', 'randi_range', 'randfn', 'rand_range', 'randomize'];
const MATH = ['pow', 'exp', 'log'];
const NOT_AFTER = '(?<![.\\w$])';   // not a method of something, not part of a longer name
const RULES = [
  { id: 'engine-trig', re: new RegExp(`${NOT_AFTER}(${TRIG.join('|')})\\s*\\(`), what: "the engine's trig", use: 'SimDetMath' },
  { id: 'engine-math', re: new RegExp(`${NOT_AFTER}(${MATH.join('|')})\\s*\\(`), what: "the engine's pow, exp or log", use: 'SimDetMath.pow / exp / log' },
  { id: 'engine-vector3', re: /(?<![.\w$])Vector3(?!\w)/, sig: true, what: "a Vector3 (three float32s)", use: 'three plain floats, or an Array' },
  { id: 'engine-pi', re: new RegExp(`${NOT_AFTER}(PI|TAU)(?![\\w(])`), what: "the engine's PI/TAU", use: 'SimMathx.PI / SimMathx.TAU' },
  { id: 'engine-random', re: new RegExp(`${NOT_AFTER}(${RANDOM.join('|')})\\s*\\(`), what: "the engine's random numbers", use: 'SimRng' },
  { id: 'engine-random', re: /\.(shuffle|pick_random)\s*\(/, what: "the engine's random shuffle/pick (Array.shuffle, pick_random)", use: 'SimRng' },
  { id: 'engine-vector-trig', re: /\.(angle|angle_to|angle_to_point|rotated|from_angle|slerp|looking_at)\s*\(|(?<![.\w$])(lerp_angle|rotate_toward)\s*\(/, what: "a vector's angle or rotation (the engine's sin, cos and atan2 inside)", use: 'SimDetMath on the components' },
  { id: 'engine-fma', re: /(?<![.\w$])(lerp|lerpf|smoothstep|remap|wrapf|ease|cubic_interpolate|cubic_interpolate_in_time|bezier_interpolate|bezier_derivative)\s*\(|\.(lerp|cubic_interpolate|cubic_interpolate_in_time|bezier_interpolate|bezier_derivative)\s*\(/, what: "the engine's blend or curve (a multiply-add an FMA machine rounds once)", use: 'SimMathx.jlerp, or the maths spelled out in GDScript' },
  { id: 'engine-random', re: /RandomNumberGenerator/, what: "the engine's RandomNumberGenerator", use: 'SimRng' },
  { id: 'engine-clock', re: /(?<![.\w$])Time\s*\./, what: "the engine's Time clock", use: 'the tick count' },
  { id: 'engine-clock', re: /(?<![.\w$])OS\s*\.\s*(get_ticks_msec|get_ticks_usec|get_unix_time|get_system_time_secs|get_system_time_msecs|get_datetime|get_time|delay_msec|delay_usec)\s*\(/, what: "an OS clock", use: 'the tick count' },
  { id: 'engine-clock', re: /(?<![.\w$])Engine\s*\.\s*(get_frames_drawn|get_physics_frames|get_process_frames)\s*\(/, what: "the engine's frame counter", use: 'the tick count' },
  { id: 'sim-text-float', raw: true, re: /%[-+ 0#]*\d*\.\d+f/, what: "a printf float in text (Windows rounds an exact half away from zero, Linux and the web to even)", use: 'SimMathx.fixed(v, n)' },
];

/** The code of a line: comments and the inside of strings blanked (so a word in a note or a message is not a use). Returns { code, comment, cut } (cut: where the comment starts, the line's length when it has none). */
export function splitLine(line) {
  let code = '', i = 0, q = null;
  while (i < line.length) {
    const ch = line[i];
    if (q) {
      if (ch === '\\') { code += '  '; i += 2; continue; }
      if (ch === q) { q = null; code += ch; } else code += ' ';
      i++; continue;
    }
    if (ch === '"' || ch === "'") { q = ch; code += ch; i++; continue; }
    if (ch === '#') return { code, comment: line.slice(i + 1), cut: i };
    code += ch; i++;
  }
  return { code, comment: '', cut: line.length };
}

const DEF_HEAD = /^\s*(static\s+)?func\s+\w+\s*\([^)]*\)\s*(->\s*[\w\[\], .]+)?\s*:/;
const WAIVER = /\bdet-ok:\s*(\S.*)$/;

/** Findings of one file's text: [{ line, rule, what, use, text }]. Pure. */
export function scan(text) {
  const lines = text.split(/\r?\n/);
  const parts = lines.map(splitLine);
  const out = [];
  for (let n = 0; n < lines.length; n++) {
    // a function definition ("static func sin(x: float) -> float:") is not a use: take its head off, and look at what follows it on the line
    const code = parts[n].code.replace(DEF_HEAD, ' ');
    if (!code.trim() && !parts[n].code.includes('Vector3')) continue;   // (a rule marked sig looks at the definition's head too: a Vector3 in a signature is a use)
    const here = parts[n].comment, above = n > 0 && !parts[n - 1].code.trim() ? parts[n - 1].comment : '';
    const waived = (WAIVER.test(here) || WAIVER.test(above));
    for (const r of RULES) {
      const m = r.re.exec(r.raw ? lines[n].slice(0, parts[n].cut) : r.sig ? parts[n].code : code.replace(/^\s*func\s+\w+\s*\([^)]*\)\s*(->\s*[\w\[\], ]+)?\s*:/, ' '));
      if (m && !waived) out.push({ line: n + 1, rule: r.id, what: r.what, use: r.use, text: lines[n].trim().slice(0, 140), found: m[0].trim() });
    }
    // a waiver without a reason is itself a finding
    if (/\bdet-ok:\s*$/.test(here)) out.push({ line: n + 1, rule: 'waiver-reason', what: 'a det-ok waiver with no reason', use: '# det-ok: <why this is safe>', text: lines[n].trim().slice(0, 140), found: 'det-ok:' });
  }
  return out;
}

function walk(dir, all, out = []) {
  let names = [];
  try { names = readdirSync(dir, { withFileTypes: true }); } catch { return out; }
  for (const e of names) {
    const p = join(dir, e.name);
    if (e.isDirectory()) { if (all || !SKIP_DIRS.has(e.name)) walk(p, all, out); }
    else if (e.name.endsWith('.gd')) out.push(p);
  }
  return out;
}

/** All findings under a repo root: [{ file, line, ... }]. */
export function lintTree(root, { allow = [], all = false } = {}) {
  const skip = new Set(allow.filter((a) => !a.rule).map((a) => a.path));
  const skipRule = (rel, rule) => allow.some((a) => a.rule && a.path === rel && a.rule === rule);
  const findings = [];
  for (const d of DIRS) {
    for (const f of walk(join(root, d), all).sort()) {
      const rel = relative(root, f).split(sep).join('/');
      if (skip.has(rel)) continue;
      for (const x of scan(readFileSync(f, 'utf8'))) { if (!skipRule(rel, x.rule)) findings.push({ file: rel, ...x }); }
    }
  }
  return findings;
}

export function loadAllow(file) {
  if (!existsSync(file)) return [];
  const j = JSON.parse(readFileSync(file, 'utf8'));
  const files = Array.isArray(j.files) ? j.files : [];
  for (const a of files) if (!a.path || !a.why) throw new Error(`${file}: every allowed file needs a path and a why`);
  const rules = new Set(RULES.map((r) => r.id));
  for (const a of files) if (a.rule !== undefined && !rules.has(a.rule)) throw new Error(`${file}: ${a.path} names a rule that does not exist: ${a.rule}`);
  return files;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
  const root = resolve(opt('--root', join(import.meta.dirname, '..')));
  let allow;
  try { allow = loadAllow(resolve(opt('--allow', join(import.meta.dirname, 'determinism-allow.json')))); } catch (e) { console.error(`lint-determinism: ${e.message}`); process.exit(2); }
  const findings = lintTree(root, { allow, all: args.includes('--all') });
  if (args.includes('--json')) console.log(JSON.stringify(findings, null, 1));
  else if (findings.length) {
    const byFile = new Map();
    for (const f of findings) { if (!byFile.has(f.file)) byFile.set(f.file, []); byFile.get(f.file).push(f); }
    for (const [file, fs] of byFile) {
      console.error(`${file}`);
      for (const f of fs) console.error(`  ${f.line}: ${f.rule}: ${f.what} ("${f.found}"); use ${f.use}, or add "# det-ok: <reason>" if this never reaches a hashed path\n      ${f.text}`);
    }
    console.error(`determinism lint FAILED: ${findings.length} use(s) of the engine's math, random numbers or clock in ${byFile.size} file(s) of ${DIRS.join(', ')}`);
  } else console.log(`determinism lint ok: no engine trig, PI/TAU, random numbers or clock in ${DIRS.join(', ')}${allow.length ? ` (${allow.length} file(s) allowed: ${allow.map((a) => a.path).join(', ')})` : ''}`);
  process.exit(findings.length ? 1 : 0);
}
