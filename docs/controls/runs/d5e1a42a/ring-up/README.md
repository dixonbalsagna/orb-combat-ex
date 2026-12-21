# Parked: D-pad Up swings and locks the ring (the record's two commands)

Controls, 2026-12-20, on the EP's brief (Game Design `rulings-2026-12-19.md` section 9.7; Simulation's ring core, `13aac01e8`, `sim/core/rings.gd`). **Behind the rings switch, so nothing changes with it off. No on-screen hint yet:** the split picture (Rendering and Camera) and rings step 2 come first.

## The patch (all Controls' files; `git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR)

`ring-up.patch`, sha1 `7964abc67fca`. **Order:** `w13`, `w14`, `sig-off-face`, then this. Applies clean on fb4a2c310. Files: `sim/input/input_data.gd`, `intent.gd`, `layout.gd`, the new `sim/input/test/ring_up_test.gd`, `docs/controls/target-actions.md`. No grant, no data file, no schema.

## What it does

- With `data/fight/rings.json` `enabled` on (and the right stick's switch, since the record's second word is its), **a tap of D-pad Up writes `targetCmd` 6 and a hold writes 7**: the two values Simulation's `SimRings.read` takes (`CMD_TAP`, `CMD_LOCK`). The tap goes out when Up is let go short of the hold line (`tapHold.holdStart`, 12 ticks); the hold goes out once, at the line, and its release is nothing.
- It is an edge, kept until a step takes it and sent once. A prediction drops it (`NetSession.predictWord` keeps no command). A target command pressed on the same tick wins the field; a hold wins over a tap still waiting.
- The binding is the one the partner view already has (`viewBindings`: pad Up, Back and Up on a pad that strikes with the D-pad, `Digit4` on the keyboard, `X` for the shared keyboard's player one, the Up arrow for player two). It is joined while the partner view or the rings are on. The camera's view events (`take_view_events`) are unchanged and still follow `partnerView`.
- **Off:** with the rings off the record is what it was, tick for tick (checked against a run with no press).

## Gates (records in `docs/controls/runs/fb4a2c31/ring-up/`)

- `ring_up_test`, 23 checks, 0 failed: the off control (Up tapped and held leaves the record as a run with no press); the tap and the hold from both pads, a pad that strikes with the D-pad, the keyboard, and the shared keyboard's two players, each for its own seat only; a press let go just short of the line is a tap; a tap waits for a step and goes once; both values survive the second word and a prediction drops them; a click on the same tick wins; and the real hub into a two-fight match with the rings on: player two's hold turns their own lock off and no other's, player one's hold turns theirs off, the rings part with both unlocked and apart, player two locks again, and player one's tap starts the rejoin.
- `sim/input` tests: 58 of 58 files pass. The data job: 43 steps, 0 failed.
- Not run: the host's mapping of the second player to the sim's third slot (the harness puts the hub's second seat at slot 2, as the LAN's does), a real pad, the parity and golden gates (no sim file changes; the golden's intents do not go through the layout).

## For the EP

- Nothing waits on a grant. The command only does anything in a match of two fights with rings on, which the host does not yet build for local play.
- The hint (a line saying Up swings and locks the ring) waits for the picture, as asked. `dpad-taunts.md` says so.
