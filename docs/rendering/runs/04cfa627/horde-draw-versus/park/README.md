# horde-draw-versus: horde_draw_check's "switch off" rows name a Versus match (Rendering, 2026-12-15)

One patch, `horde-draw-versus.patch` (sha1 `47584b61b5f8`, `render/tools/horde_draw_check.gd` only), against main `04cfa6272`.

**What was wrong.** Section 6 checks that a match without the horde builds no fallen pictures and has no away body. It started that match with no setup, and in Orb's full state a match that names no mode is a Pile-On, so the two rows read a horde match: "off: a plain match builds no fallen pictures" and "off: a plain match has no away body" failed there (as pane_check's rows did, docs/rendering/pending/pane-check-drawn/). On main's data the match was a Versus and they passed.

**The change.** The match is the game's own setup for the seed with `"horde": false` named. Nothing else moves; the plain match's shaders, read in the same 240 ticks for the warm-up row, are a Versus match's as before.

| | Orb's full state | main's data |
| :--- | :--- | :--- |
| main as it is | **2 rows fail** (104,042 checks) | passes |
| with the patch | **104,124 checks, 0 failed** | 70,080 checks, 0 failed |

Read on main `d54e9dd86`, where the file is the same as on `04cfa6272`.
