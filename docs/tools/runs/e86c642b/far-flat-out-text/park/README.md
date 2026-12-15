# far_flat_out row text: 19, not 8

Tools, 2026-12-15. EP's note: Encounter's rule is `farBh` 19 (just outside the lunge's reach), not 8.

`far-flat-out-text.patch` (sha1 `5a2ee3da3ab1`, on `e86c642b6`): the `what` of the `far_flat_out` row in `tools/trial-switches.json` now says "more than 19 body heights away" instead of "more than 8". **No value change:** same key (`play.farFlatOut`), false to true.

Checks: `trial-switches --check` ok (22 rows); self-test 17 ok; 0 CRLF. `data/fight/horde.json` has `farBh` 19.0 on main; the text matches it. The old 8 still appears only in the landed park record under `docs/tools/runs/af5d0cb4/` (history, left as is).
