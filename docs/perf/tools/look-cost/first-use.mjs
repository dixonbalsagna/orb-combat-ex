#!/usr/bin/env node
// The first use of a look on the player's own start (Performance and Platform, 2026-11-29; L13): the staged boot as a player gets it, then (scratch word ?lookdemo=1) the menu's Start and a match
// with the computer on both slots. Frame intervals are read from the page; the first frame a look rectangle draws, and the worst frame in the 2 s (120 frames) after it. vsync stays ON (as played).
//
//   node docs/perf/tools/look-cost/first-use.mjs --site <built head site> [--look <preset id>] [--igpu] [--seconds 90] [--out f.json]
// Valid only on a quiet machine (load <= 60% before and after, Godot processes under 8).
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { Cdp, launchBrowser, serve, browserExe, cpuLoad } from '../../../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITE = opt('--site'), LOOK = opt('--look', ''), IGPU = argv.includes('--igpu'), SECONDS = Number(opt('--seconds', 90)), OUT = opt('--out');
if (!SITE) { console.error('usage: first-use.mjs --site <site> [--look id] [--igpu] [--seconds 90] [--out f.json]'); process.exit(2); }
const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
const SPY = `(() => {
  window.__links = []; const P = WebGL2RenderingContext.prototype; const src = new WeakMap(), attached = new WeakMap();
  const isLook = (pr) => (attached.get(pr) || []).some((s) => /uEchoS|uLinger|uMoments/.test(src.get(s) || ''));
  const os = P.shaderSource; P.shaderSource = function (s, code) { src.set(s, code); return os.call(this, s, code); };
  const at = P.attachShader; P.attachShader = function (pr, s) { const a = attached.get(pr) || []; a.push(s); attached.set(pr, a); return at.call(this, pr, s); };
  const lk = P.linkProgram; P.linkProgram = function (pr) { window.__links.push({ t: Math.round(performance.now()), look: isLook(pr) }); return lk.call(this, pr); };
  window.__rows = []; let last = null; const loop = (t) => { const d = window.__ld; if (last !== null && d) window.__rows.push([Math.round(t), +(t - last).toFixed(2), d.t, d.lookn]); last = t; requestAnimationFrame(loop); }; requestAnimationFrame(loop);
})();`;
const result = { look: LOOK || 'off', igpu: IGPU, when: new Date().toISOString() };
const server = await serve(SITE);
const url = `http://127.0.0.1:${server.address().port}/play/index.html?lookdemo=1&nonotice=1&nointro=1${LOOK ? '&look=' + LOOK : ''}`;
let b = null, page = null, code = 0;
try {
  result.loadBefore = Math.round(await cpuLoad(3000)); result.godotsBefore = godots();
  b = await launchBrowser({ exe: browserExe('chrome'), session: process.env.MERIDIAN_SESSION || 'meridian-performance-platform', purpose: 'firstuse', timeoutS: SECONDS + 300, cpuPercent: 0, priority: 'belownormal', log: () => {},
    flags: ['--window-size=1280,720', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows', ...(IGPU ? ['--force_low_power_gpu'] : [])] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
  await page.send('Page.addScriptToEvaluateOnNewDocument', { source: SPY });
  await page.send('Page.navigate', { url });
  const dl = Date.now() + SECONDS * 1000;
  let first = null;
  while (Date.now() < dl) {
    await new Promise((r) => setTimeout(r, 2000));
    first = JSON.parse(await page.eval('JSON.stringify((window.__rows || []).find((r) => r[3] > 0) || null)'));
    const n = Number(await page.eval('(window.__rows || []).length'));
    if (first && Number(await page.eval(`(window.__rows || []).filter((r) => r[0] >= ${first[0]}).length`)) > 150) break;
    if (!LOOK && n > 2400) break;
  }
  const rows = JSON.parse(await page.eval('JSON.stringify(window.__rows || [])'));
  const links = JSON.parse(await page.eval('JSON.stringify(window.__links || [])'));
  result.frames = rows.length; result.lastTick = rows.length ? rows[rows.length - 1][2] : 0;
  result.lookLinks = links.filter((l) => l.look); result.matchStartedAt = rows.length ? rows[0][0] : null;
  // the match's own first frames, look or no look: the worst of the first 120 rows, and where it fell
  const head = rows.slice(0, 120);
  if (head.length) { const w = head.reduce((m, r) => (r[1] > m[1] ? r : m), head[0]); result.matchStart = { worstMs: w[1], row: head.indexOf(w), tick: w[2] }; }
  const i = rows.findIndex((r) => r[3] > 0);
  const dts = rows.map((r) => r[1]).sort((x, y) => x - y);
  result.p50 = dts.length ? dts[Math.floor(dts.length / 2)] : null;
  if (i >= 0) {
    const win = rows.slice(i, i + 120);
    result.firstUse = { tick: rows[i][2], atMs: rows[i][0], frameMs: rows[i][1], worstIn2s: Math.max(...win.map((r) => r[1])), over33in2s: win.filter((r) => r[1] > 33.4).length };
    result.worstBefore = Math.max(...rows.slice(Math.max(0, i - 120), i).map((r) => r[1]), 0);
  }
} catch (e) { result.failure = String(e.message || e); code = 1; }
finally { try { if (page) page.close(); } catch { /* gone */ } try { if (b) await b.close(); } catch { /* gone */ } server.close(); }
result.loadAfter = Math.round(await cpuLoad(3000)); result.godotsAfter = godots();
result.valid = !result.failure && result.loadBefore <= 60 && result.loadAfter <= 60 && result.godotsBefore < 8 && result.godotsAfter < 8;
if (OUT) { mkdirSync(dirname(resolve(OUT)), { recursive: true }); writeFileSync(resolve(OUT), JSON.stringify(result, null, 1)); }
console.log(JSON.stringify(result));
process.exit(code);
