# Smoke of Orb's copy `790c2477` (Pile-On, LAN trial build, 0.1.2)

QA, 2026-12-21, for the EP, run fast before Orb's 5 pm LAN test. Zip `orb-combat-ex-ORB-PRIVATE-windows-x86_64-790c2477-lan-horde.zip`, sha256 `fd65966e3be6efec6ed1bdcef0fdf03e73f097ff742e698b6265fb70c3ac5640` (matches). Unzipped in scratch (nothing in `homework/`, unzip deleted after). Commit `790c2477d`. Headless only, through `tools/godot-run.sh`, each run on its own data folder, at most three at once. No Host, no Join and no network run: the LAN card was only read.

## Verdict: GOOD TO PLAY on this machine

- **Starts and reaches the menu.** Boot in 15 to 19 s, the list of modes shows solo, versus, couch 2v2, Pile-On, practice, custom planet, LAN, campaign. All runs exit 0, no script or parse errors; only the usual "leaked at exit" lines.
- **Switches.** Read from the program's own pack: 54 rows, 57 keys, 0 wrong (the six Pile-On ones, `pile_tough`, `pile_juggle`, `pile_knock`, `pile_charge`, `pile_beams`, `pile_energy`, and `pile_host_waves` are on).
- **Big planet builds, no hang.** Planet size Big picked on Pile-On's setup page, Start: ready in 24 s (alone, a quiet PC), then 20 s of play, wave 1, then Quit. Of 691 frames, 524 ran while the match was being built. **One frame is long: 5.7 s on this run, 7.2 s on the one before, in the "ring" phase of the load (one more of 1 s in "match")**. After that the build runs a few steps a frame. So the planet no longer hangs, but a single 5 to 7 s frame is still there, early (headless, dummy renderer: read it as a pointer for Netcode, not as a frame time on Orb's PC).
- **Pile-On runs, six switches on.** Alone: wave 4 at the 275 s cap, 120 felled, 88 blows landed, 80 blocked (the front-block of the tough enemies shows), no errors. Two players: join at 1.8 s works, wave 6 at the 500 s cap, 317 felled, no errors. Fewer waves than the last copy's smoke (wave 6 alone, 247 felled), as expected with tough enemies on; the computer player never charges or fires a beam, so juggle, knock, charge, beams and energy were on but not seen working.
- **The LAN card (read, not used).** Beside Host and Join there is **"Your aura: Fighter's own"**; its card lists random, back, 4 patterns, 5 colours and 8 slots; Random changed the aura 3 times and it was saved (slots 8). Host opens the setup page with **Waves** (6, stepped to 7 by Right), Planet size, Start, Back; Back returns to the card. Start was not pressed (that would listen on the network).
- **Duel (versus the computer, Medium):** K.O., winner player 1, T 308. **Quit** from the pause list (quit question, yes): exits 0 by itself in every run. Second start reads Easy back; the speed dial, F9 log copy (no account name or user path in it) all fine.

## One fault for the EP (small, found by the probe)

**A press of B just after Start, while the planet is still building, opens the list of modes over the match.** Found because the probe's computer player pressed X and B in the first 18 frames after Start: the setup page was stale behind the loading screen, B went "back", the modes list opened and paused the match (`paused=true`, page `modes`) while the build finished behind it (the menu stayed up; Start again would make a new match). Before the stepped build a match counted as ready only when it was whole, so no press landed in that window. On a big planet the window is about 24 s, so a player who taps B (guard or back) after Start can meet it. Not a hang: the menu works. UI's call whether B should be ignored while a planet loads. (The probe now waits for the build queue before it counts a match as ready.)

## Not covered

Frame times of the play itself (headless, three runs at once; only the big-planet build was re-run alone), a real LAN (Orb's test), a picture, sound, a real pad.

Scripts in `scripts/` (the probe is the one from `a6e1b168` with a `big` and a `lan` case and the build-queue wait added), logs in `logs/` (paths and per-frame lines cut).
