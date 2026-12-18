// Times the ground-hybrids sketch (index.html's window.__bench) in Tools' guarded browser, on the RTX or, with --igpu, on the integrated Radeon
// (Chrome's --force_low_power_gpu, as Performance's frame-bench does). One browser, a time limit, below-normal priority, the session's name on its
// profile; the machine's load before and after decides whether the run is valid (Performance's rule: over 60% of the machine is saturated).
//   node research/ground-hybrids/bench.mjs [--igpu] [--out result.json] [--frames 200] [--rounds 5]
import { writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { launchBrowser, serve, Cdp, cpuLoad, browserExe } from '../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const IGPU = argv.includes('--igpu');
const OUT = opt('--out', null);
const FRAMES = Number(opt('--frames', 200)), ROUNDS = Number(opt('--rounds', 5));
const VIEWS = opt('--views', 'game,low').split(','), WEIGHTS = opt('--weights', '0,96').split(',').map(Number);
const here = dirname(fileURLToPath(import.meta.url));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const result = { igpu: IGPU, frames: FRAMES, rounds: ROUNDS };
result.loadBefore = await cpuLoad(3000);
const server = await serve(here);
const PAGE_ARGS = opt('--page-args', '');   // e.g. nobound=1
result.pageArgs = PAGE_ARGS;
const url = `http://127.0.0.1:${server.address().port}/index.html?w=320&h=180&still=1&ui=0${PAGE_ARGS ? '&' + PAGE_ARGS : ''}`;
let b = null, page = null;
try {
  b = await launchBrowser({ exe: browserExe('chrome'), session: 'research', purpose: 'hybridbench', timeoutS: 900, log: () => {},
    flags: ['--window-size=640,360', '--disable-gpu-vsync', '--disable-frame-rate-limit', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', ...(IGPU ? ['--force_low_power_gpu'] : [])] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Page.navigate', { url });
  let ready = false;
  for (let i = 0; i < 120 && !ready; i++) { await sleep(500); ready = Boolean(await page.eval('window.__ready === true').catch(() => false)); }
  if (!ready) throw new Error('the sketch never became ready');
  const r = JSON.parse(await page.eval(`window.__bench(${JSON.stringify({ frames: FRAMES, rounds: ROUNDS, views: VIEWS, weights: WEIGHTS })})`));
  if (IGPU && !/AMD|Radeon/i.test(r.renderer)) throw new Error('asked for the integrated GPU but the page reports ' + r.renderer);
  if (!IGPU && !/NVIDIA|RTX/i.test(r.renderer)) throw new Error('asked for the RTX but the page reports ' + r.renderer);
  Object.assign(result, r);
} finally {
  if (page) page.close();
  if (b) await b.close();
  server.close();
}
result.loadAfter = await cpuLoad(3000);
result.valid = result.loadBefore <= 60 && result.loadAfter <= 60;
result.validity = result.valid ? 'valid by the load rule' : 'INVALID: the machine was saturated before or after the run';
const text = JSON.stringify(result, null, 1);
if (OUT) writeFileSync(OUT, text);
console.log(text);
process.exit(0);
