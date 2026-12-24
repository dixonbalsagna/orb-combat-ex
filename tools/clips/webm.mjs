// The clip kit's WebM step (docs/tools/clips.md, "Held pictures"): records prepared frames with the browser's own recorder (webm.html), then reads the file and refuses one that held a picture.
// The recorder runs in real time, so a stall (its own start, or a busy PC) leaves one picture on screen for a second or more, and whoever watches reads it as the game freezing.
import { copyFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { serve } from '../machine/browser.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export const HELD_FRAMES = 3;     // a gap of more than this many of the clip's own frames is a held picture
export const LEAST_SHARE = 0.95;  // and at least this share of the frames must be in the file
export const TRIES = 3;

/** When each picture of a WebM is shown, in milliseconds, in order. Reads only what the browser's recorder writes (Segment, Info, Cluster, BlockGroup, SimpleBlock, Block). */
export function pictureTimes(buf) {
  const times = [], master = new Set([0x18538067, 0x1549a966, 0x1f43b675, 0xa0]);
  let at = 0, cluster = 0, scale = 1;   // scale: milliseconds a tick (TimecodeScale in nanoseconds, default 1 ms)
  const vint = (keepMarker) => {
    const first = buf[at];
    let len = 1, mask = 0x80;
    while (len <= 8 && !(first & mask)) { mask >>= 1; len++; }
    let v = keepMarker ? first : first & (mask - 1);
    for (let k = 1; k < len; k++) v = v * 256 + buf[at + k];
    at += len;
    return v;
  };
  const uint = (size) => { let v = 0; for (let k = 0; k < size; k++) v = v * 256 + buf[at + k]; return v; };
  while (at < buf.length - 2) {
    const id = vint(true), size = vint(false);
    if (master.has(id)) continue;   // step inside: the recorder writes unknown sizes here
    if (id === 0x2ad7b1) scale = uint(size) / 1e6;
    else if (id === 0xe7) cluster = uint(size);
    else if (id === 0xa3 || id === 0xa1) {
      const start = at;
      vint(false);   // the track number
      if (at + 2 <= buf.length) times.push((cluster + buf.readInt16BE(at)) * scale);
      at = start;
    }
    at += size;
  }
  return times.sort((a, b) => a - b);
}

/** Whether a recording of `count` frames at `fps` holds them all without stopping: { ok, pictures, holds: [{ at, ms }], why }. */
export function judgePictures(times, { fps, count }) {
  const frame = 1000 / fps, limit = HELD_FRAMES * frame, holds = [], why = [];
  let prev = 0;
  for (const t of times) { if (t - prev > limit) holds.push({ at: Math.round(prev), ms: Math.round(t - prev) }); prev = t; }
  if (holds.length) why.push(`a picture is held ${holds.map((h) => `${(h.ms / 1000).toFixed(1)} s at ${(h.at / 1000).toFixed(1)} s`).join(', ')}`);
  if (times.length < Math.ceil(count * LEAST_SHARE)) why.push(`${times.length} of ${count} pictures are in the file`);
  if (times.length && prev < (count - 1) * frame - limit) why.push(`it ends at ${(prev / 1000).toFixed(1)} s of ${(count * frame / 1000).toFixed(1)} s`);
  return { ok: why.length === 0, pictures: times.length, holds, why: why.join('; ') };
}

/** Records preparedDir's numbered pictures (.jpg) into `out` on a page of the guarded browser. Tries again when a picture was held; after TRIES, writes nothing and throws. */
export async function recordWebm(page, preparedDir, { fps, out, log = () => {}, tries = TRIES }) {
  const names = readdirSync(preparedDir).filter((n) => n.endsWith('.jpg')).sort();
  writeFileSync(join(preparedDir, 'frames.json'), JSON.stringify({ fps, frames: names }));
  copyFileSync(join(HERE, 'webm.html'), join(preparedDir, 'webm.html'));
  rmSync(out, { force: true });   // a failed recording must not leave an older file looking like the new one
  const server = await serve(resolve(preparedDir));
  try {
    let verdict = null;
    for (let go = 1; go <= tries; go++) {
      await page.eval('window.__webmDone = false').catch(() => null);
      await page.send('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/webm.html?try=${go}` });
      const deadline = Date.now() + (names.length / fps + 90) * 1000;
      let done = false;
      while (Date.now() < deadline && !done) { await sleep(500); done = await page.eval('Boolean(window.__webmDone)').catch(() => false); }
      const err = await page.eval('window.__webmError || null').catch(() => null);
      if (!done || err) throw new Error(`the browser's recorder did not finish: ${err || 'timed out'}`);
      const file = Buffer.from(await page.eval('window.__webm'), 'base64');
      verdict = judgePictures(pictureTimes(file), { fps, count: names.length });
      if (verdict.ok) { writeFileSync(out, file); return { frames: names.length, pictures: verdict.pictures, tries: go }; }
      log(`${out}: try ${go} of ${tries} held: ${verdict.why}`);
    }
    throw new Error(`the recording held a picture on all ${tries} tries (${verdict.why}); no file written. Record again when the PC is quieter.`);
  } finally { server.close(); }
}
