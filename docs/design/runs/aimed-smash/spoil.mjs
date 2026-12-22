// How often a pack blow spoils a charge, on paper. node docs/design/runs/aimed-smash/spoil.mjs
// Three enemies' turns at a player at once (data/fight/horde.json perPlayer), each landing one blow every P ticks at a random moment.
// P is set so today's rule gives Encounter's count for the hold alone: 36 of 89 spoiled, held 30 ticks (tier 1, level 2, wave 1, both seeds). The least P can be is about 139.
// Encounter also measured press to hit: 53 of 89 spoiled (60%), with 25 of the 26 blows that hit landing 18 ticks after the release (a lunge: 10 of wind-up, then the flight, 8 here).
const SEEN = 36 / 89, HOLD = 30, FLASH = 12, FLIGHT = 8, LUNGE = 10 + FLIGHT, REACH = 28, LAND = 4;   // REACH: B's wind-up at an enemy in reach; LAND: a duel's charged B, after the release
const P = HOLD / (1 - Math.cbrt(1 - SEEN));
const today = (n) => 1 - (1 - n / P) ** 3;
// the new rule: any blow before the first flash spoils; after it, the first from a fodder or a speedster is shrugged; a bruiser's (share b of the blows) always spoils
const shrug = (n, b = 0) => { const none = 1 - n / P, late = (n - FLASH) / P; return 1 - (none ** 3 + 3 * late * (1 - b) * none ** 2); };
const pc = (x) => ((100 * x).toFixed(0) + '%').padStart(5);
console.log(`hold alone ${pc(SEEN)}; one blow a turn every ${P.toFixed(0)} ticks`);
console.log('press to hit'.padEnd(20), 'today: a lunge, in reach | first change: a lunge, in reach | both: a lunge, in reach | both, a quarter of the blows a bruiser’s: a lunge, in reach');
for (const [k, h] of [['level 2 (30 ticks)', 30], ['level 3 (48 ticks)', 48]]) {
  const far = h + LAND + FLIGHT, near = h + LAND;
  console.log(k.padEnd(20), pc(today(h + LUNGE)), pc(today(h + REACH)), '|', pc(today(far)), pc(today(near)), '|', pc(shrug(far)), pc(shrug(near)), '|', pc(shrug(far, 0.25)), pc(shrug(near, 0.25)));
}
// Toughness broken on average by a lunge, spoils counted in: a tap of B 6, level 2 9 (rulings 2026-12-20 section 5).
const w = (v, s, n) => `${(v * (1 - s)).toFixed(1)} in ${n} ticks`;
console.log(`a tap of B ${w(6, today(LUNGE), LUNGE)}; level 2 today ${w(9, today(HOLD + LUNGE), HOLD + LUNGE)}, with both ${w(9, shrug(HOLD + LAND + FLIGHT), HOLD + LAND + FLIGHT)}`);
