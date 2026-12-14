# Parked: toggled holds let go by the match state, not the K.O. event

Controls, 2026-12-13, on the EP's brief (Netcode's finding, `docs/net/own-ending.md`). **Base: main 4309a8968.** Records: `docs/controls/runs/4309a896/ko-from-state/`.

Over a network a K.O. shown on a tick's first run can be taken back by a late press, and one found only in a re-run sends no event. The hub let toggled holds go on the event, so a taken-back K.O. let them go for nothing and a late one never did.

## The parts

| Patch | Owner | What | sha1 | sha256 |
| :--- | :--- | :--- | :--- | :--- |
| `ko-from-state.patch` | Controls | `sim/input/hub.gd` (`on_events(events, S = null, end_sure = true)`), `sim/input/test/hold_toggle_test.gd` (102 checks), `docs/controls/hold-toggles.md` | 7686b210d7c67c0d7f36a2a1e013342e40ff24cf | af3c8945c241827df532284f9232e14d6dfcc68be556d3796080161a2121141b |
| `grant-rendering-host.patch` | **Rendering (a grant)** | `render/core/sim_host.gd`: one line, the host passes the state and whether the end is sure | 4d64b7b0cdc6b7b523559132d008c85e926bd4d1 | d6e2b37e9d64cdad54685e68075358803a443f022c3fdc9d96751ef16fba1db7 |

Both apply with `git -c core.autocrlf=false apply`; 0 CRLF. **The fix is not live until the host line lands:** with the old one-argument call the hub behaves exactly as it does now.

The host line:

```
hub.on_events(S.out.fx, S, lan == null or not SimCore.ended(S) or lan.overSure())
```

`lan.overSure()` is Netcode's (`net/lan.gd`): the end is past taking back. It is a private name; Netcode may prefer to give it a public one.

## How it works

- The hub reads `S.game.ko`, never the `ko` event.
- It lets the holds go once, when a K.O. is there **and** the end is sure. A guess lets nothing go, so there is nothing to put back. (Putting a toggle back would have meant a fresh press edge in the input stream, which the other PC would read as a new guard or dodge.)
- UI and Audio follow `SimCore.ended(S)` both ways. This reads `S.game.ko` for the same end, on purpose: `ended` is also true when a Pile-On run is over, which has no K.O. and lets nothing go today. So `ended` is used only to ask whether the end is a guess.

## Rows

| Row | On today's code | With the fix |
| :--- | :--- | :--- |
| **Taken back:** a K.O. a late press undoes lets no hold go | **Fails** | Passes |
| **Late:** a K.O. with no event (a re-run's) lets the holds go | **Fails** | Passes |
| A K.O. still a guess lets nothing go yet | **Fails** | Passes |
| It goes once it is sure; the real K.O. after a taken-back one goes | Passes | Passes |
| **One PC:** on the K.O.'s own tick, as before, and only once (a guard toggled after it stays the player's) | Passes | Passes |
| The next match lets nothing go at its start; its own K.O. does | Passes | Passes |
| A Pile-On run's end lets nothing go, as before | Passes | Passes |

All 51 scripts of `sim/input/test` (all but the layouts scan) pass: 4,648 checks, 0 failed, no script errors. With the host line too, `render/tools/match_recorder_check.gd`, which drives the real `SimHost`, passes 25 of 25.

**Not run:** two PCs, or any network check (the sureness is Netcode's own function, not staged here); the layouts scan (it reads nothing this changes).

## The 13 December rulings, sections 4 to 6: what the rumble needs

Read from `docs/design/rulings-2026-12-13.md`, Encounter's park `docs/director/pending/charge-causes/README.md` (not run) and our code. Nothing run for this part.

| Ruling | Rumble change |
| :--- | :--- |
| §4, "Charge broken" or "Charge lost" by who caused it | **None.** `charge_lost_requests` already plays by the cue's number: 2 is "Charge broken", 3 is "Charge lost", and Encounter's new 0, 1 and 4 play nothing. The stick's buzz comes from `stick_refused` "taken", as now |
| §6, a released charge goes after the rival and may miss | **None.** A miss is silent on the pad |
| §5, the warning from behind: rarer, earlier, and **every one warned** | **One, to build with Encounter's switch.** The pad's thud can be lost today: `horde_wind` plays `incoming_low`, which is dropped if any other pulse played within 80 ms on that pad. At 5 a minute, each one matters. Proposed: its own kind for this warning, the same pulse, that plays through the 80 ms gap and does not take the pad's clock, so it neither gets dropped nor shuts out the hit after it. It would cut short a pulse already playing. The other incoming cues stay as they are |

§5 also needs Encounter to send the cue's source `behind` only for the rear third within 4 bh, since the rumble follows that word; the 30 ticks of notice needs nothing from the rumble.
