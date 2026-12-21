# Parked: RT + B is the plain B (the signature leaves the face buttons)

Controls, 2026-12-20, on the EP's brief (Game Design `rulings-2026-12-20.md` section 5; `beam-answers.md`, "In the first playable"; Orb, 2026-11-01: beams from the right stick only).

## The patches (`git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR)

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `sig-off-face.patch` | Controls | `timing.json` `bNoBeamKeepRt` off, the two B tests, `b-no-beam.md` | `c13bf9aea734` |
| `needs-simulation.patch` | **Simulation (a grant)** | `parity.gd`: the last-stand row turns the old switch on for its own run; `golden.json` regenerated | `302baf95b73f` |
| `retire-keep-rt.patch` | Controls | **applies after Encounter's sig-off-face:** `timing.json` loses `bNoBeamKeepRt`; `SimInputData.b_no_beam_keep_rt` and its entry in `pin_switches_off` go; the three B tests (the off controls turn `stickOnly` off for their run; `stray_beams_input_test`'s RT window rows become "RT then B at any delay is the heavy"); `b-no-beam.md` | `232d2e3484a6` |
| `grant-tools-timing-schema.patch` | **Tools (a grant)** | `tools/schemas/input-timing.schema.json`: the key's entry goes | `87e040315609` |
| `needs-simulation-after.patch` | **Simulation (a grant)** | **after Encounter's:** `parity.gd`'s last-stand row runs with `bNoBeam` and `stickOnly` off (it tests the face signature's gate, which stays in code; the stick's free beam is `beam_move_check`'s); `golden.json` regenerated over the whole stack (Encounter's computer signature moves it) | `be584e0720a7` |

**Order (the EP, 2026-12-20: they land together):** `w13`, `w14` (its `needs-encounter` re-cut on 73b99509a), `sig-off-face` and `needs-simulation`, **Encounter's three patches** (`docs/director/pending/sig-off-face/`), then `retire-keep-rt`, `grant-tools-timing-schema` and `needs-simulation-after`. `ring-up` and `auto-target-write` go anywhere after `sig-off-face`; every patch was apply-checked with and without them. All of it applies clean on 73b99509a.

**Why the retirement is its own patch:** `DirBrawl.isB` still calls `b_no_beam_keep_rt()` until Encounter's change lands, so deleting the reader with the first patch leaves a tree that does not parse. Encounter's patch drops that call, the RT window (`noteRt`, `rtKeeps`, `blindRt`) and the slot writers; this one drops the key, its reader and the schema entry. Nothing in the tree reads `bNoBeamKeepRt` after both (only comments in Encounter's checks and `retired-rows.json`, a record).

**It cannot land alone:** Encounter's checks that fire the signature with RT + B go red (below). Land it with Encounter's change.

## What changes for the player

- **RT + B** is the big blow, tapped or held, as B alone is, on a pad and the keyboard, in a fight and in Pile-On. No beam, no refusal word.
- Nothing else moves: the bindings stay (RT + B is the slot for whatever Orb picks), RT still makes the strike stick inert, and the beam is RB and the right stick, held to its top for the signature.
- The data alone does it: the director already reads a player's B as the heavy unless this interim switch holds RT's window open.

## Still firing a beam from a face press

- **The computer.** Its signature is a face press in the director, not through the input layer. Encounter's.

## For the EP to route

1. **Game Design: Pile-On.** Section 5 says the face press (RT + B) "stays refused" in Pile-On (`horde_sig`). With this park it is not refused: it is the plain B, a blow, as in a fight (probe above). That is what the EP's brief asks and it is simpler; if the refusal word is wanted, it is Encounter's change to `DirHorde.takes`.
2. **The last stand's free signature has no button left in Orb's build.** At the first brink a fighter gets one free signature. Read from the code: only the face signature uses it (`exchange.gd`, `beam.gd`); the right stick's beam in the move trial pays its stage's price (`ownBeam`), and the beam in space never asks. So the banner would offer what a player can't take. Game Design's call, Encounter's code: the likely answer is that the stick's beam, held to its top, is free while the window is open. Not tried in play.
3. **Encounter:** these checks fire the signature with RT + B and fail with the switch off: `aim_throw_check` 3, `beam_front_check` 21, `morning_fixes_check` 3, `outside_check` 2, `push_mode_check` 1 (all 0 on the baseline; `stray_beam_check` still 0). The RT window (`DirBrawl.noteRt`, `rtKeeps`) is in Encounter's own sig-off-face park; the key and its reader are `retire-keep-rt` (the EP, 2026-12-20).
4. **UI:** drop the "Signature (hold)" chord row (power + big blow) in every mode. `pile-hints-charge` drops it in Pile-On only.
5. **QA's row,** beams from a face press: 0 for players (below). The computer's waits on Encounter.

## Gates (records in `docs/controls/runs/446ddeff/sig-off-face/`)

- `sim/input` tests: 57 of 57 files pass. `b_no_beam_test` now checks the shipped value and that RT then B at any delay starts no beam.
- A face-press probe in a duel (RT + B and B, tapped and held, before, during and after a rival's beam; the Simple touch swipe): 30 checks, 0 failed, on the default settings and in Orb's. **Control:** with the old switch put back, the same probe sees RT + B fire beams in 6 rows.
- `parity.gd` passes with `needs-simulation`. The golden differs only in full-state hashes (the RT window's slot is no longer written); regenerated, and it still matches on 446ddeff6.
- The data job: 43 steps, 0 failed.
- `horde_check` on main's data: 447 checks, 0 failed. A Pile-On probe: RT + B and B give the same cues (a blow at the target).
- Not run: a real pad, render gates, `horde_check --trial` in Orb's state.

## The retirement on the whole stack (2026-12-20, 73b99509a; records in `docs/controls/runs/73b99509/retire-keep-rt/`)

The stack: w13, w14, sig-off-face, Encounter's three, ring-up, auto-target-write, then the three patches above.
- `sim/input` tests: 59 files, 0 failed (`b_no_beam_test` 80, `b_no_beam_layouts_test` 4, `stray_beams_input_test` 22; the two B tests' off controls need `DirBeamMove.setStickOnlyForce(0)`, since main's data now makes RT + B the plain B whatever `bNoBeam` says).
- `parity.gd`: 90 ok, 0 FAIL, golden check passed. Before the golden was regenerated it failed the intros, a default match, a replay and the planet's crater (2,651 against 1,485): Encounter's computer signature, as their README says. The last-stand row failed too until it ran with `bNoBeam` and `stickOnly` off.
- `tools/ci-local.mjs --jobs data,sim`: 46 of 47. The one failure is `pseudo.mjs --check` (reads.json), and it fails the same way without my patches: **Encounter's `grant-ui-reads-beat6.patch` leaves the pseudo-locale stale**, so it needs `node tools/l10n/pseudo.mjs --write` in that grant (run it inside a scratch clone, not the repo folder).
- Not run: the director checks (Encounter's), render gates, a real pad.
- The golden will move again as other parks land; the one in `needs-simulation-after` is for this stack.
- `tools/preview/switches.mjs` (`LANDED_IDS`) and `retired-rows.json` still list `bNoBeamKeepRt` as a landed id: Tools', harmless (a dead id and a record).
