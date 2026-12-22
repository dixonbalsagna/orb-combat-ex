// Plains soil: meadow turf over brown soil over rock. Peels, tears and crumbles into clods.
const tuft = (x, z, h, c) => ({ x, z, y: 0, draw: (cam) => {
  const [sx, sy] = cam.proj([x, 0, z]), s = cam.scale([x, 0, z]) * h;
  if (s < 3) return '';
  return `<path d="M ${sx - s * 0.45} ${sy} L ${sx - s * 0.36} ${sy - s * 0.75} L ${sx - s * 0.14} ${sy - s * 0.3} L ${sx + s * 0.04} ${sy - s} L ${sx + s * 0.18} ${sy - s * 0.3} L ${sx + s * 0.44} ${sy - s * 0.7} L ${sx + s * 0.45} ${sy} Z" fill="${c}"/>`;
} });
export default {
  title: 'Plains soil',
  line: 'Meadow: turf over brown soil over rock. Tones from the plains row of biomes.json.',
  breaks: 'It tears. Turf peels back in flaps (green side up, brown side showing), soil breaks into clods, and rock shows only in deep holes.',
  states: { healthy: 'patches and tufts', scuffed: 'brown skids, flattened grass', broken: 'turf flaps round a bowl', wrecked: 'open earth, rock at the bottom' },
  sky: { top: '#2f7cc4', horizon: '#c4e0ee' },
  surface: { base: '#70a246', cellW: 60, jitter: 0.34, patches: [['#7eb14b', 0.22], ['#5d8d3d', 0.18], ['#7ca849', 0.08]] },
  scuffTone: '#6b5338',   // the grass is scraped off first, so skids go brown
  layers: [
    { to: 24, label: 'turf', tones: ['#4e7c36'] },
    { to: 90, label: 'subsoil', tones: ['#6b5338'] },
    { to: 9999, label: 'rock', every: 60, tones: ['#7e7a6e', '#5a574e'] },
  ],
  crack: { src: '#6b5338', style: 'star', throat: '#372e26', lip: '#c4b49a' },
  piece: { style: 'flap', top: '#7eb14b', side: '#6b5338', style2: 'clod', top2: '#8a6b47', side2: '#6b5338' },
  testTones: ['#6b5338'],
  crater: { radius: 1, depth: 1, steep: 1, cracks: 0.75, sides: 24, rough: 0.2, rim: 1.1 },
  rim: { style: 'collar', tone: '#7d5f3e', top: '#7eb14b', side: '#6b5338', gaps: 0.45, max: 0.6 },
  trench: { depth: 86, profile: [[1, 0], [0.84, 0.5], [0.56, 0.93], [0, 1]], rough: 0.07, segs: 24 },
  trenchLine: 'He came in low from the left. Turf peels back along a furrow, clods ride the edges, and the soil he pushed ends in a heap and a fan.',
  cutNote: 'Turf 24 units, subsoil to 90, then level rock beds. The first two follow the old surface.',
  ground(G, cam, K, { world }) {   // bare earth round each hole, where the turf is gone
    return world.craters.map((c, i) => G.patch(cam, G.blotch(c.x, c.z, c.r * 1.34, c.r * 1.2, 80 + i, 16, 0.55), '#8a6b47') + G.patch(cam, G.blotch(c.x, c.z, c.r * 1.14, c.r * 1.04, 90 + i, 14, 0.3), '#6b5338')).join('');
  },
  cover(G, K, { x0, x1 }) {
    const r = G.rng(17), list = [];
    for (let i = 0; i < 230; i++) list.push(tuft(x0 * 0.6 + r() * (x1 - x0) * 0.6, -450 + r() * 1500, 16 + r() * 18, i % 3 ? '#3b7634' : '#4f9040'));
    for (let i = 0; i < 16; i++) list.push(G.piece({ x: x0 * 0.5 + r() * (x1 - x0) * 0.5, z: -380 + r() * 1200, size: 14 + r() * 22, seed: 40 + i, style: 'block', top: '#908a77', side: '#7e7a6e' }));
    return list;
  },
  rules: [
    'Cracks: star of 7, shorter than on rock (soil gives), width 3 / 8 / 16 units.',
    'Pieces: turf flaps (height 0.14 of length) and rounded clods, three sizes.',
    'Largest piece: 0.2 / 0.7 / 1.2 body heights (scuffed / broken / wrecked).',
    'A collar of bare earth, two flat steps, 1.34 times the hole across.',
    'Crater: a round bowl with a torn collar of thrown-up soil and folded turf (rim 1.1).',
  ],
};
