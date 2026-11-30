#!/usr/bin/env node
// Does the player's own start compile the look's shader program? (Performance and Platform, 2026-11-29; L13.) Loads the page as a player does (no capture hook), waits --wait seconds without
// touching it (the flashing-effects notice stays up; nothing is clicked), and reports every program the page linked and whether any is the look's. A count, so machine load does not change it.
//
//   node docs/perf/tools/look-cost/boot-links.mjs --site <built site with play/> [--look <preset id>] [--wait 45] [--out f.json]
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { Cdp, launchBrowser, serve, browserExe } from '../../../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITE = opt('--site'), LOOK = opt('--look', ''), WAIT = Number(opt('--wait', 45)), OUT = opt('--out');
if (!SITE) { console.error('usage: boot-links.mjs --site <site> [--look id] [--wait 45]'); process.exit(2); }
const SPY = `(() => {
  window.__links = []; const P = WebGL2RenderingContext.prototype; const src = new WeakMap(), attached = new WeakMap();
  const isLook = (pr) => (attached.get(pr) || []).some((s) => /uEchoS|uLinger|uMoments/.test(src.get(s) || ''));
  const os = P.shaderSource; P.shaderSource = function (s, code) { src.set(s, code); return os.call(this, s, code); };
  const at = P.attachShader; P.attachShader = function (pr, s) { const a = attached.get(pr) || []; a.push(s); attached.set(pr, a); return at.call(this, pr, s); };
  const lk = P.linkProgram; P.linkProgram = function (pr) { window.__links.push({ t: Math.round(performance.now()), look: isLook(pr) }); return lk.call(this, pr); };
})();`;
const server = await serve(SITE);
const url = `http://127.0.0.1:${server.address().port}/play/index.html${LOOK ? '?look=' + LOOK : ''}`;
let b = null, page = null, code = 0;
const result = { url: url.replace(/:\d+/, ':<port>'), waitS: WAIT };
try {
  b = await launchBrowser({ exe: browserExe('chrome'), session: process.env.MERIDIAN_SESSION || 'meridian-performance-platform', purpose: 'bootlinks', timeoutS: WAIT + 240, cpuPercent: 0, priority: 'belownormal', log: () => {}, flags: ['--window-size=1280,720'] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Page.addScriptToEvaluateOnNewDocument', { source: SPY });
  await page.send('Page.navigate', { url });
  await new Promise((r) => setTimeout(r, WAIT * 1000));
  const links = JSON.parse(await page.eval('JSON.stringify(window.__links || [])'));
  result.links = links.length;
  result.lookLinks = links.filter((l) => l.look);
  result.lastLinkAt = links.length ? links[links.length - 1].t : 0;
} catch (e) { result.failure = String(e.message || e); code = 1; }
finally { try { if (page) page.close(); } catch { /* gone */ } try { if (b) await b.close(); } catch { /* gone */ } server.close(); }
if (OUT) { mkdirSync(dirname(resolve(OUT)), { recursive: true }); writeFileSync(resolve(OUT), JSON.stringify(result, null, 1)); }
console.log(JSON.stringify(result));
process.exit(code);
