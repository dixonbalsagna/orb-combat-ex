# The rest swing's lens and Pile-On's tips: look gate and flash (Rendering, 2026-12-17)

The EP's brief: the look gate and both flash modes for the rest swing's lens and the tips, before they go on in Orb's copy.

**Verdict.** Every read passes: 3 stretches × 2 sizes × 2 modes, at scale 1 and 2. The lens and tips build reads at most 1 (2 in one column at half scale). HEAD reads up to 2 on the same stretches.
- **The rest:** the swing now ends with a city's skyline square behind the fight.
- **The tips:** they drift one way; they don't wobble. Each tip is a quick step, though, not a glide (see "The tips").

## The builds

| Build | What | Pictures labelled |
| :--- | :--- | :--- |
| After | HEAD ccd57f9d4 (sight-cap landed) + `docs/director/runs/148aa981/sight-cap/park/trial-row/` (`grant-tools-trial-row.patch`, `grant-netcode.patch`), then `node tools/orb-state.mjs` (33 keys of 30 rows, 0 wrong): `rest.swing.lens` and `tip` on, `tip.sightD` 6000 | ccd57f9d |
| Before | HEAD c348cfbc9 in Orb's state (31 keys of 28 rows, 0 wrong): no lens, no tips | c348cfbc |

**The after build is the same as the brief's build:**
- It was built as c348cfbc9 plus the five pending patches, in a scratch tree.
- Every code and data file it shares with ccd57f9d4 is byte-identical: `swing.gd`, `horde_check.gd` and the schema.
- `horde.json` differs from ccd57f9d4's only by Orb's-state keys and the two trial switches.
- The trial-row patches are the same files (512b4ed3, e4f6d8d7).

**The before build plays like ccd57f9d4 in Orb's state.** ccd57f9d4 adds only `tip.sightD`. The cap is read only while the tips or the lens are on.

Both builds were exported to the web and played in pileon1, seed 12345: one player on Tools' scripted pad, the pack on the AI.

**The probe:** a read-only hook in each scratch tree's `render/tools/flash_capture.gd` ([swfeed-probe.diff](swfeed-probe.diff), not for landing). Only on the page word `swfeed=1`, it lists:
- every `SWING` feed line;
- the drawn view's heading change each tick: the ground tiles' along axis `_hd` turned about their up `_pv`, so it's the turn as drawn.

One small capture per build (230 stills, 30 ticks apart) played ticks 1 to 6,900. The flash captures ran on the same two sites without the word, so the hook did nothing in them.

## The rest (ticks 1,951 to 2,250)

**Yes: the swing ends with a landmark in the frame behind the fight.**
- **The pick:** the lens takes −56° (the feed reads "city 23.0 = unshown 20.0 + kind 3.0 + centre −0.0").
- **The turn:** it runs over ticks 1,983 to 2,108, easing in, holding 0.5° a tick, then easing out.
- **Where it ends:** the city's towers stand square behind the fighter, from the fighter's rooftop to the top of the frame.

**HEAD at the same rest** turns +76° toward a building, by today's score. It ends on a hillside town with the hill high behind.

**Mind when comparing:** the two matches part at tick 63, the first tip.
- By the rest, the after build's fight is already at the city's edge. Before the turn, the towers are on the left of the frame and a town is on the right.
- So the turn swings the view along the city; it doesn't bring in a skyline from far away.
- Whether a city whose edge the fight stands on should count as unshown is Encounter's call. The shown list marks a landmark within 3,000 units of a seat, measured to its point.

**The match's second rest** (tick 4,926, outside the brief): −135° to an unshown peak. It ends facing a hillside that rises behind the fight to the top of the frame (probe still only).

Stills `rest-t00030` (before the turn), `rest-t00090`, `rest-t00130`, `rest-t00170` and `rest-t00260` (after); GIF `rest.gif`.

## The tips (wave 2: ticks 2,601 to 3,250, and 4,381 to 4,860)

**A drift, not a wobble.**
- **Wave 2:** six tips in a row turn the course the same way, 8° each, 4 to 9 s apart, and the view holds still between them.
- **The seventh** (tick 4,803) goes 8° back toward a building off the ring; then the rest turns.
- **The whole match:** 18 tips taken. 16 go the same way; the two that go back are both toward a building (ticks 63 and 4,803).
- **No back-and-forth:** no two tips come within 3 s of each other (the spacing rule refused 22 more), so the turn-back reads as a single step back, not a shake.

**But a tip is a step, not a glide.**
- **The motion:** each turns 8° over 22 ticks (0.37 s). It starts at full speed on the blow, 0.96° in the first tick, then eases out to nothing.
- **On screen:** at 1024 wide, the skyline slides about 19 px in the first frame and about 160 px in all.
- **Over a wave:** hold, lurch, hold, like a staircase. In the brief's stretch that's 24° in 8.7 s, all one way.
- **Compared with the rest swing:** the rest eases in and holds at most 0.5° a tick. A tip has the jolt's "blow" shape: the swing core asked with `blow: true`.
- **My reading:** it reads as the hit knocking the world round. Whether Orb wants that knock, or a softer start, is a feel question for Encounter and Camera; the flash reads are fine either way.

**Two findings for Encounter and Game Design** (one seed; the feed and probe data are in my scratch):
- **Always the full 8°:** every tip taken but one was `maxDeg` (the other 5°): the aim was more than 8° off every time but once.
- **Never aimed at a town or city.** 16 of 18 tips aimed "toward the direction" (the fallback) and 2 at a building. With the 6,000-unit cap, no unshown town or city stood within 60° of straight behind at any felling heavy in this seed. So here the tips are a steady push one way, not a pull toward a landmark.
- **How far the course turned** over 115 s: 300° with the lens and tips (tips +109° net, rests +56° and +135°), against 56° on HEAD.

| Tick | Swing | Feed | Drawn turn |
| :--- | :--- | :--- | :--- |
| 63 | tip | +8.0 toward the building | −8.00° |
| 542, 774, 956 | tip | −8.0 toward the direction | +8.00° each |
| 1,279 | tip | −5.0 toward the direction | +5.04° |
| 1,687 | tip | −8.0 toward the direction | +8.00° |
| 1,980 | rest | −56 to city, 23.0 | +56.48° over 128 ticks |
| 2,666, 2,902, 3,165, 3,690, 4,122, 4,410 | tip | −8.0 toward the direction | +8.00° each |
| 4,803 | tip | +8.0 toward the building | −8.00° |
| 4,926 | rest | −135 to peak, 18.3 | +135.00° over 285 ticks |
| 5,537, 5,758, 6,176, 6,389, 6,607 | tip | −8.0 toward the direction | +8.00° each |

The feed's degrees and the drawn view's run opposite ways; the pairs match tick for tick.

**Stills:**
- `tips-t00064`, `tips-t00072` and `tips-t00092` (the first tip: before, during, after);
- `tips-t00300` and `tips-t00330` (the second);
- `tips-t00563` and `tips-t00592` (the third);
- `tipback-t00028` and `tipback-t00056` (the tip at 4,410);
- `tipback-t00421` and `tipback-t00450` (the turn-back at 4,803).

**GIFs:**
- `tips.gif` (every 4th tick, at about real speed);
- `close/tip1-close.gif` (the first tip at every tick, ticks 2,656 to 2,704);
- `tipback.gif`.

## Flash

pileon1, seed 12345, through `tools/flash/capture-web.mjs` (`--skip`, then the stretch). One capture at a time, at below-normal priority, each started at a quiet minute. Each was read with `tools/flash/analyse-frames.js` at scale 1 and 2.

**How to read a cell:** the verdict, then general / area-15% / 2 s memory at full size, then at half scale. Red flash read 0 throughout, with 0 dips.

| Stretch | Size | Mode | After (lens and tips on) | Before (HEAD) | After's frames a second |
| :--- | :--- | :--- | :--- | :--- | :--- |
| rest | 960x540 | reduced | PASS (0.5/0.5/0.5; half 0.5/0.5/0.5) | PASS (1/1/0.5; half 1/2/0.5) | 3.63 |
| rest | 960x540 | normal | PASS (0.5/0.5/0.5; half 0.5/0.5/0.5) | PASS (0.5/0.5/0.5; half 0.5/0.5/0.5) | 3.84 |
| rest | 1024x768 | reduced | PASS (0.5/0.5/0.5; half 0.5/0.5/0.5) | PASS (1/1/2.5; half 1/1/1.5) | 3.79 |
| rest | 1024x768 | normal | PASS (0.5/0.5/0.5; half 0.5/0.5/0.5) | PASS (1/1/0.5; half 1/1/1.5) | 3.65 |
| tips | 960x540 | reduced | PASS (0.5/1/0.5; half 1/2/0.5) | PASS (1/1/1.5; half 1/1/1.5) | 5.76 |
| tips | 960x540 | normal | PASS (1/1/0.5; half 1/2/0.5) | PASS (1/1/1.5; half 1/1/1.5) | 5.69 |
| tips | 1024x768 | reduced | PASS (1/1/0.5; half 0.5/0.5/0.5) | PASS (1/1/0.5; half 0.5/1/0.5) | 5.46 |
| tips | 1024x768 | normal | PASS (0.5/1/0.5; half 0.5/0.5/0.5) | PASS (0.5/1/1.5; half 0.5/1/1) | 5.37 |
| tipback | 960x540 | reduced | PASS (0.5/0.5/0.5; half 1/1/0.5) | PASS (2/2/0.5; half 1.5/2/1) | 4.12 |
| tipback | 960x540 | normal | PASS (0.5/0.5/0.5; half 1/1/0.5) | PASS (2/2/0.5; half 1.5/1.5/1) | 3.85 |
| tipback | 1024x768 | reduced | PASS (0.5/0.5/0.5; half 1/1/0.5) | PASS (0.5/0.5/0.5; half 0.5/0.5/0.5) | 3.75 |
| tipback | 1024x768 | normal | PASS (1/1/0.5; half 1/1/0.5) | PASS (0.5/0.5/0.5; half 0.5/1/0.5) | 3.64 |

All 24 captures are valid under RL-131: 3.6 to 5.9 frames a second; the CPU load at their starts was 2 to 60%.

## Pictures

All in `docs/rendering/img/lens-tips/`, which git ignores because they show fighters. Each still shows HEAD on the left (blue bar, c348cfbc) and the lens and tips build on the right (orange bar, ccd57f9d), at the same tick of the same seed.

The two sides are the same seed but not the same moment: the matches part at tick 63, so they're different places on the planet. The sides are drawn at 1024x768, normal mode.

## Limits

- **One seed and one scripted player.** The tip counts and kinds above are this match's, not a rate.
- **The rest's landmark is identified from the feed's pick** ("city, centre −0.0") and the picture. The city's own point wasn't projected into the frame, as the inView check did.
- **The tips' "drift" is judged** from the drawn heading and the stills and GIFs. Nobody played it with a pad.
