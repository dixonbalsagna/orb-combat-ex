// Reads any ring of a planet from its grid-<seed>-<size>.json (World; campaign_map_export.gd --grid). Plain script, no libraries:
// paste it into a page, or require() it in Node. Nothing in the game uses it.
//
//   const planet = openGrid(gridJson);                    // once for each planet
//   const ring = readRing(planet, lat, lon, heading);     // heading: degrees clockwise from north (0 north, 90 east); bigger is to the right
//   ring.heights[k], ring.ground[k]                       // k = 0..479, evenly round the lap from the point; the same samples as heights480
//   ring.places                                           // [{id, kind, col, at, halfCols, offsetUnits}] the ring passes; offsetUnits positive is to the right
//
// It levels the ground under towns and cities as a match does. It has no lakes and not the ragged edges between grounds.
(function (root) {
  'use strict';
  const D = Math.PI / 180;
  const vec = (lat, lon) => [Math.cos(lat * D) * Math.cos(lon * D), Math.cos(lat * D) * Math.sin(lon * D), Math.sin(lat * D)];
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const bytes = text => Uint8Array.from(atob(text), c => c.charCodeAt(0));
  const mod = (a, n) => ((a % n) + n) % n;

  function openGrid(g) {
    const widths = g.rowWidths, start = [0];
    for (const w of widths) start.push(start[start.length - 1] + w);
    const total = start[widths.length];
    const code = bytes(g.height.bytes), heights = new Float32Array(total);
    for (let i = 0; i < total; i++) { const c = (code[i] - g.height.zero) / g.height.scale; heights[i] = c * Math.abs(c); }
    const runs = bytes(g.ground.runs), ground = new Uint8Array(total);
    for (let i = 0, at = 0; i < runs.length; i += 2) { ground.fill(runs[i + 1], at, at + runs[i]); at += runs[i]; }
    return { grid: g, widths, start, heights, ground, names: g.ground.names, ncols: g.planet.ringColumns,
      radius: g.planet.ringColumns * g.planet.columnUnits / (2 * Math.PI) };
  }

  // The ground at a unit direction: the height between the four nearest cells, and the ground of the nearest of them.
  function sample(p, q) {
    const rows = p.widths.length;
    const lat = Math.asin(Math.max(-1, Math.min(1, q[2]))) / D, lon = Math.atan2(q[1], q[0]) / D;
    const fy = (90 - lat) * rows / 180 - 0.5, r0 = Math.floor(fy), ty = fy - r0;
    let height = 0, near = -1, dry = -1, nearW = -1, dryW = -1;
    for (const [row, wy] of [[r0, 1 - ty], [r0 + 1, ty]]) {
      const r = Math.max(0, Math.min(rows - 1, row)), w = p.widths[r];
      const fx = (lon + 180) * w / 360 - 0.5, c0 = Math.floor(fx), tx = fx - c0;
      for (const [col, wx] of [[c0, 1 - tx], [c0 + 1, tx]]) {
        const i = p.start[r] + mod(col, w), weight = wx * wy;
        height += p.heights[i] * weight;
        if (weight > nearW) { nearW = weight; near = i; }
        if (p.heights[i] >= 0 && weight > dryW) { dryW = weight; dry = i; }
      }
    }
    return { height, fine: p.ground[near], dryFine: dry < 0 ? -1 : p.ground[dry] };
  }

  function readRing(p, lat, lon, heading, count) {
    const n = count || 480, N = p.ncols, mid = Math.floor(N / 2), R = p.radius, COL = p.grid.planet.columnUnits, S = p.grid.settle;
    const T = vec(lat, lon), la = lat * D, lo = lon * D, h = heading * D;
    const north = [-Math.sin(la) * Math.cos(lo), -Math.sin(la) * Math.sin(lo), Math.cos(la)], east = [-Math.sin(lo), Math.cos(lo), 0];
    const v = north.map((x, i) => x * Math.cos(h) + east[i] * Math.sin(h));
    const right = [v[1] * T[2] - v[2] * T[1], v[2] * T[0] - v[0] * T[2], v[0] * T[1] - v[1] * T[0]];
    // as in the game, a column's index i runs 0..N-1 with the asked point at the middle
    const at = i => { const t = (i - mid) * 2 * Math.PI / N; return sample(p, T.map((x, k) => x * Math.cos(t) + v[k] * Math.sin(t))); };
    const places = [], chords = [];
    for (const [id, kind, plat, plon, radius] of p.grid.places) {
      const q = vec(plat, plon), off = R * Math.asin(Math.max(-1, Math.min(1, dot(right, q))));
      if (Math.abs(off) >= (kind === 'c' ? S.cityReach : S.townReach) * radius) continue;
      const col = mod(mid + Math.floor(Math.atan2(dot(q, v), dot(q, T)) * R / COL + 0.5), N);
      const half = Math.sqrt(Math.max(0, radius * radius - off * off)), hc = Math.floor(half / COL), rel = mod(col - mid, N);
      places.push({ id, kind: kind === 'c' ? 'city' : 'town', col: rel, at: rel / N, halfCols: Math.round(half / COL), offsetUnits: Math.round(off) });
      let c0 = Math.max(0, col - hc), c1 = Math.min(N - 1, col + hc);
      while (c0 < c1 && at(c0).height < S.trim) c0++;
      while (c1 > c0 && at(c1).height < S.trim) c1--;
      if (c1 - c0 >= S.minCols) chords.push({ kind, c0, c1 });
    }
    places.sort((a, b) => a.at - b.at || a.id - b.id);
    const heights = new Array(n), ground = new Array(n), B = S.blendCols;
    for (let k = 0; k < n; k++) {
      const i = mod(mid + Math.floor(k * N / n), N), s = at(i);
      let g = s.height, town = null;
      for (const c of chords) if (i >= c.c0 && i <= c.c1 && s.height >= 0) town = c.kind === 'c' ? 'city' : 'town';
      for (const c of chords) {
        for (const j of [i, i - N, i + N]) { // the platform wraps round the ends of the column list
          if (j < c.c0 - B || j > c.c1 + B || g >= S.floor || g < S.trim) continue;
          let w = 1;
          if (j < c.c0 + B) w = Math.max(0, Math.min(1, (j - (c.c0 - B)) / (2 * B)));
          if (j > c.c1 - B) w = Math.min(w, Math.max(0, Math.min(1, (c.c1 + B - j) / (2 * B))));
          w = w * w * (3 - 2 * w);
          g += (S.floor - g) * w;
        }
      }
      heights[k] = Math.round(g);
      let name = p.names[s.fine];
      if (town) name = town;
      else if (g < 0) name = name === 'sea_ice' ? 'sea_ice' : 'ocean';
      else if (name === 'ocean' || name === 'sea_ice') name = s.dryFine >= 0 ? p.names[s.dryFine] : 'beach';
      ground[k] = name;
    }
    return { heights, ground, places };
  }

  const api = { openGrid, readRing };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else Object.assign(root, api);
})(typeof globalThis !== 'undefined' ? globalThis : this);
