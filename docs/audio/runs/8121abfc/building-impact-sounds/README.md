# A sent body meets a building: the sounds

Audio, re-cut 2026-12-21 on main (walls, projectiles, meet and sends all landed). What plays and why: `docs/audio/building-impact-plan.md`, "As built". **The plan doc is edited directly in the repository (not in the patch): commit it with these.**

## The patches (land together)

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `building-impact-sounds.patch` | `audio/audio_scene.gd`, `audio/audio_cues.gd`, `audio/data/scene_cues.json`, `audio/tools/scene_check.gd` | Audio's |
| `grant-tools-scene-cues-schema.patch` | `tools/schemas/audio-scene-cues.schema.json`: the `body` and `rubble` blocks | **Tools' (a grant)** |

## What it does

- **Through, embed, bounce, glance, stop** on SimMeet's `building_hit`, **by force** (building class, plus 3 dB a doubling of speed, a harder hit a little lower) and **by material** (the class's: house timber and tile, low tower concrete, tall tower steel; the sim has no material). At most 3 bodies a tick, pack bodies 6 dB quieter.
- **One sound a contact:** a body scraping a wall sends `building_hit` every tick; the same body on the same building is heard once until it has let go for 15 ticks (`body.again_ticks`). A crash through or an embed is still heard after lighter ones.
- **Roof:** a send that comes down on a roof. No event says so, so it is read from the bodies (read only).
- **`rubble_land`** (VFX's big slabs): `AudioCues.rubble_land(size, material, weight, x, y)`, **at most 2 landings a tick**, voice cap 3, under the building's own fall. Nothing calls it yet.

With the walls and meet off (main) nothing changes (Orb's state has both on) except that the three new roof and material recipes are warmed.

## For other directors

- **VFX:** call `rubble_land` on the tick a big piece lands; confirm sizes 0 to 2 and the material names.
- **UI:** caption lines for `build.embed` ("[wall smash]") and `build.roof` ("[roof hit]").
- **Simulation / Encounter (a finding, nothing asked):** a send onto a roof emits no event, and a launched flight passes through a roof without stopping. If an event is added, the roof thud can move onto it.

## Gates (2026-12-21)

**Ready to land.** Both patches apply on f3cb4adfe.

- validate 372 files, 0 errors; self-test 10819 of 10819; content screen 0; record-paths 0; 0 CR.
- The 19 audio checks on 74c352658, main with walls and meet on: all pass. In Orb's state: all pass but `horde_sound_check`, whose **ten failing rows fail the same way on an untouched copy** (seven wait on Orb's thud pick, three came with the Pile-On trial rows). `audio_proof_main` failed one length row in two of four runs in Orb's state, a different row each time, on a loaded PC; it passed the other two.
- After the one-sound-a-contact change (on c1a2f9b5f): `scene_check` and `warm_check` pass in both states, with no script errors.

## For Orb to judge (nobody has listened)

1. Does a crash through a tall tower feel as big as "sent straight through"?
2. Is the embed's deep thump clear without being a second slam?
3. Do the bounce, the glance, the stop and the roof thud each register?

The `wav/bodies-meet-buildings.wav` here is the **earlier** cut (before material, roof and slabs). A new take is owed when the PC is quiet.
