# NP slice C, part 2b: beams in Pile-On

Encounter, 20 December, the lead build for milestone NP items 3 to 7: Game Design's `docs/design/rulings-2026-12-20.md` §5, its beams. It applies on today's main, where the charge and ceiling parks have landed. The switch is `horde.json` `beams.enabled`, off on main and in Orb's state today. It needs the beam in space (`DirBeamSpace`), which is on in Orb's state and off on main's data. Without it the refusal stays. With the switch off nothing changes.

## What it does

- **RB and the right stick fire the beam in Pile-On, as in a fight:** snap or hold, aimed where the stick points. The stick's `horde_sig` refusal goes (`sim/director/stick.gd`). The price is the fight's, the stage's ki paid at its fire.
- **The column touches every pack body on its line** (`DirHorde.beamTouch`, from `DirBeamSpace.touch`). Each body is touched once, when the front has passed it and it's inside the column.
  - A touch is a pack blow of `beams.worthPerStage` (2) × the beam's stage: 2 at stage 1, up to 12 at stage 6. It goes through any guard, cue `beam_touch` "hit".
  - A body it doesn't break reels, as from a heavy. A body it breaks is sent along the beam's line at a heavy send's speed and broken, so it can be juggled. With the juggle off it takes the heavy fall.
  - A speedster may step out of it by the computer's own draw (`beam.space.stepOut`, its level's dashOut), as in a fight. Fodder and bruisers don't.
  - **It never touches a player,** so a partner standing in the line is safe (the friend rule). The pack has no beam, so nothing struggles with it.
  - It carves and breaks the world as in a fight (`DirBeam`).
- **A pack blow that lands spoils the beam's charge** before it fires (`DirStick.holdHit`, at the seat's flinch). The ki isn't spent.
- **The column near the shooter.** The beam is a stream of segments, and its first points fly past a body standing within a couple of body heights before the column fills in. So a body counts as inside when it's near the stream's chain, or near the beam's straight line up to its front. Without that, the body nearest the shooter was never touched. A fight's beam in space has the same gap, but there the rival is rarely that close. Simulation may want to look at `SimBeamSeg.dist` near the origin.
- **The signature** is the beam at its top stage (beam-physics.md), so it comes with the stick's beam at its own price. The face signature press is still refused in Pile-On (`horde_sig`, in `DirHorde.takes`); see below.

## The patches

Apply in this order:

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-c-beams.patch` | `sim/director/horde.gd`, `sim/director/stick.gd`, `sim/director/beam_space.gd`; `sim/director/tools/horde_check.gd` (T46) | Encounter's |
| `grant-horde-data.patch` | `data/fight/horde.json`: the `beams` block (`enabled` false, `worthPerStage` 2) and its note | Encounter's file in practice; the number is Game Design's first value, Combat's to set |
| `grant-tools-horde-schema.patch` | `tools/schemas/fight-horde.schema.json`: `beams` | **Tools' (a grant)** |

## For the EP to route

- **Game Design:** should the face signature press also fire the top-stage beam in Pile-On, or stay refused, with the stick's beam held to its top as the way to the signature?
- **Controls:** check that nothing in the input layer stops the RB layer in Pile-On (§5), and give the move guide and hints the beam's line.
- **Simulation:** the stream's near-origin gap above, as a note.
- **Performance:** frame time with a stage-6 beam in a city crowd (§6).

## The rows (horde_check T46, with the beam in space on)

- **Off (the control):** RB with the stick in Pile-On is refused (`stick_refused` `horde_sig`).
- **On:** a stage-2 beam down a row of three bodies, the partner standing in the line past them. Each body spent 4, three touches in all, and the partner's health is untouched.
- A body the beam breaks is broken and sent along the beam's line (its send's direction against the line: 1.0000).
- A pack blow that lands spoils a beam's charge (`stick_refused` beam "taken"), and no ki is spent.
- RB with the stick, held 16 ticks and let go, fires a beam in Pile-On (`beam_fire`).

## Gates

Gated on 166652fa3: 349281e6c with the charge and ceiling parks, which then landed unchanged in 3ce1cd569. On today's main, f39a51b23, the three apply clean and give the gated files byte for byte.
- `git apply`: clean. 0 CR bytes. No leaked paths.
- **The switch off changes nothing.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean main, line for line, on main's data and in Orb's state (where the beam in space is on), with no script errors.
- horde_check `--only=t39,t40,t41,t43,t44,t45,t46`: 27 checks, 0 failed on main's data; 28, 0 failed in Orb's state (`--trial`).
- The full horde_check: 447 checks, 0 failed on main's data; 449, 0 failed in Orb's state.
- The data job: 43 steps, 0 failed.
