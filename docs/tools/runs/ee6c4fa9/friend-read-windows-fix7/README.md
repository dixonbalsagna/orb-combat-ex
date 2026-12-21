# Probe round 7: the match goes quiet; fix7 reads why (Tools, 2026-12-21)

Windows run 50729942757 (commit c150a6cb4, `frames` 1800, 29 minutes, free): the keys, the card and the match all worked again (Left then Enter; Escape closed the How to play card; the match came up). **3,391 frames at 1152x648 were recorded and the analyser read them: PASS, primary 1.0** (gate 2.5), 5 changes counted, no red. The recording is **still void on motion**: 1.3 per cent of cells change between samples (2 wanted).

The timeline says why, and it is the same shape as the run before: **a burst, then nothing.** From the scene's cut (frame 1560) the share of cells changed between samples 120 frames apart is 99, 1, 0, 12, 0, 12, 10, 3, **then 0 for every sample from frame 2520 to the end (870 frames, 14 seconds of game time)**, while the picture's colour count wobbles by a few per cent (an animated pixel or two) at a steady brightness of 119.9, with no card (a card reads 255 to 450 colours and a lower brightness). The game is drawing a **bright scene that is not changing**.

What I can and cannot say. The likeliest cause is mine: **my pattern only goes UP** (W with D in every round), so the fighter may fly into empty sky, where a camera that follows it shows a picture of 16 by 9 cell means that barely changes; the frames are all different (1,913 of 1,913), only slightly. A second possibility is a window that lost focus (the keys then go nowhere) or a game state that waits. I cannot tell them apart from numbers alone.

**fix7** (patch `friend-read-windows-fix7.patch`, sha1 above; applies on today's tree; 0 CR bytes by node count):
1. **The pattern comes down as far as it went up** (W with D for 40 frames, then S for 40, A for 90) so the fighter stays near the ground and the rival.
2. **Each part of the pattern says where it is** (a step line with the frame), so the timeline can be read against the keys.
3. **Each minute's pulse says whose window is in front** (the process id and the title; "the game" or "NOT the game"). It is read-only: the script touches no window but the game's own (the self-test holds `GetForegroundWindow` to that one function and `SetForegroundWindow` to its one call on the game's own window).
4. The timeline samples every 60 frames, not 120.
Self-test 35 checks (the one on windows touched is updated), data job, PowerShell parser ok.

Not run on a runner: the next dispatch. If the scene is still quiet with a window in front that is the game and a fighter that stays low, the match itself is waiting for something, and the question goes to the people who know the game (UI and Encounter) through the EP: what holds the first match still?
