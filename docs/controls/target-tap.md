# The change tap (switches.hapticTarget)

Owner: Controls. Park: `docs/controls/pending/w11-target-tap/`. From the EP's brief of 2026-12-09 (the target spec's step 2), on the stand-in's feel page (`docs/ep/proposals/target-feel-spec.md`, "The change tap" and the table by cause) and Encounter's `docs/director/pending/w11-kept-target/` (the cue `horde_target`). The numbers are the stand-in's first values (second cut 2026-12-09: 0.2 for 30 ms, and a hit always wins); nobody has held a pad with it.

## What it does

A change of target that could surprise the player is one small pulse on the pad of **the player whose target changed**, and nobody else's. A keyboard player has no rumble (their body cue and Audio's knock stand alone). Nothing is drawn.

| Cause (the cue's text, `had`, `own`) | Tap | Why |
| :--- | :--- | :--- |
| `point`, from one enemy to another (`had` 1) | yes | a stick held to move can choose by accident |
| `press`, the enemy on you, from one enemy to another (`had` 1) | yes | a press moved you |
| `fall`, someone else felled it, or it left (`own` 0), also to nobody | yes | you didn't cause it |
| `point` or `press` from nobody (`had` 0) | none | the swing that follows carries it (a press from nobody fires nearly once a second) |
| `fall`, your own blow felled it (`own` 1) | none | the knock-out's own thud just played |
| `leash` | none | you flew away yourself (the let-go is Audio's sound, with no rumble) |
| `escape` | none | you pressed it |
| a kept press dropped (`horde_blow` `air`, source `kept`) | none | it is not a change of target; no whiff, no word |
| a shot refused (`press_refused` `horde_none`) | none of its own | the refusal's own knock (`stick_refused`) is already the table's |

The pack bodies (an actor over 1) have no pad: nothing.

## The shape

`target_tap` in `SimHaptics.DEFAULTS`: one step on the **low motor only** (weak 0, strong **0.2**), **30 ms**, a phone 15 ms. No gap of its own in milliseconds; its limits are in ticks, below.

The measure (second cut, from the stand-in's review): **clearly felt, low motor only, never stronger than a light blow.** A landed light blow is `blow_land` at the light's strength (0.3), which the pad plays as low motor 0.327 for 30 ms (and 0.15 on the high). The tap is 0.2 for 30 ms: the same length, 0.61 of its strength and so 0.61 of its low-motor weight (strength times length), and nothing on the high motor. The first cut was 0.15 for 22 ms, the least a pad feels (`padMinStrength`), and read as faint; "a third of a light blow" was the wrong measure, because a third of the strength (0.11) is raised to 0.15 anyway. The test asks for "at most the light blow's strength, length and weight" and "at least 0.2 for 30 ms".

### Three steps to try in one sitting

Two numbers in `data/input/timing.json`, under `haptics` then `targetTap` (Orb or whoever plays; save and start a new match):

| Step | `"strong"` | `"ms"` | What it is |
| :--- | :--- | :--- | :--- |
| 1 | 0.15 | 22 | the first cut, the least a pad shows (called faint) |
| 2 | 0.2 | 30 | **as built now** |
| 3 | 0.3 | 30 | about a light blow's own strength (0.33), the most it may be |

The schema keeps `strong` between 0.15 and 0.33 (never above a light blow) and `ms` between 20 and 59 (under 60). The phone's pulse (15 ms) is not tried here. The page's first value (0.2) is the stand-in's; if step 3 is the one that reads, the data's `strong` is the only thing to change.

## The player's setting: Target tap, Off / Soft / Medium / Strong (window 12)

So Orb can try the three strengths in the switch-on build, the strength is a setting each player keeps. UI builds the row; the key is **`target_tap`** (and `target_tap_p2` for the second player), a choice of `off`, `soft`, `medium`, `strong`, default **`medium`**, stored with the player's other settings.

| Setting | Plays | The pulse (low motor only) | Where the numbers are |
| :--- | :--- | :--- | :--- |
| Off | nothing: no tap is sent and none is counted | none | |
| Soft | `target_tap_soft` | 0.15 for 22 ms (the least a pad shows) | `haptics.targetTap.levels.soft` |
| **Medium** (default) | `target_tap` | 0.2 for 30 ms (as landed) | `haptics.targetTap.strong` and `.ms` |
| Strong | `target_tap_strong` | 0.3 for 30 ms (about a light blow's own strength, 0.33 is the most the schema allows) | `haptics.targetTap.levels.strong` |

Plumbing, the way the other per-player options reach the hub: the host's `_on_option_changed` hands the value to `SimInputHub.set_tap_level(level, slot)` (one entry in the host's `RIGHT_HAND_OPTIONS` table: key `target_tap` to function `set_tap_level`; the `_p2` suffix is read as the slot, as for the others), which sets the rumble's own state (`SimHaptics.set_tap_level`). `target_tap_requests` reads it: Off returns nothing before anything is counted, otherwise the request carries the kind for the setting. A new match keeps the setting (it is not match state). A word it does not know is Medium. Presentation only: nothing here is in the sim or the hash, and the three kinds are all `quiet` (a hit still wins). It needs the switch `hapticTarget` on as before; with it off every setting does nothing.

**Each player's own.** The row is one per player (`target_tap` and `target_tap_p2`, as the D-pad setting has its `_p2`), kept in the player's own settings on their own PC. It is never in the match record, the hash, the replay or a network packet, so the two PCs of a network match can differ and a saved match plays the same at every setting (a test runs the same horde matches at Soft, Strong and Off and gets the same state hash). UI's row shows only while its flag `target_tap_live` is on: that flag should flip with `switches.hapticTarget` (the setting does nothing without it), so Tools' kept-target trial row sets both.

## A change the player chose (the D-pad's previous and next: window 12, step 4)

The limits above (one in 30 ticks, 2 in 60) were set for changes nobody asked for. A change the player chose is answered every time, first by the fighter's turn (which is never rationed) and the sound, and the tap is the back-up for a player who has the tap on. The cue is `horde_target` with the text **`step`** (Encounter's step-4 cue; the source is `keys|had|own` as always, and neither `had` nor `own` matters: a press from nobody taps too). Its own rule, counted apart from the unchosen ones so a run of presses never uses their budget nor they the presses':

- **a tap for a press at least 8 ticks (0.13 s) after the last tap, and never more than 4 in any 60 ticks** (`haptics.targetTap.chosen.gapTicks` and `.mostInWindow`; `windowTicks` is shared). A quick second press (within 8 ticks) and one on its heels is the fighter's turn alone; a steady run of presses taps on every one 8 ticks or more apart, up to 4, then waits for the window.
- The setting applies as for the rest: Soft, Medium or Strong sets the pulse, **Off sends nothing and the fighter's turn answers alone**.
- **With nobody to switch to** the existing refusal knock is the answer: the director's `press_refused` with the source **`no_target`**, which plays `stick_refused` on that player's pad (one more row in `SimHaptics.REFUSALS`, owner Encounter, with the suggested word "No one else" for UI and Legal).

## A hit always wins (the pad's one-pulse-per-80-ms clock)

The pad plays one pulse per 80 ms, first come first served (`SimHaptics.plan`; the host keeps the clock, `render/core/main.gd` `_on_haptic`). A tap used to set that clock, so a light blow landing two ticks after a press-tap (or after a partner's knock-out tap) was dropped and the faint tap played in its place. Now `target_tap` is `quiet`: `plan` notes the millisecond a tap played on a device (`_quiet_clock`, per joypad id; host time, presentation only, nothing the sim reads), and any other kind asked for on that device while the pad's clock is still that tap's plays as if the clock were free (its own `gapMs` still holds). So `blow_land`, `hit_taken` and every other kind play through a tap; a tap just after another pulse is dropped as before (the hit wins that way too); and once a hit has played the clock is the hit's, so nothing buzzes twice in 80 ms. No host change: the host's own clock is read unchanged.

## The limits (Audio's, in sim ticks)

`haptics.targetTap` in `data/input/timing.json`, the same four numbers as Audio's `target_limit`: for each player, at most one tap in **30** ticks; a change nobody caused (a fall) skips that gap but never plays within **15** ticks of the last; and never more than **2** in any **60** ticks. Counted only when a tap plays, so one that didn't doesn't move the gap. A change that gets no tap still has its body cue (and Audio's knock, by Audio's own count: the two counts are the same rule but each keeps its own).

## How it reads (no host change)


`SimHaptics.event_requests` (the host already passes every sim event to it, `render/core/main.gd` `_haptics_from_events`) reads the cue `horde_target`: actor the player, text the cause, source `keys|had|own`, and the event's tick. The only state is each player's last taps (`_tap_ticks`), view side, never read by the sim; a tick that runs backwards (a new match) starts them fresh. The switch is `switches.hapticTarget` (off). With it off, or with the director's own target switch off (no cue is sent), nothing changes. Nothing here is in the hash: the test runs a real horde match with the taps asked for and not asked for and gets the same state hash.

## What the test shows (`sim/input/test/target_tap_test.gd`, 151 checks)

The shape and the pad (one low pulse, under 60 ms, at most a light blow's strength and weight, at least 0.2 for 30 ms, the three trial steps, the right pad, nothing on a keyboard or with the haptics option off); a hit always wins (a blow, a hit, a close, a launch or a landing asked for 33 ms or on the same millisecond after a tap plays; a tap does not open another pad's clock or another kind's; the blow still shuts out a second pulse inside 80 ms; the cue path for a tap at tick 100 and a light blow at tick 102; a partner's knock-out tap before your blow); every cause above on both pads; the limits (0, 10, 29, 30; a tap that didn't play; a fall at 9 and 16; the window of 2 in 60; two players; a new match; the numbers as data) and a storm of 1,100 changes (311 taps, the most in any 60 ticks 2); the switch off; and, with Encounter's park applied, two real horde matches (alone, and with two players; 3,000 ticks each, a pad that leans every way, mashes, flicks, dodges and escapes) in which every tap is one eligible cue on its own pad, the quiet causes play nothing, the limits hold, the hash is the same with the taps asked for or not, and with the director's switch off no cue and no tap. The setting (window 12): Medium is the default and plays `target_tap`; Soft and Strong play their own kinds on the seat that chose them and the other seat is unaffected; Off sends nothing for any cause and counts nothing; a new match keeps the setting; an unknown word is Medium; the hub's setter; the three pulses (one low pulse under 60 ms, none above a light blow, each felt more than the one before, the numbers as data); a hit wins over every strength. Broken on purpose (records): a tap on an own fall, a tap from nobody, no window, a tap that takes the clock, a tap at 0.45 and a clock mark that ignores the pad each fail rows.

## Needs

- **Tools (a grant):** `tools/schemas/input-timing.schema.json`: `switches.hapticTarget` and the `haptics.targetTap` block, now with `strong` and `ms` (the schema is closed). Without it the data job rejects `timing.json`.
- **A Tools row** flips `hapticTarget` on with the director's `target.enabled` (it has no use without the cue). It is off in the data.
- Nothing from Rendering, UI or Audio.

## Not proven

How it feels. 22 ms at 0.15 is the least the data allows and may be at the edge of what a pad's motor spins up for (the floor is 20 ms); if a pad in the hand doesn't feel it, raise `strong` (0.2 is still under the light blow's 0.327), not the length. The slot-wide 80 ms gap can drop a tap that lands within 80 ms of another pulse for the same pad (a fall someone else made on the tick a blow lands on you). A keyboard player has none, by the spec.
