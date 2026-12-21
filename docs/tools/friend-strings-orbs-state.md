# Strings the friend copy's Orb's-state rows turn on, against the last cleared set (Tools, 2026-12-21; Legal RL-471 (1))

"The last cleared set" = Legal's rows up to RL-448 and the later string rows (RL-380, RL-413, RL-431, RL-432, RL-434, RL-435, RL-440 to RL-442, RL-445 to RL-448). Method: for each of the 12 rows added to the friend list (`friend-orbs-state`), the player-visible text the build shows only when that row is on (the `needs` lines of `ui/data/mode_pages.json`, the captions and prompts the host's cues raise, the aura card), matched to the row of Legal's log that names its park. Read from `ui/data/*.json` on 78a50b228; nothing was run. Where a row is quoted by its park's name, I checked the string is in that park's patch.

## Strings the 12 rows turn on, and the row that cleared each

| Row (switch) | Strings | Cleared by |
| :-- | :-- | :-- |
| `pile_juggle` | page lines: "Hit them. A beaten one goes flying: a light blow pops it up, a heavy blow sends it far."; "Catch a body you sent flying and hit it again. Press the big blow, or strike down, to slam it to the ground." (keys form too); hints in the fight: "Hit it again while it's in the air.", "Slam it: the big blow, or strike down." (keys: "Slam it: {signature}, or strike down."); captions "Slam", "Broken open" | RL-435 (page, move-guide and fight hints, `docs/ui/pending/pile-hints`), RL-440 (captions) |
| `pile_charge` | "Hold the strike stick, or the big blow, to charge it: the longer the hold, the harder it sends. A hit on you spoils the charge." (keys form too); hint "Hold the big blow or strike stick: charge." (keys: "Hold {signature} or {strike}: charge."); caption "{name}: charge lost" | RL-442, RL-435, RL-441 |
| `pile_beams` | "Hold Energy and flick the strike stick for a blast. Push and hold it to charge a beam, then let go. The longer the hold, the bigger the beam. A beam costs Charge and never hits your partner." (keys form too); hint "Energy + strike stick: beam." (keys: "{mode} + {strike}: beam.") | RL-442, RL-435 |
| `pile_host_waves` | "Waves" (the host's row), "Waves cleared: {n} of {total}", the page line "Pile-On: waves of weaker fighters, alone or with a friend. Clear the last wave to win." | RL-434, RL-435 (the page line) |
| `aura_pick` | the aura card: "Your aura", "Random", "Undo", "Done", "Save this look", "Cancel", "All 8 are full. Pick one to replace.", "Saved looks", "Pattern", "Color", "Fighter's own", the pattern names (Sparks, Plasma waves, Cloud and rain, Strands), the color names (Original, Blue, Gold, Green, Purple, Rainbow), and the two preview lines "In a fight your aura shows when you charge or attack." / "Rough preview. In a fight your aura shows when you charge or attack." | RL-431 (the card's words, with Narrative's changes), RL-432 ("Rainbow") |
| `pile_tough`, `pile_knock`, `pile_energy` | none of their own (they change what the bodies do; the captions they raise, "{name}: wearing down", "Attack from behind", "{name}: down", "{name}: back up", were cleared before) | RL-380 |
| `see_through`, `building_collapse`, `crater_bands`, `heap_records` | none (pictures only) | no string |

**So the 12 rows add no string without a row.** One open condition rides with `aura_pick`: RL-431 cleared the two preview lines with the note that "In a fight your aura shows when you charge or attack." is true only once a fight draws the chosen look, so `aura_pick` stayed off until it did and QA checks the sentence. `aura_pick` is now ON in the friend copy, so that check has to be on the record before the copy is sent (I have not checked whether a fight draws the chosen look; QA's).

## Strings in the build that no row of the log names (not added by the 12 rows)

These are in main's data and ship in the friend copy whatever the list. I searched the review log for each by its words and found no row; they may be cleared under a row that names them differently, so this is a question, not a finding.

- "This replay was saved by a different version of the game (build {build}, {date}), so it can't be played in this one." and its two variants (`replay_wrong_build`).
- The controls page's target and partner labels and lines: "Next target", "Previous target", "Nearest target", "Auto-target on/off", "Head for partner", "Call partner", "Partner view" with their one-line explanations ("Switch to the next opponent to the right.", ..., "Ask your partner for help.", "Shows your partner for a moment."). The taunt lines ("Taunt your opponent. A hit cuts it short.") are covered by the taunt rows.
- The "Auto-target" settings rows and their help text (`auto_target`, `auto_target_p2`).
- "Up" (`inset_up`), the partner inset's direction word.
- The hint "Hold to slam" (`teach_slam`, the older slam teaching line).
