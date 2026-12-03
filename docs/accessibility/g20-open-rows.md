# G20: the open rows (Accessibility, 2026-12-02)

For the EP. Main at 13fecd34. **Read and worked out only: no Godot and no capture in this pass** (quiet window). The full list is `checklist.md`.

## Count

**50 rows: 38 pass, 3 fail (C8, C13, V5), 2 missing (H7, U4), 4 unproven (C12, V4, V10, H6), 3 not applicable (V9, M7, H1).**

The brief's figures (33, 1, 5, 9) and Legal's G20 line (32, 1, 6, 9, 1, at c6299c28) are from before the A2 pass of the same day (74f8ae4a). Of that older list: P5, V2, V3, V7 and H5 were since proven (probe, layout sweep, grey stills), C13 and V5 turned into measured fails, M7 was ruled, and H1 moves to not applicable here.

## The four unproven rows

Each needs a person for the same reason: it asks what someone can do or perceive. What can be shown without one is shown first.

| Row | Shown without a person | Why it still needs one | Line for the tester sheet |
| :-- | :-- | :-- | :-- |
| **C12** one hand | **On a pad as laid out, expect "no".** Movement is the left stick and cannot be moved to another control; light, heavy, signature and action are the right face buttons (`data/input/layouts.json` `arena`; `docs/controls/remap.md`: the pad's move row is fixed). Remapping blows onto the left side leaves them under the same thumb as the stick or the D-pad. **A keyboard may manage it:** every key, movement included, can be rebound | Hands and habits differ; some players work a pad on a table or lap | T1: "If you can, play one match with one hand only (remap on a keyboard if you like). Say what you could not reach." |
| **V4** real Deck | The layout sweep: smallest text 14 px type at 1280x800, nothing off screen (`a2-proof-2026-12-02.md`). That is capitals about 10 px and lower case about 7.5 px, about 1.7 mm of type on a 7 inch screen. Valve's Deck guidance asks for 9 px at least and prefers 12; **I do not know which letter height it measures,** so I do not claim it is met | A screen at arm's length, in a hand | T2: "On a Steam Deck: can you read the start menu, Settings and the name plates at arm's length without leaning in? If not, try Text size." |
| **V10** damage and stance without colour | **Nothing here is carried by colour.** Damage: marks (scuffs, bruises, tears) from Art's stage data (`render/core/damage_look.gd`), a broken arm that hangs and a broken leg that is favoured (`render/anim/anim_fighter.gd` 5329; checked by `render/anim/tools/anim_check.gd` 288), heavier breathing and a sway at the brink (5303). Stance: the pose alone; the head badge and the guard arc are off (`render/core/look.gd` 860, 867) and the plate's stance chip is hidden under `minimal_hud` | Whether marks and poses are big enough to read in a moving fight | T3: "Late in a fight, can you tell who is badly hurt, and whether the other fighter is guarding, dodging or powering up, without relying on colour?" |
| **H6** sound off | Every sound that carries information has a caption, or is listed with what shows it instead (`docs/ui/sound-captions.md`; `hud_check` fails if a grunt has none). The beam struggle's beat is also drawn, as a swell running down each beam (`render/vfx/beam_struggle.gd` 7). **Watch:** under Reduce flashing, which is on by default, only every second pulse is drawn (line 12) | Only a muted player finds what the list missed | T4: "Play one match with the sound off and Captions on. Did anything happen that you would only have known by hearing it?" |

## The missing and failing rows

| Row | State | Owner of the fix | Size | Friends' package |
| :-- | :-- | :-- | :-- | :-- |
| H1 spoken lines | now **N/A**: there are no lines to show | none | none | does not apply; returns if lines are switched on |
| H7 incoming-beam alert | missing (built, switched off) | UI to switch on, after Orb's two answers and Legal's ruling on the edge line | S | **can wait** |
| U4 practice mode | missing | UI, Encounter, Game Design | L | **can wait** |
| M7 hit pause | N/A by ruling (`hit-pause-ruling.md`) | none | none | does not apply |
| V5 contrast | fail, park waiting | UI | S | **blocks** (my recommendation): small, parked, and it is the name plate every player reads |
| C8 latched charge | fail, UI's park waiting | UI | S | **blocks:** without it a player who cannot hold a button has no way to throw a charged blow lightly |
| C13 flurries reward mashing | fail | Controls, Encounter; Orb decides first | M | **can wait**, said on the tester sheet |

So the smallest road to a G20 I would sign for friends: land C8 and V5, mark the candidate column on the package, and put T1 to T4 and one line about mashing on the sheet.

**One thing that is not mine to decide:** what "the accessibility baseline in the build" requires is not written beyond this list. If Legal or the EP means "no row failing", then C13 blocks too.

## Signed: what waits, and where a friend is told (RL-356)

**2026-12-02, signed by Accessibility and Localization; the EP's agreement to be recorded by the EP.** For the friends' free private package only, not for a public or store build.

- **Waiting, not passing, and said before the first match** on the sheet's "What this build cannot do yet" (Legal's three lines, `docs/qa/tester-guide/sheet.md`): **C13** (faster tapping wins a flurry), **H7** (no visual warning for an incoming beam) and **U4** (no practice mode).
- **Not proven, and asked on the sheet** under "Playing your way" (full test): **C12** is A1, **V4** is A2, **V10** is A3, **H6** is A4 (my T1 to T4, reworded by QA; the meaning is unchanged). These are asked after play, not stated before it; RL-356 names them as how the unproven rows are said.
- **Not applicable:** H1, M7, V9.
- **Required:** **C8** and **V5**. *2026-12-03: both PASS on main at 30f9c097 (`runs/30f9c097/rows.md`); the count there is 40 pass, 1 fail, 2 missing, 4 unproven, 3 not applicable. The sections above are the 2026-12-02 reading.*
- **P1 to P6, M1 to M4 and C15 are PASS on my marking.** The basis, so it is not read as more than it is: marked on main and read from code (P5's intro and mid-match also by a headless probe; its finisher and struggle cases by code); none played by a person; **none yet marked on a package**, which RL-356 (e) still asks for.
- **EP's agreement, 2026-12-03:** agreed, for the friends' free private package only. C13, H7 and U4 wait and are said on the sheet before the first match; C12, V4, V10 and H6 are asked after play; C8 and V5 pass at 30f9c097. G20 for the candidate still needs the release package's own marking (RL-356 (e)), and none of this extends to a public or store build.
