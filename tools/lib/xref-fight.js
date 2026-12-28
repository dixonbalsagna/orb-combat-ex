'use strict';
// Cross-reference rules for the fight-level data: combat styles, input feel, fight mood and fight style.
// Called from xref.js with its helpers: get(rel), err(file, pointer, rule, message, level), esc, isObj, plainKeys.

const STYLES = 'data/combat/styles.json';
const TPL = 'data/combat/templates.json';
const FIN = 'data/combat/finishers.json';
const FEEL = 'data/input/feel.json';
const MOOD = 'data/fight/mood.json';
const STYLE = 'data/fight/style.json';

// The per-second counters a style label may measure (docs/architecture/mood-style.md section 2), plus the derived total.
const MEASURES = new Set(['stance0', 'stance1', 'stance2', 'stance3', 'light', 'heavy', 'sig', 'closing', 'opened', 'charge', 'chargeCut', 'sigLanded', 'stanceTotal']);

function xrefFight({ get, err, esc, isObj, plainKeys, docsFor, root }) {
  require('./xref-brawl-cues').xrefBrawlCues({ get, err, esc, isObj });
  require('./xref-beat-cues').xrefBeatCues({ get, err, esc, isObj });
  require('./xref-lanes').xrefLanes({ get, err, esc, isObj });
  require('./xref-brawl-keys').xrefBrawlKeys({ get, err, esc, isObj });
  require('./xref-buttons').xrefButtons({ get, err, esc, isObj, docsFor });
  require('./xref-brunt').xrefBrunt({ get, err, esc, isObj });
  require('./xref-world-cues').xrefWorldCues({ get, err, esc, isObj });
  require('./xref-biome-look').xrefBiomeLook({ get, err, esc, isObj });
  require('./xref-grounds').xrefGrounds({ get, err, esc, isObj, root });
  require('./xref-art').xrefArt({ get, err, esc, isObj });
  // ---- reach (data/anim/reach.json) ----
  const reachDoc = get('data/anim/reach.json');
  if (isObj(reachDoc) && isObj(reachDoc.cover)) {
    const ksAll = get('data/anim/keysets.json');
    const setIds = new Set(isObj(ksAll) && isObj(ksAll.keysets) ? Object.keys(ksAll.keysets) : []);
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.keysets\.json$/)) {
      const wd = get(rel);
      if (isObj(wd) && isObj(wd.keysets)) for (const k of Object.keys(wd.keysets)) setIds.add(k);
    }
    if (setIds.size) {
      for (const k of Object.keys(reachDoc.cover)) {
        if (k.startsWith('_')) continue;
        if (!setIds.has(k)) err('data/anim/reach.json', `/cover/${esc(k)}`, 'reach-keyset', `"${k}" is not a key set of keysets.json or of a wave's keysets`);
      }
    }
  }
  // ---- the AI's slowest tap gap (data/director/ai.json): at least the tap gap ----
  const aiTap = get('data/director/ai.json');
  if (isObj(aiTap) && isObj(aiTap.levels)) {
    for (const [lv, L] of Object.entries(aiTap.levels)) {
      const b = isObj(L) ? L.brawl : null;
      if (isObj(b) && typeof b.tapGap === 'number' && typeof b.tapGapMax === 'number' && b.tapGapMax < b.tapGap) err('data/director/ai.json', `/levels/${esc(lv)}/brawl/tapGapMax`, 'brawl-order', `tapGapMax ${b.tapGapMax} is below tapGap ${b.tapGap}`);
    }
  }

  // ---- the AI's digInBy (data/director/ai.json) ----
  const aiDoc = get('data/director/ai.json');
  const rosterDoc = get('data/fighters/roster.json');
  if (isObj(aiDoc) && isObj(aiDoc.digInBy) && Array.isArray(rosterDoc)) {
    for (const k of Object.keys(aiDoc.digInBy)) if (!k.startsWith('_') && !rosterDoc.includes(k)) err('data/director/ai.json', `/digInBy/${esc(k)}`, 'ai-digin-fighter', `"${k}" is not a fighter of data/fighters/roster.json (${rosterDoc.join(', ')})`);
  }

  // ---- combat styles ----
  const styles = get(STYLES);
  if (isObj(styles)) {
    const tpl = get(TPL);
    const fin = get(FIN);
    const templateIds = new Set(isObj(tpl) && Array.isArray(tpl.templates) ? tpl.templates.map((t) => t && t.id) : []);
    if (Array.isArray(styles.styles)) {
      const seen = new Map();
      styles.styles.forEach((s, i) => {
        if (!isObj(s)) return;
        if (seen.has(s.id)) err(STYLES, `/styles/${i}/id`, 'style-id', `style id "${s.id}" is already used at ${seen.get(s.id)}`);
        else seen.set(s.id, `/styles/${i}`);
        if (templateIds.size && Array.isArray(s.appliesTo)) {
          s.appliesTo.forEach((t, ti) => {
            if (!templateIds.has(t)) err(STYLES, `/styles/${i}/appliesTo/${ti}`, 'style-template', `style "${s.id}" applies to template "${t}", which is not in ${TPL} (${[...templateIds].join(', ')})`);
          });
        }
      });
    }
    // Selector ranges tile: each band starts where the previous one ends.
    const sel = styles.selectors;
    if (isObj(sel)) {
      const tile = (group, names, at) => {
        if (!isObj(group)) return;
        for (let i = 0; i + 1 < names.length; i++) {
          const a = group[names[i]];
          const b = group[names[i + 1]];
          if (isObj(a) && isObj(b) && typeof a.below === 'number' && typeof b.from === 'number' && a.below !== b.from) {
            err(STYLES, `${at}/${names[i + 1]}/from`, 'style-bands', `${names[i + 1]} starts at ${b.from}, but ${names[i]} ends at ${a.below} (bands must tile with no gap or overlap)`);
          }
        }
      };
      tile(sel.altitudeBands, ['ground', 'lowAir', 'highAir'], '/selectors/altitudeBands');
      tile(sel.mood, ['Calm', 'Tense', 'Frenzied'], '/selectors/mood');
      if (isObj(sel.traits)) {
        const known = new Set();
        if (isObj(fin) && isObj(fin.select) && isObj(fin.select.byFighter)) Object.keys(fin.select.byFighter).forEach((k) => known.add(k));
        if (isObj(fin) && isObj(fin.shapes)) plainKeys(fin.shapes).forEach((k) => known.add(k));
        if (known.size) {
          for (const who of plainKeys(sel.traits)) {
            if (!known.has(who)) err(STYLES, `/selectors/traits/${esc(who)}`, 'style-fighter', `traits for "${who}", which is neither a fighter in ${FIN} select.byFighter nor one of its shapes (${[...known].join(', ')})`);
          }
        }
      }
    }
    // The clash order lists every shape exactly once.
    const bc = styles.beamClash;
    if (isObj(bc) && Array.isArray(bc.order) && isObj(bc.shapes)) {
      const shapes = new Set(plainKeys(bc.shapes));
      bc.order.forEach((n, i) => { if (!shapes.has(n)) err(STYLES, `/beamClash/order/${i}`, 'style-clash-order', `order names shape "${n}", which is not in shapes`); });
      for (const n of shapes) if (!bc.order.includes(n)) err(STYLES, `/beamClash/shapes/${esc(n)}`, 'style-clash-order', `shape "${n}" is not in order, so it can never be chosen`);
    }
    // Telegraph kinds name real finishers (or the four fighter shapes) and every kind has a cue.
    const tg = isObj(styles.telegraphs) ? styles.telegraphs.finishers : undefined;
    if (isObj(tg)) {
      const finisherIds = new Set(isObj(fin) && Array.isArray(fin.finishers) ? fin.finishers.map((f) => f && f.id) : []);
      const shapeIds = new Set(isObj(fin) && isObj(fin.shapes) ? plainKeys(fin.shapes) : []);
      for (const key of ['kinds', 'futureKinds']) {
        for (const [who, kind] of Object.entries(isObj(tg[key]) ? tg[key] : {})) {
          if (who.startsWith('_')) continue;
          if (finisherIds.size && !finisherIds.has(who) && !shapeIds.has(who)) err(STYLES, `/telegraphs/finishers/${key}/${esc(who)}`, 'style-finisher', `"${who}" is neither a finisher id nor a fighter shape in ${FIN}`);
          if (isObj(tg.cues) && !(kind in tg.cues)) err(STYLES, `/telegraphs/finishers/${key}/${esc(who)}`, 'style-finisher', `kind "${kind}" has no cue in telegraphs.finishers.cues`);
        }
      }
    }
    // The blitz chance cap should not sit below the chances it caps (it would silently clip them).
    const bl = isObj(styles.chains) && isObj(styles.chains.blitz) ? styles.chains.blitz.chance : undefined;
    if (isObj(bl) && typeof bl.cap === 'number') {
      for (const k of ['Tense', 'Frenzied']) {
        if (typeof bl[k] === 'number' && bl[k] > bl.cap) err(STYLES, '/chains/blitz/chance/' + k, 'style-blitz-cap', k + ' chance ' + bl[k] + ' is above the cap ' + bl.cap + ', so it is always clipped', 'warning');
      }
    }
    // Tempo names used in beats (and by the chain cadence) exist in styles.tempo or the dynamic profile's tempo.
    const names = new Set(isObj(styles.tempo) ? plainKeys(styles.tempo) : []);
    const dyn = isObj(tpl) && isObj(tpl.profiles) && isObj(tpl.profiles.dynamic) && isObj(tpl.profiles.dynamic.tempo) ? plainKeys(tpl.profiles.dynamic.tempo) : [];
    dyn.forEach((n) => names.add(n));
    const bad = (pointer, name) => {
      if (typeof name === 'string' && names.size && !names.has(name)) err(STYLES, pointer, 'style-tempo-name', `"${name}" is not a tempo name (${[...names].join(', ')})`);
    };
    const walk = (node, pointer) => {
      if (Array.isArray(node)) node.forEach((x, i) => walk(x, `${pointer}/${i}`));
      else if (isObj(node)) {
        if (isObj(node.tick)) for (const k of ['add', 'sub']) if (Array.isArray(node.tick[k])) node.tick[k].forEach((n, i) => bad(`${pointer}/tick/${k}/${i}`, n));
        if (typeof node.ticks === 'string') bad(`${pointer}/ticks`, node.ticks);
        for (const [k, v] of Object.entries(node)) if (!k.startsWith('_')) walk(v, `${pointer}/${esc(k)}`);
      }
    };
    walk(styles.styles, '/styles');
    walk(styles.chains, '/chains');
    if (isObj(styles.chains)) {
      if (isObj(styles.chains.blitz)) bad('/chains/blitz/gap', styles.chains.blitz.gap);
      if (isObj(styles.chains.cadence)) bad('/chains/cadence/linkGap', styles.chains.cadence.linkGap);
    }
  }

  // ---- input feel ----
  const feel = get(FEEL);
  if (isObj(feel)) {
    const h = isObj(feel.hold) ? feel.hold : {};
    const s = isObj(feel.signature) ? feel.signature : {};
    const hs = isObj(feel.hitstopTicks) ? feel.hitstopTicks : {};
    if (typeof h.triggerOff === 'number' && typeof h.triggerOn === 'number' && !(h.triggerOff < h.triggerOn)) {
      err(FEEL, '/hold/triggerOff', 'feel-order', `triggerOff ${h.triggerOff} must be below triggerOn ${h.triggerOn} (hysteresis needs a gap)`);
    }
    if (Number.isInteger(s.maxWaitFunded) && Number.isInteger(s.unfundedExpiry) && s.maxWaitFunded > s.unfundedExpiry) {
      err(FEEL, '/signature/maxWaitFunded', 'feel-cap', `a funded signature (${s.maxWaitFunded} ticks) must not outlive an unfunded one (${s.unfundedExpiry})`);
    }
    if (Number.isInteger(h.encoreConfirm) && Number.isInteger(h.confirmTicks) && h.encoreConfirm > h.confirmTicks) {
      err(FEEL, '/hold/encoreConfirm', 'feel-encore', `encoreConfirm ${h.encoreConfirm} must not exceed confirmTicks ${h.confirmTicks}`);
    }
    if (Number.isInteger(h.encoreConfirm) && Number.isInteger(h.encoreOffer) && !(h.encoreConfirm < h.encoreOffer)) {
      err(FEEL, '/hold/encoreOffer', 'feel-encore', `encoreConfirm ${h.encoreConfirm} must fit inside encoreOffer ${h.encoreOffer}`);
    }
    // The impact hierarchy of docs/controls/rulings.md section 5: a warning, not an error.
    const chain1 = ['light', 'chain', 'heavy', 'guardBreak', 'parry'];
    for (let i = 0; i + 1 < chain1.length; i++) {
      const a = hs[chain1[i]];
      const b = hs[chain1[i + 1]];
      if (Number.isInteger(a) && Number.isInteger(b) && a > b) err(FEEL, `/hitstopTicks/${chain1[i]}`, 'feel-hitstop-order', `${chain1[i]} (${a}) should not exceed ${chain1[i + 1]} (${b}); the impact hierarchy is light <= chain <= heavy <= guardBreak <= parry`, 'warning');
    }
    const chain2 = ['beamConnect', 'beamClash', 'finalBlow'];
    for (let i = 0; i + 1 < chain2.length; i++) {
      const a = hs[chain2[i]];
      const b = hs[chain2[i + 1]];
      if (Number.isInteger(a) && Number.isInteger(b) && a > b) err(FEEL, `/hitstopTicks/${chain2[i]}`, 'feel-hitstop-order', `${chain2[i]} (${a}) should not exceed ${chain2[i + 1]} (${b}); the hierarchy is beamConnect <= beamClash <= finalBlow`, 'warning');
    }
    for (const [k, v] of Object.entries(hs)) {
      if (!k.startsWith('_') && Number.isInteger(v) && v > 30) err(FEEL, `/hitstopTicks/${esc(k)}`, 'feel-hitstop-budget', `${k} is ${v} ticks; more than 30 reads as a hang`);
    }
    const walk = (node, pointer) => {
      if (Array.isArray(node)) node.forEach((x, i) => walk(x, `${pointer}/${i}`));
      else if (isObj(node)) {
        for (const [k, v] of Object.entries(node)) {
          if (/(Seconds|Sec)$/.test(k)) err(FEEL, `${pointer}/${esc(k)}`, 'feel-ticks-only', `key "${k}" is in seconds; this file is in ticks`);
          walk(v, `${pointer}/${esc(k)}`);
        }
      }
    };
    walk(feel, '');
  }

  // ---- ui control hints ----
  const hints = get('ui/data/hints.json');
  if (isObj(hints) && isObj(hints.schemes)) {
    const glyphsDoc = get('ui/data/glyphs.json');
    // Hint rows name either a glyph action (today's scheme) or an input action (ADR 0008 layouts): both are valid.
    const glyphActions = new Set(isObj(glyphsDoc) && isObj(glyphsDoc.actions) ? Object.keys(glyphsDoc.actions) : []);
    const inputActionsDoc = get('data/input/actions.json');
    if (isObj(inputActionsDoc) && Array.isArray(inputActionsDoc.actions)) for (const x of inputActionsDoc.actions) if (isObj(x) && typeof x.id === 'string') glyphActions.add(x.id);
    for (const [name, sc] of Object.entries(hints.schemes)) {
      if (!isObj(sc) || !Array.isArray(sc.rows)) continue;
      sc.rows.forEach((row, ri) => {
        if (!isObj(row)) return;
        const ids = [];
        if (typeof row.action === 'string') ids.push([`/schemes/${esc(name)}/rows/${ri}/action`, row.action]);
        if (Array.isArray(row.actions)) row.actions.forEach((a, ai) => ids.push([`/schemes/${esc(name)}/rows/${ri}/actions/${ai}`, a]));
        if (glyphActions.size) for (const [pointer, a] of ids) if (!glyphActions.has(a)) err('ui/data/hints.json', pointer, 'hints-action', 'action "' + a + '" is in neither glyphs.json actions nor data/input/actions.json');
      });
    }
    const opts = get('ui/data/options.json');
    const cs = isObj(opts) && isObj(opts.options) ? opts.options.control_scheme : undefined;
    if (isObj(cs) && Array.isArray(cs.choices)) {
      cs.choices.forEach((ch, i) => { if (!(ch in hints.schemes)) err('ui/data/options.json', '/options/control_scheme/choices/' + i, 'hints-scheme', 'control_scheme choice "' + ch + '" has no scheme in hints.json'); });
    }
  }

  // ---- ui feedback panel ----
  const fb = get('ui/data/feedback.json');
  if (isObj(fb) && Array.isArray(fb.tags)) {
    const seenTag = new Map();
    fb.tags.forEach((tag, i) => {
      if (!isObj(tag)) return;
      if (seenTag.has(tag.id)) err('ui/data/feedback.json', '/tags/' + i + '/id', 'feedback-tag', 'tag id "' + tag.id + '" is already used at ' + seenTag.get(tag.id));
      else seenTag.set(tag.id, '/tags/' + i);
    });
  }

  // ---- ui reads and tutorial hints ----
  const reads = get('ui/data/reads.json');
  if (isObj(reads)) {
    const terms = get('ui/data/terms.json');
    const stances = new Set(isObj(terms) && Array.isArray(terms.stance_ids) ? terms.stance_ids : []);
    if (isObj(reads.finisher_counter) && stances.size) {
      for (const [kind, stance] of Object.entries(reads.finisher_counter)) {
        if (!stances.has(stance)) err('ui/data/reads.json', `/finisher_counter/${esc(kind)}`, 'reads-stance', `the counter to a ${kind} finisher is "${stance}", which is not in terms.json stance_ids (${[...stances].join(', ')})`);
      }
    }
    const styles2 = get(STYLES);
    const kinds = isObj(styles2) && isObj(styles2.telegraphs) && isObj(styles2.telegraphs.finishers) && isObj(styles2.telegraphs.finishers.cues) ? Object.keys(styles2.telegraphs.finishers.cues) : [];
    if (isObj(reads.finisher_counter) && kinds.length) {
      for (const k of kinds) if (!(k in reads.finisher_counter)) err('ui/data/reads.json', '/finisher_counter', 'reads-kind', `finisher kind "${k}" (combat styles telegraphs) has no counter here`);
    }
    const beats = Array.isArray(reads.beat_ids) ? reads.beat_ids : [];
    if (isObj(reads.hints)) {
      for (const [key, text] of Object.entries(reads.hints)) {
        const beat = key.split('.')[0];
        if (beats.length && !beats.includes(beat)) err('ui/data/reads.json', `/hints/${esc(key)}`, 'reads-beat', `hint "${key}" belongs to beat "${beat}", which is not in beat_ids`);
        const words = typeof text === 'string' ? text.trim().split(/\s+/).length : 0;
        if (words > 14) err('ui/data/reads.json', `/hints/${esc(key)}`, 'reads-length', `${words} words; the note says at most about ten`, 'warning');
      }
      for (const beat of beats) {
        if (!(`${beat}.hint` in reads.hints)) err('ui/data/reads.json', '/hints', 'reads-beat', `beat "${beat}" has no "${beat}.hint" line`);
      }
    }
  }

  // ---- animation data (render only) ----
  const poses = get('data/anim/poses.json');
  const keysets = get('data/anim/keysets.json');
  const profiles = get('data/anim/profiles.json');
  const animCues = get('data/anim/cues.json');
  const poseNames = new Set(isObj(poses) && isObj(poses.poses) ? Object.keys(poses.poses) : []);
  const bones = new Set(isObj(profiles) && isObj(profiles.bone_lag) ? Object.keys(profiles.bone_lag) : []);
  if (isObj(poses) && isObj(poses.poses) && bones.size) {
    for (const [name, p] of Object.entries(poses.poses)) {
      if (!isObj(p) || !isObj(p.fk)) continue;
      for (const bone of Object.keys(p.fk)) if (!bones.has(bone)) err('data/anim/poses.json', '/poses/' + esc(name) + '/fk/' + esc(bone), 'anim-bone', 'bone "' + bone + '" is not in profiles.json bone_lag');
    }
  }
  if (isObj(keysets)) {
    const sets = isObj(keysets.keysets) ? keysets.keysets : {};
    for (const [name, k] of Object.entries(sets)) {
      if (!isObj(k) || !Array.isArray(k.keys)) continue;
      const roles = new Set();
      k.keys.forEach((key, i) => {
        if (!isObj(key)) return;
        if (poseNames.size && !poseNames.has(key.pose)) err('data/anim/keysets.json', '/keysets/' + esc(name) + '/keys/' + i + '/pose', 'anim-pose', 'pose "' + key.pose + '" is not in poses.json');
        if (roles.has(key.role)) err('data/anim/keysets.json', '/keysets/' + esc(name) + '/keys/' + i + '/role', 'anim-role', 'role "' + key.role + '" appears twice in key set "' + name + '"');
        roles.add(key.role);
      });
    }
    for (const which of ['light', 'heavy']) {
      const list = isObj(keysets.picks) && Array.isArray(keysets.picks[which]) ? keysets.picks[which] : [];
      list.forEach((n, i) => { if (!(n in sets)) err('data/anim/keysets.json', '/picks/' + which + '/' + i, 'anim-pick', 'pick "' + n + '" is not a key set'); });
    }
  }
  if (isObj(profiles) && isObj(profiles.profiles) && typeof profiles.default === 'string' && !(profiles.default in profiles.profiles)) {
    err('data/anim/profiles.json', '/default', 'anim-profile', 'default profile "' + profiles.default + '" is not in profiles (' + Object.keys(profiles.profiles).join(', ') + ')');
  }
  if (isObj(profiles) && isObj(profiles.by_part) && isObj(profiles.profiles)) {
    for (const [part, p] of Object.entries(profiles.by_part)) {
      if (!part.startsWith('_') && !(p in profiles.profiles)) err('data/anim/profiles.json', '/by_part/' + esc(part), 'anim-by-part', 'part class "' + part + '" uses profile "' + p + '", which is not in profiles (' + Object.keys(profiles.profiles).join(', ') + ')');
    }
  }
  if (isObj(animCues) && isObj(animCues.cues)) {
    const fin2 = get('data/combat/finishers.json');
    const vocab = new Set(isObj(fin2) && isObj(fin2.cues) ? plainKeys(fin2.cues) : []);
    for (const [cue, pose] of Object.entries(animCues.cues)) {
      if (vocab.size && !vocab.has(cue)) err('data/anim/cues.json', '/cues/' + esc(cue), 'anim-cue', 'cue "' + cue + '" is not in the cue vocabulary of finishers.json');
      if (poseNames.size && !poseNames.has(pose)) err('data/anim/cues.json', '/cues/' + esc(cue), 'anim-pose', 'pose "' + pose + '" is not in poses.json');
    }
  }

  // ---- fighter wounds: the guard wear split sums to 1 ----
  for (const rel of docsFor(/^data\/fighters\/[^/]+\/wounds\.json$/)) {
    const w = get(rel);
    const g = isObj(w) ? w.guardWearSplit : undefined;
    const ls = isObj(w) ? w.lastStand : undefined;
    if (isObj(ls) && typeof ls.windowS === 'number' && Math.abs(ls.windowS * 60 - Math.round(ls.windowS * 60)) > 1e-6) err(rel, '/lastStand/windowS', 'wounds-last-stand', `${ls.windowS} s is not a whole number of ticks (60 a second)`);
    if (isObj(g) && typeof g.arms === 'number' && typeof g.legs === 'number' && Math.abs(g.arms + g.legs - 1) > 1e-9) {
      err(rel, '/guardWearSplit', 'guard-split', 'arms ' + g.arms + ' + legs ' + g.legs + ' = ' + (g.arms + g.legs) + ', but the two shares must sum to 1');
    }
  }

  // ---- settlements (mirrors sim/world/settlements.gd _validate) ----
  const st = get('data/biomes/settlements.json');
  if (isObj(st)) {
    const F = 'data/biomes/settlements.json';
    const shapes = new Set(Array.isArray(st.shapes) ? st.shapes : []);
    const eps = 0.001;
    const asc = (pair, pointer) => { if (Array.isArray(pair) && pair.length === 2 && typeof pair[0] === 'number' && typeof pair[1] === 'number' && pair[0] > pair[1]) err(F, pointer, 'settle-range', '[' + pair[0] + ', ' + pair[1] + '] is not ascending'); };
    const hdist = (h, pointer) => {
      if (!isObj(h) || ![h.median, h.spread, h.min, h.max].every((n) => typeof n === 'number')) return;
      if (h.min > h.max || h.median < h.min || h.median > h.max) err(F, pointer, 'settle-height', 'needs min <= median <= max (got ' + h.min + ', ' + h.median + ', ' + h.max + ')');
    };
    const seenLm = new Set();
    (Array.isArray(st.landmarks) ? st.landmarks : []).forEach((l, i) => {
      if (!isObj(l)) return;
      if (seenLm.has(l.key)) err(F, '/landmarks/' + i + '/key', 'settle-landmark', 'landmark key "' + l.key + '" is repeated');
      seenLm.add(l.key);
      if (shapes.size && !shapes.has(l.shape)) err(F, '/landmarks/' + i + '/shape', 'settle-shape', 'unknown shape "' + l.shape + '"');
    });
    const ids = new Set();
    let popTotal = 0;
    (Array.isArray(st.settlements) ? st.settlements : []).forEach((s, si) => {
      if (!isObj(s)) return;
      const at = '/settlements/' + si;
      if (ids.has(s.id)) err(F, at + '/id', 'settle-id', 'settlement id "' + s.id + '" is repeated');
      ids.add(s.id);
      asc(s.span, at + '/span');
      if (typeof s.pop_share === 'number') popTotal += s.pop_share;
      let shareSum = 0;
      const names = new Set();
      (Array.isArray(s.districts) ? s.districts : []).forEach((d, di) => {
        if (!isObj(d)) return;
        const dat = at + '/districts/' + di;
        if (names.has(d.name)) err(F, dat + '/name', 'settle-district', 'district name "' + d.name + '" is repeated in ' + s.id);
        names.add(d.name);
        if (typeof d.share === 'number') shareSum += d.share;
        const rows = Array.isArray(d.rows) ? d.rows : [];
        let wsum = 0;
        (Array.isArray(d.kinds) ? d.kinds : []).forEach((k, ki) => {
          if (!isObj(k)) return;
          if (typeof k.weight === 'number') wsum += k.weight;
          if (shapes.size && !shapes.has(k.shape)) err(F, dat + '/kinds/' + ki + '/shape', 'settle-shape', 'unknown shape "' + k.shape + '"');
          hdist(k.height_bh, dat + '/kinds/' + ki + '/height_bh');
          asc(k.width_bh, dat + '/kinds/' + ki + '/width_bh');
        });
        if (Array.isArray(d.kinds) && d.kinds.length && wsum <= 0) err(F, dat + '/kinds', 'settle-weights', 'kind weights sum to zero');
        hdist(d.height_bh, dat + '/height_bh');
        for (const k of ['width_bh', 'depth_fill', 'gap_bh', 'block_bh', 'avenue_bh']) asc(d[k], dat + '/' + k);
        (Array.isArray(d.landmarks) ? d.landmarks : []).forEach((lm, li) => {
          if (!isObj(lm)) return;
          if (!seenLm.has(lm.key)) err(F, dat + '/landmarks/' + li + '/key', 'settle-landmark', 'unknown landmark key "' + lm.key + '"');
          if (!rows.includes(lm.row)) err(F, dat + '/landmarks/' + li + '/row', 'settle-row', 'the landmark\'s row ' + lm.row + ' is not one of the district\'s rows ' + JSON.stringify(rows));
        });
      });
      if (Array.isArray(s.districts) && s.districts.length && Math.abs(shareSum - 1) > eps) err(F, at + '/districts', 'settle-share', 'district shares sum to ' + shareSum.toFixed(3) + ', not 1');
    });
    if (Array.isArray(st.settlements) && st.settlements.length && Math.abs(popTotal - 1) > eps) err(F, '/settlements', 'settle-share', 'pop_share sums to ' + popTotal.toFixed(3) + ', not 1');
  }

  // ---- fight pause: orders and whole ticks (the loader checks both) ----
  const pause = get('data/fight/pause.json');
  if (isObj(pause)) {
    const PF = 'data/fight/pause.json';
    const n = (g, k) => (isObj(pause[g]) && typeof pause[g][k] === 'number' ? pause[g][k] : undefined);
    for (const g of ['bank', 'full', 'short', 'live', 'timeCap']) {
      if (!isObj(pause[g])) continue;
      for (const [k, v] of Object.entries(pause[g])) {
        if (!k.startsWith('_') && !k.endsWith('Ticks') && typeof v === 'number' && Math.abs(v * 60 - Math.round(v * 60)) > 1e-6) err(PF, `/${g}/${k}`, 'pause-ticks', `${v} s is not a whole number of ticks (60 a second)`);
      }
    }
    const lt = (ga, ka, gb, kb, strict) => { const x = n(ga, ka); const y = n(gb, kb); if (x !== undefined && y !== undefined && (strict ? x >= y : x > y)) err(PF, `/${ga}/${ka}`, 'pause-order', `${ga}.${ka} ${x} must be ${strict ? 'below' : 'at most'} ${gb}.${kb} ${y}`); };
    lt('bank', 'startS', 'bank', 'maxS', false);
    lt('short', 'lengthS', 'full', 'lengthS', true);
    lt('full', 'lengthS', 'full', 'finalLengthS', false);
    lt('short', 'gapS', 'full', 'gapS', false);
    const cap = n('bank', 'maxS');
    if (cap !== undefined) for (const [g, k] of [['short', 'lengthS'], ['full', 'lengthS']]) { const v = n(g, k); if (v !== undefined && v > cap) err(PF, `/${g}/${k}`, 'pause-order', `${g}.${k} ${v} is above the bank's maxS ${cap}, so the bank can never cover it`, 'warning'); }
  }

  // ---- anim forms: poses exist, hold fits the settle, full and short add up to the pause ----
  const forms = get('data/anim/forms.json');
  if (isObj(forms)) {
    const FF = 'data/anim/forms.json';
    const posesDoc = get('data/anim/poses.json');
    const poseNames = new Set(isObj(posesDoc) && isObj(posesDoc.poses) ? Object.keys(posesDoc.poses) : []);
    if (isObj(forms.poses) && poseNames.size) for (const [beat, id] of Object.entries(forms.poses)) if (!beat.startsWith('_') && typeof id === 'string' && !poseNames.has(id)) err(FF, `/poses/${esc(beat)}`, 'forms-pose', `beat "${beat}" uses pose "${id}", which is not in poses.json`);
    const vs = isObj(forms.versions) ? forms.versions : {};
    for (const [name, v] of Object.entries(vs)) if (isObj(v) && typeof v.hold === 'number' && typeof v.settle === 'number' && v.hold > v.settle) err(FF, `/versions/${esc(name)}/hold`, 'forms-hold', `${name} hold ${v.hold} is longer than its settle ${v.settle}`);
    const pz = get('data/fight/pause.json');
    if (isObj(pz)) for (const [name, len] of [['full', isObj(pz.full) ? pz.full.lengthS : undefined], ['short', isObj(pz.short) ? pz.short.lengthS : undefined]]) {
      const v = vs[name];
      if (isObj(v) && typeof len === 'number' && [v.gather, v.break, v.settle].every((n) => typeof n === 'number')) {
        const sum = v.gather + v.break + v.settle;
        if (sum !== Math.round(len * 60)) err(FF, `/versions/${name}`, 'forms-pause-sum', `${name}: gather + break + settle is ${sum} ticks, but the pause is ${len} s (${Math.round(len * 60)} ticks) in data/fight/pause.json`);
      }
    }
  }

  // ---- dynamic strikes: each is scheduled at least 6 ticks after its list starts (Animation needs the lead to blend into the contact pose) ----
  const tpl6 = get('data/combat/templates.json');
  if (isObj(tpl6) && Array.isArray(tpl6.templates) && isObj(tpl6.profiles) && isObj(tpl6.profiles.dynamic) && isObj(tpl6.profiles.dynamic.tempo)) {
    const tp = tpl6.profiles.dynamic.tempo;
    const ap = tpl6.profiles.dynamic.approach;
    // c is the approach in ticks: at least approach.min seconds (the sim rounds it to whole ticks)
    const cMin = isObj(ap) && typeof ap.min === 'number' ? Math.round(ap.min * 60) : 0;
    tpl6.templates.forEach((tm, ti) => {
      if (!isObj(tm) || !Array.isArray(tm.branches)) return;
      tm.branches.forEach((br, bi) => {
        if (!isObj(br) || !Array.isArray(br.dynamic)) return;
        br.dynamic.forEach((be, bei) => {
          if (!isObj(be) || be.op !== 'strike' || be.tick === undefined) return;
          let v;
          if (typeof be.tick === 'number') v = be.tick;
          else if (isObj(be.tick)) {
            v = (be.tick.at === 'c' ? cMin * (typeof be.tick.times === 'number' ? be.tick.times : 1) : 0) + (typeof be.tick.step === 'number' && typeof tp.step === 'number' ? be.tick.step * tp.step : 0);
            for (const n of Array.isArray(be.tick.add) ? be.tick.add : []) if (typeof tp[n] === 'number') v += tp[n];
            for (const n of Array.isArray(be.tick.sub) ? be.tick.sub : []) if (typeof tp[n] === 'number') v -= tp[n];
          }
          if (typeof v === 'number' && v < 6) err('data/combat/templates.json', `/templates/${ti}/branches/${bi}/dynamic/${bei}/tick`, 'strike-lead', `strike in ${tm.id}/${br.id} is scheduled ${v} ticks after its list starts (at the shortest approach); it needs at least 6`);
        });
      });
    });
  }

  // ---- anim ragdoll: ids, bones, orders ----
  const rag = get('data/anim/ragdoll.json');
  if (isObj(rag)) {
    const RG = 'data/anim/ragdoll.json';
    const lagDoc = get('data/anim/profiles.json');
    const bones = new Set(isObj(lagDoc) && isObj(lagDoc.bone_lag) ? Object.keys(lagDoc.bone_lag) : []);
    const seenIds = new Map();
    (Array.isArray(rag.dofs) ? rag.dofs : []).forEach((d, i) => {
      if (!isObj(d)) return;
      const at = `/dofs/${i}`;
      if (typeof d.id === 'string') { if (seenIds.has(d.id)) err(RG, `${at}/id`, 'ragdoll-id', `dof id "${d.id}" is already used at /dofs/${seenIds.get(d.id)}`); else seenIds.set(d.id, i); }
      if (bones.size) for (const k of ['bone', 'bone2']) if (typeof d[k] === 'string' && !bones.has(d[k])) err(RG, `${at}/${k}`, 'ragdoll-bone', `${k} "${d[k]}" is not in profiles.json bone_lag`);
      if (d.share !== undefined && d.bone2 === undefined) err(RG, `${at}/share`, 'ragdoll-bone', 'share has no bone2 to share with');
      if (d.bone2 !== undefined && d.share === undefined) err(RG, at, 'ragdoll-bone', 'bone2 needs a share');
      if (typeof d.lo === 'number' && typeof d.hi === 'number' && d.lo >= d.hi) err(RG, `${at}/lo`, 'ragdoll-limits', `lo ${d.lo} is not below hi ${d.hi}`);
      if (typeof d.k_loose === 'number' && typeof d.k_stiff === 'number' && d.k_loose > d.k_stiff) err(RG, `${at}/k_loose`, 'ragdoll-limits', `k_loose ${d.k_loose} is above k_stiff ${d.k_stiff}; a loose body should be softer than a posed one`);
      if (typeof d.lo === 'number' && typeof d.hi === 'number') for (const k of ['tsg', 'tuck', 'brace']) if (typeof d[k] === 'number' && (d[k] < d.lo || d[k] > d.hi)) err(RG, `${at}/${k}`, 'ragdoll-limits', `${k} ${d[k]} is outside the limits ${d.lo} to ${d.hi}, so the spring would be clipped`, 'warning');
    });
    const dr = rag.drive;
    if (isObj(dr) && typeof dr.a0 === 'number' && typeof dr.a_max === 'number' && dr.a0 > dr.a_max) err(RG, '/drive/a0', 'ragdoll-limits', `a0 ${dr.a0} is above a_max ${dr.a_max}`);
    const rg = rag.regimes;
    if (isObj(rg)) for (const k of ['tuck_spin', 'brace_time']) if (Array.isArray(rg[k]) && rg[k].length === 2 && rg[k][0] > rg[k][1]) err(RG, `/regimes/${k}`, 'ragdoll-limits', `${k} runs from ${rg[k][0]} down to ${rg[k][1]}; it must rise`);
    const fams = isObj(rag.variety) && Array.isArray(rag.variety.families) ? rag.variety.families : [];
    const famSeen = new Map();
    fams.forEach((f, i) => {
      if (!isObj(f)) return;
      const at = `/variety/families/${i}`;
      if (typeof f.name === 'string') { if (famSeen.has(f.name)) err(RG, `${at}/name`, 'ragdoll-family', `family "${f.name}" is already named at /variety/families/${famSeen.get(f.name)}`); else famSeen.set(f.name, i); }
      if (isObj(f.bias) && seenIds.size) for (const k of Object.keys(f.bias)) if (!k.startsWith('_') && !seenIds.has(k)) err(RG, `${at}/bias/${esc(k)}`, 'ragdoll-family', `bias names "${k}", which is not a dof id in dofs`);
    });
  }

  // ---- director launch: the drive angle and height orders, CRATER SLAM goes down ----
  const launch = get('data/director/launch.json');
  if (isObj(launch)) {
    const LF = 'data/director/launch.json';
    const d = launch.drive;
    if (isObj(d) && typeof d.lowDeg === 'number' && typeof d.highDeg === 'number' && d.lowDeg > d.highDeg) err(LF, '/drive/lowDeg', 'launch-order', `lowDeg ${d.lowDeg} is above highDeg ${d.highDeg}`);
    if (isObj(d) && typeof d.lowBh === 'number' && typeof d.highBh === 'number' && d.lowBh >= d.highBh) err(LF, '/drive/lowBh', 'launch-order', `lowBh ${d.lowBh} is not below highBh ${d.highBh}, so the angle has no range to rise over`);
    const up = launch.uppercut;
    if (isObj(up) && typeof up.uy === 'number' && up.uy <= 0) err(LF, '/uppercut/uy', 'launch-direction', `uppercut.uy ${up.uy} is not upward (positive is up), so UPPERCUT would not lift`);
    const kb = launch.knockBack;
    for (const key of ['distBh', 'skidSpeed']) if (isObj(kb) && Array.isArray(kb[key])) for (let i = 1; i < kb[key].length; i++) if (typeof kb[key][i] === 'number' && typeof kb[key][i - 1] === 'number' && kb[key][i] < kb[key][i - 1]) err(LF, `/knockBack/${key}/${i}`, 'launch-order', `knockBack ${key} falls from ${kb[key][i - 1]} to ${kb[key][i]} at tier ${i + 1}; it must not fall with the tier`, 'warning');
    const stw = isObj(launch.setup) && isObj(launch.setup.weight) ? launch.setup.weight : undefined;
    if (stw) for (const k of Object.keys(stw)) if (!k.startsWith('_') && !['default', 'blurPlain', 'barragePlain', 'launch', 'clash', 'guard_break', 'interrupt', 'knockback', 'beam', 'beam_clash', 'blast', 'barrage', 'riposte'].includes(k)) err(LF, `/setup/weight/${esc(k)}`, 'launch-setup', `weight "${k}" is not a decisive kind (launch, clash, guard_break, interrupt, knockback, beam, beam_clash, blast, barrage, riposte), default, blurPlain or barragePlain, so it would never be read`, 'warning');
    const cs = launch.craterSlam;
    if (isObj(cs) && typeof cs.uy === 'number' && cs.uy >= 0) err(LF, '/craterSlam/uy', 'launch-direction', `uy ${cs.uy} is not downward (negative is down), so CRATER SLAM would not slam`, 'warning');
  }

  // ---- fight pause: the gather ends before the pause does, and it matches the figure's gather beat ----
  const pzg = get('data/fight/pause.json');
  const fmg = get('data/anim/forms.json');
  if (isObj(pzg)) {
    for (const g of ['full', 'short', 'live']) {
      const o = pzg[g];
      if (!isObj(o) || typeof o.gatherTicks !== 'number') continue;
      if (typeof o.lengthS === 'number' && o.gatherTicks >= Math.round(o.lengthS * 60)) err('data/fight/pause.json', `/${g}/gatherTicks`, 'pause-gather', `${g} gatherTicks ${o.gatherTicks} is not under the length ${Math.round(o.lengthS * 60)} ticks, so the tier-up would land after the pause`);
      const fg = isObj(fmg) && isObj(fmg.versions) && isObj(fmg.versions[g]) ? fmg.versions[g].gather : undefined;
      if (typeof fg === 'number' && fg !== o.gatherTicks) err('data/fight/pause.json', `/${g}/gatherTicks`, 'pause-gather', `${g} gatherTicks ${o.gatherTicks} differs from the gather beat ${fg} in data/anim/forms.json; the tier-up would not land on the break`, 'warning');
    }
  }

  // ---- anim ragdoll motion: arrays follow ragdoll.json, fighters name shapes ----
  const motion = get('data/anim/ragdoll_motion.json');
  const rgd = get('data/anim/ragdoll.json');
  if (isObj(motion)) {
    const MO = 'data/anim/ragdoll_motion.json';
    const dofs = isObj(rgd) && Array.isArray(rgd.dofs) ? rgd.dofs.filter(isObj) : [];
    const n = dofs.length;
    const nShape = dofs.filter((d) => !d.oop).length;   // the shapes' numbers are for the in-plane degrees of freedom only: an out-of-plane one (oop) has none
    const len = (arr, pointer, what, want = n) => { if (want && Array.isArray(arr) && arr.length !== want) err(MO, pointer, 'ragdoll-motion-dofs', `${what} has ${arr.length} numbers but ragdoll.json has ${want} ${want === n ? 'dofs' : 'in-plane dofs'}`); };
    if (isObj(motion.shapes)) for (const [sk, sh] of Object.entries(motion.shapes)) {
      if (sk.startsWith('_') || !isObj(sh)) continue;
      for (const set of ['tuck', 'brace', 'skid', 'crumple']) {
        len(sh[set], `/shapes/${esc(sk)}/${set}`, `shape ${sk} ${set}`, nShape);
        if (n && Array.isArray(sh[set]) && sh[set].length === nShape) sh[set].forEach((a, i) => { const d = dofs[i]; if (typeof a === 'number' && typeof d.lo === 'number' && typeof d.hi === 'number' && (a < d.lo - 1e-9 || a > d.hi + 1e-9)) err(MO, `/shapes/${esc(sk)}/${set}/${i}`, 'ragdoll-motion-limits', `shape ${sk} ${set} for ${d.id} is ${a}, outside its limits ${d.lo} to ${d.hi}`, 'warning'); });
      }
    }
    if (isObj(motion.flail)) { len(motion.flail.amp, '/flail/amp', 'flail amp'); len(motion.flail.hz, '/flail/hz', 'flail hz'); }
    if (isObj(motion.fighters)) {
      for (const [fid, key] of Object.entries(motion.fighters)) {
        if (fid.startsWith('_')) continue;
        if (isObj(motion.shapes) && typeof key === 'string' && !(key in motion.shapes)) err(MO, `/fighters/${esc(fid)}`, 'ragdoll-motion-shape', `fighter "${fid}" uses shape "${key}", which is not in shapes (${Object.keys(motion.shapes).filter((k) => !k.startsWith('_')).join(', ')})`);
      }
    }
    const hd = isObj(motion.hit) && Array.isArray(motion.hit.dofs) ? motion.hit.dofs : undefined;
    if (hd && n) {
      if (hd.length !== n) err(MO, '/hit/dofs', 'ragdoll-motion-dofs', `hit.dofs has ${hd.length} entries but ragdoll.json has ${n} dofs`);
      hd.forEach((h, i) => { if (isObj(h) && i < n && h.id !== dofs[i].id) err(MO, `/hit/dofs/${i}/id`, 'ragdoll-motion-dofs', `hit dof ${i} is "${h.id}" but ragdoll.json dof ${i} is "${dofs[i].id}" (same order)`); });
    }
    const lw = isObj(motion.weight) && isObj(motion.weight.launch) ? motion.weight.launch : undefined;
    if (lw) for (const k of ['speed', 'amp', 'dur']) if (Array.isArray(lw[k]) && lw[k].length === 2 && typeof lw[k][0] === 'number' && typeof lw[k][1] === 'number' && lw[k][0] > lw[k][1]) err(MO, `/weight/launch/${k}/0`, 'ragdoll-launch-order', `launch ${k} runs from ${lw[k][0]} down to ${lw[k][1]}; it must rise`);
  }

  // ---- anim quality: each level switches off at least what the level above does ----
  const quality = get('data/anim/quality.json');
  if (isObj(quality) && isObj(quality.levels)) {
    const order = ['high', 'medium', 'low', 'minimal'];
    for (let i = 1; i < order.length; i++) {
      const above = quality.levels[order[i - 1]];
      const here = quality.levels[order[i]];
      if (!Array.isArray(above) || !Array.isArray(here)) continue;
      const missing = above.filter((l) => !here.includes(l));
      if (missing.length) err('data/anim/quality.json', `/levels/${order[i]}`, 'quality-order', `${order[i]} does not switch off ${missing.join(', ')}, which ${order[i - 1]} already does; a lower level must lose at least what the level above loses`);
    }
  }

  // ---- anim personality: a higher tier is calmer ----
  const pers = get('data/anim/personality.json');
  if (isObj(pers) && Array.isArray(pers.tiers)) {
    for (const [k, dir] of [['sway', -1], ['hz', -1], ['bounce', -1], ['breath_hz', -1], ['breath_amp', 1]]) {
      for (let i = 1; i < pers.tiers.length; i++) {
        const a = pers.tiers[i - 1]; const b = pers.tiers[i];
        if (isObj(a) && isObj(b) && typeof a[k] === 'number' && typeof b[k] === 'number' && (b[k] - a[k]) * dir < 0) err('data/anim/personality.json', `/tiers/${i}/${k}`, 'personality-tiers', `tier ${i + 1} ${k} ${b[k]} ${dir < 0 ? 'rises above' : 'falls below'} tier ${i} ${a[k]}; higher forms are calmer, slower and deeper`, 'warning');
      }
    }
  }

  // ---- anim winner: end keys are ragdoll shape keys ----
  const winner = get('data/anim/winner.json');
  const motionDoc = get('data/anim/ragdoll_motion.json');
  if (isObj(winner) && isObj(winner.end) && isObj(motionDoc) && isObj(motionDoc.shapes)) {
    const shapes = Object.keys(motionDoc.shapes).filter((k) => !k.startsWith('_'));
    for (const k of Object.keys(winner.end)) {
      if (k === 'default' || k.startsWith('_')) continue;
      if (!shapes.includes(k)) err('data/anim/winner.json', `/end/${esc(k)}`, 'winner-shape', `end names shape "${k}", which is not in ragdoll_motion.json shapes (${shapes.join(', ')})`);
    }
  }

  // ---- anim: moments, lint exceptions, effectors, sockets (poses and bones exist; Legal's stacking limit) ----
  const poseDoc = get('data/anim/poses.json');
  const poseSet = new Set(isObj(poseDoc) && isObj(poseDoc.poses) ? Object.keys(poseDoc.poses) : []);
  const boneDoc = get('data/anim/profiles.json');
  const boneSet = new Set(isObj(boneDoc) && isObj(boneDoc.bone_lag) ? Object.keys(boneDoc.bone_lag) : []);
  const moments = get('data/anim/moments.json');
  if (isObj(moments) && Array.isArray(moments.moments)) {
    const MM = 'data/anim/moments.json';
    const seenM = new Map();
    moments.moments.forEach((m, i) => {
      if (!isObj(m)) return;
      const at = `/moments/${i}`;
      if (typeof m.id === 'string') { if (seenM.has(m.id)) err(MM, `${at}/id`, 'moments-id', `moment id "${m.id}" is already used at /moments/${seenM.get(m.id)}`); else seenM.set(m.id, i); }
      if (poseSet.size && Array.isArray(m.poses)) m.poses.forEach((p, j) => { if (typeof p === 'string' && !poseSet.has(p)) err(MM, `${at}/poses/${j}`, 'moments-pose', `pose "${p}" is not in poses.json`); });
      const marks = isObj(m.marks) ? Object.keys(m.marks).filter((k) => !k.startsWith('_')).length : 0;
      if (marks > 2) err(MM, `${at}/marks`, 'moments-marks', `moment "${m.id}" shows ${marks} of the seven marks; Legal's rule allows at most two`);
      else if (marks === 2) err(MM, `${at}/marks`, 'moments-marks', `moment "${m.id}" is at two of the seven marks: no room left for another`, 'warning');
    });
  }
  const allow = get('data/anim/lint_allow.json');
  if (isObj(allow)) {
    const LA = 'data/anim/lint_allow.json';
    if (poseSet.size && Array.isArray(allow.pairs)) allow.pairs.forEach((p, i) => { if (Array.isArray(p)) for (const j of [0, 1]) if (typeof p[j] === 'string' && !poseSet.has(p[j])) err(LA, `/pairs/${i}/${j}`, 'lint-allow-pose', `pose "${p[j]}" is not in poses.json`); });
    if (poseSet.size && Array.isArray(allow.overlay)) allow.overlay.forEach((pre, i) => { if (typeof pre === 'string' && ![...poseSet].some((p) => p.startsWith(pre))) err(LA, `/overlay/${i}`, 'lint-allow-pose', `overlay prefix "${pre}" matches no pose in poses.json`, 'warning'); });
  }
  const eff = get('data/anim/effectors.json');
  if (isObj(eff) && isObj(eff.poses) && poseSet.size) for (const p of Object.keys(eff.poses)) if (!p.startsWith('_') && !poseSet.has(p)) err('data/anim/effectors.json', `/poses/${esc(p)}`, 'effector-pose', `pose "${p}" is not in poses.json`);
  const sockets = get('data/anim/sockets.json');
  if (isObj(sockets)) {
    const SK = 'data/anim/sockets.json';
    const hasBone = (b) => boneSet.has(b) || boneSet.has(b + '_l') || boneSet.has(b + '_r');
    const needBone = (b, pointer) => { if (boneSet.size && typeof b === 'string' && !hasBone(b)) err(SK, pointer, 'sockets-bone', `bone "${b}" is not in profiles.json bone_lag (nor with an _l or _r suffix)`); };
    if (isObj(sockets.regions)) for (const [k, r] of Object.entries(sockets.regions)) if (!k.startsWith('_') && isObj(r)) needBone(r.bone, `/regions/${esc(k)}/bone`);
    if (isObj(sockets.limbs)) for (const [k, l] of Object.entries(sockets.limbs)) {
      if (k.startsWith('_') || !isObj(l)) continue;
      const at = `/limbs/${esc(k)}`;
      if (Array.isArray(l.chain)) l.chain.forEach((b, i) => needBone(b, `${at}/chain/${i}`));
      needBone(l.bone, `${at}/bone`); needBone(l.tip, `${at}/tip`);
      if (typeof l.lunge_max === 'number' && typeof l.step_max === 'number' && l.lunge_max > l.step_max) err(SK, `${at}/lunge_max`, 'sockets-reach', `lunge_max ${l.lunge_max} is above step_max ${l.step_max}; the hips carry the reach first, then the whole body`);
    }
    const ks = get('data/anim/keysets.json');
    if (isObj(ks) && isObj(ks.keysets)) {
      const regs = isObj(sockets.regions) ? Object.keys(sockets.regions).filter((k) => !k.startsWith('_')) : [];
      const lims = isObj(sockets.limbs) ? Object.keys(sockets.limbs).filter((k) => !k.startsWith('_')) : [];
      for (const [name, k] of Object.entries(ks.keysets)) {
        if (name.startsWith('_') || !isObj(k)) continue;
        if (typeof k.target === 'string' && regs.length && !regs.includes(k.target)) err('data/anim/keysets.json', `/keysets/${esc(name)}/target`, 'anim-target', `target "${k.target}" is not a region in sockets.json (${regs.join(', ')})`);
        if (typeof k.limb === 'string' && lims.length && !lims.includes(k.limb.replace(/_[lr]$/, ''))) err('data/anim/keysets.json', `/keysets/${esc(name)}/limb`, 'anim-limb', `limb "${k.limb}" is not a limb in sockets.json (${lims.join(', ')}, with a side suffix)`);
      }
    }
  }

  // ---- anim shapes: keys are ragdoll shape keys ----
  const shp = get('data/anim/shapes.json');
  const mot = get('data/anim/ragdoll_motion.json');
  if (isObj(shp) && isObj(shp.shapes) && isObj(mot) && isObj(mot.shapes)) {
    const have = Object.keys(mot.shapes).filter((k) => !k.startsWith('_'));
    for (const k of Object.keys(shp.shapes)) if (!k.startsWith('_') && !have.includes(k)) err('data/anim/shapes.json', `/shapes/${esc(k)}`, 'shapes-key', `shape "${k}" is not in ragdoll_motion.json shapes (${have.join(', ')})`);
    for (const k of have) if (!(k in shp.shapes)) err('data/anim/shapes.json', '/shapes', 'shapes-key', `ragdoll_motion.json has shape "${k}" but shapes.json has no idle and hit tuning for it`, 'warning');
  }

  // ---- anim waves (parked): key sets, poses and the manifest agree with each other and with sockets.json ----
  {
    const sockWave = get('data/anim/sockets.json');
    const regs = isObj(sockWave) && isObj(sockWave.regions) ? Object.keys(sockWave.regions).filter((k) => !k.startsWith('_')) : [];
    const lims = isObj(sockWave) && isObj(sockWave.limbs) ? Object.keys(sockWave.limbs).filter((k) => !k.startsWith('_')) : [];
    const waves = new Map();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.(poses|keysets|manifest)\.json$/)) {
      const m = /^data\/anim\/waves\/([^/.]+)\.(poses|keysets|manifest)\.json$/.exec(rel);
      if (!m) continue;
      if (!waves.has(m[1])) waves.set(m[1], {});
      waves.get(m[1])[m[2]] = rel;
    }
    for (const [wname, w] of waves) {
      const pd = w.poses ? get(w.poses) : undefined;
      const poseSet = new Set(isObj(pd) && isObj(pd.poses) ? Object.keys(pd.poses) : []);
      const kd = w.keysets ? get(w.keysets) : undefined;
      const sets = isObj(kd) && isObj(kd.keysets) ? kd.keysets : {};
      const side = (l) => l.replace(/_[lr]$/, '');
      if (isObj(kd) && isObj(kd.keysets)) for (const [name, k] of Object.entries(kd.keysets)) {
        if (name.startsWith('_') || !isObj(k)) continue;
        const at = `/keysets/${esc(name)}`;
        const roles = new Set();
        (Array.isArray(k.keys) ? k.keys : []).forEach((key, i) => {
          if (!isObj(key)) return;
          if (poseSet.size && typeof key.pose === 'string' && !poseSet.has(key.pose)) err(w.keysets, `${at}/keys/${i}/pose`, 'wave-pose', `pose "${key.pose}" is not in ${w.poses}`);
          if (roles.has(key.role)) err(w.keysets, `${at}/keys/${i}/role`, 'wave-pose', `role "${key.role}" appears twice in key set "${name}"`); else roles.add(key.role);
        });
        if (typeof k.target === 'string' && regs.length && !regs.includes(k.target)) err(w.keysets, `${at}/target`, 'anim-target', `target "${k.target}" is not a region in sockets.json (${regs.join(', ')})`);
        for (const lk of ['limb', 'limb2']) if (typeof k[lk] === 'string' && lims.length && !lims.includes(side(k[lk]))) err(w.keysets, `${at}/${lk}`, 'anim-limb', `${lk} "${k[lk]}" is not a limb in sockets.json (${lims.join(', ')}, with a side suffix)`);
      }
      const md = w.manifest ? get(w.manifest) : undefined;
      if (isObj(md) && Array.isArray(md.strikes)) {
        const seen = new Map();
        md.strikes.forEach((s, i) => {
          if (!isObj(s)) return;
          const at = `/strikes/${i}`;
          if (typeof s.id === 'string') { if (seen.has(s.id)) err(w.manifest, `${at}/id`, 'wave-manifest', `strike id "${s.id}" is already used at /strikes/${seen.get(s.id)}`); else seen.set(s.id, i); }
          if (md.wave !== undefined && md.wave !== wname) err(w.manifest, '/wave', 'wave-manifest', `wave "${md.wave}" does not match the file name "${wname}"`);
          if (w.keysets && isObj(kd)) {
            const k = sets[s.id];
            if (!isObj(k)) err(w.manifest, `${at}/id`, 'wave-keyset', `strike "${s.id}" is not a key set in ${w.keysets}`);
            else {
              for (const f2 of ['limb', 'target', 'weight']) if (s[f2] !== undefined && k[f2] !== undefined && s[f2] !== k[f2]) err(w.manifest, `${at}/${f2}`, 'wave-manifest', `${f2} "${s[f2]}" differs from the key set\'s "${k[f2]}"`);
              if ((s.limb2 || undefined) !== (k.limb2 || undefined)) err(w.manifest, `${at}/limb2`, 'wave-manifest', `limb2 "${s.limb2}" differs from the key set\'s "${k.limb2}"`);
            }
          }
          if (poseSet.size && Array.isArray(s.poses)) s.poses.forEach((p, j) => { if (typeof p === 'string' && !poseSet.has(p)) err(w.manifest, `${at}/poses/${j}`, 'wave-pose', `pose "${p}" is not in ${w.poses}`); });
          if (typeof s.offset === 'number' && typeof s.reach === 'number' && s.offset > s.reach) err(w.manifest, `${at}/offset`, 'wave-reach', `offset ${s.offset} is above reach ${s.reach}`);
        });
      }
    }
  }

  // ---- anim waves (parked): entries, their map and the wave's poses agree ----
  {
    const waves2 = new Map();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.(poses|entries|entrymap)\.json$/)) {
      const m = /^data\/anim\/waves\/([^/.]+)\.(poses|entries|entrymap)\.json$/.exec(rel);
      if (!m) continue;
      if (!waves2.has(m[1])) waves2.set(m[1], {});
      waves2.get(m[1])[m[2]] = rel;
    }
    for (const [wname, w] of waves2) {
      const pd = w.poses ? get(w.poses) : undefined;
      const poseSet = new Set(isObj(pd) && isObj(pd.poses) ? Object.keys(pd.poses) : []);
      const ed = w.entries ? get(w.entries) : undefined;
      const entries = isObj(ed) && isObj(ed.entries) ? ed.entries : {};
      if (w.entries && isObj(ed.entries)) for (const [name, e] of Object.entries(entries)) {
        if (name.startsWith('_') || !isObj(e)) continue;
        (Array.isArray(e.phases) ? e.phases : []).forEach((p, i) => { if (isObj(p) && poseSet.size && typeof p.pose === 'string' && !poseSet.has(p.pose)) err(w.entries, `/entries/${esc(name)}/phases/${i}/pose`, 'wave-pose', `pose "${p.pose}" is not in ${w.poses}`); });
      }
      const md = w.entrymap ? get(w.entrymap) : undefined;
      if (isObj(md) && Array.isArray(md.entries)) {
        const seen = new Map();
        if (md.wave !== undefined && md.wave !== wname) err(w.entrymap, '/wave', 'wave-entry', `wave "${md.wave}" does not match the file name "${wname}"`);
        md.entries.forEach((r, i) => {
          if (!isObj(r)) return;
          const at = `/entries/${i}`;
          if (typeof r.id === 'string') { if (seen.has(r.id)) err(w.entrymap, `${at}/id`, 'wave-entry', `entry id "${r.id}" is already used at /entries/${seen.get(r.id)}`); else seen.set(r.id, i); }
          if (Array.isArray(r.poses) && poseSet.size) r.poses.forEach((p, j) => { if (typeof p === 'string' && !poseSet.has(p)) err(w.entrymap, `${at}/poses/${j}`, 'wave-pose', `pose "${p}" is not in ${w.poses}`); });
          if (Array.isArray(r.poses) && Array.isArray(r.phases) && r.poses.length !== r.phases.length) err(w.entrymap, `${at}/phases`, 'wave-entry', `${r.phases.length} phase names for ${r.poses.length} poses`);
          if (!w.entries || !isObj(ed) || !isObj(ed.entries)) return;
          const e = entries[r.id];
          if (!isObj(e)) { err(w.entrymap, `${at}/id`, 'wave-entry', `entry "${r.id}" is not in ${w.entries}`); return; }
          for (const f2 of ['direction', 'ground', 'path']) if (r[f2] !== undefined && e[f2] !== undefined && r[f2] !== e[f2]) err(w.entrymap, `${at}/${f2}`, 'wave-entry', `${f2} "${r[f2]}" differs from the entry\'s "${e[f2]}"`);
          const ep = (Array.isArray(e.phases) ? e.phases : []).map((p) => (isObj(p) ? p.pose : undefined));
          if (Array.isArray(r.poses) && (r.poses.length !== ep.length || r.poses.some((p, j) => p !== ep[j]))) err(w.entrymap, `${at}/poses`, 'wave-entry', `poses differ from the entry\'s phases in ${w.entries}`);
          if (isObj(r.ticks) && r.ticks.travel === 'c' && Array.isArray(e.phases) && Array.isArray(r.phases)) for (const ph of ['start', 'arrive']) { const j = r.phases.indexOf(ph); const p = j >= 0 ? e.phases[j] : undefined; if (isObj(p) && typeof p.ticks === 'number' && typeof r.ticks[ph] === 'number' && p.ticks !== r.ticks[ph]) err(w.entrymap, `${at}/ticks/${ph}`, 'wave-entry', `${ph} is ${r.ticks[ph]} ticks here but ${p.ticks} in the entry\'s phase`); }
        });
        if (w.entries && isObj(ed) && isObj(ed.entries)) for (const name of Object.keys(entries)) if (!name.startsWith('_') && !name.includes('~') && !md.entries.some((r) => isObj(r) && r.id === name)) err(w.entries, `/entries/${esc(name)}`, 'wave-entry', `entry "${name}" has no row in ${w.entrymap}`, 'warning');
      }
    }
  }

  // ---- director ai: the level exists, the levels get harder, the old beamAnswer is the medium level's ----
  const dai = get('data/director/ai.json');
  if (isObj(dai)) {
    const AI = 'data/director/ai.json';
    const lv = isObj(dai.levels) ? dai.levels : {};
    if (typeof dai.level === 'string' && isObj(dai.levels) && !(dai.level in lv)) err(AI, '/level', 'ai-level', `level "${dai.level}" is not in levels (${Object.keys(lv).filter((k) => !k.startsWith('_')).join(', ')})`);
    const order = ['easy', 'medium', 'hard'];
    for (const key of ['beamAnswer', 'perfectBlockMul', 'punish', 'breakGuard', 'guardRepeat', 'launchIntent', 'heldHeavy', 'earnerUse', 'buriedFollowUp', 'barrageGuard', 'beamDodge', 'beamWade', 'beamLate', 'timedPress']) {
      for (let i = 1; i < order.length; i++) {
        const a = isObj(lv[order[i - 1]]) ? lv[order[i - 1]][key] : undefined; const b = isObj(lv[order[i]]) ? lv[order[i]][key] : undefined;
        if (typeof a === 'number' && typeof b === 'number' && b < a) err(AI, `/levels/${order[i]}/${key}`, 'ai-levels-order', `${order[i]} ${key} ${b} is below ${order[i - 1]} ${a}; a harder level should not play worse`, 'warning');
      }
    }
    for (const name of order) { const ar = isObj(lv[name]) ? lv[name].approachReact : undefined; if (Array.isArray(ar) && ar.every((x) => typeof x === 'number') && ar.reduce((s2, x) => s2 + x, 0) > 1 + 1e-9) err(AI, `/levels/${name}/approachReact`, 'ai-approach-react', `the three chances sum to ${ar.reduce((s2, x) => s2 + x, 0).toFixed(3)}, more than 1`); }
    if (isObj(dai.beamLook) && Object.entries(dai.beamLook).filter(([k]) => !k.startsWith('_')).every(([, v]) => typeof v === 'number') && Object.entries(dai.beamLook).filter(([k]) => !k.startsWith('_')).reduce((s2, [, v]) => s2 + v, 0) <= 0) err(AI, '/beamLook', 'ai-beam-look', 'the three weights of beamLook sum to 0, so a perfect block against a beam has no look to draw');
    if (isObj(dai.stance) && Array.isArray(dai.stance.repick) && dai.stance.repick.length === 2 && typeof dai.stance.repick[0] === 'number' && typeof dai.stance.repick[1] === 'number' && dai.stance.repick[0] > dai.stance.repick[1]) err(AI, '/stance/repick/0', 'stance-repick', `repick runs from ${dai.stance.repick[0]} down to ${dai.stance.repick[1]}`);
    for (const name of order) {
      const bw = isObj(lv[name]) ? lv[name].brawl : undefined;
      if (!isObj(bw)) continue;
      for (const k of ['string', 'guardTicks']) if (Array.isArray(bw[k]) && bw[k].length === 2 && typeof bw[k][0] === 'number' && typeof bw[k][1] === 'number' && bw[k][0] > bw[k][1]) err(AI, `/levels/${name}/brawl/${k}/0`, 'ai-brawl', `${k} runs from ${bw[k][0]} down to ${bw[k][1]}`);
    }
    const med = isObj(lv.medium) ? lv.medium.beamAnswer : undefined;
    if (typeof dai.beamAnswer === 'number' && typeof med === 'number' && dai.beamAnswer !== med) err(AI, '/beamAnswer', 'ai-level-beam', `beamAnswer ${dai.beamAnswer} differs from the medium level's ${med} (it is kept for readers of the old shape)`, 'warning');
  }

  // ---- director interrupts: orders and the windows against the wind-ups ----
  const itr = get('data/director/interrupts.json');
  if (isObj(itr)) {
    const IT = 'data/director/interrupts.json';
    const pb = isObj(itr.perfectBlock) ? itr.perfectBlock : {};
    const w = isObj(pb.windows) ? pb.windows : {};
    for (const cls of ['opener', 'blast']) if (isObj(w[cls]) && typeof w[cls].light === 'number' && typeof w[cls].heavy === 'number' && w[cls].light > w[cls].heavy) err(IT, `/perfectBlock/windows/${cls}/light`, 'interrupts-order', `${cls} light window ${w[cls].light} is longer than its heavy window ${w[cls].heavy}`);
    if (typeof pb.oneArmedOff === 'number') {
      const all = [['opener/light', isObj(w.opener) ? w.opener.light : undefined], ['opener/heavy', isObj(w.opener) ? w.opener.heavy : undefined], ['heavy', w.heavy], ['ender', w.ender], ['blast/light', isObj(w.blast) ? w.blast.light : undefined], ['blast/heavy', isObj(w.blast) ? w.blast.heavy : undefined], ['return', w.return], ['beam', w.beam]];
      for (const [name, v] of all) if (typeof v === 'number' && v > 0 && v <= pb.oneArmedOff) err(IT, `/perfectBlock/oneArmedOff`, 'interrupts-order', `oneArmedOff ${pb.oneArmedOff} leaves no window for ${name} (${v} ticks)`);
    }
    const bpl = itr.beamPlays;
    if (isObj(bpl)) {
      if (isObj(bpl.walk) && typeof bpl.walk.minTicks === 'number' && typeof bpl.walk.maxTicks === 'number' && bpl.walk.minTicks > bpl.walk.maxTicks) err(IT, '/beamPlays/walk/minTicks', 'beamplays-order', `walk minTicks ${bpl.walk.minTicks} is above maxTicks ${bpl.walk.maxTicks}`);
      if (isObj(bpl.split)) for (const k of ['widthMul', 'powerMul']) if (typeof bpl.split[k] === 'number' && bpl.split[k] > 1) err(IT, `/beamPlays/split/${k}`, 'beamplays-split', `the split beams' ${k} ${bpl.split[k]} is above 1; they are meant to be lesser than the beam`, 'warning');
    }
    const dcI = itr.dodgeCancel;
    if (isObj(dcI) && typeof dcI.freeGapTicks === 'number' && typeof dcI.cooldownTicks === 'number' && dcI.freeGapTicks > dcI.cooldownTicks) err(IT, '/dodgeCancel/freeGapTicks', 'interrupts-order', `freeGapTicks ${dcI.freeGapTicks} is longer than cooldownTicks ${dcI.cooldownTicks}, so the free cancel would cost more than a paid one`, 'warning');
    const bd = itr.bands;
    if (isObj(bd)) {
      if (typeof bd.closeBh === 'number' && typeof bd.midBh === 'number' && bd.closeBh >= bd.midBh) err(IT, '/bands/closeBh', 'bands-order', `closeBh ${bd.closeBh} is not below midBh ${bd.midBh}, so there would be no mid band`);
      if (isObj(bd.charge) && isObj(bd.charge.light) && isObj(bd.charge.heavy) && typeof bd.charge.light.holdTicks === 'number' && typeof bd.charge.heavy.holdTicks === 'number' && bd.charge.light.holdTicks >= bd.charge.heavy.holdTicks) err(IT, '/bands/charge/light/holdTicks', 'bands-order', `the light charge's holdTicks ${bd.charge.light.holdTicks} is not below the heavy's ${bd.charge.heavy.holdTicks}`);
      if (typeof bd.engageBh === 'number' && typeof bd.closeBh === 'number' && bd.engageBh > bd.closeBh) err(IT, '/bands/engageBh', 'bands-order', `engageBh ${bd.engageBh} is above closeBh ${bd.closeBh}, so an approach would end outside the close band`);
      for (const [path, o] of [['lunge', bd.lunge], ['far/light', isObj(bd.far) ? bd.far.light : undefined], ['far/heavy', isObj(bd.far) ? bd.far.heavy : undefined], ['charge/light', isObj(bd.charge) ? bd.charge.light : undefined], ['charge/heavy', isObj(bd.charge) ? bd.charge.heavy : undefined], ['meet', bd.meet]]) if (isObj(o) && typeof o.minTicks === 'number' && typeof o.maxTicks === 'number' && o.minTicks > o.maxTicks) err(IT, `/bands/${path}/minTicks`, 'bands-order', `minTicks ${o.minTicks} is above maxTicks ${o.maxTicks}`);
    }
    const bl2 = itr.blast;
    if (isObj(bl2)) {
      const shotsI = get('data/fight/shots.json');
      const kindsI = isObj(shotsI) && isObj(shotsI.kinds) ? shotsI.kinds : undefined;
      for (const w of ['light', 'heavy']) if (isObj(bl2[w]) && typeof bl2[w].kind === 'string' && kindsI && !(bl2[w].kind in kindsI)) err(IT, `/blast/${w}/kind`, 'blast-shot-kind', `${w} blast kind "${bl2[w].kind}" is not a kind of data/fight/shots.json (${Object.keys(kindsI).filter((k) => !k.startsWith('_')).join(', ')})`);
      if (isObj(bl2.heavy) && typeof bl2.heavy.holdMaxTicks === 'number' && typeof bl2.heavy.chargeTicks === 'number' && bl2.heavy.holdMaxTicks < bl2.heavy.chargeTicks) err(IT, '/blast/heavy/holdMaxTicks', 'interrupts-order', `holdMaxTicks ${bl2.heavy.holdMaxTicks} is below chargeTicks ${bl2.heavy.chargeTicks}, so the charge could never finish`);
      if (kindsI && isObj(bl2.light) && isObj(bl2.heavy) && isObj(kindsI[bl2.light.kind]) && isObj(kindsI[bl2.heavy.kind]) && typeof kindsI[bl2.light.kind].power === 'number' && typeof kindsI[bl2.heavy.kind].power === 'number' && kindsI[bl2.heavy.kind].power < kindsI[bl2.light.kind].power) err(IT, '/blast/heavy/kind', 'blast-shot-kind', `the heavy blast "${bl2.heavy.kind}" trades with less power (${kindsI[bl2.heavy.kind].power}) than the light "${bl2.light.kind}" (${kindsI[bl2.light.kind].power})`, 'warning');
    }
    if (isObj(bl2) && isObj(bl2.mine) && typeof bl2.mine.kind === 'string') {
      const shotsM = get('data/fight/shots.json');
      const kindsM = isObj(shotsM) && isObj(shotsM.kinds) ? shotsM.kinds : undefined;
      if (kindsM && !isObj(kindsM[bl2.mine.kind])) err(IT, '/blast/mine/kind', 'blast-mine-kind', `mine kind "${bl2.mine.kind}" is not a kind of data/fight/shots.json (${Object.keys(kindsM).filter((k) => !k.startsWith('_')).join(', ')})`);
      else if (kindsM && !isObj(kindsM[bl2.mine.kind].mine)) err(IT, '/blast/mine/kind', 'blast-mine-kind', `mine kind "${bl2.mine.kind}" has no mine block in data/fight/shots.json, so it is not a mine`);
    }
    if (isObj(bl2) && isObj(bl2.spray)) {
      if (typeof bl2.spray.slopeMin === 'number' && typeof bl2.spray.slopeMax === 'number' && bl2.spray.slopeMin > bl2.spray.slopeMax) err(IT, '/blast/spray/slopeMin', 'blast-spray', `slopeMin ${bl2.spray.slopeMin} is above slopeMax ${bl2.spray.slopeMax}`);
      if (typeof bl2.spray.missShare === 'number' && bl2.spray.missShare > 1) err(IT, '/blast/spray/missShare', 'blast-spray', `missShare ${bl2.spray.missShare} is above 1; it is a share of the sprayed bolts`, 'warning');
    }
    if (isObj(itr.pace) && isObj(itr.pace.cooldown) && typeof itr.pace.cooldown.min === 'number' && typeof itr.pace.cooldown.max === 'number' && itr.pace.cooldown.min > itr.pace.cooldown.max) err(IT, '/pace/cooldown/min', 'pace-order', `cooldown min ${itr.pace.cooldown.min} is above max ${itr.pace.cooldown.max}`);
    const zp = itr.zip;
    if (isObj(zp)) {
      if (isObj(zp.band) && typeof zp.band.minBh === 'number' && typeof zp.band.maxBh === 'number' && zp.band.minBh >= zp.band.maxBh) err(IT, '/zip/band/minBh', 'zip-order', `band minBh ${zp.band.minBh} is not below maxBh ${zp.band.maxBh}`);
      for (const w of ['strike', 'heavy']) if (isObj(zp[w]) && Array.isArray(zp[w].inTicks) && zp[w].inTicks.length === 2 && typeof zp[w].inTicks[0] === 'number' && typeof zp[w].inTicks[1] === 'number' && zp[w].inTicks[0] > zp[w].inTicks[1]) err(IT, `/zip/${w}/inTicks`, 'zip-order', `${w} inTicks [${zp[w].inTicks[0]}, ${zp[w].inTicks[1]}] runs high to low`);
      if (isObj(zp.exit) && isObj(zp.band) && typeof zp.exit.capBh === 'number' && typeof zp.band.maxBh === 'number' && zp.exit.capBh > zp.band.maxBh) err(IT, '/zip/exit/capBh', 'zip-order', `exit capBh ${zp.exit.capBh} is above band maxBh ${zp.band.maxBh}`);
      if (typeof zp.towardDeg === 'number' && typeof zp.awayDeg === 'number' && zp.towardDeg + zp.awayDeg > 180) err(IT, '/zip/awayDeg', 'zip-order', `towardDeg ${zp.towardDeg} + awayDeg ${zp.awayDeg} is above 180`);
      if (isObj(zp.floor) && typeof zp.floor.minTicks === 'number' && zp.floor.minTicks < 4) err(IT, '/zip/floor/minTicks', 'zip-floor', `floor minTicks ${zp.floor.minTicks} is below 4: Legal's RL-076 requires a zip's way in and way out each to last at least 4 ticks (a shorter one is a blink step)`);
    }
    const brl = itr.brawl;
    if (isObj(brl)) {
      if (isObj(brl.flurry)) {
        if (typeof brl.flurry.minGap === 'number' && typeof brl.flurry.maxGap === 'number' && brl.flurry.minGap > brl.flurry.maxGap) err(IT, '/brawl/flurry/minGap', 'brawl-order', `flurry minGap ${brl.flurry.minGap} is above maxGap ${brl.flurry.maxGap}`);
        if (Array.isArray(brl.flurry.mul)) for (let i = 1; i < brl.flurry.mul.length; i++) { const p = brl.flurry.mul[i - 1]; const q = brl.flurry.mul[i]; if (Array.isArray(p) && Array.isArray(q) && typeof p[0] === 'number' && typeof q[0] === 'number' && q[0] <= p[0]) err(IT, `/brawl/flurry/mul/${i}/0`, 'brawl-order', `the mul table's gap ${q[0]} does not rise above the one before (${p[0]})`); }
      }
      if (isObj(brl.flurry) && typeof brl.flurry.runLapseTicks === 'number' && typeof brl.flurry.tradeMaxTicks === 'number' && brl.flurry.runLapseTicks >= brl.flurry.tradeMaxTicks) err(IT, '/brawl/flurry/runLapseTicks', 'brawl-order', `runLapseTicks ${brl.flurry.runLapseTicks} is not below tradeMaxTicks ${brl.flurry.tradeMaxTicks}, so a run could outlast the trade it belongs to`);
      const hv = isObj(brl.heavy) ? brl.heavy : {};
      const chg = isObj(hv.charge) ? hv.charge : {};
      if (typeof chg.fromTicks === 'number' && typeof chg.fullTicks === 'number' && chg.fromTicks >= chg.fullTicks) err(IT, '/brawl/heavy/charge/fromTicks', 'brawl-order', `charge fromTicks ${chg.fromTicks} must be below fullTicks ${chg.fullTicks}`);
      if (typeof chg.fullTicks === 'number' && typeof chg.maxTicks === 'number' && chg.fullTicks >= chg.maxTicks) err(IT, '/brawl/heavy/charge/fullTicks', 'brawl-order', `charge fullTicks ${chg.fullTicks} must be below maxTicks ${chg.maxTicks}`);
      if (isObj(brl.medium) && typeof brl.medium.windupTicks === 'number' && typeof hv.windupTicks === 'number' && brl.medium.windupTicks >= hv.windupTicks) err(IT, '/brawl/medium/windupTicks', 'brawl-order', `medium windupTicks ${brl.medium.windupTicks} must be below heavy windupTicks ${hv.windupTicks}`);
      if (isObj(brl.give) && typeof brl.give.closeMaxBh === 'number' && typeof brl.give.leashBh === 'number' && brl.give.closeMaxBh > brl.give.leashBh) err(IT, '/brawl/give/closeMaxBh', 'brawl-order', `give closeMaxBh ${brl.give.closeMaxBh} must be at most leashBh ${brl.give.leashBh}`);
      if (isObj(brl.burst) && Array.isArray(brl.burst.lands)) for (let li = 1; li < brl.burst.lands.length; li++) if (typeof brl.burst.lands[li] === 'number' && typeof brl.burst.lands[li - 1] === 'number' && brl.burst.lands[li] < brl.burst.lands[li - 1]) err(IT, `/brawl/burst/lands/${li}`, 'brawl-order', `burst lands ${brl.burst.lands[li]} falls below the one before (${brl.burst.lands[li - 1]})`);
    }
    const bu = itr.buried;
    const embedC = get('data/biomes/contact.json');
    if (isObj(bu) && isObj(embedC) && isObj(embedC.embed) && typeof embedC.embed.ticks === 'number') for (const k of ['guardFromTick', 'burstFromTick']) if (typeof bu[k] === 'number' && bu[k] > embedC.embed.ticks) err(IT, `/buried/${k}`, 'buried-order', `${k} ${bu[k]} is after the burial ends (embed.ticks ${embedC.embed.ticks} in data/biomes/contact.json), so it could never happen`);
    if (isObj(bu) && typeof bu.landByTick === 'number') for (const k of ['guardFromTick', 'burstFromTick']) if (typeof bu[k] === 'number' && bu[k] > bu.landByTick) err(IT, `/buried/${k}`, 'buried-order', `${k} ${bu[k]} is after landByTick ${bu.landByTick}`);
    const rv = itr.reversal;
    if (isObj(rv) && typeof rv.kiPatient === 'number' && typeof rv.ki === 'number' && rv.kiPatient > rv.ki) err(IT, '/reversal/kiPatient', 'interrupts-order', `kiPatient ${rv.kiPatient} is above ki ${rv.ki}; patience should be cheaper`);
    const st = itr.stale;
    if (isObj(st)) { if (typeof st.windupMax === 'number' && typeof st.windupPerRepeat === 'number' && st.windupMax < st.windupPerRepeat) err(IT, '/stale/windupMax', 'interrupts-order', `windupMax ${st.windupMax} is below one repeat's ${st.windupPerRepeat}`); if (typeof st.windowMax === 'number' && typeof st.windowPerRepeat === 'number' && st.windowMax < st.windowPerRepeat) err(IT, '/stale/windowMax', 'interrupts-order', `windowMax ${st.windowMax} is below one repeat's ${st.windowPerRepeat}`); }
    const tpl7 = get('data/combat/templates.json');
    const tmp = isObj(tpl7) && isObj(tpl7.profiles) && isObj(tpl7.profiles.dynamic) && isObj(tpl7.profiles.dynamic.tempo) ? tpl7.profiles.dynamic.tempo : undefined;
    if (tmp) {
      const pairs = [['/perfectBlock/windows/opener/light', isObj(w.opener) ? w.opener.light : undefined, 'windup'], ['/perfectBlock/windows/opener/heavy', isObj(w.opener) ? w.opener.heavy : undefined, 'heavyWindup'], ['/perfectBlock/windows/heavy', w.heavy, 'heavyWindup'], ['/perfectBlock/windows/ender', w.ender, 'enderWindup']];
      for (const [pointer, v, k] of pairs) if (typeof v === 'number' && typeof tmp[k] === 'number' && v > tmp[k]) err(IT, pointer, 'interrupts-window', `window ${v} ticks is longer than the ${k} ${tmp[k]} ticks it is the end of`, 'warning');
    }
  }

  // ---- biomes contact: orders and references ----
  const gc = get('data/biomes/contact.json');
  if (isObj(gc)) {
    const GC = 'data/biomes/contact.json';
    const b = isObj(gc.bands) ? gc.bands : {};
    if (typeof b.nothingBelow === 'number' && typeof b.tumbleBelow === 'number' && b.nothingBelow >= b.tumbleBelow) err(GC, '/bands/nothingBelow', 'contact-order', `nothingBelow ${b.nothingBelow} is not below tumbleBelow ${b.tumbleBelow}`);
    if (typeof b.skidSin2 === 'number' && typeof b.slamSin2 === 'number' && b.skidSin2 >= b.slamSin2) err(GC, '/bands/skidSin2', 'contact-order', `skidSin2 ${b.skidSin2} is not below slamSin2 ${b.slamSin2}`);
    if (typeof b.nothingBelow === 'number' && typeof b.tumbleBelow === 'number' && typeof b.skidToTumble === 'number' && (b.skidToTumble < b.nothingBelow || b.skidToTumble > b.tumbleBelow)) err(GC, '/bands/skidToTumble', 'contact-order', `skidToTumble ${b.skidToTumble} is outside nothingBelow ${b.nothingBelow} to tumbleBelow ${b.tumbleBelow}`, 'warning');
    const ar = isObj(gc.area) ? gc.area : {};
    if (typeof ar.slam === 'number' && typeof ar.touch === 'number' && ar.touch > ar.slam) err(GC, '/area/touch', 'contact-area', `touch ${ar.touch} is above slam ${ar.slam}; a slam should pay at least what a touch does`, 'warning');
    const vk = isObj(gc.bounce) ? gc.bounce.vertKeep : undefined;
    if (Array.isArray(vk)) for (let i = 1; i < vk.length; i++) if (typeof vk[i] === 'number' && typeof vk[i - 1] === 'number' && vk[i] > vk[i - 1]) err(GC, `/bounce/vertKeep/${i}`, 'contact-order', `bounce ${i + 1} keeps ${vk[i]}, more than bounce ${i} (${vk[i - 1]}); a body loses energy on each bounce`);
    const rising = (a, pointer, what) => { if (Array.isArray(a)) for (let i = 1; i < a.length; i++) if (typeof a[i] === 'number' && typeof a[i - 1] === 'number' && a[i] < a[i - 1]) err(GC, `${pointer}/${i}`, 'contact-order', `${what} falls from ${a[i - 1]} to ${a[i]} at tier ${i + 1}; it must not fall with the tier`, 'warning'); };
    rising(isObj(gc.bounce) ? gc.bounce.perTier : undefined, '/bounce/perTier', 'bounces per tier');
    rising(isObj(gc.spin) ? gc.spin.capTurns : undefined, '/spin/capTurns', 'spin cap');
    const surfaces = isObj(gc.surfaces) ? Object.keys(gc.surfaces).filter((k) => !k.startsWith('_')) : [];
    const bs = isObj(gc.biomeSurface) ? gc.biomeSurface : {};
    for (const [biome, s] of Object.entries(bs)) if (!biome.startsWith('_') && surfaces.length && typeof s === 'string' && !surfaces.includes(s)) err(GC, `/biomeSurface/${esc(biome)}`, 'contact-surface', `biome "${biome}" uses surface "${s}", which is not in surfaces (${surfaces.join(', ')})`);
    if (isObj(gc.paving) && Array.isArray(gc.paving.biomes)) gc.paving.biomes.forEach((bn, i) => { if (typeof bn === 'string' && !(bn in bs)) err(GC, `/paving/biomes/${i}`, 'contact-surface', `paving biome "${bn}" has no entry in biomeSurface`); });
  }

  // ---- anim waves (parked): the go-live lists name key sets of the wave ----
  for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.live\.json$/)) {
    const lv = get(rel);
    const wn = /^data\/anim\/waves\/([^/.]+)\.live\.json$/.exec(rel);
    if (!isObj(lv) || !wn) continue;
    const kdoc = get(`data/anim/waves/${wn[1]}.keysets.json`);
    const sets = isObj(kdoc) && isObj(kdoc.keysets) ? kdoc.keysets : undefined;
    const mot2 = get('data/anim/ragdoll_motion.json');
    if (Array.isArray(lv.shapes) && isObj(mot2) && isObj(mot2.shapes)) lv.shapes.forEach((s, i) => { if (typeof s === 'string' && !(s in mot2.shapes)) err(rel, `/shapes/${i}`, 'wave-live-shape', `shape "${s}" is not in ragdoll_motion.json shapes (${Object.keys(mot2.shapes).filter((k) => !k.startsWith('_')).join(', ')})`); });
    if (!sets) continue;
    const fits = (name, weight) => { const k = sets[name]; return isObj(k) && (k.weight === weight || k.weight === 'any'); };
    const gatedNames = new Set((Array.isArray(lv.gated) ? lv.gated : []).filter(isObj).map((g) => g.keyset));
    if (isObj(lv.picks)) for (const weight of ['light', 'heavy']) (Array.isArray(lv.picks[weight]) ? lv.picks[weight] : []).forEach((name, i) => {
      if (typeof name !== 'string') return;
      const at = `/picks/${weight}/${i}`;
      if (!(name in sets)) err(rel, at, 'wave-live-keyset', `key set "${name}" is not in data/anim/waves/${wn[1]}.keysets.json`);
      else if (!fits(name, weight)) err(rel, at, 'wave-live-weight', `key set "${name}" is ${sets[name].weight}, but it is in the ${weight} list`);
      if (gatedNames.has(name)) err(rel, at, 'wave-live-weight', `key set "${name}" is both picked and gated; a gated key set joins only while its gate is open`, 'warning');
    });
    (Array.isArray(lv.gated) ? lv.gated : []).forEach((g, i) => {
      if (!isObj(g)) return;
      if (typeof g.keyset === 'string' && !(g.keyset in sets)) err(rel, `/gated/${i}/keyset`, 'wave-live-keyset', `key set "${g.keyset}" is not in data/anim/waves/${wn[1]}.keysets.json`);
      else if (typeof g.keyset === 'string' && typeof g.weight === 'string' && !fits(g.keyset, g.weight)) err(rel, `/gated/${i}/weight`, 'wave-live-weight', `key set "${g.keyset}" is ${sets[g.keyset].weight}, but it is gated into the ${g.weight} list`);
    });
  }

  // ---- anim waves (parked): sequences, cues and their map agree ----
  {
    const waves3 = new Map();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.(poses|sequences|cues|seqmap)\.json$/)) {
      const m = /^data\/anim\/waves\/([^/.]+)\.(poses|sequences|cues|seqmap)\.json$/.exec(rel);
      if (!m) continue;
      if (!waves3.has(m[1])) waves3.set(m[1], {});
      waves3.get(m[1])[m[2]] = rel;
    }
    for (const [wname, w] of waves3) {
      const pd = w.poses ? get(w.poses) : undefined;
      const poseSet = new Set(isObj(pd) && isObj(pd.poses) ? Object.keys(pd.poses) : []);
      const sd = w.sequences ? get(w.sequences) : undefined;
      const seqs = isObj(sd) && isObj(sd.sequences) ? sd.sequences : undefined;
      if (seqs) for (const [name, s] of Object.entries(seqs)) {
        if (name.startsWith('_') || !isObj(s)) continue;
        const at = `/sequences/${esc(name)}`;
        const phases = Array.isArray(s.phases) ? s.phases : [];
        phases.forEach((p, i) => { if (isObj(p) && poseSet.size && typeof p.pose === 'string' && !poseSet.has(p.pose)) err(w.sequences, `${at}/phases/${i}/pose`, 'wave-pose', `pose "${p.pose}" is not in ${w.poses}`); });
        const fixed = phases.reduce((a, p) => a + (isObj(p) && typeof p.ticks === 'number' ? p.ticks : 0), 0);
        if (typeof s.dur === 'number' && fixed > s.dur) err(w.sequences, `${at}/dur`, 'wave-seq-dur', `the phases' fixed ticks add up to ${fixed}, more than dur ${s.dur}`);
      }
      const cd = w.cues ? get(w.cues) : undefined;
      if (seqs && isObj(cd) && isObj(cd.cues)) for (const [kind, c] of Object.entries(cd.cues)) {
        if (kind.startsWith('_') || !isObj(c)) continue;
        for (const [slot, id] of Object.entries(c)) if (!slot.startsWith('_') && typeof id === 'string' && !(id in seqs)) err(w.cues, `/cues/${esc(kind)}/${esc(slot)}`, 'wave-cue-seq', `sequence "${id}" is not in ${w.sequences}`);
      }
      const md = w.seqmap ? get(w.seqmap) : undefined;
      if (isObj(md)) {
        if (md.wave !== undefined && md.wave !== wname) err(w.seqmap, '/wave', 'wave-seq-map', `wave "${md.wave}" does not match the file name "${wname}"`);
        if (isObj(cd) && isObj(md.cues) && JSON.stringify(md.cues) !== JSON.stringify(cd.cues)) err(w.seqmap, '/cues', 'wave-seq-map', `the cues differ from ${w.cues}`);
        const seen = new Map();
        (Array.isArray(md.sequences) ? md.sequences : []).forEach((r, i) => {
          if (!isObj(r)) return;
          const at = `/sequences/${i}`;
          if (typeof r.id === 'string') { if (seen.has(r.id)) err(w.seqmap, `${at}/id`, 'wave-seq-map', `sequence id "${r.id}" is already used at /sequences/${seen.get(r.id)}`); else seen.set(r.id, i); }
          if (Array.isArray(r.poses) && poseSet.size) r.poses.forEach((p, j) => { if (typeof p === 'string' && !poseSet.has(p)) err(w.seqmap, `${at}/poses/${j}`, 'wave-pose', `pose "${p}" is not in ${w.poses}`); });
          if (Array.isArray(r.poses) && Array.isArray(r.phases) && (r.poses.length !== r.phases.length || r.poses.some((p, j) => typeof p === 'string' && p.split('.').pop() !== r.phases[j]))) err(w.seqmap, `${at}/phases`, 'wave-seq-map', 'the phase names do not match the last part of each pose id');
          if (!seqs) return;
          const s = seqs[r.id];
          if (!isObj(s)) { err(w.seqmap, `${at}/id`, 'wave-seq-map', `sequence "${r.id}" is not in ${w.sequences}`); return; }
          if (typeof r.dur === 'number' && typeof s.dur === 'number' && r.dur !== s.dur) err(w.seqmap, `${at}/dur`, 'wave-seq-map', `dur ${r.dur} differs from the sequence's ${s.dur}`);
          const sp = (Array.isArray(s.phases) ? s.phases : []).map((p) => (isObj(p) ? p.pose : undefined));
          if (Array.isArray(r.poses) && (r.poses.length !== sp.length || r.poses.some((p, j) => p !== sp[j]))) err(w.seqmap, `${at}/poses`, 'wave-seq-map', `poses differ from the sequence's phases in ${w.sequences}`);
        });
        if (seqs) for (const name of Object.keys(seqs)) if (!name.startsWith('_') && !name.includes('~') && !(Array.isArray(md.sequences) && md.sequences.some((r) => isObj(r) && r.id === name))) err(w.sequences, `/sequences/${esc(name)}`, 'wave-seq-map', `sequence "${name}" has no row in ${w.seqmap}`, 'warning');
      }
    }
  }

  // ---- anim ground: a multiplier for every surface World knows, and the order of them ----
  const gnd = get('data/anim/ground.json');
  const gct = get('data/biomes/contact.json');
  if (isObj(gnd) && isObj(gnd.surface)) {
    const GD = 'data/anim/ground.json';
    if (isObj(gct) && isObj(gct.surfaces)) {
      const known = Object.keys(gct.surfaces).filter((k) => !k.startsWith('_'));
      for (const k of known) if (!(k in gnd.surface)) err(GD, '/surface', 'ground-surface', `surface "${k}" of data/biomes/contact.json has no multiplier`);
      for (const k of Object.keys(gnd.surface)) if (!k.startsWith('_') && k !== 'water' && !known.includes(k)) err(GD, `/surface/${esc(k)}`, 'ground-surface', `surface "${k}" is not one of contact.json surfaces (${known.join(', ')}) nor water`);
    }
    const hd = gnd.hold;
    if (isObj(hd) && typeof hd.slow_speed === 'number' && typeof hd.fast_speed === 'number' && hd.slow_speed >= hd.fast_speed) err('data/anim/ground.json', '/hold/slow_speed', 'ground-hold', `slow_speed ${hd.slow_speed} is not below fast_speed ${hd.fast_speed}`);
    if (isObj(hd) && typeof hd.slow_k === 'number' && typeof hd.fast_k === 'number' && hd.slow_k < hd.fast_k) err('data/anim/ground.json', '/hold/slow_k', 'ground-hold', `slow_k ${hd.slow_k} is below fast_k ${hd.fast_k}; the brace should be firmer at low speed`, 'warning');
    const s = gnd.surface;
    if (typeof s.soil === 'number') {
      for (const k of ['paving', 'rock']) if (typeof s[k] === 'number' && s[k] < s.soil) err(GD, `/surface/${k}`, 'ground-order', `${k} ${s[k]} is below soil ${s.soil}; hard ground should be livelier than soil`, 'warning');
      for (const k of ['sand', 'rubble']) if (typeof s[k] === 'number' && s[k] > s.soil) err(GD, `/surface/${k}`, 'ground-order', `${k} ${s[k]} is above soil ${s.soil}; soft ground should be deader than soil`, 'warning');
    }
  }

  // ---- anim intro: beats name shapes and sequences that exist ----
  const intro = get('data/anim/intro.json');
  if (isObj(intro) && isObj(intro.beats)) {
    const IN = 'data/anim/intro.json';
    const motI = get('data/anim/ragdoll_motion.json');
    const seqI = get('data/anim/waves/intro1.sequences.json');
    const shapesI = isObj(motI) && isObj(motI.shapes) ? Object.keys(motI.shapes).filter((k) => !k.startsWith('_')) : [];
    const seqsI = isObj(seqI) && isObj(seqI.sequences) ? seqI.sequences : undefined;
    for (const [k, b] of Object.entries(intro.beats)) {
      if (k.startsWith('_') || !isObj(b)) continue;
      if (shapesI.length && !shapesI.includes(k)) err(IN, `/beats/${esc(k)}`, 'intro-shape', `beat shape "${k}" is not in ragdoll_motion.json shapes (${shapesI.join(', ')})`);
      if (seqsI && typeof b.seq === 'string' && !(b.seq in seqsI)) err(IN, `/beats/${esc(k)}/seq`, 'intro-seq', `sequence "${b.seq}" is not in data/anim/waves/intro1.sequences.json`);
    }
  }

  // ---- fight intro: the templates' slots name parts, entrances have one fall and one land, one template is classic ----
  const fint = get('data/fight/intro.json');
  if (isObj(fint) && Array.isArray(fint.templates)) {
    const IT2 = 'data/fight/intro.json';
    const parts = isObj(fint.parts) ? fint.parts : {};
    for (const [pid, p] of Object.entries(parts)) {
      if (pid.startsWith('_') || !isObj(p) || p.type !== 'entrance' || !Array.isArray(p.beats)) continue;
      const falls = p.beats.filter((b) => isObj(b) && b.kind === 'fall').length;
      const lands = p.beats.filter((b) => isObj(b) && b.kind === 'land').length;
      if (falls !== 1 || lands !== 1) err(IT2, `/parts/${esc(pid)}/beats`, 'intro-part', `entrance "${pid}" has ${falls} fall and ${lands} land beats; it needs exactly one of each`);
    }
    const ids = new Map();
    let classics = 0;
    let minClock = Infinity;
    fint.templates.forEach((tp, i) => {
      if (!isObj(tp)) return;
      const at = `/templates/${i}`;
      if (typeof tp.id === 'string') { if (ids.has(tp.id)) err(IT2, `${at}/id`, 'intro-id', `template id "${tp.id}" is already used at /templates/${ids.get(tp.id)}`); else ids.set(tp.id, i); }
      if (tp.classic === true) classics++;
      if (typeof tp.clock === 'number') minClock = Math.min(minClock, tp.clock);
      if (isObj(tp.gap) && typeof tp.gap.min === 'number' && typeof tp.gap.max === 'number' && typeof tp.gap.default === 'number') {
        if (tp.gap.min > tp.gap.default) err(IT2, `${at}/gap/min`, 'intro-order', `gap min ${tp.gap.min} is above the default ${tp.gap.default}`);
        if (tp.gap.default > tp.gap.max) err(IT2, `${at}/gap/default`, 'intro-order', `gap default ${tp.gap.default} is above max ${tp.gap.max}`);
      }
      if (Array.isArray(tp.slots)) tp.slots.forEach((s, j) => { if (isObj(s) && Array.isArray(s.pool)) s.pool.forEach((pid, k) => { if (typeof pid === 'string' && !(pid in parts)) err(IT2, `${at}/slots/${j}/pool/${k}`, 'intro-pool', `slot "${s.slot}" names part "${pid}", which is not in parts (${Object.keys(parts).filter((x) => !x.startsWith('_')).join(', ')})`); }); });
    });
    if (classics !== 1) err(IT2, '/templates', 'intro-classic', `${classics} templates are classic; exactly one must be (the one a plain "intro": true plays)`);
    if (typeof fint.skipFrom === 'number' && minClock !== Infinity && fint.skipFrom >= minClock) err(IT2, '/skipFrom', 'intro-order', `skipFrom ${fint.skipFrom} is not before the shortest clock (${minClock})`);
  }
  // ---- fight intro: the default facts name a look part and templates that exist ----
  if (isObj(fint) && isObj(fint.defaultFacts)) {
    const IT3 = 'data/fight/intro.json';
    const df = fint.defaultFacts;
    const partsD = isObj(fint.parts) ? fint.parts : {};
    if (typeof df.look === 'string' && (!isObj(partsD[df.look]) || partsD[df.look].type !== 'look')) err(IT3, '/defaultFacts/look', 'intro-default', `look "${df.look}" is not a part of type look`);
    const tids = new Set(Array.isArray(fint.templates) ? fint.templates.filter(isObj).map((tp) => tp.id) : []);
    if (isObj(df.weights) && tids.size) for (const k of Object.keys(df.weights)) if (!k.startsWith('_') && !tids.has(k)) err(IT3, `/defaultFacts/weights/${esc(k)}`, 'intro-default', `weight for "${k}", which is not a template id`);
  }

  // ---- anim last stand: ready keys are shapes, sequences exist ----
  const lsd = get('data/anim/laststand.json');
  if (isObj(lsd) && isObj(lsd.ready)) {
    const LS = 'data/anim/laststand.json';
    const motL = get('data/anim/ragdoll_motion.json');
    const seqL = get('data/anim/waves/laststand1.sequences.json');
    const shapesL = isObj(motL) && isObj(motL.shapes) ? Object.keys(motL.shapes).filter((k) => !k.startsWith('_')) : [];
    const seqsL = isObj(seqL) && isObj(seqL.sequences) ? seqL.sequences : undefined;
    for (const [k, id] of Object.entries(lsd.ready)) {
      if (k.startsWith('_')) continue;
      if (k !== 'default' && shapesL.length && !shapesL.includes(k)) err(LS, `/ready/${esc(k)}`, 'laststand-shape', `ready key "${k}" is not default nor a shape in ragdoll_motion.json shapes (${shapesL.join(', ')})`);
      if (seqsL && typeof id === 'string' && !(id in seqsL)) err(LS, `/ready/${esc(k)}`, 'laststand-seq', `sequence "${id}" is not in data/anim/waves/laststand1.sequences.json`);
    }
    if (seqsL && !('ls.slump' in seqsL)) err(LS, '/ready', 'laststand-seq', 'the expired end plays ls.slump, which is not in data/anim/waves/laststand1.sequences.json');
  }

  // ---- anim joints: bones exist and are in one joint, the orders, the shape scales ----
  const jts = get('data/anim/joints.json');
  if (isObj(jts)) {
    const JT = 'data/anim/joints.json';
    const prJ = get('data/anim/profiles.json');
    const boneJ = new Set(isObj(prJ) && isObj(prJ.bone_lag) ? Object.keys(prJ.bone_lag) : []);
    const seenB = new Map();
    for (const [group, defs] of [['hinges', jts.hinges], ['balls', jts.balls]]) {
      if (!isObj(defs)) continue;
      for (const [name, d] of Object.entries(defs)) {
        if (name.startsWith('_') || !isObj(d)) continue;
        const at = `/${group}/${esc(name)}`;
        (Array.isArray(d.bones) ? d.bones : []).forEach((b, i) => {
          if (typeof b !== 'string') return;
          if (boneJ.size && !boneJ.has(b)) err(JT, `${at}/bones/${i}`, 'joints-bone', `bone "${b}" is not in profiles.json bone_lag`);
          if (seenB.has(b)) err(JT, `${at}/bones/${i}`, 'joints-bone', `bone "${b}" is already a joint at ${seenB.get(b)}`); else seenB.set(b, at);
        });
        if (group === 'hinges' && typeof d.min_deg === 'number' && typeof d.max_deg === 'number') {
          if (d.min_deg >= d.max_deg) err(JT, `${at}/min_deg`, 'joints-order', `min_deg ${d.min_deg} is not below max_deg ${d.max_deg}`);
          if (typeof jts.give_deg === 'number' && Math.abs(d.min_deg + jts.give_deg) > 1e-9) err(JT, `${at}/min_deg`, 'joints-order', `min_deg ${d.min_deg} is not -give_deg (${-jts.give_deg}); the give past straight is one number`, 'warning');
        }
        if (group === 'balls') {
          for (const k of ['twist_deg', 'straight_twist_deg']) if (Array.isArray(d[k]) && d[k].length === 2 && d[k][0] >= d[k][1]) err(JT, `${at}/${k}`, 'joints-order', `${k} runs from ${d[k][0]} to ${d[k][1]}; it must rise`);
          if (Array.isArray(d.twist_deg) && Array.isArray(d.straight_twist_deg) && d.twist_deg.length === 2 && d.straight_twist_deg.length === 2 && (d.straight_twist_deg[0] > d.twist_deg[0] || d.straight_twist_deg[1] < d.twist_deg[1])) err(JT, `${at}/straight_twist_deg`, 'joints-order', `straight_twist_deg ${JSON.stringify(d.straight_twist_deg)} is narrower than twist_deg ${JSON.stringify(d.twist_deg)}; a straight limb may twist further, not less`);
        }
      }
    }
    if (typeof jts.straight_below_deg === 'number' && typeof jts.bent_above_deg === 'number' && jts.straight_below_deg >= jts.bent_above_deg) err(JT, '/straight_below_deg', 'joints-order', `straight_below_deg ${jts.straight_below_deg} is not below bent_above_deg ${jts.bent_above_deg}`);
    const motJ = get('data/anim/ragdoll_motion.json');
    if (isObj(jts.shapes) && isObj(motJ) && isObj(motJ.shapes)) {
      const known = Object.keys(motJ.shapes).filter((k) => !k.startsWith('_'));
      for (const k of Object.keys(jts.shapes)) if (!k.startsWith('_') && k !== 'default' && !known.includes(k)) err(JT, `/shapes/${esc(k)}`, 'joints-shape', `shape "${k}" is not in ragdoll_motion.json shapes (${known.join(', ')})`);
      for (const k of known) if (!(k in jts.shapes)) err(JT, '/shapes', 'joints-shape', `ragdoll_motion.json has shape "${k}" but joints.json has no scale for it (default applies)`, 'warning');
    }
    // the chicken-wing fix's skip list: real poses (poses.json or a wave's poses file)
    if (isObj(jts.wing) && Array.isArray(jts.wing.skip)) {
      const posesW = new Set();
      const mainW = get('data/anim/poses.json');
      if (isObj(mainW) && isObj(mainW.poses)) for (const k of Object.keys(mainW.poses)) posesW.add(k);
      for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) for (const k of Object.keys(d.poses)) posesW.add(k); }
      if (posesW.size) jts.wing.skip.forEach((p, i) => { if (typeof p === 'string' && !posesW.has(p)) err(JT, `/wing/skip/${i}`, 'joints-wing-skip', `"${p}" is not in poses.json nor a wave's poses file`); });
    }
  }

  // ---- combat depth: the directors least line angle is at most its most
  const depthD = get('data/combat/depth.json');
  if (isObj(depthD) && isObj(depthD.director) && typeof depthD.director.lineSinMin === 'number' && typeof depthD.director.lineSinMax === 'number' && depthD.director.lineSinMin > depthD.director.lineSinMax) err('data/combat/depth.json', '/director/lineSinMin', 'depth-line-order', `lineSinMin ${depthD.director.lineSinMin} is above lineSinMax ${depthD.director.lineSinMax}`);

  // ---- anim data of the parked air brake, chain, guard pass and throws: the poses and sequences they name exist, the numbers keep their order
  {
    const posesP = new Set(), seqsP = new Set();
    const mainP = get('data/anim/poses.json');
    if (isObj(mainP) && isObj(mainP.poses)) for (const k of Object.keys(mainP.poses)) posesP.add(k);
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) for (const k of Object.keys(d.poses)) posesP.add(k); }
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.sequences\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.sequences)) for (const k of Object.keys(d.sequences)) seqsP.add(k); }
    const needP = (file, id, at, rule, what) => { if (posesP.size && typeof id === 'string' && !posesP.has(id)) err(file, at, rule, `${what} "${id}" is not in poses.json nor a wave's poses file`); };
    const brk = get('data/anim/brake.json');
    if (isObj(brk)) {
      if (isObj(brk.poses)) for (const k of ['enter', 'hold', 'exit']) needP('data/anim/brake.json', brk.poses[k], `/poses/${k}`, 'anim-brake-pose', 'skid pose');
      if (Array.isArray(brk.lean_deg) && brk.lean_deg.length === 2 && brk.lean_deg[0] > brk.lean_deg[1]) err('data/anim/brake.json', '/lean_deg/0', 'anim-brake-order', `the least lean ${brk.lean_deg[0]} is above the most ${brk.lean_deg[1]}`);
    }
    const chn = get('data/anim/chain.json');
    // (a chain "pose" is a pose or a sequence of a wave: ce.slam, ce.rebound and lg.climb are sequences)
    if (isObj(chn) && isObj(chn.poses)) for (const k of ['slam', 'rebound', 'climb']) { const id = chn.poses[k]; if (typeof id === 'string' && posesP.size && !posesP.has(id) && !seqsP.has(id)) err('data/anim/chain.json', `/poses/${k}`, 'anim-chain-pose', `chain pose "${id}" is neither a pose nor a sequence of any wave`); }
    const gp = get('data/anim/guard_pass.json');
    if (isObj(gp) && isObj(gp.contacts)) for (const [ck, cv] of Object.entries(gp.contacts)) {
      if (ck.startsWith('_') || !isObj(cv)) continue;
      needP('data/anim/guard_pass.json', ck, `/contacts/${esc(ck)}`, 'anim-guard-pass-pose', 'contact key');
      if (typeof cv.now === 'number' && typeof cv.was === 'number' && cv.now > cv.was) err('data/anim/guard_pass.json', `/contacts/${esc(ck)}/now`, 'anim-guard-pass-order', `"${ck}" is ${cv.now} from the guard now and was ${cv.was}: the pass must not move a hand away`);
      if (typeof cv.now === 'number' && isObj(gp.goal) && typeof gp.goal.hand === 'number' && cv.hand_l && cv.now > gp.goal.hand + 1e-9) err('data/anim/guard_pass.json', `/contacts/${esc(ck)}/now`, 'anim-guard-pass-goal', `"${ck}" is ${cv.now} from the guard, above the hand goal ${gp.goal.hand}`);
    }
    const cli = get('data/anim/clinch.json');
    if (isObj(cli)) {
      const CL = 'data/anim/clinch.json';
      const ok = (id) => !posesP.size || posesP.has(id) || seqsP.has(id);
      if (isObj(cli.poses)) for (const [k, id] of Object.entries(cli.poses)) if (!k.startsWith('_') && typeof id === 'string' && !ok(id)) err(CL, `/poses/${esc(k)}`, 'anim-clinch-pose', `pose "${id}" is neither a pose nor a sequence of any wave`);
      if (isObj(cli.held_poses)) for (const [k, id] of Object.entries(cli.held_poses)) {
        if (k.startsWith('_')) continue;
        if (!isObj(cli.poses) || !(k in cli.poses)) err(CL, `/held_poses/${esc(k)}`, 'anim-clinch-held', `held_poses names the kind "${k}", which is not a kind of poses`);
        if (typeof id === 'string' && !ok(id)) err(CL, `/held_poses/${esc(k)}`, 'anim-clinch-pose', `pose "${id}" is neither a pose nor a sequence of any wave`);
      }
    }
    const rcl = get('data/anim/recoil.json');
    if (isObj(rcl)) {
      const RC = 'data/anim/recoil.json';
      const okSeq = (id) => !seqsP.size || seqsP.has(id);
      if (isObj(rcl.kinds)) for (const [k, v] of Object.entries(rcl.kinds)) if (!k.startsWith('_') && isObj(v) && typeof v.seq === 'string' && !okSeq(v.seq)) err(RC, `/kinds/${esc(k)}/seq`, 'anim-recoil-seq', `sequence "${v.seq}" is not a sequence of any wave`);
      if (isObj(rcl.fighters)) for (const [who, ks] of Object.entries(rcl.fighters)) {
        if (who.startsWith('_') || !isObj(ks)) continue;
        for (const [k, id] of Object.entries(ks)) {
          if (k.startsWith('_')) continue;
          if (!isObj(rcl.kinds) || !(k in rcl.kinds)) err(RC, `/fighters/${esc(who)}/${esc(k)}`, 'anim-recoil-fighter', `${who} names the kind "${k}", which is not a kind of kinds`);
          if (typeof id === 'string' && !okSeq(id)) err(RC, `/fighters/${esc(who)}/${esc(k)}`, 'anim-recoil-seq', `sequence "${id}" is not a sequence of any wave`);
        }
      }
    }
    const pak = get('data/anim/press_ack.json');
    if (isObj(pak)) {
      const PK = 'data/anim/press_ack.json';
      const okPose = (id) => !posesP.size || posesP.has(id);
      if (isObj(pak.cells)) for (const [k, v] of Object.entries(pak.cells)) if (!k.startsWith('_') && isObj(v) && typeof v.pose === 'string' && !okPose(v.pose)) err(PK, `/cells/${esc(k)}/pose`, 'anim-press-ack-pose', `pose "${v.pose}" is not in poses.json nor a wave's poses file`);
      if (isObj(pak.fighters)) for (const [who, cs] of Object.entries(pak.fighters)) {
        if (who.startsWith('_') || !isObj(cs)) continue;
        for (const [k, id] of Object.entries(cs)) if (!k.startsWith('_') && typeof id === 'string' && !okPose(id)) err(PK, `/fighters/${esc(who)}/${esc(k)}`, 'anim-press-ack-pose', `pose "${id}" is not in poses.json nor a wave's poses file`);
      }
    }
    const gfd = get('data/anim/grip_feed.json');
    if (isObj(gfd)) {
      const GF = 'data/anim/grip_feed.json';
      for (const k of ['set_pose', 'cave_pose']) if (typeof gfd[k] === 'string' && posesP.size && !posesP.has(gfd[k])) err(GF, `/${k}`, 'anim-grip-feed-pose', `pose "${gfd[k]}" is not in poses.json nor a wave's poses file`);
      const gskt = get('data/anim/sockets.json');
      const regs = isObj(gskt) && isObj(gskt.regions) ? Object.keys(gskt.regions).filter((r) => !r.startsWith('_')) : [];
      if (regs.length && isObj(gfd.grips)) for (const [kind, hs] of Object.entries(gfd.grips)) {
        if (kind.startsWith('_') || !isObj(hs)) continue;
        for (const [h, r] of Object.entries(hs)) if (!h.startsWith('_') && typeof r === 'string' && !regs.includes(r)) err(GF, `/grips/${esc(kind)}/${esc(h)}`, 'anim-grip-feed-region', `region "${r}" is not a region of data/anim/sockets.json`);
      }
    }
    const loc = get('data/anim/locomotion.json');
    for (const blk of ['flare', 'recover']) if (isObj(loc) && isObj(loc[blk]) && typeof loc[blk].pose === 'string' && posesP.size && !posesP.has(loc[blk].pose)) err('data/anim/locomotion.json', `/${blk}/pose`, 'anim-locomotion-pose', `pose "${loc[blk].pose}" is not in poses.json nor a wave's poses file`);
    const gmo = get('data/anim/ground_motion.json');
    if (isObj(gmo)) {
      const GM = 'data/anim/ground_motion.json';
      if (isObj(gmo.gait)) {
        const sp = ['min_speed', 'full_speed', 'run_speed', 'max_speed'];
        for (let i = 1; i < sp.length; i++) if (typeof gmo.gait[sp[i]] === 'number' && typeof gmo.gait[sp[i - 1]] === 'number' && gmo.gait[sp[i]] <= gmo.gait[sp[i - 1]]) err(GM, `/gait/${sp[i]}`, 'ground-motion-speeds', `${sp[i]} ${gmo.gait[sp[i]]} is not above ${sp[i - 1]} ${gmo.gait[sp[i - 1]]}: the gait's speeds must ascend`);
      }
      if (isObj(gmo.look) && isObj(gmo.surfaces)) for (const [k, v] of Object.entries(gmo.look)) if (!k.startsWith('_') && typeof v === 'string' && !(v in gmo.surfaces)) err(GM, `/look/${esc(k)}`, 'ground-motion-look', `the look class "${k}" plays as "${v}", which is not a key of surfaces`);
    }
    const rct = get('data/anim/reactions.json');
    if (isObj(rct)) {
      const RX = 'data/anim/reactions.json';
      if (typeof rct.light_max === 'number' && typeof rct.medium_max === 'number' && rct.medium_max <= rct.light_max) err(RX, '/medium_max', 'anim-reactions-weights', `medium_max ${rct.medium_max} is not above light_max ${rct.light_max}`);
      const prof = get('data/anim/profiles.json');
      const rig = isObj(prof) && isObj(prof.bone_lag) ? new Set(Object.keys(prof.bone_lag)) : null;
      const vs = Array.isArray(rct.variants) ? rct.variants : [], rs = Array.isArray(rct.recover) ? rct.recover : [];
      for (const [list, name] of [[vs, 'variants'], [rs, 'recover']]) {
        const seen = new Set();
        list.forEach((v, i) => {
          if (!isObj(v)) return;
          if (typeof v.id === 'string') { if (seen.has(v.id)) err(RX, `/${name}/${i}/id`, 'anim-reactions-id', `the id "${v.id}" is used twice in ${name}`); seen.add(v.id); }
          if (rig && isObj(v.bones)) for (const b of Object.keys(v.bones)) if (!b.startsWith('_') && !rig.has(b)) err(RX, `/${name}/${i}/bones/${esc(b)}`, 'anim-reactions-bone', `"${b}" is not a bone of data/anim/profiles.json bone_lag`);
          if (name === 'variants' && typeof v.pose === 'string' && posesP.size && !posesP.has(v.pose)) err(RX, `/${name}/${i}/pose`, 'anim-reactions-pose', `pose "${v.pose}" is not in poses.json nor a wave's poses file`);
        });
      }
      // every weight x part x way x draw has at least two variants to choose from (Animation checked this by script)
      const has = (a, w) => Array.isArray(a) && (a.includes(w) || a.includes('any'));
      const okV = vs.filter((v) => isObj(v));
      if (okV.length) {
        let shown = 0;
        for (const w of ['light', 'medium', 'heavy']) for (const r of ['head', 'core', 'arms', 'legs']) for (const d of ['front', 'back']) for (const y of ['up', 'level', 'down']) {
          const n = okV.filter((v) => (Array.isArray(v.weight) && v.weight.includes(w)) && has(v.region, r) && has(v.dir, d) && has(v.vert, y)).length;
          if (n < 2 && shown < 3) { shown++; err(RX, '/variants', 'anim-reactions-variety', `a ${w} blow to the ${r}, from the ${d}, drawing ${y}, has ${n} variant${n === 1 ? '' : 's'} to choose from (at least two are needed)`); }
        }
      }
      for (const w of ['light', 'medium', 'heavy']) if (rs.length && !rs.some((r) => isObj(r) && Array.isArray(r.weight) && r.weight.includes(w))) err(RX, '/recover', 'anim-reactions-recover', `a ${w} blow has no recovery`);
    }
    const sec = get('data/anim/secondary.json');
    if (isObj(sec) && Array.isArray(sec.dv_ref) && typeof sec.dv_ref[0] === 'number' && typeof sec.dv_ref[1] === 'number' && sec.dv_ref[0] >= sec.dv_ref[1]) err('data/anim/secondary.json', '/dv_ref', 'anim-secondary-dv-ref', `dv_ref [${sec.dv_ref[0]}, ${sec.dv_ref[1]}] must run from low to high`);
    const pop = get('data/anim/pop.json');
    if (isObj(pop)) {
      const PP = 'data/anim/pop.json';
      const where = [['/up/rise', isObj(pop.up) ? pop.up.rise : null, ['to']], ['/up/apex', isObj(pop.up) ? pop.up.apex : null, ['in', 'out']], ['/up/fall', isObj(pop.up) ? pop.up.fall : null, ['from']]];
      const blocks = [...where.map(([p, b]) => [p, b]), ['/slam', pop.slam], ['/spike', pop.spike], ['/burst', pop.burst], ...(isObj(pop.land) ? Object.entries(pop.land).filter(([k]) => !k.startsWith('_')).map(([k, b]) => [`/land/${esc(k)}`, b]) : [])];
      for (const [p, b] of blocks) if (isObj(b) && typeof b.pose === 'string' && posesP.size && !posesP.has(b.pose)) err(PP, `${p}/pose`, 'anim-pop-pose', `pose "${b.pose}" is not in poses.json nor a wave's poses file`);
      for (const [p, b, keys] of where) if (isObj(b)) for (const k of keys) { const r = b[k]; if (Array.isArray(r) && typeof r[0] === 'number' && typeof r[1] === 'number' && r[0] > r[1]) err(PP, `${p}/${k}`, 'anim-pop-range', `${k} [${r[0]}, ${r[1]}] must run from low to high`); }
    }
    const thr = get('data/anim/throws.json');
    if (isObj(thr) && isObj(thr.sends)) {
      const used = new Set();
      for (const [sk, sv] of Object.entries(thr.sends)) { if (sk.startsWith('_') || !isObj(sv)) continue; for (const [who, sid] of Object.entries(sv)) { if (who.startsWith('_') || typeof sid !== 'string') continue; used.add(sid); if (seqsP.size && !seqsP.has(sid)) err('data/anim/throws.json', `/sends/${esc(sk)}/${esc(who)}`, 'anim-throws-sequence', `throw "${sid}" is not a sequence of any wave`); if (isObj(thr.grip) && !(sid in thr.grip)) err('data/anim/throws.json', `/sends/${esc(sk)}/${esc(who)}`, 'anim-throws-grip', `throw "${sid}" has no entry in grip`); } }
      if (isObj(thr.grip)) for (const gk of Object.keys(thr.grip)) if (!gk.startsWith('_') && !used.has(gk)) err('data/anim/throws.json', `/grip/${esc(gk)}`, 'anim-throws-grip', `grip "${gk}" is a throw that no send uses`);
    }
  }

  // ---- VFX catastrophe: the tremor's calm form is never quicker than the normal one; the quality tiers ascend; each pair runs low to high
  {
    const cat = get('data/vfx/catastrophe.json');
    const tm = isObj(cat) && isObj(cat.tremor) ? cat.tremor : null;
    if (tm) {
      const CV = 'data/vfx/catastrophe.json';
      const low = (k, i) => { const a = tm[k]; if (Array.isArray(a) && typeof a[i] === 'number' && typeof a[i + 1] === 'number' && a[i] > a[i + 1]) err(CV, `/tremor/${k}/${i}`, 'vfx-catastrophe-order', `${k}: ${a[i]} is above ${a[i + 1]} (low to high)`); };
      for (const k of ['sprites']) { const a = tm[k]; if (Array.isArray(a)) for (let i = 0; i + 1 < a.length; i++) low(k, i); }
      for (const k of ['height_k', 'width_k', 'z', 'rubble_size', 'rubble_life_s']) low(k, 0);
      if (typeof tm.onset_s === 'number' && typeof tm.calm_onset_s === 'number' && tm.calm_onset_s < tm.onset_s) err(CV, '/tremor/calm_onset_s', 'vfx-catastrophe-order', `the calm onset ${tm.calm_onset_s} s is quicker than the normal onset ${tm.onset_s} s: the calm form must never be quicker`);
      if (typeof tm.settle_s === 'number' && typeof tm.calm_settle_s === 'number' && tm.calm_settle_s < tm.settle_s) err(CV, '/tremor/calm_settle_s', 'vfx-catastrophe-order', `the calm settling ${tm.calm_settle_s} s is quicker than the normal settling ${tm.settle_s} s: the calm form must never be quicker`);
    }
    const bc = isObj(cat) && isObj(cat.blast_cloud) ? cat.blast_cloud : null;
    if (bc) {
      const CV = 'data/vfx/catastrophe.json';
      const low = (k, i) => { const a = bc[k]; if (Array.isArray(a) && typeof a[i] === 'number' && typeof a[i + 1] === 'number' && a[i] > a[i + 1]) err(CV, `/blast_cloud/${k}/${i}`, 'vfx-catastrophe-order', `blast_cloud ${k}: ${a[i]} is above ${a[i + 1]} (low to high)`); };
      if (Array.isArray(bc.sprites)) for (let i = 0; i + 1 < bc.sprites.length; i++) low('sprites', i);
      for (const k of ['stem_width', 'skirt_height']) low(k, 0);
      for (const [n, c] of [['fire_rise_s', 'calm_fire_rise_s'], ['fire_fall_s', 'calm_fire_fall_s']]) if (typeof bc[n] === 'number' && typeof bc[c] === 'number' && bc[c] < bc[n]) err(CV, `/blast_cloud/${c}`, 'vfx-catastrophe-order', `the calm ${c} ${bc[c]} s is quicker than ${n} ${bc[n]} s: the calm fireball must never be quicker`);
    }
  }

  // ---- combat enders: the fighters, the strikes and the steps they name exist
  {
    const en = get('data/combat/enders.json');
    const rc = get('data/combat/recipes.json');
    if (isObj(en) && isObj(en.fighters) && isObj(rc) && isObj(rc.pools)) {
      const EN = 'data/combat/enders.json';
      const hasLower = isObj(rc.launcher) && isObj(rc.launcher.bySendLower);
      const lower = hasLower ? rc.launcher.bySendLower : {};
      const stepNames = isObj(en.steps) ? Object.keys(en.steps) : [];
      if (isObj(en.rechamber) && typeof en.rechamber.fromStep === 'number' && stepNames.length && !stepNames.includes(String(en.rechamber.fromStep))) err(EN, '/rechamber/fromStep', 'enders-step', `rechamber.fromStep ${en.rechamber.fromStep} is not a step of steps (${stepNames.join(', ')})`);
      for (const [fk, fv] of Object.entries(en.fighters)) {
        if (fk.startsWith('_') || !isObj(fv)) continue;
        const pool = rc.pools[fk];
        if (!isObj(pool)) { err(EN, `/fighters/${esc(fk)}`, 'enders-fighter', `"${fk}" is not a pool of data/combat/recipes.json (${Object.keys(rc.pools).join(', ')})`); continue; }
        const launcher = new Set((Array.isArray(pool['brawl.launcher']) ? pool['brawl.launcher'] : []).map((p) => p && p.id));
        const low = isObj(lower[fk]) ? lower[fk] : {};
        if (isObj(fv.enders)) for (const [cell, sends] of Object.entries(fv.enders)) {
          if (!isObj(sends)) continue;
          for (const [send, arr] of Object.entries(sends)) {
            if (!Array.isArray(arr)) continue;
            arr.forEach((it, i) => {
              if (!isObj(it) || typeof it.strike !== 'string' || typeof it.step !== 'number') return;
              const at = `/fighters/${esc(fk)}/enders/${esc(cell)}/${send}/${i}`;
              if (it.step <= 4 && launcher.size && !launcher.has(it.strike)) err(EN, `${at}/strike`, 'enders-strike', `step ${it.step} strike "${it.strike}" is not a piece of ${fk}'s brawl.launcher pool`);
              if (it.step === 5 && hasLower && !(Array.isArray(low[send]) && low[send].includes(it.strike))) err(EN, `${at}/strike`, 'enders-strike', `step 5 strike "${it.strike}" is not one of ${fk}'s launcher.bySendLower pieces for the send "${send}"`);
              if (stepNames.length && !stepNames.includes(String(it.step))) err(EN, `${at}/step`, 'enders-step', `step ${it.step} is not a step of steps (${stepNames.join(', ')})`);
            });
          }
        }
        if (isObj(fv.launchPieces)) for (const pk of Object.keys(fv.launchPieces)) if (!pk.startsWith('_') && launcher.size && hasLower && !launcher.has(pk) && !Object.values(low).some((a) => Array.isArray(a) && a.includes(pk))) err(EN, `/fighters/${esc(fk)}/launchPieces/${esc(pk)}`, 'enders-piece', `"${pk}" is not a piece of ${fk}'s brawl.launcher pool nor of his bySendLower`);
      }
    }
  }

  // ---- fight shots: a lobbed kind has both its numbers; a kind that trades with more power does not do less damage ----
  const shotsD = get('data/fight/shots.json');
  if (isObj(shotsD) && isObj(shotsD.kinds)) {
    const SH = 'data/fight/shots.json';
    const kinds = Object.entries(shotsD.kinds).filter(([k, v]) => !k.startsWith('_') && isObj(v));
    for (const [name, k] of kinds) {
      if ((k.lobTicks === undefined) !== (k.lobArc === undefined)) err(SH, `/kinds/${esc(name)}`, 'shots-lob', `kind "${name}" has ${k.lobTicks === undefined ? 'lobArc but no lobTicks' : 'lobTicks but no lobArc'}; a lobbed shot needs both`);
      if (typeof k.lobTicks === 'number' && typeof k.lifeTicks === 'number' && k.lobTicks > k.lifeTicks) err(SH, `/kinds/${esc(name)}/lobTicks`, 'shots-lob', `lobTicks ${k.lobTicks} is longer than lifeTicks ${k.lifeTicks}`, 'warning');
    }
    const byPower = kinds.filter(([, k]) => typeof k.power === 'number' && typeof k.dmg === 'number').sort((a, b) => a[1].power - b[1].power);
    for (let i = 1; i < byPower.length; i++) if (byPower[i][1].power > byPower[i - 1][1].power && byPower[i][1].dmg < byPower[i - 1][1].dmg) err(SH, `/kinds/${esc(byPower[i][0])}/dmg`, 'shots-order', `"${byPower[i][0]}" trades with more power (${byPower[i][1].power}) than "${byPower[i - 1][0]}" (${byPower[i - 1][1].power}) but does less damage (${byPower[i][1].dmg} against ${byPower[i - 1][1].dmg})`, 'warning');
  }

  // ---- fight shots: the deflect's bands are ordered; a mine chains at least as far as it blasts and a shot sets it off no later than a body ----
  if (isObj(shotsD)) {
    const SH = 'data/fight/shots.json';
    const dfl = shotsD.deflect;
    if (isObj(dfl)) {
      if (typeof dfl.nearMin === 'number' && typeof dfl.nearMax === 'number' && dfl.nearMin > dfl.nearMax) err(SH, '/deflect/nearMin', 'shots-deflect', `nearMin ${dfl.nearMin} is above nearMax ${dfl.nearMax}`);
      if (typeof dfl.farMin === 'number' && typeof dfl.farMax === 'number' && dfl.farMin > dfl.farMax) err(SH, '/deflect/farMin', 'shots-deflect', `farMin ${dfl.farMin} is above farMax ${dfl.farMax}`);
      if (typeof dfl.nearMax === 'number' && typeof dfl.farMin === 'number' && dfl.nearMax > dfl.farMin) err(SH, '/deflect/farMin', 'shots-deflect', `the near band reaches ${dfl.nearMax} but the far band starts at ${dfl.farMin}; the bands overlap`, 'warning');
      if (typeof dfl.arcNear === 'number' && typeof dfl.arcFar === 'number' && dfl.arcFar < dfl.arcNear) err(SH, '/deflect/arcFar', 'shots-deflect', `arcFar ${dfl.arcFar} is below arcNear ${dfl.arcNear}; a far deflect should arc at least as high`, 'warning');
    }
    for (const [name, k] of Object.entries(isObj(shotsD.kinds) ? shotsD.kinds : {})) {
      if (name.startsWith('_') || !isObj(k) || !isObj(k.mine)) continue;
      const m = k.mine;
      if (typeof m.chainR === 'number' && typeof m.blastR === 'number' && m.chainR < m.blastR) err(SH, `/kinds/${esc(name)}/mine/chainR`, 'shots-mine', `chainR ${m.chainR} is below blastR ${m.blastR}; a blast would reach mines it cannot set off`, 'warning');
      if (typeof m.fuseShotTicks === 'number' && typeof m.fuseBodyTicks === 'number' && m.fuseShotTicks > m.fuseBodyTicks) err(SH, `/kinds/${esc(name)}/mine/fuseShotTicks`, 'shots-mine', `a shot sets the mine off after ${m.fuseShotTicks} ticks, later than a body (${m.fuseBodyTicks})`, 'warning');
    }
  }

  // ---- biomes blast: every shot kind has an entry; the tier multipliers do not fall ----
  const bl = get('data/biomes/blast.json');
  if (isObj(bl)) {
    const BL = 'data/biomes/blast.json';
    const shotsB = get('data/fight/shots.json');
    if (isObj(bl.kinds) && isObj(shotsB) && isObj(shotsB.kinds)) {
      const missing = Object.keys(shotsB.kinds).filter((k) => !k.startsWith('_') && !(k in bl.kinds));
      for (const k of missing) err(BL, '/kinds', 'blast-kind', `shot kind "${k}" of data/fight/shots.json has no entry in kinds (${Object.keys(bl.kinds).filter((x) => !x.startsWith('_')).join(', ')})`, 'warning');
      for (const [name, sk] of Object.entries(shotsB.kinds)) if (!name.startsWith('_') && isObj(sk) && isObj(sk.mine) && isObj(bl.kinds[name]) && bl.kinds[name].areaShare === undefined) err(BL, `/kinds/${esc(name)}`, 'blast-kind', `shot kind "${name}" is a mine (it has a mine block in data/fight/shots.json) but its blast row has no areaShare`, 'warning');
    }
    for (const [name, k] of Object.entries(isObj(bl.kinds) ? bl.kinds : {})) {
      if (name.startsWith('_') || !isObj(k)) continue;
      if (typeof k.fullDamage === 'number' && typeof k.damage === 'number' && k.fullDamage < k.damage) err(BL, `/kinds/${esc(name)}/fullDamage`, 'blast-full', `fullDamage ${k.fullDamage} is below the tap's damage ${k.damage}`, 'warning');
      if (typeof k.fullRadius === 'number' && typeof k.radius === 'number' && k.fullRadius < k.radius) err(BL, `/kinds/${esc(name)}/fullRadius`, 'blast-full', `fullRadius ${k.fullRadius} is below the tap's radius ${k.radius}`, 'warning');
      if (typeof k.craterETap === 'number' && typeof k.craterE === 'number' && k.craterETap > k.craterE) err(BL, `/kinds/${esc(name)}/craterETap`, 'blast-full', `craterETap ${k.craterETap} is above the full charge's craterE ${k.craterE}`, 'warning');
    }
    for (const key of ['tierEnergy', 'tierDamage', 'tierRadius']) if (Array.isArray(bl[key])) for (let i = 1; i < bl[key].length; i++) if (typeof bl[key][i] === 'number' && typeof bl[key][i - 1] === 'number' && bl[key][i] < bl[key][i - 1]) err(BL, `/${key}/${i}`, 'blast-tier', `${key} falls from ${bl[key][i - 1]} to ${bl[key][i]} at tier ${i + 1}; it must not fall with the tier`, 'warning');
  }

  // ---- anim targets: poses exist; a blow's limb is not retargeted in its contact pose ----
  const tg = get('data/anim/targets.json');
  if (isObj(tg) && isObj(tg.poses)) {
    const TG = 'data/anim/targets.json';
    const mainP = get('data/anim/poses.json');
    const known = new Set(isObj(mainP) && isObj(mainP.poses) ? Object.keys(mainP.poses) : []);
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) for (const k of Object.keys(d.poses)) known.add(k); }
    const keysetDocs = [get('data/anim/keysets.json')];
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.keysets\.json$/)) keysetDocs.push(get(rel));
    const contactLimbs = new Map();
    for (const kd of keysetDocs) if (isObj(kd) && isObj(kd.keysets)) for (const [name, k] of Object.entries(kd.keysets)) {
      if (name.startsWith('_') || !isObj(k) || !Array.isArray(k.keys)) continue;
      const c = k.keys.find((x) => isObj(x) && x.role === 'contact');
      if (!c || typeof c.pose !== 'string') continue;
      for (const l of [k.limb, k.limb2]) if (typeof l === 'string' && /^(hand|foot)_[lr]$/.test(l)) { if (!contactLimbs.has(c.pose)) contactLimbs.set(c.pose, new Set()); contactLimbs.get(c.pose).add(l); }
    }
    for (const [pose, o] of Object.entries(tg.poses)) {
      if (pose.startsWith('_') || !isObj(o)) continue;
      if (known.size && !known.has(pose)) err(TG, `/poses/${esc(pose)}`, 'targets-pose', `pose "${pose}" is not in data/anim/poses.json nor a wave's poses file`);
      const lm = contactLimbs.get(pose);
      if (lm) for (const l of lm) if (l in o) err(TG, `/poses/${esc(pose)}/${l}`, 'targets-limb', `${l} lands the blow of a key set whose contact pose this is; it is never changed here`, 'warning');
    }
  }

  // ---- anim agency and target poles: poses and sequences exist ----
  {
    const allPoses = new Set();
    const mainA = get('data/anim/poses.json');
    if (isObj(mainA) && isObj(mainA.poses)) for (const k of Object.keys(mainA.poses)) allPoses.add(k);
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) for (const k of Object.keys(d.poses)) allPoses.add(k); }
    const allSeqs = new Set();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.sequences\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.sequences)) for (const k of Object.keys(d.sequences)) allSeqs.add(k); }
    const ag = get('data/anim/agency.json');
    if (isObj(ag)) {
      const AG = 'data/anim/agency.json';
      const needPose = (id, pointer) => { if (allPoses.size && typeof id === 'string' && !allPoses.has(id)) err(AG, pointer, 'agency-pose', `pose "${id}" is not in poses.json nor a wave's poses file`); };
      const needSeq = (id, pointer) => { if (allSeqs.size && typeof id === 'string' && !allSeqs.has(id)) err(AG, pointer, 'agency-seq', `sequence "${id}" is not in a wave's sequences file`); };
      if (isObj(ag.knockback)) for (const [k, v] of Object.entries(ag.knockback)) if (!k.startsWith('_') && isObj(v)) needPose(v.hold, `/knockback/${esc(k)}/hold`);
      if (isObj(ag.charge)) for (const [k, v] of Object.entries(ag.charge)) if (!k.startsWith('_') && isObj(v)) needPose(v.hold, `/charge/${esc(k)}/hold`);
      if (isObj(ag.embed)) needSeq(ag.embed.seq, '/embed/seq');
      if (isObj(ag.taunt)) needSeq(ag.taunt.seq, '/taunt/seq');
    }
    const pl = get('data/anim/target_poles.json');
    if (isObj(pl) && isObj(pl.poses) && allPoses.size) for (const p of Object.keys(pl.poses)) if (!p.startsWith('_') && !allPoses.has(p)) err('data/anim/target_poles.json', `/poses/${esc(p)}`, 'poles-pose', `pose "${p}" is not in poses.json nor a wave\'s poses file`);
  }

  // ---- anim flight: each (from, to) pair rises ----
  const fl = get('data/anim/flight.json');
  if (isObj(fl)) for (const k of ['speed', 'spin', 'steep', 'lay']) {
    const p = fl[k];
    if (Array.isArray(p) && p.length === 2 && typeof p[0] === 'number' && typeof p[1] === 'number' && p[0] >= p[1]) err('data/anim/flight.json', `/${k}/0`, 'flight-order', `${k} runs from ${p[0]} to ${p[1]}; the lead needs a range that rises`);
  }

  // ---- anim fighters: the shape, the wave and the timing profiles exist ----
  const afs = get('data/anim/fighters.json');
  if (isObj(afs) && isObj(afs.fighters)) {
    const AF = 'data/anim/fighters.json';
    const motF = get('data/anim/ragdoll_motion.json');
    const prF = get('data/anim/profiles.json');
    const shapesF = isObj(motF) && isObj(motF.shapes) ? Object.keys(motF.shapes).filter((k) => !k.startsWith('_')) : [];
    const profsF = isObj(prF) && isObj(prF.profiles) ? Object.keys(prF.profiles) : [];
    for (const [id, fd] of Object.entries(afs.fighters)) {
      if (id.startsWith('_') || !isObj(fd)) continue;
      const at = `/fighters/${esc(id)}`;
      if (typeof fd.shape === 'string' && shapesF.length && !shapesF.includes(fd.shape)) err(AF, `${at}/shape`, 'fighters-shape', `shape "${fd.shape}" is not in ragdoll_motion.json shapes (${shapesF.join(', ')})`);
      if (isObj(fd.waves)) for (const [kind, w] of Object.entries(fd.waves)) {
        if (kind.startsWith('_') || typeof w !== 'string') continue;
        if (!get(`data/anim/waves/${w}.poses.json`)) err(AF, `${at}/waves/${kind}`, 'fighters-wave', `${kind} wave "${w}" has no data/anim/waves/${w}.poses.json`);
        else if (kind === 'strikes' && !get(`data/anim/waves/${w}.keysets.json`)) err(AF, `${at}/waves/${kind}`, 'fighters-wave', `strikes wave "${w}" has no data/anim/waves/${w}.keysets.json`);
      }
      if (isObj(fd.waves) && Array.isArray(fd.waves.more)) fd.waves.more.forEach((w, i) => {
        if (typeof w !== 'string') return;
        if (!get(`data/anim/waves/${w}.poses.json`)) err(AF, `${at}/waves/more/${i}`, 'fighters-wave', `more wave "${w}" has no data/anim/waves/${w}.poses.json`);
        else if (['strikes', 'entries', 'energy'].some((k) => fd.waves[k] === w)) err(AF, `${at}/waves/more/${i}`, 'fighters-wave', `wave "${w}" is already named as ${['strikes', 'entries', 'energy'].find((k) => fd.waves[k] === w)}; it need not be in more`, 'warning');
      });
      if (isObj(fd.timing)) for (const k of ['light', 'heavy']) if (typeof fd.timing[k] === 'string' && profsF.length && !profsF.includes(fd.timing[k])) err(AF, `${at}/timing/${k}`, 'fighters-timing', `timing ${k} "${fd.timing[k]}" is not a profile of profiles.json (${profsF.join(', ')})`);
    }
  }

  // ---- anim pair live: the fighters and waves exist; every sequence and pose a role names exists; gated strikes and shot kinds are real ----
  const plv = get('data/anim/pair_live.json');
  if (isObj(plv)) {
    const PL = 'data/anim/pair_live.json';
    const fgs = get('data/anim/fighters.json');
    const fids = isObj(fgs) && isObj(fgs.fighters) ? Object.keys(fgs.fighters).filter((k) => !k.startsWith('_')) : [];
    if (fids.length) {
      if (isObj(plv.roles)) for (const k of Object.keys(plv.roles)) if (!k.startsWith('_') && !fids.includes(k)) err(PL, `/roles/${esc(k)}`, 'pairlive-fighter', `roles for "${k}", who is not a fighter of fighters.json (${fids.join(', ')})`);
      if (isObj(plv.aliases)) for (const [k, v] of Object.entries(plv.aliases)) if (!k.startsWith('_') && typeof v === 'string' && !fids.includes(v)) err(PL, `/aliases/${esc(k)}`, 'pairlive-fighter', `alias "${k}" names "${v}", who is not a fighter of fighters.json (${fids.join(', ')})`);
    }
    if (Array.isArray(plv.shared)) plv.shared.forEach((w, i) => { if (typeof w === 'string' && !get(`data/anim/waves/${w}.poses.json`)) err(PL, `/shared/${i}`, 'pairlive-wave', `shared wave "${w}" has no data/anim/waves/${w}.poses.json`); });
    const poseSet = new Set(); const seqSet = new Set(); const strikeNames = new Set();
    const mainPl = get('data/anim/poses.json');
    if (isObj(mainPl) && isObj(mainPl.poses)) for (const k of Object.keys(mainPl.poses)) poseSet.add(k);
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) for (const k of Object.keys(d.poses)) poseSet.add(k); }
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.sequences\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.sequences)) for (const k of Object.keys(d.sequences)) seqSet.add(k); }
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.manifest\.json$/)) { const d = get(rel); if (isObj(d) && Array.isArray(d.strikes)) for (const s of d.strikes) if (isObj(s) && typeof s.name === 'string') strikeNames.add(s.name); }
    const needSeq = (v, at) => { if (seqSet.size && typeof v === 'string' && !seqSet.has(v)) err(PL, at, 'pairlive-ref', `sequence "${v}" is not in a wave's sequences file`); };
    const needPose = (v, at) => { if (poseSet.size && typeof v === 'string' && !poseSet.has(v)) err(PL, at, 'pairlive-ref', `pose "${v}" is not in poses.json nor a wave's poses file`); };
    const needEither = (v, at) => { if ((poseSet.size || seqSet.size) && typeof v === 'string' && !poseSet.has(v) && !seqSet.has(v)) err(PL, at, 'pairlive-ref', `"${v}" is neither a pose nor a sequence of the wave files`); };
    for (const [fid, r] of Object.entries(isObj(plv.roles) ? plv.roles : {})) {
      if (fid.startsWith('_') || !isObj(r)) continue;
      for (const [role, v] of Object.entries(r)) {
        if (role.startsWith('_')) continue;
        const at = `/roles/${esc(fid)}/${esc(role)}`;
        if (role === 'taunts') { if (Array.isArray(v)) v.forEach((x, i) => needEither(x, `${at}/${i}`)); }
        else if (role === 'taunt_first') { needEither(v, at); if (Array.isArray(r.taunts) && typeof v === 'string' && !r.taunts.includes(v)) err(PL, at, 'pairlive-ref', `taunt_first "${v}" is not one of ${fid}'s taunts`, 'warning'); }
        else if (!isObj(v)) continue;
        else if (role === 'charged') { needEither(v.charge, `${at}/charge`); needEither(v.full, `${at}/full`); if (isObj(v.release)) needPose(v.release.pose, `${at}/release/pose`); }
        else if (typeof v.seq === 'string') needSeq(v.seq, `${at}/seq`);
        else if (typeof v.pose === 'string') needPose(v.pose, `${at}/pose`);
      }
    }
    if (Array.isArray(plv.gated) && strikeNames.size) plv.gated.forEach((g, i) => { if (isObj(g) && typeof g.strike === 'string' && !strikeNames.has(g.strike)) err(PL, `/gated/${i}/strike`, 'pairlive-gated', `gated strike "${g.strike}" is no strike of any wave manifest`); });
    for (const [fid, r] of Object.entries(isObj(plv.roles) ? plv.roles : {})) {
      if (fid.startsWith('_') || !isObj(r) || !isObj(r.gestures)) continue;
      for (const [intent, g] of Object.entries(r.gestures)) if (!intent.startsWith('_') && isObj(g)) { const v = g.seq; if ((poseSet.size || seqSet.size) && typeof v === 'string' && !poseSet.has(v) && !seqSet.has(v)) err(PL, `/roles/${esc(fid)}/gestures/${esc(intent)}/seq`, 'pairlive-gesture', `gesture "${v}" is neither a pose nor a sequence of the wave files`); }
    }
    const profPl = get('data/anim/profiles.json');
    const bonesPl = isObj(profPl) && isObj(profPl.bone_lag) ? Object.keys(profPl.bone_lag) : [];
    const groupsPl = isObj(plv.gesture_groups) ? plv.gesture_groups : {};
    if (bonesPl.length) for (const [gk, list] of Object.entries(groupsPl)) if (!gk.startsWith('_') && Array.isArray(list)) list.forEach((b, i) => { if (typeof b === 'string' && !bonesPl.includes(b)) err(PL, `/gesture_groups/${esc(gk)}/${i}`, 'pairlive-bone', `gesture group "${gk}" has bone "${b}", which is not in profiles.json bone_lag`); });
    for (const [fid, r] of Object.entries(isObj(plv.roles) ? plv.roles : {})) {
      if (fid.startsWith('_') || !isObj(r) || !isObj(r.gestures)) continue;
      for (const [intent, g] of Object.entries(r.gestures)) if (!intent.startsWith('_') && isObj(g) && Array.isArray(g.mask)) g.mask.forEach((m, i) => { if (typeof m === 'string' && !(m in groupsPl)) err(PL, `/roles/${esc(fid)}/gestures/${esc(intent)}/mask/${i}`, 'pairlive-gesture', `mask group "${m}" is not a key of gesture_groups`); });
    }
    const shotsPl = get('data/fight/shots.json');
    if (isObj(shotsPl) && isObj(shotsPl.kinds) && isObj(plv.kinds)) for (const k of Object.keys(shotsPl.kinds)) if (!k.startsWith('_') && !(k in plv.kinds)) err(PL, '/kinds', 'pairlive-kind', `shot kind "${k}" of data/fight/shots.json has no energy role in kinds`, 'warning');
  }

  // ---- combat recipes: the styles cover the heavies, the pools exist, the pieces are real, the blur steps can be filled ----
  const rec = get('data/combat/recipes.json');
  if (isObj(rec)) {
    const RC = 'data/combat/recipes.json';
    const styles = Array.isArray(rec.styles) ? rec.styles : [];
    const cover = new Array(6).fill(0);
    styles.forEach((s, i) => {
      if (!isObj(s) || !Array.isArray(s.heaviesInFive) || s.heaviesInFive.length !== 2) return;
      const [lo, hi] = s.heaviesInFive;
      if (!Number.isInteger(lo) || !Number.isInteger(hi)) return;
      if (lo > hi) err(RC, `/styles/${i}/heaviesInFive`, 'recipes-heavies', `heaviesInFive runs from ${lo} down to ${hi}`);
      else for (let k = lo; k <= hi && k <= 5; k++) if (k >= 0) cover[k]++;
    });
    if (styles.length && styles.every((s) => isObj(s) && Array.isArray(s.heaviesInFive))) for (let k = 0; k <= 5; k++) { if (cover[k] === 0) err(RC, '/styles', 'recipes-heavies', `no style takes a string of five with ${k} heavies`); else if (cover[k] > 1) err(RC, '/styles', 'recipes-heavies', `${cover[k]} styles take a string of five with ${k} heavies`); }
    // the pieces: every strike of every wave manifest, by its Combat id
    const pieces = new Map();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.manifest\.json$/)) { const md = get(rel); if (isObj(md) && Array.isArray(md.strikes)) for (const s of md.strikes) if (isObj(s) && typeof s.combat === 'string') { if (!pieces.has(s.combat)) pieces.set(s.combat, []); pieces.get(s.combat).push(s); } }
    const pools = isObj(rec.pools) ? rec.pools : {};
    const fighters = Object.keys(pools).filter((k) => !k.startsWith('_'));
    const named = new Set(); styles.forEach((s) => { if (isObj(s)) for (const v of ['base', 'timed']) if (isObj(s[v])) for (const k of ['pool', 'towardPool', 'linkPool', 'accentPool', 'lastPool', 'ender']) if (typeof s[v][k] === 'string') named.add(s[v][k]); });
    for (const fid of fighters) {
      const fp = pools[fid];
      if (!isObj(fp)) continue;
      for (const n of named) if (!(n in fp)) err(RC, `/pools/${esc(fid)}`, 'recipes-pool', `fighter "${fid}" has no pool "${n}", which a style names`);
      for (const [pn, list] of Object.entries(fp)) {
        if (pn.startsWith('_') || !Array.isArray(list)) continue;
        const seen = new Set();
        list.forEach((e, i) => {
          if (!isObj(e) || typeof e.id !== 'string') return;
          const at = `/pools/${esc(fid)}/${esc(pn)}/${i}`;
          if (seen.has(e.id)) err(RC, `${at}/id`, 'recipes-piece', `"${e.id}" is in pool "${pn}" twice`); else seen.add(e.id);
          if (pieces.size && e.status === 'posed' && !pieces.has(e.id)) err(RC, `${at}/id`, 'recipes-piece', `"${e.id}" is posed but is no strike of any wave manifest`);
          if (pieces.size && e.status === 'waiting' && pieces.has(e.id)) err(RC, `${at}/status`, 'recipes-piece', `"${e.id}" is posed in a wave manifest, so it is not waiting`, 'warning');
        });
      }
    }
    // the showcase rows: the fighter has pools, the strike is one of its pieces, no id twice
    const sc = isObj(rec.showcase) ? rec.showcase : {};
    const scIds = new Set();
    for (const [fid, rows] of Object.entries(sc)) {
      if (fid.startsWith('_') || !Array.isArray(rows)) continue;
      if (!fighters.includes(fid)) { err(RC, `/showcase/${esc(fid)}`, 'recipes-showcase', `showcase rows for "${fid}", who has no pools`); continue; }
      const mine = new Map(); for (const list of Object.values(pools[fid])) if (Array.isArray(list)) for (const e of list) if (isObj(e) && typeof e.id === 'string') mine.set(e.id, e);
      rows.forEach((r, i) => {
        if (!isObj(r)) return;
        const at = `/showcase/${esc(fid)}/${i}`;
        if (typeof r.id === 'string') { if (scIds.has(r.id)) err(RC, `${at}/id`, 'recipes-showcase', `showcase id "${r.id}" is used twice`); else scIds.add(r.id); }
        if (typeof r.strike === 'string' && !mine.has(r.strike)) err(RC, `${at}/strike`, 'recipes-showcase', `strike "${r.strike}" is in none of ${fid}'s pools`);
        else if (typeof r.strike === 'string' && r.status !== 'waiting' && mine.get(r.strike).status === 'waiting') err(RC, `${at}/status`, 'recipes-showcase', `the row is ${r.status} but its strike "${r.strike}" is waiting in ${fid}'s pools`, 'warning');
      });
    }
    // the pieces block: one row per strike id, shared by both fighters; the blur is filled from it
    const prow = isObj(rec.pieces) ? rec.pieces : null;
    const sockE = get('data/anim/sockets.json');
    const regsE = isObj(sockE) && isObj(sockE.regions) ? Object.keys(sockE.regions).filter((k) => !k.startsWith('_')) : [];
    if (prow) {
      const used = new Set();
      const live = new Set();
      for (const fid of fighters) for (const [pn, list] of Object.entries(isObj(pools[fid]) ? pools[fid] : {})) {
        if (pn.startsWith('_') || !Array.isArray(list)) continue;
        list.forEach((e, i) => {
          if (!isObj(e) || typeof e.id !== 'string') return;
          used.add(e.id);
          if (e.status !== 'waiting') live.add(e.id);
          if (!(e.id in prow)) err(RC, `/pools/${esc(fid)}/${esc(pn)}/${i}/id`, 'recipes-pieces', `"${e.id}" has no row in pieces`);
        });
      }
      for (const [fid, rows] of Object.entries(isObj(rec.showcase) ? rec.showcase : {})) {
        if (fid.startsWith('_') || !Array.isArray(rows)) continue;
        rows.forEach((r, i) => { if (isObj(r) && typeof r.strike === 'string') { used.add(r.strike); if (!(r.strike in prow)) err(RC, `/showcase/${esc(fid)}/${i}/strike`, 'recipes-pieces', `showcase strike "${r.strike}" has no row in pieces`); } });
      }
      for (const [id, row] of Object.entries(prow)) {
        if (id.startsWith('_') || !isObj(row)) continue;
        if (!used.has(id)) err(RC, `/pieces/${esc(id)}`, 'recipes-pieces', `"${id}" is in pieces but in no pool and no showcase row`, 'warning');
        if (regsE.length && typeof row.target === 'string' && !regsE.includes(row.target)) err(RC, `/pieces/${esc(id)}/target`, 'recipes-pieces', `target "${row.target}" is not a region in sockets.json (${regsE.join(', ')})`);
        if (live.has(id)) for (const s of pieces.get(id) || []) {
          const base = String(s.limb).replace(/_[lr]$/, '');
          if (typeof row.limb === 'string' && base !== row.limb) err(RC, `/pieces/${esc(id)}/limb`, 'recipes-pieces', `limb "${row.limb}" differs from its manifest row's "${s.limb}" (${s.id})`);
          if (typeof row.target === 'string' && s.target !== row.target) err(RC, `/pieces/${esc(id)}/target`, 'recipes-pieces', `target "${row.target}" differs from its manifest row's "${s.target}" (${s.id})`);
        }
      }
    }
    for (const [gname, g] of Object.entries(isObj(rec.patternGates) ? rec.patternGates : {})) {
      if (gname.startsWith('_') || !isObj(g)) continue;
      if (!(isObj(rec.blurPatterns) && gname in rec.blurPatterns)) err(RC, `/patternGates/${esc(gname)}`, 'recipes-gates', `a gate for "${gname}", which is no pattern of blurPatterns`);
      if (Array.isArray(g.fighters)) g.fighters.forEach((x, i) => { if (!fighters.includes(x)) err(RC, `/patternGates/${esc(gname)}/fighters/${i}`, 'recipes-gates', `gate fighter "${x}" is no key of pools (${fighters.join(', ')})`); });
    }
    // the brawl: its pools exist for every fighter, a power.last piece has sends, the beat covers every path in use
    // A reference fighter (fighter.json identity.role "reference": the training dummy) fights with the common pool and goes without reach.bolt and reach.blast.
    const referenceIds = new Set(docsFor(/^data\/fighters\/[^/]+\/fighter\.json$/).map((rel) => get(rel)).filter((d) => isObj(d) && isObj(d.identity) && d.identity.role === 'reference' && typeof d.id === 'string').map((d) => d.id.toLowerCase()));
    if (isObj(rec.brawl)) for (const [kind, pn] of Object.entries(rec.brawl)) {
      if (kind.startsWith('_') || typeof pn !== 'string') continue;
      for (const fid of fighters) if (isObj(pools[fid]) && !(pn in pools[fid]) && !((pn === 'reach.bolt' || pn === 'reach.blast') && referenceIds.has(fid.toLowerCase()))) err(RC, `/brawl/${esc(kind)}`, 'recipes-brawl', `brawl ${kind} draws on pool "${pn}", which fighter "${fid}" does not have`);
    }
    if (prow) {
      const noSends = new Set();
      for (const fid of fighters) {
        const last = isObj(pools[fid]) ? pools[fid]['power.last'] : null;
        if (Array.isArray(last)) for (const e of last) if (isObj(e) && typeof e.id === 'string' && isObj(prow[e.id]) && !(Array.isArray(prow[e.id].sends) && prow[e.id].sends.length) && !noSends.has(e.id)) { noSends.add(e.id); err(RC, `/pieces/${esc(e.id)}`, 'recipes-brawl', `"${e.id}" is in ${fid}'s power.last but has no sends`); }
      }
      if (isObj(rec.beat) && typeof rec.beat.default !== 'number') {
        const usedPaths = new Set();
        for (const [id, row] of Object.entries(prow)) if (!id.startsWith('_') && isObj(row) && typeof row.path === 'string') usedPaths.add(row.path);
        for (const p of usedPaths) if (!(p in rec.beat)) err(RC, '/beat', 'recipes-brawl', `a piece uses path "${p}", but beat has no value for it and no default`);
      }
    }
    // the burst: its pools exist for every fighter, its slots have pools, close and samples are fighters' with pieces that exist
    if (isObj(rec.burst)) {
      const bu = rec.burst;
      if (isObj(bu.pools)) for (const [cls, pn] of Object.entries(bu.pools)) {
        if (cls.startsWith('_') || typeof pn !== 'string') continue;
        for (const fid of fighters) if (isObj(pools[fid]) && !(pn in pools[fid])) err(RC, `/burst/pools/${esc(cls)}`, 'recipes-burst', `burst ${cls} draws on pool "${pn}", which fighter "${fid}" does not have`);
      }
      if (Array.isArray(bu.slots) && isObj(bu.pools)) bu.slots.forEach((c, i) => { if (c !== 'open' && !(c in bu.pools)) err(RC, `/burst/slots/${i}`, 'recipes-burst', `slot class "${c}" has no pool in burst.pools`); });
      for (const key of ['close', 'samples']) if (isObj(bu[key])) for (const fid of Object.keys(bu[key])) if (!fid.startsWith('_') && !fighters.includes(fid)) err(RC, `/burst/${key}/${esc(fid)}`, 'recipes-burst', `burst ${key} names fighter "${fid}", who is not a key of pools`);
      if (isObj(bu.samples)) for (const [fid, leans] of Object.entries(bu.samples)) {
        if (fid.startsWith('_') || !isObj(leans)) continue;
        for (const [lean, ids] of Object.entries(leans)) {
          if (!Array.isArray(ids)) continue;
          if (Array.isArray(bu.slots) && ids.length !== bu.slots.length) err(RC, `/burst/samples/${esc(fid)}/${esc(lean)}`, 'recipes-burst', `a sample has ${ids.length} blows, but burst.slots has ${bu.slots.length}`);
          if (prow) ids.forEach((id, i) => { if (typeof id === 'string' && !(id in prow)) err(RC, `/burst/samples/${esc(fid)}/${esc(lean)}/${i}`, 'recipes-burst', `piece "${id}" is not a row of pieces`); });
        }
      }
    }
    // the fallback: lower names brawl kinds and pools every fighter has; the stand-in counts name fighters, pieces and steps that exist
    if (isObj(rec.fallback)) {
      const fb = rec.fallback;
      const kinds = isObj(rec.brawl) ? Object.keys(rec.brawl).filter((k) => !k.startsWith('_')) : [];
      if (isObj(fb.lower)) for (const [kind, pn] of Object.entries(fb.lower)) {
        if (kind.startsWith('_')) continue;
        if (kinds.length && !kinds.includes(kind)) err(RC, `/fallback/lower/${esc(kind)}`, 'recipes-fallback', `lower names kind "${kind}", which brawl does not have`);
        if (typeof pn === 'string') for (const fid of fighters) if (isObj(pools[fid]) && !(pn in pools[fid])) err(RC, `/fallback/lower/${esc(kind)}`, 'recipes-fallback', `lower ${kind} draws on pool "${pn}", which fighter "${fid}" does not have`);
      }
      const stepNames = Array.isArray(fb.steps) ? fb.steps.filter(isObj).map((s) => s.step) : [];
      void stepNames;
      if (isObj(fb.onTheTier)) for (const fid of Object.keys(fb.onTheTier)) {
        if (fid.startsWith('_')) continue;
        if (!fighters.includes(fid)) err(RC, `/fallback/onTheTier/${esc(fid)}`, 'recipes-fallback', `onTheTier names fighter "${fid}", who is not a key of pools`);
      }
    }
    // the launcher: a fighter's tier launchers, by send, are rows that send that way and are in his pools
    if (isObj(rec.launcher)) {
      const ln = rec.launcher;
      for (const key of ['bySend', 'bySendLower']) {
        if (!isObj(ln[key])) continue;
        const poolKey = key === 'bySend' ? 'brawl.launcher' : 'brawl.launcher.lower';
        for (const [fid, sends] of Object.entries(ln[key])) {
          if (fid.startsWith('_') || !isObj(sends)) continue;
          if (!fighters.includes(fid)) { err(RC, `/launcher/${key}/${esc(fid)}`, 'recipes-launcher', `${key} names fighter "${fid}", who is not a key of pools`); continue; }
          const inPool = new Set((isObj(pools[fid]) && Array.isArray(pools[fid][poolKey]) ? pools[fid][poolKey] : []).filter(isObj).map((e) => e.id));
          for (const [send, list] of Object.entries(sends)) {
            if (!Array.isArray(list)) continue;
            list.forEach((id, i) => {
              if (typeof id !== 'string') return;
              const at = `/launcher/${key}/${esc(fid)}/${esc(send)}/${i}`;
              if (prow && !(id in prow)) err(RC, at, 'recipes-launcher', `piece "${id}" is not a row of pieces`);
              else if (prow && isObj(prow[id]) && !(Array.isArray(prow[id].sends) && prow[id].sends.includes(send))) err(RC, at, 'recipes-launcher', `piece "${id}" does not send "${send}" (its sends: ${JSON.stringify(prow[id].sends || [])})`);
              if (inPool.size && !inPool.has(id)) err(RC, at, 'recipes-launcher', `piece "${id}" is not in ${fid}'s pool ${poolKey}`);
            });
          }
        }
      }
    }
    // energy in reach: a fighter's bolts and blasts are rows with that target and path and are in his reach pools; his runs use his bolts; after has a list for each run
    if (isObj(rec.reach)) {
      const rc = rec.reach;
      const bolts = {};
      if (isObj(rc.pieces)) for (const [fid, row] of Object.entries(rc.pieces)) {
        if (fid.startsWith('_') || !isObj(row)) continue;
        if (!fighters.includes(fid)) { err(RC, `/reach/pieces/${esc(fid)}`, 'recipes-reach', `reach.pieces names fighter "${fid}", who is not a key of pools`); continue; }
        for (const kind of ['bolt', 'blast']) {
          const list = Array.isArray(row[kind]) ? row[kind] : [];
          const poolKey = 'reach.' + kind;
          const inPool = new Set((isObj(pools[fid]) && Array.isArray(pools[fid][poolKey]) ? pools[fid][poolKey] : []).filter(isObj).map((e) => e.id));
          if (kind === 'bolt') bolts[fid] = new Set(list.filter(isObj).map((e) => e.id));
          list.forEach((e, i) => {
            if (!isObj(e) || typeof e.id !== 'string') return;
            const at = `/reach/pieces/${esc(fid)}/${kind}/${i}`;
            if (prow && !(e.id in prow)) err(RC, `${at}/id`, 'recipes-reach', `piece "${e.id}" is not a row of pieces`);
            else if (prow && isObj(prow[e.id])) {
              if (typeof e.target === 'string' && prow[e.id].target !== e.target) err(RC, `${at}/target`, 'recipes-reach', `target "${e.target}" is not the piece's own (${JSON.stringify(prow[e.id].target)})`);
              if (typeof e.path === 'string' && prow[e.id].path !== e.path) err(RC, `${at}/path`, 'recipes-reach', `path "${e.path}" is not the piece's own (${JSON.stringify(prow[e.id].path)})`);
            }
            if (inPool.size && !inPool.has(e.id)) err(RC, `${at}/id`, 'recipes-reach', `piece "${e.id}" is not in ${fid}'s pool ${poolKey}`);
          });
        }
      }
      if (isObj(rc.runs)) for (const [fid, runs] of Object.entries(rc.runs)) {
        if (fid.startsWith('_') || !Array.isArray(runs)) continue;
        if (!fighters.includes(fid)) { err(RC, `/reach/runs/${esc(fid)}`, 'recipes-reach', `reach.runs names fighter "${fid}", who is not a key of pools`); continue; }
        runs.forEach((r, i) => {
          if (!isObj(r)) return;
          if (Array.isArray(r.blows) && Array.isArray(r.arms) && r.blows.length !== r.arms.length) err(RC, `/reach/runs/${esc(fid)}/${i}/arms`, 'recipes-reach', `arms has ${r.arms.length} entries, but blows has ${r.blows.length}`);
          if (Array.isArray(r.blows) && bolts[fid] && bolts[fid].size) r.blows.forEach((id, j) => { if (typeof id === 'string' && !bolts[fid].has(id)) err(RC, `/reach/runs/${esc(fid)}/${i}/blows/${j}`, 'recipes-reach', `"${id}" is not one of ${fid}'s reach.bolt pieces`); });
        });
      }
      if (isObj(rc.after)) for (const [fid, lists] of Object.entries(rc.after)) {
        if (fid.startsWith('_') || !Array.isArray(lists)) continue;
        if (!fighters.includes(fid)) { err(RC, `/reach/after/${esc(fid)}`, 'recipes-reach', `reach.after names fighter "${fid}", who is not a key of pools`); continue; }
        const n = isObj(rc.runs) && Array.isArray(rc.runs[fid]) ? rc.runs[fid].length : null;
        if (n !== null && lists.length !== n) err(RC, `/reach/after/${esc(fid)}`, 'recipes-reach', `after has ${lists.length} lists, but ${fid} has ${n} runs`);
        if (n !== null) lists.forEach((l, i) => { if (Array.isArray(l)) l.forEach((x, k) => { if (Number.isInteger(x) && x >= n) err(RC, `/reach/after/${esc(fid)}/${i}/${k}`, 'recipes-reach', `run ${x} does not exist (${fid} has ${n})`); }); });
      }
    }
    // a blur pattern's steps [limb, target] are filled from the fighter's blur.base and blur.toward pieces that are not waiting; a step used k times needs k
    const bp = isObj(rec.blurPatterns) ? rec.blurPatterns : {};
    for (const [pname, steps] of Object.entries(bp)) {
      if (pname.startsWith('_') || !Array.isArray(steps)) continue;
      const need = new Map();
      steps.forEach((st, si) => {
        if (!Array.isArray(st) || st.length !== 2) return;
        if (regsE.length && typeof st[1] === 'string' && !regsE.includes(st[1])) err(RC, `/blurPatterns/${esc(pname)}/${si}/1`, 'recipes-blur', `target "${st[1]}" is not a region in sockets.json (${regsE.join(', ')})`);
        const key = `${st[0]}|${st[1]}`;
        if (!need.has(key)) need.set(key, { st, first: si, n: 0 });
        need.get(key).n++;
      });
      const gate = isObj(rec.patternGates) && isObj(rec.patternGates[pname]) ? rec.patternGates[pname] : null;
      const forFighters = gate && Array.isArray(gate.fighters) ? fighters.filter((x) => gate.fighters.includes(x)) : fighters;
      if (prow) for (const { st, first, n } of need.values()) for (const fid of forFighters) {
        const fp = pools[fid];
        const cand = new Map(); for (const e of [].concat(isObj(fp) && Array.isArray(fp['blur.base']) ? fp['blur.base'] : [], isObj(fp) && Array.isArray(fp['blur.toward']) ? fp['blur.toward'] : [])) if (isObj(e) && e.status !== 'waiting') cand.set(e.id, e);
        if (!cand.size) continue;
        const fits = [...cand.keys()].filter((id) => isObj(prow[id]) && (st[0] === 'own' || prow[id].limb === st[0]) && prow[id].target === st[1]).length;
        if (fits < n) err(RC, `/blurPatterns/${esc(pname)}/${first}`, 'recipes-blur', n > 1 ? `step [${st[0]}, ${st[1]}] is used ${n} times in "${pname}" but fighter "${fid}" has ${fits} piece${fits === 1 ? '' : 's'} for it in blur.base and blur.toward` : `step ${first + 1} [${st[0]}, ${st[1]}] has no piece of fighter "${fid}" in blur.base or blur.toward to fill it`);
      }
    }
  }

  // ---- director alchemy: the fighters are roster ids and draw on pools of the recipes ----
  const alch = get('data/director/alchemy.json');
  if (isObj(alch) && isObj(alch.recipes) && isObj(alch.recipes.fighters)) {
    const AL = 'data/director/alchemy.json';
    const rosterAl = get('data/fighters/roster.json');
    const rosterAlIds = Array.isArray(rosterAl) ? rosterAl : isObj(rosterAl) && Array.isArray(rosterAl.order) ? rosterAl.order : null;
    const recAl = get('data/combat/recipes.json');
    const poolKeys = isObj(recAl) && isObj(recAl.pools) ? Object.keys(recAl.pools).filter((k) => !k.startsWith('_')) : null;
    const map = alch.recipes.fighters;
    for (const [rid, pool] of Object.entries(map)) {
      if (rid.startsWith('_')) continue;
      if (rosterAlIds && !rosterAlIds.includes(rid)) err(AL, `/recipes/fighters/${esc(rid)}`, 'alchemy-fighter', `"${rid}" is not in the roster (${rosterAlIds.join(', ')})`);
      if (poolKeys && typeof pool === 'string' && !poolKeys.includes(pool)) err(AL, `/recipes/fighters/${esc(rid)}`, 'alchemy-pool', `"${rid}" draws on pool "${pool}", which is not a key of data/combat/recipes.json pools (${poolKeys.join(', ')})`);
    }
    if (rosterAlIds && poolKeys) for (const rid of rosterAlIds) if (typeof rid === 'string' && !(rid in map) && !poolKeys.includes(rid.toLowerCase())) err(AL, '/recipes/fighters', 'alchemy-pool', `roster id "${rid}" has no entry here and no pool "${rid.toLowerCase()}" in data/combat/recipes.json, so he gets no pieces`, 'warning');
  }

  // ---- director alchemy flow: the thresholds rise and fit under the maximum ----
  const alf = get('data/director/alchemy.json');
  if (isObj(alf) && isObj(alf.flow)) {
    const AF = 'data/director/alchemy.json';
    const fl = alf.flow;
    if (typeof fl.launchAt === 'number' && typeof fl.showcaseAt === 'number' && fl.launchAt > fl.showcaseAt) err(AF, '/flow/launchAt', 'alchemy-flow', `launchAt ${fl.launchAt} is above showcaseAt ${fl.showcaseAt}; the showcase is the flow's top ending`);
    if (isObj(alf.blur) && typeof alf.blur.fullEnderFlow === 'number' && typeof fl.max === 'number' && alf.blur.fullEnderFlow > fl.max) err(AF, '/blur/fullEnderFlow', 'alchemy-flow', `fullEnderFlow ${alf.blur.fullEnderFlow} is above flow.max ${fl.max}, so the blur's full ender never plays`, 'warning');
    for (const k of ['enderAfter', 'launchAt', 'showcaseAt']) if (typeof fl[k] === 'number' && typeof fl.max === 'number' && fl[k] > fl.max) err(AF, `/flow/${k}`, 'alchemy-flow', `${k} ${fl[k]} is above max ${fl.max}, so the flow never reaches it`, 'warning');
  }

  // ---- audio metal reference: the hook sits on hook bars inside the bar; the brass bars are bars of the file ----
  const mref = get('audio/data/metal_ref.json');
  if (isObj(mref) && Array.isArray(mref.bars)) {
    const MR = 'audio/data/metal_ref.json';
    const nb = mref.bars.length;
    if (Array.isArray(mref.hook)) mref.hook.forEach((n, i) => {
      if (!Array.isArray(n) || n.length !== 5) return;
      const [bar, beat, , len] = n;
      if (Number.isInteger(bar) && bar >= nb) err(MR, `/hook/${i}/0`, 'metalref-bar', `hook note ${i} is in bar ${bar}, but the file has ${nb} bars (counted from 0)`);
      else if (Number.isInteger(bar) && isObj(mref.bars[bar]) && mref.bars[bar].kind !== 'hook') err(MR, `/hook/${i}/0`, 'metalref-bar', `hook note ${i} is in bar ${bar}, which is a "${mref.bars[bar].kind}" bar, not a hook bar`, 'warning');
      if (typeof beat === 'number' && typeof len === 'number' && beat + len > 4 + 1e-9) err(MR, `/hook/${i}`, 'metalref-bar', `hook note ${i} runs to beat ${beat + len}, past the end of its 4-beat bar`, 'warning');
    });
    if (Array.isArray(mref.brass_bars)) mref.brass_bars.forEach((b, i) => { if (Number.isInteger(b) && b >= nb) err(MR, `/brass_bars/${i}`, 'metalref-bar', `brass bar ${b} is outside the file's ${nb} bars (counted from 0)`); });
  }

  // ---- audio music loops: a loop ends after it starts and is as long as its bars at the tempo ----
  const lps = get('audio/music/loops.json');
  if (isObj(lps) && isObj(lps.cues)) {
    const LP = 'audio/music/loops.json';
    for (const [cid, c] of Object.entries(lps.cues)) {
      if (cid.startsWith('_') || !isObj(c) || !isObj(c.loop)) continue;
      const lo = c.loop;
      if (Number.isInteger(lo.start) && Number.isInteger(lo.end) && lo.end <= lo.start) err(LP, `/cues/${esc(cid)}/loop/end`, 'loops-order', `loop end ${lo.end} is not after its start ${lo.start}`);
      else if (Number.isInteger(lo.start) && Number.isInteger(lo.end) && Number.isInteger(lo.bars) && typeof c.tempo === 'number' && typeof c.sample_rate === 'number') {
        const want = lo.bars * 4 * 60 / c.tempo * c.sample_rate;
        if (Math.abs((lo.end - lo.start) - want) > want * 0.005) err(LP, `/cues/${esc(cid)}/loop`, 'loops-order', `the loop is ${lo.end - lo.start} samples, but ${lo.bars} bars at ${c.tempo} BPM and ${c.sample_rate} Hz is ${Math.round(want)}; it is off the bar grid`, 'warning');
      }
    }
  }

  // ---- anim super-heavy: the mediums on 12 ticks name key sets that exist; a key set's drive is its path's ----
  {
    const setIds = new Set();
    const keysetFiles = docsFor(/^data\/anim\/waves\/[^/]+\.keysets\.json$/);
    for (const rel of keysetFiles) { const d = get(rel); if (isObj(d) && isObj(d.keysets)) for (const k of Object.keys(d.keysets)) setIds.add(k); }
    const mainKs = get('data/anim/keysets.json');
    if (isObj(mainKs) && isObj(mainKs.keysets)) for (const k of Object.keys(mainKs.keysets)) setIds.add(k);
    const MW = 'data/anim/medium_wind.json';
    const mw = get(MW);
    if (isObj(mw) && setIds.size) {
      const ruleKeys = isObj(mw.rules) ? Object.keys(mw.rules).filter((k) => !k.startsWith('_')) : [];
      const held = new Set(Array.isArray(mw.held_only) ? mw.held_only : []);
      if (isObj(mw.sets)) for (const [id, rule] of Object.entries(mw.sets)) {
        if (id.startsWith('_')) continue;
        if (!setIds.has(id)) err(MW, `/sets/${esc(id)}`, 'medium-wind-set', `"${id}" is a key set of no wave`);
        if (typeof rule === 'string' && ruleKeys.length && !ruleKeys.includes(rule)) err(MW, `/sets/${esc(id)}`, 'medium-wind-set', `"${id}" follows rule "${rule}", which is not a key of rules (${ruleKeys.join(', ')})`);
        if (held.has(id)) err(MW, `/sets/${esc(id)}`, 'medium-wind-set', `"${id}" is in sets and in held_only: a key set is one or the other`);
      }
      if (Array.isArray(mw.held_only)) mw.held_only.forEach((id, i) => { if (typeof id === 'string' && !setIds.has(id)) err(MW, `/held_only/${i}`, 'medium-wind-set', `"${id}" is a key set of no wave`); });
    }
    const parts = get('data/combat/parts.json');
    const drives = isObj(parts) && isObj(parts.strike) && isObj(parts.strike.heavy) && isObj(parts.strike.heavy.drive) ? parts.strike.heavy.drive : null;
    if (drives) for (const rel of keysetFiles) {
      const d = get(rel);
      if (!isObj(d) || !isObj(d.keysets)) continue;
      for (const [id, ks] of Object.entries(d.keysets)) {
        if (!isObj(ks) || typeof ks.drive !== 'string' || typeof ks.path !== 'string' || !isObj(drives[ks.path])) continue;
        if (drives[ks.path].id !== ks.drive) err(rel, `/keysets/${esc(id)}/drive`, 'keyset-drive', `key set "${id}" has drive "${ks.drive}", but Combat's grammar gives a heavy on path "${ks.path}" the drive "${drives[ks.path].id}"`);
      }
    }
  }
  // ---- anim press styles: the squash poses exist, the fighters and bones are real, a carry has a length ----
  const pst = get('data/anim/press_styles.json');
  if (isObj(pst)) {
    const PS = 'data/anim/press_styles.json';
    const allPosesPs = new Set();
    const mainPs = get('data/anim/poses.json');
    if (isObj(mainPs) && isObj(mainPs.poses)) for (const k of Object.keys(mainPs.poses)) allPosesPs.add(k);
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) for (const k of Object.keys(d.poses)) allPosesPs.add(k); }
    const needPosePs = (id, at) => { if (allPosesPs.size && typeof id === 'string' && !allPosesPs.has(id)) err(PS, at, 'pressstyles-pose', `squash pose "${id}" is not in poses.json nor a wave's poses file`); };
    if (isObj(pst.squash_pose)) {
      needPosePs(pst.squash_pose.default, '/squash_pose/default');
      const fgsPs = get('data/anim/fighters.json');
      const fidsPs = isObj(fgsPs) && isObj(fgsPs.fighters) ? Object.keys(fgsPs.fighters).filter((k) => !k.startsWith('_')) : [];
      for (const [fid, pid] of Object.entries(isObj(pst.squash_pose.by_fighter) ? pst.squash_pose.by_fighter : {})) {
        if (fid.startsWith('_')) continue;
        if (fidsPs.length && !fidsPs.includes(fid)) err(PS, `/squash_pose/by_fighter/${esc(fid)}`, 'pressstyles-fighter', `"${fid}" is not a fighter of fighters.json (${fidsPs.join(', ')})`);
        needPosePs(pid, `/squash_pose/by_fighter/${esc(fid)}`);
      }
      const profPs = get('data/anim/profiles.json');
      const bonesPs = isObj(profPs) && isObj(profPs.bone_lag) ? Object.keys(profPs.bone_lag) : [];
      if (bonesPs.length && Array.isArray(pst.squash_pose.bones)) pst.squash_pose.bones.forEach((b, i) => { if (typeof b === 'string' && !bonesPs.includes(b)) err(PS, `/squash_pose/bones/${i}`, 'pressstyles-bone', `bone "${b}" is not in profiles.json bone_lag`); });
    }
    if (isObj(pst.beat) && isObj(pst.beat.grade)) {
      const g = pst.beat.grade;
      for (const [k, pair] of [['hold_ticks', 'a better grade holds the beat at least as long'], ['ghosts', 'a better grade shows at least as many after-images']]) {
        const seq = ['perfect', 'good', 'off'].map((n) => (isObj(g[n]) ? g[n][k] : undefined));
        for (let i = 1; i < seq.length; i++) if (typeof seq[i] === 'number' && typeof seq[i - 1] === 'number' && seq[i] > seq[i - 1]) err(PS, `/beat/grade/${['perfect', 'good', 'off'][i]}/${k}`, 'pressstyles-beat', `${['perfect', 'good', 'off'][i]} ${k} ${seq[i]} is above ${['perfect', 'good', 'off'][i - 1]}'s ${seq[i - 1]}; ${pair}`, 'warning');
      }
    }
    if (isObj(pst.beat) && isObj(pst.beat.charge) && typeof pst.beat.charge.tapped === 'number' && typeof pst.beat.charge.held === 'number' && pst.beat.charge.tapped > pst.beat.charge.held) err(PS, '/beat/charge/tapped', 'pressstyles-beat', `a tapped heavy (${pst.beat.charge.tapped}) loads more than a held one (${pst.beat.charge.held})`, 'warning');
    if (isObj(pst.guard)) {
      needPosePs(pst.guard.pose, '/guard/pose');
      const profG = get('data/anim/profiles.json');
      const bonesG = isObj(profG) && isObj(profG.bone_lag) ? Object.keys(profG.bone_lag) : [];
      if (bonesG.length && Array.isArray(pst.guard.bones)) pst.guard.bones.forEach((bn, i) => { if (typeof bn === 'string' && !(bonesG.includes(bn + '_l') && bonesG.includes(bn + '_r'))) err(PS, `/guard/bones/${i}`, 'pressstyles-bone', `guard bone "${bn}" has no _l and _r pair in profiles.json bone_lag (a guard bone is written without its side)`); });
    }
    if (isObj(pst.strength) && isObj(pst.styles)) {
      for (const [w, sty] of Object.entries(pst.strength)) {
        if (w.startsWith('_') || typeof sty !== 'string') continue;
        if (!(sty in pst.styles) || sty.startsWith('_')) err(PS, `/strength/${w}`, 'pressstyles-strength', `strength "${w}" plays style "${sty}", which is not a key of styles (${Object.keys(pst.styles).filter((k) => !k.startsWith('_')).join(', ')})`);
      }
    }
    for (const [sid, st] of Object.entries(isObj(pst.styles) ? pst.styles : {})) {
      if (sid.startsWith('_') || !isObj(st) || !isObj(st.hold)) continue;
      if (typeof st.hold.from === 'number' && typeof st.hold.to === 'number' && st.hold.from >= st.hold.to) err(PS, `/styles/${esc(sid)}/hold/from`, 'pressstyles-hold', `hold from ${st.hold.from} must be below to ${st.hold.to}`);
      if (isObj(st.hold.pose)) {
        const fgsHold = get('data/anim/fighters.json');
        const fidsHold = isObj(fgsHold) && isObj(fgsHold.fighters) ? Object.keys(fgsHold.fighters).filter((k) => !k.startsWith('_')) : [];
        for (const [fk, pid] of Object.entries(st.hold.pose)) {
          if (fk.startsWith('_')) continue;
          if (fidsHold.length && !fidsHold.includes(fk)) err(PS, `/styles/${esc(sid)}/hold/pose/${esc(fk)}`, 'pressstyles-hold', `hold pose names "${fk}", who is not a fighter of fighters.json (${fidsHold.join(', ')})`);
          if (typeof pid === 'string' && allPosesPs.size && !allPosesPs.has(pid)) err(PS, `/styles/${esc(sid)}/hold/pose/${esc(fk)}`, 'pressstyles-hold', `hold pose "${pid}" is not in poses.json nor a wave's poses`);
        }
      }
    }
    if (isObj(pst.riposte) && isObj(pst.riposte.style) && isObj(pst.styles)) {
      for (const w of ['light', 'heavy']) {
        const sty = pst.riposte.style[w];
        if (typeof sty === 'string' && !(sty in pst.styles)) err(PS, `/riposte/style/${w}`, 'pressstyles-riposte', `riposte style "${sty}" is not a key of styles (${Object.keys(pst.styles).filter((k) => !k.startsWith('_')).join(', ')})`);
      }
    }
    // a style's own squash pose, by fighter (the runs' look): fighters of fighters.json and real poses
    for (const [sid, st] of Object.entries(isObj(pst.styles) ? pst.styles : {})) {
      if (sid.startsWith('_') || !isObj(st) || !isObj(st.squash_pose)) continue;
      const fgsSq = get('data/anim/fighters.json');
      const fidsSq = isObj(fgsSq) && isObj(fgsSq.fighters) ? Object.keys(fgsSq.fighters).filter((k) => !k.startsWith('_')) : [];
      for (const [fk, pid] of Object.entries(st.squash_pose)) {
        if (fk.startsWith('_')) continue;
        if (fidsSq.length && !fidsSq.includes(fk)) err(PS, `/styles/${esc(sid)}/squash_pose/${esc(fk)}`, 'pressstyles-squash', `"${fk}" is not a fighter of fighters.json (${fidsSq.join(', ')})`);
        if (typeof pid === 'string' && allPosesPs.size && !allPosesPs.has(pid)) err(PS, `/styles/${esc(sid)}/squash_pose/${esc(fk)}`, 'pressstyles-squash', `pose "${pid}" is not in poses.json nor a wave's poses`);
      }
    }
    // a fighter's ease (fighters.json): every key is a style of this file
    {
      const fgsEz = get('data/anim/fighters.json');
      if (isObj(fgsEz) && isObj(fgsEz.fighters) && isObj(pst.styles)) for (const [fid, fg] of Object.entries(fgsEz.fighters)) {
        if (fid.startsWith('_') || !isObj(fg) || !isObj(fg.ease)) continue;
        for (const k of Object.keys(fg.ease)) if (!k.startsWith('_') && !(k in pst.styles)) err('data/anim/fighters.json', `/fighters/${esc(fid)}/ease/${esc(k)}`, 'fighters-ease', `ease names "${k}", which is not a style of press_styles.json (${Object.keys(pst.styles).filter((x) => !x.startsWith('_')).join(', ')})`);
      }
    }
    for (const [sid, st] of Object.entries(isObj(pst.styles) ? pst.styles : {})) {
      if (sid.startsWith('_') || !isObj(st) || !isObj(st.set) || !isObj(st.set.pose)) continue;
      const fgsSet = get('data/anim/fighters.json');
      const fidsSet = isObj(fgsSet) && isObj(fgsSet.fighters) ? Object.keys(fgsSet.fighters).filter((k) => !k.startsWith('_')) : [];
      for (const [fk, pid] of Object.entries(st.set.pose)) {
        if (fk.startsWith('_')) continue;
        if (fidsSet.length && !fidsSet.includes(fk)) err(PS, `/styles/${esc(sid)}/set/pose/${esc(fk)}`, 'pressstyles-set', `"${fk}" is not a fighter of fighters.json (${fidsSet.join(', ')})`);
        if (typeof pid === 'string' && allPosesPs.size && !allPosesPs.has(pid)) err(PS, `/styles/${esc(sid)}/set/pose/${esc(fk)}`, 'pressstyles-set', `pose "${pid}" is not in poses.json nor a wave's poses`);
      }
    }
    for (const [sid, st] of Object.entries(isObj(pst.styles) ? pst.styles : {})) {
      if (sid.startsWith('_') || !isObj(st)) continue;
      if (st.carry === true && typeof st.carry_ticks === 'number' && st.carry_ticks === 0) err(PS, `/styles/${esc(sid)}/carry_ticks`, 'pressstyles-carry', `style "${sid}" carries into the next blow, but carry_ticks is 0, so there is no blend`, 'warning');
    }
  }

  // ---- anim tips: the swap rules are for fighters, the re-aims are for key sets and sockets ----
  const tipsD = get('data/anim/tips.json');
  if (isObj(tipsD)) {
    const TP = 'data/anim/tips.json';
    const fgsT = get('data/anim/fighters.json');
    const fidsT = isObj(fgsT) && isObj(fgsT.fighters) ? Object.keys(fgsT.fighters).filter((k) => !k.startsWith('_')) : [];
    if (fidsT.length && isObj(tipsD.swap)) for (const fid of Object.keys(tipsD.swap)) if (!fid.startsWith('_') && !fidsT.includes(fid)) err(TP, `/swap/${esc(fid)}`, 'tips-fighter', `swap rule for "${fid}", who is not a fighter of fighters.json (${fidsT.join(', ')})`);
    const sockT = get('data/anim/sockets.json');
    const regsT = isObj(sockT) && isObj(sockT.regions) ? Object.keys(sockT.regions).filter((k) => !k.startsWith('_')) : [];
    const keysetsT = new Set();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.keysets\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.keysets)) for (const k of Object.keys(d.keysets)) keysetsT.add(k); }
    const mainKs = get('data/anim/keysets.json');
    if (isObj(mainKs) && isObj(mainKs.keysets)) for (const k of Object.keys(mainKs.keysets)) keysetsT.add(k);
    if (isObj(tipsD.reaim)) for (const [ks, r] of Object.entries(tipsD.reaim)) {
      if (ks.startsWith('_') || !isObj(r)) continue;
      const at = `/reaim/${esc(ks)}`;
      if (keysetsT.size && !keysetsT.has(ks)) err(TP, at, 'tips-keyset', `re-aim for "${ks}", which is a key set of no keysets file`);
      const ok = Array.isArray(r.ok) ? r.ok : [];
      const edge = Array.isArray(r.edge) ? r.edge : [];
      if (regsT.length) for (const [k, list] of [['own', typeof r.own === 'string' ? [r.own] : []], ['ok', ok], ['edge', edge]]) list.forEach((tg, i) => { if (typeof tg === 'string' && !regsT.includes(tg)) err(TP, k === 'own' ? `${at}/own` : `${at}/${k}/${i}`, 'tips-socket', `"${tg}" is not a region of sockets.json (${regsT.join(', ')})`); });
      if (typeof r.own === 'string') {
        if (ok.includes(r.own)) err(TP, `${at}/ok/${ok.indexOf(r.own)}`, 'tips-socket', `the key set's own socket "${r.own}" is listed as a re-aim target`);
        if (edge.includes(r.own)) err(TP, `${at}/edge/${edge.indexOf(r.own)}`, 'tips-socket', `the key set's own socket "${r.own}" is listed as a re-aim target`);
      }
      ok.forEach((tg, i) => { if (edge.includes(tg)) err(TP, `${at}/ok/${i}`, 'tips-socket', `"${tg}" is in both ok and edge`); });
    }
  }

  // ---- anim zip: the phases have ticks, the pose names resolve, the pose ids are poses, the fighters are real ----
  const zip = get('data/anim/zip.json');
  if (isObj(zip)) {
    const ZP = 'data/anim/zip.json';
    const allPosesZ = new Set();
    const mainZ = get('data/anim/poses.json');
    if (isObj(mainZ) && isObj(mainZ.poses)) for (const k of Object.keys(mainZ.poses)) allPosesZ.add(k);
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) for (const k of Object.keys(d.poses)) allPosesZ.add(k); }
    const blocks = isObj(zip.poses) ? Object.entries(zip.poses).filter(([k, v]) => !k.startsWith('_') && isObj(v)) : [];
    const fgsZ = get('data/anim/fighters.json');
    const fidsZ = isObj(fgsZ) && isObj(fgsZ.fighters) ? Object.keys(fgsZ.fighters).filter((k) => !k.startsWith('_')) : [];
    for (const [bk, blk] of blocks) {
      if (fidsZ.length && bk !== 'default' && bk !== 'shared' && !fidsZ.includes(bk)) err(ZP, `/poses/${esc(bk)}`, 'zip-fighter', `poses for "${bk}", which is neither a fighter of fighters.json (${fidsZ.join(', ')}), default nor shared`);
      if (allPosesZ.size) for (const [name, pid] of Object.entries(blk)) if (!name.startsWith('_') && typeof pid === 'string' && !allPosesZ.has(pid)) err(ZP, `/poses/${esc(bk)}/${esc(name)}`, 'zip-pose', `pose "${pid}" is not in poses.json nor a wave's poses file`);
    }
    // the names a reading uses resolve in the default or shared block; a fighter block has every name the default has
    const resolvable = new Set();
    for (const [bk, blk] of blocks) if (bk === 'default' || bk === 'shared') for (const n of Object.keys(blk)) if (!n.startsWith('_')) resolvable.add(n);
    if (blocks.length && isObj(zip.readings)) for (const [rk, r] of Object.entries(zip.readings)) {
      if (rk.startsWith('_') || !isObj(r)) continue;
      for (const k of ['tell_pose', 'travel_pose', 'hold_pose', 'held_pose', 'throw_pose']) if (typeof r[k] === 'string' && r[k] !== '' && !resolvable.has(r[k])) err(ZP, `/readings/${esc(rk)}/${k}`, 'zip-name', `reading "${rk}" uses pose name "${r[k]}", which is in neither the default nor the shared poses block`);
      if (typeof r.hits === 'number' && r.hits > 0 && r.hd === 0) err(ZP, `/readings/${esc(rk)}/hd`, 'zip-phase', `reading "${rk}" has ${r.hits} blows of 0 ticks each`);
      if (typeof r.hold_pose === 'string' && r.held_pose === undefined) err(ZP, `/readings/${esc(rk)}`, 'zip-phase', `reading "${rk}" has a hold pose but no held pose for the one it carries`, 'warning');
    }
    const entryNames = new Set();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.entrymap\.json$/)) { const d = get(rel); if (isObj(d) && Array.isArray(d.entries)) for (const r of d.entries) if (isObj(r) && typeof r.name === 'string') entryNames.add(r.name); }
    const needEntry = (n, at) => { if (entryNames.size && typeof n === 'string' && !entryNames.has(n)) err(ZP, at, 'zip-entry', `"${n}" is the name of no entrymap row (${[...entryNames].join(', ')})`); };
    if (isObj(zip.readings)) for (const [rk, r] of Object.entries(zip.readings)) if (!rk.startsWith('_') && isObj(r)) { needEntry(r.entry_in, `/readings/${esc(rk)}/entry_in`); needEntry(r.entry_out, `/readings/${esc(rk)}/entry_out`); }
    if (isObj(zip.pass)) { needEntry(zip.pass.over, '/pass/over'); needEntry(zip.pass.round, '/pass/round'); needEntry(zip.pass.under, '/pass/under'); }
    if (isObj(zip.dropped) && isObj(zip.dropped.tech)) {
      const known = new Set();
      const mainP = get('data/anim/poses.json');
      if (isObj(mainP) && isObj(mainP.poses)) Object.keys(mainP.poses).forEach((k) => known.add(k));
      for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.poses\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.poses)) Object.keys(d.poses).forEach((k) => known.add(k)); }
      for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.sequences\.json$/)) { const d = get(rel); if (isObj(d) && isObj(d.sequences)) Object.keys(d.sequences).forEach((k) => known.add(k)); }
      if (known.size) for (const [w, id] of Object.entries(zip.dropped.tech)) if (!w.startsWith('_') && typeof id === 'string' && !known.has(id)) err(ZP, `/dropped/tech/${esc(w)}`, 'zip-dropped', `"${id}" is neither a pose nor a sequence of data/anim`);
    }
    const def = blocks.find(([k]) => k === 'default');
    if (def) for (const [bk, blk] of blocks) if (bk !== 'default' && bk !== 'shared') for (const n of Object.keys(def[1])) if (!n.startsWith('_') && !(n in blk)) err(ZP, `/poses/${esc(bk)}`, 'zip-name', `fighter "${bk}" has no pose for "${n}", which the default block has`, 'warning');
  }

  // ---- biomes stages: the health thresholds strictly fall ----
  const stg = get('data/biomes/stages.json');
  if (isObj(stg) && Array.isArray(stg.hpAt)) for (let i = 1; i < stg.hpAt.length; i++) {
    if (typeof stg.hpAt[i] === 'number' && typeof stg.hpAt[i - 1] === 'number' && stg.hpAt[i] >= stg.hpAt[i - 1]) err('data/biomes/stages.json', `/hpAt/${i}`, 'stages-order', `hpAt[${i}] ${stg.hpAt[i]} is not below hpAt[${i - 1}] ${stg.hpAt[i - 1]}; the thresholds must strictly fall`);
  }

  // ---- fighter ladder: the beam tables never decrease with the tier ----
  for (const rel of docsFor(/^data\/fighters\/[^/]+\/ladder\.json$/)) {
    const lad = get(rel);
    const rs = isObj(lad) && isObj(lad.reach) ? lad.reach.structure : undefined;
    if (Array.isArray(rs)) for (let i = 1; i < rs.length; i++) if (typeof rs[i] === 'number' && typeof rs[i - 1] === 'number' && rs[i] < rs[i - 1]) err(rel, '/reach/structure/' + i, 'ladder-reach-order', 'structure reach falls from ' + rs[i - 1] + ' to ' + rs[i] + ' at tier ' + (i + 1) + '; it must not fall with the tier', 'warning');
    const bm = isObj(lad) ? lad.beam : undefined;
    if (!isObj(bm)) continue;
    for (const key of ['levelCapShare', 'overshoot']) {
      const arr = bm[key];
      if (!Array.isArray(arr)) continue;
      for (let i = 1; i < arr.length; i++) {
        if (typeof arr[i] === 'number' && typeof arr[i - 1] === 'number' && arr[i] < arr[i - 1]) err(rel, '/beam/' + key + '/' + i, 'ladder-beam-order', key + ' falls from ' + arr[i - 1] + ' to ' + arr[i] + ' at tier ' + (i + 1) + '; it must not decrease with the tier');
      }
    }
  }

  // ---- fighter meters ----
  for (const rel of [...docsFor(/^data\/fighters\/[^/]+\/meters\.json$/)]) {
    const doc = get(rel);
    if (!isObj(doc) || !isObj(doc.meters)) continue;
    for (const [name, m] of Object.entries(doc.meters)) {
      if (!isObj(m) || !Array.isArray(m.range) || m.range.length !== 2) continue;
      const at = '/meters/' + esc(name);
      if (!(m.range[0] < m.range[1])) err(rel, at + '/range', 'meter-range', 'range ' + JSON.stringify(m.range) + ' must run from low to high');
      if (typeof m.start === 'number' && (m.start < m.range[0] || m.start > m.range[1])) err(rel, at + '/start', 'meter-range', 'start ' + m.start + ' is outside the range ' + JSON.stringify(m.range));
    }
  }

  // ---- fight mood ----
  const mood = get(MOOD);
  if (isObj(mood)) {
    const bd = isObj(mood.bands) ? mood.bands : {};
    if (Number.isInteger(bd.tense) && Number.isInteger(bd.frenzied) && bd.tense >= bd.frenzied) err(MOOD, '/bands/frenzied', 'mood-bands', 'frenzied ' + bd.frenzied + ' must be above tense ' + bd.tense);
    if (Number.isInteger(mood.range)) {
      for (const k of ['tense', 'frenzied']) if (Number.isInteger(bd[k]) && bd[k] > mood.range) err(MOOD, '/bands/' + k, 'mood-bands', k + ' ' + bd[k] + ' is above the range ' + mood.range);
    }
    if (Array.isArray(mood.actFloors)) {
      if (isObj(mood.act) && Number.isInteger(mood.act.max) && mood.actFloors.length !== mood.act.max) err(MOOD, '/actFloors', 'mood-acts', 'actFloors has ' + mood.actFloors.length + ' entries, but act.max is ' + mood.act.max + ' (one floor per act)');
      mood.actFloors.forEach((v, i) => {
        if (i > 0 && Number.isInteger(v) && Number.isInteger(mood.actFloors[i - 1]) && v <= mood.actFloors[i - 1]) err(MOOD, '/actFloors/' + i, 'mood-acts', 'act floor ' + v + ' must be above the previous ' + mood.actFloors[i - 1]);
        if (Number.isInteger(v) && Number.isInteger(mood.range) && v > mood.range) err(MOOD, '/actFloors/' + i, 'mood-acts', 'act floor ' + v + ' is above the range ' + mood.range);
      });
      if (Number.isInteger(mood.actFloors[0]) && mood.actFloors[0] !== 0) err(MOOD, '/actFloors/0', 'mood-acts', 'the first act starts at 0');
    }
    if (isObj(mood.aggression) && Number.isInteger(mood.aggression.base) && Number.isInteger(mood.aggression.max) && mood.aggression.max < mood.aggression.base) err(MOOD, '/aggression/max', 'mood-aggression', 'max ' + mood.aggression.max + ' is below base ' + mood.aggression.base);
  }
  // ---- fight style ----
  const style = get(STYLE);
  if (isObj(style) && isObj(style.labels)) {
    const labels = plainKeys(style.labels);
    if (Array.isArray(style.priority)) {
      style.priority.forEach((n, i) => { if (!labels.includes(n)) err(STYLE, `/priority/${i}`, 'style-priority', `priority names "${n}", which is not in labels`); });
      for (const n of labels) if (!style.priority.includes(n)) err(STYLE, `/labels/${esc(n)}`, 'style-priority', `label "${n}" is not in priority, so it can never win a tie`);
    }
    for (const [name, l] of Object.entries(style.labels)) {
      if (name.startsWith('_') || !isObj(l)) continue;
      const at = `/labels/${esc(name)}`;
      if (Number.isInteger(l.enterPct) && Number.isInteger(l.leavePct) && l.leavePct >= l.enterPct) err(STYLE, `${at}/leavePct`, 'style-hysteresis', `leavePct ${l.leavePct} must be below enterPct ${l.enterPct} (otherwise the label flickers)`);
      for (const k of ['enterHoldS', 'leaveHoldS']) {
        if (Number.isInteger(l[k]) && Number.isInteger(style.windowS) && l[k] > style.windowS) err(STYLE, `${at}/${k}`, 'style-window', `${k} ${l[k]} s is longer than the ${style.windowS} s window`);
      }
      if (typeof l.measure === 'string') {
        for (const id of l.measure.match(/[A-Za-z][A-Za-z0-9]*/g) || []) {
          if (!MEASURES.has(id)) err(STYLE, `${at}/measure`, 'style-measure', `"${id}" in the measure is not a known counter (${[...MEASURES].join(', ')})`);
        }
      }
    }
    if (Number.isInteger(style.minWindowFillS) && Number.isInteger(style.windowS) && style.minWindowFillS > style.windowS) err(STYLE, '/minWindowFillS', 'style-window', `minWindowFillS ${style.minWindowFillS} is longer than windowS ${style.windowS}`);
  }
}

module.exports = { xrefFight };
