# Probe round 4: read the stuck screen, and stop pressing early (Tools, 2026-12-21)

Windows run 50714848678 (commit bfa6a8af5, free; it ran 13 minutes and stopped itself as designed). **What the numbers said:**

| After | Picture (size, colours, mean brightness) |
| :--- | :--- |
| the setup screen with the warning | 327 colours, 23.4 |
| the second Up, then Enter ("I understand, start") | 265 colours, 23.6 (**almost the same as before Enter**) |
| Escape (frame 504) | **225 colours, 17.0**, then it never changed again |
| Escape once more (a minute later) | no change at all |
| Enter | 255 colours, 18.4, then no change |

The stuck picture is the **same** one as in the round before (the picture's id `78-D1-AA` came up in both runs): a fixed screen, not a hang. The renderer is the same ANGLE over Direct3D software, the frames kept coming at about 5 a second with the program's processor busy, and the picture did not change. The game's own code (`ui/hud/ui_hud.gd`) says Escape closes the How to play card (`howto_action("close")`) and, on the warning gate, is ignored; so the first Escape did **something**, and a second one did nothing.

**My reading, not proved:** I pressed Escape about 40 frames (8 seconds of the runner's clock, under a second of the game's own time) after "I understand, start". The game runs on its own frame count, 60 a second, which the runner draws at about 5 a second, so a card fading in over one game second takes twelve seconds of wall clock, and my wait for the screen to be still counted wall-clock seconds. The Escape may have landed in a transition.

**fix4** (patch `friend-read-windows-fix4.patch`, sha1 above; applies on today's tree; 0 CR bytes by node count):
1. **The wait for a still screen counts the game's own frames**, not the runner's seconds: 120 identical frames for the first screen, 90 after each step that opens a card, 60 between the setup screen's keys.
2. **The numbers step compares each step's picture with the last (stuck) one**: the share of a 16 by 9 grid's cells that differ by more than 15 per cent, and how many times as bright the stuck picture is where the earlier one has light. A dimmed copy of an earlier screen reads as "few cells differ, 0.7 times as bright" (a pause overlay); a different scene reads as many cells differing. Numbers only: 144 numbers are never turned into a picture.
3. Self-test 34 checks (2 new, one with a made-up dimmed picture); data job, workflow lint and the PowerShell parser ok.

Not run on a runner: the next dispatch (the Windows queue was 44 minutes once, near nothing the next). If the screen is still stuck, the comparison says what it is, and the next step is Legal's and Orb's question of whether a Windows reading may press the match's own keys further (the card's pages with Enter) rather than a guess of mine.
