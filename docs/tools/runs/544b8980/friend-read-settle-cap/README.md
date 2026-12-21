# friend-read-settle-cap (Tools, 2026-12-21)

Why: the 20,000-frame Windows reading (run 50897742289, main 78a50b228) FAILED ("the time limit was reached before the frames were recorded"). The program was fine. The driver was stuck.

What happened: the match started at frame 2,081 (second 456). The driver then waited for the screen to "settle" (one picture, byte for byte, for 60 polls in a row) before it checked that the match moved. A live match never holds one picture that long (a shimmer, a cloud), so the wait never ended. It ended only when the time limit came, at frame 19,563 (second 7,215), and the first line of the key pattern played in the last second. No key of the pattern was sent. F9 was never pressed, so no match file was saved and there is no span (no juggle, charge, beam, slam, building or crater reading). The analyser read the 19,564 frames of the match with nobody playing: general 1.5, red 0, area 1.5, memory 1.5, PASS. That reading is a still match, not a play-through, and it does not count for G4/G21.

Runs before this one reached the pattern because their match started behind a card that held the picture still. Orb's state (the new rows) starts the match live.

The park (3 files):
- `tools/first-run/runner-program-read.ps1`: `Settle` takes a cap in the game's own frames (default 0 = none, as before); the three waits after the keys that start the match are capped (900, 600, 600 frames). On the cap it says "not settled" and the driver goes on to its own `Moving` check, which is the real test.
- `tools/first-run/friend-program-read-selftest.mjs`: one new check (45 now) that those waits have a cap. It fails on the old script (shown) and passes on the new.
- `.github/workflows/friend-read-windows.yml`: the driver's time limit was `1500 + frames / 3.5` s, which is 7,214 s for 20,000 frames. The runner writes 2.71 frames a second, so the limit was a hair under what the run needs even with no wasted wait (about 7,100 s). Now `1500 + frames / 2.2`, 10,590 s for 20,000 (still under the 15,000 cap, the step's 300 minutes and the job's 355).

Checked: self-test 45 ok; PowerShell parse 0 errors; content screen 0 failing; patch applies on 544b89802 (git apply --check). Not run on a runner (no Godot, no dispatch).

Not in this park: the building-hit stretch (RL-471). The span did not run, so nothing is known yet. The headless probe (18,500 ticks) had no body into a building, so the stretch is likely needed; to be cut after the next span, or before if the EP wants one run less.

Suggested next run after landing: one short run (frames 3,000, about 25 minutes) to show the driver reaches the pattern in Orb's state and F9 writes the match file; then the one 20,000-frame run.
