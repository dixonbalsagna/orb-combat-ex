# Look L3, the one-aura trial: the stand-in's review

2026-11-28, about 09:15 PST. For the EP. Read: the park `docs/vfx/pending/look-l3/` (`apply.patch` a125a428; the trial-switch grant 5d1dc037 arrived while I was reading), VFX's note `docs/vfx/look-l3.md`, the record `docs/vfx/runs/0bb9cc96/look-l3.txt` and the three sheets, against `docs/ep/proposals/look-profile-spec.md` and Orb's three answers.

**Read, not run.** I read the loader, the view, both shader files, the wiring edits and the sheets myself. Six Opus readers then took one lens each, and a checker tried to knock down each of their 35 findings: 2 thrown out, 7 lowered, 2 raised, 24 stood. I confirmed F1 and items 1 to 5 by hand.

## Verdict

| Question | Answer |
| :--- | :--- |
| Land it, switched off? | **Yes, after one small fix** (F1) |
| Switch it on in Orb's build? | **Not yet:** four small fixes and four readings (items 1 to 8) |
| Is it the foundation the spec asked for? | **Yes** |

**What is sound:**
- **Nothing reaches the simulation.** The view writes no sim state, uses no sim random numbers and no wall clock, and no look data enters the setup, a replay or the data hash.
- **The profile has the spec's shape** (`schema`, an `lp_` id, `fighter`, `parts.energy` with its own `v`, and `parts` closed to energy plus the eight reserved keys). A character creator adds parts beside it with no migration.
- **The four presets match the toy's recipes value by value**, and the shader gives every shape, movement and finish they use the toy's meaning.
- **Held in the shader whatever a profile says:** the light's compression and cap, darkness at 0.93, the reach of one body height, vibrate by position only (about 9 a second), bolts redrawn at most twice a second and cross-faded.
- **Orb's answers are kept:** the fighter's beam is untouched, and nothing is locked by tier.
- **Panes, the seam and start-up are right.** The shader is compiled at boot by the boot scene's own walk of each pane (`render/core/boot.gd:158`), so my spec's line asking for a warm-up list row was not needed.

## Fix before it lands

**F1. The address word turns the look on in builds where every such word is meant to be dead.**
- `?look=<id>` and `--look=<id>` set the switch on whatever `look.json` says (`look_profile.gd` `warm` and `_word`).
- The blast heads' word, which the spec named as the model, works only where `UiHud.bypass_allowed()` says so (`render/vfx/energy_head.gd:39`; `ui/hud/ui_hud.gd:1566`): never on a public page, and never in a build players get.
- The look's word skips that gate, so once this is on main, the public page and the testers' package would both draw the trial for anyone who adds the word. The spec keeps the switch off in both.
- **Fix:** start `_word()` with the same gate. One line, and a check row.

## Before the switch goes on in Orb's build

**Fixes, all small:**

1. **The look's clock jitters whenever the game freezes or slows.** The view sends `S.T + a * DT`. On a frozen tick (hit-stop, a pausing set piece) the sim's clock stands still while `a` keeps running from 0 to 1, so the pattern creeps forward and snaps back each tick; in slow motion it overshoots. LP4 says frozen when the sim is, and a still must reproduce. **Fix:** send `S.T` as the beams and the clash do (`render/vfx/clash_view.gd:130`).
2. **Every look is drawn at 82% strength at the first power tier,** and the note doesn't say so. The level is multiplied by `0.82 + 0.06` a tier, so only tier 4 gets the toy's strength. Orb is asked to compare toy and game, and the golden cloud is already the faintest. **Fix:** full strength at tier 1, or list it in the note's table of differences.
3. **Through a transformation the looked fighter loses the step up.** His old aura's gather and the new tier's aura appearing at the break are both skipped, and the look replaces neither: it is held at full for the whole transformation and reads the new tier from the first frame, so it swells at the start and nothing happens at the break. Power tier and form are reserved signals (LP3). In the transformation sheet's later frame I can't tell any look from none. **Fix:** give the view the transformation's beat: the old tier's size through the gather, the new tier's at the break, in one frame.
4. **Orb's first find, the look worn by default, runs its fine lines at about 4.4 a second past one spot.** The spec's limit is 2, and the note says it is fixed in the shader. That is true for rings only; filaments have no clamp (and the toy has the same gap). **Fix:** clamp the filaments' travel as the rings' is, and bound the wobble that the "arc" movement adds to rings.

**Readings and pictures:**

5. **Trails: build the stand-in the spec described, or say plainly that it's missing.** The trail slider reaches one place, the length of sparks. Black plasma waves, the look that leans most on its trail, and the golden cloud get nothing for theirs. The spec's first version also drew one earlier moment faintly behind the current one at the top quality level; that isn't built. Orb's question turns on trails, so I'd build that echo before Orb judges, and have Performance cost it. If VFX says it is more than a small job, say on Orb's play page that two of the four looks have no trail stand-in at all.
6. **One test row: the rival standing deeper than the looked fighter.** The aura sits 14 units behind its own fighter. A rival deeper than that and within a body height is drawn under it, up to 93% darker under black plasma. The spec says darkness never goes over a fighter's body. It is a narrow case (a launch into the building rows, a second pair). If the row shows it, cut the aura inside the rival's outline.
7. **One still: a beam leaving the hand inside the aura,** in the default look, over a bright wall. The spec asked L3 to find out whether capping each piece of energy alone is enough where two overlap. The record is silent on it.
8. **The proof, on the commit that lands:**
   - the hash and frame runs were on a base 11 commits back (only ground shaders changed since);
   - no first-use reading, which L3's acceptance asks for;
   - nobody has run `trial-switches.mjs --check` with the new row, or read `enabled` back out of the packed trial build.

## What Orb will see: for the play page and the question

- **It is small.** The sheet's game panels are enlarged about three times. In play the fighter is 45 to 90 pixels tall against the toy's 400. In the struggle sheet I can't tell the four looks apart, or from none. Orb will judge it while charging and attacking at fight distance, so the play page should say "hold charge to see it" and carry the close sheet.
- **The look follows the character, not the player.** When Orb plays the Rival, the computer's Protagonist wears it.
- **The golden cloud** floats over the middle of the body's box, not the head, so it drifts off him when he flies flat or is launched. Its cloud and atoms are also always fuller and brighter than the toy's, at any size.
- **The exact pattern for a seed differs from the toy's** (a different hash). The spec accepts that: the same look, not the same pixels. It belongs in the note's table of differences.
- **I think Orb may answer "it's too small to tell".** That is a question about size on screen, not about trails. I'd offer it as a fourth answer, so a "stop" isn't given for the wrong reason.

## For the later briefs (not L3's to fix; named so they are not lost)

- **L1 (data):**
  - a version step in the loader, where a newer profile is drawn as far as it is understood;
  - ids to the spec's pattern, and presets checked against the catalogue (today a misspelled shape passes and draws the default);
  - looks named by their `lp_` id, not the file name;
  - `maxLayers`, the cling coupling, the tier step and the quality steps moved from code into data, with the tier step taken from the game's own table (`data/vfx/transform.json`);
  - type guards so a stranger's file can't stop the loader, and the seed wrapped as the spec says (the loader clamps);
  - the toy generated from `data/look/`, with the toy's old hash replaced before any package leaves Orb's PC (RL-289).
- **L14:** "Reduced motion" doesn't reach the look yet. One line in the note now.
- **L13 (cost):** the noise always runs four octaves, so Low only drops layers; some lookups run when their slider is 0.
- **L2:** the hash check has no counter showing that the look was drawn.
- **Small, any time:**
  - the red rule's second half (never a colour the shared limiter calls red) is not enforced;
  - take the pixel-size reading before the discard in the shader;
  - the pattern jumps once an hour of match time;
  - check rows for the wiring (the old aura skipped only for the looked fighter);
  - a one-line question to Legal on the point-to-segment distance, most likely a common idiom.

## Corrections I owe the spec

- Its start-up line asks for a warm-up list row; the boot walk covers a single rectangle. The row is needed only when a batch is drawn (L4).
- Its colour drift limit should say it is a rate on the palette's own input, as in the toy. A palette such as "anomaly" moves some channels up to three times faster.
- Its "higher version" test should say what LP7 says: a newer profile draws what is understood.

I'll make these when you say; they change no brief.
