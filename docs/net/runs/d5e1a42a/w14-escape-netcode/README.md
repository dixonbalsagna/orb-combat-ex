# Netcode's version of Controls' w14 needs-netcode (Netcode, 2026-12-19)

**What it's for:** Controls' `docs/controls/pending/w14-escape-retire/needs-netcode.patch` (5b81e8ad) takes `escape` out of `net/bot.gd` and `net/lan.gd`. This is the same change with two additions. **Land it instead of Controls' file**, in the same commit as the rest of w14.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `needs-netcode.amended.patch` | `40a3f3b2203c229f6827da2832ea3bd0db9786b3` | `net/bot.gd`, `net/lan.gd`, `net/handshake.gd` |

Applies on main 92a93c18f, 0 CRLF.

## The two additions

1. **`net/bot.gd` keeps Escape's random draw** (`r.next()`), and only the field goes.
   - Controls' version drops `i.escape = r.next() < 0.003` whole. That removes one draw a tick, so every bot's later presses would shift.
   - The network checks' seeds and counts were chosen against today's presses: `desync_check --seeds=auto` picks, the trial's needed streams, grabs and ballistic shots, and `heap-count`'s and `wall-contact`'s counts.
   - With the draw kept, every bot press stays as it was. Escape presses simply stop.
2. **`net/handshake.gd` `PROTO` 10 to 11.** The input record loses `escape` and gains `taunt` (special 4 to 6), and the state hash's intent list changes with it. A build from before and one from after would then report a false desync at the first checkpoint. With the bump they refuse each other at the hello ("version"), which is how every earlier change of what is hashed or read was handled (the PROTO comment's history).

## Unchanged from Controls' file

- `lan.gd` `_heldOnly`: `escape` leaves the edge list, and `taunt` is cleared with `special`.
- `bot.gd` `_fly`: `i.escape = false` goes.

## Checked by reading

- `NetSession.EDGE_MASK` already holds bit 42 (Escape's) and the `special` bits, so a prediction drops a taunt as an edge, and the spare bit stays 0.
- Nothing else in `net/` names `escape` (one comment in `session.gd`, which can be tidied later).
- Not run here: Controls' gates cover `word_check`, `transport_check`, `rollback_check` and `desync_check` with their version.
