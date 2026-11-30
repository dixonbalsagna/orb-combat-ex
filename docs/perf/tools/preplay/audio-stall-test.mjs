#!/usr/bin/env node
// The one test for the crackle (Performance and Platform, 2026-11-06): force a main-thread stall of a chosen length right after a tick that plays several sounds, and count the output blocks the audio worklet skips.
// Same set-up as audio-underrun.mjs (a scratch copy of the build's web folder whose worklet reports every skipped block; Orb's recorded match played through Tools' capture hook so the game's own cues play).
// A trial = step the match to a tick with several simultaneous cues, then (in the same page call) busy-wait L ms on the main thread, then wait 800 ms and read what the worklet reported. L = 0 is the control (no stall).
//
//   node docs/perf/tools/preplay/audio-stall-test.mjs --file <orb json> --dir <the build's web folder> --out <result.json> [--ticks 1547,1602,1735,1821,2015,2283] [--stalls 0,40,60,100,150,100]
// Real GPU, fresh profile, below-normal, a time limit; the autoplay policy is open (a headless page has no gesture). INVALID above 60% load before or after.
import { chmodSync, cpSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { Cdp, launchBrowser, serve, browserExe, cpuLoad } from '../../../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const FILE = opt('--file'), DIR = opt('--dir'), OUT = opt('--out'), QUERY = opt('--query', 'planet=7&meteor=loud&tiles=1');
const TICKS = opt('--ticks', '1547,1602,1735,1821,2015,2283').split(',').map(Number), STALLS = opt('--stalls', '0,40,60,100,150,100').split(',').map(Number);
const SCRATCH = opt('--scratch', join(tmpdir(), `audio-stall-${process.pid}`));
if (!FILE || !DIR || !OUT) { console.error('usage: audio-stall-test.mjs --file <orb json> --dir <web folder> --out <result.json>'); process.exit(2); }
const rp = JSON.parse(readFileSync(FILE, 'utf8')).replay;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
mkdirSync(SCRATCH, { recursive: true });
cpSync(resolve(DIR), SCRATCH, { recursive: true });
const wp = join(SCRATCH, 'index.audio.worklet.js');
chmodSync(wp, 0o666);
let wk = readFileSync(wp, 'utf8');
const line = "// this.port.postMessage('Output buffer has not enough frames! Skipping output frame.'); // Uncomment this line to debug output buffer.";
if (!wk.includes(line)) throw new Error('the worklet has no "Output buffer has not enough frames" line: another engine version');
writeFileSync(wp, wk.replace(line, "this.port.postMessage({ cmd: 'dbg_under', t: currentTime, left: this.output.data_left(), need: chunk });"));
const server = await serve(SCRATCH);
const url = `http://127.0.0.1:${server.address().port}/index.html?flashcap=1&preview=1&reel=1&replay=1&blackbox=off&audiolog=1&${QUERY}`;
const WRAP = `(() => { window.__under = []; const A = window.AudioWorkletNode; if (A) { window.AudioWorkletNode = function (ctx, name, opts) { const n = new A(ctx, name, opts); n.port.addEventListener('message', (e) => { if (e.data && e.data.cmd === 'dbg_under') window.__under.push(performance.now()); }); return n; }; window.AudioWorkletNode.prototype = A.prototype; } })();`;
const result = { ticks: TICKS, stalls: STALLS, when: new Date().toISOString(), trials: [] };
let browser = null, page = null, code = 0;
try {
  result.loadBefore = Math.round(await cpuLoad(3000));
  browser = await launchBrowser({ exe: browserExe('chrome'), flags: ['--window-size=1280,720', '--autoplay-policy=no-user-gesture-required'], session: process.env.MERIDIAN_SESSION || 'meridian-performance-platform', purpose: 'audiostall', timeoutS: 900, cpuPercent: 0, priority: 'belownormal', log: () => {} });
  page = await Cdp.open(browser.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
  await page.send('Page.addScriptToEvaluateOnNewDocument', { source: `window.__replay = ${JSON.stringify(JSON.stringify(rp))};\n${WRAP}` });
  await page.send('Page.navigate', { url });
  const dl = Date.now() + 300 * 1000;
  let ready = false;
  while (Date.now() < dl && !ready) { await sleep(500); ready = await page.eval('Boolean(window.__flashcap && window.__flashcap.ready)').catch(() => false); }
  if (!ready) throw new Error('the page offers no window.__flashcap that becomes ready');
  await page.eval(`window.__flashcap.start("ai", { reduced: false, seed: ${Number(rp.seed)} })`, true);
  for (let i = 0; i < TICKS.length; i++) {
    const L = STALLS[i % STALLS.length];
    // step quietly up to the tick, let the page settle for 1.5 s (the boot's own stalls are over by then), then step the tick that plays the cues, stall, wait, read
    await page.eval(`(async () => { const fc = window.__flashcap; while (fc.tick < ${TICKS[i] - 1}) await fc.step(); })()`, true);
    await sleep(1500);
    const t = JSON.parse(await page.eval(`(async () => {
      const fc = window.__flashcap;
      const live = () => { try { const v = typeof window.__audio_snap === 'function' ? window.__audio_snap() : window.__audio_snap; const m = /live (\\d+)/.exec(JSON.stringify(v || '')); return m ? Number(m[1]) : null; } catch (e) { return null; } };
      const before = window.__under.length;
      await fc.step();                       // the tick that plays the cues
      const t0 = performance.now();
      const liveAfter = live();
      if (${L} > 0) { while (performance.now() - t0 < ${L}) { /* the stall */ } }
      const t1 = performance.now();
      await new Promise((r) => setTimeout(r, 800));
      const mine = window.__under.filter((x) => x >= t0 - 30 && x <= t1 + 800);
      return JSON.stringify({ tick: fc.tick, stallMs: ${L}, liveVoices: liveAfter, skippedAfter: mine.length, firstSkipAfterMs: mine.length ? +(mine[0] - t0).toFixed(0) : null, skippedBeforeAnyStall: before });
    })()`, true));
    result.trials.push(t);
    console.log(JSON.stringify(t));
  }
} catch (e) { console.log(`[audio-stall-test] FAILED: ${e.message}`); result.error = e.message; code = 1; }
finally { try { if (page) page.close(); } catch { /* gone */ } try { if (browser) await browser.close(); } catch { /* gone */ } server.close(); }
if (code === 0) { result.loadAfter = Math.round(await cpuLoad(3000)); result.valid = result.loadBefore <= 60 && result.loadAfter <= 60; }
writeFileSync(resolve(OUT), JSON.stringify(result, null, 1));
console.log(JSON.stringify({ valid: result.valid, load: [result.loadBefore, result.loadAfter], error: result.error }));
process.exit(code);
