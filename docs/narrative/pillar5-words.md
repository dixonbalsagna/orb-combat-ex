# Pillar 5 and the words: what was checked, kept, rewritten or parked

Owner: Narrative and Fighter Identity. 2026-12-18. For the EP's brief on Orb's pillar 5 (18 December; ADR 0014 amendment). **Inside a fight, no fighter's line, name or tip promises a meter, reward or power from destruction, civilians, scrap or cities.** Those ideas come back as campaign events, so lines are **parked, not deleted**: every parked line is kept in its source file or noted here.

Checked: `data/narrative/*`, `data/fighters/*`, `data/combat/finishers.json` and `sigvariants.json`, `ui/data/*`, `docs/narrative/pending/*`, the voice bibles and the planet and home pages. Searched for destruction, ruin, wreck, scrap, civilians, crowd, protect, feed, fuel, collateral, menace, anguish, evacuation, rubble, toll, towns, cities, streets, buildings and their kin.

## 1. Done in my files (a patch is the working tree; ready to commit)

| # | Line or text | Where | Action |
|---|---|---|---|
| 1 | Cyborg: "Scrap metal for the furnace and fresh protein for the gut, best two-for-one deal in town!" (mc.257) | `live_barks.json` finisher_landed | **Parked for the campaign** (moved to `excluded_lines`; still in `voice-lab/mid-combat-lines.md`). It promised power from scrap |
| 2 | Cyborg claim line: "Lots of wreckage out here. Free fuel!" | `opponent_grounds.json`, `opponent-grounds.md` | **Rewritten:** "Lots of wreckage out here. My kind of ground!" |
| 3 | Protagonist claim line: "Keep it over the water. Nobody's roof breaks!" and its `why` | the same | **Rewritten:** "Keep it over the water. More room to swing!" (the old line promised he leads fights away from towns) |
| 4 | Cyborg home line: "Smells like old steel. My favourite kind of lunch!" | `planet-and-homes.md` | **Rewritten:** "Smells like old steel. Smells like home!" |
| 5 | Nudge lines NL-16 to NL-19 (scrap into the grille, steel into the furnace, rust to burn) | `nudge-lines.md` | **Rewritten** to notice what is ahead and dare the opponent to reach it |
| 6 | Nudge lines NL-25 to NL-28 and the "components and labs" section | `nudge-lines.md` | **Parked for the campaign** (they promised parts, which is power) |
| 7 | Nine fight-start lines about cities and where the fight goes: intro.002, .003, .009, .030, .039, .040, .055, .056, .061 (for example "Nice skyline. Shame about it.", "Let's keep it off the streets, okay?") | `pending/intro_lines.json` | **Parked for the campaign** (each carries a `parked` mark; the file is not live) |
| 8 | The Protagonist's in-fight concern for people ("That tower's full of people! Fight me over here!") | `voice-bibles.md` section 1, rule 2 | **Parked for the campaign;** new section 12 says so |
| 9 | The witnessed branch's reasons (witnessing harm, collateral) | `anguish-branches.md` | **Marked superseded in part;** its cards can stay as looks |

Checks after the edits: the live-bark lint (354 lines, 0 failing), the data validator (0 errors) and the lint on every rewritten line (0 failing). No sim or UI file was touched.

## 2. The Witness branch: name and description

It has **no player-facing words in `ui/data` today.** Its label lives in the design pages as a working name. Now that it fills from the blows he guards ("standing firm", Game Design's rulings 12-18 section 1), "Witness" no longer says what it is. **Proposal (Orb to pick):**

| | Keep the id | Player-facing name | Description |
|---|---|---|---|
| The branch that fills from guarded blows | `witness` | **Stand** | "You hold your ground. Every blow you guard feeds the form that follows." |
| The branch that fills from meeting a stronger opponent | `trial` | **Trial** (unchanged) | "You meet a stronger opponent, and rising to them feeds the form that follows." |

The cold-quiet look can stay: a fighter who stands firm going still reads true. The id never shows, so no data changes. **Owner:** Game Design's `data/fighters/PROTAGONIST/forms.json` notes (the `_branches` and `_perMass` texts still describe people and wrecks), and UI for the label whenever it is first shown.

## 3. Not mine: owner and suggestion

| Text | Where | Owner | Suggestion |
|---|---|---|---|
| Meter words MENACE, ANGUISH (and HUNGER, PRIDE, RESPECT) | `ui/data/terms.json` `meter` | UI, Game Design | Game Design's rulings already take menace and anguish off the HUD; take their words with them. Keep PRIDE, RESPECT and HUNGER only if a meter still reads them |
| "STRUCTURES LOST", "CRATERS", "Buildings lost: n" | `terms.json` damage chip, match-over card | UI | **Keep.** A plain tally of places, never a reward or a meter (Legal's RL-387 reading) |
| Finisher note: "Villain (care -0.8, feeds on collateral)" and "wreckage goes in, sandwiches come out" | `data/combat/finishers.json` | Combat | Internal notes, not player text; reword the first. The portal's wreckage is a look, not a feed |
| Variant note: "every person killed is on the firer's account" | `data/combat/sigvariants.json` `proposed/village` | Combat | Stale against RL-257 (nobody dies); retire |
| Campaign cards and endings that count "people gone" | `pending/run_lines.json` endings 1 to 3 | Narrative (parked, not live) | They predate Orb's no-deaths ruling of 7 November; they stay parked and are not for a fight |
| "He's already in the streets of {place}", "Cross the ruins of {place}" and the rest of the offer cards | `pending/run_lines.json` | Narrative | **Keep:** campaign cards between fights |
| Rival claim line: "Up here, everyone can see you lose." | `opponent_grounds.json` | Narrative | **Keep.** A voice habit, not a meter, unless Game Design says Pride reads a crowd (then park) |

## 4. Kept on purpose

- The Cyborg's hunger for **fighters** (comic: "First bite goes to me!", "fuel you've got packed in there"). Fighters are not destruction, civilians, scrap or cities.
- Lines that name scenery as a place (a street, a skyline, rubble, "these city walls") without promising anything from it. Destruction still happens and still looks big (pillar 4); the director no longer goes looking for it.
- The Rival's taunt "Fly straight through the skyline and take that building down with you!" is a threat about what the blow does, not a goal. Keep.

## 5. Needs

- **Orb:** the Witness branch's player-facing name (Stand, or your own).
- **Game Design:** whether the Rival's Pride still reads a crowd; the forms.json notes.
- **UI:** the meter words, and the Witness branch's label when it first shows.
- **Combat:** the two finisher and variant notes.
