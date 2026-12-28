# The air brake from a held button: two faults fixed

Controls, 23 December 2026. Found while reading for [lt-on-a-skid.md](lt-on-a-skid.md). For after the 26th's version, since both change real throws.

## The faults (on main until this lands)

| Fault | Why |
| :--- | :--- |
| **RT held, and LT didn't brake** | RT's charging stance wins over every other button, so the brake's bit never reached the sim. A player thrown while charging had no brake |
| **On Simple, Guard didn't brake at all** | Its switch was off, and the game never told Controls a fighter was thrown (`hub.set_sent` had no caller) |

## Now

While your fighter is thrown, the brake's button brakes. That's LT (Space; Period for player two), Guard or A on Simple, and either one brakes with RT held, or while LT and RT together count toward a transform.

- **A guard or energy press made after LT still wins,** as everywhere. It's a newer choice, and forcing the brake would take the guard away.
- **Not thrown, nothing changes:** RT over LT is charging, and Guard on Simple is the guard.
- **Switches** (`data/input/timing.json`): `airBrakeGuard` and `airBrakeOverCharge`, both on. Off, every intent is what it was.
- **The host's one line** (`render/core/sim_host.gd`): `hub.set_sent(k, S.fighters[k].state == "launched")`, before the slot's intent is built. It reads the sim and changes only the intent, which the replay records.

## Does anything else that waits for a held button suffer from RT the same way?

**No.** Read from the code, not played.

| What waits | With RT held |
| :--- | :--- |
| The brake on the meteor's arc | Reads the same bit: fixed with it |
| LT + X or Y (zip, flight strike, chase, rally answer) | Never asks: with RT held the face buttons are the specials |
| The defender's LT against a snap | The press still counts, as a dodge |
| A right-stick charge already in hand | Carries on. Only a new push does nothing, and the pad says so |
| Guard, perfect block, dash | **RT takes them, by ruling** (RT is the open, charging stance). Not a fault of this kind; Game Design's if it should change |
| The skid's dig and get-up, when built | Their own signal, which no stance takes |

The computer sets its own stance bits and isn't affected.

## Check

`sim/input/test/brake_held_test.gd`, 29 checks: real pad and key events, the game's own `SimHost.tick` (so the host's line is in the loop), the sim's own send, the shipped data, both players. On today's code 15 or more fail. It also fails with the host's line taken out, or with `airBrakeOverCharge` off.
