// Accessibility's capture driver (2026-12-02): loads the web export of the game once through Tools' guarded launcher (tools/machine/browser.mjs, so every guard stays: time limit, below-normal
// priority, CPU cap, tidy profile), plays a short script of key presses with real browser key events, and saves a picture wherever the script says so. It starts no browser of its own.
//
//   node docs/accessibility/tools/drive-capture.mjs --dir <built site> --out <folder> --session a11y --query "sky=noon" --seq "w:90000,s:menu,k:Enter,w:1500,s:setup" [--preset ui | --width 1280 --height 720] [--time-limit 900]
//
// The script (--seq) is comma-separated steps: w:<ms> wait; k:<Key> a key press (Enter, Escape, ArrowDown, ArrowUp, ArrowLeft, ArrowRight, Tab, Space, KeyA...KeyZ, Digit0...Digit9), each followed by
// a short pause; s:<name> a picture, <out>/<name>.png. One capture at a time per session: run it, wait for it to end, then run the next.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { Cdp, launchBrowser, serve, browserExe } from '../../../tools/machine/browser.mjs';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const DIR = opt('--dir'), OUT = opt('--out'), SEQ = opt('--seq', ''), QUERY = opt('--query', '');
if (!DIR || !OUT) { console.error('usage: --dir <built site> --out <folder> --seq "w:1000,k:Enter,s:name" [--query "sky=noon"] [--session a11y]'); process.exit(2); }
const WIDTH = Number(opt('--width', opt('--preset', '') === 'ui' ? 1280 : 1280)), HEIGHT = Number(opt('--height', opt('--preset', '') === 'ui' ? 800 : 720));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const VK = { Enter: 13, Escape: 27, Tab: 9, Space: 32, ArrowLeft: 37, ArrowUp: 38, ArrowRight: 39, ArrowDown: 40 };
const keyInfo = (name) => {
  if (name in VK) return { key: name === 'Space' ? ' ' : name, code: name, vk: VK[name], text: name === 'Enter' ? '\r' : (name === 'Space' ? ' ' : undefined) };
  if (/^Key[A-Z]$/.test(name)) return { key: name.slice(3).toLowerCase(), code: name, vk: name.charCodeAt(3), text: name.slice(3).toLowerCase() };
  if (/^Digit[0-9]$/.test(name)) return { key: name.slice(5), code: name, vk: name.charCodeAt(5), text: name.slice(5) };
  throw new Error('unknown key ' + name);
};
const server = await serve(DIR, {});
const url = `http://127.0.0.1:${server.address().port}/index.html${QUERY ? '?' + QUERY : ''}`;
let b, page, code = 0;
try {
  b = await launchBrowser({ exe: browserExe('chrome'), session: opt('--session', 'a11y'), purpose: 'drive', timeoutS: Number(opt('--time-limit', 900)), cpuPercent: 25, log: (m) => console.log(`[drive] ${m}`),
    flags: [`--window-size=${WIDTH},${HEIGHT}`] });
  page = await Cdp.open(b.target.webSocketDebuggerUrl);
  await page.send('Page.enable');
  await page.send('Emulation.setDeviceMetricsOverride', { width: WIDTH, height: HEIGHT, deviceScaleFactor: 1, mobile: false });
  await page.send('Page.navigate', { url });
  console.log(`[drive] ${url}`);
  mkdirSync(resolve(OUT), { recursive: true });
  for (const step of SEQ.split(',').filter(Boolean)) {
    if (Date.now() > b.deadlineMs) throw new Error('the time limit passed');
    const [kind, arg] = [step.slice(0, step.indexOf(':')), step.slice(step.indexOf(':') + 1)];
    if (kind === 'w') await sleep(Number(arg));
    else if (kind === 'k') {
      const k = keyInfo(arg);
      await page.eval("document.querySelector('canvas') && document.querySelector('canvas').focus()", false).catch(() => {});
      await page.send('Input.dispatchKeyEvent', { type: 'keyDown', key: k.key, code: k.code, windowsVirtualKeyCode: k.vk, nativeVirtualKeyCode: k.vk, text: k.text });
      await sleep(80);
      await page.send('Input.dispatchKeyEvent', { type: 'keyUp', key: k.key, code: k.code, windowsVirtualKeyCode: k.vk, nativeVirtualKeyCode: k.vk });
      await sleep(700);
    } else if (kind === 's') {
      const r = await page.send('Page.captureScreenshot', { format: 'png', fromSurface: true });
      writeFileSync(join(OUT, `${arg}.png`), Buffer.from(r.data, 'base64'));
      console.log(`[drive] wrote ${arg}.png`);
    } else throw new Error('unknown step ' + step);
  }
} catch (e) { console.error(`[drive] FAILED: ${e.message}`); code = 1; }
finally { if (page) page.close(); if (b) await b.close(); server.close(); }
process.exit(code);
