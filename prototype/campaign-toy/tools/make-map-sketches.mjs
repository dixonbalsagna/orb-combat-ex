// Draws the three campaign-map directions as SVG sketches, from a generated planet's data.
//
//   node prototype/campaign-toy/tools/make-map-sketches.mjs [planet-file] [arc-seed]
//   node prototype/campaign-toy/tools/make-map-sketches.mjs planet-12-medium
//
// Reads  docs/world/campaign-map-data/<planet-file>.json   (World's export from the real generator)
// Writes prototype/campaign-toy/sketches/map-a-band[-<planet>].svg, map-b-globe..., map-c-cards...
//        prototype/campaign-toy/sketches/sample-arc[-<planet>].json   (the made-up campaign state shown)
//
// What is real: the land, every place and its position, the three opening rings with their ground,
// skylines and the places they pass, and the only names (World's nine kept names on planet 7).
// A place with no name is labelled by what it is ("Forest city"), because the generator holds no names.
// What is a sample: which places were flown to, who won, which places are worn, where the two
// players are, and which city is whose home. In the game those come from the campaign's saved
// state (the arc block's columns, taken, wear and used; docs/architecture/campaign-core.md).
// The sample keeps the campaign's own rule for a choice: places 322 to 806 columns away, each way.
//
// No dependencies. Seeded: the same planet and arc seed always give the same pictures.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const TOY = path.resolve(HERE, '..');
const ROOT = path.resolve(TOY, '../..');
const SRC = process.argv[2] || 'planet-7-medium';
const ARC = process.argv[3] || 'sample-arc-1';
const W = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs/world/campaign-map-data', SRC + '.json'), 'utf8'));
const P = W.planet, N = P.ringColumns;
const SUFFIX = SRC === 'planet-7-medium' ? '' : '-' + SRC;
const TITLE = P.canonName || 'Planet ' + P.seed;

// ---------- small maths ----------
const D2R = Math.PI / 180;
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const V = (lon, lat) => [Math.cos(lat * D2R) * Math.cos(lon * D2R), Math.cos(lat * D2R) * Math.sin(lon * D2R), Math.sin(lat * D2R)];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const mul = (a, k) => [a[0] * k, a[1] * k, a[2] * k];
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const norm = a => mul(a, 1 / Math.hypot(a[0], a[1], a[2]));
const lonlat = v => [Math.atan2(v[1], v[0]) / D2R, Math.asin(clamp(v[2], -1, 1)) / D2R];
const angle = (a, b) => Math.acos(clamp(dot(a, b), -1, 1)) / D2R;
function slerp(a, b, t) {
  const w = Math.acos(clamp(dot(a, b), -1, 1));
  if (w < 1e-6) return a;
  return norm(add(mul(a, Math.sin((1 - t) * w) / Math.sin(w)), mul(b, Math.sin(t * w) / Math.sin(w))));
}
function h32(s) {
  let h = 2166136261 >>> 0;
  for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0; }
  h ^= h >>> 16; h = Math.imul(h, 2246822507) >>> 0; h ^= h >>> 13; h = Math.imul(h, 3266489909) >>> 0; h ^= h >>> 16;
  return h >>> 0;
}
const rnd = (...k) => h32(k.join('|')) / 4294967296;
const pick = (arr, ...k) => arr[Math.floor(rnd(...k) * arr.length)];
const shuffle = (arr, ...k) => arr.map((x, i) => [rnd(...k, i), x]).sort((a, b) => a[0] - b[0]).map(x => x[1]);
const mod1 = x => ((x % 1) + 1) % 1;

// ---------- the planet, as World exported it ----------
const SW = W.surface.width, SH = W.surface.height;
function groundAt(v) { // the whole-planet map: 144 x 72 cells
  const [lo, la] = lonlat(v);
  const c = ((Math.floor((lo + 180) / 360 * SW) % SW) + SW) % SW, r = clamp(Math.floor((90 - la) / 180 * SH), 0, SH - 1);
  return W.surface.legend[W.surface.biomeRows[r][c]];
}
const WORD = { forest: 'Forest', savanna: 'Savanna', beach: 'Coast', desert: 'Desert', plains: 'Plains', jungle: 'Jungle', taiga: 'Taiga', tundra: 'Tundra', wetland: 'Marsh', highland: 'Highland', mountains: 'Mountain', volcanic: 'Volcano', ocean: 'Sea', lake: 'Lake', ice_sheet: 'Ice', sea_ice: 'Ice' };
const OPEN = { ocean: 'Open water', lake: 'A lake', sea_ice: 'The sea ice', ice_sheet: 'The ice sheet', plains: 'Open plains', savanna: 'Open savanna', forest: 'Deep forest', jungle: 'Deep jungle', taiga: 'The taiga', tundra: 'The tundra', wetland: 'The marsh', desert: 'Open desert', beach: 'The shore', highland: 'The highlands', mountains: 'The high range', volcanic: 'The fire fields', town: 'The outskirts', city: 'The outskirts' };
const PLACES = W.places.map(p => ({ ...p, v: V(p.lon, p.lat), label: p.name || `${WORD[p.ground] || 'Far'} ${p.kind}`, placeholder: false }));
const byId = Object.fromEntries(PLACES.map(p => [p.id, p]));
const CITIES = PLACES.filter(p => p.kind === 'city');
// The generator holds no names. Planet 7 keeps nine (World's and Legal's); every other place borrows a
// placeholder from the old proposal table that World ships in planet 7's file, the places on the three
// opening rings first. A placeholder is not that place's name: it only lets a sketch be talked about.
{
  const bank = (JSON.parse(fs.readFileSync(path.join(ROOT, 'docs/world/campaign-map-data/planet-7-medium.json'), 'utf8')).canonProposal) || { cities: [], towns: [] };
  const kept = new Set(PLACES.map(p => p.name).filter(Boolean));
  const spare = { city: bank.cities.filter(n => !kept.has(n)), town: bank.towns.filter(n => !kept.has(n)) };
  const ringIds = new Set(W.rings.flatMap(r => r.places.map(p => p.id)));
  for (const p of [...PLACES.filter(p => ringIds.has(p.id)), ...PLACES.filter(p => !ringIds.has(p.id))]) {
    if (!p.name && spare[p.kind].length) { p.label = spare[p.kind].shift(); p.placeholder = true; }
  }
}
// The hub: Bellgate where the planet has it; otherwise the city nearest all the others.
const hub = CITIES.find(c => c.name === 'Bellgate') || CITIES.map(c => [CITIES.reduce((s, o) => s + angle(c.v, o.v), 0), c]).sort((a, b) => a[0] - b[0])[0][1];

// A ring is a great circle from its touch-down T, heading along the unit tangent v. A position is a share of the lap.
const RINGS = W.rings.map(r => { const T = V(r.line[0][1], r.line[0][0]), q = V(r.line[1][1], r.line[1][0]); return { ...r, T, v: norm(cross(cross(T, q), T)) }; });
const ringPoint = (ring, at) => add(mul(ring.T, Math.cos(at * 2 * Math.PI)), mul(ring.v, Math.sin(at * 2 * Math.PI)));
const spanAt = (ring, col) => { const c = ((col % N) + N) % N; return ring.spans.find(s => c >= s.from && c < s.from + s.cols) || ring.spans[ring.spans.length - 1]; };
const heightAt = (ring, at) => ring.heights480[Math.floor(mod1(at) * 480) % 480];

// ---------- a sample episode along a real ring ----------
const ROLE = ['Cold open', 'Rise', 'Twist', 'Escalation', 'Climax'];
const KINDS = [['Horde', 'Defence', 'Pursuit'], ['Duel', 'Horde'], ['Two on one', 'Three-way', 'Duel'], ['Defence', 'Gauntlet', 'Pursuit'], ['Boss']];
const NEAR = 322, FAR = 806; // columns: the campaign's band for a choice (rulings-2026-10-26.md item 1)
const signed = d => { const x = ((d % N) + N) % N; return x > N / 2 ? x - N : x; };

function flyRing(key, ring, climax, done, wear) {
  const used = new Set(), stages = [], cols = [0];
  let pos = 0;
  for (let col = 0; col < 4; col++) {
    const cands = ring.places.filter(p => !used.has(p.id) && (wear[p.id] || 0) < 3).map(p => ({ p, d: signed(p.col - pos) })).filter(x => Math.abs(x.d) >= NEAR && Math.abs(x.d) <= FAR);
    const best = dir => cands.filter(x => Math.sign(x.d) === dir).sort((a, b) => Math.abs(Math.abs(a.d) - 560) - Math.abs(Math.abs(b.d) - 560))[0];
    const site = (id, d) => { const at = mod1((pos + d) / N), pl = id >= 0 ? byId[id] : null, g = spanAt(ring, pos + d).ground; return { place: id, kind: pl ? pl.kind : 'open', name: pl ? pl.label : OPEN[g], d, at, v: ringPoint(ring, at) }; };
    const sites = [];
    for (const dir of [1, -1]) { const c = best(dir); if (c) { sites.push(site(c.p.id, c.d)); continue; }
      let d = dir * (380 + Math.floor(rnd(key, 'open', col, dir) * 380)); // open ground: step along until it is not a settled stretch
      for (let n = 0; n < 8 && /town|city/.test(spanAt(ring, pos + d).ground); n++) d = dir * (NEAR + ((Math.abs(d) - NEAR + 61) % (FAR - NEAR)));
      sites.push(site(-1, d));
    }
    const third = cands.find(x => sites.every(s => s.place !== x.p.id && Math.abs(s.d - x.d) > 170));
    if (third && rnd(key, 'third', col) < 0.5) sites.push(site(third.p.id, third.d));
    const kinds = shuffle(KINDS[col], key, 'kinds', col);
    sites.forEach((s, i) => { s.fight = kinds[i % kinds.length]; });
    const stage = { col, role: ROLE[col], sites, taken: -1, from: pos };
    stages.push(stage);
    if (col >= done) break;
    // the sample prefers a named place when one is offered, as a player would be drawn to one
    const named = sites.map((s, i) => [s, i]).filter(([s]) => s.place >= 0);
    stage.taken = named.length ? pick(named, key, 'take', col)[1] : Math.floor(rnd(key, 'take', col) * sites.length);
    const t = sites[stage.taken];
    if (t.place >= 0) used.add(t.place);
    pos = ((pos + t.d) % N + N) % N; cols.push(pos);
  }
  const trail = cols.map(c => ringPoint(ring, c / N));
  if (done >= 5) trail.push(climax.v);
  return { key, ring, climax, done, stages, trail, pos, at: pos / N, here: ringPoint(ring, pos / N) };
}

// The sample arc: three episodes on one planet. Episode 1 has aired, episode 2 is at its third fight.
// Episode 2 flies the default match's ring; its last fight is at the hub city, which is on none of the
// three opening rings, so the ring has to turn to reach it. Episode 3 waits at a city on the third ring.
const wear = {};
const onRing = (ring, c) => ring.places.some(p => p.id === c.id);
const climax1 = shuffle(CITIES.filter(c => c !== hub && !onRing(RINGS[1], c)), ARC, 'c1')[0] || CITIES[0];
const ep1 = flyRing(ARC + '/episode/0', RINGS[1], climax1, 5, wear);
const flown1 = ep1.stages.map(s => s.sites[s.taken]).filter(s => s.place >= 0);
flown1.forEach(s => { wear[s.place] = pick([0, 1, 1, 2], ARC, 'wear', s.place); });
const fell = flown1.filter(s => !RINGS[0].places.some(p => p.id === s.place)).pop() || flown1[flown1.length - 1];
if (fell) wear[fell.place] = 3; // the sample's one fallen place, kept off episode 2's ring so that ring still has choices
wear[climax1.id] = 2;
const ep2 = flyRing(ARC + '/episode/1', RINGS[0], hub, 2, wear);
ep2.stages.forEach(s => { if (s.taken >= 0) { const t = s.sites[s.taken]; if (t.place >= 0) wear[t.place] = Math.max(wear[t.place] || 0, pick([0, 1], ARC, 'wear2', t.place)); } });
const now = ep2.stages[ep2.stages.length - 1];
const flownIds = new Set([ep1, ep2].flatMap(e => e.stages.flatMap(s => (s.taken >= 0 ? [s.sites[s.taken].place] : s.sites.map(x => x.place)))));
const ringOf = c => RINGS.find(r => r.places.some(p => p.id === c.id));
const villainHome = shuffle(CITIES.filter(c => c !== hub && c !== climax1 && !flownIds.has(c.id) && ringOf(c)), ARC, 'vh')[0] || CITIES.find(c => c !== hub && c !== climax1 && !flownIds.has(c.id));
const p1At = ep2.at + 0.5 * now.sites[0].d / N, p2At = ep2.at + 0.3 * now.sites[1].d / N;
const p1 = ringPoint(ep2.ring, p1At), p2 = ringPoint(ep2.ring, p2At);
const state3 = id => ((wear[id] || 0) >= 3 ? 'fallen' : (wear[id] || 0) >= 1 ? 'damaged' : 'standing');
const lastWon = ep2.stages.filter(s => s.taken >= 0).map(s => s.sites[s.taken]).pop();
const hereName = lastWon ? lastWon.name : 'the start';
const low = s => (/^[A-Z][a-z]+ (city|town)$/.test(s) ? 'a ' + s.toLowerCase() : s.replace(/^(The|A|An|Open|Deep) /, m => m.toLowerCase()));
const anyPlaceholder = PLACES.some(p => p.placeholder);
const hereShort = low(hereName);

fs.mkdirSync(path.join(TOY, 'sketches'), { recursive: true });
fs.writeFileSync(path.join(TOY, 'sketches', `sample-arc${SUFFIX}.json`), JSON.stringify({
  schema: 'campaign-toy.sample-arc/2',
  note: 'A made-up campaign state for the map sketches: which places were flown to, what is worn, where the two players are and whose home is where. Not from the game. Made by tools/make-map-sketches.mjs.',
  planetFile: SRC, seed: P.seed, arc: ARC, lastFightOfEpisode2: hub.label, villainHome: villainHome.label,
  episodes: [ep1, ep2].map((e, i) => ({
    n: i + 1, ring: RINGS.indexOf(e.ring), fightsWon: e.done, ends: e.climax.label,
    columns: e.stages.map(s => ({ role: s.role, sites: s.sites.map(x => ({ name: x.name, place: x.place, kind: x.kind, fight: x.fight, columnsAway: x.d })), taken: s.taken })),
  })),
  wear: Object.fromEntries(Object.entries(wear).filter(([, b]) => b > 0).map(([id, b]) => [`${id}: ${byId[id].label}`, b])),
}, null, 1) + '\n');

// ---------- drawing ----------
const C = { bg: '#070a11', panel: '#0b0d14', ink: '#f4f1ea', dim: '#b9b6ad', quiet: '#7d8494', edge: '#2b3243', gold: '#f2c14e', dark: '#10121a', sea: '#0d1626' };
const BIO = { plains: '#9db466', savanna: '#c2b660', forest: '#4f8f5e', jungle: '#2f7a57', taiga: '#5f8f7d', tundra: '#a9a98f', wetland: '#6f9a86', desert: '#d6b572', beach: '#e2d3a2', highland: '#a39a7c', mountains: '#8f8a84', volcanic: '#8a514c', ice_sheet: '#e8eef2', sea_ice: '#9fbfcf', ocean: '#1b3a5c', lake: '#2c5a85', town: '#5d6676', city: '#5d6676' };
const FONT = 'Segoe UI, Noto Sans, Helvetica Neue, Arial, sans-serif';
const f1 = x => (Math.round(x * 10) / 10).toString();
const esc_ = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
function text(x, y, s, o = {}) {
  const { size = 14, fill = C.ink, weight = 400, anchor = 'start', ls = 0, extra = '' } = o;
  // a halo is the same words drawn first in the ground colour, so a label stays readable over land and lines
  const under = o.halo ? text(x, y, s, { ...o, halo: false, fill: C.bg, extra: ` stroke="${C.bg}" stroke-width="4" stroke-linejoin="round"` }) : '';
  return under + `<text x="${f1(x)}" y="${f1(y)}" font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}" font-family="${FONT}"${ls ? ` letter-spacing="${ls}"` : ''}${extra}>${esc_(s)}</text>`;
}
const kicker = (x, y, s, o = {}) => text(x, y, s.toUpperCase(), { size: 12, fill: C.dim, weight: 600, ls: 1.6, ...o });
const tw = (s, size, ls = 0) => s.length * (size * 0.54 + ls);

class Labels { // keeps labels off each other; a label that finds no room is left out
  constructor() { this.boxes = []; }
  block(x, y, w, h) { this.boxes.push([x, y, w, h]); }
  free(x, y, w, h) { return this.boxes.every(b => x + w < b[0] || b[0] + b[2] < x || y + h < b[1] || b[1] + b[3] < y); }
  put(x, y, s, o = {}) {
    const size = o.size || 12, w = tw(s, size, o.ls || 0), gap = o.gap || 9;
    const tries = [[x + gap, y + size * 0.35, 'start'], [x - gap, y + size * 0.35, 'end'], [x, y - gap - 2, 'middle'], [x, y + gap + size, 'middle']];
    for (const [tx, ty, anchor] of tries) {
      const bx = anchor === 'start' ? tx : anchor === 'end' ? tx - w : tx - w / 2, by = ty - size;
      if (o.within && (bx < o.within[0] || bx + w > o.within[2] || by < o.within[1] || by + size + 3 > o.within[3])) continue;
      if (this.free(bx - 2, by - 1, w + 4, size + 5)) { this.block(bx - 2, by - 1, w + 4, size + 5); return text(tx, ty, s, { halo: true, ...o, anchor }); }
    }
    if (!o.must) return '';
    this.block(x + gap - 2, y + size * 0.35 - size - 1, w + 4, size + 5); // no free spot: it still goes down, and later labels keep off it
    return text(x + gap, y + size * 0.35, s, { halo: true, ...o });
  }
}

// Marks. A meaning is always a shape, never a colour: standing is solid, damaged is half and cracked, fallen is hollow with a slash.
function flatMark(x, y, kind, st, k = 1) {
  const s = (kind === 'city' ? 5 : 3) * k, o = [];
  if (kind === 'city') {
    o.push(`<rect x="${f1(x - s)}" y="${f1(y - s)}" width="${f1(2 * s)}" height="${f1(2 * s)}" rx="1.2" fill="${st === 'standing' ? C.ink : C.bg}" stroke="${C.ink}" stroke-width="1.4"/>`);
    if (st === 'damaged') o.push(`<path d="M${f1(x - s)} ${f1(y - s)}h${f1(s * 1.2)}l${f1(-s * 0.5)} ${f1(s * 0.9)}l${f1(s * 0.5)} ${f1(s * 1.1)}h${f1(-s * 1.2)}z" fill="${C.ink}"/>`);
  } else {
    o.push(`<circle cx="${f1(x)}" cy="${f1(y)}" r="${f1(s)}" fill="${st === 'standing' ? C.ink : C.bg}" stroke="${C.ink}" stroke-width="1.2"/>`);
    if (st === 'damaged') o.push(`<path d="M${f1(x)} ${f1(y - s)}a${f1(s)} ${f1(s)} 0 0 0 0 ${f1(2 * s)}z" fill="${C.ink}"/>`);
  }
  if (st === 'fallen') o.push(`<path d="M${f1(x - s - 2)} ${f1(y + s + 2)}L${f1(x + s + 2)} ${f1(y - s - 2)}" stroke="${C.ink}" stroke-width="1.6"/>`);
  return o.join('');
}
function skyMark(x, base, kind, st, k = 1) { // the same three states, side-on, standing on the band
  const o = [], solid = `fill="${C.ink}"`, hollow = `fill="none" stroke="${C.ink}" stroke-width="1.3"`;
  if (kind === 'city') {
    const tw_ = 5 * k, hs = [16, 27, 20].map(h => h * k * (st === 'fallen' ? 0.32 : 1));
    [-7, -1, 5].forEach((dx, i) => {
      const X = x + dx * k, h = hs[i];
      if (st === 'damaged' && i === 1) o.push(`<path d="M${f1(X)} ${f1(base)}v${f1(-h * 0.62)}l${f1(tw_ * 0.45)} ${f1(h * 0.16)}l${f1(tw_ * 0.55)} ${f1(-h * 0.3)}v${f1(h * 0.76)}z" ${solid}/>`);
      else o.push(`<rect x="${f1(X)}" y="${f1(base - h)}" width="${f1(tw_)}" height="${f1(h)}" ${st === 'fallen' ? hollow : solid}/>`);
    });
  } else {
    const w = 9 * k, h = 7 * k * (st === 'fallen' ? 0.5 : 1);
    if (st === 'damaged') o.push(`<path d="M${f1(x - w / 2)} ${f1(base)}v${f1(-h)}l${f1(w * 0.4)} ${f1(-h * 0.5)}l${f1(w * 0.15)} ${f1(h * 0.9)}l${f1(w * 0.45)} ${f1(-h * 0.2)}v${f1(h * 0.8)}z" ${solid}/>`);
    else o.push(`<path d="M${f1(x - w / 2)} ${f1(base)}v${f1(-h)}l${f1(w / 2)} ${f1(-h * 0.7)}l${f1(w / 2)} ${f1(h * 0.7)}v${f1(h)}z" ${st === 'fallen' ? hollow : solid}/>`);
  }
  if (st === 'fallen') o.push(`<path d="M${f1(x - 11 * k)} ${f1(base - 1)}L${f1(x + 11 * k)} ${f1(base - 13 * k)}" stroke="${C.ink}" stroke-width="1.5"/>`);
  return o.join('');
}
const youMark = (x, y) => `<circle cx="${f1(x)}" cy="${f1(y)}" r="7" fill="${C.ink}" stroke="${C.bg}" stroke-width="2.5"/><circle cx="${f1(x)}" cy="${f1(y)}" r="2.4" fill="${C.bg}"/>`;
const p2Mark = (x, y) => `<path d="M${f1(x)} ${f1(y - 9)}l9 9l-9 9l-9 -9z" fill="${C.ink}" stroke="${C.bg}" stroke-width="2.5"/><path d="M${f1(x)} ${f1(y - 3)}l3 3l-3 3l-3 -3z" fill="${C.bg}"/>`;
const numMark = (x, y, n, o = {}) => `<circle cx="${f1(x)}" cy="${f1(y)}" r="${o.r || 9}" fill="${o.fill || C.panel}" stroke="${C.ink}" stroke-width="1.5"/>` + text(x, y + 4, n, { size: 11.5, weight: 700, anchor: 'middle', fill: o.ink || C.ink });
const homeMark = (x, y) => `<circle cx="${f1(x)}" cy="${f1(y)}" r="11" fill="none" stroke="${C.ink}" stroke-width="1.5"/><circle cx="${f1(x)}" cy="${f1(y)}" r="15.5" fill="none" stroke="${C.ink}" stroke-width="1.5"/>`;
const beacon = (x, y) => `<circle cx="${f1(x)}" cy="${f1(y)}" r="13" fill="none" stroke="${C.ink}" stroke-width="1.6" stroke-dasharray="4 4"/>`;
const peakMark = (x, y, k = 1) => `<path d="M${f1(x - 4 * k)} ${f1(y + 3 * k)}l${f1(4 * k)} ${f1(-7 * k)}l${f1(4 * k)} ${f1(7 * k)}" fill="none" stroke="${C.dim}" stroke-width="1.2" stroke-linejoin="round"/>`;

// The rail, the same on all three sketches, so only the map differs.
function rail(hints) {
  const o = [`<rect x="0" y="0" width="380" height="720" fill="${C.panel}"/><path d="M380.5 0V720" stroke="${C.edge}"/>`];
  o.push(kicker(34, 62, 'Campaign · Your fighter'), text(34, 106, TITLE, { size: 40, weight: 600 }));
  o.push(text(34, 132, 'A side-story arc on a new planet', { size: 15, fill: C.dim }));
  const rows = [['Episode 1', 'Aired'], ['Episode 2', 'Continue  ›'], ['Episode 3', 'Next time']];
  rows.forEach(([a, b], i) => {
    const y = 168 + i * 58, lit = i === 1;
    if (lit) o.push(`<rect x="20" y="${y}" width="340" height="52" rx="12" fill="${C.ink}"/><rect x="25" y="${y + 12}" width="5" height="28" rx="2.5" fill="${C.gold}"/>`);
    o.push(text(40, y + 34, a, { size: 25, fill: lit ? C.dark : i === 2 ? C.quiet : C.ink }), text(346, y + 33, b, { size: 18, fill: lit ? '#3b4152' : i === 2 ? C.quiet : C.dim, anchor: 'end' }));
  });
  o.push(`<path d="M34 352H346" stroke="${C.edge}"/>`);
  o.push(text(34, 384, 'Partner', { size: 20, fill: C.dim }), text(346, 384, 'Player two is in', { size: 17, fill: C.dim, anchor: 'end' }));
  o.push(text(34, 420, 'Choose a different story', { size: 20, fill: C.dim }));
  o.push(kicker(34, 478, 'Episode 2'), text(34, 504, 'Fight 3 of 5: the twist', { size: 18 }), text(34, 530, `Last won at ${hereShort}`, { size: 16, fill: C.dim }));
  const worn = Object.entries(wear).filter(([, b]) => b > 0).map(([id]) => +id);
  o.push(text(34, 556, `Places: ${worn.filter(id => state3(id) === 'damaged').length} damaged, ${worn.filter(id => state3(id) === 'fallen').length} fallen`, { size: 16, fill: C.dim }));
  let x = 34;
  for (const [g, w] of hints) {
    const gw = Math.max(26, tw(g, 13) + 14);
    o.push(`<rect x="${x}" y="676" width="${f1(gw)}" height="26" rx="13" fill="none" stroke="#6c7384" stroke-width="1.5"/>`, text(x + gw / 2, 694, g, { size: 13, anchor: 'middle' }), text(x + gw + 8, 695, w, { size: 15, fill: C.dim }));
    x += gw + 8 + tw(w, 15) + 20;
  }
  return o.join('\n');
}
const legend = (x, y, items) => items.map(([draw, word]) => { const s = draw(x + 8, y - 4) + text(x + 24, y, word, { size: 13, fill: C.dim }); x += 24 + tw(word, 13) + 22; return s; }).join('');
const LEGEND = [
  [(x, y) => flatMark(x, y, 'city', 'standing'), 'city'], [(x, y) => flatMark(x, y, 'town', 'standing'), 'town'],
  [(x, y) => flatMark(x, y, 'city', 'damaged'), 'damaged'], [(x, y) => flatMark(x, y, 'city', 'fallen'), 'fallen'],
  [(x, y) => youMark(x, y), 'you'], [(x, y) => p2Mark(x, y), 'player two'],
];
const foot = () => text(1262, 712, `Sketch, made with AI assistance. Planet ${P.seed} as the game generates it; the campaign on it is a sample${anyPlaceholder ? `, and every name but ${W.places.filter(p => p.name).map(p => p.name).join(', ') || 'none'} is a placeholder` : ''}.`, { size: 11, fill: C.quiet, anchor: 'end' });
const page = body => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 720" width="1280" height="720">\n<rect width="1280" height="720" fill="${C.bg}"/>\n${body}\n</svg>\n`;

// --- a globe: the planet as evenly spaced dots, seen from over the point c ---
function globe(cx, cy, R, c, o = {}) {
  const east = norm(cross([0, 0, 1], c)), north = cross(c, east);
  const pr = q => ({ x: cx + R * dot(q, east), y: cy - R * dot(q, north), z: dot(q, c) });
  const out = [`<circle cx="${cx}" cy="${cy}" r="${R + 5}" fill="${C.sea}" stroke="${C.edge}" stroke-width="1.5"/>`];
  const n = o.N || 5600, base = o.dot || 9.2, runs = {};
  for (let i = 0; i < n; i++) {
    const z = 1 - (2 * i + 1) / n, r = Math.sqrt(1 - z * z), a = i * 2.399963229728653;
    const q = [r * Math.cos(a), r * Math.sin(a), z], s = pr(q);
    if (s.z <= 0.04) continue;
    const b = groundAt(q);
    if (b === 'ocean') continue;
    const k = b + '|' + (s.z > 0.75 ? 0 : s.z > 0.45 ? 1 : 2);
    (runs[k] = runs[k] || []).push(`M${f1(s.x)} ${f1(s.y)}h.01`);
  }
  for (const [k, d] of Object.entries(runs)) { const [b, cls] = k.split('|'); out.push(`<path d="${d.join('')}" stroke="${BIO[b]}" stroke-width="${f1(base * [1, 0.8, 0.55][+cls])}" stroke-linecap="round" fill="none"/>`); }
  const arcPath = (a, b) => { // a great-circle arc, broken where it goes behind the planet
    let d = '', pen = false; const m = Math.max(2, Math.ceil(angle(a, b) / 2));
    for (let i = 0; i <= m; i++) { const s = pr(slerp(a, b, i / m)); if (s.z > 0) { d += (pen ? 'L' : 'M') + f1(s.x) + ' ' + f1(s.y); pen = true; } else pen = false; }
    return d;
  };
  const ringPath = ring => { let d = '', pen = false; for (let i = 0; i <= 120; i++) { const s = pr(ringPoint(ring, i / 120)); if (s.z > 0) { d += (pen ? 'L' : 'M') + f1(s.x) + ' ' + f1(s.y); pen = true; } else pen = false; } return d; };
  const L = new Labels(), vis = q => pr(q).z > 0.12, lab = { within: [cx - R - 60, cy - R - 16, cx + R + 60, cy + R + 16] };
  if (o.full) {
    out.push(W.peaks.slice(0, 14).map(pk => { const s = pr(V(pk.lon, pk.lat)); return s.z > 0.3 ? peakMark(s.x, s.y) : ''; }).join(''));
    out.push(`<path d="${ringPath(ep2.ring)}" fill="none" stroke="${C.ink}" stroke-width="1" stroke-opacity="0.45"/>`); // the ring being flown, whole and faint
    const legs = tr => tr.slice(1).map((q, i) => arcPath(tr[i], q)).join('');
    const t1 = legs(ep1.trail), t2 = legs(ep2.trail);
    out.push(`<path d="${t1}" fill="none" stroke="${C.bg}" stroke-width="5.5" stroke-linejoin="round"/><path d="${t1}" fill="none" stroke="${C.ink}" stroke-width="2" stroke-dasharray="2 6" stroke-linecap="round"/>`);
    out.push(`<path d="${t2}" fill="none" stroke="${C.bg}" stroke-width="7" stroke-linejoin="round"/><path d="${t2}" fill="none" stroke="${C.ink}" stroke-width="3.2" stroke-linejoin="round"/>`);
    for (const s of now.sites) out.push(`<path d="${arcPath(ep2.here, s.v)}" fill="none" stroke="${C.bg}" stroke-width="5"/><path d="${arcPath(ep2.here, s.v)}" fill="none" stroke="${C.ink}" stroke-width="1.8" stroke-dasharray="7 6"/>`);
    // the last fight is off this ring: the ring has to turn to reach it, and the way there leaves the ring
    out.push(`<path d="${arcPath(ep2.here, ep2.climax.v)}" fill="none" stroke="${C.bg}" stroke-width="4.5"/><path d="${arcPath(ep2.here, ep2.climax.v)}" fill="none" stroke="${C.ink}" stroke-width="1.5" stroke-dasharray="1 5 9 5" stroke-linecap="round"/>`);
  } else if (o.ring) out.push(`<path d="${ringPath(o.ring)}" fill="none" stroke="${C.bg}" stroke-width="5"/><path d="${ringPath(o.ring)}" fill="none" stroke="${C.ink}" stroke-width="2"/>`);
  const k = o.full ? 1 : 0.62, marks = [];
  for (const p of PLACES) { if (!vis(p.v)) continue; const s = pr(p.v); marks.push(flatMark(s.x, s.y, p.kind, state3(p.id), k)); L.block(s.x - 7 * k, s.y - 7 * k, 14 * k, 14 * k); }
  out.push(marks.join(''));
  if (o.full) {
    const top = [];
    ep2.stages.forEach(st => { if (st.taken >= 0) { const s = pr(st.sites[st.taken].v); if (s.z > 0) { top.push(numMark(s.x, s.y - 17, st.col + 1)); L.block(s.x - 10, s.y - 27, 20, 20); } } });
    now.sites.forEach(site => { const s = pr(site.v); if (s.z > 0) { top.push(beacon(s.x, s.y)); L.block(s.x - 13, s.y - 13, 26, 26); } });
    for (const [pl, tag] of [[ep2.climax, `Episode 2 ends at ${ep2.climax.name || low(ep2.climax.label)}`], [villainHome, "Next time: Loupe's home"]]) { const s = pr(pl.v); if (s.z > 0.12) { top.push(homeMark(s.x, s.y)); L.block(s.x - 16, s.y - 16, 32, 32); top.push(L.put(s.x, s.y, tag, { size: 12.5, weight: 600, gap: 20, must: true, ...lab })); } }
    const a = pr(p1), b = pr(p2);
    top.push(youMark(a.x, a.y), p2Mark(b.x, b.y)); L.block(a.x - 9, a.y - 9, 18, 18); L.block(b.x - 10, b.y - 10, 20, 20);
    top.push(L.put(a.x, a.y, 'You', { size: 13, weight: 700, gap: 13, must: true, ...lab }), L.put(b.x, b.y, 'Player two', { size: 13, weight: 700, gap: 13, must: true, ...lab }));
    now.sites.forEach(site => { const s = pr(site.v); if (s.z > 0) top.push(L.put(s.x, s.y, `${site.fight}: ${site.name}`, { size: 12.5, weight: 600, gap: 17, must: true, ...lab })); });
    for (const p of PLACES) { if (!vis(p.v) || p === ep2.climax) continue; const s = pr(p.v), worn = state3(p.id) !== 'standing'; if (p.name || worn || p.kind === 'city') top.push(L.put(s.x, s.y, p.label + (worn ? ` (${state3(p.id)})` : ''), { size: 12, fill: p.name || worn ? C.ink : C.dim, weight: p.name || worn ? 600 : 400, ...lab })); }
    for (const r of [...W.regions, ...W.mountainRanges].filter(r => r.name)) { const q = V(r.lon, r.lat); if (pr(q).z < 0.5) continue; const s = pr(q), w = tw(r.name, 10.5, 2.6); if (L.free(s.x - w / 2, s.y - 11, w, 14)) { L.block(s.x - w / 2, s.y - 11, w, 14); top.push(text(s.x, s.y, r.name.toUpperCase(), { size: 10.5, fill: C.dim, anchor: 'middle', ls: 2.6, weight: 600, halo: true })); } }
    out.push(top.join(''));
  } else if (o.homes) {
    for (const [pl, tag] of [[ep2.climax, ep2.climax.label], [villainHome, "Loupe's home"]]) { const s = pr(pl.v); if (s.z > 0.1) { out.push(`<g transform="translate(${f1(s.x)} ${f1(s.y)}) scale(0.6)">${homeMark(0, 0)}</g>`); L.block(s.x - 10, s.y - 10, 20, 20); out.push(L.put(s.x, s.y, tag, { size: 12, weight: 600, gap: 13, must: true })); } }
    out.push(`<path d="${arcPath(ep2.here, ep2.climax.v)}" fill="none" stroke="${C.ink}" stroke-width="1.5" stroke-dasharray="1 5 9 5" stroke-linecap="round"/>`);
  }
  if (!o.full && o.pair) { const a = pr(p1), b = pr(p2); if (a.z > 0) out.push(`<circle cx="${f1(a.x)}" cy="${f1(a.y)}" r="4" fill="${C.ink}" stroke="${C.bg}" stroke-width="1.5"/>`); if (b.z > 0) out.push(`<path d="M${f1(b.x)} ${f1(b.y - 5)}l5 5l-5 5l-5 -5z" fill="${C.ink}" stroke="${C.bg}" stroke-width="1.5"/>`); }
  return out.join('\n');
}

// --- a band: a real ring read side-on, as the game itself is played. `share` is how much of the lap it shows. ---
function band(x0, base, w, ring, centre, o = {}) {
  const share = o.share || 1, bars = o.bars || 164, bw = w / bars, k = o.k || 1, tall = (o.tall || 80) * k, out = [];
  const X = at => { const d = mod1(at - centre + 0.5) - 0.5; return x0 + (d / share + 0.5) * w; };
  const top = at => { const g = spanAt(ring, mod1(at) * N), h = heightAt(ring, at); return g.water ? base - 5 * k : base - 9 * k - clamp(h, 0, 4600) / 4600 * tall; };
  for (let i = 0; i < bars; i++) {
    const at = centre + ((i + 0.5) / bars - 0.5) * share, g = spanAt(ring, mod1(at) * N), y = top(at);
    out.push(`<rect x="${f1(x0 + i * bw + 0.4)}" y="${f1(y)}" width="${f1(bw - 0.8)}" height="${f1(base - y)}" rx="1.3" fill="${BIO[g.ground] || BIO.plains}"/>`);
  }
  const on = ring.places.filter(p => Math.abs(mod1(p.at - centre + 0.5) - 0.5) < share / 2 - 0.004);
  for (const p of on) out.push(skyMark(X(p.at), top(p.at) + 1, p.kind, state3(p.id), k));
  return { svg: out.join(''), X, on, top };
}

// ---------- A: the band ----------
function sketchA() {
  const o = [rail([['A', 'Continue'], ['B', 'Back'], ['Y', 'Whole planet']])];
  const x0 = 420, w = 820, base = 404, ring = ep2.ring, K = 1.25;
  o.push(kicker(x0, 62, 'Episode 2 · the ring you are flying'), text(x0, 92, `You are over ${hereShort}. Fly left or right to choose the next fight.`, { size: 19 }));
  o.push(globe(1196, 150, 46, norm(add(ep2.here, mul(ep2.climax.v, 0.3))), { N: 900, dot: 4.2, ring, pair: true }), text(1196, 222, 'where this ring runs', { size: 12, fill: C.dim, anchor: 'middle' }));
  const B = band(x0, base, w, ring, ep2.at, { k: K });
  o.push(`<rect x="${x0 - 8}" y="${base}" width="${w + 16}" height="3" fill="${C.edge}"/>`, B.svg);
  const L = new Labels(), top = [];
  let lastX = -999, lift = 0;
  [...now.sites].sort((a, b) => B.X(a.at) - B.X(b.at)).forEach(s => { // this column's choices: a marker above the band, pointing down at each
    const x = B.X(s.at), g = B.top(s.at) - (s.place >= 0 ? 44 : 12);
    lift = x - lastX < 120 && !lift ? 46 : 0; lastX = x; // two choices close together: the second label steps up
    const y = base - 196 - lift;
    top.push(`<path d="M${f1(x)} ${f1(y + 8)}V${f1(g - 8)}" stroke="${C.ink}" stroke-width="1.6" stroke-dasharray="4 4"/><path d="M${f1(x - 6)} ${f1(g - 9)}l6 7l6 -7" fill="none" stroke="${C.ink}" stroke-width="1.6"/>`);
    top.push(text(x, y - 20, s.fight, { size: 16, weight: 700, anchor: 'middle', halo: true }), text(x, y - 2, s.name, { size: 13.5, fill: C.dim, anchor: 'middle', halo: true }));
  });
  const c = B.X(ep2.at);
  top.push(`<path d="M${f1(c)} ${base + 6}v10" stroke="${C.dim}" stroke-width="1.4"/>`, text(c, base + 31, `${hereName}: fight 2, won`, { size: 13, anchor: 'middle', weight: 600, halo: true }));
  L.block(c - 96, base + 16, 192, 20);
  const lane = base - 124; // the two players ride a lane of their own above the skyline
  top.push(youMark(B.X(p1At), lane), text(B.X(p1At), lane - 15, 'You', { size: 13.5, weight: 700, anchor: 'middle', halo: true }));
  top.push(p2Mark(B.X(p2At), lane), text(B.X(p2At), lane - 16, 'Player two', { size: 13.5, weight: 700, anchor: 'middle', halo: true }));
  const chosen = new Set(now.sites.map(s => s.place));
  for (const p of B.on) {
    const pl = byId[p.id], worn = state3(p.id) !== 'standing';
    if (chosen.has(p.id) || (lastWon && lastWon.place === p.id) || !(pl.kind === 'city' || worn || pl.name)) continue;
    const px = B.X(p.at), s = pl.label + (worn ? ` (${state3(p.id)})` : ''), wd = tw(s, 12);
    for (const row of [0, 1, 2]) { const y = base + 26 + row * 17; if (L.free(px - wd / 2 - 3, y - 12, wd + 6, 16)) { L.block(px - wd / 2 - 3, y - 12, wd + 6, 16); top.unshift(`<path d="M${f1(px)} ${base + 5}v${8 + row * 17}" stroke="#3a4257"/>`); top.push(text(px, y + 2, s, { size: 12, fill: worn ? C.ink : C.dim, anchor: 'middle', halo: true })); break; } }
  }
  top.push(text(x0 - 6, base + 80, '‹  the band wraps: keep flying and you come back round  ›', { size: 12.5, fill: C.quiet }));
  o.push(top.join(''));
  const rowY = 528, colW = 164;
  o.push(kicker(x0, rowY - 22, 'Episode 2, fight by fight'));
  ROLE.forEach((role, i) => {
    const x = x0 + i * colW, st = ep2.stages[i], won = st && st.taken >= 0, cur = st && st.taken < 0;
    o.push(`<rect x="${x}" y="${rowY}" width="${colW - 10}" height="64" rx="10" fill="${cur ? '#1b2030' : C.panel}" stroke="${cur ? C.ink : C.edge}" stroke-width="${cur ? 2 : 1}"/>`);
    o.push(numMark(x + 20, rowY + 22, i + 1, won ? { fill: C.ink, ink: C.dark } : {}), text(x + 38, rowY + 27, role, { size: 15, weight: 600 }));
    o.push(text(x + 12, rowY + 50, won ? `${st.sites[st.taken].name}, won` : cur ? 'choose by flying' : i === 4 ? `at ${ep2.climax.name || low(ep2.climax.label)}` : 'not yet known', { size: 12.5, fill: C.dim }));
  });
  const y2 = 628;
  o.push(kicker(x0, y2 - 6, 'The arc so far'));
  const e1 = ep1.stages.map(st => st.sites[st.taken]).concat([{ place: ep1.climax.id, kind: 'city', name: ep1.climax.label }]);
  let x = x0; o.push(text(x, y2 + 22, 'Episode 1, aired:', { size: 13.5, fill: C.dim })); x += 122;
  e1.forEach(s => { o.push(s.place >= 0 ? flatMark(x + 6, y2 + 17, s.kind, state3(s.place)) : `<circle cx="${x + 6}" cy="${y2 + 17}" r="2" fill="${C.quiet}"/>`); const lbl = s.name + (s.place >= 0 && state3(s.place) !== 'standing' ? ` (${state3(s.place)})` : ''); o.push(text(x + 17, y2 + 22, lbl, { size: 12.5, fill: C.dim })); x += 17 + tw(lbl, 12.5) + 14; });
  o.push(text(x0, y2 + 42, `Episode 3, next time: Loupe, at home in ${low(villainHome.label)}.`, { size: 13.5, fill: C.dim }));
  o.push(legend(x0, 694, LEGEND.slice(0, 4)), foot());
  return page(o.join('\n'));
}

// ---------- B: the globe ----------
function sketchB() {
  const o = [rail([['A', 'Continue'], ['B', 'Back'], ['LB RB', 'Turn']])];
  const c = norm([ep2.here, ep2.here, p1, p2, ...now.sites.map(s => s.v), ...ep2.trail, mul(ep2.climax.v, 2), villainHome.v].reduce(add, [0, 0, 0]));
  o.push(globe(800, 348, 272, c, { full: true }));
  o.push(kicker(420, 62, 'Episode 2 · fight 3 of 5'), text(420, 90, `The twist. ${now.sites.length === 3 ? 'Three' : 'Two'} places`, { size: 17 }), text(420, 112, 'to choose from.', { size: 17 }));
  o.push(globe(1178, 548, 82, mul(c, -1), { N: 1700, dot: 5, pair: true, homes: true }), text(1178, 652, 'the far side', { size: 12, fill: C.dim, anchor: 'middle' }));
  const lx = 1092, ly = 62;
  o.push(`<path d="M${lx} ${ly}h34" stroke="${C.ink}" stroke-width="3.2"/>`, text(lx + 44, ly + 4, 'this episode', { size: 13, fill: C.dim }));
  o.push(`<path d="M${lx} ${ly + 24}h34" stroke="${C.ink}" stroke-width="2" stroke-dasharray="2 6" stroke-linecap="round"/>`, text(lx + 44, ly + 28, 'episode 1, aired', { size: 13, fill: C.dim }));
  o.push(`<path d="M${lx} ${ly + 48}h34" stroke="${C.ink}" stroke-width="1.8" stroke-dasharray="7 6"/>`, text(lx + 44, ly + 52, 'where you can fly', { size: 13, fill: C.dim }));
  o.push(`<path d="M${lx} ${ly + 72}h34" stroke="${C.ink}" stroke-width="1" stroke-opacity="0.45"/>`, text(lx + 44, ly + 76, 'the ring you are on', { size: 13, fill: C.dim }));
  o.push(`<path d="M${lx} ${ly + 96}h34" stroke="${C.ink}" stroke-width="1.5" stroke-dasharray="1 5 9 5" stroke-linecap="round"/>`, text(lx + 44, ly + 100, 'the ring turns', { size: 13, fill: C.dim }));
  o.push(`<g transform="translate(${lx + 17} ${ly + 124}) scale(0.55)">${homeMark(0, 0)}</g>`, text(lx + 44, ly + 128, "a fighter's home", { size: 13, fill: C.dim }));
  o.push(legend(420, 692, LEGEND), foot());
  return page(o.join('\n'));
}

// ---------- C: episode cards ----------
function sketchC() {
  const o = [rail([['A', 'Continue'], ['B', 'Back'], ['Y', 'Whole planet']])];
  const last1 = flown1[flown1.length - 1] || ep1.stages[3].sites[ep1.stages[3].taken], vring = ringOf(villainHome) || RINGS[2], vh = vring.places.find(p => p.id === villainHome.id);
  const cards = [
    { n: 1, chip: 'AIRED · WON', family: 'A rivalry game', pin: ep1.climax.v, head: last1.name, ring: RINGS[1], at: last1.at, ep: ep1, line: `Ended at ${ep1.climax.name || low(ep1.climax.label)}` },
    { n: 2, chip: 'NOW · FIGHT 3 OF 5', family: 'A rescue', pin: ep2.here, head: hereName, ring: ep2.ring, at: ep2.at, ep: ep2, line: `You are over ${hereShort}` },
    { n: 3, chip: 'NEXT TIME', family: 'The finale', pin: villainHome.v, head: villainHome.label, ring: vring, at: vh ? vh.at : 0, ep: null, line: `Loupe, at home in ${low(villainHome.label)}` },
  ];
  const cw = 270, ch = 330, y0 = 44;
  cards.forEach((cd, i) => {
    const x = 410 + i * (cw + 15), lit = i === 1;
    o.push(`<rect x="${x}" y="${y0}" width="${cw}" height="${ch}" rx="16" fill="${C.panel}" stroke="${lit ? C.ink : C.edge}" stroke-width="${lit ? 2.5 : 1}"/>`);
    // the vignette: a fifth of this episode's ring, side-on, with its real skyline
    o.push(`<clipPath id="v${i}"><rect x="${x + 10}" y="${y0 + 10}" width="${cw - 20}" height="118" rx="9"/></clipPath><g clip-path="url(#v${i})"><rect x="${x + 10}" y="${y0 + 10}" width="${cw - 20}" height="118" fill="${C.sea}"/>${band(x + 10, y0 + 128, cw - 20, cd.ring, cd.at, { share: 0.2, bars: 44, k: 1.1, tall: 62 }).svg}</g>`);
    o.push(text(x + 20, y0 + 32, cd.head, { size: 12.5, weight: 600, halo: true }));
    o.push(kicker(x + 18, y0 + 158, 'Episode ' + cd.n), text(x + 18, y0 + 190, cd.family, { size: 24, weight: 600, fill: i === 2 ? C.dim : C.ink }));
    const chw = tw(cd.chip, 11.5, 1.2) + 22;
    o.push(`<rect x="${x + 18}" y="${y0 + 204}" width="${f1(chw)}" height="24" rx="12" fill="${lit ? C.ink : 'none'}" stroke="${lit ? C.ink : '#5a6176'}" stroke-width="1.3"/>`, text(x + 18 + chw / 2, y0 + 220.5, cd.chip, { size: 11.5, weight: 700, ls: 1.2, anchor: 'middle', fill: lit ? C.dark : C.dim }));
    for (let k = 0; k < 5; k++) { // five fights as pips: won is solid, now is a ring, to come is a dot
      const px = x + 30 + k * 30, py = y0 + 256, won = cd.ep && cd.ep.done > k;
      o.push(won ? `<circle cx="${px}" cy="${py}" r="8" fill="${C.ink}"/>` : (cd.ep && cd.ep.done === k) ? `<circle cx="${px}" cy="${py}" r="8" fill="none" stroke="${C.ink}" stroke-width="2.5"/>` : `<circle cx="${px}" cy="${py}" r="3" fill="${C.quiet}"/>`);
      if (k < 4) o.push(`<path d="M${px + 11} ${py}h8" stroke="${C.edge}" stroke-width="2"/>`);
    }
    o.push(text(x + 18, y0 + 290, cd.line, { size: 14.5 }));
    const changed = cd.ep ? [...new Set(cd.ep.stages.filter(s => s.taken >= 0).map(s => s.sites[s.taken].place).concat(cd.ep.done >= 5 ? [cd.ep.climax.id] : []))].filter(id => id >= 0 && state3(id) !== 'standing') : [];
    const nd = changed.filter(id => state3(id) === 'damaged').length, nf = changed.length - nd;
    o.push(text(x + 18, y0 + 312, !cd.ep ? 'Not yet aired' : changed.length ? [nd ? `${nd} ${nd === 1 ? 'place' : 'places'} damaged` : '', nf ? `${nf} fallen` : ''].filter(Boolean).join(', ') : 'Every place still standing', { size: 12.5, fill: C.dim }));
  });
  // the whole planet, flat, with a numbered pin for each episode
  const mx = 480, my = 404, mw = 720, r0 = 11, r1 = 61, cell = mw / SW, mh = (r1 - r0) * cell;
  const fx = lon => mx + (lon + 180) / 360 * mw, fy = lat => my + ((90 - lat) / 180 * SH - r0) * cell;
  const inMap = lat => { const y = fy(lat); return y > my + 4 && y < my + mh - 4; };
  o.push(`<rect x="${mx - 8}" y="${my - 8}" width="${mw + 16}" height="${f1(mh + 16)}" rx="12" fill="${C.sea}" stroke="${C.edge}"/>`);
  const runs = {};
  for (let r = r0; r < r1; r++) for (let cc = 0; cc < SW; cc++) { const b = W.surface.legend[W.surface.biomeRows[r][cc]]; if (b !== 'ocean') (runs[b] = runs[b] || []).push(`M${f1(mx + (cc + 0.5) * cell)} ${f1(my + (r - r0 + 0.5) * cell)}h.01`); }
  for (const [b, d] of Object.entries(runs)) o.push(`<path d="${d.join('')}" stroke="${BIO[b]}" stroke-width="3.9" stroke-linecap="round" fill="none"/>`);
  const flatPath = pts => { let d = '', last = null; for (const q of pts) { const [lo, la] = lonlat(q); if (!inMap(la)) { last = null; continue; } const x = fx(lo), y = fy(la); d += (last !== null && Math.abs(x - last) < 200 ? 'L' : 'M') + f1(x) + ' ' + f1(y); last = x; } return d; };
  const dense = tr => tr.slice(1).flatMap((q, i) => Array.from({ length: 21 }, (_, k) => slerp(tr[i], q, k / 20)));
  o.push(`<path d="${flatPath(dense(ep1.trail))}" fill="none" stroke="${C.bg}" stroke-width="5"/><path d="${flatPath(dense(ep1.trail))}" fill="none" stroke="${C.ink}" stroke-width="2" stroke-dasharray="2 6" stroke-linecap="round"/>`);
  o.push(`<path d="${flatPath(dense(ep2.trail))}" fill="none" stroke="${C.bg}" stroke-width="6.5"/><path d="${flatPath(dense(ep2.trail))}" fill="none" stroke="${C.ink}" stroke-width="3"/>`);
  const L = new Labels(), tops = [], within = [mx, my, mx + mw, my + mh];
  for (const p of PLACES) { if (!inMap(p.lat)) continue; const x = fx(p.lon), y = fy(p.lat); o.push(flatMark(x, y, p.kind, state3(p.id), 0.8)); L.block(x - 6, y - 6, 12, 12); }
  const a = lonlat(p1), b = lonlat(p2);
  L.block(fx(a[0]) - 9, fy(a[1]) - 9, 18, 18); L.block(fx(b[0]) - 10, fy(b[1]) - 10, 20, 20);
  // the two players carry no name here: the map is small, and the legend under it says which shape is which
  cards.forEach(cd => { // each episode's numbered pin takes the first free corner beside its place
    const [lo, la] = lonlat(cd.pin), x = fx(lo), y = fy(la);
    const [dx, dy] = [[15, -15], [-15, -15], [15, 15], [-15, 15], [0, -26], [0, 26], [-28, 0], [28, 0], [-30, -30], [30, 30]].find(([dx, dy]) => L.free(x + dx - 12, y + dy - 12, 24, 24)) || [15, -15];
    tops.push(numMark(x + dx, y + dy, cd.n, { r: 11, fill: C.ink, ink: C.dark })); L.block(x + dx - 12, y + dy - 12, 24, 24);
  });
  for (const p of PLACES) { const worn = state3(p.id) !== 'standing'; if ((p.name || worn || p.kind === 'city') && inMap(p.lat)) tops.push(L.put(fx(p.lon), fy(p.lat), p.label, { size: 11.5, weight: p.name || worn ? 600 : 400, fill: p.name || worn ? C.ink : C.dim, gap: 8, within })); }
  for (const r of [...W.regions, ...W.mountainRanges].filter(r => r.name && inMap(r.lat))) { const x = fx(r.lon), y = fy(r.lat), w = tw(r.name, 10, 2.4); if (L.free(x - w / 2, y - 10, w, 13)) { L.block(x - w / 2, y - 10, w, 13); tops.push(text(x, y, r.name.toUpperCase(), { size: 10, fill: C.dim, anchor: 'middle', ls: 2.4, weight: 600, halo: true })); } }
  tops.push(youMark(fx(a[0]), fy(a[1])), p2Mark(fx(b[0]), fy(b[1]))); // the players go on last, over everything
  o.push(tops.join(''), legend(480, 692, LEGEND), foot());
  return page(o.join('\n'));
}

for (const [name, make] of [['map-a-band', sketchA], ['map-b-globe', sketchB], ['map-c-cards', sketchC]]) {
  const s = make();
  fs.writeFileSync(path.join(TOY, 'sketches', name + SUFFIX + '.svg'), s);
  console.log(name + SUFFIX + '.svg', (s.length / 1024).toFixed(0) + ' KB');
}
const told = e => e.stages.map(s => s.taken >= 0 ? s.sites[s.taken].name : '[' + s.sites.map(x => `${x.fight} ${x.name} ${x.d}`).join(' / ') + ']').join(' > ');
console.log('hub', hub.label, '| ep1', told(ep1), '>', climax1.label, '| ep2', told(ep2), '>', hub.label, '| villain', villainHome.label);
console.log('wear', Object.entries(wear).map(([id, b]) => id + ' ' + byId[id].label + ':' + b).join(', '));
