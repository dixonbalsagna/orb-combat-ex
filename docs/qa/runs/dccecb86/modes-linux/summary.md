# Mode smoke (linux; build dccecb86, version 0.1.2), 154 s of wall clock at clock x6

| Check | Result | Detail |
| :--- | :--- | :--- |
| the probe found the game, read the list of modes and had a mode to run | PASS | plan ready=["solo", "versus"] coming=["couch_2v2", "horde", "practice", "custom_planet", "lan", "campaign"] |
| mode "solo" (Against the computer): started from the menu with a pad, played to a result, rematched, left | PASS | KO at 260.2 s of play, 65 s of wall clock |
| mode "versus" (Two players, one PC): started from the menu with a pad, played to a result, rematched, left | PASS | KO at 173.3 s of play, 35 s of wall clock |
| Coming row "couch_2v2": A on it changes nothing | PASS | ok A on couch_2v2 (not built yet) left the list as it was |
| Coming row "horde": A on it changes nothing | PASS | ok A on horde (not built yet) left the list as it was |
| Coming row "practice": A on it changes nothing | PASS | ok A on practice (not built yet) left the list as it was |
| Coming row "custom_planet": A on it changes nothing | PASS | ok A on custom_planet (not built yet) left the list as it was |
| Coming row "lan": A on it changes nothing | PASS | ok A on lan (not built yet) left the list as it was |
| Coming row "campaign": A on it changes nothing | PASS | ok A on campaign (not built yet) left the list as it was |
| Quit asked and Close the game pressed, and the program ended by itself | PASS | exit 0; probe: every ready mode ran, the Coming rows did nothing, Close the game pressed |
| the run marker is gone after the close | PASS | none left |
| no SCRIPT ERROR line printed | PASS | none |
| no ERROR line printed (the exit-time leak lines left out) | PASS | none |

| Mode | People | Seed | Result | Rematch seed |
| :--- | ---: | ---: | :--- | ---: |
| solo | 1 | 8850675 | KO | 4721863 |
| versus | 2 | 16117469 | KO | 7099647 |

Headless: no picture, no sound and no real controller were involved (pad events stand in for the pad, the keys are the layout's own). The list was reached through the pause list's Main menu, because a headless run never raises the first screen. Not read here: the flashing notice's look, the screen's fit, a real pad.

Source: GitHub Actions run 46842563823 (`.github/workflows/mode-smoke.yml`, main dccecb86, ubuntu-24.04, 2026-12-02, success). This page and the two logs here are cut from the run's log (the runner's own report scan passed with 0 findings before anything was shown); `summary.json` is in the run's `modes-smoke` artifact, kept 14 days, and was not fetched.
