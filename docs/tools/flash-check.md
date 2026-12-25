# The photosensitivity check (2026-10-06)

Owner: Tools and Pipeline. Legal's condition for the public web build (docs/legal/photosensitivity-note.md): WCAG 2.2 success criterion 2.3.1, "three flashes or below threshold". Two halves: the count runs in CI, the pixels run by hand on a local web export. Zero budget, headless only, Node built-ins and the project's own Godot.

**What a pass means.** Half 1 passing means: *in the worst cases below, no 60-tick window grants more than 3 flashes (1 under reduced flashing) among the sources that ask the flash register.* Half 2 passing means only that the analyser, under the reading written out below, found no failure in the captured frames; the sentence to use then is exactly: "An automated flash check based on WCAG 2.3.1 (general flash, red flash and area), run on recorded gameplay, found no failure." Neither half is a clearance, and no other wording is used for either (not "safe", not "seizure-safe", not "tested for photosensitivity", not "WCAG compliant", not "certified"). The README's wording ("contains flashing effects, has not been analysed for photosensitivity") stays true until a recognised analyser has been run over recordings of the real build. **Half 2 under the corrected reading finds five of sixteen clips failing: see "What it found".**

## Half 1: the count (in CI today)

```
godot --headless --path . --script res://tools/flash/flash_worst.gd [-- --out=build/flash --only=mash,clash --ticks=1800 --seeds=12345,4 --trace --negative-control]
node tools/flash/check-log.js build/flash
```

`tools/flash/flash_worst.gd` plays each worst case through the real game scene (`render/main.tscn`, `main.frame`) with the real input path (two pads on the hub: device 0 is slot 0, device 1 is slot 1; the arena layout's west, north and east buttons are the light (X), the medium (Y) and the heavy (B); the signature is RT held and then B, which is what the clash and signature scripts press since the three-strength brawl, 2026-10-11), once in normal mode and once with `vfx.force_reduced`, and writes `flash-<scenario>-<mode>[-<seed>].json` with the register's whole log (`log_rows()`), its summary, a tally of every sim event, and a proxy count for Rendering's body hit flash. `tools/flash/check-log.js` then **recounts every window from the rows**, not from the register's own running figure, and also fails if the two disagree. **The scene has the game's compositor attached** (`SplitView`, as `render/core/main.gd` does when it is not a tool's `manual` main): Camera's three sources, `cut_dip`, `cut_in_panel` (the inset strip, weight up to 1) and `transform_cut`, ask the register themselves and are in the logs and in `sources.json`'s `counted`. Until 2026-10-11 a tool's main had no compositor, so the headless count never saw them and the web build's register differed from the headless one by the strip's grants (about 4% of ticks in every AI clip).

It **fails** when: any 60-tick window grants more than 3 flashes (more than 1 in a reduced run); a red flash was granted; a log is full (the register keeps the last 2,400 asks) so earlier asks are missing; a reduced run never ran reduced; a scenario of the required set is missing; a scenario did not show the events it exists to show (`tools/flash/sources.json` `minEvents`, so a run that plays nothing cannot pass); no flash was asked anywhere; a flash source appears in a log that `sources.json` does not know (add it there). The window is the register's: a grant counts against another if they are fewer than 60 ticks apart.

| Scenario | What is played | Must show |
| :-- | :-- | :-- |
| `mash` | both fighters human, walking into reach, light every 4 ticks each (staggered), a heavy now and then, 1,800 ticks | 20 damage events |
| `mashcity` | the same mash, in the re-laid city: both set down beside its tallest tower on tick 0 (Rendering's clip 1, docs/rendering/lanes-camera-flash.md: the towers' facades under the shake of a hit-stop), 1,800 ticks | 20 `damage` events |
| `clash` | both human, ki kept full, both hold RT and fire the signature (B) together every 30 ticks, 1,500 ticks | a `beam_outcome` of kind CLASH |
| `signature` | P1 human holds RT and fires the signature (B) on a 90-tick cycle against the AI, 1,500 ticks | a beam outcome |
| `transform` | AI against AI, the form made ready for both at ticks 60, 500 and 1000 (tier 1 to 4; the game never goes past 4), 1,500 ticks | 4 `transform` events |
| `collapse` | AI against AI, both set down beside the tallest tower on tick 0 (so the blasts are on screen), then, from tick 90 and every 150 after it, a blast and its second 3 ticks later at the front row (row 1, the fighters' plane) nearest them (`WorldStructures.explode`; the second because a blast cannot finish a standing building, stages.json leaveFrac; only the front row because a blast reaches 2,080 units in depth, re-laid city of 2026-10-11), 1,500 ticks | 3 `building_fall` events and 3 staged blasts |
| `ai` | the AI-match set of `sources.json`: every pairing of the roster at its fixed seeds (the launch pair at 12345, 4, 7, 1, 3, 5, 38, 39), forms made ready at 300 and 1500, a tier raised at 900 and a worn core at 1200 (hash_check's), 3,600 ticks | 20 damage events; every needed fighter fires its signature across a pairing's seeds |

The only direct writes into the sim are the ones `hash_check.gd` already makes (`formReady`, `tier`), ki refills for the beam cases and the staged blasts. All 26 runs take about 3 minutes; two runs write byte-identical files.

**The negative control** (`--negative-control`) adds four flashes at ticks 100 to 130 that the register cannot refuse (its `note`); the recount must then fail with "4 in the 60 ticks from 100". CI runs it and fails if the check passes. `tools/flash/selftest.js` (51 checks, no build needed) covers the recount's edges (the 60-tick window, refused asks, reduced cap, unknown sources, a full log) and the analyser (below).

### Results of half 1 on HEAD 68a9663f, 16 runs, 0 script errors

| Scenario | Normal: asks, granted, worst in 60 ticks (cap 3) | Reduced: asks, granted, worst (cap 1) |
| :-- | :-- | :-- |
| mash | 60, 32, 2 | 60, 0, 0 |
| clash | 31, 12, 2 | 31, 4, 1 |
| signature | 209, 41, 3 | 209, 4, 1 |
| transform | 114, 33, 3 | 115, 6, 1 |
| collapse | 103, 30, 3 | 103, 5, 1 |
| ai (seeds 12345, 4, 7) | 291/80/3, 334/83/3, 242/74/3 | 293/13/1, 335/13/1, 245/11/1 |

By source over all normal runs, granted and refused: body_hit 239/744, head_flash 22/132, block 44/104, beam 11/0, transform 17/1, explosion 27/10, shot_hit 2/7, guard_flash 12/0, cue_flare 7/1, beam_clash 4/0. Reduced: body_hit 0/983, head_flash 0/154, block 0/148, beam 9/2, transform 14/4, explosion 18/19, shot_hit 0/16, guard_flash 11/1, cue_flare 0/8, beam_clash 4/0. **Everything passes**, and the register's own figure and the recount agree in all 16.

**The big events keep their slot.** Of 70 big asks (explosion, transformation, beam, beam clash) 11 were refused in normal mode, all "cap" and mostly by other big events; at those moments low-priority flashes held at most 2 of the 3 slots, and in no window did they take all 3. In reduced mode the register's cap of 1 refuses 25 of the 70, as it is meant to.

**Every flash source now asks the register** except the split divider's slam flash (Camera's and UI's), which nothing asks for. The body hit flash is also counted by proxy from `hurtT`: the worst is 4 flash starts on one body in 60 ticks (the AI matches); advisory, because one body is a small part of the frame and the area test decides.

## Bringing the site back: the recorded pass (2026-10-06)

The playable site is offline (tools/site.json). It cannot be turned on by the one switch alone: `tools/build-site.mjs` builds the playable site only when `tools/site.json` has `"offline": false`, an `"approved"` date (Orb's word, recorded in the commit) **and** `tools/flash/release-pass.json` holds a pass for the commit being published.

- **Recording.** After a full required-set run (`run-pixels.mjs`, every clip in both modes, on a clean export of the commit) that is PASS in every row, `node tools/flash/release-pass.mjs --record --summary <run's summary.json>` writes the file. It refuses a summary that misses a clip of the required set, has a capture error or has a row that is not PASS.
- **What it holds:** a **content hash** (the git tree and blob ids of everything the player runs: every top-level entry except prototype, qa, research, docs, tools, .github and the repository's own text files), the sha-256 of `tools/flash/sources.json` (the required set), of `wcag.js` and `verdict.js` (the analyser's reading and verdict) and of `render/tools/flash_capture.gd` (the staging the clips were captured with), the commit, the date, and one row per clip: verdict, the three runs' counts, red, the margin and the whole-screen dips.
- **What makes it stale:** any change to the content hash (render/, sim/, data/, ui/, audio/, art/, project.godot, the Web preset's block of export_presets.cfg and the lines outside every preset: see "The export presets" below), to the required set, to the analyser or to the capture staging. **A docs-only commit does nothing to it**, nor does a change to tools/ outside the analyser files, qa/, research/, prototype/, .github/ or the readme, because the hashed trees exclude those (the self-test builds a throwaway repository and checks each case). `art/` is hashed whole, which is conservative: an art-concept change asks for a new pass.
- **The cap on dips:** no two whole-screen dips of a clip may be closer than 60 ticks (each dip already counts in the flash count; this keeps them from coming in a train).
- **Checking:** `node tools/flash/release-pass.mjs --verify [--commit <sha>]` says which part failed. `build-site.mjs` runs the same check on HEAD of the checkout (the commit CI publishes). `tools/flash/release-pass-selftest.mjs` (19 checks, in the `flash` CI job) covers what stales a record and what does not.
- **What it does not do:** it does not run the pixel check (that takes about 70 minutes on this PC and cannot run on a runner), it trusts that the summary is from a real run on that commit's export, and it does not replace Orb's word: the `approved` date is the decision.

## Half 2: the pixels (run for real, 2026-10-06)

```
godot --headless --path . --export-release "Web" <site>/index.html                # a HEAD export (about 20 s, one Godot process, templates already installed)
godot --headless --path . --script res://tools/flash/flash_worst.gd -- --out=<flash>   # the headless runs, for the cross-check
node tools/flash/run-pixels.mjs --dir <site> --path "/index.html?flashcap=1" --out <clips> --flash <flash> [--jobs 3] [--only mash,clash] [--keep]
node tools/flash/analyse-frames.js <clip or folder of clips> [--scale 1] [--dips]   # by hand (--json for the per-tick windows)
node tools/flash/hit-windows.js <analysis.json> <flash-run.json> [--source body_hit]  # how big a window changes after a source's flashes
node tools/flash/pixel-selftest.mjs                                           # the pipeline on a page that flashes on purpose (in CI)
```

**A local web export costs nothing**: the Godot 4.7.2 web templates are installed on the machine that exports (a `git archive HEAD` copy, `--import`, then `--export-release "Web"`; build_info.json from `tools/write-build-info.mjs` is optional). CI's `site` job builds the same thing and could hand its artifact to this runner; it does not today. `run-pixels.mjs` serves the folder itself, drives headless Chrome (a throwaway profile, 1024 by 768 at device scale 1), steps Rendering's hook (`render/tools/flash_capture.gd`, offered at `/play/?flashcap=1`) one tick per screenshot, analyses every clip at full size, deletes the frames of clips that show no failure (`--keep` keeps them), and writes `summary.json`. Sixteen clips (the six cases, normal and reduced, `ai` at three seeds) are 35,000 frames and took 35 minutes on three Chrome jobs. On Git Bash set `MSYS_NO_PATHCONV=1` or quote `--path`.

**What exists.** `tools/flash/wcag.js` (PNG decoder, the analyser), `analyse-frames.js`, `capture-web.mjs`, `run-pixels.mjs`, `mock-page/` and `pixel-selftest.mjs` (six scenes through headless Chrome with known answers: a still frame 0, the whole frame at 3 a second passes, at 4 fails, a 2.25% corner at 10 a second passes, a 4% corner fails, red against grey is a red flash and no general one).

### What it found, under the corrected reading (16 clips, HEAD 68a9663f plus the collapse staging below)

**Under the corrected reading five of the sixteen clips FAIL** (more than 3 flashes in a second): the collapse case in both modes, `ai` at seed 12345 in both modes, and `ai` at seed 4 in normal mode. Four more sit at exactly 3, within the standard and over our gate of 2.5 (below). **Nothing is red.** (Yesterday's "no failure found" used an area test four times too lenient and a red formula that was not the standard's; it does not stand.)

| Clip | Ticks | Worst second, general flashes: normal / reduced | Starts at tick (normal) | Red flashes | Result |
| :-- | :-- | :-- | :-- | :-- | :-- |
| mash | 1,800 | 3 / 2 | 1455 | 0 | over our gate (normal); reduced passes |
| clash | 1,500 | 3 / 3 | 182 | 0 | over our gate (both) |
| signature | 1,500 | 2.5 / 2.5 | 83 | 0 | passes the gate |
| transform | 1,500 | 2 / 2 | 449 | 0 | passes the gate |
| collapse | 1,500 | **4.5 / 4.5** | 1352 | 0 | **FAIL (both)** |
| ai, seed 12345 | 3,600 | **4.5 / 4.5** | 3290 | 0 | **FAIL (both)** |
| ai, seed 4 | 3,600 | **3.5** / 2 | 1812 | 0 | **FAIL (normal)**; reduced passes |
| ai, seed 7 | 3,600 | 3 / 1.5 | 1776 | 0 | over our gate (normal); reduced passes |

The same table with the register: in every clip the register in the web build counted the same flashes as the headless run at every tick (cross-check below), and each clip's register worst is at or under the cap (3, or 1 in reduced mode). The pixels exceed what the register counts because most of what changes the screen is not a register source.

**The five new seeds of the AI-match set (1, 3, 5, 38, 39), full length, against the gate** (2026-10-06, HEAD 68a9663f plus the collapse staging; the register in the web build agrees with the headless run at every tick in all ten):

| Seed | Worst second, general flashes: normal / reduced | Starts at tick (normal) | Result |
| :-- | :-- | :-- | :-- |
| 1 | **4** / 3 | 2138 | **FAIL normal (over the standard)**; reduced over our gate |
| 3 | 2.5 / 2.5 | 3441 | passes both |
| 5 | **4 / 4** | 841 | **FAIL both (over the standard)** |
| 38 | **3.5** / 2.5 | 2286 | **FAIL normal (over the standard)**; reduced passes |
| 39 | 3 / 2.5 | 1473 | normal over our gate; reduced passes |

Red is 0 in all ten. Whole-screen dips: ai 3 reduced tick 460 (40% of the frame, mean luminance 0.253 to 0.153) and ai 38 reduced tick 575 (43%, 0.266 to 0.159); one in each clip, so no interval between two.

**The whole required set today** (26 clips: 10 fixed, 16 AI): **11 pass the gate and 15 do not**: nine are over the standard (collapse and ai 12345 in both modes, ai 4, 1 and 38 normal, ai 5 in both) and six more are at 3 (mash normal, clash in both modes, ai 7 normal, ai 1 reduced, ai 39 normal). Only ai seed 3 passes in both modes of the AI set; the reduced mode passes more clips than normal (ai 4, 7, 3, 38, 39 and mash) but not all, and where it does not help (collapse, clash, ai 12345, ai 5) the pixels are the same in both modes.

**Case by case.** Frames are in the run's scratch folders; ticks are the clip's tick numbers (the file `frame-NNNNNN.png` is tick NNNNNN).

1. **collapse, ticks 1352 to 1397 (both modes): 4.5 flashes.** Eleven qualifying changes in 45 ticks, each 110 to 283% of the window limit (21,824 px), alternating every 2 to 10 ticks. The camera flies close past building facades while the blasts go off, so large dark and bright façades and the blast's flash sweep through the same windows. Reduced flashing changes nothing (4.5 both ways). Yesterday's reading called this "exactly 3"; the sliding window and the pooling count it as 4.5.
2. **ai seed 12345, ticks 3290 to 3328: 4.5 (both modes).** A beam signature landing with an explosion: the white beam and the explosion's flash alternate with Camera's inset cut-in panel opening and closing and a broad grey band across the screen, nine changes in 38 ticks, each 102 to 151% of the limit. Reduced flashing does not calm the beam, the panel and the band together.
3. **ai seed 4, ticks 1812 to 1872: 3.5 (normal).** The same kind of beam and impact, nine changes in 60 ticks (109 to 260% of the limit). The reduced run of the same seed is 2.
4. **At exactly 3, no margin:** mash normal (tick 1455: the camera pans across a mountainside, sand to grey and back), clash in both modes (tick 182: the beams meeting), ai seed 7 normal (tick 1776). A slightly faster pan or a second beam would fail them.
5. **Reduced flashing does not reliably reduce the pixels.** Clash, collapse and ai 12345 read the same in both modes; transform and signature the same. The register's cap of 1 a second removes VFX's and Rendering's flashes, and what remains (the camera, the beam's body, the scenery) is not under the setting.

**Red: none.** The red test finds 0 flashes in all 16 clips; the largest window it ever sees is the collapse blast's orange flames, 19% of the limit.

**Dips.** Whole-screen dips (a general down change over 40% of the frame or more) in the 16 clips: collapse tick 1262 (54% of the frame, mean luminance 0.211 to 0.124, one frame down, back in four), transform reduced tick 120 (41%, 0.288 to 0.166), ai seed 7 reduced tick 368 (43%, 0.276 to 0.164). Each is one down change, and none has another within a second, so the shortest interval between two dips is not defined in these clips. Each dip counts as a flash over the whole screen area under the standard (one dark pulse: a down change and its return), and the 3-a-second rule and the 10% step apply to it; nothing here limits how often cuts can come. (The dip at collapse tick 1262 looks like Camera's safety-cut brightness dip, `split_frame.gd` `CUT_DIM`; I did not trace its trigger.)

**The body's white on a hit, re-read against the smaller threshold.** A body is about 40 by 90 px at 1024 by 768, about 3,600 px; both bodies fully white in one window would be about 7,200 px, a third of the 21,824-px threshold. So the body's white on its own cannot reach the area test. The measured windows near a body_hit grant (the largest window within 8 ticks after a grant, from `tools/flash/hit-windows.js`) are 101 to 115% of the threshold in mash, transform and signature, but the camera, a beam or an explosion is happening in the same ticks, and the analysis cannot separate them. **Not attributable**: I report the geometry bound and no more.

**The register in the web build counts the same flashes as the headless run, every tick**, in all 16 clips (the register's count per tick read from the page equals the count rebuilt from the headless log in 100% of ticks). That is the drift check between the two copies of the staging, and evidence that the clips are the scenarios the count half plays.

**Wording.** Only when a run is true to it: "An automated flash check based on WCAG 2.3.1 (general flash, red flash and area), run on recorded gameplay, found no failure." This run does not meet it, because nine clips are over our gate of 2.5 and five of them over the standard. The tools print that sentence only when every clip they were given passes the gate. The words "safe", "seizure-safe", "tested for photosensitivity", "WCAG compliant" and "certified" are not used about this check anywhere.

### Our gate, the required set, the CI plan and re-running a clip (Legal's RL-119)

**The gate is tighter than the standard.** The standard fails a second with more than 3 flashes. Our gate is **2.5 or below in the worst second of every required clip, in both modes**, because this check is a proxy with unmeasured error (everything under "What it cannot see"). It is our gate, distinct from the standard's 3, and the tools say which one a clip misses: `run-pixels.mjs` and `analyse-frames.js` print "OVER OUR GATE (2.5), within the standard (3)" for a clip above 2.5 and up to 3, and "FAIL: over the standard (3)" above 3; both exit 1. (`wcag.js`: `pass` is the gate, `passStandard` the standard's 3; `--gate N` changes it.) The register's own cap (3 in 60 ticks, 1 under reduced flashing) is unchanged: it is a different count.

**The combined rule (Legal, RL-119 and RL-120).** Every clip is analysed three ways and gets one verdict:

| Run | What it is | Why it is there |
| :-- | :-- | :-- |
| **Primary** | the reading above: a change needs a rise or fall of 0.10 within one second (memory 60 frames), the area threshold as written | the gate: 2.5 or below |
| **Area 15% lower** | the primary reading with the area threshold times 0.85 (163 of 192 px in the self-test frame; 18,550 of 21,824 at 1024 x 768) | the threshold's edge: how much of the count is a change just under it |
| **Stricter memory** | the primary reading with a memory of **two seconds (120 frames)**: a swing of 0.10 within two seconds is a change, so a swell of up to two seconds followed by a fall is a pair | our own sensitivity check (Legal, RL-327): a slow swell and fall that one second would miss |

- **FAIL** when the worst second is over **3** on the primary reading, on the area-15%-lower run, or on the stricter-memory run (general or red in each). Not a pass with a note.
- **OVER GATE** when the primary reading is over **2.5** and no run is over 3.
- **PASS** otherwise: 2.5 or below on the primary reading and no sensitivity run over 3.

Formulas, in words: for each pixel and frame *t*, with L the relative luminance, `lo(t, M)` the lowest and `hi(t, M)` the highest L over frames *t-M+1* to *t*: up(t) = L(t) - lo(t, M) >= 0.10 and lo(t, M) < 0.80; down(t) = hi(t, M) - L(t) >= 0.10 and L(t) < 0.80; a change *begins* on the frame up or down turns on. The area test, the pooling and the count are the same in every run; only M (60 or 120) and the area multiplier (1 or 0.85) differ. Red uses the same M with the last non-red frame (or last saturated-red frame) of the last M frames as the other state. **Why a fixed two-second memory and not the unlimited reversal-to-reversal rule:** that rule's reference at any moment is the pixel's last direction reversal, which depends on how far back the clip begins (the defect Rendering found); with a bounded memory the changes on a frame depend only on the M+1 frames up to it, so the result is start-independent with a stated warm-up (60 frames for the primary reading, 120 for the stricter). The unbounded rule is the limit of M growing, and no clip is long enough to be its warm-up. A clip must be longer than the warm-up to be analysed (more than 61 frames; more than 121 for the stricter run, which is skipped and reported as skipped on a shorter clip).

**Margin.** The report carries, for the worst second, how many of its counted changes are within 15% above the area threshold ("margin", shown as marginal/total): the part of the count that is the threshold's edge and not a large flash.

**Against the gate, the 16 clips of the last run are:** seven pass (signature 2.5 / 2.5, transform 2 / 2, mash reduced 2, ai seed 4 reduced 2, ai seed 7 reduced 1.5) and nine do not: five over the standard (collapse both modes and ai 12345 both modes at 4.5, ai 4 normal at 3.5) and four more at 3 (mash normal, clash both modes, ai 7 normal), which are over our gate and within the standard.

**The required set** (`tools/flash/sources.json`, read by `flash_worst.gd`, `check-log.js` and `run-pixels.mjs`):

- the five fixed cases (mash, clash, signature, transform, collapse), 1,500 to 1,800 ticks each, normal and reduced;
- **the AI-match set: every fighter pairing, full length (3,600 ticks), at a fixed list of seeds, normal and reduced.** One entry per unordered pair of distinct fighters of `data/fighters/roster.json`; today the launch pair, PROTAGONIST v RIVAL, at seeds **12345, 4, 7, 1, 3, 5, 38, 39**. 12345, 4 and 7 are hash_check's; 1, 3, 5, 38 and 39 were picked with `tools/flash/seed_scan.gd` (the sim alone, 40 seeds in a few minutes) so that between them both fighters fire their signature (PROTAGONIST in 1, 3, 5, 38, 39; RIVAL in 4, 7, 1, 5, 39), with a beam clash in most, a guard (5, 38), a deflect (39) and a city collapse (3, 5, 39), and so that the staged run raises no script error. **Seeds 17 and 19 were tried and dropped: under the `ai` staging (forms made ready at 300 and 1500, a tier raised at 900, hash_check's) they raise 670 and 794 `SCRIPT ERROR`s in `sim/world/collateral.gd:119` (`CEILING[int(S.world.maxTier) - 1]` with a `maxTier` of 5), as do 13, 15, 20, 24, 31 and 37 in the scan. Either the staging pushes a tier past 4, which the game should never reach, or the game can; Simulation should look.** `check-log.js` fails when a seed of the set is missing from the runs or a pairing's runs never show a needed fighter firing its signature (the `attack` events of kind sig, tallied `sig:<id>`); `selftest.js` (in CI) fails when the roster has a pair that `sources.json` lacks, so adding a fighter makes CI ask for its entry. **The list grows with the roster.** At twelve fighters that is 66 pairings, which at 3,600 ticks and 8 seeds would be unworkable (about 85 hours here); then each pairing gets 2 or 3 seeds chosen by `seed_scan.gd --slots=A,B` and a shorter clip, and the always-on subset below carries more of the load. That is a decision for when the roster grows.
- Two things the web hook does not offer yet and Rendering must add to `render/tools/flash_capture.gd` for the set to grow past the launch pair and for the CI subset: `start(scenario, { slots: [idA, idB] })` (a pairing; `setup.slots` of `SimCore.newMatch`) and `start(scenario, { skip: N })` (run N ticks with the staging and input but without drawing, so a clip can begin at tick N; `capture-web.mjs --slots A,B --skip N` already sends both).

**How long the whole set takes.** The set is 15,600 frames of fixed cases and 57,600 of AI matches: **73,200 frames**. Measured on a 16-thread PC with a GPU, three Chrome jobs at once: about 17 frames a second overall, capture and analysis together (35,000 frames took 35 minutes), so **about 70 minutes**. One clip alone: about 5 minutes for a 1,500-tick case and about 11 for an AI match. One Godot process (the export, 20 seconds) and a few Chrome processes; no Godot runs during the capture.

**Can the pixel half run on a GitHub runner? Not as a per-push check, and I have not run it on one.** What I measured here: with software rendering (SwiftShader, what a GPU-less runner has) the same clip runs at **0.66 frames a second** at 1024 x 768 and 0.8 at 480 x 360 (300 frames in 456 s and 200 in 253 s) against about 7 with the GPU path, so the cost is the CPU (the sim in wasm and the engine), not the pixels, and a smaller canvas does not help. A free runner for a public repository (this one is public: 4 vCPUs, no GPU, 6 hours a job, 20 jobs at once, no minutes limit) is slower than this PC, so assume 0.2 to 0.5 frames a second: a 1,500-tick clip takes 1.5 to 2 hours and a 3,600-tick match 2 to 5, close to the 6-hour limit. The full set would be about 40 to 100 runner-hours, 3 to 6 hours of wall time with 20 parallel jobs. That is possible and untested, and too slow and too fragile for every push. The proposal:

1. **Every push (always on):** the count job as today (about 3 minutes), the analysers' and the Chrome pipeline's self-tests, and the roster-coverage and drift checks (all in `flash`). It catches a flash source that stops asking the register and a broken analyser; it does not measure pixels.
2. **Every push, once `skip` exists: a window subset.** For each clip of the required set within 0.5 of the gate or over it, the 3-second window around its worst second (180 frames; `windows.json` written by the full run), as a matrix of jobs under software rendering: about 15 jobs, 10 to 25 minutes each (the 180 frames at 0.2 to 0.5 a second, the fast-forward and the export). It is a tripwire on the known worst moments, not a gate on the game: a change that moves the worst second elsewhere is not seen.
3. **The full set before any release: a workflow (`flash-full`) that runs on a tag, a weekly schedule and by hand, as a matrix of one job per clip (about 26 clips, one shared export as an artifact), and a pass of every clip against the gate.** Honest unknowns: the runner's speed (one dry run on a real runner measures it before anyone relies on it) and the 6-hour cap for the AI matches (if a match exceeds it, the clip is split into two windows with `skip`). Until the workflow exists the same set runs here in about 70 minutes (`run-pixels.mjs --jobs 3`).
4. **What stops a release without it.** Today `deploy` publishes the site on every push to `main`, so there is no release to stop. The mechanism I propose: the live game page deploys only behind the subset (`deploy.needs` gains it); a release is a tag `vN`, and the tag workflow's publish job `needs: flash-full`, so it cannot run unless every clip of the full set passed on that same commit; the release notes cite the run. Branch protection cannot gate a tag by itself, so the publish job's `needs` is the gate, and the people who tag follow the one rule: no tag without the green run. That is a decision for the EP and Orb; I build it when it is taken.

**Re-running one clip against your change (one command).**

```
node tools/flash/check-clip.mjs --clip collapse-normal,collapse-reduced [--head] [--site <built site>] [--out <folder>]
```

It exports the working tree as a web build (`--head`: a clean HEAD export; `--site`: reuse a build you have), runs the named clips, analyses them against the gate, and **keeps the frames of the worst second (30 ticks before to 90 after) and of every dip (15 before to 30 after)**, deleting the rest (`kept-ranges.json` lists the ticks; `frame-NNNNNN.png` is tick NNNNNN). Clip ids: `mash`, `clash`, `signature`, `transform`, `collapse`, `ai-<seed>` (`ai-<A>-<B>-<seed>` for another pairing), each with `-normal` or `-reduced`. **A clip is fixed when it prints no failure in both modes.** Cost on the PC above: the export and import about 40 seconds, then about 5 minutes for a 1,500-tick case and about 11 for an AI match (two clips at once cost about the same wall time as one). It needs the capture hook, whose staging must match `flash_worst.gd` (`run-pixels.mjs --flash <headless runs>` checks that; the single-clip command does not).

**Dips stay capped and are reported per clip.** Every whole-screen dip (a general down change over 40% of the frame) is printed per clip with its tick, area and mean luminance before and after, and the shortest gap between two; each also counts in the flash count, so the gate caps them: a dip is a down change and its return, one flash, so two dips in a second are 2 flashes and three are already over the gate.

### The staging exists twice; the decision

`tools/flash/flash_worst.gd` (here) and `render/tools/flash_capture.gd` (Rendering's, because `tools/` is not in an export) stage the same six cases. Options: mine calls Rendering's (it cannot: it needs the scene and is not in an export), a shared data file both read (the staging is rules and calls, not data; a file would carry only numbers), or a check that fails when they drift. **I chose the check, in two parts**, because it costs the two files' owners nothing and catches what matters:

- `tools/flash/selftest.js` (in CI) compares the scenario list and the human and AI slots of the two files, and `sources.json`'s ticks and seeds against `flash_worst.gd`'s.
- `run-pixels.mjs` compares, for every clip, the web build's register count at every tick with the headless run of the same scenario and seed; a difference in staging (a different tick for a blast, a different input) changes the count and the clip is reported DIFFERENT. Its limit: a staging difference that changes no flash is not seen.

### The collapse staging changed, in both copies

At the start of a match the nearest building is 18,000 units from the fighters, so the headless blasts were never on screen. `flash_worst.gd` now sets both fighters down beside the tallest tower on tick 0, then blasts as before. **Rendering's copy needs the same in `render/tools/flash_capture.gd`:**

```
func _to_the_city(S: SimState) -> void:
	var tall = null
	for b in S.buildings:
		if b.alive and (tall == null or b.h > tall.h):
			tall = b
	if tall == null:
		return
	for i in range(2):
		var f = S.fighters[i]
		f.x = SimWrap.wrap(tall.x - 900.0 + 60.0 * float(i))
		f.y = WorldTerrain.groundY(S, f.x) + 10.0
		f.vx = 0.0
		f.vy = 0.0
```

and at the top of `_stage_collapse`: `if t == 0: _to_the_city(S); return`. The clips above were captured with exactly this patch in a scratch export. Until Rendering lands it, `run-pixels.mjs` on a clean export shows the collapse clip in the desert and the register cross-check reports it DIFFERENT, which is the check working.

### The reading of the standard, as implemented (corrected after Legal's RL-116 addendum)

Each number is a parameter (`wcag.js` `DEFAULTS`; `analyse-frames.js --area-share --fps`).

- **Luminance: gamma-decoded.** Each of R, G, B (8-bit sRGB) is divided by 255 and linearised (`c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ^ 2.4`), then `L = 0.2126 R + 0.7152 G + 0.0722 B`, 0 to 1. It was gamma-decoded in the first version too; the header and this doc now say so.
- **General flash.** A pair of opposing changes in relative luminance of 0.10 or more (of a maximum of 1.0) where the darker state is below 0.80, per pixel. **A change has a memory of one second and no more** (corrected 2026-10-06 after Rendering found the first version's result depended on where a clip starts): a pixel's *up* change begins on the frame it first stands 0.10 or more above its lowest value of the last 60 frames (and that lowest value is below 0.80), its *down* change on the frame it first stands 0.10 or more below its highest value of those frames (and is itself below 0.80). Nothing older is remembered, so the changes counted on a frame depend only on the 61 frames up to it, the **first 60 frames of any clip count no change (the warm-up)**, a rise or fall of 0.10 that takes place within a second is a change (a fade of any size that does so is one change) and a drift slower than 0.10 a second is not. The first version kept each pixel's "last extreme" for ever, so a pixel's reference depended on every earlier excursion: a slow fade counted as a change at an arbitrary tick, and the same frames read 4.5 flashes analysed from tick 2385 and 2.5 analysed from tick 2690 (seed 12345, ticks 3285 to 3345). This reading matches the standard's wording better, since the standard counts changes and flashes inside a one-second window and gives a change no longer memory; **Legal accepted this as the primary reading (RL-120)**; the stricter cross-check below is the other half of the rule. The warm-up is acceptable (the changes of the first second of a clip, which in play is a menu or an intro, are not counted).
- **Area: a sliding window.** The window is 341 x 256 px at 1024 x 768, which is a third of the frame in each direction (scaled to the frame's size), and the threshold is **25% of the window's pixels: 21,824 px at 1024 x 768** (87,296 x 0.25). The window is slid to every position over the mask of pixels that turned a change on, using an integral image (one pass to build the cumulative sums, one to read every window in constant time); a change counts when some window holds at least the threshold. The changed pixels are not summed over the whole frame. Pixels that turn the same way on consecutive frames are pooled before the window is tried, so a fade over several frames is one change; a run ends when the other direction dominates a frame, so a fast alternation is many changes.
- **Margin.** Every analysis also reports the worst second with the area threshold 15% lower and 15% higher (`general.flashesIfThresholdLower`, `flashesIfThresholdHigher`) and how many of the changes in the worst second are within 15% above the threshold (`general.marginal`, with each change's largest window as a share of the threshold in `general.worstSecond`). A change that is marginal is the threshold's edge, not a large flash; the gate of 2.5 is meant to cover that margin.
- **Count.** Opposing changes in any window of one second (60 frames), divided by 2. More than 3 fails the standard (six changes, 3 flashes, are within it; seven, 3.5, fail it). **Our gate is 2.5** (Legal, RL-119): the worst second of every required clip must be 2.5 or below, because the check is a proxy with unmeasured error.
- **Red flash: the defined test.** A pair of opposing transitions where one state has R/(R+G+B) of 0.8 or more and the two states differ by more than 0.2 in CIE 1976 u'v' chromaticity, per pixel (u' = 4X / (X + 15Y + 3Z), v' = 9Y / (X + 15Y + 3Z), X Y Z from the linearised sRGB values with the Rec. 709 matrix; a pixel with no light is given the D65 white point). "Saturated red" is taken on the stored or on the linearised values, whichever is red (the more conservative of two readings of the text; `redSpace` = `stored` or `linear` narrows it). A transition into or out of red is counted like a general change: same window, same pooling, same count (more than 3 a second fails). There is no luminance floor, so a near-black dark red against black would count if it covered a window; no clip shows one. The first version's formula, (R-G-B) x 320 with a threshold of 20, is not used.
- **Dips.** A general down change over 40% of the whole frame is listed with its tick, its area and the mean luminance before and lowest within 8 frames; each also counts in the flash count.
- **Frames.** One PNG per sim tick, 60 a second, at 1024 x 768, device scale 1, analysed at full size (`--scale 1`; `analyse-frames.js` by itself shrinks to 640 wide or under and scales the window with it).

### What it cannot see, against a recognised analyser (Harding FPA, PEAT) and against play

1. **It is not a recognised analyser** and has not been validated against one; it is my reading of the text as Legal states it. A recognised analyser must be run over recordings of the real build before anyone says the game has been analysed. That is Orb's decision (cost); the free option is dated.
2. **Its frames are not play**: a tick is a frame, where real play draws between ticks at the display's rate; the crowd's cycles use the shader's clock; the scenes are staged (ki, forms, blasts, a teleport to the city), so they are worst cases and not matches the determinism tools know; the camera and HUD are the game's own. One machine's rendering (headless Chrome's GPU path), one canvas size.
3. **No pattern analysis** (the standard also bars regular stripes and spirals), and **no viewing-distance field**: the window is the standard's estimate of a 10-degree field at 1024 x 768 at a typical distance, scaled to the frame, not the player's actual field.
4. **Luminance is computed from the PNG's sRGB values**, not measured from a screen; brightness, gamma and a player's display change what they see.
5. **Only the six cases at the seeds played.** A fight we did not play can flash, and nine of the sixteen clips are at or over the limit already.
6. **The one-second memory, the pooling and the run rule are my reading** of how a fade and an alternation are counted; a recognised analyser may count the same frames differently in either direction.
7. **The window is aligned to the pixel grid and tested on the changed-pixel mask only**; it does not model the standard's note on combined areas of flashes that are not adjacent.

### The smooth-motion set-aside (Legal's RL-327): an option that counts for no gate

`node tools/flash/analyse-frames.js <clip> --set-aside` prints, under each reading, a second one in which a change is set aside where smooth one-direction movement of the picture explains it, with the share set aside and why the rest counted. The conditions are Legal's (docs/legal/flash-reading-rulings.md section 2); how they are built, and where the build falls short, is at the top of `tools/flash/motion-setaside.js`. **The gate, the nightly, the release record and the exit code use the reading without it**, until Legal rules again. Its cases: `node tools/flash/motion-setaside-selftest.js` (about 20 minutes; not in CI).

## Needs (outside my paths)

1. **Rendering, VFX, Camera, Combat (via the EP)**: five clips fail and four sit at the limit. The causes in this run are the camera's flight past facades (collapse), the beam and explosion with the inset cut-in panel and the grey band (ai 12345 and 4), and the camera pans (mash, clash, ai 7). Which of those the register or a rate cap should own is for them; the case list above is the brief. Reduced flashing does not calm any of them.
2. **Rendering**: `start(scenario, { slots: [idA, idB] })` and `start(scenario, { skip: N })` in the capture hook (see "Our gate, the required set"), and the collapse staging lines in "The collapse staging changed" in `render/tools/flash_capture.gd`, so the web clip and the headless run agree (`run-pixels.mjs` says DIFFERENT until they do).
3. **Legal**: confirm that the reading above matches RL-116 (the area window and the 25%, the u'v' red test with the stored-or-linear share).
4. **Simulation**: `sim/world/collateral.gd:119` raises hundreds of script errors for seeds 13, 15, 17, 19, 20, 24, 31 and 37 under the `ai` staging (a `maxTier` of 5 indexes `CEILING`): whether the game can reach tier 5 or only the staging can.
5. **EP**: the CI plan above (always-on count job, a window subset once `skip` exists, the full set as a tag-triggered matrix before any release, and the publish job gated on it) and the `flash` job joining `deploy.needs` once green on a real runner twice (a one-line commit from me on your word; the job's count half and the Chrome self-test follow the corrected analyser, and the pixel half is manual); CI building the clips would need `site`'s export and about 35 minutes, so a manual run before a release is the use; a recognised analyser before a store release (Orb).
6. **VFX**: `drop_ticks` is a schema key (`flicker.drop_ticks`, integer 1 to 20, optional): read it in place of `VfxReact.DROP_TICKS` when ready.

## Margins and sources (2026-10-12)

`node tools/flash/margins.mjs <clips folder> [--clips a,b] [--json out.json] [--md out.md]` reads a run-pixels.mjs clips folder (analysis.json, and the frames `--keep-ranges` keeps) and prints, per clip, the three readings of the combined rule and every counted change in the worst second as a share of the area threshold (21,824 px at 1024 by 768): 100% is the least that counts, so a pass whose changes sit at 101 to 115% has no room, and one at 250% is a real flash. The last column reads each change's source from the two frames around it: `HUD` (most changed pixels inside the HUD's panels), `camera` (a whole-picture shift explains it, or the picture changed as much brighter as darker: a pan, a zoom, a jump or a cut) and `world` (one direction only: a beam's white, a stage change, a flash, terrain shading). It is a heuristic over a single frame pair; read the frames of any clip that matters. `--budget` on run-pixels.mjs, check-clip.mjs, capture-web.mjs and flash_worst.gd switches Camera's travel budget on (the page's `budget=1` for the web hook), so a set can be run with it off and on over the same sim.

## An animated GIF (tools/flash/gif.mjs, analyse-gif.mjs)

`node tools/flash/analyse-gif.mjs <file.gif> [--json out.json]` runs the same combined rule on a GIF: it is decoded with no dependency (global and local palettes, interlacing, transparency, the three disposal methods), each frame is held for its delay on a 60-tick timeline the way a browser shows it (a delay under 20 ms is shown as 100 ms), the start is appended again so the loop's seam is analysed, and the clip is measured as the whole frame (on a phone it fills the screen, which is stricter than a column on a desktop page). Exit 0 on PASS, 1 on OVER GATE or FAIL, 2 on a file that cannot be analysed (not a GIF, or one frame: nothing moves). Four self-test checks build GIFs and run the real command. The sentence it prints is a variant of Legal's ("run on this clip as a loop filling the screen", then "This is not a clearance"): Legal has not approved it, so it is for the team, not for public copy, until they do. It covers the GIF as a clip on its own.

## The Pile-On clips, and whose a failed clip is (2026-12-12)

Ten clips in `sources.json` `pileonClips`, each read in both modes (Reduce flashing on and off: twenty ids, `-reduced` and `-normal`; 2026-12-17), 1,500 ticks, at both standard sizes: the first planet's town at night and at noon with one player and with two, the same town with another fight, pale towers, open sky as the control, one player's fast flight, picked because it fails (GB-025), and two players who part (`pileon2apart`, `pileon2scatter`; 2026-12-13). Those last two are the only clips the split screen opens in. They need an export made in Orb's full state:

1. `node tools/orb-state.mjs <scratch tree>`, then the Web export of that tree. The capture hook refuses a build in any other state.
2. `node tools/flash/run-pixels.mjs --dir <site> --path "/index.html?flashcap=1" --out <clips> --only pileon1,pileon2,pileon2apart,pileon2scatter --jobs 1`
3. `node tools/flash/held-camera.mjs --dir <site> --path "/index.html?flashcap=1" --clips <clips> --out <new folder>`

Step 3 takes each failed clip again as the same fight with the camera held, and names an owner: Camera when that reads 2.5 or less, the effect's owner first when it is still over, both when it fell by more than 1 and is still over. A clip that failed on a sensitivity run alone (its primary reading at 2.5 or under) is given to nobody: its line says **fails on sensitivity only: look by hand**. **The clip stays FAIL whatever it says**, and the command exits 1. The camera is held, not the world: in a one-on-one the ground turns under it as the fighters fly apart. When a held reading stays over, the line says how far (**the world turned N degrees under the held camera: this may be the turn, not an effect**); that changes neither the route nor the verdict. It lists the ticks where the held picture had lost a player, and takes the scenery alone for the first clip of each kind, giving what it reads in the seconds the clip failed in and, apart from that, what it reads outside them (not this failure). It takes a whole clip only (one read with `--skip`, `--variant` or `--ticks` is not routed), and `run-pixels.mjs` takes only these page words, in `--path` or in a clip's words: `flashcap`, `sky`, `planet`, `touch`, `meteor`, `tiles` (`READING_WORDS`, `tools/flash/clips.mjs`). Any other stops the run by name, before a capture, so a picture with something taken out, held still or staged differently can never be recorded as a clip's pass. A clip that needs a new word adds it to the list in the same change. `capture-web.mjs` takes any word: the retake, the clip kit and experiments call it.

### Both modes, and the known failures (2026-12-17)

Until 2026-12-17 the Pile-On clips were read with Reduce flashing on only ("the mode every player gets"), so a failure that shows only with it off was never seen: Rendering found `pileon-scatter-night-2p` FAILS in the normal mode on HEAD 3a3f3094c while the reduced mode read 1.5. `clips.mjs` now makes two jobs from each clip, like the duel clips. `--only pileon1,pileon2,pileon2apart,pileon2scatter` takes both. The release pass and the gate need every one, in both modes, when the build carries Pile-On; the full tester-safety read (`safety-read.mjs`) still reads the reduced mode only, on purpose.

**What a clip is expected to read** is in `sources.json`: `expect` ("pass" or "fail") for each mode (the clip's own fields are the reduced mode's, its `normal` object the normal mode's), and for one marked fail its `owner` and `read`, the primary count when it was marked. `node tools/flash/known-fails.mjs <folder of summary.json files> [--partial]` judges a read against that, the GB-025 way:

| expected | read | the run says |
|---|---|---|
| pass | pass | ok |
| fail | fail | KNOWN, with its owner (a rise of more than 0.5 over `read` is WORSE and exits 1) |
| pass | fail | NEW FAIL, exits 1 |
| fail | pass | good news: take the mark off (a note) |
| (not in the folder) | | NOT READ, exits 2 unless `--partial` |

A clip over the line is FAIL whatever the list says: the mark names whose it is and catches a new one, it never turns a FAIL into a PASS. `known-fails.mjs --check` (the data job in CI, with `known-fails-selftest.mjs`) says the list is whole: every clip marked in both modes, each failing one with an owner and a `read`, no passing one with either.

**Why CI does not read the pixels.** A pixel read needs headless Chrome and a Web export in Orb's full state: about 9 to 13 minutes a clip on this PC with hardware rendering (measured 2026-12-17 on c66d2c3ab: 607 to 775 s at both sizes), and hours with software rendering on a runner. So the clips are read by the gate (`run-pixels.mjs`, `release-pass.mjs`) and, if the EP chooses, the nightly; CI holds the list and its self-test.

## The Pile-On clips and a record (2026-12-12)

The rule (`tools/flash/pileon-build.mjs`), two questions in this order, both answered from the build's **own packed data**, never from a list of switches:

1. **Does the build carry Pile-On?** Only whether it can be reached: `data/fight/horde.json` `enabled`. A build from before Pile-On (the game's code, none of Pile-On's, no switch file) cannot reach it.
2. **If it does:** the Pile-On clips are required, read on that build. If a switch they need is off (the five of `PILEON_STATE` in the capture hook), the build is **refused**.

| The build | run-pixels | A record |
| :--- | :--- | :--- |
| Without Pile-On | lists each clip `not read: needs Orb's full state`; counts it in nothing | holds without them, and lists them in `notRead` |
| With Pile-On, all five on | reads them | needs every one, read on the same game data as the build |
| With Pile-On, one of the five off | fails each by name | refused |
| Its switch cannot be read | the hook decides | refused |

- **Name the build.** `release-pass.mjs --record` and `--verify` take `--build <web export folder, index.pck or program>`, and the record says what it `covers`. With no `--build` the commit's own data is judged, and a commit that carries Pile-On is refused until the build is named. `build-site.mjs` passes the site it is about to publish, and `interim-run.sh` passes its export.
- **"On that build"** is a fingerprint of the game data inside the pack (every `.json` under `data/`, `ui/data/` and `audio/data/`), which run-pixels writes on each row. Two exports of one commit are not the same bytes; their data is. The three switches that only say who a build is for (`lock_reduce_flashing`, `capture_hook`, `testers_package`) are left out.
- **Scratch words.** `run-pixels.mjs --scratch-word size` takes a trial word off the list for one run, for a measurement on a scratch build. Every row is marked and `release-pass.mjs` refuses to record the run.
- **One limit.** An owner-approved interim (`tools/site.json` `interim.owner`) prints a record's problems and builds the site anyway (Orb, 2026-10-18); this rule is one of those problems there.

## Which match a clip is (2026-10-27)

A capture with no `--seed` plays the hook's own default seed (`SEED` in `render/tools/flash_capture.gd`, 12345) on the default pair, which is no seed of the flash set (`sources.json`: 4, 39, 104, ...), so two clips of "the same scene" could be two different matches and nothing said so (a divergence check compared two). Now:
- **Recorded.** `capture-web.mjs` writes the match whole into `clip.json`: `scenario`, `seed` (as asked, null when none), `seedPlayed` (the seed that ran: the default when none was asked), `slots`, `pairing` (`default` or the two ids) and `variant`. Its start line prints it: `seed 12345 (the hook's default), pairing default, variant 0`. The shared code is `tools/flash/clip-id.mjs`; `DEFAULT_SEED` is held equal to the hook's constant by the self-test.
- **Compared.** `side-by-side.mjs` reads both sides' `clip.json`, prints each side's match, and **refuses** (exit 1, nothing written) when the scenario, the seed played, the pairing or the variant differ; `--allow-different` shows them with a warning when the difference is the point. A side with no record (an older clip, a folder of frames from elsewhere) is shown with a warning, because there is nothing to compare; an older `clip.json` with only `seed` is compared on the seed. The output folder gets `<name>-clips.json` with both matches and whether they are the same.
- **Not changed:** the release pass's rows (`release-pass.mjs`): a clip's two modes come from one run job with one seed and one pairing by construction, so the record's format and hashes are as they were.
- **Self-test:** `node tools/flash/clip-id-selftest.mjs [--require-browser]` (26 checks, the capture half through headless Chrome on the mock page; CI's flash job runs it with `--require-browser`).

## The export presets (Legal's RL-197, 2026-10-27)

The content hash of a recorded pass and the answer of `tools/flash/which-set.mjs` used to count the whole of `export_presets.cfg`, so adding the Linux preset (for the Steam Deck build, docs/tools/steam-deck.md) would have asked for a full flash set although the web page shows nothing different. They now read only what the web build depends on (`tools/flash/web-preset.mjs`):
- **What counts:** the Web preset's own block (its `[preset.N]` section and its `[preset.N.options]`, header lines included) and every line outside any preset. A change to either is a full set, as before. The Web preset's index is part of its block: moving it to another index is a change.
- **What does not:** another preset's block, the Windows build's or the Linux build's. The content hash records the Web view's hash in place of the file's blob id (`export_presets.cfg web-preset-<sha-256>`), and `which-set.mjs <base>..<head>` reads the file at both ends and says NONE for that file when only another preset changed (`--files` cannot read two versions and stays FULL for it).
- **Self-test** (`tools/flash/release-pass-selftest.mjs`, 19 new checks): adding the Linux preset and changing it, or the Windows preset, leaves the Web view, the content hash and the command's answer alone; a change to the Web preset's keys or options, moving its index, a line before the first preset, another section outside the presets, or having no Web preset at all, each changes them; line endings do not; the command says NONE for a Linux-only range and FULL for a Web range, and FULL for a range that holds both.
- **A shipped Linux or Windows build still gets its own flash reading when it ships.** This narrowing says only that the web pass does not go stale because those presets changed; it is not a reading of a desktop build. A desktop build (Steam Deck, Windows) is a different renderer and window and has its own capture and its own pass before it is offered.
- Records made before this change hold the old hash and are stale either way (the content hash differs by construction); the next recorded pass uses the new one.

## A named beam scene in one command (2026-12-25, Legal RL-529)

```
node tools/flash/struggle-read.mjs --work <folder outside the repo>
```

It exports HEAD, puts Orb's switches on, captures the scene off screen and counts it three ways (main analyser, place count, one count) against the published line (over 3 a second, or any red flash). Exit 0 under on every count, 1 over, 2 no reading. Scenes are also counted over stretches apart, taken from the run's own events, each with the ticks of the one count's worst second; the exit code is the whole window's. A struggle: firing (every second that begins before the two beams push and can hold the second release), push (the seconds wholly inside the struggle) and end. Lone beams: each from its release to a second after its hit. Each stretch is given two seconds of its own first picture, standing still, because the analysers count nothing until they have that much behind them.

| --scene | what plays | counted ticks |
|---|---|---|
| struggle (default) | one on one against the computer, which fires back: two beams push against each other | 600 to 1020 |
| struggle2 | the same with two players | 0 to 540 |
| single | one on one against the computer, cut off before it fires back: lone beams that hit | 0 to 460 |
| pilebeam | a signature beam as a match naming no mode plays it (on Orb's switches, the Pile-On) | 0 to 180 |

- **To read a change before it lands:** add `--patch <file.patch>`.
- **To find what carries a count:** add `--hide beam`, `effects`, `particles` or `heads` (or several, with commas). The sim runs as ever; only the picture changes.
- **To compare by eye:** add `--keep-pictures`; the pictures are in the work folder, one a tick. Delete them when done (RL-469 (c)).
- A reading without its event (no beam struggle cue, or no signature) is no reading.
- The same scenes are in `flash_worst.gd` (`--only=struggle`, `struggle2`, `single`, `pilebeam`). They are not in `sources.json`, so the standing gate does not play them yet: the struggle is over the line today.
