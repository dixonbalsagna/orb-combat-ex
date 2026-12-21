# web-online-retire (Netcode, 2026-12-21)

ADR 0016: there is no browser version for players. This park removes the browser-online switch and its check. Online play stays native only: WebRTC with the add-on, plus LAN. Tools' matching cut takes the check's four steps out of net-2 in `.github/workflows/ci.yml`, and the EP lands both in one commit.

Cut on main 506381e22. The patch has 0 CR bytes and applies byte-identically to that commit's files.

## What changes

| File | Change |
| :--- | :--- |
| `net/webrtc.gd` | `webOn`, `_browserRtc` and `_pageRtc()` (the page's `RTCPeerConnection` probe through `JavaScriptBridge`) are gone. `available()` is false in a web build. `webBuild` stays as the checks' test hook. |
| `net/lan_link.gd` | Two comments only. `lan_available()` is unchanged: false in a web build. |
| `net/tools/lan_cards_check.gd` | A new web-build row: a web build offers neither Online nor the home network, and a native build offers the home network. It has a negative control: a native build read as the web build must fail the row. |
| `net/tools/web_online_check.gd` and its `.uid` | Deleted. |
| `docs/net/web-online.md` | The parked note now says what was removed and what stays. |

Nothing a player sees changes: the switch was off in every build. A native build's `available()` and `lan_available()` read exactly as before.

## Gate (2026-12-21)

The scratch tree is main 95c68cf81 plus this patch. None of its files changed between 95c68cf81 and 506381e22. The net-2 cut was stood in for in scratch only: the 20 lines of the four web-online steps were removed from `ci.yml`. The net-2 job name still lists "web online"; that is for Tools' cut.

| Run | Default state | Orb's full state |
| :--- | :--- | :--- |
| import | exit 0, 0 script errors | exit 0, 0 script errors |
| `lan_cards_check` | 0 failed (78 s); the web-build row ok | 0 failed (96 s); the web-build row ok |
| `lan_cards_check --negative-control` | PASS; the web-build row failed as it must (1 row) | PASS; the same |
| `online_code_check` | 0 failed | |

- **Data job:** 46 of 48 steps ok, including `check-workflows` and `ci-budgets-check` with the stand-in cut. The other two failed only because of my scratch git index, not this cut:
  - `version-selftest` passes on the scratch tree once the index is unset;
  - `check-shot-list-selftest` needs the repo's real history, and it passes on the repo.
- **Content screen:** run on the whole scratch tree with this park in it: exit 0, 0 hits.
- **`webrtc_check` (real WebRTC) is CI's only** and wasn't run here. The cut touches only the web branch of `available()`, which a native build never takes.
- **No other code, tool or data file names `webOn`, `_pageRtc` or `web_online_check.gd`.** Only `ci.yml` (Tools' cut) does, besides docs: `web-online.md`'s record, Tools' retirement plan and old run records under `docs/net/runs/`.

## Notes for landing

- **Land it with Tools' net-2 cut.** On its own, this patch leaves net-2's four steps running a script that no longer exists.
- After landing, CI should show the web-build row ok in both LAN cards lines (Network checks net-5 and Orb's full state 5), and both controls PASS.
