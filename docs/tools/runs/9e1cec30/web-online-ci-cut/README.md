# Park: the web online checks leave net-2 (ADR 0016)

Tools, 2026-12-21. EP go. Patch `web-online-ci-cut.patch` (sha1 2003c3b8), applies clean to 029ed4d37 with `git -c core.autocrlf=false apply --whitespace=nowarn`. Frozen once reported.

Cuts from `net-2` in `.github/workflows/ci.yml`: the browser online checks (the switch, its control, the page `--make`/`eval`/`--read --local`, its control; the four steps, six gate lines), and "web online" from the job's title and timeout comment. `tools/ci-budgets.json` net-2 note: about 22 min expected (was about 24). `check-workflows` and `ci-budgets-check` ok.

Land in the SAME commit as Netcode's cut of `net/tools/web_online_check.gd` and `webOn` (the EP's word): if the script goes first, net-2 fails on the missing script. If mine lands first nothing breaks (the script is just unused). `capture.mjs eval` stays (the capture tools use it).
