#!/usr/bin/env node
// Why a scene does not tick under frame-bench: starts the scene in the guarded browser and prints window.__flashcap's state every 2 s for 40 s.
//   node docs/perf/tools/flashcap-probe.mjs --site <built site> [--scene mashcity] [--seed 12345]
import { Cdp, launchBrowser, serve, browserExe } from '../../../tools/machine/browser.mjs';
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITE = opt('--site'), SCENE = opt('--scene', 'mashcity'), SEED = Number(opt('--seed', 12345));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const server = await serve(SITE);
const url = `http://127.0.0.1:${server.address().port}/play/index.html?flashcap=1`;
let b, page;
try {
  b = await launchBrowser({ exe: browserExe('chrome'), session: 'meridian-performance-platform', purpose: 'flashcap-probe', timeoutS: 150, log: () => {}, flags: ['--window-size=1280,720'] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable'); await page.send('Runtime.enable');
  await page.send('Page.navigate', { url });
  let ready = false;
  for (let i = 0; i < 120 && !ready; i++) { await sleep(500); ready = Boolean(await page.eval('!!(window.__flashcap && window.__flashcap.ready)').catch(() => false)); }
  console.log('ready', ready);
  console.log('keys', await page.eval('Object.keys(window.__flashcap || {}).join(",")'));
  await page.eval(`window.__flashcap.start(${JSON.stringify(SCENE)}, ${JSON.stringify({ seed: SEED })})`);
  await page.eval('window.__flashcap.auto = true');
  for (let i = 0; i < 20; i++) {
    await sleep(2000);
    console.log(i * 2 + 2, 's', await page.eval('JSON.stringify({tick: window.__flashcap.tick, scenario: window.__flashcap.scenario, error: window.__flashcap.error, auto: window.__flashcap.auto, perf: !!window.__flashcap.perf, loading: window.__flashcap.loading, ready: window.__flashcap.ready})'));
  }
} catch (e) { console.log('failed', String(e.message || e)); }
finally { try { page && page.close && page.close(); } catch {} try { b && (await b.close()); } catch {} server.close(); process.exit(0); }
