# The skid on the controls: the let-go and the rumble (step 1)

Controls, 23 December 2026. Built against Simulation's contract (`docs/sim/pending/skid-ways/CONTRACT.md`) and [the-skid.md](../design/the-skid.md). For the copy after the 26th. **Everything is off** (`switches.skidSignals`, `switches.hapticSkid`). Since run against Simulation's own skid, switched on in a scratch copy, with no physical controller.

## The two signals

| Signal | When |
| :--- | :--- |
| **`brakeHeld`** | Every tick the finger is on the brake's button, or its toggle is on, **whatever else is held**, thrown or not |
| **`brakeLetGo`** | One tick: your own finger came off (on a toggle, the second press), **whenever that press began,** thrown or not. Whether it counts is the sim's (the three waits) |

| Layout | The button |
| :--- | :--- |
| Pad (Arena) | LT |
| Simple pad, simple touch | Guard |
| Keyboard | Space; Period for player two |
| Full touch | Dodge |

**Never a let-go:** RT, LB or any other button; LT and RT pressed together (a transformation); a lost pad, lost focus or a pause; changing a toggle back to hold; a touch flick; the throw switching a toggle off. A hit-stop tick keeps it until the sim takes it.

**A toggle** on the brake's button (LT, the keyboard's key, Simple's Guard) **is switched off by the throw,** with no let-go. So the first press after it digs, and the second lets go. A hold from before the throw is left alone: it digs, and letting it go counts (ruled 23 December).

**The host's line:** `hub.set_send(k, SimSkid.sendOf(fighter))`, each tick before the intent, so this can only go in after Simulation's patch.

**On Simple, A (dodge) never digs a skid** (ruled 23 December): a thrown player hammers dodge, and each let-go would cost their one fall. Checked on Simulation's code: on the ground the skid is the same as with nothing held. **A is still the air brake,** as Guard is: in flight, and in a hop after the first touch.

## After a pause, a lost window or an unplugged pad

Today all three let every button go. **For a thrown fighter's brake button, it's now read again from the finger** when the game goes on (Game Design, 23 December):

- **Still down:** the same hold, with no new press. Letting go counts.
- **Not down:** the dig stops, and it isn't a try.
- **A toggle that was on stays on.**

Nothing else changes: every other button is still let go, and so is the brake's if you're not thrown. The air brake in a throw is the same button, so it stays held too. **Not covered:** touch (the engine can't say where a finger is; parked), and online, where the match doesn't pause, so a lost window just lets go. Nobody has tried it with a real pad.

## The rumble

As on [the toy page](toys/skid-rumble.html), which Orb felt (25 December).

| While LT is down on a sliding body | Pad |
| :--- | :--- |
| From the first touch | Both motors, heavy |
| Letting go would get you up | **The heavy motor stops:** a light buzz |
| LT up, a hop, getting up, a fall | Nothing |
| The failed stand | One thud |

**The page and the game, step by step.** Version 1 has two levels. Times are after the touch.

| Step | The page | The game |
| :--- | :--- | :--- |
| You hit the ground | A knock | Whatever the game already plays for that landing. **Not checked** |
| Heavy starts | 0.09 s, if LT is down | At the touch, if LT is down. Before this change: only once the dig counted, about 0.45 s in, which left about 0.15 s of heavy |
| Heavy, strengths (strong, weak motor) | 0.7, 0.45 | 0.7, 0.45 |
| Light starts | 0.62 to 0.67 s | The tick the sim says a let-go works: 0.55 to 0.67 s on the practice thrower (measured before this change, which doesn't move it) |
| Light, strengths | 0, 0.25 | 0, 0.25 |
| Let go too early | You fall | You fall, once the dig counts. Sooner, nothing happens (the page too) |
| The end | Quiet | Quiet |

- **Version 2** (flying away) adds the page's middle step, "let go now to fly away": a short break, then half. It is not in version 1, where there is nothing to do on it.
- **Step 3, not built:** the rumble rests while the body goes over in a tumble.
- A short pulse, renewed every 100 ms while the sim runs, so nothing is left running after a pause or a restart. A blow's thud plays over it.
- Numbers: `data/input/timing.json` `haptics.skid`. Nobody has felt them in the game.
- The host's part is in `render/core/main.gd`: it hands `skid_frame` the fighter, which is only read. Without that, heavy waits until the dig counts.
- **A keyboard has no rumble, and nor does touch on a desktop** (the code asks a phone to buzz; phones are parked). **Those players have only the posture to go by, so Animation's postures have to read without any rumble.**

## The toy

[toys/skid-rumble.html](toys/skid-rumble.html) compares this one drop with two ticks, ten tries each; its "later step" button plays version 2's three levels. Open it in Edge or Chrome with a pad. It needs no build.

## Check

`sim/input/test/brake_let_go_test.gd`: real pad, key and touch events through the game's host, both players, and the rumble's levels on made-up events.

`sim/input/test/skid_ways_test.gd`: the same events into Simulation's skid, with the computer thrower: a hold from before the throw gets you up, the rumble goes light on the first tick a let-go works, the waits decide, A on Simple, and no hash changes from the signal outside a dig.

## The practice room's three rumbles

| Id | Name on screen | While LT holds the slide |
| :--- | :--- | :--- |
| `light` | Goes light | Heavy, then light once letting go works. The game's own |
| `ticks` | Two ticks | Heavy; when letting go works, a short rest, two sharp ticks, a short rest, heavy again (`haptics.skid.ticks`) |
| `off` | Off | No dig rumble. Every other pulse stays, the failed stand's thud too |

The kept one is what that player's pad gets in ordinary fights. On a phone, `ticks` plays as `light`. The room is `hub.set_practice_room(on)`; in it the D-pad does this and nothing else: left and right change, up keeps. UI reads `hub.skid_rumble()` and saves and restores `liked_id` with `hub.set_skid_liked(id)`. Checked in `sim/input/test/practice_room_test.gd`.
