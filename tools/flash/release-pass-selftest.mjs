// Self-test of tools/flash/release-pass.mjs: what makes a recorded pass stale and what does not, on a throwaway git repository, and the rules a record must meet.
//   node tools/flash/release-pass-selftest.mjs
import '../git-env-clean.mjs';
import { execFileSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { contentHash, hashesAt, problemsWith, DIP_GAP_TICKS, verdictOf, effective, INTERIM_WAIVES, modeProblems, CANARY, extraSeedProblems, LOCKED_STATEMENT, buildLockProblems, routesIn, routeProblemsAt, readBuilds } from './release-pass.mjs';
import { lockReduceFlashing } from '../desktop-package.mjs';
import { verify } from './release-pass.mjs';
import { commitOf, packOf, pileOnRule } from './pileon-build.mjs';
import { packStandin, pileOnData } from './pack-standin.mjs';
import { spawnSync } from 'node:child_process';
import { setFor } from './which-set.mjs';
import { webPresetChanged } from './web-preset.mjs';
import { fileURLToPath } from 'node:url';
import { pickSeeds, worstSeedsOf, parseScan } from './pick-seeds.mjs';

const here = dirname(fileURLToPath(import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const dir = mkdtempSync(join(tmpdir(), 'release-pass-'));
const git = (...a) => execFileSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'commit.gpgsign=false', ...a], { cwd: dir, encoding: 'utf8' }).trim();
const put = (p, text) => { mkdirSync(dirname(join(dir, p)), { recursive: true }); writeFileSync(join(dir, p), text); };
const commit = (msg) => { git('add', '-A'); git('commit', '-q', '-m', msg); return git('rev-parse', 'HEAD'); };
try {
  git('init', '-q');
  put('project.godot', 'config/name="x"');
  put('render/a.gd', 'a');
  put('sim/b.gd', 'b');
  put('data/fighters/roster.json', '["A","B"]');
  put('docs/x.md', 'x');
  put('tools/flash/sources.json', '{"scenarios":[],"pairings":[]}');
  put('tools/flash/wcag.js', 'w');
  put('tools/flash/verdict.js', 'v');
  put('render/tools/flash_capture.gd', 'h');
  put('README.md', 'r');
  const c1 = commit('one');
  const h1 = hashesAt(dir, c1);
  put('docs/x.md', 'x changed'); put('README.md', 'r changed'); put('qa/q.js', 'q'); put('.github/w.yml', 'w');
  const c2 = commit('docs, qa, .github and the readme only');
  check('a commit that changes only docs, qa, .github and the readme leaves the content hash alone', hashesAt(dir, c2).contentHash === h1.contentHash);
  put('tools/other.mjs', 'o'); put('research/r.txt', 'r'); put('prototype/p.html', 'p');
  const c2b = commit('tools, research and prototype only');
  check('nor does a change to tools (outside the analyser files), research or the prototype', hashesAt(dir, c2b).contentHash === h1.contentHash);
  put('render/a.gd', 'a changed');
  const c3 = commit('render');
  check('a change to render/ changes it', hashesAt(dir, c3).contentHash !== h1.contentHash);
  put('render/a.gd', 'a'); put('data/new.json', '{}');
  const c4 = commit('back, with new data');
  check('a new file under data/ changes it', hashesAt(dir, c4).contentHash !== h1.contentHash);
  check('the content hash lists the player\'s entries and none of docs, tools, qa', contentHash(dir, c1).entries.every((e) => !/^(docs|tools|qa|research|prototype|README\.md|\.github)\b/.test(e)) && contentHash(dir, c1).entries.length === 4, JSON.stringify(contentHash(dir, c1).entries));
  put('tools/flash/wcag.js', 'w changed');
  const c5 = commit('the analyser');
  check('a change to wcag.js changes the analyser hash and not the content hash', hashesAt(dir, c5).analyserHash !== h1.analyserHash && hashesAt(dir, c5).contentHash === hashesAt(dir, c4).contentHash);
  put('tools/flash/sources.json', '{"scenarios":[1],"pairings":[]}');
  const c6 = commit('the set');
  check('a change to sources.json changes the required-set hash', hashesAt(dir, c6).requiredSetHash !== h1.requiredSetHash);
  put('render/tools/flash_capture.gd', 'h changed');
  const c7 = commit('the staging');
  check('a change to the capture staging changes the hook hash', hashesAt(dir, c7).hookHash !== h1.hookHash);
} finally {
  rmSync(dir, { recursive: true, force: true });
}

// the rules a record must meet
const now = { contentHash: 'c', requiredSetHash: 's', analyserHash: 'a', hookHash: 'h' };
const ids = ['collapse-normal', 'collapse-reduced'];
const GUARD = { cpuPercent: 25, timeoutS: 3600, tag: 'cap-tools-flash-abc123', framesPerSecond: 4, loadBefore: 20, loadAfter: 35 };
const row = (id, extra = {}) => ({ id, verdict: 'PASS', red: 0, reduceFlashing: /-reduced$/.test(id), flashCalm: /-reduced$/.test(id), probe: { 60: id }, shortestDipGapTicks: null, guard: GUARD, ...extra });
const EXTRA = (n = 22, over = 0) => { const seeds = Array.from({ length: n }, (_, i) => 1008 + i); const rows = seeds.flatMap((s) => ['normal', 'reduced'].map((m) => ({ id: 'ai-' + s + '-' + m, primary: s === 1008 + over - 1 && over ? 4 : 2.5, red: 0, reduceFlashing: m === 'reduced' }))); return { seeds, clips: rows.length, maxPrimary: 2.5, rows }; };
const RECORD_LINES = { hookFixed: true, extraSeeds: EXTRA(), hud: { perSecond: 1.5, limit: 3, source: 'hud_check' }, seedPick: { rule: 'pick-seeds.mjs', seeds: [12345, 4] } };
const good = { ...now, ...RECORD_LINES, rows: ids.map((i) => row(i)) };
check('a record matching the hashes with every required clip PASS holds', problemsWith(good, now, ids).length === 0);
check('no record at all does not hold', problemsWith(null, now, ids).length === 1);
check('a record marked superseded does not hold, even with every hash and row right, and says it is superseded (CD-09)', (() => { const p = problemsWith({ ...good, superseded: { on: '2026-11-13', by: 'CD-09', why: 'measured with the counter-phase tie' } }, now, ids); return p.length === 1 && /SUPERSEDED/.test(p[0]) && /counter-phase/.test(p[0]); })());
for (const k of Object.keys(now)) check(`a different ${k} does not hold`, problemsWith({ ...good, [k]: 'x' }, now, ids).some((p) => p.startsWith(k)));
check('a missing row does not hold', problemsWith({ ...good, rows: [row('collapse-normal')] }, now, ids).some((p) => /no row for required clip collapse-reduced/.test(p)));
check('a row with a red flash does not hold, interim or not (red flashes 0)', problemsWith({ ...good, rows: [row('collapse-normal'), row('collapse-reduced', { red: 1 })] }, now, ids).some((p) => /red flashes/.test(p)));
check('a row with no red count does not hold', problemsWith({ ...good, rows: [row('collapse-normal'), row('collapse-reduced', { red: undefined })] }, now, ids).some((p) => /no red count/.test(p)));
check('a second capture with a red flash does not hold (red flashes 0 in every capture)', problemsWith({ ...good, rows: [row('collapse-normal'), row('collapse-reduced', { second: { red: 2 } })] }, now, ids).some((p) => /second capture\) reads 2 red/.test(p)));
check('a record made before the hook fix (no hookFixed) does not hold: every clip of it was the calm look (Legal RL-156)', problemsWith({ ...good, hookFixed: undefined }, now, ids).some((p) => /before the capture hook set/.test(p)));
check('a clip whose game reported the other mode does not hold', problemsWith({ ...good, rows: [row('collapse-normal', { reduceFlashing: true }), row('collapse-reduced')] }, now, ids).some((p) => /not the mode of the clip/.test(p)));
check('a clip with no Reduce flashing state read back does not hold', problemsWith({ ...good, rows: [row('collapse-normal', { reduceFlashing: undefined }), row('collapse-reduced')] }, now, ids).some((p) => /read back from the running game/.test(p)));
check('a pair of modes that show the same pictures does not hold (the two modes were not measured)', problemsWith({ ...good, rows: [row('collapse-normal', { probe: { 60: 'x' } }), row('collapse-reduced', { probe: { 60: 'x' } })] }, now, ids).some((p) => /show the same pictures/.test(p)));
check('a pair with no frame probe does not hold', problemsWith({ ...good, rows: [row('collapse-normal', { probe: undefined }), row('collapse-reduced')] }, now, ids).some((p) => /no frame probe/.test(p)));
check('the canary pair reading the same in both modes does not hold', modeProblems([row(CANARY + '-normal', { primary: 2, areaLower: 2, stricter: 2 }), row(CANARY + '-reduced', { primary: 2, areaLower: 2, stricter: 2 })]).some((p) => /canary pair/.test(p)));
check('the canary pair reading differently in the two modes is fine', modeProblems([row(CANARY + '-normal', { primary: 2, areaLower: 2, stricter: 2 }), row(CANARY + '-reduced', { primary: 2, areaLower: 2, stricter: 2.5 })]).length === 0);
check('a record with no nightly-style seeds does not hold (1008, 1009 and 20 more: Legal RL-156)', problemsWith({ ...good, extraSeeds: undefined }, now, ids).some((p) => /no nightly-style seeds/.test(p)));
check('fewer than 22 nightly-style seeds do not hold', problemsWith({ ...good, extraSeeds: EXTRA(10) }, now, ids).some((p) => /only 10 nightly-style seeds/.test(p)));
check('a nightly-style seed over 3 on the primary does not hold', problemsWith({ ...good, extraSeeds: EXTRA(22, 3) }, now, ids).some((p) => /over 3 is a fail/.test(p)));
check('the record must carry seed 1008 and seed 1009', extraSeedProblems({ seeds: Array.from({ length: 22 }, (_, i) => 2000 + i), rows: [] }).some((p) => /seed 1008 is not in the record/.test(p)));
check('an extra seed read in the wrong mode does not hold', extraSeedProblems({ ...EXTRA(), rows: EXTRA().rows.map((r, i) => (i === 0 ? { ...r, reduceFlashing: true } : r)) }).some((p) => /did not report the mode/.test(p)));
check('an extra seed without a row for a mode does not hold', extraSeedProblems({ ...EXTRA(), rows: EXTRA().rows.slice(1) }).some((p) => /has no normal row/.test(p)));
check('an extra seed AT 3 on the primary reading holds (over 3 is the limit)', extraSeedProblems({ ...EXTRA(), rows: EXTRA().rows.map((r) => ({ ...r, primary: 3 })) }).length === 0);
const OWNER = { owner: 'Orb 2026-10-18', from: '2026-10-18', waives: INTERIM_WAIVES };
check('an OWNER record holds with a clip over 3, red above 0 and no nightly-style seeds (the verdicts are in the record, not required of it)', problemsWith({ ...good, interim: OWNER, extraSeeds: undefined, rows: [row('collapse-normal', { verdict: 'FAIL', primary: 4, red: 0.5 }), row('collapse-reduced')] }, now, ids).length === 0);
check('an OWNER record still needs every required clip, the mode read back and the hook fix', problemsWith({ ...good, interim: OWNER, hookFixed: undefined, rows: [row('collapse-normal', { reduceFlashing: undefined })] }, now, ids).length >= 3);
check('an extra row does not hold', problemsWith({ ...good, rows: [...good.rows, row('mash-normal')] }, now, ids).some((p) => /not in the required set/.test(p)));
check('a row that is OVER GATE or FAIL does not hold', problemsWith({ ...good, rows: [row('collapse-normal'), row('collapse-reduced', { verdict: 'OVER GATE' })] }, now, ids).some((p) => /OVER GATE, not PASS/.test(p)) && problemsWith({ ...good, rows: [row('collapse-normal', { verdict: 'FAIL' }), row('collapse-reduced')] }, now, ids).length === 1);
check(`two whole-screen dips closer than ${DIP_GAP_TICKS} ticks do not hold`, problemsWith({ ...good, rows: [row('collapse-normal', { shortestDipGapTicks: DIP_GAP_TICKS - 1 }), row('collapse-reduced')] }, now, ids).some((p) => /dips/.test(p)));
check(`two dips ${DIP_GAP_TICKS} ticks apart hold`, problemsWith({ ...good, rows: [row('collapse-normal', { shortestDipGapTicks: DIP_GAP_TICKS }), row('collapse-reduced')] }, now, ids).length === 0);

// the margin rules (Legal's addendum 6, RL-128)
const rowM = (id, extra = {}) => row(id, { primary: 2, areaLower: 2, stricter: 2, marginal: '0/4', ...extra });
const rec = (rows, extra = {}) => ({ ...now, ...RECORD_LINES, rows, ...extra });
const pM = (rows) => problemsWith(rec(rows), now, ids);
check('readings that agree and no change near the threshold hold', pM([rowM('collapse-normal'), rowM('collapse-reduced')]).length === 0);
check('readings more than 1.0 apart are sensitive: no re-capture, no pass', pM([rowM('collapse-normal', { primary: 2, areaLower: 3.5, stricter: 2 }), rowM('collapse-reduced')]).some((p) => /sensitive.*no re-capture/.test(p)));
check('readings exactly 1.0 apart are not sensitive', pM([rowM('collapse-normal', { primary: 2, areaLower: 3, stricter: 2 }), rowM('collapse-reduced')]).length === 0);
check('the memory reading counts in the spread', pM([rowM('collapse-normal', { primary: 1, areaLower: 1.5, stricter: 3 }), rowM('collapse-reduced')]).some((p) => /sensitive/.test(p)));
check('a sensitive row with a passing, steady re-capture at another seed holds', pM([rowM('collapse-normal', { primary: 2, areaLower: 3.5, stricter: 2, recapture: { verdict: 'PASS', how: 'seed 7', primary: 2, areaLower: 2.5, stricter: 2, marginal: '0/4' } }), rowM('collapse-reduced')]).length === 0);
check('a re-capture that is not PASS does not count', pM([rowM('collapse-normal', { primary: 2, areaLower: 3.5, stricter: 2, recapture: { verdict: 'FAIL', how: 'seed 7', primary: 4, areaLower: 4, stricter: 4 } }), rowM('collapse-reduced')]).some((p) => /re-capture .* is FAIL/.test(p)));
check('a re-capture that is itself sensitive does not count', pM([rowM('collapse-normal', { primary: 2, areaLower: 3.5, stricter: 2, recapture: { verdict: 'PASS', how: 'skip 600', primary: 1, areaLower: 3, stricter: 1.5 } }), rowM('collapse-reduced')]).some((p) => /still sensitive/.test(p)));
check('a change within 15% above the threshold in a second that totals 2.5 does not hold', pM([rowM('collapse-normal', { primary: 2.5, areaLower: 2.5, stricter: 2.5, marginal: '1/5' }), rowM('collapse-reduced')]).some((p) => /within 15% above the area threshold/.test(p)));
check('the same change in a second that totals 2.0 holds', pM([rowM('collapse-normal', { primary: 2, marginal: '1/4' }), rowM('collapse-reduced')]).length === 0);
check('the numeric marginalCount is read as well as the older string', pM([rowM('collapse-normal', { primary: 2.5, areaLower: 2.5, stricter: 2.5, marginal: undefined, marginalCount: 2 }), rowM('collapse-reduced')]).some((p) => /2 counted changes/.test(p)));
check('a clip at exactly 3 on the primary reading is OVER GATE and does not hold', pM([rowM('collapse-normal', { verdict: 'OVER GATE', primary: 3 }), rowM('collapse-reduced')]).some((p) => /OVER GATE, not PASS/.test(p)));

// an interim record (Legal's RL-136): the three waivers, recorded, with an expiry; everything else still holds
{
  const interim = { legal: 'RL-136', from: '2026-10-15', expires: '2026-10-22', waives: INTERIM_WAIVES.slice() };
  const bad = [row('collapse-normal', { verdict: 'FAIL', primary: 4, areaLower: 4, stricter: 3 }), row('collapse-reduced', { verdict: 'OVER GATE', primary: 3, areaLower: 3, stricter: 3, marginal: '2/6' })];
  const R = (rows, extra = {}) => ({ ...now, ...RECORD_LINES, rows, interim, ...extra });
  const P = (rec, today = '2026-10-16', n = now) => problemsWith(rec, n, ids, { today });
  check('the same failing rows do not hold without an interim', problemsWith({ ...now, ...RECORD_LINES, rows: bad }, now, ids).length > 0);
  check('an interim record holds with a FAIL and an OVER GATE row (the whole-set and margin waivers)', P(R(bad)).length === 0, JSON.stringify(P(R(bad))));
  check('an interim record holds with a clip above 2.0 and no second capture (the second-capture waiver)', P(R([row('collapse-normal', { primary: 2.5, areaLower: 2.5, stricter: 2.5 }), row('collapse-reduced')])).length === 0);
  check('an interim record stops holding the day after its expiry', P(R(bad), '2026-10-23').some((p) => /expired on 2026-10-22/.test(p)) && P(R(bad), '2026-10-22').length === 0);
  for (const k of Object.keys(now)) check(`an interim record of other ${k} does not hold: the published build is the measured commit`, P(R(bad), '2026-10-16', { ...now, [k]: 'z' }).some((p) => p.startsWith(k)));
  check('an interim record still needs every required clip', P(R([bad[0]])).some((p) => /no row for required clip collapse-reduced/.test(p)));
  check('an interim record does not waive a starved capture', P(R([row('collapse-normal', { guard: { ...GUARD, framesPerSecond: 0.3 } }), row('collapse-reduced')])).some((p) => /starved/.test(p)));
  check('an interim record does not waive a missing capture condition', P(R([row('collapse-normal', { guard: null }), row('collapse-reduced')])).some((p) => /no recorded capture condition/.test(p)));
  check('an interim record does not waive the dips cap', P(R([row('collapse-normal', { shortestDipGapTicks: 10 }), row('collapse-reduced')])).some((p) => /dips/.test(p)));
  check('an interim record does not waive the HUD line or the seed pick', P({ ...R(bad), hud: undefined }).some((p) => /HUD line/.test(p)) && P({ ...R(bad), seedPick: undefined }).some((p) => /seeds/.test(p)));
  check('an interim record must name all three waivers', P(R(bad, { interim: { ...interim, waives: ['whole-set-combined-rule'] } })).some((p) => /does not record the waiver/.test(p)));
  check('an interim record needs a Legal id, a start and an expiry', P(R(bad, { interim: { waives: INTERIM_WAIVES } })).length >= 3);
}

// which set a change needs (docs/tools/release-set-plan.md)
check('a change to the camera needs the full set', setFor(['render/camera/split_rig.gd', 'docs/x.md']).set === 'FULL');
check('a change to the scenery data needs the full set', setFor(['data/biomes/lanes.json']).set === 'FULL');
check('a change to the simulation needs the AI seeds only', setFor(['sim/director/brawl.gd', 'tools/x.js']).set === 'AI');
check('a change to docs and tools needs none', setFor(['docs/x.md', 'tools/flash/a.mjs', 'README.md']).set === 'NONE');

// export_presets.cfg counts by the Web preset's block and the lines outside every preset (Legal's RL-197): a Linux-only or Windows-only change triggers no set, a Web change does
{
  const WEB = '[preset.0]\n\nname="Web"\nplatform="Web"\nexport_path="build/web/index.html"\n\n[preset.0.options]\n\nvariant/extensions_support=false\nvram_texture_compression/for_desktop=true\n\n';
  const WIN = '[preset.1]\n\nname="Windows Desktop"\nplatform="Windows Desktop"\nexport_path="build/windows/x.exe"\n\n[preset.1.options]\n\nbinary_format/embed_pck=false\n\n';
  const LIN = '[preset.2]\n\nname="Linux"\nplatform="Linux"\nexport_path="build/linux/x.x86_64"\n\n[preset.2.options]\n\nbinary_format/architecture="x86_64"\n';
  const cfg = ({ head = '', web = WEB, win = WIN, lin = LIN } = {}) => head + web + win + lin;
  check('a Linux preset added after the Web and Windows ones leaves the Web view alone (the Linux preset patch)', !webPresetChanged(cfg({ lin: '' }), cfg()));
  check('a change inside the Linux preset leaves it alone', !webPresetChanged(cfg(), cfg({ lin: LIN.replace('x86_64"', 'arm64"') })));
  check('a change inside the Windows preset leaves it alone', !webPresetChanged(cfg(), cfg({ win: WIN.replace('embed_pck=false', 'embed_pck=true') })));
  check('a change to the Web preset\'s keys is a change', webPresetChanged(cfg(), cfg({ web: WEB.replace('name="Web"', 'name="Web build"') })));
  check('a change to the Web preset\'s options is a change', webPresetChanged(cfg(), cfg({ web: WEB.replace('extensions_support=false', 'extensions_support=true') })));
  check('moving the Web preset to another index is a change', webPresetChanged(cfg(), WIN.replace('[preset.1]', '[preset.0]').replace('[preset.1.options]', '[preset.0.options]') + WEB.replace('[preset.0]', '[preset.1]').replace('[preset.0.options]', '[preset.1.options]') + LIN));
  check('a line outside every preset (before the first) is a change', webPresetChanged(cfg(), cfg({ head: '; a note\n' })));
  check('another section outside the presets is a change', webPresetChanged(cfg(), cfg() + '[other]\nx=1\n'));
  check('a file with no Web preset differs from one that has it', webPresetChanged(cfg(), WIN + LIN) && !webPresetChanged(WIN + LIN, WIN + LIN + '\n'));
  check('line endings do not matter', !webPresetChanged(cfg(), cfg().replace(/\n/g, '\r\n')));
  check('no file on either side is no change; no file on one side is', !webPresetChanged(null, null) && webPresetChanged(null, cfg()));
  check('which-set: a Linux-only change to export_presets.cfg is NONE, a Web change is FULL, and with no reading it stays FULL', setFor(['export_presets.cfg'], { presetsChanged: false }).set === 'NONE' && setFor(['export_presets.cfg'], { presetsChanged: true }).set === 'FULL' && setFor(['export_presets.cfg']).set === 'FULL');
  check('which-set: the preset file does not hide another change in the same range', setFor(['export_presets.cfg', 'render/a.gd'], { presetsChanged: false }).set === 'FULL' && setFor(['export_presets.cfg', 'sim/a.gd'], { presetsChanged: false }).set === 'AI');
  // end to end: the content hash in a throwaway repo, and the command's answer for each range
  const d2 = mkdtempSync(join(tmpdir(), 'release-pass-presets-'));
  try {
    const g = (...a) => execFileSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'commit.gpgsign=false', ...a], { cwd: d2, encoding: 'utf8' }).trim();
    const c = (msg, text) => { writeFileSync(join(d2, 'export_presets.cfg'), text); g('add', '-A'); g('commit', '-q', '-m', msg); return g('rev-parse', 'HEAD'); };
    g('init', '-q');
    mkdirSync(join(d2, 'render'), { recursive: true }); writeFileSync(join(d2, 'render', 'a.gd'), 'a'); writeFileSync(join(d2, 'project.godot'), 'p');
    const a1 = c('web and windows', cfg({ lin: '' }));
    const a2 = c('the Linux preset', cfg());
    const a3 = c('a Linux option', cfg({ lin: LIN.replace('x86_64"', 'arm64"') }));
    const a4 = c('a Web option', cfg({ lin: LIN.replace('x86_64"', 'arm64"'), web: WEB.replace('extensions_support=false', 'extensions_support=true') }));
    const hh = (s) => contentHash(d2, s).hash;
    check('content hash: adding the Linux preset and changing it leave it as it was', hh(a1) === hh(a2) && hh(a2) === hh(a3));
    check('content hash: a Web option changes it', hh(a3) !== hh(a4));
    check('content hash: its entry for export_presets.cfg is the Web view\'s hash, not the blob id', contentHash(d2, a2).entries.some((e) => /^export_presets\.cfg web-preset-[0-9a-f]{64}$/.test(e)));
    const ws = (range) => execFileSync(process.execPath, [join(here, 'which-set.mjs'), range], { cwd: d2, encoding: 'utf8' }).split('\n')[0];
    check('the command: the range that only adds the Linux preset needs no set, the Linux option too', ws(`${a1}..${a2}`) === 'NONE' && ws(`${a2}..${a3}`) === 'NONE');
    check('the command: the range that changes a Web option needs the full set', ws(`${a3}..${a4}`) === 'FULL');
    check('the command: a range that holds both is FULL', ws(`${a1}..${a4}`) === 'FULL');
  } finally { rmSync(d2, { recursive: true, force: true }); }
}

// RL-131 (Legal's addendum 7): the capture's condition, the second capture, steadiness, the kind of re-capture, the HUD line and the seed pick
check('a row with no recorded capture condition does not hold', pM([rowM('collapse-normal', { guard: null }), rowM('collapse-reduced')]).some((p) => /no recorded capture condition/.test(p)));
check('a clip captured under 1 frame a second (a starved machine) is void', pM([rowM('collapse-normal', { guard: { ...GUARD, framesPerSecond: 0.4 } }), rowM('collapse-reduced')]).some((p) => /starved and the clip is void/.test(p)));
check('a clip at 2.0 or below needs no second capture', pM([rowM('collapse-normal', { primary: 2 }), rowM('collapse-reduced')]).length === 0);
check('a clip above 2.0 with no second capture does not hold', pM([rowM('collapse-normal', { primary: 2.5, areaLower: 2.5, stricter: 2.5 }), rowM('collapse-reduced')]).some((p) => /needs a second independent capture/.test(p)));
const withSecond = (extra) => rowM('collapse-normal', { primary: 2.5, areaLower: 2.5, stricter: 2.5, second: { primary: 2.5, areaLower: 2.5, stricter: 2.5, marginal: '0/5', guard: GUARD, ...extra } });
check('a clip above 2.0 with a steady second capture holds', pM([withSecond({}), rowM('collapse-reduced')]).length === 0);
check('two captures that differ by more than 0.5 are flagged and re-run', pM([withSecond({ primary: 2, areaLower: 2, stricter: 2 }), rowM('collapse-reduced')]).some((p) => /differ by 0\.5? ?|differ by [0-9.]+ \(more than 0\.5\)/.test(p)) || pM([withSecond({ primary: 1.5 }), rowM('collapse-reduced')]).some((p) => /more than 0\.5/.test(p)));
check('two captures 0.5 apart are steady', pM([withSecond({ primary: 2, areaLower: 2.5, stricter: 2.5 }), rowM('collapse-reduced')]).length === 0);
check('the worse reading counts: a second capture at 3 makes it OVER GATE', pM([rowM('collapse-normal', { primary: 2.5, areaLower: 2.5, stricter: 2.5, second: { primary: 3, areaLower: 3, stricter: 3, guard: GUARD, marginal: '0/6' } }), rowM('collapse-reduced')]).some((p) => /worse readings are OVER GATE/.test(p)));
check('a second capture taken on a starved machine is void', pM([withSecond({ guard: { ...GUARD, framesPerSecond: 0.5 } }), rowM('collapse-reduced')]).some((p) => /second capture was taken on a starved machine/.test(p)));
check('a sensitive clip re-captured as a later window (skip) of the same run does not count', pM([rowM('collapse-normal', { primary: 2, areaLower: 3.5, stricter: 2, recapture: { verdict: 'PASS', how: 'skip 600', primary: 2, areaLower: 2, stricter: 2, marginal: '0/4' } }), rowM('collapse-reduced')]).some((p) => /different run/.test(p)));
check('a sensitive clip re-captured at another seed or a variant counts', pM([rowM('collapse-normal', { primary: 2, areaLower: 3.5, stricter: 2, recapture: { verdict: 'PASS', how: 'variant 2', primary: 2, areaLower: 2, stricter: 2, marginal: '0/4' } }), rowM('collapse-reduced')]).length === 0);
check('a record with no HUD line does not hold', problemsWith({ ...now, seedPick: RECORD_LINES.seedPick, rows: ids.map((i) => row(i)) }, now, ids).some((p) => /no HUD line/.test(p)));
check('a HUD over 3 a second does not hold', problemsWith({ ...good, hud: { perSecond: 3.5 } }, now, ids).some((p) => /HUD's own rate is 3\.5/.test(p)));
check('a record that does not list its seeds does not hold', problemsWith({ ...good, seedPick: undefined }, now, ids).some((p) => /does not list the AI seeds/.test(p)));
check('the combined rule on three readings', verdictOf({ primary: 2.5, areaLower: 3, stricter: 3 }) === 'PASS' && verdictOf({ primary: 3, areaLower: 3, stricter: 3 }) === 'OVER GATE' && verdictOf({ primary: 2, areaLower: 3.5, stricter: 2 }) === 'FAIL');
check('effective readings are the worse of the two captures', JSON.stringify(effective({ primary: 2, areaLower: 2.5, stricter: 1, second: { primary: 2.5, areaLower: 2, stricter: 1.5 } })) === JSON.stringify({ primary: 2.5, areaLower: 2.5, stricter: 1.5, marginalCount: 0 }));

// the seed pick (RL-131 answers 2 and 3)
{
  const mk = (seed, sig, beams = { HIT: 1 }, ev = { building_fall: 0, shot_hit: 4, transform: 3 }) => ({ seed, sig, beams, ev });
  const scan = [];
  for (let s = 1; s <= 40; s++) scan.push(mk(s, s % 3 === 0 ? { A: 1, B: 1 } : s % 3 === 1 ? { A: 1 } : {}, s % 4 === 0 ? { CLASH: 1, HIT: 1 } : { HIT: 1 }));
  const one = { pairings: [{ key: 'A,B', slots: ['A', 'B'], scan }], total: 10 };
  const a = pickSeeds(one), b = pickSeeds(one);
  check('the seed pick is deterministic', JSON.stringify(a) === JSON.stringify(b));
  check('it picks the total, once each', a.seeds['A,B'].length === 10 && new Set(a.seeds['A,B']).size === 10);
  check('it prefers seeds that show both signatures', a.seeds['A,B'].every((s) => s % 3 === 0));
  const k = pickSeeds({ ...one, failed: [{ pairing: 'A,B', seed: 2 }], worst: [{ pairing: 'A,B', seed: 7 }, { pairing: 'A,B', seed: 11 }] });
  check('a failed seed and the worst seeds of the last release are kept, first', k.seeds['A,B'].slice(0, 3).join() === '2,7,11' && k.kept.failed.length === 1 && k.kept.worst.length === 2);
  const sigOnly = [];
  for (let s = 1; s <= 12; s++) sigOnly.push(mk(s, s <= 4 ? { A: 1 } : { B: 1 }));
  const cov = pickSeeds({ pairings: [{ key: 'A,B', slots: ['A', 'B'], scan: sigOnly }], total: 6 });
  check('every signature is in at least 2 of the matches when the scan allows', cov.warnings.length === 0 && cov.seeds['A,B'].filter((s) => s <= 4).length >= 2 && cov.seeds['A,B'].filter((s) => s > 4).length >= 2);
  const none = pickSeeds({ pairings: [{ key: 'A,B', slots: ['A', 'B'], scan: [mk(1, { A: 1 }), mk(2, { A: 1 })] }], total: 2 });
  check("a signature the scan never shows is a warning, not a silent pass", none.warnings.some((w) => /signature of B/.test(w)));
  const many = ['P', 'Q', 'R', 'S'].map((x, i) => ({ key: x + ',Z', slots: [x, 'Z'], scan: scan.slice(0, 6).map((r) => ({ ...r, sig: { [x]: 1, Z: 1 } })) }));
  const rot = pickSeeds({ pairings: many, total: 2, coverage: { 'P,Z': '2026-10-01', 'Q,Z': null, 'R,Z': '2026-09-01', 'S,Z': null } });
  check('with more pairings than seeds the uncaptured are taken first, one seed each', Object.keys(rot.seeds).sort().join() === 'Q,Z,S,Z'.split(',Z').join(',Z').replace(/^/, '') || (Object.keys(rot.seeds).length === 2 && Object.keys(rot.seeds).every((x) => x === 'Q,Z' || x === 'S,Z')));
  const rec = { rows: [{ id: 'ai-5-normal', primary: 2.5, areaLower: 2.5, stricter: 2 }, { id: 'ai-5-reduced', primary: 2, areaLower: 3, stricter: 2 }, { id: 'ai-9-normal', primary: 1, areaLower: 1, stricter: 1 }, { id: 'collapse-normal', primary: 3, areaLower: 3, stricter: 3 }] };
  const w = worstSeedsOf(rec, 'A,B');
  check('the worst seeds of a record are read from the ai rows by the worse reading', w.length === 2 && w[0].seed === 5 && w[0].reading === 3 && w[1].seed === 9);
  check('the scan output is parsed', parseScan('seed   6: 3600 ticks sig {"PROTAGONIST":1,"RIVAL":2} beams {"CLASH":1,"HIT":2} {"building_fall":4,"shot_hit":11,"transform":4}').length === 1);
}

// RL-358: a one-mode record, for a locked build only
{
  const SHA = '913f358700000000000000000000000000000000';
  const packed = (lock, hook = false, commit = '913f358') => ({ name: 'index.pck', bytes: Buffer.from(`x {"lock_reduce_flashing": ${lock}, "capture_hook": ${hook}} \0 {"commit":"${commit}","date":"unknown"} x`) });
  const rIds = ['collapse-normal', 'collapse-reduced'];
  const base = { hookFixed: true, h: 1, contentHash: 'c', requiredSetHash: 'r', analyserHash: 'a', hookHash: 'k' };
  const nowL = { contentHash: 'c', requiredSetHash: 'r', analyserHash: 'a', hookHash: 'k' };
  const seeds = [1008, 1009, ...Array.from({ length: 20 }, (_, i) => i + 1)];
  const extra = (modes) => ({ seeds, rows: seeds.flatMap((s) => modes.map((m) => ({ id: `ai-${s}-${m}`, primary: 1, red: 0, reduceFlashing: m === 'reduced' }))) });
  const rowL = (id) => ({ id, verdict: 'PASS', primary: 1, areaLower: 1, stricter: 1, red: 0, reduceFlashing: /-reduced$/.test(id), flashCalm: /-reduced$/.test(id), probe: { 1: id }, guard: { framesPerSecond: 10 }, marginal: '0/2' });
  const one = { ...base, locked: { statement: LOCKED_STATEMENT }, rows: [rowL('collapse-reduced')], extraSeeds: extra(['reduced']), hud: { perSecond: 1 }, seedPick: { seeds: [1] } };
  const lock = (builds, routes = []) => ({ lock: { builds, sha: SHA, routes } });
  const p = (rec, o) => problemsWith(rec, nowL, rIds, o);
  check('a locked build with a one-mode record holds', p(one, lock([packed(true)])).length === 0, p(one, lock([packed(true)])).join(' | '));
  check('an UNLOCKED build with a one-mode record fails', p(one, lock([packed(false)])).some((m) => /not locked, so both modes are needed/.test(m)));
  check('one unlocked build among several fails', p(one, lock([packed(true), packed(false)])).some((m) => /not locked/.test(m)));
  check('a one-mode record with no build to read fails: a plan is not the lock', p(one, lock([])).some((m) => /needs the build players get/.test(m)) && p(one, {}).some((m) => /needs the build players get/.test(m)));
  check('a build that does not say whether it is locked fails', p(one, lock([{ name: 'x', bytes: Buffer.from('{"commit":"913f358","date":"d"}') }])).some((m) => /nowhere, or both ways/.test(m)));
  check('a locked build with the capture hook on fails', p(one, lock([packed(true, true)])).some((m) => /capture_hook reads true/.test(m)));
  check('a locked build of another commit fails', p(one, lock([packed(true, false, 'abcdef0')])).some((m) => /was built from abcdef0/.test(m)));
  check('a build with no commit in it fails', buildLockProblems([{ name: 'x', bytes: Buffer.from('{"lock_reduce_flashing": true, "capture_hook": false}') }], SHA).some((m) => /no build_info commit/.test(m)));
  check('a route to normal mode fails the record', p(one, lock([packed(true)], ['somewhere writes it'])).some((m) => /route to normal mode: somewhere/.test(m)));
  check('routes not checked is not a pass', p(one, { lock: { builds: [packed(true)], sha: SHA } }).some((m) => /were not checked/.test(m)));
  check('the record must say the words', p({ ...one, locked: { statement: 'locked' } }, lock([packed(true)])).some((m) => /must say "Reduce flashing locked; normal mode not read"/.test(m)));
  check('without `locked`, one mode is not enough, whatever the build', p({ ...one, locked: undefined }, lock([packed(true)])).some((m) => /no row for required clip collapse-normal/.test(m)));
  check('a locked record with a normal-mode row is refused (it says normal mode was not read)', p({ ...one, rows: [rowL('collapse-reduced'), rowL('collapse-normal')] }, lock([packed(true)])).some((m) => /collapse-normal, which is not in the required set/.test(m)));
  check('a locked record still needs every reduced clip', p({ ...one, rows: [] }, lock([packed(true)])).some((m) => /no row for required clip collapse-reduced/.test(m)));
  check('a locked record still fails on a clip that is not PASS', p({ ...one, rows: [{ ...rowL('collapse-reduced'), verdict: 'OVER GATE', primary: 3 }] }, lock([packed(true)])).some((m) => /is OVER GATE, not PASS/.test(m)));
  check('the extra seeds of a locked record are the reduced ones; unlocked needs both', extraSeedProblems(extra(['reduced']), true).length === 0 && extraSeedProblems(extra(['reduced'])).some((m) => /has no normal row/.test(m)));

  // the route scan on this repository's own tree, the lock applied, and with a route planted
  const repo = join(here, '..', '..');
  const found = routeProblemsAt(repo, 'HEAD');
  check('this repository at HEAD, locked, shows no route to normal mode', found.length === 0, found.slice(0, 4).join(' | '));
  const t = mkdtempSync(join(tmpdir(), 'release-lock-test-'));
  try {
    mkdirSync(join(t, 'net'), { recursive: true }); mkdirSync(join(t, 'sim', 'tools'), { recursive: true });
    writeFileSync(join(t, 'net', 'join.gd'), 'func f(h):\n\th.set_option("reduce_flashing", false)\n');
    writeFileSync(join(t, 'sim', 'replay.gd'), '# flash_calm = false\nfunc g(r):\n\tr.flash_calm = false\n');
    writeFileSync(join(t, 'sim', 'tools', 'probe.gd'), 'func h(r):\n\tr.flash_calm = false\n');
    const r = routesIn(t);
    check('a join that writes the option is found', r.some((m) => /net\/join\.gd:2 writes/.test(m)));
    check('a replay that writes the register is found, its comment and a tool script are not', r.some((m) => /sim\/replay\.gd:3 writes/.test(m)) && !r.some((m) => /replay\.gd:1 |probe\.gd/.test(m)));
    mkdirSync(join(t, 'web'), { recursive: true }); writeFileSync(join(t, 'web', 'index.pck'), 'p');
    check('--build takes a web export folder (its index.pck) or a file, and refuses what is not there', readBuilds([join(t, 'web')])[0].name === 'index.pck' && readBuilds([join(t, 'net', 'join.gd')])[0].name === 'join.gd' && (() => { try { readBuilds([join(t, 'no')]); return false; } catch (e) { return /no such file/.test(e.message); } })());
  } finally { rmSync(t, { recursive: true, force: true }); }
}

// The Pile-On clips (the EP's and QA's rule, 2026-12-12): whether a build carries Pile-On, and only then whether its clips were read on it
{
  // the build's own packed data
  const of = (files) => packOf(packStandin(files));
  const none = of(pileOnData(false)), full = of(pileOnData(true)), roofOff = of(pileOnData(true, 'data/biomes/roof.json'));
  check('a pack with Pile-On out of reach carries none, whatever its other switches say', none.carried === false && none.off.length === 0, JSON.stringify(none));
  check('a pack with Pile-On on and every needed switch on', full.carried === true && full.off.length === 0, JSON.stringify(full));
  check('a pack with Pile-On on and one needed switch off names it', roofOff.carried === true && roofOff.off.join() === 'data/biomes/roof.json enabled', JSON.stringify(roofOff));
  check('a pack whose switch cannot be read is not "without Pile-On"', of({ 'data/a.json': {} }).carried === null && packOf(Buffer.from('not a pack')).carried === null && of({ ...pileOnData(false), 'data/fight/horde.json': 'not json' }).carried === null);
  const OLD = { 'sim/core/sim.gdc': 'x', 'data/biomes/lanes.json': {} };
  check('a game from before Pile-On (no switch file, none of its code) cannot reach it', of(OLD).carried === false, JSON.stringify(of(OLD)));
  check('the code there and the switch file gone, or unreadable, cannot be told', of({ ...OLD, 'sim/core/horde.gdc': 'x' }).carried === null && of({ ...OLD, 'data/fight/horde.json': 'not json' }).carried === null);
  const feat = (o) => ({ ...pileOnData(true), 'ui/data/features.json': { features: { lan_play: true, ...o } } });
  check('the fingerprint is of the game data: key order, line endings and who the build is for leave it alone', of(feat({ capture_hook: true })).data === of(feat({ capture_hook: false, lock_reduce_flashing: true, testers_package: true })).data
    && of({ 'data/b.json': '{"a":1,"b":2}' }).data === of({ 'data/b.json': '{\r\n "b": 2,\r\n "a": 1 }' }).data);
  check('and changes with a switch or a data file', of(feat({})).data !== of(feat({ lan_play: false })).data && full.data !== roofOff.data);

  // the rule on a record
  const set = ['collapse-normal', 'collapse-reduced', 'pileon-a-reduced', 'pileon-b-reduced'], pile = set.slice(2);
  const NONE = { name: 'site', carried: false, off: [], data: 'd0' }, CARRY = { name: 'pkg', carried: true, off: [], data: 'd1' };
  const OFF = { name: 'pkg', carried: true, off: ['data/biomes/roof.json enabled'], data: 'd2' }, DARK = { name: 'x', carried: null, off: [], why: 'its pack cannot be read', data: null };
  const plain = good.rows, read = (data, extra = {}) => [...plain, ...pile.map((id) => row(id, { buildData: data, ...extra }))];
  const P = (rows, judged, fromBuilds = true) => problemsWith({ ...good, rows }, now, set, { pileOn: { ids: pile, judged, fromBuilds } });
  check('no Pile-On: the record holds without the clips', P(plain, [NONE]).length === 0, JSON.stringify(P(plain, [NONE])));
  check('no Pile-On: the clips are listed as not read and count for nothing', pileOnRule(pile, [NONE]).notRead.join() === pile.join() && P(read('d0'), [NONE]).some((p) => /pileon-a-reduced, which is not in the required set/.test(p)));
  check('Pile-On on and every switch on: the clips are required', P(plain, [CARRY]).some((p) => /no row for required clip pileon-a-reduced/.test(p)) && pileOnRule(pile, [CARRY]).notRead.length === 0);
  check('and read on that build the record holds', P(read('d1'), [CARRY]).length === 0, JSON.stringify(P(read('d1'), [CARRY])));
  check('Pile-On on and one needed switch off: REFUSED, rows or no rows, and never "not read"', P(plain, [OFF]).some((p) => /^REFUSED: pkg carries Pile-On and has off: data\/biomes\/roof\.json enabled/.test(p)) && P(read('d2'), [OFF]).some((p) => /^REFUSED/.test(p)) && pileOnRule(pile, [OFF]).notRead.length === 0);
  check('clips read on another build are refused', P(read('d9'), [CARRY]).filter((p) => /was not read on pkg/.test(p)).length === 2);
  check('a run that did not say what it read is refused, and so is a second capture from elsewhere', P(read(undefined), [CARRY]).some((p) => /did not say which data/.test(p)) && P(read('d1', { second: { buildData: 'd9' } }), [CARRY]).some((p) => /\(second capture\) was not read on pkg/.test(p)));
  check('cannot tell is refused, and the clips stay required', P(plain, [DARK]).some((p) => /cannot tell whether x carries Pile-On/.test(p)) && pileOnRule(pile, [DARK]).notRead.length === 0);
  check('one build of two carrying it makes them required', P(plain, [NONE, CARRY]).some((p) => /no row for required clip pileon-a-reduced/.test(p)));
  check('a commit that carries Pile-On needs the build named', P(read('d1'), [{ ...CARRY, name: 'commit abc' }], false).some((p) => /name the build/.test(p)));
  check('a row read with scratch page words is never a pass', problemsWith({ ...good, rows: [row('collapse-normal', { scratchWords: ['size'] }), row('collapse-reduced')] }, now, ids).some((p) => /scratch page word\(s\) size/.test(p)));

  // verify() end to end, on a throwaway repository whose set has one Pile-On clip
  const t = mkdtempSync(join(tmpdir(), 'release-pileon-'));
  try {
    const g = (...a) => execFileSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'commit.gpgsign=false', ...a], { cwd: t, encoding: 'utf8' }).trim();
    const w = (p, text) => { mkdirSync(dirname(join(t, p)), { recursive: true }); writeFileSync(join(t, p), text); };
    g('init', '-q');
    for (const [p, v] of Object.entries({ 'data/fighters/roster.json': '["A","B"]', 'tools/flash/sources.json': '{"scenarios":[],"pairings":[],"pileonClips":[{"id":"pileon-a","base":"pileon1","seed":1,"ticks":10}]}', 'tools/flash/wcag.js': 'w', 'tools/flash/verdict.js': 'v', 'render/tools/flash_capture.gd': 'h', 'project.godot': 'x' })) w(p, v);
    g('add', '-A'); g('commit', '-q', '-m', 'one');
    const c = g('rev-parse', 'HEAD');
    check('a commit with no switch file and no game in it cannot say', commitOf(t, c).carried === null);
    w('sim/core/sim.gd', 'x'); g('add', '-A'); g('commit', '-q', '-m', 'old game');
    check('a commit from before Pile-On cannot reach it', commitOf(t, 'HEAD').carried === false);
    w('sim/core/horde.gd', 'x'); g('add', '-A'); g('commit', '-q', '-m', 'code, no switch');
    check('a commit with the code and no switch file cannot say', commitOf(t, 'HEAD').carried === null);
    g('reset', '-q', '--hard', c);
    const record = join(t, 'record.json');
    writeFileSync(record, JSON.stringify({ ...hashesAt(t, c), ...RECORD_LINES, rows: [] }));
    const run = (files) => { const build = join(t, 'b.pck'); writeFileSync(build, packStandin(files)); const report = {}; return { p: verify(t, c, record, { builds: [build], report }), report }; };
    const without = run(pileOnData(false)), withIt = run(pileOnData(true)), off = run(pileOnData(true, 'data/biomes/packland.json'));
    check('verify on a build without Pile-On asks for none of its clips and lists them', !without.p.some((x) => /pileon/i.test(x)) && without.report.notRead.join() === 'pileon-a-normal,pileon-a-reduced', without.p.join(' | '));
    check('verify on a build with Pile-On asks for them', withIt.p.some((x) => /no row for required clip pileon-a-reduced/.test(x)) && withIt.report.notRead.length === 0, withIt.p.join(' | '));
    check('verify on a build with Pile-On and a switch off refuses', off.p.some((x) => /^REFUSED: b\.pck/.test(x)) && off.report.notRead.length === 0, off.p.join(' | '));

    // --record on this repository: every one of these summaries is refused for other reasons too, so nothing is ever written
    const sum = join(t, 'summary.json');
    writeFileSync(sum, JSON.stringify([{ id: 'collapse-reduced', error: 'x', scratchWords: ['size'] }]));
    const rec = (files) => { const build = join(t, 'r.pck'); writeFileSync(build, packStandin(files)); return spawnSync(process.execPath, [join(here, 'release-pass.mjs'), '--record', '--summary', sum, '--build', build], { encoding: 'utf8' }); };
    const rn = rec(pileOnData(false)), ry = rec(pileOnData(true)), ro = rec(pileOnData(true, 'data/biomes/roof.json'));
    check('--record refuses a scratch run by name', rn.status === 1 && /read with scratch page word\(s\) size: a scratch run is never recorded/.test(rn.stderr), rn.stderr.slice(0, 300));
    check('--record on a build without Pile-On does not ask for its clips', !/no result for pileon-/.test(rn.stderr) && !/pileon/i.test(rn.stderr));
    check('--record on a build with Pile-On asks for them', /no result for pileon-town-night-1p-reduced/.test(ry.stderr), ry.stderr.slice(-300));
    check('--record on a build with a needed switch off refuses it', ro.status === 1 && /REFUSED: r\.pck carries Pile-On and has off: data\/biomes\/roof\.json enabled/.test(ro.stderr), ro.stderr.slice(0, 300));
  } finally { rmSync(t, { recursive: true, force: true }); }
}

console.log(failed ? `release-pass self-test FAILED: ${failed} of ${ran}` : `release-pass self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
