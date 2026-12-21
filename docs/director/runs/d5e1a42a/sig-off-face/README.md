# The signature from the right stick only, in duels (sig-off-face, Encounter's side)

Encounter, 20 December: Orb's rule of 1 November (beams from the right stick only), as Game Design's `docs/design/rulings-2026-12-20.md` §5 and §7 put it: the signature is the stick's beam held to its top, and RT + B is the plain B. It lands together with Controls' sig-off-face (`docs/controls/pending/sig-off-face/`, the pad's RT + B becomes the plain B) and Simulation's parity row and golden. It applies after Controls' w13 and w14 on fb4a2c310.

## What it does

- **`ownMove.stickOnly` is on in main's data** (`data/director/interrupts.json` `beamPlays.front.ownMove`).
  - **RT + B is the plain B everywhere, with no refusal word** (§7). `DirBrawl.isB` reads any face "sig" as B's heavy, for a player and the computer, in a duel and in Pile-On. A signature that isn't the stick's own beam and still reaches `DirExchange._start` (with the brawl off, or the Simple layouts' hold edge) starts as B's heavy. The NEED 45 and RECHARGING banners can't fire for it. The stick's own beam in Pile-On, with Pile-On's beams off, is still refused (`horde_sig`, §5).
  - **The computer's signature is its stick hold to the top stage** (`DirBeamMove.aiStart`). Where it can't start the hold now, it waits and starts it once it can (`DirBeamSpace.aiLater` and `aiWaits`, as under the beam trial). It never presses the face signature. `aiStage`'s share by level no longer shortens its signature.
  - **The last stand's free signature is the stick's beam held to its top** (§7). While the last stand's 20 s are open (`SimFighter.sigFree`), the first beam released at the top stage the fighter's ladder allows is the free one. Its price is covered up to `ownMove.lastStandCover` (45 ki, new in the data), and no cooldown bars it. It closes the window. In the window the hold climbs with the same cover and the top doesn't drain, so the free beam costs its price less 45 and no more. A beam released below its top pays its stage and keeps the free one. The computer uses the same hold (its choice already ignores the cooldown in the window). Code: `DirBeamMove._prices`, `_priceOf`, `_freeTop`, `_pay`.
  - **The beam's cue says which it was:** `beam_stage`'s source is "free" for the last stand's free beam, "top" for any other beam at the top stage, and empty below it. It's a cue, so nothing is hashed, and no reader uses the source today. UI's beat 6 can be met by it, and QA can count free signatures with it.
- **The RT window goes.** `DirBrawl.noteRt`, `rtKeeps`, `blindRt` and the slot writers are removed, along with the `DirExchange` call, and `isB` no longer reads `bNoBeamKeepRt`. The slot stays reserved and unwritten, so the slots after it (the computer's visible holds) keep their places and their hashes. The key itself (`switches.bNoBeamKeepRt` and its reader `SimInputData.b_no_beam_keep_rt`) is Controls'.
- **The checks move to the stick's beam held to its top:** RB and the stick toward the rival, held up the ladder, let go. Answers that used a face press move to the stick's fire-back.
  - `beam_front_check`: its signature by the stick, and its answers by the stick's fire-back. The lit hand's rows press in the shooter's window, from the shooter's release through the tell, since a stick's hold has no incoming beam until it's let go. The non-stationary charge's stand-off kick at point blank (a negative control in a mode the game doesn't use) retires with the face press.
  - `aim_throw_check`: the signature is a stick hold aimed at the rival. The bug's negative control (the face signature taking a refused release's throw) retires: a hold aims itself.
  - `morning_fixes_check`, `outside_check`, `push_mode_check`: the shooter's signature by the stick.
  - `stray_beam_check`: the RT window's rows become "RT + B is the heavy at every tick after RT's press, and nothing is written for RT".
  - `beam_move_check`: the stickOnly rows: a face press that reaches the director (no beam and no refusal word), the Simple layouts' hold edge, and the computer against the computer. §7's rows:
    - with too little ki, the first top-stage beam in the window fires for its price less 45, at most, and closes it; the next pays in full;
    - a beam below its top pays and keeps the free one;
    - the computer's last stand fires its free beam from the stick hold, at its top;
    - the cue's sources read "free" then "top".
  - `beam_trial_check`: in a state whose data has the beam trial on (Orb's), it says it's a main-data check and skips. The computer's signature in a brawl keeps its control (the trial off: the old point-blank beam), run with stickOnly off, since that beam exists only then. **The old fire-back row retires** while stickOnly or Controls' `bNoBeam` is on. Its shooter fired today's travelling beam with the face press, and that's the plain B now. Under the trial a stick's beam is the beam in space, so no old travelling beam is left to answer. It already failed on the base with Controls' `bNoBeam` alone (0 struggles), and it passes on main. The stick's fire-back at the stick's travelling beam, with the trial off, is `beam_front_check`'s.
  - `beam_ai_check`: the control "off, the computer's signature is the old request" runs with stickOnly off, since the old request is the face press.
  - `grab_charge_check`: the rival's signature that ends a charge on its way (`waySig`, `exchangeOff`) starts as its stick's own beam (`ownBeam`), since a face "sig" is the plain B.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `sig-off-face.patch` | `sim/director/beam_move.gd`, `beam_space.gd`, `brawl.gd`, `exchange.gd`; the checks above in `sim/director/tools/`; `data/director/interrupts.json` (`stickOnly` true, `lastStandCover` 45, and their note) | Encounter's |
| `grant-tools-interrupts-schema.patch` | `tools/schemas/director-interrupts.schema.json`: `stickOnly` and `lastStandCover` in `ownMove` | **Tools' (a grant)** |
| `grant-ui-reads-beat6.patch` | `ui/data/reads.json`: beat 6's hint, alt0 and nudge, the words Narrative and Legal cleared (RL-448); its done line is unchanged. With them, `localization/pseudo/ui/data/reads.json`, made again by `node tools/l10n/pseudo.mjs --write` (the data job's `--check` reads it). On 9364d5f50 the data job passes with it (47 steps, 0 failed) | **UI's (a grant)** |

Apply after Controls' w13, w14 and sig-off-face (with their grants), on fb4a2c310.

## For the EP to route

- **Simulation:** the computer's signature changes (the top stage, never the face press), so computer-against-computer duels change. The gates below list which of my 12 hash matches move. The golden (with Controls' flip) has to take it; my parity run in the same tree is below.
- **Controls:** no new refusal code (RT + B is the plain B, §7). The key `bNoBeamKeepRt` and its reader are yours to retire.
- **UI:** beat 6's words (the grant). No sim code sends a beat today: beat 6 lives in UI's mock feed. When it's wired, it's met by a `beam_stage` cue whose source is "top" or "free", not by 45 ki. Your How to play page 1 (`ui/data/howto.json`) still says "call your signature", which may want Narrative's words for the stick's beam.
- **QA:** §7's reads can use the cue: free beams are `beam_stage` with source "free" (at most one a last stand); a face press's beams, 0.
- **Game Design:** `aiStage` no longer shortens the computer's signature (it always holds to its top). With stickOnly on, `ownMove.ai` off would leave the computer no signature at all. Both are on in main's data; keep them together.
- **Game Design, for later (main's data only):** with the trial off, a stick fire-back at the stick's travelling beam starts at 0.5 plus the power lead plus the meet shift (about 0.56 two ticks in), and against Easy, holding alone won 0 of 12 (10 of 12 at the old face beam). Orb's state has the trial on, where fire-backs use the beam in space.

## Gates

On da200f768 (fb4a2c310 with Controls' w13, w14 and sig-off-face, all their grants) with the patch and the schema grant, against the same commit clean:
- **The 12 AI matches** (3,600 ticks each, hashes at 1,200, 2,400 and 3,600):
  - In main's data, 7 of 12 lines move, all duels, because the computer's signature is its stick hold to the top stage: the default world seeds 4 and 12345, the same with `"walls": false`, gen 2 seed 12345, and field planet 7 seeds 4 and 12345. Pile-On's two don't move.
  - In Orb's state, nothing moves: there the beam trial already made the computer's signature its stick hold.
  - 0 script errors.
- **Parity:** the golden fails on the planet match's crater (2,651 against the golden's 1,485; the slide is unchanged). On the clean base it passes. The computer's top-stage beams carve more, so Simulation's golden has to take it, with Controls' flip.
- **The signature checks**, each 0 failed: aim_throw, arc, beam_front, chase_tap, driver, flight_strike, hold_answer, morning_fixes, outside, own_ending, planner_reads, press_decides, push_mode, stick, stray_beam, walk, beam_move, beam_ai and sigvariants.
- **beam_trial_check --ci:** 0 failed. On the clean base it fails 1 (the old fire-back, from Controls' `bNoBeam`); on main it passes.
- **grab_charge_check:** at full size, 1 failed, the Medium slip row, which fails on clean main too. Combat traced it to a gap in the check, and its fix is in Encounter's np-flurry-break park. At CI's size (`--ci`, as CI runs it): 0 failed (1,106 s), and clean main the same (0 failed, 1,104 s).
- **horde_check:** main's data, 447 checks, 0 failed; Orb's state as CI builds it (`--trial`), 449 checks, 0 failed (2,790 s).
- **The data job:** 43 steps, 0 failed. Both patches `git apply --check` on da200f768; UI's grant on main. 0 CR bytes.
