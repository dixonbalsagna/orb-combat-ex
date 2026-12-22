# Parked: the planet map stays, and fighters pass in front of it

UI, 21 December 2026. Orb saw the small map disappear. It now stays on screen and is cut away where a player's fighter is, so they stand in front of it. Nothing is drawn over a fighter and nothing blinks. For the next copy.

`map-cut.patch` (sha1 64e4d196cc1b, 4 files, +62 -20, `ui/` and `docs/ui/planet-map.md`, no new words). Apply with `git -c core.autocrlf=false apply`.

## What it does

- The two players' fighters each cut an oval out of the globe's land, rim, lines and marks, as big as their body box, hard-edged, moving with them. The one-second hide and its hold are gone. Intros and letterboxes still hide the map.
- **A second fault it fixes:** the old rule trusted the fighter anchor's `visible`, which is **false in one view for player two** (their pane isn't drawn), and for player one past the unshown divider. The map was drawn **over** them. The cut goes by where the fighter is on the screen instead.

## What I ran

| | |
| :--- | :--- |
| `hud_check` (whole, on HEAD plus this) | 9356 checks, 0 failed |
| `frame_cost_check` | 14 checks, 0 failed |
| Real renderer (web build, Compatibility) | Stills before and after with the map slid under a fighter: today's build drops the map (or draws it over them), this one keeps it and the fighter is in front |

The stills show fighters, so they stay out of the repo. Applied first, then Encounter's Waves grant, `loading-one-bar` and `code-on-loading`, all go on cleanly.

## What it doesn't do

- **A fighter as tall as the map covers most of it** when dead on it (close camera). The map is still there, but little of it shows until they move.
- The hole is an oval, not the fighter's outline, so a little of the world shows round them. An outline cut would be Rendering's (a stencil).
- Pile-On's pack doesn't cut it, as it didn't hide it before.

## For Camera (not in this patch)

`split_frame.hud_anchor` says `visible: false` in one view for the reasons above, and the HUD asks it elsewhere too: player two's wound ring, beat ring and the clearances for the banner and control list. That is read from the code; only the map is measured. In one view (`sep` about 0) both fighters are drawn by pane 0, so both should read visible.
