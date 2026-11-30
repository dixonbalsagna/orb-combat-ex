#!/usr/bin/env node
// How long the player's own start takes to link the look's shader program (Performance and Platform, 2026-11-30; look re-read). Loads the page as a player does (no capture hook), touches nothing,
// and times every link: from linkProgram to the first answer about it (LINK_STATUS blocks until the program is built).
//   node docs/perf/tools/look-reread/boot-compile.mjs --site <built site with play/> --look <preset id> [--igpu] [--wait 60] [--out f.json]
// Valid only on a quiet machine (load <= 60% before and after, Godot processes under 8).
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { Cdp, launchBrowser, serve, browserExe, cpuLoad } from '../../../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITE = opt('--site'), LOOK = opt('--look', ''), IGPU = argv.includes('--igpu'), WAIT = Number(opt('--wait', 60)), OUT = opt('--out');
if (!SITE) { console.error('usage: boot-compile.mjs --site <site> [--look id] [--igpu] [--wait 60] [--out f.json]'); process.exit(2); }
const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
const SPY = `(() => {
  window.__prog = []; const P = WebGL2RenderingContext.prototype; const src = new WeakMap(), attached = new WeakMap(), rec = new WeakMap();
  const isLook = (pr) => (attached.get(pr) || []).some((s) => /uEchoS|uLinger|uMoments/.test(src.get(s) || ''));
  const os = P.shaderSource; P.shaderSource = function (s, code) { src.set(s, code); return os.call(this, s, code); };
  const at = P.attachShader; P.attachShader = function (pr, s) { const a = attached.get(pr) || []; a.push(s); attached.set(pr, a); return at.call(this, pr, s); };
  const lk = P.linkProgram; P.linkProgram = function (pr) { const r = { t: performance.now(), look: isLook(pr), done: 0, blocked: 0 }; rec.set(pr, r); window.__prog.push(r); return lk.call(this, pr); };
  const gp = P.getProgramParameter; P.getProgramParameter = function (pr, n) { const a = performance.now(); const v = gp.call(this, pr, n); const r = rec.get(pr); if (r) { const b = performance.now(); r.blocked += b - a; if (!r.done && (n === 0x8B82 || (n === 0x91B1 && v))) r.done = b; } return v; };
})();`;
const result = { look: LOOK || 'off', igpu: IGPU, when: new Date().toISOString() };
const server = await serve(SITE);
const url = `http://127.0.0.1:${server.address().port}/play/index.html${LOOK ? '?look=' + LOOK : ''}`;
let b = null, page = null, code = 0;
try {
  result.loadBefore = Math.round(await cpuLoad(3000)); result.godotsBefore = godots();
  b = await launchBrowser({ exe: browserExe('chrome'), session: process.env.MERIDIAN_SESSION || 'meridian-performance-platform', purpose: 'bootcompile', timeoutS: WAIT + 240, cpuPercent: 0, priority: 'belownormal', log: () => {},
    flags: ['--window-size=1280,720', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows', ...(IGPU ? ['--force_low_power_gpu'] : [])] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Page.addScriptToEvaluateOnNewDocument', { source: SPY });
  await page.send('Page.navigate', { url });
  await new Promise((r) => setTimeout(r, WAIT * 1000));
  result.gpu = await page.eval(`(() => { try { const gl = document.createElement('canvas').getContext('webgl2'); const e = gl.getExtension('WEBGL_debug_renderer_info'); return gl.getParameter(e.UNMASKED_RENDERER_WEBGL); } catch (e) { return 'unavailable'; } })()`);
  const prog = JSON.parse(await page.eval('JSON.stringify(window.__prog || [])'));
  const ms = (p) => (p.done ? Math.round(p.done - p.t) : null);
  result.programs = prog.length;
  result.allBlockedMs = Math.round(prog.reduce((s, p) => s + p.blocked, 0));
  result.lastDoneS = +(Math.max(0, ...prog.map((p) => p.done || p.t)) / 1000).toFixed(1);
  result.look_programs = prog.filter((p) => p.look).map((p) => ({ atS: +(p.t / 1000).toFixed(1), buildMs: ms(p), blockedMs: Math.round(p.blocked) }));
} catch (e) { result.failure = String(e.message || e); code = 1; }
finally { try { if (page) page.close(); } catch { /* gone */ } try { if (b) await b.close(); } catch { /* gone */ } server.close(); }
result.loadAfter = Math.round(await cpuLoad(3000)); result.godotsAfter = godots();
result.valid = !result.failure && result.loadBefore <= 60 && result.loadAfter <= 60 && result.godotsBefore < 8 && result.godotsAfter < 8;
if (OUT) { mkdirSync(dirname(resolve(OUT)), { recursive: true }); writeFileSync(resolve(OUT), JSON.stringify(result, null, 1)); }
console.log(JSON.stringify(result));
process.exit(code);
