# Every LAN connection stayed in memory (Netcode, 2026-12-22)

`lan-link-leftover.patch`: `net/lan.gd` and `net/tools/lan_cards_check.gd`. One commit. It applies on HEAD alone, with `../online-row/` and `../lan-check-memory/`, and with the picked-ground patches.

## It was real

A clean clone of `b68ec324b`; two stand-in PCs joining and leaving through the menus, in one process, on in-memory links. No sockets.

| Each connection, after both left (10 s of match) | Without | With |
| :--- | :--- | :--- |
| Objects kept | 33 | 0 (4 counted, all the probe's own weak references) |
| Memory kept, both PCs together | 3 MB | 3 KB |
| Links and sessions still held after 11 connections | 22 of 22 and 22 of 22 | 0 and 0 |

A one-minute match left about 4 MB behind without the fix, and nothing with it. So an evening of rejoining cost each PC some tens of MB until the game closed: harmless for play, but a leak.

**Cause.** `sess.onDesync` and `net.hs.adopt` were lambdas using the link. A lambda holds the object it uses, and the link holds the session, so neither was ever freed.

**Fix.** Both are methods now. A method callable holds no reference.

## What it could break on rejoin (read first)

- Nothing reaches a link after the menus drop it. The one saying bye is held by the menus' side (`leavingLans`) until it has closed, and the game's `host.lan` is cleared on leaving.
- Every way a link is dropped closes its session first (cancel, the bye after leaving, a dropped build, giving up). Closing waits for the session's background hash jobs; dropping a session with one running can crash.
- A rematch is unchanged: it keeps the link.
- **New:** a left link is now actually destroyed, with its transport. The home-network connection is already destroyed by `close()`, so nothing native is left to it. Online's WebRTC objects are closed first too, but their teardown now runs where it never did, and **that has not been tried**.

Left alone: `peer.configure` in the loopback capture mode has the same shape. It is a developer's path, not play.

## Checked

Each run on the clone, from the patch.

| Run | Result |
| :--- | :--- |
| `lan_cards_check` | 0 failed, with the new row: the same two PCs leave and join again three times, and every link and session is freed |
| The same with `net/lan.gd` as it was | the new row FAILS (6 links and 6 sessions held), as it should |
| `lan_cards_check` in Orb's state | 0 failed |

**Not run:** `lan_check` (about 20 minutes; its out-of-step and offer rows use these two callbacks, which `lan_cards_check` covers too) and anything with real sockets. CI has both.
