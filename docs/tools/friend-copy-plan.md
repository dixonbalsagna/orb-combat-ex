# The friend's copy: Tools' plan (2026-12-20)

**Since this was written** (same day): the friend is most likely on a **Mac**, so the Mac package comes first and Windows is optional (`macos-package-plan.md`). Legal answered the switch-list question (**RL-427**: a fixed, named list is all right) and the desktop-program reading (**RL-427, RL-429**: drawn frames of the Mac program on a macOS runner; nothing on Orb's PC). The online privacy words are PW-7M / PW-7, PW-8 and PW-9 (RL-425, RL-426). Part 1 (the preset, list, music and words) is built as a park; the build stays refused until the online path is in. Where this page says otherwise below, this paragraph is right.

**The switch list, Orb's call (2026-12-20, through the EP): the friend's copy IS the full pre-alpha.** The list must carry **every row Orb's own copy has when it is read** (`see_through`, `crater_bands`, walls, the juggle set, collapse and whatever else has landed), plus Pile-On and the planet dials, **minus music and the developer keys**. The list is not fixed now. It is frozen **once, after the pre-alpha batch has landed and Orb's copy is built**: `tools/friend-switches.json` is rewritten from that copy's rows, and the flash reading is of that list. The list in section 2 below is the state on 19 December and will grow. A change after the freeze means reading again.

For the EP's brief on Legal's checklist (`docs/legal/friend-copy-checklist.md`, RL-424). A plan only: nothing is built. Made with AI assistance.

## 1. The preset

`desktop-local-build --audience friend`: a third audience beside `owner` and `testers`. Windows only, made on Orb's PC, refused in CI. It refuses, as a testers' build does, without Orb's recorded yes (`docs/ep/approvals/desktop-test-builds.txt`, not there yet), final tester words (`tools/site-tester.json` is still `draft`) and the report-channel line.

It starts from exactly main and changes only the scratch copy:

| What | Change | Checked how |
| :--- | :--- | :--- |
| As a testers' build | Reduce flashing locked, `testers_package` true, developer keys and capture hook off | read from the built program |
| Switches | the named list in a new `tools/friend-switches.json` (section 2), never "all rows": a row landed later does not slip in | each row read from the built program; the record lists them |
| Online | `net/` packed, without `net/tools/`, in this preset only; Netcode's online switch on; `lan_play` off (LAN is not proposed) | the pack's own file list |
| Add-on | `webrtc-native`'s library beside the program, by name and pinned checksum; its license texts in NOTICES.txt | the folder manifest (RL-320) allows exactly those files |
| Music | `audio/music/placeholder/*` and `audio/music/tracks/*` added to the export's exclude list | the pack lists no file under either; the record says so |
| Words | the testers' README, NOTICES and permission page, the flashing notice and the AI line (kept, with no music); the "collects no data" sentence replaced by Legal's online wording; the log-files paragraph; no ORB-PRIVATE line | `verify`, word for word |

**Order of the parks.** (a) Now: the preset, the list, the music exclusion, the words and the checks, with self-tests. (b) After Netcode's online path lands: `net/`, the add-on and the online words. Part (a) is useful alone, because the flash reading can start on its data.

## 2. The proposed switch list

Orb's state, less the music: **every trial row but `music` (50 of 51), plus Pile-On and the planet dials.** (The EP, 2026-12-21: the friend's copy carries Orb's state, the same switches as Orb's LAN copy 790c2477 without the LAN, because the friends' online playtest is meant to show exactly those features. Legal: the list changes, so the G-rows read against this build and the flash reading is taken on it.)

- **Sound and picture (Audio, VFX):** `brawl_hits`, `look_profiles`.
- **Camera:** `reduced_pan_cap`, `reduced_layout_calm`, `pile_on_calm`, `height_tilt`, `calm_sweep`, `layout_calm_normal`.
- **Rendering:** `swing_line`, `ground_depth`, `ground_cracks`, `streets_laid`, `ground_scars`, `place_mask`.
- **The fight (Encounter, Simulation, Game Design):** `landmark_swing`, `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `beam_segments`, `well`, `kept_target`, `roof_send`, `pack_landing`, `fall_flight`, `far_flat_out`, `entry_ease`, `rest_swing`, `rear_third`, `pile_on_tips`, `rest_lens`, `plain_fight`, `down_grace`.
- **UI, Controls, World:** `pile_on_teaching`, `planet_map`, `planet_map_over`, `fast_settle`, `crater_cut_only`, `aura_pick`.
- **Pile-On's set of 2026-12-20 and 21:** `pile_tough`, `pile_juggle`, `pile_knock`, `pile_charge`, `pile_beams`, `pile_energy`, `pile_host_waves`: the break, juggle, slam, the charge ladder, beams, energy and the host's waves.
- **Look rows Orb's copy has on (the flash reading must cover them):** `see_through`, `building_collapse`, `crater_bands`, `heap_records`.
- **As `--lan` sets them:** `data/fight/horde.json` `enabled` (Pile-On), `data/biomes/dials.json` `enabled`.
- **Left out:** `music` (no music ships), the developer keys, `lan_play`.

**A conflict to settle first.** Legal's terms say the friend's copy has "no developer keys or trial switches" (`online-play-terms.md`, section C, point 3; checklist row 4). The rows above are the trial switches. Either Legal agrees that a fixed, named list built into the copy and read by the flash check is not what that line bars, or the rows must first be turned on in main. I recommend the first: the second changes main for everyone.

## 3. The flash readings (rows 12 and 13): the long poles

**No passing reading of anything like this copy exists.** Three Pile-On clips are marked failing with Reduce flashing on (`pileon-flight-1p`, `pileon-apart-night-2p`, `pileon-scatter-night-2p`, Camera's). The last full read of the locked set, on 86d0af0cb (8 December), was 15 pass, 24 fail, 3 over the gate. It is old, and it is the last full one.

**Row 12, this copy in its locked mode.** Only the locked (reduced) mode applies.
1. **Read early.** A web build of the friend's state (main plus the list in section 2) with the capture hook, before the package exists. The set: 42 clips, the Pile-On clips, extra seeds and second captures: about 60 captures. At 13.5 minutes each on a quiet PC that is about 14 hours, 2 nights, and only when Orb is not playing.
2. **Fix loop.** Camera owns the three known fails; VFX and Rendering take new ones. Each fix is read on its own windows, then in full.
3. **The online screen, both sides.** A rollback can redraw a flash, so each side is read with the other's presses arriving late. Netcode's `online-capture` park gives it (one program, two games, no socket; 2026-12-20): the page words `net=host|join` and `ping=<profile>` (Rendering's grant on `flash_capture.gd`), on the `plain` scene only (the others write into the sim, and the far game would not have it).
   - **Four captures:** `plain` with `p80j` and `p200`, each on the host's screen and the joiner's. About an hour on a quiet PC.
   - **Tools' work, with the reading:** the capture tool passes the two words (`tools/flash/sources.json` and `READING_WORDS` in `tools/flash/clips.mjs`), and the capture build packs `net/` without `net/tools/`, as the friend's preset will.
   - **A clip with an `error` in its page's switches is no reading** (the match did not go onto the link).
4. **Pattern read** (RL-328): stills from the candidate to Legal.
5. **The final read** is on the candidate's commit. Any change after it to the listed data or to what is drawn means reading again.

**Auras (VFX's `docs/vfx/aura-flash-plan.md`).** The set's clips choose no aura, so they would not read one. After VFX's own screen of all the mixes, add only the **two worst** (and any that needed a fix) to this read, in the locked mode at both sizes. It needs the page words `aura0` and `aura1` (`pattern.colour`): in `render/tools/flash_capture.gd` (Rendering's, a grant) and on the reading's allowed words (`tools/flash/clips.mjs`, `READING_WORDS`). Both are cut when VFX's aura choice has landed.

**The aura card (Legal, through the EP, 2026-12-20).** If VFX's real aura preview moves on UI's aura card, the reading covers that menu screen too: add **the card open with the preview moving** to the candidate set, in the locked mode at both sizes, with the two worst mixes if the screen names any. The set's scenes are all matches, so it needs a scene that opens the card, in `render/tools/flash_capture.gd` (Rendering's, a grant) and `tools/flash/sources.json` (Tools'). If the preview stays still, nothing is added.

**Reading once.** With Orb's list frozen only after the pre-alpha batch (the top of this page), there is **no early full read**: the list will change. Before the freeze, only known fails are read, on their own windows (Camera's three Pile-On clips).

### One night queue for the quiet windows

VFX, Performance and Tools all need this PC quiet, so their runs go **one after another, never together**.

| Order | Who | What | Length on a quiet PC | Why here |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Performance | its benches (first the see-through frame time in a dense city, which Rendering could not measure at full load) | Performance's figure | a timing is void if anything else runs; short, so it goes first |
| 2 | VFX | the aura screen, 26 captures | about 1.5 hours | what it finds needs a fix before the candidate |
| 3 | Tools | the locked read of the friend's state, after the freeze; before it, only Camera's three windows | about 14 hours, so 2 nights; it stops between clips and goes on the next night | the longest, and it can be cut anywhere |

**Rules of the queue.**
- **A turn starts on the EP's word**, after the one before reports it is done. Directors don't see each other's runs.
- **Only while Orb isn't playing**, and only when the load is under 60% on three samples. A turn that finds the PC busy waits for the next night.
- **Below normal priority, one job at a time.** No other session starts a gate or a long run in the window.
- **It ends at a time the EP gives** (07:00 unless said). Each job stops itself then and leaves nothing running. "PAUSE NOW" stops all of them.
- **G21 is not in the queue:** it runs on a GitHub runner, not on this PC.

**Row 13, the desktop program itself (G21).** The package refuses the capture hook, so the worst-case scenes cannot be posed in it (`a2-plan.md`). Godot's movie writer does record in a release export (`desktop-capture.md`, Linux). Legal's answer (RL-427, RL-429): for a Mac copy the reading is of the **Mac program's drawn frames on a macOS runner** (same commit, preset and list, packed files matching, nothing uploaded or kept), so **nothing opens a window on Orb's PC**. The mac-check run 50606739350 (2026-12-20, on 03828966b) showed **a runner can draw it**: 180 frames, through ANGLE on Metal. Next: press past the warning by script (RL-302's conditions), play a fixed key pattern, run the analyser on the runner and print numbers only. If it cannot: back to Legal.

## 4. What else the build waits on (not Tools)

Netcode's online path (row 2) and add-on question (row 1); UI's online words on screen and an Online row the testers' menu shows (row 3; today `testers_package` hides the network row); Legal's online wording in the tester pages (row 7); Orb's read of the words, the report channel and the recorded yes (rows 17, 18, 20).
