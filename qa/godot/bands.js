// Band checks for the GDScript sim: docs/design/balance-targets.md turned into pass/fail rows over QA records
// (qa/godot/records.gd). Pure functions over records; no Godot here. Statuses:
//   PASS / FAIL   measured against a band from balance-targets.md
//   INFO          measured, no band (context for a nearby row)
//   PENDING       needs something the sim does not have yet (a slice, an event, a probe); the row says what
// Pass rule for a rate (balance-targets "How to measure"): the point estimate is inside the band AND the 95% interval
// lies inside the band widened by 2 points each side. For a mean or a median, the point estimate is inside the band.
const S = require('../../prototype/tools/stats');
const { SEG } = require('../../prototype/tools/match-runner');

const PLANET = {};                                                  // share of the planet's circumference per biome
for (const [a, b, name] of SEG) PLANET[name] = (PLANET[name] || 0) + (b - a) / 9600;
const sum = S.sum, mean = S.mean;
const total = o => sum(Object.values(o));
const melee = r => total(r.melee);
const median = a => { const s = a.slice().sort((x, y) => x - y); return S.quantile(s, 0.5); };
const q = (a, p) => S.quantile(a.slice().sort((x, y) => x - y), p);

const fmt = { pct: v => (v * 100).toFixed(1) + '%', num: v => (Math.abs(v) >= 100 ? v.toFixed(0) : v.toFixed(2)), s: v => v.toFixed(1) + ' s', pts: v => (v >= 0 ? '+' : '') + (v * 100).toFixed(1) + ' pts' };
const bandText = (lo, hi, f) => (lo === -Infinity ? `at most ${f(hi)}` : hi === Infinity ? `at least ${f(lo)}` : `${f(lo)} to ${f(hi)}`);

class Rows {
  constructor() { this.rows = []; }
  add(r) { this.rows.push(r); return this; }
  // A rate with a Wilson or clustered interval: value in band and interval inside the band widened by 2 points.
  rate(id, ref, what, { v, ci, lo = -Infinity, hi = Infinity, unit = 'pct', note = '' }) {
    const f = fmt[unit], w = unit === 'pct' || unit === 'pts' ? 0.02 : 0;
    const okPoint = v >= lo && v <= hi, okCi = ci ? ci[0] >= lo - w && ci[1] <= hi + w : true;
    return this.add({ id, ref, what, status: okPoint && okCi ? 'PASS' : 'FAIL', value: f(v) + (ci ? ` [${f(ci[0])}, ${f(ci[1])}]` : ''), band: bandText(lo, hi, f), note: note || (okPoint && !okCi ? 'point inside the band, interval outside the widened band' : '') });
  }
  // A mean or median: point estimate only.
  point(id, ref, what, { v, lo = -Infinity, hi = Infinity, unit = 'num', note = '' }) {
    if (!Number.isFinite(v)) return this.pending(id, ref, what, 'no data');
    const f = fmt[unit];
    return this.add({ id, ref, what, status: v >= lo && v <= hi ? 'PASS' : 'FAIL', value: f(v), band: bandText(lo, hi, f), note });
  }
  info(id, ref, what, value, note = '') { return this.add({ id, ref, what, status: 'INFO', value, band: '', note }); }
  pending(id, ref, what, needs) { return this.add({ id, ref, what, status: 'PENDING', value: '', band: '', note: needs }); }
}

const wl = (k, n) => S.wilson(k, n);
const decided = recs => recs.filter(r => !r.timeout);
const p1Wins = recs => decided(recs).filter(r => r.winner === 0).length;

// The Protagonist's win rate over both slots (default: the Protagonist in P1, swap: the Protagonist in P2).
function protagonistRate(A) {
  const d = decided(A.default), s = decided(A.swap);
  const k = d.filter(r => r.winner === 0).length + s.filter(r => r.winner === 1).length, n = d.length + s.length;
  return { v: k / n, ci: wl(k, n), k, n };
}
// Slot and spawn effects in a mirror, from the arm and its -flip: P1 win = 0.5 + slot +- spawn.
function mirrorEffects(A, arm) {
  const a = A[arm], b = A[arm + '-flip'];
  const pa = p1Wins(a) / decided(a).length, pb = p1Wins(b) / decided(b).length;
  const va = pa * (1 - pa) / decided(a).length, vb = pb * (1 - pb) / decided(b).length, se = Math.sqrt(va + vb) / 2;
  return { slot: (pa + pb) / 2 - 0.5, spawn: (pa - pb) / 2, se };
}

// Event types that share a prefix with a future hazard family but are not it: hazard_telegraph is a warning the director sends today.
const IGNORED = new Set(['hazard_telegraph']);
// hasEvent: does any record carry an fx event of this type? A trailing * matches a prefix.
function hasEvent(A, pattern) {
  const pre = pattern.endsWith('*') ? pattern.slice(0, -1) : null;
  for (const recs of Object.values(A)) for (const r of recs) for (const t of Object.keys(r.fxCounts || {})) if (pre !== null ? t.startsWith(pre) && !IGNORED.has(t) : t === pattern) return true;
  return false;
}

const SCALES = {
  testbed: { len: { mean: [40, 70], p90: 100 }, tier3: 0.70, tier4: 0.25, civ: [25, 50], worst: 65, civ90: 0.07, bleed: 40, structRow1: [20, 40] },
  game: { len: { median: [360, 480], p10: 300, p90: 660 }, tier3: 0.70, tier4: 0.60, civ: [12, 30], worst: 55, civ90: 0.10, bleed: 4, structRow1: [25, 50] },
};

function evaluate(A, { scale = 'testbed', cap = 900 } = {}) {   // cap is the match cap in sim seconds
  const R = new Rows(), sc = SCALES[scale];
  const arms = Object.keys(A), D = A.default, have = (...n) => n.every(x => A[x] && A[x].length);
  const capSec = cap;

  // ---- 1. win rate
  if (have('default', 'swap')) {
    const k = protagonistRate(A);
    R.rate('1.protagonist', '§1', 'Protagonist win rate, averaged over both slots (1v1 pairing)', { v: k.v, ci: k.ci, lo: 0.45, hi: 0.55, note: `${k.k} of ${k.n} decided matches` });
    R.rate('9.protagonist42', '§9', 'The Protagonist at least 42% (the placeholder-balance target from slice S0)', { v: k.v, ci: k.ci, lo: 0.42, hi: 1, note: 'the 45 to 55% band applies to the real roster' });
  } else R.pending('1.protagonist', '§1', 'Protagonist win rate over both slots', 'needs arms default and swap');
  for (const m of ['mirror-villain', 'mirror-hero']) {
    if (have(m, m + '-flip')) {
      const e = mirrorEffects(A, m);
      R.rate(`1.${m}.slot`, '§1', `${m}: slot effect within ±3 points`, { v: e.slot, ci: [e.slot - 1.96 * e.se, e.slot + 1.96 * e.se], lo: -0.03, hi: 0.03, unit: 'pts' });
      R.rate(`1.${m}.spawn`, '§1', `${m}: spawn-side effect within ±3 points`, { v: e.spawn, ci: [e.spawn - 1.96 * e.se, e.spawn + 1.96 * e.se], lo: -0.03, hi: 0.03, unit: 'pts' });
    } else R.pending(`1.${m}`, '§1', `${m} slot and spawn effects`, `needs arms ${m} and ${m}-flip`);
  }

  // ---- 2. match length
  if (D) {
    const lens = D.map(r => r.koAt), to = D.filter(r => r.timeout).length / D.length;
    if (scale === 'testbed') {
      R.point('2.len.mean', '§2', 'Match length to the KO, mean (P2 testbed)', { v: mean(lens), lo: sc.len.mean[0], hi: sc.len.mean[1], unit: 's' });
      R.point('2.len.p90', '§2', 'Match length, 90th percentile', { v: q(lens, 0.9), hi: sc.len.p90, unit: 's' });
    } else {
      R.point('2.len.median', '§2', 'Match length median (game, 1v1)', { v: median(lens), lo: sc.len.median[0], hi: sc.len.median[1], unit: 's' });
      R.point('2.len.p10', '§2', 'Match length, 10th percentile', { v: q(lens, 0.1), lo: sc.len.p10, unit: 's' });
      R.point('2.len.p90', '§2', 'Match length, 90th percentile', { v: q(lens, 0.9), hi: sc.len.p90, unit: 's' });
    }
    R.rate('2.timeouts', '§2', `Timeouts at the ${capSec} s cap`, { v: to, ci: wl(D.filter(r => r.timeout).length, D.length), hi: 0.01 });
  }

  // ---- 3. escalation
  if (D) {
    const t = n => D.filter(r => Math.max(...r.maxTier) >= n);
    R.rate('3.tier3', '§3', 'A fighter reaches tier 3 before the KO', { v: t(3).length / D.length, ci: wl(t(3).length, D.length), lo: sc.tier3 });
    R.rate('3.tier4', '§3', 'A fighter reaches tier 4 before the KO', { v: t(4).length / D.length, ci: wl(t(4).length, D.length), lo: sc.tier4 });
    R.pending('3.transform', '§3', 'First transformation timing; the last 60 s has a clash or finisher', 'game scale: needs transformations (roster) and finishers (S2)');
  }

  // ---- 4. collateral
  if (D) {
    // Game Design 2026-11-02 and Legal RL-244: the 12 to 30% band is of the people in the places the fight reached, never of a whole planet. On a whole ring (field world, cols 4800 or more) the share of all people is information only, reported every read;
    // the slices' band stands for RL-232's read until Legal confirms the new denominator, and "places reached" needs a stated test in data before that read (the row below waits for it). Never tune toward the share.
    const wholeRing = D.length > 0 && D.every(r => r.ring && (r.ring.gen >= 3 || r.ring.cols >= 4800));
    if (wholeRing) {
      R.info('4.civ.mean', '§4', 'Civilians lost at the KO, mean share of ALL the people on the planet (whole ring: information only, RL-244)', mean(D.map(r => r.civPct)).toFixed(2) + '%', 'report every read; a toll above the highest slice-era toll for the tier, or one climbing tour to tour at equal tier, goes to Legal');
      const wr = D.filter(r => Number.isFinite(r.reachedPct));
      const tierOf = r => Math.max(...(r.maxTier || [0]));
      const planetsOver = D.filter(r => (r.nFarPlaces || 0) > 62).length;
      if (!wr.length) R.pending('4.civ.reached', '§4', 'Civilians lost, share of the people in the places the fight reached (12 to 30%; RL-245)', 'the records carry no reachedPct: the places-reached park (World) is not in this build');
      else if (!wr.every(r => r.farPeople)) R.info('4.civ.reached', '§4', 'Civilians lost in the places reached: farPeople is OFF, so this is not a new-denominator read (RL-245)', mean(wr.map(r => r.reachedPct)).toFixed(2) + '%', 'turn plans.farPeople on in data/biomes/field.json before the read');
      else {
        const mp = mean(wr.map(r => r.reachedPct)), old = mean(wr.map(r => r.civPct)), who = mean(wr.map(r => (r.wholeLost / Math.max(1, r.wholePop)) * 100));
        const byTier = [1, 2, 3, 4].map(t => { const g = wr.filter(r => tierOf(r) === t); return g.length ? `t${t} ${mean(g.map(r => (r.wholeLost / Math.max(1, r.wholePop)) * 100)).toFixed(2)}% (${g.length})` : null; }).filter(Boolean).join(', ');
        const half = Math.floor(wr.length / 2), w1 = mean(wr.slice(0, half).map(r => (r.wholeLost / Math.max(1, r.wholePop)) * 100)), w2 = mean(wr.slice(half).map(r => (r.wholeLost / Math.max(1, r.wholePop)) * 100));
        R.point('4.civ.reached', '§4', 'Civilians lost, share of the people in the places the fight reached (12 to 30%; a test result, never a target; RL-245, farPeople on)', { v: mp, lo: 12, hi: 30, unit: 'num', note: `%; the old figure beside it (share of the first ring or slice, civPct): ${old.toFixed(2)}%; whole-planet total (information): ${who.toFixed(2)}%, first half of the batch ${w1.toFixed(2)}% against second half ${w2.toFixed(2)}%, by tier ${byTier}; places reached a match ${mean(wr.map(r => r.nReachedPlaces || 0)).toFixed(1)} of ${mean(wr.map(r => r.nPlaces || 0)).toFixed(1)}; planets with more than 62 far places: ${planetsOver}` });
      }
    } else R.point('4.civ.mean', '§4', 'Civilians lost at the KO, mean, default arm (slices: the band of the people in the places reached stands until Legal confirms the denominator)', { v: mean(D.map(r => r.civPct)), lo: sc.civ[0], hi: sc.civ[1], unit: 'num', note: '%' });
    const armMeans = arms.filter(a => !a.endsWith('-flip')).map(a => [a, mean(A[a].map(r => r.civPct))]);
    const worst = armMeans.reduce((x, y) => (y[1] > x[1] ? y : x));
    R.point('4.civ.worst', '§4', `Worst pairing's mean civilians lost (${worst[0]})`, { v: worst[1], hi: sc.worst, unit: 'num', note: '%' });
    for (const a of arms.filter(a => !a.endsWith('-flip'))) {
      const c = A[a].filter(r => r.civPct >= 90).length;
      R.rate(`4.civ90.${a}`, '§4', `Matches losing 90% or more of civilians (${a})`, { v: c / A[a].length, ci: wl(c, A[a].length), hi: sc.civ90 });
    }
    const bleed = recs => sum(recs.map(r => r.lowCas / r.pop0)) / (sum(recs.map(r => r.lowSec)) / 60) * 100;   // % of the population per minute, pooled over matches
    R.point('4.bleed', '§4', 'Low-tier bleed: civilians lost per minute while both fighters are at tier 2 or below, % of population (default arm)', { v: bleed(D), hi: sc.bleed, unit: 'num', note: `${(sum(D.map(r => r.lowSec)) / 60 / D.length).toFixed(1)} min at low tier per match; includes every source the sim has` });
    const row1 = D.map(r => (r.rows && r.rows['1'] ? r.rows['1'].lost / r.rows['1'].n : NaN));
    R.point('4.struct.row1', '§4', 'Structures lost at the KO, mean share of row-1 (front-row) structures', { v: mean(row1) * 100, lo: sc.structRow1[0], hi: sc.structRow1[1], unit: 'num', note: '%' });
    const rowKeys = new Set(D.flatMap(r => Object.keys(r.rows || {})));
    if (rowKeys.size > 1) {
      const all = D.map(r => sum(Object.values(r.rows).map(x => x.lost)) / sum(Object.values(r.rows).map(x => x.n)));
      R.info('4.struct.all', '§4', 'Structures lost, all rows (watch metric, not a gate; §21 band 15 to 40%)', (mean(all) * 100).toFixed(1) + '%', `rows ${[...rowKeys].sort().join(', ')}`);
      for (const k of [...rowKeys].sort()) R.info(`4.struct.row${k}`, '§4', `Structures lost, row ${k}`, (mean(D.map(r => (r.rows[k] ? r.rows[k].lost / r.rows[k].n : NaN)).filter(Number.isFinite)) * 100).toFixed(1) + '%');
      // the wrecked stat (World's staged destruction): buildings at stage 3 or 4 at the KO; -1 in a record means WorldStructures.stage does not exist yet
      const wr = D.filter(r => r.wrecked !== undefined && r.wrecked >= 0);
      if (wr.length) {
        R.info('4.struct.wrecked', '§4', 'Structures wrecked at the KO (stage 3 or 4), all rows, mean share (default arm)', (mean(wr.map(r => r.wrecked / r.nStructs)) * 100).toFixed(1) + '%', `${wr.length} matches`);
        const wrk = new Set(); for (const r of wr) for (const k of Object.keys(r.wreckedRows || {})) wrk.add(k);
        for (const k of [...wrk].sort()) R.info(`4.struct.wrecked.row${k}`, '§4', `Structures wrecked at the KO, row ${k}`, (mean(wr.map(r => (r.wreckedRows[k] ? r.wreckedRows[k].wrecked / r.wreckedRows[k].n : NaN)).filter(Number.isFinite)) * 100).toFixed(1) + '%');
      } else R.pending('4.struct.wrecked', '§4', 'Structures wrecked at the KO (stage 3 or 4)', 'pending World stages slice: WorldStructures.stage(b) does not exist in this build');
    } else R.pending('4.struct.rows', '§4', 'Structures lost split by row, all-rows watch metric', 'the sim has one row of buildings (docs/world/buildings-in-depth.md); the split appears once buildings carry a row');
    R.pending('4.cyborg', '§4', 'Civilians left at 4:00: at least 25% alive in at least 80% of matches', 'game scale: needs 7-minute matches (Wounds S2)');
  }

  // ---- 4b. casualty ramp and ceiling (measured today as the share of matches that would break them; tested once World builds them)
  if (D && D[0].casTimeline) {
    const BUDGET = [0, 0.02, 0.04, 0.08, 0.15], CEIL = [0, 0.10, 0.30, 0.60, 0.90];
    const viol = recs => {
      let roll = 0, ceil = 0;
      for (const r of recs) {
        const tl = r.casTimeline; let rv = false, cv = false, maxTier = 1;
        for (let i = 0; i < tl.length; i++) {
          maxTier = Math.max(maxTier, tl[i][2]);
          const j = tl.findIndex(x => x[0] >= tl[i][0] - 60), back = j >= 0 && tl[i][0] >= 60 ? tl[j][1] : 0;
          if (tl[i][1] - back > BUDGET[tl[i][2]] + 1e-9) rv = true;
          if (tl[i][1] > CEIL[maxTier] + 1e-9) cv = true;
        }
        if (rv) roll++; if (cv) ceil++;
      }
      return { roll: roll / recs.length, ceil: ceil / recs.length };
    };
    const v = viol(D);
    R.info('4b.rolling', '§4b', 'Matches with a 60 s window over the tier budget (2%, 4%, 8%, 15%): what the ramp will have to change (default arm)', fmt.pct(v.roll), 'the rolling-window test is pending the ramp World is building (skeleton C1)');
    R.info('4b.ceiling', '§4b', 'Matches over the cumulative ceiling (10%, 30%, 60%, 90% by highest tier so far) (default arm)', fmt.pct(v.ceil), 'the ceiling test is pending the cap World is building (skeleton C2)');
    const cb = [1, 2, 3, 4].map(t => sum(D.map(r => r.casByTier[t] / r.pop0)));
    const ct = sum(cb);
    R.info('4b.split', '§4b', 'Per-tier split of casualties by the higher tier when they happened (default arm)', [1, 2, 3, 4].map((t, i) => `tier ${t} ${(cb[i] / ct * 100).toFixed(0)}%`).join(', '), 'skeleton C3 bands it once the ramp exists');
  }

  // ---- 5. launch variety and 5b brunts
  for (const a of arms.filter(x => !x.endsWith('-flip'))) {
    const recs = A[a], names = [...new Set(recs.flatMap(r => Object.keys(r.launches)))];
    const shares = names.map(n => [n, S.clusterShare(recs, r => r.launches[n] || 0, r => total(r.launches))]).sort((x, y) => y[1].p - x[1].p);
    if (!shares.length) continue;
    const top = shares[0];
    R.rate(`5.cap.${a}`, '§5', `No launch type above 45% (${a}): largest is ${top[0]}`, { v: top[1].p, ci: [top[1].ci[0], top[1].ci[1]], hi: 0.45, note: 'match-clustered upper bound must be at most 47% (M1b re-banding, balance-targets 18)' });
    R.add({ id: `5.cap.${a}.upper`, ref: '§5', what: `Largest launch type's clustered upper bound at most 47% (${a})`, status: top[1].ci[1] <= 0.47 ? 'PASS' : 'FAIL', value: fmt.pct(top[1].ci[1]), band: 'at most 47.0%', note: '' });
  }
  if (D) {
    const names = [...new Set(D.flatMap(r => Object.keys(r.launches)))];
    const n5 = names.filter(n => S.clusterShare(D, r => r.launches[n] || 0, r => total(r.launches)).p >= 0.05).length;
    R.point('5.floor', '§5', 'At least 4 launch types at or above 5% (default arm)', { v: n5, lo: 4, unit: 'num' });
    const isBrunt = n => /BUILDING|BRUNT/.test(n);
    const brunt = r => sum(Object.entries(r.launches).filter(([n]) => isBrunt(n)).map(([, v]) => v));
    const bs = S.clusterShare(D, brunt, r => total(r.launches));
    R.rate('5b.share', '§5b', 'Share of all planner launches that are building brunts (4 to 15%; was 4 to 10% until 2026-10-17, buildings.md section 4)', { v: bs.p, ci: bs.ci, lo: 0.04, hi: 0.15 });
    const perMin = recs => sum(recs.map(brunt)) / (sum(recs.map(r => r.koAt)) / 60);   // brunts per minute of match, pooled
    R.point('5b.perMin', '§5b', 'Brunts per minute (0.3 to 1.0, game-scale band; re-based at M1b)', { v: perMin(D), lo: 0.3, hi: 1.0 });
    // M1b re-banding (balance-targets 18): both placeholders run at planner care 0, so the mirror brunt rows are retired on the testbed; they return with the roster's per-fighter care
    R.info('5b.mirrors', '§5b', 'Villain and hero mirror brunt rows', 'retired', 'retired on the testbed (balance-targets 18); measured per minute: villain mirror ' + (have('mirror-villain') ? perMin(A['mirror-villain']).toFixed(2) : 'n/a') + ', hero mirror ' + (have('mirror-hero') ? perMin(A['mirror-hero']).toFixed(2) : 'n/a'));
    if (hasEvent(A, 'launch_plan')) {
      const plans = D.flatMap(r => (r.events || []).filter(e => e.type === 'launch_plan' && /BUILDING|BRUNT/.test(e.text || '')));
      const picked = plans.filter(e => /BUILDING|BRUNT/.test(e.chosen || '')).length;
      // buildings.md §4 (0c677f0c): the old 35 to 60% pooled band averaged two personalities and is RETIRED. "Preferred" means taken: a fighter whose care is 0 or less takes a building in reach at least 80% of the time; one who cares, while people are inside, under 35% (pending until a fighter has care above 0). The stick is not in the event: the rows read every plan with a candidate in reach.
      const careOf = (r, a) => ((r.care || [0, 0])[a] || 0);
      const plans0 = D.flatMap(r => (r.events || []).filter(e => e.type === 'launch_plan' && /BUILDING|BRUNT/.test(e.text || '') && careOf(r, e.actor) <= 0));
      const picked0 = plans0.filter(e => /BUILDING|BRUNT/.test(e.chosen || '')).length;
      R.info('5b.reach', '§5b', 'Launches that pick a building, out of those with a building candidate in reach, pooled (the 35 to 60% band is RETIRED: buildings.md section 3, 0c677f0c)', fmt.pct(picked / plans.length), `${plans.length} plans with a candidate; replaced by the rows by care`);
      if (plans0.length) R.rate('5b.reach.care0', '§5b', 'A building in reach is taken by a fighter whose care is 0 or less (at least 80%: "preferred" means taken; buildings.md section 4)', { v: picked0 / plans0.length, ci: wl(picked0, plans0.length), lo: 0.80, hi: 1.0, note: `${plans0.length} plans with a candidate in reach, the stick not read (it is not in the event)` });
      else R.pending('5b.reach.care0', '§5b', 'A building in reach is taken by a fighter whose care is 0 or less (at least 80%)', 'no plan with a building candidate in reach');
      if (D.some(r => (r.care || [0, 0]).some(c => c > 0))) {
        const pc = D.flatMap(r => (r.events || []).filter(e => e.type === 'launch_plan' && /BUILDING|BRUNT/.test(e.text || '') && careOf(r, e.actor) > 0)), pk = pc.filter(e => /BUILDING|BRUNT/.test(e.chosen || '')).length;
        R.info('5b.reach.cares', '§5b', 'A building in reach is taken by a fighter who cares (under 35% while people are inside; the people inside are not in the event, so this is all plans, reported)', pc.length ? fmt.pct(pk / pc.length) : 'no plan', `${pc.length} plans by a fighter with care above 0`);
      } else R.pending('5b.reach.cares', '§5b', 'A building in reach is taken by a fighter who cares, while people are inside (under 35%)', 'not read: both cares are 0 on this build (data/fighters care 0.0)');
      // Encounter's count, as launchbiome_batch makes it: a launch_plan whose candidate list names PROP SMASH and whose chosen is a launch (not KNOCK BACK or STAY). Game Design's band is the pick share where it is offered.
      const offeredPS = r => (r.events || []).filter(e => e.type === 'launch_plan' && (e.text || '').includes('PROP SMASH ') && e.chosen && e.chosen !== 'KNOCK BACK' && e.chosen !== 'STAY');
      const nOff = sum(D.map(r => offeredPS(r).length)), nPick = sum(D.map(r => offeredPS(r).filter(e => e.chosen === 'PROP SMASH').length));
      if (nOff) {
        const ps = S.clusterShare(D, r => offeredPS(r).filter(e => e.chosen === 'PROP SMASH').length, r => offeredPS(r).length);
        R.rate('5b.propSmash', '§5b', 'PROP SMASH is picked when it is offered (5 to 30%; Game Design, Encounter\'s count)', { v: ps.p, ci: ps.ci, lo: 0.05, hi: 0.30, note: `${nPick} picked of ${nOff} launch plans that offered it, in ${D.filter(r => offeredPS(r).length).length} of ${D.length} matches` });
      } else R.pending('5b.propSmash', '§5b', 'PROP SMASH is picked when it is offered (5 to 30%)', 'never offered: launch_biome.json biome.enabled is false on main');
    } else R.pending('5b.reach', '§5b', 'Launches that pick a building, out of those with a candidate in reach (35 to 60%)', 'needs launch_plan events');
    R.pending('5b.chains', '§5b', 'Chains among brunts, chain lengths, the per-tier casualty budget for one chain (hard test), the launcher tier cap (hard test)', 'needs brunt-chain events (World, buildings-in-depth §4b); skeleton in qa/godot/pending-tests.js');
  }

  // ---- 5c. knockback slides (ground impacts): a slide ends in a `slide` event, a slam digs an impact crater
  if (D && hasEvent(A, 'slide')) {
    // G0 triage (balance-targets 14): how launches end, per launch. Brunts (8 to 20%) are row 5b.share.
    const mixOf = (name, kFn, lo, hi, den) => { const c = S.clusterShare(D, kFn, den || (r => total(r.launches))); R.rate('5c.mix.' + name.split(' ')[0], '§5c', 'How launches end: ' + name + ' (per launch)', { v: c.p, ci: c.ci, lo, hi }); };
    if (D.every(r => r.landings)) {
      // balance-targets 19 and 20: one landing class per planner launch, by first contact: brunt (a building first), water (a skim or splash), bounce (G5), caught in the air (the follow-up reached the victim before any contact),
      // then the ground, by the first contact's kind (docs/director/landing-mix.md): a slide of any length is a slide, even one that ends against a rise; a crater at first contact is a slam; a landing at 350 or slower is a stop. Records take it from the slide state until World's `land` events (G5) name the kind directly.
      const g6 = hasEvent(A, 'journey_end'), g5 = g6 || hasEvent(A, 'bounce') || hasEvent(A, 'land') || hasEvent(A, 'left_ground') || hasEvent(A, 'tumble_end');
      const L = r => sum(Object.values(r.landings)), shortPl = r => (g5 ? (r.slideShortPl || 0) : 0);
      const slideC = r => r.landings.slide + shortPl(r), slamC = r => r.landings.slam - shortPl(r);
      const how = g5 ? 'World events name the kind' : 'the slide state at first contact';
      if (!g5) {
        mixOf(`slide (the first contact starts a slide, any length, ${how}; 40 to 60%)`, slideC, 0.40, 0.60, L);
        mixOf('slam (a crater at the first contact; 12 to 25%)', slamC, 0.12, 0.25, L);
        const gs = S.clusterShare(D, slideC, r => slideC(r) + slamC(r));
        R.rate('5c.slideOfGround', '§5c', 'Slides as a share of ground landings (slides plus slams; at least 65%)', { v: gs.p, ci: gs.ci, lo: 0.65, hi: 1 });
        mixOf('caught in the air (the follow-up before any contact; 10 to 25%)', r => r.landings.caught, 0.10, 0.25, L);
      } else {
        // balance-targets 20 (second landing ruling, 2026-10-02): a launch is classed by how its journey ends (World's journey_end); a bounce that ends in a skid, a tumble or a halt counts toward the halted class
        if (g6) {
          mixOf('halted: of the journeys that end on the ground (halt, wall or slam), the journey ends skidding or tumbling to a stop, with or without bounces first (40 to 65%; re-set 2026-12-02, wave1-balance-read §7 item 7)', slideC, 0.40, 0.65, r => slideC(r) + (r.landings.wall || 0) + slamC(r));
          mixOf('against a wall (a slope steeper than 0.8; 5 to 15%)', r => r.landings.wall || 0, 0.05, 0.15, L);
          mixOf('slam: the journey ends in a crater (8 to 18%)', slamC, 0.08, 0.18, L);
          mixOf('caught in the air (the follow-up before the journey ends; 15 to 30%)', r => r.landings.caught, 0.15, 0.30, L);
          { const gr = S.clusterShare(D, slideC, r => slideC(r) + (r.landings.wall || 0) + slamC(r)); R.info('5c.haltOfGround', '§5c', 'Halted as a share of journeys that end on the ground (halt, wall or slam; the old at-least-55% row is superseded by the re-based 40 to 60% row above, 2026-10-17)', fmt.pct(gr.p), 'reported'); }
          { const classes = ['halt', 'wall', 'slam', 'caught', 'water', 'brunt'], sh = k => sum(D.map(k === 'halt' ? slideC : k === 'slam' ? slamC : r => r.landings[k] || 0)) / Math.max(1, sum(D.map(L)));
            R.add({ id: '5c.largest', ref: '§5c', what: 'Halted is the largest class (balance-targets 20)', status: classes.every(k => k === 'halt' || sh(k) < sh('halt')) ? 'PASS' : 'FAIL', value: classes.map(k => `${k} ${fmt.pct(sh(k))}`).join(', '), band: 'halted largest', note: '' }); }
        } else {
        mixOf('halt: the journey ends skidding or tumbling to a stop, with or without bounces first (55 to 75%)', slideC, 0.55, 0.75, L);
        mixOf('slam: the journey ends in a crater (8 to 18%)', slamC, 0.08, 0.18, L);
        mixOf('caught in the air (the follow-up before the journey ends; 10 to 25%)', r => r.landings.caught, 0.10, 0.25, L);
        }
        { // 5c.bounced reads tiers 3 and 4 only (§7 item 7, 2026-12-02: tiers 1 and 2 cannot bounce off the ground, the cap row covers them); the tier is the sender's at ground contact
          const hi = (r, f) => ['3', '4'].reduce((a, tt) => a + ((r.bounce5c && r.bounce5c.ct && r.bounce5c.ct[tt]) ? r.bounce5c.ct[tt][f] : 0), 0);
          if (D.some(r => r.bounce5c && r.bounce5c.ct) && sum(D.map(r => hi(r, 'pl'))) > 0) { const c = S.clusterShare(D, r => hi(r, 'bounced'), r => hi(r, 'pl')); R.rate('5c.bounced', '§5c', 'Launches at tiers 3 and 4 with at least one bounce (20 to 40%; re-set 2026-12-02, wave1-balance-read §7 item 7)', { v: c.p, ci: c.ci, lo: 0.20, hi: 0.40 }); }
          else R.pending('5c.bounced', '§5c', 'Launches at tiers 3 and 4 with at least one bounce (20 to 40%)', 'records with the sender\'s tier at contact (2026-12-02 on)'); }
        // 5c.firstContacts and the cap row, re-set by tier (2026-12-02, wave1-balance-read §7 item 7): zero cases, over every launch; the mix by tier has no band
        if (D.some(r => r.bounce5c)) {
          const tierSum = (tt, f) => sum(D.map(r => (r.bounce5c && r.bounce5c.tier[tt] ? f(r.bounce5c.tier[tt]) : 0)));   // by the tier at launch: endings
          const ctSum = (tt, f) => sum(D.map(r => (r.bounce5c && r.bounce5c.ct && r.bounce5c.ct[tt] ? f(r.bounce5c.ct[tt]) : 0)));   // by the tier at ground contact: the cap rows and the landing mix
          const all = f => sum(['1', '2', '3', '4'].map(tt => tierSum(tt, f))), allCt = f => sum(['1', '2', '3', '4'].map(tt => ctSum(tt, f)));
          const cap = (D.find(r => r.bounce5c) || {}).bounce5c.cap;
          const zero = (id, what, cases, n) => R.add({ id, ref: '§5c', what, status: cases === 0 && n > 0 ? 'PASS' : n > 0 ? 'FAIL' : 'PENDING', value: `${cases} case${cases === 1 ? '' : 's'} of ${n}`, band: '0 cases' });
          zero('5c.bounces.cap', `Launches with more ground bounces than settle's cap for the sender's tier at contact (${cap.join(', ')} by tier)`, allCt(e => e.over), allCt(e => e.launches));
          R.info('5c.bounces.capByTier', '§5c', 'The same, contact tier 1 / 2 / 3 / 4: over the cap of launches', ['1', '2', '3', '4'].map(tt => `${ctSum(tt, e => e.over)} of ${ctSum(tt, e => e.launches)}`).join(' / '), 'by tier');
          zero('5c.firstContacts.low', 'First contacts that are a ground bounce, tiers 1 and 2 at the contact', ctSum('1', e => e.first.bounce || 0) + ctSum('2', e => e.first.bounce || 0), ctSum('1', e => e.contact) + ctSum('2', e => e.contact));
          const ends = k => all(e => e.end[k] || 0), ended = all(e => sum(Object.values(e.end)));
          { // slam by the sender's tier at ground contact (§7 item 7): the share of planner launches that end in a crater, tiers 3-4 at least tiers 1-2
            const land = (tt, k) => ctSum(tt, e => (e.land && e.land[k]) || 0), n = tt => ctSum(tt, e => sum(Object.values(e.land || {})));
            const lo = n('1') + n('2'), hi = n('3') + n('4');
            if (lo && hi) { const a = (land('1', 'slam') + land('2', 'slam')) / lo, b = (land('3', 'slam') + land('4', 'slam')) / hi;
              R.add({ id: '5c.mix.slam.tier', ref: '§5c', what: 'Slam share of launches at tiers 3-4, at least the share at tiers 1-2, by the tier at contact (2026-12-02, §7 item 7)', status: b >= a ? 'PASS' : 'FAIL', value: `tiers 3-4 ${fmt.pct(b)} (n=${hi}) against tiers 1-2 ${fmt.pct(a)} (n=${lo})`, band: 'tiers 3-4 at least tiers 1-2', note: '' });
              R.info('5c.mix.byTier', '§5c', 'By tier 1 / 2 / 3 / 4: slam share of launches; halted share of ground endings', ['1', '2', '3', '4'].map(tt => { const g = land(tt, 'slide') + land(tt, 'wall') + land(tt, 'slam'); return `${n(tt) ? fmt.pct(land(tt, 'slam') / n(tt)) : '-'}; ${g ? fmt.pct(land(tt, 'slide') / g) : '-'}`; }).join(' / '), 'by tier'); }
            else R.pending('5c.mix.slam.tier', '§5c', 'Slam share at tiers 3-4 at least tiers 1-2', 'no planner launches by tier in these records');
          }
          zero('5c.firstContacts.end', 'Journeys that end neither dug in nor stopped (the 4 s or 8-contact bound)', ends('capped'), ended);
          for (const tt of ['1', '2', '3', '4']) { const n = ctSum(tt, e => e.contact); if (n) R.info('5c.firstContacts.mix.t' + tt, '§5c', `First ground contacts at tier ${tt}: skid or tumble / bounce / slam / stop (reported, no band)`, ['slide', 'bounce', 'slam', 'stop'].map(k => `${k === 'slide' ? 'skid or tumble' : k} ${(100 * ctSum(tt, e => e.first[k] || 0) / n).toFixed(0)}%`).join(', ') + ` (n=${n})`, 'no band'); }
        } else R.pending('5c.firstContacts', '§5c', 'First contacts by tier (0 ground bounces at tiers 1 and 2; every journey dug in or stopped)', 'records from before 2026-12-02 hold no tier of the sender');
      }
      mixOf('water (skim or splash first; 2 to 10%, re-based at §21)', r => r.landings.water, 0.02, 0.10, L);
      mixOf('brunt (a building first, launches that end in a building; 4 to 15%, was 4 to 10% until 2026-10-17)', r => r.landings.brunt, 0.04, 0.15, L);
      R.info('5c.other', '§5c', 'Planner launches with no contact and not caught (KO, the cap, launched again first), share of launches', fmt.pct(sum(D.map(r => r.landings.other)) / Math.max(1, sum(D.map(L)))), 'a class of its own so the classes add up to 100%');
      R.info('5c.stop', '§5c', 'Planner launches that landed at a stop (a contact under 350, no skid or tumble), share of launches', fmt.pct(sum(D.map(r => r.landings.stop || 0)) / Math.max(1, sum(D.map(L)))), 'a class of its own; not banded');
      if (D.every(r => r.landingsAll)) { const LA = r => sum(Object.values(r.landingsAll)); const t = k => sum(D.map(r => r.landingsAll[k])) / Math.max(1, sum(D.map(LA))); R.info('5c.all', '§5c', 'Landing mix over every launch event, beam and finisher launches included (not banded)', `slide ${fmt.pct(t('slide'))}, slam ${fmt.pct(t('slam'))}, caught ${fmt.pct(t('caught'))}, bounce ${fmt.pct(t('bounce'))}, water ${fmt.pct(t('water'))}, brunt ${fmt.pct(t('brunt'))}, none ${fmt.pct(t('other'))}`, ''); }
      // balance-targets 20 and docs/world/ground-contact.md section 4: `left_ground {actor, cause}` (a flight off a rim, crest, heap, cliff or ridge when the cause is not `bounce`), `bounce {actor, n, surface}` (a water skim also emits one, with surface water), `land {actor, kind}`, `tumble_end {actor, how}`; the early-recovery events (`tech_offer`, `tech`) are not fixed yet, so those names are my assumption
      const J = f => sum(D.map(r => r.journeys[f])), minutes = sum(D.map(r => r.koAt)) / 60;
      if (g6) {
        const seen = (r, causes) => causes.reduce((a, k) => a + ((r.liftsSeen || {})[k] || 0), 0), allC = ['lip', 'crest', 'heap', 'cliff', 'ridge'];
        R.point('5c.lip', '§5c', 'Flights off a crater lip a minute, seen (in the air at least 10 ticks; 0.4 to 2.5, the floor was 0.5 until 2026-10-17)', { v: sum(D.map(r => seen(r, ['lip']))) / minutes, lo: 0.4, hi: 2.5, unit: 'num' });
        R.point('5c.terrain', '§5c', 'Flights off any terrain a minute, seen (lips, crests, cliffs, heaps; 1.5 to 5)', { v: sum(D.map(r => seen(r, allC))) / minutes, lo: 1.5, hi: 5, unit: 'num' });
        if (J('jn') > 0) {
          R.point('5c.capped', '§5c', 'Journeys that reach the 4 s or 8-contact bound (at most 8%)', { v: J('capped') / J('jn'), hi: 0.08, unit: 'pct' });
          R.point('5c.long', '§5c', 'Journeys longer than 4,000 units (at most 20%; Camera chase rule covers them)', { v: J('long') / J('jn'), hi: 0.20, unit: 'pct' });
        }
      } else if (hasEvent(A, 'left_ground')) R.point('5c.lip', '§5c', 'Flights off a lip a minute (left_ground, cause other than bounce; 0.3 to 1.5; they rise through the match)', { v: sum(D.map(r => r.lips || 0)) / minutes, lo: 0.3, hi: 1.5, unit: 'num' });
      else R.pending('5c.lip', '§5c', 'Flights off a lip a minute (0.3 to 1.5)', 'switches on with World G5 (a `left_ground` event per flight off a rim, ridge, heap or cliff)');
      if (g6 && J('jbounced') > 0) R.point('5c.bounces', '§5c', 'Bounces per bounced journey, any surface, mean (1.0 to 1.3; re-set 2026-12-02, wave1-balance-read §7 item 7)', { v: J('jbounces') / J('jbounced'), lo: 1.0, hi: 1.3, unit: 'num' });
      else if (hasEvent(A, 'bounce') && J('bounced') > 0) R.point('5c.bounces', '§5c', 'Bounces per bounced launch, mean (1.3 to 2.2)', { v: J('bounces') / J('bounced'), lo: 1.3, hi: 2.2, unit: 'num' });
      else R.pending('5c.bounces', '§5c', 'Bounces per bounced launch, mean (1.3 to 2.2)', 'switches on with World G5 (a `bounce` event per bounce)');
      if (g6) {
        // balance-targets 23: journeys with a tumble that is seen (tumble_end.dur of 18 ticks or more) as a share of journeys ending stop, tumble, recover or capped; pending until World adds the field
        if (D.some(r => r.journeys.durSeen) && J('halted') > 0) R.rate('5c.tumble', '§5c', 'Halted journeys with a tumble that is seen (tumble_end of 18 ticks or more; 30 to 60%)', { v: J('tumbleSeen') / J('halted'), ci: wl(J('tumbleSeen'), J('halted')), lo: 0.30, hi: 0.60 });
        else R.pending('5c.tumble', '§5c', 'Halted journeys with a tumble that is seen (tumble_end of 18 ticks or more; 30 to 60%)', 'switches on when World adds tumble_end.dur (a roll of 18 ticks or more is seen)');
      }
      else if (hasEvent(A, 'tumble_end') && J('n') > 0) R.rate('5c.tumble', '§5c', 'Journeys that end in a tumble (a tumble_end that stops him or he recovers from; 30 to 60%)', { v: J('tumbled') / J('n'), ci: wl(J('tumbled'), J('n')), lo: 0.30, hi: 0.60 });
      else R.pending('5c.tumble', '§5c', 'Journeys that end in a tumble (30 to 60%)', 'switches on with World G5 (a `tumble_end` event with how stop, recover or air)');
      if (hasEvent(A, 'tech_offer') && hasEvent(A, 'tech')) { const o = sum(D.map(r => r.fxCounts.tech_offer || 0)), k = sum(D.map(r => r.fxCounts.tech || 0)); R.rate('5c.tech', '§5c', 'Early recoveries as a share of the chances, medium AI (20 to 40%)', { v: k / o, ci: wl(k, o), lo: 0.20, hi: 0.40 }); }
      else R.pending('5c.tech', '§5c', 'Early recoveries as a share of the chances, medium AI (20 to 40%)', 'switches on with World G5 (`tech_offer` when the chance opens, `tech` when taken)');
    } else {
      mixOf('slide (overlapping count: records without landings)', r => r.slides.length, 0.40, 0.60);
      mixOf('slam (impact crater, overlapping count)', r => r.impactCraters, 0.12, 0.25);
      mixOf('water skim or splash (overlapping count)', r => r.skims, 0.05, 0.15);
    }
    R.info('5c.detail', '§5c', 'Slides: mean length and trench width; slams per match; water skims per match', `${mean(D.flatMap(r => r.slides.map(x => x.len))).toFixed(0)} units, ${mean(D.flatMap(r => r.slides.map(x => x.w))).toFixed(1)} wide; ${mean(D.map(r => r.impactCraters)).toFixed(1)} slams; ${mean(D.map(r => r.skims)).toFixed(1)} skims`);
    R.pending('5c.budget', '§5c', 'Casualties from one slide at most 2% (tier 2 or below), 5% (tier 3), 10% (tier 4); 0 in open country; the planner declines launches over budget (hard tests)', 'needs casualties attributed per slide (a slide event with the population lost, or the predicted slide of the planner) and the predicted-vs-actual landing test from Encounter');
  } else if (D) R.pending('5c.slides', '§5c', 'Knockback slide bands', 'no slide events in this sim (World SC slide)');

  // Game Design's pitch measures (balance-targets 21): heavy blows that landed and heavy clashes won, per minute of match, both fighters pooled and per arm
  if (D && D.every(r => r.heavyLanded)) {
    for (const a of arms.filter(x => !x.endsWith('-flip'))) {
      const recs = A[a], min = sum(recs.map(r => r.koAt)) / 60;
      R.info(`10.heavy.${a}`, '§10', `Heavies landed and heavy clashes won per minute of match, both fighters (${a}; Game Design's estimates about 6 and 1.5)`, `${(sum(recs.map(r => r.heavyLanded[0] + r.heavyLanded[1])) / min).toFixed(2)} and ${(sum(recs.map(r => r.heavyClashWins[0] + r.heavyClashWins[1])) / min).toFixed(2)}`, `per fighter ${recs[0].names[0]}/${recs[0].names[1]}: ${(sum(recs.map(r => r.heavyLanded[0])) / min).toFixed(2)}/${(sum(recs.map(r => r.heavyLanded[1])) / min).toFixed(2)} landed; ${(sum(recs.map(r => r.heavyClashWins[0])) / min).toFixed(2)}/${(sum(recs.map(r => r.heavyClashWins[1])) / min).toFixed(2)} clash wins (slot order)`);
    }
  }

  // Structures, two rows (Game Design, docs/design/rulings-2026-12-03.md (b)): the share of all structures stopped meaning anything when the planet went from 244 to about 3,400.
  // (1) buildings levelled a minute by the higher tier at the time, the old bands carried over at the old base of 244: tier 3 at 5 to 25, tier 4 at 15 to 50 (tiers 1 and 2 reported).
  if (D && D.every(r => r.strTimeline)) {
    const per = tier => { let lost = 0, secs = 0; for (const r of D) { const t = r.strTimeline; for (let k = 1; k < t.length; k++) { if (t[k][2] === tier) { secs += t[k][0] - t[k - 1][0]; lost += t[k][1] - t[k - 1][1]; } } } return secs ? { rate: lost / (secs / 60), secs } : null; };
    for (const [tier, lo, hi] of [[1], [2], [3, 5, 25], [4, 15, 50]]) {
      const r = per(tier);
      if (!r) continue;
      const note = `${(r.secs / 60).toFixed(0)} match minutes at this tier`;
      if (lo === undefined) R.info(`15.str.t${tier}`, '§15', `Buildings levelled a minute at tier ${tier} (reported)`, r.rate.toFixed(1), note);
      else R.point(`15.str.t${tier}`, '§15', `Buildings levelled a minute at tier ${tier} (${lo} to ${hi})`, { v: r.rate, lo, hi, unit: 'num', note });
    }
  }
  // (2) the share of the places the fight reached (every settlement a fighter came within plans.farReach of): tiers 1 and 2 at most 15% a match, tiers 3 and 4 reported.
  {
    const ph = D ? D.filter(r => r.placesHit && r.placesHit.n > 0) : [];
    const what = 'Share of the buildings in the places the fight reached that fell while the fight was at tier 1 or 2 (at most 15%, a match)';
    if (!ph.length) R.pending('15.places.low', '§15', what, 'records without places reached (made before 2026-12-03)');
    else {
      const share = ks => mean(ph.map(r => sum(ks.map(k => r.placesHit.falls[k])) / r.placesHit.n));
      R.point('15.places.low', '§15', what, { v: share([0, 1]), hi: 0.15, unit: 'pct', note: `${ph.length} matches; mean places reached ${mean(ph.map(r => r.placesHit.places)).toFixed(1)}, ${mean(ph.map(r => r.placesHit.n)).toFixed(0)} buildings; falls outside them a match ${mean(ph.map(r => r.placesHit.outside)).toFixed(1)}; the hardest-hit single settlement lost ${fmt.pct(mean(ph.map(r => r.placesHit.worstLow || 0)))} on average, ${fmt.pct(Math.max(...ph.map(r => r.placesHit.worstLow || 0)))} at worst` });
      R.info('15.places.high', '§15', 'The same share at tier 3 / tier 4 (reported)', `${fmt.pct(share([2]))} / ${fmt.pct(share([3]))}`, `${ph.length} matches`);
    }
  }

  // Launches a match, the AI against itself (Game Design, brawl-second-pass.md §14: 6 to 12, the top moving to 14 if collateral, the median and the 10th percentile hold at 14.3): reported with the three it is read against
  if (D && D.length && D.every(r => r.launches)) {
    const perM = D.map(r => Object.values(r.launches).reduce((a, b) => a + b, 0)), ko = D.map(r => r.koAt).filter(x => x > 0).sort((a, b) => a - b);
    R.info('10.launches.perMatch', '§14 second pass', 'Launches a match, the AI against itself, with the match median, the 10th percentile and the civilians lost beside it (6 to 12; the top is 14 if all three hold)', `${mean(perM).toFixed(1)} a match; median ${ko.length ? ko[Math.floor(ko.length / 2)].toFixed(0) : '-'} s, 10th percentile ${ko.length ? ko[Math.floor(ko.length * 0.1)].toFixed(0) : '-'} s, civilians lost ${(mean(D.map(r => r.civPct)) * (D.every(r => r.civPct <= 1) ? 100 : 1)).toFixed(1)}%`, `${D.length} default-arm matches; the planner's launch decisions (a beam or finisher launch is in the count)`);
  }

  // Energy and signatures as shares of the match's damage (agency pass 14: blasts 10 to 25% until Orb has played it; signatures at most 30%, provisional)
  if (D && D.every(r => r.dmgByKind)) {
    const tot = r => sum(Object.values(r.dmgByKind)), kind = (r, k) => r.dmgByKind[k] || 0;
    if (D.some(r => kind(r, 'blast') > 0)) { const c = S.clusterShare(D, r => kind(r, 'blast'), tot); R.rate('11.blast', '§11', 'Blasts as a share of match damage (10 to 25%, provisional)', { v: c.p, ci: c.ci, lo: 0.10, hi: 0.25 }); }
    else R.pending('11.blast', '§11', 'Blasts as a share of match damage (10 to 25%, provisional)', 'no blast damage in these records (energy blasts are in the sim from 992f56c)');
    { const c = S.clusterShare(D, r => kind(r, 'beam'), tot); R.rate('11.signature', '§11', 'Signatures (beams) as a share of match damage (at most 30%, provisional)', { v: c.p, ci: c.ci, hi: 0.30 }); }
  }

  // Reach (Encounter's contact slice, 2026-10-02): every damaging melee strike lands within 68 units, and a height difference beyond 68 only on sloped ground
  { const all = arms.flatMap(a => A[a]).filter(r => r.reach);
    if (all.length) {
      const n = sum(all.map(r => r.reach.n)), far = sum(all.map(r => r.reach.far)), tall = sum(all.map(r => r.reach.tall)), flat = sum(all.map(r => r.reach.tallFlat)), maxD = Math.max(...all.map(r => r.reach.maxD)), maxDy = Math.max(...all.map(r => r.reach.maxDy));
      R.add({ id: '10.reach', ref: '§10', what: 'Damaging melee strikes within 68 units of horizontal reach (hard test, 100%)', status: far === 0 ? 'PASS' : 'FAIL', value: `${far} of ${n} strikes beyond 68 units; longest ${maxD.toFixed(1)}`, band: '100% within 68', note: 'lights, heavies and guarded hits, at the damage event, every arm' });
      R.add({ id: '10.reach.height', ref: '§10', what: 'A height difference beyond 68 units only on sloped ground (hard test)', status: flat === 0 ? 'PASS' : 'FAIL', value: `${tall} strikes with more than 68 units of height difference, ${flat} of them on flat ground; largest ${maxDy.toFixed(1)}`, band: "none on flat ground (slope at most 0.15, no ground step between the two)", note: "the slope is read over 80 units at the victim; a ground step between the fighters of half the height difference or more explains it; " + sum(all.map(r => r.reach.buried || 0)) + " follow-up blows on a buried fighter (the dive into the crater) are counted apart" + (flat ? '; cases (arm:seed, tick): ' + arms.flatMap(a2 => A[a2].filter(r => (r.reachFlat || []).length).map(r => a2 + ':' + r.seed + ' tick ' + r.reachFlat[0].tick + ' attacker ' + r.reachFlat[0].attState + ' at ' + r.reachFlat[0].attY + ' over ground ' + r.reachFlat[0].attGround + ', victim ' + r.reachFlat[0].vicState + ' at ' + r.reachFlat[0].vicY + ' over ground ' + r.reachFlat[0].vicGround)).slice(0, 6).join('; ') : '') });
    } else R.pending('10.reach', '§10', 'Damaging melee strikes within 68 units of reach', 'records without the reach tally');
  }

  // ---- 6. location and signature variety
  for (const a of arms.filter(x => !x.endsWith('-flip'))) {
    const secs = {}; for (const r of A[a]) for (const [b, v] of Object.entries(r.fightSec)) secs[b] = (secs[b] || 0) + v;
    const tot = total(secs), top = Object.entries(secs).sort((x, y) => y[1] - x[1])[0];
    R.point(`6.time.${a}`, '§6', `No biome holds more than 40% of fight time (${a}): largest is ${top[0]}`, { v: top[1] / tot, hi: 0.40, unit: 'pct' });
    if (a === 'default') {
      const low = Object.keys(PLANET).filter(b => (secs[b] || 0) / tot < Math.min(PLANET[b] / 2, 0.03));
      R.add({ id: '6.time.floor', ref: '§6', what: 'Every biome holds at least half its planet share or 3% of fight time, whichever is lower (default arm)', status: low.length ? 'FAIL' : 'PASS', value: Object.keys(PLANET).map(b => `${b} ${((secs[b] || 0) / tot * 100).toFixed(1)}%`).join(', '), band: 'see rule', note: low.length ? 'below the floor: ' + low.join(', ') : '' });
    }
  }
  if (D) {
    const vars = {}; let nb = 0; for (const r of D) for (const b of r.beams) { vars[b.variant] = (vars[b.variant] || 0) + 1; nb++; }
    const top = Object.entries(vars).sort((x, y) => y[1] - x[1])[0] || ['none', 0];
    R.point('6.variant.cap', '§6', `No beam variant above 40% of beams: largest is ${top[0]}`, { v: top[1] / nb, hi: 0.40, unit: 'pct' });
    const allVariants = ['HORIZON CLEAVE', 'BOULEVARD RAZE', 'FIRESTORM', 'RIDGE BORE', 'GLASS TRENCH', 'FIELD SCAR'];
    const floorOf = v => (v === 'FIELD SCAR' ? 0.02 : 0.03), missing = allVariants.filter(v => (vars[v] || 0) / nb < floorOf(v));
    R.add({ id: '6.variant.floor', ref: '§6', what: 'Every beam variant at least 3% of beams (one planet; FIELD SCAR at least 2%, §21)', status: missing.length ? 'FAIL' : 'PASS', value: allVariants.map(v => `${v} ${(((vars[v] || 0) / nb) * 100).toFixed(1)}%`).join(', '), band: 'at least 3.0% each (SCAR 2.0%)', note: missing.length ? 'below the floor: ' + missing.join(', ') + '. The bands are meant to hold over 20 seeded planets; QA has one planet' : '' });
    R.pending('6.planets', '§6', 'Location and variant bands over a fixed set of at least 20 seeded planets', 'the sim has one planet (W1: variable circumference / procedural planets)');
  }

  // ---- 7. stance balance (the parts measurable from AI matches)
  if (D) {
    const m = sum(D.map(melee));
    if (D.every(r => r.cues) && sum(D.map(r => r.cues.perfect_block || 0)) > 0) R.info('7.parry', '§7', 'Parries per 100 melee exchanges', 'retired', 'the parry window was replaced by the perfect block in step 3 (ADR 0008); the perfect-block rows below carry the band. Measured parries: ' + (sum(D.map(r => sum(r.parries))) / m * 100).toFixed(2));
    else R.point('7.parry', '§7', 'Parries per 100 melee exchanges', { v: sum(D.map(r => sum(r.parries))) / m * 100, lo: 5, hi: 15 });
    // control-rules 6 / moveset-rules 11: perfect blocks per 100 melee exchanges by AI level (the main run is the data's level, medium)
    if (D.every(r => r.cues)) {
      const pbn = sum(D.map(r => r.cues.perfect_block || 0)), mins = sum(D.map(r => r.koAt)) / 60;
      R.point('7.pb.perMin.medium', '§7', 'Perfect blocks a minute, medium AI (1 to 4; Game Design, melee-press-feel 9f; sixth round: easy 0.5 to 2.5, hard 2 to 6.5)', { v: pbn / mins, lo: 1, hi: 4, unit: 'num' });
      R.info('7.pb.medium', '§7', 'Perfect blocks per 100 melee exchanges, medium AI (the old basis, reported; 5 to 15 before the brawl)', (pbn / m * 100).toFixed(2), 'a brawl is one exchange of many blows; the rows above and below read it a minute and per 100 blows');
    }
    // ---- the rows counted per exchange, re-based for a brawl (docs/qa/brawl-rebase.md): one brawl is one exchange of many blows, so the per-exchange rows above read against a different unit.
    // The per-exchange rows stay as they are (for the comparison with every earlier baseline); these are reported beside them, with the proposed bases, until Game Design confirms the bands.
    if (D.every(r => r.brawl && r.cues)) {
      const blowsAll = sum(D.map(r => sum(Object.values(r.brawl.blows)))), nb = sum(D.map(r => r.cues.brawl_start || 0));
      if (blowsAll > 0) {
        const mins = sum(D.map(r => r.koAt)) / 60, pbn = sum(D.map(r => r.cues.perfect_block || 0));
        R.info('7.pb.perblow', '§7 brawl', 'Perfect blocks per 100 blows thrown in brawls (the brawl basis; proposed band to be set by Game Design)', (pbn / blowsAll * 100).toFixed(2), `${pbn} perfect blocks over ${blowsAll} blows; the per-exchange row above reads ${(pbn / m * 100).toFixed(2)}`);
        R.info('10.brawl.perMin', '§10 brawl', 'Brawls a minute, blows a minute, closes a minute (flurry staggers), heavy staggers a minute, trade breaks a minute', `${(nb / mins).toFixed(1)}, ${(blowsAll / mins).toFixed(1)}, ${(sum(D.map(r => r.brawl.staggers.flurry || 0)) / mins).toFixed(1)}, ${(sum(D.map(r => r.brawl.staggers.heavy || 0)) / mins).toFixed(1)}, ${(sum(D.map(r => r.brawl.tradeBreaks)) / mins).toFixed(1)}`, 'proposed basis for "exchanges started a minute": brawls and strings, not exchanges of the old kind');
        const lensT = D.flatMap(r => r.brawl.lens), nbl = D.flatMap(r => r.brawl.nblows);
        if (lensT.length) R.info('10.brawl.len', '§10 brawl', 'Median brawl length and blows (B5: 6 to 12 s and 10 blows or more; the share of fight time in a brawl 45 to 60%)', `${(median(lensT) / 60).toFixed(1)} s and ${median(nbl)} blows; ${(sum(lensT) / 60 / sum(D.map(r => r.koAt)) * 100).toFixed(1)}% of fight time`, `${lensT.length} brawls in ${D.length} matches (live ticks; 90th percentile ${(lensT.slice().sort((a, b) => a - b)[Math.floor(lensT.length * 0.9)] / 60).toFixed(1)} s)`);
        if (lensT.length) R.point('10.brawl.share', '§9f', 'Share of fight time in a brawl, the AI against itself (30 to 50%; until the zip the demo target is 25%)', { v: sum(lensT) / 60 / sum(D.map(r => r.koAt)), lo: 0.30, hi: 0.50, unit: 'pct' });
        const ends = {}; for (const r of D) for (const [k, v] of Object.entries(r.brawl.ends)) ends[k] = (ends[k] || 0) + v;
        const tot = sum(Object.values(ends));
        if (tot) R.info('10.brawl.ends', '§10 brawl', 'How brawls end, as shares of brawls (the basis for "knock-backs" and "continues": a brawl continues until it ends; the 25 to 35% and 40 to 50% bands read against launch decisions)', Object.entries(ends).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${(v / tot * 100).toFixed(1)}%`).join(', '), `${tot} brawl endings`);
        // the sixth round (e): partings a match by kind (the brawls that end with the two parted: a launch, a knock-back, a throw, a shove or a double hit), reported until C2b; the endings that are not partings are listed apart
        if (tot) {
          const PART = ['launch', 'knockback', 'throw', 'shove', 'double'], per = k => (ends[k] || 0) / D.length;
          const rest = Object.entries(ends).filter(([k]) => !PART.includes(k)).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${(v / D.length).toFixed(2)}`).join(', ');
          R.info('10.partings.byKind', '§14 sixth round', 'Partings a match, by kind: launch, knock-back, throw, shove, double hit (reported until C2b)', PART.map(k => `${k} ${per(k).toFixed(2)}`).join(', '), `${D.length} matches; the endings that are not partings a match: ${rest || 'none'}`);
        }
      }
    }
    zipBlock(R, D, wl, sum);
    doubleBlock(R, D, wl, sum);
    secondPassRows(R, D, sum);
    R.point('7.chain', '§7', 'Chains per 100 melee exchanges (10 to 30, agency pass 14; strings now come from the presses)', { v: sum(D.map(r => r.chains.length)) / m * 100, lo: 10, hi: 30 });
    const slip = sum(D.map(r => r.melee['PURSUIT — TARGET SLIPS AWAY'] || 0)), caught = sum(D.map(r => r.melee['PURSUIT — CAUGHT'] || 0));
    R.rate('7.slip', '§7', 'Pursuit slip rate (escape gamble)', { v: slip / (slip + caught), ci: wl(slip, slip + caught), lo: 0.35, hi: 0.65 });
    const esc = D.flatMap(r => r.beams.filter(b => b.ds === 'ESCAPE'));
    R.rate('7.beamEscape', '§7', 'Beam escape rate against an ESCAPE defender', { v: esc.filter(b => b.out === 'ESCAPE').length / esc.length, ci: wl(esc.filter(b => b.out === 'ESCAPE').length, esc.length), lo: 0.20, hi: 0.50 });
    R.pending('7.probe', '§7', 'Fixed-stance round robin: no forced stance above 55%, each stance below 45% against some other', 'needs the stance probe of stance-matrix.md §6 (two role-neutral fighters, one stance forced): not in the sim yet');
  }

  // ---- 8. story beats
  if (D) {
    R.info('8.hides', '§8', 'Hides and ambushes', 'retired', 'hiding is removed from the base game and kept for a future stealth fighter (balance-targets §8); the rows return with that fighter (canHide)');
    const sigsPer = D.map(r => r.beams.length);
    if (hasEvent(A, 'signature_ready') || hasEvent(A, 'signature_cooldown')) R.point('8.sigs', '§13', 'Signatures fired per match, median (2 to 4, median 3; the 120 s cooldown)', { v: median(sigsPer), lo: 2, hi: 4, unit: 'num' });
    else R.add({ id: '8.sigs', ref: '§13', what: 'Signatures fired per match (2 to 4, median 3)', status: 'PENDING', value: 'today ' + median(sigsPer).toFixed(1) + ' (median)', band: '2 to 4', note: 'pending Q4: the 120 s signature cooldown is not in the sim yet' });
    const cs = S.clusterShare(D, r => r.beams.filter(b => b.out === 'CLASH').length, r => r.beams.length);
    R.rate('8.clash', '§8', 'Beam clashes: share of signatures fired that end in a CLASH (30 to 60%; re-based at G0)', { v: cs.p, ci: cs.ci, lo: 0.30, hi: 0.60 });
    // lock breaks through line of sight (spec-wounds 1c): an episode for fighter X runs from the first `searching` (kind lock) aimed at X after X was last found, to X's next `found`
    if (hasEvent(A, 'found')) {
      const eps = [], gapsBetween = [], perMatch = [];
      for (const r of D) {
        let n = 0; const lastFound = {}, start = {};
        for (const e of (r.events || [])) {
          if (e.type === 'searching' && e.kind !== 'sweep' && start[e.target] === undefined) start[e.target] = e.t;   // kind lock only: sweeps are AI hunt points, not lock loss
          if (e.type === 'found' && start[e.actor] !== undefined) { eps.push(e.t - start[e.actor]); if (lastFound[e.actor] !== undefined) gapsBetween.push(start[e.actor] - lastFound[e.actor]); lastFound[e.actor] = e.t; delete start[e.actor]; n++; }
        }
        perMatch.push(n);
      }
      // The same scan over all four arms, with the seed of the longest: the default arm alone has passed by luck while a launch cleared the lock-broken fighter's flag without a `found` (GB-008)
      const allEps = [];
      for (const [arm, recs] of Object.entries(A)) for (const r of recs) {
        const start = {};
        for (const e of (r.events || [])) {
          if (e.type === 'searching' && e.kind !== 'sweep' && start[e.target] === undefined) start[e.target] = e.t;
          if (e.type === 'found' && start[e.actor] !== undefined) { allEps.push({ len: e.t - start[e.actor], arm, seed: r.seed, t0: start[e.actor] }); delete start[e.actor]; }
        }
      }
      if (allEps.length) {
        allEps.sort((a, b) => b.len - a.len);
        const top = allEps[0], over = allEps.filter(x => x.len > 4.05).length;
        R.add({ id: '8.lock.max.all', ref: '§1c', what: 'No lock break longer than 4 s, all arms (hard test)', status: over ? 'FAIL' : 'PASS', value: `longest ${top.len.toFixed(2)} s (${top.arm} seed ${top.seed} from ${top.t0.toFixed(1)} s); ${over} over 4 s of ${allEps.length}`, band: 'at most 4 s', note: 'GB-008: sim/director/launch.gd:316 and sim/core/fighter.gd:319 clear `hidden` with no regainLock, so no `found` is emitted and the episode stays open' });
      }
      R.point('8.lock.perMatch', '§1c', 'Lock breaks per match (1 to 4)', { v: mean(perMatch), lo: 1, hi: 4, unit: 'num' });
      if (eps.length) {
        R.point('8.lock.median', '§1c', 'Median lock-break length (2 to 3 s)', { v: median(eps), lo: 2, hi: 3, unit: 's' });
        R.add({ id: '8.lock.max', ref: '§1c', what: 'No lock break longer than 4 s (hard test)', status: Math.max(...eps) <= 4.05 ? 'PASS' : 'FAIL', value: `longest ${Math.max(...eps).toFixed(2)} s over ${eps.length} breaks`, band: 'at most 4 s', note: 'episodes are read from searching and found events; a hunt sweep with no lock loss can lengthen one' });
        R.add({ id: '8.lock.gap', ref: '§1c', what: 'Never within 6 s of the same fighters last one (hard test)', status: gapsBetween.length && Math.min(...gapsBetween) < 5.95 ? 'FAIL' : 'PASS', value: gapsBetween.length ? `shortest gap ${Math.min(...gapsBetween).toFixed(2)} s over ${gapsBetween.length}` : 'no repeat breaks', band: 'at least 6 s', note: '' });
      } else R.pending('8.lock.length', '§1c', 'Lock-break length and spacing', 'no complete lock break (searching then found) in these matches');
      const ll = mean(D.map(r => (r.events || []).filter(e => e.type === 'lock_lost').length));
      R.info('8.lock.attempts', '§1c', 'Attacks refused for lost lock (lock_lost) per match', ll.toFixed(2));
    } else R.pending('8.lock', '§1c', 'Lock breaks through line of sight: 1 to 4 a match, median 2 to 3 s, at most 4 s, never within 6 s of the last', 'needs the found and searching events (S2)');
    // the brink chapter and crippling moment (Game Design, spec-wounds 1b; values set by the brink-chapter tuning)
    if (hasEvent(A, 'brink_enter') && hasEvent(A, 'ko')) {
      const evs = (r, t) => (r.events || []).filter(e => e.type === t);
      const b2k = D.map(r => { const b = evs(r, 'brink_enter')[0], k = evs(r, 'ko')[0]; return b && k ? k.t - b.t : null; }).filter(x => x !== null);
      R.point('8.brink2ko', '§8', 'Brink to KO, median (45 to 90 s)', { v: median(b2k), lo: 45, hi: 90, unit: 's' });
      const fb = D.map(r => { const b = evs(r, 'brink_enter')[0]; return b ? b.t : null; }).filter(x => x !== null);
      R.point('8.firstBrink', '§8', 'First brink, median (4:30 to 7:00)', { v: median(fb), lo: 270, hi: 420, unit: 's' });
      const cont = D.flatMap(r => evs(r, 'finisher_contest'));
      if (cont.length) R.rate('8.survival', '§8', 'Finisher survival rate (25 to 40%)', { v: cont.filter(e => e.survived).length / cont.length, ci: wl(cont.filter(e => e.survived).length, cont.length), lo: 0.25, hi: 0.40 });
      R.point('8.rallies', '§8', 'Rallies per match (0.3 to 0.7)', { v: mean(D.map(r => evs(r, 'rally').length)), lo: 0.3, hi: 0.7, unit: 'num' });
      R.point('8.regionBreaks', '§8', 'Region breaks per match (1.5 to 2.5)', { v: mean(D.map(r => evs(r, 'region_broken').length)), lo: 1.5, hi: 2.5, unit: 'num' });
      const lb = D.flatMap(r => evs(r, 'limb_break'));
      R.point('8.limbBreaks', '§8', 'Limb breaks per match (0.3 to 0.5)', { v: lb.length / D.length, lo: 0.3, hi: 0.5, unit: 'num' });
      if (lb.length) { const ar = lb.filter(e => e.region === 'arms').length / lb.length; R.point('8.limbArms', '§8', 'Arms share of limb breaks (35 to 65%; legs is the rest)', { v: ar, lo: 0.35, hi: 0.65, unit: 'pct' }); }
    }
    if (D.some(r => r.batteredIn > 0)) {
      const bin = sum(D.map(r => r.batteredIn)), bre = sum(D.map(r => r.breathWear));
      R.point('8.breath', '§8', 'Second breath: battered wear recovered through it, as a share of all battered wear taken (at most 25%)', { v: bre / bin, hi: 0.25, unit: 'pct', note: bre === 0 ? 'no breathWear in these records (sim before S4?)' : '' });
    } else R.pending('8.breath', '§8', 'Second breath: battered wear recovered through it is at most 25% of all battered wear taken', 'needs breathWear (S4) in the sim');
    // the damage rate that the wear constant k scales: damage to the eventual loser per minute (balance-targets §10, §12). k_new = k_old x (rate before / rate after).
    const dec = D.filter(r => !r.timeout && r.winner >= 0 && r.dmgVictim);
    if (dec.length) R.info('k.rate', '§10 k', 'Damage per minute to the loser (input to the k retune: k_new = k_old x rate before / rate after)', (sum(dec.map(r => r.dmgVictim[1 - r.winner])) / (sum(dec.map(r => r.koAt)) / 60)).toFixed(1), 'volleys and beam-clash chip count once Encounter Q4 lands, so k absorbs them; median length target 6 to 8 min, p10 at least 5:00, timeouts at most 1%');
    if (hasEvent(A, 'blitz')) {
      const mins = sum(D.map(r => r.koAt)) / 60, bl = sum(D.map(r => (r.events || []).filter(e => e.type === 'blitz').length));
      R.point('8.blitz', '§8', 'Blitzes per minute (2 to 6 in Tense and Frenzied acts; measured over the whole match until the act is in the records)', { v: bl / mins, lo: 2, hi: 6, unit: 'num', note: 'the band is for Tense and Frenzied only; a whole-match rate below 2 can still pass there' });
    } else R.pending('8.blitz', '§8', 'Blitz rate: 2 to 6 a minute in Tense and Frenzied acts', 'needs a `blitz` fx event and the act (mood) per event (Encounter Q4)');
    R.pending('8.comebacks', '§8', 'Comebacks 15 to 35% of matches; lead changes median at least 2', 'needs the brink and region stages (Wounds S1, S2)');
  }

  // ---- mood (spec-wounds 9) and style labels (style-thresholds 7), read from the M1 events mood_band, act_change and style_label
  if (D && hasEvent(A, 'mood_band')) {
    const tot = { calm: 0, tense: 0, frenzied: 0 }, byAct = [null, 1, 2, 3, 4].map(a => (a ? { calm: 0, tense: 0, frenzied: 0 } : null)), starts = { 2: [], 3: [], 4: [] };
    let before = 0, withBrink = 0;
    for (const r of D) {
      let band = 'calm', act = 1, t0 = 0; const st = {};
      const adv = t => { const dt = t - t0; if (dt > 0) { tot[band] += dt; byAct[act][band] += dt; } t0 = Math.max(t0, t); };
      for (const e of (r.events || [])) {
        if (e.type === 'mood_band') { adv(e.t); band = e.kind; }
        else if (e.type === 'act_change') { adv(e.t); act = e.n; if (st[act] === undefined) st[act] = e.t; }
      }
      adv(r.koAt);
      for (const a of [2, 3, 4]) if (st[a] !== undefined) starts[a].push(st[a]);
      const b = (r.events || []).find(e => e.type === 'brink_enter');
      if (b) { withBrink++; if (st[4] !== undefined && st[4] < b.t) before++; }
    }
    const T = sum(Object.values(tot)), sh = (o, k) => o[k] / Math.max(1e-9, sum(Object.values(o)));
    R.point('mood.calm', '§9', 'Mood: Calm share of match time (20 to 40%, re-based for the brawl, spec-wounds §9)', { v: tot.calm / T, lo: 0.20, hi: 0.40, unit: 'pct' });
    R.point('mood.tense', '§9', 'Mood: Tense share of match time (40 to 65%, re-based for the brawl, spec-wounds §9)', { v: tot.tense / T, lo: 0.40, hi: 0.65, unit: 'pct' });
    R.point('mood.frenzied', '§9', 'Mood: Frenzied share of match time (5 to 20%)', { v: tot.frenzied / T, lo: 0.05, hi: 0.20, unit: 'pct' });
    R.point('mood.calmAct1', '§9', 'Calm share of act 1 (at least 60%)', { v: sh(byAct[1], 'calm'), lo: 0.60, unit: 'pct' });
    R.point('mood.frenziedAct4', '§9', 'Frenzied share of act 4, the climax (at least 15%)', { v: sh(byAct[4], 'frenzied'), lo: 0.15, unit: 'pct' });
    R.point('mood.act2', '§9', 'Act 2 starts at, median (1:30 to 2:30)', { v: median(starts[2]), lo: 90, hi: 150, unit: 's' });
    R.point('mood.act3', '§9', 'Act 3 starts at, median (2:30 to 4:00)', { v: median(starts[3]), lo: 150, hi: 240, unit: 's' });
    R.point('mood.act4', '§9', 'Act 4 starts at, median (4:30 to 5:45)', { v: median(starts[4]), lo: 270, hi: 345, unit: 's' });
    R.rate('mood.act4beforeBrink', '§9', 'Act 4 arrives before the first brink (at least 80% of matches with a brink)', { v: before / Math.max(1, withBrink), ci: wl(before, Math.max(1, withBrink)), lo: 0.80 });
  } else if (D) R.pending('mood', '§9', 'Mood and act rows: Calm 30 to 55%, Tense 35 to 60%, Frenzied 5 to 20%; Calm at least 60% of act 1; Frenzied at least 15% of act 4; acts 2, 3, 4 at 1:30 to 2:30, 2:30 to 4:00, 4:30 to 5:45; act 4 before the first brink in at least 80%', 'needs the M1 events mood_band and act_change in the sim');
  if (D && hasEvent(A, 'style_label')) {
    const entries = [], evsN = [], held = [], unl = [];
    for (const r of D) {
      for (const who of [0, 1]) {
        const es = (r.events || []).filter(e => e.type === 'style_label' && e.actor === who);
        entries.push(es.filter(e => e.kind).length); evsN.push(es.length);
        let cur = null, lab = 0;
        for (const e of es) { if (cur !== null) { held.push(e.t - cur); lab += e.t - cur; } cur = e.kind ? e.t : null; }
        if (cur !== null) lab += Math.max(0, r.koAt - cur);
        unl.push(1 - lab / Math.max(1, r.koAt));
      }
    }
    R.point('style.entries', '§9 style', 'Style label entries per fighter per match, median (at most 3; AI play)', { v: median(entries), hi: 3, unit: 'num' });
    R.point('style.events', '§9 style', 'Style label events per fighter per match, entries and endings, median (at most 5)', { v: median(evsN), hi: 5, unit: 'num' });
    if (held.length) R.point('style.shortest', '§9 style', 'Shortest label held (at least 12 s; a label cut off by the KO is not counted)', { v: Math.min(...held), lo: 12, unit: 's' });
    R.point('style.unlabelled', '§9 style', 'Unlabelled share of match time, mean (at most 40%)', { v: mean(unl), hi: 0.40, unit: 'pct' });
  } else if (D) R.pending('style', '§9 style', 'Style label rows: entries at most 3, events at most 5, shortest label at least 12 s, unlabelled at most 40% (AI play)', 'needs the M1 style_label event in the sim');

  // ---- 10. tempo (measured from the event stream and the feed)
  if (D) {
    const mins = sum(D.map(r => r.koAt)) / 60;
    const ex = sum(D.map(r => melee(r) + r.beams.length));
    R.point('10.exPerMin', '§10', 'Exchanges started per minute (15 to 28, agency pass 14)', { v: ex / mins, lo: 15, hi: 28 });
    const lens = D.flatMap(r => r.exLens), gaps = D.flatMap(r => r.exGaps);
    R.info('10.exLen', '§10', 'Exchange length, request to release, median', 'retired', 'retired by the dynamic feel (G0 triage); the feel rows replace it. Measured: ' + median(lens).toFixed(2) + ' s');
    R.info('10.gap', '§10', 'Breathing room, release to the next request, median', 'retired', 'replaced by the feel row release to next request at most 1.0 s. Measured: ' + median(gaps).toFixed(2) + ' s');
    // agency pass 14: a gap is 10 s with no strike, blast, charge or taunt from either fighter (records.maxPlayGap); without the field, the old reading from the exchange gaps
    if (D.every(r => r.maxPlayGap !== undefined)) {
      const noLongP = D.filter(r => r.maxPlayGap <= 10).length;
      R.rate('10.gap10', '§10', 'Matches with no gap over 10 s (a gap: no strike, blast, charge or taunt from either fighter)', { v: noLongP / D.length, ci: wl(noLongP, D.length), lo: 0.95 });
    } else {
      const noLong = D.filter(r => !r.exGaps.some(g => g > 10)).length;
      R.rate('10.gap10', '§10', 'Matches with no gap over 10 s (between exchanges, the old reading)', { v: noLong / D.length, ci: wl(noLong, D.length), lo: 0.95 });
    }
    // agency pass section 3 (docs/design/agency-pass.md): how a melee exchange ends: the brawl continues 40 to 50%, a knock-back 20 to 30%, a launch 25 to 35%. Today only the launch is told apart (no knock-back or continue state in the sim); the other two switch on with `exchange_end {actor, kind}` events.
    { const E = r => r.exEnds || {}, all = r => sum(Object.values(E(r))), has = D.every(r => r.exEnds);
      // Shares are of the exchanges that reach a launch decision (a launch, a knock-back or a stay): Encounter's measure and the one the agency pass band was written for (28.6 / 22.4 / 49.0 on slice 1). Exchanges with no decision at all are counted apart.
      const dec = r => (E(r).launch || 0) + (E(r).knockback || 0) + (E(r).continue || 0);
      if (has && sum(D.map(all)) > 0) {
        const kinds = sum(D.map(r => (E(r).knockback || 0) + (E(r).continue || 0))) > 0, ls = S.clusterShare(D, r => E(r).launch || 0, kinds ? dec : all);
        R.rate('10.end.launch', '§10', 'Exchanges that end in a launch, of those that reach a launch decision (18 to 30%, agency pass 14)', { v: ls.p, ci: ls.ci, lo: 0.18, hi: 0.30 });
        if (kinds) {
          const kb = S.clusterShare(D, r => E(r).knockback || 0, dec), ct = S.clusterShare(D, r => E(r).continue || 0, dec);
          R.info('10.end.knockback', '§10', 'Exchanges that end in a knock-back, of those that reach a launch decision (RETIRED in the sixth round: a brawl has no launch decision for each exchange; it belonged to the planned exchange)', fmt.pct(kb.p), 'reported only; the partings a match by kind are 10.partings.byKind');
          { const sep = S.clusterShare(D, r => E(r).launch || 0, r => (E(r).launch || 0) + (E(r).knockback || 0)); R.pending('10.end.separating', '§14 sixth round', 'Launches as a share of the partings (the brawls that end with the two parted: a launch, a knock-back, a throw, a shove or a double hit; 25 to 40%, the figure from Orb)', 'waits for C2b: the hammer parts nobody, the throws, the shove and the breaker are not built, so nearly every parting is a launch (reported beside it: ' + fmt.pct(sep.p) + ' of launches and knock-backs on the old base)'); }
          R.rate('10.end.continue', '§10', 'Exchanges after which the brawl continues (STAY), of those that reach a launch decision (40 to 50%)', { v: ct.p, ci: ct.ci, lo: 0.40, hi: 0.50 });
          R.info('10.end.split', '§10', 'Melee exchanges: reach a launch decision / of those launch, knock-back, stay', `${fmt.pct(sum(D.map(dec)) / Math.max(1, sum(D.map(all))))} reach one; ${fmt.pct(ls.p)} / ${fmt.pct(kb.p)} / ${fmt.pct(ct.p)}`, 'the rest end with no launch decision (a light string that never reaches a launch beat)');
        } else {
          R.info('10.end.rest', '§10', 'Melee exchanges that do not end in a launch (knock-back and continue are not told apart yet)', fmt.pct(1 - ls.p), 'the knock-back (20 to 30%) and continue (40 to 50%) rows switch on with launch_plan KNOCK BACK and STAY (agency slice 1) or exchange_end events');
          R.info('10.end.knockback', '§10', 'Exchanges that end in a knock-back (RETIRED in the sixth round)', 'retired', 'a brawl has no launch decision for each exchange');
          R.pending('10.end.continue', '§10', 'Exchanges after which the brawl continues (40 to 50%)', 'needs launch_plan STAY or exchange_end events (the agency pass slice)');
        }
      } else R.pending('10.end.launch', '§10', 'How melee exchanges end: continue 40 to 50%, knock-back 20 to 30%, launch 25 to 35%', 'records without exchange endings');
    }
    { const ls = S.clusterShare(D, r => total(r.launches), r => melee(r) + r.beams.length); R.info('10.launchShare', '§10', 'Launches as a share of exchanges, planner launches over all exchanges (old row, band 40 to 65% retired by agency pass section 3)', fmt.pct(ls.p), 'the standing row is 10.end.launch'); }
    const fl = D.flatMap(r => r.flights);
    const haul = D[0].longHaul || 1500;                                 // 1,500 x TRAV_LAUNCH since the world scale (SC): 9,000 units = 120 fighter heights
    // 2026-10-17 (buildings.md section 4): read on the launches that do not end in a building, since a brunt stops a launch short by design; records without the flag read every launch
    const flN = fl.some(f => f.brunt !== undefined) ? fl.filter(f => !f.brunt) : fl;
    R.point('10.longHaul', '§10', `Launches with at least ${haul.toLocaleString('en-US')} units of horizontal travel (1,500 x the launch traversal factor), of the launches that do not end in a building`, { v: flN.filter(f => f.travel >= haul).length / flN.length, lo: 0.30, unit: 'pct' });
    // recoil flips (fight-feel.md section 2, rulings 2a): the cue `recoil` with text flip (a dodge tap in the knock-back's first 10 ticks) or flourish (no press), and `counter_rush` for the blow that spends the flip; 2 to 6 flips a minute, both fighters
    if (D.some(r => (r.cues || {}).recoil)) {
      const fl = sum(D.map(r => (r.cueText || {})['recoil:flip'] || 0)), fo = sum(D.map(r => (r.cueText || {})['recoil:flourish'] || 0)), cr = sum(D.map(r => (r.cues || {}).counter_rush || 0)), mins2 = sum(D.map(r => r.koAt)) / 60;
      R.point('flip.perMin', '§fight-feel 2', 'Recoil flips a minute, both fighters, in AI play (1.2 to 6, accepted by Game Design 2026-10-23 after 1.5; with a human 2 to 6; re-read once the heavy recoil lands; the cue recoil with text flip)', { v: fl / mins2, lo: 1.2, hi: 6, unit: 'num' });
      R.info('flip.counter', '§fight-feel 2', 'Counter-rush follow-ups: the cue counter_rush, its share of the flips, and the flourishes (a knock-back over 3 bh with no press)', `${cr} counter-rushes for ${fl} flips (${fl ? fmt.pct(cr / fl) : '-'}); ${(cr / mins2).toFixed(2)} a minute; ${fo} flourishes (${(fo / mins2).toFixed(2)} a minute)`, 'a counter-rush is the next blow within 20 ticks of the landing');
    } else {
      R.pending('flip.perMin', '§fight-feel 2', 'Recoil flips a minute, both fighters (2 to 6)', 'no `recoil` cue: recoil flips are not on this build (the park docs/director/pending/recoil-flips, switch recoilFlip.enabled)');
      R.pending('flip.counter', '§fight-feel 2', 'Counter-rush follow-ups after a flip', 'no `recoil` cue on this build');
    }
    // the chase of a launch (rulings-2026-10-22 7c; brawl-second-pass.md section 16): the cue `chase` with text start, catch, landing or stopped; X7 AI v AI: 1 to 4 chases a match, and at least 60% of them catch
    { const ct = k => sum(D.map(r => (r.cueText || {})[k] || 0)), cs = ct('chase:start');
      if (D.some(r => (r.cues || {}).chase)) {
        R.point('chase.perMatch', '§X7 chase', 'The chases of a launch the AI threw, a match, AI against AI (1 to 4; the cue chase with text start)', { v: cs / D.length, lo: 1, hi: 4, unit: 'num' });
        R.point('chase.catch', '§X7 chase', 'Of the chases of the AI, the share that catch the body (at least 60%; the cue chase with text catch over start)', { v: cs ? ct('chase:catch') / cs : NaN, lo: 0.60, unit: 'pct' });
        R.info('chase.ends', '§X7 chase', 'How the chases of the AI end', `start ${cs}, catch ${ct('chase:catch')}, landing ${ct('chase:landing')}, stopped ${ct('chase:stopped')}`, `${D.length} matches`);
      } else {
        R.pending('chase.perMatch', '§X7 chase', 'The chases of a launch the AI threw, a match, AI against AI (1 to 4)', 'no chase cue: the chase is off on this build (data/director/interrupts.json chase.enabled)');
        R.pending('chase.catch', '§X7 chase', 'Of the chases of the AI, the share that catch the body (at least 60%)', 'no chase cue on this build');
      } }
    // the wall kick (fight-feel.md section 3): the cue `wall_kick` with text rush (toward the rival) or push; wall kicks a match 1 to 4, read with the wall slams beside it
    { const wk = (r => ((r.cueText || {})['wall_kick:rush'] || 0) + ((r.cueText || {})['wall_kick:push'] || 0)), slams = sum(D.map(r => ((r.bh || {}).wall || {}).n || 0));
      if (D.some(r => (r.cues || {}).wall_kick) || sum(D.map(wk)) > 0) {
        // rulings-2026-10-23 11a: in AI play from a city start 0.2 to 2 a match; from the default start watched, not banded; with a human 1 to 4 (not read here)
        if (D[0].start === 'city') R.point('wallkick.perMatch', '§fight-feel 3', 'Wall kicks a match in AI play from a city start (0.2 to 2; with a human 1 to 4; the cue wall_kick with text rush or push)', { v: sum(D.map(wk)) / D.length, lo: 0.2, hi: 2, unit: 'num' });
        else R.info('wallkick.perMatch', '§fight-feel 3', 'Wall kicks a match in AI play from the default start (watched, not banded: the band of 0.2 to 2 is for a city start)', (sum(D.map(wk)) / D.length).toFixed(2) + ' a match', `${D.length} matches`);
        R.info('wallkick.detail', '§fight-feel 3', 'Wall kicks beside the wall slams', `${sum(D.map(wk))} kicks (rush ${sum(D.map(r => (r.cueText || {})['wall_kick:rush'] || 0))}, push ${sum(D.map(r => (r.cueText || {})['wall_kick:push'] || 0))}) and ${slams} wall slams in ${D.length} matches (${(slams / D.length).toFixed(2)} slams a match)`, 'a kick needs a send into a face that holds');
      } else R.pending('wallkick.perMatch', '§fight-feel 3', 'Wall kicks a match in AI play (0.2 to 2 from a city start; watched from the default start)', slams ? `no wall_kick cue in ${D.length} matches with ${slams} wall slams: the kick is off on this build or the AI never armed one (data/director/interrupts.json wallKick.enabled)` : 'no wall_kick cue and no wall slam: the kick is off on this build, or the start is not in town');
    }
    // the campaign (docs/design/campaign.md section 7, rulings-2026-10-26 item 5): rows only, read from `rec.campaign` once a campaign run writes it (the record is set out in docs/qa/rally-campaign-rows.md): { episodeSec, arc, columns: [{ n, ring, turned, places: [{ fromPair }] }], rescues: { n, won }, rematches: { n, won }, partner: { stages, won }, templates: [ids in play order], arcTemplates: { id: count over the arc so far } }
    { const C = D.filter(r => r.campaign);
      if (!C.length) for (const [id, what, band] of [['campaign.episode', 'An episode\'s length, median (40 to 50 minutes)', '40 to 50 min'], ['campaign.places', 'A column\'s places from the pair, each way, on a Half ring (322 to 806 columns; columns 1 to 4, the climax may lie farther)', '322 to 806 columns'], ['campaign.turns', 'Columns 1 to 4 that turn the ring (40 to 60%; raise minGain first, then lower turn.bonus: rulings-2026-10-26 item 5)', '40 to 60%'], ['campaign.partner', 'Stages won with a partner who joined mid-stage (read only, to tune x1.6)', 'reported'], ['campaign.rescues', 'Rescues won (30 to 60%)', '30 to 60%'], ['campaign.rematches', 'Rematches won after Previously on (50 to 75%: the lesson should help, not decide)', '50 to 75%'], ['campaign.templates', 'Templates repeated inside one episode (none); inside an arc at most 3', 'none; at most 3']]) R.pending(id, '§campaign 7', what, 'no campaign record: the campaign does not run on this build (rec.campaign, see docs/qa/rally-campaign-rows.md)');
      else {
        const med = a => { const b = a.slice().sort((x, y) => x - y); return b.length ? (b.length % 2 ? b[(b.length - 1) / 2] : (b[b.length / 2 - 1] + b[b.length / 2]) / 2) : NaN; };
        const cols14 = C.flatMap(r => (r.campaign.columns || []).filter(c => c.n >= 1 && c.n <= 4)), places = cols14.flatMap(c => (c.places || []).map(x => Math.abs(x.fromPair))), tot = (k, f) => C.reduce((a, r) => a + ((r.campaign[k] || {})[f] || 0), 0);
        R.point('campaign.episode', '§campaign 7', 'An episode\'s length, median (40 to 50 minutes)', { v: med(C.map(r => r.campaign.episodeSec)) / 60, lo: 40, hi: 50, unit: 'num' });
        R.add({ id: 'campaign.places', ref: '§campaign 7', what: 'A column\'s places from the pair, each way, on a Half ring: every place of columns 1 to 4 between 322 and 806 columns', status: places.length ? (places.every(x => x >= 322 && x <= 806) ? 'PASS' : 'FAIL') : 'PENDING', value: places.length ? `${places.length} places: the nearest ${Math.min(...places)}, the farthest ${Math.max(...places)}; ${places.filter(x => x < 322 || x > 806).length} outside` : 'no places recorded', band: '322 to 806 columns', note: `${C.length} episodes` });
        R.point('campaign.turns', '§campaign 7', 'Columns 1 to 4 that turn the ring (40 to 60%)', { v: cols14.length ? cols14.filter(c => c.turned).length / cols14.length : NaN, lo: 0.40, hi: 0.60, unit: 'pct', note: `${cols14.length} columns` });
        R.info('campaign.partner', '§campaign 7', 'Stages won with a partner who joined mid-stage (read only, to tune x1.6)', (tot('partner', 'stages') ? `${tot('partner', 'won')} of ${tot('partner', 'stages')}` : 'no such stage'), 'reported');
        R.point('campaign.rescues', '§campaign 7', 'Rescues won (30 to 60%)', { v: tot('rescues', 'n') ? tot('rescues', 'won') / tot('rescues', 'n') : NaN, lo: 0.30, hi: 0.60, unit: 'pct', note: `${tot('rescues', 'n')} rescues` });
        R.point('campaign.rematches', '§campaign 7', 'Rematches won after Previously on (50 to 75%)', { v: tot('rematches', 'n') ? tot('rematches', 'won') / tot('rematches', 'n') : NaN, lo: 0.50, hi: 0.75, unit: 'pct', note: `${tot('rematches', 'n')} rematches` });
        const dupEp = Math.max(0, ...C.map(r => { const c = {}; for (const t of (r.campaign.templates || [])) c[t] = (c[t] || 0) + 1; return Math.max(0, ...Object.values(c).map(x => x - 1)); })), dupArc = Math.max(0, ...C.map(r => Math.max(0, ...Object.values(r.campaign.arcTemplates || {}))));
        R.add({ id: 'campaign.templates', ref: '§campaign 7', what: 'Templates repeated inside one episode: none (hard); inside an arc at most 3', status: dupEp === 0 && dupArc <= 3 ? 'PASS' : 'FAIL', value: `the most repeats inside an episode ${dupEp}; the most uses of one template across an arc ${dupArc}`, band: 'none; at most 3', note: `${C.length} episodes` });
      } }
    // the daze, the sell and the rally (rulings-2026-10-23d section 7; rulings-2026-10-26 items 9 and 11), read from Encounter's cues (daze, sell, rally_link, rally_turn, rally_tech, rally_end) behind rally.enabled: a build or a run without the switch sends none, and every row is PENDING
    { const hasR = D.some(r => r.rally && r.rally.has), RL = r => (r.rally || {}), n = D.length, ends = D.flatMap(r => RL(r).ends || []), seqs = D.flatMap(r => RL(r).seqs || []);
      const why = 'no daze, sell or rally cue: the rally is off on this build (data/director/interrupts.json rally.enabled) or not on it (the park docs/director/pending/rally)';
      const med = a => { const b = a.slice().sort((x, y) => x - y); return b.length ? (b.length % 2 ? b[(b.length - 1) / 2] : (b[b.length / 2 - 1] + b[b.length / 2]) / 2) : NaN; };
      if (!hasR) for (const [id, what, band] of [['rally.dazes', 'Dazes a match, AI against AI (2 to 8)', '2 to 8'], ['rally.perMatch', 'Rallies a match (3 to 10)', '3 to 10'], ['rally.links', 'Links a rally, median (2 to 4); a rally\'s links are their own row, and the full-launch row counts a rally once, by its opening send (rulings-2026-10-26 item 11)', '2 to 4'], ['rally.repeat', 'Two links of one kind in a row, of the links (at most 25%)', 'at most 25%'], ['rally.autotech', 'Rallies ended by repetition, the tech by itself (at most 20%)', 'at most 20%'], ['rally.turns', 'Rallies that turn at least once (15 to 40%; 10 to 40% for AI v AI only if links and turns still conflict, rulings-2026-10-26 item 9)', '15 to 40%'], ['rally.time', 'Rally time, of match time (at most 25%)', 'at most 25%'], ['rally.sells', 'Sells a daze (reported)', 'reported']]) R.pending(id, '§rally 7', what, why);
      else {
        const dz = sum(D.map(r => RL(r).dazes || 0)), sl = sum(D.map(r => RL(r).sells || 0)), nr = ends.length, mins3 = sum(D.map(r => r.koAt)) / 60;
        R.point('rally.dazes', '§rally 7', 'Dazes a match, AI against AI (2 to 8; the cue daze with text start)', { v: dz / n, lo: 2, hi: 8, unit: 'num' });
        R.info('rally.dazeSrc', '§rally 7', 'Dazes by source', Object.entries(D.reduce((a, r) => { for (const [k, v] of Object.entries(RL(r).dazeSrc || {})) a[k] = (a[k] || 0) + v; return a; }, {})).map(([k, v]) => `${k} ${v}`).join(', ') || 'none', `${dz} dazes in ${n} matches`);
        R.point('rally.perMatch', '§rally 7', 'Rallies a match (3 to 10; the cue rally_end)', { v: nr / n, lo: 3, hi: 10, unit: 'num' });
        if (nr) {
          // GD rulings-2026-10-26 item 36 step 1: a turned rally is one rally, and the band counts EVERY link across both hands, the turn's own send as one (the new attacker's send after a turn); the opening send never counts, and a rally with no links counts 0. records.gd keeps no end for a turned hand: one entry is [the last hands' links, turns, live ticks of all hands, why, auto-tech, links of all hands without the turns' sends], so a rally's count is entry[5] + entry[1]
          R.point('rally.links', '§rally 7', 'Links a rally, median (2 to 4): every link across both hands of a rally, the turn\'s own send counted as one, the opening send not, a rally with none as 0 (rulings-2026-10-26 item 36). A rally\'s links are their own row; the full-launch row counts a rally once, by its opening send (item 11)', { v: med(ends.map(e => (e[1] + (e[5] == null ? e[0] : e[5])))), lo: 2, hi: 4, unit: 'num', note: `${nr} rallies (a turned hand is not a rally), ${sum(ends.map(e => (e[1] + (e[5] == null ? e[0] : e[5]))))} links (${(sum(ends.map(e => (e[1] + (e[5] == null ? e[0] : e[5])))) / nr).toFixed(2)} a rally); ${ends.filter(e => (e[1] + (e[5] == null ? e[0] : e[5])) === 0).length} with none` });
          R.info('rally.links.last', '§rally 7', 'Links a rally, median, the last hands\' links only (Encounter\'s probe; beside the band row)', `${med(ends.map(e => e[0]))} (${(sum(ends.map(e => e[0])) / nr).toFixed(2)} a rally, ${sum(ends.map(e => e[0]))} links in ${nr} rallies)`, 'reported');
          const links = seqs.reduce((a, q) => a + q.length, 0), rep2 = seqs.reduce((a, q) => a + q.filter((k, i) => i > 0 && k === q[i - 1]).length, 0);
          R.point('rally.repeat', '§rally 7', 'Two links of one kind in a row, of the links (at most 25%)', { v: links ? rep2 / links : NaN, hi: 0.25, unit: 'pct', note: `${rep2} of ${links} links` });
          R.point('rally.autotech', '§rally 7', 'Rallies ended by repetition: ended teched after a tech by itself (at most 20%)', { v: ends.filter(e => e[3] === 'teched' && e[4]).length / nr, hi: 0.20, unit: 'pct' });
          R.point('rally.turns', '§rally 7', 'Rallies that turn at least once (15 to 40%; it widens to 10 to 40% for AI v AI only if links and turns still conflict, rulings-2026-10-26 item 9)', { v: ends.filter(e => e[1] >= 1).length / nr, lo: 0.15, hi: 0.40, unit: 'pct' });
          R.point('rally.time', '§rally 7', 'Rally time, of match time (at most 25%; the live ticks of the rallies over the matches\' fight time)', { v: mins3 ? sum(ends.map(e => e[2])) / 60 / (mins3 * 60) : NaN, hi: 0.25, unit: 'pct' });
        } else for (const [id, what, band] of [['rally.links', 'Links a rally, median (2 to 4)', '2 to 4'], ['rally.repeat', 'Two links of one kind in a row (at most 25%)', 'at most 25%'], ['rally.autotech', 'Rallies ended by repetition (at most 20%)', 'at most 20%'], ['rally.turns', 'Rallies that turn at least once (15 to 40%)', '15 to 40%'], ['rally.time', 'Rally time, of match time (at most 25%)', 'at most 25%']]) R.pending(id, '§rally 7', what, 'daze cues but no rally_end: no rally finished in these matches');
        R.info('rally.sells', '§rally 7', 'Sells a daze (reported; the sold blows are mediums, the send is the heaviest blow of the sell)', dz ? `${(sl / dz).toFixed(2)} (${sl} sells for ${dz} dazes)` : 'no daze', 'reported');
      } }
    // launch anywhere (Game Design's thirteenth round, docs/design/qa-rows-2026-10-17.md L16): full launches a match, the AI against itself; every launch is watched, pops included
    if (D.some(r => r.pow && r.pow.has)) { const rallyOn = D.some(r => r.rally && r.rally.has && r.pow && r.pow.fullOpen), cnt = r => !(r.pow && r.pow.has) ? 0 : (rallyOn ? r.pow.fullOpen[0] + r.pow.fullOpen[1] : r.pow.full[0] + r.pow.full[1]);   // a match with no launch_power cue at all (no launch) counts 0 rather than voiding the row (one such match of 200 did, 2026-10-26)
      R.point('design.L16.ai', '§launch anywhere L16', 'Full launches a match, the AI against itself (power 0.7 or 0.8 or more at the send, after freshness; 6 to 12' + (rallyOn ? '; a rally counts once, by its opening send: its links\' sends are not counted, rulings-2026-10-26 item 11' : '') + ')', { v: sum(D.map(cnt)) / D.length, lo: 6, hi: 12, unit: 'num' }); }
    else R.pending('design.L16.ai', '§launch anywhere L16', 'Full launches a match, the AI against itself (power 0.8 or more at the send, after freshness; 6 to 12)', 'no launchPower on this build (launch anywhere is not on it)');
    R.point('10.newBiome', '§10', 'Launches that land in a different biome', { v: fl.filter(f => f.newBiome).length / fl.length, lo: 0.25, unit: 'pct' });
    R.point('10.underwater', '§10', 'Fight time underwater (both fighters)', { v: sum(D.map(r => r.underSec)) / sum(D.map(r => total(r.fightSec))), hi: 0.10, unit: 'pct' });
    R.pending('10.rest', '§10', 'Strike spacing, wind-up width, hit-stop floors, gap-close flight', 'read from data and atoms, not from a batch: Combat and Controls own them (needs the event log of the composer)');
  }

  // ---- 11. living destruction
  const LD = 'no hazard events in the sim yet (living destruction LD1 to LD3, docs/design/living-destruction-numbers.md)';
  if (D) {
    R.point('11.bleed', '§11', 'Low-tier bleed with every living-destruction source included (same measure as §4)', { v: sum(D.map(r => r.lowCas / r.pop0)) / (sum(D.map(r => r.lowSec)) / 60) * 100, hi: scale === 'game' ? 4 : 40, unit: 'num', note: '% of population per minute' });
    for (const [id, what] of [['fires', 'Spreading fires: 0.5 to 3 in matches with 5% of fight time in forest or villages'], ['forest', 'Forest burnt at the end among tier-3 matches: 15 to 60% of trees'], ['clouds', 'Cover-capable clouds 3 to 10'], ['slides', 'Real slides 0.5 to 2; at most 1 peak collapse'], ['quakes', 'Quakes in 30 to 70% of tier-4 matches, at most 2; rifts at most 1'], ['lava', 'Lava events 1 to 3 in tier-4 matches'], ['wear', 'Hazard share of all wear at most 15%']]) R.pending(`11.${id}`, '§11', what, LD);
  }
  // ---- the turntable: swings, jolts, the nudge and their association with the toll (game-design.md of ring-any-angle sections 10, 11, 13; RL-213 to RL-217)
  if (D) require('./swing-rows').rows(R, D, A, { fmt, wl });
  if (D) require('./clean-rows').rows(R, D, A, { fmt });   // the too-clean read (Game Design 2026-11-02): structures and ground on the whole ring
  return R.rows;
}

// Perfect blocks per 100 melee exchanges at the easy and hard AI levels (control-rules 6: easy 3 to 8, hard 12 to 20), from default-arm records played at that level.

// ---- the zip (melee-press-feel.md section 2c; docs/director/brawl-plan.md section 7.7). One record a zip in rec.zips (records.gd, from the zip_light and zip_heavy cues to zip_end).
// The table's numbers are the spec's (a zip strike 20 ki, a tell of 6 and a whole zip of 32 to 34 ticks; a zip heavy 30 ki, 10 and 52 to 54). PENDING while the build has no zip.
const ZIP = { light: { price: 20, tell: 6, whole: [32, 34] }, heavy: { price: 30, tell: 10, whole: [52, 54] } };
function zipBlock(R, D, wl, sum) {
  // A flight strike (flightStrikes) starts with the same cues as the old LT zip; records.gd marks it (fs). The table rows below read the old zip only,
  // flight strikes have their own (flightRows); the outcome rows and zip.brawl read both. Records made before 2026-12-03 carry no mark and read as old zips.
  const zips = D.flatMap(r => (r.zips || []).map(z => ({ ...z, seed: r.seed })));
  const old = zips.filter(z => !z.fs);
  const mins = sum(D.map(r => r.koAt)) / 60;
  if (!zips.length) { R.pending('zip', '§2c', 'The zip rows: lands clean, countered, caught, ki share, the price and travel tests, the exit rules, no brawl without a catch or a counter', 'the build has no zip (no zip_light or zip_heavy cue in these records)'); return; }
  const n = zips.length, enough = n >= 40;
  const kindOf = z => ZIP[z.kind] || ZIP.light;
  const clean = zips.filter(z => z.dmg > 0).length   /* a damage event that is not the guard kind: a blocked blow is counted in guard, not here */, countered = zips.filter(z => z.end === 'countered').length, caught = zips.filter(z => z.end === 'caught').length;
  const guard = zips.filter(z => z.guard > 0 && z.dmg === 0).length, dodged = zips.filter(z => z.end === 'done' && z.dmg === 0 && z.guard === 0).length;
  const shot = zips.filter(z => z.end === 'shot' || z.end === 'stopped').length, outrun = zips.filter(z => z.end === 'outrun').length, down = zips.filter(z => z.end === 'down').length;
  const pct = k => (100 * k / n).toFixed(1) + '%';
  R.info('zip.perMin', '§2c', 'Zips and flight strikes a minute, and by kind', `${(n / mins).toFixed(2)} a minute (${zips.filter(z => z.kind === 'light').length} strikes, ${zips.filter(z => z.kind === 'heavy').length} heavies, ${zips.filter(z => z.kind === 'big').length} big over ${n}; ${n - old.length} flight strikes)`, `${D.length} matches`);
  const rate = (id, what, k, lo, hi) => (enough ? R.rate(id, '§2c', what, { v: k / n, ci: wl(k, n), lo, hi }) : R.pending(id, '§2c', what, `${n} zips so far (at least 40 are needed): ${k} of them`));
  rate('zip.clean', 'Zips whose blow lands clean, against an opponent who answers (35 to 55%)', clean, 0.35, 0.55);
  rate('zip.countered', 'Zips countered by a tech or heavy strike (10 to 25%)', countered, 0.10, 0.25);
  rate('zip.caught', 'Zips that end with the zipper caught (20 to 35%)', caught, 0.20, 0.35);
  const spent = sum(D.map(r => (r.kiSpent || [0, 0])[0] + (r.kiSpent || [0, 0])[1])), zipKi = sum(old.map(z => kindOf(z).price));
  if (spent > 0 && old.length) R.point('zip.kiShare', '§2c', 'Ki spent on zips, as a share of all ki spent (at most 25%)', { v: zipKi / spent, hi: 0.25, unit: 'pct' });
  R.info('zip.reported', '§2c', 'Zips reported: blocked, dodged (a zip that completed and did no damage), stopped by a shot, outrun, knocked down, and every end', `blocked ${pct(guard)}, dodged ${pct(dodged)}, stopped by a shot ${pct(shot)}, outrun ${pct(outrun)}, down ${pct(down)}; ends ${JSON.stringify(zips.reduce((a, z) => { a[z.end || 'open'] = (a[z.end || 'open'] || 0) + 1; return a; }, {}))}`, `${n} zips in ${D.length} matches`);
  if (old.length) oldZipRows(R, old); else R.pending('zip.table', '§2c', 'The old LT zip table rows: price, tell, ticks in reach, travel floor, stick exits', 'no LT zip in this set (flight strikes are on): see the fs rows');
  flightRows(R, zips.filter(z => z.fs), spent, mins);
  const viol = sum(D.map(r => r.zipBrawlViol || 0));
  R.add({ id: 'zip.brawl', ref: '§2c', what: 'No brawl is announced during a zip or a flight strike unless the zipper is caught or countered (hard test)', status: viol ? 'FAIL' : 'PASS', value: viol ? `${viol} brawl_start cues during one with another text` : `0 over ${n}`, band: 'never', note: 'a brawl_start while it is open whose text is not caught or countered' });
  const dr = { start: sum(D.map(r => (r.drops || {}).start || 0)), land: sum(D.map(r => (r.drops || {}).land || 0)), end: sum(D.map(r => (r.drops || {}).end || 0)) };
  R.info('zip.drops', '§2c', 'The dropped state: drop_start, drop_land and drop_end (reported; every start should land and end, apart from a KO in the air)', `${dr.start} starts, ${dr.land} lands, ${dr.end} ends`, `${D.length} matches`);
}

// The old LT zip's own table (melee-press-feel.md section 2c): hard tests, over the zips that are not flight strikes.
function oldZipRows(R, zips) {
  const n = zips.length, kindOf = z => ZIP[z.kind] || ZIP.light;
  // hard tests
  // the price: the director prints it when the zip starts (feedKi, exact); the ki the zipper lost in that tick (price) also holds the regeneration and any gain of the same tick, so it is read as a check with a margin and its outliers are counted, not failed
  const haveFeed = zips.every(z => z.feedKi !== undefined);
  const badPrice = zips.filter(z => z.feedKi !== undefined ? Math.abs(z.feedKi - kindOf(z).price) > 0.001 : Math.abs(z.price - kindOf(z).price) > 0.5);   // the printed price where the record has it (exact), else the ki a tick later (a zip shot in the tick it started has no printed price)
  const noisy = zips.filter(z => z.feedKi !== undefined && Math.abs(z.price - kindOf(z).price) > 0.5).length;
  R.add({ id: 'zip.price', ref: '§2c', what: 'A zip costs exactly the table ki, paid at the press (hard test)', status: badPrice.length ? 'FAIL' : 'PASS', value: badPrice.length ? `${badPrice.length} of ${n} off the table, first: ${badPrice[0].kind} paid ${haveFeed ? badPrice[0].feedKi : badPrice[0].price}, seed ${badPrice[0].seed}` : `${n} of ${n} on the table${haveFeed ? '' : ' (read from the ki a tick later: within 0.5)'}`, band: 'strike 20, heavy 30', note: haveFeed ? `read from the director's own line at the press (exact); the ki the zipper lost in that same tick is off the table by more than 0.5 in ${noisy} of ${n} (a gain or a regeneration landing in the tick), reported and not failed` : 'read as the ki the zipper held the tick before the cue less the ki after it (within 0.5, the regeneration of one tick); records made before the harness read the director line' });
  const noFeed = zips.filter(z => z.feedKi === undefined), anyFeed = noFeed.length < n;
  R.add({ id: 'zip.price.kept', ref: '§2c', what: 'Every zip record keeps the price the director printed at its press, one that ended in its first tick included (harness test)', status: !anyFeed ? 'PENDING' : noFeed.length ? 'FAIL' : 'PASS', value: !anyFeed ? 'no zip in this set has a printed price (records made before the harness read the director line)' : noFeed.length ? `${noFeed.length} of ${n} zips without a printed price, first: ${noFeed[0].kind} ended ${noFeed[0].end || 'open'} after ${noFeed[0].endTicks} ticks, seed ${noFeed[0].seed}` : `${n} of ${n} zips keep the printed price`, band: 'all of them', note: 'a zip that ended in the tick it started was closed by its zip_end before the feed was read and lost the price; the zip.price row then fell back to the ki a tick later, which a same-tick guard drain makes look off the table' });
  const badTell = zips.filter(z => z.tell !== kindOf(z).tell || z.dur < kindOf(z).whole[0] || z.dur > kindOf(z).whole[1] + 12);
  R.add({ id: 'zip.table', ref: '§2c', what: 'A zip tell is the table ticks and its whole length is in the table range for the default exit (hard test; the ticks in reach are the zip.reach row)', status: badTell.length ? 'FAIL' : 'PASS', value: badTell.length ? `${badTell.length} of ${n} off the table, first: ${badTell[0].kind} tell ${badTell[0].tell}, whole ${badTell[0].dur}, seed ${badTell[0].seed}` : `${n} of ${n} on the table`, band: 'strike tell 6, whole 32 to 34; heavy tell 10, whole 52 to 54 (up to 12 more for a longer exit)', note: 'the tell and the whole length; the ticks in reach are read from the cues in the next row' });
  // ticks in reach (Encounter: zip_light and zip_heavy carry the plan in x and y; zip_out carries amount = in reach before the blow, dur = after, k = reading 0 speed, 1 tech, 2 held)
  const PLAN = { light: [[4, 6], [4, 4]], heavy: [[12, 10], [6, 8]] };   // the table's in reach before and after; the second pair is the zip away (4 and 4, 6 and 8)
  const badPlan = zips.filter(z => z.rinP !== undefined && !PLAN[z.kind === 'heavy' ? 'heavy' : 'light'].some(p => p[0] === z.rinP && p[1] === z.routP));
  const played = zips.filter(z => z.rin >= 0);
  const reachOk = z => {
    const heavy = z.kind === 'heavy';
    if (!heavy) return z.reading === 2 ? (z.rin === 8 && z.rout === 6) : ((z.rin === 4 && z.rout === 6) || (z.rin === 4 && z.rout === 4));
    // a heavy: 12 before and 10 after; each tap in the tell takes 4 off the time in reach (two at most); a held heavy lengthens the tell, the table gives no reach for it; the zip away 6 and 8
    return (z.rout === 10 && (z.reading === 2 ? z.rin >= 12 : [12, 8, 4].includes(z.rin))) || (z.rin === 6 && z.rout === 8);
  };
  const badReach = played.filter(z => !reachOk(z));
  R.add({ id: 'zip.reach', ref: '§2c', what: 'The ticks in reach before and after the blow are exactly the table: strike 4 and 6 (8 before when held), heavy 12 and 10 (4 off a rushed tap, two at most) (hard test)', status: (badPlan.length || badReach.length) ? 'FAIL' : (played.length ? 'PASS' : 'PENDING'), value: badPlan.length ? `${badPlan.length} of ${n} planned off the table, first: ${badPlan[0].kind} ${badPlan[0].rinP} before, ${badPlan[0].routP} after, seed ${badPlan[0].seed}` : (badReach.length ? `${badReach.length} of ${played.length} off the table, first: ${badReach[0].kind} reading ${badReach[0].reading}, ${badReach[0].rin} before, ${badReach[0].rout} after, seed ${badReach[0].seed}` : (played.length ? `${played.length} played zips and ${n} plans on the table` : 'no zip reached its blow yet (no zip_out)')), band: 'strike 4 and 6 (held 8 before); heavy 12 and 10', note: 'the plan is read at the press; the played ticks at zip_out. A zip countered or caught before its blow has no zip_out and is not read. The zip away shapes (4 and 4, 6 and 8) are accepted' });
  const floor = d => Math.max(4, Math.ceil(d / 3));
  const badTravel = zips.filter(z => (z.in > 0 && z.in < floor(z.d0)) || (z.outN >= 0 && z.outN < floor(z.wayBh)));
  R.add({ id: 'zip.travel', ref: '§2c', what: 'Travel is never under the floor, each way: at least max(4, ceil(distance in bh / 3)) ticks (hard test; creative rulebook, was Legal RL-076)', status: badTravel.length ? 'FAIL' : 'PASS', value: badTravel.length ? `${badTravel.length} of ${n} under the floor, first: way in ${badTravel[0].in} ticks over ${badTravel[0].d0} bh, way out ${badTravel[0].outN} over ${badTravel[0].wayBh} bh, seed ${badTravel[0].seed}` : `${n} of ${n} at or over the floor`, band: 'at least max(4, ceil(bh / 3)) ticks', note: 'the way in is the cue n over the start distance; the way out is zip_out n over the path from the zipper to the exit point' });
  const out = zips.filter(z => z.out !== '' && z.out !== 'home');
  const badExit = out.filter(z => z.exitBh > 12.5 + 0.01 || z.inside);
  R.add({ id: 'zip.exit', ref: '§2c', what: 'No stick exit over 12.5 bh from the rival or inside the ground or a building; the home exit is exempt (hard test)', status: badExit.length ? 'FAIL' : (out.length ? 'PASS' : 'PENDING'), value: badExit.length ? `${badExit.length} of ${out.length} bad, first: ${badExit[0].out} exit ${badExit[0].exitBh} bh, inside ${badExit[0].inside}, seed ${badExit[0].seed}` : (out.length ? `${out.length} exits checked (${zips.length - out.length} home)` : 'no zip left by a stick exit yet'), band: 'at most 12.5 bh, never inside', note: 'inside is World blockedAt at the exit point with no margin' });
}

// Flight strikes (playable-build.md section 1; data/director/interrupts.json zip.flightStrikes). X, Y, B: a tell of 6, 10, 14 ticks and 10, 15, 20 ki plus up to
// 10 by distance; a chained link costs 1.5x the one before and may halve its tell (4 at least). The line and the arcs are in reach 1 tick each side; the zip and
// the parting shot keep the zip's own (X 4 and 6, Y and B 12 and 10). The way in is at least max(4, ceil(bh / 3)) ticks.
const FS = { x: { tell: 6, ki: 10, reach: [4, 6] }, y: { tell: 10, ki: 15, reach: [12, 10] }, b: { tell: 14, ki: 20, reach: [12, 10] } };
function flightRows(R, z, spent, mins) {
  const n = z.length;
  if (!n) { R.pending('fs', '§flight', 'The flight strike rows: price, tell, ticks in reach, travel, speed, ki share, cut off, exits', 'no flight strike in these records (off, or records made before 2026-12-03)'); return; }
  const hard = (id, what, bad, of, band, first, note = '') => R.add({ id, ref: '§flight', what, status: bad.length ? 'FAIL' : of ? 'PASS' : 'PENDING', value: bad.length ? `${bad.length} of ${of}, first: ${first(bad[0])}, seed ${bad[0].seed}` : `0 of ${of}`, band, note });
  const by = f => Object.entries(z.reduce((a, x) => { a[f(x)] = (a[f(x)] || 0) + 1; return a; }, {})).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v}`).join(', ');
  R.info('fs.perMin', '§flight', 'Flight strikes a minute, by button and path', `${(n / mins).toFixed(2)} a minute (${by(x => x.btn)}; ${by(x => x.path)})`, `${n} strikes`);
  const priced = z.filter(x => x.feedKi !== undefined), m = x => Math.pow(1.5, x.link || 0);
  hard('fs.price', 'A flight strike costs a price inside its table range: the button\'s ki plus 0 to 10 by distance, times 1.5 a chain link (hard test)', priced.filter(x => x.feedKi < FS[x.btn].ki * m(x) - 0.5 || x.feedKi > (FS[x.btn].ki + 10) * m(x) + 0.5), priced.length, 'X 10-20, Y 15-25, B 20-30, x1.5 a link', x => `${x.btn} link ${x.link} paid ${x.feedKi}`, `the price as the director prints it (rounded); ${n - priced.length} strikes without a printed price are not read`);
  const half = t => Math.max(4, Math.round(t / 2));
  hard('fs.tell', 'A flight strike\'s tell is the table\'s ticks, or on a chain link half of it, 4 at least (hard test)', z.filter(x => !(x.tell === FS[x.btn].tell || (x.link > 0 && x.tell === half(FS[x.btn].tell)))), n, 'X 6, Y 10, B 14', x => `${x.btn} link ${x.link} tell ${x.tell}`);
  const reach = x => (x.path === 'line' || x.path === 'over' || x.path === 'under' ? [1, 1] : FS[x.btn].reach);
  hard('fs.reach', 'The planned ticks in reach before and after the blow are the path\'s (hard test)', z.filter(x => x.rinP !== reach(x)[0] || x.routP !== reach(x)[1]), n, 'line and arcs 1 and 1; zip and parting X 4 and 6, Y and B 12 and 10', x => `${x.btn} ${x.path} ${x.rinP} and ${x.routP}`);
  const flown = z.filter(x => x.feedBh !== undefined && x.path !== 'over' && x.path !== 'under');
  hard('fs.travel', 'The planned way in is never under max(4, ceil(bh / 3)) ticks for the distance at the press (hard test; creative rulebook)', flown.filter(x => x.in < Math.max(4, Math.ceil((x.feedBh - 0.5) / 3))), flown.length, 'at least max(4, ceil(bh / 3))', x => `${x.in} ticks over ${x.feedBh} bh`, 'arcs fly a loop and are not read; the distance is the printed one, rounded');
  const fast = z.filter(x => (x.mi || 0) > 3.005 || (x.mo || 0) > 3.005);
  R.info('fs.speed', '§flight', 'Flight strikes with a tick over 3 body heights of real travel (reported; with Animation, creative rulebook)', `${fast.length} of ${n}; the fastest tick ${Math.max(0, ...z.map(x => Math.max(x.mi || 0, x.mo || 0))).toFixed(2)} bh`, 'a moving target stretches the flight');
  if (spent > 0) R.info('fs.kiShare', '§flight', 'Ki spent on flight strikes, as a share of all ki spent (no bar yet; the old zip\'s 25% was the zip\'s)', fmt.pct(sum(priced.map(x => x.feedKi)) / spent), 'by the printed prices');
  hard('fs.cut', 'No flight strike is paid for and stopped within 2 ticks (hard test)', z.filter(x => x.end === 'stopped' && x.endTicks >= 0 && x.endTicks <= 2), n, 'none', x => `${x.btn} ${x.path} link ${x.link} after ${x.endTicks} tick`);
  const out = z.filter(x => x.out !== '' && x.out !== 'home');
  hard('fs.exit', 'No flight strike exit point over 12.5 bh from the rival or inside the ground or a building (the old zip\'s rule; no design line for flight strikes yet)', out.filter(x => x.exitBh > 12.5 + 0.01 || x.inside), out.length, 'at most 12.5 bh, never inside', x => `${x.path} exit ${x.exitBh} bh, inside ${x.inside}`, 'inside is World blockedAt with no margin, which counts a building within a blast\'s reach in depth; the zip path goes home and is exempt');
}

// ---- the double hit (brawl-second-pass.md section 7; brawl-plan.md section 9): a trade still level at 240 ticks ends with both fighters hit. rec.doubleHits (the double_hit cue), rec.doubles (damage to each at the landing and the
// separation 30 ticks later), rec.brawl.ends.double (the brawl_end text). PENDING while the build has no double hit.
function doubleBlock(R, D, wl, sum) {
  const hits = sum(D.map(r => r.doubleHits || 0)), ends = sum(D.map(r => ((r.brawl || {}).ends || {}).double || 0));
  if (!hits && !ends) { R.pending('double', '§7 second pass', 'The double hit rows: a match rate, matches with one, never over 4, both hit, the aftermath', 'the build has no double hit (no double_hit cue and no brawl_end double in these records)'); return; }
  const per = D.map(r => ((r.brawl || {}).ends || {}).double || 0), n = D.length, withOne = per.filter(x => x > 0).length;
  R.info('double.perMatch', '§7 second pass', 'Double hits a match, the AI against itself (reported; the band 0.5 to 2 is for a presser against the medium AI: the double.presser rows)', (sum(per) / n).toFixed(2), `${n} matches; none is in order between AIs (no level trade lasts 240 ticks)`);
  R.info('double.matchesWith', '§7 second pass', 'Matches with at least one double hit, the AI against itself (reported)', `${(100 * withOne / n).toFixed(1)}% (${withOne} of ${n})`, 'the band 35 to 65% is for a presser against the medium AI');
  const most = Math.max(...per);
  R.add({ id: 'double.max', ref: '§7 second pass', what: 'Never more than 4 double hits in one match (hard test)', status: most > 4 ? 'FAIL' : 'PASS', value: `the most in one match is ${most}`, band: 'at most 4', note: `${n} matches` });
  R.add({ id: 'double.cue', ref: '§7 second pass', what: 'Every double_hit cue ends its brawl with the text double, and every double end follows a cue (hard test; a KO in the 8 ticks between may cost one)', status: Math.abs(hits - ends) > Math.max(1, Math.round(0.02 * hits)) ? 'FAIL' : 'PASS', value: `${hits} cues, ${ends} double ends`, band: 'equal (within 2%)', note: '' });
  const dl = D.flatMap(r => r.doubles || []);
  if (dl.length) {
    const offTick = dl.filter(d => d.dur !== undefined && (d.dur < 240 || d.dur > 244));
    R.add({ id: 'double.trade240', ref: '§7 second pass', what: 'Every double hit comes from a trade level for 240 ticks (hard test: the cue\'s dur, the trade\'s length, is 240 to 244)', status: offTick.length ? 'FAIL' : 'PASS', value: offTick.length ? `${offTick.length} of ${dl.length} off, first dur ${offTick[0].dur}` : `${dl.length} of ${dl.length} at 240 to 244`, band: '240 to 244', note: 'a hit freeze may add a tick or two' });
    const none = dl.filter(d => !(d.dmgA > 0 && d.dmgB > 0));
    R.add({ id: 'double.both', ref: '§7 second pass', what: 'Both fighters are hit by a double hit (hard test)', status: none.length ? 'FAIL' : 'PASS', value: none.length ? `${none.length} of ${dl.length} hit only one or neither` : `${dl.length} of ${dl.length} hit both`, band: 'both take damage on the landing tick', note: 'damage events on the landing tick and the next, by victim' });
    const m = a => a.reduce((x, y) => x + y, 0) / a.length;
    R.info('double.after', '§7 second pass', 'The double hit: damage to each and the separation 30 ticks after the landing (reported; the rule: 4 brawl lights each, thrown back 6 bh each way, so about 12 bh apart from the centre)', `${m(dl.map(d => d.dmgA)).toFixed(1)} and ${m(dl.map(d => d.dmgB)).toFixed(1)} damage; apart ${m(dl.map(d => d.sep0)).toFixed(1)} bh at the throw, ${m(dl.map(d => d.sep30)).toFixed(1)} bh after 30 ticks`, `${dl.length} double hits`);
  }
}

// ---- Game Design's rows from the second pass (docs/design/brawl-second-pass.md section 11), read from the AI's own matches. Each is PENDING until the build has the cue or the blow text it needs.
// Perfect blocks per 100 blows by strength (reported until the first three-strength baseline): lights, mediums, heavies, from rec.cueText 'perfect_block:<strength>' over rec.brawl.blows; the build's own names go in STRENGTH.
const STRENGTH = { light: ['light'], medium: ['medium'], heavy: ['heavy'] };
function secondPassRows(R, D, sum) {
  const mins = sum(D.map(r => ((r.brawl || {}).lens || []).reduce((a, b) => a + b, 0))) / 3600;   // minutes of brawl (live ticks)
  const blows = {}, pbs = {}, ct = {};
  for (const r of D) {
    for (const [k, v] of Object.entries((r.brawl || {}).blows || {})) blows[k] = (blows[k] || 0) + v;
    for (const [k, v] of Object.entries(r.cueText || {})) ct[k] = (ct[k] || 0) + v;
  }
  const pbOf = names => sum(names.map(n => ct['pbstrength:' + n] || 0)), blowOf = names => sum(names.map(n => blows[n] || 0));
  const parts = [];
  for (const [kind, names] of Object.entries(STRENGTH)) { const b = blowOf(names); parts.push(`${kind} ${b ? (100 * pbOf(names) / b).toFixed(2) : '-'} (${pbOf(names)} over ${b})`); }
  const typed = sum(Object.keys(ct).filter(k => k.startsWith('pbstrength:')).map(k => ct[k]));
  R.info('7.pb.byStrength', '§7 second pass', 'Perfect blocks per 100 blows by strength (reported; held as bands after the first three-strength baseline: lights 0.5 to 1.5, mediums 2 to 6, heavies 6 to 15 at medium)', typed ? parts.join('; ') : 'no perfect block carries its strength on this build (the stagger source)', `${D.length} matches; the total per 100 blows is retired as a band`);
  // energy (Game Design, rulings-2026-12-03.md (c)): every energy attack against all attacks, 5% or more. Energy attacks: shots (every projectile fired: blasts, lobs, mines and the rest),
  // beams and streams (beam_fire), and the brawl's bolt and blast blows, which fire no projectile. All attacks adds the other brawl blows (a zip's or flight strike's own blow taken out)
  // and every zip and flight strike once. Grabs are not counted.
  const what = 'Energy attacks (shots, beams and streams, bolt and blast blows) as a share of all attacks, flight strikes among them (at least 5%)';
  if (D.length && D.every(r => r.brawl && r.brawl.zipBlows !== undefined)) {
    const eb = sum(Object.keys(blows).filter(k => /energy|bolt|blast/.test(k)).map(k => blows[k])), allB = sum(Object.values(blows));
    const shots = sum(D.map(r => (r.fxCounts || {}).shot_fire || 0)), beams = sum(D.map(r => (r.cues || {}).beam_fire || 0));
    const strikes = sum(D.map(r => (r.zips || []).length)), zipBlows = sum(D.map(r => r.brawl.zipBlows));
    const energy = eb + shots + beams, all = energy + Math.max(0, allB - eb - zipBlows) + strikes;
    if (all) R.point('10.energy.share', '§5b', what, { v: energy / all, lo: 0.05, unit: 'pct', note: `energy ${energy} (shots ${shots}, beams ${beams}, blows ${eb}) of ${all}; ${strikes} flight strikes and zips` });
    else R.pending('10.energy.share', '§5b', what, 'no attack in these records');
  } else R.pending('10.energy.share', '§5b', what, 'records that do not count flight-strike blows apart (made before 2026-12-03)');
  // the medium AI winds up a medium or a heavy 4 to 10 times in a minute of brawl
  const wu = sum(D.map(r => (r.cueText || {})['windup:start'] || 0)), hasWu = D.some(r => (r.cueText || {})['windup:start']);
  if (hasWu && mins > 0) R.point('10.windup.perMin', '§1 second pass', 'The AI winds up or charges a medium or a heavy, a minute of brawl, per fighter (4 to 10; an AI-against-AI match has two fighters, so the total is counted twice: ' + (wu / mins).toFixed(1) + ' in all)', { v: wu / mins / 2, lo: 4, hi: 10, unit: 'num' });
  else R.pending('10.windup.perMin', '§1 second pass', 'The AI winds up or charges a medium or a heavy, a minute of brawl (4 to 10)', 'the build has no windup cue (the three strengths are C2a)');
}

// The crossing start (World's demo start; 100 matches): buildings.md section 4 and depth.md section 9. Rows read from default-arm records played with --start=crossing.
function crossingRows(recs) {
  const rows = [], n = recs.length;
  if (!n) return [{ id: 'x.bodies', ref: 'buildings §4', what: 'Bodies into buildings a match, from a crossing start (4 to 8)', status: 'PENDING', value: 'no crossing run', band: '4 to 8', note: '' }];
  const bodies = recs.map(r => (r.landingsAll || {}).brunt || 0), walls = recs.map(r => ((r.bh || {}).wall || {}).n || 0);
  const mean = a => a.reduce((x, y) => x + y, 0) / a.length, mb = mean(bodies), mw = mean(walls), len = recs.map(r => r.koAt).filter(x => x > 0).sort((a, b) => a - b);
  rows.push({ id: 'x.bodies', ref: 'buildings §4', what: 'Bodies into buildings a match, from a crossing start (4 to 8; landings that end on a building over every launch)', status: mb >= 4 && mb <= 8 ? 'PASS' : 'FAIL', value: mb.toFixed(2) + ' a match', band: '4 to 8', note: `${n} matches; point estimate` });
  rows.push({ id: 'x.wall', ref: 'buildings §4', what: 'Wall slams a match, from a crossing start (1 to 3; building_hit with outcome wall)', status: mw >= 1 && mw <= 3 ? 'PASS' : 'FAIL', value: mw.toFixed(2) + ' a match', band: '1 to 3', note: `${n} matches; point estimate` });
  rows.push({ id: 'x.length', ref: 'balance §9', what: 'Match length from a crossing start: median, 10th percentile (reported; the bands are those of the default arm)', status: 'INFO', value: len.length ? `${median(len).toFixed(1)} s, p10 ${len[Math.floor(len.length * 0.1)].toFixed(1)} s` : 'no data', band: 'reported', note: `${n} matches` });
  rows.push({ id: 'x.depth.cap', ref: 'depth §9', what: 'The brawl centre, in depth, outside a flight, a knock-back or a blow closing step: never over 1.2 bh a second (hard)', status: 'PENDING', value: 'depth is off on main: no depth state in the records', band: 'never over 1.2 bh a second', note: 'waits for depth D1a on main and a records field for the centre in depth' });
  rows.push({ id: 'x.depth.streets', ref: 'depth §9', what: 'Changes of street a match, from a crossing start (reported, then a band; first guess 2 to 6)', status: 'PENDING', value: 'depth is off on main', band: 'reported', note: 'waits for depth D1a' });
  return rows;
}

// mediumRecs: the main default arm's records (the medium AI), read only for the order row; the medium band itself is 7.pb.perMin.medium in evaluate.
function levelRows(byLevel, mediumRecs) {
  const MIN = { easy: [0.5, 2.5], hard: [2, 6.5] }, OLD = { easy: [3, 8], hard: [12, 20] }, rows = [];
  for (const [level, recs] of Object.entries(byLevel)) {
    const m = recs.reduce((a, r) => a + Object.values(r.melee).reduce((x, y) => x + y, 0), 0), pb = recs.reduce((a, r) => a + ((r.cues || {}).perfect_block || 0), 0);
    const mins = recs.reduce((a, r) => a + r.koAt, 0) / 60, blows = recs.reduce((a, r) => a + Object.values((r.brawl || {}).blows || {}).reduce((x, y) => x + y, 0), 0);
    const [lo, hi] = MIN[level], v = mins ? pb / mins : NaN, old = m ? pb / m * 100 : NaN, perBlow = blows ? pb / blows * 100 : NaN;
    rows.push({ id: '7.pb.perMin.' + level, ref: '§7', what: `Perfect blocks a minute, ${level} AI (${lo} to ${hi}; Game Design, melee-press-feel 9f)`, status: Number.isFinite(v) ? (v >= lo && v <= hi ? 'PASS' : 'FAIL') : 'PENDING', value: Number.isFinite(v) ? v.toFixed(2) : 'no data', band: `${lo} to ${hi}`, note: `${recs.length} default-arm matches at ${level}; point estimate; per 100 blows ${Number.isFinite(perBlow) ? perBlow.toFixed(2) : '-'}` });
    rows.push({ id: '7.pb.' + level, ref: '§7', what: `Perfect blocks per 100 melee exchanges, ${level} AI (the old basis, reported; ${OLD[level][0]} to ${OLD[level][1]} before the brawl)`, status: 'INFO', value: Number.isFinite(old) ? old.toFixed(2) : 'no data', band: '', note: `${recs.length} default-arm matches at ${level}` });
  }
  // the sixth round (f): the order is what matters: hard at least 1.5 times medium, and medium at least 1.2 times easy
  const pm = recs => { const mins = (recs || []).reduce((a, r) => a + r.koAt, 0) / 60, pb = (recs || []).reduce((a, r) => a + ((r.cues || {}).perfect_block || 0), 0); return mins ? pb / mins : NaN; };
  const e = pm(byLevel.easy), h = pm(byLevel.hard), md = pm(mediumRecs);
  if ([e, h, md].every(Number.isFinite)) {
    const okH = h >= 1.5 * md, okM = md >= 1.2 * e;
    rows.push({ id: '7.pb.order', ref: '§14 sixth round', what: 'Perfect blocks a minute keep their order across the levels: hard at least 1.5 times medium, and medium at least 1.2 times easy', status: okH && okM ? 'PASS' : 'FAIL', value: `easy ${e.toFixed(2)}, medium ${md.toFixed(2)}, hard ${h.toFixed(2)}: hard over medium ${(h / md).toFixed(2)}, medium over easy ${(md / e).toFixed(2)}`, band: 'hard/medium at least 1.5; medium/easy at least 1.2', note: 'point estimates, one run per level' });
  } else rows.push({ id: '7.pb.order', ref: '§14 sixth round', what: 'Perfect blocks a minute keep their order across the levels (hard at least 1.5 times medium; medium at least 1.2 times easy)', status: 'PENDING', value: 'needs the easy and hard level runs and the medium default arm', band: 'hard/medium at least 1.5; medium/easy at least 1.2', note: '' });
  return rows;
}

module.exports = { crossingRows, levelRows, evaluate, hasEvent, protagonistRate, mirrorEffects, median, q, fmt, SCALES, PLANET };
