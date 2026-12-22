#!/usr/bin/env node
// One reading of beam-width's cost (Performance and Platform, 2026-11-30). Headless Chrome only, through tools/machine/browser.mjs (below normal, a time limit, a session-named profile).
// One run = one browser = one config. The scene is stepped a tick at a time to its frame (hook-beam.mjs: the same tick in both arms, the sim does not know the look), then that one picture is
// drawn --paused times with vsync off.
//   node docs/perf/tools/beam-width/measure.mjs --site <built site with play/> --label <name> --scene bwflight|bwstruggle [--q 2|1|0] [--igpu] [--size 1280x720] [--gap N] [--stage 6]
//        [--tier 4] [--seg 0|1] [--hide 0|1] [--layers 0..7 (bits: 1 sheath, 2 body, 4 core)] [--t 0.35 (the beam's age in seconds at the flight frame)] [--ground 1 (P2 stands on the ground)] [--shots N (keep N blasts in the air)] [--look <preset id> (the Protagonist wears it)] [--carry N (freeze N ticks after the carry_on start cue)] [--normal] [--paused 360] [--raw (keep every paused interval)] [--out run.json] [--shot frame.png (scratch only: it shows the fighters)]
// Validity: load at most 60%, under 8 Godot processes and NO other capture browser (tools/machine/captures.mjs), before and after. An invalid run is written, marked, never reported as a number.
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Cdp, launchBrowser, serve, browserExe, cpuLoad } from '../../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITE = opt('--site'), LABEL = opt('--label', 'run'), SCENE = opt('--scene', 'bwflight'), Q = Number(opt('--q', 2)), IGPU = argv.includes('--igpu');
const [W, H] = opt('--size', '1280x720').split('x').map(Number);
const WORDS = { bwstage: opt('--stage', '6'), bwgap: opt('--gap', '3000'), bwtier: opt('--tier', '4'), bwseg: opt('--seg', '0'), bwhide: opt('--hide', '0'), bwlayers: opt('--layers', '7'), bwt: opt('--t', '0.35'), bwground: opt('--ground', '0'), bwcarry: opt('--carry', '0'), bwshots: opt('--shots', '0'), bwlight: opt('--light', '0') };
const LOOK = opt('--look', '');
const REDUCED = !argv.includes('--normal');   // Reduce flashing on is the default players have
const PAUSED = Number(opt('--paused', 360)), SEED = 12345, OUT = opt('--out'), SHOT = opt('--shot');
const SESSION = process.env.MERIDIAN_SESSION || 'meridian-performance-platform';
if (!SITE) { console.error('usage: measure.mjs --site <site> --label <name> --scene bwflight|bwstruggle [...]'); process.exit(2); }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const pct = (a, p) => { const s = [...a].sort((x, y) => x - y); return +s[Math.min(s.length - 1, Math.max(0, Math.ceil(p * s.length) - 1))].toFixed(3); };
const dist = (a) => (a.length ? { n: a.length, mean: +(a.reduce((s, x) => s + x, 0) / a.length).toFixed(3), p50: pct(a, 0.5), p95: pct(a, 0.95), p99: pct(a, 0.99), max: +Math.max(...a).toFixed(2) } : null);
export const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
/** Capture browsers running now, anyone's (they share the graphics chip). -1: the list could not be read. */
export const captures = () => { try { return JSON.parse(spawnSync(process.execPath, [join(repo, 'tools', 'machine', 'captures.mjs'), '--json'], { encoding: 'utf8', timeout: 90000 }).stdout).length; } catch { return -1; } };

const result = { label: LABEL, look: LOOK || 'off', scene: SCENE, q: Q, igpu: IGPU, viewport: `${W}x${H}`, words: WORDS, reduced: REDUCED, seed: SEED, when: new Date().toISOString() };
const server = await serve(SITE);
const query = Object.entries(WORDS).map(([k, v]) => `${k}=${v}`).join('&');
const url = `http://127.0.0.1:${server.address().port}/play/index.html?flashcap=1&vfxq=${Q}&${query}${LOOK ? '&look=' + encodeURIComponent(LOOK) : ''}`;
let b = null, page = null, code = 0;
try {
  result.capturesBefore = captures(); result.loadBefore = Math.round(await cpuLoad(3000)); result.godotsBefore = godots();
  b = await launchBrowser({ exe: browserExe('chrome'), session: SESSION, purpose: 'beamwidth', timeoutS: 600, cpuPercent: 0, priority: 'belownormal', log: () => {},
    flags: [`--window-size=${W},${H}`, '--disable-gpu-vsync', '--disable-frame-rate-limit', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows', ...(IGPU ? ['--force_low_power_gpu'] : [])] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
  await page.send('Page.navigate', { url });
  let ready = false;
  while (Date.now() < b.deadlineMs && !ready) { await sleep(500); ready = Boolean(await page.eval('!!(window.__flashcap && window.__flashcap.ready)').catch(() => false)); }
  if (!ready) throw new Error('the page never offered window.__flashcap.ready');
  result.gpu = await page.eval(`(() => { try { const gl = document.createElement('canvas').getContext('webgl2'); const e = gl.getExtension('WEBGL_debug_renderer_info'); return gl.getParameter(e.UNMASKED_RENDERER_WEBGL); } catch (e) { return 'unavailable'; } })()`);
  if (IGPU && !/\(TM\) Graphics|built-in graphics/i.test(result.gpu)) throw new Error('--igpu asked for the integrated GPU but the page reports ' + result.gpu);
  await page.eval(`window.__flashcap.start(${JSON.stringify(SCENE)}, { reduced: ${REDUCED}, seed: ${SEED} })`);
  const moving = JSON.parse(await page.eval(`(async () => {
    const fc = window.__flashcap; const rows = [];
    for (let i = 0; i < 700 && !fc.error; i++) {
      await fc.step();
      const p = fc.perf || {}; const bw = p.bw || {};
      if (bw.fired >= 0) rows.push([fc.tick, p.view_ms || 0, p.fx_ms || 0]);
      if (bw.ready) break;
    }
    const p = fc.perf || {};
    return JSON.stringify({ rows, error: fc.error, tick: fc.tick, bw: p.bw || null, q: p.q, mode: fc.mode || null, switches: fc.switches || null });
  })()`, true));
  result.error = moving.error || '';
  result.at = { tick: moving.tick, bw: moving.bw, q: moving.q, mode: moving.mode };
  result.view_ms = dist(moving.rows.map((r) => r[1])); result.fx_ms = dist(moving.rows.map((r) => r[2]));
  if (moving.error) throw new Error(moving.error);
  if (!moving.bw || !moving.bw.ready) throw new Error(`the scene never reached its frame (tick ${moving.tick})`);
  const paused = JSON.parse(await page.eval(`(async () => {
    for (let i = 0; i < 90; i++) await new Promise((r) => requestAnimationFrame(r));
    const rtt = []; let last = null;
    for (let i = 0; i <= ${PAUSED}; i++) { const t = await new Promise((r) => requestAnimationFrame(r)); if (last !== null) rtt.push(+(t - last).toFixed(3)); last = t; }
    const p = window.__flashcap.perf || {};
    return JSON.stringify({ rtt, tick: window.__flashcap.tick, draws: p.draws || 0, prims: p.prims || 0, lookn: p.lookn || 0, shots: (p.bw || {}).shots || 0 });
  })()`, true));
  result.paused = { tick: paused.tick, draws: paused.draws, prims: paused.prims, lookn: paused.lookn, shots: paused.shots, frame_ms: dist(paused.rtt) };
  if (argv.includes('--raw')) result.paused.rtt = paused.rtt;
  if (SHOT) { const s = await page.send('Page.captureScreenshot', { format: 'png' }); mkdirSync(dirname(resolve(SHOT)), { recursive: true }); writeFileSync(resolve(SHOT), Buffer.from(s.data, 'base64')); }
} catch (e) { result.failure = String(e.message || e); code = 1; }
finally {
  try { if (page) page.close(); } catch { /* gone */ }
  try { if (b) await b.close(); } catch { /* gone */ }
  server.close();
}
result.loadAfter = Math.round(await cpuLoad(3000)); result.godotsAfter = godots(); result.capturesAfter = captures();
result.valid = !result.failure && result.loadBefore <= 60 && result.loadAfter <= 60 && result.godotsBefore < 8 && result.godotsAfter < 8 && result.capturesBefore === 0 && result.capturesAfter === 0;
if (OUT) { mkdirSync(dirname(resolve(OUT)), { recursive: true }); writeFileSync(resolve(OUT), JSON.stringify(result)); }
const bw = result.at?.bw;
console.log(`${LABEL}: paused mean ${result.paused?.frame_ms?.mean} p50 ${result.paused?.frame_ms?.p50} ms, draws ${result.paused?.draws} look ${result.paused?.lookn} shots ${result.paused?.shots} | tick ${result.at?.tick} halves ${JSON.stringify(bw?.halves)} beams ${JSON.stringify((bw?.beams || []).map((x) => x[0]))} | load ${result.loadBefore}/${result.loadAfter} godots ${result.godotsBefore}/${result.godotsAfter} captures ${result.capturesBefore}/${result.capturesAfter} ${result.valid ? 'VALID' : 'INVALID'} ${result.failure || ''}`);
process.exit(code);
