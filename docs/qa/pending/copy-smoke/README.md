# Smoke of Orb's next copy, ready to run (QA, 22 December 2026)

```
bash docs/qa/pending/copy-smoke/run.sh <commit> <empty folder outside the repo> <the copy's Windows zip>
```

About 20 minutes, one Godot job at a time, the two-player run first, verdicts in `<folder>/copysmoke-<commit>/verdict.txt`. With no zip it rehearses on a scratch tree of the commit.

| Verdict | Passes when |
| :--- | :--- |
| Two players | Run first, because that is how Orb will play it: a second player joins a Pile-On (Normal), past 4:00, at least one body hits a building. It reports how many of the hits were a **player's** body |
| Crashes | Pile-On alone, Medium, Enemy attacks Slower, past 4:00 of the match's clock, with at least one body hitting a building. Counted **by kind** (glance, bounce, through, embed, stop). A run that ends before 4:00 is invalid |
| Health | A reading: health lost alone on Medium with Slower, beside the same with Normal |
| One contact, one meeting | In each long run, no body meets the same face of a building on two ticks in a row (GB-034; Simulation has the fix for this copy) |
| Sending bodies into houses (`smash`) | The scripted player holds B until it flashes (short and full holds in turn), stick toward the nearest standing house a body height or more past the target. Printed: holds, releases, sends, planned smashes, arrivals. Pass: at least one planned smash arrives, from 10 releases or more |
| Building smash | At least one planned building smash reaches the building it was aimed at. None planned is "not seen": run again |
| GB-033 | The Pile-On end card stays up 600 frames with no script error. Always run on the tree: the released program swallows script errors |

## Rehearsal on `8f674071d` (a tree, not a built copy)

`rehearsal-8f674071d.txt`. `crash` and `endcard` were run; `crashn` and `two` were not (no time before the 02:05 stop).

| | Read |
| :--- | :--- |
| Building hits in 270 s | 12, all pack bodies: 8 glance, 3 bounce, 1 through. First at 75 s. No player hit a building |
| Building smashes | 3 planned, 1 arrived, 2 did not (a body caught again in the air counts as not arrived) |
| Health lost, Slower | 275 (61 a minute), no downs, wave 3 |
| GB-033 | No script errors |

**Netcode has proven rewinds for crash-through and glance only.** Bounces happen in ordinary play (3 of 12 here).

## Rehearsal on `5a6c4fc43`, two players (`crash2`)

`docs/qa/runs/5a6c4fc43/copy-smoke/`: the verdict file with every hit. No script errors.

| | Read |
| :--- | :--- |
| Building hits in 274 s | **44 events, 18 meetings**: glance, bounce, 3 punch, 2 through. All pack bodies. **No player hit a building** |
| Building smashes | None planned |
| Player one's health lost (Normal) | 250 (55 a minute), no downs, wave 3 |

**Read the meetings, not the events:** one body glanced off one building on 23 ticks in a row (GB-034 in `qa/known-bugs.md`). The runner now prints both.

## Rehearsal on `61b768667`: the one-contact row fails today, as it should

Two players, `docs/qa/runs/61b768667/copy-smoke/verdict.txt`: **101 building-hit events in 272 s, 14 meetings; 84 times a body met the same face on the next tick** (the longest run 35 ticks). So until GB-034 is fixed the event count says little: read the meetings. No player hit a building. GB-033 passed.

## The built copy of `03c08c13e`

Run: `docs/qa/runs/03c08c13e/copy-smoke/`. Added for it: the page rows (`page.mjs`), the held beam (`beam`), houses brought down (`mound`) and the map on Medium (`mapmed`). Two traps met: a press on the loading screen joins player two unless the probe has given player one the pad first, and a collapsed house's heap is a record at its planet point, so the strip's ground reads no mound.

## For Netcode's rerun

In a real session the rewinds have only met "through". Every building hit is printed to the verdict file as `Q hit seed=… tick=… kind=… who=… body=… building=…`, and each long run saves its match in its data folder. The pads are real input, so the seed alone does not remake a run: the saved match does.

- **First rehearsal** (`8f674071d`, one player, Slower): seed 11259781, 3 bounces in 270 s. **Their ticks were not recorded** and the match was not saved.
- **Second rehearsal** (`5a6c4fc43`, two players, Normal): **seed 112313.** Bounce ticks: 5235 (body 3, building 403), 9378 and 9381 (2, 405), 11234 and 11243 (4, 405), 12070 and 12111 (3, 405), 12714 and 12715 (2, 405), 14505 (10, 402). Through: 5320 (2, 403), 12731 (2, 405). The saved match is not in the repo (a saved match never is, by the content screen's rule): QA holds it and hands it over on request. Not replayed yet.
