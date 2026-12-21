# The partner inset's Pile-On cues (np-inset-cues)

Encounter, 20 December. Camera's asks for the partner inset (`docs/camera/partner-inset-plan.md`, "Asks"; Game Design's rulings of 20 December, §8). Cues only: no gameplay state changes, and no gameplay hash moves.

## What it does

- **`horde_break` says who broke the body and with what.** `attacker` is the seat (already there). `cause` is new:
  - "blow": `stage` is the blow's charge level, 0 for a tap, 1 to 3;
  - "beam": `stage` is the beam's stage;
  - "signature": a beam at the top stage its fighter's ladder allows (sig-off-face's signature);
  - "shot": `stage` is 1, or 2 for a charged shot.
- **A seat's blow that lands on a body says so:** `horde_blow` "land". Its fields:
  - `actor` and `attacker`: the seat;
  - `source`: the body's keys;
  - `stage`: the blow's charge level (0 to 3);
  - `weight`: light, medium or heavy;
  - `cause`: "guard" when a bruiser's guard took it.

  It's sent on a standing body and on a juggled one. On a standing body it comes after the flurry's "half", because the views' lighter hit reads back from that cue to the blow's damage event.
- **A juggled body's wall rebound and a ladder through a building:** no cue of Encounter's. With the meet on, Simulation's projectiles park sends one `building_hit` per meet, a juggled body's included: outcome "bounce" off a face, "through" for a crash through. World's brunt-meet-flight brings a launched body's ladder under the same meet. With the meet off, as on main today, a juggled body's rebound sends nothing. That would be a one-line cue in `sim/core/juggle.gd`, a Simulation grant, if Camera wants it before the meet is on.

## Where the new cue reaches

- **Net's per-tick digest** (`NetSession.outDigest`) hashes a cue's actor, kind, text and source, so the new `horde_blow` "land" cue enters it. Both peers compute it the same way, so it's no desync, and no recorded digest exists. The new fields (`cause`, `stage`, `weight`) are a cue's own and aren't hashed anywhere.
- **The golden recipes** hash fx events too, but none of them plays Pile-On.
- **Audio:** `horde_sound_check` requires every Pile-On cue the sim sends to be in Audio's data, so "land" gets a named silence in `audio/data/horde_cues.json` (Audio's grant, `needs-audio.patch`). The blow's own hit is its sound.

## The check

`horde_check` gains T48 (part c, by `tools/horde-split.mjs`):
- `horde_break`'s attacker, cause and stage, for a blow at levels 0, 1 and 3, a beam, a signature and a shot;
- a landed blow's cue for B held 1, 14 and 50 ticks (levels 0, 1, 3) and the stick held 30 (level 2), at full power;
- a seeded two-seat run (seed 5, 30 s, the charge and the juggle on): every landed blow's and every break's cue in range, and no more landing cues than seat hits on bodies.

## The patch

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-inset-cues.patch` | `sim/director/horde.gd`, `sim/director/tools/horde_check.gd` | Encounter's |
| `needs-audio.patch` | `audio/data/horde_cues.json`: `horde_blow` "land", a named silence | **Audio's (a grant)** |

Built on bfa6a8af5; both apply on c108f888f (today's main, with np-flurry-break landed).

## Gates

On bfa6a8af5 with both patches, against the same commit clean, in all three Pile-On states:
- **Main's data:**
  - horde_check: 456 checks, 0 failed;
  - the 12 AI matches: 0 of 12 differ;
  - the data job: 47 steps, 0 failed;
  - the checks that read Pile-On cues, all clean: VFX's effects_check, Rendering's cue_check, Animation's anim_check, Netcode's moments_check, and Audio's horde_sound_check (1 failed without the named silence, 0 with it). Audio's cue_sweep and coop_check pass with the grant.
- **Orb's state as CI builds it** (the six off), CI's three parts: 176, 95 and 189 checks, 0 failed (490, 584 and 1,086 s). The 12 AI matches: 0 of 12 differ.
- **The six on:** 176, 95 and 189 checks, 0 failed (385, 609 and 1,038 s).
- T48: 4 checks in main's data, part of part c in the other two.
- 0 CR bytes.
