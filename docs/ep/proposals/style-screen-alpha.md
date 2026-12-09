# The Style screen for the alpha: a provisional keep, a draft catalogue, and the screen's scope

Orb's stand-in (customization lead), 2026-12-09, for the EP. **A proposal. Nothing here is built, ruled or approved, and the "keep" in section 1 is mine, not Orb's.** It builds on `docs/ep/proposals/look-profile-spec.md` (sections 4, 5, 7 and 9) and does not repeat it: where this page is silent, the spec stands. Read, not run: the spec, the look data on main (`data/look/`), the energy toy's parts list (`prototype/energy-toy/index.html`, its `catalog` block) and the character toy's (`prototype/character-toy/index.html`, its `toy` block).

**Second cut, the same day.** Folded in: VFX's read of section 3 against the shader (`docs/vfx/style-catalogue-read.md`, read, not run), the EP's ruling that the red clause stays, and Game Design's confirmation of who a look belongs to (`docs/design/rulings-2026-12-09.md`). Section 3 is rewritten to VFX's cut. Where my first cut was wrong, it says so.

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
| Ready-made looks | Eight: seven of the toy's ten, and Orb's first find (section 3 names them) |
| Everything unlocked | Every entry and the widest range of every slider. The four tiers are shown as a word beside an entry and lock nothing (Orb, 2026-11-28) |
| Kept between sessions | Eight saved looks in their own file, numbered 1 to 8, and which one each player wears |
| Who wears what | The look belongs to the **player**, not the fighter. Player 1's chosen look is worn on whichever fighter they pick. A player who has chosen none wears that fighter's own default look. **Confirmed by Game Design (2026-12-09), with one clause:** when both fighters on a screen would wear the same look, the second player's is drawn with its first two colours swapped, so the screen never shows two identical fighters. Nothing is refused, and Art and VFX may name a better split |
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
- **Six entries held for a second batch** (VFX's cut, section 3): the shapes Ghost lattice and Shards, the movements Stop and go and Erratic, the finishes Crackle and Frost. Each comes back through the same door test.
- **The testers' package.** The screen's switch stays off there, and its words stay off the testers' word sheet, until the EP says otherwise.

**One rule to keep visible: the player's mix is theirs** (Orb, 2026-12-01). No entry and no pairing of entries is refused to a player. The limits below are about the picture being readable and safe to watch, never about what a look resembles. Legal's whole-look check applies to what the team ships or shows: the eight ready-made looks, the two defaults, and any still used outside the game.

## 3. The catalogue for the alpha (VFX's cut)

**What VFX found** (`docs/vfx/style-catalogue-read.md`):
- **None of the 21 new shapes, movements and finishes draws today,** and all 21 are small shader changes. An entry whose shader branch is missing draws a plain shell with no warning, so **the shader branches land first and the catalogue rows after, never the other way round.**
- **All 13 new colour sets draw today,** as data.
- **The cut: 15 of the 21 now, 6 in a second batch.**

**How big:**

| Kind (the player's word) | In the toy | On main | The alpha's cut | Second batch |
| :--- | ---: | ---: | ---: | :--- |
| Shapes | 14 | 7 | 12 | lattice, shards |
| Movements (data: behaviours) | 15 | 6 | 13 | stopgo, wander |
| Finishes (data: materials) | 13 | 6 | 9 | crackle, frost. Shimmer and negative stay out until after the alpha |
| Colours (data: palettes) | 18 | 5 | 18 | none |
| Sliders on a layer | 15 | 15 | 15 | |
| Whole-look sliders | 1 (Trails) | 1 | 1 | |
| Ready-made looks | 10 | 4 | 8 | Ghost lattice, Frost crown, Void swarm |

My first cut said the toy holds seven ready-made looks. It holds ten; I had read only part of the list.

**The new entries in the cut.** Ids and tiers are the toy's. The fallback is what a lower Effects quality draws in its place; VFX kept my guesses except the three marked.

| Kind | Already on main | New in the alpha's cut (tier; fallback) |
| :--- | :--- | :--- |
| Shapes | shell, sparks, rings, cloud, arcs, forms, filaments | glints (common; sparks), drops (common; sparks), chevrons (rare; rings), honeycomb (exotic; **rings**, was shell), helix (mythic; **rings**, was filaments) |
| Movements | jump, ripple, float, rain, hug, arc | breathe (common; hug), spiral (rare; ripple), orbit (rare; **hug**, was float), swarm (exotic; orbit), ascend (exotic; rain), implode (exotic; ripple), rewind (mythic; ripple, with its echoes drawn as the look's own trail) |
| Finishes | glow, smoke, plasma, ink, dark, prism | ember (common; glow), neon (rare; ink), void (mythic; dark) |
| Colours | azure, gold, viridian, violet, anomaly | coral, glacier, ember, rose, moon (common); venom, molten, riptide, dusk (rare); aurora, spectrum, blacklight (exotic); eclipse (mythic). A colour set needs no fallback |

**The eight ready-made looks:** Blue jump-sparks, Black plasma waves, Golden cloud, Orb's first find, Corona, Halo script, Backward helix and **Neon honeycomb**, which takes Ghost lattice's place. Ghost lattice needs Negative and Shards, Frost crown needs Frost, and Void swarm needs Stop and go, so those three wait for the second batch. Every entry the eight use is in the cut.

**Why the six wait** (VFX): lattice shimmers when the camera moves at fight size; shards, crackle and frost all need one new helper, and stacked on one layer they are the dearest combination in the set; stopgo's ease runs every moving pattern at nearly four times its steady speed at the peak, past the limits; wander undoes a saving the Medium and Low quality levels rely on. Deferred is not refused: no player's mix is blocked, and these entries simply aren't in the game yet.

**Three gaps VFX found that my first cut missed.** Each is a fix of a few lines, and all three come before any row:
1. **The two-a-second limit on bands passing one spot** is enforced for rings and filaments only. Chevrons cross a spot about three times a second at the default speed. One shared helper, used wherever a pattern slides.
2. **The loader treats a movement it doesn't know as "clings close"** and would cut an orbit or a swarm off at a short distance. An unknown movement must mean "not close".
3. **Nothing swaps an entry for its fallback yet.** The quality file saves by layers, detail, trails and jitter. The swap is a small new step in the loader. For most entries the fallback saves nothing, but the field is still filled in.

**The red clause stays** (EP's ruling, 2026-12-09), as a clamp in the shader. Eight of the thirteen new colour sets pass through colours the game's shared limiter counts as red: coral, ember, rose, molten, riptide, dusk, spectrum and eclipse. With the clamp, the red end of those sets is drawn darker, never as another hue. So five of them (coral, ember, molten, rose, eclipse) will look a little deeper at their red end in the game than in the toy. That is a known difference, and worth a line beside the toy.

**The door test, with VFX's verdicts on the nine I flagged:**

| Entry | VFX's verdict | What it means |
| :--- | :--- | :--- |
| stopgo | Likely to fail | Deferred, for the reason above |
| rewind | Fine if its echoes are drawn as the look's trail | Then the echoes follow the Trails slider and vanish at Low quality, as I expected |
| void, dark | Unlikely to fail | The aura sits behind the body, and the darkening is already capped. Dark passes on main today |
| arcs | Unlikely to fail | Already redrawn at most twice a second, cross-faded |
| crackle | Likely to fail | Deferred. It isn't lightning, as I had assumed: it is fixed edges that slide, too thin and too fast |
| Colour drift on anomaly, spectrum, eclipse | Within the limit | **But Reduced motion does not reach looks at all yet.** That is a gate for every entry, old and new, before anyone outside sees the screen |
| Vibrate at 1 | Unlikely to fail | **My "about 50 a second" was a misreading.** The toy's figure is in radians: about 9 shakes a second, under the limit of 12, and under a pixel |
| Size 3 with Reach 2 | Fine | The real risk was gap 2 above |
| float | Fine on an aura | On a beam or a blast it can't be tested yet. Riding along the beam, as Orb asked on 2026-11-27, needs the beam's line fed to the shader. That is the beam-and-shots brief (L4), and the one large item on this page |
| sparks on azure | Won't vanish | The fight-size glow is guaranteed at every quality level. Whether the sparks themselves read is still Orb's eye |

**Cost.** VFX gives a ranking, not numbers: colour sets are free; the five new shapes are cheaper than a cloud or filaments, except drops, which cost what sparks do; the movements and the three finishes are a few operations each. The risk VFX names is less the cost of a frame than how long a browser takes to compile the shader, already 9 to 12 seconds. Performance owns the numbers.

**The limits file.** The spec's table in section 5 is the first draft of `data/look/energy-limits.json`, value for value. Three additions from work done since:
1. **The floor at fight size** (a soft glow at least 6 screen pixels wide in the look's first colour) is in the quality file today. It guarantees a look is never invisible, and belongs beside the other limits.
2. **Layers by quality:** 5 at High, 4 at Medium, 3 at Low, the first ones kept. The screen should show which layers a lower setting drops.
3. **Random and Mutate stay inside the cost limit** (120 units a look). A roll over the limit is rolled again, never shown and then refused. Random and Mutate draw only from entries in the cut.

**The words.** 52 entry names in the cut, 16 slider names and the screen's own rows. The toy's names are a first draft. All of them go to Legal as one batch of in-game labels, and to Orb with the other words to mark; "Mutate" is the toy's word and Orb hasn't been asked whether to keep it.

## 4. Who corrects what

| Owner | What I'm asking them to correct on this page |
| :--- | :--- |
| VFX | **Done** (`docs/vfx/style-catalogue-read.md`), and folded into section 3. Next for VFX: the shader branches and the three gaps, before any catalogue row |
| Game Design | The tiers as words (they lock nothing in the alpha, but they will later). Who a look belongs to is **confirmed**, with the swapped-colours clause (section 2) |
| Tools | The fields each entry needs; the schema and the failing cases; generating the toy's block from the data so the two can't drift |
| UI | Whether section 2's rows fit the menus as they are now; the one line for network matches |
| Performance | A cost for each entry in the cut, starting from VFX's ranking, and whether 120 units holds with five layers at High. The shader's compile time in a browser |
| Art, Animation | The two fighters' default looks, read as a pair |
| Legal | The batch of names; the whole-look check on the eight ready-made looks and the two defaults |
| Accessibility | Reduced motion doesn't reach looks yet (VFX): it has to, for every entry, before anyone outside sees this. Then that it and the colour-vision settings do what the spec's limits say |

## 5. Order, and what waits on Orb

1. **Now, paper:** the owners correct this page. VFX has; Game Design has confirmed who wears what.
2. **On Orb's keep:** the shader branches and VFX's three gaps first, then the catalogue as data (the lane's L1), with the door test on the 15. Then shots and beams in the look (L4), then the screen (L5), then the soak of random looks (L8). The spec's sizes stand: about 14M tokens for the lane.
3. **Waits on Orb and nobody else:** the keep; the words.

**Not known.** Any measured cost: VFX's is a ranking. How the six deferred entries do at the door. Whether today's menus have the held repeat and the ten-step jump the spec's screen needs. None of this was run, by me or by VFX.
