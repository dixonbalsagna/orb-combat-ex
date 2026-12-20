# A player's own aura (VFX, 2026-12-20; NP-02)

Orb's LAN playtest (`docs/ep/reviews/orb-lan-playtest-2026-12-20.md`): both players customise their aura before hosting or joining, and it is saved. UI leads the card and the saved file, Netcode sends the choice, Rendering dresses the fighters at match start, and VFX owns what may be chosen and how it is drawn. This page is VFX's side.

A **choice** is `{"pattern": <a ready-made look's id>, "colour": <a colour set's id, or "">}`, or `{}` for the fighter's own glow. It is drawn only: never read by the sim, never in the match setup, never in a hash.

## The calls

| Call | Who | Does |
| :--- | :--- | :--- |
| `VfxAuraChoice.patterns()`, `colours()` | UI | The ids to list: 4 patterns and 5 colours. `""` for the pattern's own colours and `{}` for the own glow come besides |
| `VfxAuraChoice.clean(value)` | UI, Netcode | Anything in; `{}` or a choice with ids this game has out. Save this; send this |
| `VfxLookProfile.wear(slot, pattern, colour)` | Rendering | The player in that slot wears it; `""` pattern is the own glow. Returns whether a look is worn. Call it for each player at each match start |
| `VfxLookProfile.take_off_all()` | Rendering | On leaving a match |
| `VfxAuraPreview.new()`, `show_choice(choice, second)` | UI | The card's picture (below) |

- **Netcode** sends the cleaned choice with the hello and passes what arrives through `clean()` again. It is not part of the match key, and a match should not wait for it.
- **Both chose the same:** the second player's (slot 1) is drawn told apart, on both PCs alike. The look's first two colours change places; where it has one colour, that colour gives way to its partner (`look.json` `partner`: azure and gold, viridian and violet, anomaly to azure). This is the better split Game Design's ruling of 9 December left to Art and VFX: swapping alone does nothing on a one-colour look.
- **An unknown pattern** is the own glow; an unknown colour is the pattern's own colours.
- **"Show other players' looks"**, if UI offers it: don't wear the other slot.

## The preview

`VfxAuraPreview` is a `Control`. Place it, size it (about 12 by 13; it fits what it is given) and call `show_choice()`. It draws a standing figure in outline with the look round it, with the match's own energy code and limits. Set `reduced_motion` from the player's option, and `own_colour` to the fighter's aura colour for `{}`. It costs nothing while hidden. It paints no background: put it on a dark one.

Its shader is a second program, compiled the first time the card is drawn. In the browser that may be a pause of some seconds; if UI sees one, Rendering's warm-up can take `aura_preview.gdshader` too.

## Does a chosen aura draw with `look_profiles` off?

**Yes.** `wear()` works with the trial's switch (`look.json` `enabled`) off, as it is on main. A second switch, `choice`, **true** in this park, has the game compile the look's shader at boot, so the first aura does not stutter. That adds to every start, whether or not anyone chose an aura. Nothing on screen changes until something calls `wear()`.

In Orb's build, where the trial is on, a player who chose `{}` gets their own glow, not the trial's look. A fighter nobody called `wear()` for keeps the trial's.

## The limits

- at most 5 layers, catalogue ids, seeds and sliders inside their ranges, and a cost of at most 120 units (`data/look/energy-limits.json`);
- in the shader: light compressed and capped, the red share held, darkness short of black, reach within one body height, lightning redrawn at most twice a second;
- **a chosen aura never draws the shared limiter's red**, whatever its colours and their drift. The `anomaly` set passes through red, so there it shows a paler orange-red. Orb's first find, chosen from the card, differs that much from the trial's;
- **no pairing is refused** for what it looks like.

**Reduced motion** reaches every look: no vibrate, no jitter, no trail; lightning, spark twinkle and colour drift held still. The patterns still move where they flow.

## Still owed

- **A flash reading** of the mixes in both modes, before a build with chosen auras goes to anyone outside.
- **Performance's reading with two auras drawn** (the trial drew one).

## What a player will see

The aura shows when the game's aura does: charging, attacking, in a struggle and through a transformation. There is none at rest (Orb's rule), so a chosen aura is not on screen all the time. At fight distance it is small and faint on bright ground: `docs/vfx/img/aura-choice/two-players-own-auras.png` (not tracked: fighters). Beams and blasts keep the fighter's own colour.
