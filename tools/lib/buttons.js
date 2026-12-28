'use strict';
// How data/combat/buttons.json is read (docs/combat/button-table.md): which line of a row prints in a build. Shared by its cross-reference rules (xref-buttons.js) and by tools/buttons.mjs.
// The HUD has its own reading in GDScript; this is the one to check it against.
const KINDS = ['text', 'same', 'plain', 'no', 'never', 'unused', 'silent'];

/** What a line is: one of KINDS ('' for none). A refusal carries a `short` too, so `text` is looked for by its own key. */
function kindOf(line) { return KINDS.find((k) => line && Object.prototype.hasOwnProperty.call(line, k)) || ''; }

/** The value at `path` in a document, or undefined. */
function at(doc, path) { return path.reduce((o, k) => (o === undefined || o === null ? undefined : o[k]), doc); }

/** Is a switch on? `read(file)` returns the parsed file. A switch that isn't built is off, unless `plans` names its plan. */
function isOn(sw, read, plans = []) {
  if (!sw) return false;
  if (sw.built === false) return plans.includes(sw.plan);
  return at(read(sw.file), sw.path) === ('is' in sw ? sw.is : true);
}

/** The fight whose lines a row uses: its own, or the one its fight is like (practice is like one on one). */
function fightOf(doc, row, fight) {
  if (row.in[fight]) return fight;
  const like = (doc.fights[fight] || {}).like;
  return like && row.in[like] ? like : '';
}

/** The first line whose switches are all on, with `same` followed. null when the row has none for this fight. */
function pick(doc, row, fight, on) {
  const f = fightOf(doc, row, fight);
  if (!f) return null;
  const line = row.in[f].find((l) => (l.if || []).every(on));
  if (line && line.same && line.same !== f) return pick(doc, row, line.same, on);
  return line || null;
}

const acts = (press) => [].concat(press.action);

/** Whether this player has the setting that turns holding this button into two presses. */
const isToggled = (doc, a, value) => !!doc.toggles[a] && value(doc.toggles[a].option) === doc.toggles[a].is;

/** The press as this player has it, or null where they don't have it. A row for a setting (`option`) is only for a player who has it. For a hold or a let-go: a button whose hold is taken away (no_hold) goes, and where a setting turns only some of the buttons into two presses, those are the ones shown. For a tap: the line's `not_toggled` names the buttons this player's press holds from the start, so they go from this row. */
function pressFor(doc, row, value, line = {}) {
  if (row.option && value(row.option.id) !== row.option.is) return null;
  if (!row.press) return null;
  const as = (list) => (list.length ? { ...row.press, action: list.length > 1 ? list : list[0] } : null);
  if (!['hold', 'release'].includes(row.press.how)) return line.not_toggled ? as(acts(row.press).filter((a) => !(line.not_toggled.includes(a) && isToggled(doc, a, value)))) : row.press;
  const left = acts(row.press).filter((a) => !(doc.no_hold[a] && value(doc.no_hold[a]) === true));
  const two = left.filter((a) => isToggled(doc, a, value)), use = two.length ? two : left;
  return as(use);
}

/** The line's words for this player: text_toggle where every button on the press is two presses for them. */
function textFor(doc, press, line, value) {
  return (line.text_toggle && press && acts(press).every((a) => isToggled(doc, a, value)) && line.text_toggle) || line.text || line.no;
}

/** A press in words (Accessibility: a page is never only pictures): "LT and A, hold". `name(action)` is the button's name in the player's layout. Where the line says `toggle_once`, a player with two presses needs only the first. */
function sayPress(doc, press, name, value, line = {}) {
  const s = doc.say, list = acts(press), names = list.map(name), last = names.pop();
  const which = names.length ? `${names.join(', ')} ${s.or} ${last}` : last;
  const way = !press.stick ? '' : ['strike', 'move'].includes(list[0]) ? ` ${s.stick[press.stick]}` : `, ${s.steer} ${s.stick[press.stick]}`;
  const two = list.every((a) => isToggled(doc, a, value)) && doc.toggles[list[0]];
  const how = (two && (line.toggle_once ? two.once || s.how.tap : two[press.how])) || s.how[press.how];
  return `${[...(press.with || []).map(name), which].join(` ${s.and} `)}, ${how.replace('{stick}', way)}`;
}

module.exports = { KINDS, kindOf, at, isOn, fightOf, pick, isToggled, pressFor, textFor, sayPress };
