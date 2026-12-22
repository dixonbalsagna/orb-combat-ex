# What one process hides, and whether the network checks fight (Netcode, 2026-12-21)

For the EP, after the walls desync (f25f84dee). Read from the checks' own setups; no run was made for this page. Made with AI assistance.

## What one process hides

Most network checks run both PCs, and often the straight run they are compared with, inside one Godot process. Everything a process keeps between reads is then shared by all of them: the ground's column memos (`SimField`), the store's indexes (`WorldStore`, the water records), the planet and plan caches, the landmarks cache, the director's location bucket. A stale value can be warmed again by the other side, or be stale the same way for all, and agree with itself.

| Check | Processes | What it can't see |
| :--- | :--- | :--- |
| `rollback_check`, `desync_check`, `lan_check`, `spectator_check`, `capture_check`, `two_pc_check`, `transport_check`, `moments_check`, `word_check`, `swing_check` | one | anything a process keeps that differs between two PCs |
| `lan_cards_check` | one | the same; and its game is a stand-in, so nothing `main.gd` does |
| `webrtc_check` | one | the same; the only real WebRTC run; Pile-On off |
| `enet_check` | **two** (and a straight run) | it draws nothing: no screen, camera, HUD or effects reads |
| `memo_check`, `fork_check` | one, and fresh ones | run on main's data (no heaps of records) |

Only `enet_check` runs two processes, and no check draws a fighter or runs the game's own start of a network match. A two-process check that does both is being built (`screens_check`, to be parked as `two-screens`).

## Do seats press, and do blows land?

CI's network jobs run on main's data. The `trial` and `pileon` setups turn their own switches on inside the check. The only network check CI runs in Orb's full state is `lan_cards_check`.

| Checks | Who holds the seats | Does the check fail if nothing is hit? |
| :--- | :--- | :--- |
| `rollback_check`, `desync_check`: `trial` and `pileon` | the checks' bot (A on about 3% of ticks, X 1.5%, signature 0.8%, more A in the trial) | **Only indirectly.** Their rows require ballistic shots, and in a Pile-On, felled bodies landing |
| the same two, every other setup; `enet_check`, `transport_check`, `spectator_check`, `moments_check`, `word_check`, `swing_check`, `two_pc_check`, `webrtc_check` | the bot, or the networked AI | **No** |
| `lan_check` | a script that taps A; the bot in its Pile-On rows | **No**, outside the Pile-On rows' counts |
| `lan_cards_check` | **nobody**: both pads are left neutral | **No.** Its "the two agree" rows compare idle matches: in Orb's state the setups that name no mode are Pile-Ons with two idle players |

So the trial, Pile-On and desync runs do press. No network check counts a blow. The next step is a "blows landed" row in each, failing at zero; it needs runs before it can be trusted, because a short setup may honestly land none until its ticks are raised.
