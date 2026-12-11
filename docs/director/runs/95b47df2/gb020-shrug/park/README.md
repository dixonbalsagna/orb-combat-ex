# GB-020: a grunt's wind-up shrugs a light

Encounter, 2026-12-11. Built on main 95b47df2e. Records: `docs/director/runs/95b47df2/gb020-shrug/`.

**The ruling** (Game Design, `docs/design/rulings-2026-12-11.md` §2, GB-020). Light mashing wins: QA's mash pad clears 38% faster than the medium pad and loses 31% against 46% (`docs/qa/readings/pileon-read-2026-12-11.md`, target 3).

What changes:
- A light on a winding bruiser or speedster doesn't spoil its swing.
- A medium, a heavy, a charged shot or a blast does, and so do a dodge, a strong block or a held guard.
- Fodder are unchanged: any blow spoils their wind-up.
- A bolt counts as a light.

Its picture: the grunt doesn't flinch and its blow comes, with no glow, outline or marker. Animation does the shrug pose.

## The change (`gb020-shrug.patch`, Encounter's own files, sha1 a26c476f1f13eaee117967721c0de38a101564ea)

`sim/director/horde.gd`:
- **`_shrugs(M, heavier)`:** a pack body that is a grunt (not fodder) and is winding up (phase 3) shrugs a blow that isn't heavier than a light.
- **The player's blow (`_land`):** a shrugged light still deals its damage and counts toward the grunt's toughness. Its wind-up isn't spoiled: no lane gap, its blow's tick kept, no reel. The sim says `horde_shrug` (text `light`, source the kind) for Animation's pose.
  - A light that takes the grunt's last point still fells it, with no shrug said.
  - A medium or a heavy spoils, as before.
- **Shots on the pack (`shots`):** a shot that counts as a light toward toughness (`horde.json` `blow.shot.light`: a bolt, an arc, a spread's shard, a lob, a mine) is shrugged the same way (`horde_shrug`, text `shot`). A charged shot (`blow.shot.heavy`) spoils, as before.
- **Defence is unchanged.** A dodge, a strong block or a held guard answers the grunt's blow when it comes (`_strike`: dodged, a strong block reels the grunt, a held guard rebounds it), as before. GB-020 takes nothing from them.
- **`noShrugForTests`** (tests only): the rule as it was, for the negative control.

`sim/director/tools/horde_check.gd`, **T19**, 9 rows:
- a light on a winding bruiser, a light on a winding speedster, and a bolt on a winding bruiser: the swing holds, the hit counts toward toughness, `horde_shrug` is said, and its blow comes on its own tick;
- a light on a winding fodder, a medium on a winding bruiser, and a charged shot on a winding bruiser: the wind-up is spoiled and no shrug is said;
- a light on a winding bruiser's last point fells it;
- **seeded, the hard row** (the rulings' §2 table: "a light spoiling a grunt's wind-up: 0 (hard)"): an X masher from wave 3 lands 23 lights on winding grunts, 0 spoiled (20 shrugs said, 3 felled);
- **the negative control** (`noShrugForTests`): 16 lights on winding grunts, 14 spoiled.

## Grant (Audio)

`grant-audio-horde-shrug.patch`, sha1 ababa65c94e16c0c224b7f1d1ee92d670b2a8d96, used in my gates only: **Audio is parking its own entry to land with this one (the EP, 2026-12-11), and Audio's replaces it.** It adds `horde_shrug` to `audio/data/horde_cues.json` as a named silence: the light's own damage still makes its hit sound, and the grunt's blow makes its own.

Audio's `horde_sound_check` fails on any horde cue its data doesn't know (its real-match row), so **the grant lands with the patch**. Audio may give the shrug a sound of its own later. The schema already takes any cue name.

## Checks

All on main plus the patch and the Audio grant (records: `gates.txt`):
- **The golden doesn't move:** regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 354 files, 0 errors. Determinism lint ok. Ratchet 334, the same as main.
- **horde_check: 238 checks, 0 failed** (T19's 9 among them).
- Passing as well:
  - horde_gates runs 0 to 12, and its jump row with its negative control;
  - horde_lone_check, horde_build_check and horde_body_check;
  - Audio's horde_sound_check;
  - Controls' horde_refusals_test and target_tap_test.

## The reading (not QA's re-read)

Two sets, each main against the park (`reading.txt`). QA's own re-read comes after GB-019, as ruled.

**1. QA's pads** (QA's pileon_read.gd, a copy, read only). Orb's build data, applied as QA's run.sh does. Medium, alone, 6 seeds.

| Pad | Main: time, body lost | GB-020: time, body lost |
| :--- | :--- | :--- |
| Mixed (the target reader) | 7:54, 29% (26 to 32) | 8:00, 33% (30 to 41) |
| Mash | 5:13, 31% (30 to 33) | 5:17, 42% (40 to 44) |

- **Target 3** (against the mixed pad):
  - **The loss half is in**, now with room: mash loses 42% against the mixed pad's 33%.
  - **The speed half still fails:** the masher is about 34% faster before and after (at most 20% allowed).
  - The shrug costs the masher hit points, not time. Its lights still count toward a grunt's toughness, and a press spoiled by the grunt's blow is replaced 10 ticks later.
  - That is the case Game Design kept the light-pace fallback for, after QA's re-read.
- **The mixed pad** still loses inside 20 to 45% (33% median, worst seed 41%). Twelve fodder take 11.9 s either way (target 1). Heavies spoiled stay at 16%; falls to a heavy go from 39% to 40%.
- **Pack blows landing on the player:** mixed 848 to 953; mash 1,131 to 1,413.

**2. Simulation's horde probe,** main data, its own pads:
- the mash pad: 18% to 34% lost alone; 8% to 17% with two;
- **the light-only medium pad: 37% to 52% lost alone, failing the probe's reading 9 (20 to 45%).** Game Design's ruling makes that pad a reported row ("a player who never uses medium or heavy still clears every wave at Medium"). It still does: 6 of 6, no downs.
- Run times are unchanged (within 3 s).
- The probe isn't in CI. Its reading 9 still bands the light-only pad, so Simulation may want it to read the mixed pad or to report only.

## For the EP

- **Animation:** the shrug pose reads the `horde_shrug` cue: actor the grunt, text `light` or `shot`, source its kind. The grunt stays in phase 3 with its due tick, so its wind-up pose carries on.
  - Today, without the pose, the grunt just keeps winding where it used to reel.
  - It's a Pile-On behaviour change the player sees. Whether it needs the look gate before landing is the EP's call; there's no switch.
- **Game Design's "a blast":** in Pile-On the light blast press fires a bolt and the heavy press fires a charged shot. I read "a charged shot or a blast" as the heavy family. Every shot that counts as a light toward toughness (bolt, arc, shard, lob, mine) is shrugged like a bolt. Game Design can say if an arc or a mine should spoil instead (one line).
