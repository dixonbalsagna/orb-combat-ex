// How often a pack blow spoils a charge, on paper. node docs/design/runs/aimed-smash/spoil.mjs
// Three enemies' turns at a player at once (data/fight/horde.json perPlayer), each landing one blow every P ticks at a random moment.
// P is set so today's rule gives Encounter's count: 17 of 43 and 19 of 45 holds spoiled, held 30 ticks. The least P can be is about 139 (a gap of 125 and a wind-up of 14).
const SEEN = (17 + 19) / (43 + 45), HOLD = 30, FLASH = 12, WIND = 28, LAND = 4;   // WIND: B's wind-up; LAND: a duel's charged B, after the release (interrupts.json brawl.heavy)
const P = HOLD / (1 - Math.cbrt(1 - SEEN));
const today = (n) => 1 - (1 - n / P) ** 3;
// the new rule: any blow before the first flash spoils; after it, the first from a fodder or a speedster is shrugged; a bruiser's (share b of the blows) always spoils
const shrug = (n, b = 0) => { const none = 1 - n / P, late = (n - FLASH) / P; return 1 - (none ** 3 + 3 * late * (1 - b) * none ** 2); };
const pc = (x) => ((100 * x).toFixed(0) + '%').padStart(5);
console.log(`seen ${pc(SEEN)}; one blow a turn every ${P.toFixed(0)} ticks`);
console.log('spoiled'.padEnd(20), 'today: hold, press to hit | hit 4 ticks after letting go | and one shrug: hold, press to hit, a quarter of the blows a bruiser’s');
for (const [k, h] of [['level 2 (30 ticks)', 30], ['level 3 (48 ticks)', 48]])
  console.log(k.padEnd(20), pc(today(h)), pc(today(h + WIND)), '|', pc(today(h + LAND)), '|', pc(shrug(h)), pc(shrug(h + LAND)), pc(shrug(h + LAND, 0.25)));
// Toughness broken on average, spoils counted in: a tap of B 6, level 2 9, level 3 12 (rulings 2026-12-20 section 5).
const w = (v, s, n) => `${(v * (1 - s)).toFixed(1)} in ${n} ticks`;
console.log(`a tap of B ${w(6, today(WIND), WIND)}; level 2 today ${w(9, today(HOLD + WIND), HOLD + WIND)}, new ${w(9, shrug(HOLD + LAND), HOLD + LAND)}; level 3 today ${w(12, today(48 + WIND), 48 + WIND)}, new ${w(12, shrug(48 + LAND), 48 + LAND)}`);
