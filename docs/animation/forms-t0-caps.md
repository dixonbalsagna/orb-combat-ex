# Body transformations: what the code says, and the caps (T0, draft)

Owner: Animation. 19 December 2026. For the EP to pass to Art, Rendering, Performance and Camera. Answers `docs/ep/proposals/glow-and-transformations-plan.md` part 2. Nothing here changes the game.

## Sections 2.1 and 2.2: confirmed, with two corrections

**Confirmed.** 27 bones. A body is 27 parts from a table (`anim_rig.gd` `_parts`), each a tube fixed to one bone (the head carries two: head and hair; the root carries none). A pose is bone turns. Every fighter has the same shape: the mesh is built from the colours alone. Hair is one fixed part. The sim never reads the body. A form that keeps the bones keeps every pose, joint limit, ragdoll motion and every reach the fight uses.

**Correction 1: the drawn contact does read a width.** The strike drawing stops the hand or foot at the defender's skin: `data/anim/sockets.json` `regions.*.surface` (3.0 to 6.5 units) out from the bone. A wider defender needs that depth scaled with it, or blows sink into them (about 1 unit at the chest at +15%). Render only; the sim's hit is unchanged.

**Correction 2: the outline's shapes are written down as numbers.** `AnimCapsules.SPEC` holds each part's half-width for the aura and outline shader, the glow and VFX's copies. They must take the form's scale, or the aura and the copies keep the old body.

So 2.2's rule stands for bones. Widths need those two numbers to follow them. Both are small.

**One more thing for T1.** Built bodies are cached by colour only (`mesh_for`, six kept). The key has to include the shape.

## Where a wider body makes strikes pass through itself

Read on every key pose of every strike (522 poses), limbs against the body as the capsule table draws them. The table is generous (244 poses already overlap by more than 1.5 units today, mostly hands held against the chest), so read the **new** ones and how much deeper any pose gets. The body is 85 units tall.

| Widened | Poses newly overlapping | Deepest increase (units) |
| :--- | ---: | ---: |
| torso +20% only | 46 | 2.1 |
| arms +20% only | 26 | 1.3 |
| legs +20% only | 2 | 1.3 |
| all +5% | 20 | 0.7 |
| all +10% | 31 | 1.4 |
| all +15% | 52 | 2.1 |
| all +20% | 97 | 2.7 |
| torso +15%, arms +10%, legs +10% | 43 | 1.9 |

The torso drives it: nearly all of it is a forearm or hand against the chest (guards and chambers: jab, spinning and swinging elbows, palm heel, the dropping elbow). Legs hardly matter. At the Pile-On camera (a fighter about 100 pixels tall) 2 units is about 2 pixels.

## The caps (first numbers, to be argued)

| What | Cap | Why |
| :--- | :--- | :--- |
| Torso (chest, waist, shoulders: width and depth) | **+15%** | +20% doubles the new overlaps |
| Arms, legs (thickness) | **+20%** | arms add little, legs almost nothing |
| Head | unchanged | Art's rule |
| Bones (lengths, count) | unchanged | the whole rule |
| Hair, top | **18 units above the crown** (about a fifth of body height) | Camera to confirm the headroom; the stance badge above the head is off today |
| Hair, sides and back | 10 units from the head's centre to the side, 16 behind; nothing forward of the brow | the face and the arms stay readable |
| Hair, parts and triangles | up to 4 parts on the head bone, +400 triangles | |
| Pieces | each on one bone, within 6 units of that part's skin, nothing past the end of a limb | a piece never adds reach, to the eye either |
| Triangles a form may add, all told | **+1,000** at the top form (a body is about 2,500 now) | Performance to confirm |
| Built bodies kept | **12** (6 today), about 4 MB | two fighters at four forms and the Pile-On's pack; every form built before the match, none during it |

## Then T1

Hair and girth only, one fighter, three forms, swapped on the transformation's break beat (`data/anim/forms.json`), as a moving page like the wind-up one. The plan and the EP hold hair changes for the team's four until Orb answers, so T1 uses a fighter in the player's own colours, not a team fighter's.

## Not checked

- The overlap read is of key poses, not of the frames between them, and uses the capsule table, not the drawn mesh.
- No body was built at a new width: the figures are geometry, not pictures. T1 makes the pictures.
