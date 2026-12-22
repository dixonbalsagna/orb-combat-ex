#!/usr/bin/env node
// One reading of the Look Profile's trial (L3) in the web build (Performance and Platform, 2026-11-29; L13). Headless Chrome only, through tools/machine/browser.mjs (below normal, a time limit,
// a session-named profile). One run = one browser = one config.
//
//   node docs/perf/tools/look-cost/measure.mjs --site <built site with play/> --label <name> [--look off|<preset id>] [--q 2|1|0] [--igpu] [--scene clash] [--seed 12345]
//        [--ticks 600] [--freeze 300] [--paused 360] [--reduced (Reduce flashing on, the shipped default)] [--out run.json]
//
// What it reads:
//  - shader programs: every linkProgram (and every wait over 2 ms on a link) with whether its source is the look's (it names the shader's own uniforms), so "switch off compiles nothing of the look" is a count.
//  - a moving run (one tick per animation frame, vsync off): frame intervals, draw calls, look rectangles drawing; the first frame a look rectangle draws, and the worst frame in the 2 s (120 frames) after it.
//  - a paused picture: the sim stopped at the first tick >= --freeze with a look rectangle drawing (the same tick for the look off: the sim does not know the look), then --paused frames of that same picture.
// Validity: the machine's load before and after (3 s, all processors) at most 60%, Godot processes under 8 (under 4 jobs) and no other capture browser, before and after. An invalid run is written, marked, never reported as a number.
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Cdp, launchBrowser, serve, browserExe, cpuLoad } from '../../../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITE = opt('--site'), LABEL = opt('--label', 'run'), LOOK = opt('--look', 'off'), Q = Number(opt('--q', 2)), IGPU = argv.includes('--igpu');
const SCENE = opt('--scene', 'clash'), SEED = Number(opt('--seed', 12345)), TICKS = Number(opt('--ticks', 600)), FREEZE = Number(opt('--freeze', 300)), PAUSED = Number(opt('--paused', 360)), OUT = opt('--out');
const W = 1280, H = 720;
const REDUCED = argv.includes('--reduced');
const SESSION = process.env.MERIDIAN_SESSION || 'meridian-performance-platform';
if (!SITE) { console.error('usage: measure.mjs --site <site> --label <name> [--look off|id] [--q 2] [--igpu] [--out f.json]'); process.exit(2); }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const pct = (a, p) => { if (!a.length) return null; const s = [...a].sort((x, y) => x - y); return +s[Math.min(s.length - 1, Math.max(0, Math.ceil(p * s.length) - 1))].toFixed(3); };
const dist = (a) => (a.length ? { n: a.length, mean: +(a.reduce((s, x) => s + x, 0) / a.length).toFixed(3), p10: pct(a, 0.1), p50: pct(a, 0.5), p95: pct(a, 0.95), p99: pct(a, 0.99), max: +Math.max(...a).toFixed(2) } : null);
const captures = () => { try { return JSON.parse(spawnSync(process.execPath, [resolve(dirname(fileURLToPath(import.meta.url)), '..', '..', '..', '..', 'tools', 'machine', 'captures.mjs'), '--json'], { encoding: 'utf8', timeout: 90000 }).stdout).length; } catch { return -1; } };
const godots = () => { const r = spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }); return Number((r.stdout || '0').trim()) || 0; };

// every GL program link, and every long wait on one, told apart by the look shader's own uniform names (Godot keeps them, prefixed)
const SPY = `(() => {
  window.__links = []; const P = WebGL2RenderingContext.prototype; const src = new WeakMap(), attached = new WeakMap();
  const isLook = (pr) => (attached.get(pr) || []).some((s) => /uEchoS|uLinger|uMoments/.test(src.get(s) || ''));
  const os = P.shaderSource; P.shaderSource = function (s, code) { src.set(s, code); return os.call(this, s, code); };
  const at = P.attachShader; P.attachShader = function (pr, s) { const a = attached.get(pr) || []; a.push(s); attached.set(pr, a); return at.call(this, pr, s); };
  const lk = P.linkProgram; P.linkProgram = function (pr) { window.__links.push({ t: Math.round(performance.now()), look: isLook(pr) }); return lk.call(this, pr); };
  const gp = P.getProgramParameter; P.getProgramParameter = function (pr, n) { const a = performance.now(); const r = gp.call(this, pr, n); const d = performance.now() - a; if (d > 2) window.__links.push({ t: Math.round(a), wait: Math.round(d), look: isLook(pr) }); return r; };
})();`;

const result = { label: LABEL, look: LOOK, q: Q, igpu: IGPU, scene: SCENE, seed: SEED, viewport: `${W}x${H}`, when: new Date().toISOString() };
const server = await serve(SITE);
const BOOT = argv.includes('--lookboot');   // the player's staged boot (compile of every mesh at load) instead of the capture hook's own start
result.lookboot = BOOT;
const url = `http://127.0.0.1:${server.address().port}/play/index.html?flashcap=1&vfxq=${Q}${LOOK !== 'off' ? '&look=' + LOOK : ''}${BOOT ? '&lookboot=1' : ''}`;
let b = null, page = null, code = 0;
try {
  result.reduced = REDUCED; result.capturesBefore = captures(); result.loadBefore = Math.round(await cpuLoad(3000)); result.godotsBefore = godots();
  b = await launchBrowser({ exe: browserExe('chrome'), session: SESSION, purpose: 'lookcost', timeoutS: 900, cpuPercent: 0, priority: 'belownormal', log: () => {},
    flags: [`--window-size=${W},${H}`, '--disable-gpu-vsync', '--disable-frame-rate-limit', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows', ...(IGPU ? ['--force_low_power_gpu'] : [])] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
  await page.send('Page.addScriptToEvaluateOnNewDocument', { source: SPY });
  const t0 = Date.now();
  await page.send('Page.navigate', { url });
  let ready = false;
  while (Date.now() < b.deadlineMs && !ready) { await sleep(500); ready = Boolean(await page.eval('!!(window.__flashcap && window.__flashcap.ready)').catch(() => false)); }
  if (!ready) throw new Error('the page never offered window.__flashcap.ready');
  result.loadSeconds = +((Date.now() - t0) / 1000).toFixed(1);
  result.gpu = await page.eval(`(() => { try { const gl = document.createElement('canvas').getContext('webgl2'); const e = gl.getExtension('WEBGL_debug_renderer_info'); return gl.getParameter(e.UNMASKED_RENDERER_WEBGL); } catch (e) { return 'unavailable'; } })()`);
  if (IGPU && !/\(TM\) Graphics|built-in graphics/i.test(result.gpu)) throw new Error('--igpu asked for the integrated GPU but the page reports ' + result.gpu);
  result.linksAtReady = JSON.parse(await page.eval('JSON.stringify(window.__links)'));
  result.readyPerfT = Math.round(await page.eval('performance.now()'));
  const PRE = Number(opt('--prewait', 0));   // seconds after ready before the scene starts (the staged boot may still be compiling)
  if (PRE) await sleep(PRE * 1000);
  result.prewaitS = PRE; result.lookLinksBeforeStart = JSON.parse(await page.eval('JSON.stringify(window.__links.filter((l) => l.look))'));
  await page.eval(`window.__flashcap.start(${JSON.stringify(SCENE)}, { reduced: ${REDUCED}, seed: ${SEED} })`);
  const moving =JSON.parse(await page.eval(`(async () => {
    const fc = window.__flashcap; const rows = []; let last = null; fc.auto = true;
    let s0 = null, s1 = null;
    while (fc.tick < ${TICKS}) {
      const t = await new Promise((r) => requestAnimationFrame(r));
      const p = fc.perf || {};
      if (fc.tick > 0 && p.lookus !== undefined) { s1 = [p.lookus, p.lookc, rows.length]; if (!s0) s0 = s1; }
      if (last !== null && fc.tick > 0) rows.push([+(t - last).toFixed(2), fc.tick, p.lookn || 0, p.draws || 0, p.prims || 0, p.view_ms || 0, p.fx_ms || 0, p.q, p.looked || 0]);
      last = t;
    }
    fc.auto = false;
    return JSON.stringify({ rows, error: fc.error, script: s1 && s1[2] > s0[2] ? { msPerFrame: (s1[0] - s0[0]) / 1000 / (s1[2] - s0[2]), msPerCall: (s1[0] - s0[0]) / 1000 / Math.max(1, s1[1] - s0[1]), frames: s1[2] - s0[2], calls: s1[1] - s0[1] } : null });
  })()`, true));
  result.error = moving.error || '';
  result.lookScript = moving.script;
  const rows = moving.rows;
  const first = rows.findIndex((r) => r[2] > 0);
  result.looked = rows.length ? rows[rows.length - 1][8] : 0;
  result.qSeen = [...new Set(rows.map((r) => r[7]))];
  result.moving = { frame_ms: dist(rows.map((r) => r[0])), draws: dist(rows.map((r) => r[3])), prims: dist(rows.map((r) => r[4])), view_ms: dist(rows.map((r) => r[5])), fx_ms: dist(rows.map((r) => r[6])),
    lookFrames: rows.filter((r) => r[2] > 0).length, lookMax: Math.max(0, ...rows.map((r) => r[2])),
    drawsLookOn: dist(rows.filter((r) => r[2] > 0).map((r) => r[3])), frameLookOn: dist(rows.filter((r) => r[2] > 0).map((r) => r[0])), drawTicks: rows.filter((_, i) => i % 10 === 0).map((r) => [r[1], r[3], r[2]]) };
  if (first >= 0) {
    const win = rows.slice(first, first + 120);
    result.firstUse = { tick: rows[first][1], frameMs: rows[first][0], worstIn2s: +Math.max(...win.map((r) => r[0])).toFixed(1), worstAtTick: win.reduce((m, r) => (r[0] > m[0] ? r : m), win[0])[1] };
  }
  result.worstFrames = rows.map((r) => [r[1], r[0], r[2]]).sort((x, y) => y[1] - x[1]).slice(0, 6);
  // the paused picture: restart the same scene and stop at the freeze tick (the sim is the same with the look on or off, so the same tick is the same fight)
  await page.send('Page.navigate', { url });
  ready = false;
  while (Date.now() < b.deadlineMs && !ready) { await sleep(500); ready = Boolean(await page.eval('!!(window.__flashcap && window.__flashcap.ready)').catch(() => false)); }
  await page.eval(`window.__flashcap.start(${JSON.stringify(SCENE)}, { reduced: ${REDUCED}, seed: ${SEED} })`);
  const paused = JSON.parse(await page.eval(`(async () => {
    const fc = window.__flashcap; fc.auto = true;
    while (fc.tick < ${FREEZE}) await new Promise((r) => requestAnimationFrame(r));
    fc.auto = false;
    for (let i = 0; i < 90; i++) await new Promise((r) => requestAnimationFrame(r));
    const rtt = []; let last = null;
    for (let i = 0; i < ${PAUSED}; i++) { const t = await new Promise((r) => requestAnimationFrame(r)); if (last !== null) rtt.push(+(t - last).toFixed(3)); last = t; }
    const p = fc.perf || {};
    return JSON.stringify({ rtt, tick: fc.tick, lookn: p.lookn || 0, draws: p.draws || 0, prims: p.prims || 0, q: p.q });
  })()`, true));
  result.paused = { tick: paused.tick, lookn: paused.lookn, draws: paused.draws, prims: paused.prims, q: paused.q, frame_ms: dist(paused.rtt) };
  result.links = JSON.parse(await page.eval('JSON.stringify(window.__links)'));
} catch (e) { result.failure = String(e.message || e); code = 1; }
finally {
  try { if (page) page.close(); } catch { /* gone */ }
  try { if (b) await b.close(); } catch { /* gone */ }
  server.close();
}
result.loadAfter = Math.round(await cpuLoad(3000)); result.godotsAfter = godots(); result.capturesAfter = captures();
result.valid = !result.failure && result.loadBefore <= 60 && result.loadAfter <= 60 && result.godotsBefore < 8 && result.godotsAfter < 8 && result.capturesBefore === 0 && result.capturesAfter === 0;
if (OUT) { mkdirSync(dirname(resolve(OUT)), { recursive: true }); writeFileSync(resolve(OUT), JSON.stringify(result)); }
const lk = (result.links || []).filter((l) => l.look);
console.log(`${LABEL}: paused p50 ${result.paused?.frame_ms?.p50} ms (lookn ${result.paused?.lookn}, draws ${result.paused?.draws}) | moving p50 ${result.moving?.frame_ms?.p50} draws ${result.moving?.draws?.p50} | look links ${lk.filter((l) => l.wait === undefined).length}, waits ${lk.filter((l) => l.wait !== undefined).map((l) => l.wait).join('/') || 0} ms | first use worst ${result.firstUse?.worstIn2s ?? '-'} | load ${result.loadBefore}/${result.loadAfter} godots ${result.godotsBefore}/${result.godotsAfter} ${result.valid ? 'VALID' : 'INVALID'} ${result.failure || ''}`);
process.exit(code);
