# Pile-On's rollback check in CI (Tools, 2026-12-21)

For the EP: the two lines Netcode's snapshot cuts (63638ac51) leave without a CI run. One patch, `pileon-rollback-ci.patch` (`ci.yml` and `tools/ci-budgets.json`; applies on today's main; 0 CR bytes by node count). Frozen until you commit it.

- **Job: `net-4`** (the ENet job, expected about 10 min after the field pair moved to net-8; it gains about 3, so about 14 against the budget of 30). The pair sits after the ENet trial-setup rows. `net-b` already runs 17 to 25 min with the trial pair, so it is not the place.
- The two steps: `rollback_check.gd -- --setup=pileon --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120`, and `--setup=pileon --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control`. Step names hold no ": ".
- **Checked on main (63638ac51), one Godot process at a time, through `gate.mjs`:** the row passes (2 sessions, 120 confirmed-tick hash comparisons, 0 failures; 71 s), the control passes (8 breaks caught, 0 missed; 106 s); no SCRIPT ERROR lines. The workflow lint and shell lint (664 scripts) are ok. The budget note for net-4 is updated; the job's real time is measured on the first CI run after it lands.
