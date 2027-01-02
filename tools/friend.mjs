// The friend's online copy (Tools, 2026-12-20; docs/tools/friend-copy-plan.md; Legal RL-427): the committed switch list and the music left out. Pure helpers, used by tools/desktop-local-build.mjs and
// tools/desktop-package.mjs. Node built-ins only.
export const LIST_FILE = 'tools/friend-switches.json';
export const MUSIC_EXCLUDE = ['audio/music/placeholder/*', 'audio/music/tracks/*'];
/** Switches no list may name, by row id and by the key they set: none ships music, frees Reduce flashing, shows developer tools or opens the network. A friend's copy may one day have Play online and never the home network:
 *  online_play comes only through the list's own "online" field (the step that also packs net/), never as a row or an extra; lan_play never. */
export const NEVER_IDS = ['music'];
export const NEVER_KEYS = ['lock_reduce_flashing', 'reduce_flashing', 'capture_hook', 'dev_keys', 'testers_package', 'lan_play', 'online_play'];

/** The one switch the list's "online" field may name (docs/tools/friend-online-step.md, change 1): Play online, false to true. Nothing else can be set through that field. */
export const ONLINE_ROW = Object.freeze({ id: 'friend_online', what: 'Play online', file: 'ui/data/features.json', path: Object.freeze(['features', 'online_play']), from: false, to: true });
/** Why `r` is not that switch, or null. Pure. */
function onlineRowProblem(r) {
  const same = r && typeof r === 'object' && !Array.isArray(r) && Object.keys(r).sort().join() === Object.keys(ONLINE_ROW).sort().join()
    && typeof r.what === 'string' && r.id === ONLINE_ROW.id && r.file === ONLINE_ROW.file && JSON.stringify(r.path) === JSON.stringify(ONLINE_ROW.path) && r.from === ONLINE_ROW.from && r.to === ONLINE_ROW.to;
  return same ? null : `"online" of ${LIST_FILE} is null or the one row ${ONLINE_ROW.id}: ${ONLINE_ROW.file} ${ONLINE_ROW.path.join('.')}, from false to true (id, what, file, path, from and to, nothing else)`;
}

/** What is wrong with the network switches as read out of a friend's built program: `lan` and `online` are true, false or null (absent); `netPacked`: the program holds res://net/. Pure. */
export function friendNetProblems(lan, online, netPacked) {
  const out = [];
  if (lan === true) out.push('lan_play is ON in the friend\'s program: it has no home-network mode');
  if (online === true && !netPacked) out.push('online_play is ON in the friend\'s program, which holds no network code (RL-374, RL-508)');
  return out;
}

/** The list read against the tree's trial rows: { rows (the chosen, in list order then extra, then the online row), all (every trial row, the extra and the online row, for the read-back), online (that row, or null), problems }. Pure. */
export function loadFriend(listText, trialRows) {
  const problems = [];
  let doc = null;
  try { doc = JSON.parse(listText); } catch (e) { return { rows: [], all: [], online: null, problems: [`${LIST_FILE} is not JSON: ${e.message}`] }; }
  const ids = Array.isArray(doc.rows) ? doc.rows : [];
  const extra = Array.isArray(doc.extra) ? doc.extra : [];
  if (!ids.length) problems.push(`${LIST_FILE} names no row`);
  const byId = new Map(trialRows.map((r) => [r.id, r]));
  const chosen = [];
  for (const id of ids) {
    if (NEVER_IDS.includes(id)) problems.push(`${id} may not be in the friend's list`);
    else if (!byId.has(id)) problems.push(`${id} is not a row of tools/trial-switches.json`);
    else if (chosen.some((r) => r.id === id)) problems.push(`${id} is named twice`);
    else chosen.push(byId.get(id));
  }
  for (const r of extra) {
    if (!r || typeof r.id !== 'string' || typeof r.file !== 'string' || !Array.isArray(r.path) || r.from === undefined || r.to === undefined) problems.push(`an extra entry of ${LIST_FILE} needs id, file, path, from and to`);
    else if (byId.has(r.id)) problems.push(`extra ${r.id} has the id of a trial row`);
    else chosen.push(r);
  }
  for (const r of chosen) for (const k of [r, ...(r.more || [])]) {
    const key = (k.path || []).join('.');
    if (NEVER_KEYS.some((n) => (k.path || []).includes(n))) problems.push(`${r.id} sets ${key}, which the friend's list may not touch`);
    if ((k.file || r.file) === 'audio/data/music.json') problems.push(`${r.id} sets the music: none ships`);
  }
  for (const r of chosen) for (const need of [].concat(r.needs || [])) if (!chosen.some((c) => c.id === need)) problems.push(`${r.id} needs ${need}, which the list does not name`);
  // the online row last, and past the loop above on purpose: online_play is one of NEVER_KEYS, and this field is its only way in
  let online = null;
  if (doc.online !== null && doc.online !== undefined) {
    const bad = onlineRowProblem(doc.online);
    if (bad) problems.push(bad);
    else if (byId.has(doc.online.id) || chosen.some((r) => r.id === doc.online.id)) problems.push(`${doc.online.id} is named twice`);
    else { online = doc.online; chosen.push(online); }
  }
  const all = [...trialRows, ...extra.filter((r) => r && !byId.has(r.id)), ...(online ? [online] : [])];
  return { rows: problems.length ? [] : chosen, all, online, problems };
}

/** What must still be left out of a desktop package that packs net/: the capture's net step and the test folders. */
export const ONLINE_STAYS_OUT = ['render/tools/flash_capture_net.gd', 'render/camera/tests/*', 'sim/input/test/*'];
/** export_presets.cfg's text with the desktop presets named packing net/ but not net/tools/ (the friend's online copy; scratch copy only): only the leading "net/*" of each one's exclude_filter changes.
 *  Throws when a preset named does not start "net/*, " exactly once or would no longer leave out what stays out. Pure. */
export function netPresets(text, presetNames) {
  const lines = String(text).split('\n');
  let name = null;
  const done = [];
  for (let i = 0; i < lines.length; i++) {
    const n = /^name="(.*)"\s*$/.exec(lines[i]);
    if (n) name = n[1];
    const x = /^exclude_filter="net\/\*, (.*)"(\r?)$/.exec(lines[i]);
    if (!x || !presetNames.includes(name)) continue;
    const have = x[1].split(',').map((s) => s.trim());
    if (have.includes('net/*')) throw new Error(`export_presets.cfg: the "${name}" preset names net/* twice`);
    for (const out of ONLINE_STAYS_OUT) if (!have.includes(out)) throw new Error(`export_presets.cfg: the "${name}" preset does not leave out ${out}`);
    lines[i] = `exclude_filter="net/tools/*, ${x[1]}"${x[2]}`;
    done.push(name);
  }
  for (const p of presetNames) if (done.filter((d) => d === p).length !== 1) throw new Error(`export_presets.cfg: the "${p}" preset's exclude_filter does not start "net/*, " exactly once`);
  return lines.join('\n');
}

/** export_presets.cfg's text with the music folders added to the exclude list of the presets named. Throws when a preset is not found with exactly one exclude_filter. */
export function excludeMusic(text, presetNames) {
  const lines = String(text).split('\n');
  let name = null;
  const done = [];
  for (let i = 0; i < lines.length; i++) {
    const n = /^name="(.*)"\s*$/.exec(lines[i]);
    if (n) name = n[1];
    const x = /^exclude_filter="(.*)"(\r?)$/.exec(lines[i]);
    if (x && presetNames.includes(name)) {
      const have = x[1].split(',').map((s) => s.trim()).filter(Boolean);
      lines[i] = `exclude_filter="${[...have, ...MUSIC_EXCLUDE.filter((m) => !have.includes(m))].join(', ')}"${x[2]}`;
      done.push(name);
    }
  }
  for (const p of presetNames) if (done.filter((d) => d === p).length !== 1) throw new Error(`export_presets.cfg: the "${p}" preset's exclude_filter was not found exactly once`);
  return lines.join('\n');
}

