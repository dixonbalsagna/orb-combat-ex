# The stall rows for the big-planet link (Tools, 2026-12-20)

The EP's brief, for Netcode's `docs/net/pending/big-planet-link/`: two `enet_check.gd` rows in CI. They open a port, so they run in CI only, never on Orb's PC.

`git -c core.autocrlf=false apply docs/tools/pending/enet-stall-ci/enet-stall-ci.patch` (0 CR bytes; on cb9fa3775). **Lands with or after `big-planet-link`:** `--join-stall` and `--stall-control` don't exist before it.

## The rows, in the `net` job

| Arguments after `--ticks=600 --profiles=lan` | Must |
| :--- | :--- |
| `--join-stall=20000` | start and agree |
| `--join-stall=20000 --stall-control --timeout=60` | lose the link |

They sit after the transport check's control, not at the job's end, where the walls rows (`walls-ci`) go, so the two apply together in either order of landing.

## Time

`net` ran 17 to 23 minutes on the last three green runs, against its budget of 30. These two should add about 2 (an estimate: the late-host row beside them takes 75 s with a 40 s wait). With the walls pair (about 2) it stays under 30.

The other ENet rows are in `net-4`. That job took 31.6 minutes on the latest green run and 23 on the one before, so these two are not added there.

## Checked

check-workflows, workflow paths, workflow shell and ci-budgets pass; applied with `big-planet-link` and `walls-ci`, and the three switches are in `enet_check.gd`. **Not run**, by the rule: CI is the first run.

## Use v2 (2026-12-20, later)

`enet-stall-ci-v2.patch` replaces the patch above: the same rows, placed before the spectator check. The first one inserts at the same line as Netcode's `online-code/grant-ci.patch`, so whichever went second failed. v2 applies with it, `big-planet-link`, `walls-ci` and `webrtc-fetch` in any order tried.
