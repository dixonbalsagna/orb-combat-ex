# A hit body against a building: Combat's numbers

Combat, 2026-12-20, for Game Design's rulings 2026-12-19 §2 as re-ruled (a5f2c10a1). This is the numbers note. The data park follows when Simulation's interface for the walls re-cut lands.

## Speeds are the launch's, not the screen's

Every speed here, the 1,500 and floor lines included, is the body's **unboosted** speed. That's the one the impact damage and the energy already use (`spN`, the horizontal part divided by the launch's travel factor, `constants.gd` `TRAV_LAUNCH`). On screen a send moves twice as fast under the energy model, and six times today. Read against the screen speed, every base launch would pass 1,500.

Energy is `(speed ÷ 900)²`, so E = 1 is a body at 900 a second (`power-scale.md`). Strengths are a house 1, a low tower 5, and a tall tower or skyscraper 15.

## The outcomes

| On impact | When | The body | Hurt (1,600 HP a fighter) |
| :--- | :--- | :--- | :--- |
| **Crash through** | head-on, energy ≥ the building's strength | flies on at `900 × √(E − strength)`, the whole velocity scaled, so its way holds | **2 HP for each unit of strength the building took:** a house 2, a low tower 10, a skyscraper 30 |
| **Embed** | head-on, energy below the strength, 1,500 or more into the face | held for the lodge's seconds, then slides out and falls | **2 × the speed × 0.012** (the wall slam, `wallSlamMul` 2): 36 HP at 1,500 to 84 at 3,486 |
| **Bounce** | head-on, below the strength, slower than 1,500, at or above the floor | the speed into the face back at the rebound, the speed along it kept at 0.7, then a tumble | **the speed into the face × 0.012:** 11 HP at 900 to 18 at 1,499 |
| **Glance** | shallower than 40° to the face | along the face at 0.7, into it by the rebound | as a bounce: the speed into the face × 0.012 |
| **Stop** | under the floor | stops at the face in whatever state the hit gave it (a reel stays a reel), and slides along it | **0** |

- **An embed hurts most at every speed.** A crash through hurts by what gave way, not by speed. A house is barely felt, so a top-tier body through six houses takes 12 HP. Damage by speed would pile up past 100 there, since a house hardly slows it.
- **The 0.012** is the sim's damage for each unit of normalised speed (`brunt.gd` `FIGHTER_DMG`), so Simulation's path stays as it is. Only the multiplier changes by outcome: embed 2, bounce and glance 1 on the speed into the face, through 0 (it uses strength instead), stop 0.
- **A broken pack body takes no hurt from a building.** It has no toughness left. An embed holds it like a fighter, then it falls into its ground window.

## The rebounds and the floors

| | Rebound | Floor (speed into the face) | Why |
| :--- | ---: | ---: | :--- |
| **Fighter** | **0.4** (kept) | **900** (was 300) | 900 is E = 1, a house's strength: **a hit that couldn't break the weakest building can't bounce a fighter off one** |
| **Broken pack body** | **0.6** (kept) | **60** (was 300) | Combat's juggle sends are slow: into the face a light goes 114, a medium 224 and a heavy 342, down to 76 for a light's sixth catch. A 300 floor would stop all of them and lose the pinball |

**The corner trap (GD's risk).** It's the floor, not the rebound.
- Today's knocks and pushbacks top out at about 800 (`kb` up to 400 × a style's `kbMul` 2, and `pushback` 700). With a 300 floor, a heavy's knock-back into a building would bounce you and turn a short reel into a launched tumble. That's extra punishment for standing by a wall, which §3 and ADR 0014 rule out.
- With the 900 floor, knocks stop at the face exactly as before, and only launch-class sends bounce. The softest is a lit launcher at base at freshness's floor: about 990.
- Those carry you back past the attacker into the open. At 0.4, a base launcher's 1,409 comes back at 563 head-on, with any climb kept at 0.7, and lands about 8 to 13 bh back on screen under the energy model. You leave the wall; you aren't held against it.
- A second face then meets at most 600 (0.4 × 1,499), under the floor, so a fighter never bounces between two walls.
- **If QA's read still shows it as a trap,** lower the fighter's rebound to 0.25 first (today's `wallRebound`), then look again.

## Checked against power-scale.md's table

Head-on sends at a full share, with the outcome and the hurt:

| | Houses | Low towers | Skyscrapers |
| :--- | :--- | :--- | :--- |
| Base, charged B (1,992) | through 4, stops at the 5th (8 HP) | embeds in the first (48) | embeds in the first (48) |
| Base, lit launcher (1,409) | through 2, stops at the 3rd (4) | bounces at 563 (17) | bounces at 563 (17) |
| Tier 2, charged B (3,052) | through on | through 2 (20) | embeds (73) |
| Tier 3, charged B (4,589) | through on | through on | through 1, embeds in the 2nd (30 + 72) |
| Maximum, charged B (6,971) | through on | through on | through 4, stops (120) |

- Every row matches the table's "Goes through" row: base through 4 houses or stopping inside a low tower, tier 2 through two low towers, maximum through four skyscrapers.
- **Houses never embed.** A head-on body at 1,500 has E 2.8, more than a house's 1. Embeds come only from low towers (1,500 to 2,012) and tall ones (1,500 to 3,486).
- The 1,500 line on the speed into the face, not the whole speed, is right. A base charged B at 45° meets a face at 1,409: under the line, so it bounces.
- Nothing flies on faster than it went in. The leftover energy is always less.

## For the data park

The keys, by name, once Simulation names the interface:
- per body kind: `rebound` {fighter 0.4, pack 0.6} and `floor` {fighter 900, pack 60};
- `along` 0.7 (`ricochet.json` `keep`);
- `embedLine` 1,500 (`ricochet.json` `line`, read on the speed into the face);
- `hurt` {embed 2, bounce 1, glance 1, throughPerStrength 2 HP, stop 0}.

`maxInRow` 2 stays for pack bodies. The fighter's floor makes it moot for fighters.
