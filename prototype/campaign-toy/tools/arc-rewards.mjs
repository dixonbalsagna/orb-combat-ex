// A small model for workshopping story length against rewards. Nothing here is in the game.
//
//   node prototype/campaign-toy/tools/arc-rewards.mjs
//
// Orb, 10 December 2026: players might start with single-episode arcs, then unlock longer ones (four at
// most?) that reward "significantly better bonuses than the same number of single episode arcs".
//
// Game Design's provisional ruling of the same day (docs/design/rulings-2026-12-10.md): no reward rolls.
// After each won fight the player picks one of three looks, and how showy each of the three is depends
// only on which episode of the story it is. Nothing is drawn by chance. A story's finale adds a promise
// shown before the story starts. The toy (index.html) carries the same table and its check holds the sums.
export const TIERS = ['Plain', 'Fine', 'Rare', 'Showpiece'];
export const SLOTS = {
  fight: [[0, 0, 1], [0, 1, 1], [1, 1, 1], [1, 1, 1]],   // by episode of the story: the three on offer after a fight
  last: [[0, 0, 1], [1, 1, 2], [1, 2, 2], [1, 2, 2]],    // after the episode's last fight
  end: [[0, 1, 2], [1, 1, 2], [1, 2, 2], [2, 2, 2]],     // the pick at the episode's end
  third4: [1, 2, 2],                                     // the fourth episode's third fight
};
export const PROMISE = [-1, -1, 2, 3];                   // the finale's promise by length: none, none, a Rare, a Showpiece
export const slotsFor = (depth, fight) => (fight === 4 ? SLOTS.last[depth] : depth === 3 && fight === 2 ? SLOTS.third4 : SLOTS.fight[depth]);

// What one story of a given length pays if every fight is won and the showiest of each three is taken.
export function storyPays(len) {
  const got = [0, 0, 0, 0];
  for (let d = 0; d < len; d++) { for (let f = 0; f < 5; f++) got[Math.max(...slotsFor(d, f))]++; got[Math.max(...SLOTS.end[d])]++; }
  if (PROMISE[len - 1] >= 0) got[PROMISE[len - 1]]++;
  return got;
}

const row = (name, g) => name.padEnd(24) + g.map(x => String(x).padStart(10)).join('') + String(g[2] + g[3]).padStart(16);
console.log(''.padEnd(24) + TIERS.map(t => t.padStart(10)).join('') + '  rare or better');
for (let len = 1; len <= 4; len++) console.log(row('a story of ' + len, storyPays(len)));
console.log('\nThe same four episodes, played four ways:');
const ways = { 'four one-offs': [1, 1, 1, 1], 'two stories of two': [2, 2], 'a three and a one-off': [3, 1], 'one story of four': [4] };
for (const [name, lens] of Object.entries(ways)) { const s = [0, 0, 0, 0]; lens.forEach(l => storyPays(l).forEach((x, t) => { s[t] += x; })); console.log(row(name, s)); }
