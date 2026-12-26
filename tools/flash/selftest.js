// Self-test of the flash analysers: synthetic frames with a known answer, and a log with a known answer. CI runs it; it needs no build and no browser.
//   node tools/flash/selftest.js
'use strict';
const zlib = require('zlib');
const W = require('./wcag.js');
const L = require('./check-log.js');

let failed = 0, ran = 0;
function check(name, ok, extra) { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } }

const WID = 96, HEI = 72;   // 4:3, so the area threshold is the same fraction as at 1024x768 (0.111)

/** A frame: bg everywhere, fg inside the rectangle (x0,y0,x1,y1) in fractions of the frame (or the whole frame). */
function frame(bg, fg, rect) {
  const data = new Uint8Array(WID * HEI * 4);
  for (let y = 0; y < HEI; y++) for (let x = 0; x < WID; x++) {
    const inside = rect && x >= rect[0] * WID && x < rect[2] * WID && y >= rect[1] * HEI && y < rect[3] * HEI;
    const c = inside ? fg : bg;
    const p = (y * WID + x) * 4;
    data[p] = c[0]; data[p + 1] = c[1]; data[p + 2] = c[2]; data[p + 3] = 255;
  }
  return { w: WID, h: HEI, data };
}

/** `seconds` of frames (60 a second) alternating every `half` frames: the whole frame between a and b, or with `rect` only that rectangle between a and b on a steady a. */
function strobe(a, b, half, seconds, rect) {
  const states = rect ? [frame(a, a, rect), frame(a, b, rect)] : [frame(a, a), frame(b, b)];
  const out = [];
  for (let i = 0; i < Math.round(60 * seconds); i++) out.push(states[Math.floor(i / half) % 2]);
  return out;
}

const BLACK = [0, 0, 0], WHITE = [255, 255, 255], GREY = [128, 128, 128];
const run = (frames, o) => W.analyse(frames, o);

// ---- luminance and the PNG codec
check('relative luminance of white is 1', Math.abs(W.relLum(255, 255, 255) - 1) < 1e-9);
check('relative luminance of black is 0', W.relLum(0, 0, 0) === 0);
check('relative luminance of mid grey (sRGB 128) is 0.2159', Math.abs(W.relLum(128, 128, 128) - 0.2159) < 5e-4, String(W.relLum(128, 128, 128)));
check('(200,0,0) is a saturated red and (110,110,110) is not', W.isSatRed(200, 0, 0, 0.8, 'either') && !W.isSatRed(110, 110, 110, 0.8, 'either'));
check('a dark red (200,30,30) is a saturated red on the linear values only, so "either" takes it and "stored" does not', W.isSatRed(200, 30, 30, 0.8, 'either') && !W.isSatRed(200, 30, 30, 0.8, 'stored'));
check('uv of white is the D65 point (0.1978, 0.4683)', Math.abs(W.uv(255, 255, 255)[0] - 0.1978) < 5e-4 && Math.abs(W.uv(255, 255, 255)[1] - 0.4683) < 5e-4, JSON.stringify(W.uv(255, 255, 255)));
check('uv of black is given the white point (no light has no chromaticity)', W.uv(0, 0, 0)[0] === W.uv(255, 255, 255)[0] || Math.abs(W.uv(0, 0, 0)[0] - 0.19784) < 1e-9);
{
  const f = frame(BLACK, WHITE, [0, 0, 0.5, 1]);
  const back = W.decodePng(W.encodePng(f.w, f.h, f.data));
  check('a PNG written and read back is the same frame', back.w === f.w && back.h === f.h && Buffer.compare(Buffer.from(back.data), Buffer.from(f.data)) === 0);
}
{
  // every PNG row filter (sub, up, average, paeth), written here and read by the decoder
  const f = frame(BLACK, [200, 90, 30], [0.2, 0.2, 0.8, 0.8]);
  const stride = f.w * 4, rows = [];
  for (let y = 0; y < f.h; y++) {
    const ft = 1 + (y % 4);
    const row = Buffer.alloc(stride + 1); row[0] = ft;
    for (let x = 0; x < stride; x++) {
      const cur = f.data[y * stride + x];
      const a = x >= 4 ? f.data[y * stride + x - 4] : 0, b = y > 0 ? f.data[(y - 1) * stride + x] : 0, c = x >= 4 && y > 0 ? f.data[(y - 1) * stride + x - 4] : 0;
      const pr = ft === 1 ? a : ft === 2 ? b : ft === 3 ? (a + b) >> 1 : (() => { const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c); return pa <= pb && pa <= pc ? a : pb <= pc ? b : c; })();
      row[1 + x] = (cur - pr) & 255;
    }
    rows.push(row);
  }
  const png = W.encodePng(f.w, f.h, f.data);
  // swap the IDAT for the filtered rows: rebuild the file with the same chunks but this payload
  const idatAt = png.indexOf('IDAT') - 4;
  const idatLen = png.readUInt32BE(idatAt);
  const z = zlib.deflateSync(Buffer.concat(rows));
  const head = png.subarray(0, idatAt), tail = png.subarray(idatAt + 12 + idatLen);
  const chunk = Buffer.alloc(12 + z.length);
  chunk.writeUInt32BE(z.length, 0); chunk.write('IDAT', 4, 'latin1'); z.copy(chunk, 8);
  chunk.writeUInt32BE(0, 8 + z.length);   // the decoder does not check the CRC
  const back = W.decodePng(Buffer.concat([head, chunk, tail]));
  check('a PNG with sub, up, average and paeth rows decodes to the same frame', Buffer.compare(Buffer.from(back.data), Buffer.from(f.data)) === 0);
}

// ---- the general flash
const full3 = run(strobe(BLACK, WHITE, 10, 3));
check('a full-frame black/white strobe at 3 a second is 3 flashes: within the standard, over our gate of 2.5', full3.general.flashes === 3 && full3.passStandard && !full3.pass);
check('a strobe of 5 changes a second (2.5 flashes) is at our gate and passes it', run(strobe(BLACK, WHITE, 12, 3)).general.flashes === 2.5 && run(strobe(BLACK, WHITE, 12, 3)).pass);
check('the gate is a parameter: gate 3 passes the 3-a-second strobe', run(strobe(BLACK, WHITE, 10, 3), { gate: 3 }).pass);
const full4 = run(strobe(BLACK, WHITE, 7.5, 3));
check('the same strobe at 4 a second is 4 flashes and fails', full4.general.flashes >= 4 && !full4.pass, JSON.stringify(full4.general));
check('a full-frame strobe at 10 a second fails', !run(strobe(BLACK, WHITE, 3, 2)).pass);
{
  // the frame here is 96 x 72, so the window is 32 x 24 = 768 px and a quarter of it is 192 px (2.78% of the frame)
  const r = run(strobe(BLACK, WHITE, 3, 2, [0.0, 0.0, 0.12, 0.12]));   // 12 x 9 = 108 px: well under a quarter of the window (192)
  check('a 1.6% corner strobing 10 a second is well under a quarter of a window and passes', r.pass && r.general.flashes === 0 && r.thresholdPx === 192, JSON.stringify([r.general, r.thresholdPx]));
  const e = run(strobe(BLACK, WHITE, 3, 2, [0.0, 0.0, 0.15, 0.15]));   // 15 x 11 = 165 px: under the threshold but within 15% of it
  check('a corner of 165 px (192 is the threshold) reads 0 on the primary reading but 10 with the threshold 15% lower, and FAILS by the combined rule', e.general.flashes === 0 && e.combined.lower === 10 && e.combined.verdict === 'FAIL' && !e.pass, JSON.stringify(e.combined));
}
{
  const r = run(strobe(BLACK, WHITE, 3, 2, [0.0, 0.0, 0.2, 0.2]));    // 20 x 15 = 300 px: over it
  check('a 4.3% corner strobing 10 a second is over a quarter of a window and fails', !r.pass && r.general.flashes > 3, JSON.stringify(r.general));
}
check('a 9% corner strobing 10 a second fails (it passed under the lenient total-area reading)', !run(strobe(BLACK, WHITE, 3, 2, [0.0, 0.0, 0.3, 0.3])).pass);
{
  // the window is slid, and only one window counts: two blobs far apart, each under the threshold, pass; the same pixels together fail
  const two = (n) => {
    const st = [], a = frame(BLACK, BLACK), b = frame(BLACK, BLACK);
    for (let y = 0; y < HEI; y++) for (let x = 0; x < WID; x++) { const in1 = x < 0.12 * WID && y < 0.12 * HEI, in2 = x >= 0.88 * WID && y >= 0.88 * HEI; if (in1 || in2) { const p = (y * WID + x) * 4; b.data[p] = b.data[p + 1] = b.data[p + 2] = 255; } }
    for (let i = 0; i < n; i++) st.push(Math.floor(i / 3) % 2 ? b : a);
    return st;
  };
  const r = run(two(120));
  check('two 1.6% blobs at opposite corners (3.2% together) strobing 10 a second pass: no one window holds a quarter of its pixels', r.pass && r.general.flashes === 0, JSON.stringify(r.general));
  // a thin strip across the whole frame: 0.9 x 0.05 of it is 4.5% of the frame, over the lenient total but only 15% of any window
  const strip = run(strobe(BLACK, WHITE, 3, 2, [0.05, 0.45, 0.95, 0.5]));
  check('a thin strip across the frame (4.5% of it, 15% of a window) strobing 10 a second passes under the window test', strip.pass && strip.general.flashes === 0, JSON.stringify(strip.general));
}
check('a swing of 0.08 (under the 10% step) at 10 a second passes', run(strobe([128, 128, 128], [140, 140, 140], 3, 2)).general.flashes === 0);
check('a swing between two states both at or above 0.80 passes', run(strobe([235, 235, 235], [255, 255, 255], 3, 2)).pass);
check('the same swing from just below 0.80 fails (darker state under it)', !run(strobe([225, 225, 225], [255, 255, 255], 3, 2)).pass);

// ---- counter-phase (CD-09, 2026-11-13; audit/2026-11-07 findings K-01 and K-02): two equal regions strobing against each other. The old per-frame rule gave every tie between the two directions to "up", so such a strobe
// was one endless run and read 0.5 (a pass) where either region alone reads 10. This case fails on that code.
{
  const halves = (l, r) => {
    const data = new Uint8Array(WID * HEI * 4);
    for (let y = 0; y < HEI; y++) for (let x = 0; x < WID; x++) { const c = x < WID / 2 ? l : r, p = (y * WID + x) * 4; data[p] = c[0]; data[p + 1] = c[1]; data[p + 2] = c[2]; data[p + 3] = 255; }
    return { w: WID, h: HEI, data };
  };
  const counter = (half, seconds) => { const s = [halves(WHITE, BLACK), halves(BLACK, WHITE)], out = []; for (let i = 0; i < Math.round(60 * seconds); i++) out.push(s[Math.floor(i / half) % 2]); return out; };
  const alone = (half, seconds) => strobe(BLACK, WHITE, half, seconds, [0, 0, 0.5, 1]);   // the left half alone, the right half steady
  for (const half of [3, 5, 10]) {
    const cp = run(counter(half, 3)), one = run(alone(half, 3));
    check(`two equal halves strobing in counter-phase every ${half} frames read as either half alone (${one.general.flashes} a second)`, cp.general.flashes === one.general.flashes && cp.general.flashes > 0.5, `counter-phase ${cp.general.flashes}, alone ${one.general.flashes}`);
  }
  check('counter-phase at 10 a second fails the gate (it passed with a reading of 0.5)', !run(counter(3, 3)).pass);
  check('counter-phase at 2.5 a second passes, as the same half alone does', run(counter(12, 3)).pass && run(alone(12, 3)).pass);
}
{
  // slow ramps: black to white over 30 frames and back, twice, are one change each: 4 changes in 2 seconds
  const fr = [];
  for (let i = 0; i < 120; i++) { const t = i % 60; const v = Math.round(255 * (t < 30 ? t / 29 : (59 - t) / 29)); fr.push(frame([v, v, v], [v, v, v])); }
  const r = run(fr);
  check('a slow ramp up and down (30 frames each) is a pass', r.pass && r.general.flashes <= 1, JSON.stringify(r.general));
}
check('a still image has no flashes', run(new Array(90).fill(0).map(() => frame(GREY, GREY))).general.flashes === 0);
check('a clip no longer than the warm-up is refused (a second of memory, nothing counted in it)', (() => { try { run(new Array(60).fill(0).map(() => frame(GREY, GREY))); return false; } catch (e) { return /warm-up/.test(e.message); } })());
check('the flashes are counted in any one second, not over the whole clip: 3 a second for 10 seconds is within the standard', run(strobe(BLACK, WHITE, 10, 10)).passStandard);
{
  // 3 flashes in the first second then a pause then 3 more in the next: a window of one second never holds more than 3
  const fr = [];
  for (let i = 0; i < 240; i++) fr.push(i < 60 ? [frame(BLACK, BLACK), frame(WHITE, WHITE)][Math.floor(i / 10) % 2] : i < 120 ? frame(BLACK, BLACK) : i < 180 ? [frame(BLACK, BLACK), frame(WHITE, WHITE)][Math.floor((i - 120) / 10) % 2] : frame(BLACK, BLACK));
  check('two bursts of 3 flashes a second apart are within the standard', run(fr).passStandard);
}

// ---- the result does not depend on where the clip starts (a pixel's change has a memory of one second and no more)
{
  // a slow decay of 200 frames, then 5-frame strobing: history the old "last extreme" reading carried for ever
  const mk = (n) => { const o = []; for (let i = 0; i < n; i++) { const v = i < 200 ? Math.round(230 - i * 0.9) : (Math.floor((i - 200) / 5) % 2 ? 190 : 90); o.push(frame([v, v, v], [v, v, v])); } return o; };
  const all = mk(320);
  const worstFrom = (s) => run(all.slice(s)).general.flashes;
  check('the worst second is the same whether the clip starts at frame 0, 70, 130 or 190 (the strobe is after all of them)', worstFrom(0) === worstFrom(70) && worstFrom(70) === worstFrom(130) && worstFrom(130) === worstFrom(190), JSON.stringify([worstFrom(0), worstFrom(70), worstFrom(130), worstFrom(190)]));
  // the same signal with a random offset into a long varied clip
  let seed = 7; const rnd = () => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff;
  const varied = []; let v = 120;
  for (let i = 0; i < 400; i++) { v = Math.max(0, Math.min(255, v + (i % 97 < 8 ? (rnd() - 0.5) * 140 : (rnd() - 0.5) * 4))); const g = Math.round(v); varied.push(frame([g, g, g], [g, g, g])); }
  const base = run(varied).general.events.filter((e) => e.tick > 200).map((e) => e.tick + ':' + e.sign).join(' ');
  const cut = run(varied.slice(100)).general.events.filter((e) => e.tick + 100 > 200).map((e) => (e.tick + 100) + ':' + e.sign).join(' ');
  check('the changes counted after frame 200 are the same events whether the clip starts at frame 0 or at frame 100', base === cut, base + ' | ' + cut);
  const lv = run(strobe(BLACK, WHITE, 3, 4)).general;
  check('the report carries the counts with the area threshold 15% lower and higher, and how many changes of the worst second are within 15% of the threshold', typeof lv.flashesIfThresholdLower === 'number' && typeof lv.flashesIfThresholdHigher === 'number' && typeof lv.marginal === 'number' && lv.worstSecond.length > 0);
}

// ---- the stricter cross-check: a two-second memory counts a swell the one-second memory ignores
{
  // luminance as a triangle between 0.30 and 0.50, 150 frames up and 150 down: 0.096 in any second (under 0.10), 0.19 in any two seconds
  const toGrey = (L) => Math.round(255 * (1.055 * Math.pow(L, 1 / 2.4) - 0.055));
  const fr = [];
  for (let i = 0; i < 900; i++) { const ph = i % 300; const L = 0.30 + 0.20 * (ph < 150 ? ph / 150 : (300 - ph) / 150); const g = toGrey(L); fr.push(frame([g, g, g], [g, g, g])); }
  const r = run(fr);
  check('a swell too slow for the one-second memory (0.096 a second) is no change there but is one with the two-second memory', r.general.qualifyingChanges === 0 && r.cross && r.cross.general.qualifyingChanges > 0, JSON.stringify([r.general.qualifyingChanges, r.cross]));
  check('a clip too short for the two-second warm-up has no cross-check and says so', run(strobe(BLACK, WHITE, 10, 2)).combined.crossChecked === false);
}

// ---- the red flash
{
  const r = run(strobe([200, 0, 0], [110, 110, 110], 3, 2));   // luminance steps by 0.03 only; the chromaticity steps by 0.26 in uv and one state is a saturated red
  check('a red to grey strobe at 10 a second is a red flash and not a general flash', r.red.flashes > 3 && r.general.flashes === 0 && !r.pass, JSON.stringify([r.general, r.red]));
}
check('a green to blue strobe at 10 a second is not a red flash (no saturated red)', run(strobe([60, 130, 60], [40, 40, 200], 3, 2)).red.flashes === 0);
check('red to a state 0.15 away in uv is not a red flash (under 0.2)', run(strobe([200, 0, 0], [150, 80, 40], 3, 2)).red.flashes === 0);
check('a grey strobe has no red flash', run(strobe([200, 200, 200], [128, 128, 128], 3, 2)).red.flashes === 0);
check('a slow red pulse (once a second) passes', run(strobe([200, 0, 0], [110, 110, 110], 30, 3)).pass);
check('the red flash is subject to the same area window: a 2.4% corner of it passes', run(strobe([200, 0, 0], [110, 110, 110], 3, 2, [0, 0, 0.15, 0.15])).red.flashes === 0);

// ---- dips
{
  // a whole-frame dip 0.8 -> 0.3 in one frame and back over 4, three times, 20 frames apart: three dips, shortest gap 20 frames
  const fr = [];
  for (let i = 0; i < 200; i++) { const t = (i - 65) % 20; const v = t === 0 ? 90 : t === 1 ? 130 : t === 2 ? 170 : t === 3 ? 210 : 235; const l = i >= 65 && i < 125 ? v : 235; fr.push(frame([l, l, l], [l, l, l])); }
  const r = run(fr);
  check('whole-screen dips are listed with their frame, depth and the gap between them', r.dips.list.length === 3 && r.dips.shortestGapFrames === 20 && r.dips.list[0].tick === 66 && r.dips.list[0].drop > 0.3, JSON.stringify(r.dips));
}

// ---- the parameters are real parameters
check('the frame rate is a parameter: the same 180 frames read as 120 a second hold 6 flashes in a second and fail', run(strobe(BLACK, WHITE, 10, 5), { fps: 120 }).general.flashes === 6);
check('a larger share of the window lets the 4.3% corner through (300 of 768 px is 39%, so 50% passes it)', run(strobe(BLACK, WHITE, 3, 2, [0, 0, 0.2, 0.2]), { areaShare: 0.5 }).pass);
check('a fade over 4 frames is pooled into one change: black to white over 4 frames and back, twice a second, over the whole frame, is 2 flashes a second', run((() => { const o = []; for (let i = 0; i < 120; i++) { const t = (i % 30); const v = t < 4 ? [0, 85, 170, 255][t] : t < 15 ? 255 : t < 19 ? [170, 85, 0, 0][t - 15] : 0; o.push(frame([v, v, v], [v, v, v])); } return o; })()).general.flashes === 2);

// ---- the register log
const row = (now, source, granted, why, inw) => [now, now, source, granted, why, inw];
{
  const good = { scenario: 't', reduced: false, rows: [row(1, 'explosion', true, 'ok', 1), row(20, 'energy', true, 'ok', 2), row(40, 'transform', true, 'ok', 3), row(50, 'block', false, 'cap', 3), row(70, 'explosion', true, 'ok', 3)], cap: 3 };
  const r = L.checkRun(good);
  check('a log with 3 granted in a window passes, and its worst is 3', r.pass && r.worst === 3, JSON.stringify(r));
  const bad = { scenario: 't', reduced: false, rows: [row(1, 'explosion', true, 'ok', 1), row(10, 'energy', true, 'ok', 2), row(20, 'transform', true, 'ok', 3), row(30, 'explosion', true, 'ok', 4)], cap: 3 };
  check('a log with 4 granted in 60 ticks fails (counted from the rows, not from the running figure)', !L.checkRun(bad).pass && L.checkRun(bad).worst === 4);
  const sl = { scenario: 't', reduced: false, rows: [row(1, 'explosion', true, 'ok', 1), row(30, 'explosion', true, 'ok', 2), row(60, 'explosion', true, 'ok', 3), row(61, 'explosion', true, 'ok', 3), row(62, 'explosion', true, 'ok', 3)], cap: 3 };
  check('the window is 60 ticks: grants at 1, 30, 60, 61, 62 put 4 in [30,89] and fail, though no 3 are more than 59 apart from the first', L.checkRun(sl).worst === 4 && !L.checkRun(sl).pass, JSON.stringify(L.checkRun(sl)));
  const edge = { scenario: 't', reduced: false, rows: [row(1, 'explosion', true, 'ok', 1), row(20, 'energy', true, 'ok', 2), row(40, 'transform', true, 'ok', 3), row(61, 'explosion', true, 'ok', 3)], cap: 3 };
  check('a grant exactly 60 ticks after the first is outside its window (the register slides at now - 60)', L.checkRun(edge).pass && L.checkRun(edge).worst === 3);
  const red = { scenario: 't', reduced: false, rows: [row(1, 'explosion', true, 'ok', 1), row(2, 'explosion', false, 'cap', 1)], cap: 3 };
  check('a refused ask is not counted', L.checkRun(red).worst === 1);
  const rd = { scenario: 't', reduced: true, rows: [row(1, 'explosion', true, 'ok', 1), row(30, 'transform', true, 'ok', 2)], cap: 1 };
  check('under reduced flashing two granted in a second fails (the cap is 1)', !L.checkRun(rd).pass && L.checkRun(rd).worst === 2);
  const un = { scenario: 't', reduced: false, rows: [row(1, 'body_hit', true, 'unregulated', 1)], cap: 3 };
  check('an unregulated note counts as a flash (the register does not refuse it)', L.checkRun(un).worst === 1);
  const unk = { scenario: 't', reduced: false, rows: [row(1, 'brand_new_source', true, 'ok', 1)], cap: 3 };
  check('a source the list does not know is reported', L.checkRun(unk).unknownSources.includes('brand_new_source'));
  const full = { scenario: 't', reduced: false, rows: new Array(2400).fill(0).map((_, i) => row(i * 100, 'explosion', true, 'ok', 1)), cap: 3, asked: 2600 };
  check('a log that is full (the register keeps the last 2,400) is reported as truncated', L.checkRun(full).truncated === true);
}


// ---- the clip's mode is UI's Reduce flashing and the calm look (2026-10-17: the option defaults to ON, so "normal" clips were the calm look)
{
  const m = (reduced, rf, calm, motion = false) => ({ scenario: 'blastdummy', seed: 12345, reduced, reduce_flashing: rf, flash_calm: calm, reduced_motion: motion });
  check('a normal run with the option off and the plain look is a normal clip', L.modeProblems([m(false, false, false)]).length === 0);
  check('a reduced run with the option on and the calm look is a reduced clip', L.modeProblems([m(true, true, true)]).length === 0);
  check('a normal run that played the calm look (the option left on) is refused', L.modeProblems([m(false, true, true)]).length === 1);
  check('a normal run with the option off but the calm look on is refused', L.modeProblems([m(false, false, true)]).length === 1);
  check('a reduced run that did not turn the option on is refused', L.modeProblems([m(true, false, false)]).length === 1);
  check('a run that does not report its mode is refused (an older flash_worst.gd)', L.modeProblems([{ scenario: 'x', seed: 1, reduced: false }]).length === 1);
  check('a run that does not say whether Reduced motion was on is refused (Legal RL-541)', L.modeProblems([{ scenario: 'x', seed: 1, reduced: true, reduce_flashing: true, flash_calm: true }]).length === 1);
  check('a normal run with Reduced motion asked for has the calm look and is taken', L.modeProblems([m(false, false, true, true)]).length === 0);
}

// ---- drift: the staging exists twice (tools/flash/flash_worst.gd here, render/tools/flash_capture.gd in Rendering's export), and tick and seed counts live in sources.json too
{
  const fs = require('fs'), path = require('path');
  const root = path.join(__dirname, '..', '..');
  const read = (f) => fs.readFileSync(path.join(root, f), 'utf8').replace(/\r\n/g, '\n');   // either line ending: a patch applied outside a repo writes CRLF, and the function bodies are compared line by line
  const slots = (txt) => {
    const m = txt.match(/const AI_SLOTS: Dictionary = \{([^\n]*)\}/);
    if (!m) return null;
    const o = {};
    for (const x of m[1].matchAll(/"(\w+)":\s*\[(true|false),\s*(true|false)\]/g)) o[x[1]] = [x[2], x[3]].join(',');
    return o;
  };
  const list = (txt) => { const m = txt.match(/const SCENARIOS: Array = \[([^\]]*)\]/); return m ? [...m[1].matchAll(/"(\w+)"/g)].map((x) => x[1]) : null; };
  const mine = read('tools/flash/flash_worst.gd');
  const src = L.loadSources();
  const ids = src.scenarios.map((s) => s.id);
  check('flash_worst.gd has a human or AI slot setting for every scenario of sources.json', ids.every((id) => (slots(mine) || {})[id] !== undefined), JSON.stringify(slots(mine)));
  check('flash_worst.gd reads its scenarios, lengths and seeds from sources.json (no list of its own to drift)', /res:\/\/tools\/flash\/sources\.json/.test(mine) && !/const SEEDS|const TICKS|const SCENARIOS/.test(mine));
  // the AI-match set (Legal's RL-131): the pairings of sources.json name roster fighters, every roster fighter is in at least 5 of the picked matches, and the coverage table (the rolling cycle:
  // which release last captured each pairing) lists every pairing of the roster, uncaptured first. Not one entry for every pair at once: with twelve fighters that is 66 pairings.
  const roster = JSON.parse(read('data/fighters/roster.json'));
  const pairs = [];
  for (let a = 0; a < roster.length; a++) for (let b = a + 1; b < roster.length; b++) pairs.push(roster[a] + ',' + roster[b]);
  const pr = src.pairings || [];
  check('every AI-match entry names two distinct roster fighters, at least 1 seed, and needs the signatures of fighters in it', pr.every((p) => p.slots.length === 2 && p.slots[0] !== p.slots[1] && p.slots.every((s) => roster.includes(s)) && new Set(p.seeds).size >= 1 && p.needSignatures.every((s) => p.slots.includes(s))));
  const perFighter = {};
  for (const p of pr) for (const s of p.slots) perFighter[s] = (perFighter[s] || 0) + new Set(p.seeds).size;
  const thin = roster.filter((f) => (perFighter[f] || 0) < 5);
  check('every roster fighter is in at least 5 of the picked AI matches (re-run tools/flash/pick-seeds.mjs when a fighter joins): ' + (thin.join(', ') || 'none short'), thin.length === 0);
  let hist = {};
  try { hist = JSON.parse(read('tools/flash/seed-history.json')); } catch { /* none */ }
  const miss = pairs.filter((k) => !(k in (hist.coverage || {})));
  check('the coverage table (tools/flash/seed-history.json) lists every pairing of the roster: ' + (miss.join('; ') || 'none missing'), miss.length === 0);
  let theirs = null;
  try { theirs = read('render/tools/flash_capture.gd'); } catch { /* an export without it */ }
  if (theirs) {
    check('Rendering capture hook has the same scenarios as sources.json', JSON.stringify(list(theirs)) === JSON.stringify(ids), JSON.stringify(list(theirs)));
    // VFX's posed scenes (flash_worst.gd POSED) run only when --only names them and are not in sources.json, so Rendering's capture hook has no slot for them
    const posed = [...((mine.match(/const POSED: Array = \[([^\]]*)\]/) || [])[1] || '').matchAll(/"(\w+)"/g)].map((x) => x[1]).filter((k) => !ids.includes(k));
    const played = slots(mine) && Object.fromEntries(Object.entries(slots(mine)).filter(([k]) => !posed.includes(k)));
    check('Rendering\'s capture hook has the same human and AI slots as flash_worst.gd', JSON.stringify(slots(theirs)) === JSON.stringify(played), JSON.stringify([slots(theirs), played]));
    // the scripted presses: the same buttons on the same ticks in both (a layout change that moves a button is made in both; 2026-10-11 the signature became RT + B and the web clips played no signature)
    const presses = (txt) => {
      const m = txt.match(/func _?drive\(sc: String[\s\S]*?\n(?=func |## )/);
      return m ? m[0].split('\n').map((l) => l.replace(/#.*$/, '').trim()).filter((l) => /^(_clash|_btn|_walk|_mash|_signature|_rush|_ready_forms|_stage_collapse|_to_the_city|for f in S\.fighters|f\.ki|S\.fighters\[)/.test(l)) : null;
    };
    const pm = presses(mine), pt = presses(theirs);
    check("Rendering's capture hook presses the same buttons on the same ticks as flash_worst.gd", !!pm && !!pt && JSON.stringify(pm) === JSON.stringify(pt), JSON.stringify([pm && pm.length, pt && pt.length]));
    // the staging of the transform, collapse and ai scenes: the same functions, line for line (only the event tally, which only flash_worst.gd keeps, is left out)
    const fn = (txt, name) => {
      const m = txt.match(new RegExp('func ' + name + '\\([^\\n]*\\n(?:(?:\\t[^\\n]*)?\\n)*'));
      // the two files name their pressed-buttons map differently (`held` here, `_held` in the capture hook): the one name that is allowed to differ
      return m ? m[0].split('\n').map((l) => l.replace(/#.*$/, '').trimEnd().replace(/\b_held\b/g, 'held')).filter((l) => l.trim() && !/events\[/.test(l)) : null;
    };
        // Camera's travel budget switch: the web hook reads the page's `budget=1`, the headless run reads --budget, and both turn on the same rule
    // the opening is set before the match is made, or it changes nothing
    check('both stagings set the scene\'s opening before they start its match', [mine, theirs].every((x) => x.indexOf('\t_stage_opening(sc)\n') > 0 && x.indexOf('\t_stage_opening(sc)\n') < x.indexOf('\tmain.start_match(seed')));
    // a headless finding is shown in the web build with the plain scene: AI against AI, and drive() has no arm for it (2026-12-08: a pair taken with "ai", which stages forms and tiers, showed another match)
    check('the capture hook has a plain AI scene that stages nothing', /const FILM_SCENES: Dictionary = \{[^\n]*"plain": \[true, true\]/.test(theirs) && !theirs.includes('\n\t\t"plain":'));
    check('both stagings set the Reduce flashing option of UI from the mode of the clip (the option defaults to ON; flash-capture-reduce-flashing.patch)', theirs.includes('main.ui_hud.opts["reduce_flashing"] = reduced') && mine.includes('main.ui_hud.opts["reduce_flashing"] = reduced') && theirs.includes('"reduce_flashing": bool(main.ui_hud.opts["reduce_flashing"])'));
    check('the travel budget switch (budget=1 on the web hook, --budget on flash_worst.gd) sets the same rule', /"budget"/.test(theirs) && /set_travel_budget\(true\)/.test(theirs) && /--budget/.test(mine) && /set_travel_budget\(true\)/.test(mine));
    check('neither recorder forces Reduced motion: a clip\'s reduced mode is Reduce flashing alone (Legal RL-541)', ![mine, theirs].some((x) => /force_reduced\s*=/.test(x)));
    check('a named scene plays destruction as the game ships it unless asked (RL-541)', mine.includes('VfxLook.DESTRUCTION_DEFAULT or destruction_asked'));
    check('both recorders turn Reduced motion on only by name (--motion=reduced, the page word motion=reduced) and say what was played', mine.includes('"--motion="') && theirs.includes('_page_kv("motion")') && mine.includes('"reduced_motion"') && theirs.includes('"reduced_motion"'));
    check('the launch hold switch (hold=1 on the web hook, --hold on flash_worst.gd) sets the same rule', /"hold"/.test(theirs) && /set_launch_hold\(true\)/.test(theirs) && /--hold/.test(mine) && /set_launch_hold\(true\)/.test(mine));
    check('the merge-zoom switch (mergezoom=1 on the web hook, --merge-zoom on flash_worst.gd) sets the same rule', theirs.includes('"mergezoom"') && theirs.includes('set_merge_zoom_limit(true)') && /--merge-zoom/.test(mine) && mine.includes('set_merge_zoom_limit(true)'));
    check('the hook reads its page switches from location.search itself (main.parse_args keeps only URL_ARGS, so budget=1 and hold=1 never reached main.args) and reports what it applied', theirs.includes('_page_flag("budget")') && theirs.includes('_page_flag("hold")') && theirs.includes('location.search') && theirs.includes('__flashcap.switches'));
    for (const name of ['_clash', '_to_the_city', '_stage_collapse', '_ready_forms', '_mash', '_signature', '_rush', '_mash_dummy', '_ring', '_launch_ai', '_blast_dummy', '_walk_in', '_apply_variant', '_stage_opening', '_rstick']) {
      const a = fn(mine, name), b = fn(theirs, name);
      check(`Rendering's capture hook stages the same collapse ${name} as flash_worst.gd`, !!a && !!b && JSON.stringify(a) === JSON.stringify(b), JSON.stringify([a && a.length, b && b.length]));
    }
  }
}

// ---- the weighted register (VFX, 2026-10-06): rows carry weight and running sum
{
  const wr = (now, src, granted, why, wgt) => [now, now, src, granted, why, 0, wgt, 0];
  const run = (rows, reduced) => L.checkRun({ scenario: 't', reduced: !!reduced, rows });
  const ok1 = run([wr(1, 'explosion', true, 'ok', 1), wr(20, 'transform', true, 'ok', 1), wr(40, 'body_hit', true, 'ok', 0.17), wr(50, 'block', true, 'ok', 0.03)]);
  check('weights summing to 2.2 in a window pass the budget of 2.5, with two flashes of weight 0.5 or more (cap 3)', ok1.pass && Math.abs(ok1.worstWeight - 2.2) < 1e-9 && ok1.worstBig === 2, JSON.stringify(ok1));
  check('weights summing to 3 in 60 ticks fail the budget even with three flashes (the old count would have passed)', !run([wr(1, 'a', true, 'ok', 1), wr(20, 'b', true, 'ok', 1), wr(40, 'c', true, 'ok', 1)]).pass);
  { const four = run([wr(1, 'a', true, 'ok', 0.5), wr(10, 'b', true, 'ok', 0.5), wr(20, 'c', true, 'ok', 0.5), wr(30, 'd', true, 'ok', 0.5)]); check('four flashes of weight 0.5 or more fail the cap of 3 even under the budget', !four.pass && four.worstBig === 4, JSON.stringify(four)); }
  check('seven small flashes in 60 ticks fail the rate ceiling of 6', !run([1, 5, 10, 15, 20, 25, 30].map((t) => wr(t, 'x', true, 'ok', 0.05))).pass);
  check('six small flashes pass the rate ceiling', run([1, 5, 10, 15, 20, 25].map((t) => wr(t, 'x', true, 'ok', 0.05))).pass);
  check('a below_step row is not a flash', run([wr(1, 'x', true, 'below_step', 0), wr(2, 'x', true, 'below_step', 0), wr(3, 'x', true, 'below_step', 0), wr(4, 'x', true, 'below_step', 0), wr(5, 'x', true, 'below_step', 0), wr(6, 'x', true, 'below_step', 0), wr(7, 'x', true, 'below_step', 0)]).worst === 0);
  check('reduced flashing has a budget of 1.0: weight 1.2 fails', !run([wr(1, 'a', true, 'ok', 0.6), wr(20, 'b', true, 'ok', 0.6)], true).pass && run([wr(1, 'a', true, 'ok', 0.6), wr(20, 'b', true, 'ok', 0.3)], true).pass);
  check('the register own worst weight must agree with the recount', !L.checkRun({ scenario: 't', reduced: false, rows: [wr(1, 'a', true, 'ok', 1)], summary: { worst_second: 1, worst_weight: 2 } }).pass);
}

// ---- the GIF check (tools/flash/gif.mjs and analyse-gif.mjs): GIFs built here, run through the real command
{
  const fs = require('fs');
  const os = require('os');
  const path = require('path');
  const { spawnSync } = require('child_process');
  // a GIF of black and white full frames, each held `delayCs` hundredths of a second; LZW with a clear code every two pixels (min code size 2, so every code is 3 bits)
  const gif = (frames, delayCs, size) => {
    const out = [Buffer.from('GIF89a'), Buffer.from([size & 255, size >> 8, size & 255, size >> 8, 0x80, 0, 0, 0, 0, 0, 255, 255, 255])];
    for (const white of frames) {
      out.push(Buffer.from([0x21, 0xf9, 4, 0, delayCs & 255, delayCs >> 8, 0, 0]));
      out.push(Buffer.from([0x2c, 0, 0, 0, 0, size & 255, size >> 8, size & 255, size >> 8, 0, 2]));
      let acc = 0, nb = 0;
      const bytes = [];
      const put = (code) => { acc |= code << nb; nb += 3; while (nb >= 8) { bytes.push(acc & 255); acc >>= 8; nb -= 8; } };
      const px = size * size, v = white ? 1 : 0;
      for (let i = 0; i < px; i += 2) { put(4); put(v); if (i + 1 < px) put(v); }
      put(5);
      if (nb > 0) bytes.push(acc & 255);
      for (let i = 0; i < bytes.length; i += 255) { const n = Math.min(255, bytes.length - i); out.push(Buffer.from([n]), Buffer.from(bytes.slice(i, i + n))); }
      out.push(Buffer.from([0]));
    }
    out.push(Buffer.from([0x3b]));
    return Buffer.concat(out);
  };
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'gifcheck-'));
  const go = (name, buf) => {
    const f = path.join(dir, name + '.gif');
    fs.writeFileSync(f, buf);
    const r = spawnSync(process.execPath, [path.join(__dirname, 'analyse-gif.mjs'), f], { encoding: 'utf8', timeout: 120000 });
    return { code: r.status, out: (r.stdout || '') + (r.stderr || '') };
  };
  const alt = (n) => Array.from({ length: n }, (_, i) => i % 2 === 1);
  const fast = go('fast', gif(alt(60), 3, 64));        // 33 a second, black and white, the whole frame: a strobe
  check('a GIF of the whole frame flipping black and white every 30 ms fails the check (exit 1)', fast.code === 1 && /FAIL|OVER GATE/.test(fast.out), fast.out.slice(0, 200));
  const slow = go('slow', gif(alt(8), 50, 64));        // one change every half second
  check('a GIF of the whole frame flipping every half second passes (exit 0)', slow.code === 0 && /PASS/.test(slow.out), slow.out.slice(0, 200));
  const still = go('still', gif([false], 100, 32));
  check('a one-frame GIF has nothing to analyse (exit 2, says it does not move)', still.code === 2 && /does not move/.test(still.out), still.out.slice(0, 200));
  const bad = go('bad', Buffer.from('not a gif at all'));
  check('a file that is not a GIF is refused (exit 2)', bad.code === 2, bad.out.slice(0, 200));
  fs.rmSync(dir, { recursive: true, force: true });
}

console.log(failed ? `flash self-test FAILED: ${failed} of ${ran} checks` : `flash self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
