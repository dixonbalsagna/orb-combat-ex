# hvr-wind: the calm Pile-On read watches the wind-ups it brings in (Camera, 2026-12-11)

A small follow-up to pile-on-calm-2 (landed as 2b5cea6c2). It is the EP's ask: Simulation's suggestion for `horde_view_read`'s pack rule with the switch on was "the focus enemy and wind-ups only, with room for the eased join". 2b5cea6c2 has the focus half. This adds the wind-ups.

**`hvr-wind.patch`** (sha1 21d412fa2319505100b374af0305da14a39db947) changes one of Camera's files, `render/camera/tests/horde_view_read.gd`. It applies with `git -c core.autocrlf=false apply` to 2b5cea6c2 and matches the tested tree.

**The rule with `--calm`, while the switch acts** (a Pile-On with one seat in it):
- a seat's focus enemy, in the fight within REACH of that seat, out of every drawn picture at most OFF_LIMIT (15) ticks in a row (as landed);
- **new:** a wind-up the calm picture brings in (begun outside it, `SplitRig._poc_wind`) out of every drawn picture at most WIND_LIMIT (45) ticks in a row, because its join goes through the eased follower. It has its own row in each run;
- other pack bodies get no rule.

Without `--calm`, or with two players, nothing changes. Parked, seat and pop are unchanged.

**Read:**
- with `--calm`, runs 0 to 11: 72 checks passed (the 60 before, plus the wind-up row in each run);
- without: 60 checks passed, every RUN line the same as before (`results.txt`).
- It is a long reading tool, not in CI, so no other check is touched.
