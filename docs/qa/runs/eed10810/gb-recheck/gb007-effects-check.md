# GB-007: render/vfx/tools/effects_check.gd (levitating rocks sections), headless, tree eed10810 (effects check passed, exit 0)

```
levitating rocks
  ok   no rocks below tier 3, 5 at tier 3, 10 at tier 4
  ok   fewer at low quality, never past the pool of 12
  ok   the level comes up at tier 3 and stays at zero at tier 2 (1.00, 0.00)
  ok   none while he charges (Legal's stacking rule)
  ok   none while he is hidden
  ok   none high in the air, away from the ground they come from
  ok   they sink when he moves fast (1.00 to 0.00)
  ok   a transformation of that slot takes them down
  ok   flag off: nothing runs
  ok   the pieces are an uneven cloud, not a ring (spacing varies by 62%, distances 1.1 to 2.5 heights)
  ok   the same seed gives the same cloud, each fighter his own
  ok   the flag is on by default
  ok   few: at most 10 shown at tier 4, 12 in the pool
  ok   small: no piece over 45 units, 0.60 of a fighter's height (largest 33)
  ok   each drifts its own way: both directions (8 and 2), all ten speeds differ, all slow (0.05 to 0.22 rad/s)
  ok   never spiralling: every piece keeps its own distance from him over a minute of drift
  ok   never rising in a column: each stays at its own height (a bob of 0.07 only), the highest 1.93 heights up
  ok   missing data falls back to the defaults
  ok   data/vfx/power.json and the built-in defaults agree
levitating rocks: left behind in world space (GB-007)
  ok   he is 'still' only below about a walking pace (6 fighter heights a second), not at a dash (14 to 18)
  ok   standing, the rocks are up (1.00)
  ok   the moment he dashes none stays attached to him (level 0 after 1 ticks)
  ok   forty ticks into the dash none rides beside him: the nearest drawn piece is 496 units from him (3 fighter heights is 225)
  ok   and a second later they are all gone (fallen and faded)
  ok   a standing fighter who starts to charge: every piece has gone within a second and a half, none left in a field round him
  ok   speed hovering about the limit does not make the rocks flicker on and off (1 releases in 300 ticks)
  ok   and standing still again they come all the way up, not a few stuck at part (1.00)
effects check passed
```
