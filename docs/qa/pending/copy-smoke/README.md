# Smoke of Orb's next copy, ready to run (QA, 22 December 2026)

```
bash docs/qa/pending/copy-smoke/run.sh <commit> <empty folder outside the repo> <the copy's Windows zip>
```

About 15 minutes, one Godot job at a time, verdicts in `<folder>/copysmoke-<commit>/verdict.txt`. With no zip it rehearses on a scratch tree of the commit.

| Verdict | Passes when |
| :--- | :--- |
| Crashes | Pile-On alone, Medium, Enemy attacks Slower, past 4:00 of the match's clock, with at least one body hitting a building. Counted **by kind** (glance, bounce, through, embed, stop). A run that ends before 4:00 is invalid |
| Health | A reading: health lost alone on Medium with Slower, beside the same with Normal |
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
