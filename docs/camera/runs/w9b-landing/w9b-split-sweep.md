# Parked: window 9b's opening in one view (split_sweep's opening and intro-resize rows)

Camera, 2026-12-08, on the EP's brief (window 9b blocker, second item): split_sweep, gate and nightly, fails 9 rows on land-w9b (0f61490d1) and passes them on main f27e3e6eb.

## Verdict: the picture moved (a camera fix, not a pin)

Window 9b's opening band (World, `data/biomes/planet.json` touchClear 2400, touchReach 3100) puts seed 3's start spots on the default world 900 apart, on ground **781 units apart in height** (3011 and 3792). The old opening had them level. A pair that far apart in height is under the split line, so:
- **with the intro skipped** (the default setup), the match starts split at its first tick;
- **in an intro that is reset partway through** (a window resized or rotated, a page laid out late, a replay seek), the rig adopts the staredown, and then the ordinary split rule opens a split with its divider while both fighters still stand in their craters. An intro with no reset already passes on 9b.

A player sees both. Main's code with only 9b's `planet.json` and `sizes.json` fails the same 9 rows with the same numbers, so the rule behind it is old. 9b's data is what brings it into the shipped opening. Pinned to the old opening, 9b passes all 9 rows, but that would hide a real picture, so this park is a fix, not a pin.

One line of evidence a row (records: `docs/camera/runs/0f61490d/w9b-split-sweep/results.txt`, its `OD` and `IT` trace lines):

| Row | 9b | Evidence | With the fix |
| :--- | :--- | :--- | :--- |
| opening default: not one view | split | tick 0: mode split, sep 1.000, the pair 809 apart, ground 3016 and 3797 | one view from tick 0 (zoom 0.45); edge margin 0.338, smallest 0.069 (floor 0.046) |
| intro resize double_drop first 0 gap 48 (2 rows) | divider 95, two panes 47 | tick 192, 107 intro ticks left: mode opening, sep rising 0.037 a tick, both in their craters (ground 3011 and 3792) | 0 and 0 |
| intro resize latecomer first 0 gap 154 (2 rows) | divider 95, two panes 47 | the same staredown split | 0 and 0 |
| intro resize latecomer first 1 gap 100 (2 rows) | divider 149, two panes 101 | the same, opened earlier in a longer staredown | 0 and 0 |
| intro resize long_look first 1 gap 48 (2 rows) | divider 215, two panes 167 | the same, through the long look | 0 and 0 |

The shipped travel budget (off; the sweep runs it on) gives the same 9 failures on 9b plus an edge margin of 0.077 against 0.08, and with the fix it passes too.

## The fix (render/camera/split_rig.gd only)

- **The intro owns the screen.** While `intro_active`, `_update_trigger` keeps one view (`_set_split(false, "intro")`). The rig's own intro code already said so (`_intro_adopt`: "the intro's shots own the screen"), but the ordinary rule wasn't told.
- **A match's opening starts in one view when one view can hold the pair.** In the fight's first `SPLIT_LOOK_FROM` (3 s) of `S.T` (the sim's fight clock, which stands still through the intro), `reset` opens a split from the pair's size only if the one view would draw them at or under the floor (`R_FLOOR`, or `MIN_PX` on a small screen). After that the ordinary rule decides with its dwell and its closing guard. A reset later in a fight (a resize) is unchanged.
  - The first version left out the floor clause. The full sweep then failed one staged row: "launch split 26718", posed 9,000 apart, which the rig can't hold in one view, had 5 budget cuts against a bound of 4. With the floor clause that row starts split as before, and the whole sweep passes.

No data and no sim code changes, so it is golden-neutral. On the old opening these rows give the same numbers as before (edge margin 0.053, smallest 0.077, 9 opening-keep ticks).

| Patch | Owner | What | sha1 (of the file) | sha256 | Lines |
| :--- | :--- | :--- | :--- | :--- | ---: |
| `w9b-split-sweep.patch` | Camera | `render/camera/split_rig.gd`: reset's first layout in the opening, and the intro's one view | 968c3c39c227484c8223fefbde46f77f9c67a105 | 542406a8498692eee7f2d81c1f21514475bd3f76a8a4f34dea0d10a61a4b0284 | 6 added, 1 removed |

**Landing.** `git -c core.autocrlf=false apply` on land-w9b (0f61490d1), 0 CRLF. It touches no line of rush-closing or horde-tail (both already in land-w9b).

## Proof (land-w9b 0f61490d1 + this patch, below-normal priority, fresh data each run)

- Camera suite: all 19 `render/camera/tests/*_check.gd` pass, `reset_frame_check` among them (8 checks).
- `split_sweep` with the gate's and the nightly's arguments (the defaults): **passed**, all rows.
- Rendering's gates (`docs/ep/gate/render-gates.sh`'s list and `horde_draw_check`) plus `tools/validate.js`: 26 of 26 exit 0.
- The 9 rows on the probe: 0 failing with the travel budget on and off.

## The look gate

Seed 3's opening on the capture page (`ai`, no intro, the default world), ticks 0 to 150, both flash modes. Left: land-w9b as it is; right: with the patch. Git-ignored: `docs/camera/img/default-view-stack/w9b-split-sweep/` (open3-normal and open3-reduced: GIF, stills at 2, 20, 45, 60 and 90, clips.json redacted).
- The halves differ from tick 1 (39 to 58% of pixels) to about tick 70, and are the same from about tick 130. Both modes give the same numbers.
- **Tick 2:** 9b opens split, with a diagonal divider and an edge pointer under each fighter. The fix opens in one view with both fighters, small while their ground is 781 apart in height (above the floor).
- **Ticks 45 and 60:** 9b is still split, and each pane draws both fighters, so each is seen twice, with pointers. The fix keeps one view, each fighter once.
- **Tick 90:** the same picture on both sides.
- **The cost.** At tick 0 the fix draws the fighters at 0.047 of the screen height (zoom 0.45; 34 px at 720p). That is under the split line (0.055) and above the floor (0.032). They reach 0.068 by tick 30 and 0.09 by tick 60. So for about half a second this opening shows two small fighters in one view instead of two panes. If Orb prefers the panes there, the intro half of the fix stands alone, and the opening half is Orb's call on the split line at the opening.
- A reset partway through an intro can't be staged on the page (the page has no intro). The sweep's intro-resize rows are that check.
