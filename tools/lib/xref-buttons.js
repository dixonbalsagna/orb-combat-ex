'use strict';
// Cross-reference rules for Combat's data/combat/buttons.json and data/combat/grabs.json (docs/combat/button-table.md), called from xref-fight.js:
//   buttons-action    a press names an action nothing binds, or an action a pad or keyboard layout binds has no row
//   buttons-switch    a line's switch isn't in `switches`, a switch is used by no line, or its path holds no true or false
//   buttons-row       a row id twice, a group, a situation or a fight that isn't there, a mode of the menu left out
//   buttons-line      a list whose last line waits on a switch, one after a line that waits on none, or a `same` or `plain` that leads nowhere
//   buttons-differs   the two fights differ and the row doesn't say why, or it says why and they don't
//   buttons-word      a line names a button, or calls a blow light, heavy or strong (the words are quick, medium and big)
//   buttons-option    an option or a value the settings don't have
//   buttons-toggle    a line says to hold, or to let go, a button a setting turns into two presses, and has no words for that player (text_toggle)
//   buttons-glance    the first page of the pause menu (`glance`): a button of the default controller with no line, or with two; or a line in it that isn't sound
//   buttons-fill      a fighter that's built has nothing for a slot the rows ask for
//   grabs-piece       a posed grab that's in no wave, or the two files don't agree on a fighter
const { kindOf, at } = require('./buttons');

const BT = 'data/combat/buttons.json', GR = 'data/combat/grabs.json';
const BUTTONS = /\b(LB|RB|LT|RT|L3|R3|LS|RS|D-?pad|Start|Back button|View|Menu button|Space|Shift|Enter|Esc|Escape|Tab|(left|right) (stick|trigger|bumper|shoulder)|(move|strike) stick)\b|\b(press|hold|tap|mash) [ABXY]\b|\b[XYB]\b/;
const HOLDS = /\b(hold|let go|letting go)\b/i;
const WEIGHTS = /\b(light|heavy|strong) (blow|strike|hit|attack)s?\b/i;

function xrefButtons({ get, err, esc, isObj, docsFor }) {
  const t = get(BT);
  if (!isObj(t) || !Array.isArray(t.rows) || !isObj(t.switches)) return;
  const rows = t.rows.map((r, i) => [r, `/rows/${i}`]).filter(([r]) => isObj(r) && isObj(r.in));
  const list = (v) => (Array.isArray(v) ? v : v === undefined ? [] : [v]);
  const words = (text, path) => {
    if (typeof text !== 'string') return;
    const b = BUTTONS.exec(text), w = WEIGHTS.exec(text);
    if (b) err(BT, path, 'buttons-word', `"${b[0]}" names a button: the page draws it from the press, so a changed layout stays right`);
    if (w) err(BT, path, 'buttons-word', `"${w[0]}": the words are quick, medium and big`);
  };

  // the actions: what the game has, and what the layouts bind (the touch screen has its own page)
  const acts = get('data/input/actions.json'), lays = get('data/input/layouts.json');
  const bound = new Map();
  if (isObj(lays) && Array.isArray(lays.presets)) for (const p of lays.presets) {
    if (!isObj(p) || p.device === 'touch') continue;
    for (const [k, bs] of Object.entries(p)) if (/bindings$/i.test(k) && Array.isArray(bs)) for (const b of bs) if (isObj(b) && typeof b.action === 'string' && !bound.has(b.action)) bound.set(b.action, p.id);
  }
  const known = new Set(bound.keys());
  if (isObj(acts) && Array.isArray(acts.actions)) for (const a of acts.actions) if (isObj(a)) known.add(a.id);
  const alias = isObj(t.aliases) ? t.aliases : {};
  const used = new Set();
  for (const [r, p] of rows) if (isObj(r.press)) for (const k of ['action', 'with']) for (const a of list(r.press[k])) {
    used.add(a);
    if (bound.size && !known.has(a)) err(BT, `${p}/press/${k}`, 'buttons-action', `"${a}" is no action of data/input/actions.json and no layout binds it`);
  }
  for (const [a, b] of Object.entries(alias)) if (!a.startsWith('_') && bound.size && (!known.has(a) || !used.has(b))) err(BT, `/aliases/${esc(a)}`, 'buttons-action', `"${a}" stands for "${b}": one of them is on no layout or in no row`);
  for (const [a, preset] of bound) if (!used.has(a) && !(a in alias)) err(BT, '/rows', 'buttons-action', `the layout "${preset}" binds "${a}" and no row says what it does`);

  const opts = get('ui/data/options.json'), toggles = isObj(t.toggles) ? t.toggles : {};
  // the first page: every button of the default controller once, the ones that do nothing yet too
  const glance = list(t.glance).map((e, i) => [e, `/glance/${i}`]).filter(([e]) => isObj(e) && isObj(e.in));
  const pad = isObj(lays) && Array.isArray(lays.presets) ? lays.presets.find((p) => isObj(p) && p.device === 'pad' && p.default) : undefined;
  const on = new Map();
  if (pad) for (const [k, bs] of Object.entries(pad)) if (/bindings$/i.test(k) && Array.isArray(bs)) for (const b of bs) if (isObj(b) && !b.layer) {
    const c = list(b.controls !== undefined ? b.controls : b.control);
    if (c.length === 1) on.set(c[0], [...(on.get(c[0]) || []), b.action]);
  }
  for (const [c, as] of on) {
    const mine = glance.filter(([e]) => list(e.action).some((a) => as.includes(a)));
    if (!mine.length) err(BT, '/glance', 'buttons-glance', `"${c}" (${as.join(', ')}) has no line on the pause menu's first page: "Nothing yet." is a line too`);
    if (mine.length > 1) err(BT, `${mine[1][1]}/action`, 'buttons-glance', `"${c}" (${as.join(', ')}) has two lines on the pause menu's first page, "${mine[0][0].id}" and "${mine[1][0].id}"`);
  }
  for (const [e, p] of glance) {
    if (bound.size) for (const a of list(e.action)) if (!known.has(a)) err(BT, `${p}/action`, 'buttons-action', `"${a}" is no action of data/input/actions.json and no layout binds it`);
    for (const [f, ls] of Object.entries(e.in)) list(ls).forEach((l, i) => {
      if (!isObj(l)) return;
      if ((i === ls.length - 1) === !!l.if) err(BT, `${p}/in/${esc(f)}/${i}`, 'buttons-glance', l.if ? 'the last line waits on a switch: with it off, the button has no line' : 'the lines after this one are never read: it waits on no switch');
      for (const k of ['text', 'text_toggle']) words(l[k], `${p}/in/${esc(f)}/${i}/${k}`);
      if (list(e.action).some((a) => a in toggles) && HOLDS.test(l.text || '') && !l.text_toggle) err(BT, `${p}/in/${esc(f)}/${i}`, 'buttons-toggle', 'it says to hold: a player with that button set to press and press again needs a text_toggle');
    });
  }

  // the switches
  const asked = new Set();
  for (const [e, p] of glance) for (const [f, ls] of Object.entries(e.in)) list(ls).forEach((l, i) => list(isObj(l) ? l.if : []).forEach((s) => { if (!(s in t.switches)) err(BT, `${p}/in/${esc(f)}/${i}/if`, 'buttons-switch', `"${s}" is not in switches`); }));
  for (const [r, p] of rows) for (const [f, ls] of Object.entries(r.in)) list(ls).forEach((l, i) => list(isObj(l) ? l.if : []).forEach((s) => {
    asked.add(s);
    if (!(s in t.switches)) err(BT, `${p}/in/${esc(f)}/${i}/if`, 'buttons-switch', `"${s}" is not in switches`);
  }));
  for (const [id, s] of Object.entries(t.switches)) {
    if (id.startsWith('_') || !isObj(s)) continue;
    if (!asked.has(id)) err(BT, `/switches/${esc(id)}`, 'buttons-switch', `no line waits on "${id}"`);
    if (typeof s.file !== 'string' || !Array.isArray(s.path)) continue;
    const doc = get(s.file);
    if (typeof at(doc, s.path) !== 'boolean') err(BT, `/switches/${esc(id)}/path`, 'buttons-switch', `${s.file} has no true or false at ${s.path.join('.')}`);
  }

  // the rows: what they name
  const ids = new Set(), groups = new Set(list(t.groups).map((g) => (isObj(g) ? g.id : ''))), fights = isObj(t.fights) ? t.fights : {};
  const sayWhen = new Set();
  const setting = (path, o) => { if (isObj(opts) && isObj(opts.options) && !isObj(opts.options[o])) err(BT, path, 'buttons-option', `the settings have no "${o}"`); };
  for (const [a, o] of Object.entries(toggles)) if (isObj(o)) setting(`/toggles/${esc(a)}`, o.option);
  for (const [a, o] of Object.entries(isObj(t.no_hold) ? t.no_hold : {})) if (typeof o === 'string') setting(`/no_hold/${esc(a)}`, o);
  for (const [r, p] of rows) {
    if (ids.has(r.id)) err(BT, `${p}/id`, 'buttons-row', `"${r.id}" is there twice`);
    ids.add(r.id);
    if (!groups.has(r.group)) err(BT, `${p}/group`, 'buttons-row', `no group "${r.group}"`);
    if (r.when !== undefined) { sayWhen.add(r.when); if (!isObj(t.when) || !(r.when in t.when)) err(BT, `${p}/when`, 'buttons-row', `no situation "${r.when}"`); }
    if (isObj(r.press) && !(r.in.duel && r.in.horde)) err(BT, `${p}/in`, 'buttons-row', 'a press in a fight says what it does one on one and in Pile-On');
    if (isObj(r.option) && isObj(opts) && isObj(opts.options)) {
      const o = opts.options[r.option.id];
      if (!isObj(o) || !list(o.choices).includes(r.option.is)) err(BT, `${p}/option`, 'buttons-option', `the settings have no "${r.option.id}" with "${r.option.is}"`);
    }
  }
  if (isObj(t.when)) for (const w of Object.keys(t.when)) if (!w.startsWith('_') && !sayWhen.has(w)) err(BT, `/when/${esc(w)}`, 'buttons-row', `no row is about "${w}"`);
  const md = get('ui/data/modes.json');
  if (isObj(md) && Array.isArray(md.modes) && isObj(t.modes)) {
    const menu = md.modes.filter(isObj).map((m) => m.id);
    for (const m of menu) if (!(m in t.modes)) err(BT, '/modes', 'buttons-row', `the mode "${m}" has no fight here`);
    for (const m of Object.keys(t.modes)) if (!m.startsWith('_') && !menu.includes(m)) err(BT, `/modes/${esc(m)}`, 'buttons-row', `ui/data/modes.json has no mode "${m}"`);
  }

  // the lines: each list ends in one that always holds, and borrows only what's there
  const ordinary = new Set();
  for (const [r] of rows) if (isObj(r.press) && !r.press.with && ['tap', 'flick'].includes(r.press.how)) for (const a of list(r.press.action)) ordinary.add(a);
  for (const [r, p] of rows) for (const [f, ls] of Object.entries(r.in)) {
    if (!(f in fights)) err(BT, `${p}/in/${esc(f)}`, 'buttons-row', `no fight "${f}"`);
    list(ls).forEach((l, i) => {
      if (!isObj(l)) return;
      const here = `${p}/in/${esc(f)}/${i}`, last = i === ls.length - 1;
      if (last && l.if) err(BT, here, 'buttons-line', 'the last line waits on a switch: with it off, nothing says what the press does');
      if (!last && !l.if) err(BT, here, 'buttons-line', 'the lines after this one are never read: it waits on no switch');
      if (kindOf(l) === 'same' && (l.same === f || !r.in[l.same])) err(BT, `${here}/same`, 'buttons-line', `this row has no other lines for "${l.same}"`);
      if (typeof l.plain === 'string' && !rows.some(([x]) => x.id === l.plain && x !== r)) err(BT, `${here}/plain`, 'buttons-line', `no other row "${l.plain}"`);
      if (l.plain === true && !(isObj(r.press) && list(r.press.action).every((a) => ordinary.has(a)))) err(BT, `${here}/plain`, 'buttons-line', 'no row says what the ordinary press of this button does');
      if (isObj(r.press) && ['hold', 'release'].includes(r.press.how) && list(r.press.action).some((a) => a in toggles) && HOLDS.test(l.text || '') && !l.text_toggle) err(BT, here, 'buttons-toggle', 'it says to hold: a player with that button set to press and press again needs a text_toggle');
      for (const k of ['short', 'text', 'text_toggle', 'no', 'never']) words(l[k], `${here}/${k}`);
      if (l.toggle_once && !l.text_toggle) err(BT, `${here}/toggle_once`, 'buttons-toggle', 'one press does it all, and there is no text_toggle to say so');
      for (const a of list(l.not_toggled)) if (!isObj(r.press) || !list(r.press.action).includes(a) || !(a in toggles)) err(BT, `${here}/not_toggled`, 'buttons-toggle', `"${a}" isn't on this press, or no setting turns it into two presses`);
    });
    if (f === 'horde' && r.in.duel) {
      const own = list(ls).some((l) => isObj(l) && !['same', 'never'].includes(kindOf(l))) && JSON.stringify(ls) !== JSON.stringify(r.in.duel);
      if (own && !r.differs) err(BT, p, 'buttons-differs', `"${r.id}" isn't the same in Pile-On and the row doesn't say why (differs)`);
      if (!own && r.differs) err(BT, `${p}/differs`, 'buttons-differs', `"${r.id}" says why Pile-On differs, and it doesn't`);
    }
  }

  // the fighters: whoever is built has something for every slot
  const grabs = get(GR), pools = [get('data/combat/recipes.json'), get('data/combat/stick.json')].map((d) => (isObj(d) && isObj(d.pools) ? d.pools : {}));
  const slotOf = (who, slot) => (slot.startsWith('grab.') ? at(grabs, ['fighters', who, ...slot.split('.').slice(1)]) : pools.map((q) => at(q, [who, slot])).find((x) => x !== undefined));
  const filled = (v) => (Array.isArray(v) ? v.length > 0 : isObj(v) && Object.values(v).every(filled));
  const fighters = isObj(t.fighters) ? t.fighters : {};
  for (const [who, f] of Object.entries(fighters)) {
    if (who.startsWith('_') || !isObj(f)) continue;
    if (isObj(f.names)) for (const n of Object.keys(f.names)) if (!ids.has(n)) err(BT, `/fighters/${esc(who)}/names/${esc(n)}`, 'buttons-row', `no row "${n}" to name`);
    if (isObj(grabs) && isObj(grabs.fighters) && (!isObj(grabs.fighters[who]) || grabs.fighters[who].state !== f.state)) err(GR, `/fighters/${esc(who)}`, 'grabs-piece', `"${who}" is ${f.state} in the button table, and not here`);
    if (f.state !== 'built') continue;
    for (const [r, p] of rows) list(r.fill).forEach((slot, i) => { if (!filled(slotOf(who, slot))) err(BT, `${p}/fill/${i}`, 'buttons-fill', `${who} has nothing for "${slot}"`); });
  }
  if (isObj(grabs) && isObj(grabs.fighters)) {
    const posed = new Set();
    for (const rel of docsFor(/^data\/anim\/waves\/[^/]+\.(poses|sequences)\.json$/)) { const d = get(rel); if (isObj(d)) for (const k of Object.keys(d)) { posed.add(k); if (isObj(d[k]) && !k.includes('.')) for (const k2 of Object.keys(d[k])) posed.add(k2); } }
    const walk = (v, p) => {
      if (Array.isArray(v)) v.forEach((e, i) => { if (isObj(e) && e.status === 'posed' && posed.size && !posed.has(e.id)) err(GR, `${p}/${i}/id`, 'grabs-piece', `"${e.id}" is posed, and no wave has it`); });
      else if (isObj(v)) for (const [k, x] of Object.entries(v)) walk(x, `${p}/${esc(k)}`);
    };
    for (const [who, f] of Object.entries(grabs.fighters)) {
      walk(f, `/fighters/${esc(who)}`);
      if (!(who in fighters)) err(GR, `/fighters/${esc(who)}`, 'grabs-piece', `the button table has no "${who}"`);
    }
  }
}

module.exports = { xrefButtons };
