// A small model for workshopping arc length against rewards. Nothing here is in the game.
//
//   node prototype/campaign-toy/tools/arc-rewards.mjs
//
// Orb, 10 December 2026: players might start with single-episode arcs, then unlock longer ones (four at
// most?) that reward "significantly better bonuses than the same number of single episode arcs".
//
// The model keeps the rules the game already has (docs/design/unlocks.md): no purchases, no loot boxes,
// no reward rolls. A reward is always a pick of three that the player is shown, and the finale's bonus
// is a promise shown before the arc starts. What changes with depth is how showy the three on offer are.
//
// Every number is a first value to argue with.
export const TIERS = ['Plain', 'Fine', 'Rare', 'Showpiece'];
export const MODEL = {
  fightsPerEpisode: 5,      // each won fight: a pick of three
  haulPicks: 1,             // each episode's end: one more pick of three
  // How showy each of the three on offer is, by how deep into the arc the episode is (per cent).
  depth: [
    [70, 25, 5, 0],         // episode 1 of an arc
    [55, 32, 12, 1],        // episode 2
    [40, 37, 20, 3],        // episode 3
    [28, 38, 28, 6],        // episode 4
  ],
  // The finale's promise, by the arc's length: extra rewards of a named tier, shown before the arc starts.
  finale: { 1: [0, 0, 0, 0], 2: [0, 0, 1, 0], 3: [0, 0, 2, 0], 4: [0, 0, 2, 1] },
  minutesPerEpisode: 45,
};

// The best of three, when each of the three is drawn from the same weights: the chance the best is each tier.
export function bestOfThree(weights) {
  const p = weights.map(w => w / 100), out = [];
  let below = 0;
  for (let t = 0; t < p.length; t++) { const upTo = below + p[t]; out.push(upTo ** 3 - below ** 3); below = upTo; }
  return out;
}
// What one arc of a given length pays, on average, if every fight is won and the best of three is taken.
export function arcPays(len, M = MODEL) {
  const sum = [0, 0, 0, 0];
  for (let e = 0; e < len; e++) { const b = bestOfThree(M.depth[e]); for (let t = 0; t < 4; t++) sum[t] += b[t] * (M.fightsPerEpisode + M.haulPicks); }
  for (let t = 0; t < 4; t++) sum[t] += M.finale[len][t];
  return sum;
}

if (import.meta.url === `file:///${process.argv[1].replace(/\\/g, '/')}` || process.argv[1].endsWith('arc-rewards.mjs')) {
  const f = x => x.toFixed(1).padStart(6);
  console.log('One arc, every fight won, best of three taken:');
  console.log('length  minutes  ' + TIERS.map(t => t.padStart(9)).join('') + '   rare or better');
  for (let len = 1; len <= 4; len++) { const a = arcPays(len); console.log(String(len).padStart(4) + String(len * MODEL.minutesPerEpisode).padStart(9) + '   ' + a.map(x => f(x) + '   ').join('') + f(a[2] + a[3])); }
  console.log('\nThe same four episodes, played four ways:');
  const ways = { 'four single arcs': [1, 1, 1, 1], 'two arcs of two': [2, 2], 'a three and a single': [3, 1], 'one arc of four': [4] };
  for (const [name, lens] of Object.entries(ways)) { const s = [0, 0, 0, 0]; lens.forEach(l => arcPays(l).forEach((x, t) => { s[t] += x; })); console.log(name.padEnd(22) + s.map(x => f(x) + '   ').join('') + f(s[2] + s[3])); }
}
