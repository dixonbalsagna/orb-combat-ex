# dropped-build (Netcode, 2026-12-21): ready to land, for the next copy

A network match is never handed a build the game dropped. UI's `online-first-time` fixes the Back button; this is the second guard under it, and neither needs the other. Made with AI assistance.

**The fault:** Back on the loading screen drops the build, `lan_building()` then reads false, and the link took that as "built": it ran whatever match was loaded.

**The fix:**
- The host counts the builds it drops (`SimHost.load_drops`). A count that moves while the link's own build runs ends that Host or Join, and nothing is handed over.
- A friend already connected is told: the link says bye, and a bye heard before the match starts now fails their card at once ("the link to your friend's PC was lost. Both of you go back and try again").

| Patch | What | Whose lines |
| :--- | :--- | :--- |
| `dropped-build.patch` | `net/lan_link.gd`, `net/lan.gd`, and two rows and a control in `lan_cards_check` | Netcode |
| `grant-rendering.patch` | `render/core/sim_host.gd`: `load_drops`, counted in `cancel_load` | **Rendering (grant)** |

**Land both together:** without the count the guard never fires and the new rows fail.

## Checked (main's data)

| | Result |
| :--- | :--- |
| `lan_cards_check` | 0 failed, 57 rows. New: Back mid-load as host (ends the Host; 0 ticks through the link) and as joiner (no match; the host's card fails "lost") |
| `--negative-control` | passes. Blinded, both new rows fail: 50 ticks of the unbuilt match run on the host, and the joiner's case ends on the host as a "world" mismatch |
| A one-off probe of the real main scene, in-memory links | guarded, Back at 60% of the planet: Host ended, nothing handed over. Blinded, Back at 7% of the match's start: the unbuilt match handed over |

Why the count and not a look at the loaded match: the link's frame runs before the load's, so a match start begun in one frame can be dropped before the link has seen it.

## Not checked

Two real PCs. A rematch's build (the same guard, no row). A friend who has not connected yet can't be told over a link: the host leaves their list, or their call ends "no answer" after 15 s.
