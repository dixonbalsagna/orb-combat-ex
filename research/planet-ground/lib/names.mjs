// The lab's shared names, in one place, so World's "bones" page can replace them (docs/ep/proposals/planet-and-ground.md, stream 1).
export const KINDS = ['layered', 'rock', 'sand', 'ice', 'permafrost', 'wet', 'forest', 'volcanic', 'city'];
// What a point can be made of. Colour is for the lab's own pictures only: Art owns the look.
export const MAT = {
  hardA: [148, 131, 109], hardB: [167, 157, 136], hardC: [163, 154, 139], softA: [101, 93, 85], softB: [122, 108, 92], softC: [108, 114, 102], seam: [162, 89, 31],   // sandstone, limestone, granite; shale, soft sandstone, schist; the iron seam (Art's tones, art/concepts/broken-ground/materials.json)
  rock: [138, 138, 142], rockDeep: [112, 112, 120], top: [124, 128, 84], soil: [122, 88, 58], subsoil: [152, 116, 78], sand: [218, 188, 130], sandDamp: [172, 140, 94],
  ice: [196, 222, 232], iceDeep: [128, 178, 204], water: [46, 98, 128], snow: [232, 236, 240], frozen: [120, 108, 98], wedge: [186, 210, 220], mud: [92, 76, 58], turf: [92, 122, 62], litter: [98, 78, 46],
  basalt: [84, 82, 88], basaltTop: [104, 96, 96], ash: [92, 84, 82], scoria: [128, 66, 52], hot: [236, 120, 44], glass: [52, 44, 50],
  asphalt: [82, 84, 90], paint: [232, 226, 200], paving: [168, 164, 156], base: [142, 132, 118], pipe: [96, 120, 128], concrete: [156, 154, 150],
};
// The blows. R: radius of the cut, D: its depth as a share of R; len: length in R for the long ones. 1 unit is about 2.4 cm: a fighter is 75 units.
// R follows the game: 160 x sqrt(energy); energies 1, 2.1, 4.3, 9 for tiers 1 to 4 (data/biomes/craters.json), 1,245 a top fighter's full send, 8,320 the most.
export const BLOWS = {
  stomp: { R: 80, D: 0.10, shape: 'round' },
  slam: { R: 232, D: 0.22, shape: 'round' },
  bigslam: { R: 480, D: 0.22, shape: 'round' },
  body: { R: 170, D: 0.20, len: 3.2, shape: 'body' },        // a body thrown in at a low angle: deep where it lands, shallow where it stops
  trench: { R: 120, D: 0.55, len: 9, shape: 'line' },        // a dragged or ploughed trench
  beam: { R: 95, D: 1.10, len: 12, shape: 'line', hot: 1 },  // a beam's scar: narrow, deep, scorched
  full: { R: 1245, D: 0.22, shape: 'round' },
  // the trench a skidding body leaves (docs/design/ground-that-breaks.md 1.9). R is half its width; depth and length by tier, in units: 1 body height is 75
  skid1: { R: 116, D: 0.52, len: 7.1, shape: 'skid' }, skid2: { R: 139, D: 0.65, len: 9.7, shape: 'skid' }, skid3: { R: 172, D: 0.70, len: 13.1, shape: 'skid' }, skid4: { R: 221, D: 0.75, len: 16.3, shape: 'skid' },
};
