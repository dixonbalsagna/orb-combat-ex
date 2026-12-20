# The friend's copy: Tools' plan (2026-12-20)

**Since this was written** (same day): the friend is most likely on a **Mac**, so the Mac package comes first and Windows is optional (`macos-package-plan.md`). Legal answered the switch-list question (**RL-427**: a fixed, named list is all right) and the desktop-program reading (**RL-427, RL-429**: drawn frames of the Mac program on a macOS runner; nothing on Orb's PC). The online privacy words are PW-7M / PW-7, PW-8 and PW-9 (RL-425, RL-426). Part 1 (the preset, list, music and words) is built as a park; the build stays refused until the online path is in. Where this page says otherwise below, this paragraph is right.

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

Orb's state, less the music: **38 of the 39 trial rows, plus Pile-On and the planet dials.**

- **Sound and picture (Audio, VFX):** `brawl_hits`, `look_profiles`.
- **Camera:** `reduced_pan_cap`, `reduced_layout_calm`, `pile_on_calm`, `height_tilt`, `calm_sweep`, `layout_calm_normal`.
- **Rendering:** `swing_line`, `ground_depth`, `ground_cracks`, `streets_laid`, `ground_scars`, `place_mask`.
- **The fight (Encounter, Simulation, Game Design):** `landmark_swing`, `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `beam_segments`, `well`, `kept_target`, `roof_send`, `pack_landing`, `fall_flight`, `far_flat_out`, `entry_ease`, `rest_swing`, `rear_third`, `pile_on_tips`, `rest_lens`, `plain_fight`, `down_grace`.
- **UI, Controls, World:** `pile_on_teaching`, `planet_map`, `planet_map_over`, `fast_settle`, `crater_cut_only`.
- **As `--lan` sets them:** `data/fight/horde.json` `enabled` (Pile-On), `data/biomes/dials.json` `enabled`.
- **Left out:** `music` (no music ships), the developer keys, `lan_play`.

**A conflict to settle first.** Legal's terms say the friend's copy has "no developer keys or trial switches" (`online-play-terms.md`, section C, point 3; checklist row 4). The rows above are the trial switches. Either Legal agrees that a fixed, named list built into the copy and read by the flash check is not what that line bars, or the rows must first be turned on in main. I recommend the first: the second changes main for everyone.

## 3. The flash readings (rows 12 and 13): the long poles

**No passing reading of anything like this copy exists.** Three Pile-On clips are marked failing with Reduce flashing on (`pileon-flight-1p`, `pileon-apart-night-2p`, `pileon-scatter-night-2p`, Camera's). The last full read of the locked set, on 86d0af0cb (8 December), was 15 pass, 24 fail, 3 over the gate. It is old, and it is the last full one.

**Row 12, this copy in its locked mode.** Only the locked (reduced) mode applies.
1. **Read early.** A web build of the friend's state (main plus the list in section 2) with the capture hook, before the package exists. The set: 42 clips, the Pile-On clips, extra seeds and second captures: about 60 captures. At 13.5 minutes each on a quiet PC that is about 14 hours, 2 nights, and only when Orb is not playing.
2. **Fix loop.** Camera owns the three known fails; VFX and Rendering take new ones. Each fix is read on its own windows, then in full.
3. **The online screen, both sides.** New work: the capture cannot drive a networked match today. It needs from Netcode a way to run two sides with a set delay and jitter inside one capture, because a rollback can redraw a flash. One pair of clips per delay, host's screen and joiner's.
4. **Pattern read** (RL-328): stills from the candidate to Legal.
5. **The final read** is on the candidate's commit. Any change after it to the listed data or to what is drawn means reading again.

**Row 13, the desktop program itself (G21).** The package refuses the capture hook, so the worst-case scenes cannot be posed in it (`a2-plan.md`). Godot's movie writer does record in a release export (`desktop-capture.md`, Linux). The plan is to run the packaged program with `--write-movie`, press past its warning by script, play a fixed key pattern and give the frames to the analyser, naming the file and its checksum. Two things are not mine to decide:
- **Legal:** RL-348 allows the scripted press only on a hidden screen a Linux job started.
- **Orb:** on their PC the program opens a real window. It needs their yes and a time they are away. Not tried on Windows yet.

## 4. What else the build waits on (not Tools)

Netcode's online path (row 2) and add-on question (row 1); UI's online words on screen and an Online row the testers' menu shows (row 3; today `testers_package` hides the network row); Legal's online wording in the tester pages (row 7); Orb's read of the words, the report channel and the recorded yes (rows 17, 18, 20).
