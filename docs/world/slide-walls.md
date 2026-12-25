# A slide meets buildings (World, 2026-12-25)

Owner: World and Environment. Orb: "I want to see the building destruction." Until now only a body in the air met a building, and both it and a slide run on a line the town's houses stand behind.

## The rule
With the walls on (the meeting, `S.meetOn`), each tick of a skid or tumble is swept as a flight's is (`WorldBrunt.slideMeet`, called by `WorldContact.stepFighter` before the trench is cut) and judged by the flight's own rule (`SimMeet.meet`), on the slide's ground speed. With the walls off nothing changes.

**The front row (`brunt.json reachBH`: 0 off in the data; the walls-meeting trial switch sets 3, so Orb's copy has it).** A body on the line, flying or sliding, also meets a house standing behind the line whose near face is within `reachBH` body heights: it breaks as they pass in front of it on screen. The body and the trench stay on the line. The front row stands 2.2 to 3 bh back and the next street 16, so 3 reaches the first and never the second. A barred landmark behind the line is passed, not met.

**A Pile-On pack body** breaks a front-row building or leaves it alone, never wears it, at any tier: only when a player sent it, at 900 u/s or more into the face (`WorldBrunt.houseBreakSpeed`), and the meeting would put it through. A plain fall, a landing or a light pop passes in front. Walls standing on the line are met as before.

**One bounce.** A body that has come off a front-row house meets, for the rest of that send, only a front-row house it would go through, so it can't rattle between two of them.

| Slider's speed (into the face) | House | Low tower | Tall tower |
| :--- | :--- | :--- | :--- |
| Through | 900 or more: it falls | about 2,000: it falls | about 3,500: it falls |
| Held at the face (embed) | never | 1,500 to 2,000 | about 2,450 to 3,500 |
| Stopped at the face | under 900 | under 1,500 | under about 2,450 |

The numbers come from `power.json` (speedUnit 900, masses 1, 5, 15) and `meet.json`; they are the flight's, not new ones. A building already hurt takes less. A tower broken at its foot comes down, as it does when a flying body goes through there: a slider cannot take a piece off the top.

- **Through:** they slide on with `throughMul` of their speed. A fallen building's rubble is under them.
- **Bounce, glance or stop:** the slide ends at the face. A flight comes back off it; on the ground they don't.
- **A barred landmark on the line** (c09): they stop against it as against a wall of ground; it takes nothing.

**In a town** (18 throws into streets at 1,200 to 3,000 u/s, staged): 26 buildings come down against 6 without the reach, 6 throws are stopped by a house, and the middle slide is 8.8 bh against 11.9.

## The juggle (Pile-On), `juggle-reach.patch`
A juggled body is a pack body, so the rule above holds: `SimMeet.decide` is asked before the meeting is taken, with the speed into the face it would meet (a swung line turns the faces). A lighter send, or one that would only glance, passes in front, so no wall behind the line stops a juggle. Walls standing on the line are met as they were.

## Cues (no new event, no hash row)
`building_hit` (text `through`, `embed`, `bounce`, `glance` or `stop`; `b`, `x`, `y`, `z`, `side`, `spd`, `spdOut`), then on the same tick the pieces: `floor_hit` (the lowest floor and how many), `floors_fall`, `building_stage`, `building_fall` (a collapse and its heap). For a front-row house, `z` is the body's (on the line); the building's own depth is its record's.

## Not covered
- A player walking or flying by hand touches only what stands on the line, which is few buildings and differs by planet and size (on the big size, planet 4 has about 40 and planets 7 and 9 none, as Simulation counts them).
- The planner's and the camera's look ahead (`WorldContact.journey`, `journeyControl`) read no buildings, so they see a longer slide than will play.
- A body moved by the director's own moves (a rush, a throw in hand) is not a send; this does not touch it.

## Checks
`sim/world/tools/slide_walls_check.gd`, and `juggle_reach_check.gd` with the juggle patch (each with `--negative-control`).
