# The Style screen for the alpha: a provisional keep, a draft catalogue, and the screen's scope

Orb's stand-in (customization lead), 2026-12-09, for the EP. **A proposal. Nothing here is built, ruled or approved, and the "keep" in section 1 is mine, not Orb's.** It builds on `docs/ep/proposals/look-profile-spec.md` (sections 4, 5, 7 and 9) and does not repeat it: where this page is silent, the spec stands. Read, not run: the spec, the look data on main (`data/look/`), the energy toy's parts list (`prototype/energy-toy/index.html`, its `catalog` block) and the character toy's (`prototype/character-toy/index.html`, its `toy` block).

## 1. The provisional keep

**PROVISIONAL, the stand-in's.** The look lane's rule is that nothing after the one-aura trial is briefed until Orb has judged that trial: keep it, keep it but the trail needs work, or stop. Orb hasn't. The question is on Orb's five-minute page now.

- **My answer: keep.** How sure: fairly.
- **Why:** after ten minutes with the energy toy Orb wrote "I'm extremely satisfied with this two-layer aura I got" and "I'm excited to see this improved on and expanded" (2026-11-27), and answered "All unlocked for alpha" the next day. That is a yes to the idea. What Orb has not judged is the aura **in the game**, which is smaller on screen than the toy's and lost some of the trail. My two reads of it (`docs/ep/reviews/aura-trails-review.md`) found it good enough to show, with the blue sparks the weakest of the four.
- **What this keep opens: paper only.** This page, and corrections to it by VFX, Game Design and Tools. No brief that builds anything should lean on it without the EP's own word. The switch `look_profiles` stays off on main, and nothing reaches a tester.
- **If Orb says "keep, but the trail needs work":** the catalogue and the screen are unchanged. The Trails row is hidden until VFX's fix is judged.
- **If Orb says "stop":** this page is shelved and nothing below is briefed. The cost was this page.

## 2. What the alpha's Style screen is, and is not

The spec's section 7 is the design. This is the cut I'd ship in the alpha, and each line is there because Orb asked for it or because the screen is useless without it.

**In:**

| Thing | What the player gets |
| :--- | :--- |
| Where | A **Style** row on the main list |
| The picture | A live preview in the game's own drawing: the fighter powered up with the aura, firing a beam, a blast hovering. One row switches the preview between the two fighters, and one cycles the backdrop through the biomes and skies |
| Building | Up to five layers. Each has a shape, a movement, a finish, colours and its sliders. A Trails row for the whole look |
| Playing with it | **Random**, **Mutate** and **Back one step**, as in the toy. Orb's own word for the toy was "experiment" |
| Ready-made looks | Eight: the toy's seven and Orb's first find |
| Everything unlocked | Every entry and the widest range of every slider. The four tiers are shown as a word beside an entry and lock nothing (Orb, 2026-11-28) |
| Kept between sessions | Eight saved looks in their own file, numbered 1 to 8, and which one each player wears |
| Who wears what | The look belongs to the **player**, not the fighter. Player 1's chosen look is worn on whichever fighter they pick. A player who has chosen none wears that fighter's own default look |
| In a match | The aura, and the beam, shots and blasts in the look's colour and pattern. **The fighter keeps their beam's shape, width and struggle** (Orb, 2026-11-28) |
| In a replay | The looks worn are saved with the match and drawn again on playback |

**Not in the alpha, each with where it goes:**

- **Any tab but Energy.** No "Coming" tabs for body, hair, face or outfit. I think Orb would rather friends see one finished screen than eight promises. The character creator stays a toy through the Alpha (`character-toy-to-game.md` has its road).
- **Names for looks.** Numbered slots only. Typed text is never allowed, and picked-word names need Legal's list first.
- **Earning anything.** No rewards, no collection file. With everything unlocked there is nothing to earn yet.
- **The look over a network.** On two PCs each player sees their own look on their own fighter and the other fighter's default. The screen should say so in one line when a network match is set up.
- **A look that changes by power tier under the player's hand.** The game's own step per tier is applied to every look; the player doesn't edit it.
- **Sharing or importing a look file.**
- **Heat shimmer and Negative,** two of the toy's thirteen finishes. Both need a kept picture of the frame behind them, which the spec already places after the alpha.
- **The testers' package.** The screen's switch stays off there, and its words stay off the testers' word sheet, until the EP says otherwise.

**One rule to keep visible: the player's mix is theirs** (Orb, 2026-12-01). No entry and no pairing of entries is refused to a player. The limits below are about the picture being readable and safe to watch, never about what a look resembles. Legal's whole-look check applies to what the team ships or shows: the eight ready-made looks, the two defaults, and any still used outside the game.

## 3. The draft catalogue

**How big.** The toy's parts list against what is on main for the trial:

| Kind (the player's word) | In the toy | On main | The alpha, proposed |
| :--- | ---: | ---: | ---: |
| Shapes | 14 | 7 | 14 |
| Movements (data: behaviours) | 15 | 6 | 15 |
| Finishes (data: materials) | 13 | 6 | 11 |
| Colours (data: palettes) | 18 | 5 | 18 |
| Sliders on a layer | 15 | 15 | 15 |
| Whole-look sliders | 1 (Trails) | 1 | 1 |
| Ready-made looks | 7 | 4 | 8 |

**The entries.** Ids and tiers are the toy's. "New" means not on main yet. The fallback is what a lower Effects quality draws in its place: **every fallback here is my first guess, for VFX to correct.**

| Kind | Already on main | New for the alpha (tier; my guess at its fallback) |
| :--- | :--- | :--- |
| Shapes | shell, sparks, rings, cloud, arcs, forms, filaments | glints (common; sparks), drops (common; sparks), chevrons (rare; rings), shards (rare; forms), honeycomb (exotic; shell), lattice (exotic; rings), helix (mythic; filaments) |
| Movements | jump, ripple, float, rain, hug, arc | breathe (common; hug), spiral (rare; ripple), orbit (rare; float), swarm (exotic; orbit), wander (exotic; jump), ascend (exotic; rain), implode (exotic; ripple), stopgo (mythic; breathe), rewind (mythic; ripple) |
| Finishes | glow, smoke, plasma, ink, dark, prism | ember (common; glow), crackle (common; glow), frost (rare; glow), neon (rare; ink), void (mythic; dark). **Held:** shimmer, negative |
| Colours | azure, gold, viridian, violet, anomaly | coral, glacier, ember, rose, moon (common); venom, molten, riptide, dusk (rare); aurora, spectrum, blacklight (exotic); eclipse (mythic). A colour set needs no fallback |

**What each entry still needs before it is data** (the toy has none of these fields): `since`, `fallback`, `cost`, and for the entries that depend on motion, the least Vibrate or Erratic at which they read at all. Costs are VFX's and Performance's to measure; I have no numbers.

**The ones I'd watch at the door.** The spec's door test draws each entry alone at its extreme sliders, in the three overlaps, in both the reduced and the full look. With everything unlocked the extremes are the widest ranges, so these are the likely failures:

| Entry | Why | What I'd expect |
| :--- | :--- | :--- |
| stopgo | It is a look that starts and stops | Passes only eased and at 1.5 steps a second or fewer, as the limits say |
| rewind | "Runs backward, with echoes": the echoes are a trail | Its echoes follow the Trails rules, and vanish where trails are off (Low quality) |
| void, dark | They darken | Never over a fighter's body, and at most the limit's darkening |
| arcs, crackle | Lightning redrawn | 2 a second at most, always cross-faded |
| anomaly, spectrum, eclipse with Colour drift up | The fastest colour changes in the set | Within the drift limit; held still under Reduced motion |
| Vibrate at 1 | The toy shakes about 50 times a second | 12 a second at most, by position only |
| Size 3 with Reach 2 | The biggest aura there is | Clipped to one body height past the outline |
| float | "Float above the head" sat over the beam in the toy, which Orb called out on 2026-11-27 | On a beam and a blast it rides along them and never sits above |
| sparks on azure | The weakest of the trial's four at fight size | Needs the fight-size floor VFX already added; check it again with Trails off |

An entry that fails is tuned or left out. Leaving one out is not a refusal of a player's mix: the entry simply isn't in the game yet.

**The limits file.** The spec's table in section 5 is the first draft of `data/look/energy-limits.json`, value for value. Three additions from work done since:
1. **The floor at fight size** (a soft glow at least 6 screen pixels wide in the look's first colour) is in the quality file today. It is a limit in spirit, since it guarantees a look is never invisible, and belongs beside the others.
2. **Layers by quality:** 5 at High, 4 at Medium, 3 at Low, the first ones kept. The screen should show which layers a lower setting drops.
3. **Random and Mutate stay inside the cost limit** (120 units a look). A roll over the limit is rolled again, never shown and then refused.

**The words.** About 60 entry names, 16 slider names and the screen's own rows. The toy's names are a first draft. All of them go to Legal as one batch of in-game labels, and to Orb with the other words to mark; "Mutate" is the toy's word and Orb hasn't been asked whether to keep it.

## 4. Who corrects what

| Owner | What I'm asking them to correct on this page |
| :--- | :--- |
| VFX | The fallbacks; which new entries the game's shader can draw as they are and which need work; the "watch" table; whether 11 finishes is right |
| Game Design | The tiers as words (they lock nothing in the alpha, but they will later); whether the look belonging to the player, not the fighter, is the rule |
| Tools | The fields each entry needs; the schema and the failing cases; generating the toy's block from the data so the two can't drift |
| UI | Whether section 2's rows fit the menus as they are now; the one line for network matches |
| Performance | A cost for each new entry, and whether 120 units holds with five layers at High |
| Art, Animation | The two fighters' default looks, read as a pair |
| Legal | The batch of names; the whole-look check on the eight ready-made looks and the two defaults |
| Accessibility | That Reduced motion and the colour-vision settings do what the spec's limits say on the new entries |

## 5. Order, and what waits on Orb

1. **Now, paper:** the owners correct this page.
2. **On Orb's keep:** the catalogue as data (the lane's L1), with the door test. Then shots and beams in the look (L4), then the screen (L5), then the soak of random looks (L8). The spec's sizes stand: about 14M tokens for the lane.
3. **Waits on Orb and nobody else:** the keep; the words.

**Not known.** Which of the 21 new shapes, movements and finishes the game's shader already draws (main carries only the trial's subset, and I read data, not shader code). Any cost. Whether today's menus have the held repeat and the ten-step jump the spec's screen needs. None of this was run.
