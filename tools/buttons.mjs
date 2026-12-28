#!/usr/bin/env node
// Prints the button table (data/combat/buttons.json; docs/combat/button-table.md) the way a page would, in a build's switches. Reads only.
//   node tools/buttons.mjs [--fight duel|horde|practice|menu] [--page glance|main|more|all] [--orb] [--plan must,if_time,after,asked [--changed]] [--words] [--toggles] [--set id=value,...] [--gaps]
//   --page glance  the pause menu's first page: one line for each button
//   --orb   the switches of Orb's copies (tools/orb-state.mjs's list, the one the checks and CI use), without touching a file
//   --plan  as if those of the switches that aren't built were on
//   --changed  with --plan: only what those would change
//   --words  plain lines with no table and no symbols, as a screen reader or a text file wants them
//   --set  for a player with these settings (ui/data/options.json): --set struggle_push=face; --toggles sets every press-and-press-again setting
//   --gaps  only the presses where nothing happens and nobody says so; exit 1 if there is one
//   --self-check  prints every page both ways, as the repo is and as Orb's copies are, and keeps the text to itself; exit 1 if
//           a fight prints nothing or a wrong name is taken (CI's data job)
// An unknown --fight or --page is exit 2.
// Node built-ins only.
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { keysOf, stateRows } from './orb-state.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const B = createRequire(import.meta.url)('./lib/buttons.js');
const PAD = { light: 'X', heavy: 'Y', signature: 'B', context: 'A', guard: 'LB', mode: 'RB', dodge: 'LT', power: 'RT', strike: 'right stick', move: 'left stick', transform: 'LT and RT', pause: 'Start', hints: 'Back',
  brace_key: 'L3', target_next: 'L3', target_nearest: 'R3', target_auto: 'L3 and R3', partner_view: 'D-pad Up', taunt_1: 'D-pad Left', taunt_2: 'D-pad Right', taunt_3: 'D-pad Down' };
const PAGES = ['glance', 'main', 'more', 'all'];
const FIXED = { south: 'A', east: 'B', west: 'X', north: 'Y', lb: 'LB', rb: 'RB', lt: 'LT', rt: 'RT', ls: 'left stick', rs: 'right stick', start: 'Start', back: 'Back', any: 'any button', dpad_up: 'D-pad Up', dpad_down: 'D-pad Down', dpad_left: 'D-pad Left', dpad_right: 'D-pad Right' };

/** Reads the repo's data files, with Orb's switches laid over them when asked. */
export function reader(orb) {
  const cache = new Map();
  let over = [];
  if (orb) {
    const state = stateRows(REPO);
    if (state.problems.length) throw new Error(state.problems.join('; '));
    over = keysOf(state.rows);
  }
  return (file) => {
    if (!cache.has(file)) {
      const doc = JSON.parse(readFileSync(join(REPO, file), 'utf8'));
      for (const o of over) if (o.file === file) { const parent = B.at(doc, o.path.slice(0, -1)); if (parent) parent[o.path[o.path.length - 1]] = o.to; }
      cache.set(file, doc);
    }
    return cache.get(file);
  };
}

/** A press in words, on the default pad. */
export function pressWords(doc, row, press, value, line) {
  if (row.controls) return row.controls.map((c) => c.split('+').map((x) => (x.startsWith('pad:') ? FIXED[x.slice(4)] || x.slice(4) : `${x.slice(3).replace(/^(Key|Arrow)/, '')} key`)).join(' and ')).join(', ');
  return B.sayPress(doc, press, (a) => PAD[a] || a, value, line);
}

/** The rows a page prints in a fight: { row, kind, line }. */
export function rowsOf(doc, fight, on) {
  return doc.rows.map((row) => { const line = B.pick(doc, row, fight, on); return { row, line, kind: B.kindOf(line) }; }).filter((r) => r.line);
}

function main(argv) {
  const opt = (n, d) => (argv.includes(n) ? argv[argv.indexOf(n) + 1] : d);
  const doc = JSON.parse(readFileSync(join(REPO, 'data/combat/buttons.json'), 'utf8'));
  const plans = opt('--plan', '').split(',').filter(Boolean);
  const read = reader(argv.includes('--orb'));
  const on = (id) => B.isOn(doc.switches[id], read, plans), now = (id) => B.isOn(doc.switches[id], read);
  const changed = argv.includes('--changed'), words = argv.includes('--words');
  const settings = read('ui/data/options.json').options;
  const mine = Object.fromEntries(opt('--set', '').split(',').filter(Boolean).map((x) => { const [id, v] = x.split('='); return [id, v === 'true' ? true : v === 'false' ? false : v]; }));   // this player's settings
  if (argv.includes('--toggles')) for (const t of Object.values(doc.toggles)) if (!(t.option in mine)) mine[t.option] = t.is;
  for (const id of Object.keys(mine)) if (!settings[id]) { console.error(`the settings have no "${id}"`); process.exitCode = 2; return; }
  const value = (id) => (id in mine ? mine[id] : settings[id].default);
  const how = (row, line) => pressWords(doc, row, B.pressFor(doc, row, value, line), value, line);
  const does = (row, line) => B.textFor(doc, B.pressFor(doc, row, value, line), line, value);
  const printed = (r) => (r.kind === 'text' || r.kind === 'no') && (page === 'all' ? r.row.page !== 'off' : r.row.page === page) && (r.row.controls || B.pressFor(doc, r.row, value, r.line)) && !(r.row.press && r.row.press.action === 'upgrade_heavy');   // (the default pad has no such button)
  const page = opt('--page', 'all'), only = opt('--fight', '');
  if (!PAGES.includes(page)) { console.error(`no page "${page}": ${PAGES.join(', ')}`); process.exitCode = 2; return; }
  if (argv.includes('--fight') && !doc.fights[only]) { console.error(`no fight "${only || ''}": ${Object.keys(doc.fights).join(', ')}`); process.exitCode = 2; return; }
  let gaps = 0;
  for (const fight of Object.keys(doc.fights)) {
    if (only && fight !== only) continue;
    if (page === 'glance') {
      if (fight === 'menu') continue;
      const lines = doc.glance.map((e) => [[].concat(e.action).map((a) => PAD[a] || a).join(', '), B.textFor(doc, e, B.pick(doc, e, fight, on), value)]);
      console.log(words ? `${doc.fights[fight].title.toUpperCase()}\n${lines.map(([b, t]) => `- ${b}: ${t}`).join('\n')}\n` : `## ${doc.fights[fight].title}\n\n| Button | |\n| :--- | :--- |\n${lines.map(([b, t]) => `| ${b} | ${t} |`).join('\n')}\n`);
      continue;
    }
    const rows = rowsOf(doc, fight, on).filter((r) => !changed || JSON.stringify(r.line) !== JSON.stringify(B.pick(doc, r.row, fight, now)));
    if (argv.includes('--gaps')) {
      for (const r of rows) if (r.kind === 'silent') { gaps++; console.log(`${fight}  ${r.row.id}: ${how(r.row, r.line)}${r.row.when ? `, ${doc.when[r.row.when].toLowerCase()}` : ''}`); }
      continue;
    }
    if (changed && !rows.some((r) => r.kind === 'text' || r.kind === 'no')) continue;
    console.log(words ? `${doc.fights[fight].title.toUpperCase()}\n` : `## ${doc.fights[fight].title}\n`);
    for (const g of doc.groups) {
      const list = rows.filter((r) => r.row.group === g.id && printed(r));
      if (!list.length) continue;
      if (words) {
        console.log(`${g.title}`);
        for (const { row, line } of list) console.log(`- ${how(row, line)}${row.when && !row.says_when ? ` (${doc.when[row.when].toLowerCase()})` : ''}: ${line.short}. ${does(row, line)}`);
        console.log('');
        continue;
      }
      console.log(`**${g.title}**\n\n| Press | When | | What it does |\n| :--- | :--- | :--- | :--- |`);
      for (const { row, line } of list) console.log(`| ${how(row, line)} | ${row.when && !row.says_when ? doc.when[row.when] : ''} | ${line.short} | ${line.no ? `*${line.no}*` : does(row, line)} |`);
      console.log('');
    }
  }
  if (gaps) process.exitCode = 1;
}

/** Every page prints, both ways, in both states; a wrong name is refused. The printed text is counted, not shown. */
function selfCheck() {
  const doc = JSON.parse(readFileSync(join(REPO, 'data/combat/buttons.json'), 'utf8'));
  const printed = (argv) => {
    const { log, error } = console;
    let lines = 0;
    console.log = () => { lines++; };
    console.error = () => {};
    process.exitCode = 0;
    try { main(argv); return { lines, code: process.exitCode || 0 }; } finally { console.log = log; console.error = error; process.exitCode = 0; }
  };
  const bad = [];
  let pages = 0;
  for (const fight of Object.keys(doc.fights)) {
    for (const extra of [[], ['--words'], ['--orb'], ['--orb', '--words'], ...(fight === 'menu' ? [] : [['--page', 'glance'], ['--orb', '--page', 'glance']])]) {
      const r = printed(['--fight', fight, ...extra]);
      pages++;
      if (r.code !== 0 || r.lines < (extra.includes('glance') ? 1 : 3)) bad.push(`--fight ${fight} ${extra.join(' ')}: ${r.lines} lines, exit ${r.code}`);
    }
  }
  for (const argv of [['--fight', 'nosuch'], ['--page', 'nosuch'], ['--fight']]) if (printed(argv).code !== 2) bad.push(`${argv.join(' ')} was taken`);
  for (const b of bad) console.error(`FAIL ${b}`);
  if (bad.length) process.exitCode = 1;
  else console.log(`buttons self-check ok: ${pages} pages printed, wrong names refused`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  if (process.argv.includes('--self-check')) selfCheck(); else main(process.argv.slice(2));
}
