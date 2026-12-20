# The words on the aura card

Narrative, 2026-12-20, on the EP's brief. Read from `docs/ui/pending/aura-step/` (the patch and its two pictures). Proposals only; UI's files are untouched. Legal reads after. UI should check the fit of any changed word.

## Proposed changes

| Where | In the park | Proposed | Why |
| :--- | :--- | :--- | :--- |
| Button | Back one step | Undo | "Back" already means leaving the screen. |
| Button | Keep this look | Save this look | It matches the heading "Saved looks". |
| All slots full | Choose a slot to replace. | All 8 are full. Pick one to replace. | It says why the game is asking. |
| Under the preview | A sketch. In a fight it shows while you charge or attack. | Rough preview. In a fight your aura shows when you charge or attack. | "A sketch" on its own reads like an unfinished screen. |
| Pattern | Jump sparks | Sparks | "Jump sparks" sounds like sparks when you jump. |
| Pattern | Filaments | Strands | A plainer word for the same thing. |
| Color heading | Colour | Color | The rest of the game spells it "color". |
| Color | As made | Original | It's the pattern's own colors. |
| Color | Azure | Blue | The label is there so color isn't the only sign, so it should be an everyday color word. |
| Color | Viridian | Green | The same. |
| Color | Violet | Purple | The same. |
| Color | Anomaly | Rainbow | The palette runs through pink, blue, cyan, yellow and green (`data/look/energy-catalogue.json`). "Neon" stays with the rare finish "Neon outline". |

## Kept as they are

Your aura; Your aura: {look}; Random; Done; Cancel; Pattern; Saved looks; Fighter's own; Plasma waves; Cloud and rain; Gold.

## One name per look

The EP's call, 2026-12-20: the card takes the everyday words. Its patterns and colors are the starter set everyone has. The fancier names stay for the rarer looks players collect later (Game Design §11's tiers), which get named when they're built.

**For whoever next touches the energy toy's catalogue** (`prototype/energy-toy/`), so each look has one name:

| In the toy | Change to |
| :--- | :--- |
| Ready-made look "Blue jump-sparks" | Sparks |
| Ready-made look "Golden cloud, green atom rain" | Cloud and rain |
| Ready-made look "Black plasma waves" | Plasma waves |
| Orb's saved first find (`recipes/orb-first-find-2026-11-27.json`, card pattern `orb_first_find`) | Strands |
| Color sets Azure, Viridian, Violet, Anomaly | Blue, Green, Purple, Rainbow |

The toy also has single shapes called "Sparks" and "Filaments". The shape "Sparks" can share the card's word, and the shape "Filaments" isn't the card's "Strands" look.

## For UI: the Rainbow swatch

The swatch shows three points of the palette, which for this one come out cyan, yellow and green. Sampled at 0.0, 0.2 and 0.5 instead, it would show pink, cyan and yellow and read as a rainbow. Worked out from the palette's numbers, not seen in the game.
