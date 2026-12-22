// What rock lies at a place, from why the ground is there. The reasons are the ones plates.mjs works out for the height anyway (S.why): nothing here reads noise of its own.
// The kinds are World's (docs/world/planet-with-bones.md 1.4). Never from climate, so the rock is the same on a cold and a warm planet.
export const ROCKS = ['sea floor', 'lava', 'rift', 'folded range', 'worn range', 'old high ground', 'old sea bed', 'river and desert beds'];
export const PR = { volc: 0.55, hot: 0.2, land: 0.5, rift: 0.25, fold: 0.16, old: 0.25, shield: 0.56, seaBed: 0.16 };
// w: S.why, v: S.volc, both straight after the ground was read there. Returns an index into ROCKS.
export function rockAt(w, v, P = PR) {
  if (v > P.volc || w.hot > P.hot) return 1;                    // volcanoes and lava fields, on land or as islands
  if (w.rift > P.rift && w.land > P.land) return 2;             // pulling apart: dark lava rock and tilted beds
  if (w.land <= P.land) return 0;                               // dark lava rock under mud
  if (w.fold > P.fold) return 3;                                // two continents colliding: beds stood on edge, granite where it is highest
  if (w.old > P.old) return 4;                                  // an old range worn down to its hard core
  if (w.rel > P.shield) return 5;                               // high, quiet ground in the middle of a plate: bare hard rock
  return w.crust < P.seaBed ? 6 : 7;                            // low ground near the old shoreline was a shallow sea (pale limestone); the rest is flat beds of sandstone and shale
}
// How far the beds are lifted, folded or tilted there: 0 flat, 1 standing on edge.
export const bent = (w) => Math.min(1, 1.6 * w.fold + 0.5 * w.rift + 0.35 * w.old);
