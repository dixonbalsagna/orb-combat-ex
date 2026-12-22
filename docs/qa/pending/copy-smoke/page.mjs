// What Orb's page says, one line each, from one or more work folders of run.sh: node page.mjs <work>/copysmoke-<sha> [...]
// True, NOT TRUE, or NOT SEEN (the runs never reached the thing). Reads logs only.
import fs from 'node:fs';
import path from 'node:path';

const logs = {};
const exits = {};
for (const dir of process.argv.slice(2)) {
  const l = path.join(dir, 'logs');
  for (const f of fs.existsSync(l) ? fs.readdirSync(l) : []) if (f.endsWith('.log')) logs[f.slice(0, -4)] = fs.readFileSync(path.join(l, f), 'utf8');
  const v = path.join(dir, 'verdict.txt');
  if (fs.existsSync(v)) for (const m of fs.readFileSync(v, 'utf8').matchAll(/^== (\S+) exit=(\d+) script_errors=(\d+)/gm)) exits[m[1]] = { code: +m[2], errors: +m[3] };
}
const all = Object.values(logs).join('\n');
const last = (c, re) => [...(logs[c] || '').matchAll(re)].pop();
const say = (n, what, ok, why) => console.log(`(${n}) ${what}: ${ok === null ? 'NOT SEEN' : ok ? 'True' : 'NOT TRUE'}. ${why}`);

// 1
const run = (c) => last(c, /^Q page run \S+ pace='(\w*)' windups_a_minute=([\d.]+) waves_set=(\d+) end_s=(\d+) how=(\w+) map_play=(\d+) map_off=(\d+)/gm);
const slow = run('crash'), norm = run('crashn');
const words = all.match(/^Q page words waves='(.*?)' pace='(.*?)' normal='(.*?)' slower='(.*?)' waves_row=(-?\d+) pace_row=(-?\d+)/m);
say(1, 'Pile-On offers Enemy attacks Normal and Slower, and it takes effect',
  words && slow && norm ? words[2] === 'Enemy attacks' && +words[6] >= 0 && slow[1] === 'slower' && norm[1] === '' && +slow[2] < +norm[2] : null,
  words ? `Row "${words[2]}" (${words[3]} / ${words[4]}); wind-ups a minute ${norm ? norm[2] : '?'} Normal, ${slow ? slow[2] : '?'} Slower (one run each).` : 'No setup page read.');

// 2
const dflt = all.match(/^Q page waves default=(\d+) after_right=(\d+) back=(\d+)/m);
const two = run('crash2');
say(2, 'Four waves by default, about five minutes, and the host can change it',
  dflt && two && two[5] === 'ended' ? +dflt[1] === 4 && +dflt[2] !== 4 && +two[3] === 4 && +two[4] >= 210 && +two[4] <= 420 : null,
  `Row reads ${dflt ? `${dflt[1]}, one press gives ${dflt[2]}` : '?'}; a two-player scripted match ${two ? `${two[5] === 'ended' ? 'ended' : 'was still going'} at ${Math.floor(two[4] / 60)}:${String(two[4] % 60).padStart(2, '0')} with ${two[3]} waves set` : 'did not report'}.`);

// 3
const beam = last('beam', /^Q page beam trials=(\d+) counted=(\d+) fired=(\d+)/gm);
say(3, 'A held beam fires as a beam after an exchange ends', beam && +beam[2] >= 3 ? beam[2] === beam[3] : null,
  beam ? `${beam[3]} of ${beam[2]} holds that outlived an exchange fired as a beam (${beam[1]} tries).` : 'No beam run.');

// 4
const load = all.match(/^Q page loading screens=(\d+) went_back=(\d+) steps=(.*?) b_pressed_at=(-?[\d.]+) back_offered=(\S+) menu_open_after=(\w+)/m);
const started = /^Q match mode=horde/m.test(logs.crashn || '');
say(4, 'One loading bar, and B late in it keeps the match', load && +load[1] >= 1 && +load[4] >= 0 ? +load[1] === 1 && +load[2] === 0 && load[6] === 'false' && started : null,
  load ? `${load[1]} loading screen(s), bar went back ${load[2]} times; B pressed at ${Math.round(+load[4] * 100)}%; match ${started ? 'started' : 'did NOT start'}.` : 'No loading screen read.');

// 5
const runs = ['crash2', 'crash', 'crashn'].map(run).filter(Boolean);
const play = runs.reduce((a, r) => a + +r[6], 0), off = runs.reduce((a, r) => a + +r[7], 0);
say(5, 'The map stays on screen', play > 0 ? off === 0 : null, `Off the screen on ${off} of ${play} frames of play (intros and letterboxes not counted).`);

// 6
let front = 0, mounds = 0, fallen = 0;
const rows = [];
for (const c of Object.keys(logs)) {
  const m = last(c, /^Q page mounds (.*?) fallen=(\d+) front_rows=(\d+) with_mound=(\d+) \[(.*)\]/gm);
  if (!m) continue;
  fallen += +m[2]; front += +m[3]; mounds += +m[4];
  if (+m[2]) rows.push(`${c}: ${m[5]}`);
}
const heaps = last('mound', /^Q page heaps fallen=(\d+) with_mound=(\d+)/gm);
say(6, 'A fallen building leaves a mound', heaps && +heaps[1] > 0 ? heaps[1] === heaps[2] : null,
  heaps ? `${heaps[2]} of ${heaps[1]} houses brought down on whole ground left a heap of 0.2 body heights or more; ${fallen} fell in play in these runs (their ground is cratered, so no heap is read from them).` : 'The collapse run did not report.');

// 7
const q = /^Q page quit_after_match/m.test(logs.crash2 || ''), stuck = /did not close|no match-over list/.test(logs.crash2 || '');
say(7, 'Quitting from the pause menu after a match', q ? !stuck && exits.crash2 && exits.crash2.code === 0 : null,
  q ? `The program ${stuck ? 'did NOT close' : 'closed'}; exit code ${exits.crash2 ? exits.crash2.code : '?'}.` : 'The match never reached its end card.');

const bad = Object.entries(exits).filter(([, e]) => e.code !== 0 || e.errors !== 0);
console.log(`runs: ${Object.keys(exits).join(', ')}; ${bad.length ? `NOT CLEAN: ${bad.map(([c, e]) => `${c} exit ${e.code}, ${e.errors} script errors`).join('; ')}` : 'all exit 0, no script errors seen (the built program prints none, so only tree runs can show them)'}`);
