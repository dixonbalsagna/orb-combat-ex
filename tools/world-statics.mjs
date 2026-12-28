// The registry of the planet build's statics (docs/world/thread-step-grants.md, section 2.8): every `static var` in the modules a build runs, with its kind, so a build on a worker thread knows what it may touch.
//   node tools/world-statics.mjs --verify    every static in those modules is in tools/world-statics.json and every entry is still in its file; exit 1 otherwise (world-checks.mjs --verify runs it, so the CI world job does)
//   node tools/world-statics.mjs --write     adds an entry for each new static, by the rules below (kind "unreviewed" when none fits), and drops the ones that are gone; keeps the kinds already set
// Kinds: data (a module's JSON and the knobs derived from it: read-only once loaded, primed on the main thread before a worker starts), bind (set around a call or a match and put back: a worker must not
// write it while the main thread can read it), memo (a cache filled by calls: private to a job on a worker, merged on install), slot (a function's result channel or last-point scratch: never shared),
// override (a test switch, pinned to its default in a threaded row), counter (a statistic nothing reads for the world), unreviewed (nobody has said yet: counts in the report, never blocks).
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '..');
export const FILE = join(root, 'tools', 'world-statics.json');
/** The modules of sim/world a build runs (stage A, the planet and its ring, and stage B, the match's world), by the census of docs/world/planet-build-audit.md. */
export const MODULES = ['planet', 'climate', 'land', 'sites', 'rivers', 'field', 'field_cache', 'size', 'dials', 'biomes', 'lakes', 'plan', 'waterrec', 'settlements', 'plateb', 'ranges', 'lanes', 'terrain', 'water', 'landmarks', 'density'];
export const KINDS = ['data', 'bind', 'memo', 'slot', 'override', 'counter', 'unreviewed'];

/** The static var names of a GDScript source, in order. Pure. */
export function staticsOf(src) {
  const out = [];
  for (const line of src.split('\n')) {
    const m = /^static var ([A-Za-z_][A-Za-z_0-9]*)/.exec(line);
    if (m) out.push(m[1]);
  }
  return out;
}

const NAMED = {
  bind: ['curGen', '_octOff', 'planetCols', 'fineCols', 'worldId', '_ids', '_on', '_lf', '_la', '_lb', '_vh', '_vb', '_vf', 'rowZ', '_swapK', '_seaFar', '_lanes', '_dmin', '_widest', '_widestDiag'],
  memo: ['_planets', '_slices', '_vcSlot', '_vcKey', '_vcVal', '_fields', '_memo', '_twinMemo', '_ix', '_alias', '_rcNC', '_rcCap', '_rcKnee', '_rcScale', '_rcTop', '_rcVer', 'lastGround', '_recs', '_bkey', '_byPlace', '_pad', '_cs', '_sn', '_cn', 'linesByCap', '_maxB', '_inset', '_w'],
  slot: ['_zP', '_zx', '_zy', '_zz', '_zR2', '_cand', '_dk', '_rA', '_rB', '_eEdge', '_eConv', '_cT', '_cM', '_pk', '_pkF'],
  counter: ['hits', 'misses', 'stores', 'heldHits', 'walked', 'digLog', 'scanBig', 'frozen'],
};
/** The kind a new static gets by its name and file. Pure. */
export function kindOf(name) {
  for (const [k, l] of Object.entries(NAMED)) if (l.includes(name)) return k;
  if (/Override$|Off$/.test(name) || ['overrideOn', 'landmarksEveryBand', 'onIceAsBefore', 'wetAsBefore', 'noMapWidth', 'rawSpans', 'overlapAllowed', 'horizonOverride', 'noCache', 'digNoTwins', 'digEdgeAliases', 'twinsUnfilled', 'oldKeyOffset', 'digCfgOverride'].includes(name)) return 'override';
  if (/^_?(d|loaded|errors|hash|data|names|cLoaded|cErrors|cHash|c)$/.test(name) || /^K_/.test(name) || /^_k[A-Z]/.test(name) || /^_(TAN_PI_8|HALF_PI|PI4)$/.test(name) || name === 'K' || name === '_refuse' || name === '_kTab' || name === '_kTE' || name === '_kME' || name === '_kNM') return 'data';
  if (/^_c[A-Z]/.test(name)) return 'memo';   // landmarks' cache columns
  return 'unreviewed';
}

export function read() { return existsSync(FILE) ? JSON.parse(readFileSync(FILE, 'utf8')) : { modules: {} }; }

/** What the registry should hold now: each module's statics, a kind each (kept when set, else by rule). `src` overrides reading the files (a test). Pure given src. */
export function build(reg = read(), src = (m) => readFileSync(join(root, 'sim', 'world', `${m}.gd`), 'utf8')) {
  const out = {};
  for (const m of MODULES) {
    out[m] = {};
    for (const n of staticsOf(src(m))) out[m][n] = reg.modules?.[m]?.[n] ?? kindOf(n);
  }
  return out;
}

/** Problems with the registry against the files (an array of strings). Pure given its arguments. */
export function problems(reg = read(), src) {
  const out = [];
  const now = build({ modules: {} }, src);
  for (const m of MODULES) {
    const have = reg.modules?.[m];
    if (!have) { out.push(`tools/world-statics.json has no entry for sim/world/${m}.gd (node tools/world-statics.mjs --write)`); continue; }
    for (const n of Object.keys(now[m])) if (!(n in have)) out.push(`sim/world/${m}.gd: static ${n} has no kind in tools/world-statics.json (a build's statics are registered: node tools/world-statics.mjs --write, then read the kind it gave)`);
    for (const [n, k] of Object.entries(have)) {
      if (!(n in now[m])) out.push(`tools/world-statics.json lists ${m}.${n}, which is no longer a static of sim/world/${m}.gd`);
      if (!KINDS.includes(k)) out.push(`tools/world-statics.json: ${m}.${n} has kind "${k}", not one of ${KINDS.join(', ')}`);
    }
  }
  return out;
}

if (process.argv[1] && resolve(process.argv[1]) === resolve(import.meta.filename)) {
  const a = process.argv[2];
  if (a === '--write') {
    const reg = read();
    const mods = build(reg);
    const tally = {};
    for (const m of Object.values(mods)) for (const k of Object.values(m)) tally[k] = (tally[k] || 0) + 1;
    const keep = Object.fromEntries(Object.entries(reg).filter(([k]) => k !== 'modules'));
    writeFileSync(FILE, JSON.stringify({ ...keep, modules: mods }, null, 2).replace(/\n/g, '\n') + '\n');
    console.log('world-statics: written', JSON.stringify(tally));
    process.exit(0);
  }
  if (a === '--verify') {
    const bad = problems();
    for (const m of bad) console.error(`world-statics: ${m}`);
    if (!bad.length) { const t = {}; for (const m of Object.values(read().modules)) for (const k of Object.values(m)) t[k] = (t[k] || 0) + 1; console.log(`world-statics: ok ${JSON.stringify(t)}`); }
    process.exit(bad.length ? 1 : 0);
  }
  console.error('usage: node tools/world-statics.mjs --verify | --write');
  process.exit(2);
}
