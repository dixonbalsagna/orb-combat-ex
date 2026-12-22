# Parked: the Pile-On end card's error every frame (GB-033)

UI & UX, 2026-12-21. Apply after the next-copy set. Also applies with `code-on-loading`.

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `end-card-anchors.patch` | UI | 2b1e8f1ee63f |

`_over_place` asked the host for a screen anchor for every body in the hub, the pack included. The host takes the number for one of its two panes, so each one past the second read past Camera's arrays. It now asks only for the two players, as `_globe_covered` already did.

**Was the card's map misplaced?** Not in a checked (debug) build, as far as the code reads: the bad read comes back at zero and `body_box` ignores a zero position. A released build drops that bounds check, so what it read there is unknown. Neither was measured in a released build.

**Same pattern elsewhere, not changed:** `_paint_crown` and `_paint_beat` loop over every body too (drawn only with `minimal_hud` off, which no copy has), and `_banner_covered` only with the `banner_cover_any` measuring switch.

**Gates:** one new `hud_check` row, which fails without the fix (asked bodies 0, 1, 2) and passes with it, in main's and Orb's state.
