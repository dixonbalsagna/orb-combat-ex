# NP's trial rows: Game Design's 12-20 switches for Orb's build

Encounter, 20 December, for Tools' trial row set (`tools/trial-switches.json`). Game Design's `docs/design/rulings-2026-12-20.md` §6 turns all of these on together in Orb's next pre-alpha build. Each is off on main. Every one is a `true` at a path in `data/fight/horde.json`.

## The rows

| Row (suggested id) | Path in `data/fight/horde.json` | What Orb gets | Needs, in Orb's build |
| :--- | :--- | :--- | :--- |
| `pile_tough` | `toughByWave.enabled` | §1: the pack takes more hits to beat, more each wave, and bruisers guard from wave 3 | nothing else |
| `pile_juggle` | `juggle.enabled` | §2 and §3's sends: a beaten enemy breaks open for both players to juggle, then the slam, the ground window, the juggle's ceiling (`juggle.ceilingBh`, no switch of its own), and slam presses that always slam | `fall_flight` (already a trial row), so a broken enemy's place refills while it's juggled. Without it the place waits until the enemy is down |
| `pile_knock` | `knock.enabled` | §3: blows that don't beat an enemy knock it along their line, and in the air it keeps its height | nothing else |
| `pile_host_waves` | `play.hostWaves` | §4: the host picks 1 to 12 waves (default 6) | Netcode's `"waves"` in the hello and the match key, and UI's Waves row and join check, for the host's choice to reach a joiner. Solo works on its own. Note that the default is 6 waves where today's run plays 8, so turning this on alone shortens Orb's run |
| `pile_charge` | `charge.enabled` | §5: hold B or a right-stick strike to charge, up the fight's ladder | the stick's ladder (`data/director/stick.json` `strikeStages.enabled`, already on in main's data) |
| `pile_beams` | `beams.enabled` | §5: RB and the right stick fire the beam in Pile-On, hitting every enemy on its line and never a partner | `beam_trial` (the beam in space, `beamPlays.space.enabled`, already a trial row); without it the beam stays refused. `beam_segments` (the stream, already a trial row) is fine with it |
| `pile_energy` | `energyOnFall.enabled` | §5: energy for a knock-out (fodder 2, others 4), and a slam pays 2 more (`slamBonus`, already in the data) | nothing else; the slam's extra needs `pile_juggle` |

## Together

- All seven go on together (§6), so nothing in them depends on another being off.
- `pile_juggle` changes what `pile_charge` and `pile_beams` do to a beaten enemy: it breaks open and flies instead of falling. Each still works without it.
- `horde_check`'s rows for these (T36 to T46) each turn on the switches they need themselves. With all seven on in Orb's state, the older rows run with them too, so a full `horde_check --trial` after the rows go in is the check. Encounter can run it on Tools' cut and fix any row that assumed a switch off.
- QA's read (§6) and Orb's play follow the build.
