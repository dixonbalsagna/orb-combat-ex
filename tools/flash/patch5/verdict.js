// A FROZEN COPY, used only by ../patch-count.mjs: this file as Tools' patches 1 to 5 left it (on 5a8d825e9; Legal's "patch 5" count). Not the ordinary analyser: no gate reads it. Do not edit it in place.
// How a clip's analysis (tools/flash/wcag.js analyse) is shown: one place for the table columns and the verdict of the combined rule (Legal, RL-119 and RL-120), used by
// analyse-frames.js and run-pixels.mjs. PASS, OVER GATE or FAIL: FAIL when the worst second is over 3 on the primary reading (one-second memory), with the area threshold 15% lower,
// or with a two-second memory (general or red); OVER GATE when the primary reading is over 2.5 and nothing is over 3; PASS otherwise.
'use strict';

const HEADER = `${'general'.padStart(9)} ${'red'.padStart(7)} ${'area-15%'.padStart(9)} ${'2 s mem'.padStart(9)} ${'margin'.padStart(7)} ${'dips'.padStart(5)}  verdict (old/new; the worst of old, new and places decides)`;

// The readings (wcag.js, 2026-12-23): a number is shown as old/new with the places figures after the line, or alone for a report made before there were three.
const pair = (was, now, decided) => (typeof was === 'number' && typeof now === 'number' ? `${was}/${now}` : String(decided));

/** The readings of a result in words, "old 0.5/0.5/0.5 new 4/4/4 places 5/5/5 (flash_places.cjs 0123456789)" (primary / area-15% / two-second memory, general and red together), or '' when the report holds one reading only. */
function oldNew(r) {
  const c = r && r.combined;
  if (!c || !c.old || !c.new) return '';
  const f = (x) => [x.primary, x.lower, x.stricter === null || x.stricter === undefined ? 'n/a' : x.stricter].join('/');
  return `old ${f(c.old)} new ${f(c.new)}${c.places && r.places ? ` places ${f(c.places)} (${r.places.file} ${r.places.version})` : ''}`;
}

/** The columns of one result. margin = changes of the worst second within 15% above the area threshold, over the changes of that second (general + red). */
function columns(r) {
  const c = r.combined;
  const worst = r.general.worstSecond.length + r.red.worstSecond.length;
  const marg = r.general.marginal + r.red.marginal;
  const o = c.old || {}, n = c.new || {};
  const general = pair(r.general.flashesOld, r.general.flashesNew, r.general.flashes), red = pair(r.red.flashesOld, r.red.flashesNew, r.red.flashes);
  const stricter = c.stricter === null ? 'n/a' : pair(o.stricter, n.stricter, c.stricter);
  return `${general.padStart(9)} ${red.padStart(7)} ${pair(o.lower, n.lower, c.lower).padStart(9)} ${stricter.padStart(9)} ${(marg + '/' + worst).padStart(7)} ${String(r.dips.list.length).padStart(5)}  ${c.verdict}${c.reasons.length ? ': ' + c.reasons.join('; ') : ''}${c.crossChecked ? '' : ' (no two-second cross-check: the clip is too short)'}${c.places && r.places ? ` [places ${c.places.primary}/${c.places.lower}/${c.places.stricter === null ? 'n/a' : c.places.stricter}, ${r.places.file} ${r.places.version}]` : ''}`;
}

module.exports = { HEADER, columns, oldNew };
