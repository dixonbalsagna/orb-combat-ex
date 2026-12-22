// Layered rock, measured from the rule itself on flat ground: how wide the ledges are against the beds and the force, the outline, the wall, and how far the slabs of the raised edge tilt.
// node research/planet-ground/measure.mjs
import { makeWorld, blow } from './lib/world.mjs';
import * as K from './kinds/layered.mjs';
const med = (a) => { if (!a.length) return NaN; a = [...a].sort((x, y) => x - y); return a[a.length >> 1]; }, pct = (a, p) => { a = [...a].sort((x, y) => x - y); return a[Math.floor((a.length - 1) * p)]; };
const T0 = K.P.T, out = [];
const BH = 75, form = (r, d) => ({ R: r * BH / K.P.hole.r, D: d * BH / K.P.hole.d });   // Game Design's full hits on rock, tier by tier (docs/design/ground-that-breaks.md 1.5)
for (const [name, type, o] of [['full hit, tier 1', 'full', form(3.8, 1.6)], ['full hit, tier 2', 'full', form(5.3, 2.2)], ['full hit, tier 3', 'full', form(7.3, 3)], ['full hit, tier 4', 'full', form(10.2, 4.3)], ['slam', 'slam', {}], ['big slam', 'bigslam', {}], ['full power', 'full', {}], ['three times that', 'full', { R: 3735 }], ['trench', 'trench', {}], ['skid, tier 2', 'skid2', {}], ['beam', 'beam', {}]]) for (const T of name.startsWith('full hit') ? [38, 60] : [60]) {
  K.P.T = T; const wid = [], steps = [], wall = [], ang = [], rim = [], tilt = [], lipA = [], lipB = [];
  for (let s = 1; s <= 10; s++) {
    const W = makeWorld({ kind: K, seed: s, records: [blow(type, 0, 0, { n: 1, dir: 0.4, ...o })], jointDir: 0.35 }), b = W.records[0], long = b.shape !== 'round', st = Math.max(1.5, b.R / 400);
    for (let k = 0; k < 48; k++) {
      const a = long ? b.dir + (k % 2 ? 1 : -1) * Math.PI / 2 : k / 48 * Math.PI * 2, t = long ? (0.2 + 0.6 * k / 48) * b.len : 0, u0 = b.cx * t, v0 = b.sy * t, c = Math.cos(a), n = Math.sin(a); let run = 0, last = null, ns = 0, lip = 0, floor = 1e9; const hs = [];
      for (let r = 0; r < b.R * 1.35; r += st) hs.push(W.at(u0 + c * r, v0 + n * r));
      for (let i = 0; i < hs.length; i++) if (W.cut(u0 + c * i * st, v0 + n * i * st) > 0) lip = i * st;
      const F = Math.max(2, Math.floor(lip / st)), low = Math.min(...hs.slice(0, F).map((x) => x.h)); let started = false;
      for (let i = 1; i < F; i++) { if (hs[i].crack) { run += st; continue; } const d = last === null ? 0 : hs[i].h - last; if (d > 0.45 * T * 0.5) { if (started && run > 12) wid.push(run); if (d > 0.3 * T) ns++; started = true; run = 0; } else run += st; last = hs[i].h; }
      steps.push(ns); const half = hs.findIndex((x) => x.h > low * 0.75), top = hs.findIndex((x, i) => i > half && x.h > low * 0.12); if (half > 0 && top > half) ang.push(Math.atan2(-low * 0.63, (top - half) * st) * 180 / Math.PI);
      if (!long) { const g = ((a - 0.35) / (Math.PI / 2) % 1 + 1) % 1; if (Math.abs(g - 0.5) < 0.13) lipB.push(lip); else if (Math.abs(g - 0.5) > 0.37) lipA.push(lip); }
      rim.push(Math.max(...hs.slice(F).map((x) => x.h))); for (let i = F + 4; i < hs.length - 6; i += 5) { const p = hs.slice(i, i + 5); if (p.every((x) => !x.crack && Math.abs(x.h) > 0.5)) tilt.push(Math.atan2(p[0].h - p[4].h, 4 * st) * 180 / Math.PI); }
    }
    K.P.T = T;
  }
  const b = makeWorld({ kind: K, records: [blow(type, 0, 0, o)] }).records[0]; out.push([name, T, Math.round(b.R), Math.round(b.D), Math.round(med(wid)), `${Math.round(pct(wid, 0.2))} to ${Math.round(pct(wid, 0.8))}`, (med(wid) / T).toFixed(1), (steps.reduce((x, y) => x + y, 0) / steps.length).toFixed(1), Math.round(med(ang)) + '°', lipA.length ? (med(lipB) / med(lipA)).toFixed(2) : '-', Math.round(med(rim)), `${Math.round(pct(tilt, 0.5))}° (${Math.round(pct(tilt, 0.9))}°)`]);
}
K.P.T = T0; const H = ['blow', 'bed', 'radius', 'depth', 'ledge', 'most ledges', 'ledge/bed', 'steps', 'wall', 'corner/side', 'edge height', 'slabs lean out: middle (steepest tenth)'], w = H.map((h, i) => Math.max(h.length, ...out.map((r) => String(r[i]).length)) + 2);
for (const r of [H, ...out]) console.log(r.map((x, i) => String(x).padEnd(w[i])).join(''));
