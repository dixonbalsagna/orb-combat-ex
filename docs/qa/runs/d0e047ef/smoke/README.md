# Smoke of Orb's copy `d0e047ef` (Pile-On, LAN trial build)

QA, 2026-12-19, for the EP. Zip `orb-combat-ex-ORB-PRIVATE-windows-x86_64-d0e047ef-lan-horde.zip`, sha256 `52e178e7d9e806cdc5709f2199b5c7d1eba9806d15c7fd7c92612a2fbdf95912` (matches). Unzipped in scratch; nothing written in `homework/`. Commit `d0e047ef6`.

## Verdict: GOOD TO PLAY

- **Starts and plays.** 9 runs of the copy, all exit 0, no script or parse errors, only "leaked at exit". Switches read from the program's own pack: **42 rows, 45 keys, 0 wrong** (the four new ones: `streets_laid`, `ground_scars`, `place_mask`, `crater_cut_only`, all on).
- **Pile-On alone:** wave 6 at the 275 s cap, 247 felled, 1,376 of 1,600 left, 17.2 pack blows a minute.
- **Two players:** joins, all eight waves cleared ("You cleared all eight together."), 523 felled, Save and F9 write files, play again keeps both in.
- **Duel against the computer (Medium):** K.O. at T 301.
- **Also:** Quit mid-match, second start (Easy read back), the speed dial's three steps, the log copy (no account name or user path): all fine.

## Orb's LAN playtest, after this smoke

As the EP reported it on 2026-12-20; QA did not see or measure it. Orb and Orb 2 played this copy over the network:

- **Small planet:** a full match, no desync.
- **Big planet: fault.** It hung at "getting ready". Netcode is on it.

The verdict above is from before this. The smoke ran no LAN, so it could not have found the hang.

## The ground through a swing

Looked at in a **web build of the same commit** in Orb's state (not the desktop program itself), with the flash-capture hook's two-player Pile-On scene (planet 7, sky noon, Reduce flashing on, seed 1): stills every second for 50 s, then every third tick through the first swing (wave 1's break, ticks 1720 to 1900).

- **The ground turns smoothly.** The frame-to-frame change rises and falls evenly, with no jumps, holes, missing patches or grey-out in the samples (`first-swing.jpg (kept out of the repo: it shows fighters)`). No roads ran off over the hills.
- **Fault: felled enemies hang in the air.** The downed bodies stay at the same place on screen while the ground turns under them, and some float in front of houses and the cliff before the swing as well (`bodies-in-air.jpg (kept out of the repo)`, and the lower right of `first-swing.jpg (kept out of the repo: it shows fighters)`). This is Orb's item 15, traced in `082dfabdc` (the fallen picture keeps the ground height of the moment it fell) and not fixed in this copy. Orb will see it.
- **Minor:** a few houses sit half-buried in the slope (a roof showing out of the hillside).

## Not covered

- **Frame times: invalid tonight.** The PC was at 100% CPU with ten other Godot processes, so no timing figure is reported, the half-second spike included. Re-read it on a quiet machine.
- One scene, one seed, one planet; only the first swing was stepped finely (3 ticks apart, so a one-frame flicker could be missed). Beam scars (no beam was fired), a heavy blow's cracks up close, the duel's ground (headless only), Reduce flashing off, sound, a real pad, LAN (Orb's playtest is above).
