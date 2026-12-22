# Which bark situations really happen in a match

Narrative, 2026-12-21, on the EP's brief (Orb, 21 December: "Some combat situations were things I don't imagine happening in the game, I think there were voice lines for being stuck in rubble or wedged in a wall or something, I just want to make sure our costs are for real combat dynamics that players will actually encounter during a match."). Paper only. The lines are AI drafts (Claude), rewritten by Gemini and approved by Orb on 30 October; this page counts them and the matches, and writes none.

## 1. What was counted, and what was only read

- **Counted.** The 16 live beats, from the barks the emitter really said in seeded AI-against-AI matches (`bark_reads_check`, Director's runs): 30 matches (`docs/director/runs/709d896c/medium-perfect/bk8/probe/seeds-1-10.txt`, about 6 minutes each) and two 8-match sets (`docs/director/runs/b16fc0a3e/w12-hold-to-go/rest/bark_reads.txt`, 9 December, and `709d896c/.../bk8/main`). **The three sets agree on every beat's order.** These are barks *after* the emitter's limits (a fighter speaks at most every 8 s, four a minute, a beat is held off 12 s), so a "per match" count is what the player hears, not what fires.
- **Read, not counted.** Every other line family. I read the event it needs in `sim/core/fx.gd` and the design docs, and say so. The run the EP can ask Encounter or QA for is listed in section 4.
- **Words.** *Common*: heard in most matches, once or more. *Uncommon*: heard in about one match in three to two in three. *Rare*: fewer than one in three. *Never*: about one match in thirty or fewer.

## 2. The 16 live beats against the matches

354 lines are loaded (`data/narrative/live_barks.json`); a match has about 33 barks. The lines each beat holds, and the share of what a player actually hears:

| Beat | Lines | Share of the 354 | Barks per match | Share of barks heard | Matches that hear one | Verdict |
| :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| `guard_caught` (a perfect block) | 31 | 8.8% | 7.0 | 21.5% | 30 of 30 | **Common** |
| `low_health_swing` | 16 | 4.5% | 4.3 | 13.2% | 30 of 30 | **Common** |
| `taunt_start` | 18 | 5.1% | 4.2 | 12.8% | 29 of 30 | **Common** |
| `launch_given` | 30 | 8.5% | 3.8 | 11.8% | 30 of 30 | **Common** |
| `heavy_taken` | 32 | 9.0% | 3.3 | 10.1% | 30 of 30 | **Common** |
| `flurry_taken` | 24 | 6.8% | 3.0 | 9.1% | 28 of 30 | **Common** |
| `absorb_signature` | 16 | 4.5% | 1.9 | 5.8% | 26 of 30 | Common |
| `heavy_landed` | 29 | 8.2% | 1.8 | 5.4% | 23 of 30 | Common |
| `first_blow` | 26 | 7.3% | 0.7 to 1.0 | 2.3% | 22 of 30 (every match in the other two sets) | Once a match |
| `missed` | 31 | 8.8% | 0.6 | 1.9% | 16 of 30 | Uncommon |
| `after_chain` | 16 | 4.5% | 0.6 | 1.8% | 14 of 30 | Uncommon |
| `last_stand_ready` | 16 | 4.5% | 0.4 | 1.1% | 11 of 30 | Rare |
| `finisher_survived` | 17 | 4.8% | 0.4 | 1.1% | 8 of 30 | Rare |
| `finisher_landed` | 15 | 4.2% | 0.3 | 0.9% | 9 of 30 | Rare |
| `exchange_break` | 16 | 4.5% | 0.3 | 0.9% | 8 of 30 | Rare |
| **`stuck`** (wedged in a building) | **21** | **5.9%** | **0.03** | **0.1%** | **1 of 30** (1 of 8 in one set, 0 of 8 in another) | **Never** |

**What this says.**
- Eight beats carry **90% of everything a player hears** and hold 55% of the lines. Of those, `guard_caught`, `launch_given`, `heavy_taken` and `flurry_taken` plus `taunt_start` and `low_health_swing` are heard three to seven times a match, so a poor line there is heard again and again. **These are where the writing goes first** (the warm-up's Round 1 takes four of them).
- Six beats (`after_chain`, `last_stand_ready`, `finisher_landed`, `finisher_survived`, `exchange_break`, `missed`) hold **111 lines (31%)**, and each is heard under once a match (2.6 a match between all six). Their lines stay as they are. They are the last to be refined.
- **`stuck` is the one Orb meant.** The `lodge` event it listens to is real (a launched body ends inside the last building of its chain, `data/biomes/brunt.json`, World), but it fires about once in thirty matches because AI fights stay off the city, and **the body is held 0.5 to 0.9 seconds**. The lines promise a longer scene ("Hang on, the bricks got me! ...Alright, I'm loose!"; the Cyborg's doorway; the Empress's chimney), and the brawl's wedged-in-a-chimney, window-frame and doorway situations have no place in the game at all.

## 3. The cut

| Cut | Lines saved | Notes |
| :--- | ---: | :--- |
| `stuck`: Protagonist 7, Rival 7, Cyborg 4, Empress 3 | **21 of 354 (5.9%)** | Move to `excluded_lines` with the reason "never fires in play" (the way pillar 5's mc.257 went), and turn the beat off in data. The sim's `lodge` stays; only the bark goes |
| The old CSV drafts' `collateral` lines (anti_hero 12, cyborg 12, empress 13, protagonist 13) and `evacuation-barks.md` | 50 drafts | City damage is not part of a fight (pillar 5, Orb 18 December). They wait for the campaign events that bring it back |
| Any new line for the brawl's chimney, window frame, doorway or "wedged" situations | all | Not written |

**What `stuck` could become.** A launched body held at a wall or going through a building face is a real dynamic (Orb, 20 December: hard hits bounce off or crash through buildings by force), with its own events (`wall_slam`, `building_hit`, `lodge`). A "just went through a wall" beat could replace `stuck`, **after** the run in section 4 shows how often it happens in a match. I will not write it before then.

## 4. The other line families, read against the events

Not counted. Each row says the event, and my reading.

| Family (where the lines live) | Event that fires it | Reading |
| :--- | :--- | :--- |
| Intro and staredown (`staredown-last-stand.csv`, `intro_lines.json`, 64 parked lines) | `intro_*`, `staredown_start`: every match | **Common**, once |
| Win and loss lines | `ko`, `decisive`: every match | **Common**, once |
| Taunts, replies and "ignored" lines (`taunt-system.md`, `taunts-draft.csv`) | `taunt_start` is **live** (4.2 a match); replies need a taunt and an answer | Common for the taunt. The reply and the ignore depend on Controls' taunt work, which is not wired (`docs/controls/dpad-taunts.md`). **Ask the EP** |
| Brink bark (`brink-lines.md`, 12 drafts) | `brink_enter`, every ~20 s while it lasts | **Common, to confirm**: the brink opens in a match, with 4 to 179 blows landed after it (`docs/director/bark-reads.md`). Paper only |
| Nudge lines (`nudge-lines.md`) | the course turn | Unknown; rare in a 1v1. Counted in the run below |
| Transformation, and the waiting-game lines (`waiting-lines.md`, `waiting-game-lines.md`) | `transform`, `transform_ready`, `form_*` | Needs a count: AI matches may not use forms |
| Collateral and evacuation (`evacuation-barks.md`, the CSVs' `collateral`) | `evacuate`, `collateral_state` | **Never in a fight** (pillar 5). Parked |
| "Thoughts" (58 lines in the CSVs) | none | **No event exists.** Old drafts |
| Horde words (`horde-words.md`) | wave events | Common in Pile-On; those are banners, not barks |

**Situations that fire in a match and have no line at all.** From `sim/core/fx.gd`, the events with no beat: **beam struggle and clash** (`struggle_press`, `shot_clash`, `clash_draw`), **parry**, **ricochet**, **ambush**, **ko** as a last word, **drop_land** (a fall), and in Pile-On the juggle, the slam and the wave. I have no count for any of them.

### The run to ask for

For about 30 seeded AI-against-AI matches at the settings Orb plays, count per match and the share of matches with at least one: `lodge`, `wall_slam`, `building_hit` by a launched body, `struggle_press`, `shot_clash`, `clash_draw`, `parry`, `ricochet`, `ambush`, `transform`, `form_*`, `brink_enter`, `last_stand_ready`, `finisher_start`, `ko`, `juggled`, `slam`, `evacuate`. Plus, in the same run, why `first_blow` was heard in only 22 of 30 matches in one set although it is once a match at chance 1.0 (the other two sets hear it every time). With that the rest of this table becomes a count.

## 5. What this changes

1. The cut in section 3 (21 lines), once the EP agrees.
2. The next lines go to `guard_caught`, `launch_given`, `heavy_taken`, `flurry_taken`, then `taunt_start` and `low_health_swing`: the beats Orb hears most. The warm-up uses them.
3. Nothing written for a beat under one a match until the common ones pass the warm-up.
4. A written line is a cost only when a player hears it. A new beat is added when the run shows it fires.

## 6. Moments Orb plays now, with no lines (the audit adds as well as cuts)

Added 2026-12-21 at the stand-in's request. The sixteen beats above were written in October for a one-on-one. What Orb plays now is Pile-On and the LAN co-op copy, and its biggest moments have no beat. These are the situations to write for first, **after** the run in section 4 counts them. Status is from `sim/core/fx.gd`, the NP slice plans and `docs/ep/proposals/coop-setups-and-ranged-feel.md`.

| Moment | What fires it | Speaker | Status |
| :--- | :--- | :--- | :--- |
| **A juggle catch** (hitting a body again in the air) | `juggled` | the one who catches it | Built in Pile-On (slice B, Encounter); counts in the run |
| **A slam** (driving a body into the ground) | `slam` | the slammer; the one slammed | Built in Pile-On; counts in the run |
| **A body through a building** | `building_hit`, `building_stage`, `building_fall`, `floors_fall` from a launched body; `lodge` at the end | the launcher; the one thrown | Built (World's brunt; Orb, 20 December: hard hits bounce off or crash through by force). It replaces the cut `stuck` beat |
| **A pass to a partner** (one player launches a body for the other to finish) | no event of its own: a `launch` followed by the other player's blow on the same flying body | the one who passed; the one who finished | A proposal (`coop-setups-and-ranged-feel.md`); needs an event first |
| **Crossed beams** (two partners' beams on one body) | `beam_outcome` with two beams | both | A proposal (Orb: "YES cross the beams"); needs an event first |
| A wave starts, a wave is cleared, a partner is knocked out | Pile-On wave events, `ko` | either | Banners exist (`horde-words.md`); no spoken line |

**For the Voice Lines Director.** The first two rows are the ones to write for now: they exist, Orb is playing them, and they are in the matches the run will count. The last three need the run to say they fire, or an event first.
