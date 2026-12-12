// Does a build carry Pile-On, and can its Pile-On clips be read on it? (Tools, 2026-12-12; the EP's and QA's rule for tools/flash/release-pass.mjs and run-pixels.mjs.) Two questions, in this order, both read from
// the BUILD'S OWN PACKED DATA, never from a list of switches:
//   1. does it carry Pile-On?  Only whether Pile-On can be reached: data/fight/horde.json "enabled" (the menu row, a plain match's default and a network match all read it).
//   2. if it does, are the switches the clips need on?  If one is off the clips cannot be read on it and a record of it is REFUSED. Only a build WITHOUT Pile-On gets "not read: needs Orb's full state".
// A build whose answer cannot be read is never "without": `carried` is null and the record is refused.
// `data` is a fingerprint of the game data in the build (every .json under data/, ui/data/ and audio/data/, read as JSON), so a clip can be tied to the build it was read on: two exports of one commit are
// not the same bytes, their data is. The three switches that only say who a build is for are left out of it.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { packFiles } from '../site-name-scan.mjs';
import { embeddedPack } from '../trial-switches.mjs';

export const NOT_READ = "needs Orb's full state";
export const CARRIES = ['data/fight/horde.json', ['enabled']];
/** What the clips are staged on: the rows of render/tools/flash_capture.gd PILEON_STATE (held-camera-selftest.mjs holds the two together). */
export const NEEDS = [
  ['data/camera/swing.json', ['pieces', 'pileOnCalm']], ['data/director/interrupts.json', ['target', 'enabled']], ['data/fight/horde.json', ['flight', 'enabled']],
  ['data/biomes/roof.json', ['enabled']], ['data/biomes/packland.json', ['enabled']],
];
const AUDIENCE_KEYS = ['lock_reduce_flashing', 'capture_hook', 'testers_package'];

const at = (doc, keys) => keys.reduce((v, k) => (v && typeof v === 'object' ? v[k] : undefined), doc);

/** { carried: true | false | null, off: [switches not on], why } from a build's or a commit's data; `getJson(path)` gives a parsed file or null, `has(script)` says whether a script of the game is there (.gd, or as
 *  an export holds it). A game from before Pile-On (the sim's code there, none of Pile-On's, no switch file: the site's pin of 2026-10-19) cannot reach it. Pure. */
export function pileOnOf(getJson, has = () => false) {
  if (getJson(CARRIES[0]) === null && has('sim/core/sim') && !has('sim/core/horde')) return { carried: false, off: [], why: '' };
  const enabled = at(getJson(CARRIES[0]), CARRIES[1]);
  if (typeof enabled !== 'boolean') return { carried: null, off: [], why: `${CARRIES[0]} ${CARRIES[1].join('.')} cannot be read in it` };
  const off = enabled ? NEEDS.filter(([file, keys]) => at(getJson(file), keys) !== true).map(([file, keys]) => `${file} ${keys.join('.')}`) : [];
  return { carried: enabled, off, why: '' };
}

const canonical = (v) => (Array.isArray(v) ? `[${v.map(canonical).join(',')}]` : v && typeof v === 'object' ? `{${Object.keys(v).sort().map((k) => `${JSON.stringify(k)}:${canonical(v[k])}`).join(',')}}` : JSON.stringify(v));

/** pileOnOf() and the data fingerprint of a built pack, or of a program with its pack inside. Never throws: a pack that cannot be read is carried null. */
export function packOf(bytes) {
  let pack, files;
  try { pack = embeddedPack(bytes); files = packFiles(pack); } catch (e) { return { carried: null, off: [], why: `its pack cannot be read (${e.message})`, data: null }; }
  const byPath = new Map(files.map((f) => [f.path.replace(/^res:\/\//, ''), f]));
  const textOf = (f) => pack.toString('utf8', f.offset, f.offset + f.size).replace(/^﻿/, '');
  const getJson = (path) => { const f = byPath.get(path); if (!f) return null; try { return JSON.parse(textOf(f)); } catch { return undefined; } };   // null: not there. undefined: there, and not JSON
  const hash = createHash('sha256');
  for (const path of [...byPath.keys()].filter((p) => /^(data|ui\/data|audio\/data)\/.*\.json$/.test(p)).sort()) {
    let doc = getJson(path);
    if (path === 'ui/data/features.json' && doc && doc.features) { doc = { ...doc, features: { ...doc.features } }; for (const k of AUDIENCE_KEYS) delete doc.features[k]; }
    hash.update(`${path}\n${doc === undefined ? textOf(byPath.get(path)) : canonical(doc)}\n`);
  }
  const has = (script) => ['.gd', '.gdc', '.gd.remap'].some((end) => byPath.has(script + end));
  return { ...pileOnOf(getJson, has), data: hash.digest('hex').slice(0, 16) };
}

/** pileOnOf() of a commit: what a plain export of it would carry. */
export function commitOf(root, sha) {
  const git = (...a) => { try { return execFileSync('git', a, { cwd: root, encoding: 'utf8', maxBuffer: 1 << 26, stdio: ['ignore', 'pipe', 'ignore'] }); } catch { return null; } };
  const jsonOf = (path) => { const text = git('show', `${sha}:${path}`); if (text === null) return null; try { return JSON.parse(text.replace(/^﻿/, '')); } catch { return undefined; } };   // undefined: there, and not JSON
  return pileOnOf(jsonOf, (script) => git('cat-file', '-e', `${sha}:${script}.gd`) !== null);
}

/** packOf() of the web export a capture reads: the .pck beside the page asked for, or null when there is none (a mock page has none, and the hook decides then). */
export function siteBuild(dir, page = '/index.html') {
  let path = String(page).split(/[?#]/)[0].replace(/^\/+/, '');
  if (!/\.html?$/i.test(path)) path = join(path, 'index.html');
  const pck = join(dir, path.replace(/\.html?$/i, '.pck'));
  return existsSync(pck) && statSync(pck).isFile() ? packOf(readFileSync(pck)) : null;
}

/** What the rule asks of a record. `ids`: the Pile-On clips of the set; `judged`: each build it covers as { name, carried, off, why, data }. { ids not required, problems }. Pure. */
export function pileOnRule(ids, judged) {
  const problems = [];
  if (!ids.length) return { notRead: [], problems };
  for (const j of judged) {
    if (j.carried === null) problems.push(`cannot tell whether ${j.name} carries Pile-On: ${j.why}`);
    else if (j.carried && j.off.length) problems.push(`REFUSED: ${j.name} carries Pile-On and has off: ${j.off.join(', ')}: its Pile-On clips cannot be read on it`);
  }
  const without = judged.length > 0 && judged.every((j) => j.carried === false);
  return { notRead: without ? ids.slice() : [], problems };
}

/** The Pile-On rows of a record that carries Pile-On: each reading of each was taken on the data of every build that carries it. `fromBuilds` false: the builds were not named. Pure. */
export function readOnProblems(rows, ids, judged, fromBuilds) {
  const carriers = judged.filter((j) => j.carried === true);
  if (!carriers.length) return [];
  if (!fromBuilds) return [`${carriers[0].name} carries Pile-On: name the build the record covers (--build), so its Pile-On clips can be tied to it`];
  const out = [];
  for (const r of rows.filter((x) => ids.includes(x.id))) {
    for (const [what, x] of [['', r], [' (second capture)', r.second], [' (re-capture)', r.recapture]]) {
      if (!x) continue;
      const other = carriers.filter((c) => !x.buildData || x.buildData !== c.data);
      if (other.length) out.push(`${r.id}${what} was not read on ${other.map((c) => c.name).join(' or ')} (${x.buildData ? `its data was ${x.buildData}` : 'the run did not say which data it read'}): the Pile-On clips must be read on the build the record covers`);
    }
  }
  return out;
}
