// A line-for-line port of audio/synth/impact_synth.gd + dsp.gd (and SimRng.deriveSeed), so a recipe can be rendered and measured with no engine.
'use strict';
const zlib = require('zlib');
const fs = require('fs');
const LN60 = 6.907755278982137, BLOCK = 32, TAU = Math.PI * 2;

function deriveSeed(seed, id) {
  let h = 0x811c9dc5;
  for (let i = 0; i < id.length; i++) h = Math.imul(h ^ id.charCodeAt(i), 0x01000193) >>> 0;
  let x = (seed ^ h) >>> 0;
  x = (x ^ (x >>> 16)) >>> 0; x = Math.imul(x, 0x85ebca6b) >>> 0; x = (x ^ (x >>> 13)) >>> 0;
  x = Math.imul(x, 0xc2b2ae35) >>> 0; x = (x ^ (x >>> 16)) >>> 0;
  return x;
}
const stateOf = sd => (sd >>> 0) || 0x9E3779B9;
function step(s) { s = (s ^ (s << 13)) >>> 0; s = (s ^ (s >>> 17)) >>> 0; return (s ^ (s << 5)) >>> 0; }
class Rand {
  constructor(sd) { this.s = stateOf(sd); }
  next() { this.s = step(this.s); return this.s / 4294967296; }
  pm(spread) { return 1 + spread * (this.next() * 2 - 1); }
}
function noise(n, sd) { const o = new Float32Array(n); let s = stateOf(sd); for (let i = 0; i < n; i++) { s = step(s); o[i] = s / 2147483648 - 1; } return o; }
const dbToLin = db => Math.pow(10, db / 20);
const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
function filter(buf, kind, f0, f1, tau, q, rate) {
  const n = buf.length, glide = tau > 0 && Math.abs(f1 - f0) > 0.001, ceil = rate * 0.45;
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, start = 0;
  while (start < n) {
    const stop = glide ? Math.min(start + BLOCK, n) : n;
    let fc = f0; if (glide) fc = f1 + (f0 - f1) * Math.exp(-(start / rate) / tau);
    fc = clamp(fc, 15, ceil);
    const w0 = TAU * fc / rate, cw = Math.cos(w0), al = Math.sin(w0) / (2 * Math.max(q, 0.05)), a0 = 1 + al, a1 = -2 * cw / a0, a2 = (1 - al) / a0;
    let b0, b1, b2;
    if (kind === 'hp') { b0 = (1 + cw) * 0.5 / a0; b1 = -(1 + cw) / a0; b2 = b0; }
    else if (kind === 'bp') { b0 = al / a0; b1 = 0; b2 = -b0; }
    else { b0 = (1 - cw) * 0.5 / a0; b1 = (1 - cw) / a0; b2 = b0; }
    for (let i = start; i < stop; i++) { const xv = buf[i]; const yv = b0 * xv + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = xv; y2 = y1; y1 = yv; buf[i] = yv; }
    start = stop;
  }
}
function saturate(b, drive) { if (drive <= 0) return; const k = 1 / Math.tanh(drive); for (let i = 0; i < b.length; i++) b[i] = Math.tanh(drive * b[i]) * k; }
function peak(b) { let p = 0; for (let i = 0; i < b.length; i++) { const a = Math.abs(b[i]); if (a > p) p = a; } return p; }
function normalize(b, t) { const p = peak(b); if (p < 1e-9) return; const k = t / p; for (let i = 0; i < b.length; i++) b[i] *= k; }
function dcBlock(b, fc, rate) { const r = Math.exp(-TAU * fc / rate); let x1 = 0, y1 = 0; for (let i = 0; i < b.length; i++) { const x = b[i]; const y = x - x1 + r * y1; x1 = x; y1 = y; b[i] = y; } }
function fade(b, fin, fout, rate) { const n = b.length, ni = Math.min(Math.trunc(fin * rate), n), no = Math.min(Math.trunc(fout * rate), n); for (let i = 0; i < ni; i++) b[i] *= i / ni; for (let i = 0; i < no; i++) b[n - 1 - i] *= i / no; }
function mixInto(dst, src, at, gain) {
  if (dst.length < at + src.length) { const g = new Float32Array(at + src.length); g.set(dst); dst = g; }
  for (let i = 0; i < src.length; i++) dst[at + i] += src[i] * gain;
  return dst;
}
function envelope(b, attack, t60, rate) { const dec = Math.exp(-LN60 / (rate * t60)); let amp = 1; const na = Math.trunc(attack * rate); for (let i = 0; i < b.length; i++) { let e = amp; if (i < na) e *= i / na; amp *= dec; b[i] *= e; } }
const len = (P, rate) => Math.trunc(((P.attack ?? 0) + (P.t60 ?? 0.1) * 1.05) * rate);
function tone(P, rate) {
  const n = len(P, rate), o = new Float32Array(n), f0 = P.f, f1 = P.f_to ?? P.f, tau = Math.max(P.tau ?? 0.05, 0.001), at = P.attack ?? 0.001, h2 = P.h2 ?? 0, h3 = P.h3 ?? 0;
  const dec = Math.exp(-LN60 / (rate * P.t60)), glide = Math.exp(-1 / (rate * tau));
  let ph = 0, gl = 1, amp = 1;
  for (let i = 0; i < n; i++) { const f = f1 + (f0 - f1) * gl; gl *= glide; ph += TAU * f / rate; let e = amp; const t = i / rate; if (t < at) e *= t / at; amp *= dec; o[i] = (Math.sin(ph) + h2 * Math.sin(2 * ph) + h3 * Math.sin(3 * ph)) * e; }
  saturate(o, P.drive ?? 0); return o;
}
function noiseL(P, rate, sd) { const o = noise(len(P, rate), sd); const k = P.filter ?? 'none'; if (k !== 'none') filter(o, k, P.f, P.f_to ?? P.f, P.tau ?? 0, P.q ?? 0.7, rate); envelope(o, P.attack ?? 0.0005, P.t60, rate); return o; }
function rumble(P, rate, sd) {
  const n = len(P, rate), o = noise(n, sd); filter(o, 'lp', P.lp, P.lp, 0, 0.7, rate); filter(o, 'lp', P.lp, P.lp, 0, 0.7, rate); envelope(o, P.attack ?? 0.02, P.t60, rate);
  const wob = P.wobble ?? 0; if (wob > 0) { const w = TAU * (P.wobble_hz ?? 7) / rate; for (let i = 0; i < n; i++) o[i] *= 1 + wob * Math.sin(w * i); }
  return o;
}
function grains(P, rate, sd) {
  const length = P.len ?? 1, t60 = P.t60, n = Math.trunc((length + t60) * rate), o = new Float32Array(n), rnd = new Rand(sd);
  const tau = Math.max(P.tau ?? 0.5, 0.001), flo = P.f[0], fhi = P.f[1], click = P.click ?? 0.5, fall = Math.exp(-1 / (rate * tau)), glen = Math.trunc(t60 * 1.1 * rate);
  let p = P.rate0 / rate; const end = Math.trunc(length * rate);
  for (let i = 0; i < end; i++) {
    if (rnd.next() < p) {
      const f = flo * Math.pow(fhi / flo, rnd.next()), a = 0.15 + 0.85 * Math.pow(rnd.next(), 2), gt = t60 * (0.6 + 0.8 * rnd.next()), w = TAU * f / rate, gd = Math.exp(-LN60 / (rate * gt));
      let amp = a; const m = Math.min(glen, n - i);
      for (let j = 0; j < m; j++) { o[i + j] += amp * Math.sin(w * j); amp *= gd; }
      for (let j = 0; j < Math.min(3, m); j++) o[i + j] += click * a * (rnd.next() * 2 - 1);
    }
    p *= fall;
  }
  return o;
}
function render(recipe, bankSeed, id, variant) {
  const rate = recipe.rate ?? 32000, sd = deriveSeed(bankSeed, 'audio.bank.' + id + '.' + variant), rnd = new Rand(sd), jit = recipe.jitter ?? {};
  const jf = jit.f ?? 0, jt = jit.t60 ?? 0, jg = jit.gain ?? 0;
  let mix = new Float32Array(0), k = 0;
  for (const L of recipe.layers) {
    const P = JSON.parse(JSON.stringify(L));
    for (const key of ['f', 'f_to', 'lp']) if (key in P) { const s = rnd.pm(jf); P[key] = Array.isArray(P[key]) ? [P[key][0] * s, P[key][1] * s] : P[key] * s; }
    if ('t60' in P) P.t60 = P.t60 * rnd.pm(jt);
    P.gain = (P.gain ?? 1) * rnd.pm(jg);
    const ls = deriveSeed(sd, 'layer' + k);
    let b;
    if (P.type === 'tone') b = tone(P, rate); else if (P.type === 'noise') b = noiseL(P, rate, ls); else if (P.type === 'rumble') b = rumble(P, rate, ls); else if (P.type === 'grains') b = grains(P, rate, ls); else throw new Error('layer type ' + P.type);
    normalize(b, 1);
    mix = mixInto(mix, b, Math.trunc((P.at ?? 0) * rate), P.gain);
    k++;
  }
  saturate(mix, recipe.drive ?? 0); dcBlock(mix, 20, rate); normalize(mix, dbToLin(recipe.peak_db ?? -3)); fade(mix, 0.0004, 0.008, rate);
  return mix;
}

// ---- measuring: world_check's "heard" centroid (A-weighted, a small speaker's cut under 180 Hz), and levels
function heard(f) { const f2 = f * f; const ra = (12194 ** 2 * f2 * f2) / ((f2 + 20.6 ** 2) * Math.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2)); const r = Math.pow(f / 180, 4); return ra * ra * (r / (1 + r)); }
function fft(re, im) {
  const n = re.length;
  for (let i = 1, j = 0; i < n; i++) { let bit = n >> 1; for (; j & bit; bit >>= 1) j ^= bit; j ^= bit; if (i < j) { let t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; } }
  for (let l = 2; l <= n; l <<= 1) { const a = -TAU / l; for (let i = 0; i < n; i += l) for (let k = 0; k < l / 2; k++) { const c = Math.cos(a * k), s = Math.sin(a * k), u = i + k, v = u + l / 2; const tr = re[v] * c - im[v] * s, ti = re[v] * s + im[v] * c; re[v] = re[u] - tr; im[v] = im[u] - ti; re[u] += tr; im[u] += ti; } }
}
function window2048(buf, st) { const N = 2048, re = new Float64Array(N), im = new Float64Array(N); for (let i = 0; i < N; i++) re[i] = st + i < buf.length ? buf[st + i] * (0.5 - 0.5 * Math.cos(TAU * i / (N - 1))) : 0; fft(re, im); const p = new Float64Array(N / 2); for (let k = 0; k < N / 2; k++) p[k] = re[k] * re[k] + im[k] * im[k]; return p; }
/** [centroid Hz, share over 2 kHz] at the loudest moment, as world_check takes it */
function spec(buf, rate) {
  let pk = 0, pv = 0; for (let i = 0; i < buf.length; i++) if (Math.abs(buf[i]) > pv) { pv = Math.abs(buf[i]); pk = i; }
  const p = window2048(buf, Math.max(0, Math.min(pk - 256, buf.length - 2048)));
  let tot = 0, w = 0, hi = 0; for (let k = 1; k < 1024; k++) { const f = k * rate / 2048, e = p[k] * heard(f); tot += e; w += e * f; if (f >= 2000) hi += e; }
  return [w / Math.max(tot, 1e-12), hi / Math.max(tot, 1e-12)];
}
/** the same over the whole sound, every window weighted by its own energy: what it is like all through */
function specAll(buf, rate) {
  let tot = 0, w = 0, hi = 0;
  for (let st = 0; st < buf.length; st += 1024) { const p = window2048(buf, st); for (let k = 1; k < 1024; k++) { const f = k * rate / 2048, e = p[k] * heard(f); tot += e; w += e * f; if (f >= 2000) hi += e; } }
  return [w / Math.max(tot, 1e-12), hi / Math.max(tot, 1e-12)];
}
function loudest(buf, rate, ms) { const n = Math.trunc(ms * rate / 1000); let s = 0, best = 0; for (let i = 0; i < buf.length; i++) { s += buf[i] * buf[i]; if (i >= n) s -= buf[i - n] * buf[i - n]; if (s > best) best = s; } return 10 * Math.log10(best / n + 1e-12); }
function smallSpeaker(buf, rate) { const b = Float32Array.from(buf); filter(b, 'hp', 180, 180, 0, 0.7, rate); filter(b, 'hp', 180, 180, 0, 0.7, rate); return b; }
/** what tells two grounds apart with eyes shut: how fast it starts, how broken-up it is (share of 10 ms slices, up to the last audible one, that are near silent), and how long it lasts */
function shape(buf, rate) {
  const n = Math.trunc(rate / 100), env = []; for (let i = 0; i < buf.length; i += n) { let s = 0; for (let j = i; j < Math.min(i + n, buf.length); j++) s += buf[j] * buf[j]; env.push(Math.sqrt(s / n)); }
  const m = Math.max(...env), top = env.indexOf(m); let last = 0; env.forEach((e, i) => { if (e > m * 0.03) last = i; });
  let gaps = 0; for (let i = 0; i <= last; i++) if (env[i] < m * 0.06) gaps++;
  return { attackMs: top * 10, lasts: (last + 1) / 100, gaps: gaps / (last + 1) };
}

// ---- files
function writeWav(path, buf, rate) {
  const b = Buffer.alloc(44 + buf.length * 2); b.write('RIFF', 0); b.writeUInt32LE(36 + buf.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(buf.length * 2, 40);
  for (let i = 0; i < buf.length; i++) b.writeInt16LE(Math.trunc(clamp(buf[i], -1, 1) * 32767), 44 + i * 2);
  fs.writeFileSync(path, b);
}
const crcT = (() => { const t = []; for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return t; })();
function chunk(type, data) { const l = Buffer.alloc(4); l.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); let c = 0xffffffff; for (const x of td) c = crcT[(c ^ x) & 255] ^ (c >>> 8); const cr = Buffer.alloc(4); cr.writeUInt32BE((c ^ 0xffffffff) >>> 0); return Buffer.concat([l, td, cr]); }
/** rows of [label, buffer] drawn as heard spectrograms (0 to 3 kHz, up), all on one time scale */
function writeSpectrograms(path, rows, rate, seconds) {
  const W = 720, H = 96, gap = 6, img = Buffer.alloc((W * 3 + 1) * (rows.length * (H + gap)), 0);
  let ref = 0; for (const [, b] of rows) ref = Math.max(ref, peak(b));
  rows.forEach(([, buf], r) => {
    for (let x = 0; x < W; x++) {
      const st = Math.trunc(x / W * seconds * rate) - 256; const re = new Float64Array(512), im = new Float64Array(512);
      for (let i = 0; i < 512; i++) { const j = st + i; re[i] = j >= 0 && j < buf.length ? buf[j] / ref * (0.5 - 0.5 * Math.cos(TAU * i / 511)) : 0; }
      fft(re, im);
      for (let y = 0; y < H; y++) { const f = (H - 1 - y) / H * 3000; const k = Math.round(f * 512 / rate); const db = 10 * Math.log10(re[k] * re[k] + im[k] * im[k] + 1e-12) - 42; const v = clamp((db + 55) / 55, 0, 1);
        const o = (r * (H + gap) + y) * (W * 3 + 1) + 1 + x * 3; img[o] = Math.round(255 * clamp(v * 2, 0, 1)); img[o + 1] = Math.round(255 * clamp(v * 2 - 0.7, 0, 1)); img[o + 2] = Math.round(255 * clamp(v < 0.3 ? v * 2 : v * 4 - 3, 0, 1)); }
    }
    for (let x = 0; x < W * 3; x++) img[(r * (H + gap) + H + 2) * (W * 3 + 1) + 1 + x] = 90;
  });
  const h = Buffer.alloc(13); h.writeUInt32BE(W, 0); h.writeUInt32BE(rows.length * (H + gap), 4); h[8] = 8; h[9] = 2;
  fs.writeFileSync(path, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', h), chunk('IDAT', zlib.deflateSync(img)), chunk('IEND', Buffer.alloc(0))]));
}
module.exports = { render, deriveSeed, spec, specAll, loudest, smallSpeaker, shape, peak, mixInto, dbToLin, writeWav, writeSpectrograms };
