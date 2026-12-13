// Counts what a perfect run of each blind-test task costs in the campaign toy: presses, screens, and seconds
// of holding a direction. No browser. It gives a floor to hold a real tester's run against.
//   node prototype/campaign-toy/tools/time-tasks.mjs
// The tasks are the five in docs/ep/proposals/menus-campaign-test-plan.md. A "press" is one button or one
// step of the stick. A "screen" is each different screen shown from the first press to the last.
import { readFileSync } from 'node:fs';
const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const block = id => html.match(new RegExp('<script[^>]*id="' + id + '"[^>]*>([^]*?)</script>'))[1];
const DATA = JSON.parse(block('planets')), ENGINE = new Function(block('engine') + '\nreturn ENGINE;')();
const READER = new Function('module', block('ringreader') + '\nreturn module.exports;')({ exports: {} });
const fake = () => new Proxy({}, { get: (t, k) => (k === 'measureText' ? s => ({ width: String(s).length * 8 }) : k in t ? t[k] : () => {}), set: (t, k, v) => { t[k] = v; return true; } });

function runner(opts) {
  const T = ENGINE(DATA, { makeCanvas: () => ({ getContext: fake, width: 1, height: 1 }), openGrid: READER.openGrid, readRing: READER.readRing });
  Object.assign(T.S.opts, opts || {});
  const log = { presses: 0, p2: 0, screens: [], held: 0 };
  const see = () => { if (log.screens[log.screens.length - 1] !== T.S.screen) log.screens.push(T.S.screen); };
  const api = {
    T, log,
    press: (...names) => names.forEach(n => { T.act(n, 1); log.presses++; see(); }),
    press2: (...names) => names.forEach(n => { T.act(n, 2); log.p2++; see(); }),
    to: id => { const i = T.rows().findIndex(r => r.id === id); if (i < 0) throw new Error('no row ' + id + ' on ' + T.S.screen); while (T.focusOf() !== i) api.press(T.focusOf() < i ? 'down' : 'up'); },
    wait: ms => { for (let t = 0; t < ms; t += 16) T.tick(16); see(); },
    flyTo: i => { const s = T.curCol(T.save()).sites[i]; T.hold(1, Math.sign(s.arc)); let ms = 0; while (T.S.screen === 'fly' && T.S.fly.arrive < 0 && ms < 30000) { T.tick(16); ms += 16; } T.hold(1, 0); log.held += ms / 1000; api.wait(1200); },
    start: () => { T.act('a', 1); log.screens = [T.S.screen]; }, // the first card is the toy's own, not the game's: counted apart
  };
  return api;
}
const nearest = T => { const s = T.curCol(T.save()).sites; return s.map((x, i) => [Math.abs(x.arc), i]).sort((a, b) => a[0] - b[0])[0][1]; };
const rows = [];
const done = (name, r, note) => rows.push([name, r.log.presses + (r.log.p2 ? ' (+' + r.log.p2 + ' by player two)' : ''), r.log.screens.length, r.log.held ? r.log.held.toFixed(1) + ' s' : 'none', r.log.screens.join(' > '), note || '']);

{ const r = runner(); r.start(); r.to('quick'); r.press('a'); r.to('qstart'); r.press('a'); if (r.T.S.screen !== 'fight') throw new Error('task 1'); done('1. A fight against the computer, any fighter', r, 'the lit fighter is taken as it is'); }
{ const r = runner(); r.start(); r.press('a', 'a'); if (r.T.S.screen !== 'fly') throw new Error('task 2'); done('2. Carry on from where you left off', r, 'the test plan asks for two presses'); }
{ const r = runner(); r.start(); r.press('a'); done('3. Read the map: what is damaged, where the next fight is, where your friend is', r, 'one press reaches the campaign screen; the three answers need none'); }
{ const r = runner(); r.start(); r.press('a', 'a'); const before = r.log.presses; r.press2('join', 'a'); r.wait(1500); if (!r.T.S.p2.in) throw new Error('task 4'); r.log.presses -= before; r.log.screens = [r.T.S.screen]; done('4. Get a friend with the second controller into your game', r, 'player one presses nothing and stays on their screen'); }
for (const choose of ['fly', 'map']) {
  const r = runner({ choose }); r.start(); r.to('campaign'); r.press('a'); r.to('new'); r.press('a'); r.to('start'); r.press('a'); r.press('a');
  if (choose === 'fly') r.flyTo(nearest(r.T)); else { r.press('a'); r.wait(5000); }
  if (r.T.S.screen !== 'fight') throw new Error('task 5 ' + choose + ' ended on ' + r.T.S.screen);
  done('5. A brand new story, as far as the first fight (' + (choose === 'fly' ? 'you fly to it' : 'you pick it on the map') + ')', r, 'planet and length left as lit: ' + r.T.planet(r.T.save().planet).title + ', ' + r.T.save().episodes + ' episode');
}
{ const r = runner(); r.start(); r.press('a', 'a'); let fights = 0; while (r.T.curEp(r.T.save()).n === 2 && !r.T.curEp(r.T.save()).done && fights < 6) { r.flyTo(nearest(r.T)); r.press('a'); fights++; } done('Extra: finish the sample episode (three fights, all won), flying to the nearest each time', r, fights + ' fights'); }

console.log('| Task | Presses | Screens | Holding a direction | Path | Note |\n| :--- | ---: | ---: | :--- | :--- | :--- |');
for (const r of rows) console.log('| ' + r.join(' | ') + ' |');
console.log('\nThe toy\'s own first card costs one more press before any task. Counts are from the screen after it.');
