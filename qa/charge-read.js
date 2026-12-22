#!/usr/bin/env node
// Game Design's charge ruling (docs/design/rulings-2026-12-13.md section 1), read with qa/godot/charge_players.gd.
//   node qa/charge-read.js run --root=<tree> --out=<dir> [--matches=60] [--procs=2] [--unit=5] [--base=1] [--hands=b,stick] [--levels=easy,medium] [--places=plain,room,close]   every arm named (all by default); resumable, see run()
//   node qa/charge-read.js table <dir> [--partial]                                                 the tables from the run's output files (--partial: a stopped run's finished matches)
//   node qa/charge-read.js --self-test                                                             the table's sums on made-up lines, no engine
// <tree> is a throwaway copy put in Orb's full state (node tools/orb-state.mjs <tree>), then imported once. Never this repo's own folder.
'use strict';
const fs = require('fs'), os = require('os'), path = require('path');
const { spawn, spawnSync } = require('child_process');

const HANDS = ['b', 'stick'], PLACES = ['plain', 'room', 'close'], LEVELS = ['easy', 'medium'];
const COST = { medium: 55 };   // Easy's 80% was withdrawn as a gate (rulings section 8): it is reported, with the one rule that a pad does better at Easy than at Medium
const arg = (k, d) => { const a = process.argv.find(x => x.startsWith('--' + k + '=')); return a ? a.slice(k.length + 3) : d; };
const pct = (a, b) => (b ? (100 * a / b).toFixed(1) + '%' : 'none');

function sum(rows) {
  const t = { n: rows.length, won: 0, lost_: 0, draw: 0, timeout: 0, tries: 0, began: 0, full: 0, letGo: 0, lost: 0, lostAfterFull: 0, causes: {}, causesAfterFull: {}, outcome: {}, gapSum: 0, waitTicks: 0, met: 0, metTop: 0, metBeforeFull: 0, metDmg: 0, dmg: 0, sigBrawl: 0, sigFlying: 0, faults: {}, noCue: 0, noCueWhat: {}, noCueRead: 0, spent: 0, spentRead: 0, spentKinds: {}, earlier: 0, selfFull: 0, slipped: 0, chase: {} };
  for (const r of rows) {
    t[r.result === 'lost' ? 'lost_' : r.result]++;
    if (r.spent !== undefined) { t.spentRead++; t.spent += r.spent; t.earlier += r.earlier || 0; t.selfFull += r.selfFull || 0; t.slipped += r.slipped || 0; for (const [c, v] of Object.entries(r.spentKinds || {})) t.spentKinds[c] = (t.spentKinds[c] || 0) + v; }
    if (r.noCue !== undefined) { t.noCueRead++; t.noCue += r.noCue; for (const [c, v] of Object.entries(r.noCueWhat)) t.noCueWhat[c] = (t.noCueWhat[c] || 0) + v; }
    for (const k of ['tries', 'began', 'full', 'letGo', 'lost', 'lostAfterFull', 'gapSum', 'waitTicks', 'met', 'metTop', 'metBeforeFull', 'metDmg', 'dmg', 'sigBrawl', 'sigFlying']) t[k] += r[k];
    for (const k of ['causes', 'causesAfterFull', 'outcome', 'faults', 'chase']) for (const [c, v] of Object.entries(r[k] || {})) t[k][c] = (t[k][c] || 0) + v;
  }
  return t;
}

const top = o => Object.entries(o).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v}`).join('; ') || 'none';

function tables(rows) {
  const arm = {};
  for (const l of LEVELS) for (const p of PLACES) for (const h of HANDS) arm[`${l} ${p} ${h}`] = sum(rows.filter(r => r.level === l && r.place === p && r.hand === h));
  const out = [];
  out.push('## The cost: the player who only charges wins at most 55% at Medium (Easy is reported, and should stay above Medium)', '');
  out.push('| Level | Player | B: won | Stick: won | Line |', '| :--- | :--- | ---: | ---: | ---: |');
  for (const l of LEVELS) for (const p of PLACES) {
    const cell = h => { const t = arm[`${l} ${p} ${h}`]; return t.n ? `${pct(t.won, t.n)} of ${t.n}${COST[l] && 100 * t.won / t.n > COST[l] ? ' **over**' : ''}` : 'not run'; };
    out.push(`| ${l} | ${p} | ${cell('b')} | ${cell('stick')} | ${COST[l] ? COST[l] + '%' : 'reported'} |`);
    if (l === 'medium') for (const h of HANDS) { const e = arm[`easy ${p} ${h}`], m = arm[`medium ${p} ${h}`]; if (e.n && m.n && e.won / e.n <= m.won / m.n) out.push(`| ${p} ${h} | **not better at Easy than at Medium** | | | |`); }
  }
  out.push('', 'Draws and matches that hit the time cap count as not won.', '');
  out.push('## Spacing: with room 90 in 100 reach full; at arm\'s length a charge is stopped at least twice as often', '');
  out.push('| Level | Hand | Room: reach full | Room: stopped | Arm\'s length: stopped | Holds |', '| :--- | :--- | ---: | ---: | ---: | :--- |');
  for (const l of LEVELS) for (const h of HANDS) {
    const r = arm[`${l} room ${h}`], c = arm[`${l} close ${h}`];
    let holds = 'not read';
    if (r.began && c.began) {
      const full = 100 * r.full / (r.began - r.metBeforeFull) >= 90, twice = c.lost / c.began >= 2 * (r.lost / r.began) && c.lost > 0;
      holds = `room ${full ? 'yes' : '**no**'}, twice ${twice ? 'yes' : '**no**'}`;
    }
    out.push(`| ${l} | ${h} | ${pct(r.full, r.began - r.metBeforeFull)} of ${r.began - r.metBeforeFull} | ${pct(r.lost, r.began)} | ${pct(c.lost, c.began)} of ${c.began} | ${holds} |`);
  }
  out.push('', '## Every arm', '', '| Arm | Matches (won, lost, draw, time cap) | Holds tried | Charges begun | Reached full | Stopped before the let-go | ... after full | Mean gap at start, bh |', '| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |');
  for (const [k, t] of Object.entries(arm)) if (t.n) out.push(`| ${k} | ${t.n} (${t.won}, ${t.lost_}, ${t.draw}, ${t.timeout}) | ${t.tries} | ${t.began} | ${pct(t.full, t.began)} | ${pct(t.lost, t.began)} | ${t.lostAfterFull} | ${t.began ? (t.gapSum / t.began).toFixed(1) : 'none'} |`);
  out.push('', '## Met a flight strike (a stick charge spent stopping one: landed, not stopped)', '');
  out.push('A charge that met one before full is left out of the "reach full" share above.', '');
  out.push('| Stick arm | Met, in all | A match | At the top stage | Share of the player\'s damage |', '| :--- | ---: | ---: | ---: | ---: |');
  const all = sum(rows.filter(r => r.hand === 'stick'));
  for (const [k, t] of Object.entries(arm)) if (t.n && k.endsWith(' stick')) out.push(`| ${k} | ${t.met} | ${(t.met / t.n).toFixed(2)} | ${t.metTop} (${pct(t.metTop, t.met)}) | ${pct(t.metDmg, t.dmg)} |`);
  out.push(`| every stick arm | ${all.met} | ${all.n ? (all.met / all.n).toFixed(2) : 'none'} | ${all.metTop} (${pct(all.metTop, all.met)}) | ${pct(all.metDmg, all.dmg)} |`);
  const back = [];
  for (const l of LEVELS) for (const p of PLACES) {
    const b = arm[`${l} ${p} b`], s = arm[`${l} ${p} stick`];
    if (COST[l] && b.n && s.n && 100 * s.won / s.n > COST[l] && 100 * b.won / b.n <= COST[l]) back.push(`${l} ${p}: the stick's player is over ${COST[l]}% (${pct(s.won, s.n)}) and B's is not (${pct(b.won, b.n)})`);
  }
  if (all.met && all.metTop / all.met > 0.25) back.push(`${pct(all.metTop, all.met)} of the counters were at the top stage (more than a quarter)`);
  const every = sum(rows), sig = every.sigBrawl + every.sigFlying;
  out.push('', '## His signature dropping a blow already let go (rulings section 4: back to Game Design over 1 in 50)', '');
  out.push(every.letGo ? `${sig} of ${every.letGo} released charges (${pct(sig, every.letGo)}): ${every.sigFlying} on their way in, ${every.sigBrawl} in a brawl.` : 'Not read.');
  if (every.letGo && sig / every.letGo > 0.02) back.push(`${pct(sig, every.letGo)} of released charges were dropped by a signature starting (over 1 in 50)`);
  out.push('', Object.keys(every.faults).length ? `**Faults to flag** (no charge should end this way): ${top(every.faults)}.` : 'No "let go" or "on the way" cause was seen.');
  out.push('', '## Holds answered at once by a planned exchange (no charge: not counted as begun or stopped above)', '');
  for (const [k, t] of Object.entries(arm)) if (t.n) out.push(`- ${k}: ${t.spentRead === t.n ? `${t.spent} of ${t.tries} holds tried (${pct(t.spent, t.tries)}). By kind: ${top(t.spentKinds)}. Exchanges of an earlier press, not counted: ${t.earlier}. Apart, not spent: a full charge that went by itself at its limit ${t.selfFull}; a snap he slipped with a dodge ${t.slipped}` : 'not counted on its own in this run'}.`);
  out.push('', '## Lost with no cue from the sim (seen only in its state; charge-causes is to name them)', '');
  for (const [k, t] of Object.entries(arm)) if (t.n) out.push(`- ${k}: ${t.noCueRead === t.n ? `${t.noCue} of ${t.began} charges begun (${pct(t.noCue, t.began)}). The sim's debug line: ${top(t.noCueWhat)}` : 'not counted on its own in this run'}.`);
  out.push('', '## Back to Game Design (rulings sections 3 and 4)', '', back.length ? back.map(x => '- ' + x).join('\n') : (all.n ? 'No trigger is met.' : 'Not read.'));
  out.push('', '## Released charges that were dodged or fell short, and blows that went after a rival who left (rulings section 6)', '');
  for (const [k, t] of Object.entries(arm)) if (t.n) out.push(`- ${k}: of ${t.letGo} let go, dodged ${t.outcome['missed: dodged'] || 0} (${pct(t.outcome['missed: dodged'] || 0, t.letGo)}), out of reach ${(t.outcome['missed: reach'] || 0) + (t.outcome['let go out of reach'] || 0)} (${pct((t.outcome['missed: reach'] || 0) + (t.outcome['let go out of reach'] || 0), t.letGo)}). Went after him (why he left / how it ended): ${top(t.chase)}.`);
  out.push('', '## What stopped them, and what the ones let go did', '');
  for (const [k, t] of Object.entries(arm)) if (t.n) out.push(`- **${k}.** Stopped by: ${top(t.causes)}. After full: ${top(t.causesAfterFull)}. Let go: ${top(t.outcome)}.`);
  return out.join('\n');
}

function read(dir) {
  const rows = [], bad = [];
  for (const f of fs.readdirSync(dir).filter(x => x.endsWith('.out'))) {
    let exit = null;
    for (const line of fs.readFileSync(path.join(dir, f), 'utf8').split('\n')) {
      if (line.startsWith('CHG ')) rows.push(JSON.parse(line.slice(4)));
      else if (/^(SCRIPT ERROR|ERROR charge_players)/.test(line)) bad.push(`${f}: ${line}`);
      else if (line.startsWith('EXIT ')) exit = line.split(' ')[1];
    }
    if (exit !== '0' && !process.argv.includes('--partial')) bad.push(`${f}: ${exit === null ? 'did not finish' : 'exit ' + exit}`);
  }
  return { rows, bad };
}

function selfTest() {
  const row = (place, hand, result, began, full, lost) => ({ hand, place, level: 'medium', seed: 1, result, tries: began, began, full, letGo: began - lost, lost, lostAfterFull: 0, causes: lost ? { 'a grab': lost } : {}, causesAfterFull: {}, outcome: {}, gapSum: 0, waitTicks: 0, met: 0, metTop: 0, metBeforeFull: 0, metDmg: 0, dmg: 100, sigBrawl: 0, sigFlying: 0, faults: {} });
  const t = tables([row('room', 'b', 'won', 10, 10, 0), row('room', 'b', 'lost', 10, 9, 1), row('close', 'b', 'won', 10, 2, 8), row('plain', 'stick', 'won', 4, 4, 0),
    row('plain', 'b', 'lost', 4, 4, 0), Object.assign(row('plain', 'stick', 'won', 4, 3, 0), { met: 4, metTop: 2, metBeforeFull: 1, metDmg: 40 }), Object.assign(row('room', 'b', 'won', 10, 10, 0), { sigFlying: 2, faults: { 'let go': 1 } }), Object.assign(row('close', 'stick', 'won', 10, 5, 3), { noCue: 2, noCueWhat: { 'something took him': 2 }, spent: 3, spentKinds: { 'meeting a rival returning from a send': 2, other: 1 }, earlier: 4 })]);
  const want = ['| medium | room | 66.7% of 3 **over** | not run | 55% |', '| medium | plain | 0.0% of 1 | 100.0% of 2 **over** | 55% |', '| medium | b | 96.7% of 30 | 3.3% | 80.0% of 10 | room yes, twice yes |', '2 of 50 released charges (4.0%): 2 on their way in, 0 in a brawl', '**Faults to flag** (no charge should end this way): let go 1.', '| medium | stick | none of 0 | none | 30.0% of 10 | not read |', '| medium plain stick | 4 | 2.00 | 2 (50.0%) | 20.0% |', "medium plain: the stick's player is over 55% (100.0%) and B's is not (0.0%)", '50.0% of the counters were at the top stage', "- medium close stick: 2 of 10 charges begun (20.0%). The sim's debug line: something took him 2.", '- medium close b: not counted on its own in this run.', '- medium close stick: 3 of 10 holds tried (30.0%). By kind: meeting a rival returning from a send 2; other 1. Exchanges of an earlier press, not counted: 4.', '| medium | close | 100.0% of 1 **over** | 100.0% of 1 **over** | 55% |'];
  const miss = want.filter(w => !t.includes(w));
  console.log(miss.length ? 'charge-read self-test: FAIL, missing ' + JSON.stringify(miss) : 'charge-read self-test: passed (13 checks)');
  process.exit(miss.length ? 1 : 0);
}

// The run, resumable: each unit is one engine process playing a few matches of one arm; a finished unit (all its lines and EXIT 0) is never played again. Seeds go round every arm before the next block,
// so a stopped run has about as many matches in each. A file named STOP in the out folder, or ending this runner, stops it; its engine processes are ended by their own ids, child and wrapper (taskkill /T).
function run() {
  const root = path.resolve(arg('root', '')), out = path.resolve(arg('out', ''));
  if (!arg('root') || !arg('out') || root === path.resolve(__dirname, '..')) { console.error('give --root=<a throwaway tree, not this repo> and --out=<dir>'); process.exit(2); }
  const n = Number(arg('matches', '60')), base = Number(arg('base', '1')), per = Number(arg('unit', '5')), procs = Math.min(2, Number(arg('procs', '2')));
  const hands = arg('hands', HANDS.join(',')).split(',').filter(h => HANDS.includes(h));
  const levels = arg('levels', LEVELS.join(',')).split(',').filter(l => LEVELS.includes(l)), places = arg('places', PLACES.join(',')).split(',').filter(p => PLACES.includes(p));
  const { runEnv, engineFromEnv } = require('./lib/userdata');
  const godot = engineFromEnv() || path.join(process.env.LOCALAPPDATA || '', 'Programs', 'Godot', '4.7.2', 'Godot_v4.7.2-stable_win64_console.exe');
  require('../tools/machine/turnstile.mjs').holdPlace();   // one place in the turnstile for this runner (tools/machine/turnstile.mjs)
  fs.mkdirSync(out, { recursive: true });
  try { os.setPriority(os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* stays as it is */ }
  const stopFile = path.join(out, 'STOP');
  const done = (u) => { if (!fs.existsSync(u.file)) return false; const t = fs.readFileSync(u.file, 'utf8'); return /^EXIT 0 /m.test(t) && (t.match(/^CHG /gm) || []).length === u.count; };
  const queue = [];
  for (let s = base; s < base + n; s += per) for (const l of levels) for (const p of places) for (const h of hands)
    queue.push({ l, p, h, s, count: Math.min(per, base + n - s), file: path.join(out, `${l}-${p}-${h}-s${s}.out`) });
  const todo = queue.filter(u => !done(u));
  console.log(`${todo.length} of ${queue.length} units to play, ${procs} at a time`);
  fs.writeFileSync(path.join(out, 'runner.pid'), String(process.pid));
  const kids = new Set(); let stopping = false, failed = 0, played = 0;
  const kill = c => spawnSync('taskkill', ['/PID', String(c.pid), '/T', '/F'], { stdio: 'ignore' });
  const stop = () => { stopping = true; for (const c of kids) kill(c); };
  process.on('SIGINT', () => { stop(); process.exit(3); });
  const watch = setInterval(() => { if (fs.existsSync(stopFile) && !stopping) { console.log('STOP seen'); stop(); } }, 2000);
  const finish = () => { if (kids.size) return; clearInterval(watch); console.log(stopping ? 'stopped; run the same line again to go on' : failed ? `${failed} unit(s) FAILED` : 'done'); process.exitCode = stopping ? 3 : failed ? 1 : 0; };
  const next = () => {
    if (stopping || fs.existsSync(stopFile)) { stopping = true; return finish(); }
    const u = todo.shift();
    if (!u) return finish();
    const o = fs.openSync(u.file, 'w'), t0 = Date.now();
    const c = spawn(godot, ['--headless', '--path', root, '--script', 'res://qa/godot/charge_players.gd', '--', String(u.count), String(u.s), `--hand=${u.h}`, `--place=${u.p}`, `--level=${u.l}`, '--wall=3600', '--budget=100000'], { env: runEnv(), stdio: ['ignore', 'pipe', 'pipe'] });
    try { os.setPriority(c.pid, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* inherits the runner's */ }
    kids.add(c);
    const keep = /^(CHG|SCRIPT ERROR|ERROR charge_players)/;
    for (const stream of [c.stdout, c.stderr]) { let rest = ''; stream.setEncoding('utf8'); stream.on('data', d => { rest += d; const parts = rest.split('\n'); rest = parts.pop(); for (const l of parts) if (keep.test(l)) fs.writeSync(o, l.replace(/\r$/, '') + '\n'); }); }
    c.on('close', code => {
      kids.delete(c);
      if (!stopping) fs.writeSync(o, `EXIT ${code} matches ${u.count} seed ${u.s}\n`);
      fs.closeSync(o);
      if (!stopping) { played++; if (!done(u)) failed++; console.log(`${new Date().toTimeString().slice(0, 8)} ${u.l} ${u.p} ${u.h} seeds ${u.s}+${u.count}: ${done(u) ? 'ok' : 'FAILED'} in ${Math.round((Date.now() - t0) / 1000)} s (${played} played, ${todo.length} left)`); }
      next();
    });
  };
  for (let i = 0; i < procs; i++) next();
}

const cmd = process.argv[2];
if (cmd === '--self-test') selfTest();
else if (cmd === 'table') {
  const { rows, bad } = read(process.argv[3]);
  if (bad.length) { console.error('NOT A READING:\n' + bad.join('\n')); process.exit(1); }
  console.log(tables(rows));
} else if (cmd === 'run') { run();
} else { console.error('run | table <dir> | --self-test'); process.exit(2); }
