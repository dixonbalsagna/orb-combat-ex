# Parked: a check that the joiner's card says the host's wave count

UI & UX, 2026-12-20, on the EP's brief (Netcode's `waves-hello` puts `match_info.waves` on the joiner's card). **Lands after `waves-row`.**

**No code change was needed:** `waves-row` already reads `match_info.waves` and draws "Waves" on the joining PC's card. This adds the checks that pin it.

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `waves-join-check.patch` | UI | `ui/tools/hud_check.gd`: fed as Netcode's hello feeds it, the card says the count; none when none is sent; the line costs the page no fit from 854x480 to 1920x1080 | ac86538a5611 |

No new words: "Waves" was cleared with the row (RL-434). Gates: `hud_check` 9,273, 0 failed; data job one step fails, the same one main's copy fails in a scratch tree. Netcode's park was not applied in this run; the check feeds the card what its note says it sends.
