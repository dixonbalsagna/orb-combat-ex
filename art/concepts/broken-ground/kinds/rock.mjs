// Bare rock (mountain tops, outcrops). Splits into slabs; shows its beds in the wall.
export default {
  title: 'Layered rock',
  line: 'Mountain tops and outcrops: rock with no soil over it, in beds. Surface tones from the mountains row; bed tones from materials.json.',
  breaks: 'It does not bulge or slump. It cracks in a star, splits into flat slabs and angular blocks, and the wall shows level beds.',
  states: { healthy: 'broad facets, a few stones', scuffed: 'pale chips and hairlines', broken: 'star cracks, a shelf of slabs', wrecked: 'ledges, tipped slabs, block field' },
  sky: { top: '#3a82c8', horizon: '#c4daea' },
  surface: { base: '#7e786c', cellW: 76, cellD: 64, jitter: 0.34, patches: [['#8b8476', 0.22], ['#706a60', 0.18], ['#97907f', 0.07]] },
  scuffTone: '#d8d0bc',   // a scrape on rock shows paler stone, so the streaks go light before they go dark
  // bed rocks as World names them, tones from materials.json: told apart by light and dark, close in hue,
  // with one strong colour, the iron seam. Uneven beds, never the same order twice in one hole.
  layers: [
    { to: 22, label: 'weathered skin', tones: ['#a39a88'] },
    { to: 70, label: 'shale', tones: ['#655d55'] },
    { to: 84, label: 'limestone', tones: ['#a79d88'] },
    { to: 94, label: 'sandstone', tones: ['#857663'] },
    { to: 106, label: 'iron seam', key: true, tones: ['#a2591f'] },
    { to: 150, label: 'limestone', tones: ['#a79d88'] },
    { to: 160, label: 'shale', tones: ['#655d55'] },
    { to: 172, label: 'sandstone', tones: ['#94836d'] },
    { to: 9999, label: 'granite', tones: ['#a39a8b'] },
  ],
  crack: { src: '#524e46', style: 'star', throat: '#2c2b2d', lip: '#cabfa7' },
  piece: { style: 'slab', top: '#aea28a', side: '#7e786c', style2: 'block', top2: '#8f8878', side2: '#6b665c' },
  crater: { radius: 0.95, depth: 1.1, steep: 1.4, cracks: 1, sides: 13, rough: 0.34, ledged: true, ledgesAt: [70, 132], rim: 0.6, shallow: { ledgesAt: [22] } },
  rim: { style: 'slabs', tone: '#948975', gaps: 0.34, width: 1.26, max: 0.75 },
  cutScale: 1.0,
  trench: { profile: [[1, 0], [0.86, 0.48], [0.62, 0.48], [0.5, 1], [0, 1]], rough: 0.42, segs: 16 },   // stepped: a ledge along each wall
  trenchLine: 'He came in low from the left. Rock takes it as a stepped cut, slabs tipped out along both edges, then a heap and a fan of blocks where he stopped.',
  closeView: { span: 520, deg: 30, at: [-80, -60, -20], dist: 700, cy: 0.5 },
  firstLine: 'Rock breaks along its beds: a many-cornered hole, a ledge on each hard bed, blocks caught on the ledges. One rust-red iron seam sits at the same height in both.',
  cutNote: 'Beds are level by height, so both holes show the same ones. Each ledge sits on a hard bed.',
  cover(G, K, { x0, x1 }) {
    const r = G.rng(91);
    return Array.from({ length: 46 }, (_, i) => {
      const x = x0 * 0.6 + r() * (x1 - x0) * 0.6, z = -420 + r() * 1300, big = i % 7 === 0;
      return G.piece({ x, z, size: big ? 56 : 14 + r() * 16, seed: 700 + i, style: 'block', top: '#aea28a', side: '#7e786c' });
    });
  },
  rules: [
    'Cracks: star of 7 from the blow, forks on every other arm, width 3 / 8 / 16 units.',
    'Pieces: flat slabs (height 0.2 of length) and blocks, three sizes 1 : 0.6 : 0.35.',
    'Largest slab: 0.2 / 0.7 / 1.2 body heights (scuffed / broken / wrecked).',
    'Crater: many-cornered, a ledge on each hard bed; a rim of slabs tipped outward (rim 0.6).',
    'Never black: walls and floor stay at L 20 or more, crack throats at 22.',
  ],
};
