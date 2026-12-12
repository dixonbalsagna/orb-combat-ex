# loose-checks: five checks that ran nowhere, now three in CI and two gone (Rendering, 2026-12-12)

**Ready to land.** The three worth keeping are repaired and pass on main's data and in Orb's full state. The other two are retired. Cut on main at `893c89b95`.

| Patch | sha1 | What | Whose |
| :--- | :--- | :--- | :--- |
| `loose-checks.patch` | `8d501d1da9bf` | `tile_check` and `outline_check` repaired, `cull_check` deleted, the docs that name them | Rendering |
| `bark-check-move.patch` | `037e717fac62` | `bark_check` repaired and moved to `ui/tools/` | **UI: needs a grant** |
| `city-check-retire.patch` | `3344fab19fdd` | `city_check` deleted (Tools' city rules are on main); one comment in `look.gd` | Rendering |
| `ci-tools-grant.patch` | `9f22ea52368e` | three CI steps, the table of checks, and its count of unreviewed checks from 5 to 0 | **Tools: needs a grant** |

Apply in that order, all four together: the last one's count is only right with the other three in.

## What each one says now

| Check | Reads | Main's data | Orb's full state | Time |
| :--- | :--- | :--- | :--- | ---: |
| `tile_check` | the stored ground against the match's own: at the start, on flat land, on the steepest place of the line, and round a fresh crater, trench and heap there | 15 of 15 | 15 of 15 | 23 s |
| `outline_check` | every fighter's mesh, one on one and in a Pile-On | 13 of 13 | 13 of 13 | 32 s |
| `bark_check` | the live lines, in two one-on-ones and a Pile-On | 22 of 22 | 22 of 22 | 46 to 57 s |

Each one plants its own faults on every run and fails if it misses one. I also broke the real code five ways, once each, and every break turned its check red:

| Broken on purpose | What went red |
| :--- | :--- |
| the fine ground near the start never made | `tile_check`, load |
| every height half a unit too high (before the lots are laid) | `tile_check`, four rows |
| one corner copy in 97 pushed its own way | `outline_check`, whole, in both modes |
| the gap between one fighter's lines ignored | `bark_check`, rules |
| the lines nudging a fighter by a thousandth of a unit | `bark_check`, untouched, all three matches |

## What the runs found

- **All three needed to name their mode.** With Orb's data, a match that names none is a Pile-On. The old `bark_check` passes on main's data and fails in Orb's state for that reason alone, so my guess that it was stale with age was wrong.
- **The old `tile_check` fails on main today, in both states.** It allowed 30 units between the load's wide nodes; round today's start they are up to 64 off, which is only how coarse they are on steep ground. The nodes themselves are right to 0.005 units, and that is what the new one reads.
- **The fight's start is steep,** rising 1.5 units for every one along. So the flat place is a separate row.
- **For Narrative and UI: in a Pile-On the live lines would say almost nothing.** In a minute of it the player speaks his opening line and then never again. None of the other 15 beats reads anything that happens there: every blow counts as light or medium, and a felled enemy is its own event, not a launch. The lines are off in every build, so nobody hears this today. They need beats of their own before they are switched on for that mode.
- **For UI:** the HUD has a place for two speakers and puts any other under the second. The pack's fighter has no lines, so it can't happen today, and `bark_check` goes red if that changes.

## What they don't cover

- `tile_check`: the bowl of a crater, which the ground's material draws over the tile (`feet_check` reads it), and planets of other sizes.
- `outline_check`: the outline shaders. A change to them needs the look gate. Its header says so.
- `bark_check`: the Pile-On arm says one line, so its spacing rules are judged by the one-on-ones.
- The three run in CI on main's data only. In Orb's state they were run here by hand.

## Why the two were retired

- **`cull_check`** tested how the old flat ground threw away the back faces of houses. Every match has been on the round ground since November, where `building.gdshader` doesn't take that path. It needed a window, and its own control patched shader text that has since been rewritten. The shader still carries that path, the check's switch (`ref_cull`) and two comments naming the check. Taking them out changes a shader every match draws, so it waits for a change that needs a look gate anyway.
- **`city_check`** tested a look that is off in every build, repeated the shader's sums instead of reading it, and 17 of its 32 comparisons couldn't fail. CI's data job now holds Art's file to the same limit, with the balcony and lobby tones and the 20 tints.

## Proof

All four patches in one clean copy of main: the three checks pass from their new places; Tools' table reads 0 unreviewed; the workflow check, the flash self-tests and the eighth clip's self-test (60 of 60) pass.
