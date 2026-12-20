# CI: Network checks 5 of 6 rebalanced (Tools, 2026-12-20)

The EP asked for it: the job ran 26 to 31.7 minutes against a 30-minute budget (last 7 runs; 26 on run 50678041990). One patch, `ci-net5-rebalance.patch` (sha1 99934dc4), two files: `.github/workflows/ci.yml` and `tools/ci-budgets.json`. Applies on main (f92827a1a).

**What moves:** the field-desync pair (the check and its negative control, 666 s and 290 s, about 16 minutes on run 50678041990) goes from `net-4` ("Network checks 5 of 6") into `net-8` ("Network checks 8", which took 3 minutes). Steps, flags and order are unchanged. The ENet, LAN-discovery and log-check steps stay together in `net-4`: `addr_check` must run straight after the discovery runs, because Godot keeps only a project's last five logs.

**Expected:** `net-4` about 10 minutes (26 less 16), `net-8` about 20. Both are estimates from one run's step times: the first run after it lands is the measurement, and I will read it.

**Checked** (clean clone): `check-workflows` ok, `ci-budgets-check` ok, data job 44/44. No job is added, so `deploy.needs` and the budget file's keys are unchanged; only the two jobs' names and notes.

**Order with Netcode's online-ci park:** `docs/net/pending/online-ci/grant-tools-webrtc-job-v3.patch` does not apply after this one (its `tools/ci-budgets.json` hunk at line 35 shares context with the `net-4` and `net-8` lines this changes). Land this first and ask Netcode to re-cut, or tell me and I re-cut this on top of theirs.
