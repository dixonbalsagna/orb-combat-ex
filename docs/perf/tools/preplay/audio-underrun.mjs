#!/usr/bin/env node
// Do main-thread stalls starve the web audio (Performance and Platform, 2026-11-06, Orb's third play: "during high speed impacts the frames stuttered and the audio sounded crackly")?
// In the web build without threads the game mixes its audio on the main thread and hands blocks to an AudioWorklet through a ring buffer (index.audio.worklet.js). When the ring holds fewer samples than one block
// the worklet SKIPS the block (silence: a click). The shipped worklet has that line commented out; this driver serves a scratch copy of the build's web folder whose worklet counts and reports every skipped block
// (the shipped files are never touched), plays Orb's recorded match through Tools' capture hook (one step() per tick; the page's own audio runs and the cues are played) and lines each skipped block up with the
// frame gaps, the tick and what the match was doing.
//
//   node docs/perf/tools/preplay/audio-underrun.mjs --file <orb json> --dir <the build's web folder> --until 2000 --out <result.json> [--query "planet=7&meteor=loud&tiles=1"]
// Real GPU, fresh profile, below-normal priority, a time limit; the browser starts with the autoplay policy open (a headless page has no gesture). INVALID above 60% load before or after.
import { chmodSync, cpSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { Cdp, launchBrowser, serve, browserExe, cpuLoad } from '../../../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const FILE = opt('--file'), DIR = opt('--dir'), OUT = opt('--out'), UNTIL = Number(opt('--until', 2000)), QUERY = opt('--query', 'planet=7&meteor=loud&tiles=1'), SCRATCH = opt('--scratch', join(tmpdir(), `audio-underrun-${process.pid}`));
if (!FILE || !DIR || !OUT) { console.error('usage: audio-underrun.mjs --file <orb json> --dir <web folder> --until 2000 --out <result.json> [--scratch <new folder>]'); process.exit(2); }
const rp = JSON.parse(readFileSync(FILE, 'utf8')).replay;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
// the scratch copy of the web folder with the worklet's commented-out line made live
mkdirSync(SCRATCH, { recursive: true });
cpSync(resolve(DIR), SCRATCH, { recursive: true });
const wp = join(SCRATCH, 'index.audio.worklet.js');
chmodSync(wp, 0o666);   // a kept build's files are read-only: this is the scratch copy
let wk = readFileSync(wp, 'utf8');
const line = "// this.port.postMessage('Output buffer has not enough frames! Skipping output frame.'); // Uncomment this line to debug output buffer.";
if (!wk.includes(line)) throw new Error('the worklet has no "Output buffer has not enough frames" line: another engine version');
wk = wk.replace(line, "this.port.postMessage({ cmd: 'dbg_under', t: currentTime, left: this.output.data_left(), need: chunk });");
writeFileSync(wp, wk);
const server = await serve(SCRATCH);
const url = `http://127.0.0.1:${server.address().port}/index.html?flashcap=1&preview=1&reel=1&replay=1&blackbox=off&audiolog=1&${QUERY}`;
const WRAP = `
(() => {
  window.__under = [];
  const A = window.AudioWorkletNode;
  if (A) {
    window.AudioWorkletNode = function (ctx, name, opts) {
      const n = new A(ctx, name, opts);
      n.port.addEventListener('message', (e) => { if (e.data && e.data.cmd === 'dbg_under') window.__under.push([performance.now(), e.data.t, e.data.left, e.data.need]); });
      return n;
    };
    window.AudioWorkletNode.prototype = A.prototype;
  }
  window.__rafs = []; const loop = (t) => { window.__rafs.push(t); requestAnimationFrame(loop); }; requestAnimationFrame(loop);
})();`;
const result = { until: UNTIL, when: new Date().toISOString() };
let browser = null, page = null, code = 0;
try {
  result.loadBefore = Math.round(await cpuLoad(3000));
  browser = await launchBrowser({ exe: browserExe('chrome'), flags: ['--window-size=1280,720', '--autoplay-policy=no-user-gesture-required'], session: process.env.MERIDIAN_SESSION || 'meridian-performance-platform', purpose: 'audiounder', timeoutS: 900, cpuPercent: 0, priority: 'belownormal', log: () => {} });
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
  const rec = JSON.parse(await page.eval(`(async () => {
    const fc = window.__flashcap, st = [];
    while (fc.tick < ${UNTIL}) { const a = performance.now(); await fc.step(); st.push([a, performance.now(), fc.tick]); }
    await new Promise((r) => setTimeout(r, 1500));
    return JSON.stringify({ st, under: window.__under, rafs: window.__rafs, aud: (() => { try { const v = typeof window.__audio_snap === 'function' ? window.__audio_snap() : window.__audio_snap; return v ? String(JSON.stringify(v)).slice(0, 600) : null; } catch (e) { return 'snap error ' + e; } })() });
  })()`, true));
  result.steps = rec.st.length;
  result.audioSnap = rec.aud;
  // frame gaps from our own rAF loop; each skipped block is set against the step in progress
  const gaps = []; for (let i = 1; i < rec.rafs.length; i++) gaps.push([rec.rafs[i], rec.rafs[i] - rec.rafs[i - 1]]);
  const stepAt = (t) => { let lo = 0, hi = rec.st.length - 1, best = null; while (lo <= hi) { const m = (lo + hi) >> 1; if (rec.st[m][0] <= t) { best = rec.st[m]; lo = m + 1; } else hi = m - 1; } return best; };
  const gapAt = (t) => { let best = 0; for (const g of gaps) if (g[0] <= t + 5 && g[0] >= t - 250) best = Math.max(best, g[1]); return best; };
  result.under = rec.under.map((u) => { const s = stepAt(u[0]); return { at: +u[0].toFixed(0), ctxT: +u[1].toFixed(3), left: u[2], need: u[3], tick: s ? s[2] : null, gapMs: +gapAt(u[0]).toFixed(1) }; });
  const big = gaps.filter((g) => g[1] > 93).length, mid = gaps.filter((g) => g[1] > 50 && g[1] <= 93).length;
  result.frames = { n: gaps.length, over93: big, from50to93: mid, over33: gaps.filter((g) => g[1] > 33.4).length, worst: +Math.max(...gaps.map((g) => g[1])).toFixed(1) };
  // does a skipped block follow a long gap? count skipped blocks by the gap behind them
  const byGap = { 'gap<=50': 0, '50<gap<=93': 0, 'gap>93': 0 };
  for (const u of result.under) { if (u.gapMs > 93) byGap['gap>93']++; else if (u.gapMs > 50) byGap['50<gap<=93']++; else byGap['gap<=50']++; }
  result.skippedByGap = byGap;
} catch (e) { console.log(`[audio-underrun] FAILED: ${e.message}`); result.error = e.message; code = 1; }
finally { try { if (page) page.close(); } catch { /* gone */ } try { if (browser) await browser.close(); } catch { /* gone */ } server.close(); }
if (code === 0) { result.loadAfter = Math.round(await cpuLoad(3000)); result.valid = result.loadBefore <= 60 && result.loadAfter <= 60; }
writeFileSync(resolve(OUT), JSON.stringify(result, null, 1));
console.log(JSON.stringify({ steps: result.steps, skippedBlocks: result.under && result.under.length, skippedByGap: result.skippedByGap, frames: result.frames, valid: result.valid, load: [result.loadBefore, result.loadAfter], audioSnap: result.audioSnap && result.audioSnap.slice(0, 200), error: result.error }));
process.exit(code);
