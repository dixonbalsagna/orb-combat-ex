# A2 job 3: the launch hold's four computer-match clips (2026-12-09, on f0824e807)

**Verdict: no park.**
- The hold brings no clip under the line.
- Three of the four clips already pass on main.
- The fourth, ai-106, gets worse at one reading size.
- transform also got worse with the hold on b2f45a591 (`../../b2f45a59/job3-motion/`).

The hold is the SplitView `launch_hold` switch, set by the page word (`run-pixels.mjs --hold`), on the same export as the shipped read. There is no build change.

| Clip | On 86d0af0cb (from `docs/tools/runs/86d0af0c/readings.json`) | Shipped on f0824e807 | Hold on f0824e807 |
| :-- | :-- | :-- | :-- |
| ai-4 | FAIL 4.5 | PASS 1.5 | PASS 1.5 (31 changes in both) |
| ai-106 | FAIL 3 | FAIL 3.5 | FAIL 3.5. At 1024x768 the reading goes 3 → 3.5: a new stretch at 58.4–59.5 s |
| ai-RIVAL-REFERENCE-88 | FAIL 3 | PASS 1.5 | PASS 1.5 |
| ai-RIVAL-REFERENCE-100 | FAIL 2.5 | PASS 1.5 | PASS 1.5 |

## Window 10 moved the failing set

The launch stretches the plan named for these clips (ai-4 at 1757–1921, ai-RIVAL-88 at 2406–2492, ai-RIVAL-100 at 3361–3403) were read on 86d0af0cb. Window 10 changed the opening, so on f0824e807 each clip is a different fight. Three of them now pass shipped. ai-39 went the same way: FAIL 5.5 before, PASS 2 now.

The clip-by-clip table in `docs/camera/job3-plan.md` belongs to 86d0af0cb. Before any camera lever is judged against the old table again, the 42 locked clips need a fresh read on f0824e807.

Files: `pixels.txt` holds the run-pixels verdict lines. `stretches.txt` holds the over-line stretches from `tools/flash/events.mjs`, for every reading of ai-106 and ai-4.
