// Can a runner with no graphics card draw the buildings? (Tools, 2026-11-28.) The nightly flash reading draws with SwiftShader, where no building appears (docs/rendering/runs/d9bc2f07/flash-software.txt).
// This tries the other software routes Chrome has on Linux (Mesa llvmpipe through ANGLE's GL, and Mesa's Vulkan lavapipe), takes the SAME single frame of the same match with each, and says in numbers
// and a coarse map how each differs from SwiftShader's. A try, run by hand (.github/workflows/flash-gl-try.yml): nothing gates on it. One still is kept: the first llvmpipe or lavapipe one.
//   node tools/flash/gl-try.mjs --dir <web export> --out <folder> [--scenario collapse] [--skip 59]
//   node tools/flash/gl-try.mjs --self-test      (the comparison only; starts no browser)
// What "drawn" looks like: Rendering's pictures of the same window show the card's frame with towers filling much of the upper half where SwiftShader shows bare ground and sky
// (docs/rendering/img/sizes/flash-sw/). So a renderer that draws them differs in large solid blocks there; one that does not differs hardly at all. The map is the evidence, not the one number.
import { appendFileSync, copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { Cdp, launchBrowser, serve, browserExe } from '../machine/browser.mjs';   // the one guarded launcher (docs/tools/machine-captures.md)

const W = createRequire(import.meta.url)('./wcag.js');
const WIDTH = 960, HEIGHT = 540;
const WORDS = 'flashcap=1&planet=7&meteor=loud&tiles=1';   // the nightly's page words (.github/workflows/flash-nightly.yml)
const GPU = ['--ignore-gpu-blocklist', '--enable-gpu'];
export const VARIANTS = [
  { id: 'swiftshader', flags: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] },   // the nightly's, the reference
  { id: 'gl-egl', flags: ['--use-gl=angle', '--use-angle=gl-egl', ...GPU] },
  { id: 'gl', flags: ['--use-gl=angle', '--use-angle=gl', ...GPU] },
  { id: 'vulkan', flags: ['--use-gl=angle', '--use-angle=vulkan', '--enable-features=Vulkan', ...GPU] },
];
const RENDERER_JS = `(() => { const g = document.createElement('canvas').getContext('webgl2'); if (!g) return 'no WebGL 2'; const e = g.getExtension('WEBGL_debug_renderer_info'); return String(g.getParameter(e ? e.UNMASKED_RENDERER_WEBGL : g.RENDERER)); })()`;

/** A Mesa software renderer: what this try is looking for (never SwiftShader). */
export const isMesaSoftware = (name) => /llvmpipe|lavapipe|softpipe/i.test(String(name)) && !/swiftshader/i.test(String(name));

/** Mean brightness (0-255) and the count of distinct colours of a decoded frame. */
export function facts(fr) {
  const seen = new Set();
  let sum = 0;
  for (let i = 0, p = 0; i < fr.w * fr.h; i++, p += 4) { const r = fr.data[p], g = fr.data[p + 1], b = fr.data[p + 2]; sum += (r + g + b) / 3; seen.add((r << 16) | (g << 8) | b); }
  return { mean: sum / (fr.w * fr.h), colours: seen.size };
}

/** How two frames of one size differ: the share of pixels with a channel more than `by` apart, and a map of `cols` x `rows` cells (# over half the cell differs, + over a fifth, . less). */
export function compare(a, b, { by = 40, cols = 48, rows = 27 } = {}) {
  if (a.w !== b.w || a.h !== b.h) throw new Error(`the frames are ${a.w}x${a.h} and ${b.w}x${b.h}`);
  const diff = new Uint32Array(cols * rows), total = new Uint32Array(cols * rows);
  let n = 0;
  for (let y = 0; y < a.h; y++) for (let x = 0; x < a.w; x++) {
    const p = (y * a.w + x) * 4, c = Math.floor((y * rows) / a.h) * cols + Math.floor((x * cols) / a.w);
    total[c]++;
    if (Math.max(Math.abs(a.data[p] - b.data[p]), Math.abs(a.data[p + 1] - b.data[p + 1]), Math.abs(a.data[p + 2] - b.data[p + 2])) > by) { diff[c]++; n++; }
  }
  const map = [];
  for (let r = 0; r < rows; r++) {
    let line = '';
    for (let c = 0; c < cols; c++) { const i = r * cols + c, s = total[i] ? diff[i] / total[i] : 0; line += s > 0.5 ? '#' : s > 0.2 ? '+' : '.'; }
    map.push(line);
  }
  return { share: n / (a.w * a.h), map };
}

async function still(variant, url, file, scenario, skip) {
  let browser = null, page = null;
  const t0 = Date.now();
  try {
    browser = await launchBrowser({ exe: browserExe('chrome'), flags: [`--window-size=${WIDTH},${HEIGHT}`, ...variant.flags], session: process.env.MERIDIAN_SESSION || 'tools', purpose: 'gltry', timeoutS: 900, software: true, log: (m) => console.log(`[gl-try] ${m}`) });
    page = await Cdp.open(browser.target.webSocketDebuggerUrl);
    await page.send('Emulation.setDeviceMetricsOverride', { width: WIDTH, height: HEIGHT, deviceScaleFactor: 1, mobile: false });
    await page.send('Page.navigate', { url });
    const deadline = Date.now() + 600000;
    let ready = false;
    while (Date.now() < deadline && !ready) { await new Promise((r) => setTimeout(r, 1000)); ready = await page.eval('Boolean(window.__flashcap && window.__flashcap.ready)').catch(() => false); }
    const renderer = await page.eval(RENDERER_JS);
    if (!ready) return { renderer, error: 'the game never became ready' };
    await page.eval(`window.__flashcap.start(${JSON.stringify(scenario)}, { reduced: true, skip: ${skip} })`);
    const got = await page.eval('window.__flashcap.step().then((t) => ({ tick: t, err: window.__flashcap.error || null }))', true);
    if (got.err) return { renderer, error: `the page reported: ${got.err}` };
    const shot = await page.send('Page.captureScreenshot', { format: 'png', fromSurface: true });
    writeFileSync(file, Buffer.from(shot.data, 'base64'));
    return { renderer, tick: got.tick, seconds: Math.round((Date.now() - t0) / 1000) };
  } catch (e) {
    return { renderer: null, error: String(e.message).split('\n')[0] };
  } finally {
    if (page) page.close();
    if (browser) await browser.close();
  }
}

function selfTest() {
  let n = 0, bad = 0;
  const check = (name, ok, extra) => { n++; if (!ok) { bad++; console.log(`  FAIL ${name}${extra ? `: ${extra}` : ''}`); } };
  const solid = (w, h, v) => { const data = new Uint8Array(w * h * 4); for (let i = 0; i < w * h; i++) data.set([v, v, v, 255], i * 4); return { w, h, data }; };
  const a = solid(96, 54, 60), b = solid(96, 54, 60);
  check('the same frame differs nowhere', compare(a, b).share === 0 && compare(a, b).map.every((l) => /^\.{48}$/.test(l)));
  for (let y = 0; y < 27; y++) for (let x = 48; x < 96; x++) b.data.set([220, 220, 220, 255], (y * 96 + x) * 4);   // a bright block in the upper right quarter
  const d = compare(a, b);
  check('a block in one quarter is a quarter of the pixels', Math.abs(d.share - 0.25) < 1e-9, String(d.share));
  check('and the map shows where it is', d.map[0] === `${'.'.repeat(24)}${'#'.repeat(24)}` && d.map[26] === '.'.repeat(48), `${d.map[0]} / ${d.map[26]}`);
  check('a faint difference is not counted', compare(a, solid(96, 54, 90)).share === 0);
  check('facts of a flat frame', facts(a).mean === 60 && facts(a).colours === 1 && facts(b).colours === 2);
  let threw = false;
  try { compare(a, solid(10, 10, 0)); } catch { threw = true; }
  check('frames of two sizes are refused', threw);
  check('which names count', isMesaSoftware('ANGLE (Mesa, llvmpipe (LLVM 20.1.2 256 bits), OpenGL 4.5)') && isMesaSoftware('ANGLE (Mesa, Vulkan 1.3 (llvmpipe), lavapipe)') && !isMesaSoftware('ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device), SwiftShader driver)') && !isMesaSoftware('no WebGL 2'));
  console.log(`gl-try self-test: ${n} checks, ${bad} failed`);
  return bad ? 1 : 0;
}

async function main(argv) {
  const opt = (name, d) => { const i = argv.indexOf(name); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
  if (argv.includes('--self-test')) return selfTest();
  const dir = opt('--dir'), out = opt('--out');
  if (!dir || !out) { console.error('usage: node tools/flash/gl-try.mjs --dir <web export> --out <folder> [--scenario collapse] [--skip 59] | --self-test'); return 2; }
  const scenario = opt('--scenario', 'collapse'), skip = Number(opt('--skip', 59));
  mkdirSync(out, { recursive: true });
  const server = await serve(dir);
  const url = `http://127.0.0.1:${server.address().port}/index.html?${WORDS}`;
  // written line by line: a route that hangs ends the whole run at the launcher's time limit, and what was read before it stays
  const result = join(out, 'result.txt');
  writeFileSync(result, '');
  const say = (m) => { appendFileSync(result, `${m}\n`); console.log(m); };
  say(`gl-try: ${scenario}, reduced, ${WIDTH}x${HEIGHT}, ${skip} ticks skipped then one drawn`);
  let reference = null, kept = null;
  for (const v of VARIANTS) {
    const file = join(out, `${v.id}.png`);
    const r = await still(v, url, file, scenario, skip);
    if (r.error) { say(`${v.id}: NO FRAME (${r.error}); renderer reported: ${r.renderer || 'none'}`); continue; }
    const fr = W.decodePng(readFileSync(file));
    const f = facts(fr);
    say(`${v.id}: renderer ${r.renderer}; tick ${r.tick}; ${r.seconds} s; mean brightness ${f.mean.toFixed(1)}, ${f.colours} colours`);
    if (v.id === 'swiftshader') { reference = fr; continue; }
    if (!reference) { say(`${v.id}: nothing to compare with (SwiftShader gave no frame)`); } else {
      const c = compare(reference, fr);
      say(`${v.id}: ${(100 * c.share).toFixed(1)}% of the frame differs from SwiftShader's (by more than 40 of 255); map, top to bottom:`);
      for (const l of c.map) say(`  |${l}|`);
    }
    if (!kept && isMesaSoftware(r.renderer)) { kept = v.id; copyFileSync(file, join(out, 'keep.png')); }
  }
  server.close();
  say(kept ? `kept: the still of ${kept}` : 'kept: NO still (no route reached a Mesa software renderer)');
  // the try itself fails only when it could not even draw the reference: "no route works" is a result
  return reference ? 0 : 1;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) process.exit(await main(process.argv.slice(2)));
