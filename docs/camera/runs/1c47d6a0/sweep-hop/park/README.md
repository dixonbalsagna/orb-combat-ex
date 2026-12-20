# sweep-hop: CI fix for "Camera pile-on calm, in Orb's state" (park, not landed)

**The failure** (1c47d6a07, CI): pile_calm_check in Orb's state, "gate 1000: zoom: at most 3 turns in any 10 s" against a limit of 2.

**The bisect** (gate 1000 alone, with Orb's-state trial rows turned off in a scratch copy): the twelve rows that went on since f06369b88 all off, it passes. Of those, only two change it, each on its own: `plain_fight` and `crater_cut_only`. Both change the fight's course, not the camera.

**What the camera does** (gate 1000, all rows on, a per-tick trace):
- **Tick 1176.** The player hops from 4.6 to 7.4 body heights in a tenth of a second.
  - calm-sweep (`_poc_sweep_cap`) caps the zoom for that hop: the picture eases out about 3% and comes straight back.
  - Its return is a zoom turn (1205).
- **Tick 1365.** The calm picture gives way to keep a body at the edge (about 2% out) and comes back: two turns (1364 and 1388).
- Three turns inside 3 s. Without the sweep's out-and-back, the fight has two.

**The fix.** calm-sweep smooths the player's speed up or down over `POC_SWEEP_TAU_UP` as it rises. From 0.15 s to 0.25 s, a hop of a tenth of a second no longer caps the picture. A real fast flight near the ground still does: the dive row still holds. One constant in `render/camera/camera_params.gd`, with its reason.

**Results** (results.txt): pile_calm_check 84 of 84 in both states on 1c47d6a07. Gate 1000 reads at most 2 turns, and the sweep rows still hold:
- main's data: 11 fast ticks against 23 with the switch off;
- Orb's state: 5 against 20.

**Not re-read:** the dive flash clip that calm-sweep was built for. That was a scratch scene, since cleaned. The row above is its stand-in in the checks. I can rebuild the scene and read it in both modes if wanted (about 40 minutes).
