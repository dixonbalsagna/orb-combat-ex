// A FROZEN COPY, used only by ../patch-count.mjs: this file as Tools' patches 1 to 5 left it (on 5a8d825e9; Legal's "patch 5" count). Not the ordinary analyser: no gate reads it. Do not edit it in place.
// The frame analyser for WCAG 2.2 success criterion 2.3.1 (three flashes or below threshold), as Legal states it in docs/legal/photosensitivity-note.md and its RL-116 addendum
// (W3C's Understanding page for 2.3.1). Dependency-free (Node built-ins only: zlib for PNG). It reads a sequence of frames (one per tick, so 60 a second) and reports, for the
// general flash and the red flash, the most flashes in any one second. It is NOT a recognised analyser (Harding / PEAT): docs/tools/flash-check.md says what it can and cannot claim.
//
// The reading of the standard (every number is a parameter, so a different reading is one option):
//   luminance   WCAG relative luminance of each pixel: the 8-bit sRGB values are gamma-decoded (c/255 <= 0.04045 ? c/12.92 : ((c+0.055)/1.055)^2.4), then
//               L = 0.2126 R + 0.7152 G + 0.0722 B (0 to 1)
//   general     a pair of opposing changes in relative luminance of 0.10 or more (of a maximum of 1.0) where the darker state is below 0.80, per pixel
//   red         a pair of opposing transitions where one state is a saturated red (R/(R+G+B) >= 0.8) and the two states differ by more than 0.2 in CIE 1976 u'v' chromaticity,
//               per pixel. "Saturated red" is taken on the stored (sRGB) values or on the linear ones, whichever is red (the more conservative of two readings of the text)
//   area        a change counts only if, in one 341 x 256 window at 1024 x 768 (the standard's estimate of a 10-degree field; scaled to the frame: a third of its width and of
//               its height), at least a quarter of the window's pixels change together, the window slid to every position (an integral image over the changed-pixel mask).
//               At 1024 x 768 that is 25% of 87,296 = 21,824 pixels. A fade that takes several frames is one change: the pixels that turn the same way on consecutive frames are
//               pooled before the window is tried
//   count       flashes = opposing changes / 2 in any window of one second (fps frames); more than 3 fails the standard. OUR gate is 2.5 (RL-119): `pass` means the worst
//               second is 2.5 or below, `passStandard` that it is 3 or below
// A CHANGE HAS A BOUNDED MEMORY (so the result cannot depend on where a clip starts): a pixel's up change happens on the frame it first stands `lumDelta` above its lowest value
// of the last `memory` frames (one second by default), a down change on the frame it first stands that far below its highest value of those frames. Nothing older than that
// window is remembered, so the changes counted on a frame depend only on the frames from `memory` before it, and the first `memory` frames of a clip count no change (the warm-up).
// A swing that takes longer than the memory is not a change; a fade shorter than it is one change.
// THE STRICTER CROSS-CHECK (Legal, RL-120): the same analysis again with a memory of two seconds, so a swell of up to two seconds followed by a fall is a pair. It is our own sensitivity
// check (Legal, RL-327), not a rule of a published method. A fixed two-second memory stays start-independent (its warm-up is two seconds); a rule that followed a pixel from one
// reversal to the next however long that took could not be, since its reference would be whatever the clip's first reversal was.
// THE COMBINED RULE (RL-120): FAIL when the worst second is over 3 on the primary reading, with the area threshold 15% lower, or on the stricter cross-check (general or red);
// OVER GATE when the primary reading is over 2.5 and nothing is over 3; PASS otherwise.
// THREE READINGS OF EVERY NUMBER (2026-12-23; Legal RL-513, RL-515, RL-516). The count above is the OLD one. It takes on each frame only the direction (brighter or darker) that more
// of the whole picture takes, so a flash in one part of the picture goes uncounted while a bigger part changes the other way. The NEW one (class PixelCount) counts each pixel's own opposing
// changes and then asks whether, in one area window, at least the threshold's pixels each made that many in the same second; it also takes the changes measured from each pixel's last turning
// point (WindowDetector.turn, WindowRedDetector.turn), which the old detector misses after something very bright and in a red fade. It needs the same pixels to flash. The THIRD is
// Accessibility's place-by-place count, in ITS OWN FILE (PLACES_FILE below), called from here and not copied: a newer file is used as it stands, and every report says which version counted
// (`places.version`, a hash of the file). It is asked of each window position on its own, so it sees a flash that moves. Every number is reported each way (`flashesOld`, `flashesNew`,
// `flashesPlaces`, `combined.old`, `.new`, `.places`); `flashes` and the verdict take the WORST of the three, also after the mend is proved (`decide: 'worse'`; `decide: 'new'` is for
// study and gates nothing). A figure of the third is folded into the section (general or red) of the colour it was found in. `events`, `worstSecond`, `marginal` and `windowByTick`
// describe the OLD reading's changes.
'use strict';
const zlib = require('zlib');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');


const DEFAULTS = {
  fps: 60,
  memory: null,          // frames a pixel remembers (null: one second, `fps`): the warm-up before any change is counted
  crossMemory: null,     // the stricter cross-check's memory (null: two seconds, 2 x `fps`; 0: no cross-check)
  lumDelta: 0.10,        // general flash: the change, of a maximum of 1.0
  darkBelow: 0.80,       // general flash: the darker state must be below this relative luminance
  redShare: 0.80,        // red flash: R/(R+G+B) at or above this is a saturated red
  redSpace: 'either',    // 'stored', 'linear' or 'either': which values the saturated-red share is taken on
  redUv: 0.20,           // red flash: the two states must differ by more than this in CIE 1976 u'v'
  windowW: 341 / 1024,   // the area window, as a fraction of the frame's width ...
  windowH: 256 / 768,    // ... and of its height (341 x 256 at 1024 x 768)
  areaShare: 0.25,       // the share of the window's pixels that must change together
  levels: [0.85, 1, 1.15],   // the area threshold times each of these is tried too, to say how much of a count is the threshold's edge (the middle one is the reading)
  poolMin: 0.002,        // a frame joins a same-direction run when at least this share of the frame turned that way on it
  maxFlashes: 3,         // the standard's limit: more than this in any second fails the standard
  gate: 2.5,             // OUR gate (Legal, RL-119): the check is a proxy with unmeasured error, so the worst second must be this or below
  dipArea: 0.40,         // a dip: a down change over this share of the whole frame ...
  decide: 'worse',       // which readings `flashes` and the verdict take: 'worse', the worst of old, new and the place count (what gates: RL-516), or 'new' alone (for study)
  placesFile: null,      // the place count's file (null: the environment's ORB_FLASH_PLACES, else PLACES_FILE)
  windowOf: null,        // { w, h } of the whole screen when the frames are a part of it (a split screen's half): the area window stays a share of the screen, not of the part
};

// ------------------------------------------------------------------ the third count
const PLACES_FILE = path.join(__dirname, '..', '..', '..', 'docs', 'accessibility', 'tools', 'flash_places.cjs');

/**
 * Accessibility's place-by-place count of the same frames. Its file is asked for `places(W, get, count, { fps, share, lower })` and answers { window, threshold, primary, lower, stricter }, each
 * { flashes, fromTick, x, y, colour }. It is handed this module with the window made the SCREEN's (so a half of a split screen is judged like the whole), and it decodes the frames again.
 * A missing or broken file is an error: a reading with two numbers must not pass as one with three.
 */
function placeCount(o, get, count, f0, sw, sh) {
  const file = path.resolve(o.placesFile || process.env.ORB_FLASH_PLACES || PLACES_FILE);
  let text;
  try { text = fs.readFileSync(file, 'utf8'); } catch (e) { throw new Error(`the place count (the third number) is missing: ${file}`); }
  const version = crypto.createHash('sha1').update(text.replace(/\r\n/g, '\n')).digest('hex').slice(0, 10);
  const view = { ...module.exports, DEFAULTS: { ...o, windowW: Math.min(1, sw / f0.w), windowH: Math.min(1, sh / f0.h) } };
  const out = require(file).places(view, get, count, { fps: o.fps, share: o.areaShare, lower: o.levels[0] });
  const figure = (x) => (x ? { ...x, flashes: x.flashes } : null);
  if (!out || !out.primary || typeof out.primary.flashes !== 'number' || !out.lower) throw new Error(`the place count at ${file} did not answer in the shape expected`);
  return { file: path.basename(file), version, window: out.window, threshold: out.threshold, primary: figure(out.primary), lower: figure(out.lower), stricter: figure(out.stricter) };
}

// ------------------------------------------------------------------ PNG
function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}

/** Decodes an 8-bit, non-interlaced PNG of colour type 0, 2, 3, 4 or 6 to { w, h, data } (RGBA, 4 bytes a pixel). */
function decodePng(buf) {
  if (buf.length < 8 || buf.readUInt32BE(0) !== 0x89504e47) throw new Error('not a PNG');
  let off = 8, w = 0, h = 0, depth = 0, ctype = 0, inter = 0;
  const idat = [];
  let plte = null, trns = null;
  while (off + 8 <= buf.length) {
    const len = buf.readUInt32BE(off), type = buf.toString('latin1', off + 4, off + 8);
    const body = buf.subarray(off + 8, off + 8 + len);
    if (type === 'IHDR') { w = body.readUInt32BE(0); h = body.readUInt32BE(4); depth = body[8]; ctype = body[9]; inter = body[12]; }
    else if (type === 'PLTE') plte = body;
    else if (type === 'tRNS') trns = body;
    else if (type === 'IDAT') idat.push(body);
    else if (type === 'IEND') break;
    off += 12 + len;
  }
  if (depth !== 8 || inter !== 0) throw new Error(`unsupported PNG (bit depth ${depth}, interlace ${inter}); 8-bit non-interlaced only`);
  const ch = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[ctype];
  if (!ch) throw new Error(`unsupported PNG colour type ${ctype}`);
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const stride = w * ch;
  const px = Buffer.alloc(h * stride);
  for (let y = 0; y < h; y++) {
    const ft = raw[y * (stride + 1)];
    const src = y * (stride + 1) + 1, dst = y * stride;
    for (let x = 0; x < stride; x++) {
      const a = x >= ch ? px[dst + x - ch] : 0;
      const b = y > 0 ? px[dst - stride + x] : 0;
      const c = x >= ch && y > 0 ? px[dst - stride + x - ch] : 0;
      const v = raw[src + x];
      px[dst + x] = (ft === 0 ? v : ft === 1 ? v + a : ft === 2 ? v + b : ft === 3 ? v + ((a + b) >> 1) : ft === 4 ? v + paeth(a, b, c) : (() => { throw new Error(`bad PNG filter ${ft}`); })()) & 255;
    }
  }
  const data = new Uint8Array(w * h * 4);
  for (let i = 0; i < w * h; i++) {
    let r, g, b, a = 255;
    if (ctype === 6) { r = px[i * 4]; g = px[i * 4 + 1]; b = px[i * 4 + 2]; a = px[i * 4 + 3]; }
    else if (ctype === 2) { r = px[i * 3]; g = px[i * 3 + 1]; b = px[i * 3 + 2]; }
    else if (ctype === 0) { r = g = b = px[i]; }
    else if (ctype === 4) { r = g = b = px[i * 2]; a = px[i * 2 + 1]; }
    else { const k = px[i]; r = plte[k * 3]; g = plte[k * 3 + 1]; b = plte[k * 3 + 2]; if (trns && k < trns.length) a = trns[k]; }
    data[i * 4] = r; data[i * 4 + 1] = g; data[i * 4 + 2] = b; data[i * 4 + 3] = a;
  }
  return { w, h, data };
}

/** Encodes RGBA to a PNG (used by the self-test to make frames; also handy for a tool that wants to save one). */
function encodePng(w, h, rgba) {
  const stride = w * 4;
  const raw = Buffer.alloc(h * (stride + 1));
  for (let y = 0; y < h; y++) { raw[y * (stride + 1)] = 0; Buffer.from(rgba.buffer, rgba.byteOffset + y * stride, stride).copy(raw, y * (stride + 1) + 1); }
  const crcTable = [];
  for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; crcTable[n] = c >>> 0; }
  const crc = (b) => { let c = 0xffffffff; for (const x of b) c = crcTable[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const chunk = (t, body) => { const o = Buffer.alloc(12 + body.length); o.writeUInt32BE(body.length, 0); o.write(t, 4, 'latin1'); body.copy(o, 8); o.writeUInt32BE(crc(o.subarray(4, 8 + body.length)), 8 + body.length); return o; };
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}



// ------------------------------------------------------------------ the measures
const LIN = new Float64Array(256);
for (let i = 0; i < 256; i++) { const c = i / 255; LIN[i] = c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }

/** WCAG relative luminance of an 8-bit sRGB pixel (gamma-decoded), 0..1. */
function relLum(r, g, b) { return 0.2126 * LIN[r] + 0.7152 * LIN[g] + 0.0722 * LIN[b]; }

const WHITE_UV = [0.19784, 0.46834];   // D65: the chromaticity given to a pixel with no light at all

/** CIE 1976 u', v' of an 8-bit sRGB pixel. */
function uv(r, g, b) {
  const R = LIN[r], G = LIN[g], B = LIN[b];
  const X = 0.4124 * R + 0.3576 * G + 0.1805 * B, Y = 0.2126 * R + 0.7152 * G + 0.0722 * B, Z = 0.0193 * R + 0.1192 * G + 0.9505 * B;
  const d = X + 15 * Y + 3 * Z;
  return d < 1e-12 ? WHITE_UV : [4 * X / d, 9 * Y / d];
}

/** Whether a pixel is a saturated red: R/(R+G+B) >= share, on the stored values, the linear ones, or either. */
function isSatRed(r, g, b, share, space) {
  if (space !== 'linear') { const s = r + g + b; if (s > 0 && r / s >= share) return true; if (space === 'stored') return false; }
  const R = LIN[r], G = LIN[g], B = LIN[b], s = R + G + B;
  return s > 0 && R / s >= share;
}

/**
 * Per-pixel change detector with a bounded memory. push(values) takes one value per pixel and returns { up, down }: how many pixels began a change on this frame, and fills
 * this.upMask / this.downMask (1 for those pixels). A pixel is "up" on a frame when it stands `delta` or more above its lowest value of the last `H` frames (and that lowest
 * value is below `dark`), "down" when it stands `delta` or more below its highest value of those frames (and is itself below `dark`); a change begins on the frame the state turns on.
 * Nothing older than H frames matters, so the changes of a frame depend only on the H + 1 frames up to it; the first H frames report none (the warm-up).
 */
class WindowDetector {
  // `turns` (2026-12-23): also report the changes measured from the pixel's last turning point, in turnUpMask / turnDownMask (the new reading takes both; see push).
  constructor(n, delta, dark, H, turns = false) {
    this.n = n; this.delta = delta; this.dark = dark; this.H = H; this.k = 0;
    this.buf = new Float32Array(n * H).fill(NaN);
    this.min = new Float32Array(n); this.max = new Float32Array(n);
    this.minAge = new Int32Array(n); this.maxAge = new Int32Array(n);
    this.upOn = new Uint8Array(n); this.downOn = new Uint8Array(n);
    this.upMask = new Uint8Array(n); this.downMask = new Uint8Array(n);
    this.turns = turns && {
      lo: new Float32Array(n), hi: new Float32Array(n), loAge: new Int32Array(n), hiAge: new Int32Array(n), dir: new Int8Array(n), at: new Int32Array(n),
      upMask: new Uint8Array(n), downMask: new Uint8Array(n),
    };
  }
  /**
   * The turning-point changes of frame k (kept beside the window changes, which it does not alter). The window rule compares a pixel with the highest and lowest of the last second, so
   * after something very bright a darker flicker stays "below that" all second long and only its rises turn anything on (and the reverse after something very dark). Here the reference is
   * the extreme since the pixel's LAST change: down when it stands `delta` below its highest since then, up when `delta` above its lowest, one way then the other. Never further back than
   * H frames, and a pixel with no change for H frames starts again, so nothing older than the memory is remembered.
   */
  turn(i, x, k) {
    const { delta, dark, H, min, max, minAge, maxAge, turns: t } = this;
    const { lo, hi, loAge, hiAge, dir, at } = t;
    if (k === 0) { lo[i] = x; hi[i] = x; loAge[i] = 0; hiAge[i] = 0; return; }
    if (dir[i] && k - at[i] >= H) dir[i] = 0;
    // an age reaches H only when the last change is older than that, and then the window's own extreme (already brought up to this frame) is the answer
    if (x <= lo[i]) { lo[i] = x; loAge[i] = 0; }
    else if (++loAge[i] >= H) { lo[i] = min[i]; loAge[i] = minAge[i]; }
    if (x >= hi[i]) { hi[i] = x; hiAge[i] = 0; }
    else if (++hiAge[i] >= H) { hi[i] = max[i]; hiAge[i] = maxAge[i]; }
    let u = dir[i] !== 1 && x - lo[i] >= delta && lo[i] < dark;
    let d = dir[i] !== -1 && hi[i] - x >= delta && x < dark;
    if (u && d) { if (loAge[i] < hiAge[i]) d = false; else u = false; }   // no change yet and both ways open: it came from the nearer extreme
    if (!u && !d) return;
    dir[i] = u ? 1 : -1; at[i] = k; lo[i] = x; hi[i] = x; loAge[i] = 0; hiAge[i] = 0;
    if (k >= H) (u ? t.upMask : t.downMask)[i] = 1;
  }
  push(v) {
    const { n, delta, dark, H, buf, min, max, minAge, maxAge, upOn, downOn, upMask, downMask, turns } = this;
    const slot = this.k % H, base = slot * n;
    const first = this.k === 0, report = this.k >= H;
    upMask.fill(0); downMask.fill(0);
    if (turns) { turns.upMask.fill(0); turns.downMask.fill(0); }
    let up = 0, down = 0;
    for (let i = 0; i < n; i++) {
      const x = v[i];
      buf[base + i] = x;
      if (first) { min[i] = x; max[i] = x; minAge[i] = 0; maxAge[i] = 0; }
      else {
        if (x <= min[i]) { min[i] = x; minAge[i] = 0; }
        else if (++minAge[i] >= H) { let m = x, a = 0; for (let s = 0; s < H; s++) { const b = buf[s * n + i]; if (b < m) { m = b; a = (slot - s + H) % H; } } min[i] = m; minAge[i] = a; }
        if (x >= max[i]) { max[i] = x; maxAge[i] = 0; }
        else if (++maxAge[i] >= H) { let m = x, a = 0; for (let s = 0; s < H; s++) { const b = buf[s * n + i]; if (b > m) { m = b; a = (slot - s + H) % H; } } max[i] = m; maxAge[i] = a; }
      }
      const u = x - min[i] >= delta && min[i] < dark ? 1 : 0;
      const d = max[i] - x >= delta && x < dark ? 1 : 0;
      if (report) {
        if (u && !upOn[i]) { up++; upMask[i] = 1; }
        if (d && !downOn[i]) { down++; downMask[i] = 1; }
      }
      upOn[i] = u; downOn[i] = d;
      if (turns) this.turn(i, x, this.k);   // after the window's extremes: it borrows them
    }
    this.k++;
    return { up, down };
  }
}

/**
 * The red counterpart: a pixel goes "into red" on the frame it is a saturated red and the last frame of the last H that was not one differs from it by more than `uvDelta` in
 * CIE 1976 u'v', and "out of red" on the frame it is not and the last saturated red of those frames differs that much; a transition begins on the frame the state turns on. The same
 * bounded memory, the same warm-up, the same interface as WindowDetector (the masks are the pixels that went into red and out of it on this frame).
 */
class WindowRedDetector {
  // `turns` (2026-12-23): also report the transitions measured from the reddest, or least red, state since the pixel's last transition (turnUpMask / turnDownMask; see turn).
  constructor(n, o, H, turns = false) {
    this.n = n; this.o = o; this.H = H; this.k = 0;
    this.satAge = new Int32Array(n).fill(1 << 20); this.satRgb = new Int32Array(n);
    this.nonAge = new Int32Array(n).fill(1 << 20); this.nonRgb = new Int32Array(n);
    this.upOn = new Uint8Array(n); this.downOn = new Uint8Array(n);
    this.upMask = new Uint8Array(n); this.downMask = new Uint8Array(n);
    this.turns = turns && {
      // the reddest saturated red and the least red other colour since the last transition: packed rgb, its u', and the frame it was seen on (-1: none)
      satRgb: new Int32Array(n), satU: new Float32Array(n), satAt: new Int32Array(n).fill(-1),
      nonRgb: new Int32Array(n), nonU: new Float32Array(n), nonAt: new Int32Array(n).fill(-1),
      dir: new Int8Array(n), at: new Int32Array(n), upMask: new Uint8Array(n), downMask: new Uint8Array(n),
      // u'v' of the colours met, kept by colour (65536 slots), so a picture that does not change costs nothing to convert
      key: new Int32Array(65536).fill(-1), ku: new Float64Array(65536), kv: new Float64Array(65536),
    };
  }
  /** The slot holding u'v' of a packed rgb. */
  slotOf(q) {
    const t = this.turns, h = Math.imul(q, 0x9e3779b1) >>> 16;
    if (t.key[h] !== q) { const u = uv(q >> 16, (q >> 8) & 255, q & 255); t.key[h] = q; t.ku[h] = u[0]; t.kv[h] = u[1]; }
    return h;
  }
  /**
   * The turning-point transitions of frame k. The window rule compares with the LAST frame of the other state, which in a fade is the nearest colour to this one: a red that fades out passes
   * through dull reds that are within `redUv` of the grey after them, and no transition is seen. Here the other state is the reddest red (or the least red colour) since the last
   * transition, no older than H frames.
   */
  turn(i, r, g, b, sat, k) {
    const { H, o, turns: t } = this;
    const q = (r << 16) | (g << 8) | b;
    const at = this.slotOf(q), cu = t.ku[at], cv = t.kv[at], near = Math.fround(cu);
    if (t.dir[i] && k - t.at[i] >= H) t.dir[i] = 0;
    const rgb = sat ? t.satRgb : t.nonRgb, uu = sat ? t.satU : t.nonU, seen = sat ? t.satAt : t.nonAt;
    const otherRgb = sat ? t.nonRgb : t.satRgb, otherAt = sat ? t.nonAt : t.satAt;
    if (seen[i] < 0 || k - seen[i] >= H || (sat ? near >= uu[i] : near <= uu[i])) { rgb[i] = q; uu[i] = cu; seen[i] = k; }
    const way = sat ? 1 : -1;
    if (t.dir[i] === way || otherAt[i] < 0 || k - otherAt[i] >= H) return;
    const e = this.slotOf(otherRgb[i]);
    if (!(Math.hypot(cu - t.ku[e], cv - t.kv[e]) > o.redUv)) return;
    t.dir[i] = way; t.at[i] = k; rgb[i] = q; uu[i] = cu; seen[i] = k; otherAt[i] = -1;
    if (k >= H) (sat ? t.upMask : t.downMask)[i] = 1;
  }
  push(d) {
    const { n, o, H, satAge, satRgb, nonAge, nonRgb, upOn, downOn, upMask, downMask, turns } = this;
    const report = this.k >= H;
    upMask.fill(0); downMask.fill(0);
    if (turns) { turns.upMask.fill(0); turns.downMask.fill(0); }
    let up = 0, down = 0;
    for (let i = 0, p = 0; i < n; i++, p += 4) {
      const r = d[p], g = d[p + 1], b = d[p + 2];
      const sat = isSatRed(r, g, b, o.redShare, o.redSpace);
      if (turns) this.turn(i, r, g, b, sat, this.k);
      satAge[i]++; nonAge[i]++;
      let u = 0, dn = 0;
      if (sat) {
        if (nonAge[i] < H) { const q = nonRgb[i]; const a = uv(r, g, b), e = uv(q >> 16, (q >> 8) & 255, q & 255); if (Math.hypot(a[0] - e[0], a[1] - e[1]) > o.redUv) u = 1; }
        satAge[i] = 0; satRgb[i] = (r << 16) | (g << 8) | b;
      } else {
        if (satAge[i] < H) { const q = satRgb[i]; const a = uv(r, g, b), e = uv(q >> 16, (q >> 8) & 255, q & 255); if (Math.hypot(a[0] - e[0], a[1] - e[1]) > o.redUv) dn = 1; }
        nonAge[i] = 0; nonRgb[i] = (r << 16) | (g << 8) | b;
      }
      if (report) {
        if (u && !upOn[i]) { up++; upMask[i] = 1; }
        if (dn && !downOn[i]) { down++; downMask[i] = 1; }
      }
      upOn[i] = u; downOn[i] = dn;
    }
    this.k++;
    return { up, down };
  }
}

/** The most pixels of a 0/1 mask inside any ww x wh window of a w x h frame (an integral image: one pass to build, one to slide). */
function maxWindow(mask, w, h, ww, wh, sat) {
  const W1 = w + 1;
  for (let y = 0; y < h; y++) {
    let row = 0;
    for (let x = 0; x < w; x++) { row += mask[y * w + x]; sat[(y + 1) * W1 + x + 1] = sat[y * W1 + x + 1] + row; }
  }
  let best = 0;
  for (let y = wh; y <= h; y++) for (let x = ww; x <= w; x++) {
    const s = sat[y * W1 + x] - sat[(y - wh) * W1 + x] - sat[y * W1 + x - ww] + sat[(y - wh) * W1 + x - ww];
    if (s > best) best = s;
  }
  return best;
}

/**
 * Counts the flashes in a list of signed events [{ f: frame, s: +1 | -1 }] (only those over the area test): same-sign neighbours merge into one change, then the most
 * opposing changes in any window of `fps` frames is halved.
 */
function worstWindow(events, fps) {
  const ch = [];
  for (const e of events) { if (ch.length && ch[ch.length - 1].s === e.s) continue; ch.push({ f: e.f, s: e.s, ev: e }); }
  let worst = 0, at = -1, from = 0, to = -1;
  for (let i = 0, j = 0; i < ch.length; i++) {
    if (j < i) j = i;
    while (j + 1 < ch.length && ch[j + 1].f < ch[i].f + fps) j++;
    const n = j - i + 1;
    if (n / 2 > worst) { worst = n / 2; at = ch[i].f; from = i; to = j; }
  }
  return { flashes: worst, atFrame: at, changes: ch.length, inWorst: at < 0 ? [] : ch.slice(from, to + 1).map((c) => c.ev) };
}

/**
 * Pools one detector's masks: a direction's pixels are pooled over consecutive frames that turned that way (a fade is one change; a run ends when the other direction dominates
 * a frame, so a fast alternation is many changes), and a pooled change counts, for each level of the area threshold, from the first frame some window holds that many pixels.
 * Returns the events of every level (events[li]) and, for each, the largest window its run reached.
 */
class Pool {
  constructor(n, w, h, ww, wh, thr, poolMin, levels) {
    this.n = n; this.w = w; this.h = h; this.ww = ww; this.wh = wh; this.thr = thr; this.poolMin = poolMin; this.levels = levels;
    this.acc = { up: new Uint8Array(n), down: new Uint8Array(n) };
    this.run = { up: null, down: null };
    this.sat = new Int32Array((w + 1) * (h + 1));
    this.events = levels.map(() => []); this.best = 0; this.bestAt = -1; this.bestDirPx = 0; this.series = new Map();
    this.last = 'down';   // the direction that led the last frame with any change: a tie goes to the other one (CD-09, 2026-11-13)
  }
  push(k, det, counts) {
    // A tie between the two directions (equal regions strobing in counter-phase) goes to the direction opposite to the last frame's, so each frame is a change the other way and the strobe is counted, as either region alone is;
    // the old rule gave every tie to 'up': one endless run and a reading of about 0.5 for a strobe that reads 10 alone (CD-09, audit/2026-11-07 finding K-01).
    const dom = counts.up > counts.down ? 'up' : counts.down > counts.up ? 'down' : (this.last === 'up' ? 'down' : 'up');
    if (counts.up + counts.down > 0) this.last = dom;
    for (const dir of ['up', 'down']) {
      const cnt = dir === dom ? counts[dir] : 0, mask = dir === 'up' ? det.upMask : det.downMask, acc = this.acc[dir];
      if (cnt >= this.poolMin * this.n) {
        if (!this.run[dir]) { acc.fill(0); this.run[dir] = { size: 0, max: 0, fired: this.levels.map(() => null) }; }
        const run = this.run[dir];
        for (let i = 0; i < this.n; i++) if (mask[i]) { if (!acc[i]) run.size++; acc[i] = 1; }
        if (run.size > this.bestDirPx) this.bestDirPx = run.size;
        if (run.size >= Math.ceil(this.levels[0] * this.thr / 8)) {
          const wmax = maxWindow(acc, this.w, this.h, this.ww, this.wh, this.sat);
          if (wmax > run.max) run.max = wmax;
          if (wmax > this.best) { this.best = wmax; this.bestAt = k; }
          this.series.set(k, Math.max(this.series.get(k) || 0, wmax));
          this.levels.forEach((lv, li) => {
            if (run.fired[li] === null && wmax >= lv * this.thr) { const ev = { f: k, s: dir === 'up' ? 1 : -1, size: run.size, window: wmax, run }; run.fired[li] = ev; this.events[li].push(ev); }
          });
        }
      } else this.run[dir] = null;
    }
  }
}

/**
 * The NEW count: each point's own opposing changes (see the header). A change is one the old detector sees, or one measured from the point's last turning point.
 *   1 Every frame, each changed point's sequence is kept: a change counts as one only when it goes the other way from the point's change before it, or a second or more has passed.
 *   2 A change counts when it was made TOGETHER with enough others: the points that changed either way on the same frame, or the same way within the last `TOGETHER` frames, fill the
 *     lowest level's threshold in some area window, and it lies in that window. So a flash that comes on, or goes, over a few frames is one. The points of the last few frames count so
 *     only in a window where at least twice as many went that way as went the other: a moving pattern, which brightens about as much as it darkens, does not group itself this way.
 *   3 A change and its reverse count together: when either was made with enough others, both count. So a flash that comes on at once and leaves slowly, or the other way about, is one.
 *   4 A second's reading is the largest number of counted changes that a window's threshold of points each made. Flashes are half of that.
 */
class PixelCount {
  constructor(n, w, h, ww, wh, thr, fps, levels) {
    this.n = n; this.w = w; this.h = h; this.ww = ww; this.wh = wh; this.thr = thr; this.levels = levels;
    this.span = Math.max(1, Math.round(fps));
    this.count = new Uint16Array(n); this.hist = new Int32Array(this.span + 2);   // counted changes of each point within the last span frames, and how many points hold each count
    this.ring = Array.from({ length: this.span }, () => []); this.ringAt = new Int32Array(this.span).fill(-1);   // the points counted for each frame of the second
    this.lastSign = new Int8Array(n); this.lastAt = new Int32Array(n);          // each point's latest change
    this.mask = new Uint8Array(n); this.sat = new Int32Array((w + 1) * (h + 1));
    this.best = levels.map(() => 0); this.bestAt = levels.map(() => -1);       // the most changes, and the first frame of that second
  }
  /** Counts point i's change of frame `at` (no older than a second). */
  add(k, i, at) {
    if (k - at >= this.span) return false;
    const slot = at % this.span;
    if (this.ringAt[slot] !== at) { this.ringAt[slot] = at; this.ring[slot].length = 0; }
    this.ring[slot].push(i);
    const c = this.count[i];
    if (c > 0) this.hist[c]--;
    this.hist[c + 1]++; this.count[i] = c + 1;
    return true;
  }
  push(k, det, turns) {
    const { n, span, count, hist, ring, ringAt, lastSign, lastAt, mask } = this;
    const slot = k % span;
    if (ringAt[slot] === k - span) {   // the changes of frame k - span leave the second
      for (const i of ring[slot]) { const c = count[i]; hist[c]--; if (c > 1) hist[c - 1]++; count[i] = c - 1; }
      ring[slot].length = 0; ringAt[slot] = -1;
    }
    // every change that reverses the point's last one counts. Nothing is asked about the others on the same frame: two areas whose flashes overlap in time add up whichever way each goes, however many
    // frames apart they start and however slowly they come on (RL-518), and a condition of that kind has twice hidden a real flash
    let added = false;
    for (let i = 0; i < n; i++) {
      const u = det.upMask[i] | (turns ? turns.upMask[i] : 0), d = det.downMask[i] | (turns ? turns.downMask[i] : 0);
      if (!u && !d) continue;
      const last = lastSign[i];
      const sign = u && d ? (last === 1 ? -1 : 1) : u ? 1 : -1;
      if (sign === last && k - lastAt[i] < span) continue;     // the same way again: still the one change
      lastSign[i] = sign; lastAt[i] = k;
      if (this.add(k, i, k)) added = true;
    }
    if (!added) return;
    const seen = new Map();   // m -> the most points with m or more changes inside one window
    this.levels.forEach((lv, li) => {
      const want = lv * this.thr;
      for (;;) {
        const m = this.best[li] + 1;
        if (m > span) break;
        let total = 0;
        for (let c = m; c <= span; c++) total += hist[c];
        if (total < want) break;
        let most = seen.get(m);
        if (most === undefined) {
          for (let i = 0; i < n; i++) mask[i] = count[i] >= m ? 1 : 0;
          most = maxWindow(mask, this.w, this.h, this.ww, this.wh, this.sat);
          seen.set(m, most);
        }
        if (most < want) break;
        this.best[li] = m;
        let first = k;
        for (let t = 0; t < span; t++) if (ringAt[t] > k - span && ringAt[t] < first) first = ringAt[t];
        this.bestAt[li] = first;
      }
    });
  }
  /** The flashes of level li. */
  flashes(li) { return this.best[li] / 2; }
  /** The first frame of that second. */
  from(li) { return this.bestAt[li]; }
}

/**
 * Analyses frames: an array of { w, h, data } (RGBA) or a function (i) => frame with opts.count. Returns { frames, general, red, dips, pass, ... }. `pass` means the worst second
 * is within our gate, `passStandard` within the standard's 3; neither is a clearance. general.levels says what the worst second reads when the area threshold is 15% lower and
 * 15% higher, and general.marginal how many of the changes in the worst second are within 15% above the threshold (the margin the gate is meant to cover).
 */
function analyse(frames, opts = {}) {
  const o = Object.assign({}, DEFAULTS, opts);
  const get = typeof frames === 'function' ? frames : (i) => frames[i];
  const count = typeof frames === 'function' ? o.count : frames.length;
  const H = Math.max(2, Math.round(o.memory || o.fps));
  if (!count || count <= H + 1) throw new Error(`need more than ${H + 1} frames (the first ${H} are the warm-up and count no change)`);
  const f0 = get(0);
  const n = f0.w * f0.h;
  const screen = o.windowOf || f0;
  const sw = Math.max(1, Math.round(screen.w * o.windowW)), sh = Math.max(1, Math.round(screen.h * o.windowH));
  const thr = Math.ceil(o.areaShare * sw * sh);                 // of the screen's window, also when the frames are a part of the screen
  const ww = Math.min(f0.w, sw), wh = Math.min(f0.h, sh);
  if (o.decide !== 'worse' && o.decide !== 'new') throw new Error(`decide is 'worse' or 'new', not ${o.decide}`);
  const dg = new WindowDetector(n, o.lumDelta, o.darkBelow, H, true);
  const dr = new WindowRedDetector(n, o, H, true);
  const pg = new Pool(n, f0.w, f0.h, ww, wh, thr, o.poolMin, o.levels), pr = new Pool(n, f0.w, f0.h, ww, wh, thr, o.poolMin, o.levels);
  const H2 = o.crossMemory === 0 ? 0 : Math.max(H + 1, Math.round(o.crossMemory || 2 * o.fps));
  const crossOn = H2 > 0 && count > H2 + 1;
  const dg2 = crossOn ? new WindowDetector(n, o.lumDelta, o.darkBelow, H2, true) : null;
  const dr2 = crossOn ? new WindowRedDetector(n, o, H2, true) : null;
  const pg2 = crossOn ? new Pool(n, f0.w, f0.h, ww, wh, thr, o.poolMin, [1]) : null, pr2 = crossOn ? new Pool(n, f0.w, f0.h, ww, wh, thr, o.poolMin, [1]) : null;
  const counter = (levels) => new PixelCount(n, f0.w, f0.h, ww, wh, thr, o.fps, levels);
  const ng = counter(o.levels), nr = counter(o.levels);
  const ng2 = crossOn ? counter([1]) : null, nr2 = crossOn ? counter([1]) : null;
  const lum = new Float32Array(n);
  const means = new Float64Array(count);
  // The smooth-motion set-aside (RL-327; motion-setaside.js): only when asked for, and it counts for no gate. It reads every frame once to measure the motion, then rewrites the general masks below.
  let aside = null;
  if (o.setAside) {
    aside = o.setAside({ w: f0.w, h: f0.h, frames: count, memories: crossOn ? [H, H2] : [H], delta: o.lumDelta, dark: o.darkBelow, window: [ww, wh], Detector: WindowDetector });
    for (let k = 0; k < count; k++) {
      const d = get(k).data;
      for (let i = 0, p = 0; i < n; i++, p += 4) lum[i] = relLum(d[p], d[p + 1], d[p + 2]);
      aside.measure(k, lum);
    }
    aside.finish();
  }
  const general = (k, det, slot) => { const c = det.push(lum); return aside ? aside.apply(k, lum, det, c, slot) : c; };
  for (let k = 0; k < count; k++) {
    const fr = get(k);
    if (fr.w !== f0.w || fr.h !== f0.h) throw new Error(`frame ${k} is ${fr.w}x${fr.h}, the first is ${f0.w}x${f0.h}`);
    const d = fr.data;
    let sum = 0;
    for (let i = 0, p = 0; i < n; i++, p += 4) { const l = relLum(d[p], d[p + 1], d[p + 2]); lum[i] = l; sum += l; }
    means[k] = sum / n;
    const cg = general(k, dg, 0);
    pg.push(k, dg, cg); ng.push(k, dg, aside ? null : dg.turns);   // under the set-aside (which counts for no gate) the new count takes only the changes the set-aside has been over
    const cr = dr.push(d);
    pr.push(k, dr, cr); nr.push(k, dr, dr.turns);
    if (crossOn) {
      const cg2 = general(k, dg2, 1);
      pg2.push(k, dg2, cg2); ng2.push(k, dg2, aside ? null : dg2.turns);
      const cr2 = dr2.push(d);
      pr2.push(k, dr2, cr2); nr2.push(k, dr2, dr2.turns);
    }
  }
  const mid = o.levels.indexOf(1) >= 0 ? o.levels.indexOf(1) : Math.floor(o.levels.length / 2);
  const per = (pool) => pool.events.map((evs) => worstWindow(evs, o.fps));
  const gl = per(pg), rl = per(pr);
  const g = gl[mid], r = rl[mid];
  const evView = (e) => ({ tick: e.f + 1, sign: e.s, windowPx: e.window, runMaxPx: e.run.max, runMaxOfThreshold: e.run.max / thr, marginal: e.run.max < o.levels[o.levels.length - 1] * thr, pooledPx: e.size });
  // dips: a general down change over `dipArea` of the whole frame; depth = the frame's mean luminance before it and its lowest within 8 frames after
  const dips = pg.events[mid].filter((e) => e.s === -1 && e.size >= o.dipArea * n).map((e) => {
    let min = means[e.f];
    for (let j = e.f; j < Math.min(count, e.f + 8); j++) min = Math.min(min, means[j]);
    const before = means[Math.max(0, e.f - 1)];
    return { frame: e.f, tick: e.f + 1, areaOfFrame: e.size / n, meanBefore: before, meanMin: min, drop: before - min };
  });
  const gaps = dips.slice(1).map((d, i) => d.frame - dips[i].frame);
  const decided = (was, now) => (o.decide === 'new' ? now : Math.max(was, now));
  const byLevel = (values) => Object.fromEntries(o.levels.map((x, li) => [String(x), values[li]]));
  // both numbers of one section, the one that decides, and where it starts (the old reading's second unless the new one is what decides)
  const both = (w, px, li) => {
    const flashes = decided(w.flashes, px.flashes(li)), fromNew = flashes !== w.flashes;
    const atFrame = fromNew ? px.bestAt[li] : w.atFrame;
    return { flashes, flashesOld: w.flashes, flashesNew: px.flashes(li), atFrame, atTick: atFrame + 1 };
  };
  const section = (pool, lv, w, px) => ({
    events: pool.events[mid].map(evView), ...both(w, px, mid), qualifyingChanges: w.changes,
    ...(mid > 0 ? { eventsLower: pool.events[0].map(evView) } : {}),   // what the lower area threshold counts, so a failure of that run alone can be placed (events.mjs)
    levels: byLevel(lv.map((x, li) => decided(x.flashes, px.flashes(li)))), levelsOld: byLevel(lv.map((x) => x.flashes)), levelsNew: byLevel(o.levels.map((x, li) => px.flashes(li))),
    flashesIfThresholdLower: decided(lv[0].flashes, px.flashes(0)), flashesIfThresholdHigher: decided(lv[lv.length - 1].flashes, px.flashes(o.levels.length - 1)),
    worstSecond: w.inWorst.map(evView), marginal: w.inWorst.filter((e) => e.run.max < o.levels[o.levels.length - 1] * thr).length,
    largestWindowPx: pool.best, largestWindowOfThreshold: pool.best / thr, largestChangePx: pool.bestDirPx, largestChangeOfFrame: pool.bestDirPx / n, largestAtFrame: pool.bestAt,
    windowByTick: Object.fromEntries([...pool.series].map(([f, v]) => [f + 1, v])),
  });
  const gs = section(pg, gl, g, ng), rs = section(pr, rl, r, nr);
  // the third count (not under the set-aside, which counts for no gate)
  const place = aside ? null : placeCount(o, get, count, f0, sw, sh);
  const cg2 = crossOn ? worstWindow(pg2.events[0], o.fps) : null, cr2 = crossOn ? worstWindow(pr2.events[0], o.fps) : null;
  const cross = crossOn ? { memoryFrames: H2, warmupFrames: H2, general: { ...cg2, ...both(cg2, ng2, 0) }, red: { ...cr2, ...both(cr2, nr2, 0) } } : null;
  if (place) {
    // each of the third count's figures goes into the section of the colour it was found in, so every number that is read out is the worst of the three
    const into = (figure, set) => { if (!figure || !figure.flashes) return; const s = figure.colour === 'red' ? set.red : set.general; if (o.decide !== 'new' && figure.flashes > s.flashes) { s.flashes = figure.flashes; if (figure.fromTick) { s.atFrame = figure.fromTick - 1; s.atTick = figure.fromTick; } } };
    for (const s of [gs, rs]) { s.flashesPlaces = null; }
    (place.primary.colour === 'red' ? rs : gs).flashesPlaces = place.primary.flashes;
    into(place.primary, { general: gs, red: rs });
    const low = { general: { flashes: gs.flashesIfThresholdLower }, red: { flashes: rs.flashesIfThresholdLower } };
    into({ ...place.lower, fromTick: null }, low);
    for (const [s, x, key] of [[gs, low.general, 'general'], [rs, low.red, 'red']]) { s.flashesIfThresholdLower = x.flashes; s.levels[String(o.levels[0])] = x.flashes; }
    if (cross) into(place.stricter, cross);
  }
  const val = (a, b, key = 'flashes') => Math.max(a[key], b[key]);
  // the four numbers one way ('Old' or 'New'), as the combined rule takes them
  const readingOf = (way) => ({
    primary: val(gs, rs, 'flashes' + way),
    lower: Math.max(gs['levels' + way][String(o.levels[0])], rs['levels' + way][String(o.levels[0])]),
    higher: Math.max(gs['levels' + way][String(o.levels[o.levels.length - 1])], rs['levels' + way][String(o.levels[o.levels.length - 1])]),
    stricter: cross ? val(cross.general, cross.red, 'flashes' + way) : null,
  });
  const old = readingOf('Old'), now = readingOf('New');
  const places = place ? { primary: place.primary.flashes, lower: place.lower.flashes, higher: null, stricter: place.stricter ? place.stricter.flashes : null } : null;
  const primary = val(gs, rs), lower = Math.max(gs.flashesIfThresholdLower, rs.flashesIfThresholdLower), higher = Math.max(gs.flashesIfThresholdHigher, rs.flashesIfThresholdHigher);
  const stricter = cross ? val(cross.general, cross.red) : null;
  const reasons = [];
  if (primary > o.maxFlashes) reasons.push(`the primary reading counts ${primary} (over ${o.maxFlashes})`);
  if (lower > o.maxFlashes) reasons.push(`with the area threshold 15% lower it counts ${lower} (over ${o.maxFlashes})`);
  if (stricter !== null && stricter > o.maxFlashes) reasons.push(`with a ${H2}-frame memory it counts ${stricter} (over ${o.maxFlashes})`);
  const verdict = reasons.length ? 'FAIL' : primary > o.gate ? 'OVER GATE' : 'PASS';
  if (verdict === 'OVER GATE') reasons.push(`the primary reading counts ${primary} (over our gate of ${o.gate})`);
  const combined = { verdict, reasons, primary, lower, higher, stricter, old, new: now, places, decide: o.decide, stricterAtTick: cross ? (cross.general.flashes >= cross.red.flashes ? cross.general.atTick : cross.red.atTick) : null, crossChecked: crossOn };
  const crossView = (c, pool) => ({ flashes: c.flashes, flashesOld: c.flashesOld, flashesNew: c.flashesNew, atTick: c.atTick, qualifyingChanges: c.changes, events: pool.events[0].map(evView) });
  return {
    cross: cross && { memoryFrames: H2, warmupFrames: H2, general: crossView(cross.general, pg2), red: crossView(cross.red, pr2) },
    combined,
    places: place,
    frames: count, width: f0.w, height: f0.h, fps: o.fps, memoryFrames: H, warmupFrames: H, windowPx: [ww, wh], thresholdPx: thr, thresholdOfWindow: o.areaShare,
    general: gs, red: rs,
    dips: { list: dips, shortestGapFrames: gaps.length ? Math.min(...gaps) : null },
    ...(aside ? { setAside: aside.report() } : {}),
    pass: verdict === 'PASS',
    passStandard: gs.flashes <= o.maxFlashes && rs.flashes <= o.maxFlashes,
    params: o,
  };
}

module.exports = { DEFAULTS, decodePng, encodePng, relLum, uv, isSatRed, WindowDetector, WindowRedDetector, PixelCount, maxWindow, worstWindow, analyse };
