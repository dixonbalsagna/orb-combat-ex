# Open picture faults, with an owner and whether each blocks the candidate

Rendering, 2026-12-01, for the EP's candidate list (X-02; Production's next-jobs page, Rendering job 2). It covers every open fault in what a player sees that Rendering knows of:
- the alpha audit's three (closed);
- Rendering's findings since;
- QA's open rows that name the picture (`qa/known-bugs.md`).

Read on main 39ccf172, before window 4 lands. Window 4 changes three of these rows (box-turn, far-streets and their picture), and they will be read again on it.

**"Blocks the candidate"** is Rendering's recommendation, not a decision. Yes means: don't hand a commit to outside testers until the fix is in. The bar is whether a tester is misled about the fight (what they hit, where they stand) or a gate fails. Looking odd isn't enough. Rows marked "not re-read" are QA's report as filed; nobody has looked again at main.

## Open

| Fault | Seen | Cause | Owner | State on main | Blocks? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **After a swing, a building's drawn walls and the walls the sim uses part** (about 35 units on a house, 90 on a big block at the typical 27° turn) | Rendering's probe, `runs/2b52e5a4/swing-box-parting.txt` | The sim squares each box to the current line; the picture keeps it on the planet | Simulation and World (box-turn) | The fix is parked: Simulation's `docs/architecture/pending/box-turn/` and World's `box-turn-world`, in window 4 | **Yes.** A fighter is stopped by a wall he can't see, or flies through one he can. Cut the candidate after window 4. |
| **Dark crater bowls sliding through a narrow split pane** count in the browser safety reading (Linux run, stretch 5) | `runs/3c783a0f/stretch5-scenery.txt`, `stretch5-bowl.txt` | The bowl's dark interior under a panning pane. A tone lever bought half a step at a look cost and was dropped | Camera (the pane's motion), with Rendering | Open inside G4 | **Through G4 only.** G4 blocks on its own; this is one of its counted causes, not a separate block. |
| **Far towns' buildings drawn inside one another** at an angle to the line | `runs/2b52e5a4/far-town-overlap.txt` | Far towns were laid along their own street, but drawn square to the line | World | Fix parked: World's `far-streets` (far towns square to the line), window 4. Its floating cube was Rendering's and is fixed (70f38921) | No. It's distant scenery and misleads nothing. |
| **A row of humps in a crater** (PR-049) | Orb, 9 Nov; `picture-faults.md` | The sim cuts a crater without levelling it | World | Fix parked: World's `crater-flatten-on` turns the switch on in window 5, with Rendering's `cover-on-flatten` (below) | No. It looks odd but is harmless. |
| **The split divider reads as a stray black line over empty sky** (PR-039, part) | Orb, 8 Nov; `picture-faults.md` | As designed: two panes of the same dark sky | Camera and UI | Drawn the same today. A look question for Orb | No. |
| **Crater floors and burn cuts are broad flat dark brown** (PR-038, the rest) | QA's re-read on main 50cb39e2, 2 Dec (`docs/qa/runs/50cb39e2/crater-rows/record.md`) | As Art drew them (`docs/art/crater-look.md`); the black fill under it is gone | Rendering (QA's row), Art's look | Open: Orb to say whether it is what they saw | No. |
| **The near ground's band still crosses a crater at the cap's edge** | `fore-relief.md` | The cap's edge, softened by fore-relief (eeb227bd) but not gone | Rendering | Open | No. |
| **The darkest near step of ground is close to black,** so dark legs can look sunk | Art, 28 Nov (`fore-relief.md`) | The near ground's darkest step | Rendering, with Art | Open; a watch item, not seen in play since | No. |
| **A green tube behind a fighter after he hits the ground** (PR-001) | Orb, 1 Nov | Not known | Rendering, VFX | Not re-read | No, unless a re-read shows it often. |
| **A mountain's hollow inside shows under a house** (PR-002) | Orb, 1 Nov | Not known | World | Not re-read | No. |
| **Towers look like townhouses stretched tall** (PR-013, S4) | Orb's old PC, 1 Nov | Not known | Rendering, World | Not re-read; the city facades have changed since (city variety) | No. |
| **Ripples crawl across the screen** (PR-028, S4) | LAN, 7 Nov | Not known | Rendering, VFX | Not re-read | No. |
| **Background buildings blink out and back** (PR-031) | LAN, 8 Nov | A hypothesis, untested: the picture after a rollback's re-run | Netcode, Rendering | Not re-read | No. Read it again in the LAN test before the candidate. |
| **The trail's arc doesn't match the flight and is too long** (PR-037) | Orb, 8 Nov | The drawing (the sim's landing prediction ends within 630 units) | VFX, Rendering | Open | No. |
| **Levitating rocks drag with a fast fighter** (GB-007) | QA | Not reproduced | VFX, Rendering | Not reproduced | No. |
| **A launched fighter flies feet first, laid out flat** (GB-006) | Orb, 2 Oct | The launch pose | Animation | Open with Animation | No. |

## Closed since the audit

| Fault | Closed by |
| :--- | :--- |
| Fighters sinking into the ground (PR-048, PR-012, PR-027) | feet-ground 2a0cbd78 and marks-baked 6440e907; checked in the render gates |
| Crowns of far towers floating over the line (far-streets' cube) | whole-building-near, 70f38921 |
| A flat foreground, split craters and jagged triangles on the near ground (GB-012, GB-013, GB-014) | fore-relief, eeb227bd. The crater split is only softened; it stays open above |
| The black diagonal line identified (PR-039, part) | 0b5dd7a6 (the split divider) |
| **The "hump of ocean water"** (PR-039, part) identified, 2 Dec: GB-011's lake wall. In Orb's 8 Nov play, lake 0 (level 689) behind the line stands as a flat slab over dry ground and the far village (tick about 5,460; `runs/1931a0f8/ocean-hump.txt`) | World's lake fix 89106312 (GB-011): on main that lake holds 17 cells of the view, at most 52 deep. Closes with GB-011 when Orb confirms |
| **A crater's flat black fill** (PR-038 in part, PR-051) | Art's crater and scar look, on by default since 2026-11-13 (ae41bc06, A-RENDER-04). QA's re-read on main 50cb39e2, staged scenes, not Orb's match (`docs/qa/runs/50cb39e2/crater-rows/record.md`): PR-051 fixed, and PR-038's black fill gone. Orb to confirm in play. The rest of PR-038 is open above |

## Before the reading: what still changes the picture

Window 4 brings World's far-streets (far towns re-laid), and through box-turn possibly where walls meet a fighter. Window 5 brings the crater flatten. Each changes what a reading sees, so the candidate's flash readings should be taken after them, not before.

The crater flatten needs Rendering's `pending/cover-on-flatten/` with it or before. Without it, the tile ground never draws the levelled floor: cover floats, and a fighter standing in a levelled bowl is drawn up to about 300 units off the ground he stands on. That would be a **Yes, blocks** row. It isn't listed above because main has the switch off.
