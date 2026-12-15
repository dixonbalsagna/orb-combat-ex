# dev-dials: three dials for Orb's own copy (Tools, 2026-12-14)

The EP's brief: Orb turns three things up and down while playing, and the game's report prints where they ended. Made with AI assistance. A park, **frozen once reported**: nothing here is in the project until the EP lands it. What Orb reads is `docs/tools/dev-dials.md`.

**Only the developer keys.** Nothing is read, written or changed in a copy without `dev_keys` on; with it on, nothing changes until a dial is pressed. Each dial works under Reduce flashing (none cuts or flashes the picture).

| Key (Shift: back) | Dial | Steps (data/dev/dials.json) | What it sets |
| :--- | :--- | :--- | :--- |
| F5 | Enemy arrival speed | 1 as played on 13 December (refill 2 ticks, 3.2 of flat out) / **2 the file's own** (start) / 3 slower (45 ticks, 1.0, Game Design's numbers) | `respawn.ticks` and `respawn.speedMul` in the loaded `data/fight/horde.json` |
| F12 | Picture top speed in a fight | **1 as today** (start; no ceiling) / 2 one step under / 3 two steps under | `split_rig.pile_top_speed`, widths a second (**Camera's variable**) |
| Ctrl+F12 | Lunge camera | **1 today's** (start) / 2 the new one / 3 the gentler one | `split_rig.lunge_gentle`, 0 / 1 / 2 (**Camera's variable**) |

The step shows in yellow at the top of the picture for 3 seconds after a press ("ARRIVAL SPEED  3 of 3  slower  (refill after 45 ticks, arrives at 1.0 of flat out)"), always on the F3 readout ("dials: ..."), and in the start screen's key list. A report's Settings line gains `dial_arrival=1`, `dial_lunge=2`, `dial_top_speed=3` for each dial off its start step, and nothing when all are at start.

## Files (three patches; apply all three, in one commit, with the check)

| Patch | sha1 (12) | Files | Owner / grant |
| :--- | :--- | :--- | :--- |
| `tools.patch` | `c3e2b3bcff68` | `data/dev/dials.json` (new), `tools/schemas/dev-dials.schema.json` (new), `tools/schemas/map.json`, `tools/fixtures/cases.json` (5 cases) | **Tools** (a new folder `data/dev/`: the EP's word) |
| `grant-rendering.patch` | `f5fa64391f85` | `render/core/dev_dials.gd` (+ `.uid`, new), `render/core/main.gd` (a var, one key hook, one frame hook), `render/core/hud.gd` (note, F3 line, key list), `render/tools/dev_keys_check.gd` (14 rows) | **Rendering** grant |
| `grant-ui.patch` | `4edbf768f1da` | `ui/widgets/ui_feedback.gd`: `extra_settings` appended to `settings_line` (empty everywhere without dev keys) | **UI** grant |

    git -c core.autocrlf=false apply docs/tools/pending/dev-dials/tools.patch
    git -c core.autocrlf=false apply docs/tools/pending/dev-dials/grant-rendering.patch
    git -c core.autocrlf=false apply docs/tools/pending/dev-dials/grant-ui.patch

The three apply cleanly on `2a38aa0b0`. No sim file is touched.

## What Camera must give (a grant for Camera; not in these patches)

Two plain variables on `SplitRig` (render/camera/split_rig.gd), **default = today's picture exactly**, named exactly:

- `var pile_top_speed: float = 0.0`: the most the calm one view may move while a fight is on, in screen widths a second; 0 means no ceiling (today). Eased, never cutting. Camera's two numbers for steps 2 and 3 go in `data/dev/dials.json` `dials.top_speed.steps[1,2].widths` (Camera's numbers, confirmed by the EP 2026-12-14: 1.5 and 1.0 screen widths a second, both under today's 2.1 at 99 in 100).
- `var lunge_gentle: int = 0`: 0 today's lunge camera, 1 the recommended new one (box 0.30 to 0.70 across and 0.47 to 0.85 down, start at most 16 widths a second, aim on the landing place from its first tick: `docs/camera/runs/193f6d161/lunge/README.md`), 2 the gentler one (start 10).

The dial only sets them (every frame, so a new match keeps them). Until Camera adds them, the dial still steps, and its note says "(this build's camera has no such switch yet)". The check passes either way and checks the value once the variable exists.

## What it does to the fight, and the one choice made

The arrival dial is the only one that changes the fight, not only the picture, so:
- It writes the two numbers into the loaded data (`SimHorde.data().respawn`); the file is never written, and step 2 puts the file's own back to the bit (the check compares).
- **While it is off its start step the match is not recorded as a replay** (`recorder.armed = false`: a saved replay of a match with other numbers would not play back). The note says so. Everything else about the report is as before.
- **In a network match it puts itself back at once** (every frame while `host.lan` is set) and F5 does nothing: two PCs on different numbers would part. Press it back to step 2 before a LAN test.
- The choice made without asking: live, not "from the next new match". The other way keeps replays but makes Orb press N after each press.

## Proof (scratch clone of main, one Godot process at a time; QA's long run was going)

| Check | Result |
| :--- | :--- |
| `render/tools/dev_keys_check.gd` | **68 rows, 0 failed** (14 new: keys off, F5, F12, Ctrl+F12, the note and the Settings line each under Reduce flashing off and on; the replay; a network match; reset) |
| `sim/core/tools/golden.gd` (regenerates the golden record) | writes **the same file** as main: `git diff` of `sim/core/test/golden.json` is empty (60 constants, 8 streams, 9 matches, 159,889 ticks, 293 s). No sim file changed |
| `node tools/validate.js` / `--self-test` | 0 errors, 2 old warnings / **10583 of 10583** (5 new cases) |
| determinism lint, godot-launch lint, check-scripts table, content screen | ok / 24 of 24 / 0 unreviewed / 0 hits |

Not run: `hud_check` and the look-gate clips. Without dev keys nothing is drawn or changed, so there is no look to put side by side; with them, the note is one line of text for three seconds. `hud_check`'s only contact is `UiFeedback.settings_line`, which returns what it did when `extra_settings` is empty.

## Risks

- **The note is text over the picture** for 3 seconds, in Orb's own copy only (never a marker over a fighter). Say if Orb would rather it sit in the F3 readout alone.
- **Step 1 and step 2 of the arrival dial are the same** until Game Design's `arrival.patch` (30 ticks, 2.0) lands in `horde.json`; after that, step 1 is the old fast one, step 2 their parked values and step 3 (45, 1.0) slower still. Game Design measured the run at 7:48 to 8:13 in every step.
- **A match with the arrival moved is not a replay**, so a report filed in it has no replay to attach.
- **F5 and F12** were free. Alt is not used, since Alt keys are refused under Reduce flashing, which is Orb's default.
- A testers' package carries `data/dev/dials.json` but never reads it (no dev keys, so `DevDials` is never asked); `desktop-package`'s own check still refuses `dev_keys` true.
