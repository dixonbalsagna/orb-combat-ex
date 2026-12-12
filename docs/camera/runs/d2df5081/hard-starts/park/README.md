# hard-starts: the check counts how the calm picture starts and stops (Camera, 2026-12-12)

Asked for by the EP: the calm camera jolted after the player's own lunges, and no check had ever counted it. Now one does, split by who caused it.

A check, and one read-only value in the rig; **the picture doesn't change**. All Camera's files, no grant. **Apply it after `windup-nod` and `focus-ease`.**

## The two rows (in `pile_calm_check`, on its four one-player runs; `--wind` runs them without the rest)

A *hard start* is a change of the picture's speed, in one tick, past the camera's own top limit (POC_ACC x POC_GIVE). A *violent* one gains or loses half a screen-width a second, or more. A *snap* holds the player inside the picture's edge.

| A minute | Main's data: today / at most | Orb's state: today / at most |
| :--- | ---: | ---: |
| **The player caused it** (a lunge, a blow or a flight in the last quarter second) | | |
| hard starts | 57.0 / 71.5 | 57.4 / 72.0 |
| violent ones | 19.9 / 25.0 | 23.3 / 29.5 |
| snaps | 0.4 / 1.2 | 2.3 / 3.1 |
| **The player did nothing** | | |
| hard starts | 2.6 / 3.4 | 1.1 / 1.9 |
| turns of the drift | 0 / 0.8 | 0 / 0.8 |

**A ratchet:** today's numbers with a little to spare (a quarter, or two events in the 2.7 minutes), because any change to the fight reshuffles the matches. Lower it when the camera gets better; never raise it to pass. If Orb picks the new lunge camera, its park lowers these.

The row picks its limits by whether the data has the kept target on, as that tells Orb's state from main's.

## Proof (results.txt)

| | Main's data | Orb's full state |
| :--- | :--- | :--- |
| the whole check | **45 passed** | **45 passed** |
| a camera that copies the player's speed at once (`POC_GV_K` 1) | the first row fails (62 violent a minute) | the first row fails (58) |
| the old camera, not the calm one | the second row fails (4.1 turns) | the second row fails (4.9) |

## Apply

    git -c core.autocrlf=false apply docs/camera/pending/hard-starts/hard-starts.patch
