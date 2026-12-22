# Online play with friends on Windows, Mac and Linux: what's proven (Netcode, 2026-12-21)

For the EP, before the friends' online playtest after New Year. "CI" means GitHub's runners, never the development machine. Made with AI assistance.

## Not ready: two faults found today

1. **A copy for friends has no Online row.** The game makes its network link only when the LAN switch (`lan_play`) is on (`render/core/main.gd`, `_ready`), and a friend's copy never has it on (Legal RL-339). The friend plan's "Netcode's online switch" does not exist yet. It needs one switch across three files: `main.gd`, UI's `features.json` and menu rule, `net/lan_link.gd`.
2. **The friend's aura does not show in a network match**, and the joining PC draws its own pick on the host's fighter. A fix to `net/lan_link.gd` is written and not yet run.

## Proven

| What | How far |
| :--- | :--- |
| Two PCs on one home network play together, Pile-On included | Orb's LAN session, 20 December. The big planet read as hung then; it now shows progress, not re-tried on two PCs |
| Two games stay identical through late and lost packets (ping 120 and 200 ms) | CI on every push, both ends in one process, and `enet_check` in two |
| Two processes that each draw their own screen stay identical | Run on the development machine only; the check is not in CI yet |
| Apple silicon and x86 play the same matches tick for tick | `mac-check` run 50629009985, commit f87c38216, five matches, main's data and the friend's state. Older than the ground fix and the wall lines |
| Windows and Linux compute the same matches | The same golden vectors pass on the development machine and in CI. Not a network run |
| The code swap connects two games over the real WebRTC add-on | CI, one Linux machine, no address server |

## Never tried

- **Two internet connections.** No run at all. Some pairs of routers can't connect directly; the game then says so and stops. We have no relay (a relay is Orb's call: an account, maybe a cost).
- **The add-on on Windows or Mac**: whether it loads, and on a Mac whether an unsigned app may load it.
- **A network match across two operating systems.**
- **What Windows, macOS or a Linux desktop asks** on the first connection.
- **The packaged friend's copy going online** (`net/` and the add-on are not packed yet).
- **Online on a slow PC** under rollback with a full Pile-On: the re-run cost has been measured only on fast machines.

## The order to prove it in

Each step needs the ones above it. Steps 1 to 4 need no people.

1. **Fix the two faults** (Netcode, UI, Rendering's grant).
2. **The two-process screens check green in CI**, over ENet and over the real add-on, in Orb's state.
3. **The same matches on Windows, Mac and Linux runners** of the commit to be sent: re-run `mac-check`, add a Windows job to it (Tools, Simulation).
4. **The add-on loads and two games connect on Windows and Mac runners** (Tools, Netcode).
5. **Pack it**: the friend's copy with `net/` and the add-on, its gates and Legal's online words (Tools, UI, Legal).
6. **One real run between two houses, on one operating system** (Legal's checklist row 16): connects or not, what the system asks, a Pile-On with a rematch, both auras, pause and Quit. Nothing goes to a friend before this.
7. **Each friend's first session**, one operating system at a time (Legal S10 and the Mac rows). Keep a LAN fallback in the plan: if their router refuses, there is no online match without a relay.
