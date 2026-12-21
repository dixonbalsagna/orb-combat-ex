# Combined review: the three going-native plans (the stand-in, 2026-12-21)

For the EP. Read: `docs/rendering/forward-plus-plan.md`, `docs/vfx/aura-body-plan.md` and the High-tier addendum in `docs/vfx/ballistic-building-plan.md`, against `docs/ep/taste.md` and the seven rules in `docs/ep/proposals/going-native-what-orb-would-want.md`. Paper against paper: nothing was built or run. Where I speak for Orb it is my estimate. The detail on VFX's two plans is in `vfx-native-plans-review-2026-12-21.md` and is only summed up here.

## Verdict

**All three plans are sound enough to go to their first slices once the points below are on the page.** They agree on the things that matter most: one look at two strengths, the low-tier twin named beside each item, drawing that never feeds the sim, new brightness costed first, and three pictures at every gate. Rendering's plan is honest that the city's limit is the processor and that the new renderer does not fix it.

**Nothing on the High tier can reach the look gate until Orb answers one question (the capture window, below).** That is the real head of the queue.

## What needs Orb, in the order I would ask

1. **A capture window.** High-tier pictures need a graphics card, and Godot needs a window to use one. Orb's rule of 2026-10-02 is no Godot windows. Rendering proposes a capture-only window, off screen, time-limited, one at a time. I cannot approve it. I think Orb would allow it if nothing ever shows on their screen or takes the keyboard from them, and it never runs while they play. Ask it plainly, with those two promises, and have Tools prove both in the first run.
   - **This also corrects my push 2.** The capture spike on hosted runners can only cover the Low tier natively: Rendering says those runners have no graphics card. High-tier pictures will come from Orb's PC or from nowhere.
2. **The two-marks rule** (from the VFX review): the aura plan lights rocks that today stand down whenever the aura is on. Orb's accepted rule of 2026-10-01, so Orb's to keep or lift. Best asked with a picture.
3. **Bloom,** by picture, after the first slice (see below). Not a question yet.
4. **A reading from a friend's machine,** when the friend copy goes out (my earlier push 4).

## Rendering's plan: what Orb would push back on

1. **Bloom. I think Orb would say no to it as a default, and yes only to a picture where the beam's edge is still crisp.** Orb rejected soft blocks where a crisp beam should be, and full-screen haze. Bloom is also lowered under Reduce flashing, which is the default look, so most players would see little of it. High risk, low reach. Keep it out of the first slice entirely. When the still pair goes to Orb, add a third picture with the tight bloom and a close crop of the beam's edge, and let Orb's eye decide. Until then it is not built.
2. **Fog near the fight.** Orb's complaint of 2026-10-15 was a sky that sat like a close fog in front of the mountains. Height and depth fog is fine for the far land if the plan states that it starts beyond the fight and never lies between the lens and a fighter or over the near city. **Volumetric fog I would take out.** VFX's plan refuses it ("soft by nature") and plans banded, lit dust puffs for the same job. The two plans contradict each other; VFX's answer is the one that fits the taste page.
3. **Night, and fighters in shade.** Today's fake light never goes dark. A real sun does: the plan does not say what lights the world at night, or how dark a fighter standing in a tower's shadow gets. Orb wants the lighting appreciated, not a fight they cannot read. Ask for two lines: night has its own key light on both tiers, and a fighter in shade drops by one band at most, never further than the Low tier shows them. The game's own signals (tells, hit flashes) must read the same in shade.
4. **The shadow as the height cue disappears exactly when it is needed.** At night, and for a fighter already inside a shadow, there is no cast shadow. The Low tier's flat shadow is always there. So the High tier would give its player less than the Low tier, against rule 3. Keep a height cue on the High tier at every hour and in shade, and say what it is.
5. **Energy light must not repaint a fighter.** A strong red light on a blue fighter changes whose fighter it looks like. The player's colours are theirs. Draw energy light on bodies as a band or rim in the light's colour, with a cap, not a wash over the whole body.
6. **The first-start pick must be a suggestion, never a lock.** The table says integrated graphics get Low "always", and the text says a settings row can change it. Say which. I think Orb would insist the player can choose. And the adapter type is a poor measure: every Apple silicon Mac reports as integrated, strong ones included, and some old cards are weaker than new integrated chips. Pick the default from a short timed test at first start, or from the adapter as a first guess that the settings screen offers to raise. If the High tier fails to start and the game falls back, tell the player once, in plain words at the screen's edge.
7. **Motion faults need a clip, not stills.** The plan's own risks are shadow edges crawling on a fast zoom and a hitch on the first beam. This game's camera zooms all the time, and Orb rejects anything that drops frames. The first slice should carry a short clip on both tiers (a launch with a zoom, and the first beam after a fresh install), and both should be pass or fail lines, not notes.
8. **Lights that pop.** Say the cap on energy lights in a pane, who loses theirs when it is hit, and that every light rises and falls over several ticks. A Pile-On with a crowd throwing blasts is the case to read.
9. **The first slice is a night scene with "the sun's shadow".** It cannot be both. Make the pair for Orb the night city beam (energy light, the thing I ranked first), and add one day still for tower and fighter shadows.
10. **Three strengths, not two.** The old PC gets "High, with shadows and fog lower". That is a middle step. Fine, but it needs the same promise: the steps inside High only take richness away, never identity.
11. **Day into night as you fly** was the second half of my item 5 and the plan does not say whether the sun's direction follows your place on the planet. A line on whether it does, and that the turn eases, is enough for now.

**What I would not change:** the order of work in section 6 (no visible change first, with the Low tier proven unchanged), the one shader file per material with a shared band function, the drift check, and the list of things ruled out (depth of field, motion blur, frame-blending anti-aliasing, global light). Rendering puts sun and shadow ahead of energy light where I ranked them the other way; since the first slice carries both, I would not argue it.

## VFX's two plans, in short

Sound, with paper fixes (full list in the earlier review):

- **Aura:** the Low tier's rocks must be the High tier's biggest rocks; how much rocks, dust and spray cover is identity and must be equal on both tiers, for the opponent too; the far shell is a hard-edged band, not a see-through falloff.
- **Skyscraper:** say how flying pieces become the lasting heap with no pop and no fade; use a spawn rule instead of dropping pieces near a fighter; equal dust cover on both tiers; the 1.15 step a tier is too timid for destruction that should grow through transformations; keep the big pieces big.
- **My two answers as Orb would give them:** 24 and 48 rocks for the first High-tier picture, on those conditions; the crack glow stays tied to tiers 3 and 4.

## Where the three plans meet, and do not yet agree

| Point | Rendering says | VFX says | What I would settle |
|---|---|---|---|
| Dust and smoke in a broken tower | Volumetric fog, later | No volumetric fog; banded lit puffs | VFX's puffs. One owner: VFX. |
| The bands on lit dust and rocks | One shared band function for both tiers | "Two-band light" of its own on dust, rocks and cracks | VFX's pieces use Rendering's band function, or the scene shows two kinds of banding. |
| The aura's light on the world | Rendering owns energy lights | Asks Rendering for one aura light a fighter | Agreed in effect. Write it down: Rendering owns the light, VFX says what each energy emits. |
| Many more pieces | GPU particles, later | Instanced meshes and a second pool, now | Decide which before either builds, so the wreck is not built twice. |
| Shadows from small things | Crowds, trees and debris do not cast | Hundreds of pieces and 48 rocks a fighter | Agreed in effect; say whether the big slabs and big rocks cast. I think Orb would want the few big ones to. |
| The power-up scene | A charge lights the block | Rocks, cracks, glow and bowl round the fighter | Both wait on the two-marks answer. Light alone is not one of the seven marks and can go ahead. |

## Against the rules

| Rule | Rendering | Aura | Skyscraper |
|---|---|---|---|
| One look, two strengths, twin named | Yes; name the middle step | Yes | Yes |
| Crisp, cel-shaded, none of the rejected list | Gaps: bloom, volumetric fog, near fog | Gap: the far shell | Gap: pieces to heap |
| Nothing needed in one tier only | Gaps: shade, night, the height cue | Gap: cover of the opponent | Gaps: dust cover, the bubble |
| A saved aura is the same on both | Gap: light repainting a body | Yes, with a check | Not applicable |
| Drawing never feeds the sim | Yes | Yes | Yes |
| Threads hand over whole results | Not applicable | Not applicable | Not applicable |
| Brightness costed first, both modes | Yes, and asks Legal to name the tier read | Yes | Yes |
| Player agency (Orb's standing word) | Gap: the tier pick | Yes | Yes |
